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
	var opening := app.current_game.surface_action_command("craps_line_roll", -1, false, {}, app.run_state, app.run_state.current_environment)
	_check(_hit("craps_line_roll") and opening.get("resolve", false) and opening.ui_state.craps_pending_bets == {"pass_line": initial.selected_chip} and opening.set_stake == initial.selected_chip,
		"Quick play throws once with only the selected Pass Line stake")
	await _key("craps_bet", bet_index)
	_check(_state().craps_pending_bets == {"pass_line": initial.selected_chip} and _hit("craps_throw") and not _hit("craps_line_roll") and _account() == before,
		"The felt stages the selected amount and lets the player review the wager before rolling")
	await _key("craps_undo")
	_check(_state().craps_pending_bets.is_empty() and _hit("craps_line_roll"), "Undo restores the line offer without spending anything")
	var denomination := (initial.chip_denominations as Array).find(initial.selected_chip)
	await _touch_drag(denomination, bet_index)
	await _key("craps_bet", field_index)
	var drafted: Dictionary = _state().get("craps_pending_bets", {})
	var stake := int(initial.selected_chip)
	if not _check(int(drafted.get("pass_line", 0)) == stake and int(drafted.get("field", 0)) == stake and before == _account(), "Touch and keyboard stage one wager each without debiting either wallet"):
		return
	await _key("craps_throw")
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


func _state() -> Dictionary:
	return app.game_surface_canvas.realtime_surface_state()


func _account() -> Array[int]:
	return [app.run_state.bankroll, app.run_state.grand_casino_chips]


func _bet_index(id: String) -> int:
	return _state().get("bet_targets", []).find_custom(func(row: Dictionary) -> bool: return row.id == id)


func _hit(action: String, index := -1) -> bool:
	return app.game_surface_canvas.local_position_for_surface_action(action, index).x >= 0


func _key(action: String, index := -1) -> void:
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
