extends "res://tests/test_money_roundtrip.gd"

# Every hands-on cheat runs through the real host once: the clean move, the
# caught move, and what each one costs.
const SIGHT := preload("res://scripts/games/cheats/sight.gd")
const CRAPS_TRICKS := preload("res://scripts/games/craps/craps_tricks.gd")
const BACCARAT := preload("res://scripts/games/baccarat/tricks.gd")
const HOLDEM := preload("res://scripts/games/holdem/deal.gd")
const CLOCK := preload("res://scripts/games/roulette/clock.gd")
const STUCK := preload("res://scripts/games/video_poker/stuck_hold.gd")
const GLITCH := preload("res://scripts/games/video_poker/payout_glitch.gd")
const PLUG := preload("res://scripts/games/slots/slot_plug.gd")
const LATE := preload("res://scripts/games/roulette/late_chip.gd")
const DICE_TRICKS := preload("res://scripts/games/bar_dice/tricks.gd")


func _run() -> void:
	app = TestHost.new()
	app.continuous_environment_clock_enabled = false
	app.script_prewarm_stopping = true
	root.add_child(app)
	await process_frame
	app.set_process(false)
	app.user_settings.coach_tips_enabled = false
	app._ensure_full_content_library_loaded()
	var chosen := OS.get_cmdline_user_args()
	for id: String in ["bar_dice", "craps", "blackjack", "baccarat", "roulette", "crew_draw_poker", "video_poker", "slot", "pull_tabs"]:
		if chosen.is_empty() or id in chosen:
			await call("_cheat_" + id)
	if chosen.is_empty() or "slot" in chosen:
		await _cheat_second_cabinet()
	if chosen.is_empty() or "refused" in chosen:
		await _refuse_every_cheat()
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	for frame in 5:
		await process_frame
	app.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	quit(mini(failures.size(), 1))


func _open(game_id: String, loadout: Array = [], variant: String = "") -> bool:
	app.close_game_test_menu()
	app.test_game = game_id
	app.test_loadout = loadout
	var opened: Dictionary = app.start_game_test_session(game_id, variant) if not variant.is_empty() else app.start_game_test_session(game_id)
	app.test_loadout = []
	if not opened.get("ok", false):
		_fail(game_id, "could not open the table: %s" % [opened.get("errors", [])])
		return false
	app.game_surface_canvas.set_process(false)
	await _tick()
	return true


# Runs the clock to the first moment the light is (or is not) on the target and
# leaves enough of that moment for the move.
func _wait_for_light(target: Rect2, lit: bool, room: int = 700) -> void:
	for step in 1200:
		var now := app.test_time + 20
		_set_table_time(now)
		var eyes: Array = app.game_surface_canvas.state.eyes
		if lit and SIGHT.watching(eyes, now, target) and SIGHT.watching(eyes, now + 120, target):
			break
		if not lit and SIGHT.clear_for(eyes, now, target) >= room:
			break
	app._advance_game_surface_realtime_state()
	await process_frame


# Acts without moving the clock first.
func _act(action: String, index: int = 0) -> void:
	app._on_game_surface_action(action, index)
	# The host presents a settled action a frame later.
	for i in 3:
		await process_frame


