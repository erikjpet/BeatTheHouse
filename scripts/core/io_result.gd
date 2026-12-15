class_name IoResult
extends RefCounted

# Small uniform success/failure result type for filesystem and persistence
# boundaries, including shape assertions used by tests and callers.

const KeysScript := preload("res://scripts/core/keys.gd")

const KEY_OK := KeysScript.OK
const KEY_ERROR := "error"
const KEY_ERROR_CODE := "error_code"
const KEY_MESSAGE := KeysScript.MESSAGE


static func ok(extra: Dictionary = {}) -> Dictionary:
	var result := extra.duplicate(true)
	result[KEY_OK] = true
	result[KEY_ERROR] = int(OK)
	result[KEY_ERROR_CODE] = ""
	if not result.has(KEY_MESSAGE):
		result[KEY_MESSAGE] = ""
	return result


static func failed(error: Error, error_code: String, message: String = "", extra: Dictionary = {}) -> Dictionary:
	var result := extra.duplicate(true)
	result[KEY_OK] = false
	result[KEY_ERROR] = int(error)
	result[KEY_ERROR_CODE] = error_code.strip_edges()
	result[KEY_MESSAGE] = message
	if OS.is_debug_build() and message.strip_edges().is_empty():
		push_warning("Silent I/O failure: %s (error=%d)." % [result[KEY_ERROR_CODE], int(error)])
	return result


static func is_ok(result: Dictionary) -> bool:
	return bool(result.get(KEY_OK, false))
