extends SceneTree

const Host := preload("res://scripts/ui/foundation_main.gd")
const Night := preload("res://scripts/core/bar_pool_night.gd")
const Pool := Night.Pool
const Stock := preload("res://scripts/core/tickets/scratch_cabinet_stock.gd")
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		failed = true
	return ok


func _sink_eight(pool: Pool, cleared: bool) -> void:
	pool.match_state.on_break = false
	pool.match_state.groups = [Pool.Match.Group.SOLIDS, Pool.Match.Group.STRIPES]
	for ball in range(1, 8):
		pool.pocketed[ball] = int(cleared)
	pool.sunk = 7 if cleared else 0
	pool.balls[0] = Vector2(144, 61)
	pool.balls[8] = Vector2(144, 24)
	check(pool.strike(Vector2.UP, 2.2 * Pool.UNITS_PER_METRE, Vector2.ZERO, 0.0), "Could not start the finishing shot")


func _settle(pool: Pool) -> void:
	for step in range(300):
		pool.advance(0.02)


func _run() -> void:
	var app := Host.new()
	app.continuous_environment_clock_enabled = false
	app.script_prewarm_stopping = true
	root.add_child(app)
	await process_frame
	app.user_settings.coach_tips_enabled = false
	app.open_environment_test_menu()
	if not check(app._select_environment_test_layout("bar::bar_pool_night"), "The Bar scenario selector is missing Pool Night"):
		quit(1)
		return
	app.environment_test_seed_input.text = "POOL-NIGHT"
	var launched := app.start_environment_test_session()
	if not check(launched.get("ok", false), "Could not enter Pool Night: %s" % launched):
		quit(1)
		return
	await process_frame
	var run := app.run_state
	var bracket := Night.view(run)
	if not check(bracket.get("invited", false), "Mara did not invite the player on arrival"):
		quit(1)
		return
	var invite_id := Night.invite_event_id(bracket.key)
	check(not run.pending_talk_event(invite_id).is_empty(), "The invitation never reached the Talk Dock")
	var canvas := app.environment_canvas
	canvas._open_bar_pool()
	var view = canvas.bar_pool_view
	var pool: Pool = view.pool
	var bankroll := run.bankroll
	view._use_board()
	if not check(Night.view(run).phase == "semifinal" and pool.match_state.enabled and run.bankroll == bankroll,
			"Free sign-up did not start the semifinal at the real table"):
		quit(1)
		return
	check(run.pending_talk_event(invite_id).is_empty(), "Signing up left the invitation covering the table")
	check(not pool.reposition_cue(Pool.CUE_SPOT + Vector2(25, 0)), "Free placement moved the cue ball during a match")
	canvas.bar_interior.brush_pool(canvas.bar_interior.pool_to_art(pool.balls[0]) - Vector2(6,0), canvas.bar_interior.pool_to_art(pool.balls[0]))
	check(not pool.moving and pool.match_state.enabled, "Brushing the room table interrupted a tournament match")

	# Let the opponent take a real turn after the player fouls the break.
	check(pool.shoot(Vector2(-12, 0)), "The opening break was rejected")
	_settle(pool)
	check(pool.match_state.side == Pool.Match.Side.HOUSE and pool.match_state.ball_in_hand, "A soft break gave the wrong side the table")
	view._process(1.0)
	view._process(1.0)
	check(pool.moving and pool.shots == 2, "The opponent did not place the cue and shoot")
	_settle(pool)
	pool.rack(true)
	# A legal shot saved in motion must settle identically after Continue.
	_sink_eight(pool, true)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var saved := Night.view(restored)
	if not check(saved.get("phase") == "semifinal" and saved.get("table", {}).get("moving", false),
			"The committed semifinal stroke was lost on save"):
		quit(1)
		return
	var replay := Pool.new()
	replay.restore_match(saved.table)
	_settle(replay)
	check(Night.record_table(restored, saved.key, saved.phase, replay) and Night.view(restored).phase == "final_call",
			"The restored stroke did not advance the bracket")
	_settle(pool)
	check(Night.view(run).phase == "final_call" and not run.carries_item(Night.TROPHY), "First victory paid out early or failed to advance")
	var semifinalist: String = bracket.finalist
	view.close()
	canvas._open_bar_pool()
	view._use_board()
	check(Night.view(run).phase == "final" and view.bracket.finalist == semifinalist and pool.shots == 0,
			"The final did not start a fresh rack against the other semifinal winner")
	check(not Night.record_table(run, bracket.key, "semifinal", replay), "A late semifinal result overwrote the final")
	_sink_eight(pool, true)
	_settle(pool)
	check(Night.view(run).phase == "champion" and run.inventory.count(Night.TROPHY) == 1, "The final did not award one trophy")
	check(not Night.record_table(run, bracket.key, "final", pool), "The same final was paid twice")
	check(Stock.delivery_count(45, run, run.game_clock_minutes) == 1 and Stock.delivery_count(39, run) == 0
			and Stock.delivery_count(90, run) == 2 and Stock.delivery_count(45, run, run.game_clock_minutes - 1) == 0,
			"The carried trophy did not raise the scheduled delivery chance by ten points from the award onward")
	view._use_board()
	check(not pool.match_state.enabled and pool.can_shoot() and not Night.enter_round(run, bracket.key, "open"),
			"Free play reopened the bracket or left the table locked")
	_check_free_placement(view)

	var loser := Pool.new()
	check(Night.enter_round(restored, saved.key, "final_call"), "Could not start the saved final")
	loser.rack(true)
	_sink_eight(loser, false)
	_settle(loser)
	check(Night.record_table(restored, saved.key, "final", loser) and Night.view(restored).phase == "lost_final"
			and not restored.carries_item(Night.TROPHY) and not Night.enter_round(restored, saved.key, "open"),
			"An early 8-ball allowed re-entry or issued a prize")
	await _check_cash_match(app)
	app.free()
	if not failed:
		print("Pool Night bracket, cash offers, escrow, Continue, payout, rematch and forfeit passed.")
	quit(1 if failed else 0)


