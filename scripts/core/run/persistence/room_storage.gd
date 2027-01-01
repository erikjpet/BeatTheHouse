extends RefCounted

const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew/crew_world_sequence_adapter.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const PersistentEnvironmentProjectionScript := preload("res://scripts/core/rooms/persistent_environment_projection.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")


static func project_in_steps(environment: Dictionary, deep_copy: bool, preserve_runtime_projection: bool, authority: Dictionary, frame_boundary: Signal = Signal(), detached_layers := false) -> Dictionary:
	if environment.is_empty():
		return {}
	var stored: Dictionary = {}
	# Without a yield we can read inputs until they're stripped or rebuilt.
	var can_borrow := deep_copy and frame_boundary.is_null()
	for key_value in environment.keys():
		var key := str(key_value)
		if key == "game_states" or key == "active_game_id" or key == ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY or key == ScenarioEngineScript.TRUSTED_LAYOUT_INPUT_DIGEST_KEY:
			continue
		var value: Variant = environment.get(key_value)
		var rebuilds_geometry := not preserve_runtime_projection and (key == "layout" or key == "object_manifest")
		if can_borrow and (rebuilds_geometry or key in RunState.SCENARIO_DERIVED_NONCAUSAL_ENVIRONMENT_FIELDS):
			stored[key] = value
		else:
			stored[key] = RunState._persistent_copy_value(value) if deep_copy else value
	var states_value: Variant = environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		await _finalize_environment_storage_projection(stored, deep_copy or detached_layers, preserve_runtime_projection, authority, frame_boundary)
		return stored
	var stored_states: Dictionary = {}
	for game_key_value in (states_value as Dictionary).keys():
		var game_key := str(game_key_value)
		var state_value: Variant = (states_value as Dictionary).get(game_key_value)
		if RunState.PORTABLE_TICKET_KINDS.has(game_key) and typeof(state_value) == TYPE_DICTIONARY:
			var machine: Dictionary = state_value as Dictionary
			var stored_machine: Dictionary = {}
			var player_fields: Array = RunState.PORTABLE_TICKET_PLAYER_FIELDS.get(game_key, [])
			for field_value in machine.keys():
				var field := str(field_value)
				if player_fields.has(field):
					continue
				stored_machine[field] = RunState._persistent_copy_value(machine.get(field_value)) if deep_copy else machine.get(field_value)
			stored_states[game_key] = stored_machine
		else:
			stored_states[game_key] = RunState._persistent_copy_value(state_value) if deep_copy else state_value
	stored["game_states"] = stored_states
	await _finalize_environment_storage_projection(stored, deep_copy or detached_layers, preserve_runtime_projection, authority, frame_boundary)
	return stored


static func _finalize_environment_storage_projection(environment: Dictionary, owns_layers: bool, preserve_current: bool, authority: Dictionary, frame_boundary: Signal) -> void:
	if not frame_boundary.is_null():
		await frame_boundary
	var layers_value: Variant = environment.get("layer_states", {})
	var layers: Dictionary = layers_value if layers_value is Dictionary else {}
	if not owns_layers:
		layers = layers.duplicate(true)
	var room_authority: Dictionary = authority.get("room", {})
	var layer_authority: Dictionary = authority.get("layers", {})
	if _refresh_scenario_object_manifest_for_storage(environment, room_authority) and not frame_boundary.is_null():
		await frame_boundary
	for layer_id in layers:
		var value: Variant = layers[layer_id]
		var layer: Dictionary = value if value is Dictionary else {}
		layer.erase("layer_states")
		if _refresh_scenario_object_manifest_for_storage(layer, layer_authority.get(layer_id, {})) and not frame_boundary.is_null():
			await frame_boundary
		_strip_scenario_room_ephemera(layer)
		layer.erase("active_game_id")
		layers[layer_id] = layer
	# Deep copies and detached autosaves own the room state as well as its layers.
	_strip_scenario_room_ephemera(environment, owns_layers)
	environment.erase("active_game_id")
	environment["layer_states"] = layers
	if not preserve_current:
		await _remove_inactive_runtime_projection(environment, room_authority, frame_boundary)
	for layer_id in layers:
		var layer: Dictionary = layers[layer_id]
		if not layer.is_empty():
			if not frame_boundary.is_null():
				await frame_boundary
			await _remove_inactive_runtime_projection(layer, layer_authority.get(layer_id, {}), frame_boundary)