func _cheat_bar_dice() -> void:
	const GAME := "bar_dice"
	if not await _open(GAME, ["pocket_die_6", "pocket_die_5"]):
		return
	var canvas: Control = app.game_surface_canvas
	await _click("bar_dice_roll")
	var before := _account()
	var dice: Array = canvas.state.player.duplicate()
	var target := dice.find(dice.min())
	await _act("bar_dice_palm", 6)
	await _wait_for_light(DICE_TRICKS.die_rect(target), false)
	await _act("bar_dice_select", target)
	dice[target] = 6
	var result: Dictionary = app.last_game_result
	if canvas.state.player != dice or app.run_state.inventory.has("pocket_die_6") or result.get("cheat_grade") != "clean" \
			or result.suspicion_delta <= 0 or app.run_state.bankroll != before.cash or not _incomplete():
		_fail(GAME, "a clean pocket die must replace one die, be used up and leave the hand running: %s %s" % [canvas.state.player, _message()])
		return
	await _tick()
	target = dice.find(dice.min())
	await _act("bar_dice_palm", 5)
	await _wait_for_light(DICE_TRICKS.die_rect(target), true)
	await _act("bar_dice_select", target)
	if canvas.state.player != dice or app.run_state.inventory.has("pocket_die_5") or app.last_game_result.get("cheat_grade") != "caught" or not _incomplete():
		_fail(GAME, "a swap in the light must lose the pocket die and leave the table die alone: " + _message())
		return
	await _tick()
	var moving: Array = canvas.state.reroll.duplicate()
	if moving.is_empty():
		await _click("bar_dice_select", 0)
		moving = canvas.state.reroll.duplicate()
	await _act("bar_dice_load")
	var shake: Dictionary = canvas.state.shake
	while DICE_TRICKS.wall_face(shake, app.test_time) != 6:
		_set_table_time(app.test_time + 20)
	await _act("bar_dice_pin")
	var heat := app.run_state.suspicion_level()
	while SIGHT.watching(canvas.state.eyes, app.test_time, DICE_TRICKS.CUP):
		_set_table_time(app.test_time + 20)
	await _act("bar_dice_release")
	if int(canvas.state.player[moving[0]]) != 6 or canvas.state.shake_number != 2 or not canvas.state.shake.is_empty() or app.run_state.suspicion_level() <= heat:
		_fail(GAME, "a pinned die must land on the face it was pinned at: %s %s" % [canvas.state.player, _message()])
		return
	await _tick()
	await _click("bar_dice_resolve")
	if _incomplete() or canvas.state.phase != "settled" or canvas.state.player_total != canvas.state.player.reduce(func(sum, face): return sum + face, 0):
		_fail(GAME, "the hand must settle normally after its cheats: " + _message())


func _cheat_craps() -> void:
	const GAME := "craps"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	await _click("craps_quick_bet", 0)
	var before := _account()
	await _act("craps_palm", 6)
	await _wait_for_light(CRAPS_TRICKS.HAND, false)
	await _act("craps_swap")
	if app.last_game_result.get("cheat_grade") != "clean" or int(canvas.state.craps_gaff.get("face", 0)) != 6 \
			or app.run_state.bankroll != before.cash or canvas.state.total_wager_cost <= 0:
		_fail(GAME, "a clean pocket die must join the pair without throwing or charging: %s %s" % [canvas.state.craps_gaff, _message()])
		return
	await _tick()
	# The slide starts flat, so a quick release in the dark is a good one.
	await _wait_for_light(CRAPS_TRICKS.HAND, false)
	await _act("craps_setting")
	while canvas.state.craps_slide.face != 5:
		await _act("craps_slide_face", 1)
	var quoted := int(canvas.state.slide_heat)
	await _act("craps_slide_go")
	if canvas.state.last_roll.get("dice") != [5, 6] or not canvas.state.craps_gaff.is_empty() or app.last_game_result.get("suspicion_delta", 0) <= 0 or app.last_game_result.suspicion_delta != quoted:
		_fail(GAME, "a slid 5 beside a pocket 6 must roll 11: %s %s" % [canvas.state.last_roll.get("dice"), _message()])
		return
	while not canvas.state.craps_payout_open:
		await _tick()
	await _click("craps_practice_payout_continue")
	await _act("craps_palm", 4)
	await _wait_for_light(CRAPS_TRICKS.HAND, true)
	await _act("craps_swap")
	if app.last_game_result.get("cheat_grade") != "caught" or not canvas.state.craps_gaff.is_empty():
		_fail(GAME, "a swap in the light must lose the pocket die: " + _message())


# Runs the table until the predicate holds, one frame of clock at a time.
func _until(ready: Callable, limit: int = 1500) -> bool:
	for step in limit:
		if ready.call():
			return true
		_set_table_time(app.test_time + 20)
	return false


func _balance() -> int:
	return app.run_state.wager_balance_for_game(app.test_game, app.run_state.current_environment)


