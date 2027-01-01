extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSequenceSchemaScript := preload("res://scripts/core/scenarios/scenario_sequence_schema.gd")


static func for_node(run: RunState, node_id: String) -> Dictionary:
	var wanted := node_id.strip_edges()
	if wanted.is_empty():
		return {}
	var cycle := run.environment_situation_cycle(wanted)
	if int(cycle.get("schedule_version", 0)) == 1 and run.game_clock_minutes >= int(cycle.get("closes_at", run.game_clock_minutes + 1)):
		return {}
	if int(cycle.get("schedule_version", 0)) == 1 and str(cycle.get("scenario_id", "")).is_empty():
		return {}
	var current_node := str(run.current_environment.get("world_node_id", "")).strip_edges()
	if current_node.is_empty():
		current_node = str(run.current_environment.get("archetype_id", "")).strip_edges()
	if wanted == current_node or wanted == str(run.current_environment.get("id", "")):
		var current_scenario := ScenarioEngineScript.public_snapshot(run.current_environment.get("scenario_state", {}))
		return current_scenario if not current_scenario.is_empty() else run.seeded_scenario_for_node(wanted)
	var nodes_value: Variant = run.world_map.get("nodes", [])
	if typeof(nodes_value) != TYPE_ARRAY:
		return {}
	for node_value in nodes_value as Array:
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		if str(node.get("id", "")) != wanted:
			continue
		var environment_value: Variant = node.get("environment", {})
		if typeof(environment_value) != TYPE_DICTIONARY:
			break
		var stored_scenario := ScenarioEngineScript.public_snapshot((environment_value as Dictionary).get("scenario_state", {}))
		if not stored_scenario.is_empty():
			return stored_scenario
		break
	return run.seeded_scenario_for_node(wanted)


static func sequence_definition_readonly(run: RunState) -> Dictionary:
	var node_id := str(run.current_environment.get("world_node_id", "")).strip_edges()
	if node_id.is_empty():
		node_id = run.current_world_node_id()
	var scenario_state_value: Variant = run.current_environment.get("scenario_state", {})
	var scenario_state: Dictionary = scenario_state_value as Dictionary if typeof(scenario_state_value) == TYPE_DICTIONARY else {}
	if not scenario_state.is_empty() and not ScenarioEngineScript.state_targets_environment(scenario_state, run.current_environment):
		return {}
	var scenario_id := str(scenario_state.get("id", run.current_environment.get("scenario_id", ""))).strip_edges()
	var embedded_value: Variant = run.current_environment.get("scenario_sequence_definition", {})
	var embedded_definition: Dictionary = embedded_value as Dictionary if typeof(embedded_value) == TYPE_DICTIONARY else {}
	if scenario_id.is_empty() and ScenarioSequenceSchemaScript.is_sequence(embedded_definition):
		scenario_id = str(embedded_definition.get("id", embedded_definition.get("scenario_id", ""))).strip_edges()
	if scenario_id.is_empty():
		return {}
	var definition := run._seeded_scenario_definition_for_node_readonly(node_id)
	if str(definition.get("id", "")).strip_edges() != scenario_id:
		definition = {}
	if definition.is_empty():
		definition = embedded_definition
	if run.scenario_sequence_is_suppressed(scenario_id, str(run.current_environment.get("archetype_id", node_id))):
		definition = ScenarioEngineScript.suppress_sequence_definition(definition if not definition.is_empty() else {"id": scenario_id, "archetype_id": str(run.current_environment.get("archetype_id", node_id))})
	else:
		var recorded_definition := ScenarioEngineScript.recorded_terminal_definition(run.current_environment, definition)
		if not recorded_definition.is_empty():
			return recorded_definition
	if not scenario_id.is_empty() and run._scenario_sequence_definition_cache.has(scenario_id):
		var cached_definition := run._scenario_sequence_definition_cache.get(scenario_id, {}) as Dictionary
		if definition.is_empty() or _cached_definition_matches_source(cached_definition, definition):
			return cached_definition
	var resolution_environment := run.current_environment
	if str(scenario_state.get("id", resolution_environment.get("scenario_id", ""))).strip_edges().is_empty() and not scenario_id.is_empty():
		resolution_environment = run.current_environment.duplicate(true)
		resolution_environment["scenario_id"] = scenario_id
	var resolved := ScenarioEngineScript.sequence_definition_for_environment(resolution_environment, definition)
	if not ScenarioSequenceSchemaScript.is_sequence(resolved) and ScenarioSequenceSchemaScript.is_sequence(embedded_definition) and not bool(run.current_environment.get("scenario_semantic_ready", false)):
		resolved = embedded_definition
	if not scenario_id.is_empty() and (bool(resolved.get(ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER, false)) \
			or (bool(resolved.get(ScenarioEngineScript.RESOLVED_SEQUENCE_CATALOG_MARKER, false)) and not ScenarioSequenceSchemaScript.is_sequence(resolved))):
		run._scenario_sequence_definition_cache[scenario_id] = resolved.duplicate(true)
	return resolved


