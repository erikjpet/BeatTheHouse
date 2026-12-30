extends RefCounted

const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/rooms/environment_slot_binder.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const RoomPresentationPublicationScript := preload("res://scripts/core/rooms/room_presentation_publication.gd")
const RoomStorage := preload("res://scripts/core/run/persistence/room_storage.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")


static func publish_in_steps(run: RunState, frame_boundary: Signal = Signal()) -> Dictionary:
	var staged := not frame_boundary.is_null()
	if run._room_presentation_publication != null and run._room_presentation_publication.can_republish(run.current_environment):
		return {"ok": true, "errors": []}
	var proof := await RoomPresentationPublicationScript.validate_in_steps(run.current_environment, true, frame_boundary)
	if not bool(proof.get("ok", false)):
		run._room_presentation_publication = null
		return proof
	if staged:
		await frame_boundary
	var base_layout := _room_base_layout_without_projected_occupants(run)
	if not base_layout.is_empty():
		var candidate := run.current_environment.duplicate(false)
		candidate["layout"] = base_layout
		var candidate_proof := await RoomPresentationPublicationScript.validate_in_steps(candidate, true, frame_boundary)
		if not bool(candidate_proof.get("ok", false)):
			run._room_presentation_publication = null
			return candidate_proof
		run.current_environment["layout"] = base_layout
		proof = candidate_proof
	var publication := RoomPresentationPublicationScript.new(run.current_environment, proof, staged)
	if staged:
		await frame_boundary
		publication.capture_live_reuse_proof(run.current_environment)
	run._room_presentation_publication = publication
	return {"ok": true, "errors": []}


static func _room_base_layout_without_projected_occupants(run: RunState) -> Dictionary:
	var layout_value: Variant = run.current_environment.get("layout")
	var manifest_value: Variant = run.current_environment.get("object_manifest")
	if typeof(layout_value) != TYPE_DICTIONARY or typeof(manifest_value) != TYPE_DICTIONARY:
		return {}
	var binding_value: Variant = layout_value.get("slot_bindings")
	var row_values: Variant = manifest_value.get("rows")
	if typeof(binding_value) != TYPE_DICTIONARY or typeof(row_values) != TYPE_ARRAY:
		return {}
	var remove_ids: Array[String] = []
	for row_value in row_values:
		if typeof(row_value) != TYPE_DICTIONARY or str(row_value.get("source_kind", "")) != "scenario_projection":
			continue
		var id := str(row_value.get("presentation_object_id", row_value.get("object_id", row_value.get("instance_object_id", ""))))
		if binding_value.has(id):
			remove_ids.append(id)
	if remove_ids.is_empty():
		return {}
	var layout: Dictionary = layout_value.duplicate(true)
	var bindings: Dictionary = layout.get("slot_bindings", {})
	var rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
	var overflow := JsonCoerceScript._copy_array(layout.get("slot_overflow_ids", []))
	for id in remove_ids:
		bindings.erase(id)
		rects.erase(id)
		overflow.erase(id)
	layout["slot_bindings"] = bindings
	layout["object_rects"] = rects
	layout["slot_overflow_ids"] = overflow
	layout["slot_binding_digest"] = EnvironmentSlotBinderScript.binding_digest(bindings)
	return layout


static func reconcile_manifest_in_steps(run: RunState, refresh_layout: bool, frame_boundary: Signal = Signal(), finalizing := false) -> Dictionary:
	if not RunState._scratch_scalper_legacy_rejection_errors(run.current_environment).is_empty():
		return JsonCoerceScript._copy_dict(run.current_environment.get("object_manifest", {}))
	if run.current_environment.is_empty():
		return {}
	var showdown_changed := run._sync_grand_casino_showdown_event(run.current_environment)
	sync_all_manifest_entries(run, run.current_environment)
	if refresh_layout or showdown_changed:
		run.current_environment["layout"] = await EnvironmentInstance.ensure_generated_layout_in_steps(run.current_environment, null, {}, frame_boundary)
	else:
		EnvironmentInstance.reconcile_object_manifest(run.current_environment)
	if finalizing:
		# The scenario finalizer validates and publishes the completed layer.
		run._room_presentation_publication = null
		return {}
	if not frame_boundary.is_null():
		await frame_boundary
	if run._owned_turn_publication_depth > 0:
		run._room_presentation_publication = null
		run._owned_turn_publication_pending = true
	else:
		await publish_in_steps(run, frame_boundary)
	return JsonCoerceScript._copy_dict(run.current_environment.get("object_manifest", {}))


