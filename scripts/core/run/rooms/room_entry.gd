extends RefCounted

const BarPoolWager := preload("res://scripts/core/bar_pool_wager.gd")
const CasinoFloor := preload("res://scripts/core/run/casino/casino_floor.gd")
const CasinoRewards := preload("res://scripts/core/run/casino/casino_rewards.gd")
const CharacterChainModelScript := preload("res://scripts/core/characters/character_chain_model.gd")
const CharacterOfferModelScript := preload("res://scripts/core/characters/character_offer_model.gd")
const CrewHeistModelScript := preload("res://scripts/core/crew/crew_heist_model.gd")
const CrewStateModelScript := preload("res://scripts/core/crew/crew_state_model.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const MusicArrangement := preload("res://scripts/core/run/player/music_arrangement.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioFinalizer := preload("res://scripts/core/run/rooms/scenario_finalizer.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSequenceSchemaScript := preload("res://scripts/core/scenarios/scenario_sequence_schema.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")
const SecurityPressure := preload("res://scripts/core/run/player/security_pressure.gd")


static func is_inspector_closing_notice(entry: Dictionary) -> bool:
	if entry.get("type") != "event":
		return false
	return (entry.get("event_id") == "health_inspector" and entry.get("choice_id") == "finish_one") \
		or (entry.get("event_id") == "inspector_return" and entry.get("choice_id") == "refuse")


static func reconcile_health_inspector_venue_scope(run: RunState) -> bool:
	if int(run.narrative_flags.get("health_inspector_closing_actions", 0)) <= 0:
		return false
	var origin := str(run.narrative_flags.get("health_inspector_origin_environment_id", "")).strip_edges()
	if origin.is_empty():
		for index in range(run.story_log.size() - 1, -1, -1):
			var entry: Dictionary = run.story_log[index]
			if not is_inspector_closing_notice(entry):
				continue
			origin = str(entry.get("environment_id", "")).strip_edges()
			break
		if not origin.is_empty():
			run.narrative_flags["health_inspector_origin_environment_id"] = origin
	if origin.is_empty():
		return false
	if str(run.current_environment.get("id", "")) == origin:
		return true
	var layers := JsonCoerceScript._copy_dict(run.current_environment.get("layer_states", {}))
	for layer_value in layers.values():
		if typeof(layer_value) == TYPE_DICTIONARY and str((layer_value as Dictionary).get("id", "")) == origin:
			return true
	run.narrative_flags["health_inspector_closing_actions"] = 0
	return false


static func install_in_steps(run: RunState, environment_data: Dictionary, debug_timing: Dictionary = {},
		frame_boundary: Signal = Signal(), take_ownership := false) -> Dictionary:
	var perf_timing_enabled := not debug_timing.is_empty()
	var perf_stage_started_usec := Time.get_ticks_usec() if perf_timing_enabled else 0
	var previous_was_grand_casino := run._is_grand_casino_environment(run.current_environment)
	var destination_sequence_state := ScenarioSequenceRuntimeScript.normalize_state(environment_data.get("scenario_sequence_state", {}))
	var destination_is_revisit := environment_data.has("departed_game_clock_minutes") or not destination_sequence_state.is_empty() and (
		int(destination_sequence_state.get("boundary_serial", 0)) > 0
		or str(destination_sequence_state.get("status", ScenarioSequenceRuntimeScript.STATUS_ACTIVE)) != ScenarioSequenceRuntimeScript.STATUS_ACTIVE
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("command_receipts", [])).is_empty()
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("fact_receipts", [])).is_empty()
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("visit_receipts", [])).is_empty()
	)
	var departure_check := run.scenario_preflight_environment_change()
	if perf_timing_enabled:
		debug_timing["initial_preflight"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not bool(departure_check.get("ok", false)):
		return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(departure_check.get("errors", []))}
	if not run.current_environment.is_empty():
		# World publication also records the current layer and Grand room.
		var stored := await run.prepare_current_environment_membership_in_steps(false, frame_boundary)
		if not stored.get("ok", false):
			# Preserve local snapshots even when the world copy cannot be published.
			if run.is_layered_environment():
				run.store_current_environment_layer_state()
			if previous_was_grand_casino:
				run.store_grand_casino_room_environment(run.current_environment)
		var entered_minutes := maxi(0, int(run.current_environment.get("entered_game_clock_minutes", run.game_clock_minutes)))
		var stamped_departure := int(run.current_environment.get("departed_game_clock_minutes", -1))
		var departed_minutes := run.game_clock_minutes
		if stamped_departure >= entered_minutes and stamped_departure <= run.game_clock_minutes:
			departed_minutes = stamped_departure
		run.current_environment["departed_game_clock_minutes"] = maxi(entered_minutes, departed_minutes)
		run.capture_portable_ticket_piles_from_environment(run.current_environment, true)
		SecurityPressure.store_current_local_suspicion(run)
		run.environment_history.append(RunState._environment_history_entry(run.current_environment))
		run._compact_environment_history()
	if perf_timing_enabled:
		debug_timing["source_persist"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not frame_boundary.is_null():
		await frame_boundary
	CharacterOfferModelScript.expire_departure(run)
	if take_ownership:
		run.current_environment = SaveNormalization.normalize_owned_environment(environment_data)
	else:
		run.current_environment = SaveNormalization.normalize_environment(environment_data)
	_retain_world_sequences_bound_to_environment(run.current_environment)
	if perf_timing_enabled:
		debug_timing["destination_normalize"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	var destination_scenario_state := ScenarioEngineScript.normalize_state(run.current_environment.get("scenario_state", {}))
	var destination_scenario_targets_layer := destination_scenario_state.is_empty() or ScenarioEngineScript.state_targets_environment(destination_scenario_state, run.current_environment)
	if not destination_scenario_targets_layer:
		ScenarioEngineScript.deactivate_environment_sequence_projection(run.current_environment)
	elif bool(run.current_environment.get("scenario_semantic_ready", false)) or run.current_environment.has("scenario_sequence_state") or run.current_environment.has("scenario_sequence_migration"):
		ScenarioEngineScript.migrate_environment_sequence(
			run.current_environment,
			{},
			"%d:set_environment:%s" % [run.seed_value, str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", "")))]
		)
	if perf_timing_enabled:
		debug_timing["sequence_migration"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	var destination_node_id := str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", ""))).strip_edges()
	var destination_definition := run._seeded_scenario_definition_for_node_readonly(destination_node_id)
	if not destination_scenario_targets_layer:
		destination_definition = {}
	if perf_timing_enabled:
		debug_timing["sequence_definition_lookup"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if destination_definition.is_empty():
		destination_definition = ScenarioSession.sequence_definition_readonly(run)
	var destination_sequence_value: Variant = destination_definition.get("sequence", {})
	if typeof(destination_sequence_value) == TYPE_DICTIONARY and not (destination_sequence_value as Dictionary).is_empty():
		if perf_timing_enabled:
			debug_timing["sequence_definition_presence"] = Time.get_ticks_usec() - perf_stage_started_usec
			perf_stage_started_usec = Time.get_ticks_usec()
		run.current_environment.erase("scenario_semantic_ready")
		var persisted_inventory_matches := ScenarioFinalizer.persisted_scenario_inventory_matches_environment(run.current_environment)
		if not persisted_inventory_matches:
			run.current_environment.erase("scenario_semantic_inventory")
		run.current_environment.erase("scenario_base_interactions")
		run.current_environment.erase("scenario_base_actors")
		if not persisted_inventory_matches or not ScenarioFinalizer.base_producer_context_valid(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_base_producer_context", {}))):
			run.current_environment.erase("scenario_base_producer_context")
		run.current_environment.erase("scenario_semantic_action_digest")
		run.current_environment.erase("scenario_sequence_pending_visit_id")
	if perf_timing_enabled:
		debug_timing["sequence_definition_prepare"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not frame_boundary.is_null():
		await frame_boundary
	CharacterChainModelScript.apply_to_environment(run, run.current_environment)
	if perf_timing_enabled:
		debug_timing["character_chain"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not run._crew_heist_sync_live_table_event(CrewHeistModelScript.normalize_state(run.crew_heist_state)):
		return {
			"ok": false,
			"applied": false,
			"errors": ["Crew heist live-table membership could not be reconciled in the destination."],
		}
	if run.numbers_state != null and str(run.current_environment.get("archetype_id", "")) == "small_underground_casino":
		var posted_status := run.numbers_state.status()
		if bool(posted_status.get("posted", false)):
			run.numbers_state.reveal_number(int(posted_status.get("day", 0)), "punchline_post")
	run.current_environment.erase("departed_game_clock_minutes")
	CasinoRewards.reconcile_invitation_uniqueness(run)
	run.restore_portable_ticket_piles_to_environment(run.current_environment)
	run.current_environment["entered_game_clock_minutes"] = maxi(0, run.game_clock_minutes)
	if run._is_grand_casino_environment(run.current_environment):
		run.store_grand_casino_room_environment(run.current_environment)
	restore_forfeited_shelf(run)
	var next_environment := run.current_environment
	run.unlocked_travel = run._unique_strings(
		JsonCoerceScript._copy_array(next_environment.get("travel_hooks", [])) + JsonCoerceScript._copy_array(next_environment.get("next_archetypes", []))
	)
	SecurityPressure.activate_current_local_suspicion(run, false)
	SecurityPressure.record_heat_history(run, true)
	if previous_was_grand_casino and not run._is_grand_casino_environment(run.current_environment):
		run._clear_grand_casino_clean_cashout_ready()
	run.event_cadence_begin_visit(run.current_environment)
	if destination_is_revisit:
		run.scenario_reenter_current(run._event_cadence_visit_key(run.current_environment))
	MusicArrangement.begin_visit(run)
	CasinoRewards.initialize_objective_runtime(run)
	run._initialize_grand_casino_staffing()
	CasinoFloor.initialize(run)
	CasinoFloor.queue_entry_cue(run, previous_was_grand_casino)
	BarPoolWager.depart(run)
	run._evaluate_immediate_terminal_state()
	# Only the generator hands off a private room and immediately finalizes it.
	# The sequence publishes its completed room after applying the visit.
	if take_ownership and run._owned_turn_publication_depth == 0 and ScenarioSequenceSchemaScript.is_sequence(destination_definition):
		await RunState.RoomMembership.reconcile_manifest_in_steps(run, true, Signal(), true)
		# Publication also strips projected occupants from occupied base slots.
		if not RunState.RoomMembership._room_base_layout_without_projected_occupants(run).is_empty():
			run.publish_room_presentation()
	else:
		run.reconcile_current_environment_object_manifest(true)
	if perf_timing_enabled:
		debug_timing["destination_models"] = Time.get_ticks_usec() - perf_stage_started_usec
	CharacterOfferModelScript.synchronize(run)
	reconcile_health_inspector_venue_scope(run)
	return {"ok": true, "applied": true, "errors": []}


static func _retain_world_sequences_bound_to_environment(environment: Dictionary) -> void:
	if not environment.has(CrewWorldSequenceAdapterScript.CONTAINER_KEY):
		return
	var destination_node := str(environment.get("world_node_id", environment.get("archetype_id", environment.get("id", "")))).strip_edges()
	var container := JsonCoerceScript._copy_dict(environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
	var retained: Dictionary = {}
	for token_value in container.keys():
		var token := str(token_value)
		var entry := JsonCoerceScript._copy_dict(container.get(token_value, {}))
		var selector := JsonCoerceScript._copy_dict(entry.get("mount_selector", {}))
		if str(selector.get("node_id", "")).strip_edges() == destination_node:
			retained[token] = entry
	if retained.is_empty():
		environment.erase(CrewWorldSequenceAdapterScript.CONTAINER_KEY)
	else:
		environment[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = retained


static func layer_access_status(run: RunState, target_layer_id: String) -> Dictionary:
	var target_id := target_layer_id.strip_edges()
	if not run.is_layered_environment() or not JsonCoerceScript._string_array(JsonCoerceScript._copy_array(run.current_environment.get("layer_ids", []))).has(target_id):
		return {"available": false, "hidden": true, "reason": "That room is not part of this venue."}
	if target_id == str(run.current_environment.get("current_layer_id", "")):
		return {"available": false, "hidden": true, "reason": "You are already here."}
	var transition: Dictionary = {}
	for transition_value in JsonCoerceScript._copy_array(run.current_environment.get("layer_transitions", [])):
		if typeof(transition_value) == TYPE_DICTIONARY and str((transition_value as Dictionary).get("target_layer_id", "")) == target_id:
			transition = (transition_value as Dictionary).duplicate(true)
			break
	if transition.is_empty():
		return {"available": false, "hidden": true, "reason": "There is no door that way."}
	var discovery := JsonCoerceScript._copy_dict(run.current_environment.get("layer_discovery", {}))
	var already_discovered := bool(discovery.get(target_id, false))
	if already_discovered and not bool(transition.get("requires_current_access", false)) or not bool(transition.get("requires_discovered", false)) and JsonCoerceScript._copy_array(transition.get("access_paths", [])).is_empty():
		return {"available": true, "hidden": false, "access_method": "discovered" if already_discovered else "open", "discover_on_enter": false}
	for path_value in JsonCoerceScript._copy_array(transition.get("access_paths", [])):
		if typeof(path_value) != TYPE_DICTIONARY:
			continue
		var path: Dictionary = path_value
		if not _environment_layer_access_path_allows(run, path, discovery, target_id):
			continue
		return {
			"available": true,
			"hidden": false,
			"access_method": str(path.get("method", "access")),
			"discover_on_enter": not already_discovered,
		}
	var hidden := bool(transition.get("hidden_until_available", false))
	return {
		"available": false,
		"hidden": hidden,
		"locked": not hidden,
		"reason": str(transition.get("locked_reason", "The door stays shut.")),
	}


static func discover_layer(run: RunState, layer_id: String, method: String = "discovery") -> bool:
	var clean_id := layer_id.strip_edges()
	if not run.is_layered_environment() or not JsonCoerceScript._string_array(JsonCoerceScript._copy_array(run.current_environment.get("layer_ids", []))).has(clean_id):
		return false
	var discovery := JsonCoerceScript._copy_dict(run.current_environment.get("layer_discovery", {}))
	var was_discovered := bool(discovery.get(clean_id, false))
	discovery[clean_id] = true
	run.current_environment["layer_discovery"] = discovery
	var states := JsonCoerceScript._copy_dict(run.current_environment.get("layer_states", {}))
	for state_id_value in states.keys():
		var state := JsonCoerceScript._copy_dict(states.get(state_id_value, {}))
		state["layer_discovery"] = discovery.duplicate(true)
		states[state_id_value] = state
	run.current_environment["layer_states"] = states
	if not was_discovered:
		run.log_story({
			"type": "environment_layer_discovered",
			"environment_id": str(run.current_environment.get("id", "")),
			"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
			"layer": clean_id,
			"method": method.strip_edges(),
			"message": "A room inside the venue opens.",
		})
	return true


static func install_layer_state(run: RunState, layer_id: String, layer_state: Dictionary, library: ContentLibrary = null) -> bool:
	var target_id := layer_id.strip_edges()
	if not run.is_layered_environment() or layer_state.is_empty():
		return false
	run.store_current_environment_layer_state()
	var source := run.current_environment
	var states := JsonCoerceScript._copy_dict(source.get("layer_states", {}))
	var target := layer_state.duplicate(true)
	for key in ["environment_layer_schema_version", "default_layer_id", "layer_ids", "layer_discovery"]:
		target[key] = source.get(key)
	target["current_layer_id"] = target_id
	target["layer_states"] = states
	target["world_node_id"] = str(source.get("world_node_id", source.get("archetype_id", "")))
	target["world_map_travel"] = bool(source.get("world_map_travel", false))
	target["display_name"] = str(source.get("display_name", target.get("display_name", "")))
	target["turns"] = int(source.get("turns", target.get("turns", 0)))
	for clock_key in ["entered_game_clock_minutes", "departed_game_clock_minutes", "environment_visit_id", "night_instance_id", "context_instance_id", "environment_situation_cycle_id"]:
		if source.has(clock_key):
			target[clock_key] = source.get(clock_key)
	var scenario_state := ScenarioEngineScript.normalize_state(source.get("scenario_state", {}))
	if not scenario_state.is_empty():
		ScenarioEngineScript.reconcile_environment(target, scenario_state)
	run.current_environment = SaveNormalization.normalize_environment(target)
	if not scenario_state.is_empty() and not ScenarioEngineScript.state_targets_environment(scenario_state, run.current_environment):
		# Refresh room projections from older saves.
		ScenarioEngineScript.deactivate_environment_sequence_projection(run.current_environment)
	else:
		ScenarioEngineScript.migrate_environment_sequence(
			run.current_environment,
			{},
			"%d:layer:%s:%s" % [run.seed_value, str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", ""))), target_id]
		)
		if ScenarioSequenceSchemaScript.is_sequence(ScenarioSession.sequence_definition_readonly(run)):
			ScenarioSession.ensure_scenario_host_public_context(run)
			run.current_environment["scenario_sequence_pending_visit_id"] = str(run.current_environment.get("environment_visit_id", ""))
	CharacterChainModelScript.apply_to_environment(run, run.current_environment, library)
	run.reconcile_current_environment_object_manifest(true)
	return true


static func _environment_layer_access_path_allows(run: RunState, path: Dictionary, discovery: Dictionary, target_id: String) -> bool:
	if bool(path.get("requires_discovered", false)) and not bool(discovery.get(target_id, false)):
		return false
	var minimum_rank := str(path.get("min_crew_rank", "")).strip_edges()
	if not minimum_rank.is_empty():
		var rank_ids := CrewStateModelScript.RANK_IDS
		if not rank_ids.has(minimum_rank) or rank_ids.find(str(run.crew_standing().get("rank", "stranger"))) < rank_ids.find(minimum_rank):
			return false
	for flag_id in JsonCoerceScript._string_array(JsonCoerceScript._copy_array(path.get("flags_all", []))):
		if not _environment_layer_flag_truthy(run, flag_id):
			return false
	var flags_any := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(path.get("flags_any", [])))
	if not flags_any.is_empty():
		var found := false
		for flag_id in flags_any:
			if _environment_layer_flag_truthy(run, flag_id):
				found = true
				break
		if not found:
			return false
	return true


static func _environment_layer_flag_truthy(run: RunState, flag_id: String) -> bool:
	var value: Variant = run.story_flags.get(flag_id, run.narrative_flags.get(flag_id, false))
	return bool(value) if typeof(value) == TYPE_BOOL else int(value) != 0 if typeof(value) == TYPE_INT else not str(value).strip_edges().is_empty()


static func reconcile_tier_two_casino_spawn_eligibility(run: RunState) -> void:
	if run.world_map.is_empty():
		return
	var nodes_value: Variant = run.world_map.get("nodes", [])
	if typeof(nodes_value) != TYPE_ARRAY:
		return
	var visited_tier_one_casino_ids: Array = []
	var tier_two_casino_ids: Array = []
	var underground_visited := false
	var every_tier_two_casino_spawn_enabled := true
	for node_value in nodes_value as Array:
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		var node_id := str(node.get("id", "")).strip_edges()
		var node_kind := str(node.get("kind", "")).strip_edges().to_lower()
		var node_tier := maxi(1, int(node.get("tier", 1)))
		var visited := str(node.get("state", WorldMap.STATE_HIDDEN)) == WorldMap.STATE_VISITED
		if visited and node_tier == 1 and node_kind == "casino" and not visited_tier_one_casino_ids.has(node_id):
			visited_tier_one_casino_ids.append(node_id)
		if visited and node_id == RunState.TIER_TWO_UNDERGROUND_SOURCE_ID:
			underground_visited = true
		if node_tier == 2 and node_kind == "casino":
			tier_two_casino_ids.append(node_id)
			if not bool(node.get("route_spawn_open", false)):
				every_tier_two_casino_spawn_enabled = false
	if tier_two_casino_ids.is_empty():
		return
	var threshold_met := underground_visited or visited_tier_one_casino_ids.size() >= RunState.TIER_TWO_REQUIRED_TIER_ONE_CASINO_VISITS
	if not threshold_met:
		return
	if not every_tier_two_casino_spawn_enabled:
		run.world_map = WorldMap.enable_node_spawns(run.world_map, tier_two_casino_ids, WorldMap.take_owned_room)
	var qualifying_visited_ids := visited_tier_one_casino_ids.duplicate()
	if underground_visited and not qualifying_visited_ids.has(RunState.TIER_TWO_UNDERGROUND_SOURCE_ID):
		qualifying_visited_ids.append(RunState.TIER_TWO_UNDERGROUND_SOURCE_ID)
	run.world_map = WorldMap.discover_spawn_open_neighbors(run.world_map, qualifying_visited_ids, tier_two_casino_ids, WorldMap.take_owned_room)
	run.narrative_flags[RunState.TIER_TWO_LOCATION_SPAWN_FLAG] = true
	run.narrative_flags[RunState.TIER_TWO_LOCATION_SPAWN_REASON_FLAG] = "underground_visit" if underground_visited else "two_tier_one_casinos"
	run.narrative_flags[RunState.TIER_TWO_LOCATION_SPAWN_VISITS_FLAG] = visited_tier_one_casino_ids.duplicate()


static func restore_forfeited_shelf(run: RunState) -> void:
	if run.current_environment.is_empty() or run.sals_forfeited_item_ids.is_empty():
		return
	if bool(run.current_environment.get("meta_session", false)):
		return
	var archetype_id := str(run.current_environment.get("archetype_id", run.current_environment.get("id", ""))).strip_edges()
	var kind := str(run.current_environment.get("kind", "")).strip_edges()
	if archetype_id != RunState.PAWN_SHOP_ARCHETYPE_ID and kind != RunState.PAWN_SHOP_ARCHETYPE_ID:
		return
	var base_offers: Array = []
	for offer_value in SaveNormalization.normalize_item_offers(JsonCoerceScript._copy_array(run.current_environment.get("item_offers", []))):
		if typeof(offer_value) != TYPE_DICTIONARY:
			continue
		var offer := offer_value as Dictionary
		if bool(offer.get("forfeited_pawn_shelf", false)):
			continue
		base_offers.append(offer)
	var displayed := base_offers.duplicate(true)
	for item_value in run.sals_forfeited_item_ids:
		var item_id := str(item_value).strip_edges()
		if item_id.is_empty():
			continue
		var shelf_offer := _sals_forfeited_shelf_offer(run, item_id)
		if shelf_offer.is_empty():
			continue
		var existing_index := _offer_list_item_index(displayed, item_id)
		if existing_index >= 0:
			displayed[existing_index] = shelf_offer
		else:
			displayed.append(shelf_offer)
	run.current_environment["item_offers"] = displayed
	if run.current_environment.has("layout"):
		run.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(run.current_environment)


static func _sals_forfeited_shelf_offer(run: RunState, item_id: String) -> Dictionary:
	var definition := run._item_definition(item_id)
	if definition.is_empty():
		return {}
	var retail_price := maxi(1, int(definition.get("price_max", definition.get("price_min", 1))))
	return {
		"id": item_id,
		"display_name": str(definition.get("display_name", item_id)),
		"price": retail_price,
		"price_min": retail_price,
		"price_max": retail_price,
		"forfeited_pawn_shelf": true,
	}


static func _offer_list_item_index(offers: Array, item_id: String) -> int:
	for index in range(offers.size()):
		var offer_value: Variant = offers[index]
		if typeof(offer_value) == TYPE_DICTIONARY and str((offer_value as Dictionary).get("id", "")) == item_id:
			return index
	return -1
