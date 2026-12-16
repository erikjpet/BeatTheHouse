extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Context := preload("res://scripts/core/run_solver/decision_context.gd")
const Memory := preload("res://scripts/core/run_solver/policy_memory.gd")
const Opening := preload("res://scripts/core/run_solver/opening_policy.gd")
const Picker := preload("res://scripts/core/run_solver/goal_picker.gd")
const Gold := preload("res://scripts/core/run_solver/gold_brain.gd")
const Rourke := preload("res://scripts/core/run_solver/rourke_brain.gd")
const Crew := preload("res://scripts/core/run_solver/crew_brain.gd")
const FirstNight := preload("res://scripts/core/run_solver/first_night_brain.gd")


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var next := memory.duplicate(true)
	var runs: Dictionary = next.get("brains", {})
	next["brains"] = runs
	var stops := {}
	for candidate: String in [Picker.GOLD, Picker.ROURKE, Picker.CREW]:
		stops[candidate] = _destination(view, runs.get(candidate, {}), candidate)
	var picked := Picker.evaluate(view, next, stops)
	var goal := str(picked["goal"])
	next["goal"] = goal
	var decision := Decision.make("", "steady")
	var screen: Dictionary = view.get("screen", {})
	if screen.get("screen") not in ["START", "VICTORY", "FAILURE"] and not bool(screen.get("run_report_visible", false)):
		var brain_memory: Dictionary = runs.get(goal, {})
		var result := decide_for_goal(view, brain_memory, goal)
		runs[goal] = result["memory"]
		decision = result["decision"]
		if goal != Picker.FIRST_NIGHT:
			decision = _objective(view, decision, goal, stops[goal], next)
		_latch_crew(next, runs.get(Picker.CREW, {}), view.get("run", {}))
	return {"decision": decision, "memory": next, "goal": goal, "scores": picked["scores"]}


static func decide_for_goal(view: Dictionary, memory: Dictionary, goal: String) -> Dictionary:
	match goal:
		Picker.GOLD: return Gold.advise(view, memory)
		Picker.ROURKE: return Rourke.advise(view, memory)
		Picker.CREW: return Crew.advise(view, memory)
		Picker.FIRST_NIGHT: return FirstNight.advise(view, memory)
	return {"decision": Decision.make("", "steady"), "memory": memory.duplicate(true)}


static func _destination(view: Dictionary, memory: Dictionary, goal: String) -> Dictionary:
	var nodes: Array = view.get("travel", {}).get("nodes", [])
	if nodes.is_empty():
		return {}
	var opening := Opening.new()
	Memory.restore(opening, memory.get("opening", {}))
	var current := str(view.get("environment", {}).get("world_node_id", ""))
	var run: Dictionary = view.get("run", {})
	var cash := int(run.get("cash", view.get("status_hud", {}).get("bankroll", 0)))
	var available := nodes.filter(func(node: Dictionary) -> bool:
		return node.get("id") != current and not bool(node.get("locked", false)))
	if goal == Picker.CREW:
		var requested := Crew.destination(view, memory)
		var target := str(requested.get("id", ""))
		for node: Dictionary in available:
			if not target.is_empty() and target in [node.get("id"), node.get("archetype_id")]:
				return node
			if bool(requested.get("marked", false)) and bool(node.get("delivery_target", false)):
				return node
	return opening.choose_destination(available, cash)


