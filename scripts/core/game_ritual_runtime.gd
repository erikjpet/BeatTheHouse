class_name GameRitualRuntime
extends RefCounted

const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")


static func canonical_json(value: Variant) -> String:
	return JSON.stringify(_canonical_json_value(value))


# Preserve saved encoding for non-JSON values.
static func canonical_json_native(value: Variant) -> String:
	return PureValueMemo.get_value(&"canonical_json_native", value, canonical_json_native_uncached.bind(value))


static func canonical_json_native_uncached(value: Variant) -> String:
	# On single-threaded Web the interpreter crossing for each scalar costs
	# more than sorting and encoding the entire JSON-shaped record in C++.
	if value is Dictionary and not OS.has_feature("web") and OS.get_thread_caller_id() == OS.get_main_thread_id():
		return _canonical_json_in_pieces(value, 3)
	return _canonical_json_whole(value)


# Most of a room's record stays the same between two fingerprints. Encode its
# parts by themselves and keep the text of each part until that part changes.
static var _piece_texts := {}


static func _canonical_json_in_pieces(source: Dictionary, levels: int) -> String:
	var keys := source.keys()
	for key in keys:
		if typeof(key) != TYPE_STRING: return _canonical_json_whole(source)
	keys.sort()
	var members := PackedStringArray()
	for key: String in keys:
		var child: Variant = source[key]
		var text: String
		if typeof(child) <= TYPE_STRING:
			text = JSON.stringify(child)
		elif child is Dictionary and levels > 1:
			text = _canonical_json_in_pieces(child, levels - 1)
		else:
			text = _canonical_json_piece(child, key)
		members.append(JSON.stringify(key) + ":" + text)
	return "{" + ",".join(members) + "}"


static func _canonical_json_piece(value: Variant, name: String) -> String:
	var bytes := var_to_bytes(value)
	if bytes.size() < 256:
		return _canonical_json_whole(value)
	var known: Array = _piece_texts.get_or_add(name, [])
	for entry: Array in known:
		if entry[0] == bytes: return entry[1]
	if known.size() >= 4: known.pop_back()
	var text := _canonical_json_whole(value)
	known.push_front([bytes, text])
	return text


static func _canonical_json_whole(value: Variant) -> String:
	var pending: Array = [value]
	while not pending.is_empty():
		var item: Variant = pending.pop_back()
		match typeof(item):
			TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
				pass
			TYPE_FLOAT:
				if not is_finite(item): return canonical_json(value)
			TYPE_ARRAY:
				for child in item:
					var kind := typeof(child)
					if kind > TYPE_STRING: pending.append(child)
					elif kind == TYPE_FLOAT and not is_finite(child): return canonical_json(value)
			TYPE_DICTIONARY:
				for key in item:
					if typeof(key) != TYPE_STRING: return canonical_json(value)
					var child: Variant = item[key]
					var kind := typeof(child)
					if kind > TYPE_STRING: pending.append(child)
					elif kind == TYPE_FLOAT and not is_finite(child): return canonical_json(value)
			_:
				return canonical_json(value)
	return JSON.stringify(value)


static func _canonical_json_value(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_ARRAY:
			var items: Array = []
			for item in value:
				items.append(_canonical_json_value(item))
			return items
		TYPE_DICTIONARY:
			var source: Dictionary = value
			var keys: Array[String] = []
			for key in source.keys():
				keys.append(str(key))
			keys.sort()
			var members: Dictionary = {}
			for key in keys:
				members[key] = _canonical_json_value(source.get(key))
			return members
	return null


static func canonical_fingerprint(value: Variant) -> String:
	return PureValueMemo.get_value(&"canonical_fingerprint", value, canonical_fingerprint_uncached.bind(value))


static func canonical_fingerprint_uncached(value: Variant) -> String:
	# Fingerprint the same canonical bytes without copying JSON-shaped journals.
	return canonical_json_native_uncached(value).sha256_text()


static func phase_receipts(value: Variant, limit: int) -> Array:
	var result: Array = []
	for item in JsonCoerce._copy_array(value):
		var text := str(item)
		if not text.is_empty() and text.length() <= 128 and result.size() < limit:
			result.append(text)
	return result


static func receipt_map(value: Variant, limit: int) -> Dictionary:
	var source := JsonCoerce._copy_dict(value)
	var result: Dictionary = {}
	var keys: Array = source.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
	for key in keys:
		if result.size() >= limit:
			break
		result[str(key)] = JsonCoerce._copy_dict(source.get(key))
	return result
