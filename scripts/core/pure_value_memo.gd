extends RefCounted

enum Mode { COPY, BORROW_FOR_COMPARISON, LOOKUP_ONLY }

const MAX_INPUT_BYTES := 128 * 1024
const MAX_ENTRIES_PER_OPERATION := 16

static var _operations: Dictionary = {}


## Borrowed hits must stay local to a read-only comparison.
## A short key can narrow the search for order-independent inputs.
## Hits still compare the entire input, including nested records.
static func get_value(operation: StringName, input: Variant, compute: Callable, mode := Mode.COPY, short_key: Variant = null, sorted_json_key := false) -> Variant:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return compute.call()
	var key := var_to_bytes(input if short_key == null else short_key)
	if key.is_empty() or key.size() > MAX_INPUT_BYTES:
		return compute.call()
	# Check the most recent inputs first. Comparing at most sixteen buffers
	# avoids hashing the entire room again to promote a hit.
	var entries: Array = _operations.get_or_add(operation, [])
	for index in range(entries.size() - 1, -1, -1):
		var cached: Array = entries[index]
		if cached[0] != key:
			# A save can reorder nested keys. For sorted JSON, check both
			# the full input and the exact encoding of the lookup fields.
			if not sorted_json_key or cached[1] != input:
				continue
			if JSON.stringify(short_key) != JSON.stringify(bytes_to_var(cached[0])):
				continue
			cached[0] = key
		elif cached[1] != input:
			continue
		if index != entries.size() - 1:
			entries.remove_at(index)
			entries.append(cached)
		var result: Variant = cached[2]
		if mode == Mode.BORROW_FOR_COMPARISON:
			return result
		return result.duplicate(true) if result is Array or result is Dictionary else result
	var result: Variant = compute.call()
	if mode == Mode.LOOKUP_ONLY:
		return result
	var full_key := key
	if short_key != null:
		full_key = var_to_bytes(input)
		if full_key.is_empty() or full_key.size() > MAX_INPUT_BYTES:
			return result
	var detached: Variant = bytes_to_var(full_key)
	if detached == input:
		if entries.size() >= MAX_ENTRIES_PER_OPERATION:
			entries.pop_front()
		var stored: Variant = result.duplicate(true) if result is Array or result is Dictionary else result
		entries.append([key, detached, stored])
	return result
