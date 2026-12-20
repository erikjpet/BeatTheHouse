extends RefCounted

const CrewPlayModelScript := preload("res://scripts/core/crew/crew_play_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")


static func add_suspicion(run: RunState, cue_id: String, amount: int, visibility: String = "behavior", revealed_meter: bool = false, context: Dictionary = {}, defer_bankroll_zero: bool = false) -> int:
	var location_id := suspicion_location_id_from_context(run, context)
	var current_location_id := run.current_suspicion_location_id()
	var levels := local_suspicion_levels(run)
	var base_level := run.suspicion_level()
	if not location_id.is_empty():
		base_level = int(levels.get(location_id, base_level if location_id == current_location_id or current_location_id.is_empty() else 0))
	var fixed_heat := cue_id == RunState.BAR_BOTTLE_DROP_CUE
	var adjusted_amount := amount if fixed_heat or cue_id == "scratch_wait" else run.alcohol_adjusted_suspicion_delta(amount)
	if _consume_grand_casino_linda_look_away(run, adjusted_amount, context):
		adjusted_amount = 0
	var active_location := location_id.is_empty() or location_id == current_location_id or current_location_id.is_empty()
	var tutorial_heat_intervention := run.is_tutorial_run() \
		and active_location \
		and adjusted_amount > 0 \
		and base_level < RunState.TUTORIAL_HEAT_CEILING \
		and base_level + adjusted_amount >= RunState.TUTORIAL_HEAT_CEILING
	var ceiling := RunState.TUTORIAL_HEAT_CEILING if run.is_tutorial_run() else 100
	if str(context.get("source_id", "")) == "blackjack":
		ceiling = mini(ceiling, RunState.BLACKJACK_BACKOFF_HEAT)
	var level := clampi(base_level + adjusted_amount, 0, ceiling)
	var applied_amount := level - base_level
	if location_id.is_empty():
		run.suspicion["level"] = level
	elif location_id == current_location_id or current_location_id.is_empty():
		levels[location_id] = level
		run.suspicion["local_levels"] = levels
		run.suspicion["level"] = level
	else:
		levels[location_id] = level
		run.suspicion["local_levels"] = levels
	if applied_amount != 0 and (location_id.is_empty() or location_id == current_location_id or current_location_id.is_empty()):
		record_heat_history(run, false)
	var cues: Array = run.suspicion.get("cues", [])
	cues.append({
		"id": cue_id,
		"amount": applied_amount,
		"base_amount": amount,
		"alcohol_heat_multiplier": run.alcohol_heat_multiplier() if amount > 0 and not fixed_heat else 1.0,
		"visibility": visibility,
		"revealed_meter": revealed_meter,
		"context": context.duplicate(true),
	})
	run.suspicion["cues"] = cues
	if applied_amount > 0:
		if active_location and str(run.current_environment.get("archetype_id", "")) == "small_underground_casino":
			run.crew_change_reputation(-applied_amount)
		run.record_grand_casino_room_heat_gain(run._grand_casino_room_id_from_context(context), applied_amount)
		var distraction_liability := CrewPlayModelScript.distraction_grievance_candidate(
			run.crew_play_state, run._crew_action_index(), base_level, level
		)
		if not distraction_liability.is_empty():
			run.grievance_add({
				"member_id": str(distraction_liability.get("member_id", "")),
				"kind": "distraction_heat_dumped",
				"weight": 2,
				"source_ref": run._crew_distraction_grievance_source(distraction_liability),
			})
			run.crew_play_state = CrewPlayModelScript.mark_distraction_grievance_recorded(run.crew_play_state)
	if tutorial_heat_intervention:
		_apply_tutorial_heat_intervention(run, location_id, cue_id)
	if applied_amount != 0 and active_location:
		run.heat_changed.emit(applied_amount, run.suspicion_level(), cue_id, context.duplicate(true))
		ScenarioSession.publish_heat_change(run, base_level, applied_amount, cue_id)
	run._evaluate_immediate_terminal_state(defer_bankroll_zero)
	return applied_amount


