extends RefCounted

const CrewStateModelScript := preload("res://scripts/core/crew/crew_state_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const NumbersModelScript := preload("res://scripts/core/town/numbers_model.gd")


static func desk_status(run: RunState) -> Dictionary:
	if run.numbers_state == null:
		return {}
	var fix_stage := str(run.numbers_state.fix_state.get("status", "locked"))
	var current_day := run.numbers_state.day_at(run.numbers_state.action_index)
	var retry_ready := current_day >= int(run.numbers_state.fix_state.get("retry_day", 0))
	var public_stage := fix_stage if ["bribe_running", "camouflage", "payday"].has(fix_stage) else "ready" if _fix_eligible(run) and retry_ready else "locked"
	var venues: Array = []
	for venue_value in JsonCoerceScript._copy_array(run.numbers_status().get("venue_status", [])):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue: Dictionary = venue_value
		venues.append({
			"id": str(venue.get("id", "")),
			"label": str(venue.get("label", "Book")),
			"open": bool(venue.get("open", false)),
		})
	var lucky_rank := run.crew_rank("crew_lucky")
	var mags_rank := run.crew_rank("crew_mags")
	return {
		"runner_available": CrewStateModelScript.RANK_IDS.find(lucky_rank) >= CrewStateModelScript.RANK_IDS.find("associate")
			and run.numbers_state.action_index < run.numbers_state.post_action(current_day)
			and str(run.numbers_state.collection_state.get("status", "")) != "active"
			and not run.delivery_has_active_run(),
		"runner_active": str(run.numbers_state.collection_state.get("status", "")) == "active",
		"lucky_rank": lucky_rank,
		"mags_rank": mags_rank,
		"fix_eligible": _fix_eligible(run),
		"fix_available": public_stage == "ready" and not run.delivery_has_active_run(),
		"fix_stage": public_stage,
		"allocation_available": public_stage == "camouflage",
		"venues": venues,
	}


static func silas_status(run: RunState) -> Dictionary:
	if run.numbers_state == null:
		return {"handle_available": false}
	var public_status := run.numbers_status()
	var late_book_open := false
	for venue_value in JsonCoerceScript._copy_array(public_status.get("venue_status", [])):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue: Dictionary = venue_value
		if bool(venue.get("open", false)) and int(venue.get("close_action", 0)) > int(public_status.get("post_action", 0)):
			late_book_open = true
			break
	return {
		"tip_available": not bool(run.numbers_state.knowledge.get("silas_tip", false)),
		"handle_available": bool(run.numbers_state.knowledge.get("assembled", false))
			and bool(public_status.get("posted", false))
			and late_book_open
			and run.numbers_state.known_number().is_empty(),
	}


static func buy_slip(run: RunState, digits: String, stake: int, play_type: String) -> Dictionary:
	if run.numbers_state == null:
		return {"ok": false, "message": "The book is not running."}
	var venue_id := str(run.current_environment.get("archetype_id", run.current_world_node_id())).strip_edges()
	if run.numbers_state.venue_definition(venue_id).is_empty():
		return {"ok": false, "message": "There is no Numbers book here."}
	if run.bankroll < stake:
		return {"ok": false, "message": "That stake is not in your pocket."}
	var result := run.numbers_state.buy_slip(venue_id, digits, stake, play_type, run.numbers_state.known_number())
	if not bool(result.get("ok", false)):
		return result
	run.change_bankroll(-stake)
	result["bankroll_delta"] = -stake
	result["deltas"] = {"bankroll_delta": -stake}
	sync_inventory_marker(run)
	var slip := JsonCoerceScript._copy_dict(result.get("slip", {}))
	var draw := maxi(0, int(slip.get("day", 0))) + 1
	var venue := run.numbers_state.venue_definition(venue_id)
	run.log_story({
		"type": "numbers_slip_purchase",
		"slip_id": str(slip.get("id", "")),
		"digits": str(slip.get("digits", "")),
		"stake": stake,
		"play_type": str(slip.get("play_type", "")),
		"draw": draw,
		"venue_id": venue_id,
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"environment_name": str(venue.get("label", "Local book")),
		"currency": "cash",
		"currency_delta": -stake,
		"bankroll_delta": -stake,
		"message": "Bought Numbers slip %s %s for $%d (Draw %d) at %s." % [str(slip.get("digits", "")), str(slip.get("play_type", "")).capitalize(), stake, draw, str(venue.get("label", "Local book"))],
	})
	return result


static func buy_silas_tip(run: RunState, today_number: bool = false) -> Dictionary:
	if run.numbers_state == null or run.town_state == null:
		return {"ok": false, "message": "Silas is not here."}
	if not run.numbers_silas_is_here():
		return {"ok": false, "message": "Silas is drinking somewhere else."}
	if today_number and not bool(silas_status(run).get("handle_available", false)):
		return {"ok": false, "message": "Silas has no handle for you."}
	var tuning := JsonCoerceScript._copy_dict(NumbersModelScript.tuning().get("past_posting", {}))
	var price := int(tuning.get("silas_today_number_price", 24)) if today_number else int(tuning.get("silas_tip_price", 12))
	if run.bankroll < price:
		return {"ok": false, "message": "Silas does not extend credit."}
	var result := run.numbers_state.buy_silas_tip(today_number)
	if not bool(result.get("ok", false)):
		return result
	run.change_bankroll(-price)
	result["price"] = price
	result["bankroll_delta"] = -price
	result["deltas"] = {"bankroll_delta": -price}
	result["message"] = "Silas sells a time and a place, not an apology."
	return result


static func begin_collection_route(run: RunState) -> Dictionary:
	if run.numbers_state == null or CrewStateModelScript.RANK_IDS.find(run.crew_rank("crew_lucky")) < CrewStateModelScript.RANK_IDS.find("associate"):
		return {"ok": false, "message": "Lucky does not hand that bag to strangers."}
	var tuning := JsonCoerceScript._copy_dict(NumbersModelScript.tuning().get("runner", {}))
	var remaining := run.numbers_state.post_action(run.numbers_state.day_at(run._crew_action_index())) - run._crew_action_index()
	if remaining <= 0:
		return {"ok": false, "message": "Today's collection clock is already gone."}
	var venue_ids: Array = []
	for venue_value in NumbersModelScript.tuning().get("venues", []):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue_id := str((venue_value as Dictionary).get("id", ""))
		if venue_id != "small_underground_casino" and venue_id != run.current_world_node_id():
			venue_ids.append(venue_id)
	venue_ids.sort()
	var stop_count_range := JsonCoerceScript._copy_array(tuning.get("stop_count", [3, 4]))
	var stop_count := clampi(3 + posmod(run.seed_value + run.numbers_state.day_at(run._crew_action_index()), 2), 3, mini(4, venue_ids.size()))
	if stop_count_range.size() >= 2:
		stop_count = clampi(stop_count, int(stop_count_range[0]), int(stop_count_range[1]))
	var rotation := posmod(run.seed_value + run.numbers_state.day_at(run._crew_action_index()), maxi(1, venue_ids.size()))
	var stops: Array = []
	var bag_value := 0
	var bag_range := JsonCoerceScript._copy_array(tuning.get("bag_value_per_venue", [35, 70]))
	var bag_min := int(bag_range[0]) if not bag_range.is_empty() else 35
	var bag_max := int(bag_range[1]) if bag_range.size() > 1 else bag_min
	for index in range(stop_count):
		var venue_id := str(venue_ids[(rotation + index) % venue_ids.size()])
		stops.append({"id": "numbers_book_%s" % venue_id, "node_id": venue_id, "label": str(run.numbers_state.venue_definition(venue_id).get("label", venue_id.replace("_", " ").capitalize()))})
		bag_value += bag_min + posmod(run.seed_value + run.numbers_state.day_at(run._crew_action_index()) * 31 + index * 17, maxi(1, bag_max - bag_min + 1))
	var pay := int(floor(float(bag_value) * float(int(tuning.get("pay_percent", 18))) / 100.0))
	var offered := run.job_offer({
		"id": "numbers_collection",
		"member_id": "crew_lucky",
		"kind": "numbers_collection",
		"payload": {"bag_value": bag_value, "stops": stops.duplicate(true)},
		"expiry_in_actions": remaining,
		"rewards": {"cash": 0, "trust": int(tuning.get("trust_on_time", 5))},
		"failure": {"trust": int(tuning.get("trust_late", -6)), "grievance_kind": "", "grievance_weight": 1},
	}, run._crew_job_host_capability)
	var job_id := str(offered.get("id", ""))
	if job_id.is_empty() or run.job_accept(job_id, run._crew_job_host_capability).is_empty() or run.job_activate(job_id, run._crew_job_host_capability).is_empty():
		return {"ok": false, "message": "Lucky keeps the bag."}
	var delivery_targets := stops.duplicate(true)
	delivery_targets.append({"id": "numbers_return", "node_id": "small_underground_casino", "label": "The Punchline"})
	var started := run.delivery_begin_multi_stop({
		"run_id": "numbers_collection:%d" % run.numbers_state.day_at(run._crew_action_index()),
		"job_id": job_id,
		"attempt": run.numbers_state.day_at(run._crew_action_index()),
		"targets": delivery_targets,
		"target_count": delivery_targets.size(),
		"deadline_actions": remaining,
		"fast_threshold_actions": maxi(1, remaining - 4),
		"cargo_id": "numbers_slips",
		"cargo_label": "Numbers bag",
		"cargo_heat_per_travel": 3,
		"consumer_payload": {
			"success": {"cash": pay, "heat": 0, "flags": {"numbers_route_paid": true}},
			"failure": {"cash": 0, "heat": 7, "flags": {"numbers_route_failed": true}},
		},
	})
	if not bool(started.get("ok", false)):
		run.job_resolve(job_id, "failed", run._crew_job_host_capability)
		return started
	run.numbers_state.begin_collection(stops, bag_value, job_id)
	started["job_id"] = job_id
	started["bag_value"] = bag_value
	started["pay"] = pay
	return started


static func begin_fix_bribe(run: RunState) -> Dictionary:
	if run.numbers_state == null:
		return {"ok": false, "message": "The desk is dark."}
	run.numbers_state.fix_unlock(_fix_eligible(run))
	var begun := run.numbers_state.fix_begin_bribe()
	if not bool(begun.get("ok", false)):
		return begun
	var bribe := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(NumbersModelScript.tuning().get("fix", {})).get("bribe_run", {}))
	var started := run.delivery_begin_package({
		"run_id": "numbers_fix_bribe:%d" % int(JsonCoerceScript._copy_dict(begun.get("fix", {})).get("target_day", 0)),
		"deadline_actions": int(bribe.get("deadline_actions", 22)),
		"cargo_heat_per_travel": int(bribe.get("spot_heat_per_new_spot", 6)),
		"cargo_id": "numbers_bribe_envelope",
		"cargo_label": "Bribe envelope",
		"consumer_payload": {"success": {"cash": 0, "heat": 0}, "failure": {"cash": 0, "heat": 12}},
	})
	if not bool(started.get("ok", false)):
		run.numbers_state.fix_record_bribe(false)
	return started


