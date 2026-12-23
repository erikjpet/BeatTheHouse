extends SceneTree

const MAIN := preload("res://scenes/main.tscn")
const Felt := preload("res://scripts/games/craps/craps_felt_layout.gd")
const Motion := preload("res://scripts/games/craps/craps_shooter_motion.gd")
const Guide := preload("res://scripts/games/craps/craps_table_guide.gd")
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
	app.main_menu_background._object_card.action_button.pressed.emit()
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
	await _click("craps_practice_patrons", 6)
	state = _state()
	practice = state.craps_table_practice
	_expect(int(state.craps_patron_count) == 6 and practice.actors.size() == 7, "The full table has six patrons and the stickperson")
	await _snapshot("six-patrons.png")
	_check_layout(state)
	_check_receipt_math()
	_expect(Guide.pass_line(state, 0).tag == "FIRST HAND", "Empty felt teaches the beginner where to put the first chip")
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
	var hard_six: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "hard_6")
	await _click("craps_bet", hard_six)
	_expect(int(_state().craps_pending_bets.get("hard_6", 0)) > 0, "The central hardways grid takes a wager without changing views")
	await _click("craps_undo")
	await _click("craps_practice_numbers", 1)
	var buy_five: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "buy_5")
	await _click("craps_bet", buy_five)
	_expect(int(_state().craps_pending_bets.get("buy_5", 0)) > 0, "Buy mode uses the numbered felt boxes")
	await _click("craps_undo")
	await _click("craps_practice_numbers", 0)
	for count in range(5, -1, -1):
		await _click("craps_practice_patrons", count)
	_expect(int(_state().craps_patron_count) == 0 and _state().craps_table_practice.actors.size() == 1 and not bool(_state().can_pass_dice),
		"A solo table has no patrons and cannot pass the dice")
	var solo := RunState.new()
	solo.from_dict(app.run_state.to_dict())
	_expect(int(solo.current_environment.game_states.craps.practice_patron_count) == 0, "A save preserves the solo table")
	await _snapshot("solo-table.png")
	await _drag("craps_practice_chip", chip, "craps_bet", pass_line)
	_expect(int(_state().craps_pending_bets.get("pass_line", 0)) == 5, "Dropping a selected physical chip places exactly one draft wager")
	_expect(Guide.pass_line(_state(), 0).tag == "COME-OUT ROLL", "The draft explains the come-out rules at the moment they apply")
	await _snapshot("craps-tabletop.png")
	await _drag("craps_practice_toss", -1, "craps_practice_toss", -1, Vector2(20, -56))
	if not await _settled():
		return
	_expect(_state().point == 4 and int(_state().working_bets.pass_line)==5, "The default practice roll preserves the funded Pass Line")
	_expect(_funds(app.run_state) == opening_funds - 5, "First throw debits the staked chips once")
	_expect(Guide.pass_line(_state(), 4).title == "Roll 4 before 7" and Guide.result(_state()).call == "4 sets the point",
		"The guide explains the live target and why the first throw left the stake on the felt")
	await _snapshot("guide-point.png")
	_expect(str(_state().last_roll.shooter.id) == "player", "The player stays the recorded shooter for the entire throw")
	_expect(_state().last_roll.release_point.size() == 2, "A manual throw carries its release location into the animation")
	var drag_after_roll: Vector2 = _state().craps_dice_drag
	_expect(not drag_after_roll.is_finite(), "A completed throw clears the drag position and returns the dice to reach")
	_expect(app.run_state.closing_time_status().is_empty(), "Practice cannot inherit live closing-time eviction")
	await _click("craps_practice_talk",0)
	_expect(int(_state().working_bets.pass_line)==5, "Opening the dealer help keeps the wager live")
	await _click("craps_practice_close")
	await _click("craps_practice_receipt")
	_expect(bool(_state().craps_table_practice.receipt_open), "The landed result opens its receipt")
	await _click("craps_practice_receipt")
	_expect(not _state().craps_table_practice.receipt_open, "The receipt closes before auto throw starts")
	await _click("craps_practice_auto_throw")
	_expect(bool(_state().craps_practice_auto_enabled), "A released click leaves auto throw on")
	_expect(int(Guide.visible_result(_state(), false).get("total", 0)) == 4, "The last result stays up while the dice are out")
	await _snapshot("auto-throw-on.png")
	if not await _settled():
		return
	_expect(_rolls()==2 and int(_state().working_bets.pass_line)==5, "Auto throw starts with the live wager and zero new stake")
	var checkpoint := app.run_state.to_dict()
	var loaded := RunState.new()
	loaded.from_dict(checkpoint)
	var working: Dictionary = loaded.current_environment.game_states.craps.working_bets
	_expect(working.pass_line==5 and int(loaded.current_environment.game_states.craps.roll_count)==2,
		"Saved run state retains the point and the original wager")
	await _wait_for_roll(3)
	var interrupted := RunState.new()
	interrupted.from_dict(app.run_state.to_dict())
	_expect(_funds(interrupted) == opening_funds + 5 and int(interrupted.current_environment.game_states.craps.roll_count) == 3,
		"Serializing while the payout is still presenting preserves the credited result exactly once")
	if not await _settled():
		return
	await _wait_past_auto_gap()
	state = _state()
	_expect(_rolls()==3 and not bool(state.craps_practice_auto_enabled) and int(state.working_bets.pass_line)==0 and int(state.last_payout)==10 and int(state.last_returned_stake)==5 and _funds(app.run_state) == opening_funds + 5,
		"Released auto throw advances and switches itself off when the payout credits 10 chips once")
	_expect(bool(state.craps_payout_open) and Guide.result(state).rows[0].reason == "You rolled the point before a 7.",
		"Winning the Pass Line opens a popup explaining the payout")
	await _snapshot("pass-payout-popup.png")
	await _close_payout()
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
	if not await _settled():
		return
	_expect(_rolls()==before+1 and str(_state().last_result.get("skill_outcome"))=="applied",
		"A clear switch resolves through the existing cheat handler")
	_expect(app.run_state.inventory.has("false_bottom_cup"), "A clean switch leaves the cup in the practice kit")
	await _close_payout()
	if not bool(_state().can_roll):
		await _click("craps_bet",pass_line)
	await _click("craps_practice_gear")
	await _click("craps_practice_prepare")
	_expect(_state().craps_table_practice.watched, "Attention returns on the next throw")
	var current := _rolls()
	var heat := app.run_state.suspicion_level()
	await _click("craps_practice_commit")
	if not await _settled():
		return
	_expect(_rolls()==current+1 and str(_state().last_result.get("skill_outcome"))=="caught", "Watched switch resolves as caught")
	_expect(not app.run_state.inventory.has("false_bottom_cup") and app.run_state.suspicion_level()>heat,
		"Caught switch removes the cup and adds Heat once")
	_expect(str(_state().craps_table_practice.gear).is_empty(), "A resolved switch clears the gear arm state")
	await _snapshot("caught-switch.png")
	app.start_game_test_session("craps")
	await _frames(25)
	await _click("craps_chip", chip)
	await _click("craps_bet", pass_line)
	await _click("craps_practice_auto_throw")
	_expect(_state().phase == "rolling" and bool(_state().craps_practice_auto_enabled), "Auto throw exposes the stop toggle while the dice move")
	await _click("craps_practice_auto_throw")
	if not await _settled():
		return
	await _wait_past_auto_gap()
	_expect(_rolls() == 1 and not bool(_state().craps_practice_auto_enabled) and int(_state().working_bets.pass_line) == 5,
		"Stopping mid-roll settles the current throw and keeps the live wager without another roll")
	app.start_game_test_session("craps")
	await _frames(25)
	await _click("craps_pass_dice")
	var next_shooter: Dictionary = _state().shooter
	var before_npc := _rolls()
	_expect(next_shooter.id != "player", "Passing the dice makes a seated patron the shooter")
	await _click("craps_practice_auto_throw")
	if not reduce:
		var deadline := Time.get_ticks_msec() + Motion.DURATION_MSEC
		while Time.get_ticks_msec() < deadline:
			var progress: float = canvas.surface_animation_progress("craps_roll")
			if progress >= 0.32:
				break
			if progress > 0.06:
				await _snapshot("patron-throw.png")
				break
			await process_frame
	if not await _settled():
		return
	var npc_roll: Dictionary = _state().last_roll
	await _wait_past_auto_gap()
	_expect(_rolls() == before_npc + 1 and npc_roll.get("shooter", {}).get("id") == next_shooter.id and not bool(_state().craps_practice_auto_enabled),
		"An unfunded patron throw settles once, then auto throw switches off")
	app.start_game_test_session("craps")
	await _frames(25)
	state = _state()
	var field: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "field")
	var any_seven: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "any_seven")
	await _click("craps_chip", chip)
	await _click("craps_bet", pass_line)
	await _click("craps_bet", field)
	await _click("craps_bet", any_seven)
	await _click("craps_practice_auto_throw")
	if not await _settled():
		return
	await _wait_past_auto_gap()
	_expect(_rolls() == 1 and bool(_state().craps_payout_open) and bool(_state().craps_practice_auto_enabled),
		"Auto throw waits at the payout even when a second wager stays live")
	var mixed := Guide.result(_state())
	_expect(mixed.rows.size() == 3 and mixed.total == 4 and mixed.paid == 10 and mixed.won == 5 and mixed.returned == 5 and mixed.lost == 5 and mixed.working == 5,
		"A single result reports the paid Field bet, lost Any Seven, and live Pass Line separately")
	_expect(mixed.rows[0].reason == "4 is one of the Field numbers.", "The popup identifies why the Field bet won")
	await _snapshot("payout-popup.png")
	await _close_payout()
	await _wait_for_roll(2)
	_expect(_rolls() == 2, "Continue resumes the live automatic hand")
	await _click("craps_practice_auto_throw")
	# The receipt button waits for the dice to land.
	if not await _settled():
		return
	await _snapshot("roll-result.png")
	await _click("craps_practice_receipt")
	state = _state()
	var resumed := Guide.result(state)
	_expect(state.craps_table_practice.receipt_open and resumed.dice == state.last_roll.dice \
		and resumed.rows.size() == 1 and resumed.working == 5, "The second receipt shows only the live Pass Line")
	await _snapshot("wager-details.png")
	app.start_game_test_session("craps")
	await _frames(25)
	await _click("craps_chip", chip)
	var funds := _funds(app.run_state)
	await _click("craps_quick_bet", 0)
	await _click("craps_throw")
	if not await _settled():
		return
	state = _state()
	_expect(_rolls() == 1 and state.point == 4 and state.working_bets.pass_line == 5 and _funds(app.run_state) == funds - 5 and state.last_net == 0,
		"Bet and roll funds a single Pass Line without counting a new point as a loss")
	for turn in 2:
		await _click("craps_throw")
		if not await _settled():
			return
		_expect(Guide.result(_state()).staged == 0, "Rolling again uses only the live stake")
	_expect(_funds(app.run_state) == funds + 5 and _state().craps_payout_open and _state().last_net == 5,
		"Making the point credits the original stake and shows only the profit")
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	if failures == 0:
		print("BTH_CRAPS_REVIEW_PASS zero and six patrons, payout explanation, mirrored bets, distinct shooter styles, player toss, patron toss, auto toggle, stop mid-roll, mixed settlement, persistent receipt, payout, clear switch, caught switch")
	quit(0 if failures == 0 else 1)


