extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const ROOMS := [
	["gas_station_casino", "", ["scratch_tickets", "pull_tabs"]],
	["bar", "", ["bar_dice", "pull_tabs"]],
	["kitty_cat_lounge", "", ["bar_dice", "roulette"]],
	["grand_casino", "", ["slot", "video_poker", "coin_pusher", "blackjack", "craps"]],
	["grand_casino_high_limit", "", ["baccarat"]],
	["small_underground_casino", "club", []],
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
		if row[1] == "club":
			var door := app._interactable_object("environment_layer:casino")
			if not run.environment_layer_access_status("casino").get("hidden", false) \
					or str(door.get("label", "")).is_empty() or str(door.get("short_description", "")).is_empty() \
					or door.label == door.short_description or not door.get("available_actions", []).is_empty():
				failures.append("The undiscovered Punchline door should explain why it's closed without offering entry.")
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
	if game_id == "pull_tabs":
		var cabinet := app.current_game.surface_state(app.run_state, app.run_state.current_environment, {})
		for deal in cabinet.pull_tab_deals:
			if deal.has("top_prize_available") or deal.has("top_prize_remaining"):
				return "The dispenser exposed a sealed ticket's prize."
			for prize in deal.prize_rows:
				if prize.has("remaining"):
					return "The printed prize chart exposed live prize counts."
	if game_id == "slot":
		var failure := _check_reel_nudge(app)
		if not failure.is_empty():
			return failure
	if game_id == "coin_pusher":
		var failure := _check_pusher(app)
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


func _check_pusher(app: FoundationMain) -> String:
	if not app.environment_canvas.visible or app.room_focus_stage.object_id != "game:" + app.current_game_state_key:
		return "The pusher lost its room."
	var game := app.current_game as CoinPusherGame
	var machine := game._ensure_live_machine(app.run_state, app.run_state.current_environment)
	var margin := int(machine.alarm_tolerance_remaining)
	var cash := app.run_state.bankroll
	var pending := game._queued_drop_count(machine)
	app._on_game_surface_action("coin_pusher_rules", -1)
	if not app.game_surface_ui_state.get("coin_pusher_rules_open", false):
		return "The pusher rules did not open."
	app._on_game_surface_action("coin_pusher_drop", -1)
	app._on_game_surface_action("coin_pusher_rules", -1)
	if app.game_surface_ui_state.get("coin_pusher_rules_open", false) or game._queued_drop_count(machine) != pending or app.run_state.bankroll != cash:
		return "Closing the cabinet rules should return to play without dropping a coin."
	app._on_game_surface_action("coin_pusher_nudge", -1)
	if int(machine.alarm_tolerance_remaining) >= margin or app.run_state.bankroll != cash:
		return "A nudge should spend tilt tolerance without starting a wager."
	var tap: Dictionary = machine.live_session.input_trace.back()
	if tap.kind != "nudge" or tap.x != 0 or tap.y != -1200:
		return "A forward tap changed the tuned pusher impulse."
	var rng := RngStream.new()
	rng.configure(42)
	var sim := CoinPusherSolverApi.create_machine(rng, machine.simulation.machine_definition)
	var shape := {"z": 5700, "height": CoinPusherSolverApi.COIN_HEIGHT, "radius": CoinPusherSolverApi.COIN_RADIUS}
	var coin := CoinPusherSolverApi.add_feature(sim, "coin", "loose", 50000, 23500, shape)
	coin["support_kind"] = "body"
	coin["support_ids"] = ["already_collected"]
	coin["sleeping"] = true
	coin["rest_state"] = "resting"
	shape.z += coin.height
	var stacked := CoinPusherSolverApi.add_feature(sim, "coin", "stacked", 50000, 23500, shape)
	stacked["support_kind"] = "body"
	stacked["support_ids"] = [coin.id]
	stacked["sleeping"] = true
	stacked["rest_state"] = "resting"
	CoinPusherSolverApi.step_ticks(sim, {"motor_enabled": false}, 1)
	var result := CoinPusherSolverApi.settle(sim, false, 120)
	if not result.settled or sim.bodies.size() != 2 or sim.bodies[0].z != CoinPusherSolverApi.DECK_Z \
			or sim.bodies[1].z > CoinPusherSolverApi.COIN_HEIGHT:
		return "A coin stayed suspended after its support was collected."
	var ridge := {"pucks": [{}, {}, {}, {}, {}, {}], "puck_schedule": [{"spawn_action": 1}, {"spawn_action": 2}]}
	JackpotRidgeVariation.prepare_action(ridge, 20)
	if ridge.pucks.size() != 7 or ridge.schedule_cursor != 1:
		return "A held drop emptied the prize backlog onto the deck."
	JackpotRidgeVariation.prepare_action(ridge, 21)
	if ridge.pucks.size() != 8 or ridge.schedule_cursor != 2:
		return "A scheduled puck was lost after a held drop."
	for variant_id in ["quarter_falls", "jackpot_ridge", "vault_drop"]:
		var failure := _check_coin_win(game, variant_id, rng)
		if not failure.is_empty():
			return variant_id + ": " + failure
		var board: Dictionary = game._machine_definition(variant_id).apparatus
		for target: Dictionary in board.targets:
			var rows_above := {}
			for peg: Dictionary in board.pegs:
				if peg.z - peg.r > target.z + target.mouth_radius:
					rows_above[peg.z] = true
			if rows_above.size() < 2:
				return "%s can catch a coin before it clears two peg rows." % target.id
	var relay := {"variation_id": "jackpot_ridge", "live_session": {"open": true}, "simulation": sim}
	var apparatus: Dictionary = game._definition_for_machine(relay).apparatus
	for cup: Dictionary in apparatus.targets:
		game._catch_coin(relay, {"target_id": cup.id}, cup.reward)
		if relay.drop_queue.back().nozzle_id != apparatus.nozzles[int(cup.reward.relay) - 1].id:
			return "The Ridge replay went to the wrong chute."
	if game._queued_drop_count(relay) != 4 or relay.catcher_lights != 0 or game._queued_drop_total(relay) != 0:
		return "Lighting the Ridge cups should give three replays and one free coin."
	var last := {"target_id": apparatus.targets[0].id, "metadata": {"provenance": {"chain_depth": apparatus.chain_depth_cap}}}
	game._catch_coin(relay, last, apparatus.targets[0].reward)
	if game._queued_drop_count(relay) != 4:
		return "A completed catcher chain kept feeding itself."
	var vault := {"fragments": [{"id": "a"}, {"id": "b"}, {"id": "c"}],
		"vault_cells": [{"kind": "cash", "cash": 8}, {"kind": "jackpot"}], "meter_value": 165}
	for id in ["a", "b", "c"]:
		VaultDropVariation.apply_physical_events(vault, [{"body_kind": "fragment", "metadata": {"feature_id": id}, "outcome": "tray"}])
		if id != "c" and vault.banked_fragments > 0:
			return "A partial key opened the vault."
	var door := VaultDropVariation.open_cell(vault, 1)
	if not door.ok or door.cash != 165 or vault.banked_fragments != 0 or VaultDropVariation.open_cell(vault, 1).ok:
		return "A complete key must open exactly one door."
	vault.meter_value = 120
	if vault.vault_cells[1].paid_jackpot != 165:
		return "The meter reset changed the value of a previously opened door."
	return ""


func _check_coin_win(game: CoinPusherGame, variant_id: String, rng: RngStream) -> String:
	var run := RunState.new()
	var before := run.bankroll
	var sim := CoinPusherSolverApi.create_machine(rng, game._machine_definition(variant_id))
	var machine := {"simulation": sim, "variation_id": variant_id, "live_session": {"open": true},
		"variation_state": {"armed_multipliers": [{"remaining": 1, "multiplier": 3}]}}
	var view := {}
	# Two separate landings, a side loss and a prize that still needs Collect.
	for x in [31000, 68000]:
		CoinPusherSolverApi.add_feature(sim, "coin", "cash", x, 2000, {"value": 2})
		if x == 31000:
			CoinPusherSolverApi.add_feature(sim, "coin", "lost", 0, 2000, {"value": 9})
			CoinPusherSolverApi.add_feature(sim, "prize", "pending", 50000, 2000, {"value": 8})
		var crossing := CoinPusherSolverApi.step_ticks(sim, {"motor_enabled": false}, 1)
		game._consume_live_physics_events(run, {}, machine, crossing.events)
		game._cabinet_feedback(view, machine, machine.live_session, sim)
		if view.coin_pusher_front_falls.is_empty() or view.coin_pusher_front_falls.back().x != x:
			return "A paying coin did not mark its own crossing."
		if x == 31000 and (not view.coin_pusher_win.is_empty() or run.bankroll != before):
			return "The cabinet paid before the coin reached the tray."
		var landing := CoinPusherSolverApi.step_ticks(sim, {"motor_enabled": false}, 30)
		game._consume_live_physics_events(run, {}, machine, landing.events)
	game._consume_live_physics_events(run, {}, machine, [])
	game._cabinet_feedback(view, machine, machine.live_session, sim)
	var expected := 8 if variant_id == "jackpot_ridge" else 4
	if run.bankroll - before != expected or view.coin_pusher_win.get("cash") != expected \
			or view.coin_pusher_win.get("count") != 2 or sim.tray_ledger.size() != 1:
		return "The displayed cascade must match the coins credited exactly once."
	sim.tick += 600
	game._cabinet_feedback(view, machine, machine.live_session, sim)
	if not view.coin_pusher_win.is_empty() or view.coin_pusher_coins_paid != expected:
		return "The meter should return to the session total after a cascade."
	return ""


func _check_reel_nudge(app: FoundationMain) -> String:
	const Rooms := preload("res://scripts/ui/rooms/environment_interaction_view_model.gd")
	var definition := app.library.game("slot")
	var card := app.environment_canvas._info
	var safe := Rooms.game_risk_summary(definition, {"suspicion_delta": 0})
	var risky := Rooms.game_risk_summary(definition, {"suspicion_delta": 18})
	if card.body_lines({"type": "game", "risk_summary": safe}) == card.body_lines({"type": "game", "risk_summary": risky}):
		return "Inspecting a Slot machine hid the difference between a safe and a risky nudge."
	var slot := app.current_game as SlotGame
	var run := app.run_state
	var env := run.current_environment
	var before := run.bankroll
	var chips := run.grand_casino_chips
	var count := int(slot._read_machine(env).get("spin_count", 0))
	app._on_game_surface_action("slot_nudge", 0)
	if run.bankroll != before or run.grand_casino_chips != chips or int(slot._read_machine(env).spin_count) != count:
		return "Idle nudge started a wager."
	app._on_game_surface_action("slot_spin", 0)
	var machine := slot._read_machine(env)
	if int(machine.spin_count) != count + 1 or run.bankroll != before + int(machine.last_net) or run.grand_casino_chips != chips:
		return "Paid spin did not settle once in the current cabinet currency."
	var balance := run.bankroll
	app._on_game_surface_action("slot_fast_stop", 0)
	if int(slot._read_machine(env).spin_count) != count + 1 or run.bankroll != balance or run.grand_casino_chips != chips:
		return "Finishing the current spin placed a second wager."
	if not SlotMachineState.active_bonus_incomplete(machine):
		app._on_game_surface_action("slot_auto_toggle", 0)
		if not SlotMachineState.auto_enabled(slot._read_machine(env)):
			return "Could not start Auto on the cabinet."
		app._on_game_surface_action("slot_auto_toggle", 0)
		if SlotMachineState.auto_enabled(slot._read_machine(env)):
			return "Could not stop Auto on the cabinet."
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
