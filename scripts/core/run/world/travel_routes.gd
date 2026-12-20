extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const TownStateScript := preload("res://scripts/core/town/town_state.gd")


static func route_status(run: RunState, route_data: Dictionary) -> Dictionary:
	var cost := _route_cost(run, route_data)
	var status := {
		"available": true,
		"disabled_reason": "",
		"cost": cost,
		"risk": _town_adjusted_travel_risk_band(run, str(route_data.get("risk", ""))),
		"suspicion_delta": int(route_data.get("suspicion_delta", 0)),
		"distance": str(route_data.get("distance", "near")),
		"risk_decay": run.travel_risk_decay(route_data),
		"condition_text": str(route_data.get("condition_text", "")),
		"hidden": false,
		"requires_travel_count_min": maxi(0, int(route_data.get("requires_travel_count_min", 0))),
		"travel_count": run.environment_travel_count(),
	}
	if run.is_tutorial_run():
		var regular_cost := _regular_route_cost(run, route_data)
		if cost != regular_cost:
			status["regular_cost"] = regular_cost
	var route_target_id := str(route_data.get(
		"target_node_id",
		route_data.get("destination_archetype", route_data.get("id", ""))
	)).strip_edges()
	if not RunState.GRAND_CASINO_ARCHETYPE_IDS.has(route_target_id) and run.grand_casino_outward_travel_locked():
		status["available"] = false
		status["disabled_reason"] = RunState.GRAND_CASINO_ROURKE_TRAVEL_LOCK_MESSAGE
		return _finalize_travel_route_status(run, status, route_data)
	if _route_locked_hint_enabled(route_data):
		status["locked"] = false
	var lock_remaining := run.current_travel_lock_remaining()
	if lock_remaining > 0:
		status["available"] = false
		status["disabled_reason"] = _travel_lock_disabled_reason(run, lock_remaining)
		status["travel_lock_remaining"] = lock_remaining
		return _finalize_travel_route_status(run, status, route_data)
	var required_travel_count := int(status.get("requires_travel_count_min", 0))
	if required_travel_count > run.environment_travel_count():
		status["available"] = false
		status["hidden"] = bool(route_data.get("hide_until_travel_count_met", false))
		status["disabled_reason"] = str(route_data.get("travel_count_condition_text", route_data.get("condition_text", "Travel farther before this route appears.")))
		if bool(status.get("hidden", false)) and _route_locked_hint_enabled(route_data):
			_apply_locked_route_hint(status)
		return _finalize_travel_route_status(run, status, route_data)
	var route_window := _route_availability_status(run, route_data)
	var active_count_getaway_route: bool = run._crew_run_facade.crew_heist_getaway_route_open(run.current_world_node_id(), route_target_id)
	status["venue_hours_override"] = active_count_getaway_route
	if not bool(route_window.get("available", true)) and not active_count_getaway_route:
		status["available"] = false
		status["disabled_reason"] = str(route_window.get("disabled_reason", "This route is closed right now."))
		status["availability_window"] = JsonCoerceScript._copy_dict(route_window.get("availability_window", {}))
		status["availability_turn"] = int(route_window.get("availability_turn", 0))
		return _finalize_travel_route_status(run, status, route_data)
	var required_flags := JsonCoerceScript._copy_dict(route_data.get("requires_flags", {}))
	for key in required_flags.keys():
		if run.narrative_flags.get(str(key), null) != required_flags[key]:
			status["available"] = false
			status["hidden"] = true
			status["disabled_reason"] = str(route_data.get("condition_text", "A route condition is not met."))
			if _route_locked_hint_enabled(route_data):
				_apply_locked_route_hint(status)
			return _finalize_travel_route_status(run, status, route_data)
	for flag_id in JsonCoerceScript._copy_array(route_data.get("blocked_by_flags", [])):
		if bool(run.narrative_flags.get(str(flag_id), false)):
			status["available"] = false
			status["disabled_reason"] = "This route is closed for now."
			return _finalize_travel_route_status(run, status, route_data)
	if cost > run.bankroll:
		status["available"] = false
		status["disabled_reason"] = "Not enough bankroll for this route."
	return _finalize_travel_route_status(run, status, route_data)


