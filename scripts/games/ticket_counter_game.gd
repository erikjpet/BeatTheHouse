extends GameModule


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
