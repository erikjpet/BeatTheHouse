extends SceneTree

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const SolverEngine := preload("res://scripts/core/run_solver/run_solver_engine.gd")
const Observation := preload("res://scripts/core/run_solver/public_observation.gd")
const RuntimeObserver := preload("res://scripts/core/run_solver/runtime_observer.gd")
const GameSurface := preload("res://scripts/ui/game_surface_canvas.gd")
const Picker := preload("res://scripts/core/run_solver/goal_picker.gd")
const DuelPolicy := preload("res://scripts/core/run_solver/duel_policy.gd")
const RourkeBrain := preload("res://scripts/core/run_solver/rourke_brain.gd")
const GoldBrain := preload("res://scripts/core/run_solver/gold_brain.gd")
const RouteProgression := preload("res://scripts/core/run_solver/route_progression.gd")
const NumbersDesk := preload("res://scripts/core/run/world/numbers_desk.gd")
const AfterTheDraw := preload("res://scripts/core/run_solver/after_the_draw_objective.gd")


class NumbersHost extends RefCounted:
	var run_state: RunState

	func _travel_choice(_id: String) -> Dictionary:
		return {"enabled": true, "cost": 2, "travel_minutes": RunState.ACTION_CLOCK_MINUTES * 3}


func _initialize() -> void:
	var run := RunState.new()
	run.start_new("CRYSTAL-BALL-ENGINE")
	var view := _view(run)
	var memory := {"crystal_ball": {"done": {"crew_audit": true}}}
	var before := JSON.stringify(run.to_save_snapshot())
	var rng_before := run.rng_state
	var view_before := JSON.stringify(view)
	var result := SolverEngine.advise(view, memory)
	var restored: Variant = JSON.parse_string(JSON.stringify(result["memory"]))
	var checks: Array[bool] = [
		result == SolverEngine.advise(view, memory),
		before == JSON.stringify(run.to_save_snapshot()) and rng_before == run.rng_state,
		view_before == JSON.stringify(view),
		memory == {"crystal_ball": {"done": {"crew_audit": true}}},
		restored is Dictionary and SolverEngine.advise(view, restored)["decision"] == SolverEngine.advise(view, result["memory"])["decision"],
		result["memory"]["crystal_ball"]["done"]["crew_audit"],
		_check_goals(run),
		_check_collectible_market(view),
		_check_after_the_draw(),
		_check_policy_inputs(view),
		_check_gold_opening_preserves_casino_memory(view),
		_check_advice_travel_is_lazy(view),
		_check_runtime_slot_actions(),
		_check_first_night(view),
		_check_live_tutorial_anchor(view),
		_check_bronze_recovery(view),
		_check_duel_ante(),
		_check_duel_final_wager(),
		_check_duel_visible_card_odds(),
		_check_duel_floor_payout(),
		_check_rourke_reentry(),
		_check_showdown_choices(),
		_check_cabinet_confirmation(),
		_check_count_pressure(),
		_check_wording(),
	]
	if false in checks:
		push_error("Crystal Ball rules failed at check %d." % checks.find(false))
		quit(1)
		return
	quit(0)


func _view(run: RunState) -> Dictionary:
	return Observation.sanitize({
		"screen": {"screen": "ENVIRONMENT", "has_run": true},
		"run": {
			"cash": run.bankroll, "grand_casino_chips": run.grand_casino_chips,
			"heat": run.suspicion_level(), "crew_reputation": run.crew_reputation(),
		},
	})


