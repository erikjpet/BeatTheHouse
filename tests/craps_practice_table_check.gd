extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
var app: FoundationMain
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	app = MAIN.instantiate()
	root.add_child(app)
	await _frames(85)
	var reduce := OS.get_cmdline_user_args().has("--muted-reduce-motion")
	if reduce:
		app.user_settings.reduce_motion = true
		AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), true)
	app.game_library_button.pressed.emit()
	await _frames(6)
	var launch: Button = app.game_test_menu.find_child("Launch_craps", true, false)
	if not _expect(launch != null and not launch.disabled, "Practice launch is available"):
		quit(1)
		return
	launch.pressed.emit()
	await _frames(40)
	if not _expect(app.current_game is CrapsGame, "Craps opened through Games practice"):
		quit(1)
		return
	var canvas: Control = app.game_surface_canvas
	canvas.grab_focus()
	var state := _state()
	var practice: Dictionary = state.get("craps_table_practice", {})
	if not _expect(not practice.is_empty() and practice.actors.size() > 2, "The practice table has a populated rail"):
		quit(1)
		return
	var prep_cash := app.run_state.bankroll
	var opening_funds := _funds(app.run_state)
	_expect(bool(state.reduce_motion) == reduce, "The requested motion accessibility mode reaches the tabletop")
	var start_roll := _rolls()
	for index in practice.actors.size():
		await _click("craps_practice_talk", index)
		_expect(_state().craps_table_practice.actor == practice.actors[index].id, "Every named person opens their own conversation")
	_expect(_rolls() == start_roll and app.run_state.bankroll == prep_cash, "Talk does not spend funds or advance the dice")
	await _click("craps_practice_close")
	_expect(str(_state().craps_table_practice.actor).is_empty(), "Back to felt dismisses the conversation")
	var chip: int = state.chip_denominations.find(5)
	var pass_line: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "pass_line")
	_expect(chip >= 0 and pass_line >= 0, "The starter table offers a 5-chip Pass Line")
	await _drag("craps_chip", chip, "craps_bet", pass_line)
	_expect(int(_state().craps_pending_bets.get("pass_line", 0)) == 5, "Dropping a selected physical chip places exactly one draft wager")
	await _snapshot("craps-tabletop.png")
	await _drag("craps_practice_toss", -1, "craps_practice_toss", -1, Vector2(20, -56))
	await _settled()
	_expect(_state().point == 4 and int(_state().working_bets.pass_line)==5, "The default practice roll preserves the funded Pass Line")
	_expect(_funds(app.run_state) == opening_funds - 5, "First throw debits the staked chips once")
	var drag_after_roll: Vector2 = _state().craps_dice_drag
	_expect(not drag_after_roll.is_finite(), "A completed throw clears the drag position and returns the dice to reach")
	_expect(app.run_state.closing_time_status().is_empty(), "Practice cannot inherit live closing-time eviction")
	await _click("craps_practice_talk",0)
	_expect(int(_state().working_bets.pass_line)==5, "Opening the dealer help keeps the wager live")
	await _click("craps_practice_close")
	var held := _mouse_press("craps_throw")
	await _settled()
	_expect(_rolls()==2 and int(_state().working_bets.pass_line)==5, "The next throw advances with zero new wager")
	var checkpoint := app.run_state.to_dict()
	var loaded := RunState.new()
	loaded.from_dict(checkpoint)
	var working: Dictionary = loaded.current_environment.game_states.craps.working_bets
	_expect(working.pass_line==5 and int(loaded.current_environment.game_states.craps.roll_count)==2,
		"Saved run state retains the point and the original wager")
	for i in 280:
		if _rolls() >= 3:
			break
		await process_frame
	var interrupted := RunState.new()
	interrupted.from_dict(app.run_state.to_dict())
	_expect(_funds(interrupted) == opening_funds + 5 and int(interrupted.current_environment.game_states.craps.roll_count) == 3,
		"Serializing while the payout is still presenting preserves the credited result exactly once")
	await _settled()
	await create_timer(0.55).timeout
	_mouse_release(held)
	await _frames(3)
	state = _state()
	_expect(_rolls()==3 and int(state.working_bets.pass_line)==0 and int(state.last_payout)==10 and int(state.last_returned_stake)==5 and _funds(app.run_state) == opening_funds + 5,
		"Held roll advances and stops after the point payout credits 10 chips once")
	await _snapshot("guided-table.png")
	var sound: SfxPlayer = canvas.surface_sfx_player
	var payout_cues := 0
	for cue: Dictionary in sound._surface_selection_trace:
		if cue.get("profile_id") == "craps_felt" and cue.get("event_class") == "payout":
			payout_cues += 1
	_expect(payout_cues == 1, "The payout cue fires once on the chip return boundary")
	await _click("craps_practice_bets")
	_expect(bool(_state().craps_table_practice.quick), "More bets opens the regular felt without leaving practice")
	await _click("craps_practice_bets")
	if not bool(_state().player_is_shooter):
		_fail("The winning shooter should retain the dice.")
		quit(1)
		return
	await _click("craps_chip",chip)
	await _click("craps_bet",pass_line)
	await _click("craps_practice_gear")
	await _click("craps_practice_prepare")
	if bool(_state().craps_table_practice.watched):
		await _click("craps_practice_wait")
	_expect(_state().craps_table_practice.gear == "ready" and not _state().craps_table_practice.watched, "Player can reach the clear window")
	await _snapshot("switch-window.png")
	var before := _rolls()
	await _click("craps_practice_switch_dice")
	await _settled()
	_expect(_rolls()==before+1 and str(_state().last_result.get("skill_outcome"))=="applied",
		"A clear switch resolves through the existing cheat handler")
	_expect(app.run_state.inventory.has("false_bottom_cup"), "A clean switch leaves the cup in the practice kit")
	if not bool(_state().can_roll):
		await _click("craps_bet",pass_line)
	await _click("craps_practice_gear")
	await _click("craps_practice_prepare")
	_expect(_state().craps_table_practice.watched, "Attention returns on the next throw")
	var current := _rolls()
	var heat := app.run_state.suspicion_level()
	await _click("craps_practice_commit")
	await _settled()
	_expect(_rolls()==current+1 and str(_state().last_result.get("skill_outcome"))=="caught", "Watched switch resolves as caught")
	_expect(not app.run_state.inventory.has("false_bottom_cup") and app.run_state.suspicion_level()>heat,
		"Caught switch removes the cup and adds Heat once")
	_expect(str(_state().craps_table_practice.gear).is_empty(), "A resolved switch clears the gear arm state")
	await _snapshot("caught-switch.png")
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	if failures == 0:
		print("BTH_CRAPS_REVIEW_PASS talkable seats, chip drag, physical toss, held hand, serialized active wager, payout, clear switch, caught switch")
	quit(0 if failures == 0 else 1)


