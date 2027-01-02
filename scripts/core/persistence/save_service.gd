class_name SaveService
extends RefCounted


const SAVE_DIR := "user://saves"
const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")
const SAVE_SCHEMA := "beat_the_house.foundation_run"
const SAVE_VERSION := 2
const RunSaveCodecScript := preload("res://scripts/core/persistence/run_save_codec.gd")
const StorageNumericJsonScript := preload("res://scripts/core/persistence/storage_numeric_json.gd")
const DurableStoreScript := preload("res://scripts/core/persistence/durable_store.gd")
const LOAD_OUTCOME_PRIMARY := "loaded-primary"
const LOAD_OUTCOME_BACKUP := "loaded-backup"
const LOAD_OUTCOME_NONE := "nothing-loadable"

var last_load_outcome: Dictionary = {
	"outcome": LOAD_OUTCOME_NONE,
	"slot_id": "",
	"primary_exists": false,
	"primary_loadable": false,
	"backup_exists": false,
	"backup_loadable": false,
}
# Entries bind the exact file bytes to the absolute path, never just mtime/size.
var trusted_primary_fingerprints: Dictionary = {}
# Slot discovery only. Keep two successful checks (primary and backup)
# separate from the fingerprints trusted by the writer.
var _loadable_text_digests: Array[String] = []
var async_task_id: int = -1
var async_result_box: Dictionary = {}
var async_slot_id: String = ""
var _web_save_job: Dictionary = {}
var _web_save_step_frame: int = -1
var io_mutex := Mutex.new()
var last_save_outcome: Dictionary = {"ok": true, "error": OK, "error_code": ""}
var last_async_failure_outcome: Dictionary = {}
var _web_manual_durability_fence: Dictionary = {}


func has_run(slot_id: String = "autosave") -> bool:
	var clean_slot := _slot_id(slot_id)
	io_mutex.lock()
	var result := _primary_digest_is_trusted(clean_slot, run_save_path(clean_slot))
	if not result:
		result = bool(_slot_status_unlocked(clean_slot, true).get("has_loadable", false))
	io_mutex.unlock()
	return result


func save_run(run_state: RunState, slot_id: String = "autosave") -> Error:
	if run_state == null:
		last_save_outcome = {"ok": false, "error": ERR_INVALID_PARAMETER, "error_code": "invalid_run_state"}
		return ERR_INVALID_PARAMETER
	if not _web_manual_durability_fence.is_empty():
		last_save_outcome = {"ok": false, "error": ERR_BUSY, "error_code": "manual_browser_sync_pending"}
		return ERR_BUSY
	drain_before_write("save_run")
	var clean_slot := _slot_id(slot_id)
	# Use the same immutable environment compilations as begin_save_run.
	var source_check: Thread = null if OS.has_feature("web") or OS.has_feature("nothreads") else Thread.new()
	var payload_result := _save_payload_result(run_state.to_save_snapshot_for_encoding(), clean_slot, source_check)
	if not bool(payload_result.get("ok", false)):
		trusted_primary_fingerprints.erase(clean_slot)
		last_save_outcome = payload_result.duplicate(true)
		return int(payload_result.get("error", FAILED))
	var payload: Dictionary = payload_result.get("payload", {})
	var path := run_save_path(clean_slot)
	var result := DurableStoreScript.write_json(
		path, payload, Callable(self, "_payload_dictionary_loadable").bind(source_check), true,
		_trusted_primary_digest(clean_slot, path)
	)
	# File creation or inspection can fail before the validator runs.
	if source_check != null and source_check.is_started():
		source_check.wait_to_finish()
	var install_error := int(result.get("error", FAILED))
	if bool(result.get("ok", false)):
		_remember_installed_save(clean_slot, path, str(result.get("validated_sha256", "")))
		last_save_outcome = {"ok": true, "error": OK, "error_code": "", "slot_id": clean_slot}
	else:
		trusted_primary_fingerprints.erase(clean_slot)
		last_save_outcome = result.duplicate(true)
		last_save_outcome["slot_id"] = clean_slot
	return install_error