static func reconcile_in_steps(run: RunState, environment: Dictionary, publish_current: bool, frame_boundary: Signal = Signal()) -> Dictionary:
	var legacy_rejection := RunState._scratch_scalper_legacy_rejection_errors(environment)
	if not legacy_rejection.is_empty():
		return {"ok": false, "errors": legacy_rejection, "manifest": JsonCoerceScript._copy_dict(environment.get("object_manifest", {}))}
	if environment.is_empty():
		return {"ok": false, "errors": ["Environment membership reconciliation requires an environment."], "manifest": {}}
	if is_same(environment, run.current_environment):
		run._sync_grand_casino_showdown_event(environment)
	sync_all_manifest_entries(run, environment)
	environment["layout"] = await EnvironmentInstance.ensure_generated_layout_in_steps(environment, null, {}, frame_boundary)
	if not frame_boundary.is_null():
		await frame_boundary
	var errors := JsonCoerceScript._copy_array(EnvironmentInstance.object_manifest_errors(environment))
	var layout := JsonCoerceScript._copy_dict(environment.get("layout", {}))
	for error_value in JsonCoerceScript._copy_array(layout.get("placement_errors", [])):
		var message := str(error_value).strip_edges()
		if not message.is_empty() and not errors.has(message):
			errors.append(message)
	if is_same(environment, run.current_environment):
		if not errors.is_empty():
			run._room_presentation_publication = null
		elif publish_current:
			await publish_in_steps(run, frame_boundary)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"manifest": JsonCoerceScript._copy_dict(environment.get("object_manifest", {})),
	}


static func publish_scenario_candidate_in_steps(run: RunState, candidate: Dictionary, result_value: Dictionary, operation_label: String, frame_boundary: Signal) -> Dictionary:
	var result := result_value.duplicate(false)
	if not bool(result.get("ok", false)):
		return result
	var membership_errors: Array = []
	var world_instances: Variant = candidate.get("world_sequence_instances", {})
	if typeof(world_instances) == TYPE_DICTIONARY and not (world_instances as Dictionary).is_empty():
		var definition := ScenarioSession.sequence_definition_readonly(run)
		var primary_projection := ScenarioEngineScript.sequence_projection(candidate, definition)
		var combined := CrewWorldSequenceAdapterScript.composed_projection(candidate, run._world_sequence_definition_cache, primary_projection)
		if not bool(combined.get("ok", true)):
			membership_errors.append("Mounted world sequence composition failed closed.")
			membership_errors.append_array(JsonCoerceScript._copy_array(combined.get("errors", [])))
		elif not is_same(combined, primary_projection):
			var composed_layout := run._resolve_scenario_layout_candidate(candidate, JsonCoerceScript._copy_array(candidate.get("scenario_layout_base_records", [])), definition, JsonCoerceScript._copy_dict(candidate.get("scenario_layout_context", {})))
			if not bool(composed_layout.get("ok", false)):
				membership_errors.append("Mounted world sequence layout reconciliation failed closed.")
				membership_errors.append_array(JsonCoerceScript._copy_array(composed_layout.get("errors", [])))
			else:
				for field in ["projection", "layout_authority", "layout_authority_digest", "layout_audit", "warnings"]:
					result[field] = composed_layout.get(field)
				result["renderer_snapshot"] = candidate.get("scenario_render_snapshot", {}).duplicate(true)
	if membership_errors.is_empty():
		_resolve_terminal_scenario_action_aliases(candidate)
		candidate["layout"] = await EnvironmentInstance.ensure_generated_layout_in_steps(candidate, null, {}, frame_boundary)
		if not frame_boundary.is_null(): await frame_boundary
		membership_errors = JsonCoerceScript._copy_array(EnvironmentInstance.object_manifest_errors(candidate))
		for error_value in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(candidate.get("layout", {})).get("placement_errors", [])):
			var placement_error := str(error_value).strip_edges()
			if not placement_error.is_empty() and not membership_errors.has(placement_error):
				membership_errors.append(placement_error)
	if not membership_errors.is_empty():
		var errors: Array = ["Scenario %s physical membership reconciliation failed closed." % operation_label]
		for error_value in membership_errors:
			var message := str(error_value).strip_edges()
			if not message.is_empty() and not errors.has(message):
				errors.append(message)
		var failure := {
			"ok": false,
			"errors": errors,
			"state": JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})),
			"physical_membership_rejected": true,
		}
		for collection_key in ["processed", "transitions", "requests"]:
			if result.has(collection_key):
				failure[collection_key] = []
		return failure
	if str(candidate.get("scenario_id", "")) == "delta_queen_engine_trouble":
		release_completed_engine_trouble_travel_lock(candidate, JsonCoerceScript._copy_dict(result.get("state", {})), ScenarioSession.sequence_definition_readonly(run))
	run.current_environment.clear()
	run.current_environment.merge(candidate, true)
	if run._owned_turn_publication_depth > 0:
		run._room_presentation_publication = null
		run._owned_turn_publication_pending = true
	else:
		if not frame_boundary.is_null(): await frame_boundary
		await publish_in_steps(run, frame_boundary)
	return result