static func _objective(view: Dictionary, decision: Dictionary, goal: String, stop: Dictionary, memory: Dictionary) -> Dictionary:
	var game: Dictionary = view.get("game", {})
	var modal := bool(view.get("event_popup", {}).get("visible", false)) or bool(view.get("talk", {}).get("visible", false))
	var command := Decision.command_of(decision)
	if not modal:
		if _in_hand(game):
			var last: Dictionary = memory.get("last_objective", {})
			if last.get("goal") == goal:
				return last["decision"]
			return _annotate(view, Decision.make("", "win_duel" if goal == Picker.ROURKE and bool(game.get("boss_duel_active", false)) else "play_game",
				"", {"game": game.get("display_name", "Blackjack")}), goal)
		var environment: Dictionary = view.get("environment", {})
		var run: Dictionary = view.get("run", {})
		var heat := int(run.get("heat", 0))
		var cash := int(run.get("cash", -1))
		var place := Context.place_name(environment)
		var survival := {}
		if int(run.get("drunk", 0)) >= 3:
			survival = Decision.make("", "sober_up", "", {"place": place}, "survive.drunk")
		elif heat >= 70 and goal != Picker.ROURKE:
			survival = Decision.make("", "cool_off", "", {"place": place}, "survive.heat")
		elif cash == 0 and int(run.get("grand_casino_chips", 0)) < 5:
			var sell := _best_sale(view)
			survival = Decision.make("", "raise_cash", "", {"place": place}, "survive.broke") if sell.is_empty() else \
				Decision.make("", "sell_item", str(sell.get("id", "")), {"item": Context.place_name(sell), "place": "Sal's Pawn Shop"}, "survive.broke")
		if not survival.is_empty():
			return _remember_objective(memory, survival, goal)
		var travel_intent := Decision.intent_of(decision) == "travel_to"
		var opens_map := decision.get("target") == "travel:leave" or command.begins_with("click_object travel:leave") \
			or (command.begins_with("click_button") and Opening.button(view, ["Open Map", "Leave: Open Map"]) == command)
		if opens_map and not stop.is_empty():
			decision = Decision.make("", "travel_to", str(stop.get("id", "")), {"place": Context.place_name(stop)})
			travel_intent = true
		if travel_intent and heat >= 30 and decision.get("target") in ["grand_casino", "travel:grand_casino"]:
			for item: Dictionary in view.get("inventory", {}).get("carried", view.get("inventory", {}).get("items", [])):
				if bool(item.get("sweep_sensitive", false)) or bool(item.get("contraband", false)):
					return _remember_objective(memory, Decision.make("", "stash_item", str(item.get("id", "")),
						{"item": Context.place_name(item), "place": place}, "survive.heat"), goal)
		if bool(run.get("cheats_disabled", false)) and (Decision.intent_of(decision) in ["peek", "lookaway", "count_cards"] \
				or command.contains("blackjack_distraction") or command.contains("pull_tab_detector_scan")):
			return Decision.make("", "steady")
	if command.is_empty() and Decision.is_housekeeping(decision):
		decision = Decision.make("", "steady")
	return _remember_objective(memory, _annotate(view, decision, goal), goal)


static func _best_sale(view: Dictionary) -> Dictionary:
	var best := {}
	var best_value := 0
	for item: Dictionary in view.get("inventory", {}).get("carried", view.get("inventory", {}).get("items", [])):
		var value := int(item.get("sale_price", 0))
		if value > best_value:
			best_value = value
			best = item
	return best


static func _in_hand(game: Dictionary) -> bool:
	return str(game.get("phase", "")) in ["decision", "settling", "spinning", "dealing"]


static func _remember_objective(memory: Dictionary, decision: Dictionary, goal: String) -> Dictionary:
	if not Decision.is_housekeeping(decision):
		memory["last_objective"] = {"goal": goal, "decision": decision}
	return decision


static func _annotate(view: Dictionary, decision: Dictionary, goal: String) -> Dictionary:
	if Decision.is_housekeeping(decision) or not str(decision.get("milestone", "")).is_empty():
		return decision
	var run: Dictionary = view.get("run", {})
	var intent := Decision.intent_of(decision)
	var target := str(decision.get("target", ""))
	var milestone := ""
	if goal in [Picker.GOLD, Picker.ROURKE]:
		var prefix := "gold." if goal == Picker.GOLD else "rourke."
		if intent in ["find_invite", "take_invite"] or target == "event:grand_casino_invite":
			milestone = prefix + "invite"
		elif intent == "travel_to" and target in ["grand_casino", "travel:grand_casino"]:
			milestone = prefix + "grand"
		elif intent == "buy_chips":
			milestone = prefix + "chips"
		elif goal == Picker.GOLD and intent in ["earn_tier", "play_game", "game_action", "claim_card"]:
			milestone = "gold." + str({"none": "bronze", "bronze": "silver", "silver": "gold", "gold": "cash_out"}.get(run.get("players_card_tier", "none"), "bronze"))
		elif goal == Picker.ROURKE and intent in ["answer_rourke", "win_duel", "peek", "play_game", "game_action"]:
			milestone = str({"answer_rourke": "rourke.answer", "peek": "rourke.attention"}.get(intent, "rourke.duel"))
	return Decision.make(Decision.command_of(decision), intent, target, decision["params"], milestone)


static func _latch_crew(memory: Dictionary, crew: Dictionary, run: Dictionary) -> void:
	var ball: Dictionary = memory.get("crystal_ball", {})
	var done: Dictionary = ball.get("done", {})
	if bool(crew.get("bishop_recruited", false)) or bool(run.get("bishop_met", false)):
		done["crew_meet"] = true
	if int(run.get("crew_reputation", 0)) >= Crew.Working.ASSOCIATE_STANDING:
		done["crew_standing"] = true
	if int(crew.get("stage", 0)) > Crew.Working.Stage.AUDIT or bool(run.get("audit_read", false)):
		done["crew_audit"] = true
	if int(crew.get("camera_windows", 0)) > 0:
		done["crew_camera"] = true
	if int(crew.get("stage", 0)) >= Crew.Working.Stage.LIVE:
		done["crew_cart"] = true
	ball["done"] = done
	memory["crystal_ball"] = ball
