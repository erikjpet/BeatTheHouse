class_name RunSaveCodec
extends RefCounted

const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")

const ScenarioSequenceCatalogScript := preload("res://scripts/core/scenarios/scenario_sequence_catalog.gd")
const PersistentEnvironmentProjectionScript := preload("res://scripts/core/rooms/persistent_environment_projection.gd")
const StorageNumericJsonScript := preload("res://scripts/core/persistence/storage_numeric_json.gd")

# Save-only projection.

const CODEC_VERSION := 2
const ENVIRONMENT_REF_KEY := "__bth_environment_ref"
const REGISTRY_KEY := "environment_registry"
const CODEC_KEY := "run_save_codec_version"
const EXACT_INT_KEY := "__bth_exact_int64"
const EXACT_INTEGER_ROOT_KEYS := ["active_delivery_run", "world_sequence_registrations"]
const BLACKJACK_LEDGER_KEY := "_blackjack_action_authority"
const SLOT_DEFINITION_KEYS := ["reel_strips", "bonus_reel_strips"]
const SLOT_DUPLICATE_PRESENTATION_KEYS := ["slot_reel_timeline", "slot_reel_stop_times"]
const STORAGE_MARKER_KEY := "__bth_packed_run_state"
const STORAGE_DATA_KEY := "data"
const STORAGE_HASH_KEY := "sha256"
const STORAGE_SIZE_KEY := "uncompressed_bytes"
const STORAGE_FORMAT := "json-zstd-z85-v1"
const MAX_STORAGE_BYTES := 32 * 1024 * 1024
const WEB_SAVE_ENCODE_BUDGET_USEC := 5000
# Z85 words contain four bytes. Only the last part may be padded.
const WEB_Z85_PART_BYTES := 4096
const WEB_SAVE_SIGNED_ZERO_SCAN_BATCH := 2048
const NATIVE_EQUALITY_MAX_RECURSION := 100
const PACK_ERROR_EMPTY := "empty_input"
const PACK_ERROR_TOO_LARGE := "storage_limit_exceeded"
const PACK_ERROR_COMPRESSION := "compression_failed"
const STORAGE_COMPRESSED_SIZE_KEY := "compressed_bytes"
const Z85_ALPHABET := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-:+=^!/*?&<>()[]{}@%$#"
# Arguments are JSON string literals; no save text is executable source.
const WEB_Z85_ENCODE := """(function(base64, alphabet) {
    const source = atob(base64), groups = Math.ceil(source.length / 4);
    const result = new Array(groups);
    for (let group = 0; group < groups; group++) {
        let value = 0;
        for (let offset = 0; offset < 4; offset++) {
            const index = group * 4 + offset;
            value = value * 256 + (index < source.length ? source.charCodeAt(index) : 0);
        }
        const digits = new Array(5);
        for (let digit = 4; digit >= 0; digit--) {
            digits[digit] = alphabet[value % 85];
            value = Math.floor(value / 85);
        }
        result[group] = digits.join('');
    }
    return result.join('');
})"""
const WEB_Z85_DECODE := """(function(source, expectedSize, alphabet) {
    if (!source.length || source.length % 5 || expectedSize <= 0 || expectedSize > source.length / 5 * 4) return null;
    const digits = new Int16Array(256); digits.fill(-1);
    for (let i = 0; i < alphabet.length; i++) digits[alphabet.charCodeAt(i)] = i;
    const result = new Uint8Array(expectedSize);
    for (let group = 0; group < source.length / 5; group++) {
        let value = 0;
        for (let digit = 0; digit < 5; digit++) {
            const code = source.charCodeAt(group * 5 + digit);
            if (code > 255 || digits[code] < 0) return null;
            value = value * 85 + digits[code];
        }
        for (let offset = 0; offset < 4; offset++) result[group * 4 + offset] = (value >>> ((3 - offset) * 8)) & 255;
    }
    return result;
})"""
const SEEDED_SCENARIO_DEFINITIONS_KEY := "seeded_scenario_definitions_by_node"
const TOWN_DEFINITIONS_PATH := ["living_world", SEEDED_SCENARIO_DEFINITIONS_KEY]
const SCENARIO_DEFINITION_REF_KEY := "__bth_scenario_definition_ref"
const SCENARIO_DEFINITION_PATCH_KEY := "p"
const PATCH_VALUE_KEY := "v"
const PATCH_DICTIONARY_KEY := "d"
const PATCH_ERASE_KEY := "e"
const ENVIRONMENT_BASE_REF_KEY := "__bth_environment_base_ref"

static var _z85_pairs := PackedInt32Array()
static var _z85_pair_values := PackedInt32Array()
static var _z85_pairs_mutex := Mutex.new()
static var _scenario_definition_cache_mutex := Mutex.new()
static var _scenario_definition_cache: Dictionary = {}
static var _scenario_number_fields: Dictionary = {}
static var debug_storage_byte_limit_override: int = 0
static var debug_force_compression_failure: bool = false


static func encode(runtime_state: Dictionary) -> Dictionary:
	var registry: Dictionary = {}
	var fingerprints: Dictionary = {}
	var encoded_value: Variant = _encode_value(runtime_state, registry, fingerprints, false)
	var encoded: Dictionary = encoded_value as Dictionary if typeof(encoded_value) == TYPE_DICTIONARY else {}
	return _finish_encoding(encoded, registry)


static func begin_snapshot_encoding(snapshot: Dictionary) -> Dictionary:
	var encoded := {}
	return {
		"pending": [_encoding_container(snapshot, encoded)],
		"encoded": encoded,
		"registry": {},
		"fingerprints": {},
	}


static func _encoding_container(source: Variant, target: Variant, split: bool = false, seeded: bool = false) -> Dictionary:
	return {
		"source": source,
		"target": target,
		"keys": source.keys() if source is Dictionary else [],
		"count": source.size(),
		"cursor": 0,
		"split": split,
		"seeded": seeded,
	}


# Roads, schedules and town records are often just a few scalars. Copy
# one short record between budget checks, keeping the normal traversal
# for mutable children, typed dictionaries and exact-number fields.
static func _plain_record(record: Dictionary) -> bool:
	if record.size() > 32 or record.is_typed():
		return false
	for key in record:
		var value: Variant = record[key]
		if typeof(value) > TYPE_STRING or (value is int and _uses_exact_integer_encoding(record, key)):
			return false
	return true


# Preserve native codec ordering across Web yields.
static func advance_snapshot_encoding(job: Dictionary, drain: bool = false) -> Dictionary:
	var pending: Array = job["pending"]
	var registry: Dictionary = job["registry"]
	var fingerprints: Dictionary = job["fingerprints"]
	var started := Time.get_ticks_usec()
	while not pending.is_empty():
		var frame: Dictionary = pending.back()
		var cursor := int(frame["cursor"])
		if cursor == int(frame["count"]):
			pending.pop_back()
			if frame.has("room_ref"):
				# Register in traversal order, after all the fields are owned.
				var room: Dictionary = frame["target"]
				_compact_slot_game_states(room)
				var reference: Dictionary = frame["room_ref"]
				reference.merge(_register_encoded_environment_reference(room, registry, fingerprints, str(frame["source"].get("id", "environment"))))
				if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
					return {}
			continue
		var source: Variant = frame["source"]
		var key: Variant = frame["keys"][cursor] if source is Dictionary else cursor
		var value: Variant = source[key]
		var encoded: Variant
		var split: bool = bool(frame["split"]) or (pending.size() == 1 and key in ["world_map", "town_state", "grand_casino_room_states"])
		var seeded: bool = source is Dictionary and key == SEEDED_SCENARIO_DEFINITIONS_KEY and value is Dictionary
		if value is String or value is bool or value is float or value == null:
			encoded = value
		elif frame.has("room_ref"):
			encoded = _encode_dictionary_child(source, key, value, registry, fingerprints, true)
		elif bool(frame["seeded"]):
			encoded = _encode_seeded_scenario_definition(value)
		elif seeded and split:
			encoded = {}
			pending.append(_encoding_container(value, encoded, true, true))
		elif not seeded and value is Dictionary and not _uses_exact_integer_encoding(source, key) and _looks_like_environment(value):
			# The parent keeps this placeholder private until encoding finishes.
			encoded = {}
			var room_frame := _encoding_container(value, {})
			room_frame["room_ref"] = encoded
			pending.append(room_frame)
		elif split and value is Dictionary and not _uses_exact_integer_encoding(source, key):
			if _plain_record(value):
				encoded = value.duplicate(false)
			else:
				encoded = {}
				pending.append(_encoding_container(value, encoded, true))
		elif split and value is Array and not _uses_exact_integer_encoding(source, key):
			encoded = []
			pending.append(_encoding_container(value, encoded, true))
		else:
			encoded = _encode_dictionary_child(source, key, value, registry, fingerprints, false) if source is Dictionary \
				else _encode_value(value, registry, fingerprints, false)
		var target: Variant = frame["target"]
		if target is Dictionary:
			target[key] = encoded
		else:
			target.append(encoded)
		frame["cursor"] = cursor + 1
		if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
			return {}
	if not job.has("registry_refs"):
		job["registry_refs"] = registry.keys()
		job["registry_cursor"] = 0
		job["registry_bases"] = {}
		if not drain:
			return {}
	var refs: Array = job["registry_refs"]
	var registry_cursor := int(job["registry_cursor"])
	while registry_cursor < refs.size():
		var deadline := 0 if drain else started + WEB_SAVE_ENCODE_BUDGET_USEC
		var progress: Dictionary = job.get_or_add("registry_patch", {})
		if not _compact_environment_registry_entry(registry, refs[registry_cursor], job["registry_bases"], progress, deadline):
			job["registry_cursor"] = registry_cursor
			return {}
		job.erase("registry_patch")
		registry_cursor += 1
		if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
			job["registry_cursor"] = registry_cursor
			return {}
	var result: Dictionary = job["encoded"]
	result[CODEC_KEY] = CODEC_VERSION
	result[REGISTRY_KEY] = registry
	return result


static func _finish_encoding(encoded: Dictionary, registry: Dictionary) -> Dictionary:
	_compact_environment_registry_deltas(registry)
	encoded[CODEC_KEY] = CODEC_VERSION
	encoded[REGISTRY_KEY] = registry
	return encoded


static func decode(saved_state: Dictionary) -> Dictionary:
	return _decode_steps.call(saved_state)


static func decode_in_steps(saved_state: Dictionary, frame_boundary: Signal) -> Dictionary:
	return await _decode_steps(saved_state, frame_boundary)


static func _decode_steps(saved_state: Dictionary, frame_boundary: Signal = Signal()) -> Dictionary:
	if int(saved_state.get(CODEC_KEY, 0)) <= 0:
		var legacy: Variant = _restore_exact_integer_markers(saved_state)
		return legacy as Dictionary if typeof(legacy) == TYPE_DICTIONARY else {}
	var registry_value: Variant = saved_state.get(REGISTRY_KEY, {})
	var registry: Dictionary = _expand_environment_registry_deltas(registry_value as Dictionary) if typeof(registry_value) == TYPE_DICTIONARY else {}
	var root: Dictionary = saved_state.duplicate(false)
	root.erase(CODEC_KEY)
	root.erase(REGISTRY_KEY)
	var decoded_rooms: Dictionary = {}
	if frame_boundary.is_null() or root.has(SCENARIO_DEFINITION_REF_KEY) or root.size() == 1:
		var decoded: Variant = _decode_value(root, registry, decoded_rooms)
		return decoded as Dictionary if typeof(decoded) == TYPE_DICTIONARY else {}
	var decoded_state: Dictionary = {}
	var frame_started := Time.get_ticks_usec()
	for key in root:
		var value: Variant = root[key]
		if key == "town_state":
			decoded_state[key] = await _decode_town_in_steps(value, registry, decoded_rooms, frame_boundary)
		else:
			decoded_state[key] = _decode_value(value, registry, decoded_rooms)
		if Time.get_ticks_usec() - frame_started >= 6000:
			await frame_boundary
			frame_started = Time.get_ticks_usec()
	return decoded_state


static func _decode_town_in_steps(value: Variant, registry: Dictionary, decoded_rooms: Dictionary, frame_boundary: Signal, depth: int = 0) -> Variant:
	if value is not Dictionary or value.has(SCENARIO_DEFINITION_REF_KEY) \
			or (value.size() == 1 and (value.has(ENVIRONMENT_REF_KEY) or value.get(EXACT_INT_KEY) is String)):
		return _decode_value(value, registry, decoded_rooms)
	var result: Dictionary = {}
	var frame_started := Time.get_ticks_usec()
	for key in value:
		if depth < TOWN_DEFINITIONS_PATH.size() and key == TOWN_DEFINITIONS_PATH[depth]:
			result[key] = await _decode_town_in_steps(value[key], registry, decoded_rooms, frame_boundary, depth + 1)
		else:
			result[key] = _decode_value(value[key], registry, decoded_rooms)
		if Time.get_ticks_usec() - frame_started >= 6000:
			await frame_boundary
			frame_started = Time.get_ticks_usec()
	return result


static func _compact_environment_registry_deltas(registry: Dictionary) -> void:
	var previous_by_identity: Dictionary = {}
	for ref_value in registry.keys():
		_compact_environment_registry_entry(registry, ref_value, previous_by_identity)


static func _compact_environment_registry_entry(registry: Dictionary, ref_value: Variant, previous_by_identity: Dictionary, progress: Dictionary = {}, deadline: int = 0) -> bool:
	var ref := str(ref_value)
	var environment_value: Variant = registry.get(ref_value)
	if typeof(environment_value) != TYPE_DICTIONARY:
		return true
	var environment: Dictionary = environment_value
	var identity := str(environment.get("id", "")).strip_edges()
	if identity.is_empty() or not previous_by_identity.has(identity):
		previous_by_identity[identity] = ref
		return true
	var base_ref := str(previous_by_identity.get(identity, ""))
	var base_value: Variant = registry.get(base_ref)
	if typeof(base_value) != TYPE_DICTIONARY:
		return true
	# Comparing a second copy of the current room walks its whole graph,
	# including unchanged fields that may carry exact integers or signed zero.
	if not _advance_patch_fields(environment, base_value, progress, deadline):
		return false
	var patch: Variant = _finish_dictionary_patch(environment, base_value, progress["changed"])
	if patch == null:
		registry[ref_value] = {ENVIRONMENT_BASE_REF_KEY: base_ref}
		return true
	var delta := {ENVIRONMENT_BASE_REF_KEY: base_ref, SCENARIO_DEFINITION_PATCH_KEY: patch}
	if _delta_is_smaller(delta, environment):
		registry[ref_value] = delta
	return true


# Replaced values and their field names occur on both sides. Count only
# the extra {"v":...} or {"d":...} around each change. Ignoring unchanged
# fields inside nested dictionaries gives an upper bound on the extra cost.
static func _patch_overhead(patch: Dictionary) -> int:
	var overhead := 6
	if patch.has(PATCH_ERASE_KEY):
		overhead += 5 + JSON.stringify(patch[PATCH_ERASE_KEY], "", false).length()
	if patch.has(PATCH_DICTIONARY_KEY):
		for child in patch[PATCH_DICTIONARY_KEY].values():
			overhead += _patch_overhead(child)
	return overhead


static func _delta_is_smaller(delta: Dictionary, environment: Dictionary) -> bool:
	var patch: Dictionary = delta[SCENARIO_DEFINITION_PATCH_KEY]
	var changed: Dictionary = patch.get(PATCH_DICTIONARY_KEY, {})
	var header := {ENVIRONMENT_BASE_REF_KEY: delta[ENVIRONMENT_BASE_REF_KEY], SCENARIO_DEFINITION_PATCH_KEY: 0}
	var extra := JSON.stringify(header, "", false).length() - 1 + _patch_overhead(patch)
	for key in environment:
		if changed.has(key):
			continue
		extra -= JSON.stringify({key: environment[key]}, "", false).length() - 1
		if extra < 0:
			return true
	# Measure close calls exactly, keeping the full room on a tie.
	var limit := JSON.stringify(delta, "", false).length()
	# Count the opening brace once. Each field contributes its key, value
	# and a comma or closing brace. Stop once the full room is larger.
	var length := 1
	for key in environment:
		length += JSON.stringify({key: environment[key]}, "", false).length() - 1
		if length > limit:
			return true
	return false


static func _expand_environment_registry_deltas(source: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for ref_value in source.keys():
		var value: Variant = source.get(ref_value)
		if typeof(value) != TYPE_DICTIONARY or not (value as Dictionary).has(ENVIRONMENT_BASE_REF_KEY):
			result[ref_value] = value
			continue
		var entry: Dictionary = value
		var base_ref := str(entry.get(ENVIRONMENT_BASE_REF_KEY, ""))
		var base_value: Variant = result.get(base_ref)
		if typeof(base_value) != TYPE_DICTIONARY:
			return {}
		result[ref_value] = _apply_dictionary_patch(base_value, entry.get(SCENARIO_DEFINITION_PATCH_KEY, {})) if entry.has(SCENARIO_DEFINITION_PATCH_KEY) else base_value
	return result


# The save envelope remains JSON and the codec schema remains unchanged.
static func pack_for_storage(encoded_state: Dictionary, source_check: Thread = null) -> Dictionary:
	# Preserve exact physics floats and signed zero.
	var storage_limit := _storage_write_limit()
	var source := StorageNumericJsonScript.stringify_utf8(encoded_state, storage_limit)
	var compressed := _compress_storage_source(source, storage_limit)
	if not compressed.get("ok", false):
		return compressed
	# A synchronous desktop save can check the JSON while the envelope
	# is encoded and written. Only successful packs can start a check.
	if source_check != null:
		source_check.start(_checked_json_source.bind(source))
	return _storage_pack_result(source, compressed["data"], _z85_encode(compressed["data"]))


static func begin_storage_pack(encoded_state: Dictionary) -> Dictionary:
	return {"encoded": encoded_state, "limit": _storage_write_limit(), "phase": "serialize"}


# The root and room registry have string keys. Sorting each once and
# joining its members preserves the native serializer's canonical bytes.
static func _serialize_snapshot(job: Dictionary, drain: bool, started: int = -1) -> String:
	var encoded: Dictionary = job["encoded"]
	if not job.has("keys"):
		var sorted_keys := encoded.keys()
		for key in sorted_keys:
			if key is not String:
				return JSON.stringify(encoded, "", true, true)
		sorted_keys.sort()
		job["keys"] = sorted_keys
		job["members"] = PackedStringArray()
	var keys: Array = job["keys"]
	var members: PackedStringArray = job["members"]
	var root := started < 0
	if root:
		started = Time.get_ticks_usec()
	while members.size() < keys.size():
		var key: String = keys[members.size()]
		var text: String
		if root and key == REGISTRY_KEY and encoded[key] is Dictionary:
			# Resume inside the registry on the same budget as the root.
			var rooms: Dictionary = job.get_or_add("rooms", {"encoded": encoded[key]})
			if not rooms.has("start"):
				# Leave the opening root brace, prior members and registry prefix in place.
				var offset := 1 + JSON.stringify(key).length() + 2
				for member in members:
					offset += member.length() + 1
				rooms["start"] = offset
			text = _serialize_snapshot(rooms, drain, started)
			if text.is_empty():
				return ""
			if rooms.has("room_offsets"):
				job["room_offsets"] = rooms["room_offsets"]
			job.erase("rooms")
		else:
			text = JSON.stringify(encoded[key], "", true, true)
		members.append(JSON.stringify(key) + ":" + text)
		if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
			return ""
	if not root and not drain and not members.is_empty():
		# Record character offsets only for this write. The last offset
		# points just past the registry's closing brace.
		var offset: int = job["start"]
		var offsets := PackedInt32Array([offset])
		for member in members:
			offset += member.length() + 1
			offsets.append(offset)
		job["room_offsets"] = offsets
	job.erase("keys")
	job.erase("members")
	return "{" + ",".join(members) + "}"


# Signed-zero recovery shares the codec deadline.
static func advance_storage_pack(job: Dictionary, drain: bool = false) -> Dictionary:
	while true:
		match str(job["phase"]):
			"serialize":
				var json := _serialize_snapshot(job, drain)
				if json.is_empty():
					return {}
				var source := json.to_utf8_buffer()
				job["source"] = source
				job["remaining"] = json.length() + 1
				job["pending"] = [job["encoded"]] if source.size() <= int(job["limit"]) else []
				job["phase"] = "signed_zero"
			"signed_zero":
				var pending: Array = job["pending"]
				var started := Time.get_ticks_usec()
				while not pending.is_empty() and int(job["remaining"]) > 0:
					var count := int(job["remaining"]) if drain else mini(256, int(job["remaining"]))
					if StorageNumericJsonScript.scan_for_negative_zero(pending, count):
						job["phase"] = "repair_signed_zero"
						break
					job["remaining"] -= count
					if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
						return {}
				if job["phase"] == "signed_zero":
					job["phase"] = "compress"
			"repair_signed_zero":
				job.erase("room_offsets") # Rewriting the numbers moves the boundaries.
				var source: PackedByteArray = job["source"]
				job["source"] = StorageNumericJsonScript._stringify_with_negative_zero(job["encoded"], source.get_string_from_utf8()).to_utf8_buffer()
				job["phase"] = "compress"
			"compress":
				job.erase("encoded")
				job.erase("pending")
				var compressed := _compress_storage_source(job["source"], int(job["limit"]))
				if not compressed.get("ok", false):
					return compressed
				job["compressed"] = compressed["data"]
				job["parts"] = PackedStringArray()
				job["phase"] = "encode"
			"encode":
				var source: PackedByteArray = job["compressed"]
				var parts: PackedStringArray = job["parts"]
				var started := Time.get_ticks_usec()
				var offset := parts.size() * WEB_Z85_PART_BYTES
				while offset < source.size():
					var end := source.size() if drain else mini(offset + WEB_Z85_PART_BYTES, source.size())
					parts.append(_z85_encode(source.slice(offset, end)))
					offset = end
					if not drain and Time.get_ticks_usec() - started >= WEB_SAVE_ENCODE_BUDGET_USEC:
						return {}
				job["data"] = "".join(parts)
				job.erase("parts")
				job["phase"] = "hash"
			"hash":
				return _storage_pack_result(job["source"], job["compressed"], job["data"])
		if not drain:
			return {}
	return {}


static func _storage_write_limit() -> int:
	return debug_storage_byte_limit_override if not PersistencePathsScript.distribution_build() and debug_storage_byte_limit_override > 0 else MAX_STORAGE_BYTES


static func _compress_storage_source(source: PackedByteArray, storage_limit: int) -> Dictionary:
	if source.is_empty():
		return {"ok": false, "error": ERR_INVALID_DATA, "error_code": PACK_ERROR_EMPTY, "packed": {}}
	if source.size() > storage_limit:
		return {"ok": false, "error": ERR_OUT_OF_MEMORY, "error_code": PACK_ERROR_TOO_LARGE, "packed": {}, "uncompressed_bytes": source.size(), "storage_limit_bytes": storage_limit}
	if not PersistencePathsScript.distribution_build() and debug_force_compression_failure:
		return {"ok": false, "error": ERR_CANT_CREATE, "error_code": PACK_ERROR_COMPRESSION, "packed": {}}
	var compressed := source.compress(FileAccess.COMPRESSION_ZSTD)
	if compressed.is_empty():
		return {"ok": false, "error": ERR_CANT_CREATE, "error_code": PACK_ERROR_COMPRESSION, "packed": {}}
	return {"ok": true, "data": compressed}


static func _storage_pack_result(source: PackedByteArray, compressed: PackedByteArray, encoded: String) -> Dictionary:
	return {"ok": true, "error": OK, "error_code": "", "packed": {
		STORAGE_MARKER_KEY: STORAGE_FORMAT,
		STORAGE_DATA_KEY: encoded,
		STORAGE_HASH_KEY: _sha256(source),
		STORAGE_SIZE_KEY: source.size(),
		STORAGE_COMPRESSED_SIZE_KEY: compressed.size(),
	}}


static func storage_envelope_valid(value: Dictionary) -> bool:
	if not value.has(STORAGE_MARKER_KEY):
		return true
	if value.size() != 5 or str(value.get(STORAGE_MARKER_KEY, "")) != STORAGE_FORMAT:
		return false
	var expected_size := int(value.get(STORAGE_SIZE_KEY, 0))
	var compressed_size := int(value.get(STORAGE_COMPRESSED_SIZE_KEY, 0))
	var expected_hash := str(value.get(STORAGE_HASH_KEY, ""))
	var encoded_data := str(value.get(STORAGE_DATA_KEY, ""))
	return expected_size > 0 and expected_size <= MAX_STORAGE_BYTES \
		and compressed_size > 0 and compressed_size <= MAX_STORAGE_BYTES \
		and encoded_data.length() == int(ceil(float(compressed_size) / 4.0)) * 5 \
		and expected_hash.length() == 64


static func unpack_from_storage_in_steps(stored_state: Dictionary, frame_boundary: Signal) -> Dictionary:
	return await _unpack_from_storage_steps(stored_state, true, frame_boundary)


static func _unpack_from_storage_steps(stored_state: Dictionary, preserve_legacy_authority_integers: bool, frame_boundary: Signal = Signal()) -> Dictionary:
	if not stored_state.has(STORAGE_MARKER_KEY):
		return stored_state.duplicate(true)
	var source := _validated_storage_source(stored_state)
	if source.is_empty():
		return {}
	var json_text := source.get_string_from_utf8()
	if preserve_legacy_authority_integers:
		json_text = preserve_blackjack_ledger_integer_tokens(json_text)
	if not frame_boundary.is_null():
		await frame_boundary
	var parsed := await StorageNumericJsonScript.parse_in_steps(json_text, frame_boundary, REGISTRY_KEY)
	if int(parsed.error) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
		return {}
	return parsed.data as Dictionary


static func _checked_json_source(source: PackedByteArray) -> PackedByteArray:
	return source if _json_content_roots_valid(source.get_string_from_utf8()) else PackedByteArray()


static func storage_contents_valid(stored_state: Dictionary, source_check: Thread = null) -> bool:
	if not stored_state.has(STORAGE_MARKER_KEY):
		return _required_content_roots(stored_state)
	var source := _validated_storage_source(stored_state)
	if source.is_empty():
		return false
	# Still decode and verify the file. Only the identical JSON can reuse
	# the worker's parse. A different generation needs its own check.
	if source_check != null and source_check.is_started() and source_check.wait_to_finish() == source:
		return true
	return _json_content_roots_valid(source.get_string_from_utf8())


static func _json_content_roots_valid(json_text: String) -> bool:
	var json := JSON.new()
	return json.parse(json_text) == OK and typeof(json.data) == TYPE_DICTIONARY and _required_content_roots(json.data)


static func _required_content_roots(value: Dictionary) -> bool:
	return value.has_all(["seed_text", "rng_state", "current_environment", "challenge_config", "bankroll"])


static func _validated_storage_source(stored_state: Dictionary) -> PackedByteArray:
	var compressed := _validated_storage_compressed(stored_state)
	var source := _decompress_storage_source(compressed, int(stored_state.get(STORAGE_SIZE_KEY, 0)))
	if source.is_empty() or not _storage_source_hash_matches(source, stored_state):
		return PackedByteArray()
	return source


static func _validated_storage_compressed(stored_state: Dictionary) -> PackedByteArray:
	if not storage_envelope_valid(stored_state):
		return PackedByteArray()
	return _z85_decode(
		str(stored_state.get(STORAGE_DATA_KEY, "")),
		int(stored_state.get(STORAGE_COMPRESSED_SIZE_KEY, 0))
	)


static func _decompress_storage_source(compressed: PackedByteArray, expected_size: int) -> PackedByteArray:
	if compressed.is_empty():
		return PackedByteArray()
	var source := compressed.decompress(expected_size, FileAccess.COMPRESSION_ZSTD)
	return source if source.size() == expected_size else PackedByteArray()


static func _storage_source_hash_matches(source: PackedByteArray, stored_state: Dictionary) -> bool:
	return _sha256(source) == str(stored_state.get(STORAGE_HASH_KEY, ""))


# Restore integer types before validating the ledger.
static func preserve_blackjack_ledger_integer_tokens(json_text: String) -> String:
	var marker := '"%s"' % BLACKJACK_LEDGER_KEY
	var ranges: Array[Dictionary] = []
	var offset := 0
	while offset < json_text.length():
		var key_at := json_text.find(marker, offset)
		if key_at < 0:
			break
		var value_at := key_at + marker.length()
		while value_at < json_text.length() and json_text[value_at] in [" ", "\t", "\r", "\n"]:
			value_at += 1
		if value_at >= json_text.length() or json_text[value_at] != ":":
			offset = value_at
			continue
		value_at += 1
		while value_at < json_text.length() and json_text[value_at] in [" ", "\t", "\r", "\n"]:
			value_at += 1
		if value_at >= json_text.length() or json_text[value_at] != "{":
			offset = value_at
			continue
		var end_at := _json_object_end(json_text, value_at)
		if end_at < 0:
			return json_text
		ranges.append({"start": value_at, "end": end_at})
		offset = end_at
	for range_index in range(ranges.size() - 1, -1, -1):
		var span: Dictionary = ranges[range_index]
		var start_at := int(span.get("start", 0))
		var end_at := int(span.get("end", 0))
		json_text = json_text.substr(0, start_at) \
			+ _json_wrap_integer_literals(json_text.substr(start_at, end_at - start_at)) \
			+ json_text.substr(end_at)
	return json_text


static func _json_object_end(json_text: String, start_at: int) -> int:
	var depth := 0
	var inside_string := false
	var escaped := false
	for index in range(start_at, json_text.length()):
		var character := json_text[index]
		if inside_string:
			if escaped:
				escaped = false
			elif character == "\\":
				escaped = true
			elif character == '"':
				inside_string = false
		elif character == '"':
			inside_string = true
		elif character == "{":
			depth += 1
		elif character == "}":
			depth -= 1
			if depth == 0:
				return index + 1
	return -1


static func _json_wrap_integer_literals(json_text: String) -> String:
	var pieces: Array[String] = []
	var copy_from := 0
	var index := 0
	var inside_string := false
	var escaped := false
	while index < json_text.length():
		var character := json_text[index]
		if inside_string:
			if escaped:
				escaped = false
			elif character == "\\":
				escaped = true
			elif character == '"':
				inside_string = false
			index += 1
			continue
		if character == '"':
			inside_string = true
			index += 1
			continue
		if character != "-" and not character in "0123456789":
			index += 1
			continue
		var number_end := index + 1
		while number_end < json_text.length() and json_text[number_end] in "0123456789+-.eE":
			number_end += 1
		var token := json_text.substr(index, number_end - index)
		if token.is_valid_int():
			pieces.append(json_text.substr(copy_from, index - copy_from))
			pieces.append('{"%s":"%s"}' % [EXACT_INT_KEY, token])
			copy_from = number_end
		index = number_end
	pieces.append(json_text.substr(copy_from))
	return "".join(pieces)


static func _sha256(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		return ""
	context.update(bytes)
	return context.finish().hex_encode()


static func _z85_encode(source: PackedByteArray) -> String:
	if source.is_empty():
		return ""
	if OS.has_feature("web") and Thread.is_main_thread():
		var fast: Variant = JavaScriptBridge.eval(WEB_Z85_ENCODE + "(" + JSON.stringify(Marshalls.raw_to_base64(source)) + "," + JSON.stringify(Z85_ALPHABET) + ")")
		if typeof(fast) == TYPE_STRING and (fast as String).length() == int(ceil(float(source.size()) / 4.0)) * 5:
			return fast as String
	return _z85_encode_gdscript(source)


static func _z85_digit_pairs() -> PackedInt32Array:
	# The Web bridge normally never needs this table. The first native
	# save can come from either the game thread or an autosave worker.
	_z85_pairs_mutex.lock()
	if _z85_pairs.is_empty():
		var alphabet := Z85_ALPHABET.to_ascii_buffer()
		for first in alphabet:
			for second in alphabet:
				_z85_pairs.append(first | (second << 8))
	_z85_pairs_mutex.unlock()
	return _z85_pairs


static func _z85_encode_gdscript(source: PackedByteArray) -> String:
	if source.is_empty():
		return ""
	var alphabet := Z85_ALPHABET.to_ascii_buffer()
	var pairs := _z85_digit_pairs()
	const PAIR_BASE := 85 * 85
	var group_count := int(ceil(float(source.size()) / 4.0))
	var encoded := PackedByteArray()
	encoded.resize(group_count * 5)
	# Convert bounded blocks to native words without changing the save buffer.
	var out := 0
	for start in range(0, source.size(), WEB_Z85_PART_BYTES):
		var block := source.slice(start, start + WEB_Z85_PART_BYTES)
		while block.size() % 4 != 0:
			block.append(0)
		block.bswap32()
		for offset in range(0, block.size(), 4):
			var value := block.decode_u32(offset)
			# Pack the last four characters as one little-endian word.
			var tail := pairs[value % PAIR_BASE]
			value /= PAIR_BASE
			encoded[out] = alphabet[value / PAIR_BASE]
			encoded.encode_u32(out + 1, pairs[value % PAIR_BASE] | (tail << 16))
			out += 5
	return encoded.get_string_from_ascii()


static func _z85_decode(encoded_text: String, expected_size: int) -> PackedByteArray:
	if OS.has_feature("web") and Thread.is_main_thread():
		var fast: Variant = JavaScriptBridge.eval(WEB_Z85_DECODE + "(" + JSON.stringify(encoded_text) + "," + str(expected_size) + "," + JSON.stringify(Z85_ALPHABET) + ")")
		if typeof(fast) == TYPE_PACKED_BYTE_ARRAY and (fast as PackedByteArray).size() == expected_size:
			return fast as PackedByteArray
	return _z85_decode_gdscript(encoded_text, expected_size)


static func _z85_decode_pairs() -> PackedInt32Array:
	var pairs := _z85_digit_pairs()
	_z85_pairs_mutex.lock()
	if _z85_pair_values.is_empty():
		# Indexed by the two input bytes. Reject pairs outside the alphabet.
		_z85_pair_values.resize(65536)
		_z85_pair_values.fill(-1)
		for value in pairs.size():
			_z85_pair_values[pairs[value]] = value
	_z85_pairs_mutex.unlock()
	return _z85_pair_values


static func _z85_decode_gdscript(encoded_text: String, expected_size: int) -> PackedByteArray:
	var encoded := encoded_text.to_ascii_buffer()
	if encoded.is_empty() or encoded.size() % 5 != 0 or expected_size <= 0:
		return PackedByteArray()
	var alphabet := Z85_ALPHABET.to_ascii_buffer()
	var digit_by_byte := PackedInt32Array()
	digit_by_byte.resize(256)
	digit_by_byte.fill(-1)
	for alphabet_index in range(alphabet.size()):
		digit_by_byte[alphabet[alphabet_index]] = alphabet_index
	var pairs := _z85_decode_pairs()
	const PAIR_BASE := 85 * 85
	var decoded := PackedByteArray()
	decoded.resize((encoded.size() / 5) * 4)
	for group in range(encoded.size() / 5):
		var start := group * 5
		var a := digit_by_byte[encoded[start]]
		var bc := pairs[encoded.decode_u16(start + 1)]
		var de := pairs[encoded.decode_u16(start + 3)]
		if (a | bc | de) < 0:
			return PackedByteArray()
		var value := (a * PAIR_BASE + bc) * PAIR_BASE + de
		decoded.encode_u32(group * 4, value & 0xffffffff)
	if expected_size > decoded.size():
		return PackedByteArray()
	# Convert all words to Z85's big-endian order before dropping any padding.
	decoded.bswap32()
	decoded.resize(expected_size)
	return decoded


static func _encode_value(value: Variant, registry: Dictionary, fingerprints: Dictionary, inside_environment: bool) -> Variant:
	if typeof(value) == TYPE_OBJECT and value != null and value.get_script() == PersistentEnvironmentProjectionScript:
		return value.encode_into(registry, fingerprints)
	if typeof(value) == TYPE_DICTIONARY:
		var source: Dictionary = value
		if not inside_environment and _looks_like_environment(source):
			return _encode_environment_reference(source, registry, fingerprints)
		var encoded_dict: Dictionary = {}
		# Exact integer fields need their key. Text, flags, floats and
		# null pass through both encoders unchanged.
		for key_value in source:
			var child: Variant = source[key_value]
			if child is String or child is bool or child is float or child == null:
				encoded_dict[key_value] = child
			else:
				encoded_dict[key_value] = _encode_dictionary_child(source, key_value, child, registry, fingerprints, inside_environment)
		return encoded_dict
	if typeof(value) == TYPE_ARRAY:
		var source_array: Array = value
		var encoded_array: Array = []
		for child in source_array:
			encoded_array.append(child if typeof(child) <= TYPE_STRING else _encode_value(child, registry, fingerprints, inside_environment))
		return encoded_array
	if typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		return value.duplicate()
	return value


static func _encode_dictionary_child(source: Dictionary, key_value: Variant, child: Variant, registry: Dictionary, fingerprints: Dictionary, inside_environment: bool) -> Variant:
	var key := str(key_value)
	if key == SEEDED_SCENARIO_DEFINITIONS_KEY and child is Dictionary:
		return _encode_seeded_scenario_definitions(child)
	if _uses_exact_integer_encoding(source, key):
		return _encode_exact_integers(child)
	return child if child is int else _encode_value(child, registry, fingerprints, inside_environment)


static func _uses_exact_integer_encoding(source: Variant, key_value: Variant) -> bool:
	if source is not Dictionary:
		return false
	var key := str(key_value)
	var crew_encounters: bool = key == "encounters" and source.has("recruitment_schema_version")
	return key.begins_with("scenario_") or key in EXACT_INTEGER_ROOT_KEYS or key == BLACKJACK_LEDGER_KEY or crew_encounters


static func _owned_encoded_leaf(value: Variant) -> Variant:
	# The encoded generation may outlive this frame, so own these mutable buffers as well.
	match typeof(value):
		TYPE_DICTIONARY:
			var owned: Dictionary = {}
			for key in value:
				owned[key] = _owned_encoded_leaf(value[key])
			return owned
		TYPE_ARRAY:
			var owned: Array = []
			for entry in value:
				owned.append(_owned_encoded_leaf(entry))
			return owned
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			return value.duplicate()
	return value


static func _encode_environment_reference(environment: Dictionary, registry: Dictionary, fingerprints: Dictionary) -> Dictionary:
	var encoded_value: Variant = _encode_value(environment, registry, fingerprints, true)
	var encoded: Dictionary = encoded_value as Dictionary if typeof(encoded_value) == TYPE_DICTIONARY else {}
	_compact_slot_game_states(encoded)
	return _register_encoded_environment_reference(encoded, registry, fingerprints, str(environment.get("id", "environment")))


static func _register_encoded_environment_reference(encoded: Dictionary, registry: Dictionary, fingerprints: Dictionary, environment_id: String, fingerprint: String = "") -> Dictionary:
	if fingerprint.is_empty():
		fingerprint = str(hash(encoded))
	var candidate_refs: Array = fingerprints.get(fingerprint, []) if typeof(fingerprints.get(fingerprint, [])) == TYPE_ARRAY else []
	for candidate_ref_value in candidate_refs:
		var candidate_ref := str(candidate_ref_value)
		if registry.get(candidate_ref, {}) == encoded and _storage_numeric_refinement(registry.get(candidate_ref, {}), encoded):
			return {ENVIRONMENT_REF_KEY: candidate_ref}
	var base_ref := environment_id.strip_edges()
	if base_ref.is_empty():
		base_ref = "environment"
	var ref := base_ref
	var suffix := 2
	while registry.has(ref):
		ref = "%s#%d" % [base_ref, suffix]
		suffix += 1
	registry[ref] = encoded
	candidate_refs.append(ref)
	fingerprints[fingerprint] = candidate_refs
	return {ENVIRONMENT_REF_KEY: ref}


static func _compact_slot_game_states(environment: Dictionary) -> void:
	var states_value: Variant = environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		return
	var states: Dictionary = states_value
	# Both encoders have already detached the room and every machine.
	for key_value in states:
		var state_key := str(key_value)
		var machine_value: Variant = states.get(key_value)
		if (state_key != "slot" and not state_key.begins_with("slot:")) or typeof(machine_value) != TYPE_DICTIONARY:
			continue
		var machine: Dictionary = machine_value
		if not machine.has("format_id") or not machine.has("type_id"):
			continue
		for key in SLOT_DEFINITION_KEYS:
			machine.erase(key)
		for key in SLOT_DUPLICATE_PRESENTATION_KEYS:
			machine.erase(key)
		machine["schema_version"] = maxi(2, int(machine.get("schema_version", 2)))
	environment["game_states"] = states


static func _decode_value(value: Variant, registry: Dictionary, decoded_rooms: Dictionary) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		var source: Dictionary = value
		if source.has(SCENARIO_DEFINITION_REF_KEY):
			return _decode_seeded_scenario_definition(source)
		if source.size() == 1 and typeof(source.get(EXACT_INT_KEY)) == TYPE_STRING:
			return int(str(source.get(EXACT_INT_KEY, "0")))
		if source.size() == 1 and source.has(ENVIRONMENT_REF_KEY):
			var ref := str(source.get(ENVIRONMENT_REF_KEY, ""))
			if not decoded_rooms.has(ref):
				var stored: Variant = registry.get(ref, {})
				var room: Variant = _decode_value(stored, registry, decoded_rooms) if typeof(stored) == TYPE_DICTIONARY else {}
				decoded_rooms[ref] = room
				return room
			var decoded: Variant = decoded_rooms[ref]
			return decoded.duplicate(true) if decoded is Dictionary or decoded is Array else decoded
		var result: Dictionary = {}
		for key in source:
			var child: Variant = source[key]
			result[key] = _decode_value(child, registry, decoded_rooms) if child is Dictionary or child is Array else child
		return result
	if typeof(value) == TYPE_ARRAY:
		var result: Array = []
		for child in value as Array:
			result.append(_decode_value(child, registry, decoded_rooms) if child is Dictionary or child is Array else child)
		return result
	return value


static func _restore_exact_integer_markers(value: Variant) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		var source: Dictionary = value
		if source.size() == 1 and typeof(source.get(EXACT_INT_KEY)) == TYPE_STRING:
			return int(str(source.get(EXACT_INT_KEY, "0")))
		var restored: Dictionary = {}
		for key in source.keys():
			restored[key] = _restore_exact_integer_markers(source.get(key))
		return restored
	if typeof(value) == TYPE_ARRAY:
		var restored_array: Array = []
		for item in value as Array:
			restored_array.append(_restore_exact_integer_markers(item))
		return restored_array
	return value


static func _encode_seeded_scenario_definitions(source: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for node_id in source:
		result[node_id] = _encode_seeded_scenario_definition(source[node_id])
	return result


static func _encode_seeded_scenario_definition(definition: Variant) -> Variant:
	if definition is not Dictionary:
		return _owned_encoded_leaf(definition)
	var scenario_id := str(definition.get("id", "")).strip_edges()
	var catalog_definition := _catalog_scenario_definition(scenario_id)
	if scenario_id.is_empty() or catalog_definition.is_empty():
		return _encode_exact_integers(definition)
	var entry := {SCENARIO_DEFINITION_REF_KEY: scenario_id}
	if definition == catalog_definition and _catalog_numbers_match(scenario_id, definition, catalog_definition):
		return entry
	var patch: Variant = _dictionary_patch(definition, catalog_definition)
	if patch != null:
		entry[SCENARIO_DEFINITION_PATCH_KEY] = _encode_exact_integers(patch)
	return entry


# Native equality has matched the whole definition. Only numeric fields
# can still differ for storage, including integers and signed zero.
# Index the immutable catalog on first use, never the run or its patches.
static func _catalog_numbers_match(scenario_id: String, definition: Dictionary, catalog: Dictionary) -> bool:
	_scenario_definition_cache_mutex.lock()
	if not _scenario_number_fields.has(scenario_id):
		_scenario_number_fields[scenario_id] = _number_fields(catalog, 0)
	var fields: Dictionary = _scenario_number_fields[scenario_id]
	_scenario_definition_cache_mutex.unlock()
	return _numbers_match(definition, fields)


static func _number_fields(source: Variant, depth: int) -> Dictionary:
	var fields := {}
	if depth > NATIVE_EQUALITY_MAX_RECURSION:
		return fields
	for key in source if source is Dictionary else source.size():
		var child: Variant = source[key]
		if child is String:
			continue
		if child is Dictionary or child is Array:
			if child.is_empty():
				continue
			var nested := _number_fields(child, depth + 2)
			if not nested.is_empty():
				fields[key] = nested
		elif child is int or child is float or child is PackedFloat32Array or child is PackedFloat64Array:
			fields[key] = child
	return fields


static func _numbers_match(value: Variant, fields: Dictionary) -> bool:
	for key in fields:
		var expected: Variant = fields[key]
		if expected is Dictionary:
			if not _numbers_match(value[key], expected):
				return false
		elif not _storage_numeric_refinement(value[key], expected):
			return false
	return true


static func _decode_seeded_scenario_definition(entry: Dictionary) -> Dictionary:
	var scenario_id := str(entry.get(SCENARIO_DEFINITION_REF_KEY, "")).strip_edges()
	var definition := _catalog_scenario_definition(scenario_id).duplicate(true)
	if definition.is_empty():
		return {}
	if entry.has(SCENARIO_DEFINITION_PATCH_KEY):
		var decoded_patch: Variant = _decode_value(entry.get(SCENARIO_DEFINITION_PATCH_KEY), {}, {})
		var patched: Variant = _apply_dictionary_patch(definition, decoded_patch)
		return patched as Dictionary if typeof(patched) == TYPE_DICTIONARY else {}
	return definition


static func _catalog_scenario_definition(scenario_id: String) -> Dictionary:
	if scenario_id.is_empty():
		return {}
	_scenario_definition_cache_mutex.lock()
	if not _scenario_definition_cache.has(scenario_id):
		_scenario_definition_cache[scenario_id] = ScenarioSequenceCatalogScript.save_definition(scenario_id)
	var value: Variant = _scenario_definition_cache.get(scenario_id, {})
	_scenario_definition_cache_mutex.unlock()
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _dictionary_patch(source: Variant, base: Variant) -> Variant:
	if source == base and _storage_numeric_refinement(source, base):
		return null
	if typeof(source) != TYPE_DICTIONARY or typeof(base) != TYPE_DICTIONARY:
		return {PATCH_VALUE_KEY: source}
	var changed := {}
	for key in source:
		_patch_field(source, base, key, changed)
	return _finish_dictionary_patch(source, base, changed)


static func _advance_patch_fields(source: Dictionary, base: Dictionary, progress: Dictionary, deadline: int) -> bool:
	if progress.is_empty():
		progress["keys"] = source.keys()
		progress["cursor"] = 0
		progress["changed"] = {}
	var keys: Array = progress["keys"]
	for index in range(int(progress["cursor"]), keys.size()):
		_patch_field(source, base, keys[index], progress["changed"])
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			progress["cursor"] = index + 1
			return false
	return true


static func _patch_field(source: Dictionary, base: Dictionary, key: Variant, changed: Dictionary) -> void:
	var patch: Variant = _dictionary_patch(source[key], base[key]) if base.has(key) else {PATCH_VALUE_KEY: source[key]}
	if patch != null:
		changed[key] = patch


static func _finish_dictionary_patch(source_dict: Dictionary, base_dict: Dictionary, changed: Dictionary) -> Variant:
	var erased: Array = []
	for key_value in base_dict.keys():
		if not source_dict.has(key_value):
			erased.append(key_value)
	if changed.is_empty() and erased.is_empty():
		return null
	var result: Dictionary = {}
	if not changed.is_empty():
		result[PATCH_DICTIONARY_KEY] = changed
	if not erased.is_empty():
		result[PATCH_ERASE_KEY] = erased
	return result


static func _apply_dictionary_patch(base: Variant, patch: Variant) -> Variant:
	if typeof(patch) != TYPE_DICTIONARY:
		return base
	var patch_dict: Dictionary = patch
	if patch_dict.has(PATCH_VALUE_KEY):
		return patch_dict.get(PATCH_VALUE_KEY)
	if typeof(base) != TYPE_DICTIONARY:
		return base
	# Registry entries are read only until decode builds each room. Scenario
	# definitions arrive as private copies. Only patched dictionaries change.
	var result := (base as Dictionary).duplicate(false)
	var changed_value: Variant = patch_dict.get(PATCH_DICTIONARY_KEY, {})
	if typeof(changed_value) == TYPE_DICTIONARY:
		for key_value in (changed_value as Dictionary).keys():
			result[key_value] = _apply_dictionary_patch(result.get(key_value), (changed_value as Dictionary).get(key_value))
	var erased_value: Variant = patch_dict.get(PATCH_ERASE_KEY, [])
	if typeof(erased_value) == TYPE_ARRAY:
		for key_value in erased_value as Array:
			result.erase(key_value)
	return result


# JSON has one numeric type and otherwise changes every persisted integer into a float.
static func _encode_exact_integers(value: Variant) -> Variant:
	if typeof(value) == TYPE_INT:
		return {EXACT_INT_KEY: str(value)}
	if typeof(value) == TYPE_DICTIONARY:
		var result: Dictionary = {}
		for key in value:
			var child: Variant = value[key]
			result[key] = child if child is String or child is bool or child is float or child == null else _encode_exact_integers(child)
		return result
	if typeof(value) == TYPE_ARRAY:
		var result: Array = []
		for child in value as Array:
			result.append(child if child is String or child is bool or child is float or child == null else _encode_exact_integers(child))
		return result
	if typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		return value.duplicate()
	return value


static func _looks_like_environment(value: Dictionary) -> bool:
	return value.has("id") and value.has("game_states") and (value.has("archetype_id") or value.has("kind"))


# Native equality already matched the structure. Check the numeric distinctions
# it ignores, stopping at the same nesting limit as the equality check.
static func _storage_numeric_refinement(left: Variant, right: Variant, depth: int = 0) -> bool:
	var kind := typeof(left)
	var other := typeof(right)
	if kind != other:
		return not (kind in [TYPE_INT, TYPE_FLOAT] and other in [TYPE_INT, TYPE_FLOAT])
	if kind == TYPE_FLOAT:
		return left != 0.0 or right != 0.0 or StorageNumericJsonScript._bits(left) == StorageNumericJsonScript._bits(right)
	if kind == TYPE_DICTIONARY or kind == TYPE_ARRAY:
		if is_same(left, right) or depth > NATIVE_EQUALITY_MAX_RECURSION:
			return true
		if kind == TYPE_DICTIONARY:
			# Most fields in a scenario are text. Equal strings have no
			# numeric distinctions to check in the other tree.
			for key in left:
				var child: Variant = left[key]
				if child is not String and not _storage_numeric_refinement(child, right.get(key), depth + 2):
					return false
		else:
			for index in range(left.size()):
				var child: Variant = left[index]
				if child is not String and not _storage_numeric_refinement(child, right[index], depth + 2):
					return false
	elif kind == TYPE_PACKED_FLOAT32_ARRAY or kind == TYPE_PACKED_FLOAT64_ARRAY:
		for index in range(left.size()):
			if left[index] == 0.0 and right[index] == 0.0 and StorageNumericJsonScript._bits(left[index]) != StorageNumericJsonScript._bits(right[index]):
				return false
	return true