static func release_completed_engine_trouble_travel_lock(environment: Dictionary, verified_state: Dictionary, definition: Dictionary) -> void:
	var authored_lock := int(JsonCoerceScript._copy_dict(definition.get("mutations", {})).get("travel_lock_actions", 0))
	if str(environment.get("archetype_id", "")) != "delta_queen" \
			or str(environment.get("scenario_id", "")) != "delta_queen_engine_trouble" \
			or str(definition.get("id", "")) != "delta_queen_engine_trouble" \
			or authored_lock <= 0 \
			or int(environment.get("travel_locked_actions", 0)) != authored_lock \
			or str(verified_state.get("scenario_id", "")) != "delta_queen_engine_trouble" \
			or str(verified_state.get("node_id", "")) != str(environment.get("world_node_id", "")) \
			or str(verified_state.get("status", "")) != ScenarioSequenceRuntimeScript.STATUS_AFTERMATH \
			or str(verified_state.get("phase_id", "")) != "terminal_success" \
			or not JsonCoerceScript._copy_array(verified_state.get("resolved_outcomes", [])).has("travel_resumed"):
		return
	if str(environment.get(ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY, "")) != ScenarioSequenceRuntimeScript.content_fingerprint(verified_state):
		return
	if not str(environment.get("travel_lock_source", "")).is_empty():
		return
	if int(environment.get("travel_lock_remaining", 0)) > 0:
		environment["travel_lock_remaining"] = 0


static func _resolve_terminal_scenario_action_aliases(candidate: Dictionary) -> void:
	var sequence_state := JsonCoerceScript._copy_dict(candidate.get("scenario_sequence_state", {}))
	if str(sequence_state.get("status", "")) not in ["aftermath", "cleaned"]:
		return
	var action_host_ids := JsonCoerceScript._copy_dict(
		JsonCoerceScript._copy_dict(candidate.get("layout", {})).get("scenario_instance_action_host_ids", {})
	)
	action_host_ids.merge(EnvironmentInstance.scenario_action_host_ids(candidate), true)
	if action_host_ids.is_empty():
		return
	var resolved := JsonCoerceScript._copy_array(candidate.get("resolved_event_ids", []))
	var newly_resolved: Array = []
	for source_id_value in action_host_ids.keys():
		var source_id := str(source_id_value).strip_edges()
		var host_id := str(action_host_ids.get(source_id_value, "")).strip_edges()
		if not source_id.begins_with("event:") or host_id.is_empty():
			continue
		var event_id := source_id.trim_prefix("event:")
		if event_id.is_empty() or resolved.has(event_id):
			continue
		resolved.append(event_id)
		newly_resolved.append(event_id)
	if newly_resolved.is_empty():
		return
	candidate["resolved_event_ids"] = resolved
	var layer_states := JsonCoerceScript._copy_dict(candidate.get("layer_states", {}))
	for layer_id_value in layer_states.keys():
		var layer_state := JsonCoerceScript._copy_dict(layer_states.get(layer_id_value, {}))
		var layer_resolved := JsonCoerceScript._copy_array(layer_state.get("resolved_event_ids", []))
		for event_id_value in newly_resolved:
			if not layer_resolved.has(event_id_value):
				layer_resolved.append(event_id_value)
		layer_state["resolved_event_ids"] = layer_resolved
		layer_states[layer_id_value] = layer_state
	if not layer_states.is_empty():
		candidate["layer_states"] = layer_states


