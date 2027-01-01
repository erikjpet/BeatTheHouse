class_name DurableStore
extends RefCounted

const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")

const IoResultScript := preload("res://scripts/core/io_result.gd")
const KeysScript := preload("res://scripts/core/keys.gd")


const OUTCOME_PRIMARY := "loaded-primary"
const OUTCOME_BACKUP := "loaded-backup"
const OUTCOME_NONE := "nothing-loadable"
const OUTCOME_SAVED := "saved-primary"

static var debug_force_write_failure := false


static func write_json(path: String, payload: Dictionary, validator: Callable = Callable(), reuse_validated_image: bool = false, validated_primary_sha256: String = "") -> Dictionary:
	return write_json_text(path, JSON.stringify(payload, "\t"), validator, reuse_validated_image, validated_primary_sha256)


# Serialization may happen earlier. All file operations and validation still
# run together, including inspection of a primary changed since capture.
static func write_json_text(path: String, text: String, validator: Callable = Callable(), reuse_validated_image: bool = false, validated_primary_sha256: String = "") -> Dictionary:
	var clean_path := path.strip_edges()
	if clean_path.is_empty():
		return _result(false, ERR_INVALID_PARAMETER, "empty_path", OUTCOME_NONE)
	var absolute_path := ProjectSettings.globalize_path(clean_path)
	var directory := absolute_path.get_base_dir()
	var directory_error := DirAccess.make_dir_recursive_absolute(directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		return _result(false, directory_error, "directory_create_failed", OUTCOME_NONE)

	var temp_absolute := "%s.tmp" % absolute_path
	_remove_if_exists(temp_absolute)
	if not PersistencePathsScript.distribution_build() and debug_force_write_failure:
		return _result(false, ERR_CANT_CREATE, "debug_forced_write_failure", OUTCOME_NONE)
	var file := FileAccess.open(temp_absolute, FileAccess.WRITE)
	if file == null:
		return _result(false, FileAccess.get_open_error(), "temporary_open_failed", OUTCOME_NONE)
	file.store_string(text)
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove_if_exists(temp_absolute)
		return _result(false, write_error, "temporary_write_failed", OUTCOME_NONE)

	var temporary := _read_generation(temp_absolute, validator, reuse_validated_image)
	if not bool(temporary.get("loadable", false)):
		_remove_if_exists(temp_absolute)
		return _result(false, ERR_FILE_CORRUPT, "temporary_generation_invalid", OUTCOME_NONE)

	# Rotation needs only the validation result and digest. Release each
	# parsed tree before reading another generation.
	temporary.erase("data")
	# A caller may supply a proof from this validator's prior successful install.
	var same_validated_primary := reuse_validated_image and validator.is_valid() \
		and validated_primary_sha256.length() == 64 \
		and FileAccess.file_exists(absolute_path) \
		and FileAccess.get_sha256(absolute_path) == validated_primary_sha256
	var primary: Dictionary
	if same_validated_primary:
		primary = {"exists": true, "loadable": true, "data": {}, "error": OK}
	else:
		primary = _read_generation(clean_path, validator)
		primary.erase("data")
	var backup_absolute := ProjectSettings.globalize_path(backup_path(clean_path))
	var backup_rollback_absolute := "%s.rollback" % backup_absolute
	var invalid_primary_rollback_absolute := "%s.rollback" % absolute_path
	# Clear abandoned transaction names before retrying.
	for rollback_path in [backup_rollback_absolute, invalid_primary_rollback_absolute]:
		var cleanup_error := _remove_if_exists(rollback_path)
		if cleanup_error != OK:
			_remove_if_exists(temp_absolute)
			return _result(false, cleanup_error, "stale_rollback_undeletable", OUTCOME_NONE)
	var staged_backup := false
	var rotated_primary := false
	var staged_invalid_primary := false
	if bool(primary.get("loadable", false)):
		if FileAccess.file_exists(backup_absolute):
			var stage_backup_error := DirAccess.rename_absolute(backup_absolute, backup_rollback_absolute)
			if stage_backup_error != OK:
				_remove_if_exists(temp_absolute)
				return _result(false, stage_backup_error, "backup_stage_failed", OUTCOME_NONE)
			staged_backup = true
		var rotate_error := DirAccess.rename_absolute(absolute_path, backup_absolute)
		if rotate_error != OK:
			_remove_if_exists(temp_absolute)
			var restore_staged_error := _restore_install_generations(
				absolute_path, backup_absolute, backup_rollback_absolute,
				invalid_primary_rollback_absolute, false, staged_backup, false, false
			)
			return _result(false, rotate_error if restore_staged_error == OK else restore_staged_error, "backup_rotation_failed", OUTCOME_NONE)
		rotated_primary = true
	elif bool(primary.get("exists", false)):
		var stage_invalid_error := DirAccess.rename_absolute(absolute_path, invalid_primary_rollback_absolute)
		if stage_invalid_error != OK:
			_remove_if_exists(temp_absolute)
			return _result(false, stage_invalid_error, "invalid_primary_stage_failed", OUTCOME_NONE)
		staged_invalid_primary = true

	var install_error := DirAccess.rename_absolute(temp_absolute, absolute_path)
	if install_error != OK:
		_remove_if_exists(temp_absolute)
		var restore_error := _restore_install_generations(
			absolute_path, backup_absolute, backup_rollback_absolute,
			invalid_primary_rollback_absolute, rotated_primary, staged_backup,
			staged_invalid_primary, false
		)
		if restore_error != OK:
			return _result(false, restore_error, "primary_restore_failed", OUTCOME_NONE)
		return _result(false, install_error, "primary_install_failed", OUTCOME_NONE)

	# Reuse validation only for identical bytes.
	var validated_digest := str(temporary.get("validated_sha256", "")) if reuse_validated_image else ""
	var installed_digest := FileAccess.get_sha256(absolute_path) if not validated_digest.is_empty() else ""
	var installed_reused := not installed_digest.is_empty() and installed_digest == validated_digest
	var installed: Dictionary
	if installed_reused:
		installed = temporary
	else:
		installed = _read_generation(clean_path, validator, reuse_validated_image)
	if not bool(installed.get("loadable", false)):
		var restore_error := _restore_install_generations(
			absolute_path, backup_absolute, backup_rollback_absolute,
			invalid_primary_rollback_absolute, rotated_primary, staged_backup,
			staged_invalid_primary, true
		)
		if restore_error != OK:
			return _result(false, restore_error, "installed_invalid_restore_failed", OUTCOME_NONE)
		return _result(false, ERR_FILE_CORRUPT, "installed_generation_invalid", OUTCOME_NONE)
	# Discard the prior backup only after validation and backup rotation succeed.
	for rollback_path in [backup_rollback_absolute, invalid_primary_rollback_absolute]:
		if _remove_if_exists(rollback_path) != OK:
			_remove_if_exists(rollback_path)
	# Only reads return the payload. Write callers need the status and digest.
	var saved_result := _result(true, OK, "", OUTCOME_SAVED)
	if reuse_validated_image:
		saved_result["validated_sha256"] = str(installed.get("validated_sha256", ""))
	return saved_result


# On a primary hit, callers interested only in recovery can skip the
# backup parse. Leave backup_loadable unset when it was not checked.
static func read_json(path: String, validator: Callable = Callable(), capture_primary_sha256 := false, backup_on_failure_only := false) -> Dictionary:
	var primary := _read_generation(path, validator, capture_primary_sha256)
	if bool(primary.get("loadable", false)):
		var result := _result(true, OK, "", OUTCOME_PRIMARY, primary.get("data", {}))
		if capture_primary_sha256:
			result["validated_sha256"] = primary["validated_sha256"]
		if backup_on_failure_only:
			result["primary_exists"] = true
			result["primary_loadable"] = true
			result["backup_exists"] = FileAccess.file_exists(backup_path(path))
			return result
		_merge_status(result, primary, _read_generation(backup_path(path), validator))
		return result
	var backup := _read_generation(backup_path(path), validator)
	if bool(backup.get("loadable", false)):
		var result := _result(true, OK, "", OUTCOME_BACKUP, backup.get("data", {}))
		_merge_status(result, primary, backup)
		return result
	var error := ERR_FILE_NOT_FOUND if not bool(primary.get("exists", false)) and not bool(backup.get("exists", false)) else ERR_FILE_CORRUPT
	var error_code := "not_found" if error == ERR_FILE_NOT_FOUND else "no_loadable_generation"
	var result := _result(false, error, error_code, OUTCOME_NONE)
	_merge_status(result, primary, backup)
	return result


static func backup_path(path: String) -> String:
	return "%s.bak" % path


static func status(path: String, validator: Callable = Callable()) -> Dictionary:
	var primary := _read_generation(path, validator)
	primary.erase("data")
	var backup := _read_generation(backup_path(path), validator)
	return {
		"path": path,
		"backup_path": backup_path(path),
		"has_loadable": bool(primary.get("loadable", false)) or bool(backup.get("loadable", false)),
		"primary_exists": bool(primary.get("exists", false)),
		"primary_loadable": bool(primary.get("loadable", false)),
		"backup_exists": bool(backup.get("exists", false)),
		"backup_loadable": bool(backup.get("loadable", false)),
	}


static func reset_debug_faults() -> void:
	debug_force_write_failure = false


static func set_debug_force_write_failure(enabled: bool) -> void:
	debug_force_write_failure = enabled


static func _read_generation(path: String, validator: Callable, capture_validated_sha256: bool = false) -> Dictionary:
	var absolute_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(absolute_path):
		return {"exists": false, "loadable": false, "data": {}}
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null:
		return {"exists": true, "loadable": false, "data": {}, "error": FileAccess.get_open_error()}
	var text := file.get_as_text()
	var read_error := file.get_error()
	file.close()
	if read_error != OK:
		return {"exists": true, "loadable": false, "data": {}, "error": read_error}
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"exists": true, "loadable": false, "data": {}, "error": ERR_FILE_CORRUPT}
	var data: Dictionary = parser.data
	if validator.is_valid() and not bool(validator.call(data)):
		return {"exists": true, "loadable": false, "data": {}, "error": ERR_FILE_CORRUPT}
	var result := {"exists": true, "loadable": true, "data": data, "error": OK}
	if capture_validated_sha256:
		result["validated_sha256"] = text.sha256_text()
	return result


