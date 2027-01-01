class_name RunReportViewModel
extends RefCounted

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const OUTCOME_REGISTRY_PATH := "res://data/art/run_outcome_icons.json"
const BAG_GRANTS_FLAG := "_meta_bag_grants"
const BAG_SELECTED_FLAG := "_meta_bag_selected"
const BAG_FLUSHED_FLAG := "_meta_bag_grants_flushed"
const PLAYERS_CARD_REWARD_FLAG := "_meta_players_card_reward"
const PLAYERS_CARD_DESTROYED_FLAG := "_meta_players_card_destroyed"
const GRAND_CASINO_CHIPS_REWARD_FLAG := "_meta_grand_casino_chips_reward"
const PRESTIGE_RESULT_FLAG := "_meta_prestige_result"
const SAL_STOCK_SUMMARY_FLAG := "_sal_resale_stock_summary"
const TAKE_HOME_ITEM_EXTRACTED_FLAG := "victory_container_extracted"
const TAKE_HOME_ITEM_ID_FLAG := "victory_container_extracted_item_id"
const TAKE_HOME_ITEM_LINE_FLAG := "victory_container_extracted_line"
const RUN_MAP_BACKGROUND_PATH := "res://assets/art/map_backgrounds/cyberpunk_city_overhead.png"
const RUN_REPORT_MAP_BACKGROUND_PATH := RUN_MAP_BACKGROUND_PATH
const TutorialFlowScript := preload("res://scripts/core/tutorial_flow.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const CrewStateModelScript := preload("res://scripts/core/crew/crew_state_model.gd")
const CageEconomyModelScript := preload("res://scripts/core/casino/cage_economy_model.gd")
const MoneyFlowArchiveScript := preload("res://scripts/core/run_money_flow_archive.gd")

const CREW_MEMBER_LABELS := {
	"crew_rook": "Rook",
	"crew_velvet": "Velvet",
	"crew_knuckles": "Knuckles",
	"crew_switch": "Switch",
	"crew_mags": "Mags",
	"crew_bishop": "Bishop",
	"crew_lucky": "Lucky",
}
const GAME_LABELS := {
	"craps": "Craps",
	"coin_pusher": "Quarter Falls",
	"crew_draw_poker": "Back-Room Hold'em",
}


static func _scenario_summary(environment: Dictionary) -> Dictionary:
	var summary := {}
	for key in ["scenario_id", "scenario_display_name"]:
		if environment.has(key): summary[key] = environment[key]
	if environment.get("scenario_state") is Dictionary:
		var scenario := {}
		for key in ["id", "display_name"]:
			if environment.scenario_state.has(key): scenario[key] = environment.scenario_state[key]
		summary["scenario_state"] = scenario
	return summary


static func _crew_summary(run: RunState) -> Dictionary:
	# Career and the payout ledger only use public outcomes. Leave private
	# crew records and the save envelope out of both reports.
	var jobs := {}
	for id in run.crew_jobs:
		var job := _readonly_dict(run.crew_jobs[id])
		jobs[id] = {"status": str(job.get("status", "")), "outcome": str(job.get("outcome", ""))}
	var heist := RunState.CrewHeistModelScript.normalize_state(run.crew_heist_state)
	var result := {"trust": run.crew_trust_by_member.duplicate(), "jobs": jobs}
	if not heist.is_empty():
		result["crew_heist"] = {
			"status": heist.status, "plan_id": heist.plan_id,
			"outcome": heist.outcome, "payout": heist.payout,
		}
	return result


static func snapshot_run(run: RunState) -> Dictionary:
	var snapshot := {
		"seed_text": run.seed_text,
		"challenge_config": run.challenge_config.duplicate(),
		"run_status": run.run_status,
		"run_failure_reason": run.run_failure_reason,
		"run_failure_message": run.run_failure_message,
		"run_spending_score": run.run_spending_score,
		"bankroll": run.bankroll,
		"inventory": run.inventory.duplicate(),
		"debt": run.debt.duplicate(),
		"pending_bags": run.pending_bags.duplicate(true),
		"narrative_flags": RunState.CharacterOfferModelScript.snapshot_flags(run.narrative_flags),
		"crew_state": _crew_summary(run),
		"story_log": run.story_log.duplicate(),
		"story_log_archive_count": run.story_log_archive_count,
		"story_money_archive": run.story_money_archive.duplicate(true),
		"game_clock_minutes": run.game_clock_minutes,
		"event_cadence": run.event_cadence.duplicate(),
		"environment_history": run.environment_history.duplicate(),
		"suspicion": run.suspicion.duplicate(),
		"heat_history": run.heat_history.duplicate(),
	}
	if run.numbers_state != null:
		snapshot["numbers_state"] = {
			"slips": run.numbers_state.slips.duplicate(true),
			"fix_state": run.numbers_state.fix_state.duplicate(true),
		}
	# The ledger and replay need visit details, never the room's machines or layout.
	var current := _scenario_summary(run.current_environment)
	for key in ["id", "archetype_id", "world_node_id", "display_name"]:
		if run.current_environment.has(key): current[key] = run.current_environment[key]
	# An empty room lets replay end at the last recorded departure.
	if not run.current_environment.is_empty():
		current["entered_game_clock_minutes"] = run.current_environment.get("entered_game_clock_minutes", -1)
	snapshot["current_environment"] = current
	var map := run.world_map.duplicate(false)
	var nodes: Array = []
	for value in map.get("nodes", []):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = value.duplicate(false)
		if node.get("environment") is Dictionary:
			node["environment"] = _scenario_summary(node.environment)
		nodes.append(node)
	map["nodes"] = nodes
	snapshot["world_map"] = WorldMap.normalize(map)
	if run.town_state != null and run.town_state.living_world != null:
		snapshot["town_state"] = {"living_world": {"heard_by_node": run.town_state.living_world.heard_by_node.duplicate(true)}}
	return snapshot


static func build(run_data: Dictionary, catalogs: Dictionary = {}) -> Dictionary:
	var story_log := JsonCoerceScript._dictionary_array(run_data.get("story_log", []), false)
	var money_flow := build_money_flow(_money_story_with_recorded_heist_payout(run_data, story_log), catalogs, run_data.get("story_money_archive", {}), int(run_data.get("story_log_archive_count", 0)))
	var outcome := build_outcome(run_data, JsonCoerceScript._copy_dict(catalogs.get("outcomes", {})))
	var score := JsonCoerceScript._copy_dict(run_data.get("terminal_score", {}))
	if score.is_empty():
		var base := maxi(0, int(run_data.get("run_spending_score", 0)))
		var won := bool(outcome.won)
		var multiplier := RunState.TERMINAL_SCORE_VICTORY_MULTIPLIER if won else 1
		score = {"base_spending": base, "multiplier": multiplier, "score": base * multiplier}
	var end_game_clock_minutes := maxi(RunState.GAME_CLOCK_START_MINUTE, int(run_data.get("game_clock_minutes", RunState.GAME_CLOCK_START_MINUTE)))
	var timeline_heat_entries := _heat_entries_with_final_snapshot(run_data, end_game_clock_minutes)
	var world_map := _readonly_dict(run_data.get("world_map"))
	var timeline := build_timeline(
		timeline_heat_entries,
		world_map,
		maxi(0, int(JsonCoerceScript._copy_dict(run_data.get("event_cadence", {})).get("action_index", 0))),
		story_log,
		RunState.GAME_CLOCK_START_MINUTE,
		end_game_clock_minutes,
		JsonCoerceScript._dictionary_array(run_data.get("environment_history", []), false),
		JsonCoerceScript._copy_dict(run_data.get("current_environment", {}))
	)
	var report_map := build_report_map_snapshot(world_map, timeline)
	var item_catalog := _readonly_dict(catalogs.get("items"))
	return {
		"outcome": outcome,
		"closing_cash": int(run_data.get("bankroll", 0)),
		"score": {
			"money_put_to_work": int(score.get("base_spending", 0)),
			"winner_bonus": maxi(1, int(score.get("multiplier", 1))),
			"show_winner_bonus": bool(outcome.get("won", false)),
			"final_score": int(score.get("score", 0)),
		},
		"items": build_item_fates(_inventory_item_ids(run_data.get("inventory", [])), JsonCoerceScript._dictionary_array(run_data.get("debt", []), false), story_log, item_catalog),
		"take_home_item_reward": build_take_home_item_reward(run_data, item_catalog),
		"bag_reward": build_bag_reward(run_data),
		"meta_reward": build_meta_reward(run_data),
		"debts": build_debt_ledger(JsonCoerceScript._dictionary_array(run_data.get("debt", []), false), story_log),
		"money_rows": money_flow.rows,
		"money_coverage": money_flow.coverage,
		"release_0_6": build_release_ledger(run_data),
		"timeline": timeline,
		"map_snapshot": report_map,
		"seed": _player_facing_seed(run_data),
		"tutorial_failure": _is_tutorial_failure(run_data),
	}


static func build_release_ledger(run_data: Dictionary) -> Dictionary:
	var crew := _crew_ledger(run_data)
	var world := _world_ledger(run_data)
	var numbers := _numbers_ledger(run_data)
	var games := _games_ledger(run_data)
	var deliveries := _deliveries_ledger(run_data)
	var sections := [
		{"id": "crew", "title": "Crew", "rows": _crew_rows(crew)},
		{"id": "world", "title": "World", "rows": _world_rows(world)},
		{"id": "numbers", "title": "Numbers", "rows": _numbers_rows(numbers)},
		{"id": "games", "title": "Games", "rows": games.duplicate(true)},
		{"id": "deliveries", "title": "Deliveries", "rows": _delivery_rows(deliveries)},
	]
	return {
		"crew": crew,
		"world": world,
		"numbers": numbers,
		"games": games,
		"deliveries": deliveries,
		"sections": sections,
		"summary_lines": _ledger_summary_lines(crew, world, numbers, games, deliveries),
	}


static func release_profile_snapshot(run_data: Dictionary) -> Dictionary:
	var ledger := build_release_ledger(run_data)
	return {
		"crew": JsonCoerceScript._copy_dict(ledger.get("crew", {})),
		"world": JsonCoerceScript._copy_dict(ledger.get("world", {})),
		"numbers": JsonCoerceScript._copy_dict(ledger.get("numbers", {})),
		"deliveries": JsonCoerceScript._copy_dict(ledger.get("deliveries", {})),
	}


static func _crew_ledger(run_data: Dictionary) -> Dictionary:
	var crew_state := _readonly_dict(run_data.get("crew_state"))
	var trust := _readonly_dict(crew_state.get("trust"))
	var member_rows: Array = []
	var standing_index := 0
	for member_id_value in CrewStateModelScript.MEMBER_IDS:
		var member_id := str(member_id_value)
		var rank := CrewStateModelScript.rank_for_trust(maxi(0, int(trust.get(member_id, 0))))
		var rank_index := CrewStateModelScript.RANK_IDS.find(rank)
		standing_index = maxi(standing_index, rank_index)
		if rank != "stranger":
			member_rows.append({"id": member_id, "label": str(CREW_MEMBER_LABELS.get(member_id, member_id.replace("crew_", "").capitalize())), "standing": rank})
	var completed := 0
	var abandoned := 0
	var jobs := _readonly_dict(crew_state.get("jobs"))
	for job_value in jobs.values():
		if typeof(job_value) != TYPE_DICTIONARY or str((job_value as Dictionary).get("status", "")) != "resolved":
			continue
		var job_outcome := str((job_value as Dictionary).get("outcome", ""))
		if job_outcome == "success":
			completed += 1
		elif job_outcome == "abandoned":
			abandoned += 1
	var heist := _readonly_dict(crew_state.get("crew_heist"))
	var result := {
		"path_walked": not trust.is_empty() and _positive_value_count(trust) > 0 or not jobs.is_empty() or not heist.is_empty(),
		"standing": str(CrewStateModelScript.RANK_IDS[standing_index]),
		"members_met": member_rows,
		"jobs_completed": completed,
		"jobs_abandoned": abandoned,
	}
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var terminal_heist := str(run_data.get("run_status", "")) == RunState.RUN_STATUS_ENDED \
		and str(flags.get("demo_victory_route", "")) == RunState.CREW_HEIST_ROUTE \
		and str(heist.get("status", "")) == "completed"
	var ending_copy := str(flags.get("demo_victory_message", "")).strip_edges()
	if terminal_heist and ending_copy.to_lower().contains("the turn"):
		result["turn_resolution"] = ending_copy
	return result


static func _world_ledger(run_data: Dictionary) -> Dictionary:
	var visited := _visited_node_ids(run_data)
	var scenario_by_id := {}
	var current_environment := JsonCoerceScript._copy_dict(run_data.get("current_environment", {}))
	_record_scenario(scenario_by_id, current_environment)
	var world_map := _readonly_dict(run_data.get("world_map"))
	for node_value in JsonCoerceScript._dictionary_array(world_map.get("nodes", []), false):
		var node_id := str(node_value.get("id", "")).strip_edges()
		if not visited.has(node_id):
			continue
		_record_scenario(scenario_by_id, _readonly_dict(node_value.get("environment", node_value)))
	var scenarios: Array = scenario_by_id.values()
	scenarios.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	var notable_lookup := {}
	var sweeps := 0
	for entry in JsonCoerceScript._dictionary_array(run_data.get("story_log", []), false):
		if str(entry.get("type", "")) == "police_sweep_encounter":
			sweeps += 1
		var event_id := str(entry.get("event_id", "")).strip_edges()
		if not event_id.begins_with("scenario_"):
			continue
		var choice_id := str(entry.get("choice_id", "")).strip_edges()
		var outcome_id := "%s:%s" % [event_id, choice_id]
		notable_lookup[outcome_id] = {
			"id": outcome_id,
			"label": "%s / %s" % [event_id.trim_prefix("scenario_").replace("_", " ").capitalize(), choice_id.replace("_", " ").capitalize()],
		}
	var notable: Array = notable_lookup.values()
	notable.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	var living_world := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run_data.get("town_state", {})).get("living_world", {}))
	var rumors_proved_true := 0
	for target_value in JsonCoerceScript._copy_dict(living_world.get("heard_by_node", {})).keys():
		if visited.has(str(target_value)):
			rumors_proved_true += 1
	var end_minutes := maxi(RunState.GAME_CLOCK_START_MINUTE, int(run_data.get("game_clock_minutes", RunState.GAME_CLOCK_START_MINUTE)))
	return {
		"nights_survived": maxi(0, int(floor(float(end_minutes) / 1440.0))),
		"scenarios": scenarios,
		"notable_outcomes": notable,
		"sweeps_encountered": sweeps,
		"rumors_proved_true": rumors_proved_true,
	}


