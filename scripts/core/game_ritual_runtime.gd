class_name GameRitualRuntime
extends RefCounted

const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")


static func canonical_json(value: Variant) -> String:
	return JSON.stringify(_canonical_json_value(value))


# Compact provider evidence is normally already JSON-shaped. The native encoder
# sorts dictionary keys itself; avoid rebuilding that graph in GDScript first.
# Preserve the historical coercion for non-string keys and unsupported values.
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
	# Long run and replay journals are often already JSON-shaped. Use the
	# same canonical bytes without building a second graph of their entries.
	# Non-JSON values retain the historical coercion in the encoder fallback.
	return canonical_json_native_uncached(value).sha256_text()