func _close_payout() -> void:
	if bool(_state().craps_payout_open):
		await _click("craps_practice_payout_continue")


func _check_layout(state: Dictionary) -> void:
	var keys := {}
	for mode in Felt.NUMBER_MODES.size():
		for zone: Dictionary in Felt.cells(mode):
			keys[zone.id] = true
	for bet: Dictionary in state.bet_targets:
		_expect(keys.has(bet.id), "Casino felt maps wager " + str(bet.id))
	var seats: Array = state.craps_table_practice.actors
	var names := {}
	var shooters: Array = [state.shooter]
	shooters.append_array(seats.slice(1))
	for shooter: Dictionary in shooters:
		var shot := Motion.build(shooter, seats.size(), 0.0, 0)
		var style: Array = shot.style
		names[style[0]] = true
		var release := float(style[1])
		var pose := Motion.die_pose(shot, release - 0.001, 0)
		var hold: Vector2 = Motion.hand(shot, release - 0.001)
		_expect(hold.distance_to(pose.ground) < 10, "Each throw starts with dice in its own hand")
		var launch: Vector2 = shot.launch
		var wall: Vector2 = shot.wall
		_expect(absf(launch.x - wall.x) > 190 and wall.y > 158 and wall.y < 256, "Shooter reaches the opposite bumper")
		for index in 2:
			for impact in [release, float(style[2]) + index * 0.014, float(style[3]) + index * 0.017, Motion.LAND]:
				var before_contact := Motion.die_pose(shot, impact - 0.0001, index)
				var after_contact := Motion.die_pose(shot, impact + 0.0001, index)
				var before_ground: Vector2 = before_contact.ground
				var after_ground: Vector2 = after_contact.ground
				_expect(before_ground.distance_to(after_ground) < 2 and absf(float(before_contact.lift) - float(after_contact.lift)) < 1,
					"The release, bumper, bounce, and rest stay continuous for both dice")
	_expect(names.size() == shooters.size(), "Every seat has its own throw style")