func begin_save_run(run_state: RunState, slot_id: String = "autosave") -> Error:
	if run_state == null:
		return ERR_INVALID_PARAMETER
	if not _web_manual_durability_fence.is_empty():
		return ERR_BUSY
	if async_save_in_flight():
		return ERR_BUSY
	var clean_slot := _slot_id(slot_id)
	var save_in_frames := OS.has_feature("web") and OS.has_feature("nothreads")
	var projection := run_state.capture_autosave_projection()
	var path := run_save_path(clean_slot)
	# Reuse proof only for the exact installed generation.
	var primary_digest := _trusted_primary_digest(clean_slot, path)
	if save_in_frames:
		return _begin_web_save(projection, clean_slot, path, primary_digest)
	async_result_box = {"error": ERR_BUSY, "slot_id": clean_slot}
	async_slot_id = clean_slot
	async_task_id = WorkerThreadPool.add_task(
		Callable(self, "_async_save_worker").bind(projection, clean_slot, path, primary_digest, async_result_box),
		false,
		"Beat the House autosave"
	)
	return OK


func async_save_in_flight() -> bool:
	return async_task_id >= 0 or not _web_save_job.is_empty()


func _begin_web_save(projection: Dictionary, slot_id: String, path: String, primary_digest: String) -> Error:
	if async_save_in_flight():
		return ERR_BUSY
	async_result_box = {"error": ERR_BUSY, "slot_id": slot_id}
	async_slot_id = slot_id
	_web_save_job = {
		"phase": "project_room",
		"projection": projection,
		"act": maxi(1, int(projection["snapshot"].get("act", 1))),
		"path": path,
		"primary_digest": primary_digest,
	}
	_web_save_step_frame = Engine.get_process_frames()
	return OK