static func _cached_definition_matches_source(cached: Dictionary, source: Dictionary) -> bool:
	if str(cached.get("id", cached.get("scenario_id", ""))).strip_edges() != str(source.get("id", source.get("scenario_id", ""))).strip_edges():
		return false
	if bool(cached.get(ScenarioEngineScript.SEQUENCE_SUPPRESSION_KEY, false)) != bool(source.get(ScenarioEngineScript.SEQUENCE_SUPPRESSION_KEY, false)):
		return false
	for key in ["sequence_package_id", "sequence_handler_pack", "sequence_renderer_id"]:
		if str(cached.get(key, "")) != str(source.get(key, "")):
			return false
	var cached_sequence_value: Variant = cached.get("sequence", {})
	var source_sequence_value: Variant = source.get("sequence", {})
	var cached_signature := str((cached_sequence_value as Dictionary).get("sequence_signature", "")) if typeof(cached_sequence_value) == TYPE_DICTIONARY else ""
	var source_signature := str((source_sequence_value as Dictionary).get("sequence_signature", "")) if typeof(source_sequence_value) == TYPE_DICTIONARY else ""
	if cached_signature.is_empty() and source_signature.is_empty():
		return bool(cached.get(ScenarioEngineScript.RESOLVED_SEQUENCE_CATALOG_MARKER, false)) \
			and not ScenarioSequenceSchemaScript.is_sequence(source)
	return not cached_signature.is_empty() and cached_signature == source_signature


static func sequence_uses_expiry_boundary(definition: Dictionary, boundary: String) -> bool:
	if boundary == "town_action" and ScenarioVenueCycle.window_minutes(definition) > 0:
		return false
	var sequence := ScenarioSequenceSchemaScript.sequence(definition)
	var expiry_value: Variant = sequence.get("expiry", {})
	return typeof(expiry_value) == TYPE_DICTIONARY and str((expiry_value as Dictionary).get("boundary", "none")) == boundary