# Deals until a Blackjack hand is still open after the opening cards.
func _deal_open_hand() -> void:
	var canvas: Control = app.game_surface_canvas
	while not canvas.state.chip_view.live:
		await _click("blackjack_deal")
		for i in 6:
			await _tick()
		if not canvas.state.chip_view.live and canvas.state.get("settle_available", false):
			await _click("blackjack_settle")
			for i in 6:
				await _tick()


# With cheating off, no control may change the table, the hand or the Heat.
func _refuse_every_cheat() -> void:
	const CONTROLS := {
		"bar_dice": [["bar_dice_load", 0], ["bar_dice_palm", 6]],
		"craps": [["craps_setting", 0], ["craps_palm", 6]],
		"blackjack": [["blackjack_stack", 1], ["blackjack_peek", 0], ["blackjack_count_toggle", 0]],
		"baccarat": [["baccarat_follow", 0]],
		"roulette": [["roulette_read_wheel", 0]],
		"crew_draw_poker": [["poker_nick", 0]],
		"video_poker": [["video_poker_mark", 0]],
		"slot": [["slot_plug", 0]],
		"pull_tabs": [["pull_tab_detector_scan", 0]],
	}
	const ITEMS := {"slot": "payday_plug", "pull_tabs": "tab_detector"}
	for id: String in CONTROLS:
		if not await _open(id, ["pocket_die_6", "payday_plug", "tab_detector"]):
			continue
		if id == "blackjack":
			await _deal_open_hand()
		elif id in ["bar_dice", "video_poker"]:
			await _click({"bar_dice": "bar_dice_roll", "video_poker": "video_poker_deal"}[id])
		elif id == "craps":
			await _click("craps_quick_bet", 0)
		var rules: Dictionary = app.run_state.challenge_modifiers()
		rules.disable_cheat_actions = true
		app.run_state.challenge_config.modifiers = rules
		if id == "slot":
			app._refresh_table()
			if not app.game_surface_canvas.state.get("slot_plug_ready", false):
				_fail(id, "A carried plug must still let the player ask why it can't be used")
		for control: Array in CONTROLS[id] + ([[ITEMS[id], -1]] if id in ITEMS else []):
			app.game_surface_canvas.refusal = {}
			var before := [app.game_surface_ui_state.duplicate(true), app.run_state.current_environment.game_states.duplicate(true), app.run_state.suspicion_level(), app.run_state.inventory.duplicate()]
			if control[1] < 0:
				app.run_state.set_active_item(control[0])
				if not app.use_active_item_slot() or app.popup_choices.event_choice_focus_controls().is_empty():
					_fail(id, "The active item did not offer confirmation")
					continue
				var confirm := app.popup_choices.event_choice_focus_controls().front() as Button
				confirm.button_down.emit()
				confirm.pressed.emit()
				if not confirm.is_inside_tree() or confirm.is_visible_in_tree() or app.popup_choices.finish_event_choice_popup_button_press():
					_fail(id, "Confirmation must close once and keep the input target attached through release")
			else:
				await _act(control[0], control[1])
			if app.game_surface_canvas.refusal.is_empty():
				_fail(id, "%s did not explain why cheating is off" % control[0])
			if [app.game_surface_ui_state, app.run_state.current_environment.game_states, app.run_state.suspicion_level(), app.run_state.inventory] != before:
				_fail(id, "%s must do nothing when cheating is off: %s" % [control[0], _message()])
	# X-Ray Glasses see through a ticket only while cheating is allowed.
	for allowed: bool in [true, false]:
		for id: String in ["pull_tabs", "scratch_tickets"]:
			if not await _open(id, ["xray_glasses"]):
				continue
			var rules: Dictionary = app.run_state.challenge_modifiers()
			rules.disable_cheat_actions = not allowed
			app.run_state.challenge_config.modifiers = rules
			app._refresh_table()
			var heat := app.run_state.suspicion_level()
			if id == "scratch_tickets":
				await _click("scratch_buy", 0)
				if not app.last_game_result.has("scratch_ticket"):
					_fail(id, "could not buy a ticket: " + _message())
			var seen: Array = app.last_game_result.get("scratch_xray_peeks", []) if id == "scratch_tickets" else app.game_surface_canvas.state.get("pull_tab_item_state", {}).get("xray_targets", [])
			if id == "scratch_tickets" and allowed:
				var heat_cost := app.run_state.suspicion_level() - heat
				if heat_cost != 6 or seen.size() not in [2, 3]:
					_fail(id, "X-Ray Glasses revealed %d spots for %d Heat" % [seen.size(), heat_cost])
			if seen.is_empty() == allowed or (app.run_state.suspicion_level() > heat and not allowed):
				_fail(id, "X-Ray Glasses with cheats %s saw %d marks and moved Heat by %d" % ["on" if allowed else "off", seen.size(), app.run_state.suspicion_level() - heat])
			if id == "scratch_tickets":
				app.current_game.call("advance_line", app.run_state, app.run_state.current_environment, 10.0, true, app.test_time)
				await _click("scratch_collect_tray")
				await _click("open_inventory_scratch")
				var mat = app.ticket_desk.mat
				if mat == null or mat.ids.is_empty():
					_fail(id, "The purchased ticket never reached the scratch mat")
					continue
				mat._select(0)
				var view: Dictionary = mat.surface.state
				if view.scratch_xray_peeks != seen or not ScratchTicketsGame._ticket_is_unscratched(view.scratch_ticket):
					_fail(id, "The mat must show exactly the purchased peeks without disturbing the foil")
				mat._put_away()