static func _apply_tutorial_heat_intervention(run: RunState, location_id: String, cue_id: String) -> void:
	var current_location_id := run.current_suspicion_location_id()
	if location_id.is_empty():
		run.suspicion["level"] = RunState.TUTORIAL_HEAT_INTERVENTION_LEVEL
	elif location_id == current_location_id or current_location_id.is_empty():
		var levels := local_suspicion_levels(run)
		levels[location_id] = RunState.TUTORIAL_HEAT_INTERVENTION_LEVEL
		run.suspicion["local_levels"] = levels
		run.suspicion["level"] = RunState.TUTORIAL_HEAT_INTERVENTION_LEVEL
	else:
		return
	var serial := int(run.narrative_flags.get("tutorial_heat_intervention_serial", 0)) + 1
	run.narrative_flags["tutorial_heat_intervention_serial"] = serial
	run.narrative_flags["tutorial_heat_intervention_pending"] = {
		"serial": serial,
		"cue_id": cue_id,
		"location_id": location_id,
		"threshold": RunState.TUTORIAL_HEAT_CEILING,
		"reduced_to": RunState.TUTORIAL_HEAT_INTERVENTION_LEVEL,
	}
	record_heat_history(run, false)
	run.log_story({
		"type": "tutorial_heat_intervention",
		"cue_id": cue_id,
		"heat_threshold": RunState.TUTORIAL_HEAT_CEILING,
		"heat_after": RunState.TUTORIAL_HEAT_INTERVENTION_LEVEL,
		"message": "Pal pulls you back before the heat can end the lesson.",
	})


static func _consume_grand_casino_linda_look_away(run: RunState, adjusted_amount: int, context: Dictionary) -> bool:
	if adjusted_amount <= 0 or not run._is_grand_casino_environment(run.current_environment):
		return false
	if not bool(run.narrative_flags.get("grand_casino_linda_look_away_available", false)):
		return false
	if bool(run.narrative_flags.get("grand_casino_linda_look_away_consumed", false)):
		return false
	if bool(run.narrative_flags.get("grand_casino_cheat_evidence", false)) or bool(run.narrative_flags.get("grand_casino_watched_cheat_evidence", false)):
		return false
	if str(context.get("action_kind", "")).strip_edges() == "cheat":
		return false
	if run._grand_casino_players_card_tier_index(str(run.narrative_flags.get("grand_casino_players_card_tier", RunState.GRAND_CASINO_PLAYERS_CARD_TIER_NONE))) < run._grand_casino_players_card_tier_index(RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER):
		return false
	var objective := JsonCoerceScript._copy_dict(run.current_environment.get("demo_objective", {}))
	var max_gain := maxi(0, int(objective.get("players_card_look_away_max_heat_gain", 0)))
	if max_gain <= 0 or adjusted_amount > max_gain:
		return false
	run.narrative_flags["grand_casino_linda_look_away_available"] = false
	run.narrative_flags["grand_casino_linda_look_away_consumed"] = true
	run.log_story({
		"type": "grand_casino_linda_look_away",
		"heat_forgiven": adjusted_amount,
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"message": "Linda closes the slip before the floor can mark the heat.",
	})
	return true


static func security_pressure_label(run: RunState) -> String:
	var level := run.suspicion_level()
	if level >= 85:
		return "security is ready to shut this down"
	if level >= 65:
		return "security is squeezing every risky move"
	if level >= 50:
		return "heat is closing in"
	if level >= 25:
		return "the room is watching"
	if level >= 10:
		return "people are noticing"
	if level > 0:
		return "a little attention is on you"
	return "quiet"