static func ensure_scenario_host_public_context(run: RunState) -> void:
	if run.current_environment.is_empty():
		return
	var node_id := _host_safe_id(str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", "node"))))
	if node_id.is_empty(): node_id = "node"
	run.current_environment["world_node_id"] = node_id
	var environment_visit_id := _host_safe_id(str(run.current_environment.get("environment_visit_id", "")))
	if environment_visit_id.is_empty():
		environment_visit_id = "visit_%s_%d" % [_host_safe_id(str(run.current_environment.get("id", node_id))), maxi(1, run.environment_travel_count() + 1)]
	run.current_environment["environment_visit_id"] = environment_visit_id
	var night_instance_id := _host_safe_id(str(run.current_environment.get("night_instance_id", "")))
	if night_instance_id.is_empty(): night_instance_id = "night_%d" % run.act_marker()
	run.current_environment["night_instance_id"] = night_instance_id
	var context_instance_id := _host_safe_id(str(run.current_environment.get("context_instance_id", "")))
	if context_instance_id.is_empty(): context_instance_id = "context_%s" % environment_visit_id
	run.current_environment["context_instance_id"] = context_instance_id


static func host_public_context(run: RunState) -> Dictionary:
	return {
		"node_id": str(run.current_environment.get("world_node_id", "")).strip_edges(),
		"environment_visit_id": str(run.current_environment.get("environment_visit_id", "")).strip_edges(),
		"night_instance_id": str(run.current_environment.get("night_instance_id", "")).strip_edges(),
		"context_instance_id": str(run.current_environment.get("context_instance_id", "")).strip_edges(),
	}


static func _host_safe_id(value: String) -> String:
	var result := ""
	var normalized := value.strip_edges().to_lower()
	for index in range(normalized.length()):
		var code := normalized.unicode_at(index)
		result += normalized[index] if (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or code in [95, 45] else "_"
	return result


static func sequence_command(run: RunState, command_id: String, idempotency_key: String, payload: Dictionary = {}, owner_namespace: String = "scenario", stable_object_id: String = "sequence", host_interaction_availability: Dictionary = {}, action_origin_owner_namespace: String = "", action_origin_stable_object_id: String = "", action_origin_receipt_key: String = "", action_origin_boundary_id: String = "", action_origin_fingerprint: String = "") -> Dictionary:
	var room_authority := run.validate_room_action_authority()
	if not bool(room_authority.get("ok", false)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(room_authority.get("errors", []))}
	var definition := sequence_definition_readonly(run)
	if definition.is_empty():
		return {"ok": false, "errors": ["No dynamic room sequence is active."]}
	if not run._scenario_semantic_ready():
		return {"ok": false, "errors": ["Dynamic room sequence semantic records are not finalized."]}
	var sequence_state := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {}))
	var replay_record: Dictionary = {}
	if JsonCoerceScript._copy_array(sequence_state.get("command_receipts", [])).has(idempotency_key):
		for record_value in JsonCoerceScript._copy_array(sequence_state.get("command_receipt_records", [])):
			var record := JsonCoerceScript._copy_dict(record_value)
			if str(record.get("receipt_key", "")) != idempotency_key:
				continue
			if not replay_record.is_empty():
				return {"ok": false, "errors": ["scenario command replay receipt is duplicated or malformed"]}
			replay_record = record
		if replay_record.is_empty():
			return {"ok": false, "errors": ["scenario command replay receipt is missing or malformed"]}
	var expected_phase := str(JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_projection", {})).get("phase_id", ""))
	if not replay_record.is_empty():
		var stored_envelope := JsonCoerceScript._copy_dict(replay_record.get("envelope", {}))
		var stored_fingerprint := str(replay_record.get("fingerprint", ""))
		if stored_envelope.is_empty() or stored_fingerprint.is_empty() or stored_fingerprint != str(JsonCoerceScript._copy_dict(sequence_state.get("command_fingerprints", {})).get(idempotency_key, "")) or stored_fingerprint != ScenarioSequenceRuntimeScript.content_fingerprint(stored_envelope):
			return {"ok": false, "errors": ["scenario command replay receipt is missing, malformed, or conflicts with its exact command"]}
		expected_phase = str(stored_envelope.get("expected_phase", ""))
	var authored_command := ScenarioSequenceRuntimeScript.command(FunctionOptions.ScenarioSequenceCommandOptions.from({
		"command_id": command_id, "node_id": run.current_world_node_id(), "phase_id": expected_phase,
		"idempotency_key": idempotency_key, "payload": payload, "owner_namespace": owner_namespace,
		"stable_object_id": stable_object_id, "action_origin_owner_namespace": action_origin_owner_namespace,
		"action_origin_stable_object_id": action_origin_stable_object_id,
		"action_origin_receipt_key": action_origin_receipt_key,
		"action_origin_boundary_id": action_origin_boundary_id,
		"action_origin_fingerprint": action_origin_fingerprint,
	}))
	if not replay_record.is_empty():
		if ScenarioSequenceRuntimeScript.content_fingerprint(authored_command) != str(replay_record.get("fingerprint", "")):
			return {"ok": false, "errors": ["scenario command idempotency_key was reused for a different command"]}
		var stored_descriptor := JsonCoerceScript._copy_dict(replay_record.get("causal_action_descriptor", {}))
		var stored_descriptor_fingerprint := str(replay_record.get("causal_action_descriptor_fingerprint", ""))
		if stored_descriptor.is_empty() or stored_descriptor_fingerprint != ScenarioSequenceRuntimeScript.content_fingerprint(stored_descriptor):
			return {"ok": false, "errors": ["scenario command replay action origin, handler, inputs, or cost changed"]}
		var cached_result := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(sequence_state.get("command_results", {})).get(idempotency_key, {}))
		if not ScenarioSequenceRuntimeScript._valid_cached_command_result(cached_result, idempotency_key, authored_command):
			return {"ok": false, "errors": ["scenario command replay result is missing, malformed, or conflicts with its exact command"]}
		cached_result["replayed"] = true
		cached_result["state"] = sequence_state.duplicate(true)
		cached_result["cost"] = 0
		cached_result["bankroll_delta"] = 0
		cached_result["bankroll_after"] = run.bankroll
		cached_result["result_receipt"] = {
			"receipt_id": str(cached_result.get("receipt_id", "")),
			"command_id": command_id,
			"scenario_id": str(definition.get("id", "")),
			"node_id": run.current_world_node_id(),
			"cost": 0,
			"replayed": true,
		}
		return cached_result
	var candidate_environment := run.current_environment.duplicate(false)
	var result := ScenarioEngineScript.sequence_command(candidate_environment, definition, authored_command, {
		"available_funds": run.bankroll,
		"host_interaction_availability": host_interaction_availability.duplicate(true),
	})
	if not bool(result.get("ok", false)):
		var quarantine_state := _node_binding_quarantine_state(run, candidate_environment, definition)
		if not quarantine_state.is_empty():
			run.current_environment["scenario_sequence_state"] = quarantine_state
			result["state"] = quarantine_state.duplicate(true)
		return result
	var cost := 0 if bool(result.get("replayed", false)) else maxi(0, int(result.get("cost", 0)))
	if cost > run.bankroll:
		return {"ok": false, "errors": ["scenario command cost is not payable"], "state": JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {})), "cost": 0}
	result = run._publish_scenario_membership_candidate(candidate_environment, result, "command")
	if not bool(result.get("ok", false)):
		result["cost"] = 0
		result["bankroll_delta"] = 0
		result["bankroll_after"] = run.bankroll
		return result
	run.bankroll -= cost
	result["cost"] = cost
	result["bankroll_delta"] = -cost
	result["bankroll_after"] = run.bankroll
	result["result_receipt"] = {
		"receipt_id": str(result.get("receipt_id", "")),
		"command_id": command_id,
		"scenario_id": str(definition.get("id", "")),
		"node_id": run.current_world_node_id(),
		"cost": cost,
		"replayed": bool(result.get("replayed", false)),
	}
	return result


