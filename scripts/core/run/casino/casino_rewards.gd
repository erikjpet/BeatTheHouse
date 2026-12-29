extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")


static func record_game_result(run: RunState, result: Dictionary) -> void:
	if result.is_empty() or not bool(result.get("ok", false)):
		return
	if not run._is_grand_casino_environment(run.current_environment):
		return
	if str(result.get("game_id", "")).strip_edges().is_empty():
		return
	initialize_objective_runtime(run)
	var entry_bankroll := int(run.narrative_flags.get("grand_casino_entry_bankroll", run.grand_casino_total_money()))
	run.narrative_flags["grand_casino_net_winnings"] = run.grand_casino_total_money() - entry_bankroll
	run.narrative_flags["grand_casino_max_heat"] = maxi(
		int(run.narrative_flags.get("grand_casino_max_heat", 0)),
		run.suspicion_level()
	)
	var action_kind := str(result.get("action_kind", ""))
	var watch_status := run.pit_boss_watch_status(run.current_environment)
	var watched_or_bonused := (
		(bool(watch_status.get("active", false)) and bool(watch_status.get("watched", false)))
		or run._grand_casino_result_pit_boss_heat_bonus(result) > 0
	)
	if (action_kind == "cheat" or action_kind == "risky" or action_kind == "advantage") and watched_or_bonused:
		run.narrative_flags["grand_casino_attention_watched_risky"] = true
	if action_kind == "cheat":
		run.narrative_flags["grand_casino_open_cheat_actions"] = maxi(0, int(run.narrative_flags.get("grand_casino_open_cheat_actions", 0))) + 1
		run.narrative_flags["grand_casino_cheat_evidence"] = true
		if watched_or_bonused:
			run.narrative_flags["grand_casino_watched_cheat_evidence"] = true
			run.narrative_flags["grand_casino_attention_watched_cheat"] = true
	if not run._grand_casino_result_has_wager(result):
		return
	var games_played := maxi(0, int(run.narrative_flags.get("grand_casino_games_played", 0))) + 1
	run.narrative_flags["grand_casino_games_played"] = games_played


static func try_spawn_invitation_from_table_win(run: RunState, game_id: String, bankroll_delta: int, result: Dictionary) -> bool:
	if not RunState.GRAND_CASINO_TABLE_GAME_IDS.has(game_id):
		return false
	if bankroll_delta <= RunState.GRAND_CASINO_INVITATION_TABLE_WIN_THRESHOLD:
		return false
	if bool(run.narrative_flags.get("grand_casino_invite", false)) or bool(run.narrative_flags.get(RunState.GRAND_CASINO_INVITATION_TABLE_WIN_FLAG, false)):
		return false
	if run.current_environment.is_empty():
		return false
	var environment_id := str(run.current_environment.get("id", "")).strip_edges()
	var world_node_id := str(run.current_environment.get("world_node_id", run.current_world_node_id())).strip_edges()
	var invitation_message := "A host notices the $%d table win and leaves a High Roller Invitation nearby." % bankroll_delta
	run.narrative_flags[RunState.GRAND_CASINO_INVITATION_TABLE_WIN_FLAG] = true
	run.narrative_flags["grand_casino_invite_table_win_game_id"] = game_id
	run.narrative_flags["grand_casino_invite_table_win_amount"] = bankroll_delta
	run.narrative_flags["grand_casino_invite_table_win_environment_id"] = environment_id
	run.narrative_flags["grand_casino_invite_table_win_world_node_id"] = world_node_id
	reconcile_invitation_uniqueness(run)
	run.store_current_world_node_environment()
	run.log_story({
		"type": "grand_casino_invitation_table_win",
		"event_id": RunState.GRAND_CASINO_INVITATION_EVENT_ID,
		"game_id": game_id,
		"bankroll_delta": bankroll_delta,
		"environment_id": environment_id,
		"world_node_id": world_node_id,
		"message": invitation_message,
	})
	var result_deltas := JsonCoerceScript._copy_dict(result.get("deltas", {}))
	var messages := JsonCoerceScript._copy_array(result.get("messages", result_deltas.get("messages", [])))
	if not messages.has(invitation_message):
		messages.append(invitation_message)
	result["messages"] = messages
	var delta_messages := JsonCoerceScript._copy_array(result_deltas.get("messages", []))
	if not delta_messages.has(invitation_message):
		delta_messages.append(invitation_message)
	result_deltas["messages"] = delta_messages
	result["deltas"] = result_deltas
	result["grand_casino_invitation_spawned"] = true
	result["grand_casino_invitation_event_id"] = RunState.GRAND_CASINO_INVITATION_EVENT_ID
	return true