static func security_risk_bonus(run: RunState, action_kind: String = "cheat") -> int:
	if action_kind != "cheat" and action_kind != "risky" and action_kind != "advantage":
		return 0
	var level := run.suspicion_level()
	var bonus := 0
	if level >= 85:
		bonus = 10
	elif level >= 65:
		bonus = 7
	elif level >= 50:
		bonus = 5
	elif level >= 25:
		bonus = 2
	elif level >= 10:
		bonus = 1
	if int(run.narrative_flags.get("shift_change_rookie_actions", 0)) > 0:
		bonus = maxi(0, bonus - 3)
	var chain_security := JsonCoerceScript._copy_dict(run.current_environment.get("security_profile", {}))
	bonus += maxi(0, int(chain_security.get("cass_chain_attention_delta", 0)))
	return bonus


static func security_action_pressure(run: RunState, action_kind: String, stake: int, projected_level: int = -1) -> Dictionary:
	if action_kind != "cheat" and action_kind != "risky" and action_kind != "advantage":
		return {
			"bankroll_delta": 0,
			"ended": false,
			"message": "",
		}
	var level := clampi(projected_level if projected_level >= 0 else run.suspicion_level(), 0, 100)
	var safe_stake := maxi(1, stake)
	if level >= 100:
		if run._is_grand_casino_environment(run.current_environment):
			return {
				"bankroll_delta": 0,
				"ended": false,
				"message": "Rourke's crew tightens the room. The back door waits.",
			}
		var shutdown_cost := -mini(maxi(10, safe_stake), maxi(run.bankroll, 0))
		return {
			"bankroll_delta": shutdown_cost,
			"ended": true,
			"message": "Police lights slap the room blue; cuffs arrive before the door.",
		}
	if level >= 85:
		var crackdown_cost := -mini(maxi(8, safe_stake), maxi(run.bankroll, 0))
		return {
			"bankroll_delta": crackdown_cost,
			"ended": false,
			"message": "Security leans close and bills you for leaving.",
		}
	if level >= 65:
		var half_stake := maxi(1, int(ceil(float(safe_stake) / 2.0)))
		var shakedown_cost := -mini(maxi(3, half_stake), maxi(run.bankroll, 0))
		return {
			"bankroll_delta": shakedown_cost,
			"ended": false,
			"message": "Security pressure turns into a small, ugly shakedown.",
		}
	return {
		"bankroll_delta": 0,
		"ended": false,
		"message": "",
	}


static func apply_blackjack_heat_backoff(run: RunState, result: Dictionary) -> Dictionary:
	var game_id := str(result.get("game_id", result.get("source_id", "")))
	if game_id != "blackjack" \
			or run.suspicion_level() < RunState.BLACKJACK_BACKOFF_HEAT \
			or run.current_environment.is_empty():
		return {}
	if bool(result.get("blackjack_tutorial_peek_reprieve", false)) \
			and run.blackjack_tutorial_peek_reprieve_eligible(str(result.get("action_id", ""))):
		return {}
	var game_states := JsonCoerceScript._copy_dict(run.current_environment.get("game_states", {}))
	var table := JsonCoerceScript._copy_dict(game_states.get("blackjack", {}))
	if bool(table.get("heat_backoff", false)):
		return {}
	var dealer_name := str(table.get("dealer_name", result.get("blackjack_dealer_name", "The dealer"))).strip_edges()
	if dealer_name.is_empty():
		dealer_name = "The dealer"
	var environment_name := str(run.current_environment.get("display_name", "this casino"))
	var message := "%s calls the pit boss over. You're done playing blackjack at %s for the rest of the run. Other games remain open." % [dealer_name, environment_name]
	table["barred"] = true
	table["heat_backoff"] = true
	table["barred_reason"] = message
	table["barred_scope"] = RunState.BLACKJACK_BACKOFF_SCOPE
	table["barred_at_heat"] = run.suspicion_level()
	table["barred_at_hand"] = int(table.get("hands_played", 0))
	table["barred_action_id"] = str(result.get("action_id", ""))
	game_states["blackjack"] = table
	run.current_environment["game_states"] = game_states
	run.current_environment["blackjack_backoff"] = true
	run.current_environment["blackjack_backoff_heat"] = run.suspicion_level()

	var location_id := str(run.current_environment.get("world_node_id", run.current_environment.get("id", run.current_environment.get("archetype_id", ""))))
	var consequence_ids: Array = []
	var crew_payback := str(run.current_environment.get("archetype_id", "")) == "small_underground_casino" or location_id == "small_underground_casino"
	if crew_payback:
		run.crew_change_reputation(-run.crew_reputation())
		run.narrative_flags.erase("rook_escort_punchline_back_room")
		run.narrative_flags["crew_blackjack_backoff_payback"] = true
		message += " The Crew strips your reputation for taking from the operation."
		consequence_ids.append("crew_payback")

	var hook_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(run.current_environment.get("blackjack_backoff_event_ids", [])))
	var hook_flags := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_hook_flags", {}))
	var single_hook := str(hook_flags.get("blackjack_backoff_event_id", "")).strip_edges()
	if not single_hook.is_empty() and not hook_ids.has(single_hook):
		hook_ids.append(single_hook)
	for event_id in hook_ids:
		if run.enqueue_triggered_event(event_id, "blackjack_backoff", {"heat": run.suspicion_level(), "location_id": location_id}, {"presentation": "talk"}):
			consequence_ids.append(event_id)

	run.narrative_flags["blackjack_backoff:%s" % location_id] = true
	run.store_current_world_node_environment()
	return {
		"triggered": true,
		"message": message,
		"heat": run.suspicion_level(),
		"location_id": location_id,
		"crew_payback": crew_payback,
		"consequence_ids": consequence_ids,
		"story_entry": {
			"type": "blackjack_backoff",
			"game_id": "blackjack",
			"environment_id": str(run.current_environment.get("id", "")),
			"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
			"heat": run.suspicion_level(),
			"crew_payback": crew_payback,
			"message": message,
		},
	}