static func _node_binding_quarantine_state(run: RunState, candidate_environment: Dictionary, definition: Dictionary) -> Dictionary:
	var stored := JsonCoerceScript._copy_dict(run.current_environment.get("scenario_sequence_state", {}))
	var stored_node := str(stored.get("node_id", "")).strip_edges()
	var physical_node := run.current_world_node_id()
	if stored.is_empty() or str(stored.get("status", "")) == ScenarioSequenceRuntimeScript.STATUS_CLEANED or stored_node.is_empty() or physical_node.is_empty() or stored_node == physical_node:
		return {}
	var expected_environment := run.current_environment.duplicate(true)
	var expected := ScenarioEngineScript.ensure_sequence_state(expected_environment, definition)
	var candidate := JsonCoerceScript._copy_dict(candidate_environment.get("scenario_sequence_state", {}))
	var binding_error := "scenario progressed sequence state is bound to another world node; explicit migration is required"
	if str(expected.get("status", "")) != ScenarioSequenceRuntimeScript.STATUS_CLEANED \
		or not JsonCoerceScript._copy_array(expected.get("errors", [])).has(binding_error) \
		or ScenarioSequenceRuntimeScript.content_fingerprint(candidate) != ScenarioSequenceRuntimeScript.content_fingerprint(expected):
		return {}
	return expected.duplicate(true)


static func drain_transitions(run: RunState, reduced_motion: bool = false) -> Dictionary:
	var definition := sequence_definition_readonly(run)
	if definition.is_empty():
		return {"ok": false, "inactive": true, "transitions": [], "errors": []}
	var result := ScenarioEngineScript.drain_sequence_transitions(run.current_environment, definition, reduced_motion)
	if bool(result.get("ok", false)) and not JsonCoerceScript._copy_array(result.get("transitions", [])).is_empty():
		var updated: RefCounted
		if run._room_presentation_publication != null:
			updated = run._room_presentation_publication.with_drained_transitions(run.current_environment, ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY)
		if updated == null:
			run.publish_room_presentation()
		else:
			run._room_presentation_publication = updated
	return result


