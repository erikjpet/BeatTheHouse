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
		failure = await _fight_night_bet(app)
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


# Warn Brawlers opens the betting book. Either reply must finish the
# request, even though the request ID names the choice to sit out.
func _fight_night_bet(app: FoundationMain) -> String:
	var modifiers := {"home_archetype_id": "back_alley", "scenario_pins": {"bar": "bar_fight_night"}}
	if not app.start_foundation_run("SCENARIO-FIGHT-NIGHT", {"modifiers": modifiers}, false) \
			or not app.generator.travel_environment_result(app.run_state, "bar", true).get("ok", false):
		return "Could not enter Fight Night."
	app._refresh()
	if not await _advance(app, "brace_exit") or not await _advance(app, "warn_brawlers"):
		return "Could not open the Fight Night betting book."
	var cash := app.run_state.bankroll
	var result := app.resolve_event_choice("scenario_fight_night_swing_bet", "take_the_other_corner")
	if not result.get("ok", false) or app.run_state.bankroll != cash - 20 or app.run_state.suspicion_level() != 1:
		return "Fight Night did not settle the seeded bet."
	if not app._autosave_foundation_run("Fight Night", true) or not app.load_foundation_run():
		return "Could not restore the settled Fight Night bet."
	await process_frame
	if not app.run_state.advance_environment_turns(1).get("ok", false) or app.run_state.bankroll != cash - 20:
		return "The settled Fight Night bet blocked the next turn or paid again."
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
