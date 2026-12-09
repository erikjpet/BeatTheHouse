extends SceneTree

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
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
	check(run.narrative_flags[Market.NEWS_KEY][definitions[1].id] == [13], "The same news was priced twice in a set.")
	Market.record_trade(run, proof_copy, 26, "Collector")
	run.advance_game_clock_minutes(671)
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var history := Market.histories(restored, definitions)
	check(history == Market.histories(run, definitions), "Reopening and loading must preserve historical prices.")
	for i in definitions.size():
		check(history[i].samples[-1].y == Market.current_quote(run, definitions[i]), "Current quote and chart endpoint disagree.")
	check((history[1].samples as PackedVector2Array).has(Vector2(13, news_price)), "The public price change must keep the actual timestamp.")
	check(history[1].trades.has(Vector2(18,26)), "The executed sale must retain its actual price and minute.")
	check(opening[1].bars.size() == 1, "Missing opening candle")
	check(history[1].bars.size() == 46 and history[1].bars[0].minute == 0 and history[1].bars[-1].minute == 675, "Missing quarter-hour candles across travel")
	_check_factors(run,restored,proof_copy,definitions[1])
	_check_daily_appreciation()

	var rallies := 0
	var selloffs := 0
	var wicks := 0
	var all_up := 0
	var all_down := 0
	for tick in range(1, history[0].bars.size()):
		var up := 0
		var down := 0
		for row in history:
			var bar: Dictionary = row.bars[tick]
			var minimum := int(bar.open)
			var maximum := minimum
			var last := minimum
			for mark: Vector2 in row.samples:
				if mark.x >= bar.minute and mark.x < bar.minute + Market.BAR_MINUTES:
					minimum = mini(minimum, int(mark.y))
					maximum = maxi(maximum, int(mark.y))
					last = int(mark.y)
			check(bar.open == row.bars[tick-1].close and bar.close == last and bar.low == minimum and bar.high == maximum, "Candle disagrees with live mark history")
			up += int(bar.close > bar.open)
			down += int(bar.close < bar.open)
			wicks += int(bar.high > maxi(bar.open,bar.close) or bar.low < mini(bar.open,bar.close))
		all_up += int(up == history.size())
		all_down += int(down == history.size())
		rallies += int(up >= 5)
		selloffs += int(down >= 5)
	check(rallies > 0 and selloffs > 0 and wicks > 0, "No broad market rotations or observable intrabar reversals")
	# Ordinary gameplay can change its RNG without changing a single earlier candle.
	restored.rng_state = 301
	restored.ticket_exchange_cache.clear()
	check(Market.histories(restored, definitions) == history, "Gameplay RNG rewrote the market")
	# Same-side executions contribute to the next board auction, including other titles.
	var crowded := RunState.new()
	crowded.start_new("ORDER-FLOW")
	var quiet := RunState.new()
	quiet.start_new("ORDER-FLOW")
	for i in 10: Market.record_trade(crowded,proof_copy,20,"Ask")
	crowded.advance_game_clock_minutes(15)
	quiet.advance_game_clock_minutes(15)
	check(Market.Exchange.board(crowded,1).risk > Market.Exchange.board(quiet,1).risk, "Board ignored aggregate buying")
	var legacy := RunState.new()
	legacy.start_new("LEGACY-EXCHANGE")
	legacy.narrative_flags.scratch_market_version = 3
	legacy.advance_game_clock_minutes(38)
	var older := Market.histories(legacy,definitions)
	var migrated := RunState.new()
	migrated.from_dict(legacy.to_dict())
	check(Market.histories(migrated,definitions) == older, "Migration changed completed history or the outstanding quote")
	migrated.advance_game_clock_minutes(22)
	check(Market.Exchange.start(migrated)==45 and Market.histories(migrated,definitions)[1].bars.size()==5,"Old run did not join the next quarter-hour auction")
	print("MARKET %d broad advances (%d unanimous), %d broad declines (%d unanimous), %d intrabar reversals" % [rallies,all_up,selloffs,all_down,wicks])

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
	check(room._monitor_button.is_visible_in_tree() and room.ticket_monitors.rows.size() == Market.index_names().size(), "The back room must expose every market index.")
	await process_frame
	await _capture("crew-room")
	room._monitor_button.pressed.emit()
	check(room.ticket_monitors.visible, "The room button must open the detailed charts.")
	app.continuous_environment_clock_enabled = true
	app._advance_run_game_clock(0.7)
	app.continuous_environment_clock_enabled = false
	check(room.ticket_monitors.elapsed == 690, "The live axis must advance between price changes.")
	await process_frame
	room.update_ticket_monitors(live_run)
	var levels := Market.index_levels(live_run,690)
	for row: Dictionary in room.ticket_monitors.rows:
		check(row.samples[0].x == 330 and row.samples[-1].x == 690 and is_equal_approx(row.samples[-1].y,levels[row.id]), "Crew history and the current index disagree for "+row.id)
	for panel: Dictionary in room.ticket_monitors._wall_panels:
		check(is_equal_approx(panel.last,levels[Market.index_names().find_key(panel.name)]), "Room fixture and detail board disagree.")
	await process_frame
	var instrument: Control = room.ticket_monitors._grid.get_child(1)
	var motion := InputEventMouseMotion.new()
	motion.position = (instrument.get_meta("price_plot") as Rect2).get_center()
	instrument.gui_input.emit(motion)
	check(room.ticket_monitors._inspected.has(1), "Historical index inspection failed")
	await _capture("ticket-monitors")
	Market.register_copy(live_run, proof_copy, true)
	room.update_ticket_monitors(live_run)
	var closed_print := Market.print_history(live_run, live_run.narrative_flags[Market.PRINTS]["monitor-proof"], Market.histories(live_run,[definitions[1]])[0])
	check(closed_print.samples[0].x == 13 and closed_print.samples.size() > 3, "The selected print must retain its full trading history from issue.")
	var reference: PackedVector2Array = closed_print.reference
	check(reference[0].x == 0 and reference[-1].x == 13, "The crew chart must show the title until this print is issued.")
	check(int(reference[0].y) == Market.quote_at(live_run, definitions[1], 0), "Pre-issue history must use the actual public opening quote.")
	check(closed_print.samples[-1].y == 0, "A scratched print must leave the sealed market on its own chart.")
	app.generator.enter_environment_layer(live_run, "casino", false)
	app._refresh()
	check(not room._monitor_button.visible and not room.ticket_monitors.visible, "Leaving the crew room must close the charts.")
	if failures == 0:
		print("PASS independent market factors, historical quotes, reload, crew indexes and room wall")
	quit(1 if failures else 0)