func _state() -> Dictionary:
	return app.game_surface_canvas.realtime_surface_state()


func _funds(run: RunState) -> int:
	return run.bankroll + run.grand_casino_chips


func _rolls() -> int:
	return int(app.run_state.current_environment.game_states.craps.roll_count)


func _settled() -> void:
	await _frames(12)
	for i in 190:
		if _state().phase != "rolling":
			await _frames(4)
			return
		await process_frame
	_fail("The dice presentation did not release the table.")


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _click(action: String, index := -1) -> void:
	var press := _mouse_press(action, index)
	await process_frame
	_mouse_release(press)
	await _frames(3)


func _drag(action: String, index: int, target: String, target_index: int, offset := Vector2.ZERO) -> void:
	var press := _mouse_press(action, index)
	if press == null:
		return
	await process_frame
	var canvas: Control = app.game_surface_canvas
	var position: Vector2 = canvas.local_position_for_surface_action(target, target_index)
	if not _expect(position.x >= 0, "Visible drag destination " + target):
		_mouse_release(press)
		return
	var point := canvas.get_global_transform_with_canvas() * (position + offset)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await _frames(2)
	var started := Time.get_ticks_usec()
	_mouse_release(press, point)
	if action == "craps_practice_toss":
		print("BTH_CRAPS_FIRST_TOSS_DISPATCH_MS ", (Time.get_ticks_usec() - started) / 1000.0)
	await _frames(3)


func _mouse_press(action: String, index := -1) -> InputEventMouseButton:
	var canvas: Control = app.game_surface_canvas
	var position: Vector2 = canvas.local_position_for_surface_action(action, index)
	if not _expect(position.x >= 0, "Visible control %s (%d)" % [action, index]):
		return null
	var point := canvas.get_global_transform_with_canvas() * position
	var input_event := InputEventMouseButton.new()
	input_event.button_index = MOUSE_BUTTON_LEFT
	input_event.position = point
	input_event.global_position = point
	input_event.pressed = true
	root.push_input(input_event, true)
	return input_event


func _mouse_release(press: InputEventMouseButton, point := Vector2.INF) -> void:
	if press == null:
		return
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	if point.is_finite():
		release.position = point
		release.global_position = point
	root.push_input(release, true)


func _snapshot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if evidence.is_empty():
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(evidence.path_join(name))


func _expect(result: bool, detail: String) -> bool:
	if not result:
		_fail(detail)
	return result


func _fail(detail: String) -> void:
	failures += 1
	push_error(detail)
