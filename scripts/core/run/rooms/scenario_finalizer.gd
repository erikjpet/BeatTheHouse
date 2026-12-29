extends RefCounted

const ArtContractsScript := preload("res://scripts/core/art_contracts.gd")
const CrewRecruitmentModelScript := preload("res://scripts/core/crew/crew_recruitment_model.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const EnvironmentBaseSemanticRecordsScript := preload("res://scripts/core/rooms/environment_base_semantic_records.gd")
const EnvironmentObjectManifestScript := preload("res://scripts/core/rooms/environment_object_manifest.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")
const EnvironmentSemanticInventoryScript := preload("res://scripts/core/rooms/environment_semantic_inventory.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/rooms/environment_slot_binder.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const RoomMembership := preload("res://scripts/core/run/rooms/room_membership.gd")
const RoomPresentationPublicationScript := preload("res://scripts/core/rooms/room_presentation_publication.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioLayoutResolverScript := preload("res://scripts/core/scenarios/scenario_layout_resolver.gd")
const ScenarioOperationRegistryScript := preload("res://scripts/core/scenarios/scenario_operation_registry.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSequenceSchemaScript := preload("res://scripts/core/scenarios/scenario_sequence_schema.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")


static func world_sequence_finalize_base_semantics(run: RunState, interactable_records: Array, library: ContentLibrary, layout_context: Dictionary = {}) -> Dictionary:
	var preparation := run.world_sequence_prepare_semantic_finalization()
	if bool(preparation.get("inactive", false)): return preparation
	if library == null: return {"ok": false, "errors": ["World sequence semantic finalization requires ContentLibrary."]}
	var producer_context := _base_producer_context(run)
	var stamped := EnvironmentBaseSemanticRecordsScript.stamp_interactable_records(interactable_records, run.current_environment, library, producer_context)
	if not bool(stamped.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(stamped.get("errors", []))}
	var stamped_records := JsonCoerceScript._copy_array(stamped.get("records", []))
	var sealed_records: Array = []
	for record_value in stamped_records:
		if typeof(record_value) == TYPE_DICTIONARY and bool((record_value as Dictionary).get("interactive", true)):
			sealed_records.append((record_value as Dictionary).duplicate(true))
	var produced := EnvironmentBaseSemanticRecordsScript.from_interactable_records(sealed_records)
	if not bool(produced.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(produced.get("errors", []))}
	var interactions := JsonCoerceScript._copy_array(produced.get("interactions", []))
	var dynamic_actors := EnvironmentBaseSemanticRecordsScript.authorized_dynamic_actor_records(run.current_environment, library)
	if not bool(dynamic_actors.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(dynamic_actors.get("errors", []))}
	var actors := JsonCoerceScript._copy_array(produced.get("actors", []))
	actors.append_array(JsonCoerceScript._copy_array(dynamic_actors.get("records", [])))
	var semantic_environment := run.current_environment.duplicate(true)
	semantic_environment["scenario_base_producer_context"] = producer_context.duplicate(true)
	var sealed := EnvironmentSemanticInventoryScript.for_instance(semantic_environment, library, interactions, actors)
	var inventory_errors := EnvironmentSemanticInventoryScript.validate(sealed)
	if not inventory_errors.is_empty(): return {"ok": false, "errors": inventory_errors}
	var candidate := run.current_environment.duplicate(true)
	candidate["scenario_base_interactions"] = interactions
	candidate["scenario_base_actors"] = actors
	candidate["scenario_base_producer_context"] = producer_context.duplicate(true)
	candidate["scenario_semantic_action_digest"] = ScenarioSequenceRuntimeScript.base_interaction_action_authority_digest(interactions)
	candidate["scenario_semantic_inventory"] = sealed
	candidate["scenario_semantic_inventory_version"] = int(sealed.get("schema_version", 0))
	candidate["scenario_semantic_digest"] = str(sealed.get("digest", ""))
	candidate["scenario_semantic_ready"] = true
	candidate["scenario_event_choices"] = EnvironmentSemanticInventoryScript.event_choice_index(JsonCoerceScript._copy_array(candidate.get("event_ids", [])), library)
	candidate["scenario_layout_base_records"] = sealed_records.duplicate(true)
	candidate["scenario_layout_context"] = layout_context.duplicate(true)
	run.current_environment = candidate
	var activation := run.world_sequence_activate_current_mounts()
	if not bool(activation.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(activation.get("errors", []))}
	var composed := resolve_world_sequence_composed_layout(run, sealed_records, layout_context)
	if not bool(composed.get("ok", false)): return composed
	composed["world_sequences"] = activation
	composed["records"] = sealed_records
	composed["state"] = {}
	run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
	return composed


static func finalize_in_steps(run: RunState, library: ContentLibrary, layout_context: Dictionary = {}, frame_boundary: Signal = Signal()) -> Dictionary:
	var legacy_rejection := RunState._scratch_scalper_legacy_rejection_errors(run.current_environment)
	if not legacy_rejection.is_empty():
		return {"ok": false, "inactive": false, "errors": legacy_rejection}
	if bool(run.current_environment.get("scenario_restore_pending_trusted_rebuild", false)):
		var incoming_proof := RoomPresentationPublicationScript.validate(run.current_environment, false)
		if not bool(incoming_proof.get("ok", false)):
			return {"ok": false, "inactive": false, "errors": JsonCoerceScript._copy_array(incoming_proof.get("errors", []))}
	var narrative_flags := JsonCoerceScript._copy_dict(run.current_environment.get("local_narrative_flags", {}))
	if bool(narrative_flags.get("environment_test_session", false)):
		layout_context = layout_context.duplicate(true)
		layout_context["authoring_preview"] = true
	var definition := ScenarioSession.sequence_definition_readonly(run)
	var scenario_active := ScenarioSequenceSchemaScript.is_sequence(definition)
	var world_only := not scenario_active and bool(run.world_sequence_prepare_semantic_finalization().get("active", false))
	if not scenario_active and not world_only:
		var publication := await RoomMembership.publish_in_steps(run, frame_boundary)
		return {"ok": bool(publication.get("ok", false)), "inactive": true, "errors": JsonCoerceScript._copy_array(publication.get("errors", []))}
	if world_only:
		var incoming_errors := EnvironmentInstance.object_manifest_errors(run.current_environment)
		var incoming_authority := EnvironmentSlotBinderScript.validate_base_layout_authority(run.current_environment)
		incoming_errors.append_array(JsonCoerceScript._copy_array(incoming_authority.get("errors", [])))
		if not incoming_errors.is_empty():
			return {"ok": false, "errors": incoming_errors}
		var membership := run.reconcile_environment_object_membership(run.current_environment)
		if not bool(membership.get("ok", false)):
			return {"ok": false, "errors": JsonCoerceScript._copy_array(membership.get("errors", []))}
	var authoritative_environment := run.current_environment.duplicate(false) if world_only else _authoritative_environment_for_finalization(run, definition)
	var surface_map := EnvironmentPlacementScript.surface_map(authoritative_environment)
	var placement_context := {
		"surface_map": surface_map,
		"slot_map_digest": EnvironmentSlotBinderScript.slot_map_digest(surface_map),
	}
	authoritative_environment["layout"] = _refresh_authoritative_baseline_layout(authoritative_environment, library, placement_context)
	var authoritative_physical_errors := JsonCoerceScript._copy_array(EnvironmentInstance.object_manifest_errors(authoritative_environment, placement_context))
	for error_value in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(authoritative_environment.get("layout", {})).get("placement_errors", [])):
		var message := str(error_value).strip_edges()
		if not message.is_empty() and not authoritative_physical_errors.has(message):
			authoritative_physical_errors.append(message)
	if not authoritative_physical_errors.is_empty():
		return _semantic_finalization_failure(run, authoritative_physical_errors, bool(run.current_environment.get("scenario_semantic_ready", false)))
	if not frame_boundary.is_null():
		await frame_boundary
	var authoritative := EnvironmentBaseSemanticRecordsScript.authoritative_interactable_records(authoritative_environment, library, placement_context)
	if not bool(authoritative.get("ok", false)):
		return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(authoritative.get("errors", [])), bool(run.current_environment.get("scenario_semantic_ready", false)))
	var base_records := JsonCoerceScript._copy_array(authoritative.get("records", []))
	if world_only:
		base_records = run._world_only_without_crew_live_table_base_record(base_records)
	var finalization_occupancy := JsonCoerceScript._copy_dict(layout_context.get("slot_occupancy", {}))
	var proof_occupancy := finalization_occupancy.duplicate(true)
	var baseline_event_ids := JsonCoerceScript._copy_array(authoritative_environment.get("event_ids", []))
	var historical_event_slots := false
	for slot_id in proof_occupancy.keys():
		var occupant := str(proof_occupancy.get(slot_id, ""))
		if occupant.begins_with("event:") and not baseline_event_ids.has(occupant.trim_prefix("event:")):
			proof_occupancy.erase(slot_id)
			historical_event_slots = true
	if world_only or not proof_occupancy.is_empty():
		var authoritative_layout := JsonCoerceScript._copy_dict(authoritative_environment.get("layout", {}))
		var bound := EnvironmentSlotBinderScript.bind_base_records(
			authoritative_environment,
			base_records,
			JsonCoerceScript._copy_dict(authoritative_layout.get("slot_bindings", {})),
			proof_occupancy
		)
		if not bool(bound.get("ok", false)):
			return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(bound.get("errors", [])), bool(run.current_environment.get("scenario_semantic_ready", false)))
		base_records = JsonCoerceScript._copy_array(bound.get("records", []))
	else:
		proof_occupancy = JsonCoerceScript._copy_dict(authoritative.get("slot_occupancy", {}))
	var finalization_context := layout_context.duplicate(true)
	finalization_context["slot_occupancy"] = finalization_occupancy if historical_event_slots else proof_occupancy
	if not frame_boundary.is_null():
		await frame_boundary
	if world_only:
		var finalized := world_sequence_finalize_base_semantics(run, base_records, library, finalization_context)
		if not bool(finalized.get("ok", false)):
			return finalized
		if not frame_boundary.is_null():
			await frame_boundary
		var publication := await RoomMembership.publish_in_steps(run, frame_boundary)
		if not bool(publication.get("ok", false)):
			return publication
		return finalized
	return await _finalize_trusted_base_semantics(run, base_records, library, finalization_context, authoritative_environment, frame_boundary)


static func _event_choice_authority(run: RunState, definition: Dictionary, library: ContentLibrary, environment_override: Dictionary = {}) -> Dictionary:
	var environment := environment_override if not environment_override.is_empty() else run.current_environment
	var sealed_source := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(environment.get("scenario_semantic_inventory", {})).get("source_provenance", {}))
	var event_ids := JsonCoerceScript._copy_array(sealed_source.get("event_ids", environment.get("event_ids", [])))
	var authoring := JsonCoerceScript._copy_dict(definition.get("sequence_authoring", {}))
	var references := JsonCoerceScript._copy_dict(authoring.get("references", {}))
	for event_id_value in JsonCoerceScript._copy_array(references.get("events", [])):
		var event_id := str(event_id_value).strip_edges()
		if not event_id.is_empty() and not event_ids.has(event_id):
			event_ids.append(event_id)
	return EnvironmentSemanticInventoryScript.event_choice_index(event_ids, library)


