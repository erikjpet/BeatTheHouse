extends RefCounted

const CrewDeliveryScheduleScript := preload("res://scripts/core/crew/crew_delivery_schedule.gd")
const CrewHeistModelScript := preload("res://scripts/core/crew/crew_heist_model.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const DeliveryRunModelScript := preload("res://scripts/core/town/delivery_run_model.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const RoomPresentationPublicationScript := preload("res://scripts/core/rooms/room_presentation_publication.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioFinalizer := preload("res://scripts/core/run/rooms/scenario_finalizer.gd")
const ScenarioOperationRegistryScript := preload("res://scripts/core/scenarios/scenario_operation_registry.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSequenceSchemaScript := preload("res://scripts/core/scenarios/scenario_sequence_schema.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")
const WorldSequencePackageCatalogScript := preload("res://scripts/core/town/world_sequence_package_catalog.gd")


static func schedule_heist_mount(run: RunState, action: String, host_capability: Variant = null) -> Dictionary:
	if host_capability == null or host_capability != run._crew_heist_host_capability:
		return {"ok": false, "errors": ["heist sequence host capability rejected"]}
	var state := CrewHeistModelScript.normalize_state(run.crew_heist_state)
	var plan_id := str(state.get("plan_id", ""))
	var status := str(state.get("status", ""))
	var package_id := ""
	if action == "observe_table": package_id = "world06_6_quiet_read"
	elif action in ["confront", "hedge"]: package_id = "world06_6_closed_door"
	elif plan_id == CrewHeistModelScript.PLAN_COUNT:
		package_id = {CrewHeistModelScript.STATUS_SETUP: "world06_6_count_setup", CrewHeistModelScript.STATUS_PLAY: "world06_6_count_play", CrewHeistModelScript.STATUS_GETAWAY: "world06_6_count_getaway"}.get(status, "")
	elif plan_id == CrewHeistModelScript.PLAN_WHALE:
		package_id = {CrewHeistModelScript.STATUS_SETUP: "world06_6_whale_setup", CrewHeistModelScript.STATUS_PLAY: "world06_6_whale_play", CrewHeistModelScript.STATUS_INTERVIEW: "world06_6_whale_interview", CrewHeistModelScript.STATUS_GETAWAY: "world06_6_whale_getaway"}.get(status, "")
	var active_heist_tokens: Array = []
	var heist_registration_count := 0
	for token_value in run.world_sequence_registrations.keys():
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token_value, {}))
		if not str(JsonCoerceScript._copy_dict(registration.get("source", {})).get("definition_id", "")).begins_with("heist_"): continue
		heist_registration_count += 1
		if str(registration.get("lifecycle", "")) in ["eligible", "mounted"]: active_heist_tokens.append(str(token_value))
	for token in active_heist_tokens:
		var cleanup := run.world_sequence_unmount(token, "owner_phase_changed")
		if not bool(cleanup.get("ok", false)): return cleanup
	if package_id.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	var entry := WorldSequencePackageCatalogScript.entry(package_id)
	var node_id := run.current_world_node_id().strip_edges()
	if action == "begin_play":
		node_id = RunState.GRAND_CASINO_ARCHETYPE_ID if plan_id == CrewHeistModelScript.PLAN_COUNT else str(JsonCoerceScript._copy_dict(CrewHeistModelScript.plan(plan_id).get("play", {})).get("venue_archetype", RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID))
	var public_instance := "heist_scene:%d:%d:%s" % [int(state.get("locked_action", 0)), run._crew_action_index(), package_id]
	var token := CrewWorldSequenceAdapterScript.owner_token(JsonCoerceScript._copy_dict(entry.get("source", {})), public_instance)
	if entry.is_empty() or node_id.is_empty(): return {"ok": false, "errors": ["live heist sequence package or node is unavailable"]}
	if not run.world_sequence_registrations.has(token) and heist_registration_count >= CrewHeistModelScript.TOMBSTONE_LIMIT:
		return {"ok": false, "errors": ["heist sequence registration bound reached"]}
	return register_trusted_entry(run, entry, public_instance, node_id)


