extends RefCounted

const EnvironmentInstanceScript := preload("res://scripts/core/rooms/environment_instance.gd")
const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")
const EnvironmentObjectManifestScript := preload("res://scripts/core/rooms/environment_object_manifest.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/rooms/environment_slot_binder.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const MAX_AUTHORITY_GAME_INPUT_BYTES := 64 * 1024

var _environment: Dictionary
var _proof: Dictionary
var _authority_game_inputs: Dictionary = {}
var _proof_reuse_safe := false
var _room_check_pending := false
var _surface_input: Variant
var _turn_room_bytes := PackedByteArray()
var _tracks_phase := false
var _empty_flush_definition_bytes := PackedByteArray()
var _empty_flush_input_bytes := PackedByteArray()
var _empty_flush_boundary := -1
var _empty_flush_result: Dictionary = {}


func retain_verified_empty_flush(definition: Dictionary, boundary: int, result: Dictionary) -> void:
	_empty_flush_result = {}
	# Retain a candidate locally. Reading or transferring it requires the full
	# room reference check in matches_environment or publish_resolved_event_membership.
	if not _proof_reuse_safe or not bool(result.get("ok", false)): return
	var state := _dict(_environment.get("scenario_sequence_state", {}))
	if str(state.get("status", "")) == "cleaned" \
			or typeof(state.get("fact_queue")) != TYPE_ARRAY \
			or not (state["fact_queue"] as Array).is_empty(): return
	var next_empty := ScenarioSequenceRuntimeScript.flush_facts(state, definition, boundary, true)
	if not bool(next_empty.get("ok", false)) or not is_same(next_empty.get("state"), state) \
			or not (next_empty.get("processed", []) as Array).is_empty(): return
	var fields := {
		"state": state, "projection": _environment.get("scenario_sequence_projection", {}),
		"layout_authority": _environment.get("scenario_layout_authority", {}),
		"layout_authority_digest": _environment.get("scenario_layout_authority_digest", ""),
		"layout_audit": _environment.get("scenario_layout_audit", {}),
		"renderer_snapshot": _environment.get("scenario_render_snapshot", {}),
	}
	var offered: Dictionary = {}
	for key in fields: offered[key] = result.get(key)
	if var_to_bytes(fields) != var_to_bytes(offered): return
	var definition_bytes := var_to_bytes(definition)
	if definition_bytes.size() > 256 * 1024: return
	_empty_flush_definition_bytes = definition_bytes
	_empty_flush_input_bytes = PackedByteArray()
	_empty_flush_boundary = boundary
	_empty_flush_result = {"ok": true, "unchanged": true, "processed": [], "errors": [],
		"state": fields["state"], "projection": fields["projection"],
		"layout_authority": fields["layout_authority"], "layout_authority_digest": fields["layout_authority_digest"],
		"layout_audit": fields["layout_audit"], "renderer_snapshot": fields["renderer_snapshot"], "warnings": []}


# The publication owns a frozen room. Most turns advance before a second
# flush, so serialize it only for reuse or transfer to a different room.
func _prepare_empty_flush_inputs() -> bool:
	if _empty_flush_result.is_empty(): return false
	if not _empty_flush_input_bytes.is_empty(): return true
	var inputs := _empty_flush_inputs(_environment)
	if _empty_flush_definition_bytes.size() + inputs.size() > 256 * 1024:
		_empty_flush_result = {}
		_empty_flush_definition_bytes = PackedByteArray()
		return false
	_empty_flush_input_bytes = inputs
	return true


func repeat_verified_empty_flush(environment: Dictionary, definition: Dictionary, boundary: int) -> Dictionary:
	if _empty_flush_result.is_empty() or boundary != _empty_flush_boundary \
			or var_to_bytes(definition) != _empty_flush_definition_bytes \
			or not matches_environment(environment) \
			or not _prepare_empty_flush_inputs() \
			or _empty_flush_inputs(environment) != _empty_flush_input_bytes: return {}
	return _empty_flush_result.duplicate(true)


static func _empty_flush_inputs(environment: Dictionary) -> PackedByteArray:
	var inputs := environment.duplicate(false)
	# None is read by Runtime's empty batch or Engine's scenario projection/materialization.
	for key in ["game_states", "layout", "object_manifest", "object_manifest_digest", "object_manifest_revision", "resolved_event_ids"]:
		inputs.erase(key)
	return var_to_bytes(inputs)


func _init(environment: Dictionary, proof: Dictionary, defer_reuse_proof: bool = false) -> void:
	# Borrow live machine buffers without granting write access.
	var shell := environment.duplicate(false)
	shell.erase("game_states")
	var layers: Variant = shell.get("layer_states")
	if layers is Dictionary and not layers.is_empty() and Thread.is_main_thread() \
			and not OS.has_feature("web") and OS.get_processor_count() > 2:
		# Keep the key in order. Both copies read the live room and finish
		# before any part of this publication can be reused.
		shell["layer_states"] = {}
		var pending: Array[Dictionary] = []
		var task := WorkerThreadPool.add_task(func(): pending.append(layers.duplicate(true)), true)
		_environment = shell.duplicate(true)
		_proof = proof.duplicate(true)
		WorkerThreadPool.wait_for_task_completion(task)
		_environment["layer_states"] = layers.duplicate(true) if pending.is_empty() else pending[0]
	else:
		_environment = shell.duplicate(true)
		_proof = proof.duplicate(true)
	if not defer_reuse_proof:
		capture_live_reuse_proof(environment)


func capture_live_reuse_proof(environment: Dictionary) -> void:
	var game_inputs := _game_authority_input_view(environment)
	_proof_reuse_safe = not _has_opaque_reference(game_inputs) \
			and var_to_bytes(game_inputs).size() <= MAX_AUTHORITY_GAME_INPUT_BYTES
	if _proof_reuse_safe:
		_authority_game_inputs = game_inputs.duplicate(true)
	if not environment.is_empty() and _proof_reuse_safe:
		var surface := EnvironmentPlacementScript.surface_map(environment)
		# Only frozen placement maps have a revision key. Check other maps directly.
		var key: Variant = EnvironmentPlacementScript.surface_memo_key(surface, {})
		if key is Array:
			_proof_reuse_safe = not PureValueMemo.get_value(&"room_surface_opaque", key, _has_opaque_reference.bind(surface))
		else:
			_proof_reuse_safe = not _has_opaque_reference(surface)
		_surface_input = surface
	_room_check_pending = _proof_reuse_safe and not _environment.is_empty()


func _can_reuse_proof() -> bool:
	# A table turn may replace this publication without reusing its proof.
	# Check the private snapshot once, before its first reuse.
	if _room_check_pending:
		_proof_reuse_safe = not _has_opaque_reference(_environment)
		_room_check_pending = false
	return _proof_reuse_safe


func snapshot() -> Dictionary:
	# The interaction catalog uses the verified projection. Placement still
	# needs the fallback scenario ID and the manifest checks the renderer.
	var source := _environment.duplicate(false)
	if _proof.get("ok", false):
		# Doors use layer_transitions. The other floors' saved rooms stay private.
		source.erase("layer_states")
		source.erase("scenario_semantic_inventory")
		# The catalog joins against the verified bindings in the proof.
		# Keep cabinet configuration for the placement lookup.
		source.erase("scenario_sequence_base_layout_object_rects")
		source.erase("semantic_anchors")
		source.erase("semantic_zones")
		if source.get("layout") is Dictionary:
			var layout: Dictionary = source.layout.duplicate(false)
			layout.erase("slot_bindings")
			layout.erase("object_rects")
			source.layout = layout
		if source.get("scenario_sequence_state") is Dictionary:
			var state: Dictionary = source.scenario_sequence_state
			source.scenario_sequence_state = {"scenario_id": state.get("scenario_id", "")}
		if source.get("scenario_render_snapshot") is Dictionary:
			var renderer: Dictionary = source.scenario_render_snapshot.duplicate(false)
			renderer.erase("layout_authority")
			renderer.erase("interaction_overlays")
			source.scenario_render_snapshot = renderer
	var environment := source.duplicate(true)
	var projection := _dict(environment.get("scenario_sequence_projection", {}))
	return {
		"environment": environment,
		"proof": _proof.duplicate(true),
		"finalized": {
			"ok": true,
			"inactive": projection.is_empty(),
			"records": _presentation_base_records(environment),
			"projection": projection,
			"layout_authority": _dict(environment.get("scenario_layout_authority", {})),
			"layout_authority_digest": str(environment.get("scenario_layout_authority_digest", "")),
			"layout_audit": _dict(environment.get("scenario_layout_audit", {})),
			"errors": [],
		},
	}


func _presentation_base_records(environment: Dictionary) -> Array:
	# Warm seals that still contain the host retain it until strict coverage has been checked.
	var authority := _dict(environment.get("scenario_layout_authority", {}))
	var resolved := _array(environment.get("resolved_event_ids", []))
	var records: Array = []
	for value in _array(environment.get("scenario_layout_base_records", [])):
		var record := _dict(value)
		var identity := "%s::%s" % [str(record.get("owner_namespace", "")), str(record.get("stable_object_id", ""))]
		var object_id := str(record.get("object_id", ""))
		var retired_ordinary_event := str(record.get("object_type", "")) == "event" \
				and str(record.get("slot_family", record.get("manifest_family", ""))) == "event" \
				and str(record.get("owner_namespace", "")) != "scenario" \
				and resolved.has(str(record.get("source_id", object_id.trim_prefix("event:"))))
		if retired_ordinary_event and not authority.is_empty() and not authority.has(identity):
			continue
		records.append(record)
	return records


func matches_environment(environment: Dictionary) -> bool:
	# Used only at a causal mutation boundary, never by a catalog getter.
	return _matches_inputs(environment, _environment)


func _matches_inputs(environment: Dictionary, expected: Dictionary) -> bool:
	var shell := environment.duplicate(false)
	shell.erase("game_states")
	return shell == expected and _can_reuse_proof() \
			and _game_authority_input_view(environment) == _authority_game_inputs


# A repeated publish must also account for the authored placement surface,
# which can change independently of the live room during a layout edit.
func can_republish(environment: Dictionary) -> bool:
	return has_live_proof(environment) \
		and _matches_surface(EnvironmentPlacementScript.surface_map(environment))


# Placement freezes the published map, including its nested slots. After
# an editor change a different map may still describe this exact room.
func _matches_surface(surface: Dictionary) -> bool:
	return _surface_input != null and (is_same(surface, _surface_input) or var_to_bytes(surface) == var_to_bytes(_surface_input))


func has_live_proof(environment: Dictionary) -> bool:
	return bool(_proof.get("ok", false)) and matches_environment(environment)


func _slot_revision_advanced(environment: Dictionary) -> bool:
	# Opening Slots adds the foreground game and the first scheduler revision.
	# Carry those scalars forward only for the same installed cabinet.
	var revision: Variant = environment.get("environment_runtime_revision")
	var prior: Variant = _environment.get("environment_runtime_revision", 0)
	return revision is int and prior is int and int(revision) > int(prior) \
			and environment.get("active_game_id") == "slot" \
			and (not _environment.has("active_game_id") or _environment["active_game_id"] == "slot") \
			and bool(_dict(_authority_game_inputs.get("slot")).get("installed", false))


# Changing the bet can advance the cabinet clock without taking a turn.
# Verify every other room input, including the placement surface and hooks.
func _matches_slot_controls(environment: Dictionary) -> bool:
	if not _slot_revision_advanced(environment):
		return false
	var expected := _environment.duplicate(false)
	expected["active_game_id"] = "slot"
	expected["environment_runtime_revision"] = environment["environment_runtime_revision"]
	return _matches_inputs(environment, expected) \
			and _matches_surface(EnvironmentPlacementScript.surface_map(environment))


func proof_for_live_environment(environment: Dictionary) -> Dictionary:
	if not bool(_proof.get("ok", false)) or not (matches_environment(environment) or _matches_slot_controls(environment)):
		return {}
	return _proof.duplicate(true)


# The counters have already been checked as integers. Keep their keys
# in place so the comparison still covers the order and type of every field.
static func _turn_room_inputs(room: Dictionary, phase_write: bool) -> PackedByteArray:
	var stable := room.duplicate(false)
	stable["turns"] = 0
	if phase_write:
		var state := _dict(stable["scenario_state"]).duplicate(false)
		state["phase_action_counter"] = 0
		stable["scenario_state"] = state
		stable["scenario_phase_action_counter"] = 0
	# Paid Slot turns can advance the cabinet clock and both phase counters.
	# Only normalize an integer revision after the full room comparison.
	if stable.get("environment_runtime_revision") is int:
		stable["environment_runtime_revision"] = 0
	return var_to_bytes(stable)


func advanced_turn_counter(environment: Dictionary, previous: int, next: int, phase_write: bool = false) -> RefCounted:
	# Match every unrelated field against the accepted publication.
	if previous < 0 or next <= previous \
			or typeof(_environment.get("turns")) != TYPE_INT \
			or typeof(environment.get("turns")) != TYPE_INT \
			or _environment.get("turns") != previous or environment.get("turns") != next:
		return null
	var shell := environment.duplicate(false)
	shell.erase("game_states")
	var expected := _environment.duplicate(false)
	expected["turns"] = next
	var slot_write := _slot_revision_advanced(environment)
	if phase_write:
		var counter: Variant = _environment.get("scenario_phase_action_counter")
		var state := _dict(_environment.get("scenario_state"))
		if not counter is int or counter < 0 or not is_same(state.get("phase_action_counter"), counter) \
				or not shell.get("scenario_phase_action_counter") is int \
				or not _dict(shell.get("scenario_state")).get("phase_action_counter") is int:
			return null
		var updated := state.duplicate(false)
		updated["phase_action_counter"] = counter + (next - previous)
		expected["scenario_state"] = updated
		expected["scenario_phase_action_counter"] = updated["phase_action_counter"]
	if slot_write:
		expected["active_game_id"] = "slot"
		expected["environment_runtime_revision"] = environment["environment_runtime_revision"]
	var game_inputs := _game_authority_input_view(environment)
	if not _can_reuse_proof() or shell != expected or game_inputs != _authority_game_inputs:
		return null
	var turn_bytes := PackedByteArray()
	if slot_write or phase_write:
		if not bool(_proof.get("ok", false)):
			return null
		# On a cold desktop turn the two encodings are independent. Only
		# the private publication goes to the worker. Join before reuse.
		var pending: Array[PackedByteArray] = []
		var task := -1
		if phase_write == _tracks_phase and not _turn_room_bytes.is_empty():
			turn_bytes = _turn_room_bytes
		elif Thread.is_main_thread() and not OS.has_feature("web") and OS.get_processor_count() > 2:
			task = WorkerThreadPool.add_task(func(): pending.append(_turn_room_inputs(expected, phase_write)), true)
		var live_bytes := _turn_room_inputs(shell, phase_write)
		if task >= 0:
			WorkerThreadPool.wait_for_task_completion(task)
			if not pending.is_empty():
				turn_bytes = pending[0]
		if turn_bytes.is_empty():
			turn_bytes = _turn_room_inputs(expected, phase_write)
		if live_bytes != turn_bytes \
				or var_to_bytes(game_inputs) != var_to_bytes(_authority_game_inputs) \
				or not _matches_surface(EnvironmentPlacementScript.surface_map(environment)):
			return null
	# Private roots can share immutable child graphs. Every public snapshot and proof is detached.
	var publication: RefCounted = get_script().new({}, {})
	publication._environment = expected
	publication._proof = _proof
	publication._authority_game_inputs = _authority_game_inputs
	publication._proof_reuse_safe = _proof_reuse_safe
	# Retain at most one encoded room across consecutive turns.
	if turn_bytes.size() <= 256 * 1024:
		publication._turn_room_bytes = turn_bytes
		publication._tracks_phase = phase_write
	publication._surface_input = _surface_input
	return publication


func with_drained_transitions(environment: Dictionary, state_fingerprint_key: String) -> RefCounted:
	if not _can_reuse_proof() or not bool(_proof.get("ok", false)):
		return null
	var adopted_state := _dict(environment.get("scenario_sequence_state"))
	var adopted_projection := _dict(environment.get("scenario_sequence_projection"))
	var adopted_renderer := _dict(environment.get("scenario_render_snapshot"))
	var delivery := _array(adopted_state.get("transition_delivery_receipts"))
	var stages := _array(adopted_state.get("active_stages"))
	var public_stages := _array(adopted_projection.get("active_stages"))
	var rendered_stages := _array(adopted_renderer.get("active_stages"))
	var pending_count: Variant = adopted_projection.get("pending_transition_count")
	var state_fingerprint: Variant = environment.get(state_fingerprint_key)
	if typeof(state_fingerprint) != TYPE_STRING or not typeof(pending_count) in [TYPE_INT, TYPE_FLOAT] \
			or pending_count != 0 or _has_opaque_reference([delivery, stages, public_stages, rendered_stages]):
		return null
	var expected := _environment.duplicate(false)
	var state := _dict(expected.get("scenario_sequence_state")).duplicate(false)
	var semantic := _dict(state.get("semantic_state")).duplicate(false)
	semantic["transition_queue"] = []
	state["semantic_state"] = semantic
	state["transition_delivery_receipts"] = delivery.duplicate(true)
	state["active_stages"] = stages.duplicate(true)
	# Keep the live order while taking every unchanged value from the detached, accepted state.
	if adopted_state.size() != state.size():
		return null
	var ordered_state := adopted_state.duplicate(false)
	for key in ordered_state:
		if not state.has(key):
			return null
		ordered_state[key] = state[key]
	expected["scenario_sequence_state"] = ordered_state
	expected[state_fingerprint_key] = state_fingerprint
	var projection := _dict(expected.get("scenario_sequence_projection")).duplicate(false)
	projection["pending_transition_count"] = pending_count
	projection["active_stages"] = public_stages.duplicate(true)
	expected["scenario_sequence_projection"] = projection
	var render_snapshot := _dict(expected.get("scenario_render_snapshot")).duplicate(false)
	render_snapshot["active_stages"] = rendered_stages.duplicate(true)
	expected["scenario_render_snapshot"] = render_snapshot
	var shell := environment.duplicate(false)
	shell.erase("game_states")
	var game_inputs := _game_authority_input_view(environment)
	if shell != expected or game_inputs != _authority_game_inputs:
		return null
	# Encode the detached publication alongside the live room on desktop.
	var pending: Array[PackedByteArray] = []
	var task := -1
	if Thread.is_main_thread() and not OS.has_feature("web") and OS.get_processor_count() > 2:
		task = WorkerThreadPool.add_task(func(): pending.append(var_to_bytes(expected)), true)
	var live_bytes := var_to_bytes(shell)
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
	var expected_bytes := var_to_bytes(expected) if pending.is_empty() else pending[0]
	if live_bytes != expected_bytes \
			or var_to_bytes(game_inputs) != var_to_bytes(_authority_game_inputs) \
			or not _matches_surface(EnvironmentPlacementScript.surface_map(environment)):
		return null
	var publication: RefCounted = get_script().new({}, {}, true)
	publication._environment = expected
	publication._proof = _proof
	publication._authority_game_inputs = _authority_game_inputs
	publication._proof_reuse_safe = true
	publication._surface_input = _surface_input
	return publication


func publish_resolved_event_membership(environment: Dictionary, event_id: String, next_archetype_additions: Array = []) -> RefCounted:
	if not _can_reuse_proof() or not bool(_proof.get("ok", false)) or event_id.is_empty(): return null
	# Construct the only supported transition from PRIVATE immutable input.
	var input := _environment.duplicate(false)
	var resolved := _array(_environment.get("resolved_event_ids", [])).duplicate(true)
	if not resolved.has(event_id): resolved.append(event_id)
	input["resolved_event_ids"] = resolved
	# Reconstruct the bounded append from owned prior input.
	if not next_archetype_additions.is_empty():
		if next_archetype_additions.size() > 16 or typeof(input.get("next_archetypes", [])) != TYPE_ARRAY: return null
		var next := _array(input.get("next_archetypes", [])).duplicate(true)
		for value in next_archetype_additions:
			if typeof(value) != TYPE_STRING: return null
			var id := str(value).strip_edges()
			if not id.is_empty() and not next.has(id): next.append(id)
		input["next_archetypes"] = next
	# Build on private data. Check the live room once at the point of publication.
	var expected_bytes := var_to_bytes(input)
	if expected_bytes.is_empty(): return null
	var surface := EnvironmentPlacementScript.surface_map(environment)
	if not _matches_surface(surface): return null
	var game_inputs := _authority_game_inputs
	var candidate := input.duplicate(false)
	var machines: Dictionary = {}
	for id in game_inputs:
		var game := _dict(game_inputs[id])
		if bool(game.get("installed", false)):
			machines[id] = {"environment_hooks": game.get("environment_hooks", []), "scalper_present": game.get("scalper_present", false)}
	candidate["game_states"] = machines
	var resolved_ids := {}
	var prior_ids := EnvironmentObjectManifestScript.physical_ids(input.get("object_manifest"), event_id, resolved_ids)
	var entries := EnvironmentInstanceScript._physical_manifest_layout_entries(candidate, surface)
	var canonical := EnvironmentObjectManifestScript.reconcile(candidate, entries, surface, _dict(candidate.get("object_manifest", {})))
	candidate["object_manifest"] = canonical
	candidate["object_manifest_digest"] = str(canonical.get("digest", ""))
	candidate["object_manifest_revision"] = maxi(0, int(canonical.get("revision", 0)))
	var live_ids := EnvironmentObjectManifestScript.physical_ids(canonical)
	for id in live_ids:
		if not prior_ids.has(id): return null
	EnvironmentSlotBinderScript.release_event_bindings(candidate, resolved_ids, live_ids)
	var released_surface := EnvironmentPlacementScript.surface_map(candidate)
	var released_entries := EnvironmentInstanceScript._physical_manifest_layout_entries(candidate, released_surface)
	if released_surface != surface or released_entries != entries: return null
	var manifest_errors := EnvironmentObjectManifestScript.validate(canonical)
	manifest_errors.append_array(EnvironmentInstanceScript.ticket_redemption_manifest_errors(candidate))
	if not manifest_errors.is_empty() or _array(canonical.get("rows", [])).is_empty(): return null
	var proof := _authenticated_event_removal_proof(candidate, event_id, game_inputs, surface)
	if not bool(proof.get("ok", false)): return null
	# Such rooms use the established path until that separate compiler owns it.
	for value in _array(canonical.get("rows", [])):
		var row := _dict(value)
		if str(row.get("source_kind", "")) == "scenario_projection":
			var id := str(row.get("presentation_object_id", row.get("object_id", row.get("instance_object_id", ""))))
			if _dict(_dict(candidate.get("layout", {})).get("slot_bindings", {})).has(id): return null
	candidate.erase("game_states")
	var shell := environment.duplicate(false)
	shell.erase("game_states")
	if var_to_bytes(shell) != expected_bytes \
			or var_to_bytes(_game_authority_input_view(environment)) != var_to_bytes(_authority_game_inputs) \
			or not _matches_surface(EnvironmentPlacementScript.surface_map(environment)): return null
	var publication: RefCounted = get_script().new({}, {})
	publication._environment = candidate
	publication._proof = proof
	publication._authority_game_inputs = game_inputs
	publication._proof_reuse_safe = true
	publication._surface_input = _surface_input
	# Resolving an event touches only fields excluded by _empty_flush_inputs.
	# If next_archetypes could change, capture the original inputs before transfer.
	if not _empty_flush_result.is_empty() and (next_archetype_additions.is_empty() or _prepare_empty_flush_inputs()):
		publication._empty_flush_definition_bytes = _empty_flush_definition_bytes
		publication._empty_flush_input_bytes = _empty_flush_input_bytes
		publication._empty_flush_boundary = _empty_flush_boundary
		publication._empty_flush_result = _empty_flush_result
	for key in ["object_manifest", "object_manifest_digest", "object_manifest_revision", "layout"]:
		var value: Variant = candidate.get(key)
		if key == "layout" and var_to_bytes(value) == var_to_bytes(environment.get(key)): continue
		# Live state never receives a mutable alias to a private generation.
		environment[key] = value.duplicate(true) if typeof(value) == TYPE_DICTIONARY else value
	return publication


func _authenticated_event_removal_proof(candidate: Dictionary, event_id: String, game_inputs: Dictionary, surface: Dictionary) -> Dictionary:
	if not bool(_proof.get("ok", false)) or var_to_bytes(game_inputs) != var_to_bytes(_authority_game_inputs): return {}
	if not _matches_surface(surface): return {}
	var old_manifest := _dict(_environment.get("object_manifest", {}))
	var new_manifest := _dict(candidate.get("object_manifest", {}))
	var old_by_id: Dictionary = {}
	for value in _array(old_manifest.get("rows", [])):
		var row := _dict(value)
		old_by_id[str(row.get("instance_object_id", ""))] = row
	var base_rows: Array = []
	var scenario_rows: Array = []
	var retained_ids: Dictionary = {}
	for value in _array(new_manifest.get("rows", [])):
		var row := _dict(value)
		var id := str(row.get("instance_object_id", ""))
		if not old_by_id.has(id): return {}
		retained_ids[id] = true
		var old := _dict(old_by_id[id])
		for key in ["instance_object_id", "presentation_object_id", "object_id", "source_kind", "family", "physical", "active", "placement_class", "exact_slot_id", "required", "object_type", "spot_field"]:
			if var_to_bytes(old.get(key)) != var_to_bytes(row.get(key)): return {}
		if str(row.get("source_kind", "")) == "scenario_projection": scenario_rows.append(row)
		else: base_rows.append(row)
	for id in old_by_id:
		var row := _dict(old_by_id[id])
		if retained_ids.has(id) or not bool(row.get("active", true)) or not bool(row.get("physical", true)): continue
		if str(row.get("family", "")) != "event" or str(row.get("source_id", "")).strip_edges() != event_id: return {}
	var layout := _dict(candidate.get("layout", {}))
	var base := _dict(_proof.get("layout_authority", {})).duplicate(false)
	base["slot_bindings"] = _dict(layout.get("slot_bindings", {}))
	base["object_rects"] = _dict(layout.get("object_rects", {}))
	base["overflow_ids"] = _array(layout.get("slot_overflow_ids", []))
	base["binding_digest"] = str(layout.get("slot_binding_digest", ""))
	var errors := _manifest_layout_correlation_errors(base_rows, _dict(base.get("slot_bindings", {})))
	errors.append_array(_manifest_layout_correlation_errors(scenario_rows, _dict(candidate.get("scenario_layout_authority", {}))))
	return {"ok":true,"layout_authority":base,"errors":[]} if errors.is_empty() else {}


static func _game_authority_input_view(environment: Dictionary) -> Dictionary:
	var result := {}
	var states := _dict(environment.get("game_states", {}))
	for game_id in JsonCoerceScript._string_array(environment.get("game_ids", [])):
		var machine := _dict(states.get(game_id, {}))
		result[game_id] = {
			"installed": not machine.is_empty(),
			"environment_hooks": _array(machine.get("environment_hooks", [])),
			"scalper_present": bool(machine.get("scalper_present", false)),
		}
	return result


# Most room snapshots contain just string keys and scalar data. Walk containers
# only, leaving unusual values and deeply nested input to the codec.
static func _has_only_plain_values(value: Variant, depth: int = 0) -> bool:
	if depth > 12:
		return false
	if value is Dictionary:
		if value.is_typed():
			return false
		for key in value:
			if typeof(key) != TYPE_STRING:
				return false
		value = value.values()
	elif not value is Array or value.get_typed_builtin() == TYPE_OBJECT:
		return false
	for item in value:
		var kind := typeof(item)
		# Variant types through TYPE_STRING are nil, bool, int, float and String.
		if kind > TYPE_STRING:
			if not _has_only_plain_values(item, depth + 1):
				return false
		elif kind == TYPE_FLOAT and not is_finite(item):
			return false
	return true


static func _has_opaque_reference(value: Variant) -> bool:
	if _has_only_plain_values(value):
		return false
	# Value encoding cannot recover object or callable identity.
	var bytes := var_to_bytes(value)
	return bytes.is_empty() or bytes_to_var(bytes) != value


static func validate(environment: Dictionary, require_renderer_proofs: bool = true) -> Dictionary:
	return validate_in_steps.call(environment, require_renderer_proofs, Signal())


static func validate_in_steps(environment: Dictionary, require_renderer_proofs: bool, frame_boundary: Signal) -> Dictionary:
	var errors: Array = []
	var manifest := _dict(environment.get("object_manifest", {}))
	var manifest_rows := _array(manifest.get("rows", []))
	if manifest_rows.is_empty():
		errors.append("Object manifest is missing.")
	# Share the authored surface for this validation. Match the
	# layout generator's inputs so the binder can reuse its verified result.
	var surface := EnvironmentPlacementScript.surface_map(environment)
	var context := {"surface_map": surface, "slot_map_digest": EnvironmentSlotBinderScript.slot_map_digest(surface)}
	if not frame_boundary.is_null(): await frame_boundary
	errors.append_array(EnvironmentInstanceScript.object_manifest_errors(environment, context))
	if not frame_boundary.is_null(): await frame_boundary
	var layout_authority := EnvironmentSlotBinderScript.validate_base_layout_authority(environment, [], false, context)
	if not bool(layout_authority.get("ok", false)):
		errors.append_array(_array(layout_authority.get("errors", [])))
		if _array(layout_authority.get("errors", [])).is_empty():
			errors.append("Object slot authority is invalid.")
		return {"ok": false, "layout_authority": {}, "errors": errors}
	if not frame_boundary.is_null(): await frame_boundary
	var base_rows: Array = []
	var scenario_rows: Array = []
	for row_value in manifest_rows:
		var row := _dict(row_value)
		if str(row.get("source_kind", "")) == "scenario_projection":
			scenario_rows.append(row)
		else:
			base_rows.append(row)
	errors.append_array(_manifest_layout_correlation_errors(
		base_rows,
		_dict(layout_authority.get("slot_bindings", {}))
	))
	if not scenario_rows.is_empty():
		var scenario_authority_result := _validated_manifest_scenario_authority(environment, require_renderer_proofs)
		errors.append_array(_array(scenario_authority_result.get("errors", [])))
		if bool(scenario_authority_result.get("ok", false)):
			errors.append_array(_manifest_layout_correlation_errors(
				scenario_rows,
				_dict(scenario_authority_result.get("authority", {}))
			))
	return {
		"ok": errors.is_empty(),
		"layout_authority": layout_authority if errors.is_empty() else {},
		"errors": errors,
	}


static func _validated_manifest_scenario_authority(environment: Dictionary, require_renderer_proofs: bool = true) -> Dictionary:
	var errors: Array = []
	var authority := _dict(environment.get("scenario_layout_authority", {}))
	var digest := str(environment.get("scenario_layout_authority_digest", ""))
	var audit := _dict(environment.get("scenario_layout_audit", {}))
	var snapshot := _dict(environment.get("scenario_render_snapshot", {}))
	var projection_semantic := _dict(_dict(environment.get("scenario_sequence_projection", {})).get("semantic_state", {}))
	if authority.is_empty():
		errors.append("Scenario manifest rows have no sealed scenario layout authority.")
	elif digest.length() != 64 or EnvironmentSlotBinderScript.layout_records_digest(authority) != digest:
		errors.append("Scenario manifest layout authority digest is invalid.")
	if require_renderer_proofs and (not bool(audit.get("valid", false)) or str(audit.get("authority_digest", "")) != digest):
		errors.append("Scenario manifest layout audit does not match its sealed authority.")
	if require_renderer_proofs and (not bool(snapshot.get("ok", false)) or str(snapshot.get("layout_authority_digest", "")) != digest):
		errors.append("Scenario manifest renderer snapshot does not match its sealed authority.")
	if require_renderer_proofs and str(projection_semantic.get("layout_authority_digest", "")) != digest:
		errors.append("Scenario manifest semantic projection does not match its sealed authority.")
	return {
		"ok": errors.is_empty(),
		"authority": authority,
		"errors": errors,
	}


static func _manifest_layout_correlation_errors(manifest_rows: Array, bindings: Dictionary) -> Array:
	var errors: Array = []
	for row_value in manifest_rows:
		var row := _dict(row_value)
		if row.is_empty() or not bool(row.get("active", true)) or not bool(row.get("physical", true)):
			continue
		var instance_id := str(row.get("instance_object_id", "")).strip_edges()
		var presentation_id := str(row.get("presentation_object_id", row.get("object_id", instance_id))).strip_edges()
		var binding_id := presentation_id if bindings.has(presentation_id) else instance_id if bindings.has(instance_id) else ""
		var binding := _dict(bindings.get(binding_id, {}))
		if binding.is_empty():
			errors.append("Manifest object %s has no authenticated slot binding." % presentation_id)
			continue
		var family := str(row.get("family", ""))
		if str(binding.get("slot_family", "")) != family:
			errors.append("Manifest object %s crosses slot families." % presentation_id)
		if family != "exit" and str(binding.get("placement_class", "")) != str(row.get("placement_class", "")):
			errors.append("Manifest object %s changes placement class in its slot binding." % presentation_id)
		var exact_slot_id := str(row.get("exact_slot_id", "")).strip_edges()
		if family in ["fixed", "exit"] and not exact_slot_id.is_empty() \
				and str(binding.get("slot_id", "")) != exact_slot_id:
			errors.append("Manifest object %s is not bound to its exact authored slot." % presentation_id)
	return errors


static func _dict(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _array(value: Variant) -> Array:
	return value as Array if typeof(value) == TYPE_ARRAY else []