func _check_receipt_math() -> void:
	var mixed := Guide.receipt(
		{"dice": [3, 3], "total": 6, "point_before": 8, "point_after": 8},
		{"bet_results": [
			{"label": "Place 6", "outcome": "win_working", "stake": 6, "profit": 7},
			{"label": "World", "outcome": "push", "stake": 5, "profit": 0},
			{"label": "Field", "outcome": "loss", "stake": 5, "profit": -5},
		]}, [{"label": "Place 6", "stake": 6}])
	_expect(mixed.paid == 12 and mixed.returned == 5 and mixed.won == 7 and mixed.lost == 5 and mixed.working == 6,
		"Profit on a working bet pays without returning its stake, whereas a push refunds its stake")
	_expect(mixed.rows.size() == 3, "Each wager is itemized once, including a working winner")
	var earlier := Guide.legacy_receipt({"dice": [5, 4], "total": 9}, {"action_id": "pass_craps_dice"}, [])
	_expect(earlier.total == 9 and not bool(earlier.known_wagers), "Older saves retain the dice without guessing wager amounts")


func _state() -> Dictionary:
	return app.game_surface_canvas.realtime_surface_state()


func _funds(run: RunState) -> int:
	return run.bankroll + run.grand_casino_chips


func _rolls() -> int:
	return int(app.run_state.current_environment.game_states.craps.roll_count)