static func reconcile_invitation_uniqueness(run: RunState) -> void:
	var invitation_received := bool(run.narrative_flags.get("grand_casino_invite", false))
	var table_win_spawned := bool(run.narrative_flags.get(RunState.GRAND_CASINO_INVITATION_TABLE_WIN_FLAG, false))
	if not invitation_received and not table_win_spawned:
		return
	if not run.current_environment.is_empty():
		var keep_current := not invitation_received and _is_invitation_table_win_environment(run, run.current_environment)
		set_environment_event_presence(run.current_environment, RunState.GRAND_CASINO_INVITATION_EVENT_ID, keep_current)
	var raw_nodes: Variant = run.world_map.get("nodes")
	if not raw_nodes is Array:
		return
	var nodes: Array = raw_nodes
	var nodes_changed := false
	for index in range(nodes.size()):
		if typeof(nodes[index]) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = nodes[index]
		var stored_value: Variant = node.get("environment", {})
		if typeof(stored_value) != TYPE_DICTIONARY or (stored_value as Dictionary).is_empty():
			continue
		var stored: Dictionary = stored_value
		var keep_stored := not invitation_received and _is_invitation_table_win_environment(run, stored)
		if not nodes_changed:
			# Probe just the event lists on a shallow copy. The setter replaces
			# those lists and leaves the layout untouched with refresh disabled.
			if not set_environment_event_presence(stored.duplicate(false), RunState.GRAND_CASINO_INVITATION_EVENT_ID, keep_stored, false):
				continue
			nodes = nodes.duplicate(true)
			nodes_changed = true
		set_environment_event_presence(nodes[index].environment, RunState.GRAND_CASINO_INVITATION_EVENT_ID, keep_stored)
	if nodes_changed:
		run.world_map["nodes"] = nodes


static func _is_invitation_table_win_environment(run: RunState, environment: Dictionary) -> bool:
	var source_node_id := str(run.narrative_flags.get("grand_casino_invite_table_win_world_node_id", "")).strip_edges()
	var environment_node_id := str(environment.get("world_node_id", "")).strip_edges()
	if not source_node_id.is_empty() and environment_node_id == source_node_id:
		return true
	var source_environment_id := str(run.narrative_flags.get("grand_casino_invite_table_win_environment_id", "")).strip_edges()
	return not source_environment_id.is_empty() and str(environment.get("id", "")).strip_edges() == source_environment_id


static func set_environment_event_presence(environment: Dictionary, event_id: String, present: bool, refresh_layout: bool = true) -> bool:
	var event_ids := JsonCoerceScript._copy_array(environment.get("event_ids", []))
	var changed := false
	if present:
		if not event_ids.has(event_id):
			event_ids.append(event_id)
			changed = true
		var resolved_ids := JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))
		if resolved_ids.has(event_id):
			resolved_ids.erase(event_id)
			environment["resolved_event_ids"] = resolved_ids
			changed = true
	elif event_ids.has(event_id):
		event_ids.erase(event_id)
		changed = true
	if changed:
		environment["event_ids"] = event_ids
		if refresh_layout:
			environment["layout"] = EnvironmentInstance.ensure_generated_layout(environment)
	return changed


static func evaluate_objective_state(run: RunState, status: Dictionary) -> void:
	if not run._is_grand_casino_environment(run.current_environment):
		return
	initialize_objective_runtime(run)
	_update_players_card_state(run, status)
	status = run.demo_objective_status()
	if run.tutorial_main_floor_only():
		if bool(status.get("high_roller_ready", false)):
			_set_high_roller_ready(run, status)
		return
	if bool(status.get("showdown_pending", false)) or bool(status.get("showdown_active", false)):
		return
	if bool(status.get("dirty_money_showdown_ready", false)):
		run._trigger_grand_casino_showdown(status, "dirty_money")
		return
	if bool(status.get("heat_route_ready", false)):
		var forced_threshold := int(status.get("forced_showdown_heat_threshold", 95))
		var trigger_reason := "forced_heat" if run.suspicion_level() >= forced_threshold else "heat_attention"
		run._trigger_grand_casino_showdown(status, trigger_reason)
		return
	if bool(status.get("high_roller_ready", false)):
		_set_high_roller_ready(run, status)