func _check_factors(run: RunState, restored: RunState, ticket: Dictionary, definition: Dictionary) -> void:
	var resolver := CollectionItemResolver.new()
	var pack := Cargo.Paper.metadata("pack","price-proof","Blue","roadside")
	pack.bagdef_id = resolver.bag_item_definitions("","blue")[0].itemdef_id
	var foil := ticket.merged({"foil":true},true)
	var prior := Market.index_levels(run,0)
	for value: float in prior.values(): check(is_equal_approx(value,100.0), "Every index must open at 100.")
	var previous_price := Cargo.market_value(run,pack,resolver,0)
	var offset_seen := false
	var foil_changed := false
	var serial_changed := false
	var copy2 := ticket.merged({"copy_id":"second-public-serial","serial":18},true)
	for minute in range(5,Market.elapsed_minutes(run)+1,5):
		var marks := Market.index_levels(run,minute)
		var price := Cargo.market_value(run,pack,resolver,minute)
		if not offset_seen and marks["set/roadside"] < prior["set/roadside"] and marks.pack > prior.pack and price >= previous_price:
			print("MARKET offset at %dm: Roadside %.1f to %.1f, pack premium %.1f to %.1f, Blue pack $%d to $%d" % [minute,prior["set/roadside"],marks["set/roadside"],prior.pack,marks.pack,previous_price,price])
			offset_seen = true
		var quote := Market.quote_at(run,definition,minute)
		var plain := Market.print_price(run,ticket,quote,minute)
		foil_changed = foil_changed or absi(Market.print_price(run,foil,quote,minute)-2*plain)>1
		serial_changed = serial_changed or not is_equal_approx(Market.Factors.level(run,Market.Factors.copy_key(ticket),minute),Market.Factors.level(run,Market.Factors.copy_key(copy2),minute))
		prior = marks
		previous_price = price
	check(offset_seen, "A rising pack premium must sometimes offset a falling set.")
	check(foil_changed and serial_changed, "Foil and serial demand must move independently.")
	check(Market.index_levels(run,680) == Market.index_levels(restored,680) and previous_price == Cargo.market_value(restored,pack,resolver,685), "Reload must preserve premiums and package values.")
	var older := run.to_dict()
	older.narrative_flags.erase(Market.Factors.START)
	var migrated := RunState.new()
	migrated.from_dict(older)
	check(Market.Factors.start(migrated)>Market.elapsed_minutes(migrated) and Market.Factors.level(migrated,"pack",685)==1.0, "Loading an old run must preserve its historical premiums.")