static func _numbers_ledger(run_data: Dictionary) -> Dictionary:
	var state := JsonCoerceScript._copy_dict(run_data.get("numbers_state", {}))
	var slips := JsonCoerceScript._dictionary_array(state.get("slips", []), false)
	var hits := 0
	for slip in slips:
		if str(slip.get("status", "")) == "settled" and bool(slip.get("won", false)):
			hits += 1
	return {
		"slips_placed": slips.size(),
		"hits": hits,
		"rig_route_used": str(JsonCoerceScript._copy_dict(state.get("fix_state", {})).get("status", "")) == "completed",
	}


static func _games_ledger(run_data: Dictionary) -> Array:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var tallies := JsonCoerceScript._copy_dict(flags.get("profile_games_played", run_data.get("games_played", {})))
	var rows: Array = []
	for game_id_value in tallies.keys():
		var game_id := str(game_id_value).strip_edges()
		var count := maxi(0, int(tallies.get(game_id_value, 0)))
		if game_id.is_empty() or count <= 0:
			continue
		rows.append({"id": game_id, "label": str(GAME_LABELS.get(game_id, game_id.replace("_", " ").capitalize())), "value": count})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	return rows


static func _deliveries_ledger(run_data: Dictionary) -> Dictionary:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	return {
		"runs_completed": maxi(0, int(flags.get("profile_delivery_runs_completed", 0))),
		"packages_lost": maxi(0, int(flags.get("profile_delivery_packages_lost", 0))),
	}


static func _crew_rows(crew: Dictionary) -> Array:
	var member_labels: Array[String] = []
	for member in JsonCoerceScript._dictionary_array(crew.get("members_met", []), false):
		member_labels.append(str(member.get("label", "")))
	var rows: Array = [
		{"label": "Path", "value": "Walked" if bool(crew.get("path_walked", false)) else "Untouched"},
		{"label": "Standing", "value": str(crew.get("standing", "stranger")).replace("_", " ").capitalize()},
		{"label": "Members met", "value": ", ".join(member_labels) if not member_labels.is_empty() else "None"},
		{"label": "Jobs", "value": "%d completed / %d abandoned" % [int(crew.get("jobs_completed", 0)), int(crew.get("jobs_abandoned", 0))]},
	]
	if crew.has("turn_resolution"):
		rows.append({"label": "The Turn", "value": str(crew.get("turn_resolution", ""))})
	return rows


static func _world_rows(world: Dictionary) -> Array:
	return [
		{"label": "Nights", "value": str(int(world.get("nights_survived", 0)))},
		{"label": "Scenarios", "value": str(JsonCoerceScript._copy_array(world.get("scenarios", [])).size())},
		{"label": "Aftermath", "value": str(JsonCoerceScript._copy_array(world.get("notable_outcomes", [])).size())},
		{"label": "Sweeps", "value": str(int(world.get("sweeps_encountered", 0)))},
		{"label": "True rumors", "value": str(int(world.get("rumors_proved_true", 0)))},
	]


static func _numbers_rows(numbers: Dictionary) -> Array:
	return [
		{"label": "Slips", "value": str(int(numbers.get("slips_placed", 0)))},
		{"label": "Hits", "value": str(int(numbers.get("hits", 0)))},
		{"label": "Rig route", "value": "Used" if bool(numbers.get("rig_route_used", false)) else "No"},
	]


static func _delivery_rows(deliveries: Dictionary) -> Array:
	return [
		{"label": "Runs completed", "value": str(int(deliveries.get("runs_completed", 0)))},
		{"label": "Packages lost", "value": str(int(deliveries.get("packages_lost", 0)))},
	]


