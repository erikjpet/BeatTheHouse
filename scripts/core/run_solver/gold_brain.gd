extends RefCounted

const Memory := preload("res://scripts/core/run_solver/policy_memory.gd")
const Decision := preload("res://scripts/core/run_solver/decision.gd")
const DecisionContext := preload("res://scripts/core/run_solver/decision_context.gd")
const OpeningPolicy := preload("res://scripts/core/run_solver/opening_policy.gd")


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	var decision := DecisionContext.from_command(view, working._ending_command(view.duplicate(true)))
	return {"decision": decision, "memory": Memory.capture(working)}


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
	const BlackjackPolicy := preload("res://scripts/core/run_solver/blackjack_policy.gd")
	const RouteProgression := preload("res://scripts/core/run_solver/route_progression.gd")
	const RESERVE_RECOVERY := "reserve_recovery"

	var route := RoutePolicy.new()
	var progression := RouteProgression.new()
	var opening := OpeningPolicy.new()
	var selected_route := ""
	var active_policy := "balanced"
	var route_signature: Array[String] = []


	func _configure_progression(id: String) -> void:
		progression.configure(_target_ending(), id)
		if id == RESERVE_RECOVERY:
			active_policy = "baseline"


	func _ending_command(view: Dictionary) -> String:
		var archetype := str(view.get("environment", {}).get("archetype_id", ""))
		if archetype.begins_with("grand_casino"):
			var next := Decision.command_of(progression.decide_gold(view, Decision.command_of(route.decide(view))))
			if not next.is_empty():
				return next
			_maybe_switch_to_reserve(view)
			return Decision.command_of(BlackjackPolicy.decide(view, _play_policy(view)))
		var interruption := Decision.command_of(BlackjackPolicy.decide(view, active_policy))
		if not interruption.is_empty():
			return interruption
		return Decision.command_of(opening.decide(view))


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
