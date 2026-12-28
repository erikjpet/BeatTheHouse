extends RefCounted

# Offline seed search. Use the same travel choices, settlement and report as a
# new profile. This host never enters the tree or loads the player's saves.
const Travel := preload("res://scripts/ui/foundation_travel_view_model.gd")
const Rooms := preload("res://scripts/ui/rooms/environment_interaction_controller.gd")
const Opening := preload("res://scripts/core/run_solver/opening_policy.gd")

var library: ContentLibrary
var generator: RunGenerator
var run := RunState.new()
var host := FoundationMain.new()
var steps: Array[Dictionary] = []
var error := ""
var opening_profile := ""


func _init(content: ContentLibrary, seed_text: String) -> void:
	library = content
	generator = RunGenerator.new(library)
	host.library = library
	host.generator = generator
	host.run_state = run
	host.FoundationTravelViewModelScript = Travel
	host.EnvironmentInteractionControllerScript = Rooms
	run.start_new(seed_text, {"modifiers": MetaCollectionService.new().normal_run_start_modifiers()})
	MetaCollectionService.TicketCollection.Trade.choose_favorite(run, [], library.scratch_ticket_types)
	run.begin_act(1)
	generator.next_environment(run)
	record("Start run", "Fresh profile · Seed " + seed_text)


func record(action: String, detail: String = "", extra: Dictionary = {}) -> void:
	var step := {
		"action": action, "detail": detail, "time": run.game_clock_minutes,
		"location": run.current_environment.get("display_name", ""),
		"room": run.current_environment.get("archetype_id", ""),
		"cash": run.bankroll, "chips": run.grand_casino_chips, "heat": run.suspicion_level(),
	}
	if not extra.is_empty():
		step["data"] = extra.duplicate(true)
	steps.append(step)
	if OS.has_environment("BTH_SOLVER_PROGRESS"):
		print("BTH_ACTION ", Time.get_ticks_msec(), " ", run.seed_text, "  ", action, "  ", detail)


func opening(profile: String, solver: RefCounted) -> String:
	opening_profile = profile
	var policy := Opening.new()
	policy.opening_profile = profile
	for hop in 16:
		var current := run.current_world_node_id()
		if current == "grand_casino":
			return ""
		policy.visits[current] = int(policy.visits.get(current, 0)) + 1
		policy.last_node = current
		if solver.has_method("prepare_stop"):
			var problem: String = solver.prepare_stop(self)
			if not problem.is_empty():
				return problem
		if not run.narrative_flags.get("grand_casino_invite", false) and "grand_casino_invite" in run.current_environment.get("event_ids", []):
			var invite := EventModule.new()
			invite.setup(library.event("grand_casino_invite"), library)
			var result := invite.resolve(run, run.current_environment, "accept_invite")
			if not result.ok:
				return result.message
			record("Take the invitation", result.message, {"choice": "accept_invite"})
		var nodes := []
		var targets := host._travel_target_ids()
		for id in targets:
			var option := host._travel_choice(id, targets)
			if option.get("enabled", false) and int(option.get("cost", 0)) < run.bankroll:
				option["archetype_id"] = WorldMap.node_metadata_by_id(run.world_map, id).get("archetype_id", id)
				nodes.append(option)
		var choice := policy.choose_destination(nodes, run.bankroll)
		if choice.is_empty():
			return "No affordable open destination from " + current
		if not travel(choice.id):
			return error
	return "Could not reach the Grand in 16 stops"


func travel(target: String) -> bool:
	var choice := Rooms.casino_room_door_travel_choice(host, target)
	if choice.is_empty():
		choice = host._travel_choice(target)
	if not choice.get("enabled", false) or choice.get("high_limit_buy_in", false):
		error = "Closed route to %s. %s" % [target, choice.get("disabled_reason", "")]
		return false
	var local := bool(choice.get("local_casino_room", false))
	var origin := RunState.environment_context_snapshot(run.current_environment)
	var route: Dictionary = choice.route.duplicate(true)
	var risk := {} if local else run.travel_route_risk(route, target)
	var heat := run.begin_travel_suspicion_decay(route, target)
	var status := run.travel_route_status(route)
	var minutes := int(choice.travel_minutes)
	route["travel_minutes"] = minutes
	route["departed_game_clock_minutes"] = run.game_clock_minutes
	run.current_environment["departed_game_clock_minutes"] = run.game_clock_minutes
	if not run.advance_game_clock_minutes(minutes).ok:
		error = "Could not advance clock to " + target
		return false
	route["arrived_game_clock_minutes"] = run.game_clock_minutes
	var installed := generator.enter_grand_casino_room_result_with_caller_rollback(run, target) if local \
		else generator.travel_environment_result_with_caller_rollback(run, target, true)
	if not installed.ok:
		error = "Travel to %s failed. %s" % [target, installed.errors]
		return false
	var terminal_delivery := false
	if run.delivery_has_active_run():
		var delivery := run.delivery_resolve_travel_arrival(route, risk)
		if not delivery.is_empty() and not delivery.ok:
			error = delivery.message
			return false
		terminal_delivery = run.is_terminal() and delivery.get("ok", false)
	if not local:
		run.advance_numbers_past_post_travel_actions(minutes)
	run.clear_closing_time_state()
	var decay := run.finish_travel_suspicion_decay(heat)
	var name := str(run.current_environment.display_name)
	var result := Travel.travel_result(target, name, route, origin, run.current_environment,
		decay, risk, status, run.game_clock_minutes, run.drunk_level)
	if not local:
		run.crew_rook_finish_ride()
	run.consume_grand_casino_entry_cue()
	result["defer_bankroll_zero_failure"] = true
	# A getaway can finish during delivery. The normal host also skips
	# applying a non-terminal fare once the ending has settled.
	if not GameModule.apply_result(run, result).ok and not terminal_delivery:
		error = "Could not settle travel to " + target
		return false
	run.evaluate_immediate_terminal_state(false)
	record("Travel to " + name, result.message, {"destination": target, "fare": result.route_cost})
	if run.is_terminal() and not terminal_delivery:
		error = "Run ended en route to " + target
		return false
	return true