static func _ledger_summary_lines(crew: Dictionary, world: Dictionary, numbers: Dictionary, games: Array, deliveries: Dictionary) -> Array:
	var lines: Array = [
		"Crew | path %s | %s | %d met | jobs %d complete/%d abandoned" % ["walked" if bool(crew.get("path_walked", false)) else "untouched", str(crew.get("standing", "stranger")).replace("_", " ").capitalize(), JsonCoerceScript._copy_array(crew.get("members_met", [])).size(), int(crew.get("jobs_completed", 0)), int(crew.get("jobs_abandoned", 0))],
		"World | %d nights | %d scenarios | %d aftermath | %d sweeps | %d true rumors" % [int(world.get("nights_survived", 0)), JsonCoerceScript._copy_array(world.get("scenarios", [])).size(), JsonCoerceScript._copy_array(world.get("notable_outcomes", [])).size(), int(world.get("sweeps_encountered", 0)), int(world.get("rumors_proved_true", 0))],
		"Numbers | %d slips | %d hits | rig %s" % [int(numbers.get("slips_placed", 0)), int(numbers.get("hits", 0)), "used" if bool(numbers.get("rig_route_used", false)) else "unused"],
		"Deliveries | %d complete | %d lost" % [int(deliveries.get("runs_completed", 0)), int(deliveries.get("packages_lost", 0))],
	]
	var game_parts: Array[String] = []
	for game in games:
		game_parts.append("%s %d" % [str(game.get("label", "Game")), int(game.get("value", 0))])
	lines.append("Games | %s" % ("No tables played" if game_parts.is_empty() else " | ".join(game_parts)))
	if crew.has("turn_resolution"):
		lines.append("The Turn | %s" % str(crew.get("turn_resolution", "")))
	return lines


static func _visited_node_ids(run_data: Dictionary) -> Array:
	var result: Array = []
	for value in JsonCoerceScript._copy_array(_readonly_dict(run_data.get("world_map")).get("visited_path", [])):
		_append_unique_string(result, str(value))
	for entry in JsonCoerceScript._dictionary_array(run_data.get("environment_history", []), false):
		_append_unique_string(result, str(entry.get("world_node_id", entry.get("archetype_id", entry.get("id", "")))))
	var current := JsonCoerceScript._copy_dict(run_data.get("current_environment", {}))
	_append_unique_string(result, str(current.get("world_node_id", current.get("archetype_id", current.get("id", "")))))
	return result


static func _record_scenario(target: Dictionary, environment: Dictionary) -> void:
	var state := JsonCoerceScript._copy_dict(environment.get("scenario_state", {}))
	var scenario_id := str(state.get("id", environment.get("scenario_id", ""))).strip_edges()
	if scenario_id.is_empty():
		return
	var label := str(state.get("display_name", environment.get("scenario_display_name", scenario_id.replace("_", " ").capitalize()))).strip_edges()
	target[scenario_id] = {"id": scenario_id, "label": label if not label.is_empty() else scenario_id.replace("_", " ").capitalize()}


static func _append_unique_string(target: Array, value: String) -> void:
	var clean := value.strip_edges()
	if not clean.is_empty() and not target.has(clean):
		target.append(clean)


static func _positive_value_count(values: Dictionary) -> int:
	var count := 0
	for value in values.values():
		if int(value) > 0:
			count += 1
	return count


static func build_meta_reward(run_data: Dictionary) -> Dictionary:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var won := outcome_kind(str(run_data.get("run_status","")), str(run_data.get("run_failure_reason","")), bool(flags.get("demo_victory",false))) == "win"
	var gold := int(flags.get("_meta_heist_gold", 0))
	if won and gold > 0:
		return {"visible": true, "kind": "heist_gold", "title": "%d gold" % gold, "prize": "%d gold" % gold, "detail": "Your cut of the heist, deposited at home."}
	var card := JsonCoerceScript._copy_dict(flags.get(PLAYERS_CARD_REWARD_FLAG, {}))
	var chips := JsonCoerceScript._copy_dict(flags.get(GRAND_CASINO_CHIPS_REWARD_FLAG, {}))
	var destroyed := JsonCoerceScript._dictionary_array(flags.get(PLAYERS_CARD_DESTROYED_FLAG, []), false)
	var prestige := JsonCoerceScript._copy_dict(flags.get(PRESTIGE_RESULT_FLAG, {}))
	var prestige_suffix := " · Prestige card retained" if bool(prestige.get("active", false)) else ""
	if won and not card.is_empty():
		var stamp := JsonCoerceScript._copy_dict(card.get("instance_data", {}))
		return {
			"visible": true,
			"kind": "players_card_minted",
			"prize": "%s Players Card" % str(stamp.get("tier_reached", "Gold")).capitalize(),
			"title": "CARD MINTED · %s" % str(card.get("display_name", "Grand Casino Players Card")),
			"detail": "%s · Score %d · Day %d · %s%s" % [str(stamp.get("tier_reached", "Gold")).capitalize(), int(stamp.get("final_score", 0)), int(stamp.get("days_survived", 1)), str(stamp.get("seed", "")), prestige_suffix],
			"instance_id": int(card.get("instance_id", 0)),
		}
	if won and not chips.is_empty():
		return {
			"visible": true,
			"kind": "grand_casino_chips",
			"prize": "%d Grand Casino chips" % int(chips.get("stack_amount", 0)),
			"title": "CHIPS KEPT · Grand Casino Chips ×%d" % maxi(0, int(chips.get("stack_amount", 0))),
			"detail": "Face value %d · Sal offers %d gold%s" % [maxi(0, int(chips.get("face_value", 0))), maxi(0, int(chips.get("fenced_gold_value", 0))), prestige_suffix],
			"instance_id": int(chips.get("instance_id", 0)),
		}
	if not destroyed.is_empty():
		return {
			"visible": true,
			"kind": "players_card_destroyed",
			"title": "CARD LOST FOREVER · Grand Casino Players Card",
			"detail": "The prestige card carried into this failed run was destroyed.",
			"instance_id": int(JsonCoerceScript._copy_dict(destroyed[0]).get("instance_id", 0)),
		}
	if bool(prestige.get("active", false)):
		return {
			"visible": true,
			"kind": "prestige_retained",
			"title": "PRESTIGE RUN · Players Card retained",
			"detail": "Recognition applied; the carried card returned safely.",
		}
	return {"visible": false}


static func has_kept_sealed_reward(flags: Dictionary) -> bool:
	return not str(flags.get(BAG_SELECTED_FLAG, "")).is_empty() or (bool(flags.get(BAG_FLUSHED_FLAG, false)) and not flags.get(BAG_GRANTS_FLAG, []).is_empty())


static func build_bag_reward(run_data: Dictionary) -> Dictionary:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var won := str(run_data.get("run_status", "")) == RunState.RUN_STATUS_ENDED and bool(flags.get("demo_victory", false))
	var choices: Array = []
	for marker_value in JsonCoerceScript._dictionary_array(run_data.get("pending_bags", []), false):
		var marker := JsonCoerceScript._copy_dict(marker_value)
		var marker_id := str(marker.get("marker_id", "")).strip_edges()
		if marker_id.is_empty():
			continue
		var display_name := str(marker.get("display_name", "Collection Bag")).strip_edges()
		if display_name.is_empty():
			display_name = "Collection Bag"
		var collection_name := str(marker.get("collection_display_name", marker.get("collection_id", "Collection"))).strip_edges()
		var tier_label := str(marker.get("tier_label", str(marker.get("tier", "")).capitalize())).strip_edges()
		choices.append({
			"marker_id": marker_id,
			"product": str(marker.get("product", "")),
			"series": str(marker.get("series", "")),
			"edition": str(marker.get("edition", "")),
			"icon_path": {"pack": "res://assets/art/scratch_tickets/ticket_pack.webp", "bundle": "res://assets/art/scratch_tickets/bundle_sleeve.webp",
				"booster": "res://assets/art/scratch_tickets/booster_liner.webp"}.get(marker.get("product", ""), "res://assets/art/items/bag.png"),
			"display_name": display_name,
			"collection_name": collection_name,
			"contents": marker.get("contents", ""),
			"tier_label": tier_label,
		})
	var stored_lines := JsonCoerceScript._string_array(flags.get(BAG_GRANTS_FLAG, []))
	var summary_lines := stored_lines.duplicate()
	var sal_line := str(flags.get(SAL_STOCK_SUMMARY_FLAG, "")).strip_edges()
	if not sal_line.is_empty() and not summary_lines.has(sal_line):
		summary_lines.append(sal_line)
	var flushed := bool(flags.get(BAG_FLUSHED_FLAG, false))
	if bool(flags.get(TAKE_HOME_ITEM_EXTRACTED_FLAG, false)) and not has_kept_sealed_reward(flags):
		return {"visible": false, "pending": false, "choices": [], "summary_lines": []}
	return {
		"visible": won and (not choices.is_empty() or flushed or not summary_lines.is_empty()),
		"pending": won and not flushed and not choices.is_empty(),
		"choices": choices,
		"summary_lines": summary_lines,
		"stored_lines": stored_lines,
		"stock_update": sal_line,
		"selected_marker_id": str(flags.get(BAG_SELECTED_FLAG, "")),
	}


