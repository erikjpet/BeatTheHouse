extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Context := preload("res://scripts/core/run_solver/decision_context.gd")
const Opening := preload("res://scripts/core/run_solver/opening_policy.gd")
const Picker := preload("res://scripts/core/run_solver/goal_picker.gd")
const Gold := preload("res://scripts/core/run_solver/gold_brain.gd")
const Rourke := preload("res://scripts/core/run_solver/rourke_brain.gd")
const Crew := preload("res://scripts/core/run_solver/crew_brain.gd")
const SealedScratch := preload("res://scripts/core/run_solver/sealed_scratch_objective.gd")
const ScratchChase := preload("res://scripts/core/run_solver/scratch_chase_objective.gd")
const AfterTheDraw := preload("res://scripts/core/run_solver/after_the_draw_objective.gd")
const SOBER_UP_AT := 33

static var _first_night: Script


static func advise_path(view: Dictionary, memory: Dictionary, path: Dictionary, load_piece: Callable = Callable()) -> Dictionary:
	var goal := str(path.get("goal", ""))
	var objective := str(path.get("objective", ""))
	if objective == AfterTheDraw.ID:
		return _advise_after_the_draw(view, memory, path, load_piece)
	if objective not in ["sealed_scratch", "scratch_chase"]:
		return advise(view, memory, load_piece, goal)
	var chasing := objective == "scratch_chase"
	var run: Dictionary = view.get("run", {})
	var locked := Picker.locked_goal(run)
	var market: Dictionary = view.get(objective, {})
	var held: Array = market.get("held", [])
	var acquired := bool(market.get("owned_target", false)) if chasing else held.any(SealedScratch.qualifies)
	if chasing and market.get("target", {}).is_empty():
		return advise(view, memory, load_piece, goal)
	if bool(run.get("cheat_recorded", false)):
		goal = str(path.get("fallback_goal", goal))
	if not locked.is_empty() and (not acquired or locked not in [goal, path.get("fallback_goal")]):
		return advise(view, memory, load_piece)
	var result := advise(view, memory, load_piece, goal)
	result["objective"] = objective
	result["objective_complete"] = acquired
	var endangered := bool(market.get("closing", false)) or int(run.get("heat", 0)) >= 85 \
		or int(run.get("cash", 0)) <= int(path.get("cash_reserve", 10))
	var paused := chasing and not acquired and endangered
	result["objective_paused"] = paused
	if bool(run.get("terminal", false)):
		return result
	if acquired:
		if not chasing and bool(market.get("cabinet_visible", false)) and locked.is_empty():
			result["decision"] = Decision.make("", "collect_leave_machine", "", {}, "collector.extract")
	elif not paused:
		var prior: Dictionary = memory.get(objective, {}).duplicate()
		if chasing and prior.get("target") != market.target["slot"]:
			prior = {"target": market.target["slot"]}
		var decision: Dictionary = result["decision"]
		var immediate := str(decision.get("milestone", "")).begins_with("survive.") \
			or bool(view.get("event_popup", {}).get("visible", false)) \
			or (bool(view.get("talk", {}).get("visible", false)) and goal == Picker.ROURKE)
		if not immediate:
			result["decision"] = ScratchChase.seek(view, market, prior, path, load_piece) if chasing \
				else SealedScratch.seek(view, market, prior, path, load_piece)
		result["memory"][objective] = prior
	return result


static func _advise_after_the_draw(view: Dictionary, memory: Dictionary, path: Dictionary, load_piece: Callable) -> Dictionary:
	var result := advise(view, memory, load_piece)
	var numbers: Dictionary = view.get(AfterTheDraw.ID, {})
	if numbers.is_empty() or not Picker.locked_goal(view.get("run", {})).is_empty():
		return result
	var paid := bool(numbers.get("paid", false))
	var pending := bool(numbers.get("pending", false))
	result["objective"] = AfterTheDraw.ID
	result["objective_complete"] = paid
	result["objective_progress"] = {
		"draw.rumors": bool(numbers.get("rumors", false)), "draw.tip": bool(numbers.get("tip", false)),
		"draw.handle": paid or pending or not str(numbers.get("number", "")).is_empty(),
		"draw.slip": paid or pending, "draw.paid": paid,
	}
	var decision: Dictionary = result["decision"]
	var popup: Dictionary = view.get("event_popup", {})
	var overlay: Dictionary = view.get("screen", {}).get("overlay_state", {})
	var unrelated_event: bool = bool(popup.get("visible", false)) and overlay.get("event_choice_popup_type") != "numbers_surface"
	if paid or (not unrelated_event and not str(decision.get("milestone", "")).begins_with("survive.")):
		result["decision"] = AfterTheDraw.decide(view, path)
	return result