static func register_trusted_entry(run: RunState, entry: Dictionary, public_instance_token: String, node_id: String) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(entry.get("source", {}))
	var definition := JsonCoerceScript._copy_dict(entry.get("definition", {}))
	var outcome_channels := JsonCoerceScript._copy_dict(entry.get("outcome_channels", {}))
	var ownership_claims := JsonCoerceScript._copy_array(entry.get("ownership_claims", []))
	var authored_mount := JsonCoerceScript._copy_dict(entry.get("mount", {}))
	var mount_selector := {"node_id": node_id, "zone_id": str(authored_mount.get("zone_id", "")).strip_edges()}
	var seed_token := "world_sequence:%s" % public_instance_token
	var token := CrewWorldSequenceAdapterScript.owner_token(source, public_instance_token)
	var errors: Array = []
	if token.is_empty(): errors.append("world sequence registration source or public instance token is invalid")
	if node_id.is_empty() or node_id != node_id.strip_edges(): errors.append("world sequence registration requires an exact public target node")
	if not ScenarioSequenceSchemaScript.is_sequence(definition): errors.append("world sequence registration requires an env06_6 sequence definition")
	if str(source.get("definition_id", "")) != str(definition.get("id", "")): errors.append("world sequence registration source does not match definition id")
	if seed_token.length() > ScenarioOperationRegistryScript.MAX_VARIANT_TEXT: errors.append("world sequence registration seed token exceeds its bound")
	if not errors.is_empty(): return {"ok": false, "owner_token": token, "errors": errors}
	var fingerprint := ScenarioSequenceRuntimeScript.content_fingerprint(definition)
	if run.world_sequence_registrations.has(token):
		var existing := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
		if str(existing.get("definition_fingerprint", "")) != fingerprint or str(existing.get("node_id", "")) != node_id:
			return {"ok": false, "owner_token": token, "errors": ["world sequence registration token was reused for different content or node"]}
		run._world_sequence_definition_cache[token] = definition.duplicate(true)
		return {"ok": true, "replayed": true, "owner_token": token, "lifecycle": str(existing.get("lifecycle", "eligible")), "errors": []}
	run.world_sequence_registrations[token] = {
		"schema_version": CrewWorldSequenceAdapterScript.REGISTRATION_SCHEMA_VERSION,
		"owner_token": token,
		"source": source.duplicate(true),
		"public_instance_token": public_instance_token,
		"node_id": node_id,
		"mount_selector": mount_selector.duplicate(true),
		"definition": definition.duplicate(true),
		"definition_fingerprint": fingerprint,
		"outcome_channels": outcome_channels.duplicate(true),
		"ownership_claims": ownership_claims.duplicate(true),
		"seed_token": seed_token,
		"lifecycle": "eligible",
		"pending_outcomes": [],
		"owner_outcome_results": {},
		"outcome_acknowledgements": {},
	}
	run._world_sequence_definition_cache[token] = definition.duplicate(true)
	return {"ok": true, "replayed": false, "owner_token": token, "lifecycle": "eligible", "errors": []}