static func migrate_legacy_scenario_sequences_steps(run: RunState, frame_boundary: Signal = Signal()) -> Dictionary:
	var report := {
		"schema_version": ScenarioSequenceRuntimeScript.STATE_SCHEMA_VERSION,
		"snapshots_checked": 0,
		"legacy_scenarios_checked": 0,
		"active_sequences": 0,
		"changed_snapshots": 0,
		"no_sequence_unchanged": 0,
		"scenario_ids": [],
		"changed_paths": [],
	}
	var current_result := _migrate_scenario_environment_graph(run, run.current_environment, "current_environment", report, str(run.current_environment.get("archetype_id", "")))
	if bool(current_result.get("changed", false)):
		run.current_environment = JsonCoerceScript._copy_dict(current_result.get("environment", run.current_environment))
	if not frame_boundary.is_null() and not run.current_environment.is_empty():
		await frame_boundary
	var nodes_value: Variant = run.world_map.get("nodes", [])
	var nodes: Array = nodes_value.duplicate(false) if nodes_value is Array else []
	var map_changed := false
	for index in range(nodes.size()):
		if nodes[index] is not Dictionary:
			continue
		var node: Dictionary = nodes[index]
		var environment: Variant = node.get("environment", {})
		if environment is not Dictionary or environment.is_empty():
			continue
		var node_id := str(node.get("id", index)).strip_edges()
		var stored_result := _migrate_scenario_environment_graph(run, environment, "world_map.nodes.%s.environment" % node_id, report, str(node.get("archetype_id", "")))
		if bool(stored_result.get("changed", false)):
			var migrated_node := node.duplicate(false)
			migrated_node["environment"] = stored_result.get("environment", environment)
			nodes[index] = migrated_node
			map_changed = true
		if not frame_boundary.is_null():
			await frame_boundary
	if map_changed:
		var next_map := run.world_map.duplicate(false)
		next_map["nodes"] = nodes
		run.world_map = next_map.duplicate(true)
	var rooms := run.grand_casino_room_states.duplicate(false)
	var rooms_changed := false
	for room_id_value in rooms.keys():
		var room_id := str(room_id_value)
		var room: Variant = rooms[room_id_value]
		if room is not Dictionary:
			continue
		var room_result := _migrate_scenario_environment_graph(run, room, "grand_casino_room_states.%s" % room_id, report, room_id)
		if bool(room_result.get("changed", false)):
			rooms[room_id_value] = room_result.get("environment", room)
			rooms_changed = true
		if not frame_boundary.is_null() and not room.is_empty():
			await frame_boundary
	if rooms_changed:
		run.grand_casino_room_states = rooms.duplicate(true)
	(report["scenario_ids"] as Array).sort()
	(report["changed_paths"] as Array).sort()
	return report


static func _migrate_scenario_environment_graph(run: RunState, environment: Dictionary, path: String, report: Dictionary, fallback_archetype_id: String = "") -> Dictionary:
	if environment.is_empty():
		return {"changed": false, "environment": environment}
	var candidate := environment.duplicate(false)
	var graph_archetype_id := str(candidate.get("archetype_id", "")).strip_edges()
	if graph_archetype_id.is_empty():
		graph_archetype_id = str(JsonCoerceScript._copy_dict(candidate.get("scenario_state", {})).get("archetype_id", "")).strip_edges()
	if graph_archetype_id.is_empty():
		graph_archetype_id = fallback_archetype_id.strip_edges()
	var changed := _migrate_scenario_snapshot_in_place(run, candidate, path, report, graph_archetype_id)
	var saved_states: Variant = candidate.get("layer_states", {})
	var states: Dictionary = saved_states.duplicate(false) if saved_states is Dictionary else {}
	for layer_id_value in states:
		var layer_id := str(layer_id_value)
		var saved_layer: Variant = states[layer_id_value]
		if saved_layer is not Dictionary or saved_layer.is_empty():
			continue
		var layer: Dictionary = saved_layer.duplicate(false)
		if _migrate_scenario_snapshot_in_place(run, layer, "%s.layer_states.%s" % [path, layer_id], report, graph_archetype_id):
			states[layer_id_value] = layer
			changed = true
	if changed and not states.is_empty():
		candidate["layer_states"] = states
	if changed:
		report["changed_snapshots"] = int(report.get("changed_snapshots", 0)) + 1
		var changed_paths := JsonCoerceScript._copy_array(report.get("changed_paths", []))
		if not changed_paths.has(path):
			changed_paths.append(path)
		report["changed_paths"] = changed_paths
	return {"changed": changed, "environment": candidate if changed else environment}