static func build_take_home_item_reward(run_data: Dictionary, item_catalog: Dictionary = {}) -> Dictionary:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var won := str(run_data.get("run_status", "")) == RunState.RUN_STATUS_ENDED and bool(flags.get("demo_victory", false))
	var challenge := JsonCoerceScript._copy_dict(run_data.get("challenge_config", {}))
	var modifiers := JsonCoerceScript._copy_dict(challenge.get("modifiers", {}))
	var meta_enabled := RunState.meta_collection_enabled_for_state(challenge, str(run_data.get("run_status", "")), flags)
	var choices := carried_keepsake_choices(run_data.get("inventory", []), item_catalog, modifiers.get("meta_collection_loadout", []))
	var selected_id := str(flags.get(TAKE_HOME_ITEM_ID_FLAG, ""))
	var extracted := bool(flags.get(TAKE_HOME_ITEM_EXTRACTED_FLAG, false))
	if not extracted and has_kept_sealed_reward(flags):
		return {"visible": false, "pending": false, "choices": []}
	return {
		"visible": won and meta_enabled and (not choices.is_empty() or extracted),
		"pending": won and meta_enabled and not extracted and not choices.is_empty(),
		"choices": choices,
		"selected_item_id": selected_id,
		"selected_icon": ItemIconArt.path(str(item_catalog.get(selected_id, {}).get("asset_path", "")), selected_id),
		"summary_line": str(flags.get(TAKE_HOME_ITEM_LINE_FLAG, "")),
	}


static func carried_keepsake_choices(inventory: Array, item_catalog: Dictionary, loadout: Array) -> Array:
	var choices: Array = []
	var seen := {}
	for packed: Dictionary in loadout:
		seen[str(packed.get("id", ""))] = true
	for entry in inventory:
		if entry is Dictionary and (entry.has("meta_collection") or entry.has("wrapper_collectible") or entry.get("meta_loadout", false)):
			continue
		var id := str(entry.get("id", "") if entry is Dictionary else entry)
		var item: Dictionary = item_catalog.get(id, {})
		if seen.has(id) or not CollectionItemResolver.can_keep_run_item(item):
			continue
		seen[id] = true
		choices.append({"id": id, "display_name": str(item.display_name), "icon_path": ItemIconArt.path(str(item.get("asset_path", "")), id),
			"detail": str(item.get("description", "")), "capacity": int(item.get("container_capacity", 0))})
	return choices


static func _is_tutorial_failure(run_data: Dictionary) -> bool:
	if str(run_data.get("run_status", "")) != RunState.RUN_STATUS_FAILED:
		return false
	var config := JsonCoerceScript._copy_dict(run_data.get("challenge_config", {}))
	if TutorialFlowScript.is_tutorial_challenge(config):
		return true
	var modifiers := JsonCoerceScript._copy_dict(config.get("modifiers", {}))
	return bool(modifiers.get("tutorial_run", false))


static func outcome_kind(status: String, reason: String, victory: bool) -> String:
	if status == RunState.RUN_STATUS_FAILED:
		return "walkaway" if reason == RunState.FAILURE_ABANDONED else "loss"
	if status == RunState.RUN_STATUS_ENDED and victory:
		return "win"
	return "closed"


static func build_outcome(run_data: Dictionary, registry: Dictionary) -> Dictionary:
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	var kind := outcome_kind(str(run_data.get("run_status", "")), str(run_data.get("run_failure_reason", "")), bool(flags.get("demo_victory", false)))
	var won := kind == "win"
	var tutorial_failure := _is_tutorial_failure(run_data)
	var outcome_key := str(run_data.get("run_failure_reason", ""))
	if kind == "closed":
		outcome_key = "run_closed"
	if won:
		var victory_route := str(flags.get("demo_victory_route", ""))
		outcome_key = RunState.report_outcome_key_for_runtime(victory_route, str(flags.get("crew_heist_outcome", "")))
		if outcome_key.is_empty():
			outcome_key = "showdown_survived"
	var entries := JsonCoerceScript._copy_dict(registry.get("outcomes", registry))
	var definition := JsonCoerceScript._copy_dict(entries.get(outcome_key, {}))
	if definition.is_empty() and outcome_key == "heist_closed":
		definition = JsonCoerceScript._copy_dict(entries.get("showdown_survived", {}))
		definition["title"] = "The Score Broke"
		definition["how"] = "The crew left with the ending the room allowed."
	var title := str(definition.get("title", outcome_key.replace("_", " ").capitalize()))
	var how := str(run_data.get("run_failure_message", ""))
	if tutorial_failure:
		title = "First Night Interrupted"
		how = "That hand got away. Restart the tutorial, or start a normal run."
	if won:
		how = str(flags.get("demo_victory_message", definition.get("how", "You beat the house and made it out.")))
	elif how.strip_edges().is_empty():
		how = str(definition.get("how", "The run ended here."))
	var duel_outcome := str(flags.get("grand_casino_duel_outcome", ""))
	if duel_outcome != "" and flags.has("grand_casino_showdown_margin"):
		var margin := int(flags["grand_casino_showdown_margin"])
		var receipt := "Final table margin: %+d chips." % margin
		match duel_outcome:
			"walk_out_clean":
				receipt += " Cashed out %d casino chips." % int(flags.get("grand_casino_duel_cashed_chip_amount", 0))
			"shown_the_door":
				receipt += " Took home an uncashed rack of %d chips." % int(flags.get("grand_casino_uncashed_chip_amount", 0))
			"taken_out_back":
				receipt += " No rack or cash-out."
		how += " " + receipt
	var seam_line := ""
	if won and str(flags.get("demo_victory_route", "")) == RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID and bool(flags.get("act_two_seam_ready", false)):
		seam_line = RunState.GRAND_CASINO_ACT_TWO_SEAM_MESSAGE
		if how.find(seam_line) == -1:
			how = "%s %s" % [how.strip_edges(), seam_line]
	var environment := JsonCoerceScript._copy_dict(run_data.get("current_environment", {}))
	var environment_name := str(environment.get("display_name", environment.get("id", "Unknown room")))
	var total_minutes := maxi(0, int(run_data.get("game_clock_minutes", RunState.GAME_CLOCK_START_MINUTE)))
	return {
		"key": outcome_key,
		"kind": kind,
		"won": won,
		"title": title,
		"how": how,
		"seam_line": seam_line,
		"where": "%s · %s" % [environment_name, PlayerTextScript.format_game_clock(total_minutes, true, ", ")],
		"environment_name": environment_name,
		"venue_id": str(environment.get("archetype_id",environment.get("id",""))),
		"icon_key": str(definition.get("icon_key", outcome_key)),
		"icon_path": str(definition.get("icon_path", "res://assets/art/run_outcomes/%s.png" % str(definition.get("icon_key", outcome_key)))),
	}


static func _money_story_with_recorded_heist_payout(run_data: Dictionary, story_log: Array) -> Array:
	if str(run_data.get("run_status", "")) != "ended": return story_log
	var heist := _readonly_dict(_readonly_dict(run_data.get("crew_state")).get("crew_heist"))
	var flags := _readonly_dict(run_data.get("narrative_flags"))
	if str(heist.get("status", "")) != "completed" or str(heist.get("plan_id", "")) not in RunState.CrewHeistModelScript.PLAN_IDS \
			or not bool(flags.get("demo_victory", false)) or str(flags.get("crew_heist_outcome", "")) != str(heist.get("outcome", "")) \
			or str(flags.get("crew_heist_plan_id", "")) != str(heist.get("plan_id", "")):
		return story_log
	var payout: Variant = heist.get("payout")
	if typeof(payout) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(payout)) \
			or float(payout) < 0 or float(payout) > 9007199254740991.0 or floor(float(payout)) != float(payout):
		return story_log
	var archive := MoneyFlowArchiveScript.normalize_archive(run_data.get("story_money_archive", {}), int(run_data.get("story_log_archive_count", 0)))
	if int(archive.known_entry_count) != int(archive.archived_entry_count) or archive.sources.has("cash|crew_heist"):
		return story_log
	var ending_index := -1
	for index in range(story_log.size()):
		var row: Dictionary = story_log[index]
		if str(row.get("type", "")) != "demo_victory" or str(row.get("objective_id", "")) != "crew_heist": continue
		if ending_index >= 0 or str(row.get("finale_event_id", "")) != "heist_finale" \
				or str(row.get("demo_victory_route", "")) != "crew_heist" or not bool(row.get("ended", false)) \
				or str(row.get("finale_branch", "")) != str(heist.get("outcome", "")):
			return story_log
		for key in ["bankroll_delta", "currency_delta", "cash_delta", "chips_delta"]:
			if row.has(key): return story_log
		ending_index = index
	if ending_index < 0: return story_log
	# Money Flow reads these rows immediately. Only the payout row changes.
	var report_story := story_log.duplicate()
	var ending: Dictionary = story_log[ending_index]
	report_story[ending_index] = ending.merged({"label": "Heist payout", "currency": "cash", "currency_delta": int(payout), "bankroll_delta": int(payout)}, true)
	return report_story