func _check_after_the_draw() -> bool:
	var host := NumbersHost.new()
	var run := RunState.new()
	run.start_new("AFTER-THE-DRAW")
	run.bankroll = 100
	host.run_state = run
	var path := {"objective": AfterTheDraw.ID, "cash_reserve": 10}
	var advice := func() -> Dictionary:
		var view := _view(run)
		view[AfterTheDraw.ID] = RuntimeObserver.observe_path_objective(host, AfterTheDraw.ID)
		return SolverEngine.advise_path(view, {}, path)
	var model = run.numbers_state
	if advice.call().decision.intent != "draw_rumor":
		return false
	model.hear_staggered_close_rumor("numbers_stagger:gas_late")
	model.hear_staggered_close_rumor("numbers_stagger:gas_late")
	if not AfterTheDraw.available(run) or advice.call().decision.intent != "draw_rumor":
		return false
	model.hear_staggered_close_rumor("numbers_stagger:corner_late")
	if advice.call().decision.milestone != "draw.tip":
		return false
	model.buy_silas_tip()
	var post: int = model.post_action(0)
	model.advance_to(post)
	var handle: String = model.buy_silas_tip(true)["number"]
	var travel: Dictionary = advice.call().decision
	if travel.intent != "travel_to" or travel.target != "corner_store":
		return false  # The Gas Station closes before this trip could arrive.
	model.advance_to(post + 1)
	if advice.call().decision.intent != "draw_wait":
		return false  # The Corner Store window can now be missed too.
	run.current_environment = {"world_node_id": "corner_store", "archetype_id": "corner_store"}
	if advice.call().decision.intent != "draw_slip":
		return false
	# Keep the seeded settlement check independent of a particular detection roll.
	var issued := {}
	for seed_value in range(16):
		model.reset(seed_value)
		model.hear_staggered_close_rumor("numbers_stagger:gas_late")
		model.hear_staggered_close_rumor("numbers_stagger:corner_late")
		model.buy_silas_tip()
		model.advance_to(post + 1)
		handle = model.buy_silas_tip(true)["number"]
		issued = run.numbers_buy_slip(handle, 1, "straight")
		if bool(issued.get("ok", false)) and not bool(issued.slip.detected):
			break
	if issued.is_empty() or advice.call().decision.intent != "draw_settle" or advice.call().objective_complete:
		return false
	var cash := run.bankroll
	NumbersDesk.apply_events(run, model.advance_to(model.settlement_action(0)))
	return run.bankroll > cash and advice.call().objective_complete and advice.call().decision.intent == "draw_paid"


func _check_policy_inputs(base: Dictionary) -> bool:
	var view := base.duplicate(true)
	view["screen"]["screen"] = "GAME"
	view["run"]["cheats_disabled"] = true
	view["game"] = {"game_id": "blackjack", "phase": "betting"}
	view["clickable"] = {"game_surface_actions": [
		{"action": "blackjack_deal", "index": 0, "enabled": true},
		{"action": "blackjack_peek", "index": 0, "enabled": true},
	]}
	var expected := view.duplicate(true)
	for goal in [Picker.GOLD, Picker.ROURKE, Picker.CREW]:
		SolverEngine.decide_for_goal(view, {}, goal)
	return view == expected


func _check_gold_opening_preserves_casino_memory(view: Dictionary) -> bool:
	var memory := {"route": {"tier_index": 1, "settled_hands": 5},
		"poker_recovery": {"active_tier": 1}, "progression": {"route_id": "target_stakes"}}
	var next: Dictionary = GoldBrain.advise(view, memory).memory
	if next.route != memory.route or next.poker_recovery != memory.poker_recovery or next.progression != memory.progression:
		return false
	next.route.settled_hands = 6
	return memory.route.settled_hands == 5


func _check_advice_travel_is_lazy(base: Dictionary) -> bool:
	var view := base.duplicate()
	view.erase("travel")
	var requests: Array[String] = []
	var load_piece := func(piece: String) -> Dictionary:
		requests.append(piece)
		return {"nodes": [{"id": "grand_casino", "archetype_id": "grand_casino", "label": "Grand Casino"}]}
	SolverEngine.advise(view, {}, load_piece)
	if not requests.is_empty():
		return false
	var leave := Decision.make("click_object travel:leave", "", "travel:leave")
	var objective := SolverEngine._objective(view, leave, Picker.GOLD, {}, {}, {}, load_piece)
	return requests == ["travel"] and objective.get("target") == "grand_casino" and not view.has("travel")


func _check_runtime_slot_actions() -> bool:
	var canvas := GameSurface.new()
	var surface := {
		"game_id": "slot", "surface_renderer": "slot_machine", "surface_hit_regions_current": false,
		"surface_hit_actions": [{"action": "slot_spin"}, {"action": "slot_bonus_launch"}],
	}
	canvas.state = {"slot_active_bonus_active": true}
	var bonus := RuntimeObserver._surface_actions(canvas, surface, {})
	canvas.state = {"slot_bonus_recovery_required": true}
	var recovery := RuntimeObserver._surface_actions(canvas, surface, {})
	canvas.free()
	return bonus.size() == 1 and bonus[0].action == "slot_bonus_launch" and recovery.is_empty()