func _advance_web_save_step(drain: bool = false) -> void:
	var phase := str(_web_save_job.get("phase", ""))
	if phase == "project_room":
		var projection: Dictionary = _web_save_job["projection"]
		var budget := 0 if drain else RunSaveCodecScript.WEB_SAVE_ENCODE_BUDGET_USEC
		if not RunState.advance_autosave_projection(projection, budget):
			return
		_web_save_job["encoding"] = RunSaveCodecScript.begin_snapshot_encoding(projection["snapshot"])
		_web_save_job.erase("projection")
		_web_save_job["phase"] = "encode"
		return
	if phase == "encode":
		var encoded := RunSaveCodecScript.advance_snapshot_encoding(_web_save_job["encoding"], drain)
		if encoded.is_empty():
			return
		_web_save_job["packing"] = RunSaveCodecScript.begin_storage_pack(encoded)
		_web_save_job.erase("encoding")
		_web_save_job["phase"] = "pack"
		return
	if phase == "pack":
		var packed := RunSaveCodecScript.advance_storage_pack(_web_save_job["packing"], drain)
		if packed.is_empty():
			return
		var payload_result := _payload_from_storage_pack(packed, int(_web_save_job.get("act", 1)), async_slot_id)
		_web_save_job["room_offsets"] = _web_save_job["packing"].get("room_offsets", PackedInt32Array())
		_web_save_job.erase("packing")
		if not bool(payload_result.get("ok", false)):
			async_result_box = payload_result
			_web_save_job["phase"] = "done"
			return
		_web_save_job["payload"] = payload_result.get("payload", {})
		_web_save_job["phase"] = "validate_bytes"
		return
	if phase == "validate_bytes":
		var payload: Dictionary = _web_save_job.get("payload", {})
		var storage: Dictionary = (payload.get("run_state", {}) as Dictionary).duplicate(true)
		var compressed := RunSaveCodecScript._validated_storage_compressed(storage)
		if compressed.is_empty():
			_fail_web_content_validation()
			return
		_web_save_job["verified_storage"] = storage
		_web_save_job["compressed"] = compressed
		_web_save_job["phase"] = "validate_decompress"
		return
	if phase == "validate_decompress":
		var storage: Dictionary = _web_save_job["verified_storage"]
		var source := RunSaveCodecScript._decompress_storage_source(_web_save_job["compressed"],
			int(storage.get(RunSaveCodecScript.STORAGE_SIZE_KEY, 0)))
		_web_save_job.erase("compressed")
		if source.is_empty():
			_fail_web_content_validation()
			return
		_web_save_job["source"] = source
		_web_save_job["phase"] = "validate_hash"
		return
	if phase == "validate_hash":
		if not RunSaveCodecScript._storage_source_hash_matches(_web_save_job["source"], _web_save_job["verified_storage"]):
			_fail_web_content_validation()
			return
		_web_save_job["phase"] = "validate_json"
		return
	if phase == "validate_json":
		var source: PackedByteArray = _web_save_job.get("source", PackedByteArray())
		var offsets: PackedInt32Array = _web_save_job["room_offsets"]
		var split_rooms := not drain and not offsets.is_empty() \
			and offsets[-1] <= source.size() and source[offsets[-1] - 1] == 125 # }
		var text: String
		if split_rooms:
			# Keep the verified UTF-8 bytes between frames. Decode only the
			# root around the empty registry, then each room as it is checked.
			text = (source.slice(0, offsets[0]) + source.slice(offsets[-1] - 1)).get_string_from_utf8()
		else:
			text = source.get_string_from_utf8()
			_web_save_job.erase("source")
		if not RunSaveCodecScript._json_content_roots_valid(text):
			_fail_web_content_validation()
			return
		_web_save_job["phase"] = "validate_rooms" if split_rooms else "prepare_install"
		return
	if phase == "validate_rooms":
		# Check all remaining members of the same hash-verified text at
		# their original JSON depth, including the separating commas.
		var source: PackedByteArray = _web_save_job["source"]
		var offsets: PackedInt32Array = _web_save_job["room_offsets"]
		var prefix := "{" + JSON.stringify(RunSaveCodecScript.REGISTRY_KEY) + ":{"
		var batch_end := offsets[-1]
		var started := Time.get_ticks_usec()
		while offsets.size() > 1:
			var end := offsets[-1] - 1
			offsets.resize(offsets.size() - 1)
			var start := offsets[-1]
			var delimiter := 123 if offsets.size() == 1 else 44 # { or ,
			if source[start - 1] != delimiter or JSON.new().parse(prefix + source.slice(start, end).get_string_from_utf8() + "}}") != OK:
				_fail_web_content_validation()
				return
			if not drain and offsets.size() > 1:
				# Estimate the batch including the next room at this frame's
				# parse rate. A large member can use the entire budget on its own.
				var elapsed := Time.get_ticks_usec() - started
				var with_next := batch_end - offsets[-2]
				if elapsed * with_next >= RunSaveCodecScript.WEB_SAVE_ENCODE_BUDGET_USEC * (batch_end - start):
					return
		_web_save_job.erase("source")
		_web_save_job["phase"] = "prepare_install"
		return
	if phase == "prepare_install":
		_web_save_job["text"] = JSON.stringify(_web_save_job["payload"], "\t")
		_web_save_job.erase("payload")
		_web_save_job["phase"] = "install"
		return
	if phase == "install":
		io_mutex.lock()
		async_result_box["error"] = _install_payload_text(
			_web_save_job["text"], _web_save_job["path"], _web_save_job["primary_digest"],
			async_result_box, _web_save_job["verified_storage"])
		io_mutex.unlock()
		_web_save_job.erase("text")
		_web_save_job["phase"] = "done"


func _fail_web_content_validation() -> void:
	async_result_box = {"error": ERR_FILE_CORRUPT, "error_code": "temporary_generation_invalid", "slot_id": async_slot_id}
	_web_save_job.erase("source")
	_web_save_job.erase("verified_storage")
	_web_save_job["phase"] = "done"


