extends RefCounted

const CasinoFloor := preload("res://scripts/core/run/casino/casino_floor.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const PoliceEncounter := preload("res://scripts/core/run/world/police_encounter.gd")
const RoomMembership := preload("res://scripts/core/run/rooms/room_membership.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenarios/scenario_engine.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const ScenarioSession := preload("res://scripts/core/run/rooms/scenario_session.gd")
const SecurityPressure := preload("res://scripts/core/run/player/security_pressure.gd")
const TownGeneration := preload("res://scripts/core/run/world/town_generation.gd")
const TownStateScript := preload("res://scripts/core/town/town_state.gd")

const HOST_ENVIRONMENT_FIELDS := ["world_node_id", "visual_context", "travel_lock_remaining"]


static func _scenario_facts_active(run: RunState) -> bool:
	var state: Variant = run.current_environment.get("scenario_sequence_state")
	return state is Dictionary and str(state.get("status", "")) == ScenarioSequenceRuntimeScript.STATUS_ACTIVE


static func _scenario_preflight_environment_turn(run: RunState, definition: Dictionary, uses_expiry: bool) -> Dictionary:
	if not run._scenario_semantic_ready():
		return {"ok": false, "inactive": false, "errors": ["Dynamic room sequence semantic records are not finalized."]}
	var state_value: Variant = run.current_environment.get("scenario_sequence_state", {})
	var state: Dictionary = state_value as Dictionary if typeof(state_value) == TYPE_DICTIONARY else {}
	if state.is_empty():
		return {"ok": false, "inactive": false, "errors": ["Dynamic room sequence turn preflight requires initialized causal state."]}
	if str(state.get("status", "")) != ScenarioSequenceRuntimeScript.STATUS_ACTIVE:
		return {"ok": true, "inactive": true, "errors": []}
	var required_causes := 1 if ScenarioSession.observes_fact_type(definition, "world_boundary") else 0
	if uses_expiry and not bool(state.get("expired", false)):
		required_causes += 1
	if ScenarioSequenceRuntimeScript.journal_size(state) + required_causes > ScenarioSequenceRuntimeScript.MAX_RECEIPTS:
		return {"ok": false, "inactive": false, "errors": ["scenario causal journal lifetime limit reached"]}
	return {"ok": true, "inactive": false, "errors": []}


static func advance_environment_turns(run: RunState, amount: int = 1, profile_stages: bool = false) -> Dictionary:
	if run.current_environment.is_empty() or run.is_terminal():
		return {"ok": true, "applied": false, "errors": []}
	var profile_started_usec := Time.get_ticks_usec() if profile_stages else 0
	if run._turn_transaction_test_failure_stage.is_empty() and not run.scenario_sequence_present():
		var direct_result := advance_environment_turns_candidate(run, amount)
		if profile_stages:
			direct_result["debug_turn_transaction_usec"] = {"candidate_create": 0, "candidate_advance": Time.get_ticks_usec() - profile_started_usec, "publish": 0, "total": Time.get_ticks_usec() - profile_started_usec}
		return direct_result
	var profile_stage_started_usec := profile_started_usec
	var candidate := detached_environment_turn_candidate(run)
	var candidate_create_usec := Time.get_ticks_usec() - profile_stage_started_usec if profile_stages else 0
	profile_stage_started_usec = Time.get_ticks_usec() if profile_stages else 0
	var result := advance_environment_turns_candidate(candidate, amount)
	var candidate_advance_usec := Time.get_ticks_usec() - profile_stage_started_usec if profile_stages else 0
	if not bool(result.get("ok", false)):
		if profile_stages:
			result["debug_turn_transaction_usec"] = {"candidate_create": candidate_create_usec, "candidate_advance": candidate_advance_usec, "publish": 0, "total": Time.get_ticks_usec() - profile_started_usec}
		return result
	profile_stage_started_usec = Time.get_ticks_usec() if profile_stages else 0
	publish_environment_turn_candidate(run, candidate)
	if profile_stages:
		result["debug_turn_transaction_usec"] = {"candidate_create": candidate_create_usec, "candidate_advance": candidate_advance_usec, "publish": Time.get_ticks_usec() - profile_stage_started_usec, "total": Time.get_ticks_usec() - profile_started_usec}
	return result


static func advance_environment_turns_candidate(run: RunState, amount: int) -> Dictionary:
	return advance_candidate_in_steps.call(run, amount, Signal())


static func advance_candidate_in_steps(run: RunState, amount: int, frame_boundary: Signal) -> Dictionary:
	var staged := not frame_boundary.is_null()
	var safe_amount := maxi(0, amount)
	var scenario_present := run.scenario_sequence_present()
	var uses_v2_expiry := false
	if safe_amount > 0 and scenario_present:
		var definition := ScenarioSession.sequence_definition_readonly(run)
		uses_v2_expiry = ScenarioSession.sequence_uses_expiry_boundary(definition, "town_action")
		var turn_preflight := _scenario_preflight_environment_turn(run, definition, uses_v2_expiry)
		if not bool(turn_preflight.get("ok", false)):
			return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(turn_preflight.get("errors", []))}
	var forced_failure := _environment_turn_test_failure(run, "preflight")
	if not forced_failure.is_empty(): return forced_failure
	if uses_v2_expiry:
		var expiry_result := run.scenario_sequence_apply_expiry_boundary("town_action", safe_amount)
		if not bool(expiry_result.get("ok", false)):
			return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(expiry_result.get("errors", []))}
	var scenario_facts_active := scenario_present and _scenario_facts_active(run)
	forced_failure = _environment_turn_test_failure(run, "expiry")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	var town_before := run.town_state.public_snapshot() if run.town_state != null and scenario_facts_active else {}
	var sweep_before := run.town_state.sweep_internal_status() if run.town_state != null and scenario_facts_active else {}
	run._advance_global_boundary_start(safe_amount)
	forced_failure = _environment_turn_test_failure(run, "global_start")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	var previous_turns := int(run.current_environment.get("turns", 0))
	var next_turns := previous_turns + safe_amount
	run.current_environment["turns"] = next_turns
	# A simple room can advance its two clocks in one publication. Keep the
	# layered, mounted and travel-lock reconciliation paths separate.
	var mounts: Variant = run.current_environment.get("world_sequence_instances", {})
	var check_phase: bool = scenario_facts_active and not run.is_layered_environment() \
			and run.current_environment.get("scenario_id") != "delta_queen_engine_trouble" \
			and mounts is Dictionary and mounts.is_empty() \
			and run.current_environment.has("scenario_phase_action_counter")
	# The engine replaces scenario_state. Keep the pre-phase view for the
	# ordinary turn check if the phase changes or the comparison fails.
	var before_phase := run.current_environment.duplicate(false) if check_phase else {}
	if not check_phase:
		_advance_published_turn_counter(run, previous_turns, next_turns)
	_advance_environment_layer_ambient(run.current_environment, next_turns)
	var phase_changed := ScenarioEngineScript.advance_environment(run.current_environment, safe_amount)
	if check_phase:
		_advance_published_turn_counter(run, previous_turns, next_turns, before_phase, phase_changed)
	if phase_changed:
		run.current_environment["layout"] = await EnvironmentInstance.ensure_generated_layout_in_steps(run.current_environment, null, {}, frame_boundary)
	_advance_travel_lock(run.current_environment, safe_amount)
	forced_failure = _environment_turn_test_failure(run, "environment")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	TownGeneration.apply_sweep_generation_context(run, run.current_environment)
	PoliceEncounter.check_police_sweep_boundary(run)
	forced_failure = _environment_turn_test_failure(run, "town_sweep")
	if not forced_failure.is_empty(): return forced_failure
	run._advance_narrative_action_timers(safe_amount)
	CasinoFloor.advance(run, safe_amount)
	forced_failure = _environment_turn_test_failure(run, "encounter_and_rooms")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	run._advance_global_boundary_before_local_cooldown(safe_amount)
	var decay_interval := maxi(1, RunState.LOCAL_RISK_TURN_DECAY_INTERVAL + int(run.challenge_modifiers().get("local_heat_turn_decay_interval_delta", 0)))
	var previous_decay_step := int(floor(float(previous_turns) / float(decay_interval)))
	var next_decay_step := int(floor(float(next_turns) / float(decay_interval)))
	SecurityPressure.decrease_current_suspicion(run, next_decay_step - previous_decay_step)
	SecurityPressure.advance_heat_cooldown(run, safe_amount)
	if staged: await frame_boundary
	if not run._advance_global_boundary_finish(safe_amount):
		return {"ok": false, "applied": false, "errors": ["crew heist live-table membership reconciliation failed at the action boundary"]}
	forced_failure = _environment_turn_test_failure(run, "crew_and_world_models")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	if run.town_state != null:
		if scenario_facts_active:
			var town_after := run.town_state.public_snapshot()
			if town_after != town_before and ScenarioVenueCycle.window_minutes(ScenarioSession.sequence_definition_readonly(run)) == 0:
				var happening_ids: Array = []
				for happening_value in JsonCoerceScript._copy_array(town_after.get("active_happenings", [])):
					if typeof(happening_value) != TYPE_DICTIONARY:
						continue
					var happening_id := str((happening_value as Dictionary).get("id", "")).strip_edges()
					if not happening_id.is_empty() and not happening_ids.has(happening_id):
						happening_ids.append(happening_id)
				happening_ids.sort()
				var town_fact := run.scenario_enqueue_fact("town_transition", "town", {"action_index": run._crew_action_index(), "weather": str(town_after.get("weather", "")), "day_type": str(town_after.get("day_type", "")), "happening_ids": happening_ids})
				if not bool(town_fact.get("ok", false)) and not bool(town_fact.get("inactive", false)):
					return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(town_fact.get("errors", []))}
		forced_failure = _environment_turn_test_failure(run, "town_fact")
		if not forced_failure.is_empty(): return forced_failure
		if scenario_facts_active:
			var sweep_after := run.town_state.sweep_internal_status()
			if sweep_after != sweep_before:
				var sweep_fact := run.scenario_enqueue_fact("sweep_changed", "sweep", {"action_index": run._crew_action_index(), "node_id": str(sweep_after.get("current_node_id", "")), "segment_index": int(sweep_after.get("segment_index", -1)), "active": bool(sweep_after.get("active", false))})
				if not bool(sweep_fact.get("ok", false)) and not bool(sweep_fact.get("inactive", false)):
					return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(sweep_fact.get("errors", []))}
		forced_failure = _environment_turn_test_failure(run, "sweep_fact")
		if not forced_failure.is_empty(): return forced_failure
	if safe_amount > 0:
		var world_fact := {}
		if scenario_facts_active:
			world_fact = run.scenario_enqueue_fact("world_boundary", "scenario", {"amount": safe_amount, "action_index": run._crew_action_index()})
			if not bool(world_fact.get("ok", false)) and not bool(world_fact.get("inactive", false)):
				return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(world_fact.get("errors", []))}
		forced_failure = _environment_turn_test_failure(run, "world_fact")
		if not forced_failure.is_empty(): return forced_failure
		if scenario_facts_active and not bool(world_fact.get("inactive", false)):
			if staged: await frame_boundary
			var flushed := await ScenarioSession.flush_facts_in_steps(run, run._crew_action_index(), frame_boundary, false)
			if not bool(flushed.get("ok", false)):
				return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(flushed.get("errors", []))}
		forced_failure = _environment_turn_test_failure(run, "fact_flush")
		if not forced_failure.is_empty(): return forced_failure
	forced_failure = _environment_turn_test_failure(run, "legacy_expiry")
	if not forced_failure.is_empty(): return forced_failure
	if staged: await frame_boundary
	if RoomMembership.sync_all_manifest_entries(run, run.current_environment):
		await RoomMembership.reconcile_manifest_in_steps(run, true, frame_boundary)
	return {"ok": true, "applied": safe_amount > 0, "errors": []}


