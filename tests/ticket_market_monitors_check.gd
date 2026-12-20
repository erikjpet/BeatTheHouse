extends SceneTree

const Market := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const Index := preload("res://scripts/core/tickets/ticket_market_index.gd")
const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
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
	_check_factors(run,restored,proof_copy)
	_check_daily_appreciation()
	_check_market_cycles()

	for tick in range(1, history[0].bars.size()):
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
	check(room._monitor_button.is_visible_in_tree() and room.ticket_monitors.rows.size() == Index.names().size(), "The back room must expose every market index.")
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
	var levels := Index.levels(live_run,690)
	for row: Dictionary in room.ticket_monitors.rows:
		check(row.samples[0].x == 330 and row.samples[-1].x == 690 and is_equal_approx(row.samples[-1].y,levels[row.id]), "Crew history and the current index disagree for "+row.id)
	for panel: Dictionary in room.ticket_monitors._wall_panels:
		check(is_equal_approx(panel.last,levels[Index.names().find_key(panel.name)]), "Room fixture and detail board disagree.")
	_check_component_charts(live_run, room.ticket_monitors)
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


func _check_component_charts(run: RunState, monitor) -> void:
	var charts := {}
	for row: Dictionary in monitor.rows: charts[row.id] = row
	var global: Dictionary = charts.market
	var resolver := CollectionItemResolver.new()
	var combined_move := 0.0
	for product: String in ["ticket", "pack", "bundle", "booster"]:
		var id := "format/" + product
		check(charts.has(id), "Missing crew chart for " + product)
		if not charts.has(id): return
		var row: Dictionary = charts[id]
		var chart = row.chart
		var minute := int(chart.last.x)
		var returns := PackedFloat64Array()
		if product == "ticket":
			for title: Dictionary in Market.Series.catalog():
				returns.append(float(Market.quote_at(run,title,minute)) / Market.quote_at(run,title,0))
		else:
			for series: String in Market.Series.SETS:
				for edition: String in Index.Stock.Trade.EDITIONS:
					var bag := Cargo.Paper.metadata(product,"",edition,series)
					bag.bagdef_id = Index.Stock.WRAPPER_BAGDEF_ID
					returns.append(float(Cargo.market_value(run,bag,resolver,minute)) / Cargo.market_value(run,bag,resolver,0))
		var total := 0.0
		for value in returns: total += value
		check(is_equal_approx(chart.last.y,100.0 * total / returns.size()), "Crew chart used the wrong product prices for " + product)
		check(is_equal_approx(row.global_move,(chart.last.y-chart.first.y)/4.0), "Wrong global contribution for " + product)
		combined_move += row.global_move
		check(monitor._wall_panels.any(func(panel): return panel.name == row.name), "Wall omitted " + product)
	check(absf(combined_move-global.global_move) < 0.0001, "Format contributions must sum to the six-hour global point move")
	print("CREW six-hour contributions (global points): tickets %+.2f, packs %+.2f, bundles %+.2f, boosters %+.2f; global %+.2f" %
		[charts["format/ticket"].global_move, charts["format/pack"].global_move, charts["format/bundle"].global_move, charts["format/booster"].global_move, global.global_move])


func _check_factors(run: RunState, restored: RunState, ticket: Dictionary) -> void:
	var resolver := CollectionItemResolver.new()
	var pack := Cargo.Paper.metadata("pack","price-proof","Blue","roadside")
	pack.bagdef_id = resolver.bag_item_definitions("","blue")[0].itemdef_id
	var foil := ticket.merged({"foil":true},true)
	var prior := Index.levels(run,0)
	for value: float in prior.values(): check(is_equal_approx(value,100.0), "Every index must open at 100.")
	var previous_price := Cargo.market_value(run,pack,resolver,0)
	var offset_seen := false
	var foil_changed := false
	var serial_changed := false
	var copy2 := ticket.merged({"copy_id":"second-public-serial","serial":18},true)
	for minute in range(5,Market.elapsed_minutes(run)+1,5):
		var marks := Index.levels(run,minute)
		var price := Cargo.market_value(run,pack,resolver,minute)
		if not offset_seen and marks["set/roadside"] < prior["set/roadside"] and marks.pack > prior.pack and price >= previous_price:
			print("MARKET offset at %dm: Roadside %.1f to %.1f, pack premium %.1f to %.1f, Blue pack $%d to $%d" % [minute,prior["set/roadside"],marks["set/roadside"],prior.pack,marks.pack,previous_price,price])
			offset_seen = true
		# Hold the title at $100 so small finish changes survive dollar rounding.
		var plain := Market.print_price(run,ticket,100,minute)
		foil_changed = foil_changed or absi(Market.print_price(run,foil,100,minute)-2*plain)>1
		serial_changed = serial_changed or not is_equal_approx(Market.Factors.level(run,Market.Factors.copy_key(ticket),minute),Market.Factors.level(run,Market.Factors.copy_key(copy2),minute))
		prior = marks
		previous_price = price
	check(offset_seen, "A rising pack premium must sometimes offset a falling set.")
	check(foil_changed and serial_changed, "Foil and serial demand must move independently.")
	check(Index.levels(run,680) == Index.levels(restored,680) and previous_price == Cargo.market_value(restored,pack,resolver,685), "Reload must preserve premiums and package values.")
	var older := run.to_dict()
	older.narrative_flags.erase(Market.Factors.START)
	var migrated := RunState.new()
	migrated.from_dict(older)
	check(Market.Factors.start(migrated)>Market.elapsed_minutes(migrated) and Market.Factors.level(migrated,"pack",685)==1.0, "Loading an old run must preserve its historical premiums.")


