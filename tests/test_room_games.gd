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
	app.autosave_slot_id = "test_room_games"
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
	if game_id in ["bar_dice", "roulette", "blackjack", "baccarat", "crew_draw_poker"]:
		if not app.environment_canvas.visible or app.environment_canvas.table_focus_object != "game:" + app.current_game_state_key:
			return "The table opened without focusing its room."
	if app.current_game.actions(app.run_state, app.run_state.current_environment).is_empty():
		return "The opened game offered no actions."
	if game_id == "slot":
		var failure := _check_fake_token(app)
		if not failure.is_empty():
			return failure
	if game_id == "claw_machine":
		var failure := _check_paid_claw_continue(app)
		if not failure.is_empty():
			return failure
	app.back_to_environment()
	if game_id == "claw_machine" and app.current_game != null:
		app._on_game_surface_action("claw_confirm", -1)
	for frame in range(60):
		if app.current_game == null:
			return ""
		await process_frame
	return "The player could not return to the room."


func _check_fake_token(app: FoundationMain) -> String:
	var slot := app.current_game as SlotGame
	var run := app.run_state
	var env := run.current_environment
	var before := run.bankroll
	var chips := run.grand_casino_chips
	var count := int(slot._read_machine(env).get("spin_count", 0))
	app._on_game_surface_action("slot_counterfeit", 0)
	if slot.surface_state(run, env).get("slot_token", {}).is_empty():
		return "Fake Token did not arm at the cabinet."
	app._on_game_surface_action("slot_token_cancel", 0)
	if run.bankroll != before or run.grand_casino_chips != chips or slot._read_machine(env).get("token_armed", false):
		return "Backing out of Fake Token consumed a wager or left the slot armed."
	app._on_game_surface_action("slot_counterfeit", 0)
	app._on_game_surface_action("slot_token_drop", 0)
	var machine := slot._read_machine(env)
	if int(machine.spin_count) != count + 1 or int(machine.get("token_cooldown", 0)) <= 0:
		return "A paid token drop did not settle exactly one spin and start a refill."
	if machine.get("token_armed", false) or run.bankroll != before + int(machine.last_net) or run.grand_casino_chips != chips:
		return "Fake Token did not settle in the current cabinet currency."
	if machine.slot_celebration_tier == "jackpot":
		app._on_game_surface_action("slot_handpay_acknowledge", 0)
	return ""


func _check_paid_claw_continue(app: FoundationMain) -> String:
	var before := app.run_state.bankroll
	app._on_game_surface_action("claw_play", -1)
	var paid: Dictionary = app.run_state.current_environment.game_states.get("claw_machine", {})
	if app.run_state.bankroll != before - 5 or paid.get("phase") != "aim":
		return "The normal cabinet did not charge exactly one paid attempt."
	var attempt := int(paid.get("attempt", 0))
	var variant := str(paid.get("variant", ""))
	app._prepare_foundation_run_save()
	app.save_service.wait_for_async_save()
	if app.save_service.save_run(app.run_state, app.autosave_slot_id) != OK or not app.load_foundation_run():
		return "Could not save and continue the paid cabinet."
	if not app.activate_interactable_object("game:claw_machine") \
			or app.current_game == null or app.current_game.get_id() != "claw_machine":
		return "Could not reopen the paid cabinet from the continued room."
	var restored: Dictionary = app.run_state.current_environment.game_states.get("claw_machine", {})
	if app.run_state.bankroll != before - 5 or restored.get("phase") != "aim" \
			or int(restored.get("attempt", 0)) != attempt or str(restored.get("variant", "")) != variant:
		return "Continue changed the cabinet, phase, or paid attempt."
	print("ROOM SAVE claw_machine / paid attempt restored")
	return ""
