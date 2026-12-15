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
	var opened := {}
	var failures: Array[String] = []
	for row: Array in ROOMS:
		var venue := str(row[0])
		if not app.start_foundation_run("ROOM-GAMES-" + venue, {}, false):
			failures.append("Could not start a normal run for " + venue)
			break
		var run := app.run_state
		run.bankroll = 200
		run.grand_casino_chips = 200
		var archetype := app.library.environment_archetype(venue)
		var room := EnvironmentInstance.from_archetype_layer(archetype, str(row[1]), 1, run.create_rng("fixtures"), app.library)
		if venue == "corner_store":
			# This store can roll four different cabinets.
			for index in range(24):
				if "claw_machine" in room.game_ids:
					break
				room = EnvironmentInstance.from_archetype(archetype, 1, run.create_rng("store-%d" % index), app.library)
		if not run.set_environment(room.to_dict()).get("ok", false):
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


func _open_and_leave(app: FoundationMain, game_id: String) -> String:
	var object_id := ""
	for row: Dictionary in app._interactable_object_view_list():
		if row.get("object_type") == "game" and row.get("source_id") == game_id and row.get("enabled", true):
			object_id = str(row.id)
			break
	if object_id.is_empty() or not app.activate_interactable_object(object_id):
		return "No playable room object accepted activation."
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
