extends SceneTree

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const SolverEngine := preload("res://scripts/core/run_solver/run_solver_engine.gd")
const Observation := preload("res://scripts/core/run_solver/public_observation.gd")
const RuntimeObserver := preload("res://scripts/core/run_solver/runtime_observer.gd")
const GameSurface := preload("res://scripts/ui/game_surface_canvas.gd")
const Picker := preload("res://scripts/core/run_solver/goal_picker.gd")
const DuelPolicy := preload("res://scripts/core/run_solver/duel_policy.gd")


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
		_check_policy_inputs(view),
		_check_runtime_slot_actions(),
		_check_first_night(view),
		_check_live_tutorial_anchor(view),
		_check_bronze_recovery(view),
		_check_duel_ante(),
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
	view["run"]["showdown_pending"] = true
	return Picker.pick(view, {"goal": "crew_heist"}) == "rourke_duel"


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
