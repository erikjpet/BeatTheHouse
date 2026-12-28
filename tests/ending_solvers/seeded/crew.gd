extends RefCounted

const GRAND := "grand_casino"
const CAGE := "grand_casino_cage"
const CLUB := "small_underground_casino"
const LIVE_TABLE := "heist_live_table"
const PLANNING_TABLE := "crew_planning_table"
const LIVE_CHOICES := ["go_hold", "distraction_sit", "exit_dock"]
const STAKE := 8

var path
var run: RunState
var error := ""
var early_contacts := false
var defer_loan := false


func prepare_stop(route) -> String:
	path = route
	run = path.run
	# A loan introduces Rook and extra Crew into the club. A crowded room
	# can reject entry, so on the final attempt borrow in the casino instead.
	defer_loan = path.opening_profile == "reserve_first"
	if not defer_loan and run.crew_reputation() == 0:
		_try_loan()
	if not _recruit():
		return error
	# Revealing the Grand and the Punchline can push earlier stops off the
	# map. On a retry, use the Crew marker to revisit the alley first.
	if path.opening_profile == "lounge_first" and not early_contacts \
			and run.current_world_node_id() == "kitty_cat_lounge" and run.crew_reputation() > 0:
		early_contacts = true
		if not _revisit_alley():
			return error
	return ""


func _try_loan() -> void:
	if "the_crew" not in run.current_environment.get("lender_hooks", []):
		return
	var service := RunActionService.new()
	service.setup(path.library, run)
	var loan := service.use_hook("lender", "the_crew")
	if loan.ok:
		path.record("Take the Crew loan", loan.message, {"lender": "the_crew", "reputation": run.crew_reputation()})


func _revisit_alley() -> bool:
	var visited := ["kitty_cat_lounge", "delta_queen", "beach"]
	for hop in 4:
		var targets: Array = path.host._travel_target_ids()
		var best := ""
		var shortest := 1000
		for id in targets:
			if id in visited:
				continue
			var choice: Dictionary = path.host._travel_choice(id, targets)
			if not choice.get("enabled", false):
				continue
			var route := WorldMap.path_between(run.world_map, id, "back_alley")
			var cost := route.size() * 100 + int(choice.cost)
			if not route.is_empty() and cost < shortest:
				shortest = cost
				best = id
		if best.is_empty():
			break
		visited.append(best)
		if not _travel(best) or not _recruit():
			return false
		if best == "back_alley":
			break
	return true


func solve(route) -> String:
	path = route
	run = path.run
	# Both events are required on the main floor even outside Audit Night.
	if not _choose("scenario_audit_roster", "read_the_shift"):
		return error
	for choice in ["wait_for_bishop", "work_with_bishop"]:
		if not _choose("recruitment_bishop", choice):
			return error
	if not _reach_table():
		return error
	for choice in ["lock_the_count", "count_schedule"]:
		if not _choose(PLANNING_TABLE, choice):
			return error
	# Some scenarios refuse to reopen the public floor after recruitment.
	# The generator rolls a refused transition back. Use the Back Room's
	# map exit only when the live room manifest offers it.
	if not _layer("casino"):
		if not path.Rooms._room_has_authorized_exit(run.current_environment):
			return error
		error = ""
	if not _travel(GRAND) or not _travel(CAGE):
		return error
	var watch := run.delivery_apply_physical_action("wait", "solver:count:schedule")
	if not watch.ok:
		return str(watch.message)
	path.record("Hold Sightline", watch.message, {"verb": "wait"})
	if not _travel(GRAND):
		return error
	var handoff := run.delivery_complete_handoff(GRAND, path.library)
	if not handoff.ok:
		return str(handoff.message)
	path.record("Hand over the swap cart", handoff.message, {"verb": "handoff"})
	for choice in LIVE_CHOICES:
		if not _choose(LIVE_TABLE, choice) or not _hand():
			return error
	if not _choose(LIVE_TABLE, "begin_getaway"):
		return error
	if not _travel("delta_queen"):
		return error
	return ""


func _travel(stop: String) -> bool:
	if not path.travel(stop):
		error = "Crew could not reach " + stop
		return false
	return true


func _layer(id: String, turn := true) -> bool:
	var entry: Dictionary = path.generator.enter_environment_layer(run, id, turn)
	if not entry.ok:
		error = str(entry.get("message", "Cannot enter the " + id))
		return false
	path.record("Enter " + id.capitalize(), entry.message, {"layer": id})
	return true


func _choose(id: String, choice: String) -> bool:
	var event := EventModule.new()
	event.setup(path.library.event(id), path.library)
	# A failed attempt discards the whole candidate, so no per-event backup is needed.
	var result := event.resolve(run, run.current_environment, choice, true)
	if not result.ok:
		error = "%s / %s: %s" % [id, choice, result.message]
		return false
	path.record(choice.capitalize(), result.message, {"event": id, "choice": choice, "reputation": run.crew_reputation()})
	return true