func poll_async_save() -> Dictionary:
	if not _web_save_job.is_empty():
		# Multiple polls in one frame must not collapse the phases into a hitch.
		if _web_save_step_frame == Engine.get_process_frames():
			return {"completed": false, "in_flight": true, "slot_id": async_slot_id}
		_web_save_step_frame = Engine.get_process_frames()
		_advance_web_save_step()
		if str(_web_save_job.get("phase", "")) == "done":
			return _finish_async_save_result()
		return {"completed": false, "in_flight": true, "slot_id": async_slot_id}
	if async_task_id < 0:
		return {"completed": false, "in_flight": false}
	if not WorkerThreadPool.is_task_completed(async_task_id):
		return {"completed": false, "in_flight": true, "slot_id": async_slot_id}
	WorkerThreadPool.wait_for_task_completion(async_task_id)
	return _finish_async_save_result()


func _finish_async_save_result() -> Dictionary:
	var result := async_result_box.duplicate(true)
	result["completed"] = true
	result["in_flight"] = false
	var installed_path := ProjectSettings.globalize_path(run_save_path(async_slot_id))
	var validated_digest := str(result.get("validated_sha256", ""))
	# Reuse that proof only for the same bytes; an external change still takes the full validator.
	var same_validated_bytes := not validated_digest.is_empty() \
		and FileAccess.file_exists(installed_path) \
		and FileAccess.get_sha256(installed_path) == validated_digest
	if int(result.get("error", FAILED)) == OK \
			and (same_validated_bytes or _payload_text_loadable(FileAccess.get_file_as_string(installed_path))):
		if same_validated_bytes:
			_remember_installed_save(async_slot_id, run_save_path(async_slot_id), validated_digest)
		else:
			trusted_primary_fingerprints.erase(async_slot_id)
		result["ok"] = true
	else:
		trusted_primary_fingerprints.erase(async_slot_id)
		if int(result.get("error", FAILED)) == OK:
			result["error"] = ERR_FILE_CORRUPT
			result["error_code"] = "installed_generation_invalid"
		result["ok"] = false
	result.erase("validated_sha256")
	last_save_outcome = result.duplicate(true)
	async_task_id = -1
	_web_save_job = {}
	_web_save_step_frame = -1
	async_result_box = {}
	async_slot_id = ""
	return result


# The next write can replace last_save_outcome even if this autosave failed.
func drain_before_write(operation: String) -> Error:
	var error := wait_for_async_save()
	if error != OK:
		last_async_failure_outcome = last_save_outcome.duplicate(true)
		last_async_failure_outcome["drained_for"] = operation
	return error


func wait_for_async_save() -> Error:
	if not _web_save_job.is_empty():
		while str(_web_save_job.get("phase", "")) != "done":
			var before := str(_web_save_job.get("phase", ""))
			_advance_web_save_step(true)
			if str(_web_save_job.get("phase", "")) == before:
				return ERR_BUSY
		var web_result := _finish_async_save_result()
		return int(web_result.get("error", FAILED))
	if async_task_id < 0:
		return OK
	WorkerThreadPool.wait_for_task_completion(async_task_id)
	var result := _finish_async_save_result()
	return int(result.get("error", FAILED))


func _async_save_worker(projection: Dictionary, slot_id: String, path: String, primary_digest: String, result_box: Dictionary) -> void:
	RunState.advance_autosave_projection(projection)
	var payload_result := _save_payload_result(projection["snapshot"], slot_id)
	if not bool(payload_result.get("ok", false)):
		for key in payload_result.keys():
			result_box[key] = payload_result[key]
		return
	var text := JSON.stringify(payload_result["payload"], "\t")
	io_mutex.lock()
	result_box["error"] = _install_payload_text(text, path, primary_digest, result_box, {})
	io_mutex.unlock()


func _install_payload_text(text: String, path: String, primary_digest: String, result_box: Dictionary, verified_storage: Dictionary) -> Error:
	var validator := Callable(self, "_payload_dictionary_loadable")
	if not verified_storage.is_empty():
		validator = Callable(self, "_payload_with_verified_storage_loadable").bind(verified_storage)
	var result := DurableStoreScript.write_json_text(path, text, validator, true, primary_digest)
	if bool(result.get("ok", false)):
		result_box["validated_sha256"] = str(result.get("validated_sha256", ""))
	return int(result.get("error", FAILED))