static func _migrate_scenario_snapshot_in_place(run: RunState, environment: Dictionary, path: String, report: Dictionary, fallback_archetype_id: String = "") -> bool:
	report["snapshots_checked"] = int(report.get("snapshots_checked", 0)) + 1
	var had_original_state := environment.has("scenario_state")
	var original_state: Variant = environment.get("scenario_state", {})
	var scenario_state: Dictionary = original_state if original_state is Dictionary else {}
	var scenario_id := str(scenario_state.get("id", environment.get("scenario_id", ""))).strip_edges()
	if scenario_id.is_empty():
		report["no_sequence_unchanged"] = int(report.get("no_sequence_unchanged", 0)) + 1
		return false
	report["legacy_scenarios_checked"] = int(report.get("legacy_scenarios_checked", 0)) + 1
	var scenario_ids := JsonCoerceScript._copy_array(report.get("scenario_ids", []))
	if not scenario_ids.has(scenario_id):
		scenario_ids.append(scenario_id)
	report["scenario_ids"] = scenario_ids
	var preferred := _sequence_migration_definition(run, environment, fallback_archetype_id)
	var result := ScenarioEngineScript.migrate_environment_sequence(environment, preferred, "%d:%s" % [run.seed_value, path])
	if bool(result.get("active", false)):
		report["active_sequences"] = int(report.get("active_sequences", 0)) + 1
	return bool(result.get("changed", false)) or (not preferred.is_empty() and (not had_original_state \
		or JSON.stringify(original_state) != JSON.stringify(environment.get("scenario_state", {}))))


# Older saves lack the suppression marker.
static func _sequence_migration_definition(run: RunState, environment: Dictionary, fallback_archetype_id: String = "") -> Dictionary:
	var scenario_state := ScenarioEngineScript.normalize_state(environment.get("scenario_state", {}))
	var scenario_id := str(scenario_state.get("id", environment.get("scenario_id", ""))).strip_edges()
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	if archetype_id.is_empty():
		archetype_id = str(scenario_state.get("archetype_id", "")).strip_edges()
	if archetype_id.is_empty():
		archetype_id = fallback_archetype_id.strip_edges()
	if scenario_id.is_empty() or not run.scenario_sequence_is_suppressed(scenario_id, archetype_id):
		return {}
	scenario_state[ScenarioEngineScript.SEQUENCE_SUPPRESSION_KEY] = true
	environment["scenario_state"] = ScenarioEngineScript.normalize_state(scenario_state)
	var preferred := JsonCoerceScript._copy_dict(environment.get("scenario_sequence_definition", {}))
	if str(preferred.get("id", preferred.get("scenario_id", ""))).strip_edges() != scenario_id:
		preferred = {}
	if preferred.is_empty():
		preferred = {"id": scenario_id, "archetype_id": archetype_id}
	return ScenarioEngineScript.suppress_sequence_definition(preferred)