func _check_daily_appreciation() -> void:
	const Stock := preload("res://scripts/core/scratch_vendor_stock.gd")
	const DAY := EnvironmentHours.MINUTES_PER_DAY
	var resolver := CollectionItemResolver.new()
	var pool := int(resolver.bag_item_definitions("","blue")[0].itemdef_id)
	var total := 0
	var higher_day_one := 0
	var higher_day_five := 0
	for seed_index in 6:
		var run := RunState.new()
		run.start_new("BOX-DAYS-%d" % seed_index)
		run.advance_game_clock_minutes(5*DAY)
		for series: String in Market.Series.SETS:
			var box := Cargo.Paper.metadata("booster","daily quote","Blue",series)
			box.bagdef_id = pool
			var early := Stock.wrapper_ask(run,box,resolver,0)
			higher_day_one += int(Stock.wrapper_ask(run,box,resolver,DAY)>early)
			higher_day_five += int(Stock.wrapper_ask(run,box,resolver,5*DAY)>early)
			total += 1
		if seed_index != 0: continue
		check(is_equal_approx(Market.Factors.run_premium(run,DAY),1.02) and is_equal_approx(Market.Factors.run_premium(run,5*DAY),1.10),"Daily ticket appreciation must add two points per full day.")
		var neutral := Market.Factors.title_mark(run,"",100.0,5*DAY)
		check(neutral == 110 and Market.Factors.title_mark(run,"",100.0,0) == 100,"Neutral ticket quotes must grow with elapsed time.")
		var saved := run.to_dict()
		var continued := RunState.new()
		continued.from_dict(saved)
		check(Market.index_level(run,DAY)==Market.index_level(continued,DAY),"Continue changed an appreciated historical index.")
		saved.narrative_flags.erase(Market.Factors.APPRECIATION_START)
		continued.from_dict(saved)
		check(Market.Factors.run_premium(continued,5*DAY)==1.0,"An older save must retain its quoted history.")
		continued.advance_game_clock_minutes(DAY+15)
		check(is_equal_approx(Market.Factors.run_premium(continued,6*DAY+15),1.02),"An older save must begin appreciating at its next auction.")
	check(Cargo._box_mark(100.0,65.0)*1.02 > 100.0 and Cargo._box_mark(100.0,12.0)*1.10 < 100.0,"A routine downswing must leave room for appreciation and a severe selloff must reach the box quote.")
	check(higher_day_five >= total*0.8,"Most booster asks must cost more later in the run.")
	print("BOOSTER ASKS above opening: %d/%d after one game day, %d/%d after five." % [higher_day_one,total,higher_day_five,total])


func _capture(stem: String) -> void:
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if evidence.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	check(capture != null and capture.save_png(evidence.path_join(stem + ".png")) == OK, "Failed to capture " + stem)
