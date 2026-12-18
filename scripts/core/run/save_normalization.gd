extends RefCounted

const BlackjackActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const CrewStateModelScript := preload("res://scripts/core/crew_state_model.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew_world_sequence_adapter.gd")
const HomeManagement := preload("res://scripts/core/run/home_management.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenario_engine.gd")
const ScenarioOperationRegistryScript := preload("res://scripts/core/scenario_operation_registry.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenario_sequence_runtime.gd")


static func normalize_inventory_entries(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	var result: Array = []
	var seen_string_ids := {}
	var seen_instance_ids := {}
	for entry_value in value as Array:
		if typeof(entry_value) == TYPE_DICTIONARY:
			var entry: Dictionary = (entry_value as Dictionary).duplicate(true)
			var dictionary_item_id := RunState._inventory_item_id(entry)
			if dictionary_item_id.is_empty():
				continue
			var meta: Dictionary = entry.get("meta_collection", {}) if typeof(entry.get("meta_collection", {})) == TYPE_DICTIONARY else {}
			var instance_id := int(meta.get("instance_id", entry.get("instance_id", 0)))
			if instance_id > 0:
				if seen_instance_ids.has(instance_id):
					continue
				seen_instance_ids[instance_id] = true
			result.append(entry)
			continue
		var item_id := str(entry_value).strip_edges()
		if item_id.is_empty() or seen_string_ids.has(item_id):
			continue
		seen_string_ids[item_id] = true
		result.append(item_id)
	return result


static func normalize_suspicion(data: Dictionary) -> Dictionary:
	var local_levels := {}
	var source_levels := JsonCoerceScript._copy_dict(data.get("local_levels", {}))
	for key in source_levels.keys():
		var location_id := str(key)
		if not location_id.is_empty():
			local_levels[location_id] = clampi(int(source_levels.get(key, 0)), 0, 100)
	return {
		"level": clampi(int(data.get("level", 0)), 0, 100),
		"cues": JsonCoerceScript._copy_array(data.get("cues", [])),
		"local_levels": local_levels,
	}


static func normalize_debt_entries(entries: Array) -> Array:
	var result: Array = []
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var debt_entry := (entry as Dictionary).duplicate(true)
		debt_entry["id"] = str(debt_entry.get("id", "debt_%d" % result.size()))
		debt_entry["lender_id"] = str(debt_entry.get("lender_id", debt_entry.get("id", "")))
		debt_entry["status"] = str(debt_entry.get("status", "active"))
		debt_entry["debt_kind"] = str(debt_entry.get("debt_kind", "cash"))
		if debt_entry.has("balance"):
			debt_entry["balance"] = int(debt_entry.get("balance", 0))
		else:
			debt_entry["balance"] = 0
		if debt_entry.has("principal"):
			debt_entry["principal"] = maxi(0, int(debt_entry.get("principal", 0)))
		elif str(debt_entry.get("debt_kind", "cash")) == "pawn":
			debt_entry["principal"] = maxi(0, int(debt_entry.get("balance", 0)))
		if debt_entry.has("redemption_fee"):
			debt_entry["redemption_fee"] = maxi(0, int(debt_entry.get("redemption_fee", 0)))
		if debt_entry.has("redemption_fee_rate"):
			debt_entry["redemption_fee_rate"] = clampf(float(debt_entry.get("redemption_fee_rate", 0.0)), 0.0, 2.0)
		if str(debt_entry.get("debt_kind", "cash")) == "pawn":
			debt_entry["collateral_item_id"] = str(debt_entry.get("collateral_item_id", ""))
			debt_entry["collateral_item_name"] = str(debt_entry.get("collateral_item_name", debt_entry.get("collateral_item_id", "")))
		if debt_entry.has("loan_count"):
			debt_entry["loan_count"] = maxi(1, int(debt_entry.get("loan_count", 1)))
		if debt_entry.has("source_location_id"):
			debt_entry["source_location_id"] = str(debt_entry.get("source_location_id", ""))
		var source_location_ids: Array = []
		var source_lookup := {}
		for source_value in JsonCoerceScript._copy_array(debt_entry.get("source_location_ids", [])):
			var source_location_id := str(source_value)
			if source_location_id.is_empty() or source_lookup.has(source_location_id):
				continue
			source_lookup[source_location_id] = true
			source_location_ids.append(source_location_id)
		var single_source_location := str(debt_entry.get("source_location_id", ""))
		if not single_source_location.is_empty() and not source_lookup.has(single_source_location):
			source_lookup[single_source_location] = true
			source_location_ids.append(single_source_location)
		if not source_location_ids.is_empty():
			debt_entry["source_location_ids"] = source_location_ids
		debt_entry["deadline_turns"] = maxi(0, int(debt_entry.get("deadline_turns", 0)))
		if debt_entry.has("turns_remaining"):
			debt_entry["turns_remaining"] = maxi(0, int(debt_entry.get("turns_remaining", 0)))
		else:
			debt_entry["turns_remaining"] = int(debt_entry.get("deadline_turns", 0))
		if debt_entry.has("next_pressure_turns"):
			debt_entry["next_pressure_turns"] = maxi(0, int(debt_entry.get("next_pressure_turns", 0)))
		if debt_entry.has("nag_interval_turns"):
			debt_entry["nag_interval_turns"] = maxi(1, int(debt_entry.get("nag_interval_turns", 1)))
		if debt_entry.has("interest_rate"):
			debt_entry["interest_rate"] = maxf(0.0, float(debt_entry.get("interest_rate", 0.0)))
		if debt_entry.has("cash_conversion_interest_rate"):
			debt_entry["cash_conversion_interest_rate"] = maxf(0.0, float(debt_entry.get("cash_conversion_interest_rate", 0.0)))
		if debt_entry.has("cash_conversion_balance_per_favor"):
			debt_entry["cash_conversion_balance_per_favor"] = maxi(1, int(debt_entry.get("cash_conversion_balance_per_favor", 1)))
		debt_entry["default_consequence"] = str(debt_entry.get("default_consequence", "favor_owed"))
		result.append(debt_entry)
	return result


static func normalize_environment_history(entries: Array) -> Array:
	var result: Array = []
	for entry in entries:
		if typeof(entry) == TYPE_DICTIONARY:
			result.append(RunState._environment_history_entry(entry as Dictionary))
	return result


static func normalize_story_log(entries: Array) -> Array:
	var result: Array = []
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var story_entry := (entry as Dictionary).duplicate(true)
		_normalize_story_numeric_fields(story_entry)
		var skill_context := JsonCoerceScript._copy_dict(story_entry.get("skill_story_context", {}))
		if not skill_context.is_empty():
			_normalize_story_numeric_fields(skill_context)
			story_entry["skill_story_context"] = skill_context
		result.append(story_entry)
	return result


static func _normalize_story_numeric_fields(story_entry: Dictionary) -> void:
	for key in ["bankroll", "target_bankroll", "bankroll_delta", "suspicion_delta", "payout", "base_payout", "match_count", "security_bankroll_delta", "cost", "stake_cost", "jackpot_current", "bumper_progress", "bonus_total", "alcohol_intake", "drunk_delta", "alcoholic_delta", "baseline_luck_delta", "luck_modifier", "luck_payout_bonus", "item_payout_bonus", "item_loss_reduction", "pit_boss_heat_bonus", "tab_detector_heat", "tab_detector_base_heat", "base_heat", "suspicious_ticket_count", "fake_ticket_count", "loser_ticket_count", "cashout_pattern_heat"]:
		if story_entry.has(key):
			story_entry[key] = int(story_entry.get(key, 0))


static func normalize_triggered_event_queue(entries: Array) -> Array:
	var result: Array = []
	for entry_value in entries:
		var entry := normalize_triggered_event_entry(entry_value)
		if not entry.is_empty():
			result.append(entry)
			if result.size() >= RunState.MAX_PENDING_TRIGGERED_EVENTS:
				break
	return result


static func normalize_triggered_event_entry(value: Variant, copy_context: bool = true) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = value as Dictionary
	var event_id := str(source.get("event_id", source.get("id", ""))).strip_edges()
	if event_id.is_empty():
		return {}
	var context_value: Variant = source.get("context", {})
	var context: Dictionary = context_value as Dictionary if not copy_context and typeof(context_value) == TYPE_DICTIONARY else JsonCoerceScript._copy_dict(context_value)
	var presentation := str(source.get("presentation", "modal")).strip_edges().to_lower()
	if not ["talk", "modal"].has(presentation):
		presentation = "modal"
	return {
		"event_id": event_id,
		"source": str(source.get("source", "")),
		"context": context,
		"environment_id": str(source.get("environment_id", "")),
		"environment_turns": maxi(0, int(source.get("environment_turns", source.get("queued_turn", 0)))),
		"presentation": presentation,
		"speaker": _normalize_triggered_event_speaker(source.get("speaker", {})),
		"dialogue_id": str(source.get("dialogue_id", "")).strip_edges(),
		"current_node": str(source.get("current_node", source.get("dialogue_node", ""))).strip_edges(),
		"timing": _normalize_triggered_event_timing(source.get("timing", {})),
		"active": bool(source.get("active", false)),
	}


static func _normalize_triggered_event_speaker(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var role := str(source.get("role", "stranger")).strip_edges().to_lower()
	if not ["patron", "staff", "stranger", "lender"].has(role):
		role = "stranger"
	var bind := str(source.get("bind", "none")).strip_edges().to_lower()
	if not ["table_patron", "none"].has(bind):
		bind = "none"
	var presentation := str(source.get("presentation", "")).strip_edges().to_lower()
	if presentation != "faceless_silhouette":
		presentation = ""
	return {
		"role": role,
		"name": str(source.get("name", "")).strip_edges(),
		"mood": str(source.get("mood", "")).strip_edges(),
		"behavior": str(source.get("behavior", "")).strip_edges(),
		"silhouette": str(source.get("silhouette", "")).strip_edges(),
		"bind": bind,
		"patron_index": maxi(-1, int(source.get("patron_index", -1))),
		"hair_color": str(source.get("hair_color", "")).strip_edges(),
		"jacket_color": str(source.get("jacket_color", "")).strip_edges(),
		"tell": str(source.get("tell", "")).strip_edges(),
		"presentation": presentation,
		"environment_actor": bool(source.get("environment_actor", true)),
		"face_layers": JsonCoerceScript._copy_array(source.get("face_layers", [])),
		"portrait_count": clampi(int(source.get("portrait_count", 1)), 1, 3),
		"character_id": str(source.get("character_id", "")).strip_edges(),
		"character_pool_id": str(source.get("character_pool_id", "")).strip_edges(),
		"character_identity_key": str(source.get("character_identity_key", "")).strip_edges(),
		"voice_line_key": str(source.get("voice_line_key", "")).strip_edges(),
		"voice_line": str(source.get("voice_line", "")).strip_edges(),
		"speaking_character_id": str(source.get("speaking_character_id", "")).strip_edges(),
		"speaking_character_name": str(source.get("speaking_character_name", "")).strip_edges(),
		"speaking_character_title": str(source.get("speaking_character_title", "")).strip_edges(),
		"members": JsonCoerceScript._copy_array(source.get("members", [])),
		"encounter": JsonCoerceScript._copy_dict(source.get("encounter", {})),
		"lender_terms": JsonCoerceScript._copy_dict(source.get("lender_terms", {})),
	}


static func _normalize_triggered_event_timing(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var duration_actions := maxi(0, int(source.get("duration_actions", 0)))
	var remaining_actions := maxi(0, int(source.get("remaining_actions", duration_actions)))
	var timeout_choice_id := str(source.get("timeout_choice_id", "")).strip_edges()
	var expires := bool(source.get("expires", false)) and duration_actions > 0 and not timeout_choice_id.is_empty()
	if not expires:
		duration_actions = 0
		remaining_actions = 0
		timeout_choice_id = ""
	return {
		"expires": expires,
		"duration_actions": duration_actions,
		"remaining_actions": mini(remaining_actions, duration_actions) if duration_actions > 0 else 0,
		"timeout_choice_id": timeout_choice_id,
	}


static func normalize_pending_bag_markers(entries: Array) -> Array:
	var result: Array = []
	for entry_value in entries:
		var marker := normalize_pending_bag_marker(entry_value)
		if marker.is_empty():
			continue
		var marker_id := str(marker.get("marker_id", ""))
		var duplicate_found := false
		for existing_value in result:
			var existing := JsonCoerceScript._copy_dict(existing_value)
			if not marker_id.is_empty() and str(existing.get("marker_id", "")) == marker_id:
				duplicate_found = true
				break
		if not duplicate_found:
			result.append(marker)
			if result.size() >= RunState.MAX_PENDING_BAG_MARKERS:
				break
	return result


static func normalize_pending_bag_marker(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var source := JsonCoerceScript._copy_dict(value)
	var bagdef_id := int(source.get("bagdef_id", source.get("itemdef_id", -1)))
	if bagdef_id < 0:
		return {}
	var source_id := str(source.get("source_id", source.get("event_id", ""))).strip_edges()
	var source_type := str(source.get("source", "run_end")).strip_edges()
	if source_type.is_empty():
		source_type = "run_end"
	var rng_seed := str(source.get("rng_seed", "")).strip_edges()
	if rng_seed.is_empty():
		rng_seed = "%s|%s|%d" % [source_type, source_id, bagdef_id]
	var marker_id := str(source.get("marker_id", "")).strip_edges()
	if marker_id.is_empty():
		marker_id = "%s:%s:%d:%s" % [source_type, source_id, bagdef_id, rng_seed]
	var normalized := {
		"schema_version": int(source.get("schema_version", 1)),
		"bagdef_id": bagdef_id,
		"collection_id": str(source.get("collection_id", "")).strip_edges(),
		"collection_display_name": str(source.get("collection_display_name", "")).strip_edges(),
		"tier": str(source.get("tier", "")).strip_edges(),
		"rolled_tier": str(source.get("rolled_tier", source.get("tier", ""))).strip_edges(),
		"tier_bonus_steps": maxi(0, int(source.get("tier_bonus_steps", 0))),
		"tier_label": str(source.get("tier_label", "")).strip_edges(),
		"display_name": str(source.get("display_name", "Collection Bag")).strip_edges(),
		"icon_key": str(source.get("icon_key", "")).strip_edges(),
		"source": source_type,
		"source_id": source_id,
		"rng_seed": rng_seed,
		"marker_id": marker_id,
	}
	if source.get("product", "") in ["pack", "bundle", "booster"]:
		if source.has("series"): normalized["series"] = str(source.series)
		if source.has("collation"): normalized["collation"] = int(source.collation)
		for key in ["product", "edition", "contents"]:
			normalized[key] = str(source.get(key, ""))
	return normalized


static func normalize_environment(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return normalize_owned_environment(data.duplicate(true))


static func normalize_owned_environment(environment: Dictionary) -> Dictionary:
	environment.erase("_scratch_scalper_legacy_rejection_errors")
	var legacy_scratch_migration := RunState._migrate_legacy_scratch_scalper_manifest(environment)
	if not bool(legacy_scratch_migration.get("ok", false)):
		var rejection := JsonCoerceScript._copy_array(legacy_scratch_migration.get("errors", []))
		environment["_scratch_scalper_legacy_rejection_errors"] = rejection
		environment["scenario_sequence_lifecycle_errors"] = rejection.duplicate(true)
		return environment
	if environment.has("scenario_semantic_inventory_version"):
		var inventory_version_value: Variant = environment.get("scenario_semantic_inventory_version")
		if typeof(inventory_version_value) == TYPE_FLOAT and is_finite(float(inventory_version_value)) and is_equal_approx(float(inventory_version_value), floor(float(inventory_version_value))):
			environment["scenario_semantic_inventory_version"] = int(inventory_version_value)
	environment["depth"] = int(environment.get("depth", 0))
	environment["tier"] = int(environment.get("tier", 1))
	environment["turns"] = int(environment.get("turns", 0))
	environment["world_node_id"] = str(environment.get("world_node_id", environment.get("archetype_id", environment.get("id", "")))).strip_edges()
	environment["travel_locked_actions"] = maxi(0, int(environment.get("travel_locked_actions", 0)))
	environment["travel_lock_remaining"] = maxi(0, int(environment.get("travel_lock_remaining", environment["travel_locked_actions"])))
	environment["resolved_event_ids"] = JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))
	environment["game_ids"] = JsonCoerceScript._copy_array(environment.get("game_ids", []))
	environment["event_ids"] = JsonCoerceScript._copy_array(environment.get("event_ids", []))
	environment["item_offers"] = normalize_item_offers(JsonCoerceScript._copy_array(environment.get("item_offers", [])))
	environment["home_profile"] = JsonCoerceScript._copy_dict(environment.get("home_profile", {}))
	environment["home_containers"] = HomeManagement.normalize_containers(JsonCoerceScript._copy_array(environment.get("home_containers", [])))
	environment["home_container_index"] = maxi(0, int(environment.get("home_container_index", 0)))
	environment["home_lost"] = bool(environment.get("home_lost", false))
	environment["parent_archetype"] = str(environment.get("parent_archetype", ""))
	environment["service_ids"] = JsonCoerceScript._copy_array(environment.get("service_ids", []))
	environment["lender_hooks"] = JsonCoerceScript._copy_array(environment.get("lender_hooks", []))
	if str(environment.get("archetype_id", "")) != RunState.PAWN_SHOP_ARCHETYPE_ID:
		while environment["lender_hooks"].has(RunState.SALS_PAWN_COUNTER_ID):
			environment["lender_hooks"].erase(RunState.SALS_PAWN_COUNTER_ID)
	environment["suspicion_cues"] = JsonCoerceScript._copy_array(environment.get("suspicion_cues", []))
	environment["travel_hooks"] = JsonCoerceScript._copy_array(environment.get("travel_hooks", []))
	environment["next_archetypes"] = JsonCoerceScript._copy_array(environment.get("next_archetypes", []))
	environment["object_fixtures"] = JsonCoerceScript._copy_array(environment.get("object_fixtures", []))
	if environment.has("semantic_anchors"): environment["semantic_anchors"] = JsonCoerceScript._copy_dict(environment.get("semantic_anchors", {}))
	if environment.has("semantic_zones"): environment["semantic_zones"] = JsonCoerceScript._copy_dict(environment.get("semantic_zones", {}))
	if environment.has("semantic_actors"): environment["semantic_actors"] = JsonCoerceScript._copy_array(environment.get("semantic_actors", []))
	environment["local_narrative_flags"] = JsonCoerceScript._copy_dict(environment.get("local_narrative_flags", {}))
	if environment.has("crew_presence"):
		environment["crew_presence"] = JsonCoerceScript._copy_array(environment.get("crew_presence", []))
	if environment.has("crew_switch_intel_uses"):
		environment["crew_switch_intel_uses"] = maxi(0, int(environment.get("crew_switch_intel_uses", 0)))
	if environment.has("crew_switch_intel_visit_id"):
		environment["crew_switch_intel_visit_id"] = str(environment.get("crew_switch_intel_visit_id", ""))
	var game_states := _normalize_owned_game_states(environment.get("game_states", {}))
	environment["game_states"] = game_states
	for game_id in game_states:
		var blackjack_table: Dictionary = game_states[game_id]
		blackjack_table.erase("_blackjack_pending_apply_receipt")
		if blackjack_table.has(BlackjackActionAuthorityScript.LEDGER_KEY):
			var binding := RunState.action_authority_table_binding(game_id, environment)
			var ledger := BlackjackActionAuthorityScript.validate_persisted_ledger(blackjack_table.get(BlackjackActionAuthorityScript.LEDGER_KEY), binding)
			if ledger.is_empty():
				blackjack_table.erase(BlackjackActionAuthorityScript.LEDGER_KEY)
			else:
				blackjack_table[BlackjackActionAuthorityScript.LEDGER_KEY] = ledger
	environment["visual_context"] = JsonCoerceScript._copy_dict(environment.get("visual_context", {}))
	environment["layout"] = EnvironmentInstance.ensure_generated_layout(environment)
	environment["security_profile"] = JsonCoerceScript._copy_dict(environment.get("security_profile", {}))
	environment["economic_profile"] = normalize_economic_profile(JsonCoerceScript._copy_dict(environment.get("economic_profile", {})))
	environment["objective_hint"] = str(environment.get("objective_hint", ""))
	environment["demo_objective"] = JsonCoerceScript._copy_dict(environment.get("demo_objective", {}))
	var scenario_state := ScenarioEngineScript.normalize_state(environment.get("scenario_state", {}))
	if scenario_state.is_empty():
		for legacy_key in ["scenario_state", "scenario_id", "scenario_phase_index", "scenario_phase_action_counter"]:
			environment.erase(legacy_key)
	else:
		environment["scenario_state"] = scenario_state
		environment["scenario_id"] = str(scenario_state.get("id", ""))
		environment["scenario_phase_index"] = int(scenario_state.get("phase_index", 0))
		environment["scenario_phase_action_counter"] = int(scenario_state.get("phase_action_counter", 0))
		for scenario_array_key in ["scenario_patron_ids", "scenario_staff_ids"]:
			environment[scenario_array_key] = JsonCoerceScript._copy_array(environment.get(scenario_array_key, []))
		for scenario_dict_key in ["scenario_game_modifiers", "scenario_presentation", "scenario_exclusive_opportunity", "scenario_hook_flags"]:
			environment[scenario_dict_key] = JsonCoerceScript._copy_dict(environment.get(scenario_dict_key, {}))
	var has_persisted_sequence := environment.has("scenario_sequence_state")
	var raw_sequence_state: Variant = environment.get("scenario_sequence_state", {})
	var sequence_state := JsonCoerceScript._copy_dict(raw_sequence_state)
	if typeof(sequence_state.get("schema_version")) == TYPE_FLOAT and is_finite(float(sequence_state.get("schema_version"))) and is_equal_approx(float(sequence_state.get("schema_version")), floor(float(sequence_state.get("schema_version")))):
		sequence_state["schema_version"] = int(sequence_state.get("schema_version"))
	var sequence_state_errors := ScenarioOperationRegistryScript.validate_bounded_variant("persisted scenario sequence state", raw_sequence_state) if has_persisted_sequence else []
	var sequence_identity_valid := typeof(raw_sequence_state) == TYPE_DICTIONARY and not sequence_state.is_empty() and typeof(sequence_state.get("schema_version")) == TYPE_INT and int(sequence_state.get("schema_version", 0)) == ScenarioSequenceRuntimeScript.STATE_SCHEMA_VERSION and typeof(sequence_state.get("scenario_id")) == TYPE_STRING and not str(sequence_state.get("scenario_id", "")).strip_edges().is_empty() and ScenarioSequenceRuntimeScript._persisted_collections_within_limits(sequence_state)
	if has_persisted_sequence and (not sequence_state_errors.is_empty() or not sequence_identity_valid):
		environment.erase("scenario_sequence_state")
		environment.erase("scenario_sequence_projection")
		environment.erase("scenario_render_snapshot")
		environment.erase("scenario_sequence_pending_visit_id")
		environment["scenario_sequence_migration_error"] = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
	elif has_persisted_sequence:
		var sequence_definition := JsonCoerceScript._copy_dict(environment.get("scenario_sequence_definition", {}))
		var normalized_sequence_state := ScenarioSequenceRuntimeScript.normalize_state(sequence_state, sequence_definition)
		if normalized_sequence_state.is_empty():
			environment.erase("scenario_sequence_state")
			environment.erase("scenario_sequence_projection")
			environment.erase("scenario_render_snapshot")
			environment.erase("scenario_sequence_pending_visit_id")
			environment["scenario_sequence_migration_error"] = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
		else:
			environment["scenario_sequence_state"] = normalized_sequence_state
			environment.erase("scenario_sequence_projection")
			environment.erase("scenario_render_snapshot")
			var baseline_sources := {
				"scenario_sequence_base_game_ids": "game_ids",
				"scenario_sequence_base_service_ids": "service_ids",
				"scenario_sequence_base_travel_hooks": "travel_hooks",
			}
			for baseline_array_key in baseline_sources.keys():
				var source_key := str(baseline_sources.get(baseline_array_key, ""))
				environment[baseline_array_key] = JsonCoerceScript._copy_array(environment.get(baseline_array_key, environment.get(source_key, [])))
			environment["scenario_sequence_base_game_modifiers"] = JsonCoerceScript._copy_dict(environment.get("scenario_sequence_base_game_modifiers", environment.get("scenario_game_modifiers", {})))
	if environment.has("scenario_sequence_migration"):
		environment["scenario_sequence_migration"] = JsonCoerceScript._copy_dict(environment.get("scenario_sequence_migration", {}))
	if environment.has(CrewWorldSequenceAdapterScript.CONTAINER_KEY):
		var world_instances := CrewWorldSequenceAdapterScript.durable_container(environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
		if world_instances.is_empty(): environment.erase(CrewWorldSequenceAdapterScript.CONTAINER_KEY)
		else: environment[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = world_instances
	_normalize_environment_layers(environment)
	EnvironmentInstance.reconcile_object_manifest(environment)
	RunState._strip_scenario_semantic_ephemera(environment)
	return environment


static func _normalize_environment_layers(environment: Dictionary) -> void:
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	var has_schema := int(environment.get("environment_layer_schema_version", 0)) > 0
	if not has_schema and archetype_id == RunState.TIER_TWO_UNDERGROUND_SOURCE_ID:
		environment["display_name"] = "The Punchline"
		environment["environment_layer_schema_version"] = EnvironmentInstance.ENVIRONMENT_LAYER_SCHEMA_VERSION
		environment["current_layer_id"] = "casino"
		environment["default_layer_id"] = "club"
		environment["layer_ids"] = ["club", "casino", "back_room"]
		environment["layer_display_name"] = "Hidden Casino"
		environment["layer_discovery"] = {"club": true, "casino": true, "back_room": false}
		environment["layer_transitions"] = [
			{"target_layer_id": "club", "label": "Comedy Club", "description": "Take the stairs back to the public room."},
			{"target_layer_id": "back_room", "label": "Crew Back Room", "description": "A private door behind the tables.", "requires_discovered": true, "access_paths": [{"method": "crew_rank", "min_crew_rank": "made"}, {"method": "rook_escort", "flags_any": ["rook_escort_punchline_back_room"]}], "requires_current_access": true, "locked_reason": "Rook keeps this door for made company or people he escorts."},
		]
		environment["layer_ambient_lines"] = []
		environment["layer_ambient_label"] = ""
		environment["layer_ambient_prop"] = ""
		environment["layer_ambient_rotate_actions"] = 1
		environment["layer_ambient_index"] = 0
		environment["layer_ambient_line"] = ""
		var legacy_body := environment.duplicate(true)
		legacy_body.erase("layer_states")
		environment["layer_states"] = {"casino": legacy_body}
		has_schema = true
	if not has_schema:
		return
	environment["environment_layer_schema_version"] = EnvironmentInstance.ENVIRONMENT_LAYER_SCHEMA_VERSION
	environment["current_layer_id"] = str(environment.get("current_layer_id", environment.get("default_layer_id", ""))).strip_edges()
	environment["default_layer_id"] = str(environment.get("default_layer_id", environment.get("current_layer_id", ""))).strip_edges()
	environment["layer_ids"] = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment.get("layer_ids", [])))
	environment["layer_display_name"] = str(environment.get("layer_display_name", "")).strip_edges()
	environment["layer_transitions"] = JsonCoerceScript._copy_array(environment.get("layer_transitions", []))
	_normalize_private_layer_access(environment)
	environment["layer_discovery"] = JsonCoerceScript._copy_dict(environment.get("layer_discovery", {}))
	var states := JsonCoerceScript._copy_dict(environment.get("layer_states", {}))
	for state_id_value in states.keys():
		var body := JsonCoerceScript._copy_dict(states.get(state_id_value, {}))
		body.erase("layer_states")
		if body.has("scenario_sequence_state"):
			var raw_layer_sequence_state: Variant = body.get("scenario_sequence_state", {})
			var layer_sequence_state := JsonCoerceScript._copy_dict(raw_layer_sequence_state)
			if typeof(layer_sequence_state.get("schema_version")) == TYPE_FLOAT and is_finite(float(layer_sequence_state.get("schema_version"))) and is_equal_approx(float(layer_sequence_state.get("schema_version")), floor(float(layer_sequence_state.get("schema_version")))):
				layer_sequence_state["schema_version"] = int(layer_sequence_state.get("schema_version"))
			var layer_sequence_valid := typeof(raw_layer_sequence_state) == TYPE_DICTIONARY \
				and not layer_sequence_state.is_empty() \
				and ScenarioOperationRegistryScript.validate_bounded_variant("persisted layer scenario sequence state", raw_layer_sequence_state).is_empty() \
				and typeof(layer_sequence_state.get("schema_version")) == TYPE_INT \
				and int(layer_sequence_state.get("schema_version", 0)) == ScenarioSequenceRuntimeScript.STATE_SCHEMA_VERSION \
				and typeof(layer_sequence_state.get("scenario_id")) == TYPE_STRING \
				and not str(layer_sequence_state.get("scenario_id", "")).strip_edges().is_empty() \
				and ScenarioSequenceRuntimeScript._persisted_collections_within_limits(layer_sequence_state)
			if not layer_sequence_valid:
				body.erase("scenario_sequence_state")
				body["scenario_sequence_migration_error"] = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
		_normalize_private_layer_access(body)
		body["layout"] = EnvironmentInstance.ensure_generated_layout(body)
		states[str(state_id_value)] = body
	environment["layer_states"] = states
	environment["layer_ambient_lines"] = JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment.get("layer_ambient_lines", [])))
	environment["layer_ambient_label"] = str(environment.get("layer_ambient_label", "")).strip_edges()
	environment["layer_ambient_prop"] = str(environment.get("layer_ambient_prop", "")).strip_edges()
	environment["layer_ambient_rotate_actions"] = maxi(1, int(environment.get("layer_ambient_rotate_actions", 1)))
	environment["layer_ambient_index"] = maxi(0, int(environment.get("layer_ambient_index", 0)))
	environment["layer_ambient_line"] = str(environment.get("layer_ambient_line", "")).strip_edges()


static func _normalize_private_layer_access(environment: Dictionary) -> void:
	if str(environment.get("archetype_id", "")) != RunState.TIER_TWO_UNDERGROUND_SOURCE_ID:
		return
	var transitions := JsonCoerceScript._copy_array(environment.get("layer_transitions", []))
	for value in transitions:
		if typeof(value) != TYPE_DICTIONARY or str(value.get("target_layer_id", "")) != "back_room":
			continue
		value["requires_current_access"] = true
		value["locked_reason"] = "Rook keeps this door for made company or people he escorts."
		var configured_rank := CrewStateModelScript.back_room_min_rank()
		value["access_paths"] = [{"method": "crew_rank", "min_crew_rank": configured_rank}, {"method": "rook_escort", "flags_any": ["rook_escort_punchline_back_room"]}]
	environment["layer_transitions"] = transitions


static func normalize_scenario_recent(value: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for archetype_value in value.keys():
		var archetype_id := str(archetype_value).strip_edges()
		if archetype_id.is_empty():
			continue
		var recent := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(value.get(archetype_value, [])))
		if recent.size() > 3:
			recent = recent.slice(0, 3)
		if not recent.is_empty():
			result[archetype_id] = recent
	return result


static func normalize_environment_situation_cycles(value: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for node_value in value.keys():
		var node_id := str(node_value).strip_edges()
		var record_value: Variant = value.get(node_value, {})
		if node_id.is_empty() or typeof(record_value) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = record_value
		var cycle_id := str(record.get("cycle_id", "")).strip_edges()
		if cycle_id.is_empty():
			continue
		result[node_id] = {
			"cycle_id": cycle_id,
			"scenario_id": str(record.get("scenario_id", "")).strip_edges(),
		}
		for key in ["schedule_version", "phase", "opened_at", "closes_at", "scenario_closes_at", "history", "base_profiles"]:
			if record.has(key):
				var retained: Variant = record.get(key)
				result[node_id][key] = retained.duplicate(true) if typeof(retained) in [TYPE_ARRAY, TYPE_DICTIONARY] else retained
	return result


static func normalize_closing_time_state(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	var phase := str(data.get("phase", "")).strip_edges()
	if phase != RunState.CLOSING_TIME_PHASE_GRACE and phase != RunState.CLOSING_TIME_PHASE_FORCED_TRAVEL:
		return {}
	var environment_id := str(data.get("environment_id", "")).strip_edges()
	var display_name := str(data.get("display_name", environment_id.replace("_", " ").capitalize())).strip_edges()
	if display_name.is_empty():
		display_name = "This venue"
	return {
		"phase": phase,
		"environment_id": environment_id,
		"world_node_id": str(data.get("world_node_id", "")).strip_edges(),
		"archetype_id": str(data.get("archetype_id", environment_id)).strip_edges(),
		"display_name": display_name,
		"started_game_clock_minutes": maxi(0, int(data.get("started_game_clock_minutes", 0))),
		"started_minute_of_day": clampi(int(data.get("started_minute_of_day", 0)), 0, EnvironmentHours.MINUTES_PER_DAY - 1),
		"grace_actions_remaining": maxi(0, int(data.get("grace_actions_remaining", 0))),
		"message": str(data.get("message", "%s is closing." % display_name)),
	}


static func normalize_event_cadence(run: RunState, data: Dictionary) -> Dictionary:
	if data.is_empty():
		return run._new_event_cadence_state()
	var normalized := data.duplicate(true)
	normalized["rng_seed"] = maxi(1, int(normalized.get("rng_seed", run.seed_value)))
	normalized["rng_state"] = maxi(1, int(normalized.get("rng_state", normalized.get("rng_seed", run.seed_value))))
	normalized["action_index"] = maxi(0, int(normalized.get("action_index", 0)))
	normalized["last_world_event_action"] = int(normalized.get("last_world_event_action", -9999))
	normalized["last_modal_closed_action"] = int(normalized.get("last_modal_closed_action", -9999))
	normalized["visit_key"] = str(normalized.get("visit_key", ""))
	normalized["visit_should_fire"] = bool(normalized.get("visit_should_fire", false))
	normalized["visit_min_action"] = maxi(0, int(normalized.get("visit_min_action", 0)))
	normalized["visit_event_count"] = maxi(0, int(normalized.get("visit_event_count", 0)))
	normalized["visit_event_ids"] = JsonCoerceScript._copy_array(normalized.get("visit_event_ids", []))
	normalized["seen_event_counts"] = JsonCoerceScript._copy_dict(normalized.get("seen_event_counts", {}))
	normalized["visit_count"] = maxi(0, int(normalized.get("visit_count", 0)))
	normalized["quiet_visit_count"] = maxi(0, int(normalized.get("quiet_visit_count", 0)))
	return normalized


static func normalize_item_offers(offers: Array) -> Array:
	var result: Array = []
	for offer in offers:
		if typeof(offer) != TYPE_DICTIONARY:
			continue
		var item_offer := (offer as Dictionary).duplicate(true)
		if item_offer.has("price"):
			item_offer["price"] = int(item_offer.get("price", 0))
		if item_offer.has("forfeited_pawn_shelf"):
			item_offer["forfeited_pawn_shelf"] = bool(item_offer.get("forfeited_pawn_shelf", false))
		result.append(item_offer)
	return result


static func _normalize_owned_game_states(value: Variant) -> Dictionary:
	if value is not Dictionary:
		return {}
	var states: Dictionary = value
	var result := {}
	for key in states:
		var game_id := str(key)
		if game_id.is_empty():
			continue
		var state: Variant = states[key]
		if state is Dictionary:
			result[game_id] = state
	return result


static func normalize_economic_profile(profile: Dictionary) -> Dictionary:
	var result := profile.duplicate(true)
	for key in ["stake_floor", "stake_ceiling"]:
		if result.has(key):
			result[key] = int(result.get(key, 0))
	if typeof(result.get("game_stake_floor_overrides", {})) == TYPE_DICTIONARY:
		var normalized_floor_overrides: Dictionary = {}
		var floor_overrides: Dictionary = result.get("game_stake_floor_overrides", {})
		for game_id in floor_overrides.keys():
			var normalized_id := str(game_id).strip_edges()
			if normalized_id.is_empty():
				continue
			normalized_floor_overrides[normalized_id] = maxi(0, int(floor_overrides.get(game_id, 0)))
		result["game_stake_floor_overrides"] = normalized_floor_overrides
	if typeof(result.get("game_stake_ceiling_overrides", {})) == TYPE_DICTIONARY:
		var normalized_overrides: Dictionary = {}
		var overrides: Dictionary = result.get("game_stake_ceiling_overrides", {})
		for game_id in overrides.keys():
			var normalized_id := str(game_id).strip_edges()
			if normalized_id.is_empty():
				continue
			normalized_overrides[normalized_id] = maxi(0, int(overrides.get(game_id, 0)))
		result["game_stake_ceiling_overrides"] = normalized_overrides
	return result