static func _refresh_scenario_object_manifest_for_storage(environment: Dictionary, placement_context: Dictionary = {}) -> bool:
	var snapshot_value: Variant = environment.get("scenario_render_snapshot", {})
	if typeof(snapshot_value) == TYPE_DICTIONARY:
		var snapshot := snapshot_value as Dictionary
		if bool(snapshot.get("ok", false)) and typeof(snapshot.get("visual_objects")) == TYPE_ARRAY:
			EnvironmentInstance.reconcile_object_manifest(environment, null, placement_context)
			return true
	return false


static func _remove_inactive_runtime_projection(environment: Dictionary, placement_context: Dictionary, frame_boundary: Signal) -> void:
	environment.erase("runtime_object_manifest_entries")
	environment["layout"] = await EnvironmentInstance.ensure_generated_layout_in_steps(environment, null, placement_context, frame_boundary)


static func strip_scenario_semantic_ephemera(environment: Dictionary) -> void:
	_strip_scenario_room_ephemera(environment)
	# Context snapshots and normalized rooms already own their detached layers.
	var raw_layers: Variant = environment.get("layer_states")
	var layers: Dictionary = raw_layers if raw_layers is Dictionary else {}
	for layer_id in layers:
		var value: Variant = layers[layer_id]
		var layer: Dictionary = value if value is Dictionary else {}
		layer.erase("layer_states")
		_strip_scenario_room_ephemera(layer)
		layer["layer_states"] = {}
		layers[layer_id] = layer
	environment["layer_states"] = layers


static func _strip_scenario_room_ephemera(environment: Dictionary, owns_state: bool = true) -> void:
	for key in RunState.SCENARIO_DERIVED_NONCAUSAL_ENVIRONMENT_FIELDS:
		environment.erase(key)
	environment.erase(ScenarioEngineScript.TRUSTED_STATE_REFERENCE_KEY)
	environment.erase(ScenarioEngineScript.TRUSTED_LAYOUT_INPUT_DIGEST_KEY)
	var state: Variant = environment.get("scenario_sequence_state")
	if state is Dictionary and not state.is_empty():
		if not owns_state:
			environment["scenario_sequence_state"] = state.duplicate(true)
		environment["scenario_restore_contract"] = RunState.ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1
	if environment.has("scenario_sequence_state"):
		environment["scenario_sequence_pending_visit_id"] = str(environment.get("environment_visit_id", environment.get("scenario_sequence_pending_visit_id", "")))
	else:
		environment.erase("scenario_sequence_pending_visit_id")
		environment.erase("scenario_restore_contract")
	if environment.has(CrewWorldSequenceAdapterScript.CONTAINER_KEY):
		var world_instances := CrewWorldSequenceAdapterScript.durable_container(environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
		if world_instances.is_empty(): environment.erase(CrewWorldSequenceAdapterScript.CONTAINER_KEY)
		else: environment[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = world_instances


static func mark_scenario_restore_pending_trusted_rebuild(environment: Dictionary) -> void:
	var has_world_state := false
	var world_instances: Variant = environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})
	if typeof(world_instances) == TYPE_DICTIONARY:
		for entry in (world_instances as Dictionary).values():
			if typeof(entry) == TYPE_DICTIONARY and str(entry.get("lifecycle", "")) in ["active", "cleanup_pending", "cleaned"]:
				has_world_state = true
				break
	var sequence: Variant = environment.get("scenario_sequence_state")
	if has_world_state or (sequence is Dictionary and not sequence.is_empty()):
		environment["scenario_restore_pending_trusted_rebuild"] = true
	# The active room and its layers are already detached by normalize_environment.
	var layers: Variant = environment.get("layer_states")
	if layers is not Dictionary:
		return
	for layer_id in layers:
		var body: Variant = layers[layer_id]
		if body is Dictionary:
			mark_scenario_restore_pending_trusted_rebuild(body)
		else:
			layers[layer_id] = {}