func _cheat_blackjack() -> void:
	const GAME := "blackjack"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	var game = app.current_game
	for i in 3:
		await _click("blackjack_stack", 1)
	await _deal_open_hand()
	for step in 100:
		var beam: Dictionary = game.DealerSight.project(step / 100.0, 29, 29, 100, {}, 0)
		if game.DealerSight.on_wager(beam) and beam.depth < game.DealerSight.WAGER.y - 13.0 - game.DealerSight.EYES.y:
			_fail(GAME, "light that stops short of the chips must not catch them")
			return
	var stake := int(canvas.state.chip_view.amount)
	var cash := _balance()
	var sight := func(lit: bool) -> bool:
		var session: Dictionary = app.game_surface_ui_state.duplicate()
		var table: Dictionary = game._table_state_preview(app.run_state, app.run_state.current_environment)
		session["surface_time_msec"] = app.test_time
		return (game._judge_chips(table, session, app.run_state, app.test_time).grade == ("caught" if lit else "clean"))
	_until(sight.bind(false))
	await _act("blackjack_stack", 1)
	var raised := int(canvas.state.chip_view.amount)
	if raised != ceili(stake * 1.5) or _balance() != cash - (raised - stake) or app.last_game_result.get("cheat_grade") != "clean" or not canvas.state.chip_view.live:
		_fail(GAME, "a clean raise must charge only the added chips and keep the hand open: %d to %d, %d to %d, %s" % [stake, raised, cash, _balance(), _message()])
		return
	await _tick()
	cash = _balance()
	_until(sight.bind(true))
	await _act("blackjack_stack", 1)
	if int(canvas.state.chip_view.amount) != raised or _balance() != cash or app.last_game_result.get("cheat_grade") != "caught":
		_fail(GAME, "a raise in the light must change nothing but Heat: " + _message())
		return
	await _tick()
	# The added chips ride on this hand alone.
	cash = _balance()
	for step in 20:
		if canvas.state.get("settle_available", false) or not canvas.state.chip_view.live:
			break
		await _click("blackjack_stand")
	for step in 6:
		if canvas.state.get("settle_available", false):
			await _click("blackjack_settle")
		await _tick()
	var last: Dictionary = game._table_state_preview(app.run_state, app.run_state.current_environment).last_result
	if int(last.total_wager) != raised or _balance() != cash + int(last.bankroll_delta) or int(canvas.state.chip_view.amount) != stake:
		_fail(GAME, "a raised hand must settle at %d and the next bet go back to %d: %s, bet %d, %d to %d" % [raised, stake, last.total_wager, canvas.state.chip_view.amount, cash, _balance()])