static func _advance_published_turn_counter(run: RunState, previous: int, next: int, before_phase: Dictionary = {}, phase_changed: bool = false) -> void:
	if run._room_presentation_publication == null:
		return
	var advanced: RefCounted
	if not before_phase.is_empty() and not phase_changed:
		advanced = run._room_presentation_publication.advanced_turn_counter(run.current_environment, previous, next, true)
	if advanced == null:
		var room := run.current_environment if before_phase.is_empty() else before_phase
		advanced = run._room_presentation_publication.advanced_turn_counter(room, previous, next)
	if advanced != null:
		run._room_presentation_publication = advanced


static func _advance_environment_layer_ambient(environment: Dictionary, total_turns: int) -> void:
	var lines := JsonCoerceScript._string_array(environment.get("layer_ambient_lines"))
	if lines.is_empty():
		return
	var interval := maxi(1, int(environment.get("layer_ambient_rotate_actions", 1)))
	var index := posmod(int(floor(float(maxi(0, total_turns)) / float(interval))), lines.size())
	environment["layer_ambient_index"] = index
	environment["layer_ambient_line"] = str(lines[index])


static func _advance_travel_lock(environment: Dictionary, amount: int) -> void:
	if amount <= 0 or environment.is_empty():
		return
	var remaining := maxi(0, int(environment.get("travel_lock_remaining", 0)))
	if remaining <= 0:
		return
	var next_remaining := maxi(0, remaining - amount)
	environment["travel_lock_remaining"] = next_remaining
	if next_remaining <= 0:
		environment.erase("travel_lock_source")