static func enqueue_fact(run: RunState, fact_type: String, producer: String, payload: Dictionary = {}, fact_id: String = "", node_id: String = "") -> Dictionary:
	if not run.current_environment.has("scenario_sequence_state") and not run.current_environment.has("scenario_sequence_pending_visit_id"):
		return {"ok": false, "inactive": true, "errors": []}
	var definition := sequence_definition_readonly(run)
	if not ScenarioSequenceSchemaScript.is_sequence(definition):
		return {"ok": false, "inactive": true, "errors": []}
	if not observes_fact_type(definition, fact_type):
		return {"ok": true, "inactive": false, "ignored": true, "errors": []}
	if not run._scenario_semantic_ready():
		return {"ok": false, "errors": ["Dynamic room sequence semantic records are not finalized."]}
	var state_value: Variant = run.current_environment.get("scenario_sequence_state", {})
	var state: Dictionary = state_value as Dictionary if typeof(state_value) == TYPE_DICTIONARY else {}
	if state.is_empty():
		return {"ok": false, "errors": ["Dynamic room sequence fact ingress requires initialized causal state."]}
	var target_node := run.current_world_node_id() if node_id.strip_edges().is_empty() else node_id.strip_edges()
	var serial := maxi(1, int(state.get("fact_serial_next", 1)))
	var stable_fact_id := fact_id.strip_edges()
	if stable_fact_id.is_empty():
		stable_fact_id = "%s:%s:%d" % [producer, fact_type, serial]
	var boundary_serial := maxi(int(state.get("boundary_serial", 0)), run._crew_action_index())
	if not fact_id.strip_edges().is_empty():
		var prior_envelope: Dictionary = {}
		for queued_value in JsonCoerceScript._copy_array(state.get("fact_queue", [])):
			var queued := JsonCoerceScript._copy_dict(queued_value)
			if str(queued.get("fact_id", "")) == stable_fact_id:
				prior_envelope = queued
				break
		if prior_envelope.is_empty():
			for record_value in JsonCoerceScript._copy_array(state.get("fact_receipt_records", [])):
				var record := JsonCoerceScript._copy_dict(record_value)
				if str(record.get("receipt_key", "")) == stable_fact_id:
					prior_envelope = JsonCoerceScript._copy_dict(record.get("envelope", {}))
					break
		if not prior_envelope.is_empty():
			serial = int(prior_envelope.get("producer_serial", serial))
			boundary_serial = int(prior_envelope.get("boundary_serial", boundary_serial))
	var typed_fact := ScenarioSequenceRuntimeScript.fact(
		fact_type,
		producer,
		target_node,
		stable_fact_id,
		serial,
		boundary_serial,
		payload
	)
	return ScenarioEngineScript.enqueue_sequence_fact(run.current_environment, definition, typed_fact)


static func observes_fact_type(definition: Dictionary, fact_type: String) -> bool:
	var clean_fact_type := fact_type.strip_edges()
	var subscriptions: Variant = ScenarioSequenceSchemaScript.sequence(definition).get("fact_subscriptions")
	if clean_fact_type.is_empty() or subscriptions is not Array:
		return false
	for subscription_value in subscriptions:
		var subscribed_type := str((subscription_value as Dictionary).get("fact_type", "")) if typeof(subscription_value) == TYPE_DICTIONARY else str(subscription_value)
		if subscribed_type.strip_edges() == clean_fact_type:
			return true
	return false


static func flush_facts(run: RunState, boundary_serial: int = -1) -> Dictionary:
	return flush_facts_in_steps.call(run, boundary_serial, Signal())


static func flush_facts_in_steps(run: RunState, boundary_serial: int, frame_boundary: Signal, return_snapshot := true) -> Dictionary:
	if not run.current_environment.has("scenario_sequence_state") and not run.current_environment.has("scenario_sequence_pending_visit_id"):
		return {"ok": false, "inactive": true, "processed": [], "errors": []}
	var definition := sequence_definition_readonly(run)
	if definition.is_empty():
		return {"ok": false, "inactive": true, "processed": [], "errors": []}
	if not run._scenario_semantic_ready():
		return {"ok": false, "processed": [], "errors": ["Dynamic room sequence semantic records are not finalized."]}
	var target := run._crew_action_index() if boundary_serial < 0 else boundary_serial
	if run._room_presentation_publication != null:
		var repeated: Dictionary = run._room_presentation_publication.repeat_verified_empty_flush(run.current_environment, definition, target)
		if not repeated.is_empty(): return repeated
	var candidate := run.current_environment.duplicate(false)
	var prepared := ScenarioEngineScript.prepare_sequence_fact_flush(candidate, definition, target)
	if run._room_presentation_publication != null \
			and bool(prepared.get("unchanged_state", false)) \
			and run._room_presentation_publication.matches_environment(run.current_environment):
		# Keep the repeat cache except on paid spins, which advance the boundary.
		var cache_unchanged: bool = return_snapshot or run.current_environment.get("active_game_id") != "slot"
		var unchanged := ScenarioEngineScript.unchanged_sequence_flush_result(candidate, prepared, cache_unchanged)
		if not unchanged.is_empty():
			if cache_unchanged:
				run._room_presentation_publication.retain_verified_empty_flush(definition, target, unchanged)
			return unchanged
	if not frame_boundary.is_null(): await frame_boundary
	# Owned turns defer publication and only check status. Direct callers,
	# immediate publication and the engine trouble lock need the full result.
	var include_snapshot := return_snapshot or run._owned_turn_publication_depth == 0 \
			or str(candidate.get("scenario_id", "")) == "delta_queen_engine_trouble"
	var result := await ScenarioEngineScript.commit_sequence_candidate_in_steps(candidate, prepared["candidate"], prepared["definition"], prepared["result"], frame_boundary, include_snapshot)
	if not frame_boundary.is_null(): await frame_boundary
	var published := await RunState.RoomMembership.publish_scenario_candidate_in_steps(run, candidate, result, "fact flush", frame_boundary)
	if bool(published.get("ok", false)) and run._room_presentation_publication != null:
		run._room_presentation_publication.retain_verified_empty_flush(definition, target, published)
	return published