static func build_money_flow(story_log: Array, catalogs: Dictionary = {}, raw_archive: Variant = {}, archive_count: int = 0) -> Dictionary:
	var summary := MoneyFlowArchiveScript.summarize(raw_archive, archive_count, story_log, {
		"chip_game_ids": RunState.GRAND_CASINO_CHIP_GAME_IDS,
		"grand_archetype_ids": RunState.GRAND_CASINO_ARCHETYPE_IDS,
	})
	var rows: Array = []
	for bucket_key in summary.sources:
		var source: Dictionary = summary.sources[bucket_key]
		rows.append({
			"key": source.key, "currency": source.currency, "net": int(source.net),
			"label": _source_label({"label": source.label_hint}, source, catalogs),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.currency != b.currency:
			return a.currency < b.currency
		var absolute_a := absi(int(a.net))
		var absolute_b := absi(int(b.net))
		return absolute_a > absolute_b if absolute_a != absolute_b else str(a.label) < str(b.label)
	)
	return {"rows": rows, "coverage": summary.coverage}


static func build_item_fates(inventory: Array, live_debt: Array, story_log: Array, item_catalog: Dictionary = {}) -> Dictionary:
	var owned_counts := {}
	for item_id in inventory:
		owned_counts[str(item_id)] = int(owned_counts.get(str(item_id), 0)) + 1
	var kept: Array = []
	for item_id_value in owned_counts.keys():
		var item_id := str(item_id_value)
		kept.append(_item_row(item_id, int(owned_counts[item_id]), "kept", 0, item_catalog))
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	var pawn_by_debt := {}
	for entry in live_debt:
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("debt_kind", "")) == "pawn":
			var debt_entry: Dictionary = entry
			pawn_by_debt[str(debt_entry.get("id", ""))] = _pawn_row(debt_entry, "still held", item_catalog)
	var sold_counts := {}
	var sold_totals := {}
	for value in story_log:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var entry_type := str(entry.get("type", ""))
		var debt_id := str(entry.get("debt_id", ""))
		if entry_type == "lender_hook":
			for debt_value in JsonCoerceScript._dictionary_array(entry.get("debt_changes", []), false):
				if str(debt_value.get("debt_kind", "")) == "pawn":
					pawn_by_debt[str(debt_value.get("id", ""))] = _pawn_row(debt_value, "still held", item_catalog)
		elif entry_type == "debt_paid" and not str(entry.get("collateral_item_id", "")).is_empty() and pawn_by_debt.has(debt_id):
			var redeemed: Dictionary = pawn_by_debt[debt_id]
			redeemed["fate"] = "redeemed"
			pawn_by_debt[debt_id] = redeemed
		elif entry_type == "debt_default" and pawn_by_debt.has(debt_id):
			var forfeited: Dictionary = pawn_by_debt[debt_id]
			forfeited["fate"] = "forfeited"
			pawn_by_debt[debt_id] = forfeited
		elif entry_type == "item_sale":
			var item_id := str(entry.get("item_id", "unknown_item"))
			sold_counts[item_id] = int(sold_counts.get(item_id, 0)) + 1
			sold_totals[item_id] = int(sold_totals.get(item_id, 0)) + maxi(0, int(entry.get("sale_price", entry.get("bankroll_delta", 0))))
	var pawned: Array = pawn_by_debt.values()
	pawned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	var sold: Array = []
	for item_id_value in sold_counts.keys():
		var item_id := str(item_id_value)
		sold.append(_item_row(item_id, int(sold_counts[item_id]), "sold", int(sold_totals.get(item_id, 0)), item_catalog))
	sold.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("label", "")) < str(b.get("label", "")))
	return {"kept": kept, "pawned": pawned, "sold": sold}


static func build_debt_ledger(live_debt: Array, story_log: Array) -> Array:
	var loans := {}
	for value in story_log:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var entry_type := str(entry.get("type", ""))
		if entry_type == "lender_hook":
			for debt_value in JsonCoerceScript._dictionary_array(entry.get("debt_changes", []), false):
				var loan := _loan_row(debt_value, str(entry.get("label", entry.get("id", "Lender"))))
				loans[str(loan.get("id", ""))] = loan
		elif entry_type == "grand_casino_chip_cashout" and int(entry.get("debt_paid", 0)) > 0 and int(entry.get("debt_remaining", -1)) == 0:
			var debt_id := CageEconomyModelScript.ATM_DEBT_ID
			if loans.has(debt_id):
				var loan := JsonCoerceScript._copy_dict(loans[debt_id])
				loan["outcome"] = "settled"
				loan["tone"] = "settled"
				loans[debt_id] = loan
		elif entry_type.begins_with("debt_"):
			var debt_id := str(entry.get("debt_id", ""))
			if debt_id.is_empty():
				continue
			var loan: Dictionary = JsonCoerceScript._copy_dict(loans.get(debt_id, {"id": debt_id, "lender": str(entry.get("lender_id", "Lender")).replace("_", " ").capitalize(), "amount": 0, "kind": "cash", "outcome": "outstanding", "tone": "outstanding"}))
			match entry_type:
				"debt_paid", "debt_favor_completed":
					loan["outcome"] = "redeemed" if not str(entry.get("collateral_item_id", "")).is_empty() else "settled"
					loan["tone"] = "settled"
				"debt_default":
					loan["outcome"] = "collateral kept" if str(loan.get("kind", "")) == "pawn" else "defaulted"
					loan["tone"] = "burned"
				"debt_favor_due", "debt_favor_refused":
					loan["outcome"] = "outstanding"
					loan["tone"] = "outstanding"
			loans[debt_id] = loan
	for value in live_debt:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var debt_entry: Dictionary = value
		var debt_id := str(debt_entry.get("id", ""))
		var existing := JsonCoerceScript._copy_dict(loans.get(debt_id, _loan_row(debt_entry, str(debt_entry.get("lender_id", "Lender")))))
		if str(debt_entry.get("debt_kind", "")) == "casino_marker":
			existing["amount"] = maxi(0, int(debt_entry.get("balance", 0)))
		existing["outcome"] = "still held" if str(debt_entry.get("debt_kind", "")) == "pawn" else "outstanding"
		existing["tone"] = "outstanding"
		loans[debt_id] = existing
	var rows: Array = loans.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("lender", "")) < str(b.get("lender", "")))
	return rows


static func _heat_entries_with_final_snapshot(run_data: Dictionary, end_game_clock_minutes: int) -> Array:
	var entries := JsonCoerceScript._dictionary_array(run_data.get("heat_history", []), false)
	var current_environment := JsonCoerceScript._copy_dict(run_data.get("current_environment", {}))
	var current_environment_id := str(current_environment.get("id", current_environment.get("world_node_id", current_environment.get("archetype_id", "")))).strip_edges()
	var current_world_node_id := _report_node_id_from_environment(current_environment)
	var current_environment_name := str(current_environment.get("display_name", current_environment_id.replace("_", " ").capitalize())).strip_edges()
	var cadence := JsonCoerceScript._copy_dict(run_data.get("event_cadence", {}))
	var suspicion := JsonCoerceScript._copy_dict(run_data.get("suspicion", {}))
	var final_sample := {
		"action_index": maxi(0, int(cadence.get("action_index", 0))),
		"game_clock_minutes": maxi(0, end_game_clock_minutes),
		"heat_value": clampi(int(suspicion.get("level", 0)), 0, 100),
		"environment_id": current_environment_id,
		"world_node_id": current_world_node_id,
		"environment_name": current_environment_name,
		"transition": false,
	}
	if entries.is_empty():
		entries.append(final_sample)
		return entries
	var last: Dictionary = entries[-1]
	var last_clock := int(last.get("game_clock_minutes", -1))
	var last_heat := int(last.get("heat_value", last.get("heat", -1)))
	var last_node_id := str(last.get("world_node_id", "")).strip_edges()
	if last_clock != int(final_sample["game_clock_minutes"]) \
		or last_heat != int(final_sample["heat_value"]) \
		or (not current_world_node_id.is_empty() and last_node_id != current_world_node_id):
		entries.append(final_sample)
	return entries