static func _route_cost(run: RunState, route_data: Dictionary) -> int:
	var tutorial_override := _tutorial_travel_route_cost_override(run, route_data)
	if tutorial_override >= 0:
		return tutorial_override
	return _regular_route_cost(run, route_data)


static func _regular_route_cost(run: RunState, route_data: Dictionary) -> int:
	var base_cost := maxi(0, int(route_data.get("cost", 0)))
	if bool(route_data.get("local_casino_room", false)):
		return base_cost
	if _route_is_walk(route_data):
		return 0
	var current_archetype_id := str(run.current_environment.get("archetype_id", run.current_environment.get("id", ""))).strip_edges()
	if current_archetype_id.is_empty():
		return base_cost
	var target_node_id := str(route_data.get(
		"target_node_id",
		route_data.get("destination_archetype", route_data.get("id", ""))
	)).strip_edges()
	if run._crew_run_facade.crew_heist_travel_comped(run.current_world_node_id(), target_node_id):
		return 0
	var free_from_archetypes := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(route_data.get("free_from_archetypes", [])))
	if free_from_archetypes.has(current_archetype_id):
		return 0
	var multiplier := 1.0
	if run.town_state != null:
		multiplier = maxf(0.0, float(run.town_state.travel_modifier_profile().get("cost_multiplier", 1.0)))
	var adjusted := maxi(0, int(round(float(base_cost) * multiplier)))
	if bool(run.narrative_flags.get("crew_rook_ride_active", false)):
		var discount := clampi(int(run.narrative_flags.get("crew_rook_ride_discount_percent", 0)), 0, 100)
		adjusted = maxi(0, int(ceil(float(adjusted) * float(100 - discount) / 100.0)))
	return adjusted


static func _tutorial_travel_route_cost_override(run: RunState, route_data: Dictionary) -> int:
	if not run.is_tutorial_run() or bool(route_data.get("local_casino_room", false)):
		return -1
	var modifiers := run.challenge_modifiers()
	var overrides_value: Variant = modifiers.get("tutorial_travel_cost_overrides", {})
	if typeof(overrides_value) != TYPE_DICTIONARY:
		return -1
	var overrides: Dictionary = overrides_value
	var target_id := str(route_data.get(
		"destination_archetype",
		route_data.get("target_node_id", route_data.get("id", ""))
	)).strip_edges()
	if target_id.is_empty() or not overrides.has(target_id):
		return -1
	return maxi(0, int(overrides.get(target_id, 0)))


static func _route_is_walk(route_data: Dictionary) -> bool:
	var explicit_kind := str(route_data.get("travel_method_kind", "")).strip_edges().to_lower()
	if not explicit_kind.is_empty():
		return explicit_kind == "walk"
	var method := str(route_data.get("travel_method", route_data.get("method", ""))).strip_edges().to_lower()
	if not method.is_empty():
		return method == "walk" or method.contains("walk")
	return str(route_data.get("distance", "")).strip_edges().to_lower() == "near"


static func _route_locked_hint_enabled(route_data: Dictionary) -> bool:
	return bool(route_data.get("locked_hint", false))


static func _apply_locked_route_hint(status: Dictionary) -> void:
	status["hidden"] = false
	status["locked"] = true