static func _authoritative_environment_for_finalization(run: RunState, definition: Dictionary) -> Dictionary:
	var result := _terminal_authoritative_environment(run, definition)
	result = result.duplicate(false)
	var sealed_source := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_semantic_inventory", {})).get("source_provenance", {}))
	if not sealed_source.is_empty():
		result["event_ids"] = JsonCoerceScript._copy_array(sealed_source.get("event_ids", result.get("event_ids", [])))
		result["resolved_event_ids"] = []
	else:
		var persisted_event_source := _persisted_base_event_ids(result)
		var restored_event_ids := JsonCoerceScript._copy_array(persisted_event_source.get("event_ids", []))
		if not bool(persisted_event_source.get("authenticated", false)):
			restored_event_ids = JsonCoerceScript._copy_array(result.get("event_ids", []))
			var physical_event_ids: Dictionary = {}
			for row_value in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(result.get("object_manifest", {})).get("rows", [])):
				var row := JsonCoerceScript._copy_dict(row_value)
				var object_id := str(row.get("object_id", ""))
				if object_id.begins_with("event:"): physical_event_ids[object_id.trim_prefix("event:")] = true
			for resolved_event_id_value in JsonCoerceScript._copy_array(result.get("resolved_event_ids", [])):
				var resolved_event_id := str(resolved_event_id_value).strip_edges()
				if not physical_event_ids.has(resolved_event_id): continue
				if not resolved_event_id.is_empty() and not restored_event_ids.has(resolved_event_id):
					restored_event_ids.append(resolved_event_id)
		result["event_ids"] = restored_event_ids
		result["resolved_event_ids"] = []
	var semantic := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})).get("semantic_state", {}))
	var expected_version := int(run.current_environment.get("scenario_semantic_inventory_version", 0))
	var expected_digest := str(run.current_environment.get("scenario_semantic_digest", ""))
	if expected_version > 0 and not expected_digest.is_empty() \
			and int(semantic.get("inventory_schema_version", 0)) == expected_version \
			and str(semantic.get("inventory_digest", "")) == expected_digest:
		var baseline_offers := JsonCoerceScript._copy_array(result.get("item_offers", []))
		var offered_ids: Dictionary = {}
		for offer_value in baseline_offers:
			var offer := JsonCoerceScript._copy_dict(offer_value)
			offered_ids[str(offer.get("object_id", "item:%s" % str(offer.get("id", ""))))] = true
		var targets := JsonCoerceScript._copy_dict(semantic.get("target_inventory", {}))
		for identity_value in JsonCoerceScript._copy_array(targets.get("scene_objects", [])):
			var identity := str(identity_value)
			if not identity.begins_with("base::item:"):
				continue
			var object_id := identity.trim_prefix("base::")
			if not offered_ids.has(object_id):
				baseline_offers.append({"id": object_id.trim_prefix("item:"), "object_id": object_id})
				offered_ids[object_id] = true
		result["item_offers"] = baseline_offers
	var baseline_fields := {
		"scenario_sequence_base_game_ids": "game_ids",
		"scenario_sequence_base_service_ids": "service_ids",
		"scenario_sequence_base_travel_hooks": "travel_hooks",
		"scenario_sequence_base_game_modifiers": "scenario_game_modifiers",
	}
	for source_value in baseline_fields.keys():
		var source := str(source_value)
		if not run.current_environment.has(source): continue
		var target := str(baseline_fields.get(source, ""))
		var value: Variant = run.current_environment.get(source)
		result[target] = value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value
	RoomMembership.sync_crew_heist_manifest_entries(result)
	if run.current_environment.has("scenario_sequence_base_layout_object_rects"):
		var layout := JsonCoerceScript._copy_dict(result.get("layout", {}))
		var baseline_rects := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_base_layout_object_rects", {}))
		var live_rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
		var bindings := JsonCoerceScript._copy_dict(layout.get("slot_bindings", {}))
		var reconciled_rects: Dictionary = {}
		var baseline_ids := baseline_rects.keys()
		var sealed_crew_ids := _sealed_crew_baseline_layout_ids(run)
		for crew_id in sealed_crew_ids:
			if not baseline_ids.has(crew_id): baseline_ids.append(crew_id)
		for object_id_value in baseline_ids:
			var object_id := str(object_id_value)
			var binding := JsonCoerceScript._copy_dict(bindings.get(object_id, {}))
			if str(binding.get("presentation_mode", "")) == "room" and live_rects.has(object_id):
				reconciled_rects[object_id] = JsonCoerceScript._copy_dict(live_rects.get(object_id, {}))
		layout["object_rects"] = reconciled_rects
		var baseline_event_ids := JsonCoerceScript._copy_array(result.get("event_ids", []))
		var removed_event_binding := false
		var overflow_ids := JsonCoerceScript._copy_array(layout.get("slot_overflow_ids", []))
		for binding_id_value in bindings.keys():
			var binding_id := str(binding_id_value)
			if binding_id.begins_with("event:") and not baseline_event_ids.has(binding_id.trim_prefix("event:")):
				bindings.erase(binding_id_value)
				overflow_ids.erase(binding_id)
				removed_event_binding = true
		if removed_event_binding:
			layout["slot_bindings"] = bindings
			layout["slot_overflow_ids"] = overflow_ids
			layout["slot_binding_digest"] = EnvironmentSlotBinderScript.binding_digest(bindings)
			layout.erase("grounding_signature")
		result["layout"] = layout
		if not sealed_crew_ids.is_empty():
			result["scenario_sequence_base_layout_object_rects"] = reconciled_rects.duplicate(true)
	if scratch_scalper_environment(result) and result.has("scenario_sequence_base_layout_object_rects"):
		var scratch_baseline := JsonCoerceScript._copy_dict(result.get("scenario_sequence_base_layout_object_rects", {}))
		scratch_baseline.erase("dialogue:scratch_ticket_scalper")
		result["scenario_sequence_base_layout_object_rects"] = scratch_baseline
	var canonical_layout := JsonCoerceScript._copy_dict(result.get("layout", {}))
	var canonical_rects_value: Variant = JSON.parse_string(JSON.stringify(JsonCoerceScript._copy_dict(canonical_layout.get("object_rects", {}))))
	if typeof(canonical_rects_value) == TYPE_DICTIONARY:
		canonical_layout["object_rects"] = canonical_rects_value
		result["layout"] = canonical_layout
	return result


static func _sealed_crew_baseline_layout_ids(run: RunState) -> Array[String]:
	var result: Array[String] = []
	if str(run.current_environment.get("archetype_id", "")) != RunState.TIER_TWO_UNDERGROUND_SOURCE_ID or str(run.current_environment.get("current_layer_id", "")) != "casino":
		return result
	var semantic := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})).get("semantic_state", {}))
	if typeof(run.current_environment.get("scenario_semantic_inventory_version")) != TYPE_INT or typeof(run.current_environment.get("scenario_semantic_digest")) != TYPE_STRING:
		return result
	var expected_version := int(run.current_environment.get("scenario_semantic_inventory_version", 0))
	var expected_digest := str(run.current_environment.get("scenario_semantic_digest", ""))
	if expected_version <= 0 or not JsonCoerceScript._valid_sha256(expected_digest) or int(semantic.get("inventory_schema_version", 0)) != expected_version or str(semantic.get("inventory_digest", "")) != expected_digest:
		return result
	var crew_events := CrewRecruitmentModelScript.contact_event_ids()
	crew_events.append_array(CrewRecruitmentModelScript.recruitment_event_ids())
	crew_events.append("recruitment_rook_leads")
	var targets := JsonCoerceScript._copy_dict(semantic.get("target_inventory", {}))
	for identity_value in JsonCoerceScript._copy_array(targets.get("scene_objects", [])):
		var identity := str(identity_value)
		if not identity.begins_with("event::event:"):
			continue
		var event_id := identity.trim_prefix("event::event:")
		if crew_events.has(event_id): result.append("event:%s" % event_id)
	return result


static func _persisted_base_event_ids(environment: Dictionary) -> Dictionary:
	var state := JsonCoerceScript._copy_dict(environment.get("scenario_sequence_state", {}))
	var semantic := JsonCoerceScript._copy_dict(state.get("semantic_state", {}))
	var expected_version := int(environment.get("scenario_semantic_inventory_version", 0))
	var expected_digest := str(environment.get("scenario_semantic_digest", ""))
	if expected_version <= 0 or expected_digest.is_empty() \
			or int(semantic.get("inventory_schema_version", 0)) != expected_version \
			or str(semantic.get("inventory_digest", "")) != expected_digest:
		return {"authenticated": false, "event_ids": []}
	var available: Dictionary = {}
	for source in [JsonCoerceScript._copy_array(environment.get("event_ids", [])), JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))]:
		for event_id_value in source:
			var event_id := str(event_id_value).strip_edges()
			if not event_id.is_empty():
				available[event_id] = true
	var baseline: Dictionary = {}
	for event_id_value in JsonCoerceScript._copy_dict(semantic.get("event_choices", {})).keys():
		var event_id := str(event_id_value).strip_edges()
		if available.has(event_id):
			baseline[event_id] = true
	var target_inventory := JsonCoerceScript._copy_dict(semantic.get("target_inventory", {}))
	for identity_value in JsonCoerceScript._copy_array(target_inventory.get("scene_objects", [])):
		var identity := str(identity_value).strip_edges()
		if not identity.begins_with("event::event:"):
			continue
		var event_id := identity.trim_prefix("event::event:")
		if available.has(event_id):
			baseline[event_id] = true
	var result: Array = []
	for source in [JsonCoerceScript._copy_array(environment.get("event_ids", [])), JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))]:
		for event_id_value in source:
			var event_id := str(event_id_value).strip_edges()
			if baseline.has(event_id) and not result.has(event_id):
				result.append(event_id)
	return {"authenticated": true, "event_ids": result}


