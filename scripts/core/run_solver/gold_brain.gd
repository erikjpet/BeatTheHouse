extends RefCounted

const Memory := preload("res://scripts/core/run_solver/policy_memory.gd")
const Decision := preload("res://scripts/core/run_solver/decision.gd")
const DecisionContext := preload("res://scripts/core/run_solver/decision_context.gd")
const OpeningPolicy := preload("res://scripts/core/run_solver/opening_policy.gd")


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var at_grand := str(view.get("environment", {}).get("archetype_id", "")).begins_with("grand_casino")
	var working := Working.new(at_grand)
	Memory.restore(working, memory)
	var input := view
	var game: Dictionary = view.get("game", {})
	if game.get("game_id") == "blackjack" and not bool(game.get("boss_duel_active", false)):
		input = view.duplicate()
		input["game"] = game.duplicate()
	var decision := DecisionContext.from_command(view, working._ending_command(input))
	var next := Memory.capture(working)
	if not at_grand:
		# The opening cannot change these policies. Keep saved Grand Casino progress for reentry.
		for key in ["route", "poker_recovery", "progression"]:
			if memory.has(key):
				next[key] = memory[key].duplicate(true)
	return {"decision": decision, "memory": next}


static func choose_destination(view: Dictionary, memory: Dictionary) -> Dictionary:
	return OpeningPolicy.choose_for_run(view, memory.get("opening", {}))


static func record_input(view: Dictionary, memory: Dictionary, command: String) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	working._record_ending_input(command, view)
	return Memory.capture(working)


static func configure(memory: Dictionary, route: String) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	working._configure_progression(route)
	return Memory.capture(working)


static func room_recovered(memory: Dictionary) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	working._ending_room_recovered()
	return Memory.capture(working)


static func play_policy(view: Dictionary, memory: Dictionary) -> String:
	var working := Working.new()
	Memory.restore(working, memory)
	return working._play_policy(view)