static func build_timeline(heat_entries: Array, world_map: Dictionary, final_action_index: int = 0, story_log: Array = [], start_game_clock_minutes: int = RunState.GAME_CLOCK_START_MINUTE, end_game_clock_minutes: int = -1, environment_history: Array = [], current_environment: Dictionary = {}) -> Dictionary:
	var samples := RunState.normalize_heat_history(heat_entries)
	if samples.is_empty():
		samples = [{"action_index": 0, "game_clock_minutes": start_game_clock_minutes, "heat_value": 0, "environment_id": "", "environment_name": "", "world_node_id": "", "transition": true}]
	var max_action := maxi(1, final_action_index)
	for sample in samples:
		max_action = maxi(max_action, int((sample as Dictionary).get("action_index", 0)))
	var start_clock := maxi(0, start_game_clock_minutes)
	var end_clock := end_game_clock_minutes
	if end_clock < start_clock:
		end_clock = start_clock + max_action * RunState.ACTION_CLOCK_MINUTES
	end_clock = maxi(start_clock, end_clock)
	var duration_minutes := maxi(1, end_clock - start_clock)
	var normalized_samples: Array = []
	var transitions: Array = []
	for sample_value in samples:
		var sample: Dictionary = sample_value
		var row := sample.duplicate(false)
		var sample_clock := int(sample.get("game_clock_minutes", -1))
		if sample_clock >= start_clock:
			row["progress"] = _clock_progress(sample_clock, start_clock, duration_minutes)
		else:
			row["progress"] = clampf(float(int(sample.get("action_index", 0))) / float(max_action), 0.0, 1.0)
		normalized_samples.append(row)
		if bool(sample.get("transition", false)):
			transitions.append(row)
	var nodes_by_id := {}
	for node_value in JsonCoerceScript._dictionary_array(world_map.get("nodes", []), false):
		nodes_by_id[str(node_value.get("id", ""))] = node_value
	var travel_entries: Array = []
	for entry_value in JsonCoerceScript._dictionary_array(story_log, false):
		if str(entry_value.get("type", "")) == "travel":
			travel_entries.append(entry_value)
	var visits := _recorded_visit_timeline(
		environment_history,
		current_environment,
		travel_entries,
		nodes_by_id,
		start_clock,
		end_clock,
		duration_minutes,
		max_action
	)
	# Only reconstruct the trip from map and story clues if the visit log is incomplete.
	if visits.is_empty():
		visits = _inferred_visit_timeline(
			world_map, transitions, travel_entries, environment_history, current_environment,
			nodes_by_id, start_clock, end_clock, duration_minutes, max_action
		)
	var path: Array = visits.path
	var keyframes: Array = visits.keyframes
	var segments: Array = visits.segments
	var bands: Array = []
	for segment_value in segments:
		var segment: Dictionary = segment_value
		if str(segment.get("kind", "")) != "dwell":
			continue
		bands.append({
			"environment_id": str(segment.get("node_id", "")),
			"label": str(segment.get("from_label", "Venue")),
			"start_progress": float(segment.get("start_progress", 0.0)),
			"end_progress": float(segment.get("end_progress", 0.0)),
			"color_index": int(segment.get("leg_index", 0)) % 6,
		})
	return {"max_action_index": max_action, "start_game_clock_minutes": start_clock, "end_game_clock_minutes": end_clock, "duration_minutes": end_clock - start_clock, "heat_samples": normalized_samples, "environment_bands": bands, "travel_keyframes": keyframes, "replay_segments": segments, "visited_node_ids": path, "precomputed": true}


static func _inferred_visit_timeline(
	world_map: Dictionary, transitions: Array, travel_entries: Array, environment_history: Array,
	current_environment: Dictionary, nodes_by_id: Dictionary, start_clock: int, end_clock: int,
	duration_minutes: int, max_action: int
) -> Dictionary:
	var path := _resolved_report_path(world_map, transitions, travel_entries, environment_history, current_environment)
	var keyframes: Array = []
	var segments: Array = []
	var arrival_clock := start_clock
	for index in range(path.size()):
		var node_id := str(path[index])
		var node := _readonly_dict(nodes_by_id.get(node_id))
		var label := str(node.get("display_name", node.get("label", node_id.replace("_", " ").capitalize())))
		var position := _readonly_dict(node.get("position"))
		keyframes.append({
			"node_id": node_id,
			"label": label,
			"action_index": int(round(_clock_progress(arrival_clock, start_clock, duration_minutes) * float(max_action))),
			"game_clock_minutes": arrival_clock,
			"progress": _clock_progress(arrival_clock, start_clock, duration_minutes),
			"position": {"x": float(position.get("x", 0.5)), "y": float(position.get("y", 0.5))},
		})
		if index + 1 >= path.size():
			_append_replay_segment(segments, "dwell", node_id, node_id, label, label, arrival_clock, end_clock, start_clock, duration_minutes, index)
			continue
		var next_node_id := str(path[index + 1])
		var next_node := _readonly_dict(nodes_by_id.get(next_node_id))
		var next_label := str(next_node.get("display_name", next_node.get("label", next_node_id.replace("_", " ").capitalize())))
		var travel_entry := _travel_entry_for_report_leg(travel_entries, node_id, next_node_id, index)
		var travel_minutes := maxi(1, int(travel_entry.get("travel_minutes", 1)))
		var next_arrival_clock := int(travel_entry.get("arrived_game_clock_minutes", -1))
		if next_arrival_clock < 0 and index + 1 < transitions.size():
			var transition_clock := int((transitions[index + 1] as Dictionary).get("game_clock_minutes", -1))
			if transition_clock >= 0:
				next_arrival_clock = transition_clock
		if next_arrival_clock < 0:
			var transition_progress := float((transitions[index + 1] as Dictionary).get("progress", float(index + 1) / float(maxi(1, path.size() - 1)))) if index + 1 < transitions.size() else float(index + 1) / float(maxi(1, path.size() - 1))
			next_arrival_clock = start_clock + int(round(transition_progress * float(duration_minutes)))
		next_arrival_clock = clampi(next_arrival_clock, arrival_clock, end_clock)
		var departure_clock := int(travel_entry.get("departed_game_clock_minutes", next_arrival_clock - travel_minutes))
		departure_clock = clampi(departure_clock, arrival_clock, next_arrival_clock)
		_append_replay_segment(segments, "dwell", node_id, node_id, label, label, arrival_clock, departure_clock, start_clock, duration_minutes, index)
		_append_replay_segment(segments, "travel", node_id, next_node_id, label, next_label, departure_clock, next_arrival_clock, start_clock, duration_minutes, index)
		arrival_clock = next_arrival_clock
	return {"path": path, "keyframes": keyframes, "segments": segments}


static func _resolved_report_path(world_map: Dictionary, transitions: Array, travel_entries: Array, environment_history: Array = [], current_environment: Dictionary = {}) -> Array:
	var map_path := JsonCoerceScript._string_array(world_map.get("visited_path", []))
	var recorded_path: Array = []
	for transition_value in transitions:
		if typeof(transition_value) != TYPE_DICTIONARY:
			continue
		_append_distinct_report_node(recorded_path, str((transition_value as Dictionary).get("world_node_id", "")))
	var traveled_path: Array = []
	for entry_value in travel_entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		_append_distinct_report_node(traveled_path, str(entry.get("from_world_node_id", "")))
		_append_distinct_report_node(traveled_path, str(entry.get("to_world_node_id", "")))
	var history_path: Array = []
	for history_value in environment_history:
		if typeof(history_value) != TYPE_DICTIONARY:
			continue
		_append_distinct_report_node(history_path, _report_node_id_from_environment(history_value as Dictionary))
	if not current_environment.is_empty():
		_append_distinct_report_node(history_path, _report_node_id_from_environment(current_environment))
	var path := history_path.duplicate()
	if path.is_empty():
		path = traveled_path.duplicate()
	if path.is_empty():
		path = recorded_path.duplicate()
	if path.is_empty():
		path = map_path.duplicate()
	_merge_missing_report_nodes(path, traveled_path)
	_merge_missing_report_nodes(recorded_path, traveled_path)
	_merge_missing_report_nodes(path, recorded_path)
	_merge_missing_report_nodes(path, map_path)
	var current_node_id := str(world_map.get("current_node_id", "")).strip_edges()
	if current_node_id.is_empty() and not current_environment.is_empty():
		current_node_id = _report_node_id_from_environment(current_environment)
	if not current_node_id.is_empty() and (path.is_empty() or str(path[-1]) != current_node_id):
		path.append(current_node_id)
	return path


static func _append_distinct_report_node(path: Array, node_id_value: String) -> void:
	var node_id := node_id_value.strip_edges()
	if node_id.is_empty() or (not path.is_empty() and str(path[-1]) == node_id):
		return
	path.append(node_id)


static func _report_node_id_from_environment(environment: Dictionary) -> String:
	for key in ["world_node_id", "archetype_id", "id"]:
		var node_id := str(environment.get(key, "")).strip_edges()
		if not node_id.is_empty():
			return node_id
	return ""


static func _merge_missing_report_nodes(path: Array, evidence_path: Array) -> void:
	for evidence_index in range(evidence_path.size()):
		var node_id := str(evidence_path[evidence_index]).strip_edges()
		if node_id.is_empty() or path.has(node_id):
			continue
		var insertion_index := path.size()
		var found_anchor := false
		for previous_index in range(evidence_index - 1, -1, -1):
			var previous_node_id := str(evidence_path[previous_index])
			var path_index := path.rfind(previous_node_id)
			if path_index >= 0:
				insertion_index = path_index + 1
				found_anchor = true
				break
		if not found_anchor:
			for next_index in range(evidence_index + 1, evidence_path.size()):
				var next_node_id := str(evidence_path[next_index])
				var path_index := path.find(next_node_id)
				if path_index >= 0:
					insertion_index = path_index
					break
		path.insert(insertion_index, node_id)


