extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Market := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const Index := preload("res://scripts/core/tickets/ticket_market_index.gd")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(passed: bool, message: String) -> void:
	if not passed: failures.append(message)


func _run() -> void:
	_check_chart_candles()
	# Drive the table's input handler directly, independent of the desktop pointer.
	root.gui_disable_input = true
	var app = Main.instantiate()
	root.add_child(app)
	app.continuous_environment_clock_enabled = false
	app.user_settings.coach_tips_enabled = false
	app.user_settings.reduce_motion = true
	app.start_foundation_run("VINCE-PRICE-SCREEN", {}, false)
	var run: RunState = app.run_state
	run.advance_game_clock_minutes(437)
	var club := EnvironmentInstance.from_archetype(app.library.environment_archetype("small_underground_casino"),
		0, run.create_rng("club"), app.library, run.challenge_config)
	run.set_environment(club.to_dict())
	app.back_to_environment()
	app._refresh()
	var desk = app.ticket_desk
	# Vince sits at the far left of the wide room. The TV clicks need him in view.
	app.environment_canvas._set_bar_pan(0.0)
	for i in 150: await process_frame
	desk.open_table()
	var fixture = desk.table_view
	var screen = app.room_focus_stage.price_screen
	if fixture == null or screen == null or not desk.table_open():
		push_error("The Punchline did not open Vince’s table.")
		quit(1)
		return
	var print_item: Dictionary = fixture.glass.back()
	var now := Market.elapsed_minutes(run)
	if not check_index(screen, run, now):
		for message in failures: push_error(message)
		quit(1)
		return
	await _capture("vince-market-index")
	Market.record_public_win(run, print_item.type_id)
	desk.tick_market(run)
	check_index(screen, run, now)
	run.advance_game_clock_minutes(1)
	desk.tick_market(run)
	now = Market.elapsed_minutes(run)
	check_index(screen, run, now)
	check(screen.samples.has(Vector2(now-1, Index.level(run,now-1))), "An order between five-minute quotes must remain in the index candle.")
	desk._table_touch("select", print_item.id)
	var definition: Dictionary = Market.Series.definition(print_item.type_id)
	var issued := int(run.narrative_flags[Market.PRINTS][print_item.id].first)
	check(screen.item_id == print_item.id and screen.samples[0].x == issued, "The copy's own trace must start at issuance, even on a late first visit.")
	check(not screen.reference.is_empty() and screen.reference[0] == Vector2(0, Market.quote_at(run, definition, 0)) and screen.reference[-1].x == issued, "A late first visit must immediately show the public title from run start.")
	run.advance_game_clock_minutes(37)
	desk.tick_market(run)
	now = Market.elapsed_minutes(run)
	check(screen.samples[-1].x == now and int(screen.samples[-1].y) == int(desk.inspection.item.value), "The live endpoint must stay at the current print quote.")
	await _capture("vince-ticket-inspection")
	var old_reference = screen.reference.duplicate()
	await process_frame
	_click_tv(screen)
	desk.tick_market(run)
	check_index(screen, run, now)
	check(desk.table_open() and desk.inspection.visible and desk.inspection.item.id == print_item.id, "Clicking the TV must keep the inspected ticket open.")
	desk.close_table()
	desk.open_table()
	fixture = desk.table_view
	desk._table_touch("select", print_item.id)
	check(screen.reference == old_reference and screen.samples[-1].x == now, "Reopening must preserve the same full timeline.")
	desk.step_back()
	check(not desk.inspection.visible and screen.item_id == print_item.id, "Putting a ticket back must keep its graph on the table.")
	await process_frame
	var box: Dictionary = fixture.glass.front()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var other: Dictionary = fixture.sleeves.front()
		var motion := InputEventMouseMotion.new()
		motion.global_position = fixture.global_item_rect(other.id).get_center()
		motion.position = fixture.get_global_transform().affine_inverse() * motion.global_position
		fixture._gui_input(motion)
		check(fixture.hover >= 0 and fixture.hits[fixture.hover].id == other.id, "The pointer must highlight a different ticket.")
		await _capture("vince-table-crt")
		check(screen.item_id == print_item.id, "Hovering another ticket must keep the inspected ticket’s graph.")
		var navigate := InputEventAction.new()
		navigate.action = "ui_focus_next"
		navigate.pressed = true
		fixture._gui_input(navigate)
		check(fixture.keyboard_browsing and screen.item_id == print_item.id, "Keyboard browsing must keep the inspected ticket’s graph.")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = motion.position
		click.global_position = motion.global_position
		click.pressed = true
		fixture._gui_input(click)
		check(not desk.inspection.visible and screen.item_id == print_item.id, "Pressing a ticket must wait for a completed selection.")
		click.pressed = false
		fixture._gui_input(click)
		check(desk.inspection.visible and desk.inspection.item.id == other.id and screen.item_id == other.id, "Opening the other ticket must switch its graph.")
		desk.step_back()
		desk._table_touch("page", "1")
		check(screen.item_id == other.id, "Turning the binder page must keep the last inspected ticket.")
	_click_tv(screen)
	check_index(screen, run, now)
	check(desk.table_open() and not desk.inspection.visible, "Clicking the TV while browsing must keep Vince’s table open.")
	desk._table_touch("select", box.id)
	check(screen.item_id == desk.inspection.item.id and int(screen.samples[-1].y) == int(box.value), "Inspection must show that product’s market value.")
	if desk.inspection.lift and desk.inspection.lift.is_running(): await desk.inspection.lift.finished
	await _capture("vince-crt-inspection")
	run.advance_game_clock_minutes(1)
	desk.tick_market(run)
	check(screen.samples[0].x == 0 and screen.samples[-1].x == now + 1, "Wrappers must keep run opening at the left edge between quote ticks.")
	check(int(screen.samples[0].y) == screen.Cargo.market_value(run, box, desk.resolver, 0), "The wrapper opening quote must use its underlying titles at minute zero.")
	for product in ["pack", "booster"]:
		desk.step_back()
		var stock: Array = fixture.glass.filter(func(row): return row.get("product", "") == product)
		if stock.is_empty():
			check(false, "The case is missing its " + product)
			break
		var item: Dictionary = stock.front()
		if DisplayServer.get_name() == "headless":
			desk._table_touch("select", item.id)
		else:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.global_position = fixture.global_item_rect(item.id).get_center()
			press.position = fixture.get_global_transform().affine_inverse() * press.global_position
			press.pressed = true
			fixture._gui_input(press)
			press.pressed = false
			fixture._gui_input(press)
		check(desk.inspection.visible and screen.item_id == item.id, "Each package must open from its own place in the case.")
		if product == "pack": await _capture("vince-pack-inspection")
		else: await _capture("vince-booster-inspection")
	desk.close_table()
	run.advance_game_clock_minutes(8)
	desk.tick_market(run)
	check_index(screen, run, Market.elapsed_minutes(run))
	desk.open_table()
	check_index(screen, run, Market.elapsed_minutes(run))
	for message in failures: push_error(message)
	if failures.is_empty(): print("PASS Vince’s six-hour market index and pinned item history")
	quit(0 if failures.is_empty() else 1)