static func _payload_with_verified_storage_loadable(payload: Dictionary, verified: Dictionary) -> bool:
	var storage_value: Variant = payload.get("run_state", {})
	if payload.get("schema", "") == SAVE_SCHEMA and typeof(storage_value) == TYPE_DICTIONARY:
		var storage: Dictionary = storage_value
		# Normalize parsed numbers without changing content hashes.
		if storage.size() == 5 and str(storage.get(RunSaveCodecScript.STORAGE_MARKER_KEY, "")) == str(verified.get(RunSaveCodecScript.STORAGE_MARKER_KEY, "")) \
				and str(storage.get(RunSaveCodecScript.STORAGE_DATA_KEY, "")) == str(verified.get(RunSaveCodecScript.STORAGE_DATA_KEY, "")) \
				and str(storage.get(RunSaveCodecScript.STORAGE_HASH_KEY, "")) == str(verified.get(RunSaveCodecScript.STORAGE_HASH_KEY, "")) \
				and int(storage.get(RunSaveCodecScript.STORAGE_SIZE_KEY, 0)) == int(verified.get(RunSaveCodecScript.STORAGE_SIZE_KEY, 0)) \
				and int(storage.get(RunSaveCodecScript.STORAGE_COMPRESSED_SIZE_KEY, 0)) == int(verified.get(RunSaveCodecScript.STORAGE_COMPRESSED_SIZE_KEY, 0)):
			return true
	# Preserve full validation rather than trusting that image.
	return _payload_dictionary_loadable(payload)


static func _payload_text_loadable(text: String) -> bool:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	var payload: Dictionary = json.data
	return _payload_dictionary_loadable(payload)


static func _payload_dictionary_loadable(payload: Dictionary, source_check: Thread = null) -> bool:
	if payload.get("schema", "") == SAVE_SCHEMA:
		var run_data: Variant = payload.get("run_state", {})
		if typeof(run_data) != TYPE_DICTIONARY or not RunSaveCodecScript.storage_envelope_valid(run_data as Dictionary):
			return false
		# Reject damaged compressed saves during discovery.
		return RunSaveCodecScript.storage_contents_valid(run_data as Dictionary, source_check)
	return RunSaveCodecScript._required_content_roots(payload)


func load_run(slot_id: String = "autosave") -> Variant:
	return load_run_in_steps.call(slot_id, Signal())


# Home checks the restored run, but never resumes it for play.
func load_run_for_home(slot_id: String) -> RunState:
	return load_run_in_steps.call(slot_id, Signal(), true)


# Only a full restore records Home gear and terminal status. A write
# replaces the fingerprint, and an external edit requires a fresh restore.
func _verified_loaded_primary(slot_id: String) -> Dictionary:
	if async_save_in_flight():
		wait_for_async_save()
	var clean_slot := _slot_id(slot_id)
	var entry: Dictionary = trusted_primary_fingerprints.get(clean_slot, {})
	if entry.has("home_gear") and _primary_digest_is_trusted(clean_slot, run_save_path(clean_slot)):
		last_load_outcome = _primary_load_outcome(clean_slot)
		return entry
	return {}


func load_home_gear(slot_id: String) -> Dictionary:
	var entry := _verified_loaded_primary(slot_id)
	if not entry.is_empty():
		return entry.home_gear.duplicate(true)
	return _home_gear(load_run_for_home(slot_id))


func load_terminal_run(slot_id: String) -> RunState:
	if not _verified_loaded_primary(slot_id).get("terminal", true):
		return null
	var saved := load_run_for_home(slot_id)
	return saved if saved != null and saved.is_terminal() else null


static func _home_gear(saved: RunState) -> Dictionary:
	if saved == null or saved.is_terminal() or not saved.meta_collection_enabled_for_run():
		return {}
	var modifiers := saved.challenge_modifiers()
	return {
		"container": modifiers.get("chosen_container", -1),
		"items": modifiers.get("meta_collection_carried_instance_ids", []),
		"token": saved.narrative_flags.get("scratch_run_token", saved.seed_text),
	}


