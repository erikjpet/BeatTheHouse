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
	var van_windows := 0
	var dry_windows := 0
	var failures: Array[String] = []
	for i in 64:
		var run := RunState.new()
		run.start_new("ECONOMY-%d" % i)
		Trade.pocket(run, ticket.duplicate(true))
		for version in [2, 3]:
			run.narrative_flags.scratch_market_version = version
			for period in 8:
				var want := Trade._request(run, period)
				if want.type_id == ticket.type_id and want.edition == ticket.edition and want.digit == 7:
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
		if boundary - run.game_clock_minutes <= Machine.DELIVERY_VAN_LEAD_MINUTES: boundary += 180
		state.next_restock_absolute_minute = boundary
		state.restock_cursor_absolute_minute = boundary - 180
		var before := boundary - Machine.DELIVERY_VAN_LEAD_MINUTES - 1
		run.advance_game_clock_minutes(before - run.game_clock_minutes)
		game._update_delivery_van(run,env,state,true)
		if state.get("delivery_van_visible",false): failures.append("Van appeared early")
		run.advance_game_clock_minutes(1)
		game._update_delivery_van(run,env,state,true)
		for slot: Dictionary in state.stock: slot.remaining = slot.capacity
		game._update_delivery_van(run, env, state, true)
		if state.get("delivery_van_visible", false): failures.append("A full machine advertised a restock")
		for slot: Dictionary in state.stock: slot.remaining = 0
		game._update_delivery_van(run, env, state, true)
		var saw_van := bool(state.get("delivery_van_visible",false))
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
		run.advance_game_clock_minutes(Machine.DELIVERY_VAN_LEAD_MINUTES)
		game.advance_line(run, env, 8.0, true, 8000)
		if run.suspicion_level() - starting_heat != 8 or state.line != "front":
			failures.append("Waiting at the cabinet did not preserve priority at eight Heat")
		env.game_states[game.get_id()] = unattended
		game.advance_line(run, env, 8.0, false, 8000)
		if saw_van and int(unattended.get("scalper_cleared_count",0)) > 0:
			contested_deliveries += 1
			if int(state.get("scalper_cleared_count",0)) > 0:
				failures.append("Vince took a print ahead of the player")
		env.game_states[game.get_id()] = state
		game._update_delivery_van(run,env,state,true)
		if saw_van != (int(state.last_restock_scheduled_count)>0) or state.get("delivery_van_visible",false):
			failures.append("Van disagrees with delivery roll")
		if saw_van: van_windows += 1
		else: dry_windows += 1
	regular_offers.sort()
	guest_offers.sort()
	var sample := {"scratches":1024,"scratch_total":scratch_total,"blank_pulls":blank_pulls,"scratches_above_vince":pulls_above_bid,"posted_requests":512,"old_matches":desk_matches[0],"new_matches":desk_matches[1],
		"vince_median":regular_offers[32],"returning_median":guest_offers[32],"delivery_cues":van_windows,
		"contested_deliveries":contested_deliveries,"dry_windows":dry_windows,"neutral_lucky_7s":Market.payout_stats(definition)}
	if blank_pulls == 0 or pulls_above_bid == 0 or desk_matches[0] != 512 or desk_matches[1] < 110 or desk_matches[1] > 240 or dry_windows == 0 or van_windows == 0 or contested_deliveries == 0:
		failures.append("Coverage or collector frequency outside intended range")
	print("BALANCE ",JSON.stringify(sample))
	for message in failures.slice(0,3):push_error(message)
	if failures.is_empty():print("PASS timed deliveries, sealed demand and one returning-copy premium")
	quit(0 if failures.is_empty() else 1)