func _check_duel_ante() -> bool:
	var game := {
		"boss_duel_active": true, "boss_player_stack": 99, "boss_rourke_stack": 105,
		"boss_hand_number": 3, "boss_hand_limit": 5, "main_wager_cost": 0,
		"duel_ante": 20, "dealer_up_card": {"rank": 3}, "blackjack_total": 12,
	}
	var utility := DuelPolicy._transfer_utilities(game, "risk_aware")
	if float(utility[-1]) >= float(utility[0]) or DuelPolicy._duel_ante(game) != 20:
		return false
	if DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "double", "peek") != "stand":
		return false
	game.merge({
		"boss_player_stack": 88, "boss_rourke_stack": 113, "boss_hand_number": 4,
		"dealer_up_card": {"rank": 2}, "blackjack_total": 13, "duel_seen_tells": 4, "duel_seen_hands": 4,
	}, true)
	if DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "double", "peek") != "stand":
		return false
	game.merge({
		"boss_player_stack": 79, "boss_rourke_stack": 125, "boss_hand_number": 3,
		"blackjack_total": 14, "blackjack_soft": true, "duel_seen_tells": 0, "duel_seen_hands": 2,
	}, true)
	return DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "double", "peek") != "double"


func _check_duel_final_wager() -> bool:
	var game := {
		"boss_duel_active": true, "boss_player_stack": 53, "boss_rourke_stack": 151,
		"boss_hand_number": 5, "boss_hand_limit": 5, "duel_ante": 20,
		"dealer_up_card": {"rank": 5}, "blackjack_total": 11,
	}
	if DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "double", "") != "hit":
		return false
	game["boss_rourke_stack"] = 160
	if DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "double", "") != "double":
		return false
	game.merge({"boss_player_stack": 71, "boss_rourke_stack": 142, "dealer_up_card": {"rank": 8}, "blackjack_total": 14}, true)
	DuelPolicy.observe_duel_ante(game, {"selected_stake": 28, "boss_double_stake": 40})
	return DuelPolicy._duel_ante(game) == 20 \
		and DuelPolicy._choose_hand(game, "risk_aware", "hit", "stand", "", "peek") == "hit"


func _check_duel_visible_card_odds() -> bool:
	var hands := [{"cards": [{"rank": 10}, {"rank": 13}]}]
	var weights := DuelPolicy._duel_rank_weights(hands, 10, 1)
	return is_equal_approx(weights[10], 29.0 / 100.0) \
		and is_equal_approx(weights[1], 7.0 / 100.0) \
		and is_equal_approx(weights[2], 8.0 / 100.0)


func _check_duel_floor_payout() -> bool:
	var popup := {"render_valid": true, "event_id": "whale_sighting"}
	var choices := [{"id": "tail", "enabled": true}, {"id": "fade", "enabled": true}]
	if DuelPolicy._visible_choice(popup, choices, true, 20, true) != "click_choice fade" \
		or DuelPolicy._visible_choice(popup, choices, true, 5) != "click_choice fade":
		return false
	popup["visible"] = true
	popup["choices"] = choices
	var brain := RourkeBrain.Working.new()
	brain._configure_progression("profit_trigger")
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"status_hud": {"heat_level": 5},
		"event_popup": popup,
	}
	if brain._ending_command(view) != "click_choice tail":
		return false
	view["environment"]["archetype_id"] = "grand_casino_back_room"
	return brain._ending_command(view) == "click_choice fade"


func _check_rourke_reentry() -> bool:
	var table := {
		"environment": {"archetype_id": "grand_casino"},
		"screen": {"screen": "GAME"},
		"game": {"game_id": "blackjack", "phase": "settling"},
	}
	var hand := RourkeBrain.advise(table, {})
	table.game = {"game_id": "blackjack", "phase": "betting", "can_deal": true}
	table["clickable"] = {"game_surface_actions": [
		{"action": "blackjack_deal", "enabled": true},
		{"action": "surface_back", "enabled": true},
	]}
	var settled := RourkeBrain.advise(table, hand.memory)
	if Decision.command_of(settled.decision) != "click_action surface_back 0":
		return false
	var room := {"environment": table.environment, "screen": {"screen": "ENVIRONMENT"}, "game": {}}
	var left := RourkeBrain.advise(room, settled.memory)
	var seated := RourkeBrain.advise(table, left.memory)
	return Decision.command_of(seated.decision) == "click_action blackjack_deal 0"