static func scenario_restore_equivalence_snapshot(environment: Dictionary) -> Dictionary:
	var snapshot := environment.duplicate(true)
	strip_scenario_semantic_ephemera(snapshot)
	var causal_environment: Dictionary = {}
	for key in [
		"id", "archetype_id", "world_node_id", "environment_visit_id", "current_layer_id",
		"scenario_id", "scenario_sequence_definition", "scenario_sequence_migration",
		"scenario_sequence_state", "scenario_sequence_pending_visit_id",
		"scenario_restore_contract", "scenario_semantic_ready", "scenario_semantic_inventory",
		"scenario_semantic_inventory_version", "scenario_semantic_digest",
		"scenario_base_interactions", "scenario_base_actors", "scenario_base_producer_context", "scenario_sealed_producer_context",
		"scenario_semantic_action_digest", "scenario_event_choices",
		"scenario_layout_base_records", "scenario_layout_authority", "scenario_layout_authority_digest",
		"scenario_sequence_base_game_ids", "scenario_sequence_base_service_ids",
		"scenario_sequence_base_travel_hooks", "scenario_sequence_base_game_modifiers",
		"scenario_sequence_base_layout_object_rects",
	]:
		if snapshot.has(key):
			var value: Variant = snapshot.get(key)
			causal_environment[key] = value.duplicate(true) if typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY] else value
	return {
		"contract": RunState.ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1,
		"causal_environment": causal_environment,
		"derived_noncausal_fields": RunState.SCENARIO_DERIVED_NONCAUSAL_ENVIRONMENT_FIELDS.duplicate(),
	}


static func restore_trusted_scenario_semantics(run: RunState, trusted_environment: Dictionary) -> bool:
	if trusted_environment.is_empty() or not bool(trusted_environment.get("scenario_semantic_ready", false)):
		return false
	if not RunState.scenario_restore_equivalent(trusted_environment, run.current_environment):
		return false
	for field_value in RunState.SCENARIO_DERIVED_NONCAUSAL_ENVIRONMENT_FIELDS:
		var field := str(field_value)
		if trusted_environment.has(field):
			var value: Variant = trusted_environment.get(field)
			run.current_environment[field] = value.duplicate(true) if typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY] else value
		else:
			run.current_environment.erase(field)
	run.current_environment.erase("scenario_restore_pending_trusted_rebuild")
	run.reconcile_current_environment_object_manifest()
	return run._scenario_semantic_ready()


static func inactive_storage_projection(run: RunState, key: String, environment: Dictionary, declined_projection: Dictionary = {}) -> RefCounted:
	return _inactive_storage_projection_in_steps.call(run, key, environment, declined_projection, Signal())


static func _inactive_storage_projection_in_steps(run: RunState, key: String, environment: Dictionary, declined_projection: Dictionary, frame_boundary: Signal) -> RefCounted:
	declined_projection.clear()
	var prior: RefCounted = run._inactive_storage_projections.get(key)
	if prior != null and prior.matches(environment):
		return prior
	if prior != null:
		run._inactive_storage_projection_bytes -= prior.retained_bytes
		run._inactive_storage_projections.erase(key)
	var reclaimable := 0
	for cached in run._inactive_storage_projections.values():
		reclaimable += cached._source_receipt.size()
	var available := RunState.INACTIVE_STORAGE_PROJECTION_BUDGET - run._inactive_storage_projection_bytes + reclaimable
	if available <= 0:
		return null
	# The cache keeps its own source for comparison. Treat it as read-only.
	var projector := project_in_steps.bind(false, false, {})
	var compiled := await PersistentEnvironmentProjectionScript.compile(environment, projector, available, declined_projection, frame_boundary)
	if compiled != null:
		for cached in run._inactive_storage_projections.values():
			if run._inactive_storage_projection_bytes + compiled.retained_bytes <= RunState.INACTIVE_STORAGE_PROJECTION_BUDGET:
				break
			run._inactive_storage_projection_bytes -= cached.release_source_receipt()
		run._inactive_storage_projections[key] = compiled
		run._inactive_storage_projection_bytes += compiled.retained_bytes
	return compiled