func _check_daily_appreciation() -> void:
	const Stock := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")
	const DAY := EnvironmentHours.MINUTES_PER_DAY
	var resolver := CollectionItemResolver.new()
	var pool := int(resolver.bag_item_definitions("","blue")[0].itemdef_id)
	var total := 0
	var higher_day_one := 0
	var higher_day_five := 0
	var profits := {"ticket":0, "pack":0, "bundle":0, "booster":0}
	for seed_index in 6:
		var run := RunState.new()
		run.start_new("BOX-DAYS-%d" % seed_index)
		var entry_asks := {}
		var copies := {}
		for series: String in Market.Series.SETS:
			var title: String = Market.Series.titles(series)[seed_index % Market.Series.titles(series).size()]
			var copy := {"id":title, "copy_id":title, "type_id":title, "edition":"Blue", "serial":17}
			copies[series] = copy
			entry_asks[series] = Cargo.Trade.offer(run,copy,Market.Series.definition(title),"Ask")
		run.advance_game_clock_minutes(7*DAY)
		for series: String in Market.Series.SETS:
			var copy: Dictionary = copies[series]
			var bid := Cargo.Trade.offer(run,copy,Market.Series.definition(copy.type_id),"Vince")
			profits.ticket += int(bid > int(entry_asks[series]))
			var box := Cargo.Paper.metadata("booster","daily quote","Blue",series)
			box.bagdef_id = pool
			var early := Stock.wrapper_ask(run,box,resolver,0)
			higher_day_one += int(Stock.wrapper_ask(run,box,resolver,DAY)>early)
			higher_day_five += int(Stock.wrapper_ask(run,box,resolver,5*DAY)>early)
			for product: String in Stock.FORMATS:
				var item := Cargo.Paper.metadata(product,"daily quote","Blue",series)
				item.bagdef_id = pool
				var paid := Stock.wrapper_ask(run,item,resolver,0)
				profits[product] += int(Cargo.bid(run,item,[],resolver) > paid)
			total += 1
		if seed_index != 0: continue
		for value: int in [1,2,9,16,17,50,100,500]:
			var ask := Stock.Terms.dealer_ask(run,value)
			var bid := Stock.Terms.dealer_bid(run,value)
			check(Stock.Terms.proposed_price(run,"Ask",ask,true) >= value and Stock.Terms.proposed_price(run,"Vince",bid,true) <= value, "Haggling both sides crossed fair value")
		check(is_equal_approx(Market.Factors.run_premium(run,DAY),1.02) and is_equal_approx(Market.Factors.run_premium(run,5*DAY),1.10),"Daily ticket appreciation must add two points per full day.")
		var neutral := Market.Factors.title_mark(run,"",100.0,5*DAY)
		check(neutral == 110 and Market.Factors.title_mark(run,"",100.0,0) == 100,"Neutral ticket quotes must grow with elapsed time.")
		var saved := run.to_dict()
		var continued := RunState.new()
		continued.from_dict(saved)
		check(Index.level(run,DAY)==Index.level(continued,DAY),"Continue changed an appreciated historical index.")
		saved.narrative_flags.erase(Market.Factors.APPRECIATION_START)
		continued.from_dict(saved)
		check(Market.Factors.run_premium(continued,7*DAY)==1.0,"An older save must retain its quoted history.")
		continued.advance_game_clock_minutes(DAY+15)
		check(is_equal_approx(Market.Factors.run_premium(continued,8*DAY+15),1.02),"An older save must begin appreciating at its next auction.")
	for product: String in profits:
		check(profits[product] > total / 2, "A week-long hold should usually cover Vince's full spread for " + product)
	check(higher_day_five >= total*0.8,"Most booster asks must cost more later in the run.")
	print("WEEK HOLDS sold above opening ask out of %d per format: %s" % [total,profits])
	print("BOOSTER ASKS above opening: %d/%d after one game day, %d/%d after five." % [higher_day_one,total,higher_day_five,total])