func _settled() -> bool:
	var roll: Dictionary = app.run_state.current_environment.game_states.craps.last_roll
	var animation_id := str(roll.get("animation_id", ""))
	var release_at := int(roll.get("resolved_at_msec", 0)) + Motion.DURATION_MSEC
	var deadline := Time.get_ticks_msec() + Motion.DURATION_MSEC + 1000
	while Time.get_ticks_msec() < deadline:
		var state := _state()
		if not animation_id.is_empty() and state.last_roll.get("animation_id") == animation_id and state.phase == "betting":
			_expect(int(state.surface_time_msec) >= release_at and not state.interaction_locked,
				"The table returns to betting only when the throw has finished")
			await process_frame
			return true
		await process_frame
	_fail("Roll %d did not release the table (phase %s, game clock %d, release %d)." % [
		_rolls(), _state().phase, app._environment_simulation_time_msec(), release_at])
	quit(1)
	return false


func _wait_for_roll(number: int) -> void:
	var deadline := Time.get_ticks_msec() + CrapsGame.AUTO_THROW_GAP_MSEC + 1000
	while _rolls() < number and Time.get_ticks_msec() < deadline:
		await process_frame


func _wait_past_auto_gap() -> void:
	# The table uses simulation milliseconds, independent of headless frame rate.
	var until := app._environment_simulation_time_msec() + maxi(550, CrapsGame.AUTO_THROW_GAP_MSEC + 1)
	var deadline := Time.get_ticks_msec() + 2000
	while app._environment_simulation_time_msec() < until and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(app._environment_simulation_time_msec() >= until, "The table clock advanced past the next automatic throw")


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