static func _environment_turn_test_failure(run: RunState, stage: String) -> Dictionary:
	if OS.is_debug_build() and run._turn_transaction_test_failure_stage == stage:
		return {
			"ok": false,
			"applied": false,
			"failure_stage": stage,
			"errors": ["Forced environment-turn transaction rejection after %s." % stage],
		}
	return {}


static func detached_environment_turn_candidate(run: RunState, slot_control_only := false) -> RunState:
	var candidate := run.get_script().new() as RunState
	candidate._world1_host_capability = run._world1_host_capability
	candidate._numbers_host_capability = run._numbers_host_capability
	candidate._crew_job_host_capability = run._crew_job_host_capability
	candidate._crew_recruitment_host_capability = run._crew_recruitment_host_capability
	candidate._crew_heist_host_capability = run._crew_heist_host_capability
	# Copy the city while restoring the independent room, Town and Numbers.
	# Neither side writes to the live run. Join before exposing the candidate.
	var world := run.world_map
	var parallel: bool = not slot_control_only and not world.is_empty() and run.get_script() == RunState \
			and Thread.is_main_thread() and not OS.has_feature("web") and OS.get_processor_count() > 2
	if parallel:
		var pending: Array[Dictionary] = []
		var task := WorkerThreadPool.add_task(func(): pending.append(world.duplicate(true)), true)
		apply_environment_turn_snapshot(candidate, environment_turn_snapshot(run, true, false, true), false)
		WorkerThreadPool.wait_for_task_completion(task)
		candidate.world_map = world.duplicate(true) if pending.is_empty() else pending[0]
	else:
		apply_environment_turn_snapshot(candidate, environment_turn_snapshot(run, true, slot_control_only), false)
	return candidate