class Working extends RefCounted:
	const RoutePolicy := preload("res://scripts/core/run_solver/gold_route_policy.gd")
	const PokerRecovery := preload("res://scripts/core/run_solver/gold_video_poker_recovery.gd")
	const BlackjackPolicy := preload("res://scripts/core/run_solver/blackjack_policy.gd")
	const RouteProgression := preload("res://scripts/core/run_solver/route_progression.gd")
	const RESERVE_RECOVERY := "reserve_recovery"

	const OPENING_GEAR_PRICE_CEILINGS := {
		"lucky_keychain": 14, "cashout_envelope": 24, "creased_luck_card": 16,
		"roadside_map": 11, "lucky_bar_napkin": 15, "ledger_pencil": 20,
		"instant_coffee": 9, "payment_calendar": 22, "pawn_receipt_sleeve": 28,
	}
	const OPENING_CASH_RESERVE := 60
	const OPENING_GEAR_LIMIT := 2
	const CAGE_GEAR_PRICE_CEILINGS := {
		"Lucky Keychain": 13, "Cashout Envelope": 12, "Lucky Bar Napkin": 7,
		"Payment Calendar": 15, "Instant Coffee": 8, "Roadside Map": 17,
	}
	const BRONZE_LOSS_PROTECTION := ["Lucky Keychain", "Cashout Envelope", "Lucky Bar Napkin", "Payment Calendar"]
	const CAGE_CHIP_RESERVE := 25

	var route: RoutePolicy
	var poker_recovery: PokerRecovery
	var progression: RouteProgression
	var opening := OpeningPolicy.new()
	var selected_route := ""
	var active_policy := "balanced"
	var route_signature: Array[String] = []
	var opening_gear_attempts: Dictionary = {}
	var opening_gear_bought: Dictionary = {}
	var settlement_inputs := 0
	var next_settlement_frame := 0


	func _init(include_grand: bool = true) -> void:
		if include_grand:
			route = RoutePolicy.new()
			poker_recovery = PokerRecovery.new()
			progression = RouteProgression.new()


	func _configure_progression(id: String) -> void:
		progression.configure(_target_ending(), id)
		if id == RESERVE_RECOVERY:
			active_policy = "baseline"


	func _ending_command(view: Dictionary) -> String:
		var game: Dictionary = view.get("game", {})
		if game.get("game_id") == "blackjack" and not bool(game.get("boss_duel_active", false)):
			if game.get("phase") == "betting":
				settlement_inputs = 0
				next_settlement_frame = 0
			game["settlement_inputs"] = settlement_inputs
			game["settlement_wait"] = int(game.get("settlement_frame", next_settlement_frame)) < next_settlement_frame
		var archetype := str(view.get("environment", {}).get("archetype_id", ""))
		if archetype.begins_with("grand_casino"):
			var fallback := route._decide_command(view)
			if archetype == "grand_casino_cage":
				var gear := _cage_gear(view)
				if not gear.is_empty():
					return gear
			if selected_route == "target_stakes":
				var poker := poker_recovery._decide_command(view, route, fallback)
				if not poker.is_empty():
					return poker
			var next := progression._decide_gold_command(view, fallback)
			if not next.is_empty():
				return next
			_maybe_switch_to_reserve(view)
			return BlackjackPolicy._decide_command(view, _play_policy(view))
		var interruption := BlackjackPolicy._decide_command(view, active_policy)
		if not interruption.is_empty():
			return interruption
		var purchase := _opening_gear(view)
		return purchase if not purchase.is_empty() else opening._decide_command(view)


	func _opening_gear(view: Dictionary) -> String:
		var screen: Dictionary = view.get("screen", {})
		if selected_route != "target_stakes" or opening_gear_bought.size() >= OPENING_GEAR_LIMIT \
				or screen.get("screen") not in ["ENVIRONMENT", "RESULT"] \
				or bool(screen.get("world_map_overlay_visible", false)) or bool(screen.get("travel_transition_active", false)) \
				or bool(view.get("talk", {}).get("visible", false)) or bool(view.get("event_popup", {}).get("visible", false)):
			return ""
		var hud: Dictionary = view.get("status_hud", {})
		if not bool(hud.get("bankroll_rendered", false)):
			return ""
		var cash := int(hud.get("bankroll", 0))
		for item: String in OPENING_GEAR_PRICE_CEILINGS:
			if opening_gear_bought.has(item) or int(opening_gear_attempts.get(item, 0)) >= 3 \
					or cash - int(OPENING_GEAR_PRICE_CEILINGS[item]) < OPENING_CASH_RESERVE:
				continue
			var id := "item:" + item
			if OpeningPolicy._rendered_object(view, id).is_empty() and view.get("spatial", {}).get("selected_object_id") != id:
				continue
			var command := opening.room_object(view, id, ["Buy", "Pick Up"])
			if command.is_empty():
				continue
			opening_gear_attempts[item] = int(opening_gear_attempts.get(item, 0)) + 1
			return command
		return ""


	func _cage_gear(view: Dictionary) -> String:
		var screen: Dictionary = view.get("screen", {})
		var progress: Dictionary = view.get("gold_progress", {})
		var reached_goal := int(progress.get("net_remaining", 1)) == 0 and int(progress.get("hands_remaining", 1)) == 0
		var starting_bronze := route.tier_index == 0 and int(progress.get("settled_hands", -1)) == 0
		# Buy loss protection at the first buy-in. Revisit the shop between tier milestones.
		if selected_route != "target_stakes" or opening_gear_bought.size() >= OPENING_GEAR_LIMIT \
				or route.tier_index >= 2 or int(progress.get("marker_balance", 0)) > 0 \
				or (not starting_bronze and not reached_goal and not bool(progress.get("claim_ready", false))) \
				or screen.get("screen") not in ["ENVIRONMENT", "RESULT"] \
				or bool(screen.get("world_map_overlay_visible", false)) or bool(screen.get("travel_transition_active", false)) \
				or bool(view.get("talk", {}).get("visible", false)) or bool(view.get("event_popup", {}).get("visible", false)):
			return ""
		var hud: Dictionary = view.get("status_hud", {})
		if not bool(hud.get("chips_rendered", false)):
			return ""
		var chips := int(hud.get("chips", 0))
		for label: String in CAGE_GEAR_PRICE_CEILINGS:
			if starting_bronze and label not in BRONZE_LOSS_PROTECTION:
				continue
			if chips - int(CAGE_GEAR_PRICE_CEILINGS[label]) < CAGE_CHIP_RESERVE:
				continue
			for item: Dictionary in view.get("clickable", {}).get("canvas_objects", []):
				var id := str(item.get("semantic_id", ""))
				if not id.begins_with("cage_gift_item:") or item.get("label") != label or not bool(item.get("enabled", false)) \
						or opening_gear_bought.has(id) or int(opening_gear_attempts.get(id, 0)) >= 3:
					continue
				opening_gear_attempts[id] = int(opening_gear_attempts.get(id, 0)) + 1
				return opening.room_object(view, id, ["Buy"])
		return ""


	func _play_policy(view: Dictionary) -> String:
		if selected_route == RESERVE_RECOVERY and active_policy == "risk_aware" \
				and view.get("gold_progress", {}).get("tier") == "gold":
			return RESERVE_RECOVERY
		return active_policy


	func _maybe_switch_to_reserve(view: Dictionary) -> void:
		if selected_route != RESERVE_RECOVERY or active_policy != "baseline":
			return
		var game: Dictionary = view.get("game", {})
		var progress: Dictionary = view.get("gold_progress", {})
		if game.get("game_id") != "blackjack" or game.get("phase") != "betting" \
				or bool(game.get("boss_duel_active", false)) or bool(progress.get("awaiting_settlement", false)):
			return
		if int(progress.get("consecutive_losses", 0)) >= 2 and int(progress.get("segment_net", 0)) < 0:
			active_policy = "risk_aware"
			route_signature.append("gold_policy:reserve_after_drawdown")


	func _record_ending_input(command: String, view: Dictionary) -> void:
		var game: Dictionary = view.get("game", {})
		if command.begins_with("click_action blackjack_settle ") or (command.begins_with("click_action blackjack_stand ") \
				and game.get("blackjack_presentation") == "dealer_procedure"):
			settlement_inputs += 1
			next_settlement_frame = int(game.get("settlement_frame", 0)) + 48
		elif command == OpeningPolicy.surface_action(view, ["surface_back", "leave_game"]) \
				and game.get("blackjack_presentation") == "dealer_procedure":
			next_settlement_frame = int(game.get("settlement_frame", 0)) + 180
		var selected := str(view.get("spatial", {}).get("selected_object_id", ""))
		var item := selected.trim_prefix("item:")
		if (selected != item or item.begins_with("cage_gift_item:")) and opening_gear_attempts.has(item) \
				and (command.begins_with("click_action room ") or command == "click_object " + selected + " double"):
			if not opening_gear_bought.has(item):
				var item_label := str(OpeningPolicy._rendered_object(view, selected).get("label", ""))
				poker_recovery.record_gear(item, item_label)
			opening_gear_bought[item] = true
			if item.begins_with("cage_gift_item:"):
				route.recheck_after_room_recovery()
		poker_recovery.record_input(command, view)
		if command.begins_with("click_action video_poker_draw ") or command.begins_with("click_action video_poker_double_pick "):
			route.settled_hands += 1
		route.record_input(command, view)
		progression.record_input(command, view)


	func _ending_room_recovered() -> void:
		route.recheck_after_room_recovery()


	func _ending_stop_reason(view: Dictionary) -> String:
		if bool(view.get("game", {}).get("boss_duel_active", false)):
			return "the showdown superseded Gold Players Card eligibility"
		return route.blocked_reason


	func _target_ending() -> String:
		return "gold_card"