static func begin_travel_suspicion_decay(run: RunState, route_data: Dictionary, destination_archetype_id: String = "") -> Dictionary:
	store_current_local_suspicion(run)
	var source_location_id := run.current_suspicion_location_id()
	var destination_location_id := str(destination_archetype_id).strip_edges()
	if destination_location_id.is_empty():
		destination_location_id = str(route_data.get("destination_archetype", "")).strip_edges()
	if RunState.GRAND_CASINO_ARCHETYPE_IDS.has(destination_location_id):
		destination_location_id = RunState.GRAND_CASINO_ARCHETYPE_ID
	var distance := str(route_data.get("distance", "near")).to_lower()
	var route_decay_percent := run.travel_risk_decay(route_data)
	var same_location := not destination_location_id.is_empty() and destination_location_id == source_location_id
	var effective_route_decay := 0 if same_location else route_decay_percent
	var before := run.suspicion_level()
	var levels := local_suspicion_levels(run)
	var source_after := before
	if not source_location_id.is_empty():
		source_after = before if same_location else _decayed_suspicion_level(before, RunState.LOCAL_HEAT_RETURN_DECAY_PERCENT)
		levels[source_location_id] = source_after
	run.suspicion["local_levels"] = levels
	run.suspicion["level"] = clampi(source_after, 0, 100)
	if source_after != before:
		record_heat_history(run, false)
	var carried_heat := before if same_location else _decayed_suspicion_level(before, effective_route_decay)
	var result := {
		"distance": distance,
		"risk_decay": effective_route_decay,
		"source_location_id": source_location_id,
		"destination_location_id": destination_location_id,
		"before": before,
		"source_after": clampi(source_after, 0, 100),
		"carried_heat": clampi(carried_heat, 0, 100),
		"return_decay": 0 if same_location else RunState.LOCAL_HEAT_RETURN_DECAY_PERCENT,
		"same_location": same_location,
	}
	var prestige := run.grand_casino_prestige_status()
	if destination_location_id == RunState.GRAND_CASINO_ARCHETYPE_ID and not source_location_id.is_empty() \
			and source_location_id != RunState.GRAND_CASINO_ARCHETYPE_ID \
			and str(run.narrative_flags.get("grand_casino_entry_environment_id", "")) != RunState.GRAND_CASINO_ARCHETYPE_ID \
			and bool(prestige.get("active", false)) and not bool(prestige.get("recognition_applied", false)) \
			and int(prestige.get("recognition_heat_delta", 0)) < 0:
		var destination_before := clampi(int(levels.get(destination_location_id, 0)), 0, 100)
		levels[destination_location_id] = maxi(destination_before, carried_heat)
		run.suspicion["local_levels"] = levels
		result["grand_prestige_heat_preinstalled"] = true
		result["destination_before"] = destination_before
	return result


