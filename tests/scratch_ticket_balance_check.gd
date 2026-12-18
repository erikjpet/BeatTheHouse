extends SceneTree

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Market := Trade.Market
const Machine := preload("res://scripts/games/scratch_tickets.gd")


func _initialize() -> void:
	call_deferred("_measure")


func _measure() -> void:
	var library := ContentLibrary.new()
	library.load(false)
	var definitions := library.scratch_ticket_types
	var definition: Dictionary = definitions.filter(func(row: Dictionary): return row.id == "lucky_7s")[0]
	var ticket := {"id":"sample","copy_id":"sample/17","type_id":"lucky_7s","edition":"Blue","serial":17,"display_name":"Lucky 7s"}
	var desk_matches := [0, 0]
	var guest_offers := []
	var regular_offers := []
	var scratch_total := 0
	var blank_pulls := 0
	var pulls_above_bid := 0
	var game := Machine.new()
	game.setup({"id": "scratch_tickets"}, library)
	var contested_deliveries := 0
	var primed_windows := 0
	var dry_windows := 0
	var failures: Array[String] = []
	var expected_edition := Trade.Edition.of(ticket)
	if expected_edition != "Normal":
		failures.append("Legacy Blue tickets must map to the Normal print edition")
	check_collation(failures)
	for i in 64:
		var run := RunState.new()
		run.start_new("ECONOMY-%d" % i)
		Trade.pocket(run, ticket.duplicate(true))
		for version in [2, 3]:
			run.narrative_flags.scratch_market_version = version
			for period in 8:
				var want := Trade._request(run, period)
				if want.type_id == ticket.type_id and want.edition == expected_edition and want.digit == 7:
					desk_matches[version - 2] += 1
		run.narrative_flags["scratch_market_favorite"] = "two_fer"
		run.narrative_flags["scratch_loans"] = [ticket.copy_id]
		var guest := Trade.offer(run, ticket, definition, "Gambler")
		var regular := Trade.offer(run, ticket, definition, "Vince")
		guest_offers.append(guest)
		regular_offers.append(regular)
		for draw in 16:
			var key := "balance-draw/%d" % draw
			var face := game._roll_ticket(definition, run.create_rng(key), 0, key, false)
			scratch_total += int(face.payout)
			if face.payout == 0: blank_pulls += 1
			if face.payout > regular: pulls_above_bid += 1
		if guest <= regular: failures.append("Missing returning-copy premium")
		run.current_environment = {"id":"qa_machine", "world_node_id":"gas_station_casino", "archetype_id":"small_underground_casino", "current_layer_id":"club","game_states":{}}
		var result := Trade.transact(run,ticket.copy_id,"Gambler",guest,Trade.set_for(run).period,definitions)
		if not result.contains("traded") or not run.narrative_flags.get("scratch_return_bid_used",false): failures.append("Guest bid was not consumed")
		var next_copy := ticket.duplicate()
		next_copy.copy_id="other"
		run.narrative_flags.scratch_loans.append("other")
		run.advance_game_clock_minutes(30)
		if Trade.offer(run, next_copy, definition, "Gambler") > 0: failures.append("Guest premium renewed next set")
		var env := run.current_environment
		var state := game.generate_environment_state(run,env,run.create_rng("stock"))
		var boundary := int(state.next_restock_absolute_minute)
		if boundary - run.game_clock_minutes <= Machine.FEEDER_LEAD_MINUTES: boundary += 180
		state.next_restock_absolute_minute = boundary
		state.restock_cursor_absolute_minute = boundary - 180
		var before := boundary - Machine.FEEDER_LEAD_MINUTES - 1
		run.advance_game_clock_minutes(before - run.game_clock_minutes)
		game._update_feeder_ready(run,env,state,true)
		if state.get("feeder_ready",false): failures.append("Feeder primed early")
		run.advance_game_clock_minutes(1)
		game._update_feeder_ready(run,env,state,true)
		for slot: Dictionary in state.stock: slot.remaining = slot.capacity
		game._update_feeder_ready(run, env, state, true)
		if state.get("feeder_ready", false): failures.append("A full machine advertised a restock")
		for slot: Dictionary in state.stock: slot.remaining = 0
		game._update_feeder_ready(run, env, state, true)
		var feeder_ready := bool(state.get("feeder_ready",false))
		# Compare both choices at the same empty cabinet on the same delivery roll.
		state.scalper_present = false
		state.scalper_visit_token = game._scratch_visit_token(run, env)
		env.game_states[game.get_id()] = state
		game._refresh_scalper_for_visit(run, env, state)
		game.advance_line(run, env, 2.1, true, 2100)
		var unattended: Dictionary = state.duplicate(true)
		game.surface_action_command("scratch_wait", 0, false, {}, run, env)
		state = env.game_states[game.get_id()]
		var starting_heat := run.suspicion_level()
		run.advance_game_clock_minutes(Machine.FEEDER_LEAD_MINUTES)
		game.advance_line(run, env, 8.0, true, 8000)
		if run.suspicion_level() - starting_heat != 8 or state.line != "front":
			failures.append("Waiting at the cabinet did not preserve priority at eight Heat")
		env.game_states[game.get_id()] = unattended
		game.advance_line(run, env, 8.0, false, 8000)
		if feeder_ready and int(unattended.get("scalper_cleared_count",0)) > 0:
			contested_deliveries += 1
			if int(state.get("scalper_cleared_count",0)) > 0:
				failures.append("Vince took a print ahead of the player")
		env.game_states[game.get_id()] = state
		game._update_feeder_ready(run,env,state,true)
		if feeder_ready != (int(state.last_restock_scheduled_count)>0) or state.get("feeder_ready",false):
			failures.append("Feeder readiness disagrees with stock roll")
		if feeder_ready: primed_windows += 1
		else: dry_windows += 1
	regular_offers.sort()
	guest_offers.sort()
	var sample := {"scratches":1024,"scratch_total":scratch_total,"blank_pulls":blank_pulls,"scratches_above_vince":pulls_above_bid,"posted_requests":512,"old_matches":desk_matches[0],"new_matches":desk_matches[1],
		"vince_median":regular_offers[32],"returning_median":guest_offers[32],"delivery_cues":primed_windows,
		"contested_deliveries":contested_deliveries,"dry_windows":dry_windows,"neutral_lucky_7s":Market.payout_stats(definition)}
	if blank_pulls == 0 or pulls_above_bid == 0:
		failures.append("Scratch sample must include blanks and payouts above Vince's bid")
	if desk_matches[0] != 512:
		failures.append("Market v2 matched %d of 512 requests, expected 512" % desk_matches[0])
	if desk_matches[1] < 110 or desk_matches[1] > 240:
		failures.append("Market v3 matched %d of 512 requests, expected 110 to 240" % desk_matches[1])
	if dry_windows == 0 or primed_windows == 0 or contested_deliveries == 0:
		failures.append("Delivery sample must include dry, primed and contested windows")
	print("BALANCE ",JSON.stringify(sample))
	for message in failures.slice(0,3):push_error(message)
	if failures.is_empty():print("PASS timed deliveries, sealed demand and one returning-copy premium")
	quit(0 if failures.is_empty() else 1)