static func prepare_in_steps(run: RunState, reuse_accepted_membership: bool, frame_boundary: Signal = Signal()) -> Dictionary:
	if reuse_accepted_membership and run._room_presentation_publication != null \
			and not run.is_layered_environment() and not run._is_grand_casino_environment(run.current_environment) \
			and not run._room_presentation_publication.proof_for_live_environment(run.current_environment).is_empty():
		return await _store_current_published_environment_membership(run, {
			"ok": true, "errors": [], "manifest": JsonCoerceScript._copy_dict(run.current_environment.get("object_manifest", {})),
		}, frame_boundary)
	var reconciled := await reconcile_in_steps(run, run.current_environment, false, frame_boundary)
	if not bool(reconciled.get("ok", false)):
		return reconciled
	if not frame_boundary.is_null():
		await frame_boundary
	var publication := await publish_in_steps(run, frame_boundary)
	if not bool(publication.get("ok", false)):
		return publication
	if not frame_boundary.is_null():
		await frame_boundary
	return await _store_current_published_environment_membership(run, reconciled, frame_boundary)


static func _store_current_published_environment_membership(run: RunState, reconciled: Dictionary, frame_boundary: Signal = Signal()) -> Dictionary:
	if run.is_layered_environment():
		run._store_current_environment_layer_state_reconciled()
	if run._is_grand_casino_environment(run.current_environment):
		run._store_grand_casino_room_environment_reconciled(run.current_environment)
	if run.world_map.is_empty():
		return reconciled
	var node_id := str(run.current_environment.get("world_node_id", run.current_world_node_id())).strip_edges()
	if node_id.is_empty():
		node_id = str(run.current_environment.get("archetype_id", "")).strip_edges()
	if node_id.is_empty():
		return reconciled
	var stored_environment := run.current_environment
	if run._is_grand_casino_environment(run.current_environment):
		var main_floor := run.grand_casino_room_environment(RunState.GRAND_CASINO_ARCHETYPE_ID)
		if not main_floor.is_empty():
			var main_reconciled := run.reconcile_environment_object_membership(main_floor)
			if not bool(main_reconciled.get("ok", false)):
				var main_errors := JsonCoerceScript._copy_array(main_reconciled.get("errors", []))
				return {"ok": false, "errors": main_errors, "manifest": reconciled.get("manifest", {})}
			stored_environment = main_floor
	var stored := await RoomStorage.project_in_steps(stored_environment, true, false, {}, frame_boundary)
	run.world_map = WorldMap.store_runtime_environment(run.world_map, node_id, stored)
	reconciled["stored_world_node_id"] = node_id
	return reconciled


static func prepare_new_event(run: RunState, library: ContentLibrary) -> Dictionary:
	if library == null or run.current_environment.is_empty():
		return {"ok": false, "changed": false, "errors": ["Room event publication requires loaded content and a current environment."]}
	var context := _room_event_membership_context(run.current_environment)
	if not run._room_event_membership_pending_context.is_empty() and run._room_event_membership_pending_context != context:
		run._room_event_membership_pending_context = {}
	var retry_pending := not run._room_event_membership_pending_context.is_empty()
	var hints := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get("layout", {})).get("object_placement_hints", {}))
	var resolved := JsonCoerceScript._copy_array(run.current_environment.get("resolved_event_ids", []))
	var missing := false
	for event_id in JsonCoerceScript._raw_string_array(run.current_environment.get("event_ids", [])):
		if not resolved.has(event_id) and not hints.has("event:%s" % event_id) and not library.event(str(event_id)).is_empty():
			missing = true
			break
	if not missing and not retry_pending:
		return {"ok": true, "changed": false, "errors": []}
	var incoming := run.validate_room_action_authority()
	if not bool(incoming.get("ok", false)):
		return incoming
	ScenarioSession.ensure_scenario_host_public_context(run)
	context = _room_event_membership_context(run.current_environment)
	if missing:
		var candidate := run.current_environment.duplicate(false)
		candidate["layout"] = EnvironmentInstance.ensure_generated_layout(candidate, library)
		var proof := RoomPresentationPublicationScript.validate(candidate)
		if not bool(proof.get("ok", false)):
			return proof
		for field in ["layout", "object_manifest", "object_manifest_digest", "object_manifest_revision"]:
			run.current_environment[field] = candidate[field]
		run._room_event_membership_pending_context = context
	var membership := run.prepare_current_environment_object_membership_for_publication()
	if not bool(membership.get("ok", false)):
		run._room_presentation_publication = null
		return membership
	var published := run.publish_room_presentation()
	if bool(published.get("ok", false)):
		run._room_event_membership_pending_context = {}
	published["changed"] = bool(published.get("ok", false))
	return published