static func activate_current_mounts(run: RunState) -> Dictionary:
	if run.world_sequence_registrations.is_empty(): return {"ok": true, "inactive": true, "mounted": [], "errors": []}
	if not bool(run.current_environment.get("scenario_semantic_ready", false)):
		return {"ok": true, "pending": true, "mounted": [], "errors": []}
	var cleanup := _cleanup_resolved_delivery_presentations(run)
	if not bool(cleanup.get("ok", false)): return cleanup
	var node_id := str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", run.current_environment.get("id", "")))).strip_edges()
	var mounted: Array = []
	var errors: Array = []
	var tokens := run.world_sequence_registrations.keys()
	tokens.sort()
	for token_value in tokens:
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
		if str(registration.get("node_id", "")) != node_id or not ["eligible", "mounted"].has(str(registration.get("lifecycle", ""))): continue
		var definition := JsonCoerceScript._copy_dict(run._world_sequence_definition_cache.get(token, registration.get("definition", {})))
		var result := CrewWorldSequenceAdapterScript.mount(
			run.current_environment,
			JsonCoerceScript._copy_dict(registration.get("source", {})),
			str(registration.get("public_instance_token", "")),
			JsonCoerceScript._copy_dict(registration.get("mount_selector", {})),
			definition,
			JsonCoerceScript._copy_dict(registration.get("outcome_channels", {})),
			JsonCoerceScript._copy_array(registration.get("ownership_claims", [])),
			RunState.WORLD_SEQUENCE_OUTCOME_CHANNELS,
			str(registration.get("seed_token", ""))
		)
		if not bool(result.get("ok", false)):
			errors.append_array(JsonCoerceScript._copy_array(result.get("errors", [])))
			continue
		registration["lifecycle"] = "mounted"
		registration["registration_marker"] = str(result.get("registration_marker", ""))
		run.world_sequence_registrations[token] = registration
		refresh_registration(run, token)
		run._world_sequence_definition_cache[token] = definition.duplicate(true)
		mounted.append(token)
	return {"ok": errors.is_empty(), "mounted": mounted, "cleaned": JsonCoerceScript._copy_array(cleanup.get("cleaned", [])), "errors": errors}


static func _cleanup_resolved_delivery_presentations(run: RunState) -> Dictionary:
	var node_id := str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", "")))
	var retained_instance := str(run.active_delivery_run.get("job_id", ""))
	if retained_instance.is_empty(): retained_instance = str(run.active_delivery_run.get("run_id", ""))
	var cleaned: Array = []
	for token_value in run.world_sequence_registrations.keys():
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations[token])
		if str(registration.get("node_id", "")) != node_id or str(registration.get("lifecycle", "")) == "cleaned": continue
		if not JsonCoerceScript._copy_dict(registration.get("outcome_channels", {})).values().has("delivery_handoff"): continue
		var instance := str(registration.get("public_instance_token", ""))
		if instance == retained_instance:
			if str(run.active_delivery_run.get("status", "")) != "resolved" or not bool(run.active_delivery_run.get("world_applied", false)): continue
			if not DeliveryRunModelScript.closed_checkpoint(run.active_delivery_run).is_empty() or not JsonCoerceScript._copy_dict(run.active_delivery_run.get("world_sequence_lifecycle_retry", {})).is_empty(): continue
		var job := run._crew_job(instance)
		if str(job.get("status", "")) != "resolved": continue
		if not run.world_sequence_pending_outcomes(token).is_empty(): continue
		registration = JsonCoerceScript._copy_dict(run.world_sequence_registrations[token])
		if not JsonCoerceScript._copy_dict(registration.get("owner_outcome_results", {})).is_empty(): continue
		var result := sync_owner(run, token, false, "owner_ended")
		if not bool(result.get("ok", false)): return result
		if bool(result.get("inactive", false)):
			registration["lifecycle"] = "cleaned"
			run.world_sequence_registrations[token] = registration
		cleaned.append(token)
	return {"ok": true, "cleaned": cleaned, "errors": []}


static func mounted_owner_for_channel(run: RunState, channel_id: String, node_id: String = "") -> String:
	if run.world_sequence_registrations.is_empty(): return ""
	var exact_node := node_id.strip_edges()
	if exact_node.is_empty(): exact_node = run.current_world_node_id()
	var tokens := run.world_sequence_registrations.keys()
	tokens.sort()
	for token_value in tokens:
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
		if str(registration.get("node_id", "")) != exact_node or str(registration.get("lifecycle", "")) not in ["mounted", "cleanup_pending"]: continue
		if not JsonCoerceScript._copy_dict(registration.get("outcome_channels", {})).values().has(channel_id): continue
		if JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(token, {})).is_empty(): continue
		return token
	return ""