static func _update_players_card_state(run: RunState, status: Dictionary) -> void:
	run.narrative_flags["grand_casino_net_winnings"] = int(status.get("grand_casino_net_winnings", run.narrative_flags.get("grand_casino_net_winnings", 0)))
	if not bool(status.get("players_card_eligible", true)):
		run.narrative_flags["grand_casino_players_card_ineligible"] = true
		run.narrative_flags["grand_casino_linda_look_away_available"] = false
		if str(run.narrative_flags.get("grand_casino_high_limit_access_method", "")) == "silver_card":
			run.narrative_flags["grand_casino_high_limit_access"] = false
			run.narrative_flags["grand_casino_high_limit_access_method"] = ""
		return
	run.narrative_flags["grand_casino_players_card_ineligible"] = false
	if bool(run.narrative_flags.get("grand_casino_players_card_ready_to_claim", false)):
		return
	var card_tier := run._grand_casino_players_card_awarded_tier()
	var config := run._grand_casino_objective_config(JsonCoerceScript._copy_dict(run.current_environment.get("demo_objective", {})))
	var next_definition := run._grand_casino_players_card_next_definition(config, card_tier)
	if next_definition.is_empty():
		return
	var total_games := maxi(0, int(run.narrative_flags.get("grand_casino_games_played", 0)))
	var total_net := int(run.narrative_flags.get("grand_casino_net_winnings", 0))
	var baseline_games := maxi(0, int(run.narrative_flags.get("grand_casino_players_card_segment_start_games", total_games)))
	var baseline_net := int(run.narrative_flags.get("grand_casino_players_card_segment_start_net_winnings", total_net))
	var segment_games := maxi(0, total_games - baseline_games)
	var segment_net := total_net - baseline_net
	var segment_max_heat := maxi(
		clampi(int(run.narrative_flags.get("grand_casino_players_card_segment_max_heat", run.suspicion_level())), 0, 100),
		run.suspicion_level()
	)
	run.narrative_flags["grand_casino_players_card_segment_games"] = segment_games
	run.narrative_flags["grand_casino_players_card_segment_net_winnings"] = segment_net
	run.narrative_flags["grand_casino_players_card_segment_max_heat"] = segment_max_heat
	var ready := (
		segment_games >= int(next_definition.get("min_games", 0))
		and segment_net >= int(next_definition.get("net_winnings", 0))
		and segment_max_heat <= int(next_definition.get("max_heat", 100))
	)
	if ready:
		run.narrative_flags["grand_casino_players_card_ready_to_claim"] = true
		run.narrative_flags["grand_casino_players_card_ready_tier"] = str(next_definition.get("id", ""))
		run.log_story({
			"type": "grand_casino_players_card_ready",
			"tier": str(next_definition.get("id", "")),
			"segment_games": segment_games,
			"segment_net_winnings": segment_net,
			"segment_max_heat": segment_max_heat,
			"message": "%s Players Card qualification is ready for Linda." % str(next_definition.get("label", "Next")),
		})


