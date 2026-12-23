extends GameModule
## Each physical cabinet keeps its own state, even when its game repeats.
## The first cabinet keeps the existing unsuffixed key for saved runs.


func _cabinet_state_key(environment: Dictionary) -> String:
	var id := get_id()
	var key := transient_state_key_context()
	if key == id or key.begins_with(id + ":"):
		return key
	var active: Variant = environment.get("active_game_state_keys")
	if active is Dictionary:
		key = str(active.get(id, id)).strip_edges()
		if key == id or key.begins_with(id + ":"):
			return key
	return id


func _cabinet_result(result: Dictionary, environment: Dictionary) -> Dictionary:
	# Settlement outlives the module's transient context. Route the stored
	# result back to the machine that played the hand or spin.
	var key := _cabinet_state_key(environment)
	if key != get_id() and not result.is_empty():
		result["game_state_key"] = key
	return result


func generate_environment_fixture_states(run_state: RunState, environment: Dictionary, rng: RngStream, fixture_count: int) -> Dictionary:
	# RunGenerator already seeded the first cabinet. Never reroll a saved one.
	var saved: Dictionary = environment.get("game_states", {})
	var previous := transient_state_key_context()
	var result := {}
	for index in range(2, fixture_count + 1):
		var key := "%s:%d" % [get_id(), index]
		if saved.has(key):
			continue
		set_transient_state_key_context(key)
		var machine := generate_environment_state(run_state, environment, rng.fork(key))
		environment_state_generated(run_state, environment, machine)
		result[key] = machine
	set_transient_state_key_context(previous)
	return result


func environment_object_state_for_state_key(run_state: RunState, environment: Dictionary, state_key: String) -> Dictionary:
	var previous := transient_state_key_context()
	# Reading a neighbor's display is not a seat change. Keep any pending
	# video poker hint on the active machine intact.
	super.set_transient_state_key_context(state_key)
	var preview := environment_object_state(run_state, environment)
	super.set_transient_state_key_context(previous)
	return preview