static func scheduled_owner_for_channel(run: RunState, channel_id: String, node_id: String, public_instance_token: String) -> String:
	if run.world_sequence_registrations.is_empty(): return ""
	var exact_channel := channel_id.strip_edges()
	var exact_node := node_id.strip_edges()
	var exact_instance := public_instance_token.strip_edges()
	if exact_channel.is_empty() or exact_node.is_empty() or exact_instance.is_empty(): return ""
	var matched_token := ""
	var tokens := run.world_sequence_registrations.keys()
	tokens.sort()
	for token_value in tokens:
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
		if str(registration.get("node_id", "")) != exact_node: continue
		if str(registration.get("public_instance_token", "")) != exact_instance: continue
		if str(registration.get("lifecycle", "")) not in ["eligible", "mounted", "cleanup_pending"]: continue
		if not JsonCoerceScript._copy_dict(registration.get("outcome_channels", {})).values().has(exact_channel): continue
		if not matched_token.is_empty() and matched_token != token: return ""
		matched_token = token
	return matched_token


static func owner_for_public_instance(run: RunState, channel_id: String, public_instance_token: String) -> String:
	if run.world_sequence_registrations.is_empty(): return ""
	var exact_instance := public_instance_token.strip_edges()
	if exact_instance.is_empty(): return ""
	var tokens := run.world_sequence_registrations.keys()
	tokens.sort()
	for token_value in tokens:
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
		if str(registration.get("public_instance_token", "")) != exact_instance: continue
		if str(registration.get("lifecycle", "")) not in ["eligible", "mounted", "cleanup_pending"]: continue
		if not JsonCoerceScript._copy_dict(registration.get("outcome_channels", {})).values().has(channel_id): continue
		return token
	return ""


static func apply_command(run: RunState, options: FunctionOptions.WorldSequenceCommandOptions) -> Dictionary:
	var token := str(options.values.get("token", ""))
	var command_id := str(options.values.get("command_id", ""))
	var idempotency_key := str(options.values.get("idempotency_key", ""))
	var payload: Dictionary = options.values.get("payload", {})
	var owner_namespace := str(options.values.get("owner_namespace", "crew"))
	var stable_object_id := str(options.values.get("stable_object_id", "sequence"))
	var host_interaction_availability: Dictionary = options.values.get("host_interaction_availability", {})
	var action_origin_owner_namespace := str(options.values.get("action_origin_owner_namespace", ""))
	var action_origin_stable_object_id := str(options.values.get("action_origin_stable_object_id", ""))
	var action_origin_receipt_key := str(options.values.get("action_origin_receipt_key", ""))
	var action_origin_boundary_id := str(options.values.get("action_origin_boundary_id", ""))
	var action_origin_fingerprint := str(options.values.get("action_origin_fingerprint", ""))
	var definition := registered_definition(run, token)
	var projection := run.world_sequence_projection(token)
	if definition.is_empty() or projection.is_empty(): return {"ok": false, "errors": ["World sequence is not mounted and finalized."]}
	var state := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(token, {})).get("state", {}))
	var expected_phase := str(projection.get("phase_id", ""))
	for record_value in JsonCoerceScript._copy_array(state.get("command_receipt_records", [])):
		var record := JsonCoerceScript._copy_dict(record_value)
		if str(record.get("receipt_key", "")) == idempotency_key:
			expected_phase = str(JsonCoerceScript._copy_dict(record.get("envelope", {})).get("expected_phase", expected_phase))
			break
	var command := ScenarioSequenceRuntimeScript.command(FunctionOptions.ScenarioSequenceCommandOptions.from({
		"command_id": command_id, "node_id": run.current_world_node_id(), "phase_id": expected_phase,
		"idempotency_key": idempotency_key, "payload": payload, "owner_namespace": owner_namespace,
		"stable_object_id": stable_object_id, "action_origin_owner_namespace": action_origin_owner_namespace,
		"action_origin_stable_object_id": action_origin_stable_object_id,
		"action_origin_receipt_key": action_origin_receipt_key,
		"action_origin_boundary_id": action_origin_boundary_id,
		"action_origin_fingerprint": action_origin_fingerprint,
	}))
	var candidate := run.current_environment.duplicate(true)
	var result := CrewWorldSequenceAdapterScript.execute(candidate, token, definition, command, {"available_funds": run.bankroll, "host_interaction_availability": host_interaction_availability})
	if not bool(result.get("ok", false)): return result
	var channels := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {})).get("outcome_channels", {}))
	if not bool(result.get("replayed", false)) and JsonCoerceScript._copy_array(result.get("outcomes", [])).has("delivered") and str(channels.get("delivered", "")) == "delivery_handoff":
		var handoff_errors := _delivery_handoff_errors(run, run.current_world_node_id())
		if not handoff_errors.is_empty(): return {"ok": false, "errors": handoff_errors, "cost": 0}
	var cost := 0 if bool(result.get("replayed", false)) else maxi(0, int(result.get("cost", 0)))
	if cost > run.bankroll: return {"ok": false, "errors": ["world sequence command cost is not payable"], "cost": 0}
	run.bankroll -= cost
	run.current_environment = candidate
	refresh_registration(run, token)
	result["cost"] = cost
	result["bankroll_delta"] = -cost
	result["bankroll_after"] = run.bankroll
	if bool(result.get("ok", false)) and not bool(result.get("inactive", false)):
		run._room_presentation_publication = null
	return result