func _check_free_placement(view: Control) -> void:
	const Art := preload("res://scripts/ui/dive_bar/bar_pool_table_art.gd")
	var pool: Pool = view.pool
	view._opened_at = -1.0
	var origin := Art.project(pool.balls[0])
	var destination := Pool.CUE_SPOT + Vector2(25, 12)
	for source in [view.Pointer.TOUCH, view.Pointer.MOUSE]:
		view._button(origin, true, source)
		view._motion(Art.project(destination), source)
		check(view.gesture == view.Gesture.REPOSITION and Art.project(pool.balls[0]).is_equal_approx(origin),
				"Picking up the free-play cue ball fired a shot or committed before release")
		view._button(Art.project(destination), false, source)
		check(pool.balls[0].is_equal_approx(destination) and pool.shots == 0 and not pool.moving,
				"The free-play cue ball did not land on open felt")
		origin = Art.project(pool.balls[0])
		destination = Pool.CUE_SPOT
	view._button(origin, true, view.Pointer.MOUSE)
	view._button(Art.project(pool.balls[1]), false, view.Pointer.MOUSE)
	check(Art.project(pool.balls[0]).is_equal_approx(origin), "An occupied drop spot moved the cue ball")


func _check_cash_match(app: Host) -> void:
	check(Night.Wager.view(app.run_state).is_empty(), "A cash game appeared on tournament night")
	var sampler := RunState.new()
	sampler.seed_text = "BAR-VISITS"
	sampler.current_environment = {"id": "bar", "archetype_id": "bar", "scenario_id": "bar_dead_tuesday"}
	var present := 0
	for i in range(200):
		sampler.current_environment.environment_visit_id = "visit_%d" % i
		if Night.table_view(sampler).has("quote"):
			present += 1
	check(present > 55 and present < 105, "Cash challengers did not appear on roughly two of five visits")
	app.environment_canvas.bar_pool_view.close()
	var state: Dictionary = {}
	for i in range(15):
		app.open_environment_test_menu()
		if not check(app._select_environment_test_layout("bar::bar_dead_tuesday"), "Missing ordinary Bar layout"):
			return
		app.environment_test_seed_input.text = "CASH-RACK-%d" % i
		if not check(app.start_environment_test_session().get("ok", false), "Ordinary Bar could not open"):
			return
		await process_frame
		state = Night.table_view(app.run_state)
		if state.has("quote"):
			break
	if not check(state.has("quote"), "No cash challenger found in the seeded Bar visits"):
		return
	var run := app.run_state
	var canvas := app.environment_canvas
	canvas.set_pool_night(state)
	canvas._open_bar_pool()
	var view = canvas.bar_pool_view
	var table: Pool = view.pool
	var bankroll := run.bankroll
	var opening := int(state.quote)
	view._opened_at = -1.0
	for pair in [[view.Board.HIGHER, opening + 5], [view.Board.LOWER, opening]]:
		var at: Vector2 = pair[0].get_center()
		view._button(at, true, view.Pointer.MOUSE)
		view._button(at, false, view.Pointer.MOUSE)
		check(Night.table_view(run).quote == pair[1] and run.bankroll == bankroll, "Negotiating the stake failed or charged cash")
	var before_buy_in := run.to_dict()
	var key := str(state.key)
	check(not Night.Wager.negotiate(run, key, "accept", opening + 5), "A stale quote was accepted")
	var accept: Vector2 = view.Board.ACCEPT.get_center()
	view._button(accept, true, view.Pointer.TOUCH)
	view._button(accept, false, view.Pointer.TOUCH)
	if not check(view.bracket.phase == "cash_rack" and run.bankroll == bankroll - opening and table.match_state.enabled,
			"Accepting the offer did not fund one live rack"):
		return
	check(not Night.Wager.negotiate(run, key, "accept", opening), "A second buy-in was accepted")
	_sink_eight(table, true)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var saved := Night.table_view(restored)
	if not check(saved.get("key") == key and saved.get("phase") == "cash_rack" and saved.get("table", {}).get("moving", false),
			"Cash Continue expected %s, got %s/%s. Receipt %s/%s, room %s/%s." % [
				key, saved.get("key"), saved.get("phase"), restored.narrative_flags.get(Night.Wager.RECORD, {}).get("phase"),
				restored.narrative_flags.get(Night.Wager.RECORD, {}).get("table", {}).get("moving"),
				restored.current_environment.get("scenario_id"), restored.current_environment.get("environment_visit_id")]):
		return
	var replay := Pool.new()
	replay.restore_match(saved.table)
	_settle(replay)
	check(Night.Wager.record_table(restored, key, replay) and restored.bankroll == bankroll + opening
			and not Night.Wager.record_table(restored, key, replay), "The cash pot did not settle exactly once after Continue")
	_settle(table)
	check(view.bracket.phase == "cash_won" and run.bankroll == bankroll + opening, "The live table paid the wrong pot")
	view._use_board()
	check(not table.match_state.enabled and table.can_shoot(), "Free practice did not reopen")
	var again: Vector2 = view.Board.REMATCH.get_center()
	view._button(again, true, view.Pointer.MOUSE)
	view._button(again, false, view.Pointer.MOUSE)
	check(view.bracket.phase == "offer" and view.bracket.key != key and not Night.Wager.record_table(run, key, replay)
			and run.bankroll == bankroll + opening, "A rematch reused the last wager or charged during negotiation")
	var all_in := RunState.new()
	all_in.from_dict(before_buy_in)
	var next := Night.table_view(all_in)
	all_in.bankroll = int(next.quote)
	check(Night.Wager.negotiate(all_in, next.key, "accept", next.quote) and all_in.bankroll == 0 and not all_in.is_terminal()
			and all_in.has_pending_paid_game_resolution(), "An all-in stake ended the run before the outcome")
	var leaving := RunState.new()
	leaving.from_dict(all_in.to_dict())
	leaving.set_environment({"archetype_id": "back_alley", "id": "alley_after_pool", "display_name": "Back Alley"})
	check(not leaving.has_pending_paid_game_resolution() and leaving.bankroll == 0, "Leaving the bar kept an all-in stake recoverable")
	var losing_rack := Pool.new()
	losing_rack.rack(true)
	_sink_eight(losing_rack, false)
	_settle(losing_rack)
	check(Night.Wager.record_table(all_in, next.key, losing_rack) and all_in.bankroll == 0 and all_in.is_terminal(), "An all-in loss did not settle")