# Only names are shared. Capture fresh values, including nested state, on
# every transaction. Subclasses can expose their own set of properties.
static var _rollback_fields: Array[String] = []


static func _rollback_field_names(run: RunState) -> Array[String]:
	var cacheable: bool = Thread.is_main_thread() and run.get_script() == RunState
	if cacheable and not _rollback_fields.is_empty():
		return _rollback_fields
	var names: Array[String] = []
	for property: Dictionary in run.get_property_list():
		if (int(property.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var field := str(property.get("name", ""))
		if field not in ["", "script", "baseline_luck", "grand_casino_room_states"]:
			names.append(field)
	if cacheable:
		names.make_read_only()
		_rollback_fields = names
	return names


static func capture_runtime_rollback(run: RunState) -> Dictionary:
	var fields := {}
	for field in _rollback_field_names(run):
		fields[field] = _copy_runtime_rollback_field(field, run.get(field))
	var rooms := run.grand_casino_room_states.duplicate(false)
	for room_id in rooms:
		rooms[room_id] = fields["current_environment"] if is_same(rooms[room_id], run.current_environment) else _copy_runtime_rollback_field("grand_casino_room_states", rooms[room_id])
	fields["grand_casino_room_states"] = rooms
	return {
		"fields": fields,
		"numbers": run.numbers_state.snapshot() if run.numbers_state != null else {},
		"numbers_config": run.numbers_state.config.duplicate(true) if run.numbers_state != null else {},
		"town": run.town_state.snapshot(false) if run.town_state != null else {},
		"town_conditions": run.town_state._conditions.duplicate(true) if run.town_state != null else {},
	}


static func restore_runtime_rollback(run: RunState, snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	var fields: Dictionary = snapshot["fields"]
	for field in ["_crew_run_facade", "_grand_casino_run_facade", "_delivery_run_facade", "_bankroll"]:
		run.set(field, fields[field])
	run._bind_run_facades()
	run._grand_casino_run_facade.chips = int(fields["grand_casino_chips"])
	var environment: Dictionary = fields["current_environment"].duplicate(true)
	for field: String in fields:
		match field:
			"current_environment":
				run.current_environment = environment
			"grand_casino_room_states":
				var rooms: Dictionary = fields[field].duplicate(true)
				for room_id in rooms:
					if is_same(fields[field][room_id], fields["current_environment"]):
						rooms[room_id] = environment
				run.grand_casino_room_states = rooms
			_:
				run.set(field, _copy_runtime_rollback_field(field, fields[field]))
	run._room_presentation_publication = fields.get("_room_presentation_publication")
	if run.numbers_state != null:
		run.numbers_state.restore(snapshot["numbers"].duplicate(true), run.seed_value, snapshot["numbers_config"].duplicate(true))
	if run.town_state != null:
		run.town_state.restore(snapshot["town"], run.seed_value, snapshot["town_conditions"].duplicate(true), true)


static func _copy_runtime_rollback_field(field: String, value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		var immutable_children := field in RunState.TURN_TRANSACTION_SHALLOW_CACHE_FIELDS or field in RunState.TURN_TRANSACTION_APPEND_ONLY_HISTORY_FIELDS
		return value.duplicate(not immutable_children)
	return value


static func detached_host_action_candidate(run: RunState, mutable_game_state_key: String = "", slot_control_only := false) -> RunState:
	var candidate := detached_environment_turn_candidate(run, slot_control_only)
	var game_states_value: Variant = run.current_environment.get("game_states", {})
	if typeof(game_states_value) == TYPE_DICTIONARY:
		var source_states := game_states_value as Dictionary
		var state_key := mutable_game_state_key.strip_edges()
		if not state_key.is_empty() and typeof(source_states.get(state_key, null)) == TYPE_DICTIONARY:
			var detached_states := source_states.duplicate(false)
			detached_states[state_key] = (source_states.get(state_key, {}) as Dictionary).duplicate(true)
			candidate.current_environment["game_states"] = detached_states
		else:
			candidate.current_environment["game_states"] = source_states.duplicate(true)
	else:
		candidate.current_environment["game_states"] = {}
	if not candidate.current_environment.has_all(HOST_ENVIRONMENT_FIELDS):
		var trusted_environment := candidate.current_environment
		candidate.current_environment = SaveNormalization.normalize_environment(candidate.current_environment)
		candidate.restore_trusted_scenario_semantics(trusted_environment)
	candidate.current_environment["economic_profile"] = SaveNormalization.normalize_economic_profile(
		JsonCoerceScript._copy_dict(candidate.current_environment.get("economic_profile", {}))
	)
	SecurityPressure.activate_current_local_suspicion(candidate, true)
	return candidate


static func shallow_turn_candidate(run: RunState) -> RunState:
	var candidate := run.get_script().new() as RunState
	for field_name in RunState.TURN_TRANSACTION_SCALAR_FIELDS:
		candidate.set(field_name, run.get(field_name))
	for field_name in RunState.TURN_TRANSACTION_COLLECTION_FIELDS:
		var value: Variant = run.get(field_name)
		if field_name in RunState.TURN_TRANSACTION_SHALLOW_CACHE_FIELDS and typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY]:
			candidate.set(field_name, value.duplicate(false))
		else:
			candidate.set(field_name, value)
	return candidate


static func publish_environment_turn_candidate(run: RunState, candidate: RunState) -> void:
	var publish_snapshot := environment_turn_publish_snapshot(candidate, run)
	apply_environment_turn_snapshot(run, publish_snapshot, true)


static func environment_turn_publish_snapshot(run: RunState, live: RunState = null) -> Dictionary:
	var snapshot: Dictionary = {}
	for field_name in RunState.TURN_TRANSACTION_SCALAR_FIELDS:
		snapshot[field_name] = run.get(field_name)
	for field_name in RunState.TURN_TRANSACTION_COLLECTION_FIELDS:
		snapshot[field_name] = run.get(field_name)
	# In-place publication already updates the active room. If both runs
	# store that same room by reference, avoid comparing it a second time.
	if live != null and not run.grand_casino_room_states.is_empty():
		var room_id := str(run.current_environment.get("archetype_id", ""))
		if is_same(run.grand_casino_room_states.get(room_id), run.current_environment) \
				and is_same(live.grand_casino_room_states.get(room_id), live.current_environment):
			var rooms := run.grand_casino_room_states.duplicate(false)
			rooms[room_id] = live.current_environment
			snapshot["grand_casino_room_states"] = rooms
	snapshot["town_state_object"] = {
		"present": run.town_state != null,
		"source": run.town_state,
	}
	snapshot["numbers_state_object"] = {
		"present": run.numbers_state != null,
		"source": run.numbers_state,
	}
	return snapshot


static func environment_turn_snapshot(run: RunState, immediate_restore: bool = false, slot_control_only := false, defer_world_copy := false) -> Dictionary:
	var snapshot: Dictionary = {}
	for field_name in RunState.TURN_TRANSACTION_SCALAR_FIELDS:
		snapshot[field_name] = run.get(field_name)
	var active_room_alias_ids: Array = []
	for room_id_value in run.grand_casino_room_states.keys():
		var room_value: Variant = run.grand_casino_room_states.get(room_id_value)
		if typeof(room_value) == TYPE_DICTIONARY and is_same(room_value, run.current_environment):
			active_room_alias_ids.append(room_id_value)
	# Room turns leave game states untouched.
	var transaction_environment: Dictionary = {}
	for environment_key in run.current_environment.keys():
		if str(environment_key) != "game_states":
			transaction_environment[environment_key] = run.current_environment[environment_key]
	var transaction_rooms := run.grand_casino_room_states.duplicate(false)
	for room_id_value in active_room_alias_ids:
		transaction_rooms[room_id_value] = {} # Rebind the active alias after detaching once.
	var collection_graph: Dictionary = {}
	for field_name in RunState.TURN_TRANSACTION_COLLECTION_FIELDS:
		if field_name in RunState.TURN_TRANSACTION_SHALLOW_CACHE_FIELDS:
			var cache_value: Variant = run.get(field_name)
			snapshot[field_name] = cache_value.duplicate(false) if typeof(cache_value) in [TYPE_DICTIONARY, TYPE_ARRAY] else cache_value
		elif field_name in RunState.TURN_TRANSACTION_APPEND_ONLY_HISTORY_FIELDS:
			var history_value: Variant = run.get(field_name)
			snapshot[field_name] = history_value.duplicate(false) if typeof(history_value) == TYPE_ARRAY else []
		elif field_name == "current_environment":
			collection_graph[field_name] = transaction_environment
		elif defer_world_copy and field_name == "world_map":
			collection_graph[field_name] = {}
		elif field_name == "grand_casino_room_states":
			collection_graph[field_name] = transaction_rooms
		else:
			collection_graph[field_name] = run.get(field_name)
	# Handle motion, bet selection, Auto and Fast Stop write only the isolated machine.
	# Detach Heat for local activation. Wagers still take the full path.
	var detached_collection_graph := collection_graph if slot_control_only else collection_graph.duplicate(true)
	if slot_control_only:
		detached_collection_graph["suspicion"] = run.suspicion.duplicate(true)
	var detached_rooms: Dictionary = detached_collection_graph.get("grand_casino_room_states", {})
	var detached_environment: Dictionary = detached_collection_graph.get("current_environment", {})
	var game_states_value: Variant = run.current_environment.get("game_states", null)
	if typeof(game_states_value) == TYPE_DICTIONARY:
		detached_environment["game_states"] = game_states_value
	for room_id_value in active_room_alias_ids:
		detached_rooms[room_id_value] = detached_environment
	snapshot.merge(detached_collection_graph)
	snapshot["town_state_object"] = {
		"present": run.town_state != null,
		"state": run.town_state.snapshot(false, immediate_restore) if run.town_state != null else {},
		"conditions": run.town_state._conditions.duplicate(true) if run.town_state != null else {},
	}
	var numbers_config: Dictionary = run.numbers_state.config if run.numbers_state != null else {}
	snapshot["numbers_state_object"] = {
		"present": run.numbers_state != null,
		"state": run.numbers_state.snapshot(immediate_restore) if run.numbers_state != null else {},
		"config": numbers_config if immediate_restore else numbers_config.duplicate(true),
	}
	return snapshot


static func apply_environment_turn_snapshot(run: RunState, snapshot: Dictionary, preserve_live_aliases: bool, replace_travel_roots: bool = false) -> void:
	for field_name in RunState.TURN_TRANSACTION_SCALAR_FIELDS:
		run.set(field_name, snapshot.get(field_name))
	for field_name in RunState.TURN_TRANSACTION_COLLECTION_FIELDS:
		var incoming: Variant = snapshot.get(field_name)
		if not preserve_live_aliases \
				or (replace_travel_roots and field_name in ["current_environment", "world_map", "grand_casino_room_states"]) \
				or field_name in RunState.TURN_TRANSACTION_SHALLOW_CACHE_FIELDS \
				or field_name in RunState.TURN_TRANSACTION_APPEND_ONLY_HISTORY_FIELDS:
			run.set(field_name, incoming)
			continue
		var current: Variant = run.get(field_name)
		if field_name == "current_environment" and typeof(current) == TYPE_DICTIONARY and typeof(incoming) == TYPE_DICTIONARY:
			_publish_environment_dictionary_in_place(current as Dictionary, incoming as Dictionary)
			continue
		if _publish_mutable_variant_in_place(current, incoming):
			continue
		run.set(field_name, incoming.duplicate(true) if typeof(incoming) in [TYPE_DICTIONARY, TYPE_ARRAY] else incoming)
	var town_record: Dictionary = snapshot.get("town_state_object", {}) if typeof(snapshot.get("town_state_object", {})) == TYPE_DICTIONARY else {}
	if bool(town_record.get("present", false)):
		if run.town_state == null:
			run.town_state = TownStateScript.new()
			run.town_state.bind_host_capability(run._world1_host_capability)
		var town_source: Variant = town_record.get("source", null)
		if preserve_live_aliases and typeof(town_source) == TYPE_OBJECT and is_instance_valid(town_source):
			_publish_refcounted_script_state(run.town_state, town_source as Object)
		else:
			var state_data: Dictionary = town_record.get("state", {}) if typeof(town_record.get("state", {})) == TYPE_DICTIONARY else {}
			var conditions_data: Dictionary = town_record.get("conditions", {}) if typeof(town_record.get("conditions", {})) == TYPE_DICTIONARY else {}
			run.town_state.restore(state_data, run.seed_value, conditions_data.duplicate(true) if preserve_live_aliases else conditions_data, true)
	else:
		run.town_state = null
	var numbers_record: Dictionary = snapshot.get("numbers_state_object", {}) if typeof(snapshot.get("numbers_state_object", {})) == TYPE_DICTIONARY else {}
	if bool(numbers_record.get("present", false)):
		if run.numbers_state == null:
			run.numbers_state = run._new_numbers_model()
		var numbers_source: Variant = numbers_record.get("source", null)
		if preserve_live_aliases and typeof(numbers_source) == TYPE_OBJECT and is_instance_valid(numbers_source):
			_publish_refcounted_script_state(run.numbers_state, numbers_source as Object)
		else:
			var state_data: Dictionary = numbers_record.get("state", {}) if typeof(numbers_record.get("state", {})) == TYPE_DICTIONARY else {}
			var config_data: Dictionary = numbers_record.get("config", {}) if typeof(numbers_record.get("config", {})) == TYPE_DICTIONARY else {}
			run.numbers_state.restore(state_data.duplicate(true) if preserve_live_aliases else state_data, run.seed_value, config_data.duplicate(true) if preserve_live_aliases else config_data)
	else:
		run.numbers_state = null
	run._room_presentation_publication = snapshot.get("_room_presentation_publication", null)


# Town and Numbers have fixed fields. Subclasses and metadata can add
# properties per instance, so inspect those candidates on every publish.
static var _publish_fields := {}


static func _publish_field_names(candidate: Object) -> Array[StringName]:
	var model: Script = candidate.get_script()
	var cacheable := Thread.is_main_thread() and (model == TownStateScript or model == NumbersModel) and candidate.get_meta_list().is_empty()
	if cacheable and _publish_fields.has(model):
		return _publish_fields[model]
	var names: Array[StringName] = []
	for property: Dictionary in candidate.get_property_list():
		var usage := int(property.get("usage", 0))
		if (usage & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE)) == 0:
			continue
		var field := StringName(property.get("name", ""))
		if field != &"" and field != &"script":
			names.append(field)
	if cacheable:
		names.make_read_only()
		_publish_fields[model] = names
	return names


static func _publish_refcounted_script_state(live_object: Object, candidate_object: Object) -> void:
	for field in _publish_field_names(candidate_object):
		live_object.set(field, candidate_object.get(field))


static func _publish_environment_dictionary_in_place(live_environment: Dictionary, candidate_environment: Dictionary) -> void:
	for key in live_environment.keys():
		if not candidate_environment.has(key):
			live_environment.erase(key)
	for key in candidate_environment.keys():
		var incoming: Variant = candidate_environment[key]
		if live_environment.has(key):
			var current: Variant = live_environment[key]
			if (typeof(current) in [TYPE_DICTIONARY, TYPE_ARRAY] and is_same(current, incoming)) or current == incoming:
				continue
		live_environment[key] = incoming.duplicate(true) if typeof(incoming) in [TYPE_DICTIONARY, TYPE_ARRAY] else incoming


static func _publish_mutable_variant_in_place(live_value: Variant, candidate_value: Variant) -> bool:
	if typeof(live_value) == TYPE_DICTIONARY and typeof(candidate_value) == TYPE_DICTIONARY:
		if is_same(live_value, candidate_value):
			return true
		if live_value == candidate_value:
			return true
		var live_dictionary := live_value as Dictionary
		var candidate_dictionary := candidate_value as Dictionary
		for key in live_dictionary.keys():
			if not candidate_dictionary.has(key): live_dictionary.erase(key)
		for key in candidate_dictionary.keys():
			var incoming: Variant = candidate_dictionary[key]
			if live_dictionary.has(key) and _publish_mutable_variant_in_place(live_dictionary[key], incoming):
				continue
			live_dictionary[key] = incoming.duplicate(true) if typeof(incoming) in [TYPE_DICTIONARY, TYPE_ARRAY] else incoming
		return true
	if typeof(live_value) == TYPE_ARRAY and typeof(candidate_value) == TYPE_ARRAY:
		if is_same(live_value, candidate_value):
			return true
		if live_value == candidate_value:
			return true
		var live_array := live_value as Array
		var candidate_array := candidate_value as Array
		while live_array.size() > candidate_array.size(): live_array.pop_back()
		for index in range(candidate_array.size()):
			var incoming: Variant = candidate_array[index]
			if index < live_array.size():
				if _publish_mutable_variant_in_place(live_array[index], incoming): continue
				live_array[index] = incoming.duplicate(true) if typeof(incoming) in [TYPE_DICTIONARY, TYPE_ARRAY] else incoming
			else:
				live_array.append(incoming.duplicate(true) if typeof(incoming) in [TYPE_DICTIONARY, TYPE_ARRAY] else incoming)
		return true
	return false