func check_collation(failures: Array[String]) -> void:
	const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
	var resolver := CollectionItemResolver.new()
	var issued := Paper.metadata("pack","review-collation/0","Blue","roadside",2)
	issued.rng_seed = "review-collation/0"
	var pair := Paper.mint_pack(issued)
	if pair.size()!=2 or pair[0].type_id!="mile_marker" or pair[1].type_id!="lucky_7s" or pair[0].serial!=172 or pair[1].serial!=173 or pair[0].foil or pair[1].foil:
		failures.append("An issued version-two pack changed its titles, serials or finishes")
	for version in [1,Paper.COLLATION]:
		var box := Paper.metadata("booster","carry-review","Blue","roadside")
		box.merge({"bagdef_id":9000,"rng_seed":"carry-review"})
		if version==1: box.erase("collation")
		var stored := RunState._normalize_pending_bag_marker(box)
		var reward := CollectionDropService.new()._enriched_marker(stored)
		if reward.get("collation")!=version: failures.append("A pending run reward changed its ticket roll version")
		var children: Array = Paper.roll_contents(reward,resolver,RngStream.new(),true).packs
		if children.size()!=4: failures.append("Saved booster lost its four packs")
		for child: Dictionary in children:
			if child.collation!=version: failures.append("A saved booster changed its children's ticket roll version")
	var hits := {}
	var double_foils := 0
	for i in 4096:
		var seed_key := "review-collation/%d" % i
		var bag := Paper.metadata("pack",seed_key,"Blue","roadside")
		bag.rng_seed = seed_key
		var tickets := Paper.mint_pack(bag)
		var count := 0
		for ticket: Dictionary in tickets:
			if ticket.foil:
				hits[ticket.type_id] = int(hits.get(ticket.type_id,0))+1
				count += 1
		if tickets.size()!=2 or tickets[0].type_id==tickets[1].type_id or Paper.pack_foils(bag).count(true)!=count:
			failures.append("A new pack lost distinct titles or its preview disagreed with its pulls")
			return
		if count==2: double_foils+=1
	print("COLLATION ",JSON.stringify(hits)," doubles ",double_foils)
	for title: String in Paper.Series.titles("roadside"):
		if int(hits.get(title,0)) < 20 or int(hits.get(title,0)) > 90:
			failures.append("Natural foils are unevenly distributed across the four titles")
	if double_foils==0: failures.append("Both ticket slots could not roll a natural foil")
