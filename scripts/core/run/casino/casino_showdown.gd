extends RefCounted

const CasinoFinance := preload("res://scripts/core/run/casino/casino_finance.gd")
const CasinoRewards := preload("res://scripts/core/run/casino/casino_rewards.gd")
const GrandCasinoDuelModelScript := preload("res://scripts/core/casino/grand_casino_duel_model.gd")
const GrandCasinoShowdownModelScript := preload("res://scripts/core/casino/grand_casino_showdown_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func trigger(run: RunState, status: Dictionary, trigger_reason: String) -> void:
	var showdown_event_id := str(status.get("showdown_event_id", RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID))
	if showdown_event_id.is_empty():
		showdown_event_id = RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	if trigger_reason == "dirty_money":
		run.narrative_flags["grand_casino_attention_high_roller_review"] = true
	elif trigger_reason == "forced_heat":
		run.narrative_flags["grand_casino_attention_forced_heat"] = true
	var sources := JsonCoerceScript._copy_array(status.get("staff_attention_sources", []))
	if trigger_reason == "dirty_money":
		run._append_unique_string(sources, "high_roller_review")
	elif trigger_reason == "forced_heat":
		run._append_unique_string(sources, "forced_heat")
	run.narrative_flags["grand_casino_staff_attention_sources"] = sources
	run.narrative_flags["grand_casino_staff_attention"] = not sources.is_empty()
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_SHOWDOWN_PENDING
	run.narrative_flags["grand_casino_showdown_pending"] = true
	run.narrative_flags["grand_casino_showdown_trigger_reason"] = trigger_reason
	run.narrative_flags["grand_casino_high_roller_ready"] = false
	run.narrative_flags["high_roller_cashout_pending"] = false
	_log_heat_reroute(run, showdown_event_id, trigger_reason, sources)
	var objective := JsonCoerceScript._copy_dict(run.current_environment.get("demo_objective", {}))
	objective["finale_event_id"] = showdown_event_id
	objective["finale_trigger_message"] = "Rourke calls you where the carpet ends."
	run._trigger_demo_finale(status, objective)


static func _log_heat_reroute(run: RunState, showdown_event_id: String, trigger_reason: String, sources: Array) -> void:
	if run._story_log_has_type("grand_casino_heat_reroute", showdown_event_id):
		return
	var message := "Rourke calls you where the carpet ends."
	if trigger_reason == "forced_heat":
		message = "A heat spike puts Rourke's crew in your shadow."
	elif trigger_reason == "heat_attention":
		message = "Staff attention hands your heat to Rourke."
	elif trigger_reason == "dirty_money":
		message = "The Players Card review sends your win across Rourke's desk."
	run.log_story({
		"type": "grand_casino_heat_reroute",
		"event_id": showdown_event_id,
		"trigger_reason": trigger_reason,
		"attention_sources": sources.duplicate(true),
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"heat": run.suspicion_level(),
		"message": message,
	})


static func start(run: RunState, config: Dictionary = {}) -> Dictionary:
	if run.run_status == RunState.RUN_STATUS_ENDED or run.run_status == RunState.RUN_STATUS_FAILED:
		return {"ok": false, "message": "The run is already over."}
	if not run._is_grand_casino_environment(run.current_environment):
		return {"ok": false, "message": "Rourke is not here."}
	if run.tutorial_main_floor_only():
		return {"ok": false, "message": "Rourke is only watching tonight. The tutorial stays on the Main Floor."}
	if not bool(run.narrative_flags.get("grand_casino_showdown_pending", false)) and not bool(run.narrative_flags.get("the_house_calls_pending", false)) and not bool(run.narrative_flags.get("grand_casino_showdown_active", false)):
		return {"ok": false, "message": "Rourke has not called yet."}
	CasinoRewards.initialize_objective_runtime(run)
	if bool(run.narrative_flags.get("grand_casino_showdown_active", false)):
		return {"ok": true, "message": "Rourke waits in the back room.", "status": run.grand_casino_showdown_status(config)}
	var status := run.demo_objective_status()
	var attempt := maxi(0, int(run.narrative_flags.get("grand_casino_showdown_attempt", 0))) + 1
	var sources := JsonCoerceScript._copy_array(status.get("staff_attention_sources", run.narrative_flags.get("grand_casino_staff_attention_sources", [])))
	var trigger_reason := str(run.narrative_flags.get("grand_casino_showdown_trigger_reason", "")).strip_edges()
	if trigger_reason.is_empty():
		trigger_reason = "manual_event_resume"
	run.narrative_flags["grand_casino_showdown_attempt"] = attempt
	run.narrative_flags["grand_casino_showdown_start_heat"] = run.suspicion_level()
	run.narrative_flags["grand_casino_showdown_attention_sources"] = sources
	run.narrative_flags["grand_casino_showdown_trigger_reason"] = trigger_reason
	run.narrative_flags["grand_casino_showdown_pending"] = false
	run.narrative_flags["grand_casino_showdown_active"] = true
	run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_SHOWDOWN_ACTIVE
	run.narrative_flags["grand_casino_high_roller_ready"] = false
	run.narrative_flags["high_roller_cashout_pending"] = false
	run.narrative_flags["demo_finale_ready"] = true
	run.narrative_flags["demo_finale_pending"] = true
	run.narrative_flags["demo_finale_event_id"] = RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	run.narrative_flags["the_house_calls_pending"] = true
	run.narrative_flags.erase("grand_casino_showdown_pressure_choice")
	run.narrative_flags.erase("grand_casino_showdown_roll")
	run.narrative_flags.erase("grand_casino_showdown_success_chance")
	run.narrative_flags.erase("grand_casino_showdown_margin")
	run.narrative_flags.erase("grand_casino_showdown_success")
	run.narrative_flags["grand_casino_showdown_ditch_used"] = false
	run.narrative_flags.erase(GrandCasinoShowdownModelScript.TIMING_FLAG)
	run.narrative_flags.erase("grand_casino_showdown_ditch_method")
	run.narrative_flags.erase("grand_casino_showdown_ditch_item_id")
	run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_id")
	run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_entry")
	run.narrative_flags.erase("grand_casino_showdown_trash_seen")
	run.narrative_flags.erase("grand_casino_showdown_trash_flavor")
	run.narrative_flags.erase("grand_casino_showdown_pat_down")
	run.narrative_flags.erase("grand_casino_showdown_interrogation_evidence")
	run.narrative_flags.erase("grand_casino_showdown_interrogation_beat")
	run.narrative_flags.erase("grand_casino_showdown_interrogation_answers")
	run.narrative_flags.erase("grand_casino_duel_terms")
	run.narrative_flags.erase("grand_casino_duel_state")
	run.narrative_flags.erase("grand_casino_duel_outcome")
	run.narrative_flags.erase("grand_casino_walked_with_chips")
	run.narrative_flags.erase("grand_casino_uncashed_chip_amount")
	run.narrative_flags.erase("grand_casino_uncashed_chip_score_percent")
	run.narrative_flags.erase("grand_casino_uncashed_chip_score_value")
	run.log_story({
		"type": "grand_casino_showdown_arrival",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"attempt": attempt,
		"trigger_reason": trigger_reason,
		"attention_sources": sources.duplicate(true),
		"heat": run.suspicion_level(),
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"message": "Rourke walks you past the last friendly light.",
	})
	return {
		"ok": true,
		"message": "Rourke walks you past the floor. One pocket gets one last lie.",
		"status": run.grand_casino_showdown_status(config),
	}


static func _record_score(run: RunState, step: String, config: Dictionary) -> int:
	var key := GrandCasinoShowdownModelScript.TIMING_FLAG
	var outcomes := JsonCoerceScript._copy_dict(run.narrative_flags.get(key, {}))
	if outcomes.has(step) or step not in GrandCasinoShowdownModelScript.TIMING_STEPS:
		return 0
	var score := GrandCasinoShowdownModelScript.valid_score(config.get("rourke_score", 0))
	outcomes[step] = score
	run.narrative_flags[key] = outcomes
	return score


static func resolve_walk(run: RunState, method: String, item_id: String, config: Dictionary = {}) -> Dictionary:
	if not bool(run.narrative_flags.get("grand_casino_showdown_active", false)):
		return {"ok": false, "message": "The walk has not started."}
	if str(run.narrative_flags.get("grand_casino_showdown_step", "")) != RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK:
		return {"ok": false, "message": "The walk choice is already settled."}
	if bool(run.narrative_flags.get("grand_casino_showdown_ditch_used", false)):
		return {"ok": false, "message": "Only one pocket changes on this walk."}
	var clean_method := method.strip_edges().to_lower()
	var clean_item_id := item_id.strip_edges()
	if not ["crew", "trash", "keep"].has(clean_method):
		return {"ok": false, "message": "That walk choice is not available."}
	var item_index := run.grand_casino_showdown_walk_item_index(clean_item_id) if clean_method != "keep" else -1
	if clean_method != "keep" and item_index < 0:
		return {"ok": false, "message": "That item is no longer in your pocket."}
	if clean_method == "crew" and not GrandCasinoShowdownModelScript.crew_interacted(run.narrative_flags, run.debt):
		return {"ok": false, "message": "The Crew has no reason to take your handoff."}
	var walk_score := _record_score(run, "walk", config)
	run.narrative_flags["grand_casino_showdown_ditch_used"] = true
	run.narrative_flags["grand_casino_showdown_ditch_method"] = clean_method
	run.narrative_flags["grand_casino_showdown_ditch_item_id"] = clean_item_id
	var walk_config := JsonCoerceScript._copy_dict(config.get("walk", {}))
	var message := "You keep every pocket steady while Rourke walks."
	var heat_sting := 0
	if clean_method == "crew":
		var item_entry: Variant = run.inventory[item_index]
		if typeof(item_entry) == TYPE_DICTIONARY:
			run.narrative_flags["grand_casino_showdown_crew_handoff_item_entry"] = (item_entry as Dictionary).duplicate(true)
		run.remove_available_carried_item(clean_item_id)
		run.narrative_flags["grand_casino_showdown_crew_handoff_item_id"] = clean_item_id
		message = "The Crew takes %s before the back-room door." % _item_label(run, item_entry)
	elif clean_method == "trash":
		run.remove_available_carried_item(clean_item_id)
		var attempt := maxi(1, int(run.narrative_flags.get("grand_casino_showdown_attempt", 1)))
		var trash_rng := run.create_rng("grand_casino_showdown_walk").fork("attempt:%d:item:%s" % [attempt, clean_item_id])
		var flavors := JsonCoerceScript._copy_array(walk_config.get("trash_flavors", []))
		var flavor: Dictionary = (trash_rng.pick(flavors, {}) as Dictionary).duplicate(true) if not flavors.is_empty() else {}
		var flavor_id := str(flavor.get("id", "discard"))
		var seen_chance := clampi(int(walk_config.get("trash_seen_chance_percent", 15)), 0, 100)
		var seen := walk_score <= 0 and trash_rng.randi_range(1, 100) <= seen_chance
		run.narrative_flags["grand_casino_showdown_trash_flavor"] = flavor_id
		run.narrative_flags["grand_casino_showdown_trash_seen"] = seen
		message = str(flavor.get("message", "The item disappears before the search."))
		if seen:
			heat_sting = run.add_suspicion("grand_casino_showdown_trash_seen", maxi(0, int(walk_config.get("trash_seen_heat", 4))), "behavior", false, {
				"action_kind": "showdown",
				"room_id": run._grand_casino_room_id_for_environment(run.current_environment),
			})
			message += " A floor attendant sees the motion."
	run.log_story({
		"type": "grand_casino_showdown_walk",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"method": clean_method,
		"item_id": clean_item_id,
		"trash_seen": bool(run.narrative_flags.get("grand_casino_showdown_trash_seen", false)),
		"suspicion_delta": heat_sting,
		"message": message,
	})
	var pat_down := _apply_pat_down(run, config)
	if run.is_terminal():
		return {"ok": true, "success": false, "message": str(pat_down.get("message", message)), "status": run.grand_casino_showdown_status(config)}
	return {"ok": true, "message": "%s %s" % [message, str(pat_down.get("message", ""))], "status": run.grand_casino_showdown_status(config)}


static func _answer(run: RunState, choice_id: String, config: Dictionary) -> Dictionary:
	var choice: Dictionary = {}
	for option in run.grand_casino_showdown_interrogation_choices(config):
		if option is Dictionary and option.get("id") == choice_id:
			choice = option
			break
	if choice.is_empty():
		return {}
	var interrogation := run.grand_casino_showdown_interrogation_status(config)
	return {
		"beat": int(interrogation.get("beat_index", 0)) + 1,
		"evidence_id": str(interrogation.get("evidence_id", "")),
		"choice_id": choice_id,
		"strength": int(choice.get("strength", 0)),
		"pressure_modifier": int(choice.get("pressure_modifier", 0)),
		"fact_modifier": int(choice.get("fact_modifier", 0)),
	}


static func preview_answer(run: RunState, choice: Dictionary, config: Dictionary) -> Dictionary:
	if not run.narrative_flags.get("grand_casino_showdown_active", false):
		return {}
	var candidate := _answer(run, str(choice.get("id", "")), config)
	return {} if candidate.is_empty() else _build_duel_terms(run, config, candidate)


static func resolve_interrogation(run: RunState, choice_id: String, config: Dictionary = {}) -> Dictionary:
	if not bool(run.narrative_flags.get("grand_casino_showdown_active", false)) or str(run.narrative_flags.get("grand_casino_showdown_step", "")) != RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION:
		return {"ok": false, "message": "Rourke is not waiting on that answer."}
	var answer := _answer(run, choice_id, config)
	if answer.is_empty():
		return {"ok": false, "message": "That answer is not available."}
	var beat := int(answer.beat)
	_record_score(run, "answer_%d" % beat, config)
	var answers := JsonCoerceScript._copy_array(run.narrative_flags.get("grand_casino_showdown_interrogation_answers", []))
	answers.append(answer)
	run.narrative_flags["grand_casino_showdown_interrogation_answers"] = answers
	run.narrative_flags["grand_casino_showdown_interrogation_beat"] = beat
	run.narrative_flags["grand_casino_showdown_pressure_choice"] = choice_id
	if choice_id == "take_the_edge":
		run.narrative_flags["grand_casino_showdown_edge_taken"] = true
		run.narrative_flags["grand_casino_cheat_evidence"] = true
		run.narrative_flags["grand_casino_watched_cheat_evidence"] = true
		run.narrative_flags["grand_casino_attention_watched_cheat"] = true
	run.log_story({
		"type": "grand_casino_showdown_interrogation",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"beat": beat,
		"evidence_id": str(answer.get("evidence_id", "")),
		"choice_id": choice_id,
		"strength": int(answer.get("strength", 0)),
		"message": "Rourke records the answer like it was always evidence.",
	})
	var evidence_ids := JsonCoerceScript._copy_array(run.narrative_flags.get("grand_casino_showdown_interrogation_evidence", []))
	if beat < evidence_ids.size():
		var next_status := run.grand_casino_showdown_interrogation_status(config)
		return {
			"ok": true,
			"message": str(next_status.get("evidence_text", "Rourke turns the page.")),
			"status": run.grand_casino_showdown_status(config),
		}
	var terms := _build_duel_terms(run, config)
	run.narrative_flags["grand_casino_duel_terms"] = terms
	var duel := begin_duel(run, terms)
	run.log_story({
		"type": "grand_casino_duel_terms",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"player_stack": int(JsonCoerceScript._copy_dict(terms.get("starting_stacks", {})).get("player", 0)),
		"rourke_stack": int(JsonCoerceScript._copy_dict(terms.get("starting_stacks", {})).get("rourke", 0)),
		"rourke_aggression": int(terms.get("rourke_aggression", 0)),
		"rourke_cheat_level": int(terms.get("rourke_cheat_level", 0)),
		"message": "The questions set the chips and Rourke's edge.",
	})
	return {
		"ok": true,
		"duel_ready": true,
		"message": "The questions set the chips and Rourke's edge.",
		"duel": duel,
		"status": run.grand_casino_showdown_status(config),
	}


static func begin_duel(run: RunState, terms: Dictionary) -> Dictionary:
	var existing := JsonCoerceScript._copy_dict(run.narrative_flags.get("grand_casino_duel_state", {}))
	if not existing.is_empty() and str(existing.get("status", "")) == "active":
		run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_DUEL
		return existing
	var attempt := maxi(1, int(run.narrative_flags.get("grand_casino_showdown_attempt", 1)))
	var duel_rng := run.create_rng("grand_casino_duel").fork("attempt:%d:setup" % attempt)
	var duel := GrandCasinoDuelModelScript.initialize(terms, duel_rng)
	duel["attempt"] = attempt
	duel["input_index"] = 0
	run.narrative_flags["grand_casino_duel_state"] = duel.duplicate(true)
	run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_DUEL
	run.narrative_flags.erase("grand_casino_showdown_roll")
	run.narrative_flags.erase("grand_casino_showdown_success_chance")
	run.narrative_flags.erase("grand_casino_showdown_modifiers")
	return duel


static func begin_practice_duel(run: RunState) -> void:
	var terms := run.grand_casino_duel_terms()
	var duel := begin_duel(run, terms)
	# Leave the fifth hand just as the seeded showdown dealt it.
	var lesson := ["deck_stack", "", "hole_swap", ""]
	for i in range(lesson.size()):
		var edge := {"hand_index": i, "active": not lesson[i].is_empty(), "called": false, "stripped": false}
		for entry: Dictionary in terms.edge_catalog:
			if entry.id == lesson[i]:
				edge.merge(entry)
				break
		duel.edge_schedule[i] = edge
	run.narrative_flags["grand_casino_duel_state"] = duel


static func apply_duel_hand(run: RunState, hand_result: Dictionary) -> Dictionary:
	var terms := run.grand_casino_duel_terms()
	var outcome := GrandCasinoDuelModelScript.apply_hand(run.grand_casino_duel_status(), hand_result, terms)
	if not bool(outcome.get("ok", false)):
		return outcome
	var state := JsonCoerceScript._copy_dict(outcome.get("state", {}))
	run.narrative_flags["grand_casino_duel_state"] = state
	var recorded_hands := JsonCoerceScript._copy_array(state.get("hands", []))
	var recorded := JsonCoerceScript._copy_dict(recorded_hands.back()) if not recorded_hands.is_empty() else {}
	run.log_story({
		"type": "grand_casino_duel_hand",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"hand": int(recorded.get("hand_index", 0)) + 1,
		"transfer": int(recorded.get("transfer", 0)),
		"player_stack": int(state.get("player_stack", 0)),
		"rourke_stack": int(state.get("rourke_stack", 0)),
		"player_cheat_caught": bool(recorded.get("player_cheat_caught", false)),
		"message": str(hand_result.get("message", "The house table settles one hand.")),
	})
	finalize_duel_if_complete(run, state)
	outcome["state"] = state
	return outcome


static func finalize_duel_if_complete(run: RunState, state: Dictionary) -> void:
	if run.is_terminal() or str(state.get("status", "")) != "complete":
		return
	# Both settlement and a stack-emptying challenge arrive here. Keep the
	# completed practice result on the table until the player deals again.
	if run.is_rourke_practice():
		state["blackjack_session"] = {}
		return
	var outcome := str(state.get("outcome", ""))
	var margin := int(state.get("margin", int(state.get("player_stack", 0)) - int(state.get("rourke_stack", 0))))
	run.narrative_flags["grand_casino_duel_outcome"] = outcome
	run.narrative_flags["grand_casino_showdown_margin"] = margin
	run.narrative_flags["grand_casino_showdown_success"] = outcome != GrandCasinoDuelModelScript.OUTCOME_TAKEN_OUT_BACK
	run.narrative_flags["grand_casino_duel_hands_played"] = JsonCoerceScript._copy_array(state.get("hands", [])).size()
	match outcome:
		GrandCasinoDuelModelScript.OUTCOME_WALK_OUT_CLEAN:
			var cashed_chips := run.grand_casino_chips
			if cashed_chips > 0:
				var cashout := CasinoFinance.settle_chip_cashout(run, cashed_chips, run.grand_casino_chip_exchange_rate())
				if not bool(cashout.get("ok", false)):
					return
			run.narrative_flags["grand_casino_duel_cashed_chip_amount"] = cashed_chips
			_complete_success(run, "Rourke closes the table. Linda cashes your casino chips and the elevator opens.")
		GrandCasinoDuelModelScript.OUTCOME_SHOWN_THE_DOOR:
			_complete_shown_door(run)
		_:
			var ending_reason := "Your duel stack is empty." if int(state.get("player_stack", 0)) <= 0 else "You finished below the margin needed to walk out."
			_complete_failure(run, "%s Security takes you through the back door." % ending_reason)


static func _complete_shown_door(run: RunState) -> void:
	var chip_amount := maxi(0, run.grand_casino_chips)
	var rules := JsonCoerceScript._copy_dict(run.grand_casino_duel_terms().get("rules", {}))
	var score_percent := clampi(int(rules.get("uncashed_chip_score_percent", 50)), 0, 100)
	var score_value := int(floor(float(chip_amount * score_percent) / 100.0))
	run.narrative_flags["grand_casino_walked_with_chips"] = true
	run.narrative_flags["grand_casino_uncashed_chip_amount"] = chip_amount
	run.narrative_flags["grand_casino_uncashed_chip_score_percent"] = score_percent
	run.narrative_flags["grand_casino_uncashed_chip_score_value"] = score_value
	run.narrative_flags["demo_finale_last_branch"] = GrandCasinoDuelModelScript.OUTCOME_SHOWN_THE_DOOR
	_return_crew_handoff(run)
	_clear_terminal_flags(run)
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_VICTORY
	var message := "Rourke opens the service door and closes the Cage. %d house chips leave cold in your pocket." % chip_amount
	var status := run.demo_objective_status()
	if not bool(status.get("grand_casino_objective", false)):
		status = {"id": RunState.GRAND_CASINO_OBJECTIVE_ID, "target_bankroll": run.bankroll, "victory_message": message}
	run._complete_demo_objective(status, message, {
		"finale_event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"finale_branch": GrandCasinoDuelModelScript.OUTCOME_SHOWN_THE_DOOR,
		"demo_victory_route": RunState.GRAND_CASINO_SHOWDOWN_ROUTE,
	})
	run._log_demo_finale_result(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, GrandCasinoDuelModelScript.OUTCOME_SHOWN_THE_DOOR, message, true)


static func _apply_pat_down(run: RunState, config: Dictionary) -> Dictionary:
	var pat_down_config := JsonCoerceScript._copy_dict(config.get("pat_down", {}))
	var pat_down := GrandCasinoShowdownModelScript.pat_down(
		run.inventory,
		pat_down_config,
		bool(run.narrative_flags.get("grand_casino_watched_cheat_evidence", false))
	)
	var confiscated := JsonCoerceScript._copy_array(pat_down.get("confiscated_items", []))
	for item_value in confiscated:
		while run.grand_casino_showdown_walk_item_index(str(item_value)) >= 0:
			run.remove_available_carried_item(str(item_value))
	run.narrative_flags["grand_casino_showdown_pat_down"] = pat_down.duplicate(true)
	run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN
	var tier := str(pat_down.get("tier", "clean"))
	var tier_messages := JsonCoerceScript._copy_dict(pat_down_config.get("tier_messages", {}))
	var message := str(tier_messages.get(tier, "Rourke's search ends."))
	run.log_story({
		"type": "grand_casino_showdown_pat_down",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"tier": tier,
		"contraband_items": JsonCoerceScript._copy_array(pat_down.get("contraband_items", [])),
		"surveillance_items": JsonCoerceScript._copy_array(pat_down.get("surveillance_items", [])),
		"confiscated_items": confiscated,
		"handicap": int(pat_down.get("handicap", 0)),
		"message": message,
	})
	if tier == "blatant":
		var seized := PackedStringArray()
		for item_value in confiscated:
			seized.append(str(item_value).replace("_", " ").capitalize())
		message = "%s Confiscated: %s." % [str(pat_down_config.get("blatant_failure_message", "Rourke ends the search.")), ", ".join(seized)]
		message += " A watched cheat with contraband ends the run." if bool(pat_down.get("watched_escalation", false)) else " The contraband ends the run before the first hand."
		run.narrative_flags["grand_casino_showdown_success"] = false
		_complete_failure(run, message)
	return {"tier": tier, "message": message, "pat_down": pat_down}


static func prepare_interrogation(run: RunState, config: Dictionary) -> void:
	_record_score(run, "pat_down", config)
	var interrogation_config := JsonCoerceScript._copy_dict(config.get("interrogation", {}))
	var beat_count := maxi(1, int(interrogation_config.get("beat_count", 3)))
	var attempt := maxi(1, int(run.narrative_flags.get("grand_casino_showdown_attempt", 1)))
	var evidence_rng := run.create_rng("grand_casino_showdown_interrogation").fork("attempt:%d:evidence" % attempt)
	var selected := GrandCasinoShowdownModelScript.select_evidence(
		run._grand_casino_showdown_fact_snapshot(),
		JsonCoerceScript._copy_array(interrogation_config.get("evidence", [])),
		beat_count,
		evidence_rng
	)
	var evidence_ids: Array = []
	for evidence_value in selected:
		if typeof(evidence_value) == TYPE_DICTIONARY:
			evidence_ids.append(str((evidence_value as Dictionary).get("id", "")))
	run.narrative_flags["grand_casino_showdown_interrogation_evidence"] = evidence_ids
	run.narrative_flags["grand_casino_showdown_interrogation_beat"] = 0
	run.narrative_flags["grand_casino_showdown_interrogation_answers"] = []
	run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION


static func _build_duel_terms(run: RunState, config: Dictionary, candidate: Dictionary = {}) -> Dictionary:
	var snapshot := run._grand_casino_showdown_fact_snapshot()
	var key := GrandCasinoShowdownModelScript.TIMING_FLAG
	snapshot[key] = run.narrative_flags.get(key, {})
	var answers := JsonCoerceScript._copy_array(run.narrative_flags.get("grand_casino_showdown_interrogation_answers", []))
	var evidence := JsonCoerceScript._copy_array(run.narrative_flags.get("grand_casino_showdown_interrogation_evidence", []))
	if not candidate.is_empty():
		answers.append(candidate)
		evidence = evidence.slice(0, answers.size())
		# The answer uses the current facts. Rourke sets the terms after seeing the edge.
		if candidate.choice_id == "take_the_edge":
			snapshot["watched_cheat"] = true
			snapshot["cheat_evidence"] = true
			snapshot["modifiers"] = run._grand_casino_run_facade._grand_casino_showdown_modifier_breakdown("take_the_edge")
	return GrandCasinoShowdownModelScript.build_duel_terms(
		snapshot,
		JsonCoerceScript._copy_dict(run.narrative_flags.get("grand_casino_showdown_pat_down", {})),
		answers,
		evidence,
		JsonCoerceScript._copy_dict(config.get("duel_terms", {}))
	)


static func _item_label(run: RunState, item_entry: Variant) -> String:
	var item_id := RunState._inventory_item_id(item_entry)
	var definition: Dictionary = item_entry if typeof(item_entry) == TYPE_DICTIONARY else run._item_definition(item_id)
	return str(definition.get("display_name", item_id.replace("_", " ").capitalize()))


static func apply_demo_finale_result(run: RunState, finale_data: Dictionary) -> Dictionary:
	if finale_data.is_empty():
		return run.demo_objective_status()
	var event_id := str(finale_data.get("event_id", run.narrative_flags.get("demo_finale_event_id", ""))).strip_edges()
	var branch := str(finale_data.get("branch", finale_data.get("outcome", ""))).strip_edges()
	var status := run.demo_objective_status()
	var default_message := str(status.get("victory_message", "You beat the house for now."))
	var message := str(finale_data.get("message", default_message)).strip_edges()
	if message.is_empty():
		message = default_message
	if event_id == RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID and ["win", "win_clean", "win_uncaught"].has(branch):
		return run.complete_grand_casino_high_roller_cashout({"success_message": message})
	match branch:
		"win", "win_clean", "win_uncaught":
			run._clear_demo_finale_pending(event_id)
			run._complete_demo_objective(status, message, {
				"finale_event_id": event_id,
				"finale_branch": branch,
				"demo_victory_route": str(finale_data.get("route", event_id)).strip_edges(),
			})
		"caught", "caught_cheating":
			run._clear_demo_finale_pending(event_id)
			run.narrative_flags["demo_finale_caught"] = true
			run.narrative_flags["demo_finale_last_branch"] = branch
			run.fail_run(RunState.FAILURE_POLICE_CAPTURE, message if not message.is_empty() else RunState.POLICE_CAPTURE_FAILURE_MESSAGE)
			run._log_demo_finale_result(event_id, branch, message, true)
		"lose", "lose_duel":
			run.narrative_flags["demo_finale_last_branch"] = branch
			run.narrative_flags["demo_finale_pending"] = run.has_liquid_run_funds()
			if not event_id.is_empty():
				run.narrative_flags["demo_finale_event_id"] = event_id
				run.narrative_flags["%s_pending" % event_id] = run.has_liquid_run_funds()
				run._ensure_current_event_id(event_id)
			if not run.has_liquid_run_funds():
				run._clear_demo_finale_pending(event_id)
				run.fail_run(RunState.FAILURE_BANKROLL_ZERO, RunState.BANKROLL_ZERO_FAILURE_MESSAGE)
				run._log_demo_finale_result(event_id, branch, RunState.BANKROLL_ZERO_FAILURE_MESSAGE, true)
			else:
				run._log_demo_finale_result(event_id, branch, message, false)
		_:
			run._log_demo_finale_result(event_id, "unknown", message, false)
	return run.demo_objective_status()


static func _complete_success(run: RunState, message: String) -> void:
	_return_crew_handoff(run)
	_clear_terminal_flags(run)
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_VICTORY
	var status := run.demo_objective_status()
	if not bool(status.get("grand_casino_objective", false)):
		status = {
			"id": RunState.GRAND_CASINO_OBJECTIVE_ID,
			"target_bankroll": run.bankroll,
			"victory_message": message,
		}
	run._complete_demo_objective(status, message, {
		"finale_event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"finale_branch": RunState.GRAND_CASINO_SHOWDOWN_ROUTE,
		"demo_victory_route": RunState.GRAND_CASINO_SHOWDOWN_ROUTE,
	})
	run._log_demo_finale_result(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, RunState.GRAND_CASINO_SHOWDOWN_ROUTE, message, true)


static func _complete_failure(run: RunState, message: String) -> void:
	var handoff_item_id := str(run.narrative_flags.get("grand_casino_showdown_crew_handoff_item_id", ""))
	if not handoff_item_id.is_empty():
		run.narrative_flags["grand_casino_showdown_crew_handoff_lost_on_failure"] = handoff_item_id
		run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_id")
		run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_entry")
		run.log_story({
			"type": "grand_casino_showdown_crew_handoff_lost",
			"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
			"item_id": handoff_item_id,
			"message": "The Crew cannot return the handoff after Rourke's ending.",
		})
	_clear_terminal_flags(run)
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_FAILURE
	run.narrative_flags["demo_finale_last_branch"] = RunState.FAILURE_CASINO_TAKEN_OUT_BACK
	run.fail_run(RunState.FAILURE_CASINO_TAKEN_OUT_BACK, message)
	run._log_demo_finale_result(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, RunState.FAILURE_CASINO_TAKEN_OUT_BACK, message, true)


static func _return_crew_handoff(run: RunState) -> void:
	var handoff_item_id := str(run.narrative_flags.get("grand_casino_showdown_crew_handoff_item_id", ""))
	if handoff_item_id.is_empty():
		return
	var item_entry := JsonCoerceScript._copy_dict(run.narrative_flags.get("grand_casino_showdown_crew_handoff_item_entry", {}))
	if not item_entry.is_empty():
		if RunState._inventory_item_id(item_entry) != handoff_item_id:
			return
		if not run.carries_item(handoff_item_id):
			run.inventory.append(item_entry.duplicate(true))
			run.invalidate_inventory_effect_cache()
	else:
		run.add_item(handoff_item_id)
	run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_id")
	run.narrative_flags.erase("grand_casino_showdown_crew_handoff_item_entry")
	run.narrative_flags["grand_casino_showdown_crew_handoff_returned"] = handoff_item_id
	run.log_story({
		"type": "grand_casino_showdown_crew_handoff_returned",
		"event_id": RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID,
		"item_id": handoff_item_id,
		"message": "The Crew returns the handoff outside the casino.",
	})


static func _clear_terminal_flags(run: RunState) -> void:
	run._clear_demo_finale_pending(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID)
	run.narrative_flags["grand_casino_showdown_pending"] = false
	run.narrative_flags["grand_casino_showdown_active"] = false
	run.narrative_flags["grand_casino_high_roller_ready"] = false
	run.narrative_flags["high_roller_cashout_pending"] = false