func load_run_in_steps(slot_id: String, frame_boundary: Signal, for_home: bool = false) -> Variant:
	if async_save_in_flight():
		wait_for_async_save()
	var clean_slot := _slot_id(slot_id)
	var primary := await _read_run_state_from_path(run_save_path(clean_slot), frame_boundary, for_home)
	if bool(primary.get("loadable", false)):
		# The next save still hashes the actual file before trusting this proof.
		_remember_primary_digest(clean_slot, run_save_path(clean_slot), str(primary.get("validated_sha256", "")))
		if trusted_primary_fingerprints.has(clean_slot):
			var entry: Dictionary = trusted_primary_fingerprints[clean_slot]
			entry.home_gear = _home_gear(primary.run_state).duplicate(true)
			entry.terminal = primary.run_state.is_terminal()
		last_load_outcome = _primary_load_outcome(clean_slot)
		return primary.get("run_state")
	var backup := await _read_run_state_from_path(backup_save_path(clean_slot), frame_boundary, for_home)
	trusted_primary_fingerprints.erase(clean_slot)
	if bool(backup.get("loadable", false)):
		last_load_outcome = _load_outcome(clean_slot, LOAD_OUTCOME_BACKUP, primary, backup)
		return backup.get("run_state")
	last_load_outcome = _load_outcome(clean_slot, LOAD_OUTCOME_NONE, primary, backup)
	return null


func clear_run(slot_id: String = "autosave") -> Error:
	if not _web_manual_durability_fence.is_empty():
		return ERR_BUSY
	drain_before_write("clear_run")
	var clean_slot := _slot_id(slot_id)
	for path in [run_save_path(clean_slot), backup_save_path(clean_slot)]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute_path):
			var remove_error := DirAccess.remove_absolute(absolute_path)
			if remove_error != OK:
				return remove_error
	trusted_primary_fingerprints.erase(clean_slot)
	return OK


# Hold installed bytes through the Web sync callback.
func begin_web_manual_durability_fence(slot_id: String) -> String:
	if not OS.has_feature("web") or not _web_manual_durability_fence.is_empty():
		return ""
	var clean_slot := _slot_id(slot_id)
	var path := run_save_path(clean_slot)
	var validated_sha256 := _trusted_primary_digest(clean_slot, path)
	if validated_sha256.is_empty():
		return ""
	var absolute_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(absolute_path) or FileAccess.get_sha256(absolute_path) != validated_sha256:
		return ""
	_web_manual_durability_fence = {"slot_id": clean_slot, "validated_sha256": validated_sha256}
	return validated_sha256


func web_manual_durability_fence_matches(slot_id: String, validated_sha256: String) -> bool:
	if _web_manual_durability_fence.is_empty() \
			or str(_web_manual_durability_fence.get("slot_id", "")) != _slot_id(slot_id) \
			or str(_web_manual_durability_fence.get("validated_sha256", "")) != validated_sha256:
		return false
	var absolute_path := ProjectSettings.globalize_path(run_save_path(slot_id))
	return FileAccess.file_exists(absolute_path) and FileAccess.get_sha256(absolute_path) == validated_sha256


func end_web_manual_durability_fence() -> void:
	_web_manual_durability_fence.clear()


func last_load_result() -> Dictionary:
	return last_load_outcome.duplicate(true)


# Resume needs the backup fields only when the primary cannot be loaded.
# Full inspection still checks and reports both files.
func slot_status(slot_id: String = "autosave", backup_on_failure_only: bool = false) -> Dictionary:
	var clean_slot := _slot_id(slot_id)
	io_mutex.lock()
	var result := _slot_status_unlocked(clean_slot, backup_on_failure_only)
	io_mutex.unlock()
	return result


func _slot_status_unlocked(clean_slot: String, backup_on_failure_only: bool) -> Dictionary:
	var primary := _slot_generation_status(run_save_path(clean_slot))
	var primary_loadable := bool(primary.get("loadable", false))
	if primary_loadable and backup_on_failure_only:
		return {
			"slot_id": clean_slot, "has_loadable": true,
			"primary_exists": true, "primary_loadable": true, "primary_corrupt": false,
		}
	var backup := _slot_generation_status(backup_save_path(clean_slot))
	var backup_loadable := bool(backup.get("loadable", false))
	if not primary_loadable:
		trusted_primary_fingerprints.erase(clean_slot)
	return {
		"slot_id": clean_slot,
		"has_loadable": primary_loadable or backup_loadable,
		"primary_exists": bool(primary.get("exists", false)),
		"primary_loadable": primary_loadable,
		"backup_exists": bool(backup.get("exists", false)),
		"backup_loadable": backup_loadable,
		"primary_corrupt": bool(primary.get("exists", false)) and not primary_loadable,
		"backup_corrupt": bool(backup.get("exists", false)) and not backup_loadable,
	}