static func advise(view: Dictionary, memory: Dictionary, load_piece: Callable = Callable(), preferred_goal: String = "") -> Dictionary:
	var next := memory.duplicate(true)
	var runs: Dictionary = next.get("brains", {})
	next["brains"] = runs
	var stops := {}
	var run: Dictionary = view.get("run", {})
	var cash := int(run.get("cash", view.get("status_hud", {}).get("bankroll", 0)))
	var nodes: Array = view.get("travel", {}).get("nodes", [])
	# Route predictions only affect scores when a visible fare might be unaffordable.
	if not bool(run.get("tutorial", false)) and nodes.any(func(node: Dictionary) -> bool: return int(node.get("cost", 0)) > cash):
		var gold_opening: Dictionary = runs.get(Picker.GOLD, {}).get("opening", {})
		var rourke_opening: Dictionary = runs.get(Picker.ROURKE, {}).get("opening", {})
		stops[Picker.GOLD] = Opening.choose_for_run(view, gold_opening)
		stops[Picker.ROURKE] = stops[Picker.GOLD] if gold_opening == rourke_opening \
			else Opening.choose_for_run(view, rourke_opening)
		stops[Picker.CREW] = Crew.choose_destination(view, runs.get(Picker.CREW, {}))
	var picked := Picker.evaluate(view, next, stops, preferred_goal)
	var goal := str(picked["goal"])
	next["goal"] = goal
	var decision := Decision.make("", "steady")
	var screen: Dictionary = view.get("screen", {})
	if screen.get("screen") not in ["START", "VICTORY", "FAILURE"] and not bool(screen.get("run_report_visible", false)) \
			and not bool(view.get("run", {}).get("terminal", false)):
		var previous_brain: Dictionary = runs.get(goal, {})
		var brain_memory: Dictionary = _sync_visible_progress(view, previous_brain, goal)
		var result := decide_for_goal(view, brain_memory, goal)
		runs[goal] = result["memory"]
		decision = result["decision"]
		if goal != Picker.FIRST_NIGHT:
			decision = _objective(view, decision, goal, stops, previous_brain, next, load_piece)
		_latch_crew(next, runs.get(Picker.CREW, {}), view.get("run", {}))
	return {"decision": decision, "memory": next, "goal": goal, "scores": picked["scores"]}


static func decide_for_goal(view: Dictionary, memory: Dictionary, goal: String) -> Dictionary:
	var acknowledgement := travel_acknowledgement(view)
	if not acknowledgement.is_empty():
		return {"decision": acknowledgement, "memory": memory.duplicate(true)}
	var public_view := view
	var restricted := bool(view.get("run", {}).get("cheats_disabled", false))
	if restricted:
		public_view = view.duplicate()
		var clickable: Dictionary = view.get("clickable", {}).duplicate()
		public_view["clickable"] = clickable
		var actions: Array = clickable.get("game_surface_actions", [])
		clickable["game_surface_actions"] = actions.filter(func(action: Dictionary) -> bool:
			return not _cheat_control(str(action.get("action", ""))))
	var result: Dictionary
	match goal:
		Picker.GOLD: result = Gold.advise(public_view, memory)
		Picker.ROURKE: result = Rourke.advise(public_view, memory)
		Picker.CREW: result = Crew.advise(public_view, memory)
		Picker.FIRST_NIGHT:
			if _first_night == null:
				_first_night = load("res://scripts/core/run_solver/first_night_brain.gd")
			result = _first_night.advise(public_view, memory)
		_: result = {"decision": Decision.make("", "steady"), "memory": memory.duplicate(true)}
	var decision: Dictionary = result["decision"]
	if restricted and (Decision.intent_of(decision) in ["peek", "lookaway", "count_cards"] \
			or _cheat_control(Decision.command_of(decision).get_slice(" ", 1))):
		result["decision"] = Decision.make("", "steady")
	return result


