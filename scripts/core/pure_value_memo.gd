extends RefCounted

# Only pure operations with owned result containers may use this cache.
# Native bytes preserve Variant types; native equality rejects lossy encodings.
const MAX_INPUT_BYTES := 128 * 1024
const MAX_ENTRIES_PER_OPERATION := 16

static var _operations: Dictionary = {}


static func get_value(operation: StringName, input: Variant, compute: Callable) -> Variant:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return compute.call()
	var key := var_to_bytes(input)
	if key.is_empty() or key.size() > MAX_INPUT_BYTES:
		return compute.call()
	var entries: Dictionary = _operations.get_or_add(operation, {})
	var cached: Array = entries.get(key, [])
	if not cached.is_empty() and cached[0] == input:
		entries.erase(key)
		entries[key] = cached
		var result: Variant = cached[1]
		return result.duplicate(true) if result is Array or result is Dictionary else result
	var result: Variant = compute.call()
	var detached: Variant = bytes_to_var(key)
	if detached == input:
		if entries.size() >= MAX_ENTRIES_PER_OPERATION:
			var oldest: Variant = entries.keys()[0]
			entries.erase(oldest)
		var stored: Variant = result.duplicate(true) if result is Array or result is Dictionary else result
		entries[key] = [detached, stored]
	return result
