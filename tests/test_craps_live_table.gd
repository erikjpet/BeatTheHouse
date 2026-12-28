extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const GUIDE := preload("res://scripts/games/craps/craps_table_guide.gd")
var app: FoundationMain
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_roll_results()
	for venue in ["grand_casino", "back_alley"]:
		app = MAIN.instantiate()
		root.add_child(app)
		app.continuous_environment_clock_enabled = false
		app.user_settings.coach_tips_enabled = false
		app.user_settings.reduce_motion = true
		await _frames(3)
		await _check_table(venue)
		app.pending_autosave = false
		app.save_service.wait_for_async_save()
		app.free()
		await process_frame
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _check_table(venue: String) -> void:
	var street := venue == "back_alley"
	var currency := "cash" if street else "chips"
	var challenge := {"modifiers": {"home_archetype_id": "back_alley", "scenario_pins": {"back_alley": "back_alley_street_craps"}}}
	if not _check(app.start_foundation_run("LIVE-TABLE-42", challenge if street else {}, false), "A normal run starts for " + venue):
		return
	if not street:
		app.run_state.narrative_flags[RunState.GRAND_CASINO_INVITATION_EVENT_ID] = true
		var arrival := app.generator.travel_environment_result(app.run_state, venue, true)
		if not _check(bool(arrival.get("ok", false)), "The ordinary casino generates: " + str(arrival.get("errors", []))):
			return
		app.run_state.grand_casino_chips = 100
	app._refresh()
	if not _check(venue == app.run_state.current_environment.get("archetype_id", "") and "craps" in app.run_state.current_environment.get("game_ids", []), "The room generated its authored Craps fixture: " + venue):
		return
	if not _check(app.enter_game("craps"), "Open generated Craps through the normal game host: " + venue):
		return
	await _frames(4)
	_check(app.environment_canvas.visible and app.environment_canvas.table_focus_object == "game:" + app.current_game_state_key, "The Craps table keeps its venue in focus at " + venue)
	var initial := _state()
	if not _check(bool(initial.get("craps_use_tabletop", false)) and initial.get("currency") == currency, "The live tabletop uses " + currency + " at " + venue):
		return
	_check(not CrapsGame.is_table_practice(app.run_state.current_environment) and not _hit("craps_practice_patrons") and not _hit("craps_practice_auto_throw") and not _hit("craps_practice_gear"), "The live table grants no practice controls")
	var fake_practice := app.current_game.surface_action_command("craps_practice_auto_throw", -1, false, {}, app.run_state, app.run_state.current_environment)
	_check(not bool(fake_practice.get("handled", false)), "A live route cannot invoke practice Auto throw")
	await _key("craps_tabletop_controls")
	_check(not bool(_state().get("craps_use_tabletop", true)) and _hit("craps_bet_page", 2), "Keyboard opens the existing full wager controls")
	await _key("craps_tabletop_controls")
	var bet_index := _bet_index("pass_line")
	var field_index := _bet_index("field")
	if not _check(bet_index >= 0 and field_index >= 0, "The normal tabletop exposes line and optional wagers"):
		return
	var before := _account()
	await _check_quick_bets(initial)
	_check(_hit("craps_quick_bet", 0) and not _hit("craps_throw"), "Pick a wager before rolling as the shooter")
	await _key("craps_bet", bet_index)
	_check(_state().craps_pending_bets == {"pass_line": initial.selected_chip} and _hit("craps_throw") and _account() == before,
		"The felt stages the selected amount and lets the player review the wager before rolling")
	await _key("craps_undo")
	_check(_state().craps_pending_bets.is_empty() and not _hit("craps_throw"), "Undo restores the line offer without spending anything")
	var denomination := (initial.chip_denominations as Array).find(initial.selected_chip)
	await _touch_drag(denomination, bet_index)
	await _key("craps_bet", field_index)
	var drafted: Dictionary = _state().get("craps_pending_bets", {})
	var stake := int(initial.selected_chip)
	if not _check(int(drafted.get("pass_line", 0)) == stake and int(drafted.get("field", 0)) == stake and before == _account(), "Touch and keyboard stage one wager each without debiting either wallet"):
		return
	await _key("craps_throw", -1, street)
	while app.table_commands.spin_pending:
		await process_frame
	var state := _state()
	var receipt := GUIDE.result(state)
	var roll: Dictionary = state.get("last_roll", {})
	if not _check(int(roll.get("total", 0)) > 0 and int(receipt.get("staged", 0)) == 2 * stake and receipt.get("currency") == currency, "The live host settles one throw and publishes the actual wager currency"):
		return
	_check(not state.table_talk_active and not app.run_state.pending_triggered_events.any(func(entry: Dictionary) -> bool:
		return str(entry.get("event_id", "")).begins_with("craps-talk:")), "A roll never queues a mandatory patron reply")
	var after := _account()
	var wallet_index := 0 if street else 1
	_check(after[1 - wallet_index] == before[1 - wallet_index] and after[wallet_index] - before[wallet_index] == int(state.last_result.bankroll_delta), "Settlement uses only the correct funded wallet")
	app._prepare_foundation_run_save()
	var saved := RunState.new()
	saved.from_dict(app.run_state.to_dict())
	app._reset_game_surface_runtime_state(false)
	app.current_game = null
	app.run_state = saved
	app._bind_run_state_presentation_signals()
	app._refresh_run_action_service()
	app._set_current_screen(app.SCREEN_ENVIRONMENT)
	if not _check(app.enter_game("craps"), "Reopen the saved live table through the normal host"):
		return
	await _frames(4)
	var restored := _state()
	_check(_account() == after and restored.working_bets == state.working_bets and GUIDE.result(restored) == receipt, "Restoring the paid roll preserves funds, working bets, and receipt")