static func fix_allocate(run: RunState, allocations: Dictionary) -> Dictionary:
	if run.numbers_state == null:
		return {"ok": false, "message": "The desk is dark."}
	var quote := run.numbers_state.fix_allocation_quote(allocations)
	if not bool(quote.get("ok", false)):
		return run.numbers_state.fix_allocate(allocations) if bool(quote.get("late", false)) else quote
	var total := maxi(0, int(quote.get("total", 0)))
	if run.bankroll < total:
		return {"ok": false, "message": "The desk needs $%d in real bankroll for that spread." % total}
	var result := run.numbers_state.fix_allocate(allocations)
	if not bool(result.get("ok", false)):
		return result
	run.change_bankroll(-total)
	sync_inventory_marker(run)
	var operation_heat := maxi(0, int(result.get("operation_heat", 0)))
	if operation_heat > 0:
		run.add_suspicion("numbers_fix_concentration", operation_heat, "contraband", true, {}, true)
	return {
		"ok": true,
		"message": str(result.get("message", "The crew paper is placed.")),
		"total": total,
		"slip_count": int(result.get("slip_count", 0)),
		"operation_heat": operation_heat,
	}


static func _fix_eligible(run: RunState) -> bool:
	var ranks := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(NumbersModelScript.tuning().get("fix", {})).get("member_ranks", {}))
	for member_value in ranks.keys():
		var required := str(ranks.get(member_value, "made"))
		if CrewStateModelScript.RANK_IDS.find(run.crew_rank(str(member_value))) < CrewStateModelScript.RANK_IDS.find(required):
			return false
	return not ranks.is_empty()