static func _refresh_authoritative_baseline_layout(environment: Dictionary, library: ContentLibrary, placement_context: Dictionary = {}) -> Dictionary:
	var layout := EnvironmentInstance.ensure_generated_layout(environment, library, placement_context)
	if not environment.has("scenario_sequence_base_layout_object_rects"):
		return layout
	var semantic := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(environment.get("scenario_sequence_state", {})).get("semantic_state", {}))
	var expected_version := int(environment.get("scenario_semantic_inventory_version", 0))
	var expected_digest := str(environment.get("scenario_semantic_digest", ""))
	if expected_version <= 0 or not JsonCoerceScript._valid_sha256(expected_digest) \
			or int(semantic.get("inventory_schema_version", 0)) != expected_version \
			or str(semantic.get("inventory_digest", "")) != expected_digest:
		return layout
	var baseline := JsonCoerceScript._copy_dict(environment.get("scenario_sequence_base_layout_object_rects", {}))
	var rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
	var bindings := JsonCoerceScript._copy_dict(layout.get("slot_bindings", {}))
	var event_ids := JsonCoerceScript._copy_array(environment.get("event_ids", []))
	var targets := JsonCoerceScript._copy_dict(semantic.get("target_inventory", {}))
	for identity_value in JsonCoerceScript._copy_array(targets.get("scene_objects", [])):
		var identity := str(identity_value)
		if not identity.begins_with("event::event:"):
			continue
		var object_id := identity.trim_prefix("event::")
		if not event_ids.has(object_id.trim_prefix("event:")):
			continue
		var binding := JsonCoerceScript._copy_dict(bindings.get(object_id, {}))
		if str(binding.get("presentation_mode", "")) == "room" and rects.has(object_id):
			baseline[object_id] = JsonCoerceScript._copy_dict(rects.get(object_id, {}))
		elif str(binding.get("presentation_mode", "")) == "overflow":
			baseline.erase(object_id)
	environment["scenario_sequence_base_layout_object_rects"] = baseline
	return layout


static func _terminal_authoritative_environment(run: RunState, definition: Dictionary) -> Dictionary:
	if not _terminal_semantic_refresh(run, definition):
		return run.current_environment
	var result := run.current_environment.duplicate(true)
	var layout := JsonCoerceScript._copy_dict(result.get("layout", {}))
	var object_rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
	var semantic := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(result.get("scenario_sequence_state", {})).get("semantic_state", {}))
	for service_value in JsonCoerceScript._copy_dict(semantic.get("services", {})).values():
		var service := JsonCoerceScript._copy_dict(service_value)
		if str(service.get("owner_namespace", "")) != "scenario" or bool(service.get("enabled", true)):
			continue
		var service_id := str(service.get("id", service.get("stable_object_id", ""))).strip_edges()
		if not service_id.is_empty():
			object_rects.erase("service:%s" % service_id)
	layout["object_rects"] = object_rects
	result["layout"] = layout
	return result