static func sync_owner(run: RunState, token: String, owner_active: bool, reason: String = "owner_ended") -> Dictionary:
	var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
	if registration.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	if not owner_active and str(registration.get("lifecycle", "")) == "cleaned": return {"ok": true, "replayed": true, "errors": []}
	if not owner_active and str(registration.get("lifecycle", "")) == "eligible":
		registration["lifecycle"] = "cleaned"
		run.world_sequence_registrations[token] = registration
		return {"ok": true, "cancelled_pending": true, "errors": []}
	var room_node_id := str(run.current_environment.get("world_node_id", run.current_environment.get("archetype_id", "")))
	var cleanup_room_boundary := not owner_active and reason not in ["expired", "abandoned"] \
			and bool(run.current_environment.get("scenario_semantic_ready", false)) \
			and not room_node_id.is_empty() and str(registration.get("node_id", "")) == room_node_id
	var previous_environment: Dictionary = {}
	var previous_registration: Dictionary = {}
	var previous_publication: RefCounted = run._room_presentation_publication
	if cleanup_room_boundary:
		var incoming_proof := RoomPresentationPublicationScript.validate(run.current_environment)
		if not bool(incoming_proof.get("ok", false)):
			return {"ok": false, "errors": JsonCoerceScript._copy_array(incoming_proof.get("errors", []))}
		previous_environment = run.current_environment.duplicate(true)
		previous_registration = registration.duplicate(true)
	var result := CrewWorldSequenceAdapterScript.sync_owner(run.current_environment, token, registered_definition(run, token), owner_active, reason)
	if bool(result.get("ok", false)) and not owner_active:
		refresh_registration(run, token)
		registration = JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, registration))
		if str(registration.get("lifecycle", "")) == "cleaned":
			registration["pending_outcomes"] = []
			registration["owner_outcome_results"] = {}
			run.world_sequence_registrations[token] = registration
	if bool(result.get("ok", false)) and not bool(result.get("inactive", false)):
		run._room_presentation_publication = null
		if not owner_active:
			if cleanup_room_boundary and str(JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {})).get("lifecycle", "")) == "cleaned":
				run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
				var primary_projection := ScenarioEngineScript.sequence_projection(run.current_environment, ScenarioSession.sequence_definition_readonly(run))
				var composed := ScenarioFinalizer.resolve_world_sequence_composed_layout(run,
					JsonCoerceScript._copy_array(previous_environment.get("scenario_layout_base_records", [])),
					JsonCoerceScript._copy_dict(previous_environment.get("scenario_layout_context", {})),
					primary_projection
				)
				if not bool(composed.get("ok", false)):
					run.current_environment = previous_environment
					run.world_sequence_registrations[token] = previous_registration
					run._room_presentation_publication = previous_publication
					return {"ok": false, "errors": JsonCoerceScript._copy_array(composed.get("errors", ["World sequence cleanup publication failed."]))}
			else:
				run.current_environment["scenario_restore_pending_trusted_rebuild"] = true
	return result