static func _room_event_membership_context(environment: Dictionary) -> Dictionary:
	return {
		"id": str(environment.get("id", "")),
		"archetype_id": str(environment.get("archetype_id", "")),
		"world_node_id": str(environment.get("world_node_id", "")),
		"current_layer_id": str(environment.get("current_layer_id", "")),
		"environment_visit_id": str(environment.get("environment_visit_id", "")),
	}


static func prepare_resolved_event(run: RunState, event_id: String, profile_stages: bool = false, next_archetype_additions: Array = []) -> Dictionary:
	var profile_started_usec := Time.get_ticks_usec()
	var profile_stage_started_usec := profile_started_usec
	var profile_timing: Dictionary = {}
	var clean_event_id := event_id.strip_edges()
	if clean_event_id.is_empty() or run.current_environment.is_empty() \
			or run.is_layered_environment() or run._is_grand_casino_environment(run.current_environment):
		return run.prepare_current_environment_object_membership_for_publication()
	var prior_manifest := JsonCoerceScript._copy_dict(run.current_environment.get("object_manifest", {}))
	var prior_rows := JsonCoerceScript._copy_array(prior_manifest.get("rows", []))
	var prior_physical_ids: Dictionary = {}
	var resolved_binding_ids: Dictionary = {}
	for row_value in prior_rows:
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		if not bool(row.get("active", true)) or not bool(row.get("physical", true)):
			continue
		var instance_id := str(row.get("instance_object_id", "")).strip_edges()
		var presentation_id := str(row.get("presentation_object_id", row.get("object_id", instance_id))).strip_edges()
		if not instance_id.is_empty():
			prior_physical_ids[instance_id] = true
		if not presentation_id.is_empty():
			prior_physical_ids[presentation_id] = true
		if str(row.get("family", "")) == "event" and str(row.get("source_id", "")).strip_edges() == clean_event_id:
			if not instance_id.is_empty():
				resolved_binding_ids[instance_id] = true
			if not presentation_id.is_empty():
				resolved_binding_ids[presentation_id] = true
	if profile_stages:
		profile_timing["prior_manifest"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()

	sync_all_manifest_entries(run, run.current_environment)
	if run._room_presentation_publication != null:
		var compiled: RefCounted = run._room_presentation_publication.compile_resolved_event_membership(run.current_environment, clean_event_id, next_archetype_additions)
		if compiled != null and compiled.commit_compiled_event_membership(run.current_environment):
			run._room_presentation_publication = compiled
			var compiled_result := {"ok": true, "errors": [], "manifest": JsonCoerceScript._copy_dict(run.current_environment.get("object_manifest", {})), "storage_deferred_until_departure": true}
			if profile_stages:
				profile_timing["owned_compilation"] = Time.get_ticks_usec() - profile_stage_started_usec
				profile_timing["total"] = Time.get_ticks_usec() - profile_started_usec
				compiled_result["debug_membership_usec"] = profile_timing
			return compiled_result
	EnvironmentInstance.reconcile_object_manifest(run.current_environment)
	var manifest: Dictionary = run.current_environment.object_manifest
	if profile_stages:
		profile_timing["manifest_reconcile"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()
	var live_physical_ids: Dictionary = {}
	for row_value in JsonCoerceScript._copy_array(manifest.get("rows", [])):
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		if not bool(row.get("active", true)) or not bool(row.get("physical", true)):
			continue
		var instance_id := str(row.get("instance_object_id", "")).strip_edges()
		var presentation_id := str(row.get("presentation_object_id", row.get("object_id", instance_id))).strip_edges()
		if not instance_id.is_empty():
			live_physical_ids[instance_id] = true
		if not presentation_id.is_empty():
			live_physical_ids[presentation_id] = true
	for physical_id_value in live_physical_ids.keys():
		if not prior_physical_ids.has(physical_id_value):
			return run.prepare_current_environment_object_membership_for_publication()

	var layout := JsonCoerceScript._copy_dict(run.current_environment.get("layout", {}))
	var bindings := JsonCoerceScript._copy_dict(layout.get("slot_bindings", {}))
	var object_rects := JsonCoerceScript._copy_dict(layout.get("object_rects", {}))
	var overflow_ids := JsonCoerceScript._string_array(layout.get("slot_overflow_ids", []))
	var binding_changed := false
	for binding_id_value in resolved_binding_ids.keys():
		var binding_id := str(binding_id_value)
		if live_physical_ids.has(binding_id):
			continue
		binding_changed = bindings.has(binding_id) or object_rects.has(binding_id) or overflow_ids.has(binding_id) or binding_changed
		bindings.erase(binding_id)
		object_rects.erase(binding_id)
		overflow_ids.erase(binding_id)
	if binding_changed:
		overflow_ids.sort()
		layout["slot_bindings"] = bindings
		layout["object_rects"] = object_rects
		layout["slot_overflow_ids"] = overflow_ids
		layout["slot_binding_digest"] = EnvironmentSlotBinderScript.binding_digest(bindings)
		layout.erase("grounding_signature")
		run.current_environment["layout"] = layout
	if profile_stages:
		profile_timing["binding_release"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_stage_started_usec = Time.get_ticks_usec()

	var reconciled := {
		"ok": true,
		"errors": [],
		"manifest": JsonCoerceScript._copy_dict(manifest),
	}
	reconciled["storage_deferred_until_departure"] = true
	if profile_stages:
		profile_timing["defer_storage"] = Time.get_ticks_usec() - profile_stage_started_usec
		profile_timing["total"] = Time.get_ticks_usec() - profile_started_usec
		reconciled["debug_membership_usec"] = profile_timing
	run.publish_room_presentation()
	return reconciled


# Each publisher replaces the list and copies retained rows, leaving earlier lists intact.
static func runtime_entries_view(environment: Dictionary) -> Array:
	var entries: Variant = environment.get("runtime_object_manifest_entries")
	return entries if entries is Array else []


static func sync_all_manifest_entries(run: RunState, environment: Dictionary) -> bool:
	var prior_entries := runtime_entries_view(environment)
	var staged_change := _sync_contextual_manifest_entries(run, environment)
	staged_change = _sync_numbers_manifest_entries(run, environment) or staged_change
	staged_change = sync_crew_heist_manifest_entries(environment) or staged_change
	staged_change = run._sync_grand_casino_runtime_object_manifest_entries(environment) or staged_change
	var current_entries := runtime_entries_view(environment)
	var changed := var_to_bytes(prior_entries) != var_to_bytes(current_entries)
	if not changed and staged_change:
		changed = not is_same(environment, run.current_environment) or run._room_presentation_publication == null \
				or not run._room_presentation_publication.matches_environment(environment)
	if environment.has("scenario_sequence_base_layout_object_rects"):
		var baseline_rects := JsonCoerceScript._copy_dict(environment.get("scenario_sequence_base_layout_object_rects", {}))
		var repaired := false
		for entry_value in prior_entries + current_entries:
			if not entry_value is Dictionary:
				continue
			var entry: Dictionary = entry_value
			if str(entry.get("runtime_owner", "")).strip_edges().is_empty() \
					and str(entry.get("spot_field", "")) != "runtime_object_manifest_entries":
				continue
			var presentation_id := str(entry.get("presentation_object_id", entry.get("object_id", ""))).strip_edges()
			if not presentation_id.is_empty() and baseline_rects.erase(presentation_id):
				repaired = true
		if RunState._scratch_scalper_environment(environment) and baseline_rects.erase("dialogue:scratch_ticket_scalper"):
			repaired = true
		if repaired:
			environment["scenario_sequence_base_layout_object_rects"] = baseline_rects
			changed = true
	return changed


static func retain_other_manifest_entries(prior_entries: Array, owned_sources: Array) -> Array:
	var next_entries: Array = []
	for entry_value in prior_entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry := entry_value as Dictionary
		if not owned_sources.has(str(entry.get("runtime_owner", ""))):
			next_entries.append(entry.duplicate(true))
	return next_entries


static func publish_runtime_manifest_entries(environment: Dictionary, prior_entries: Array, next_entries: Array) -> bool:
	if prior_entries == next_entries:
		return false
	if next_entries.is_empty():
		environment.erase("runtime_object_manifest_entries")
	else:
		environment["runtime_object_manifest_entries"] = next_entries
	return true


static func _sync_contextual_manifest_entries(run: RunState, environment: Dictionary) -> bool:
	var owned_sources := ["crew_presence", "delivery_physical", "delivery_contact", "home_return_exit"]
	var prior_entries := runtime_entries_view(environment)
	var next_entries := retain_other_manifest_entries(prior_entries, owned_sources)

	var crew_index := 0
	for presence_value in JsonCoerceScript._copy_array(environment.get("crew_presence", [])):
		if typeof(presence_value) != TYPE_DICTIONARY:
			continue
		var presence := presence_value as Dictionary
		var member_id := str(presence.get("member_id", "")).strip_edges()
		var line := str(presence.get("line", "")).strip_edges()
		var contact_event_id := str(presence.get("contact_event_id", "")).strip_edges()
		var event_ids := JsonCoerceScript._copy_array(environment.get("event_ids", []))
		var resolved_event_ids := JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))
		var contact_event_active := not contact_event_id.is_empty() and event_ids.has(contact_event_id) and not resolved_event_ids.has(contact_event_id)
		if member_id.is_empty() or line.is_empty() or contact_event_active:
			continue
		next_entries.append({
			"object_id": "crew_presence:%s" % member_id,
			"runtime_owner": "crew_presence",
			"object_type": "dialogue",
			"visual_type": "character",
			"source_id": member_id,
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "crew_presence",
			"label": member_id.trim_prefix("crew_").capitalize(),
			"visual_prop": "patron",
			"spot_field": "runtime_object_manifest_entries",
			"index": crew_index,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
			"metadata": {"rank": str(presence.get("rank", "marker")), "line": line},
		})
		crew_index += 1

	if is_same(environment, run.current_environment):
		var delivery_index := 0
		for interaction_value in run.delivery_physical_interactions():
			if typeof(interaction_value) != TYPE_DICTIONARY:
				continue
			var interaction := interaction_value as Dictionary
			var object_id := str(interaction.get("object_id", "")).strip_edges()
			var host_kind := str(interaction.get("host_kind", "")).strip_edges()
			var verbs := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(interaction.get("verbs", [])))
			if object_id.is_empty() or host_kind.is_empty() or verbs.is_empty():
				continue
			var package_host := host_kind == "package"
			next_entries.append({
				"object_id": object_id,
				"runtime_owner": "delivery_physical",
				"object_type": "delivery",
				"source_id": host_kind,
				"slot_family": "scenario",
				"placement_class": "floor_fixture" if package_host else "wall_mounted",
				"render_key": "crate" if package_host else "street_sign",
				"label": str(interaction.get("label", host_kind.replace("_", " ").capitalize())),
				"visual_prop": "crate" if package_host else "street_sign",
				"spot_field": "runtime_object_manifest_entries",
				"index": delivery_index,
				"required": true,
				"active": true,
				"physical": true,
				"action_ids": ["delivery_physical_action"],
				"metadata": {"host_kind": host_kind, "verbs": verbs, "node_id": str(interaction.get("node_id", ""))},
			})
			delivery_index += 1

		var handoff := JsonCoerceScript._copy_dict(run.delivery_arrival_interaction())
		var handoff_node_id := str(handoff.get("node_id", "")).strip_edges()
		if not handoff.is_empty() and not handoff_node_id.is_empty() \
				and run.delivery_world_sequence_owner_for_presentation(handoff_node_id).is_empty():
			var handoff_target: Dictionary = {}
			for target_value in JsonCoerceScript._copy_array(run.delivery_snapshot().get("targets", [])):
				if typeof(target_value) != TYPE_DICTIONARY:
					continue
				var candidate_target := target_value as Dictionary
				if str(candidate_target.get("node_id", "")).strip_edges() == handoff_node_id \
						and str(candidate_target.get("status", "pending")) == "pending":
					handoff_target = candidate_target
					break
			var contact_id := str(handoff_target.get("contact_id", "delivery_contact_%s" % handoff_node_id)).strip_edges()
			var contact_label := str(handoff_target.get("contact_label", "the marked contact")).strip_edges()
			next_entries.append({
				"object_id": str(handoff.get("object_id", "delivery:handoff:%s" % handoff_node_id)),
				"runtime_owner": "delivery_contact",
				"object_type": "delivery",
				"visual_type": "character",
				"source_id": handoff_node_id,
				"slot_family": "scenario",
				"placement_class": "standing_person",
				"render_key": "delivery_contact",
				"label": contact_label.capitalize(),
				"visual_prop": "patron_talk",
				"icon_key": "dialogue",
				"spot_field": "runtime_object_manifest_entries",
				"index": 0,
				"required": true,
				"active": true,
				"physical": true,
				"action_ids": ["delivery_handoff_direct"],
				"metadata": {"contact_id": contact_id, "node_id": handoff_node_id},
			})

	var parent_archetype_id := str(run.home_state.get("parent_archetype_id", "")).strip_edges()
	var home_node_id := str(run.home_state.get("home_node_id", "")).strip_edges()
	if run.home_is_active() and not parent_archetype_id.is_empty() and not home_node_id.is_empty() \
			and str(environment.get("archetype_id", "")).strip_edges() == parent_archetype_id:
		next_entries.append({
			"object_id": "travel:%s" % home_node_id,
			"runtime_owner": "home_return_exit",
			"object_type": "travel",
			"source_id": home_node_id,
			"slot_family": "exit",
			"placement_class": "doorway",
			"render_key": "door",
			"label": "Room Door",
			"visual_prop": "door",
			"spot_field": "runtime_object_manifest_entries",
			"index": 0,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": ["enter_room"],
		})

	return publish_runtime_manifest_entries(environment, prior_entries, next_entries)


