extends SceneTree

const Host := preload("res://scripts/ui/foundation_main.gd")
const Night := preload("res://scripts/core/bar_pool_night.gd")
const Pool := Night.Pool
const Stock := preload("res://scripts/core/scratch_cabinet_stock.gd")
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
	# Start the seeded endgame with the player at the table.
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

	var loser := Pool.new()
	check(Night.enter_round(restored, saved.key, "final_call"), "Could not start the saved final")
	loser.rack(true)
	_sink_eight(loser, false)
	_settle(loser)
	check(Night.record_table(restored, saved.key, "final", loser) and Night.view(restored).phase == "lost_final"
			and not restored.carries_item(Night.TROPHY) and not Night.enter_round(restored, saved.key, "open"),
			"An early 8-ball allowed re-entry or issued a prize")
	app.free()
	if not failed:
		print("Pool Night: invitation, entry, two real rack finishes, save, elimination and trophy restocks passed.")
	quit(1 if failed else 0)