static func consume_delivery_outcome(run: RunState, token: String, receipt_id: String, node_id: String = "") -> Dictionary:
	var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
	if registration.is_empty(): return {"ok": false, "errors": ["world sequence outcome registration is missing"]}
	var receipt: Dictionary = {}
	for receipt_value in JsonCoerceScript._copy_array(registration.get("pending_outcomes", [])):
		var candidate := JsonCoerceScript._copy_dict(receipt_value)
		if str(candidate.get("receipt_id", "")) == receipt_id:
			receipt = candidate
			break
	if receipt.is_empty(): return {"ok": false, "errors": ["world sequence pending outcome receipt is missing"]}
	if str(receipt.get("channel_id", "")) != "delivery_handoff":
		return {"ok": false, "errors": ["world sequence outcome is not routed to delivery_handoff"]}
	var checkpoint_errors := DeliveryRunModelScript.closed_checkpoint_errors(run.active_delivery_run, delivery_binding(receipt))
	if not checkpoint_errors.is_empty(): return {"ok": false, "errors": checkpoint_errors}
	var checkpoint := DeliveryRunModelScript.closed_checkpoint(run.active_delivery_run)
	var public_result := JsonCoerceScript._copy_dict(checkpoint.get("public_result", {}))
	var owner_results := JsonCoerceScript._copy_dict(registration.get("owner_outcome_results", {}))
	if owner_results.has(receipt_id) and JsonCoerceScript._copy_dict(owner_results.get(receipt_id, {})) != public_result:
		return {"ok": false, "errors": ["world sequence delivery result checkpoint conflicts with registration"]}
	owner_results[receipt_id] = public_result.duplicate(true)
	registration["owner_outcome_results"] = owner_results
	run.world_sequence_registrations[token] = registration
	var acknowledgement := run.world_sequence_ack_outcome(token, receipt_id, public_result)
	if not bool(acknowledgement.get("ok", false)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(acknowledgement.get("errors", ["World sequence outcome acknowledgement failed."]))}
	var cleanup := sync_owner(run, token, false, "owner_ended")
	if not bool(cleanup.get("ok", false)):
		return {"ok": false, "errors": JsonCoerceScript._copy_array(cleanup.get("errors", ["World sequence cleanup failed."]))}
	return {"ok": true, "message": str(public_result.get("message", "")), "public_result": public_result, "errors": []}


static func delivery_binding(receipt: Dictionary) -> Dictionary:
	return {
		"owner_token": str(receipt.get("owner_token", "")),
		"public_instance_token": str(receipt.get("public_instance_token", "")),
		"outcome_receipt_id": str(receipt.get("receipt_id", "")),
		"outcome_receipt_fingerprint": str(receipt.get("receipt_fingerprint", "")),
		"outcome_cause_fingerprint": str(receipt.get("cause_fingerprint", "")),
	}


static func delivery_owner_cause(run: RunState, token: String, outcome: String) -> Dictionary:
	if outcome not in ["expired", "abandoned"]: return {}
	return {
		"schema_version": 1,
		"owner_token": token,
		"public_instance_token": str(JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {})).get("public_instance_token", "")),
		"outcome": outcome,
		"delivery_resolution_fingerprint": ScenarioSequenceRuntimeScript.content_fingerprint(JsonCoerceScript._copy_dict(run.active_delivery_run.get("resolution", {}))),
	}