static func _sync_numbers_manifest_entries(run: RunState, environment: Dictionary) -> bool:
	var prior_entries := runtime_entries_view(environment)
	var next_entries := retain_other_manifest_entries(prior_entries, ["numbers_runtime"])

	var venue_id := str(environment.get("archetype_id", environment.get("world_node_id", ""))).strip_edges()
	var current_layer := str(environment.get("current_layer_id", environment.get("layer_id", ""))).strip_edges()
	var at_punchline_desk := venue_id == "small_underground_casino" and current_layer == "back_room"
	var venue_row: Dictionary = {}
	for venue_value in JsonCoerceScript._copy_array(run.numbers_status().get("venue_status", [])):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var candidate := venue_value as Dictionary
		if str(candidate.get("id", "")).strip_edges() == venue_id:
			venue_row = candidate
			break
	if not venue_row.is_empty() and not at_punchline_desk:
		next_entries.append({
			"object_id": "numbers:book",
			"runtime_owner": "numbers_runtime",
			"object_type": "numbers",
			"visual_type": "fixture",
			"source_id": "book",
			"slot_family": "fixed",
			"placement_class": "surface_item",
			"render_key": "paper_note",
			"label": "%s Numbers Book" % str(venue_row.get("label", "Local")),
			"visual_prop": "paper_note",
			"spot_field": "runtime_object_manifest_entries",
			"index": 0,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
		})
	if run._numbers_silas_is_here_in_environment(environment):
		next_entries.append({
			"object_id": "numbers:silas",
			"runtime_owner": "numbers_runtime",
			"object_type": "dialogue",
			"visual_type": "character",
			"source_id": "silas_crow_numbers",
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "numbers_silas",
			"label": "Silas Crow",
			"visual_prop": "patron_talk",
			"spot_field": "runtime_object_manifest_entries",
			"index": 0,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
		})

	return publish_runtime_manifest_entries(environment, prior_entries, next_entries)