static func apply_events(run: RunState, events: Array) -> void:
	if run.numbers_state == null:
		return
	for event_value in events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		match str(event.get("type", "")):
			"numbers_post":
				if str(run.current_environment.get("archetype_id", "")) == "small_underground_casino":
					run.numbers_state.reveal_number(int(event.get("day", 0)), "punchline_post")
				run.register_rumor_fact("numbers_whisper", "numbers_post:%d" % int(event.get("day", 0)), {
					"target_node_id": "small_underground_casino",
					"source_id": "numbers_handle",
					"fact_detail": "the handle posted %s" % str(event.get("number", "000")),
					"number": str(event.get("number", "000")),
				})
			"numbers_day_rumors":
				var day := int(event.get("day", 0))
				var yesterday := str(event.get("yesterday_number", ""))
				if not yesterday.is_empty():
					run.register_rumor_fact("numbers_whisper", "numbers_yesterday:%d" % day, {
						"target_node_id": "bar", "source_id": "numbers_yesterday", "fact_detail": "yesterday's handle was %s" % yesterday, "number": yesterday,
					})
				run.register_rumor_fact("numbers_superstition", "numbers_hot_talk:%d" % day, {
					"target_node_id": "corner_store", "source_id": "numbers_hot_talk", "fact_detail": str(event.get("hot_number", "000")), "non_factual_prediction": true,
				})
			"numbers_settlement":
				var payout := maxi(0, int(event.get("payout", 0)))
				if payout > 0:
					run.change_bankroll(payout, true)
			"numbers_past_post_success":
				var past_payout := maxi(0, int(event.get("payout", 0)))
				if past_payout > 0:
					run.change_bankroll(past_payout, true)
			"numbers_past_post_detected":
				var slip := JsonCoerceScript._copy_dict(event.get("slip", {}))
				var penalty := maxi(1, int(event.get("penalty", 1)))
				var debt_id := "numbers_past_post_%s" % str(slip.get("id", run.numbers_state.action_index))
				run.add_debt({
					"id": debt_id,
					"lender_id": "crew_knuckles",
					"debt_kind": "street_debt",
					"principal": penalty,
					"balance": penalty,
					"status": "active",
					"source_location_id": str(slip.get("venue_id", run.current_world_node_id())),
				})
				run.enqueue_triggered_event("numbers_knuckles_collection", "numbers", {"debt_id": debt_id, "penalty": penalty, "slip_id": str(slip.get("id", ""))}, {"presentation": "talk"})
				if _on_crew_path(run):
					run.grievance_add({"member_id": "crew_knuckles", "kind": "numbers_past_posting_in_colors", "weight": 2, "source_ref": str(slip.get("id", ""))})
			"numbers_fix_payday":
				var cut := maxi(0, int(event.get("player_cut", 0)))
				if cut > 0:
					run.change_bankroll(cut, true)
				run.crew_add_trust("crew_lucky", 4, "numbers_fix_payday")
				run.crew_add_trust("crew_mags", 4, "numbers_fix_payday")
			"numbers_leak_active":
				_apply_leak(run, JsonCoerceScript._copy_dict(event.get("leak", {})))
	sync_inventory_marker(run)