static func route_preview(run: RunState, route_data: Dictionary, destination_archetype: Dictionary, destination_environment: Dictionary = {}, full_preview: bool = false) -> Dictionary:
	var archetype_id := str(destination_archetype.get("id", route_data.get("destination_archetype", ""))).strip_edges()
	var tier := int(destination_archetype.get("tier", destination_environment.get("tier", 1)))
	var kind := str(destination_archetype.get("kind", destination_environment.get("kind", "")))
	var preview := {
		"level": "full" if full_preview else "partial",
		"destination_archetype": archetype_id,
		"kind": kind,
		"tier": tier,
		"lines": [],
	}
	var source_environment := destination_environment if full_preview and not destination_environment.is_empty() else {}
	var game_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(source_environment.get("game_ids", [])))
	var service_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(source_environment.get("service_ids", [])))
	var lender_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(source_environment.get("lender_hooks", [])))
	var item_ids := _travel_item_offer_ids(JsonCoerceScript._copy_array(source_environment.get("item_offers", [])))
	if not source_environment.has("game_ids"):
		game_ids = run._unique_strings(JsonCoerceScript._copy_array(destination_archetype.get("required_game_ids", [])) + JsonCoerceScript._copy_array(destination_archetype.get("game_pool", [])))
	if service_ids.is_empty():
		service_ids = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(destination_archetype.get("service_pool", [])))
	if lender_ids.is_empty():
		lender_ids = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(destination_archetype.get("lender_hooks", [])))
	if item_ids.is_empty():
		item_ids = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(destination_archetype.get("item_pool", [])))
	var game_range := _travel_count_range(destination_archetype.get("game_count", game_ids.size()), game_ids.size())
	var item_range := _travel_count_range(destination_archetype.get("item_count", item_ids.size()), item_ids.size())
	preview["game_count_min"] = int(game_range[0])
	preview["game_count_max"] = int(game_range[1])
	preview["item_count_min"] = int(item_range[0])
	preview["item_count_max"] = int(item_range[1])
	preview["service_count"] = service_ids.size()
	preview["lender_count"] = lender_ids.size()
	preview["travel_locked_actions"] = maxi(0, int(
		destination_environment.get("travel_locked_actions", destination_archetype.get("travel_locked_actions", 0))
		if full_preview else destination_archetype.get("travel_locked_actions", 0)
	))
	var lines: Array = []
	lines.append("Preview: tier %d %s." % [tier, kind])
	var heard := run.heard_rumor_for_node(archetype_id)
	if not full_preview and not heard.is_empty():
		preview["level"] = "heard"
		preview["heard_rumor"] = heard.duplicate(true)
		lines.append("Heard: %s" % str(heard.get("line", "")))
	if full_preview:
		preview["game_ids"] = game_ids.duplicate(true)
		preview["service_ids"] = service_ids.duplicate(true)
		preview["lender_ids"] = lender_ids.duplicate(true)
		preview["item_ids"] = item_ids.duplicate(true)
		lines.append("Scout: games %s." % _travel_id_list_text(game_ids, "none"))
		if not service_ids.is_empty() or not lender_ids.is_empty():
			lines.append("Scout: services %s; lenders %s." % [_travel_id_list_text(service_ids, "none"), _travel_id_list_text(lender_ids, "none")])
		if not item_ids.is_empty():
			lines.append("Scout: shop can show %s." % _travel_id_list_text(item_ids.slice(0, 4), "no items"))
	else:
		lines.append("Likely: %s, %s." % [_travel_count_range_label("game", game_range), _travel_count_range_label("item", item_range)])
		if service_ids.size() > 0 or lender_ids.size() > 0:
			lines.append("Known hooks: %d service(s), %d lender(s)." % [service_ids.size(), lender_ids.size()])
	var locked_actions := int(preview.get("travel_locked_actions", 0))
	if locked_actions > 0:
		lines.append("Boarding locks travel for %d action(s)." % locked_actions)
	preview["lines"] = lines
	return preview


static func route_risk_preview(run: RunState, route_data: Dictionary) -> Dictionary:
	var risk_event := JsonCoerceScript._copy_dict(route_data.get("risk_event", {}))
	if risk_event.is_empty():
		return {}
	var chance_multiplier := 1.0
	if run.town_state != null:
		chance_multiplier = maxf(0.0, float(run.town_state.travel_modifier_profile().get("risk_multiplier", 1.0)))
	var chance := clampi(int(round(float(risk_event.get("chance_percent", 0)) * chance_multiplier)), 0, 100)
	if chance <= 0:
		return {}
	var event_id := str(risk_event.get("id", "travel_risk")).strip_edges()
	return {
		"id": event_id,
		"label": str(risk_event.get("label", event_id.replace("_", " ").capitalize())),
		"chance_percent": chance,
		"bankroll_delta": int(risk_event.get("bankroll_delta", 0)),
		"suspicion_delta": int(risk_event.get("suspicion_delta", 0)),
		"message": str(risk_event.get("message", "")),
	}