static func grant_players_card_tier(run: RunState, target_tier: String, queue_dialogue: bool) -> bool:
	var current_tier := run._grand_casino_players_card_awarded_tier()
	var current_index := run._grand_casino_players_card_tier_index(current_tier)
	var target_index := run._grand_casino_players_card_tier_index(target_tier)
	if target_index != current_index + 1:
		return false
	var config := run._grand_casino_objective_config(JsonCoerceScript._copy_dict(run.current_environment.get("demo_objective", {})))
	var tier_id := str(RunState.GRAND_CASINO_PLAYERS_CARD_TIERS[target_index])
	var definition := run._grand_casino_players_card_tier_definition(config, tier_id)
	_apply_players_card_tier_benefits(run, definition)
	run.narrative_flags["grand_casino_players_card_awarded_tier"] = tier_id
	run.narrative_flags["grand_casino_players_card_tier"] = tier_id
	run.narrative_flags["grand_casino_players_card_highest_tier"] = tier_id
	run.narrative_flags["grand_casino_players_card_ready_to_claim"] = false
	run.narrative_flags.erase("grand_casino_players_card_ready_tier")
	run.narrative_flags["grand_casino_players_card_segment_start_games"] = maxi(0, int(run.narrative_flags.get("grand_casino_games_played", 0)))
	run.narrative_flags["grand_casino_players_card_segment_start_net_winnings"] = int(run.narrative_flags.get("grand_casino_net_winnings", 0))
	run.narrative_flags["grand_casino_players_card_segment_games"] = 0
	run.narrative_flags["grand_casino_players_card_segment_net_winnings"] = 0
	run.narrative_flags["grand_casino_players_card_segment_max_heat"] = run.suspicion_level()
	run.log_story({
		"type": "grand_casino_players_card_tier",
		"tier": tier_id,
		"games_played": maxi(0, int(run.narrative_flags.get("grand_casino_games_played", 0))),
		"net_winnings": int(run.narrative_flags.get("grand_casino_net_winnings", 0)),
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"message": "Linda awards the %s Players Card tier." % tier_id.capitalize(),
	})
	if queue_dialogue and not run.is_tutorial_run() and RunState.GRAND_CASINO_LINDA_TIER_DIALOGUES.has(tier_id):
		var dialogue_id := str(RunState.GRAND_CASINO_LINDA_TIER_DIALOGUES[tier_id])
		run.enqueue_dialogue(dialogue_id, "dialogue:%s" % dialogue_id, RunState.GRAND_CASINO_LINDA_SPEAKER, "recognition", "players_card_tier", {
			"tier": tier_id,
			"environment_snapshot": RunState.environment_context_snapshot(run.current_environment),
		})
	return true