static func _finalize_trusted_base_semantics(run: RunState, trusted_records: Array, library: ContentLibrary, layout_context: Dictionary = {}, authenticated_baseline: Dictionary = {}, frame_boundary: Signal = Signal()) -> Dictionary:
	var legacy_rejection := RunState._scratch_scalper_legacy_rejection_errors(run.current_environment)
	if not legacy_rejection.is_empty():
		return {"ok": false, "inactive": false, "errors": legacy_rejection}
	ScenarioSession.ensure_scenario_host_public_context(run)
	var definition := ScenarioSession.sequence_definition_readonly(run)
	if not ScenarioSequenceSchemaScript.is_sequence(definition): return {"ok": true, "inactive": true, "errors": []}
	var refresh_attempt := bool(run.current_environment.get("scenario_semantic_ready", false)) \
			or run.current_environment.has("scenario_semantic_inventory_version") \
			or run.current_environment.has("scenario_semantic_digest")
	if library == null: return _semantic_finalization_failure(run, ["Scenario semantic finalization requires ContentLibrary."], refresh_attempt)
	var live_producer_context := _base_producer_context(run)
	var producer_context := live_producer_context
	if refresh_attempt:
		var base_context_present := run.current_environment.has("scenario_base_producer_context")
		var sealed_producer_context := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_base_producer_context", {}))
		if not base_context_present:
			sealed_producer_context = JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sealed_producer_context", {}))
		if not base_producer_context_valid(sealed_producer_context):
			return _invalidate_scenario_semantic_proof(run, "scenario semantic producer context is missing or malformed; explicit migration is required")
		producer_context = sealed_producer_context
	var semantic_environment := authenticated_baseline.duplicate(false)
	if semantic_environment.is_empty():
		semantic_environment = _authoritative_environment_for_finalization(run, definition)
		semantic_environment["layout"] = _refresh_authoritative_baseline_layout(semantic_environment, library)
		var physical_errors := JsonCoerceScript._copy_array(EnvironmentInstance.object_manifest_errors(semantic_environment))
		for error_value in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(semantic_environment.get("layout", {})).get("placement_errors", [])):
			var message := str(error_value).strip_edges()
			if not message.is_empty() and not physical_errors.has(message):
				physical_errors.append(message)
		if not physical_errors.is_empty():
			return _semantic_finalization_failure(run, physical_errors, refresh_attempt)
	semantic_environment["scenario_base_producer_context"] = producer_context.duplicate(true)
	var stamping_environment := semantic_environment
	var stamped := EnvironmentBaseSemanticRecordsScript.stamp_interactable_records(trusted_records, stamping_environment, library, producer_context)
	if not bool(stamped.get("ok", false)): return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(stamped.get("errors", [])), refresh_attempt)
	var stamped_records := JsonCoerceScript._copy_array(stamped.get("records", []))
	var produced := EnvironmentBaseSemanticRecordsScript.from_interactable_records(stamped_records)
	if not bool(produced.get("ok", false)): return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(produced.get("errors", [])), refresh_attempt)
	var interactions := _declared_base_records(JsonCoerceScript._copy_array(produced.get("interactions", [])), definition, ["interactions", "scene_objects"])
	interactions = _canonical_base_interaction_geometry(interactions)
	interactions = _terminal_semantic_interactions(run, interactions, definition)
	stamped_records = _terminal_layout_base_records(run, stamped_records, interactions, definition)
	var dynamic_actors := EnvironmentBaseSemanticRecordsScript.authorized_dynamic_actor_records(run.current_environment, library)
	if not bool(dynamic_actors.get("ok", false)): return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(dynamic_actors.get("errors", [])), refresh_attempt)
	var actors := JsonCoerceScript._copy_array(produced.get("actors", []))
	actors.append_array(JsonCoerceScript._copy_array(dynamic_actors.get("records", [])))
	actors = _declared_base_records(actors, definition, ["actors"])
	if not frame_boundary.is_null():
		await frame_boundary
	var action_digest := ScenarioSequenceRuntimeScript.base_interaction_action_authority_digest(interactions)
	var sealed := EnvironmentSemanticInventoryScript.for_instance(semantic_environment, library, interactions, actors)
	var prior_sealed := _prior_sealed_inventory_for_current_layer(run, sealed, semantic_environment, library, interactions, actors)
	var valid_prior_identity := refresh_attempt and EnvironmentSemanticInventoryScript.validate(prior_sealed).is_empty() \
			and str(prior_sealed.get("environment_id", "")) == str(sealed.get("environment_id", "")) \
			and str(prior_sealed.get("layer_id", "")) == str(sealed.get("layer_id", ""))
	var terminal_refresh := refresh_attempt and _terminal_semantic_refresh(run, definition)
	var refresh_source_match := _refresh_source_matches_prior(JsonCoerceScript._copy_dict(prior_sealed.get("source_provenance", {})), JsonCoerceScript._copy_dict(sealed.get("source_provenance", {}))) if valid_prior_identity and EnvironmentSemanticInventoryScript.validate(sealed).is_empty() else false
	var legacy_scratch_source_match := valid_prior_identity and _scratch_scalper_prior_source_matches(run, prior_sealed, sealed)
	if valid_prior_identity and (terminal_refresh or refresh_source_match or legacy_scratch_source_match):
		sealed = prior_sealed
	var inventory_errors := EnvironmentSemanticInventoryScript.validate(sealed)
	if not inventory_errors.is_empty(): return _semantic_finalization_failure(run, inventory_errors, refresh_attempt)
	if not bool(definition.get(ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER, false)):
		var validation_inventory := EnvironmentSemanticInventoryScript.exact_collections(sealed)
		validation_inventory["event_choices"] = _event_choice_authority(run, definition, library)
		var definition_errors := ScenarioSequenceSchemaScript.validate_definition(definition, ScenarioOperationRegistryScript, validation_inventory)
		if not definition_errors.is_empty(): return _semantic_finalization_failure(run, definition_errors, refresh_attempt)
		definition = definition.duplicate(false)
		definition[ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER] = true
	if not frame_boundary.is_null():
		await frame_boundary
	var definition_id := str(definition.get("id", definition.get("scenario_id", ""))).strip_edges()
	var next_version := int(sealed.get("schema_version", 0))
	var next_digest := str(sealed.get("digest", ""))
	var has_expected_version := run.current_environment.has("scenario_semantic_inventory_version")
	var has_expected_digest := run.current_environment.has("scenario_semantic_digest")
	var proof_ready := bool(run.current_environment.get("scenario_semantic_ready", false))
	if has_expected_version != has_expected_digest or proof_ready and not has_expected_version:
		return _invalidate_scenario_semantic_proof(run, "scenario semantic inventory proof reference is incomplete; explicit migration is required")
	var expected_version_value: Variant = run.current_environment.get("scenario_semantic_inventory_version", 0)
	var expected_digest_value: Variant = run.current_environment.get("scenario_semantic_digest", "")
	var expected_version := int(expected_version_value) if typeof(expected_version_value) == TYPE_INT else 0
	var expected_digest := str(expected_digest_value) if typeof(expected_digest_value) == TYPE_STRING else ""
	if has_expected_version and (typeof(run.current_environment.get("scenario_semantic_inventory_version")) != TYPE_INT or typeof(run.current_environment.get("scenario_semantic_digest")) != TYPE_STRING or expected_version <= 0 or expected_digest != expected_digest.strip_edges() or expected_digest.is_empty()):
		return _invalidate_scenario_semantic_proof(run, "scenario semantic inventory proof reference is malformed; explicit migration is required")
	if has_expected_version and (expected_version != next_version or expected_digest != next_digest):
		return _invalidate_scenario_semantic_proof(run, "scenario semantic inventory version or digest changed; explicit migration is required")
	if proof_ready:
		if JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})).is_empty():
			return _invalidate_scenario_semantic_proof(run, "Scenario semantic refresh requires an initialized sequence state.")
		var refresh_candidate := run.current_environment.duplicate(false)
		if str(refresh_candidate.get("scenario_id", "")).strip_edges().is_empty(): refresh_candidate["scenario_id"] = definition_id
		refresh_candidate["scenario_base_interactions"] = interactions
		refresh_candidate["scenario_base_actors"] = actors
		refresh_candidate["scenario_base_producer_context"] = producer_context.duplicate(true)
		refresh_candidate["scenario_sealed_producer_context"] = JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sealed_producer_context", producer_context)).duplicate(true)
		refresh_candidate["scenario_live_producer_projection"] = _live_producer_projection(live_producer_context)
		refresh_candidate["scenario_semantic_action_digest"] = action_digest
		refresh_candidate["scenario_semantic_inventory"] = sealed
		refresh_candidate["scenario_semantic_inventory_version"] = next_version
		refresh_candidate["scenario_semantic_digest"] = next_digest
		refresh_candidate["scenario_semantic_ready"] = true
		refresh_candidate["scenario_restore_contract"] = RunState.ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1
		refresh_candidate["scenario_event_choices"] = _event_choice_authority(run, definition, library, refresh_candidate)
		refresh_candidate["scenario_layout_base_records"] = stamped_records.duplicate(true)
		refresh_candidate["scenario_layout_context"] = layout_context.duplicate(true)
		var refreshed_state := ScenarioEngineScript.ensure_sequence_state(refresh_candidate, definition)
		if refreshed_state.is_empty() or str(refreshed_state.get("status", "")) == ScenarioSequenceRuntimeScript.STATUS_CLEANED and str(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})).get("status", "")) != ScenarioSequenceRuntimeScript.STATUS_CLEANED:
			return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(refreshed_state.get("errors", ["Scenario semantic refresh failed closed."])), refresh_attempt)
		if not frame_boundary.is_null():
			await frame_boundary
		var refresh_layout := resolve_scenario_layout_candidate(run, refresh_candidate, stamped_records, definition, layout_context)
		if not bool(refresh_layout.get("ok", false)):
			return refresh_layout
		refresh_candidate["layout"] = EnvironmentInstance.ensure_generated_layout(refresh_candidate)
		var physical_inventory_errors := EnvironmentInstance.object_manifest_errors(refresh_candidate)
		physical_inventory_errors.append_array(JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(refresh_candidate.get("layout", {})).get("placement_errors", [])))
		if not physical_inventory_errors.is_empty():
			return {
				"ok": false,
				"errors": physical_inventory_errors,
				"layout_audit": JsonCoerceScript._copy_dict(refresh_layout.get("layout_audit", {})),
			}
		for key in ["scenario_id", "scenario_base_interactions", "scenario_base_actors", "scenario_base_producer_context", "scenario_sealed_producer_context", "scenario_live_producer_projection", "scenario_semantic_action_digest", "scenario_semantic_inventory", "scenario_semantic_inventory_version", "scenario_semantic_digest", "scenario_semantic_ready", "scenario_restore_contract", "scenario_event_choices", "scenario_sequence_state", ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY, ScenarioEngineScript.TRUSTED_LAYOUT_INPUT_DIGEST_KEY, "scenario_sequence_projection", "scenario_layout_base_records", "scenario_layout_context", "scenario_layout_authority", "scenario_layout_audit", "scenario_layout_authority_digest", "scenario_render_snapshot", "game_ids", "service_ids", "travel_hooks", "scenario_game_modifiers", "scenario_sequence_base_game_ids", "scenario_sequence_base_service_ids", "scenario_sequence_base_travel_hooks", "scenario_sequence_base_game_modifiers", "scenario_sequence_base_layout_object_rects"]:
			run.current_environment[key] = refresh_candidate.get(key).duplicate(true) if typeof(refresh_candidate.get(key)) in [TYPE_DICTIONARY, TYPE_ARRAY] else refresh_candidate.get(key)
		for key in ["layout", "object_manifest", "object_manifest_digest", "object_manifest_revision"]:
			run.current_environment[key] = refresh_candidate.get(key).duplicate(true) if typeof(refresh_candidate.get(key)) in [TYPE_DICTIONARY, TYPE_ARRAY] else refresh_candidate.get(key)
		run.current_environment.erase("scenario_sequence_lifecycle_errors")
		run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
		RoomMembership.release_completed_engine_trouble_travel_lock(run.current_environment, refreshed_state, definition)
		if not definition_id.is_empty(): run._scenario_sequence_definition_cache[definition_id] = definition.duplicate(true)
		return _finalized_scenario_layout_result(run, true, next_digest, refreshed_state, stamped_records, refresh_layout)
	var candidate := run.current_environment.duplicate(false)
	if str(candidate.get("scenario_id", "")).strip_edges().is_empty(): candidate["scenario_id"] = definition_id
	candidate["scenario_base_interactions"] = interactions
	candidate["scenario_base_actors"] = actors
	candidate["scenario_base_producer_context"] = producer_context.duplicate(true)
	candidate["scenario_sealed_producer_context"] = producer_context.duplicate(true)
	candidate["scenario_live_producer_projection"] = _live_producer_projection(live_producer_context)
	candidate["scenario_semantic_action_digest"] = action_digest
	candidate["scenario_semantic_inventory"] = sealed
	candidate["scenario_semantic_inventory_version"] = next_version
	candidate["scenario_semantic_digest"] = next_digest
	candidate["scenario_semantic_ready"] = true
	candidate["scenario_restore_contract"] = RunState.ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1
	candidate["scenario_event_choices"] = _event_choice_authority(run, definition, library, candidate)
	candidate["scenario_layout_base_records"] = stamped_records.duplicate(true)
	candidate["scenario_layout_context"] = layout_context.duplicate(true)
	if JsonCoerceScript._copy_dict(candidate.get("scenario_state", {})).is_empty():
		candidate["scenario_state"] = ScenarioEngineScript.initial_state(definition)
	var scenario_seed := str(candidate.get("id", candidate.get("environment_visit_id", "")))
	var venue_cycle := str(candidate.get("environment_situation_cycle_id", ""))
	if venue_cycle.begins_with("venue:v1:"): scenario_seed = "venue_cycle_v1:%s:%s" % [scenario_seed, venue_cycle]
	var migration := ScenarioEngineScript.migrate_environment_sequence(candidate, definition, scenario_seed, false, true)
	if not bool(migration.get("ok", false)) or not bool(migration.get("active", false)):
		return _semantic_finalization_failure(run, JsonCoerceScript._copy_array(migration.get("errors", ["Scenario sequence migration did not activate after semantic finalization."])), refresh_attempt)
	if not frame_boundary.is_null():
		await frame_boundary
	var initialized_state := JsonCoerceScript._copy_dict(candidate.get("scenario_sequence_state", {}))
	if str(initialized_state.get("status", "")) == ScenarioSequenceRuntimeScript.STATUS_CLEANED:
		var initialization_errors := JsonCoerceScript._copy_array(initialized_state.get("errors", []))
		if not initialization_errors.is_empty():
			return _semantic_finalization_failure(run, initialization_errors, refresh_attempt)
	var visit_id := str(candidate.get("scenario_sequence_pending_visit_id", candidate.get("environment_visit_id", "")))
	var reentry := ScenarioEngineScript.sequence_apply_reentry(candidate, definition, visit_id)
	if not bool(reentry.get("ok", false)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(reentry.get("errors", []))}
	if not frame_boundary.is_null():
		await frame_boundary
	var candidate_layout := {
		"ok": true,
		"projection": JsonCoerceScript._copy_dict(reentry.get("projection", candidate.get("scenario_sequence_projection", {}))),
		"layout_authority": JsonCoerceScript._copy_dict(reentry.get("layout_authority", candidate.get("scenario_layout_authority", {}))),
		"layout_authority_digest": str(reentry.get("layout_authority_digest", candidate.get("scenario_layout_authority_digest", ""))),
		"layout_audit": JsonCoerceScript._copy_dict(reentry.get("layout_audit", candidate.get("scenario_layout_audit", {}))),
		"warnings": JsonCoerceScript._copy_array(reentry.get("warnings", [])),
		"errors": [],
	}
	for key in ["scenario_id", "scenario_base_interactions", "scenario_base_actors", "scenario_base_producer_context", "scenario_sealed_producer_context", "scenario_live_producer_projection", "scenario_semantic_action_digest", "scenario_semantic_inventory", "scenario_semantic_inventory_version", "scenario_semantic_digest", "scenario_semantic_ready", "scenario_restore_contract", "scenario_event_choices", "scenario_sequence_migration", "scenario_sequence_state", ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY, ScenarioEngineScript.TRUSTED_LAYOUT_INPUT_DIGEST_KEY, "scenario_sequence_projection", "scenario_layout_base_records", "scenario_layout_context", "scenario_layout_authority", "scenario_layout_audit", "scenario_layout_authority_digest", "scenario_render_snapshot", "game_ids", "service_ids", "travel_hooks", "scenario_game_modifiers", "scenario_sequence_base_game_ids", "scenario_sequence_base_service_ids", "scenario_sequence_base_travel_hooks", "scenario_sequence_base_game_modifiers", "scenario_sequence_base_layout_object_rects"]:
		run.current_environment[key] = candidate.get(key).duplicate(true) if typeof(candidate.get(key)) in [TYPE_DICTIONARY, TYPE_ARRAY] else candidate.get(key)
	run.current_environment.erase("scenario_sequence_pending_visit_id")
	run.current_environment.erase("scenario_sequence_lifecycle_errors")
	run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
	RoomMembership.release_completed_engine_trouble_travel_lock(run.current_environment, JsonCoerceScript._copy_dict(reentry.get("state", {})), definition)
	if not definition_id.is_empty(): run._scenario_sequence_definition_cache[definition_id] = definition.duplicate(true)
	await RoomMembership.reconcile_manifest_in_steps(run, true, frame_boundary)
	return _finalized_scenario_layout_result(run, false, next_digest, JsonCoerceScript._copy_dict(reentry.get("state", {})), stamped_records, candidate_layout)