static func route_risk(run: RunState, route_data: Dictionary, route_id: String = "") -> Dictionary:
	var risk := route_risk_preview(run, route_data)
	if risk.is_empty():
		return {"triggered": false, "chance_percent": 0, "roll": 0}
	var resolved_route_id := route_id.strip_edges()
	if resolved_route_id.is_empty():
		resolved_route_id = str(route_data.get("id", route_data.get("destination_archetype", ""))).strip_edges()
	var source_environment_id := str(run.current_environment.get("id", "")).strip_edges()
	var seed_source := "%s|%d|%s|%s|%d" % [
		run.seed_text,
		run.seed_value,
		source_environment_id,
		resolved_route_id,
		run.environment_travel_count(),
	]
	var roll := (RunState.text_to_seed(seed_source) % 100) + 1
	var triggered := roll <= int(risk.get("chance_percent", 0))
	risk["roll"] = roll
	risk["triggered"] = triggered
	if not triggered:
		risk["bankroll_delta"] = 0
		risk["suspicion_delta"] = 0
		risk["message"] = ""
	return risk


static func perform_sweep_wait_action(run: RunState) -> Dictionary:
	var status := run.sweep_wait_action_status()
	if not bool(status.get("enabled", false)):
		return {"ok": false, "message": "There is no sweep to wait out."}
	var before := int(status.get("remaining_actions", 0))
	var advance_result := run.advance_environment_turns(1)
	if not bool(advance_result.get("ok", false)):
		return {"ok": false, "message": "The sweep boundary could not advance safely.", "errors": JsonCoerceScript._copy_array(advance_result.get("errors", []))}
	var after := run.current_travel_lock_remaining()
	return {
		"ok": true,
		"action_id": "wait_out_police_sweep",
		"actions_advanced": 1,
		"remaining_actions": after,
		"travel_reopened": after <= 0,
		"message": "The cruisers move on. Travel is open." if after <= 0 else "Keep your head down. %d more action%s." % [after, "" if after == 1 else "s"],
		"previous_remaining_actions": before,
	}


static func _travel_lock_disabled_reason(run: RunState, lock_remaining: int) -> String:
	var actions := maxi(0, lock_remaining)
	var noun := "action" if actions == 1 else "actions"
	var archetype_id := str(run.current_environment.get("archetype_id", ""))
	if archetype_id == "delta_queen":
		return "The River Queen is out on the river for %d more %s." % [actions, noun]
	return "Travel unlocks after %d more %s." % [actions, noun]


static func _route_availability_status(run: RunState, route_data: Dictionary) -> Dictionary:
	var window := JsonCoerceScript._copy_dict(route_data.get("availability_window", {}))
	if window.is_empty():
		return {"available": true}
	var period := maxi(1, int(window.get("period", 1)))
	var open_turns := JsonCoerceScript._int_array(window.get("open_turns", []))
	if open_turns.is_empty():
		return {"available": true}
	var current_turn := int(run.current_environment.get("turns", 0)) % period
	if open_turns.has(current_turn):
		return {
			"available": true,
			"availability_window": window,
			"availability_turn": current_turn,
		}
	return {
		"available": false,
		"disabled_reason": str(window.get("closed_text", "This route is closed right now.")),
		"availability_window": window,
		"availability_turn": current_turn,
	}


static func _finalize_travel_route_status(run: RunState, status: Dictionary, route_data: Dictionary) -> Dictionary:
	var finalized := status.duplicate(true)
	if run.town_state != null:
		finalized["weather"] = run.town_state.weather_now()
	var risk_preview := route_risk_preview(run, route_data)
	if not risk_preview.is_empty():
		finalized["risk_event"] = risk_preview
	var risk_text := str(route_data.get("risk_text", "")).strip_edges()
	if not risk_text.is_empty():
		finalized["risk_text"] = risk_text
	var unlock_conditions := _travel_unlock_conditions(run, route_data, finalized)
	finalized["unlock_conditions"] = unlock_conditions
	var disabled_reason := str(finalized.get("disabled_reason", "")).strip_edges()
	if not disabled_reason.is_empty():
		finalized["unlock_summary"] = disabled_reason
	elif not unlock_conditions.is_empty():
		finalized["unlock_summary"] = "; ".join(unlock_conditions)
	else:
		finalized["unlock_summary"] = ""
	return finalized