static func travel_acknowledgement(view: Dictionary) -> Dictionary:
	var talk: Dictionary = view.get("talk", {})
	if not bool(talk.get("visible", false)) or not bool(talk.get("render_valid", false)) \
			or not bool(talk.get("body_complete", false)):
		return {}
	var choices: Array = view.get("clickable", {}).get("talk_choices", [])
	if choices.size() == 1 and choices[0].get("id") == "acknowledge" and bool(choices[0].get("enabled", false)):
		return Context.from_command(view, "click_choice acknowledge")
	return {}


static func _cheat_control(action: String) -> bool:
	return action.begins_with("blackjack_count") or action in [
		"blackjack_peek", "blackjack_distraction", "blackjack_lookaway", "pull_tab_detector_scan",
		"coin_pusher_nudge", "surface_cheat",
	]


static func _objective(view: Dictionary, decision: Dictionary, goal: String, stops: Dictionary, previous_brain: Dictionary, memory: Dictionary, load_piece: Callable) -> Dictionary:
	var game: Dictionary = view.get("game", {})
	var popup: Dictionary = view.get("event_popup", {})
	var talk: Dictionary = view.get("talk", {})
	var modal := bool(popup.get("visible", false)) or bool(talk.get("visible", false))
	var command := Decision.command_of(decision)
	var crew_prompt: Dictionary = view.get("crew_prompt", {})
	if goal == Picker.CREW and not crew_prompt.is_empty() and not bool(popup.get("visible", false)) \
			and (not modal or talk.get("event_id") in ["heist_live_table", "crew_planning_table"]):
		var milestone := "crew." + str(crew_prompt["kind"])
		return _remember_objective(memory, Decision.make("", "crew_prompt", "", {"label": crew_prompt["label"]}, milestone), goal)
	if goal == Picker.ROURKE:
		var showdown := _rourke_step(view, decision)
		if not showdown.is_empty():
			return _remember_objective(memory, showdown, goal)
	if goal == Picker.GOLD and not _in_hand(game) and not bool(popup.get("visible", false)):
		var claim := _gold_claim_step(view)
		if not claim.is_empty():
			return _remember_objective(memory, claim, goal)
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
		if int(run.get("drunk", 0)) >= SOBER_UP_AT:
			survival = Decision.make("", "sober_up", "", {"place": place}, "survive.drunk")
		elif heat >= 70 and goal != Picker.ROURKE:
			survival = Decision.make("", "cool_off", "", {"place": place}, "survive.heat")
		elif cash == 0 and int(run.get("grand_casino_chips", 0)) < 5:
			var sell := _best_sale(view)
			survival = Decision.make("", "raise_cash", "", {"place": place}, "survive.broke") if sell.is_empty() else \
				Decision.make("", "sell_item", str(sell.get("id", "")), {"item": Context.place_name(sell), "place": "Sal's Pawn Shop"}, "survive.broke")
		if not survival.is_empty():
			return _remember_objective(memory, survival, goal)
		if Decision.intent_of(decision) == "play_game" and not str(environment.get("archetype_id", "")).begins_with("grand_casino"):
			decision = _prefer_equipped_game(view, decision, goal, heat, load_piece)
		var travel_intent := Decision.intent_of(decision) == "travel_to"
		var opens_map: bool = decision.get("target") == "travel:leave" or command.begins_with("click_object travel:leave") \
			or (command.begins_with("click_button") and Opening.button(view, ["Open Map", "Leave: Open Map"]) == command)
		if opens_map and not view.has("travel") and load_piece.is_valid():
			view = view.merged({"travel": load_piece.call("travel")})
		if opens_map and not view.get("travel", {}).get("nodes", []).is_empty():
			var stop: Dictionary = stops.get(goal, {})
			if not stops.has(goal):
				stop = Crew.choose_destination(view, previous_brain) if goal == Picker.CREW \
					else Opening.choose_for_run(view, previous_brain.get("opening", {}))
			if not stop.is_empty():
				decision = Decision.make("", "travel_to", str(stop.get("id", "")), {"place": Context.place_name(stop)}, str(decision.get("milestone", "")))
				travel_intent = true
		if travel_intent and heat >= 30 and decision.get("target") in ["grand_casino", "travel:grand_casino"]:
			for item: Dictionary in view.get("inventory", {}).get("carried", view.get("inventory", {}).get("items", [])):
				if bool(item.get("sweep_sensitive", false)) or bool(item.get("contraband", false)):
					return _remember_objective(memory, Decision.make("", "stash_item", str(item.get("id", "")),
						{"item": Context.place_name(item), "place": place}, "survive.heat"), goal)
	if command.is_empty() and Decision.is_housekeeping(decision):
		decision = Decision.make("", "steady")
	return _remember_objective(memory, _annotate(view, decision, goal), goal)