static func scratch_scalper_environment(environment: Dictionary) -> bool:
	return str(environment.get("archetype_id", "")) == "gas_station_casino" \
			and JsonCoerceScript._copy_array(environment.get("game_ids", [])).has("scratch_tickets")


static func _scratch_scalper_legacy_physical_entries(environment: Dictionary, surface_map: Dictionary) -> Array:
	var entries := EnvironmentInstance._physical_manifest_layout_entries(environment, surface_map)
	for entry_value in entries:
		var entry: Dictionary = entry_value
		if str(entry.get("object_id", "")) == "dialogue:scratch_ticket_scalper" \
				and str(entry.get("object_type", "")) == "game_hook":
			entry["spot_field"] = "game_hook_spots"
	return entries


static func _scratch_scalper_retagged_manifest(environment: Dictionary, entries: Array, surface_map: Dictionary, spot_field: String) -> Dictionary:
	var manifest := EnvironmentObjectManifestScript.normalize_persisted(environment.get("object_manifest", {}))
	var found := false
	var rows := JsonCoerceScript._copy_array(manifest.get("rows", []))
	for row_value in rows:
		var row: Dictionary = row_value
		if str(row.get("presentation_object_id", row.get("object_id", ""))) == "dialogue:scratch_ticket_scalper":
			if found or str(row.get("object_type", "")) != "game_hook":
				return {}
			row["spot_field"] = spot_field
			found = true
	if not found:
		return {}
	manifest["rows"] = rows
	manifest["source_digest"] = EnvironmentObjectManifestScript._source_digest(environment, entries, surface_map)
	manifest["revision"] = maxi(1, int(manifest.get("revision", 0)) + 1)
	manifest["digest"] = EnvironmentObjectManifestScript.digest(manifest)
	var canonical := EnvironmentObjectManifestScript.reconcile(environment, entries, surface_map, manifest)
	if JsonCoerceScript._copy_array(canonical.get("rows", [])) != JsonCoerceScript._copy_array(manifest.get("rows", [])):
		return {}
	return canonical


static func migrate_legacy_scratch_scalper_manifest(environment: Dictionary) -> Dictionary:
	if not scratch_scalper_environment(environment):
		return {"ok": true, "applied": false, "errors": []}
	var manifest := EnvironmentObjectManifestScript.normalize_persisted(environment.get("object_manifest", {}))
	var legacy_row_present := false
	for row_value in JsonCoerceScript._copy_array(manifest.get("rows", [])):
		var row := JsonCoerceScript._copy_dict(row_value)
		if str(row.get("presentation_object_id", row.get("object_id", ""))) == "dialogue:scratch_ticket_scalper" \
				and str(row.get("spot_field", "")) != "runtime_object_manifest_entries":
			legacy_row_present = true
	if not legacy_row_present:
		return {"ok": true, "applied": false, "errors": []}
	var surface_map := EnvironmentPlacementScript.surface_map(environment)
	var legacy_entries := _scratch_scalper_legacy_physical_entries(environment, surface_map)
	var errors := EnvironmentObjectManifestScript.validate_for_environment(manifest, environment, legacy_entries, surface_map)
	if str(environment.get("object_manifest_digest", "")) != str(manifest.get("digest", "")):
		errors.append("Legacy scratch scalper manifest digest mirror is stale.")
	if int(environment.get("object_manifest_revision", 0)) != int(manifest.get("revision", 0)):
		errors.append("Legacy scratch scalper manifest revision mirror is stale.")
	var legacy_slot_environment := environment.duplicate(false)
	legacy_slot_environment["object_manifest"] = manifest
	var slot_proof := EnvironmentSlotBinderScript.validate_base_layout_authority(legacy_slot_environment)
	if not bool(slot_proof.get("ok", false)):
		errors.append_array(JsonCoerceScript._copy_array(slot_proof.get("errors", [])))
	if not errors.is_empty():
		return {"ok": false, "applied": false, "errors": errors}
	var entries := EnvironmentInstance._physical_manifest_layout_entries(environment, surface_map)
	var migrated := _scratch_scalper_retagged_manifest(environment, entries, surface_map, "runtime_object_manifest_entries")
	if migrated.is_empty():
		return {"ok": false, "applied": false, "errors": ["Legacy scratch scalper classification is not an exact one-row migration."]}
	var migrated_environment := environment.duplicate(false)
	migrated_environment["object_manifest"] = migrated
	migrated_environment["object_manifest_digest"] = str(migrated.get("digest", ""))
	migrated_environment["object_manifest_revision"] = int(migrated.get("revision", 0))
	var migrated_errors := EnvironmentInstance.object_manifest_errors(migrated_environment)
	if not migrated_errors.is_empty():
		return {"ok": false, "applied": false, "errors": migrated_errors}
	for field in ["object_manifest", "object_manifest_digest", "object_manifest_revision"]:
		environment[field] = migrated_environment[field]
	return {"ok": true, "applied": true, "errors": []}


static func _reconstruct_legacy_scratch_scalper_inventory(semantic_environment: Dictionary, library: ContentLibrary, interactions: Array, actors: Array, expected_version: int, expected_digest: String) -> Dictionary:
	if not scratch_scalper_environment(semantic_environment) or expected_version <= 0 or not JsonCoerceScript._valid_sha256(expected_digest):
		return {}
	var legacy := semantic_environment.duplicate(true)
	var states := JsonCoerceScript._copy_dict(legacy.get("game_states", {}))
	var machine := JsonCoerceScript._copy_dict(states.get("scratch_tickets", {}))
	if machine.is_empty():
		return {}
	machine["scalper_present"] = true
	states["scratch_tickets"] = machine
	legacy["game_states"] = states
	legacy["layout"] = EnvironmentInstance.ensure_generated_layout(legacy, library)
	if not EnvironmentInstance.object_manifest_errors(legacy).is_empty():
		return {}
	var slot_proof := EnvironmentSlotBinderScript.validate_base_layout_authority(legacy)
	if not bool(slot_proof.get("ok", false)):
		return {}
	var layout := JsonCoerceScript._copy_dict(legacy.get("layout", {}))
	var canonical_rects: Variant = JSON.parse_string(JSON.stringify(JsonCoerceScript._copy_dict(layout.get("object_rects", {}))))
	if typeof(canonical_rects) == TYPE_DICTIONARY:
		layout["object_rects"] = canonical_rects
		legacy["layout"] = layout
	var rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
	var binding := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(layout.get("slot_bindings", {})).get("dialogue:scratch_ticket_scalper", {}))
	if str(binding.get("presentation_mode", "")) != "room" or not rects.has("dialogue:scratch_ticket_scalper"):
		return {}
	var baseline := JsonCoerceScript._copy_dict(legacy.get("scenario_sequence_base_layout_object_rects", rects))
	baseline["dialogue:scratch_ticket_scalper"] = JsonCoerceScript._copy_dict(rects.get("dialogue:scratch_ticket_scalper", {}))
	legacy["scenario_sequence_base_layout_object_rects"] = baseline
	var surface_map := EnvironmentPlacementScript.surface_map(legacy)
	var entries := _scratch_scalper_legacy_physical_entries(legacy, surface_map)
	var manifest := _scratch_scalper_retagged_manifest(legacy, entries, surface_map, "game_hook_spots")
	if manifest.is_empty():
		return {}
	legacy["object_manifest"] = manifest
	legacy["object_manifest_digest"] = str(manifest.get("digest", ""))
	legacy["object_manifest_revision"] = int(manifest.get("revision", 0))
	if not EnvironmentObjectManifestScript.validate_for_environment(manifest, legacy, entries, surface_map).is_empty():
		return {}
	var reconstructed := EnvironmentSemanticInventoryScript.for_instance(legacy, library, interactions, actors)
	if EnvironmentSemanticInventoryScript.validate(reconstructed).is_empty() \
			and int(reconstructed.get("schema_version", 0)) == expected_version \
			and str(reconstructed.get("digest", "")) == expected_digest:
		return reconstructed
	return {}


static func _scratch_scalper_prior_source_matches(run: RunState, prior_inventory: Dictionary, next_inventory: Dictionary) -> bool:
	if not scratch_scalper_environment(run.current_environment) \
			or not EnvironmentSemanticInventoryScript.validate(prior_inventory).is_empty() \
			or not EnvironmentSemanticInventoryScript.validate(next_inventory).is_empty() \
			or int(prior_inventory.get("schema_version", 0)) != int(run.current_environment.get("scenario_semantic_inventory_version", 0)) \
			or str(prior_inventory.get("digest", "")) != str(run.current_environment.get("scenario_semantic_digest", "")):
		return false
	var prior_source := JsonCoerceScript._copy_dict(prior_inventory.get("source_provenance", {})).duplicate(true)
	var next_source := JsonCoerceScript._copy_dict(next_inventory.get("source_provenance", {})).duplicate(true)
	var prior_authority := JsonCoerceScript._copy_dict(prior_source.get("object_manifest_authority", {}))
	var next_authority := JsonCoerceScript._copy_dict(next_source.get("object_manifest_authority", {}))
	var retained_rows: Array = []
	var removed := false
	for row_value in JsonCoerceScript._copy_array(prior_authority.get("rows", [])):
		var row := JsonCoerceScript._copy_dict(row_value)
		if str(row.get("presentation_object_id", "")) == "dialogue:scratch_ticket_scalper":
			if removed or str(row.get("source_field", "")) != "game_states.environment_hooks" \
					or str(row.get("source_id", "")) != "scratch_ticket_scalper" \
					or not bool(row.get("active", false)) or not bool(row.get("physical", false)):
				return false
			removed = true
		else:
			retained_rows.append(row)
	if not removed:
		return false
	for row_value in JsonCoerceScript._copy_array(next_authority.get("rows", [])):
		if str(JsonCoerceScript._copy_dict(row_value).get("presentation_object_id", "")) == "dialogue:scratch_ticket_scalper":
			return false
	prior_authority["rows"] = retained_rows
	prior_authority.erase("digest")
	next_authority.erase("digest")
	prior_source["object_manifest_authority"] = prior_authority
	next_source["object_manifest_authority"] = next_authority
	var prior_rects := JsonCoerceScript._copy_dict(prior_source.get("layout_object_rects", {}))
	prior_rects.erase("dialogue:scratch_ticket_scalper")
	prior_source["layout_object_rects"] = prior_rects
	return prior_source == next_source