# Sits out hands until the condition holds.
func _sit_out(ready: Callable) -> bool:
	for hand in 40:
		if ready.call():
			return true
		await _click("baccarat_deal")
		await _tick()
		await _tick()
		if app.game_surface_canvas.state.shuffle_busy:
			await _tick()
	return ready.call()


func _press(action: String, index: int, rect: Rect2, lit: bool) -> void:
	var canvas: Control = app.game_surface_canvas
	var green: Vector2 = canvas.state.nick_green
	var press := int((green.x + green.y) * 0.5 * BACCARAT.Marks.PRESS_MSEC)
	if lit:
		_until(func() -> bool: return [press - 240, press - 120, press].all(func(at: int) -> bool: return SIGHT.watching(canvas.state.eyes, app.test_time + at, rect)))
	else:
		await _wait_for_light(rect, false, press + 300)
	await _act(action, index)
	_set_table_time(app.test_time + press)
	await _act(action, index)


func _cheat_baccarat() -> void:
	const GAME := "baccarat"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	var chips := app.run_state.grand_casino_chips
	await _sit_out(func() -> bool: return not canvas.state.mark_targets.is_empty())
	var target: Dictionary = canvas.state.mark_targets[0]
	await _press("baccarat_mark", target.index, target.rect, false)
	var key: String = BACCARAT.Marks.key(target.card)
	if canvas.state.marks != [key] or app.last_game_result.get("cheat_grade") != "clean" or app.run_state.suspicion_level() <= 0 or app.run_state.grand_casino_chips != chips:
		_fail(GAME, "a clean nick must mark that card for Heat alone: %s %s" % [canvas.state.marks, _message()])
		return
	await _tick()
	await _click("baccarat_follow")
	await _sit_out(func() -> bool: return canvas.state.shuffling)
	if not canvas.state.shuffling or canvas.state.shuffle.ribbon.size() != 1:
		_fail(GAME, "the marked card must turn up in the shuffle")
		return
	var log: Array = app.run_state.current_environment.game_states[GAME].card_log
	var slug := int(canvas.state.shuffle.slug)
	var rect: Rect2 = BACCARAT.Shuffle.pack_rect(BACCARAT.FELT, slug)
	_until(func() -> bool: return BACCARAT.Shuffle.stage(canvas.state.shuffle, app.test_time).name == "cut")
	await _wait_for_light(rect, false)
	await _act("baccarat_cut", slug)
	for i in 3:
		await _tick()
	var calls: Array = canvas.state.calls.duplicate()
	if calls.is_empty() or app.last_game_result.get("cheat_grade") != "clean":
		_fail(GAME, "cutting to the followed pack must call its hands: " + _message())
		return
	for winner: String in calls:
		await _click("baccarat_deal")
		if app.last_game_result.get("baccarat_winner") != winner:
			_fail(GAME, "the cut called %s and dealt %s" % [winner, app.last_game_result.get("baccarat_winner")])
			return
		await _tick()
		await _tick()
	await _sit_out(func() -> bool: return not canvas.state.mark_targets.is_empty())
	target = canvas.state.mark_targets[0]
	await _press("baccarat_mark", target.index, target.rect, true)
	if not canvas.state.marks.is_empty() or app.last_game_result.get("cheat_grade") != "caught":
		_fail(GAME, "a nick in the light must cost every mark: %s %s" % [canvas.state.marks, _message()])


# Steps the clock and lets the surface refresh and any due landing or slide run.
func _step_to(at: int) -> void:
	while app.test_time < at:
		_set_table_time(mini(at, app.test_time + 100))
		app.next_game_surface_realtime_refresh_units = 0
		app._advance_game_surface_automation()
		app._advance_game_surface_realtime_state()
		await process_frame