static func _gold_claim_step(view: Dictionary) -> Dictionary:
	var card: Dictionary = view.get("card_progress", {})
	if not bool(card.get("players_card_ready_to_claim", false)):
		return {}
	var milestone := "gold." + str(card.get("players_card_next_tier", ""))
	var talk: Dictionary = view.get("talk", {})
	var choice: Dictionary = view.get("cage_claim_choice", {})
	if choice.is_empty() and bool(talk.get("visible", false)) and talk.get("event_id") not in [
		"dialogue:linda_cage_services", "dialogue:linda_gold_review",
	]:
		return {}
	var at_cage: bool = view.get("environment", {}).get("archetype_id") == "grand_casino_cage"
	if int(card.get("grand_casino_atm_debt", 0)) > 0 and at_cage and not bool(talk.get("visible", false)):
		return Decision.make("", "pay_cage_marker", "casino_fixture:cage_atm", {}, milestone)
	if not bool(card.get("players_card_can_claim", false)):
		return {}
	if not at_cage:
		return Decision.make("", "travel_to", "travel:grand_casino_cage", {"place": "Grand Casino Cage"}, milestone)
	if not choice.is_empty():
		var id := str(choice["id"])
		return Decision.make("click_choice " + id, "choose", id, {"label": choice["label"]}, milestone)
	return Decision.make("", "claim_card", "casino_fixture:cage_counter", {}, milestone)


static func _rourke_step(view: Dictionary, decision: Dictionary) -> Dictionary:
	var run: Dictionary = view.get("run", {})
	if bool(run.get("showdown_pending", false)) and not bool(run.get("showdown_active", false)):
		return Decision.make("", "answer_rourke", "event:the_house_calls", {}, "rourke.answer")
	if not bool(run.get("showdown_active", false)):
		return {}
	var step := str(run.get("showdown_step", ""))
	if step == "duel":
		return Decision.make("", "win_duel", "", {}, "rourke.duel")
	var intent := str({"walk": "rourke_walk", "pat_down": "rourke_search",
		"interrogation": "rourke_interrogation"}.get(step, ""))
	if intent.is_empty():
		return {}
	if view.get("event_popup", {}).get("event_id") == "the_house_calls" \
			and Decision.intent_of(decision) == "choose":
		return decision.merged({"milestone": "rourke.prep"}, true)
	return Decision.make("", intent, "", {}, "rourke.prep")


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
	elif goal == Picker.CREW and intent == "travel_to" and run.get("crew_heist_status") == "getaway":
		milestone = "crew.getaway"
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
	if int(crew.get("stage", 0)) >= Crew.Working.Stage.LIVE or bool(run.get("crew_cart_complete", false)):
		done["crew_cart"] = true
	ball["done"] = done
	memory["crystal_ball"] = ball