static func _prior_sealed_inventory_for_current_layer(run: RunState, newly_sealed: Dictionary, semantic_environment: Dictionary, library: ContentLibrary, interactions: Array, actors: Array) -> Dictionary:
	var top_level := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_semantic_inventory", {}))
	if not top_level.is_empty():
		return top_level
	var expected_version_value: Variant = run.current_environment.get("scenario_semantic_inventory_version", 0)
	var expected_digest_value: Variant = run.current_environment.get("scenario_semantic_digest", "")
	if typeof(expected_version_value) != TYPE_INT or typeof(expected_digest_value) != TYPE_STRING:
		return {}
	var expected_version := int(expected_version_value)
	var expected_digest := str(expected_digest_value)
	if expected_version <= 0 or expected_digest.is_empty():
		return {}
	if int(newly_sealed.get("schema_version", 0)) == expected_version and str(newly_sealed.get("digest", "")) == expected_digest:
		return newly_sealed
	var legacy_scratch_inventory := _reconstruct_legacy_scratch_scalper_inventory(semantic_environment, library, interactions, actors, expected_version, expected_digest)
	if not legacy_scratch_inventory.is_empty():
		return legacy_scratch_inventory
	var prior_interactions: Array = []
	var excluded_presentation_ids: Array[String] = []
	var resolved_event_ids := JsonCoerceScript._copy_array(run.current_environment.get("resolved_event_ids", []))
	for record_value in interactions:
		var record := JsonCoerceScript._copy_dict(record_value)
		var source_field := str(record.get("source_field", ""))
		var exclude := RunState.SCENARIO_UNCONSUMED_DYNAMIC_INTERACTION_SOURCES.has(source_field)
		if source_field == "event_ids" and resolved_event_ids.has(str(record.get("source_record_id", ""))):
			exclude = false
		if exclude:
			excluded_presentation_ids.append(str(record.get("presentation_object_id", "")))
		else:
			prior_interactions.append(record)
	var prior_environment := semantic_environment.duplicate(false)
	var prior_semantic := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})).get("semantic_state", {}))
	var prior_target_inventory := JsonCoerceScript._copy_dict(prior_semantic.get("target_inventory", {}))
	var prior_world_routes: Array[String] = []
	for route_identity_value in JsonCoerceScript._copy_array(prior_target_inventory.get("routes", [])):
		var route_identity := str(route_identity_value).strip_edges()
		if not route_identity.begins_with("base::world:"):
			continue
		var route_id := route_identity.trim_prefix("base::world:")
		if not route_id.is_empty() and not prior_world_routes.has(route_id):
			prior_world_routes.append(route_id)
	if not prior_world_routes.is_empty():
		prior_world_routes.sort()
		prior_environment["travel_hooks"] = []
		prior_environment["next_archetypes"] = prior_world_routes
	var prior_layout := JsonCoerceScript._copy_dict(prior_environment.get("layout", {}))
	var prior_rects := JsonCoerceScript._copy_dict(prior_layout.get("object_rects", {}))
	for presentation_id in excluded_presentation_ids:
		if not presentation_id.is_empty():
			prior_rects.erase(presentation_id)
	prior_layout["object_rects"] = prior_rects
	prior_environment["layout"] = prior_layout
	var reconstructed := EnvironmentSemanticInventoryScript.for_instance(prior_environment, library, prior_interactions, actors)
	if EnvironmentSemanticInventoryScript.validate(reconstructed).is_empty() \
			and int(reconstructed.get("schema_version", 0)) == expected_version \
			and str(reconstructed.get("digest", "")) == expected_digest:
		return reconstructed
	return {}


static func _refresh_source_matches_prior(prior_source: Dictionary, next_source: Dictionary) -> bool:
	if JSON.stringify(prior_source) == JSON.stringify(next_source):
		return true
	var comparable_next := next_source.duplicate(true)
	var prior_authority := JsonCoerceScript._copy_array(prior_source.get("base_interaction_authority", []))
	var next_authority: Array = []
	var unconsumed_dynamic_presentation_ids: Array[String] = []
	for record_value in JsonCoerceScript._copy_array(next_source.get("base_interaction_authority", [])):
		var record := JsonCoerceScript._copy_dict(record_value)
		if RunState.SCENARIO_UNCONSUMED_DYNAMIC_INTERACTION_SOURCES.has(str(record.get("source_field", ""))) \
				and not prior_authority.has(record):
			unconsumed_dynamic_presentation_ids.append(str(record.get("presentation_object_id", "")))
			continue
		next_authority.append(record)
	comparable_next["base_interaction_authority"] = next_authority
	var comparable_rects := JsonCoerceScript._copy_dict(comparable_next.get("layout_object_rects", {}))
	for presentation_id in unconsumed_dynamic_presentation_ids:
		if not presentation_id.is_empty():
			comparable_rects.erase(presentation_id)
	comparable_next["layout_object_rects"] = comparable_rects
	if prior_source.has("route_ids") or comparable_next.has("route_ids"):
		var prior_route_ids := JsonCoerceScript._copy_array(prior_source.get("route_ids", []))
		var next_route_ids := JsonCoerceScript._copy_array(comparable_next.get("route_ids", []))
		var additive_routes_only := true
		for route_id_value in prior_route_ids:
			if not next_route_ids.has(route_id_value):
				additive_routes_only = false
				break
		if additive_routes_only:
			comparable_next["route_ids"] = prior_route_ids
	if _source_layout_geometry_matches(prior_source.get("layout_object_rects"), comparable_next.get("layout_object_rects")):
		comparable_next["layout_object_rects"] = JsonCoerceScript._copy_dict(prior_source.get("layout_object_rects", {}))
	return JSON.stringify(prior_source) == JSON.stringify(comparable_next)


static func _source_layout_geometry_matches(prior_value: Variant, next_value: Variant) -> bool:
	if typeof(prior_value) != TYPE_DICTIONARY or typeof(next_value) != TYPE_DICTIONARY:
		return false
	var prior := prior_value as Dictionary
	var next := next_value as Dictionary
	if prior.size() != next.size(): return false
	for identity in prior:
		if not next.has(identity) or typeof(prior.get(identity)) != TYPE_DICTIONARY or typeof(next.get(identity)) != TYPE_DICTIONARY:
			return false
		var prior_rect := prior.get(identity) as Dictionary
		var next_rect := next.get(identity) as Dictionary
		if prior_rect.size() != 4 or next_rect.size() != 4: return false
		for key in ["x", "y", "w", "h"]:
			if typeof(prior_rect.get(key)) not in [TYPE_INT, TYPE_FLOAT] or typeof(next_rect.get(key)) not in [TYPE_INT, TYPE_FLOAT]:
				return false
			var left := float(prior_rect.get(key))
			var right := float(next_rect.get(key))
			if not is_finite(left) or not is_finite(right) or left < 0.0 or right < 0.0 or left > 1.00001 or right > 1.00001:
				return false
			if roundi(left * 1000000000000.0) != roundi(right * 1000000000000.0):
				return false
		for rect in [prior_rect, next_rect]:
			if float(rect.w) <= 0.0 or float(rect.h) <= 0.0 or float(rect.x) + float(rect.w) > 1.00001 or float(rect.y) + float(rect.h) > 1.00001:
				return false
	return true


static func persisted_scenario_inventory_matches_environment(environment: Dictionary) -> bool:
	var inventory := JsonCoerceScript._copy_dict(environment.get("scenario_semantic_inventory", {}))
	if inventory.is_empty() or not EnvironmentSemanticInventoryScript.validate(inventory).is_empty():
		return false
	if typeof(environment.get("scenario_semantic_inventory_version")) != TYPE_INT \
			or typeof(environment.get("scenario_semantic_digest")) != TYPE_STRING:
		return false
	var environment_id := str(environment.get("id", environment.get("world_node_id", environment.get("archetype_id", "")))).strip_edges()
	return int(inventory.get("schema_version", 0)) == int(environment.get("scenario_semantic_inventory_version", 0)) \
			and str(inventory.get("digest", "")) == str(environment.get("scenario_semantic_digest", "")) \
			and str(inventory.get("environment_id", "")) == environment_id \
			and str(inventory.get("layer_id", "")) == str(environment.get("current_layer_id", "")).strip_edges()


static func _canonical_base_interaction_geometry(records: Array) -> Array:
	var result := records.duplicate(true)
	for record_value in result:
		if typeof(record_value) != TYPE_DICTIONARY: continue
		var record := record_value as Dictionary
		for field in ["normalized_hit_rect", "hit_bounds"]:
			var geometry := JsonCoerceScript._copy_dict(record.get(field, {}))
			for key_value in geometry.keys():
				var value: Variant = geometry.get(key_value)
				if typeof(value) in [TYPE_FLOAT, TYPE_INT]:
					geometry[key_value] = snappedf(float(value), 0.000000001)
			record[field] = geometry
	return result