func _cheat_roulette() -> void:
	const GAME := "roulette"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	await _act("roulette_read_wheel")
	if not bool(canvas.state.clock_open):
		_fail(GAME, "clocking must launch a ball that can still take chips: " + _message())
		return
	var plan: Dictionary = canvas.state.clock.plan
	for tap in 3:
		var at := app.test_time + 250
		while absi(CLOCK.error(plan, at)) > 12:
			at += 10
		await _step_to(at)
		await _act("roulette_read_wheel")
	var winner := str(canvas.state.last_result.winning_number)
	if canvas.state.clock.reading.step != 3 or winner not in canvas.state.clock.numbers or canvas.state.clock.numbers.size() != 5:
		_fail(GAME, "three sharp taps must leave five numbers with the winner inside: %s" % [canvas.state.clock.reading])
		return
	var before := _account()
	var target := -1
	for i in canvas.state.bet_targets.size():
		if canvas.state.bet_targets[i].type == "straight" and canvas.state.bet_targets[i].numbers == [winner]:
			target = i
	var box := Rect2(canvas.state.bet_targets[target].rect.x, canvas.state.bet_targets[target].rect.y, canvas.state.bet_targets[target].rect.w, canvas.state.bet_targets[target].rect.h)
	await _wait_for_light(box, false, 260)
	await _act("roulette_bet", target)
	var stake := int(canvas.state.clock.chips[0].stake)
	await _step_to(int(canvas.state.last_result.resolved_at_msec) + int(canvas.state.spin_duration_msec) + 60)
	if _account().cash + _account().chips - before.cash - before.chips != stake * 35 or not app.last_game_result.get("roulette_wheel_clocked", false) or app.last_game_result.suspicion_delta <= 0:
		_fail(GAME, "a late chip on the winner must pay 35 to 1 for Heat: " + _message())
		return
	# Some spins never leave the croupier looking away for long enough.
	var chosen := -1
	for spin in 12:
		chosen = _clear_late_chip()
		if chosen >= 0:
			break
		await _step_to(int(canvas.state.late.until) + 400)
		await _act("roulette_read_wheel")
		await _step_to(int(canvas.state.last_result.resolved_at_msec) + int(canvas.state.spin_duration_msec) + 60)
	if chosen < 0:
		_fail(GAME, "a dozen spins never gave a late chip a clear moment")
		return
	before = _account()
	var heat := app.run_state.suspicion_level()
	var move: Dictionary = canvas.state.late.spots[chosen]
	await _act("roulette_past_post", chosen)
	await _step_to(app.test_time + int(move.msec) + 120)
	var paid: int = _account().cash + _account().chips - before.cash - before.chips
	if paid != LATE.pays(move) or app.run_state.suspicion_level() <= heat or bool(canvas.state.past_post_available):
		_fail(GAME, "a clean slide as the ball lands must pay once: %s %s" % [paid, _message()])


# Moves the clock to a moment one of the late chips can go down unseen.
func _clear_late_chip() -> int:
	var late: Dictionary = app.game_surface_canvas.state.late
	for at in range(app.test_time, int(late.until), 20):
		for i in late.spots.size():
			var move: Dictionary = late.spots[i]
			if at + int(move.msec) < int(late.until) and LATE.judge(app.game_surface_canvas.state.eyes, at, move).grade == "clean":
				_set_table_time(at)
				return i
	return -1


# The rest of the table takes its turns on the table clock.
func _pass_time() -> void:
	await _tick()
	app._advance_game_surface_automation()
	await process_frame


func _cheat_crew_draw_poker() -> void:
	const GAME := "crew_draw_poker"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	var marked := ""
	for hand in 20:
		if canvas.state.phase == "idle":
			await _click("poker_new_session" if canvas.state.legal_actions[0].id == "new_session" else "poker_deal")
		for i in 40:
			if canvas.state.turn_owner == "player" and not canvas.state.surface_realtime_state_refresh:
				break
			await _pass_time()
		for seat: Dictionary in canvas.state.seats:
			for card: Dictionary in seat.cards:
				if card.has("nick") and not marked.is_empty():
					return
		if marked.is_empty() and not canvas.state.mark_targets.is_empty():
			var target: Dictionary = canvas.state.mark_targets[0]
			var stack := int(canvas.state.player_stack)
			await _press("poker_nick", target.index, target.rect, false)
			marked = HOLDEM.Marks.key(target.card)
			if canvas.state.marks != [marked] or app.last_game_result.get("cheat_grade") != "clean" or app.run_state.suspicion_level() <= 0 or int(canvas.state.player_stack) != stack or canvas.state.turn_owner != "player":
				_fail(GAME, "a clean nick must mark that card for Heat and leave the turn alone: %s %s" % [canvas.state.marks, _message()])
				return
			await _pass_time()
		if canvas.state.turn_owner == "player":
			await _click("poker_fold")
		for i in 60:
			if canvas.state.phase == "idle":
				break
			await _pass_time()
	_fail(GAME, "the marked card must show on the back of a rival's hand")