static func _sync_visible_progress(view: Dictionary, memory: Dictionary, goal: String) -> Dictionary:
	var result := memory.duplicate()
	var run: Dictionary = view.get("run", {})
	if bool(run.get("tutorial_invited", false)):
		var opening: Dictionary = memory.get("opening", {}).duplicate()
		opening["accepted_grand_invitation"] = true
		result["opening"] = opening
	if goal != Picker.CREW:
		return result
	if bool(run.get("bishop_met", false)):
		result["bishop_recruited"] = true
		var contacts: Array = run.get("crew_contacts", []).duplicate()
		contacts.erase("bishop")
		result["recruited_members"] = contacts
	var stage := int(result.get("stage", Crew.Working.Stage.AUDIT))
	result["camera_windows"] = maxi(int(result.get("camera_windows", 0)), int(run.get("crew_camera_windows", 0)))
	if bool(run.get("crew_camera_active", false)) and stage <= Crew.Working.Stage.CAMERA_WINDOW:
		stage = Crew.Working.Stage.CAMERA_WINDOW
	elif run.has("crew_camera_active") and stage == Crew.Working.Stage.CAMERA_WINDOW:
		stage = Crew.Working.Stage.ACCESS
	if int(run.get("crew_reputation", 0)) >= Crew.Working.INNER_CIRCLE_STANDING \
			and stage == Crew.Working.Stage.ACCESS:
		stage = Crew.Working.Stage.PLAN
	var phase := str(run.get("crew_heist_status", ""))
	match phase:
		"getaway": stage = Crew.Working.Stage.GETAWAY
		"play", "interview": stage = maxi(stage, Crew.Working.Stage.LIVE)
		"setup", "locked":
			var setup_stage := Crew.Working.Stage.CART if bool(run.get("crew_schedule_complete", false)) else Crew.Working.Stage.SCHEDULE
			stage = maxi(stage, setup_stage)
	if bool(run.get("audit_read", false)):
		stage = maxi(stage, Crew.Working.Stage.ACCESS)
	result["stage"] = stage
	return result


static func _prefer_equipped_game(view: Dictionary, current: Dictionary, goal: String, heat: int, load_piece: Callable) -> Dictionary:
	var items: Array = view.get("inventory", {}).get("carried", [])
	if items.is_empty() or goal == Picker.CREW:
		return current
	if not view.has("equipment") and load_piece.is_valid():
		view = view.merged({"equipment": load_piece.call("equipment")})
	var initial := str(current.get("target", "")).trim_prefix("game:")
	var best := current
	var best_score := _gear_score(view, items, initial, goal, heat)
	for row: Dictionary in view.get("clickable", {}).get("canvas_objects", []):
		var id := str(row.get("semantic_id", ""))
		if not id.begins_with("game:") or not bool(row.get("enabled", false)):
			continue
		var score := _gear_score(view, items, id.trim_prefix("game:"), goal, heat)
		if score > best_score:
			best_score = score
			best = Decision.make("", "play_game", id, {
				"game": str(row.get("label", "")),
				"place": Context.place_name(view.get("environment", {})),
			})
	return best


static func _gear_score(view: Dictionary, items: Array, game: String, goal: String, heat: int) -> int:
	var family := str({"slot": "slots", "roulette": "wheel", "bar_dice": "dice"}.get(game, game))
	var totals: Dictionary = view.get("equipment", {}).get(family, {})
	if not totals.is_empty():
		var choose_cheat := goal == Picker.ROURKE and not bool(view.get("run", {}).get("cheats_disabled", false))
		var field := "cheat_win_chance" if choose_cheat else "legal_win_chance"
		var heat_cost := int(totals.get("cheat_heat_delta", 0)) if choose_cheat and heat >= 70 else 0
		return int(totals.get(field, 0)) - heat_cost
	var score := 0
	for item: Dictionary in items:
		var effect: Dictionary = item.get("game_effects", {}).get(family, {})
		score += int(effect.get("win_chance", 0)) + int(effect.get("legal_win_chance", 0))
		if goal == Picker.ROURKE and heat >= 70:
			score -= int(effect.get("cheat_heat_delta", 0))
	return score
