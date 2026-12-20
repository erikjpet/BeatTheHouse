extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const SLOT_STATE := preload("res://scripts/games/slots/slot_machine_state.gd")
const ROOM := "gas_station_casino"
const ROUND_LIMIT := 24


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var app = MAIN.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = true
	var failure: String = await _play_run(app)
	if failure.is_empty():
		failure = await _play_run(app, true)
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.free()
	if not failure.is_empty():
		push_error(failure)
	quit(0 if failure.is_empty() else 1)


func _play_run(app, last_spin_bonus := false) -> String:
	if not app.start_foundation_run("SMALL-WALLET", {"modifiers": {"home_archetype_id": "back_alley"}}, false):
		return "The bot could not start a fresh run."
	var run: RunState = app.run_state
	if not app.select_travel_option(ROOM) or not app.confirm_selected_travel(true):
		return "The bot could not take the ordinary route to its casino."
	if app.travel_presentation_active and is_instance_valid(app.travel_cinematic_overlay):
		app.travel_cinematic_overlay.skip_to_receipt()
		app.travel_cinematic_overlay.acknowledge()
	for frame in range(30):
		if not app.travel_presentation_active and not app.travel_transition_active:
			break
		await process_frame
	app.back_to_environment()
	if last_spin_bonus:
		run.bankroll = 2
		run.add_item("cumquat_sandwich")
		run.set_active_item("cumquat_sandwich")
	if run.current_world_node_id() != ROOM or not app.enter_game("slot"):
		return "The bot arrived without access to the generated Slot cabinet."
	if last_spin_bonus:
		return _check_last_spin_bonus_continue(app)
	var weight_failure := _check_slot_weights(app.current_game)
	if not weight_failure.is_empty():
		return weight_failure

	var rounds := 0
	for round_index in range(ROUND_LIMIT):
		if run.is_terminal():
			break
		var machine := SLOT_STATE.read_machine(run.current_environment, app.current_game_state_key)
		var bet_index := _choose_bet(run.bankroll)
		if bet_index < 0:
			return "The bot could not choose an affordable stake with $%d remaining." % run.bankroll
		app._on_game_surface_action("slot_bet", bet_index, false)
		app._on_game_surface_action("slot_spin", 0, false)
		if not app.pending_wager_confirm_action_id.is_empty():
			app.confirm_pending_wager_action()
		await process_frame
		var settled := SLOT_STATE.read_machine(run.current_environment, app.current_game_state_key if app.current_game != null else "slot")
		if int(settled.get("spin_count", -1)) != int(machine.get("spin_count", -1)) + 1:
			return "Slot never settled round %d (cash $%d, result %s)." % [round_index + 1, run.bankroll, app.last_game_result.get("action_id", "none")]
		rounds += 1
		if not run.has_liquid_run_funds():
			app.back_to_environment()
		# Wait for the ordinary result to be readable before pressing Spin again.
		for step in range(240):
			if run.is_terminal() or not app.game_surface_canvas.surface_animation_active("slot_spin"):
				break
			await process_frame

	if rounds < 2 or not run.is_terminal() or run.run_failure_reason != RunState.FAILURE_BANKROLL_ZERO \
			or run.run_status != RunState.RUN_STATUS_FAILED or run.bankroll != 0:
		return "The bot did not reach the natural broke ending: %d rounds, %s, %s, $%d." % [rounds, run.run_status, run.run_failure_reason, run.bankroll]
	return ""