func _check_quick_bets(initial: Dictionary) -> void:
	var offers: Array = initial.craps_quick_bets
	if not _check(offers.size() == 3 and int(offers[0].amount) < int(offers[1].amount) and int(offers[1].amount) < int(offers[2].amount),
			"The quick bets offer increasing stakes in both currencies"):
		return
	var before := _account()
	for index in offers.size():
		var offer: Dictionary = offers[index]
		await _key("craps_quick_bet", index)
		_check(_state().craps_pending_bets == offer.additions and _state().can_roll and _account() == before,
			"The preset stages exactly the advertised amount and the needed Pass Line wager")
		await _key("craps_undo")
		_check(_state().craps_pending_bets.is_empty() and _account() == before, "Undo removes the complete preset without charging")
	var bet_index := _bet_index("dont_pass")
	await _key("craps_bet", bet_index)
	await _key("craps_quick_bet", 1)
	var expected := {"dont_pass": initial.selected_chip, "field": offers[1].amount}
	_check(_state().craps_pending_bets == expected, "A quick side bet preserves a manually placed Don't Pass wager")
	await _key("craps_undo")
	await _key("craps_undo")


func _check_roll_results() -> void:
	var roll := {"dice": [4, 2], "total": 6, "point_after": 6}
	var live := GUIDE.receipt(roll, {}, [{"label": "Pass Line", "stake": 5}], 5)
	_check(GUIDE.outcome(live).kind == "working" and GUIDE.net(live) == 0, "Moving a stake to the point is not a loss")
	var paid := GUIDE.receipt(roll, {"bet_results": [{"label": "Pass Line", "stake": 5, "profit": 5, "outcome": "win"}]}, [])
	_check(GUIDE.outcome(paid).kind == "win" and GUIDE.net(paid) == 5 and paid.paid == 10, "A returned stake is separate from profit")
	var mixed := GUIDE.receipt(roll, {"bet_results": [
		{"label": "Place 6", "stake": 6, "profit": 7, "outcome": "win_working"},
		{"label": "Field", "stake": 10, "outcome": "loss"},
	]}, [{"label": "Place 6", "stake": 6}], 0, 1, -2, "cash")
	_check(GUIDE.outcome(mixed).kind == "loss" and GUIDE.net(mixed) == -4, "Wins, losses, bonuses and adjustments yield a single net result")
	var tied := GUIDE.receipt({"total": 12}, {"bet_results": [{"label": "Don't Pass", "stake": 5, "outcome": "push"}]}, [])
	_check(GUIDE.outcome(tied).kind == "return" and GUIDE.net(tied) == 0, "A push returns the bet without a win")

	var rules := {
		"come_out_naturals": [7, 11], "come_out_craps": [2, 3, 12],
		"field_payouts": {"12": {"numerator": 3, "denominator": 1}},
	}
	var table := {"point": 0, "working_bets": {"come": {"6": 5}, "come_odds": {"6": 10}}}
	var opening := {"total": 7, "dice": [3, 4]}
	var settlement := GUIDE.Rules.settle_roll(table, {}, opening, rules)
	var receipt := GUIDE.receipt(opening, settlement, [])
	_check(settlement.bankroll_delta == 10 and GUIDE.Rules.working_wager_total(table.working_bets) == 0
		and receipt.paid == 10 and receipt.returned == 10 and receipt.won == 0 and GUIDE.net(receipt) == -5
		and receipt.rows.any(func(row: Dictionary) -> bool: return row.outcome == "refund" and row.stake == 10),
		"A come-out seven loses the Come bet and returns its inactive odds once")
	var field := {"id": "field", "label": "Field", "amount": 10}
	var seven := {"id": "any_seven", "label": "Any Seven", "amount": 25}
	var pass_line := {"id": "pass_line", "label": "Pass Line", "amount": 5}
	var outcomes := GUIDE.Rules.quick_bet_outcomes({"total": 12}, rules, [pass_line, field, seven])
	var no_bet := {"known_wagers": true, "rows": []}
	var actual := {"rows": [{"label": "Field", "outcome": "win", "profit": 24}]}
	_check(outcomes["Field"].profit == 30 and GUIDE.quick_bet_result(field, no_bet, outcomes, "chips").kind == "win"
		and GUIDE.quick_bet_result(seven, no_bet, outcomes, "chips").kind == "loss"
		and GUIDE.quick_bet_result(pass_line, no_bet, outcomes, "chips").kind == "loss"
		and GUIDE.quick_bet_result(field, actual, outcomes, "chips").kind == "win", "Quick bets use normal Field odds and show real or hypothetical outcomes")
	var live_point := GUIDE.Rules.quick_bet_outcomes({"total": 7, "point_before": 6}, rules, [pass_line, field, seven])
	_check(live_point["Pass Line"].outcome == "loss" and live_point["Any Seven"].profit == 100,
		"A seven-out pays Any Seven and takes the Pass Line")


