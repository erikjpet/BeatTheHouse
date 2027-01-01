@abstract
extends GameModule


@abstract func _legacy_ticket_state(machine: Dictionary, environment: Dictionary) -> Dictionary


# The portable pile wins. Import an old machine's tickets only on first use.
func _load_ticket_pile(run_state: RunState, environment: Dictionary, machine: Dictionary) -> Dictionary:
	if run_state == null:
		return {}
	var portable := run_state.portable_ticket_state(get_id(), environment)
	if not portable.is_empty():
		return portable
	var legacy := _legacy_ticket_state(machine, environment)
	if legacy.is_empty():
		return {}
	run_state.remember_portable_ticket_state(get_id(), environment, legacy)
	return run_state.portable_ticket_state(get_id(), environment)


func _store_ticket_machine(ticket_kind: String, environment: Dictionary, machine: Dictionary, run_state: RunState, player_state: Dictionary) -> void:
	var game_id := get_id()
	var portable := RunState.compact_portable_ticket_state(game_id, player_state, false)
	RunState._apply_portable_ticket_state_to_machine(ticket_kind, portable, machine)
	var prior: Variant = environment.get("game_states")
	var states: Dictionary = prior.duplicate(false) if prior is Dictionary else {}
	states[game_id] = machine
	environment["game_states"] = states
	if run_state != null:
		run_state.remember_portable_ticket_state(game_id, environment, portable)


func _redeemer_label(environment: Dictionary) -> String:
	var counter := _lottery_counter_config(environment)
	var configured := str(counter.get("staff_label", "")).strip_edges()
	if not configured.is_empty():
		return configured
	var scene_type := str(environment.get("visual_context", {}).get("scene_type", ""))
	if scene_type == "bar" or str(environment.get("archetype_id", "")) == "bar":
		return "Bartender"
	return "Counter Staff"


func _lottery_counter_config(environment: Dictionary) -> Dictionary:
	var flags := _copy_dict(environment.get("local_narrative_flags", {}))
	return _copy_dict(flags.get("lottery_counter", {}))


func _counter_host_object_id(environment: Dictionary) -> String:
	var counter := _lottery_counter_config(environment)
	var services: Variant = counter.get("service_game_ids")
	if services is not Array or not services.has(get_id()):
		return ""
	return str(counter.get("host_object_id", "")).strip_edges()


func _counter_staff(environment: Dictionary, suspicion: int, phase: String, serving: bool, stock: int) -> Dictionary:
	var staff_state := "idle"
	if suspicion >= 70:
		staff_state = "refusing"
	elif suspicion >= 45:
		staff_state = "suspicious"
	elif suspicion >= 20:
		staff_state = "watching"
	elif phase == "redemption_ready":
		staff_state = "paying_out"
	elif serving:
		staff_state = "serving"
	elif stock <= 0:
		staff_state = "bored"
	return {
		"id": "counter_staff",
		"label": _redeemer_label(environment),
		"state": staff_state,
		"material_energy": "alert" if staff_state in ["watching", "suspicious", "refusing"] else "working" if staff_state in ["serving", "paying_out"] else "ambient",
	}