func _cheat_video_poker() -> void:
	const GAME := "video_poker"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	await _click("video_poker_deal")
	var card: Dictionary = canvas.state.hand[1]
	var before := _account()
	await _click("video_poker_mark")
	await _click("video_poker_weld", 1)
	var box: Rect2 = STUCK.card_rect(STUCK.lane(0, int(canvas.state.hand_count)), int(canvas.state.hand_count), 1)
	_until(func() -> bool: return absi(STUCK.error(canvas.state.weld, app.test_time)) <= 20 \
		and SIGHT.judge(canvas.state.eyes, app.test_time, app.test_time, box, STUCK.TAIL_MSEC).grade == "clean")
	await _act("video_poker_weld", 1)
	if canvas.state.jam.get("deals") != STUCK.SHARP_DEALS or canvas.state.phase != "hold" or _account().cash != before.cash or app.last_game_result.suspicion_delta <= 0:
		_fail(GAME, "a sharp weld must hold the card for Heat and leave the hand open: " + _message())
		return
	var paid := false
	for hand in 60:
		if canvas.state.phase == "hold":
			await _click("video_poker_hold", 1)
			if canvas.state.jam_live and (not 1 in canvas.state.holds or canvas.state.hand[1].rank != card.rank or canvas.state.hand[1].suit != card.suit):
				_fail(GAME, "the welded card must come back held on the next deal")
				return
			await _click("video_poker_draw")
			for frame in 5:
				if canvas.state.phase == "settled":
					break
				await _tick()
		if canvas.state.glitch.available:
			paid = true
			break
		await _click("video_poker_deal")
	if not paid:
		_fail(GAME, "no win came up to glitch: " + _message())
		return
	var win := int(canvas.state.win_credits)
	before = _account()
	await _act("video_poker_glitch")
	for beat in 2:
		_set_table_time(GLITCH.beat_at(canvas.state.glitch.run, beat))
		if SIGHT.watching(canvas.state.eyes, app.test_time, GLITCH.KEYS[beat]):
			continue
		await _act("video_poker_glitch_tap", beat)
	var times := int(canvas.state.glitch.times)
	await _act("video_poker_glitch_cash")
	await _tick()
	if _account().cash + _account().chips - before.cash - before.chips != win * (times - 1) or canvas.state.glitch.available:
		_fail(GAME, "cashing out must pay the shown multiple once: x%d on %d, %s" % [times, win, _message()])


# Moves the clock to a moment of the spin that is on the glass.
func _cheat_pull_tabs() -> void:
	const GAME := "pull_tabs"
	if not await _open(GAME):
		return
	var canvas: Control = app.game_surface_canvas
	var heat := app.run_state.suspicion_level()
	await _act("pull_tab_detector_scan")
	var view: Dictionary = canvas.state.pull_tab_item_state.penlight
	if view.is_empty() or app.run_state.suspicion_level() <= heat:
		_fail(GAME, "Peek must turn the light on for Heat: " + _message())
		return
	var before := _account()
	await _act("pull_tab_buy", 0)
	if _account().cash != before.cash or _account().chips != before.chips:
		_fail(GAME, "no sale while the light is on")
	heat = app.run_state.suspicion_level()
	# Hold still until the laser crosses the lit stack.
	while PENLIGHT.seen_at(view.light, view.eyes, app.test_time) < 0 and not PENLIGHT.spent(view.light, app.test_time):
		_set_table_time(app.test_time + 50)
	var seen := PENLIGHT.seen_at(view.light, view.eyes, app.test_time) >= 0
	app._advance_game_surface_automation()
	await process_frame
	var after: Dictionary = canvas.state.pull_tab_item_state
	if not after.penlight.is_empty() or not after.tab_detector_target.is_empty() or (app.run_state.suspicion_level() > heat) != seen:
		_fail(GAME, "a seen light must end the search and cost Heat again: " + _message())