static func _town_adjusted_travel_risk_band(run: RunState, base_band: String) -> String:
	if run.town_state == null:
		return base_band
	var normalized := base_band.strip_edges().to_lower()
	var index := TownStateScript.RISK_BANDS.find(normalized)
	if index < 0:
		return base_band
	var delta := int(run.town_state.travel_modifier_profile().get("risk_band_delta", 0))
	return str(TownStateScript.RISK_BANDS[clampi(index + delta, 0, TownStateScript.RISK_BANDS.size() - 1)])


static func _travel_unlock_conditions(run: RunState, route_data: Dictionary, status: Dictionary) -> Array:
	var conditions: Array = []
	var condition_text := str(route_data.get("condition_text", "")).strip_edges()
	if not condition_text.is_empty():
		conditions.append(condition_text)
	var required_travel_count := maxi(0, int(route_data.get("requires_travel_count_min", 0)))
	if required_travel_count > 0:
		conditions.append("Travel count %d/%d." % [run.environment_travel_count(), required_travel_count])
	var lock_remaining := maxi(0, int(status.get("travel_lock_remaining", 0)))
	if lock_remaining > 0:
		conditions.append(_travel_lock_disabled_reason(run, lock_remaining))
	var window := JsonCoerceScript._copy_dict(route_data.get("availability_window", {}))
	if not window.is_empty():
		var period := maxi(1, int(window.get("period", 1)))
		var open_turns := JsonCoerceScript._int_array(window.get("open_turns", []))
		if not open_turns.is_empty():
			conditions.append("Open on schedule turns %s of %d." % [", ".join(_int_text_array(open_turns)), period])
	var required_flags := JsonCoerceScript._copy_dict(route_data.get("requires_flags", {}))
	if not required_flags.is_empty() and condition_text.is_empty():
		conditions.append("Needs route intel.")
	var blocked_flags := JsonCoerceScript._copy_array(route_data.get("blocked_by_flags", []))
	if not blocked_flags.is_empty():
		conditions.append("Can close after story choices.")
	var cost := maxi(0, int(status.get("cost", route_data.get("cost", 0))))
	if cost > run.bankroll:
		conditions.append("Needs %d bankroll." % cost)
	return conditions


static func _travel_item_offer_ids(item_offers: Array) -> Array:
	var ids: Array = []
	for offer_value in item_offers:
		if typeof(offer_value) == TYPE_DICTIONARY:
			var item_id := str((offer_value as Dictionary).get("id", "")).strip_edges()
			if not item_id.is_empty() and not ids.has(item_id):
				ids.append(item_id)
	return ids


static func _travel_count_range(value: Variant, fallback_count: int) -> Array:
	if typeof(value) == TYPE_ARRAY:
		var values := JsonCoerceScript._int_array(value)
		if values.is_empty():
			return [maxi(0, fallback_count), maxi(0, fallback_count)]
		var min_count: int = int(values[0])
		var max_count: int = int(values[0])
		for count_value in values:
			min_count = mini(min_count, int(count_value))
			max_count = maxi(max_count, int(count_value))
		return [maxi(0, min_count), maxi(0, max_count)]
	var count := maxi(0, int(value))
	if count <= 0 and fallback_count > 0:
		count = fallback_count
	return [count, count]


static func _travel_count_range_label(noun: String, count_range: Array) -> String:
	var min_count := int(count_range[0]) if count_range.size() > 0 else 0
	var max_count := int(count_range[1]) if count_range.size() > 1 else min_count
	var plural := "%ss" % noun
	if min_count == max_count:
		return "%d %s" % [min_count, noun if min_count == 1 else plural]
	return "%d-%d %s" % [min_count, max_count, plural]


static func _travel_id_list_text(ids: Array, empty_text: String) -> String:
	var labels: Array = []
	for id_value in JsonCoerceScript._string_array(ids):
		labels.append(str(id_value).replace("_", " "))
	if labels.is_empty():
		return empty_text
	return ", ".join(labels)


static func _int_text_array(values: Array) -> Array:
	var result: Array = []
	for value in values:
		result.append(str(int(value)))
	return result
