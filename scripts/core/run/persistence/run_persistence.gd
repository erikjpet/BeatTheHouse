extends RefCounted

const Alcohol := preload("res://scripts/core/run/player/alcohol.gd")
const CageEconomyModelScript := preload("res://scripts/core/casino/cage_economy_model.gd")
const CasinoFinance := preload("res://scripts/core/run/casino/casino_finance.gd")
const CasinoFloor := preload("res://scripts/core/run/casino/casino_floor.gd")
const CasinoRewards := preload("res://scripts/core/run/casino/casino_rewards.gd")
const CharacterOfferModelScript := preload("res://scripts/core/characters/character_offer_model.gd")
const CrewHeistModelScript := preload("res://scripts/core/crew/crew_heist_model.gd")
const CrewPokerModelScript := preload("res://scripts/core/crew/crew_poker_model.gd")
const CrewRecruitmentModelScript := preload("res://scripts/core/crew/crew_recruitment_model.gd")
const CrewStateModelScript := preload("res://scripts/core/crew/crew_state_model.gd")
const CrewTurnModelScript := preload("res://scripts/core/crew/crew_turn_model.gd")
const DeliveryJobs := preload("res://scripts/core/run/world/delivery_jobs.gd")
const DeliveryRunModelScript := preload("res://scripts/core/town/delivery_run_model.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")
const EventQueue := preload("res://scripts/core/run/rooms/event_queue.gd")
const HomeManagement := preload("res://scripts/core/run/player/home_management.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const MusicArrangement := preload("res://scripts/core/run/player/music_arrangement.gd")
const NumbersDesk := preload("res://scripts/core/run/world/numbers_desk.gd")
const RoomEntry := preload("res://scripts/core/run/rooms/room_entry.gd")
const RoomMembership := preload("res://scripts/core/run/rooms/room_membership.gd")
const RoomStorage := preload("res://scripts/core/run/persistence/room_storage.gd")
const RunMoneyFlowArchiveScript := preload("res://scripts/core/run_money_flow_archive.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")
const ScratchTicketWallet := preload("res://scripts/core/tickets/scratch_ticket_wallet.gd")
const SecurityPressure := preload("res://scripts/core/run/player/security_pressure.gd")
const TicketPiles := preload("res://scripts/core/run/player/ticket_piles.gd")
const TownStateScript := preload("res://scripts/core/town/town_state.gd")
const TravelJourneyReceiptScript := preload("res://scripts/core/town/travel_journey_receipt.gd")
const WorldSequences := preload("res://scripts/core/run/world/world_sequences.gd")


# Save normalization strips runtime room data. Actions that publish room
# changes also need the exact live rooms back if a later step fails.
static func capture_room_rollback(run: RunState) -> Dictionary:
	return {
		"run": run.to_dict(),
		"environment": run.current_environment.duplicate(true),
		"world": run.world_map.duplicate(true),
		"rooms": run.grand_casino_room_states.duplicate(true),
	}


static func restore_room_rollback(run: RunState, rollback: Dictionary) -> void:
	run.from_dict(rollback.run)
	run.current_environment = rollback.environment
	run.world_map = rollback.world
	run.grand_casino_room_states = rollback.rooms


static func schema_values(run: RunState) -> Dictionary:
	var result := {
		"seed_text": run.seed_text,
		"seed_value": run.seed_value,
		"rng_seed": run.rng_seed,
		"rng_state": run.rng_state,
		"challenge_config": run.challenge_config.duplicate(true),
		"bankroll": run.bankroll,
		"grand_casino_chips": run.grand_casino_chips,
		"grand_casino_atm_debt": run.grand_casino_atm_debt(),
		"economic_state": run.economic_state,
		"inventory": run.inventory.duplicate(true),
		"portable_ticket_piles": run.portable_ticket_piles.duplicate(true),
		"active_item_id": run.active_item_id,
		"debt": run.debt.duplicate(true),
		"sals_forfeited_item_ids": run.sals_forfeited_item_ids.duplicate(true),
		"suspicion": run.suspicion.duplicate(true),
		"baseline_luck": run._earned_baseline_luck,
		"drunk_level": run.drunk_level,
		"alcoholic_level": run.alcoholic_level,
		"pending_drunk_absorption": run.pending_drunk_absorption.duplicate(true),
		"drunk_distortion_suppression_turns": run.drunk_distortion_suppression_turns,
		"current_environment": RunState._environment_for_persistent_storage(run.current_environment, true, true),
		"world_map": WorldMap.normalize(run.world_map, RoomStorage.snapshot_world_room.bind(run)),
		"scenario_state_schema_version": ScenarioEngineScript.STATE_SCHEMA_VERSION,
		"scenario_recent_by_archetype": run.scenario_recent_by_archetype.duplicate(true),
		"environment_situation_cycles_by_node": run.environment_situation_cycles_by_node.duplicate(true),
		"grand_casino_room_states": run._grand_casino_room_states_for_save(),
		"grand_casino_staffing": run.grand_casino_staffing.duplicate(true),
		"rourke_current_room": run.rourke_current_room,
		"rourke_current_spot": run.rourke_current_spot,
		"rourke_facing": run.rourke_facing,
		"rourke_actions_until_move": run.rourke_actions_until_move,
		"rourke_off_floor_actions": run.rourke_off_floor_actions,
		"rourke_floor_action_index": run.rourke_floor_action_index,
		"linda_cage_state": run.linda_cage_snapshot(),
		"grand_casino_room_heat_accumulators": run.grand_casino_room_heat_accumulators.duplicate(true),
		"rival_cheaters": run.rival_cheaters.duplicate(true),
		"rival_cheater_day": run.rival_cheater_day,
		"rourke_escort_state": run.rourke_escort_state.duplicate(true),
		"pending_triggered_events": run.pending_triggered_events.duplicate(true),
		"pending_bags": run.pending_bags.duplicate(true),
		"active_triggered_event": run.active_triggered_event.duplicate(true),
		"event_cadence": EventQueue.normalize_event_cadence(run, run.event_cadence),
		"music_arrangement_state": MusicArrangement.normalize_arrangement_state(run.music_arrangement_state),
		"music_tempo_state": MusicArrangement.normalize_tempo_state(run.music_tempo_state),
		"music_choreography_state": MusicArrangement.normalize_choreography_state(run.music_choreography_state),
		"environment_history": run.environment_history.duplicate(true),
		"environment_history_archive_count": run.environment_history_archive_count,
		"travel_journey_receipt": TravelJourneyReceiptScript.normalize(run.travel_journey_receipt),
		"unlocked_travel": run.unlocked_travel.duplicate(true),
		"narrative_flags": run.narrative_flags.duplicate(true),
		"crystal_ball_memory": run.crystal_ball_memory.duplicate(true),
		"story_flags": run.story_flags.duplicate(true),
		"story_log": SaveNormalization.normalize_story_log(run.story_log),
		"story_log_archive_count": run.story_log_archive_count,
		"story_money_archive": run.story_money_archive.duplicate(true),
		"crew_state": run._crew_state_for_save(true, false),
		"scenario_host_transaction_ledger": run.scenario_host_transaction_ledger.duplicate(true),
		"world_sequence_registrations": run.world_sequence_registrations.duplicate(true),
		"active_delivery_run": run.active_delivery_run.duplicate(true),
		"numbers_state": run.numbers_state.snapshot() if run.numbers_state != null else {},
		"heat_history": RunState.normalize_heat_history(run.heat_history),
		"town_state": run.town_state.snapshot() if run.town_state != null else {},
		"simulation_msec": run.simulation_msec,
		"surface_clock_checkpoint_msec": run.surface_clock_checkpoint_msec,
		"game_clock_minutes": run.game_clock_minutes,
		"grand_casino_atm_interest_boundary_index": run.grand_casino_atm_interest_boundary_index,
		"grand_casino_atm_interest_notifications": run.grand_casino_atm_interest_notifications.duplicate(true),
		"closing_time_state": SaveNormalization.normalize_closing_time_state(run.closing_time_state),
		"act": run.act_marker(),
		"act_index": run.act_marker(),
		"home_state": HomeManagement.normalize_state(run.home_state),
		"run_status": run.run_status,
		"run_failure_reason": run.run_failure_reason,
		"run_failure_message": run.run_failure_message,
		"run_spending_score": run.run_spending_score,
	}
	return result


# A single-threaded save can keep the frozen surface and its cache
# identity across frames. Placement edits replace the entire revision.
# Workers still get a private map and the digest from capture.
static func _autosave_placement(environment: Dictionary) -> Dictionary:
	var surface := EnvironmentPlacementScript.surface_map(environment)
	return {
		"slot_map_digest": EnvironmentSlotBinder.cached_slot_map_digest(surface),
		"surface_json": PackedByteArray() if OS.has_feature("nothreads") else EnvironmentInstance.cached_surface_json(surface),
		"surface_map": surface if OS.has_feature("nothreads") and surface.is_read_only() else surface.duplicate(true),
	}


static func queue_autosave_room(rooms: Array[Dictionary], owner: Dictionary, key: Variant, active: bool) -> void:
	var body: Variant = owner.get(key)
	if not body is Dictionary or body.is_empty():
		return
	var layers := {}
	for layer_id in body.get("layer_states", {}):
		var layer: Variant = body["layer_states"][layer_id]
		if layer is Dictionary:
			var layer_shell: Dictionary = layer.duplicate(false)
			layer_shell.erase("layer_states")
			layers[layer_id] = _autosave_placement(layer_shell)
	rooms.append({"owner": owner, "key": key, "active": active, "authority": {
		"room": _autosave_placement(body),
		"layers": layers,
	}})


static func snapshot(run: RunState, deep_copy_seeded_scenario_definitions: bool, travel_preview: bool, for_encoding: bool = false, include_world: bool = true, defer_active_room: bool = false, defer_inactive_rooms: bool = false) -> Dictionary:
	var preview_heat_history: Array = []
	if travel_preview:
		var preview_heat_sample: Dictionary = {}
		if not run.heat_history.is_empty() and typeof(run.heat_history[run.heat_history.size() - 1]) == TYPE_DICTIONARY:
			preview_heat_sample = (run.heat_history[run.heat_history.size() - 1] as Dictionary).duplicate(false)
		else:
			preview_heat_sample = {
				"action_index": run.environment_travel_count(),
				"game_clock_minutes": run.game_clock_minutes,
				"heat_value": run.suspicion_level(),
				"environment_id": str(run.current_environment.get("id", "")),
			}
		preview_heat_history = [preview_heat_sample]
	var result := {
		"seed_text": run.seed_text,
		"seed_value": run.seed_value,
		"rng_seed": run.rng_seed,
		"rng_state": run.rng_state,
		"challenge_config": run.challenge_config.duplicate(false),
		"bankroll": run.bankroll,
		"grand_casino_chips": run.grand_casino_chips,
		"grand_casino_atm_debt": run.grand_casino_atm_debt(),
		"economic_state": run.economic_state,
		"inventory": run.inventory.duplicate(false),
		"portable_ticket_piles": {} if travel_preview else run.portable_ticket_piles.duplicate(false),
		"active_item_id": run.active_item_id,
		"debt": run.debt.duplicate(false),
		"sals_forfeited_item_ids": run.sals_forfeited_item_ids.duplicate(false),
		"suspicion": run.suspicion.duplicate(false),
		"baseline_luck": run._earned_baseline_luck,
		"drunk_level": run.drunk_level,
		"alcoholic_level": run.alcoholic_level,
		"pending_drunk_absorption": run.pending_drunk_absorption.duplicate(false),
		"drunk_distortion_suppression_turns": run.drunk_distortion_suppression_turns,
		"current_environment": RunState.environment_context_snapshot(run.current_environment) if travel_preview else run.current_environment if defer_active_room else RunState._environment_for_persistent_storage(run.current_environment, false, true),
		"world_map": {} if not include_world else WorldMap.normalize_topology(run.world_map) if travel_preview else RoomStorage.owned_world_map_for_save_snapshot(run, run.world_map, for_encoding, defer_inactive_rooms),
		"scenario_state_schema_version": ScenarioEngineScript.STATE_SCHEMA_VERSION,
		"scenario_recent_by_archetype": run.scenario_recent_by_archetype.duplicate(false),
		"environment_situation_cycles_by_node": run.environment_situation_cycles_by_node.duplicate(not defer_inactive_rooms),
		"grand_casino_room_states": {} if travel_preview or not include_world else run._grand_casino_room_states_for_save(false, for_encoding, defer_inactive_rooms),
		"grand_casino_staffing": run.grand_casino_staffing.duplicate(false),
		"rourke_current_room": run.rourke_current_room,
		"rourke_current_spot": run.rourke_current_spot,
		"rourke_facing": run.rourke_facing,
		"rourke_actions_until_move": run.rourke_actions_until_move,
		"rourke_off_floor_actions": run.rourke_off_floor_actions,
		"rourke_floor_action_index": run.rourke_floor_action_index,
		"linda_cage_state": run.linda_cage_state.duplicate(false),
		"grand_casino_room_heat_accumulators": run.grand_casino_room_heat_accumulators.duplicate(false),
		"rival_cheaters": run.rival_cheaters.duplicate(false),
		"rival_cheater_day": run.rival_cheater_day,
		"rourke_escort_state": run.rourke_escort_state.duplicate(false),
		"pending_triggered_events": [] if travel_preview else run.pending_triggered_events.duplicate(not defer_inactive_rooms),
		"pending_bags": [] if travel_preview else run.pending_bags.duplicate(not defer_inactive_rooms),
		"active_triggered_event": {} if travel_preview else run.active_triggered_event.duplicate(not defer_inactive_rooms),
		"event_cadence": run.event_cadence.duplicate(false),
		"music_arrangement_state": run.music_arrangement_state.duplicate(false),
		"music_tempo_state": run.music_tempo_state.duplicate(false),
		"music_choreography_state": run.music_choreography_state.duplicate(false),
		"environment_history": run.environment_history.duplicate(false),
		"environment_history_archive_count": run.environment_history_archive_count,
		"travel_journey_receipt": {} if travel_preview else TravelJourneyReceiptScript.normalize(run.travel_journey_receipt),
		"unlocked_travel": run.unlocked_travel.duplicate(false),
		"narrative_flags": CharacterOfferModelScript.snapshot_flags(run.narrative_flags),
		"crystal_ball_memory": {} if travel_preview else run.crystal_ball_memory.duplicate(not defer_inactive_rooms),
		"story_flags": run.story_flags.duplicate(false),
		"story_log": [] if travel_preview else run.story_log.duplicate(false),
		"story_log_archive_count": run.story_log_entry_count() if travel_preview else run.story_log_archive_count,
		"story_money_archive": RunMoneyFlowArchiveScript.append_evicted_rows(run.story_money_archive, run.story_log_archive_count, run.story_log, run._story_money_currency_rules()) if travel_preview else run.story_money_archive.duplicate(not defer_inactive_rooms),
		"crew_state": run._crew_state_for_save(false, true),
		"scenario_host_transaction_ledger": run.scenario_host_transaction_ledger.duplicate(not defer_inactive_rooms),
		"active_delivery_run": run.active_delivery_run.duplicate(false),
		# Autosave immediately detaches this entire snapshot before queueing any work.
		"numbers_state": run.numbers_state.snapshot(defer_inactive_rooms) if run.numbers_state != null else {},
		"heat_history": preview_heat_history if travel_preview else run.heat_history.duplicate(false),
		"town_state": run.town_state.snapshot(deep_copy_seeded_scenario_definitions, defer_inactive_rooms) if include_world and run.town_state != null else {},
		"simulation_msec": run.simulation_msec,
		"surface_clock_checkpoint_msec": run.surface_clock_checkpoint_msec,
		"game_clock_minutes": run.game_clock_minutes,
		"grand_casino_atm_interest_boundary_index": run.grand_casino_atm_interest_boundary_index,
		"grand_casino_atm_interest_notifications": [] if travel_preview else run.grand_casino_atm_interest_notifications.duplicate(false),
		"closing_time_state": run.closing_time_state.duplicate(false),
		"act": run.act_marker(),
		"act_index": run.act_marker(),
		"home_state": run.home_state.duplicate(false),
		"run_status": run.run_status,
		"run_failure_reason": run.run_failure_reason,
		"run_failure_message": run.run_failure_message,
		"run_spending_score": run.run_spending_score,
	}
	if run.scenario_host_transaction_ledger.is_empty():
		result.erase("scenario_host_transaction_ledger")
	if not run.world_sequence_registrations.is_empty(): result["world_sequence_registrations"] = run.world_sequence_registrations.duplicate(false)
	return result


static func restore_missing_comped_suite_credit(run: RunState) -> void:
	if not bool(run.narrative_flags.get("grand_casino_event_comped_suite_offer_take_comp", false)) \
			or int(run.narrative_flags.get("grand_casino_comp_suite_offer_grants", 0)) > 0:
		return
	run.narrative_flags.merge(run.comped_suite_offer_grant_flags(), true)


static func restore_schema(run: RunState, data: Dictionary, frame_boundary: Signal = Signal()) -> void:
	run._room_presentation_publication = null
	run._inactive_storage_projections = {}
	run._inactive_storage_projection_bytes = 0
	run._scenario_sequence_definition_cache = {}
	run._world_sequence_definition_cache = {}
	run.world_sequence_registrations = WorldSequences.normalize_registrations(data.get("world_sequence_registrations", {}))
	var saved_crew_state: Dictionary = data.get("crew_state", {}) if typeof(data.get("crew_state", {})) == TYPE_DICTIONARY else {}
	var legacy_streets_migration := JsonCoerceScript._copy_dict(data.get("active_streets_run", {}))
	run.seed_text = str(data.get("seed_text", "FOUNDATION-SEED"))
	run.seed_value = int(data.get("seed_value", RunState.text_to_seed(run.seed_text)))
	run.rng_seed = int(data.get("rng_seed", run.seed_value))
	run.rng_state = int(data.get("rng_state", run.rng_seed))
	run.challenge_config = RunState.normalize_challenge(run.seed_text, JsonCoerceScript._copy_dict(data.get("challenge_config", RunState.standard_challenge(run.seed_text))))
	run._world1_host_capability = RefCounted.new()
	run._crew_heist_host_capability = RefCounted.new()
	run.town_state = TownStateScript.new()
	run.town_state.bind_host_capability(run._world1_host_capability)
	# Staged Continue discards its private payload after restore. The decoder
	# detaches even repeated room references. from_dict accepts shared snapshots.
	var owns_payload := not frame_boundary.is_null()
	var saved_town_value: Variant = data.get("town_state", {})
	if typeof(saved_town_value) != TYPE_DICTIONARY or (saved_town_value as Dictionary).is_empty():
		run.town_state.generate(run.seed_value)
		run.town_state.disable_police_sweep_for_legacy_save()
		print("RUN_SAVE_MIGRATION town_state regenerated from seed for a pre-0.6 save.")
	else:
		run.town_state.restore(saved_town_value as Dictionary, run.seed_value, {}, owns_payload)
	run.bankroll = int(data.get("bankroll", RunState.DEFAULT_BANKROLL))
	run.grand_casino_chips = maxi(0, int(data.get("grand_casino_chips", 0)))
	run.economic_state = str(data.get("economic_state", "stable"))
	run.inventory = SaveNormalization.normalize_inventory_entries(data.get("inventory", []))
	run.invalidate_inventory_effect_cache()
	# normalize_piles detaches each retained origin, including unplayed tickets.
	var saved_piles: Variant = data.get("portable_ticket_piles")
	run.portable_ticket_piles = TicketPiles.normalize_piles(saved_piles if saved_piles is Dictionary else {})
	run.active_item_id = str(data.get("active_item_id", ""))
	if not run.inventory.has(run.active_item_id):
		run.active_item_id = ""
	run.debt = SaveNormalization.normalize_debt_entries(JsonCoerceScript._copy_array(data.get("debt", [])))
	if run._debt_index(CageEconomyModelScript.ATM_DEBT_ID) < 0 and int(data.get("grand_casino_atm_debt", 0)) > 0:
		CasinoFinance.set_atm_debt(run, int(data.get("grand_casino_atm_debt", 0)))
	run.sals_forfeited_item_ids = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(data.get("sals_forfeited_item_ids", [])))
	run.suspicion = SaveNormalization.normalize_suspicion(JsonCoerceScript._copy_dict(data.get("suspicion", {"level": 0, "cues": []})))
	run._earned_baseline_luck = clampi(int(data.get("baseline_luck", 0)), RunState.BASELINE_LUCK_MIN, RunState.BASELINE_LUCK_MAX)
	run.drunk_level = clampi(int(data.get("drunk_level", 0)), 0, RunState.ALCOHOL_MAX)
	run.alcoholic_level = clampi(int(data.get("alcoholic_level", 0)), 0, RunState.ALCOHOL_MAX)
	run.pending_drunk_absorption = Alcohol.normalize_pending_drunk_absorption(JsonCoerceScript._copy_array(data.get("pending_drunk_absorption", [])))
	run.drunk_distortion_suppression_turns = maxi(0, int(data.get("drunk_distortion_suppression_turns", 0)))
	if not frame_boundary.is_null():
		await frame_boundary
	var saved_environment: Variant = data.get("current_environment", {})
	if owns_payload and saved_environment is Dictionary and not saved_environment.is_empty():
		run.current_environment = SaveNormalization.normalize_owned_environment(saved_environment)
	else:
		run.current_environment = SaveNormalization.normalize_environment(saved_environment as Dictionary if saved_environment is Dictionary else {})
	run._reconcile_blackjack_authority_restore()
	RoomStorage.mark_scenario_restore_pending_trusted_rebuild(run.current_environment)
	run.scenario_host_transaction_ledger = JsonCoerceScript._copy_dict(data.get("scenario_host_transaction_ledger", {}))
	run.capture_portable_ticket_piles_from_environment(run.current_environment, true)
	run.restore_portable_ticket_piles_to_environment(run.current_environment)
	TicketPiles.sync_inventory_markers(run)
	RoomEntry.restore_forfeited_shelf(run)
	if not frame_boundary.is_null():
		await frame_boundary
	var saved_world_map: Variant = data.get("world_map", {})
	var take_room := WorldMap.take_owned_room if owns_payload else Callable()
	var normalized_map := WorldMap.normalize(saved_world_map as Dictionary if saved_world_map is Dictionary else {}, take_room)
	run.world_map = await RoomStorage.normalize_world_map_environment_snapshots(normalized_map, frame_boundary)
	run.configure_town_world(run.world_map, false)
	run.scenario_recent_by_archetype = SaveNormalization.normalize_scenario_recent(JsonCoerceScript._copy_dict(data.get("scenario_recent_by_archetype", {})))
	run.environment_situation_cycles_by_node = SaveNormalization.normalize_environment_situation_cycles(JsonCoerceScript._copy_dict(data.get("environment_situation_cycles_by_node", {})))
	var saved_rooms: Variant = data.get("grand_casino_room_states", {})
	run.grand_casino_room_states = CasinoFloor.normalize_room_states(saved_rooms as Dictionary if saved_rooms is Dictionary else {})
	if not frame_boundary.is_null():
		await frame_boundary
	if frame_boundary.is_null():
		run.migrate_legacy_scenario_sequences()
	else:
		await ScenarioSession.migrate_legacy_scenario_sequences_steps(run, frame_boundary)
	run.grand_casino_staffing = CasinoFloor.normalize_staffing(JsonCoerceScript._copy_dict(data.get("grand_casino_staffing", {})))
	run.rourke_current_room = CasinoFloor.normalize_room_id(str(data.get("rourke_current_room", "")))
	run.rourke_current_spot = str(data.get("rourke_current_spot", "")).strip_edges()
	run.rourke_facing = "left" if str(data.get("rourke_facing", "right")) == "left" else "right"
	run.rourke_actions_until_move = clampi(int(data.get("rourke_actions_until_move", RunState.ROURKE_MOVE_EVALUATION_ACTIONS)), 0, RunState.ROURKE_MOVE_EVALUATION_ACTIONS)
	run.rourke_off_floor_actions = clampi(int(data.get("rourke_off_floor_actions", 0)), 0, RunState.ROURKE_OFF_FLOOR_ACTIONS)
	run.rourke_floor_action_index = maxi(0, int(data.get("rourke_floor_action_index", 0)))
	run.linda_cage_state = CasinoFloor.normalize_linda_cage_state(JsonCoerceScript._copy_dict(data.get("linda_cage_state", {})))
	run.grand_casino_room_heat_accumulators = CasinoFloor.normalize_room_heat_accumulators(JsonCoerceScript._copy_dict(data.get("grand_casino_room_heat_accumulators", {})))
	run.rival_cheaters = CasinoFloor.normalize_rival_cheaters(JsonCoerceScript._copy_array(data.get("rival_cheaters", [])))
	run.rival_cheater_day = maxi(0, int(data.get("rival_cheater_day", 0)))
	run.rourke_escort_state = CasinoFloor.normalize_rourke_escort_state(JsonCoerceScript._copy_dict(data.get("rourke_escort_state", {})))
	if run._is_grand_casino_environment(run.current_environment):
		run.store_grand_casino_room_environment(run.current_environment)
	run.pending_triggered_events = SaveNormalization.normalize_triggered_event_queue(JsonCoerceScript._copy_array(data.get("pending_triggered_events", [])))
	var saved_pending_bags: Variant = data.get("pending_bags", data.get("pending_bag", []))
	if typeof(saved_pending_bags) == TYPE_DICTIONARY:
		run.pending_bags = SaveNormalization.normalize_pending_bag_markers([saved_pending_bags])
	else:
		run.pending_bags = SaveNormalization.normalize_pending_bag_markers(JsonCoerceScript._copy_array(saved_pending_bags))
	run.active_triggered_event = SaveNormalization.normalize_triggered_event_entry(data.get("active_triggered_event", {}))
	run.event_cadence = EventQueue.normalize_event_cadence(run, JsonCoerceScript._copy_dict(data.get("event_cadence", {})))
	run.music_arrangement_state = MusicArrangement.normalize_arrangement_state(JsonCoerceScript._copy_dict(data.get("music_arrangement_state", {})))
	run.music_tempo_state = MusicArrangement.normalize_tempo_state(JsonCoerceScript._copy_dict(data.get("music_tempo_state", {})))
	run.music_choreography_state = MusicArrangement.normalize_choreography_state(JsonCoerceScript._copy_dict(data.get("music_choreography_state", {})))
	run.environment_history_archive_count = maxi(0, int(data.get("environment_history_archive_count", 0)))
	run.travel_journey_receipt = TravelJourneyReceiptScript.normalize(data.get("travel_journey_receipt", {}))
	# Normalization builds fresh visit records. Only shared snapshots need
	# protection from nested values carried over from older saves.
	var saved_history: Variant = data.get("environment_history")
	run.environment_history = SaveNormalization.normalize_environment_history(
		saved_history if owns_payload and saved_history is Array else JsonCoerceScript._copy_array(saved_history)
	)
	run._compact_environment_history()
	run.unlocked_travel = JsonCoerceScript._copy_array(data.get("unlocked_travel", run.current_environment.get("travel_hooks", [])))
	run.narrative_flags = JsonCoerceScript._copy_dict(data.get("narrative_flags", {}))
	run.crystal_ball_memory = JsonCoerceScript._copy_dict(data.get("crystal_ball_memory", {}))
	run.story_flags = JsonCoerceScript._copy_dict(data.get("story_flags", {}))
	_restore_crew_state(run, saved_crew_state, not data.has("crew_state"))
	run.active_delivery_run = DeliveryRunModelScript.bind_legacy_position(
		DeliveryRunModelScript.normalize_state(data.get("active_delivery_run", {})),
		run.current_world_node_id()
	)
	run._crew_run_facade.reconcile_planning_table_fold()
	run._numbers_host_capability = RefCounted.new()
	run.numbers_state = run._new_numbers_model()
	var saved_numbers_value: Variant = data.get("numbers_state", {})
	if typeof(saved_numbers_value) == TYPE_DICTIONARY and not (saved_numbers_value as Dictionary).is_empty():
		run.numbers_state.restore(saved_numbers_value as Dictionary, run.seed_value)
	else:
		run.numbers_state.reset(run.seed_value)
		run.numbers_state.advance_to(run._crew_action_index())
	NumbersDesk.sync_inventory_marker(run)
	for story_flag_key in run.story_flags.keys():
		run.narrative_flags[str(story_flag_key)] = run.story_flags[story_flag_key]
	if ScratchTicketWallet.restore(run.narrative_flags, run.portable_ticket_piles.get("scratch_tickets", {}), str(run.narrative_flags.get("scratch_run_token", run.seed_text))):
		run.restore_portable_ticket_piles_to_environment(run.current_environment)
		TicketPiles.sync_inventory_markers(run)
	if run.delivery_has_active_run():
		run.narrative_flags["crew_favor_pending"] = false
		for index in range(run.pending_triggered_events.size() - 1, -1, -1):
			if str(JsonCoerceScript._copy_dict(run.pending_triggered_events[index]).get("event_id", "")) == "crew_favor_delivery":
				run.pending_triggered_events.remove_at(index)
		if str(run.active_triggered_event.get("event_id", "")) == "crew_favor_delivery": run.active_triggered_event = {}
	RoomEntry.reconcile_tier_two_casino_spawn_eligibility(run)
	CasinoRewards.reconcile_invitation_uniqueness(run)
	run.story_log_archive_count = maxi(0, int(data.get("story_log_archive_count", 0)))
	run.story_money_archive = RunMoneyFlowArchiveScript.normalize_archive(data.get("story_money_archive", {}), run.story_log_archive_count)
	var saved_story: Variant = data.get("story_log", [])
	run.story_log = SaveNormalization.normalize_story_log(saved_story as Array if saved_story is Array else [])
	for story_entry_value in run.story_log:
		if typeof(story_entry_value) == TYPE_DICTIONARY:
			run._remember_story_seen_flags(story_entry_value as Dictionary)
	run._compact_story_log()
	run.reconcile_health_inspector_venue_scope()
	if run.active_delivery_run.is_empty() and not legacy_streets_migration.is_empty():
		DeliveryJobs.migrate_legacy_streets_run(run, legacy_streets_migration)
	run.game_clock_minutes = maxi(0, int(data.get("game_clock_minutes", RunState.GAME_CLOCK_START_MINUTE)))
	run.ticket_exchange_cache = {}
	run.broken_wrapper_seals = {}
	var market_age := maxi(0, run.game_clock_minutes - RunState.GAME_CLOCK_START_MINUTE)
	var next_auction := (market_age / 15 + 1) * 15
	if not run.narrative_flags.has("scratch_premium_market_start"):
		run.narrative_flags["scratch_premium_market_start"] = next_auction
	if not run.narrative_flags.has("scratch_appreciation_start"):
		run.narrative_flags["scratch_appreciation_start"] = next_auction
	if not run.narrative_flags.has("scratch_slow_market_start"):
		run.narrative_flags["scratch_slow_market_start"] = next_auction
	if not run.narrative_flags.has("scratch_intraday_start"):
		run.narrative_flags["scratch_intraday_start"] = next_auction
	if int(run.narrative_flags.get("scratch_market_version", 1)) < 4 and not run.narrative_flags.has("scratch_exchange_start"):
		run.narrative_flags["scratch_exchange_start"] = next_auction
	run._delivery_run_facade.delivery_migrate_crew_window()
	DeliveryJobs.migrate_crew_delivery_obligations(run)
	for index in range(run.debt.size() - 1, -1, -1):
		if str(JsonCoerceScript._copy_dict(run.debt[index]).get("id", "")).begins_with("crew_blackjack_backoff:"): run.debt.remove_at(index)
	run.crew_change_reputation(0)
	if not run.narrative_flags.has("crew_package_next_offer_clock") and run.triggered_event_pending("crew_favor_delivery"):
		run.narrative_flags["crew_package_next_offer_clock"] = run.game_clock_minutes + RunState.CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	var saved_heat: Variant = data.get("heat_history", [])
	run.heat_history = RunState.normalize_heat_history(saved_heat as Array if saved_heat is Array else [])
	if run.heat_history.is_empty():
		SecurityPressure.record_heat_history(run, not run.current_environment.is_empty())
	SecurityPressure.compact_heat_history(run)
	run.simulation_msec = maxi(0, int(data.get("simulation_msec", int(JsonCoerceScript._copy_dict(data.get("event_cadence", {})).get("action_index", 0)) * RunState.SIMULATION_ACTION_MSEC)))
	run.surface_clock_checkpoint_msec = maxi(-1, int(data.get("surface_clock_checkpoint_msec", -1)))
	if bool(run.narrative_flags.get("grand_casino_showdown_active", false)) and str(run.narrative_flags.get("grand_casino_showdown_step", "")) == RunState.GRAND_CASINO_SHOWDOWN_STEP_LEGACY_CHECK and not JsonCoerceScript._copy_dict(run.narrative_flags.get("grand_casino_duel_terms", {})).is_empty():
		run._begin_grand_casino_duel(JsonCoerceScript._copy_dict(run.narrative_flags.get("grand_casino_duel_terms", {})))
	run.grand_casino_atm_interest_boundary_index = int(data.get(
		"grand_casino_atm_interest_boundary_index",
		CageEconomyModelScript.boundary_index_at_or_before(run.game_clock_minutes)
	))
	run.grand_casino_atm_interest_notifications = JsonCoerceScript._copy_array(data.get("grand_casino_atm_interest_notifications", []))
	if run.grand_casino_atm_interest_notifications.size() > RunState.MAX_ATM_INTEREST_NOTIFICATIONS:
		run.grand_casino_atm_interest_notifications = run.grand_casino_atm_interest_notifications.slice(
			run.grand_casino_atm_interest_notifications.size() - RunState.MAX_ATM_INTEREST_NOTIFICATIONS,
			run.grand_casino_atm_interest_notifications.size()
		)
	run.closing_time_state = SaveNormalization.normalize_closing_time_state(JsonCoerceScript._copy_dict(data.get("closing_time_state", {})))
	run.act_index = maxi(1, int(data.get("act", data.get("act_index", 1))))
	run.home_state = HomeManagement.normalize_state(JsonCoerceScript._copy_dict(data.get("home_state", {})))
	var saved_run_status := str(data.get("run_status", RunState.RUN_STATUS_ACTIVE))
	run.run_status = saved_run_status
	run.run_failure_reason = str(data.get("run_failure_reason", RunState.FAILURE_NONE))
	run.run_failure_message = str(data.get("run_failure_message", ""))
	run.run_spending_score = maxi(0, int(data.get("run_spending_score", 0)))
	var pending_paid_game := run.has_pending_paid_game_resolution()
	run._refresh_economy(pending_paid_game)
	SecurityPressure.activate_current_local_suspicion(run, true)
	CasinoRewards.initialize_objective_runtime(run)
	run._initialize_grand_casino_staffing()
	CasinoFloor.initialize(run)
	if not frame_boundary.is_null():
		await frame_boundary
	run._migrate_first_night_crystal_ball()
	await RoomMembership.reconcile_manifest_in_steps(run, true, frame_boundary)
	if saved_run_status != RunState.RUN_STATUS_ENDED and saved_run_status != RunState.RUN_STATUS_FAILED:
		run._evaluate_immediate_terminal_state(pending_paid_game)
	if saved_run_status == RunState.RUN_STATUS_ENDED:
		run.run_status = saved_run_status
	elif saved_run_status == RunState.RUN_STATUS_FAILED:
		run.run_status = saved_run_status
		if run.run_failure_reason.strip_edges().is_empty():
			run.run_failure_reason = RunState.FAILURE_BANKROLL_ZERO if run.bankroll <= 0 else RunState.FAILURE_STRANDED
		if run.run_failure_message.strip_edges().is_empty():
			run.run_failure_message = run._failure_message_for_reason(run.run_failure_reason)
	if run.run_status == RunState.RUN_STATUS_ENDED or run.run_status == RunState.RUN_STATUS_FAILED:
		run.retire_pending_talk_events()