func _state() -> Dictionary:
	return app.game_surface_canvas.realtime_surface_state()


func _account() -> Array[int]:
	return [app.run_state.bankroll, app.run_state.grand_casino_chips]


func _bet_index(id: String) -> int:
	return _state().get("bet_targets", []).find_custom(func(row: Dictionary) -> bool: return row.id == id)


func _hit(action: String, index := -1) -> bool:
	return app.game_surface_canvas.local_position_for_surface_action(action, index).x >= 0


func _key(action: String, index := -1, drain_on_release := false) -> void:
	if not _check(_hit(action, index), "Visible keyboard action " + action):
		return
	var canvas: GameSurfaceCanvas = app.game_surface_canvas
	canvas.grab_focus()
	canvas.surface_button_action = action
	canvas.surface_button_index = index
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.pressed = true
	root.push_input(press)
	var release := press.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release)
	if drain_on_release:
		_check(app.table_commands.spin_pending, "Throw holds the wager until the room finishes advancing")
		app.table_commands.drain_spin()
		app.table_commands.drain_spin()
		_check(not app.table_commands.spin_pending, "Leaving the table finishes the pending wager")
	await _frames(4)


func _touch_drag(denomination: int, bet: int) -> void:
	if not _check(denomination >= 0 and _hit("craps_practice_chip", denomination) and _hit("craps_bet", bet), "Visible chip and touch-drop target"):
		return
	var canvas: GameSurfaceCanvas = app.game_surface_canvas
	var transform := canvas.get_global_transform_with_canvas()
	var press := InputEventScreenTouch.new()
	press.position = transform * canvas.local_position_for_surface_action("craps_practice_chip", denomination)
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.position = transform * canvas.local_position_for_surface_action("craps_bet", bet)
	root.push_input(drag, true)
	await process_frame
	var release := press.duplicate() as InputEventScreenTouch
	release.position = drag.position
	release.pressed = false
	root.push_input(release, true)
	await _frames(4)


func _frames(count: int) -> void:
	for _index in count:
		await process_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		failures.append(message)
	return ok