func _check_showdown_choices() -> bool:
	var brain := RourkeBrain.Working.new()
	var popup := {"visible": true, "render_valid": true, "event_id": "the_house_calls"}
	var view := {"event_popup": popup, "environment": {"archetype_id": "grand_casino"}}
	for action in ["enter_back_room", "play_challenge", "face_rourke", "finish_escort"]:
		popup["choices"] = [{"id": action, "enabled": true}, {"id": "pass_challenge", "enabled": true}]
		if brain._ending_command(view) != "click_choice pass_challenge":
			return false
	popup["choices"] = [
		{"id": "keep_everything", "enabled": true},
		{"id": "trash_item__xray_glasses", "enabled": true},
		{"id": "hand_to_crew__xray_glasses", "enabled": true},
	]
	if brain._ending_command(view) != "click_choice hand_to_crew__xray_glasses":
		return false
	popup["choices"].pop_back()
	if brain._ending_command(view) != "click_choice trash_item__xray_glasses":
		return false
	popup["choices"] = [{"id": "finish_escort", "enabled": true}]
	return brain._ending_command(view) == "click_choice finish_escort"


func _check_cabinet_confirmation() -> bool:
	var brain := RourkeBrain.Working.new()
	brain.barred_table_check = RourkeBrain.Working.BarredTableCheck.FLOOR_SEEN
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"screen": {"screen": "GAME"}, "game": {"game_id": "coin_pusher"},
		"status_hud": {"heat_rendered": true, "heat_level": 74},
		"clickable": {"game_surface_actions": [
			{"action": "coin_pusher_nudge", "index": -1, "enabled": true},
			{"action": "surface_back", "index": -1, "enabled": true},
		]},
	}
	var nudge := brain._coin_pusher_recovery_command(view)
	if nudge != "click_action coin_pusher_nudge -1":
		return false
	brain._record_ending_input(nudge, view)
	for _poll in range(brain.NUDGE_FEEDBACK_POLLS):
		if brain._coin_pusher_recovery_command(view) != "wait 16":
			return false
	return brain._coin_pusher_recovery_command(view) == nudge


func _check_count_pressure() -> bool:
	var route := RouteProgression.new()
	route.configure("rourke_duel", "profit_trigger")
	route.profit_entry_liquidity = 100
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"screen": {"screen": "GAME"},
		"game": {"game_id": "blackjack", "phase": "betting", "stake_min": 5, "stake_max": 80,
			"selected_stake": 5, "can_deal": true, "counting_enabled": false},
		"status_hud": {"bankroll_rendered": true, "bankroll": 100, "chips_rendered": true, "chips": 50},
		"clickable": {"game_surface_actions": [
			{"action": "blackjack_count_toggle", "index": 0, "enabled": true},
			{"action": "blackjack_deal", "index": 0, "enabled": true},
		]},
	}
	if Decision.command_of(route.decide_rourke(view)) != "click_action blackjack_count_toggle 0":
		return false
	view["game"]["counting_enabled"] = true
	return Decision.command_of(route.decide_rourke(view)) == "click_action blackjack_deal 0"


func _check_goals(run: RunState) -> bool:
	run.bankroll = 100
	run.grand_casino_chips = 60
	var view := _view(run)
	if Picker.pick(view, {}) != "gold_card":
		return false
	view["run"]["heat"] = 55
	view["inventory"]["carried"] = [{"id": "xray_glasses", "cheat_tool": true}]
	if Picker.pick(view, {"goal": "gold_card"}) != "rourke_duel":
		return false
	run.crew_change_reputation(90)
	view = _view(run)
	view["run"]["crew_recruits"] = 3
	if Picker.pick(view, {}) != "crew_heist":
		return false
	if SolverEngine.advise(view, {}, Callable(), "gold_card").goal != "gold_card":
		return false
	view["run"]["showdown_pending"] = true
	if Picker.pick(view, {"goal": "crew_heist"}) != "rourke_duel" \
		or SolverEngine.advise(view, {}, Callable(), "gold_card").goal != "rourke_duel":
		return false
	view["run"]["showdown_pending"] = false
	view["run"]["crew_heist_status"] = "locked"
	return SolverEngine.advise(view, {}, Callable(), "gold_card").goal == "crew_heist"


