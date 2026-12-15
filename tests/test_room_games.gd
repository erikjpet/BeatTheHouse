extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const ROOMS := [
	["gas_station_casino", "", ["scratch_tickets", "pull_tabs"]],
	["kitty_cat_lounge", "", ["bar_dice", "roulette"]],
	["grand_casino", "", ["slot", "video_poker", "coin_pusher", "blackjack", "craps"]],
	["grand_casino_high_limit", "", ["baccarat"]],
	["small_underground_casino", "back_room", ["crew_draw_poker"]],
	["corner_store", "", ["claw_machine"]],
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app: FoundationMain = MAIN.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = true
	await process_frame
	var opened := {}
	var failures: Array[String] = []
	for row: Array in ROOMS:
		var venue := str(row[0])
		var settings := {"modifiers": {"home_archetype_id": "back_alley"}}
		if not app.start_foundation_run("ROOM-GAMES-" + venue, settings, false):
			failures.append("Could not start a normal run for " + venue)
			break
		var run := app.run_state
		run.bankroll = 200
		run.grand_casino_chips = 200
		if venue == "gas_station_casino":
			if not app.select_travel_option(venue) or not app.confirm_selected_travel(true):
				failures.append("The trip from the alley to the Gas Station failed.")
				continue
			if app.travel_presentation_active:
				app.travel_cinematic_overlay.skip_to_receipt()
				app.travel_cinematic_overlay.acknowledge()
			for frame in range(120):
				if not app.travel_presentation_active and not app.travel_transition_active:
					break
				await process_frame
			if app.travel_presentation_active or app.travel_transition_active:
				failures.append("The Gas Station arrival did not finish.")
				continue
			app.back_to_environment()
		elif not _install_room(app, venue, str(row[1])):
			failures.append("Could not install the generated room " + venue)
			continue
		app._refresh()
		for game_id: String in row[2]:
			var failure := await _open_and_leave(app, game_id)
			if not failure.is_empty():
				failures.append("%s / %s: %s" % [venue, game_id, failure])
				break
			opened[game_id] = venue
			print("ROOM ENTRY ", game_id, " / ", venue)
	for definition: Dictionary in app.library.games:
		if not opened.has(definition.id):
			failures.append("No normal fixture opened for " + str(definition.id))
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.free()
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _install_room(app: FoundationMain, venue: String, layer: String) -> bool:
	var run := app.run_state
	var archetype := app.library.environment_archetype(venue)
	var room := EnvironmentInstance.from_archetype_layer(archetype, layer, 1, run.create_rng("fixtures"), app.library)
	if venue == "corner_store":
		# This store can roll four different cabinets.
		for index in range(24):
			if "claw_machine" in room.game_ids:
				break
			room = EnvironmentInstance.from_archetype(archetype, 1, run.create_rng("store-%d" % index), app.library)
	if not run.set_environment(room.to_dict()).get("ok", false):
		return false
	app._prepare_room_presentation_at_boundary()
	return true


func _open_and_leave(app: FoundationMain, game_id: String) -> String:
	var object_id := ""
	var action_key := ""
	for row: Dictionary in app._interactable_object_view_list():
		if row.get("object_type") == "game" and row.get("source_id") == game_id and row.get("enabled", true):
			object_id = str(row.get("object_id", ""))
			break
		# On a full Gas Station floor, Nell's counter sells the required Pull Tabs.
		for action: Dictionary in row.get("attached_room_actions", []):
			var record: Dictionary = action.get("record", {})
			if record.get("object_type") == "game" and record.get("source_id") == game_id and action.get("enabled", false):
				object_id = str(row.get("object_id", ""))
				action_key = str(action.get("key", ""))
				break
		if not object_id.is_empty():
			break
	if object_id.is_empty():
		var available := []
		for row: Dictionary in app._interactable_object_view_list():
			available.append(row.get("object_id", ""))
		return "No playable room object in %s" % [available]
	var activated := app.activate_interactable_object(object_id) if action_key.is_empty() else app._activate_attached_room_action(object_id, action_key)
	if not activated:
		return "The room rejected activation of " + object_id
	if app.current_game == null or app.current_game.get_id() != game_id or app.dev_game_test_mode:
		return "The room did not open its normal game module."
	if app.current_game.actions(app.run_state, app.run_state.current_environment).is_empty():
		return "The opened game offered no actions."
	app.back_to_environment()
	for frame in range(60):
		if app.current_game == null:
			return ""
		await process_frame
	return "The player could not return to the room."