func _check_last_spin_bonus_continue(app: FoundationMain) -> String:
	var key := app.current_game_state_key
	if not app.use_active_item_slot() or app.pending_active_item_id != "cumquat_sandwich":
		return "The player could not use the Cumquat Sandwich at the Slot cabinet."
	app.confirm_pending_active_item_use()
	app._on_game_surface_action("slot_bet", 0, false)
	app._on_game_surface_action("slot_spin", 0, false)
	if app.pending_wager_confirm_action_id != "spin":
		return "The final $2 spin did not request wager confirmation."
	app.confirm_pending_wager_action()
	var machine := SLOT_STATE.read_machine(app.run_state.current_environment, key)
	if app.run_state.bankroll != 0 or not SLOT_STATE.active_bonus_incomplete(machine):
		return "The final $2 spin did not start a live Slot bonus."
	if app.run_state.is_terminal():
		return "The run ended before the all-in Slot bonus paid out."
	app._prepare_foundation_run_save()
	app.save_service.wait_for_async_save()
	if app.save_service.save_run(app.run_state, app.autosave_slot_id) != OK or not app.load_foundation_run():
		return "Could not save and continue the all-in Slot bonus."
	if app.run_state.is_terminal() or not app.enter_game("slot", key):
		return "Continue denied the player access to the all-in Slot bonus."
	var restored := SLOT_STATE.read_machine(app.run_state.current_environment, key)
	if app.run_state.bankroll != 0 or app.run_state.carries_item("cumquat_sandwich") \
			or not SLOT_STATE.active_bonus_incomplete(restored) or restored.spin_count != machine.spin_count:
		return "Continue lost or replayed the all-in Slot bonus."
	return ""


func _check_slot_weights(game) -> String:
	var carried := RunState.new()
	# Generic luck items should never act as reel modifiers.
	carried.add_item("creased_luck_card")
	for family_id in ["pinball", "buffalo"]:
		var machine := {"type_id": family_id, "format_id": "line_5x3", "math_variant_id": "standard"}
		var family = game.resolver._family_hook(family_id)
		var base: Array = family.outcome_table(machine, game.definition, false)
		var ordinary: Dictionary = game._slot_cross_game_item_effects(carried, machine, false)
		if base.is_empty() or game.resolver._slot_item_adjusted_outcome_table(machine, family, game.definition, false, ordinary) != base:
			return "%s did not use its authored reel weights without Slot gear." % family_id
		var symbol := "CHERRY" if family_id == "pinball" else "10"
		var line := [[symbol],[symbol],[symbol]]
		for stake in [2,10,50]:
			if family.grid_payout(line,stake,stake,{"format_id":"classic_3_reel"},game.definition) != stake+1:
				return "%s replay did not return the bet plus one." % family_id
		for sleeve in ["foil_sleeve", "mags_lined_sleeve"]:
			carried.add_item(sleeve)
			var effects: Dictionary = game._slot_cross_game_item_effects(carried, machine, false)
			var paid: Array = game.resolver._slot_item_adjusted_outcome_table(machine, family, game.definition, false, effects)
			var percent := 106 if sleeve == "foil_sleeve" else 107
			for index in base.size():
				var weight := int(base[index].weight)
				if base[index].classification in ["replay", "ldw", "true_win"]:
					weight = roundi(weight * percent / 100.0)
				if int(paid[index].weight) != weight:
					return "%s applied the wrong %s weight with %s." % [family_id, base[index].id, sleeve]
			if game.resolver._slot_item_adjusted_outcome_table(machine, family, game.definition, true, effects) != family.outcome_table(machine, game.definition, true):
				return "A sleeve changed the free-spin table."
			carried.remove_item(sleeve)
	carried.add_item("feature_magnet")
	carried.add_item("foil_sleeve")
	var combined: Dictionary = game._slot_cross_game_item_effects(carried, {}, false)
	if combined.slot_reel_win_weight_percent != 41 or combined.slot_feature_weight_bonus_percent != 125:
		return "Foil Sleeve displaced the Feature Magnet trade-off."
	return ""


func _choose_bet(cash: int) -> int:
	# Avoid leaving less than the minimum stake.
	var stakes := [2, 5, 10, 15, 20]
	if cash % 2 != 0 and cash >= 5:
		return 3 if cash >= 15 else 1
	for index in range(stakes.size() - 1, -1, -1):
		if cash >= stakes[index] and cash - stakes[index] != 1:
			return index
	return -1