static func publish_event_result(run: RunState, result: Dictionary) -> void:
	var event_id := str(result.get("event_id", result.get("source_id", "")))
	if not observes_event_result(run, event_id):
		return
	var resolved := bool(result.get("resolved", false))
	var deltas := JsonCoerceScript._copy_dict(result.get("deltas", {}))
	for hook_value in JsonCoerceScript._copy_array(deltas.get("event_hooks", [])):
		if typeof(hook_value) == TYPE_DICTIONARY and str((hook_value as Dictionary).get("type", "")) == "resolve_event":
			resolved = true
			break
	var resolution_id := str(result.get("resolution_id", "")).strip_edges()
	if resolution_id.is_empty():
		resolution_id = _pending_resolution_for_event(run, event_id)
	var choice_id := str(result.get("choice_id", result.get("action_id", ""))).strip_edges()
	if choice_id.is_empty() and not resolution_id.is_empty():
		choice_id = resolution_id
	var payload := {
		"event_id": event_id,
		"choice_id": choice_id,
		"resolution_id": resolution_id,
		"resolved": resolved,
		"ok": bool(result.get("ok", false)),
	}
	enqueue_fact(run, "event_result", "event", payload)


static func observes_event_result(run: RunState, event_id: String) -> bool:
	var definition := sequence_definition_readonly(run)
	var subscriptions: Variant = ScenarioSequenceSchemaScript.sequence(definition).get("fact_subscriptions")
	if subscriptions is not Array:
		return false
	for subscription in subscriptions:
		if subscription is not Dictionary or str(subscription.get("fact_type", "")) != "event_result":
			continue
		var predicate: Variant = subscription.get("payload_equals")
		if predicate is not Dictionary or not predicate.has("event_id") or str(predicate.get("event_id")) == event_id:
			return true
	return false


static func _pending_resolution_for_event(run: RunState, event_id: String) -> String:
	var state := ScenarioSequenceRuntimeScript.normalize_state(run.current_environment.get("scenario_sequence_state", {}))
	var history := JsonCoerceScript._copy_array(state.get("event_request_history", []))
	var receipts := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(state.get("event_choice_receipts", [])))
	for index in range(history.size() - 1, -1, -1):
		var request := JsonCoerceScript._copy_dict(history[index])
		if str(request.get("event_id", "")) != event_id:
			continue
		var resolution_id := str(request.get("resolution_id", "")).strip_edges()
		if resolution_id.is_empty():
			continue
		var already_resolved := false
		for receipt_value in receipts:
			if str(receipt_value).begins_with("%s:" % resolution_id):
				already_resolved = true
				break
		if not already_resolved:
			return resolution_id
	return ""


static func publish_heat_change(run: RunState, previous_level: int, applied_delta: int, source: String) -> Dictionary:
	if applied_delta == 0:
		return {"ok": true, "inactive": true, "errors": []}
	var next_level := run.suspicion_level()
	var changed := enqueue_fact(run, "heat_changed", "heat", {"previous": previous_level, "current": next_level, "applied_delta": applied_delta, "source": source})
	if not bool(changed.get("ok", false)) and not bool(changed.get("inactive", false)):
		return changed
	var previous_band := _heat_band(previous_level)
	var next_band := _heat_band(next_level)
	if previous_band != next_band:
		return enqueue_fact(run, "heat_band_changed", "heat", {"previous_band": previous_band, "current_band": next_band, "current": next_level, "source": source})
	return changed


static func _heat_band(value: int) -> String:
	if value >= 75: return "critical"
	if value >= 50: return "hot"
	if value >= 25: return "caution"
	return "quiet"