static func finish_travel_suspicion_decay(run: RunState, travel_heat: Dictionary) -> Dictionary:
	var source_location_id := str(travel_heat.get("source_location_id", "")).strip_edges()
	var destination_location_id := run.current_suspicion_location_id()
	var expected_destination_id := str(travel_heat.get("destination_location_id", "")).strip_edges()
	if destination_location_id.is_empty():
		destination_location_id = expected_destination_id
	var before := clampi(int(travel_heat.get("before", run.suspicion_level())), 0, 100)
	var carried_heat := clampi(int(travel_heat.get("carried_heat", before)), 0, 100)
	var levels := local_suspicion_levels(run)
	var remembered_destination: int = clampi(int(levels.get(destination_location_id, 0)), 0, 100) if not destination_location_id.is_empty() else 0
	var same_location := bool(travel_heat.get("same_location", false)) or (not source_location_id.is_empty() and source_location_id == destination_location_id)
	var prestige_heat_preinstalled := bool(travel_heat.get("grand_prestige_heat_preinstalled", false)) \
		and not same_location and destination_location_id == RunState.GRAND_CASINO_ARCHETYPE_ID \
		and expected_destination_id == destination_location_id \
		and not source_location_id.is_empty() and source_location_id != destination_location_id
	var destination_after: int = remembered_destination if prestige_heat_preinstalled else (carried_heat if same_location else maxi(remembered_destination, carried_heat))
	destination_after = clampi(destination_after, 0, 100)
	if not destination_location_id.is_empty():
		levels[destination_location_id] = destination_after
	run.suspicion["local_levels"] = levels
	run.suspicion["level"] = destination_after
	record_heat_history(run, false)
	run._evaluate_immediate_terminal_state()
	var result := travel_heat.duplicate(true)
	result["destination_location_id"] = destination_location_id
	result["destination_before"] = clampi(int(travel_heat.get("destination_before", remembered_destination)), 0, 100) if prestige_heat_preinstalled else remembered_destination
	result["destination_after"] = destination_after
	result["after"] = destination_after
	result["cooled"] = maxi(0, before - destination_after)
	var drunk_before := run.drunk_level
	var distance := str(travel_heat.get("distance", "near")).to_lower()
	var drunk_decay := int(RunState.DRUNK_TRAVEL_DECAY_BY_DISTANCE.get(distance, RunState.DRUNK_TRAVEL_DECAY_BY_DISTANCE["near"]))
	if drunk_decay > 0:
		run.change_drunk(-drunk_decay)
	result["drunk_before"] = drunk_before
	result["drunk_after"] = run.drunk_level
	result["drunk_delta"] = run.drunk_level - drunk_before
	return result


static func suspicion_location_id_from_context(run: RunState, context: Dictionary) -> String:
	var archetype_id := str(context.get("environment_archetype_id", "")).strip_edges()
	if not archetype_id.is_empty():
		return RunState.GRAND_CASINO_ARCHETYPE_ID if RunState.GRAND_CASINO_ARCHETYPE_IDS.has(archetype_id) else archetype_id
	var environment_id := str(context.get("environment_id", "")).strip_edges()
	if environment_id.is_empty():
		return run.current_suspicion_location_id()
	var current_environment_id := str(run.current_environment.get("id", "")).strip_edges()
	if not current_environment_id.is_empty() and environment_id == current_environment_id:
		return run.current_suspicion_location_id()
	var current_location_id := run.current_suspicion_location_id()
	if not current_location_id.is_empty() and environment_id.begins_with("%s_" % current_location_id):
		return current_location_id
	var generated_location_id := location_id_from_generated_environment_id(environment_id)
	if not generated_location_id.is_empty():
		return generated_location_id
	return environment_id