static func _restore_install_generations(
	primary_absolute: String,
	backup_absolute: String,
	backup_rollback_absolute: String,
	invalid_primary_rollback_absolute: String,
	rotated_primary: bool,
	staged_backup: bool,
	staged_invalid_primary: bool,
	installed_primary: bool
) -> Error:
	var first_error: Error = OK
	if installed_primary and FileAccess.file_exists(primary_absolute):
		first_error = _remove_if_exists(primary_absolute)
	if rotated_primary:
		if not FileAccess.file_exists(primary_absolute):
			var restore_primary_error := DirAccess.rename_absolute(backup_absolute, primary_absolute)
			if first_error == OK and restore_primary_error != OK:
				first_error = restore_primary_error
	elif staged_invalid_primary and not FileAccess.file_exists(primary_absolute):
		var restore_invalid_error := DirAccess.rename_absolute(invalid_primary_rollback_absolute, primary_absolute)
		if first_error == OK and restore_invalid_error != OK:
			first_error = restore_invalid_error
	# Keep both recoverable generations if restoration fails.
	if staged_backup and FileAccess.file_exists(primary_absolute):
		if FileAccess.file_exists(backup_absolute):
			var remove_backup_error := _remove_if_exists(backup_absolute)
			if first_error == OK and remove_backup_error != OK:
				first_error = remove_backup_error
		if not FileAccess.file_exists(backup_absolute):
			var restore_backup_error := DirAccess.rename_absolute(backup_rollback_absolute, backup_absolute)
			if first_error == OK and restore_backup_error != OK:
				first_error = restore_backup_error
	return first_error


static func _remove_if_exists(absolute_path: String) -> Error:
	if not FileAccess.file_exists(absolute_path):
		return OK
	return DirAccess.remove_absolute(absolute_path)


static func _result(ok: bool, error: Error, error_code: String, outcome: String, data: Dictionary = {}) -> Dictionary:
	var extra := {KeysScript.OUTCOME: outcome, "data": {}}
	var result: Dictionary
	if ok:
		result = IoResultScript.ok(extra)
	else:
		var message := error_code.replace("_", " ").capitalize()
		result = IoResultScript.failed(error, error_code, message, extra)
	# IoResult copies its extras. The parser owns a fresh tree and validators
	# only inspect it, so transfer that tree to the reader after building status.
	result["data"] = data
	return result


static func _merge_status(result: Dictionary, primary: Dictionary, backup: Dictionary) -> void:
	result["primary_exists"] = bool(primary.get("exists", false))
	result["primary_loadable"] = bool(primary.get("loadable", false))
	result["backup_exists"] = bool(backup.get("exists", false))
	result["backup_loadable"] = bool(backup.get("loadable", false))