static func _restore_crew_state(run: RunState, saved: Dictionary, legacy: bool) -> void:
	run.crew_trust_by_member = CrewStateModelScript.normalize_trust(saved.get("trust", {}))
	run.crew_jobs = CrewStateModelScript.normalize_jobs(run._crew_jobs_from_save(saved.get("jobs", {})))
	run.crew_grievance_ledger = []
	run.crew_grievance_sequence = 0
	run.crew_job_sequence = maxi(int(saved.get("job_sequence", run.crew_jobs.size())), run.crew_jobs.size())
	run.crew_pattern_memory = CrewPokerModelScript.unpack_observations(saved.get("p", {}))
	run.crew_match_marks = {}
	run.crew_contraband_stash = SaveNormalization.normalize_inventory_entries(saved.get("stash", []))
	run.crew_recruitment_encounters = CrewRecruitmentModelScript.encounter_state_from_save(saved.get("encounters", CrewRecruitmentModelScript.new_encounter_state()))
	if run.crew_recruitment_encounters.is_empty():
		run.crew_recruitment_encounters = CrewRecruitmentModelScript.new_encounter_state()
	else:
		run.crew_recruitment_encounters = run._crew_recruitment_encounters_for_save()
	if run._crew_job_host_capability == null:
		run._crew_job_host_capability = RefCounted.new()
	if run._crew_recruitment_host_capability == null:
		run._crew_recruitment_host_capability = RefCounted.new()
	if run._world1_host_capability == null:
		run._world1_host_capability = RefCounted.new()
	if run._crew_heist_host_capability == null:
		run._crew_heist_host_capability = RefCounted.new()
	run.crew_play_state = run._crew_plays_from_save(saved.get("plays", {}))
	var saved_heist := JsonCoerceScript._copy_dict(saved.get("crew_heist", {}))
	run._crew_heist_private_capsule = ""
	run._crew_heist_private_fingerprint = ""
	run._crew_private_authority_id = ""
	var partial_private_authority := saved.has("a") != saved.has("z") \
			or (not saved_heist.is_empty() and not saved.has("z") and not saved_heist.has("z") and not saved_heist.has("x"))
	if not saved.has("z") and not saved.has("private_authority_error") and not partial_private_authority:
		run.crew_grievance_ledger = run._crew_unpack_ledger(saved.get("g", saved.get("grievances", [])))
		run.crew_grievance_sequence = maxi(int(saved.get("q", saved.get("grievance_sequence", run.crew_grievance_ledger.size()))), run.crew_grievance_ledger.size())
		run._crew_private_authority_id = CrewTurnModelScript.new_authority_id()
	if saved.has("private_authority_error") or partial_private_authority:
		saved_heist = run._crew_private_restore_failed(saved_heist)
	elif saved.has("z"):
		var capsule := str(saved.get("z", ""))
		var authority_id := str(saved.get("a", ""))
		var public_heist := saved_heist.duplicate(true)
		public_heist.erase("x")
		public_heist.erase("z")
		var binding := run._crew_private_save_binding(authority_id, public_heist)
		var restored_payload := CrewTurnModelScript.unpack_private_save(capsule, CrewStateModelScript.MEMBER_IDS, CrewStateModelScript.GRIEVANCE_KINDS, binding)
		var restored_ledger := run._crew_unpack_ledger(restored_payload.get("g", [])) if not restored_payload.is_empty() else []
		if restored_payload.is_empty() or restored_ledger.size() != JsonCoerceScript._copy_array(restored_payload.get("g", [])).size():
			saved_heist = run._crew_private_restore_failed(saved_heist)
		else:
			run.crew_grievance_ledger = restored_ledger
			run.crew_grievance_sequence = int(restored_payload.get("q", restored_ledger.size()))
			if not saved_heist.is_empty(): saved_heist["x"] = JsonCoerceScript._copy_dict(restored_payload.get("x", CrewTurnModelScript.empty_state()))
			run._crew_private_authority_id = authority_id
			run._crew_heist_private_capsule = capsule
			run._crew_heist_private_fingerprint = CrewTurnModelScript.private_save_fingerprint(restored_payload, CrewStateModelScript.MEMBER_IDS, CrewStateModelScript.GRIEVANCE_KINDS, binding)
	elif saved_heist.has("z") and not saved_heist.has("x"):
		var capsule := str(saved_heist.get("z", ""))
		saved_heist.erase("z")
		var binding := CrewTurnModelScript.legacy_private_save_binding(
			run.seed_text, str(saved_heist.get("plan_id", "")), int(saved_heist.get("locked_action", 0))
		)
		var restored_private := CrewTurnModelScript.unpack_legacy_private_save(capsule, CrewStateModelScript.MEMBER_IDS, binding)
		if restored_private.is_empty():
			saved_heist = run._crew_private_restore_failed(saved_heist)
		else:
			saved_heist["x"] = restored_private
	run.crew_heist_state = CrewHeistModelScript.restore_state(saved_heist)
	var saved_marks: Dictionary = saved.get("m", {}) if typeof(saved.get("m", {})) == TYPE_DICTIONARY else {}
	for member_id in CrewStateModelScript.MEMBER_IDS:
		if saved_marks.has(member_id):
			run.crew_match_marks[member_id] = maxi(0, int(saved_marks.get(member_id, 0)))
	run._reconcile_crew_recruitment_perks()
	if not legacy:
		return
	var has_legacy_marker := (
		bool(run.narrative_flags.get("crew_favor_pending", false))
		or bool(run.narrative_flags.get("crew_marker_converted_to_cash", false))
		or (bool(run.narrative_flags.get("crew_marker_open", false)) and not bool(run.narrative_flags.get("crew_marker_clear", false)))
	)
	var legacy_members: Array = ["crew_rook"]
	for debt_value in run.debt:
		if typeof(debt_value) != TYPE_DICTIONARY:
			continue
		var debt_data: Dictionary = debt_value
		if str(debt_data.get("lender_id", "")) != RunState.CREW_LENDER_ID:
			continue
		if ["active", "overdue", "favor_due"].has(str(debt_data.get("status", "active"))):
			has_legacy_marker = true
			legacy_members.append_array(JsonCoerceScript._copy_array(debt_data.get("crew_member_ids", [])))
	if not has_legacy_marker:
		return
	var marker_threshold := CrewStateModelScript.rank_threshold("marker")
	for member_value in legacy_members:
		var member_id := str(member_value)
		if CrewStateModelScript.MEMBER_IDS.has(member_id):
			run.crew_trust_by_member[member_id] = maxi(run.crew_trust(member_id), marker_threshold)