static func refresh_registration(run: RunState, token: String, preserve_pending: bool = true) -> void:
	if not run.world_sequence_registrations.has(token): return
	var snapshot := CrewWorldSequenceAdapterScript.snapshot(run.current_environment, token, registered_definition(run, token))
	if snapshot.is_empty(): return
	var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
	var adapter_lifecycle := str(snapshot.get("lifecycle", ""))
	registration["lifecycle"] = "mounted" if adapter_lifecycle == "active" else adapter_lifecycle if not adapter_lifecycle.is_empty() else str(registration.get("lifecycle", "mounted"))
	registration["outcome_acknowledgements"] = JsonCoerceScript._copy_dict(snapshot.get("outcome_acknowledgements", {}))
	var live_pending := CrewWorldSequenceAdapterScript.pending_outcomes(run.current_environment, token)
	if not live_pending.is_empty() or not preserve_pending:
		registration["pending_outcomes"] = live_pending.duplicate(true)
	run.world_sequence_registrations[token] = registration


static func registered_definition(run: RunState, token: String) -> Dictionary:
	if run._world_sequence_definition_cache.has(token): return JsonCoerceScript._copy_dict(run._world_sequence_definition_cache.get(token, {}))
	var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
	var definition := JsonCoerceScript._copy_dict(registration.get("definition", {}))
	if not definition.is_empty(): run._world_sequence_definition_cache[token] = definition.duplicate(true)
	return definition


