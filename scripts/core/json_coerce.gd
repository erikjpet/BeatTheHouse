class_name JsonCoerce
extends RefCounted



static func _copy_dict(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return (value as Dictionary).duplicate(true)


static func _copy_array(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return (value as Array).duplicate(true)


# Combines dictionary overlays without mutating either source.
static func merge_dicts(base: Dictionary, overlay: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	for key_value in overlay.keys():
		var value: Variant = overlay.get(key_value)
		if typeof(value) == TYPE_DICTIONARY and typeof(result.get(key_value)) == TYPE_DICTIONARY:
			result[key_value] = merge_dicts(result.get(key_value, {}) as Dictionary, value as Dictionary)
		elif typeof(value) == TYPE_DICTIONARY:
			result[key_value] = (value as Dictionary).duplicate(true)
		elif typeof(value) == TYPE_ARRAY:
			result[key_value] = (value as Array).duplicate(true)
		else:
			result[key_value] = value
	return result


static func _string_array(value: Variant, unique: bool = false) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry_value in value as Array:
		var entry := str(entry_value).strip_edges()
		if not entry.is_empty() and (not unique or not result.has(entry)):
			result.append(entry)
	return result


static func _raw_string_array(value: Variant, omit_empty: bool = true) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry_value in value as Array:
		var entry := str(entry_value)
		if not omit_empty or not entry.is_empty():
			result.append(entry)
	return result


static func _literal_string_array(value: Variant) -> Array:
	if value is not Array:
		return []
	# Reel strips are usually all strings. Copy them together and keep
	# the original conversion for mixed values from older saves.
	for entry in value:
		if entry is not String:
			return _raw_string_array(value, false)
	var result: Array = []
	result.assign(value)
	return result


# Compute one key per row, using the same JSON rules as the caller's digest.
static func sort_by_json(records: Array, encode: Callable = Callable()) -> void:
	if records.size() < 2:
		return
	var keyed: Array = []
	for record in records:
		var key: String = JSON.stringify(record) if encode.is_null() else encode.call(record)
		keyed.append([key, record])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for index in keyed.size():
		records[index] = keyed[index][1]


static func _unique_string_array(value: Variant) -> Array:
	# Long receipt lists would scan every earlier ID for each new entry.
	# Dictionary keys keep first-seen order, including after trimming.
	if value is Array and value.size() >= 32:
		var seen := {}
		for item in value:
			var entry := str(item).strip_edges()
			if not entry.is_empty():
				seen[entry] = true
		return seen.keys()
	return _string_array(value, true)


# Index the original records for local lookups. The last nonempty ID wins.
static func index_by_id(entries: Variant) -> Dictionary:
	var result: Dictionary = {}
	if typeof(entries) != TYPE_ARRAY:
		return result
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var entry_id := str(entry.get("id", ""))
		if not entry_id.is_empty():
			result[entry_id] = entry
	return result


# Always detach the list. Readers can keep references to the original rows.
static func _dictionary_array(value: Variant, deep_copy: bool = true) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry_value in value as Array:
		if typeof(entry_value) == TYPE_DICTIONARY:
			result.append((entry_value as Dictionary).duplicate(true) if deep_copy else entry_value)
	return result


static func rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) == TYPE_RECT2:
		return value as Rect2
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = value
	return Rect2(
		Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))),
		Vector2(float(data.get("w", 0.0)), float(data.get("h", 0.0)))
	)


static func rect_to_dict(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}


static func _int_range(value: Variant, fallback_min: int, fallback_max: int) -> Array:
	if typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
		var first := int((value as Array)[0])
		var second := int((value as Array)[1])
		return [mini(first, second), maxi(first, second)]
	return [mini(fallback_min, fallback_max), maxi(fallback_min, fallback_max)]


static func _count_ceiling(value: Variant) -> int:
	if typeof(value) == TYPE_ARRAY:
		var values: Array = value
		var max_count := 0
		for entry in values:
			max_count = maxi(max_count, int(entry))
		return max_count
	return int(value)


static func _int_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry_value in value as Array:
		result.append(int(entry_value))
	return result


static func _stable_hash(text: String) -> int:
	return maxi(1, _stable_hash_allow_zero(text))


static func _stable_hash_allow_zero(text: String) -> int:
	var hash_value := 2166136261
	for index in range(text.length()):
		hash_value = int((hash_value ^ text.unicode_at(index)) * 16777619) & 0x7fffffff
	return hash_value


static func _utf8_stable_hash(text: String) -> int:
	var hash_value := 2166136261
	for byte in text.to_utf8_buffer():
		hash_value = int((hash_value ^ int(byte)) * 16777619) & 0x7fffffff
	return hash_value


static func _overflow_stable_hash(text: String) -> int:
	var hash_value := 2166136261
	for index in range(text.length()):
		hash_value = int((hash_value ^ text.unicode_at(index)) * 16777619)
	return abs(hash_value) if hash_value != 0 else 1


static func _valid_sha256(value: String) -> bool:
	# Godot allows a leading sign. Receipts require unsigned lowercase hex.
	return value.length() == 64 and value.is_valid_hex_number(false) \
			and not value.begins_with("-") and not value.begins_with("+") and value == value.to_lower()


static func coerce_enum(value: Variant, allowed: Array, fallback: String) -> String:
	if typeof(value) != TYPE_STRING:
		return fallback
	var candidate := str(value)
	return candidate if allowed.has(candidate) else fallback


# JSON already sorts string keys. Callers that normalize integer-valued
# floats also need to convert restored numbers before encoding.
static func can_encode_directly(value: Variant, allow_floats: bool, depth_left: int = 0x7fffffff) -> bool:
	if depth_left < 0:
		return false
	var keyed := value is Dictionary
	if not keyed and value is not Array:
		return allow_floats or typeof(value) != TYPE_FLOAT
	if depth_left == 0:
		return value.is_empty()
	# Recurse only into containers. Most fields in a room record are scalars.
	for entry in value:
		if keyed and typeof(entry) != TYPE_STRING:
			return false
		var child: Variant = value[entry] if keyed else entry
		if not allow_floats and typeof(child) == TYPE_FLOAT:
			return false
		if (child is Dictionary or child is Array) and not can_encode_directly(child, allow_floats, depth_left - 1):
			return false
	return true


# Schemas list each required name once. No key order is implied.
static func matches_fields(value: Dictionary, required: Array, optional: Array = []) -> bool:
	if optional.is_empty():
		return value.size() == required.size() and value.has_all(required)
	if not value.has_all(required):
		return false
	if value.size() == required.size():
		return true
	for key_value in value:
		if not required.has(str(key_value)) and not optional.has(str(key_value)): return false
	return true


static func is_finite_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))


static func append_unknown_keys(label: String, value: Dictionary, allowed: Array, errors: Array) -> void:
	for key_value in value.keys():
		if not allowed.has(str(key_value)):
			errors.append("%s contains unknown key: %s." % [label, str(key_value)])