static func prepare_gold_review_start(run: RunState) -> Dictionary:
	if str(run.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return {"ok": false, "errors": ["Linda's Gold review starts at the Cage."]}
	initialize_objective_runtime(run)
	for tier in [RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE, RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER]:
		if not grant_players_card_tier(run, tier, false):
			return {"ok": false, "errors": ["The previous Players Card tiers could not be set up."]}
	var requirements := run.demo_objective_status()
	var games := maxi(0, int(requirements.get("players_card_next_min_games", 0)))
	var winnings := maxi(0, int(requirements.get("players_card_next_net_winnings", 0)))
	run.narrative_flags["grand_casino_games_played"] = int(run.narrative_flags.get("grand_casino_games_played", 0)) + games
	run.change_bankroll(winnings)
	var status := run.evaluate_environment_objective_state()
	if str(status.get("players_card_next_tier", "")) != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD or not bool(status.get("players_card_can_claim", false)):
		return {"ok": false, "errors": ["Linda's Gold review could not be made ready."]}
	return {"ok": true}


static func claim_players_card_tier(run: RunState) -> Dictionary:
	if str(run.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return {"ok": false, "message": "Linda awards Players Card tiers only at the Cage counter."}
	var status := run.demo_objective_status()
	if not bool(status.get("players_card_eligible", false)):
		return {"ok": false, "message": str(status.get("players_card_claim_block_reason", "Cheat evidence closed the Players Card program."))}
	if not bool(status.get("players_card_ready_to_claim", false)):
		return {"ok": false, "message": str(status.get("players_card_claim_block_reason", "The next tier is not ready."))}
	if not bool(status.get("players_card_can_claim", false)):
		return {"ok": false, "message": str(status.get("players_card_claim_block_reason", "Linda cannot issue the tier yet."))}
	var next_tier := str(status.get("players_card_next_tier", ""))
	if next_tier == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD:
		return {"ok": true, "review_required": true, "tier": next_tier, "message": "Linda is ready to complete the Gold review."}
	if not grant_players_card_tier(run, next_tier, true):
		return {"ok": false, "message": PlayerTextScript.support_message("The Players Card tier sequence is invalid.")}
	var message := "Linda awards the %s Players Card tier." % next_tier.capitalize()
	if next_tier == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER and _award_rare_crystal_ball(run):
		message += " She slips you a Crystal Ball."
	return {"ok": true, "tier": next_tier, "message": message, "status": run.demo_objective_status()}


static func _award_rare_crystal_ball(run: RunState) -> bool:
	if run.is_tutorial_run() or run.carries_item("crystal_ball"):
		return false
	var config := JsonCoerceScript._copy_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/crystal_ball/config.json")))
	var drop: Dictionary = config.get("rare_drop", {})
	var odds := int(drop.get("one_in", 0))
	if not bool(drop.get("enabled", false)) or odds < 1:
		return false
	# Silver can only be issued once. A separate stream keeps the cabinet RNG unchanged.
	var rng := RngStream.new()
	rng.configure(RngStream.derive_seed(run.rng_seed, 0, "crystal_ball:silver"))
	if rng.randi_range(1, odds) != 1:
		return false
	var home := WorldMap.node_by_id(run.world_map, str(run.home_state.get("home_node_id", "")))
	for container: Dictionary in home.get("environment", {}).get("home_containers", []):
		if container.get("items", []).has("crystal_ball"):
			return false
	RunState.ItemGrants.grant(run, "crystal_ball", "prize")
	return true


static func _apply_players_card_tier_benefits(run: RunState, definition: Dictionary) -> void:
	if definition.is_empty():
		return
	var tier_id := str(definition.get("id", ""))
	var granted_flag := "grand_casino_players_card_%s_benefits_granted" % tier_id
	if bool(run.narrative_flags.get(granted_flag, false)):
		return
	var chip_bonus := maxi(0, int(definition.get("chip_bonus", 0)))
	if chip_bonus > 0:
		run.grand_casino_chips += chip_bonus
		run.narrative_flags["grand_casino_entry_bankroll"] = int(run.narrative_flags.get("grand_casino_entry_bankroll", run.grand_casino_total_money() - chip_bonus)) + chip_bonus
		run._refresh_economy(true)
	var drink_comps := maxi(0, int(definition.get("drink_comps", 0)))
	if drink_comps > 0:
		run.narrative_flags["grand_casino_comp_drink_tokens"] = maxi(0, int(run.narrative_flags.get("grand_casino_comp_drink_tokens", 0))) + drink_comps
	var suite_rests := maxi(0, int(definition.get("suite_rests", 0)))
	if suite_rests > 0:
		run.narrative_flags["grand_casino_comp_suite_rests"] = maxi(0, int(run.narrative_flags.get("grand_casino_comp_suite_rests", 0))) + suite_rests
	if tier_id == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER:
		run.narrative_flags["grand_casino_high_limit_access"] = true
		run.narrative_flags["grand_casino_high_limit_access_method"] = "silver_card"
		if not bool(run.narrative_flags.get("grand_casino_linda_look_away_consumed", false)):
			run.narrative_flags["grand_casino_linda_look_away_available"] = true
	run.narrative_flags[granted_flag] = true


static func _set_high_roller_ready(run: RunState, status: Dictionary) -> void:
	var high_roller_event_id := str(status.get("high_roller_event_id", RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID)).strip_edges()
	if high_roller_event_id.is_empty():
		high_roller_event_id = RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_HIGH_ROLLER_READY
	run.narrative_flags["grand_casino_high_roller_ready"] = true
	run.narrative_flags["high_roller_cashout_pending"] = true
	run.narrative_flags["grand_casino_showdown_pending"] = false
	run.narrative_flags["demo_objective_id"] = str(status.get("id", RunState.GRAND_CASINO_OBJECTIVE_ID))
	run.narrative_flags["grand_casino_net_winnings"] = int(status.get("grand_casino_net_winnings", 0))
	if not run._story_log_has_type("grand_casino_high_roller_ready", high_roller_event_id):
		run.log_story({
			"type": "grand_casino_high_roller_ready",
			"event_id": high_roller_event_id,
			"objective_id": str(status.get("id", RunState.GRAND_CASINO_OBJECTIVE_ID)),
			"environment_id": str(run.current_environment.get("id", "")),
			"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
			"bankroll": run.bankroll,
			"grand_casino_chips": run.grand_casino_chips,
			"target_bankroll": int(status.get("high_roller_target_bankroll", status.get("target_bankroll", 0))),
			"net_winnings": int(status.get("grand_casino_net_winnings", 0)),
			"message": "Linda is ready to complete the Gold Players Card review.",
		})


static func complete_high_roller_cashout(run: RunState, config: Dictionary = {}) -> Dictionary:
	if run.run_status == RunState.RUN_STATUS_ENDED or run.run_status == RunState.RUN_STATUS_FAILED:
		return {"ok": false, "message": "The run is already over."}
	if str(run.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return {"ok": false, "message": "Linda completes the Gold review only at the Cage counter."}
	var status := run.demo_objective_status()
	if not bool(status.get("grand_casino_objective", false)):
		return {"ok": false, "message": "The Players Card is not available here."}
	if bool(status.get("showdown_pending", false)) or bool(status.get("showdown_active", false)):
		return {"ok": false, "message": "Rourke's call has priority now."}
	if run.grand_casino_atm_debt() > 0:
		return {"ok": false, "message": "Settle the $%d Grand Casino ATM marker before Linda can complete Gold." % run.grand_casino_atm_debt()}
	if not bool(status.get("high_roller_ready", false)) and not bool(run.narrative_flags.get("high_roller_cashout_pending", false)):
		run.evaluate_environment_objective_state()
		status = run.demo_objective_status()
	if not bool(status.get("high_roller_ready", false)) and not bool(run.narrative_flags.get("high_roller_cashout_pending", false)):
		return {"ok": false, "message": "The host is not ready to issue the Players Card yet."}
	if str(status.get("players_card_next_tier", "")) != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD or not bool(status.get("players_card_ready_to_claim", false)):
		return {"ok": false, "message": "Gold has not completed its sequential qualification segment."}
	if not grant_players_card_tier(run, RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD, false):
		return {"ok": false, "message": "Linda could not issue Gold without the prior Players Card tiers."}
	var high_roller_event_id := str(status.get("high_roller_event_id", RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID)).strip_edges()
	if high_roller_event_id.is_empty():
		high_roller_event_id = RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
	var message := str(config.get("success_message", RunState.GRAND_CASINO_HIGH_ROLLER_DEFAULT_SUCCESS_MESSAGE)).strip_edges()
	if message.is_empty():
		message = RunState.GRAND_CASINO_HIGH_ROLLER_DEFAULT_SUCCESS_MESSAGE
	run._clear_grand_casino_clean_cashout_ready()
	run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_VICTORY
	var victory_status := status.duplicate(true)
	victory_status["victory_message"] = message
	run._complete_demo_objective(victory_status, message, {
		"finale_event_id": high_roller_event_id,
		"finale_branch": RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID,
		"demo_victory_route": RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID,
	})
	run.narrative_flags["act_two_seam_ready"] = true
	if not run._story_log_has_type("act_two_seam_ready", RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID):
		run.log_story({
			"type": "act_two_seam_ready",
			"event_id": RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID,
			"route": RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID,
			"tier": RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD,
			"environment_id": str(run.current_environment.get("id", "")),
			"message": RunState.GRAND_CASINO_ACT_TWO_SEAM_MESSAGE,
		})
	run._log_demo_finale_result(high_roller_event_id, RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID, message, true)
	return {"ok": true, "success": true, "complete": true, "message": message, "status": run.demo_objective_status()}


static func initialize_objective_runtime(run: RunState) -> void:
	if not run._is_grand_casino_environment(run.current_environment):
		return
	var objective := JsonCoerceScript._copy_dict(run.current_environment.get("demo_objective", {}))
	if not run._is_grand_casino_objective(objective):
		return
	var had_sequential_card_state := run.narrative_flags.has("grand_casino_players_card_awarded_tier")
	var environment_id := RunState.GRAND_CASINO_ARCHETYPE_ID
	var previous_environment_id := str(run.narrative_flags.get("grand_casino_entry_environment_id", ""))
	if previous_environment_id != environment_id:
		run.narrative_flags["grand_casino_entry_environment_id"] = environment_id
		_apply_prestige_recognition(run)
		run.narrative_flags["grand_casino_entry_bankroll"] = run.grand_casino_total_money()
		run.narrative_flags["grand_casino_games_played"] = 0
		run.narrative_flags["grand_casino_max_heat"] = run.suspicion_level()
		run.narrative_flags["grand_casino_open_cheat_actions"] = 0
	if not run.narrative_flags.has("grand_casino_entry_bankroll"):
		run.narrative_flags["grand_casino_entry_bankroll"] = run.grand_casino_total_money()
	if not run.narrative_flags.has("grand_casino_games_played"):
		run.narrative_flags["grand_casino_games_played"] = 0
	var entry_bankroll := int(run.narrative_flags.get("grand_casino_entry_bankroll", run.grand_casino_total_money()))
	run.narrative_flags["grand_casino_net_winnings"] = run.grand_casino_total_money() - entry_bankroll
	if not run.narrative_flags.has("grand_casino_max_heat"):
		run.narrative_flags["grand_casino_max_heat"] = run.suspicion_level()
	else:
		run.narrative_flags["grand_casino_max_heat"] = maxi(int(run.narrative_flags.get("grand_casino_max_heat", 0)), run.suspicion_level())
	if not run.narrative_flags.has("grand_casino_open_cheat_actions"):
		run.narrative_flags["grand_casino_open_cheat_actions"] = 0
	if not run.narrative_flags.has("grand_casino_endgame_state"):
		run.narrative_flags["grand_casino_endgame_state"] = RunState.GRAND_CASINO_STATE_INCOMPLETE
	if not run.narrative_flags.has("grand_casino_high_roller_ready"):
		run.narrative_flags["grand_casino_high_roller_ready"] = false
	if not run.narrative_flags.has("high_roller_cashout_pending"):
		run.narrative_flags["high_roller_cashout_pending"] = false
	if not run.narrative_flags.has("grand_casino_showdown_pending"):
		run.narrative_flags["grand_casino_showdown_pending"] = false
	if not run.narrative_flags.has("grand_casino_showdown_active"):
		run.narrative_flags["grand_casino_showdown_active"] = false
	if bool(run.narrative_flags.get("grand_casino_showdown_active", false)):
		var showdown_step := str(run.narrative_flags.get("grand_casino_showdown_step", ""))
		if showdown_step.is_empty() or showdown_step == RunState.GRAND_CASINO_SHOWDOWN_STEP_PRESSURE:
			run.narrative_flags["grand_casino_showdown_step"] = RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK
			run.narrative_flags["grand_casino_showdown_ditch_used"] = false
	if not run.narrative_flags.has("grand_casino_comp_drink_tokens"):
		run.narrative_flags["grand_casino_comp_drink_tokens"] = 0
	if not run.narrative_flags.has("grand_casino_comp_suite_rests"):
		run.narrative_flags["grand_casino_comp_suite_rests"] = 0
	if not run.narrative_flags.has("grand_casino_linda_look_away_consumed"):
		run.narrative_flags["grand_casino_linda_look_away_consumed"] = false
	var total_games := maxi(0, int(run.narrative_flags.get("grand_casino_games_played", 0)))
	var total_net := int(run.narrative_flags.get("grand_casino_net_winnings", 0))
	if not had_sequential_card_state:
		var legacy_tier := str(run.narrative_flags.get("grand_casino_players_card_tier", RunState.GRAND_CASINO_PLAYERS_CARD_TIER_NONE)).strip_edges().to_lower()
		if not RunState.GRAND_CASINO_PLAYERS_CARD_TIERS.has(legacy_tier):
			legacy_tier = RunState.GRAND_CASINO_PLAYERS_CARD_TIER_NONE
		if bool(run.narrative_flags.get("high_roller_cashout_pending", false)) and legacy_tier == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD:
			run.narrative_flags["grand_casino_players_card_awarded_tier"] = RunState.GRAND_CASINO_PLAYERS_CARD_TIER_SILVER
			run.narrative_flags["grand_casino_players_card_ready_to_claim"] = true
			run.narrative_flags["grand_casino_players_card_ready_tier"] = RunState.GRAND_CASINO_PLAYERS_CARD_TIER_GOLD
		else:
			run.narrative_flags["grand_casino_players_card_awarded_tier"] = legacy_tier
			run.narrative_flags["grand_casino_players_card_ready_to_claim"] = false
	var awarded_tier := run._grand_casino_players_card_awarded_tier()
	run.narrative_flags["grand_casino_players_card_tier"] = awarded_tier
	if not run.narrative_flags.has("grand_casino_players_card_highest_tier"):
		run.narrative_flags["grand_casino_players_card_highest_tier"] = awarded_tier
	if not run.narrative_flags.has("grand_casino_players_card_segment_start_games"):
		run.narrative_flags["grand_casino_players_card_segment_start_games"] = total_games
	if not run.narrative_flags.has("grand_casino_players_card_segment_start_net_winnings"):
		run.narrative_flags["grand_casino_players_card_segment_start_net_winnings"] = total_net
	if not run.narrative_flags.has("grand_casino_players_card_segment_games"):
		run.narrative_flags["grand_casino_players_card_segment_games"] = 0
	if not run.narrative_flags.has("grand_casino_players_card_segment_net_winnings"):
		run.narrative_flags["grand_casino_players_card_segment_net_winnings"] = 0
	if not run.narrative_flags.has("grand_casino_players_card_segment_max_heat"):
		run.narrative_flags["grand_casino_players_card_segment_max_heat"] = run.suspicion_level()
	if not run.narrative_flags.has("grand_casino_players_card_ready_to_claim"):
		run.narrative_flags["grand_casino_players_card_ready_to_claim"] = false
	if bool(run.narrative_flags.get("grand_casino_players_card_ready_to_claim", false)) and not run.narrative_flags.has("grand_casino_players_card_ready_tier"):
		var config := run._grand_casino_objective_config(objective)
		var next_definition := run._grand_casino_players_card_next_definition(config, awarded_tier)
		run.narrative_flags["grand_casino_players_card_ready_tier"] = str(next_definition.get("id", ""))
	if bool(run.narrative_flags.get("grand_casino_cheat_evidence", false)) or bool(run.narrative_flags.get("grand_casino_watched_cheat_evidence", false)):
		run.narrative_flags["grand_casino_players_card_ineligible"] = true


static func _apply_prestige_recognition(run: RunState) -> void:
	var prestige := run.grand_casino_prestige_status()
	if not bool(prestige.get("active", false)) or bool(prestige.get("recognition_applied", false)):
		return
	var requested_delta := mini(0, int(prestige.get("recognition_heat_delta", 0)))
	var applied_delta := 0
	if requested_delta < 0:
		applied_delta = run.add_suspicion("grand_casino_prestige_recognition", requested_delta, "recognition", true, {
			"action_kind": "prestige_recognition",
			"environment_id": str(run.current_environment.get("id", "")),
			"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		})
	run.narrative_flags["grand_casino_prestige_recognition_applied"] = true
	run.narrative_flags["grand_casino_prestige_recognition_heat_delta"] = applied_delta
	run.log_story({
		"type": "grand_casino_prestige_recognition",
		"suspicion_delta": applied_delta,
		"message": "Linda recognizes the carried Players Card; the floor starts this visit with less attention.",
	})


static func sync_entry_bankroll_after_travel_result(run: RunState, result: Dictionary) -> void:
	if not run._is_grand_casino_environment(run.current_environment):
		return
	var action_kind := str(result.get("action_kind", "")).strip_edges()
	var result_type := str(result.get("type", "")).strip_edges()
	if action_kind != "travel" and result_type != "travel":
		return
	var destination_archetype_id := str(result.get("environment_archetype_id", result.get("to_archetype_id", ""))).strip_edges()
	if destination_archetype_id != RunState.GRAND_CASINO_ARCHETYPE_ID:
		return
	var environment_id := str(run.current_environment.get("id", RunState.GRAND_CASINO_ARCHETYPE_ID)).strip_edges()
	if str(run.narrative_flags.get("grand_casino_entry_bankroll_after_travel_environment_id", "")) == environment_id:
		return
	initialize_objective_runtime(run)
	run.narrative_flags["grand_casino_entry_bankroll"] = run.grand_casino_total_money()
	run.narrative_flags["grand_casino_net_winnings"] = 0
	run.narrative_flags["grand_casino_entry_bankroll_after_travel_environment_id"] = environment_id