func _slot_generation_status(path: String) -> Dictionary:
	var absolute_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(absolute_path):
		return {"exists": false, "loadable": false}
	var text := FileAccess.get_file_as_string(absolute_path)
	var digest := text.sha256_text()
	if _loadable_text_digests.has(digest):
		return {"exists": true, "loadable": true}
	var loadable := _payload_text_loadable(text)
	if loadable:
		_remember_loadable_text(digest)
	return {"exists": true, "loadable": loadable}


func _remember_loadable_text(digest: String) -> void:
	if digest.length() != 64:
		return
	_loadable_text_digests.erase(digest)
	_loadable_text_digests.append(digest)
	if _loadable_text_digests.size() > 2:
		_loadable_text_digests.pop_front()


func _remember_installed_save(slot_id: String, path: String, digest: String) -> void:
	# The writer has already validated these contents, even if the file
	# becomes the backup before the menu asks about it.
	io_mutex.lock()
	_remember_primary_digest(slot_id, path, digest)
	_remember_loadable_text(digest)
	io_mutex.unlock()


func run_save_path(slot_id: String = "autosave") -> String:
	return "%s/%s.json" % [save_dir(), _slot_id(slot_id)]


func save_dir() -> String:
	return PersistencePathsScript.directory_path(SAVE_DIR, "saves")


func backup_save_path(slot_id: String = "autosave") -> String:
	return "%s.bak" % run_save_path(slot_id)


static func _save_payload_result(runtime_snapshot: Dictionary, slot_id: String, source_check: Thread = null) -> Dictionary:
	var packed_result := RunSaveCodecScript.pack_for_storage(RunSaveCodecScript.encode(runtime_snapshot), source_check)
	return _payload_from_storage_pack(packed_result, maxi(1, int(runtime_snapshot.get("act", 1))), slot_id)


static func _payload_from_storage_pack(packed_result: Dictionary, act: int, slot_id: String) -> Dictionary:
	if not bool(packed_result.get("ok", false)):
		return {
			"ok": false,
			"error": int(packed_result.get("error", FAILED)),
			"error_code": str(packed_result.get("error_code", "encode_failed")),
			"slot_id": slot_id,
		}
	return {"ok": true, "error": OK, "error_code": "", "slot_id": slot_id, "payload": {
		"schema": SAVE_SCHEMA,
		"version": SAVE_VERSION,
		"act": act,
		"slot_id": slot_id,
		"run_state": packed_result.get("packed", {}),
	}}


func _run_data_from_payload(payload: Dictionary, validation_proof: Dictionary, frame_boundary: Signal) -> Dictionary:
	if payload.get("schema", "") == SAVE_SCHEMA:
		var run_data: Variant = payload.get("run_state", {})
		if typeof(run_data) != TYPE_DICTIONARY:
			return {}
		var unpacked_run_data := await RunSaveCodecScript.unpack_from_storage_in_steps(run_data as Dictionary, frame_boundary)
		# Check the saved fields before decoding can supply defaults.
		if not RunSaveCodecScript.storage_contents_valid(unpacked_run_data):
			return {}
		if not frame_boundary.is_null():
			await frame_boundary
		validation_proof["loadable"] = true
		var copied_run_data := await RunSaveCodecScript.decode_in_steps(unpacked_run_data, frame_boundary)
		if not copied_run_data.has("act"):
			copied_run_data["act"] = maxi(1, int(payload.get("act", 1)))
		return copied_run_data
	if RunSaveCodecScript._required_content_roots(payload):
		if not frame_boundary.is_null():
			await frame_boundary
		return payload.duplicate(true)
	return {}