static func _apply_leak(run: RunState, leak: Dictionary) -> void:
	var number := str(leak.get("number", "000"))
	for venue_value in NumbersModelScript.tuning().get("venues", []):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue_id := str((venue_value as Dictionary).get("id", ""))
		run.register_rumor_fact("numbers_whisper", "numbers_leak:%d:%s" % [int(leak.get("active_day", 0)), venue_id], {
			"target_node_id": venue_id,
			"source_id": "numbers_fix_leak",
			"fact_detail": "everybody is piling onto %s" % number,
			"number": number,
			"pattern": number,
			"declared_pool_multiplier_percent": int(leak.get("declared_pool_multiplier_percent", 100)),
			"strictness_delta": int(leak.get("strictness_delta", 0)),
		})
	if bool(leak.get("sweep_reroute_requested", false)) and run.town_state != null:
		var target_ids: Array = []
		for venue_value in NumbersModelScript.tuning().get("venues", []):
			if typeof(venue_value) == TYPE_DICTIONARY:
				target_ids.append(str((venue_value as Dictionary).get("id", "")))
		run.town_state.request_sweep_reroute(target_ids, "numbers_leak:%d" % int(leak.get("successes", 0)))


static func _on_crew_path(run: RunState) -> bool:
	for member_id in CrewStateModelScript.MEMBER_IDS:
		if run.crew_trust(member_id) > 0:
			return true
	return false


static func sync_inventory_marker(run: RunState) -> void:
	if run.numbers_state != null and run.numbers_state.open_slip_count() > 0:
		RunState.ItemGrants.grant(run, "numbers_slips", "story")
	else:
		run.remove_item("numbers_slips")
