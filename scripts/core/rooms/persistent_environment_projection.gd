extends RefCounted

var _source: Dictionary
var _placement_revision := -1
var _projection: Dictionary
var _encoded_projection: Dictionary = {}
var _encoded_fingerprint := ""
var _fingerprint_mutex := Mutex.new()
var retained_bytes := 0
var _source_receipt := PackedByteArray()


static func compile(environment: Dictionary, projector: Callable, byte_budget: int, declined_projection: Dictionary, frame_boundary: Signal) -> RefCounted:
	var started := Time.get_ticks_usec() if not frame_boundary.is_null() else 0
	declined_projection.clear()
	if not _cacheable(environment, false):
		return null
	var source_receipt := var_to_bytes(environment)
	var source_bytes := source_receipt.size()
	if source_bytes > byte_budget:
		return null
	var entry := new()
	entry._source = environment.duplicate(true)
	started = await _yield_if_needed(frame_boundary, started)
	# Both views are private and fixed. The projector detaches fields it edits.
	entry._projection = projector.call(entry._source)
	entry._placement_revision = DeveloperPlacementStore.authority_revision()
	started = await _yield_if_needed(frame_boundary, started)
	entry.retained_bytes = source_bytes + var_to_bytes(entry._projection).size()
	if entry.retained_bytes > byte_budget:
		# The working graph is detached and will not enter the cache.
		declined_projection["projection"] = entry._projection
		return null
	# Opaque runtime values are never eligible for reuse from this cache.
	var codec: Script = load("res://scripts/core/persistence/run_save_codec.gd")
	var encoded: Dictionary = codec._encode_value(entry._projection, {}, {}, true)
	codec._compact_slot_game_states(encoded)
	await _yield_if_needed(frame_boundary, started)
	if _cacheable(encoded, true):
		var encoded_bytes := var_to_bytes(encoded).size()
		if entry.retained_bytes + encoded_bytes <= byte_budget:
			entry._encoded_projection = encoded
			entry.retained_bytes += encoded_bytes
	# Optional exact-byte fast acceptance; preserve original fallback and budget.
	if not source_receipt.is_empty() and entry.retained_bytes + source_bytes <= byte_budget:
		entry._source_receipt = source_receipt
		entry.retained_bytes += source_bytes
	return entry


# Count only work since the last yield, excluding time waiting for a frame.
static func _yield_if_needed(frame_boundary: Signal, started: int) -> int:
	if not frame_boundary.is_null() and Time.get_ticks_usec() - started >= 6000:
		await frame_boundary
		return Time.get_ticks_usec()
	return started


# Source rooms can contain native values, but no references to runtime
# objects. An encoded room can also use immutable StringName keys,
# such as Claw's chute fields. Keep the original keys in the copy.
# Nil through String are safe leaves in both checks.
static func _cacheable(value: Variant, json_only: bool) -> bool:
	if value is Dictionary:
		var fields: Dictionary = value
		for key in fields:
			if key is not String and key is not StringName and (json_only or not _cacheable(key, false)):
				return false
			var child: Variant = fields[key]
			if typeof(child) > TYPE_STRING and not _cacheable(child, json_only):
				return false
		return true
	if value is Array:
		for child in value as Array:
			if typeof(child) > TYPE_STRING and not _cacheable(child, json_only):
				return false
		return true
	if json_only:
		return typeof(value) <= TYPE_STRING
	return typeof(value) not in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL]


func matches(environment: Dictionary, exact_only := false) -> bool:
	if exact_only and _placement_revision != DeveloperPlacementStore.authority_revision():
		return false
	if environment.size() != _source.size():
		return false
	# A retained receipt covers the whole original room, including numeric types and key order.
	if not _source_receipt.is_empty():
		if var_to_bytes(environment) == _source_receipt:
			return true
		if exact_only:
			return false
	if environment != _source:
		return false
	if _source_receipt.is_empty():
		var offered := var_to_bytes(environment)
		if not offered.is_empty() and offered == var_to_bytes(_source):
			return true
		if exact_only:
			return false
	var codec: Script = load("res://scripts/core/persistence/run_save_codec.gd")
	return codec._storage_numeric_refinement(environment, _source)


func release_source_receipt() -> int:
	var released := _source_receipt.size()
	_source_receipt = PackedByteArray()
	retained_bytes -= released
	return released


func snapshot() -> Dictionary:
	return _projection.duplicate(true)


# Both native workers and staged saves can use this private, fixed room.
# Hash it on the first save so Continue only prepares the room itself.
func _room_fingerprint() -> String:
	_fingerprint_mutex.lock()
	if _encoded_fingerprint.is_empty():
		_encoded_fingerprint = str(hash(_encoded_projection))
	var fingerprint := _encoded_fingerprint
	_fingerprint_mutex.unlock()
	return fingerprint


func encode_into(registry: Dictionary, fingerprints: Dictionary) -> Dictionary:
	# Never lend the cached projection to caller callbacks.
	var codec: Script = load("res://scripts/core/persistence/run_save_codec.gd")
	if not _encoded_projection.is_empty():
		return codec._register_encoded_environment_reference(
			_encoded_projection.duplicate(true), registry, fingerprints,
			str(_projection.get("id", "environment")), _room_fingerprint()
		)
	return codec._encode_environment_reference(_projection, registry, fingerprints)