static func sync_crew_heist_manifest_entries(environment: Dictionary) -> bool:
	const RUNTIME_OWNER := "crew_heist_live_table"
	const EVENT_ID := "heist_live_table"
	const OBJECT_ID := "event:heist_live_table"
	var prior_entries := runtime_entries_view(environment)
	var next_entries := retain_other_manifest_entries(prior_entries, [RUNTIME_OWNER])

	var archetype_id := str(environment.get("archetype_id", environment.get("world_node_id", ""))).strip_edges()
	var event_ids := JsonCoerceScript._copy_array(environment.get("event_ids", []))
	var resolved_event_ids := JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))
	if archetype_id in RunState.GRAND_CASINO_ARCHETYPE_IDS and event_ids.has(EVENT_ID) and not resolved_event_ids.has(EVENT_ID):
		next_entries.append({
			"object_id": OBJECT_ID,
			"runtime_owner": RUNTIME_OWNER,
			"object_type": "event",
			"visual_type": "event",
			"source_id": EVENT_ID,
			"slot_family": "scenario",
			"placement_class": "floor_fixture",
			"render_key": "card_table",
			"label": "The Live Table",
			"visual_prop": "card_table",
			"icon_key": "crew",
			"spot_field": "runtime_object_manifest_entries",
			"index": 0,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [OBJECT_ID],
			"metadata": {"role": "staff", "runtime_event_id": EVENT_ID},
		})

	return publish_runtime_manifest_entries(environment, prior_entries, next_entries)