func _check_collectible_market(base: Dictionary) -> bool:
	var view := base.duplicate(true)
	view.run.cash = 40
	var market := {"location": "gas_station_casino", "cabinet_visible": true, "minute": 100,
		"offers": [{"id": "ordinary", "product": "bundle", "edition": "Normal", "price": 1, "label": "ordinary"}]}
	view["sealed_scratch"] = market
	var path := {"objective": "sealed_scratch", "goal": "gold_card", "fallback_goal": "rourke_duel"}
	var result := SolverEngine.advise_path(view, {}, path)
	if result.decision.intent != "collect_find_tip":
		return false
	view["travel"] = {"nodes": [{"id": "small_underground_casino", "label": "The Punchline"}]}
	if SolverEngine.advise_path(view, {}, path).decision.target != "small_underground_casino":
		return false
	market.offers.append({"id": "rare", "product": "bundle", "edition": "Ivory", "price": 20, "label": "rare"})
	if SolverEngine.advise_path(view, {}, path).decision.target != "rare":
		return false
	market["at_vince"] = true
	market["can_trade"] = true
	market["location"] = "small_underground_casino"
	market.offers[1].price = 40
	if SolverEngine.advise_path(view, result.memory, path).decision.intent != "collect_trade":
		return false
	market.offers.pop_back()
	market["vince_lots_full"] = true
	if SolverEngine.advise_path(view, result.memory, path).decision.intent != "collect_rotate":
		return false
	market["vince_lots_full"] = false
	return SolverEngine.advise_path(view, result.memory, path).decision.intent == "collect_restock"


func _check_first_night(view: Dictionary) -> bool:
	view["run"]["tutorial"] = true
	var opening: Dictionary = SolverEngine.advise(view, {})["decision"]
	if Decision.intent_of(opening) != "check_ball" or opening.get("milestone") != "fn.check_ball":
		return false
	view["run"]["flags"]["tutorial_lessons_completed"]["tutorial_crystal_ball_intro"] = true
	var next: Dictionary = SolverEngine.advise(view, {})["decision"]
	if Decision.intent_of(next) != "travel_to" or str(next["params"]["place"]).is_empty():
		return false
	view["talk"] = {"visible": true, "event_id": "tutorial_guide:tutorial_open_map_corner"}
	view["clickable"] = {"talk_choices": [{"id": "continue", "enabled": true}]}
	var during_lesson: Dictionary = SolverEngine.advise(view, {})["decision"]
	return Decision.intent_of(during_lesson) == "travel_to" and Decision.command_of(during_lesson) == "click_choice continue"


func _check_live_tutorial_anchor(view: Dictionary) -> bool:
	view["talk"] = {}
	view["coach"] = {
		"visible": true, "lesson_id": "tutorial_blackjack_count_start", "anchor_id": "blackjack_deal",
	}
	view["clickable"] = {"game_surface_actions": [
		{"action": "blackjack_count_toggle", "index": 0, "enabled": true},
		{"action": "blackjack_deal", "index": 0, "enabled": true},
	]}
	var next: Dictionary = SolverEngine.advise(view, {})["decision"]
	if Decision.command_of(next) != "click_action blackjack_deal 0":
		return false
	view["game"] = {"phase": "decision", "counting_enabled": true}
	view["coach"]["anchor_id"] = "blackjack_count_toggle"
	next = SolverEngine.advise(view, {})["decision"]
	return not Decision.command_of(next).begins_with("click_action blackjack_count_toggle")


func _check_bronze_recovery(view: Dictionary) -> bool:
	view["environment"]["archetype_id"] = "grand_casino"
	view["game"] = {}
	view["run"]["tutorial_invited"] = true
	view["run"]["players_card_ready_to_claim"] = true
	var completed: Dictionary = view["run"]["flags"]["tutorial_lessons_completed"]
	for id: String in ["tutorial_travel_corner", "tutorial_family_debt", "tutorial_blackjack_clean_finish",
			"tutorial_blackjack_peek_finish", "tutorial_host_entry", "tutorial_buy_cage_chips"]:
		completed[id] = true
	view["coach"]["lesson_id"] = "tutorial_recovery:tutorial_gas_machine"
	view["clickable"] = {"canvas_objects": [{"semantic_id": "travel:grand_casino_cage",
		"label": "Grand Casino Cage", "enabled": true, "rendered": true}]}
	var next: Dictionary = SolverEngine.advise(view, {})["decision"]
	return next.get("milestone") == "fn.claim" and Decision.command_of(next) == "click_object travel:grand_casino_cage"


func _check_wording() -> bool:
	if not FileAccess.file_exists("res://data/crystal_ball/tips.json"):
		return false
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/crystal_ball/tips.json"))
	var tips: Dictionary = data.get("intents", data.get("tips", data))
	for intent: String in Decision.INTENTS:
		var lines: Dictionary = tips.get(intent, {})
		for surface in ["hud", "ball", "teller", "cookie"]:
			if str(lines.get(surface, "")).is_empty():
				return false
	return true