static func _travel_entry_for_report_leg(travel_entries: Array, from_node_id: String, to_node_id: String, preferred_index: int) -> Dictionary:
	for index in range(maxi(0, preferred_index), travel_entries.size()):
		var candidate: Dictionary = travel_entries[index]
		if str(candidate.get("from_world_node_id", "")) == from_node_id and str(candidate.get("to_world_node_id", "")) == to_node_id:
			return candidate.duplicate(false)
	for index in range(0, mini(maxi(0, preferred_index), travel_entries.size())):
		var candidate: Dictionary = travel_entries[index]
		if str(candidate.get("from_world_node_id", "")) == from_node_id and str(candidate.get("to_world_node_id", "")) == to_node_id:
			return candidate.duplicate(false)
	if preferred_index >= 0 and preferred_index < travel_entries.size():
		return (travel_entries[preferred_index] as Dictionary).duplicate(false)
	return {}


static func _append_replay_segment(segments: Array, kind: String, from_node_id: String, to_node_id: String, from_label: String, to_label: String, start_clock: int, end_clock: int, run_start_clock: int, duration_minutes: int, leg_index: int) -> void:
	var safe_start := maxi(run_start_clock, start_clock)
	var safe_end := maxi(safe_start, end_clock)
	if safe_end == safe_start and not segments.is_empty():
		return
	segments.append({
		"kind": kind,
		"node_id": from_node_id if kind == "dwell" else "",
		"from_node_id": from_node_id,
		"to_node_id": to_node_id,
		"from_label": from_label,
		"to_label": to_label,
		"start_game_clock_minutes": safe_start,
		"end_game_clock_minutes": safe_end,
		"start_progress": _clock_progress(safe_start, run_start_clock, duration_minutes),
		"end_progress": _clock_progress(safe_end, run_start_clock, duration_minutes),
		"leg_index": leg_index,
	})


static func _clock_progress(game_clock_minutes: int, start_clock: int, duration_minutes: int) -> float:
	return clampf(float(game_clock_minutes - start_clock) / float(maxi(1, duration_minutes)), 0.0, 1.0)


static func _recorded_visit_timeline(environment_history: Array, current_environment: Dictionary, travel_entries: Array, nodes_by_id: Dictionary, start_clock: int, end_clock: int, duration_minutes: int, max_action: int) -> Dictionary:
	var source_visits := JsonCoerceScript._dictionary_array(environment_history, false)
	if not current_environment.is_empty():
		var current_visit := current_environment.duplicate(false)
		current_visit["_report_current"] = true
		source_visits.append(current_visit)
	if source_visits.is_empty():
		return {}
	var visits: Array = []
	var previous_entered := -1
	for source_index in range(source_visits.size()):
		var source: Dictionary = source_visits[source_index]
		var node_id := _report_node_id_from_environment(source)
		var entered := int(source.get("entered_game_clock_minutes", -1))
		if node_id.is_empty() or entered < 0 or (previous_entered >= 0 and entered < previous_entered):
			return {}
		var is_current := bool(source.get("_report_current", false))
		var departed := end_clock if is_current else int(source.get("departed_game_clock_minutes", -1))
		if departed < entered:
			return {}
		if source_index + 1 < source_visits.size():
			var next_source: Dictionary = source_visits[source_index + 1]
			var next_entered := int(next_source.get("entered_game_clock_minutes", -1))
			if next_entered < entered or departed > next_entered:
				return {}
		var node := _readonly_dict(nodes_by_id.get(node_id))
		var label := str(node.get("display_name", node.get("label", source.get("display_name", node_id.replace("_", " ").capitalize()))))
		var position := _readonly_dict(node.get("position"))
		var visit := {
			"node_id": node_id,
			"label": label,
			"entered": entered,
			"departed": departed,
			"position": {"x": float(position.get("x", 0.5)), "y": float(position.get("y", 0.5))},
		}
		if not visits.is_empty() and str((visits[-1] as Dictionary).get("node_id", "")) == node_id:
			var previous: Dictionary = visits[-1]
			previous["departed"] = maxi(int(previous.get("departed", entered)), departed)
			visits[-1] = previous
		else:
			visits.append(visit)
		previous_entered = entered
	if visits.is_empty() or int((visits[0] as Dictionary).get("entered", start_clock + 1)) > start_clock:
		return {}
	var path: Array = []
	var keyframes: Array = []
	var segments: Array = []
	for index in range(visits.size()):
		var visit: Dictionary = visits[index]
		var node_id := str(visit.get("node_id", ""))
		var label := str(visit.get("label", node_id.replace("_", " ").capitalize()))
		var arrival_clock := clampi(int(visit.get("entered", start_clock)), start_clock, end_clock)
		var departure_clock := clampi(int(visit.get("departed", end_clock)), arrival_clock, end_clock)
		var next_visit: Dictionary = visits[index + 1] if index + 1 < visits.size() else {}
		var next_arrival_clock := clampi(int(next_visit.get("entered", departure_clock)), departure_clock, end_clock) if not next_visit.is_empty() else departure_clock
		if not next_visit.is_empty():
			var recorded_travel := _travel_entry_for_report_leg(
				travel_entries,
				node_id,
				str(next_visit.get("node_id", "")),
				index
			)
			var recorded_departure := int(recorded_travel.get("departed_game_clock_minutes", -1))
			var recorded_arrival := int(recorded_travel.get("arrived_game_clock_minutes", -1))
			if recorded_departure >= arrival_clock \
				and recorded_arrival > recorded_departure \
				and recorded_arrival == next_arrival_clock:
				departure_clock = recorded_departure
		path.append(node_id)
		keyframes.append({
			"node_id": node_id,
			"label": label,
			"action_index": int(round(_clock_progress(arrival_clock, start_clock, duration_minutes) * float(max_action))),
			"game_clock_minutes": arrival_clock,
			"progress": _clock_progress(arrival_clock, start_clock, duration_minutes),
			"position": JsonCoerceScript._copy_dict(visit.get("position", {})),
		})
		_append_replay_segment(segments, "dwell", node_id, node_id, label, label, arrival_clock, departure_clock, start_clock, duration_minutes, index)
		if index + 1 >= visits.size():
			continue
		var next_node_id := str(next_visit.get("node_id", ""))
		var next_label := str(next_visit.get("label", next_node_id.replace("_", " ").capitalize()))
		_append_replay_segment(segments, "travel", node_id, next_node_id, label, next_label, departure_clock, next_arrival_clock, start_clock, duration_minutes, index)
	return {"path": path, "keyframes": keyframes, "segments": segments}


static func build_report_map_snapshot(world_map: Dictionary, timeline: Dictionary) -> Dictionary:
	# Detach once before marking visited nodes and retaining the route edges.
	var report_map := world_map.duplicate(true)
	report_map["background_path"] = str(world_map.get("background_path", RUN_MAP_BACKGROUND_PATH))
	report_map["background_fill_canvas"] = true
	var path := JsonCoerceScript._string_array(timeline.get("visited_node_ids", world_map.get("visited_path", [])))
	# Repeated visits keep their legs, but each stop gets one map node.
	var first_visit_by_id := {}
	for index in path.size():
		var node_id: String = path[index]
		if not first_visit_by_id.has(node_id):
			first_visit_by_id[node_id] = index
	var source_nodes_by_id: Dictionary = {}
	for node_value in JsonCoerceScript._dictionary_array(report_map.get("nodes", []), false):
		var node_id := str(node_value.get("id", "")).strip_edges()
		if not node_id.is_empty():
			source_nodes_by_id[node_id] = node_value
	var stops := first_visit_by_id.keys()
	# Only missing stops need a position recovered from the replay.
	var timeline_positions_by_id := {} if source_nodes_by_id.has_all(stops) else _timeline_positions_by_id(timeline)
	var nodes: Array = []
	for node_id: String in stops:
		var node: Dictionary = source_nodes_by_id.get(node_id, {})
		if node.is_empty():
			node = _synthetic_report_node(node_id, first_visit_by_id[node_id], path.size(), timeline_positions_by_id.get(node_id, {}))
		node["state"] = "visited"
		node["travel_target"] = false
		node["travel_enabled"] = false
		nodes.append(node)
	var nodes_by_id := JsonCoerceScript.index_by_id(nodes)
	var edges: Array = []
	for edge_value in JsonCoerceScript._dictionary_array(report_map.get("edges", []), false):
		if first_visit_by_id.has(str(edge_value.get("a", ""))) and first_visit_by_id.has(str(edge_value.get("b", ""))):
			edges.append(edge_value)
	var edge_lookup: Dictionary = {}
	for edge_value in edges:
		if typeof(edge_value) != TYPE_DICTIONARY:
			continue
		var edge: Dictionary = edge_value
		edge_lookup[WorldMap.edge_id_for_nodes(str(edge.get("a", "")), str(edge.get("b", "")))] = true
	var route_geometry: Array = []
	for index in range(path.size() - 1):
		var a := str(path[index])
		var b := str(path[index + 1])
		var edge_id := WorldMap.edge_id_for_nodes(a, b)
		if not edge_id.is_empty() and not edge_lookup.has(edge_id):
			edges.append({"id": edge_id, "a": a, "b": b, "distance": "near", "report_path": true})
			edge_lookup[edge_id] = true
		_append_report_route_geometry(route_geometry, nodes_by_id, a, b)
	report_map["nodes"] = nodes
	report_map["edges"] = edges
	report_map["visited_path"] = path
	report_map["map_focus_node_ids"] = stops
	report_map["fit_all_nodes"] = true
	report_map["travel_paths"] = []
	report_map["route_path_geometry"] = route_geometry
	report_map["selected_node_id"] = ""
	if not path.is_empty():
		report_map["current_node_id"] = str(path[-1])
	return report_map