static func prime_projections_in_steps(run: RunState, node_ids: Array[String], frame_boundary: Signal = Signal()) -> void:
	for node_value in run.world_map.get("nodes", []):
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node_id := str(node_value.get("id", ""))
		if not node_ids.is_empty() and not node_ids.has(node_id):
			continue
		var environment_value: Variant = node_value.get("environment", {})
		if typeof(environment_value) == TYPE_DICTIONARY and not (environment_value as Dictionary).is_empty():
			# Both Continue and travel build on a private run across frames.
			await _inactive_storage_projection_in_steps(run, node_id, environment_value, {}, frame_boundary)
			# Continue scans the map. Staged travel already waits before each requested stop.
			if not frame_boundary.is_null() and node_ids.is_empty():
				await frame_boundary


static func prime_inactive_storage_projections(run: RunState) -> void:
	run.prime_world_room_storage_projections()
	run._grand_casino_room_states_for_save(false, true)


static func prune_inactive_storage_projections(run: RunState, present: Dictionary, casino_rooms: bool = false) -> void:
	for key in run._inactive_storage_projections.keys():
		if str(key).begins_with(RunState.INACTIVE_CASINO_STORAGE_PREFIX) != casino_rooms or present.has(key):
			continue
		run._inactive_storage_projection_bytes -= run._inactive_storage_projections[key].retained_bytes
		run._inactive_storage_projections.erase(key)


static func owned_world_map_for_save_snapshot(run: RunState, map_data: Dictionary, for_encoding: bool = false, defer_projection: bool = false) -> Dictionary:
	if map_data.is_empty():
		prune_inactive_storage_projections(run, {})
		return {}
	var snapshot := map_data.duplicate(false)
	var nodes_value: Variant = map_data.get("nodes", [])
	if typeof(nodes_value) != TYPE_ARRAY:
		return snapshot
	var nodes: Array = []
	var present: Dictionary = {}
	for node_value in nodes_value as Array:
		if typeof(node_value) != TYPE_DICTIONARY:
			nodes.append(node_value)
			continue
		var node := (node_value as Dictionary).duplicate(false)
		var environment_value: Variant = node.get("environment", {})
		if typeof(environment_value) == TYPE_DICTIONARY and not (environment_value as Dictionary).is_empty():
			var key := str(node.get("id", ""))
			present[key] = true
			var declined_projection: Dictionary = {}
			var compiled: RefCounted = run._matching_inactive_storage_projection(key, environment_value) if defer_projection else inactive_storage_projection(run, key, environment_value, declined_projection)
			if compiled != null:
				node["environment"] = compiled if for_encoding else compiled.snapshot()
			elif for_encoding and declined_projection.has("projection"):
				node["environment"] = declined_projection["projection"]
			elif not defer_projection:
				node["environment"] = RunState._environment_for_persistent_storage(environment_value, false)
		nodes.append(node)
	prune_inactive_storage_projections(run, present)
	snapshot["nodes"] = nodes
	return snapshot


# Map normalization and rollback own the room, its layers and scenario state.
static func _project_normalized_environment(environment: Dictionary) -> Dictionary:
	return project_in_steps.call(environment, false, false, {}, Signal(), true)


# Rollback snapshots preserve native types and key order, and own their rooms.
static func snapshot_world_room(node_id: String, room: Dictionary, run: RunState) -> Dictionary:
	var cached: RefCounted = run._inactive_storage_projections.get(node_id)
	if cached != null and cached.matches(room, true):
		return cached.snapshot()
	return _project_normalized_environment(room.duplicate(true))


static func normalize_world_map_environment_snapshots(map_data: Dictionary, frame_boundary: Signal) -> Dictionary:
	if map_data.is_empty():
		return {}
	for node in map_data.get("nodes", []):
		if node is not Dictionary:
			continue
		var environment: Variant = node.get("environment", {})
		if environment is Dictionary and not environment.is_empty():
			if frame_boundary.is_null():
				node["environment"] = _project_normalized_environment(environment)
			else:
				await frame_boundary
				# Continue owns these rooms. Use the autosave steps so a saved floor
				# can resume next frame without waiting between every pair of steps.
				var rooms: Array[Dictionary] = [{"owner": node, "key": "environment", "active": false, "authority": {}}]
				var job := {"rooms": rooms, "room_index": 0}
				var started := Time.get_ticks_usec()
				while not RunState.advance_autosave_projection(job, 6000):
					await frame_boundary
					started = Time.get_ticks_usec()
				if Time.get_ticks_usec() - started >= 6000:
					await frame_boundary
			node["environment"] = SaveNormalization.normalize_owned_environment(node["environment"])
	return map_data