static func suspicion_location_id_for_environment(run: RunState, environment: Dictionary) -> String:
	if environment.is_empty():
		return ""
	if run._is_grand_casino_environment(environment):
		return RunState.GRAND_CASINO_ARCHETYPE_ID
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	if not archetype_id.is_empty():
		return archetype_id
	var environment_id := str(environment.get("id", "")).strip_edges()
	var generated_location_id := location_id_from_generated_environment_id(environment_id)
	if not generated_location_id.is_empty():
		return generated_location_id
	return environment_id


static func location_id_from_generated_environment_id(environment_id: String) -> String:
	var separator := environment_id.rfind("_")
	if separator <= 0 or separator >= environment_id.length() - 1:
		return ""
	var suffix := environment_id.substr(separator + 1)
	if not suffix.is_valid_int():
		return ""
	return environment_id.substr(0, separator)


static func local_suspicion_levels(run: RunState) -> Dictionary:
	return JsonCoerceScript._copy_dict(run.suspicion.get("local_levels", {}))


static func store_current_local_suspicion(run: RunState) -> void:
	var location_id := run.current_suspicion_location_id()
	if location_id.is_empty():
		return
	var levels := local_suspicion_levels(run)
	levels[location_id] = run.suspicion_level()
	run.suspicion["local_levels"] = levels


static func advance_heat_cooldown(run: RunState, amount: int) -> void:
	var remaining := run.active_heat_cooldown_actions()
	var per_action := run.active_heat_cooldown_per_action()
	if remaining > 0 and per_action > 0:
		var consumed := mini(remaining, maxi(0, amount))
		if consumed == 0:
			return
		decrease_current_suspicion(run, consumed * per_action)
		if remaining > consumed:
			run.narrative_flags[RunState.HEAT_COOLDOWN_ACTIONS_FLAG] = remaining - consumed
			return
	run.narrative_flags.erase(RunState.HEAT_COOLDOWN_ACTIONS_FLAG)
	run.narrative_flags.erase(RunState.HEAT_COOLDOWN_PER_ACTION_FLAG)


static func activate_current_local_suspicion(run: RunState, preserve_active_level: bool) -> void:
	var location_id := run.current_suspicion_location_id()
	if location_id.is_empty():
		run.suspicion["level"] = clampi(int(run.suspicion.get("level", 0)), 0, 100)
		return
	var levels := local_suspicion_levels(run)
	if levels.has(location_id):
		run.suspicion["level"] = clampi(int(levels.get(location_id, 0)), 0, 100)
		return
	if preserve_active_level:
		var current_level := clampi(int(run.suspicion.get("level", 0)), 0, 100)
		levels[location_id] = current_level
		run.suspicion["local_levels"] = levels
		run.suspicion["level"] = current_level
		return
	run.suspicion["level"] = 0


static func _decayed_suspicion_level(level: int, decay_percent: int) -> int:
	level = clampi(level, 0, 100)
	decay_percent = clampi(decay_percent, 0, 100)
	if level <= 0 or decay_percent <= 0:
		return level
	var cooled := int(round(float(level) * (1.0 - float(decay_percent) / 100.0)))
	if cooled >= level:
		cooled = level - 1
	return clampi(cooled, 0, 100)


static func decrease_current_suspicion(run: RunState, amount: int, publish_facts: bool = true) -> void:
	amount = maxi(0, amount)
	if amount <= 0:
		return
	var location_id := run.current_suspicion_location_id()
	var previous_level := run.suspicion_level()
	var next_level := clampi(run.suspicion_level() - amount, 0, 100)
	run.suspicion["level"] = next_level
	if next_level != previous_level:
		record_heat_history(run, false)
		if publish_facts:
			ScenarioSession.publish_heat_change(run, previous_level, next_level - previous_level, "cooldown")
	if location_id.is_empty():
		return
	var levels := local_suspicion_levels(run)
	levels[location_id] = next_level
	run.suspicion["local_levels"] = levels


