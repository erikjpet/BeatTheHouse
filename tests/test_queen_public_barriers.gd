extends SceneTree

const MAIN := preload("res://scenes/main.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app := MAIN.instantiate() as FoundationMain
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.autosave_slot_id = "test_queen_public_barriers"
	var failure := await _check_barrier(app, "delta_queen", "wedding_charter", "ceremony_rope", ["secure_ceremony_lane"])
	if failure.is_empty():
		app.user_settings.reduce_motion = true
		failure = await _check_barrier(app, "grand_casino", "convention_crowd", "table_block", ["read_booking_board", "sort_delegation_badges", "move_machine_markers"])
		app.user_settings.reduce_motion = false
	if failure.is_empty():
		failure = await _check_barrier(app, "beach", "storm_coming", "warning_flag", ["raise_warning_flag"], "town_action")
	if failure.is_empty():
		failure = await _paid_reply(app, "bar", "bar_fight_night", ["brace_exit", "warn_brawlers"],
				"scenario_fight_night_swing_bet", "take_the_other_corner", 20)
	if failure.is_empty():
		failure = await _paid_reply(app, "delta_queen", "delta_queen_wedding_charter",
				["secure_ceremony_lane", "recover_ring_case", "steady_best_man"], "scenario_wedding_best_man", "cover_one_hand", 12)
	if failure.is_empty():
		failure = await _paid_reply(app, "gas_station_casino", "gas_station_storm_shelter", ["close_rain_shutters"],
				"scenario_storm_shelter_corner", "cover_the_coffee", 5)
	if failure.is_empty():
		failure = await _paid_reply(app, "small_underground_casino", "punchline_debt_court",
				["form_hearing_aisle", "place_public_evidence", "call_room_witness"], "scenario_debt_court_office_hours", "settle_the_marker", 30)
	if not failure.is_empty():
		push_error(failure)
	quit(0 if failure.is_empty() else 1)


func _check_barrier(app: FoundationMain, venue: String, scenario: String, prop: String, commands: Array, expiry_boundary: String = "night_end") -> String:
	var scenario_id := "%s_%s" % [venue, scenario]
	var stable_id := "%s_%s" % [scenario_id, prop]
	var modifiers := {"home_archetype_id": "back_alley", "scenario_pins": {venue: scenario_id}}
	if not app.start_foundation_run("QUEEN-PUBLIC-BARRIERS", {"modifiers": modifiers}, false):
		return "Could not start the barrier run."
	var origin := app.run_state.current_world_node_id()
	var arrival := app.generator.travel_environment_result(app.run_state, venue, true)
	if not arrival.get("ok", false):
		return "Could not enter %s: %s" % [scenario_id, arrival.get("errors", [])]
	app._refresh()
	if scenario == "convention_crowd":
		var arrival_note := str(app.run_state.scenario_sequence_projection().get("last_feedback", ""))
		if arrival_note.is_empty() or app.report_view.environment_result_feedback_view().get("message") != arrival_note:
			return "Reduce Motion announced the booking board was read before the first action."
	var first := _barrier(app.run_state, stable_id)
	if first.is_empty() or _inspect_description(app, stable_id) != first.get("short_description"):
		return "%s did not publish an inspectable active room prop." % scenario_id
	for command in commands:
		if not await _advance(app, str(command)):
			return "%s did not offer or accept %s." % [scenario_id, command]
	if scenario == "wedding_charter" and not _confirm_highlighted_action(app):
		return "Confirm ignored the highlighted wedding action."
	var moved := _barrier(app.run_state, stable_id)
	if moved.is_empty() or moved.get("short_description") == first.get("short_description") \
			or _inspect_description(app, stable_id) != moved.get("short_description"):
		return "%s did not publish the changed barrier state." % scenario_id
	if not app._autosave_foundation_run("Barrier check", true) or not app.load_foundation_run():
		return "%s could not save and restore its changed barrier." % scenario_id
	await process_frame
	if _barrier(app.run_state, stable_id).get("short_description") != moved.get("short_description") \
			or _inspect_description(app, stable_id) != moved.get("short_description"):
		return "%s lost its changed barrier state on restore." % scenario_id
	var removed := app.run_state.scenario_sequence_apply_expiry_boundary(expiry_boundary, 1)
	if not removed.get("ok", false) or not removed.get("expired", false) or not _barrier(app.run_state, stable_id).is_empty():
		return "%s left an active barrier after cleanup: %s" % [scenario_id, removed.get("errors", [])]
	if not app.generator.travel_environment_result(app.run_state, origin, true).get("ok", false) \
			or not app.generator.travel_environment_result(app.run_state, venue, true).get("ok", false):
		return "%s blocked a return to the venue after cleanup." % scenario_id
	return "" if _barrier(app.run_state, stable_id).is_empty() else "%s brought back an expired barrier." % scenario_id


# Room requests name the free reply. Paying instead must also close the request.
func _paid_reply(app: FoundationMain, venue: String, scenario: String, commands: Array, event_id: String, choice: String, cost: int) -> String:
	var modifiers := {"home_archetype_id": "back_alley", "scenario_pins": {venue: scenario}}
	var run_seed := "SCENARIO-FIGHT-NIGHT" if venue == "bar" else "ROOM-DECISIONS"
	if not app.start_foundation_run(run_seed, {"modifiers": modifiers}, false):
		return "Could not start %s." % scenario
	if choice == "settle_the_marker":
		app.run_state.narrative_flags["underground_tip"] = true
		app.run_state.add_debt({"id": "note", "lender_id": "sal", "balance": 40, "principal": 40, "status": "active"})
	if not app.generator.travel_environment_result(app.run_state, venue, true).get("ok", false):
		return "Could not enter %s." % scenario
	app._refresh()
	for command in commands:
		if not await _advance(app, command):
			return "%s did not accept %s." % [scenario, command]
	var cash := app.run_state.bankroll
	var result := app.resolve_event_choice(event_id, choice)
	if not result.get("ok", false) or app.run_state.bankroll != cash - cost:
		return "%s did not settle." % choice
	if venue == "bar" and app.run_state.suspicion_level() != 1:
		return "Fight Night did not add heat for betting."
	if not app._autosave_foundation_run(scenario, true) or not app.load_foundation_run():
		return "Could not restore %s." % choice
	await process_frame
	if not app.run_state.advance_environment_turns(1).get("ok", false) or app.run_state.bankroll != cash - cost:
		return "%s blocked the next turn or paid again." % choice
	if choice == "settle_the_marker" and not app.run_state.debt.is_empty():
		return "The Collector left the paid marker open."
	return ""


func _confirm_highlighted_action(app: FoundationMain) -> bool:
	# Exercise the room controls without settling the wedding before the save.
	var room := PixelSceneCanvas.new()
	root.add_child(room)
	room.size = app.environment_canvas.size
	room.render_environment_snapshot(app._environment_view_snapshot())
	var activated: Array[String] = []
	room.object_activated.connect(func(id: String): activated.append(id))
	for record in app._interactable_object_view_list():
		var choices: Array = record.get("inline_actions", [])
		if choices.size() == 3 and choices[1].id == "recover_ring_case":
			room.set_selected_object(record.object_id)
			for action in ["ui_accept", "ui_down", "ui_accept"]:
				var event := InputEventAction.new()
				event.action = action
				event.pressed = true
				room._gui_input(event)
			room.free()
			return activated == [choices[1].emit_object_id, choices.back().emit_object_id]
	room.free()
	return false


func _barrier(run: RunState, stable_id: String) -> Dictionary:
	var snapshot: Dictionary = run.current_environment.get("scenario_render_snapshot", {})
	for value in snapshot.get("visual_objects", []):
		var record: Dictionary = value
		if record.get("stable_object_id") == stable_id and record.get("visible", true) \
				and record.get("presentation_mode") == "room":
			return record
	return {}


func _inspect_description(app: FoundationMain, stable_id: String) -> String:
	for value in app._interactable_object_view_list():
		var record: Dictionary = value
		if record.get("stable_object_id") == stable_id and record.get("interactive", false):
			return str(record.get("short_description", ""))
	return ""


func _advance(app: FoundationMain, command: String) -> bool:
	for value in app._interactable_object_view_list():
		var record: Dictionary = value
		for action_value in record.get("scenario_sequence_actions", []):
			var action: Dictionary = action_value
			if action.get("id") == command and action.get("enabled", true):
				var accepted := app._execute_scenario_sequence_action(record, action)
				await process_frame
				return accepted
	return false