func _check_market_cycles() -> void:
	var run := RunState.new()
	run.start_new("PUNCHLINE-THREE-DAYS")
	run.advance_game_clock_minutes(3 * EnvironmentHours.MINUTES_PER_DAY)
	var old := RunState.new()
	old.from_dict(run.to_dict())
	old.narrative_flags.erase(Market.Exchange.SLOW_START)
	old.narrative_flags.erase(Market.Exchange.INTRADAY_START)
	var previous := Index.levels(run,0)
	var old_index := 100.0
	var movement := 0.0
	var old_movement := 0.0
	var broad_advances := 0
	var broad_declines := 0
	var different := false
	for hour in range(1,73):
		var levels := Index.levels(run,60*hour)
		var prior := Index.level(old,60*hour)
		movement += absf(levels.market / previous.market - 1.0)
		old_movement += absf(prior / old_index - 1.0)
		var rising := 0
		var falling := 0
		for series: String in Market.Series.SETS:
			var key := "set/" + series
			rising += int(levels[key] > previous[key])
			falling += int(levels[key] < previous[key])
		broad_advances += int(rising == Market.Series.SETS.size())
		broad_declines += int(falling == Market.Series.SETS.size())
		different = different or (rising > 0 and falling > 0)
		previous = levels
		old_index = prior
	check(movement > 0.0 and movement < old_movement * 0.4, "Ordinary hourly index moves must be materially calmer")
	check(broad_advances > 0 and broad_declines > 0 and different, "Sets should share rallies and declines with some divergence")
	print("MEAN absolute hourly market move %.2f%% (previously %.2f%%)" % [100*movement/72,100*old_movement/72])
	_check_intraday_swings(run)
	var continued := RunState.new()
	continued.from_dict(old.to_dict())
	check(Index.levels(continued,4320) == Index.levels(old,4320), "Loading an existing run changed its market history")
	continued.advance_game_clock_minutes(60)
	var reloaded := RunState.new()
	reloaded.from_dict(continued.to_dict())
	check(Index.levels(reloaded,4380) == Index.levels(continued,4380), "The new market handover must replay exactly")
	var previous_model := RunState.new()
	previous_model.from_dict(run.to_dict())
	previous_model.narrative_flags.erase(Market.Exchange.INTRADAY_START)
	continued.from_dict(previous_model.to_dict())
	check(Index.levels(continued,4320) == Index.levels(previous_model,4320), "Intraday pricing rewrote the last saved quote")
	continued.advance_game_clock_minutes(60)
	reloaded.from_dict(continued.to_dict())
	check(Index.levels(reloaded,4380) == Index.levels(continued,4380), "Reload changed the first intraday quotes")


func _check_intraday_swings(run: RunState) -> void:
	# Count a turn only after the actual index retraces at least 1.5%.
	var extreme := Vector2(0, Index.level(run,0))
	var turns := PackedVector2Array([extreme])
	var direction := 0
	var low := extreme.y
	var high := extreme.y
	for minute in range(5, Market.elapsed_minutes(run)+1, 5):
		var price := Index.level(run,minute)
		low = minf(low,price)
		high = maxf(high,price)
		if direction == 0:
			if absf(price / extreme.y - 1.0) < 0.015: continue
			direction = 1 if price > extreme.y else -1
		elif (price / extreme.y - 1.0) * direction <= -0.015:
			turns.append(extreme)
			direction = -direction
		elif (price - extreme.y) * direction <= 0: continue
		extreme = Vector2(minute,price)
	var durations := PackedInt32Array()
	var full_range_swings := 0
	for i in range(1,turns.size()):
		durations.append(int(turns[i].x - turns[i-1].x))
		full_range_swings += int(absf(turns[i].y-turns[i-1].y) >= 0.8*(high-low))
	check(durations.size() >= 20, "The index spent too long waiting for a meaningful reversal")
	if durations.is_empty(): return
	durations.sort()
	var median := durations[durations.size()/2]
	check(median >= 25 and median <= 115 and full_range_swings*3 < durations.size(), "Index swings should develop within a session and usually turn inside the range")
	print("INTRADAY %d swings, median %dm, %d crossed 80%% of the three-day range." % [durations.size(),median,full_range_swings])


func _capture(stem: String) -> void:
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if evidence.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	check(capture != null and capture.save_png(evidence.path_join(stem + ".png")) == OK, "Failed to capture " + stem)
