class_name GameRitualRuntime
extends RefCounted

const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")


static func canonical_json(value: Variant) -> String:
	return JSON.stringify(_canonical_json_value(value))


# Preserve saved encoding for non-JSON values.
static func canonical_json_native(value: Variant) -> String:
	return PureValueMemo.get_value(&"canonical_json_native", value, canonical_json_native_uncached.bind(value))


static func canonical_json_native_uncached(value: Variant) -> String:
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