static func normalize_registrations(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if typeof(value) != TYPE_DICTIONARY or not ScenarioOperationRegistryScript.validate_bounded_variant("persisted world sequence registrations", value).is_empty(): return result
	for token_value in (value as Dictionary).keys():
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict((value as Dictionary).get(token_value, {}))
		var source := JsonCoerceScript._copy_dict(registration.get("source", {}))
		var definition := JsonCoerceScript._copy_dict(registration.get("definition", {}))
		var public_instance_token := str(registration.get("public_instance_token", ""))
		if str(source.get("definition_id", "")) == "heist_quiet_clue": continue
		if CrewWorldSequenceAdapterScript.owner_token(source, public_instance_token) != token: continue
		if not ScenarioSequenceSchemaScript.is_sequence(definition): continue
		if str(registration.get("definition_fingerprint", "")) != ScenarioSequenceRuntimeScript.content_fingerprint(definition): continue
		if str(registration.get("lifecycle", "")) not in ["eligible", "mounted", "cleanup_pending", "cleaned"]: continue
		if str(registration.get("node_id", "")).strip_edges().is_empty(): continue
		registration["pending_outcomes"] = JsonCoerceScript._copy_array(registration.get("pending_outcomes", []))
		registration["owner_outcome_results"] = JsonCoerceScript._copy_dict(registration.get("owner_outcome_results", {}))
		registration["outcome_acknowledgements"] = JsonCoerceScript._copy_dict(registration.get("outcome_acknowledgements", {}))
		result[token] = registration
	return result


static func checkpoint_delivery_outcome(run: RunState, token: String, node_id: String = "") -> Dictionary:
	var preview := run.world_sequence_preview_delivery_outcome(token, "delivered")
	if not bool(preview.get("ok", false)): return preview
	var target_id := node_id.strip_edges()
	if target_id.is_empty(): target_id = run.current_world_node_id()
	var handoff_errors := _delivery_handoff_errors(run, target_id)
	if not handoff_errors.is_empty(): return {"ok": false, "errors": handoff_errors}
	var before := JSON.stringify(run.delivery_snapshot())
	run.active_delivery_run = DeliveryRunModelScript.complete_handoff(
		run.active_delivery_run,
		target_id,
		str(run.current_environment.get("archetype_id", "")).strip_edges()
	)
	if JSON.stringify(run.delivery_snapshot()) == before or str(run.active_delivery_run.get("status", "")) != "resolved":
		return {"ok": false, "errors": ["delivery owner rejected the terminal handoff"]}
	var applied := run._apply_delivery_resolution(JsonCoerceScript._copy_dict(preview.get("receipt", {})), false)
	if not bool(applied.get("ok", false)): return applied
	return {"ok": true, "resolved": true, "message": str(JsonCoerceScript._copy_dict(applied.get("public_result", {})).get("message", "")), "public_result": JsonCoerceScript._copy_dict(applied.get("public_result", {})), "errors": []}


static func _delivery_handoff_errors(run: RunState, target_id: String) -> Array:
	if not run.delivery_has_active_run(): return ["delivery owner is not active at the terminal handoff"]
	if not CrewDeliveryScheduleScript.handoff_open(run.active_delivery_run, target_id):
		return ["Recipient unavailable now. %s" % run.delivery_timing_text()]
	if target_id != run.current_world_node_id() or run.delivery_arrival_interaction().is_empty():
		return ["delivery owner is not present at the terminal handoff"]
	return []


static func materialize_delivery_checkpoint(run: RunState, token: String) -> Dictionary:
	var checkpoint := DeliveryRunModelScript.closed_checkpoint(run.active_delivery_run)
	if checkpoint.is_empty() or str(checkpoint.get("owner_token", "")) != token:
		return {"ok": true, "inactive": true, "errors": []}
	var expected_receipt := {
		"receipt_id": str(checkpoint.get("outcome_receipt_id", "")),
		"owner_token": str(checkpoint.get("owner_token", "")),
		"public_instance_token": str(checkpoint.get("public_instance_token", "")),
		"channel_id": "delivery_handoff",
		"outcome": run._delivery_checkpoint_outcome(),
		"cause_fingerprint": str(checkpoint.get("outcome_cause_fingerprint", "")),
		"receipt_fingerprint": str(checkpoint.get("outcome_receipt_fingerprint", "")),
	}
	var checkpoint_errors := DeliveryRunModelScript.closed_checkpoint_errors(run.active_delivery_run, delivery_binding(expected_receipt))
	if not checkpoint_errors.is_empty(): return {"ok": false, "errors": checkpoint_errors}
	var confirmed := CrewWorldSequenceAdapterScript.confirm_outcome(run.current_environment, token, registered_definition(run, token), expected_receipt, delivery_owner_cause(run, token, str(expected_receipt.get("outcome", ""))))
	if bool(confirmed.get("ok", false)): refresh_registration(run, token, false)
	return confirmed


static func resume_delivery_checkpoint(run: RunState) -> Dictionary:
	var checkpoint := DeliveryRunModelScript.closed_checkpoint(run.active_delivery_run)
	if checkpoint.is_empty():
		if not run.delivery_has_active_run():
			return {"ok": true, "inactive": true, "errors": []}
		var instance := str(run.active_delivery_run.get("job_id", ""))
		if instance.is_empty(): instance = str(run.active_delivery_run.get("run_id", ""))
		for token_value in run.world_sequence_registrations:
			var pending_token := str(token_value)
			var pending := JsonCoerceScript._copy_dict(run.world_sequence_registrations[pending_token])
			if str(pending.get("public_instance_token", "")) != instance or str(pending.get("node_id", "")) != run.current_world_node_id(): continue
			if str(pending.get("lifecycle", "")) != "cleanup_pending" or str(JsonCoerceScript._copy_dict(pending.get("outcome_channels", {})).get("delivered", "")) != "delivery_handoff": continue
			if not JsonCoerceScript._copy_dict(pending.get("outcome_acknowledgements", {})).is_empty() or not JsonCoerceScript._copy_dict(pending.get("owner_outcome_results", {})).is_empty(): continue
			if bool(run.world_sequence_preview_delivery_outcome(pending_token, "delivered").get("ok", false)):
				if not _delivery_handoff_errors(run, run.current_world_node_id()).is_empty():
					return {"ok": true, "inactive": true, "errors": []}
				return run.world_sequence_commit_delivery_outcome(pending_token)
		return {"ok": true, "inactive": true, "errors": []}
	var token := str(checkpoint.get("owner_token", ""))
	var registration := JsonCoerceScript._copy_dict(run.world_sequence_registrations.get(token, {}))
	if str(registration.get("lifecycle", "")) == "cleaned" and JsonCoerceScript._copy_dict(registration.get("outcome_acknowledgements", {})).has(str(checkpoint.get("outcome_receipt_id", ""))):
		return {"ok": true, "inactive": true, "errors": []}
	return materialize_delivery_checkpoint(run, token)