static func _timeline_positions_by_id(timeline: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for frame_value in JsonCoerceScript._dictionary_array(timeline.get("travel_keyframes", []), false):
		var node_id := str(frame_value.get("node_id", "")).strip_edges()
		if node_id.is_empty():
			continue
		result[node_id] = _readonly_dict(frame_value.get("position"))
	return result


static func _synthetic_report_node(node_id: String, index: int, count: int, position: Dictionary = {}) -> Dictionary:
	var safe_count := maxi(1, count)
	var fallback_x := 0.14 + 0.72 * (float(maxi(0, index)) / float(maxi(1, safe_count - 1)))
	var fallback_y := 0.52 + sin(float(maxi(0, index)) * 1.7) * 0.18
	return {
		"id": node_id,
		"archetype_id": node_id,
		"display_name": node_id.replace("_", " ").capitalize(),
		"position": {
			"x": clampf(float(position.get("x", fallback_x)), 0.0, 1.0),
			"y": clampf(float(position.get("y", fallback_y)), 0.0, 1.0),
		},
		"state": "visited",
	}


static func _append_report_route_geometry(result: Array, nodes_by_id: Dictionary, from_id: String, to_id: String) -> void:
	var from_node: Dictionary = nodes_by_id.get(from_id, {})
	var to_node: Dictionary = nodes_by_id.get(to_id, {})
	if from_node.is_empty() or to_node.is_empty():
		return
	var from_position: Dictionary = from_node.get("position", {}) if typeof(from_node.get("position", {})) == TYPE_DICTIONARY else {}
	var to_position: Dictionary = to_node.get("position", {}) if typeof(to_node.get("position", {})) == TYPE_DICTIONARY else {}
	result.append({
		"target_id": to_id,
		"path": [from_id, to_id],
		"enabled": true,
		"points": [
			{"id": from_id, "x": clampf(float(from_position.get("x", 0.5)), 0.0, 1.0), "y": clampf(float(from_position.get("y", 0.5)), 0.0, 1.0)},
			{"id": to_id, "x": clampf(float(to_position.get("x", 0.5)), 0.0, 1.0), "y": clampf(float(to_position.get("y", 0.5)), 0.0, 1.0)},
		],
	})


static func _last_at(entries: Array, key: String, progress: float) -> int:
	var low := 0
	var high := entries.size()
	while low < high:
		var middle := low + floori(float(high-low)/2.0)
		if float(entries[middle].get(key,0.0)) <= progress:
			low = middle+1
		else:
			high = middle
	return low-1


static func cursor_for_progress(timeline: Dictionary, progress: float) -> Dictionary:
	var p := clampf(progress,0.0,1.0)
	var frames: Array = timeline.get("travel_keyframes",[])
	var segments: Array = timeline.get("replay_segments",[])
	var samples: Array = timeline.get("heat_samples",[])
	var start := int(timeline.get("start_game_clock_minutes",RunState.GAME_CLOCK_START_MINUTE))
	var finish := maxi(start,int(timeline.get("end_game_clock_minutes",start)))
	var sample_index := _last_at(samples,"progress",p)
	var stop := maxi(0,_last_at(frames,"progress",p))
	var frame: Dictionary = frames[stop] if not frames.is_empty() else {}
	var segment_index := _last_at(segments,"start_progress",p)
	var segment: Dictionary = segments[segment_index] if segment_index>=0 else {}
	var traveling: bool = segment.get("kind")=="travel" and p<float(segment.get("end_progress",1.0))
	var from_id := str(segment.get("from_node_id","")) if traveling else str(frame.get("node_id",segment.get("to_node_id","")))
	var to_id := str(segment.get("to_node_id",from_id)) if traveling else from_id
	var label := str(frame.get("label",segment.get("to_label","")))
	var amount := 0.0
	if traveling:
		stop = int(segment.get("leg_index",stop))
		label = "%s to %s" % [segment.get("from_label",""),segment.get("to_label","")]
		amount = inverse_lerp(float(segment.start_progress),float(segment.end_progress),p)
	elif segments.is_empty() and stop+1<frames.size():
		var next: Dictionary = frames[stop+1]
		var since := float(frame.get("progress",0))
		var until := float(next.get("progress",1))
		if p>since and until>since:
			traveling = true
			amount = (p-since)/(until-since)
			to_id = str(next.get("node_id",from_id))
			label += " to "+str(next.get("label",to_id))
	var duration := -1
	if not segment.is_empty() and (traveling or (segment.get("kind")=="dwell" and str(segment.get("node_id",""))==from_id)):
		duration = maxi(0,int(segment.get("end_game_clock_minutes",0))-int(segment.get("start_game_clock_minutes",0)))
	var clock := roundi(lerpf(start,finish,p))
	return {"progress":p,"game_clock_minutes":clock,"action_index":roundi(p*maxi(1,int(timeline.get("max_action_index",1)))),
		"leg_index":stop,"phase":"travel" if traveling else "dwell","label":label,
		"from_id":from_id,"to_id":to_id,"amount":amount,"segment_minutes":duration,"sample_index":sample_index,
		"heat":int(samples[sample_index].get("heat_value",0)) if sample_index >= 0 else -1}


static func format_game_clock(game_clock_minutes: int) -> String:
	return PlayerTextScript.format_game_clock(game_clock_minutes)


static func load_outcome_registry() -> Dictionary:
	if not FileAccess.file_exists(OUTCOME_REGISTRY_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUTCOME_REGISTRY_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	if typeof(parsed) == TYPE_ARRAY:
		return {"outcomes": catalog_by_id(parsed as Array)}
	return {}


static func catalog_by_id(entries: Array) -> Dictionary:
	var result := {}
	for value in entries:
		if typeof(value) == TYPE_DICTIONARY:
			var entry: Dictionary = value
			result[str(entry.get("id", ""))] = entry
	return result


static func _source_label(entry: Dictionary, source: Dictionary, catalogs: Dictionary) -> String:
	var kind := str(source.get("kind", ""))
	var source_id := str(source.get("id", ""))
	if kind == "game":
		var games_value: Variant = catalogs.get("games", {})
		var games: Dictionary = games_value if typeof(games_value) == TYPE_DICTIONARY else {}
		var game := JsonCoerceScript._copy_dict(games.get(source_id, {}))
		return str(game.get("display_name", source_id.replace("_", " ").capitalize()))
	if kind == "travel": return "Travel"
	if str(source.get("key", "")) == "items_bought": return "Items bought"
	if str(source.get("key", "")) == "items_sold": return "Items sold"
	if kind == "service": return "Services"
	if kind == "event": return "Events"
	return str(entry.get("label", source_id.replace("_", " ").capitalize()))


static func _item_row(item_id: String, count: int, fate: String, price: int, item_catalog: Dictionary) -> Dictionary:
	var definition := _readonly_dict(item_catalog.get(item_id))
	return {"item_id": item_id, "label": str(definition.get("display_name", item_id.replace("_", " ").capitalize())), "count": maxi(1, count), "fate": fate, "price": price, "icon_path": ItemIconArt.path(str(definition.get("asset_path", "res://assets/art/items/%s.png" % str(definition.get("icon_key", item_id)))), item_id)}


static func _pawn_row(debt_entry: Dictionary, fate: String, item_catalog: Dictionary) -> Dictionary:
	var item_id := str(debt_entry.get("collateral_item_id", ""))
	var row := _item_row(item_id, 1, fate, 0, item_catalog)
	row["debt_id"] = str(debt_entry.get("id", ""))
	row["label"] = str(debt_entry.get("collateral_item_name", row.get("label", item_id)))
	return row


static func _loan_row(debt_entry: Dictionary, lender_label: String) -> Dictionary:
	var kind := str(debt_entry.get("debt_kind", "cash"))
	var amount := int(debt_entry.get("balance", 0)) if kind == "casino_marker" else int(debt_entry.get("principal", debt_entry.get("balance", 0)))
	return {"id": str(debt_entry.get("id", "")), "lender": lender_label.replace("_", " ").capitalize(), "amount": maxi(0, amount), "kind": kind, "outcome": "still held" if kind == "pawn" else "outstanding", "tone": "outstanding"}


static func _player_facing_seed(run_data: Dictionary) -> String:
	var challenge := JsonCoerceScript._copy_dict(run_data.get("challenge_config", {}))
	return "Hidden daily challenge" if bool(challenge.get("hidden_seed", false)) else str(run_data.get("seed_text", ""))


static func _readonly_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _inventory_item_ids(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value as Array:
		var item_id := str((entry as Dictionary).get("id", "")).strip_edges() if typeof(entry) == TYPE_DICTIONARY else str(entry).strip_edges()
		if not item_id.is_empty():
			result.append(item_id)
	return result