func _check_chart_candles() -> void:
	var quotes := PackedVector2Array([Vector2(0,100.25), Vector2(5,103.5), Vector2(10,98.75), Vector2(20,102), Vector2(35,101)])
	var chart := preload("res://scripts/ui/tickets/ticket_candle_chart.gd").new(quotes, 360, 24)
	var first: Dictionary = chart.bars[0]
	check(chart.interval == 15 and first.open == 100.25 and first.high == 103.5 and first.low == 98.75 and first.close == 98.75, "Candles must retain fractional index quotes and intrabar extremes.")
	check(chart.bars[1].open == first.close and chart.bars[-1].close == quotes[-1].y, "Each candle must open at the prior close and preserve the live quote.")
	var expected := 100.25
	for bar in chart.bars: expected = lerpf(expected, bar.close, 0.4)
	check(is_equal_approx(chart.trend[-1].y,expected), "The trend must end at the four-candle exponential moving average.")
	for point in chart.trend:
		check(point.y >= chart.low and point.y <= chart.high, "The trend introduced a price outside the quoted range.")
	var long_chart := preload("res://scripts/ui/tickets/ticket_candle_chart.gd").new(quotes, 4320, 24)
	check(long_chart.interval == 180 and long_chart.bars[0].high == first.high and long_chart.bars[0].low == first.low, "Grouping a three-day window must retain the underlying quotes.")


func _click_tv(screen: Control) -> void:
	var point := screen.get_global_transform_with_canvas() * (screen.size * 0.5)
	root.gui_disable_input = false
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		button.position = point
		button.global_position = point
		button.pressed = down
		root.push_input(button, true)
	root.gui_disable_input = true


func check_index(screen, run: RunState, now: int) -> bool:
	var trace: PackedVector2Array = screen.samples
	check(screen.item_id.is_empty() and not trace.is_empty(), "Opening Vince’s table must show the market before any item is inspected.")
	if trace.is_empty(): return false
	check(trace[0].x == maxi(0, now - 360) and trace[-1].x == now, "The index must span the most recent six game hours.")
	var titles := Market.Series.catalog()
	var resolver := CollectionItemResolver.new()
	for mark: Vector2 in [trace[0], trace[trace.size() / 2], trace[-1]]:
		var tickets := 0.0
		for title: Dictionary in titles:
			tickets += float(Market.quote_at(run, title, int(mark.x))) / Market.quote_at(run, title, 0)
		var expected := 25.0 * tickets / titles.size()
		for product in ["pack", "bundle", "booster"]:
			var total := 0.0
			var count := 0
			for series: String in Market.Series.SETS:
				for ink: String in Index.Stock.Trade.EDITIONS:
					var wrapper := Index.Stock.Paper.metadata(product, "", ink, series)
					wrapper.bagdef_id = Index.Stock.WRAPPER_BAGDEF_ID
					var opening := Index.Stock.Cargo.market_value(run, wrapper, resolver, 0)
					total += float(Index.Stock.Cargo.market_value(run, wrapper, resolver, int(mark.x))) / opening
					count += 1
			expected += 25.0 * total / count
		check(is_equal_approx(mark.y, expected), "Vince’s TV must give tickets, packs, bundles and boosters one quarter of the index each.")
	return failures.is_empty()


func _capture(stem: String) -> void:
	var dir := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(stem + ".png"))
