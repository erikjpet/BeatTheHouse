extends SceneTree

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const Monitors := preload("res://scripts/ui/ticket_market_monitors.gd")
const MainScene := preload("res://scenes/main.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var definitions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/games/scratch_tickets.json"))
	var run := RunState.new()
	run.start_new("TICKET-WALL")
	var opening := Market.histories(run, definitions)
	check(opening.size() == 7, "All seven titles must have opening quotes.")
	for row in opening:
		check(row.samples.size() == 1 and row.samples[0].x == 0, "Each chart must open at run minute zero.")
	run.advance_game_clock_minutes(13)
	var proof_copy := {"copy_id": "monitor-proof", "type_id": definitions[1].id, "edition": "Blue", "serial": 17, "foil": false}
	Market.register_copy(run, proof_copy)
	var first := Market.current_quote(run, definitions[1])
	Market.record_public_win(run, definitions[1]["id"])
	var news_price := Market.current_quote(run, definitions[1])
	check(news_price > first, "A public Lucky 7s win must lift the live quote.")
	run.advance_game_clock_minutes(5)
	Market.record_public_win(run, definitions[1]["id"])
	check(Market.histories(run, definitions)[1].samples.size() == 2, "A second redemption in the same set must not duplicate the change.")
	Market.record_trade(run, proof_copy, 26, "Collector")
	run.advance_game_clock_minutes(671)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var history := Market.histories(restored, definitions)
	check(history == Market.histories(run, definitions), "Reopening and loading must preserve historical prices.")
	for i in definitions.size():
		check(history[i].samples[-1].y == Market.current_quote(run, definitions[i]), "Current quote and chart endpoint disagree.")
	check(history[1].samples[1] == Vector2(13, news_price), "The public price change must keep the actual timestamp.")
	var rect := Rect2(0, 0, 270, 140)
	var before := Monitors._panel(opening[1], 0, rect, false)
	var after := Monitors._panel(history[1], 689, rect, false)
	check(after.executions.size() == 1 and after.high > 26 and after.plot.has_point(after.executions[0]), "Executed sale clipped from live price plot")
	check(before.points.size() == 1 and before.high > before.low, "Opening quote should be a single point on a nonzero scale.")
	check(after.points[0].x == after.plot.position.x and after.points[-1].x == after.plot.end.x, "Time axis must cover the entire run.")
	for sample: Vector2 in history[1].samples:
		check(after.low < sample.y and sample.y < after.high, "The price scale clipped historical extrema.")

	var app = MainScene.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.start_foundation_run("TICKET-WALL", {}, false)
	var live_run: RunState = app.run_state
	live_run.from_dict(run.to_dict())
	live_run.crew_add_trust("crew_rook", 60, "monitor_check")
	var environment := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"),
		0, live_run.create_rng("ticket-market-room"), app.library, live_run.challenge_config).to_dict()
	live_run.set_environment(environment)
	for layer in ["casino", "back_room"]:
		check(bool(app.generator.enter_environment_layer(live_run, layer, false).get("ok", false)), "Cannot enter " + layer)
	app.back_to_environment()
	app._refresh()
	var room: PixelSceneCanvas = app.environment_canvas
	if room.ticket_monitors == null:
		push_error("The live crew room did not create its ticket monitors.")
		quit(1)
		return
	check(room._monitor_button.is_visible_in_tree() and room.ticket_monitors.rows.size() == 7, "The back room must expose the seven monitors.")
	await process_frame
	await _capture("crew-room")
	room._monitor_button.pressed.emit()
	check(room.ticket_monitors.visible, "The room button must open the detailed charts.")
	app.continuous_environment_clock_enabled = true
	app._advance_run_game_clock(0.7)
	app.continuous_environment_clock_enabled = false
	check(room.ticket_monitors.elapsed == 690, "The live axis must advance between price changes.")
	await process_frame
	room.update_ticket_monitors(live_run, definitions)
	var selector: OptionButton = room.ticket_monitors._grid.get_child(1).get_node("Print")
	check(selector.visible and selector.item_count == 2, "Every issued copy must be selectable on its title monitor.")
	selector.select(1)
	selector.item_selected.emit(1)
	await process_frame
	await _capture("ticket-monitors")
	Market.register_copy(live_run, proof_copy, true)
	room.update_ticket_monitors(live_run, definitions)
	var closed_print := Market.print_history(live_run, live_run.narrative_flags[Market.PRINTS]["monitor-proof"], room.ticket_monitors.rows[1])
	check(closed_print.samples[0].x == 13 and closed_print.samples.size() > 3, "The selected print must retain its full trading history from issue.")
	check(closed_print.samples[-1].y == 0, "A scratched print must leave the sealed market on its own chart.")
	app.generator.enter_environment_layer(live_run, "casino", false)
	app._refresh()
	check(not room._monitor_button.visible and not room.ticket_monitors.visible, "Leaving the crew room must close the charts.")
	if failures == 0:
		print("PASS seven ticket monitors, historical quotes, reload, room access and live axes")
	quit(1 if failures else 0)


func _capture(stem: String) -> void:
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if evidence.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	check(capture != null and capture.save_png(evidence.path_join(stem + ".png")) == OK, "Failed to capture " + stem)