static func record_heat_history(run: RunState, environment_transition: bool) -> void:
	var environment_id := str(run.current_environment.get("id", run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", "")))).strip_edges()
	var entry := {
		"action_index": maxi(0, int(run.event_cadence.get("action_index", 0))),
		"game_clock_minutes": maxi(0, run.game_clock_minutes),
		"heat_value": run.suspicion_level(),
		"environment_id": environment_id,
		"world_node_id": str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", ""))).strip_edges(),
		"environment_name": str(run.current_environment.get("display_name", environment_id.replace("_", " ").capitalize())),
		"transition": environment_transition,
	}
	if not run.heat_history.is_empty():
		var last: Dictionary = run.heat_history[-1] if typeof(run.heat_history[-1]) == TYPE_DICTIONARY else {}
		if not environment_transition and int(last.get("action_index", -1)) == int(entry["action_index"]) and int(last.get("heat_value", -1)) == int(entry["heat_value"]) and str(last.get("environment_id", "")) == environment_id:
			return
	run.heat_history.append(entry)
	compact_heat_history(run)


static func compact_heat_history(run: RunState) -> void:
	if run.heat_history.size() <= RunState.MAX_HEAT_HISTORY_ENTRIES:
		return
	run.heat_history = downsample_heat_history(run.heat_history, RunState.HEAT_HISTORY_COMPACT_TARGET)


static func normalize_heat_history(entries: Array) -> Array:
	var result: Array = []
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		result.append({
			"action_index": maxi(0, int(entry.get("action_index", 0))),
			"game_clock_minutes": int(entry.get("game_clock_minutes", -1)),
			"heat_value": clampi(int(entry.get("heat_value", entry.get("heat", 0))), 0, 100),
			"environment_id": str(entry.get("environment_id", "")),
			"world_node_id": str(entry.get("world_node_id", "")),
			"environment_name": str(entry.get("environment_name", entry.get("environment_id", ""))).strip_edges(),
			"transition": bool(entry.get("transition", false)),
		})
	return result


static func downsample_heat_history(entries: Array, target_size: int = RunState.HEAT_HISTORY_COMPACT_TARGET) -> Array:
	var normalized := normalize_heat_history(entries)
	var target := maxi(2, target_size)
	if normalized.size() <= target:
		return normalized
	var keep := {}
	keep[0] = true
	keep[normalized.size() - 1] = true
	for index in range(normalized.size()):
		var entry: Dictionary = normalized[index]
		if bool(entry.get("transition", false)):
			keep[index] = true
		if index > 0 and index + 1 < normalized.size():
			var before := int((normalized[index - 1] as Dictionary).get("heat_value", 0))
			var current := int(entry.get("heat_value", 0))
			var after := int((normalized[index + 1] as Dictionary).get("heat_value", 0))
			if (current > before and current >= after) or (current < before and current <= after):
				keep[index] = true
	var required: Array = keep.keys()
	required.sort()
	if required.size() > target:
		var reduced: Array = []
		for slot in range(target):
			var source_index := int(round(float(slot) * float(required.size() - 1) / float(target - 1)))
			reduced.append(int(required[source_index]))
		required = reduced
	else:
		var candidates: Array = []
		for index in range(normalized.size()):
			if not keep.has(index):
				candidates.append(index)
		var remaining := target - required.size()
		for slot in range(mini(remaining, candidates.size())):
			var source_index := int(floor(float(slot) * float(candidates.size()) / float(maxi(1, remaining))))
			required.append(int(candidates[source_index]))
		required.sort()
	var result: Array = []
	var seen := {}
	for index_value in required:
		var index := int(index_value)
		if index < 0 or index >= normalized.size() or seen.has(index):
			continue
		seen[index] = true
		result.append(normalized[index])
	return result