func _recruit() -> bool:
	for member in ["knuckles", "mags", "lucky", "switch", "velvet"]:
		var id := "recruitment_" + str(member)
		if id in run.current_environment.event_ids and run.crew_rank("crew_" + str(member)) in ["stranger", "marker"]:
			if not _choose(id, "work_with_" + str(member)):
				return false
	return true


func _visit_contacts() -> bool:
	# Plan from each recruit's seeded placement. A marker only earns the
	# remaining trust to associate. The Punchline's arrival heat costs 3.
	var contacts := {}
	for member in ["knuckles", "mags", "lucky", "switch", "velvet"]:
		var id := "crew_" + str(member)
		var remaining := CrewStateModel.rank_threshold("associate") - run.crew_trust(id)
		if remaining <= 0:
			continue
		var definition := CrewRecruitmentModel.member_definition(id)
		var target := CrewRecruitmentModel.fallback_node_id(run, definition)
		if CrewRecruitmentModel.primary_available(run, definition):
			target = definition.primary.archetype_ids[0]
		elif member == "velvet" and run.seeded_scenario_definition_for_node(target).get("id", "") not in definition.fallback.scenario_ids:
			continue
		contacts[target] = int(contacts.get(target, 0)) + remaining
	var on_site := int(contacts.get(CLUB, 0))
	contacts.erase(CLUB)
	var visited := [GRAND, CLUB, "grand_casino_high_limit", "grand_casino_back_room", CAGE, "delta_queen"]
	for hop in 5:
		if run.crew_reputation() + on_site >= CrewStateModel.rank_threshold("inner_circle") + 3:
			break
		var targets: Array = path.host._travel_target_ids()
		var next := ""
		var best := -1000
		for id in targets:
			if id in visited:
				continue
			var option: Dictionary = path.host._travel_choice(id, targets)
			if not option.get("enabled", false):
				continue
			var score := int(contacts.get(id, 0)) * 100 - int(option.cost)
			if not contacts.has(id):
				# The map can hide a contact behind a nearby stop.
				for nearby in WorldMap.neighbor_ids(run.world_map, id):
					score += int(contacts.get(nearby, 0))
			if score > best:
				next = id
				best = score
		if next.is_empty():
			break
		visited.append(next)
		contacts.erase(next)
		if not _travel(next) or not _recruit():
			return false
	if not path.host._travel_choice(CLUB).get("enabled", false) and run.current_world_node_id() != GRAND:
		return _travel(GRAND)
	return true


func _reach_table() -> bool:
	if not defer_loan and not _visit_contacts():
		return false
	if not _travel(CLUB) or not _recruit():
		return false
	if run.current_environment.current_layer_id == "club":
		if not _choose("side_door", "punchline_password") or not _layer("casino", false):
			return false
	if not _recruit():
		return false
	if defer_loan and not run.crew_heist_planning_status().visible:
		_try_loan()
	# The forecast only guides detours. Check actual standing after meeting
	# everyone present before rejecting this opening.
	if not run.crew_heist_planning_status().visible:
		error = "The map cannot reach enough Crew contacts after the invitation."
		return false
	return _layer("back_room")


func _hand() -> bool:
	var host: FoundationMain = path.host
	var game := BlackjackGame.new()
	game.setup(path.library.game("blackjack"), path.library)
	var entered := game.enter(run, run.current_environment)
	if not entered.ok:
		error = str(entered.message)
		return false
	host.FoundationActionViewModelScript = preload("res://scripts/ui/foundation_action_view_model.gd")
	host.game_module_cache["blackjack"] = game
	host.current_game = game
	host._set_active_game_binding("blackjack")
	host.selected_stake = STAKE
	var number := int(run.crew_heist_state.play.round)
	var clock := 100000 * (number + 1)
	for action in ["blackjack_deal", "blackjack_stand", "blackjack_settle"]:
		var command := host._sealed_action_host_surface_intent(action, 0, true, clock)
		var claim: Dictionary = command.get("_sealed_action_host_delivery", {})
		clock += 20000
		if claim.is_empty():
			error = "No receipt for %s: %s" % [action, command.get("message", "")]
			continue
		var result := host._sealed_action_host_resolve_intent(claim.action_id, claim.stake, claim, command["_sealed_action_host_prepared"])
		if not result.get("ok", false):
			error = "%s: %s" % [action, result.get("message", "Blackjack was rejected.")]
			return false
		path.record(str(action).capitalize(), str(result.get("message", "")), {
			"game": "blackjack", "action_id": action, "stake": claim.stake,
		})
		if run.crew_heist_state.play.round > number:
			host._set_active_game_binding()
			host.current_game = null
			error = ""
			return true
	if error.is_empty():
		error = "Blackjack did not advance The Count."
	return false