static func resolve_scenario_layout_candidate(run: RunState, candidate: Dictionary, stamped_records: Array, definition: Dictionary, layout_context: Dictionary) -> Dictionary:
	var projection := ScenarioEngineScript.sequence_projection(candidate, definition)
	projection = CrewWorldSequenceAdapterScript.composed_projection(candidate, run._world_sequence_definition_cache, projection)
	if not bool(projection.get("ok", true)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(projection.get("errors", ["Room and Crew sequence projection composition failed closed."]))}
	var layout_environment := candidate.duplicate(false)
	if not layout_context.is_empty():
		layout_environment["_scenario_layout_context"] = layout_context.duplicate(true)
	var layout_result := ScenarioLayoutResolverScript.resolve(stamped_records, projection, layout_environment)
	if not bool(layout_result.get("ok", false)):
		return {
			"ok": false,
			"errors": JsonCoerceScript._copy_array(layout_result.get("errors", ["Scenario production layout resolution failed closed."])),
			"layout_audit": JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {})),
		}
	candidate["scenario_sequence_projection"] = JsonCoerceScript._copy_dict(layout_result.get("projection", projection))
	candidate["scenario_layout_authority"] = JsonCoerceScript._copy_dict(layout_result.get("layout_authority", {}))
	candidate["scenario_layout_audit"] = JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {}))
	candidate["scenario_layout_authority_digest"] = str(layout_result.get("layout_authority_digest", ""))
	var renderer_snapshot := ScenarioLayoutResolverScript.sealed_renderer_snapshot(layout_result)
	if not bool(renderer_snapshot.get("ok", false)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(renderer_snapshot.get("errors", ["Scenario sealed renderer snapshot failed closed."])), "layout_audit": JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {}))}
	candidate["scenario_render_snapshot"] = renderer_snapshot.duplicate(true)
	candidate[ScenarioEngineScript.TRUSTED_LAYOUT_INPUT_DIGEST_KEY] = ScenarioEngineScript._sequence_layout_input_digest(candidate, projection)
	return layout_result


static func resolve_world_sequence_composed_layout(run: RunState, stamped_records: Array, layout_context: Dictionary, finalized_primary_projection: Variant = null) -> Dictionary:
	var projection := run.world_sequence_composed_projection() if typeof(finalized_primary_projection) != TYPE_DICTIONARY else CrewWorldSequenceAdapterScript.composed_projection(run.current_environment, run._world_sequence_definition_cache, finalized_primary_projection)
	if not bool(projection.get("ok", true)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(projection.get("errors", ["World sequence projection composition failed closed."]))}
	var layout_environment := run.current_environment.duplicate(false)
	if not layout_context.is_empty(): layout_environment["_scenario_layout_context"] = layout_context.duplicate(true)
	var layout_result := ScenarioLayoutResolverScript.resolve(stamped_records, projection, layout_environment)
	if not bool(layout_result.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(layout_result.get("errors", ["World sequence layout resolution failed closed."])), "layout_audit": JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {}))}
	var renderer_snapshot := ScenarioLayoutResolverScript.sealed_renderer_snapshot(layout_result)
	if not bool(renderer_snapshot.get("ok", false)): return {"ok": false, "errors": JsonCoerceScript._copy_array(renderer_snapshot.get("errors", ["World sequence renderer resolution failed closed."]))}
	run.current_environment["scenario_sequence_projection"] = JsonCoerceScript._copy_dict(layout_result.get("projection", projection))
	run.current_environment["scenario_layout_authority"] = JsonCoerceScript._copy_dict(layout_result.get("layout_authority", {}))
	run.current_environment["scenario_layout_audit"] = JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {}))
	run.current_environment["scenario_layout_authority_digest"] = str(layout_result.get("layout_authority_digest", ""))
	run.current_environment["scenario_render_snapshot"] = renderer_snapshot.duplicate(true)
	run.reconcile_current_environment_object_manifest(true)
	var publication := run.publish_room_presentation()
	if not bool(publication.get("ok", false)):
		return publication
	return {
		"ok": true,
		"projection": JsonCoerceScript._copy_dict(layout_result.get("projection", projection)),
		"layout_authority": JsonCoerceScript._copy_dict(layout_result.get("layout_authority", {})),
		"layout_authority_digest": str(layout_result.get("layout_authority_digest", "")),
		"layout_audit": JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {})),
		"renderer_snapshot": renderer_snapshot,
		"warnings": JsonCoerceScript._copy_array(layout_result.get("warnings", [])),
		"errors": [],
	}


static func _finalized_scenario_layout_result(run: RunState, replayed: bool, digest: String, state: Dictionary, records: Array, layout_result: Dictionary) -> Dictionary:
	var result := {
		"ok": true,
		"replayed": replayed,
		"digest": digest,
		"state": state.duplicate(true),
		"records": records.duplicate(true),
		"projection": JsonCoerceScript._copy_dict(layout_result.get("projection", {})),
		"layout_authority": JsonCoerceScript._copy_dict(layout_result.get("layout_authority", {})),
		"layout_authority_digest": str(layout_result.get("layout_authority_digest", "")),
		"layout_audit": JsonCoerceScript._copy_dict(layout_result.get("layout_audit", {})),
		"warnings": JsonCoerceScript._copy_array(layout_result.get("warnings", [])),
		"errors": [],
	}
	var world_activation := run.world_sequence_activate_current_mounts()
	result["world_sequences"] = world_activation
	if not bool(world_activation.get("ok", false)):
		result["ok"] = false
		result["errors"] = JsonCoerceScript._copy_array(world_activation.get("errors", []))
	elif not JsonCoerceScript._copy_array(world_activation.get("mounted", [])).is_empty() or not JsonCoerceScript._copy_array(world_activation.get("cleaned", [])).is_empty():
		var primary_projection := ScenarioEngineScript.sequence_projection(run.current_environment, ScenarioSession.sequence_definition_readonly(run))
		var composed := resolve_world_sequence_composed_layout(run, records, JsonCoerceScript._copy_dict(run.current_environment.get("scenario_layout_context", {})), primary_projection)
		if not bool(composed.get("ok", false)):
			result["ok"] = false
			result["errors"] = JsonCoerceScript._copy_array(composed.get("errors", []))
		else:
			for key in ["projection", "layout_authority", "layout_authority_digest", "layout_audit", "renderer_snapshot", "warnings"]:
				result[key] = composed.get(key).duplicate(true) if typeof(composed.get(key)) in [TYPE_DICTIONARY, TYPE_ARRAY] else composed.get(key)
			run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
	if bool(result.get("ok", false)):
		run.publish_room_presentation()
	else:
		run._room_presentation_publication = null
	return result


static func _declared_base_records(records: Array, definition: Dictionary, collection_keys: Array) -> Array:
	var declared := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(ScenarioSequenceSchemaScript.sequence(definition)).get("declared_targets", {}))
	var allowed: Dictionary = {}
	for collection_value in collection_keys:
		for identity_value in JsonCoerceScript._copy_array(declared.get(str(collection_value), [])):
			allowed[str(identity_value)] = true
	var result: Array = []
	for record_value in records:
		if typeof(record_value) != TYPE_DICTIONARY: continue
		var record := record_value as Dictionary
		var owned_identity := ScenarioOperationRegistryScript.identity(str(record.get("owner_namespace", "")), str(record.get("stable_object_id", "")))
		if allowed.has(owned_identity): result.append(record.duplicate(true))
	return result


static func _terminal_semantic_interactions(run: RunState, live_records: Array, definition: Dictionary) -> Array:
	if not _terminal_semantic_refresh(run, definition):
		return live_records
	var declared := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(ScenarioSequenceSchemaScript.sequence(definition)).get("declared_targets", {}))
	var declared_interactions: Dictionary = {}
	for identity_value in JsonCoerceScript._copy_array(declared.get("interactions", [])):
		declared_interactions[str(identity_value)] = true
	var sealed_inventory := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_semantic_inventory", {}))
	var sealed_inventory_valid := EnvironmentSemanticInventoryScript.validate(sealed_inventory).is_empty() \
		and str(sealed_inventory.get("environment_id", "")) == str(run.current_environment.get("id", "")) \
		and str(sealed_inventory.get("layer_id", "")) == str(run.current_environment.get("current_layer_id", ""))
	var result := live_records.duplicate(true)
	for record_index in range(result.size()):
		var live_record := JsonCoerceScript._copy_dict(result[record_index])
		var live_identity := ScenarioOperationRegistryScript.identity(str(live_record.get("owner_namespace", "")), str(live_record.get("stable_object_id", "")))
		if not declared_interactions.has(live_identity) or not live_identity.begins_with("event::event:"):
			continue
		live_record["enabled"] = false
		live_record["interactive"] = false
		live_record["disabled_reason"] = "The scenario has already resolved this event."
		live_record["state_label"] = "Resolved"
		live_record["available_actions"] = []
		live_record["inline_actions"] = []
		live_record["scenario_sequence_actions"] = []
		result[record_index] = live_record
	var present: Dictionary = {}
	for record_value in result:
		var record := JsonCoerceScript._copy_dict(record_value)
		present[ScenarioOperationRegistryScript.identity(str(record.get("owner_namespace", "")), str(record.get("stable_object_id", "")))] = true
	for record_value in JsonCoerceScript._copy_array(run.current_environment.get("scenario_base_interactions", [])) if sealed_inventory_valid else []:
		var record := JsonCoerceScript._copy_dict(record_value)
		var identity := ScenarioOperationRegistryScript.identity(str(record.get("owner_namespace", "")), str(record.get("stable_object_id", "")))
		if identity.is_empty() or present.has(identity):
			continue
		record["enabled"] = false
		record["interactive"] = false
		record["available_actions"] = []
		record["inline_actions"] = []
		record["scenario_sequence_actions"] = []
		result.append(record)
		present[identity] = true
	var layout_rects := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_base_layout_object_rects", JsonCoerceScript._copy_dict(run.current_environment.get("layout", {})).get("object_rects", {})))
	var board := Vector2(ArtContractsScript.ENVIRONMENT_BOARD_SIZE)
	for identity_value in JsonCoerceScript._copy_array(declared.get("interactions", [])):
		var identity := str(identity_value)
		if present.has(identity) or not identity.begins_with("event::event:"):
			continue
		var event_id := identity.trim_prefix("event::event:")
		var presentation_id := "event:%s" % event_id
		var normalized_rect := JsonCoerceScript._copy_dict(layout_rects.get(presentation_id, {}))
		if not JsonCoerceScript._copy_array(run.current_environment.get("event_ids", [])).has(event_id) or normalized_rect.is_empty():
			continue
		result.append({
			"owner_namespace": "event",
			"stable_object_id": presentation_id,
			"presentation_object_id": presentation_id,
			"source_kind": "environment_instance_ui",
			"source_field": "event_ids",
			"source_record_id": event_id,
			"label": event_id,
			"state_label": "Resolved",
			"prompt": "No action is currently available.",
			"enabled": false,
			"disabled_reason": "No action is currently available.",
			"available_actions": [],
			"input_actions": [],
			"non_color_state": "closed",
			"focus_order": result.size(),
			"hit_bounds": {
				"w": float(normalized_rect.get("w", 0.0)) * board.x,
				"h": float(normalized_rect.get("h", 0.0)) * board.y,
			},
			"normalized_hit_rect": normalized_rect,
			"min_target_size": ScenarioOperationRegistryScript.MIN_TARGET_SIZE,
			"safe_exit": false,
			"alternate_exit": false,
			"source_id": event_id,
		})
		present[identity] = true
	return result