func _spin_to(msec: int) -> void:
	# The reels keep real time, so move the spin instead of the clock.
	var canvas: Control = app.game_surface_canvas
	var channel: Dictionary = canvas.surface_animation_channels.slot_spin
	channel.started_msec = int(channel.started_msec) - (msec - roundi(canvas.surface_elapsed("slot_spin") * 1000.0))
	app.next_game_surface_realtime_refresh_units = 0
	app._advance_game_surface_realtime_state()


# Two of the same machine can stand in one room.
func _cheat_second_cabinet() -> void:
	const KEY := "slot:2"
	if not await _open("slot", ["payday_plug"]):
		return
	var states: Dictionary = app.run_state.current_environment.game_states
	states[KEY] = states.slot.duplicate(true)
	var first: Dictionary = states.slot.duplicate(true)
	app.cabinet_entry._bind_game(app.current_game, "slot", KEY)
	await _act("slot_plug")
	states = app.run_state.current_environment.game_states
	if states.slot != first or states[KEY] == first or app.last_game_result.get("game_state_key") != KEY:
		_fail(KEY, "a cheat must stay with the machine it was played on: " + _message())


func _cheat_slot() -> void:
	const GAME := "slot"
	if not await _open(GAME, ["payday_plug"]):
		return
	var canvas: Control = app.game_surface_canvas
	var before := _account()
	await _act("slot_plug")
	var plug: Dictionary = canvas.state.slot_plug
	if plug.is_empty() or app.run_state.inventory.has("payday_plug") or _account().cash != before.cash or _account().chips != before.chips:
		_fail(GAME, "plugging in must use up the plug and nothing else: " + _message())
		return
	# The cabinet's own clock ran on while the plug went in.
	_set_table_time(int(plug.at))
	while PLUG.band(PLUG.level(plug, app.test_time)) < 1 or SIGHT.judge(canvas.state.slot_eyes, app.test_time, app.test_time, PLUG.KEY, 160).grade != "clean":
		_set_table_time(app.test_time + 20)
	var band: int = PLUG.band(PLUG.level(plug, app.test_time))
	var heat := app.run_state.suspicion_level()
	await _act("slot_plug")
	if band > 2:
		_fail(GAME, "the laser must leave room to trip the plug")
		return
	var pay: int = canvas.state.slot_plug_pays[band]
	if _account().cash + _account().chips - before.cash - before.chips != pay or app.run_state.suspicion_level() <= heat or not canvas.state.slot_plug.is_empty():
		_fail(GAME, "tripping the plug in band %d must pay $%d once for Heat: %s" % [band, pay, _message()])
		return
	await _tick()
	for spin in 120:
		await _act("slot_spin")
		if canvas.state.slot_animation_plan.get("spring", {}).has("bell"):
			break
		await _act("slot_fast_stop")
		await _tick()
	if not canvas.state.slot_animation_plan.get("spring", {}).has("bell"):
		_fail(GAME, "no reel tease came up to nudge")
		return
	_spin_to(int(canvas.state.slot_animation_plan.spring.bell) + 40)
	await _act("slot_nudge")
	if canvas.state.slot_animation_plan.get("nudge", {}).get("skill_outcome") != "perfect" or not SlotMachineState.active_bonus_incomplete(app.current_game._read_machine(app.run_state.current_environment)):
		_fail(GAME, "a nudge on the bell must open the bonus: " + _message())
		return
	var encore: Dictionary = canvas.state.slot_animation_plan.get("spring", {})
	if encore.is_empty():
		return
	var steps := int(app.current_game._read_machine(app.run_state.current_environment).active_bonus.total_steps)
	_spin_to(int(encore.bell) + 40)
	await _act("slot_nudge")
	var bonus: Dictionary = app.current_game._read_machine(app.run_state.current_environment).active_bonus
	if int(bonus.get("total_steps", 0)) <= steps or canvas.state.slot_animation_plan.has("spring"):
		_fail(GAME, "a second shove on the bell must sweeten the bonus once: " + _message())