func _read_run_state_from_path(path: String, frame_boundary: Signal, for_home: bool) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"exists": false, "loadable": false, "run_state": null}
	var text := FileAccess.get_file_as_string(path)
	var load_text := RunSaveCodecScript.preserve_blackjack_ledger_integer_tokens(text)
	var json := await StorageNumericJsonScript.parse_in_steps(load_text, frame_boundary)
	if int(json.error) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"exists": true, "loadable": false, "run_state": null}
	var validation_proof: Dictionary = {}
	var run_data := await _run_data_from_payload(json.data, validation_proof, frame_boundary)
	if run_data.is_empty():
		return {"exists": true, "loadable": false, "run_state": null}
	# Drop the file text and packed payload before rebuilding visited rooms.
	var run_state := RunState.new()
	var result := {"exists": true, "loadable": true, "run_state": run_state}
	if load_text == text and bool(validation_proof.get("loadable", false)):
		result["validated_sha256"] = text.sha256_text()
	text = ""
	load_text = ""
	json = {}
	if for_home:
		# Run every migration and terminal check. Only skip preparing the
		# visited rooms for a future autosave of this temporary instance.
		RunStateSchema.restore(run_state, run_data)
		RunState.RunPersistence.restore_missing_comped_suite_credit(run_state)
	elif frame_boundary.is_null():
		run_state.from_dict(run_data)
	else:
		await frame_boundary
		await run_state.restore_save_in_steps(run_data, frame_boundary)
	return result


func _trusted_primary_digest(slot_id: String, path: String) -> String:
	var entry_value: Variant = trusted_primary_fingerprints.get(slot_id, {})
	if typeof(entry_value) != TYPE_DICTIONARY:
		return ""
	var entry: Dictionary = entry_value
	if str(entry.get("absolute_path", "")) != ProjectSettings.globalize_path(path):
		trusted_primary_fingerprints.erase(slot_id)
		return ""
	var digest := str(entry.get("sha256", ""))
	return digest if digest.length() == 64 else ""


func _primary_digest_is_trusted(slot_id: String, path: String) -> bool:
	var digest := _trusted_primary_digest(slot_id, path)
	if digest.is_empty():
		return false
	var absolute_path := ProjectSettings.globalize_path(path)
	var matches := FileAccess.file_exists(absolute_path) and FileAccess.get_sha256(absolute_path) == digest
	if not matches:
		trusted_primary_fingerprints.erase(slot_id)
	return matches


func _remember_primary_digest(slot_id: String, path: String, digest: String) -> void:
	if digest.length() != 64:
		trusted_primary_fingerprints.erase(slot_id)
		return
	trusted_primary_fingerprints[slot_id] = {
		"absolute_path": ProjectSettings.globalize_path(path),
		"sha256": digest,
	}


func _primary_load_outcome(slot_id: String) -> Dictionary:
	return _load_outcome(slot_id, LOAD_OUTCOME_PRIMARY, {"exists": true, "loadable": true},
		{"exists": FileAccess.file_exists(backup_save_path(slot_id)), "loadable": false})


func _load_outcome(slot_id: String, outcome: String, primary: Dictionary, backup: Dictionary) -> Dictionary:
	return {
		"outcome": outcome,
		"slot_id": slot_id,
		"primary_exists": bool(primary.get("exists", false)),
		"primary_loadable": bool(primary.get("loadable", false)),
		"backup_exists": bool(backup.get("exists", false)),
		"backup_loadable": bool(backup.get("loadable", false)),
	}


func _slot_id(slot_id: String) -> String:
	var raw := slot_id.strip_edges()
	var clean := ""
	for index in range(raw.length()):
		var code := raw.unicode_at(index)
		var is_digit := code >= 48 and code <= 57
		var is_upper := code >= 65 and code <= 90
		var is_lower := code >= 97 and code <= 122
		var is_safe_symbol := code == 45 or code == 95
		if is_digit or is_upper or is_lower or is_safe_symbol:
			clean += raw.substr(index, 1)
	if clean.is_empty():
		return "autosave"
	return clean