static func _terminal_layout_base_records(run: RunState, live_records: Array, interactions: Array, definition: Dictionary) -> Array:
	if not _terminal_semantic_refresh(run, definition):
		return live_records
	var result := live_records.duplicate(true)
	var interactions_by_presentation: Dictionary = {}
	for interaction_value in interactions:
		var terminal_interaction := JsonCoerceScript._copy_dict(interaction_value)
		var terminal_presentation_id := str(terminal_interaction.get("presentation_object_id", ""))
		if not terminal_presentation_id.is_empty():
			interactions_by_presentation[terminal_presentation_id] = terminal_interaction
	var presentation_ids: Dictionary = {}
	for record_index in range(result.size()):
		var record := JsonCoerceScript._copy_dict(result[record_index])
		var record_presentation_id := str(record.get("object_id", ""))
		presentation_ids[record_presentation_id] = true
		var terminal_interaction := JsonCoerceScript._copy_dict(interactions_by_presentation.get(record_presentation_id, {}))
		if terminal_interaction.is_empty() or bool(terminal_interaction.get("enabled", true)):
			continue
		record["enabled"] = false
		record["interactive"] = false
		record["visible"] = true
		record["disabled_reason"] = str(terminal_interaction.get("disabled_reason", "The scenario has already resolved this event."))
		record["state_label"] = "Resolved"
		record["action_summary"] = "No action is currently available."
		record["available_actions"] = []
		record["inline_actions"] = []
		result[record_index] = record
	for interaction_value in interactions:
		var interaction := JsonCoerceScript._copy_dict(interaction_value)
		var presentation_id := str(interaction.get("presentation_object_id", ""))
		if presentation_id.is_empty() or presentation_ids.has(presentation_id):
			continue
		result.append({
			"object_id": presentation_id,
			"object_type": "event",
			"visual_type": "event",
			"source_id": str(interaction.get("source_id", "")),
			"owner_namespace": str(interaction.get("owner_namespace", "")),
			"stable_object_id": str(interaction.get("stable_object_id", "")),
			"source_kind": str(interaction.get("source_kind", "")),
			"source_field": str(interaction.get("source_field", "")),
			"source_record_id": str(interaction.get("source_record_id", "")),
			"normalized_hit_rect": JsonCoerceScript._copy_dict(interaction.get("normalized_hit_rect", {})),
			"normalized_rect": JsonCoerceScript._copy_dict(interaction.get("normalized_hit_rect", {})),
			"pixel_hit_bounds": JsonCoerceScript._copy_dict(interaction.get("hit_bounds", {})),
			"label": str(interaction.get("label", presentation_id)),
			"state_label": "Resolved",
			"non_color_state": "closed",
			"action_summary": "No action is currently available.",
			"enabled": false,
			"interactive": false,
			"visible": true,
			"available_actions": [],
			"inline_actions": [],
		})
		presentation_ids[presentation_id] = true
	return result


static func _terminal_semantic_refresh(run: RunState, definition: Dictionary) -> bool:
	var state := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {}))
	if str(state.get("status", "")) in [ScenarioSequenceRuntimeScript.STATUS_AFTERMATH, ScenarioSequenceRuntimeScript.STATUS_CLEANED]:
		return true
	return bool(JsonCoerceScript._copy_dict(ScenarioSequenceSchemaScript.phase(definition, str(state.get("phase_id", "")))).get("terminal", false))


static func _base_producer_context(run: RunState) -> Dictionary:
	var venue_ids: Array = []
	for venue_value in JsonCoerceScript._copy_array(run.numbers_status().get("venue_status", [])):
		if typeof(venue_value) != TYPE_DICTIONARY: continue
		var venue_id := str((venue_value as Dictionary).get("id", ""))
		if venue_id == venue_id.strip_edges() and not venue_id.is_empty() and not venue_ids.has(venue_id): venue_ids.append(venue_id)
	venue_ids.sort()
	var handoff := run.delivery_arrival_interaction()
	var handoff_node_id := str(handoff.get("node_id", "")).strip_edges()
	if not handoff_node_id.is_empty() \
			and not run.delivery_world_sequence_owner_for_presentation(handoff_node_id).is_empty():
		handoff_node_id = ""
	return {
		"numbers_venue_ids": venue_ids,
		"numbers_silas_present": run.numbers_silas_is_here(),
		"delivery_handoff_node_id": handoff_node_id,
	}


static func _invalidate_scenario_semantic_proof(run: RunState, message: String) -> Dictionary:
	for key in ["scenario_semantic_ready", "scenario_semantic_inventory", "scenario_base_interactions", "scenario_base_actors", "scenario_base_producer_context", "scenario_semantic_action_digest", "scenario_layout_base_records", "scenario_layout_context", "scenario_layout_authority", "scenario_layout_audit", "scenario_layout_authority_digest", "scenario_render_snapshot"]:
		run.current_environment.erase(key)
	run.current_environment["scenario_sequence_lifecycle_errors"] = [message]
	run.current_environment["scenario_sequence_projection"] = {}
	run.reconcile_current_environment_object_manifest()
	return {"ok": false, "errors": [message]}


static func _semantic_finalization_failure(run: RunState, errors: Array, invalidate_if_ready: bool) -> Dictionary:
	var failure_errors := errors.duplicate(true)
	if failure_errors.is_empty(): failure_errors = ["Scenario semantic finalization failed closed."]
	if invalidate_if_ready:
		_invalidate_scenario_semantic_proof(run, str(failure_errors[0]))
	return {"ok": false, "errors": failure_errors}


static func _dict_view(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func semantic_ready(run: RunState) -> bool:
	if not RunState._scratch_scalper_legacy_rejection_errors(run.current_environment).is_empty():
		return false
	if bool(run.current_environment.get("scenario_restore_pending_trusted_rebuild", false)): return false
	if str(run.current_environment.get("scenario_restore_contract", "")) != RunState.ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1: return false
	if not bool(run.current_environment.get("scenario_semantic_ready", false)): return false
	var inventory := _dict_view(run.current_environment.get("scenario_semantic_inventory", {}))
	var layout_audit := _dict_view(run.current_environment.get("scenario_layout_audit", {}))
	var layout_digest := str(run.current_environment.get("scenario_layout_authority_digest", ""))
	var layout_authority := _dict_view(run.current_environment.get("scenario_layout_authority", {}))
	var renderer_snapshot := _dict_view(run.current_environment.get("scenario_render_snapshot", {}))
	var projection_semantic := _dict_view(_dict_view(run.current_environment.get("scenario_sequence_projection", {})).get("semantic_state", {}))
	var passive_layout := not bool(layout_audit.get("active", true))
	if typeof(run.current_environment.get("scenario_semantic_inventory_version")) != TYPE_INT \
		or typeof(run.current_environment.get("scenario_semantic_digest")) != TYPE_STRING \
		or typeof(run.current_environment.get("scenario_semantic_action_digest")) != TYPE_STRING \
		or not bool(layout_audit.get("valid", false)) \
		or not JsonCoerceScript._valid_sha256(layout_digest) \
		or (layout_authority.is_empty() and not passive_layout) \
		or (passive_layout and (not layout_authority.is_empty() or not bool(layout_audit.get("sealed_passive", false)) or not bool(renderer_snapshot.get("sealed_passive", false)) or str(renderer_snapshot.get("presentation_mode", "")) != "passive")) \
		or (not passive_layout and bool(renderer_snapshot.get("sealed_passive", false))) \
		or not bool(renderer_snapshot.get("ok", false)) \
		or str(layout_audit.get("authority_digest", "")) != layout_digest \
		or str(renderer_snapshot.get("layout_authority_digest", "")) != layout_digest \
		or str(projection_semantic.get("layout_authority_digest", "")) != layout_digest:
		return false
	var interactions: Variant = run.current_environment.get("scenario_base_interactions")
	var action_digest := str(run.current_environment.get("scenario_semantic_action_digest", ""))
	if not JsonCoerceScript._valid_sha256(action_digest) or action_digest != ScenarioSequenceRuntimeScript.base_interaction_action_authority_digest(interactions if interactions is Array else []): return false
	return not inventory.is_empty() \
		and int(inventory.get("schema_version", 0)) == int(run.current_environment.get("scenario_semantic_inventory_version", 0)) \
		and str(inventory.get("digest", "")) == str(run.current_environment.get("scenario_semantic_digest", ""))


static func base_producer_context_valid(context: Dictionary) -> bool:
	if context.keys().size() != 3:
		return false
	if typeof(context.get("numbers_venue_ids")) != TYPE_ARRAY \
			or typeof(context.get("numbers_silas_present")) != TYPE_BOOL \
			or typeof(context.get("delivery_handoff_node_id")) != TYPE_STRING:
		return false
	var venue_ids: Array = context.get("numbers_venue_ids", [])
	var prior_id := ""
	for venue_value in venue_ids:
		if typeof(venue_value) != TYPE_STRING:
			return false
		var venue_id := str(venue_value)
		if venue_id.is_empty() or venue_id != venue_id.strip_edges() or not prior_id.is_empty() and venue_id <= prior_id:
			return false
		prior_id = venue_id
	var handoff_id := str(context.get("delivery_handoff_node_id", ""))
	return handoff_id == handoff_id.strip_edges()


static func _live_producer_projection(context: Dictionary) -> Dictionary:
	return {
		"schema_version": 1,
		"context": context.duplicate(true),
		"digest": ScenarioSequenceRuntimeScript.content_fingerprint(context),
	}
