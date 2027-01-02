class_name EnvironmentObjectManifest
extends RefCounted

const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/rooms/environment_placement.gd")

# Durable physical inventory for one generated environment/layer.
enum SequencePresentation { INACTIVE, WITHOUT_SNAPSHOT, WITH_SNAPSHOT }

const SCHEMA_VERSION := 1
const FAMILIES := ["fixed", "event", "scenario", "exit"]
const MAX_ROWS := 512
const ENTRY_SOURCE_FIELDS := {
	"game": "game_ids",
	"event": "event_ids",
	"item": "item_offers",
	"service": "service_ids",
	"lender": "lender_hooks",
	"shopkeeper": "object_fixtures",
	"travel": "travel_hooks+next_archetypes",
	"environment_layer": "layer_transitions",
	"casino_fixture": "local_narrative_flags.casino_fixtures",
	"game_hook": "game_states.environment_hooks",
	"home_container": "home_containers",
	"home_storage": "home_profile",
	"home_tenure": "home_profile",
	"home_sleep": "home_profile",
	"home_console": "home_profile",
	"numbers": "numbers_state",
	"numbers_silas": "numbers_state",
}

const MEMO_MAX_ENTRIES := 48
const MEMO_MAX_INPUT_BYTES := 64 * 1024
static var _verified_manifests: Dictionary = {}
static var _last_verified: Dictionary = {}
static var _fingerprints: Dictionary = {}


static func reconcile(environment: Dictionary, active_entries: Array, surface_map: Dictionary, existing_value: Variant = {}) -> Dictionary:
	# Distinguish an absent envelope from an authenticated empty inventory.
	var fresh_projection := typeof(existing_value) != TYPE_DICTIONARY or (existing_value as Dictionary).is_empty()
	var source_digest := _source_digest(environment, active_entries, surface_map)
	# A matching normalized inventory already has canonical field order and
	# integer ordinals. Still detach it and compare against current sources.
	if not fresh_projection and existing_value.get("schema_version") is int:
		# A different source can neither retain scenario rows nor reuse the
		# old manifest. Only its integer revision survives the rebuild.
		var prior_source: Variant = existing_value.get("source_digest")
		if prior_source is String and prior_source != source_digest and existing_value.get("revision") is int:
			return _reconcile(environment, active_entries, surface_map, existing_value, source_digest, false, false)
		if _already_normalized(existing_value):
			return _reconcile(environment, active_entries, surface_map, existing_value.duplicate(true), source_digest, false, true)
	var rejected_rows: Array = []
	var existing := normalize_persisted(existing_value, rejected_rows)
	var valid := rejected_rows.is_empty() and _validate(existing, true).is_empty()
	return _reconcile(environment, active_entries, surface_map, existing, source_digest, fresh_projection, valid)


static func _already_normalized(manifest: Dictionary) -> bool:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return false
	if manifest.size() == 8 and _last_verified == manifest and _has_plain_metadata(manifest.rows):
		# Equality ignores key order and container types. Check the shape
		# normalize_persisted writes before copying the current rows as-is.
		var rows: Array = manifest.rows
		if not rows.is_typed() and not rows.is_empty():
			var fields := _normalize_row(rows[0]).keys()
			for row: Dictionary in rows:
				if row.is_typed() or row.action_ids.is_typed() or row.keys() != fields:
					return false
			return true
	var key := _memo_key(manifest)
	var verified: Variant = _verified_manifests.get(key) if not key.is_empty() else null
	return verified != null and verified.normalized and verified.input == manifest


static func _inventory_rows(
		environment_id: String,
		active_entries: Array,
		surface_map: Dictionary,
		scenario_owned: Dictionary,
		omit_saved_scenario: bool,
		scenario_rows: Array,
) -> Array:
	var declarations := _fixed_declarations(surface_map)
	var attached_action_owners: Dictionary = {}
	var declaration_by_id := {}
	for index in declarations.size():
		var declaration: Dictionary = declarations[index]
		var declaration_id := _declaration_instance_id(declaration)
		# Each alias belongs to the first declaration that mentions it.
		declaration_by_id.get_or_add(declaration_id, index)
		for field in ["presentation_object_id", "presentation_id", "object_id"]:
			var alias := str(declaration.get(field, "")).strip_edges()
			if not alias.is_empty():
				declaration_by_id.get_or_add(alias, index)
		for action_id in JsonCoerceScript._unique_string_array(declaration.get("action_ids", [])):
			if not action_id.is_empty() and action_id != declaration_id:
				attached_action_owners[action_id] = declaration_id

	var rows_by_id: Dictionary = {}
	var instance_by_presentation: Dictionary = {}
	var used_declarations: Dictionary = {}
	var family_overrides := _dict(surface_map.get("object_family_ids", {}))
	for entry_value in active_entries:
		var entry := _dict(entry_value)
		var presentation_id := str(entry.get("object_id", entry.get("presentation_object_id", ""))).strip_edges()
		if presentation_id.is_empty() or attached_action_owners.has(presentation_id):
			continue
		var declaration_index: int = declaration_by_id.get(presentation_id, -1)
		var declaration := _dict(declarations[declaration_index]) if declaration_index >= 0 else {}
		if declaration_index >= 0:
			used_declarations[declaration_index] = true
		var family := "fixed" if not declaration.is_empty() else _entry_family(entry, presentation_id, family_overrides, scenario_owned)
		# The saved envelope can carry missing presentation authority.
		if family == "scenario" and omit_saved_scenario \
				and not _row_is_runtime_projection(entry):
			continue
		var row := _row_from_entry(environment_id, entry, family, surface_map, declaration)
		_upsert_row(rows_by_id, instance_by_presentation, _finish_row(row))

	for declaration_index in range(declarations.size()):
		if used_declarations.has(declaration_index):
			continue
		var row := _row_from_declaration(_dict(declarations[declaration_index]), surface_map)
		_upsert_row(rows_by_id, instance_by_presentation, _finish_row(row))

	for scenario_row_value in scenario_rows:
		_upsert_row(rows_by_id, instance_by_presentation, _normalize_row(_dict(scenario_row_value)))

	# Each object has its final normalized row.
	var rows := rows_by_id.values()
	rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_family := FAMILIES.find(left.family)
		var right_family := FAMILIES.find(right.family)
		if left_family != right_family:
			return left_family < right_family
		return left.instance_object_id < right.instance_object_id
	)

	return rows


static func _reconcile(
		environment: Dictionary,
		active_entries: Array,
		surface_map: Dictionary,
		existing: Dictionary,
		source_digest: String,
		fresh_projection: bool,
		existing_valid: bool,
) -> Dictionary:
	var presentation := _sequence_presentation(environment)
	var scenario_owned := _scenario_owned_presentations(environment) if presentation != SequencePresentation.INACTIVE else {}
	var snapshot_present := presentation == SequencePresentation.WITH_SNAPSHOT
	var scenario_rows: Array = []
	if snapshot_present:
		scenario_rows = _scenario_rows(environment)
	elif existing_valid and str(existing.get("source_digest", "")) == source_digest:
		scenario_rows = _retained_scenario_rows(environment, existing)
	var environment_id := str(environment.get("id", ""))
	var omit_saved_scenario := not snapshot_present and not fresh_projection
	# Share only the row construction. Every envelope still has its own
	# source check, revision, digest and detached rows.
	var surface_key: Variant = EnvironmentPlacementScript.surface_memo_key(surface_map, {})
	var rows: Array
	var compare_first := existing_valid and surface_key is Array
	if surface_key is Array:
		# Live scenario rows have a fixed field order. Use the other inputs
		# to find candidates and still compare all rows, including actions.
		var lookup: Variant = null
		if snapshot_present and not scenario_rows.is_empty():
			lookup = [environment_id, active_entries, surface_key, scenario_owned, omit_saved_scenario]
		rows = PureValueMemo.get_value(&"inventory_rows",
			[environment_id, active_entries, surface_key, scenario_owned, omit_saved_scenario, scenario_rows],
			_inventory_rows.bind(environment_id, active_entries, surface_map, scenario_owned, omit_saved_scenario, scenario_rows),
			PureValueMemo.Mode.BORROW_FOR_COMPARISON if compare_first else PureValueMemo.Mode.COPY, lookup)
	else:
		rows = _inventory_rows(environment_id, active_entries, surface_map, scenario_owned, omit_saved_scenario, scenario_rows)

	if existing_valid and _manifest_matches(existing, environment, rows, source_digest):
		return existing
	# A replacement manifest owns its rows, even when the comparison borrowed them.
	if compare_first:
		rows = rows.duplicate(true)
	var revision := 1
	if int(existing.get("schema_version", 0)) == SCHEMA_VERSION:
		revision = maxi(1, int(existing.get("revision", 0)) + 1)
	var result := {
		"schema_version": SCHEMA_VERSION,
		"revision": revision,
		"environment_id": str(environment.get("id", environment.get("world_node_id", environment.get("archetype_id", "")))).strip_edges(),
		"archetype_id": str(environment.get("archetype_id", "")).strip_edges(),
		"layer_id": str(environment.get("current_layer_id", environment.get("layer_id", ""))).strip_edges(),
		"source_digest": source_digest,
		"rows": rows,
	}
	result["digest"] = digest(result)
	return result


# Manifest versions and ordinals must be exact integers.
static func normalize_persisted(manifest_value: Variant, rejected_rows: Array = []) -> Dictionary:
	if typeof(manifest_value) != TYPE_DICTIONARY:
		return {}
	# The row normalizer rebuilds every field except metadata. Detach the
	# envelope separately, keeping its field order and any extra keys.
	var source := manifest_value as Dictionary
	var result := source.duplicate(false)
	result["rows"] = []
	result = result.duplicate(true)
	for field in ["schema_version", "revision"]:
		var value: Variant = result.get(field)
		if typeof(value) == TYPE_FLOAT and is_finite(float(value)) and is_equal_approx(float(value), floor(float(value))):
			result[field] = int(value)
	var normalized_rows: Array = result["rows"]
	for row_value in _array(source.get("rows", [])):
		if typeof(row_value) != TYPE_DICTIONARY:
			rejected_rows.append(normalized_rows.size())
			normalized_rows.append(row_value.duplicate(true) if row_value is Array else row_value)
			continue
		var normalized := _normalize_row(row_value as Dictionary)
		if normalized.is_empty():
			rejected_rows.append(normalized_rows.size())
			normalized_rows.append((row_value as Dictionary).duplicate(true))
		else:
			normalized["metadata"] = normalized["metadata"].duplicate(true)
			normalized_rows.append(normalized)
	return result


static func validate(manifest_value: Variant) -> Array:
	return _validate(manifest_value, false)


static func _validate(manifest_value: Variant, from_normalizer: bool) -> Array:
	var errors: Array = []
	if typeof(manifest_value) != TYPE_DICTIONARY:
		return ["Environment object manifest must be a dictionary."]
	var manifest := manifest_value as Dictionary
	# Validation only reads the envelope. Compare ordinary rows with the
	# last detached proof before encoding them again.
	if not from_normalizer and OS.get_thread_caller_id() == OS.get_main_thread_id() \
			and manifest.size() == 8 and _last_verified == manifest and _has_plain_metadata(manifest.rows):
		return errors
	var key := _memo_key(manifest)
	if not key.is_empty():
		var verified: Variant = _verified_manifests.get(key)
		if verified != null and verified.input == manifest:
			_last_verified = verified.input
			if from_normalizer:
				verified.normalized = true
			return errors
		# Continue sorts dictionary keys. A normalized inventory may
		# already be verified with the original order of those fields.
		if from_normalizer and manifest.size() == 8:
			for prior in _verified_manifests.values():
				# The normalizer fixes all row field types except metadata.
				if prior.normalized and prior.input == manifest \
						and _has_plain_metadata(manifest.rows) and _has_plain_metadata(prior.input.rows):
					_last_verified = prior.input
					_remember(_verified_manifests, key, prior)
					return errors
	if typeof(manifest.get("schema_version")) != TYPE_INT or int(manifest.get("schema_version", 0)) != SCHEMA_VERSION:
		errors.append("Environment object manifest has an unsupported schema version.")
	if typeof(manifest.get("revision")) != TYPE_INT or int(manifest.get("revision", 0)) <= 0:
		errors.append("Environment object manifest revision must be a positive integer.")
	for field in ["environment_id", "archetype_id", "layer_id", "source_digest", "digest"]:
		if typeof(manifest.get(field)) != TYPE_STRING:
			errors.append("Environment object manifest %s must be a string." % field)
	if not JsonCoerceScript._valid_sha256(str(manifest.get("source_digest", ""))):
		errors.append("Environment object manifest source digest is malformed.")
	if typeof(manifest.get("rows")) != TYPE_ARRAY:
		errors.append("Environment object manifest rows must be an array.")
		return errors
	var source_rows := manifest.get("rows") as Array
	if source_rows.size() > MAX_ROWS:
		errors.append("Environment object manifest exceeds the %d-row bound." % MAX_ROWS)
	var instance_ids: Dictionary = {}
	var presentation_ids: Dictionary = {}
	# A turn can advance the source digest while leaving every object intact.
	# Reuse just the row and identity checks. Verify the new digest below.
	var same_rows: bool = not key.is_empty() and _last_verified.get("rows") == source_rows and _has_plain_metadata(source_rows)
	for row_index in range(0 if same_rows else source_rows.size()):
		if typeof(source_rows[row_index]) != TYPE_DICTIONARY:
			errors.append("Environment object manifest row %d must be a dictionary." % row_index)
			continue
		var row := source_rows[row_index] as Dictionary
		# Reconciliation already normalized every dictionary row and
		# rejected the envelope if any of those conversions failed.
		if not from_normalizer:
			var normalized := _normalize_row(row)
			if normalized.is_empty() or normalized != row:
				errors.append("Environment object manifest row %d is malformed or non-canonical." % row_index)
				continue
		var instance_id := str(row.get("instance_object_id", ""))
		var presentation_id := str(row.get("presentation_object_id", ""))
		if instance_ids.has(instance_id):
			errors.append("Environment object manifest repeats instance identity %s." % instance_id)
		else:
			instance_ids[instance_id] = true
		if presentation_ids.has(presentation_id):
			errors.append("Environment object manifest repeats presentation identity %s." % presentation_id)
		else:
			presentation_ids[presentation_id] = true
	var stored := str(manifest.get("digest", ""))
	var proof := _digest_entry(manifest) if JsonCoerceScript._valid_sha256(stored) else {}
	if proof.is_empty() or stored != proof.digest:
		errors.append("Environment object manifest digest is missing or stale.")
	if errors.is_empty() and not key.is_empty():
		var detached: Variant
		# The digest already owns a private copy of the inventory. Only
		# revision and digest are absent from its standard envelope.
		if proof.has("input") and manifest.size() == proof.input.size() + 2:
			detached = proof.input.duplicate(false)
			detached["revision"] = manifest["revision"]
			detached["digest"] = stored
		else:
			detached = bytes_to_var(key)
		if detached == manifest:
			_last_verified = detached
			_remember(_verified_manifests, key, {"input": detached, "normalized": from_normalizer})
	return errors


static func append_owner_errors(manifest: Dictionary, environment: Dictionary, errors: Array) -> void:
	var expected_environment_id := str(environment.get("id", environment.get("world_node_id", environment.get("archetype_id", "")))).strip_edges()
	var expected_archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	var expected_layer_id := str(environment.get("current_layer_id", environment.get("layer_id", ""))).strip_edges()
	if str(manifest.get("environment_id", "")) != expected_environment_id:
		errors.append("Environment object manifest belongs to a different environment instance.")
	if str(manifest.get("archetype_id", "")) != expected_archetype_id:
		errors.append("Environment object manifest belongs to a different archetype.")
	if str(manifest.get("layer_id", "")) != expected_layer_id:
		errors.append("Environment object manifest belongs to a different environment layer.")


static func validate_for_environment(manifest_value: Variant, environment: Dictionary, active_entries: Array, surface_map: Dictionary) -> Array:
	var errors := validate(manifest_value)
	if not errors.is_empty():
		return errors
	var manifest := manifest_value as Dictionary
	append_owner_errors(manifest, environment, errors)
	var expected_source_digest := _source_digest(environment, active_entries, surface_map)
	if str(manifest.get("source_digest", "")) != expected_source_digest:
		errors.append("Environment object manifest source authority is stale.")
	if not errors.is_empty():
		return errors

	# Validation above checked normalization and the digest. This comparison
	# only reads the rows and never publishes the returned dictionary.
	var canonical := _reconcile(environment, active_entries, surface_map, manifest, expected_source_digest, false, true)
	# Reconciliation returned these exact rows after checking the rebuilt inventory.
	if is_same(canonical, manifest):
		return errors
	var canonical_by_id: Dictionary = {}
	for row_value in _array(canonical.get("rows", [])):
		var row := _dict(row_value)
		canonical_by_id[str(row.get("instance_object_id", ""))] = row
	var persisted_by_id: Dictionary = {}
	for row_value in _array(manifest.get("rows", [])):
		var row := _dict(row_value)
		persisted_by_id[str(row.get("instance_object_id", ""))] = row
	for instance_id_value in canonical_by_id.keys():
		var instance_id := str(instance_id_value)
		if _dict(persisted_by_id.get(instance_id, {})) != _dict(canonical_by_id.get(instance_id, {})):
			errors.append("Environment object manifest canonical row %s is stale or altered." % instance_id)
	var retain_authored := _sequence_presentation(environment) == SequencePresentation.WITHOUT_SNAPSHOT
	for instance_id_value in persisted_by_id.keys():
		var instance_id := str(instance_id_value)
		var row := _dict(persisted_by_id.get(instance_id, {}))
		var retained_authored_scenario := retain_authored \
				and (str(row.get("family", "")) == "scenario" \
						or str(row.get("source_kind", "")) == "scenario_projection") \
				and not _row_is_runtime_projection(row)
		if retained_authored_scenario:
			continue
		if not canonical_by_id.has(instance_id):
			errors.append("Environment object manifest contains noncanonical row %s." % instance_id)
	return errors


static func digest(manifest: Dictionary) -> String:
	return _digest_entry(manifest).digest


static func _digest_entry(manifest: Dictionary) -> Dictionary:
	var authority := {
		"schema_version": int(manifest.get("schema_version", 0)),
		"environment_id": str(manifest.get("environment_id", "")),
		"archetype_id": str(manifest.get("archetype_id", "")),
		"layer_id": str(manifest.get("layer_id", "")),
		"source_digest": str(manifest.get("source_digest", "")),
		"rows": _array(manifest.get("rows", [])),
	}
	return _fingerprint(authority)


# A new list of borrowed rows. Keep changes local to the caller.
static func active_rows_view(manifest_value: Variant, family: String = "") -> Array:
	var result: Array = []
	var wanted_family := family.strip_edges()
	for row_value in _array(_dict(manifest_value).get("rows", [])):
		var row := _dict(row_value)
		if not bool(row.get("active", false)) or not bool(row.get("physical", false)):
			continue
		if not wanted_family.is_empty() and str(row.get("family", "")) != wanted_family:
			continue
		result.append(row)
	return result


# Event resolution accepts legacy rows with missing active or physical flags.
# Both the instance and the visible object can own a binding.
static func physical_ids(manifest_value: Variant, event_id: String = "", event_bindings: Dictionary = {}) -> Dictionary:
	var ids := {}
	for row in _array(_dict(manifest_value).get("rows")):
		if row is not Dictionary or not bool(row.get("active", true)) or not bool(row.get("physical", true)):
			continue
		var instance_id := str(row.get("instance_object_id", "")).strip_edges()
		var presentation_id := str(row.get("presentation_object_id", row.get("object_id", instance_id))).strip_edges()
		var matches_event := not event_id.is_empty() and str(row.get("family", "")) == "event" \
				and str(row.get("source_id", "")).strip_edges() == event_id
		for id in [instance_id, presentation_id]:
			if id.is_empty():
				continue
			ids[id] = true
			if matches_event:
				event_bindings[id] = true
	return ids


static func _row_from_entry(environment_id: String, entry: Dictionary, family: String, surface_map: Dictionary, declaration: Dictionary) -> Dictionary:
	var presentation_id := str(entry.get("object_id", entry.get("presentation_object_id", ""))).strip_edges()
	var action_ids := JsonCoerceScript._unique_string_array(entry.get("action_ids", [presentation_id]))
	var metadata := _entry_metadata(entry)
	metadata["environment_id"] = environment_id
	if not declaration.is_empty():
		# Fixed objects inherit only the live actions and metadata.
		var row := _row_from_declaration(declaration, surface_map)
		for action_id in row["action_ids"]:
			if not action_ids.has(action_id):
				action_ids.append(action_id)
		row["action_ids"] = action_ids
		metadata.merge(row["metadata"], true)
		row["metadata"] = metadata
		return row
	var object_type := str(entry.get("object_type", entry.get("visual_type", "object"))).strip_edges()
	var source_field: String = ENTRY_SOURCE_FIELDS.get(str(entry.get("object_type", "object")), "environment_instance")
	var source_id := str(entry.get("source_id", "")).strip_edges()
	if source_id.is_empty():
		source_id = presentation_id.get_slice(":", 1) if presentation_id.contains(":") else presentation_id
	var placement_class := str(entry.get("placement_class", "")).strip_edges()
	var exact_slot_id := ""
	# Item identity alone cannot authorize exact placement.
	if placement_class != "shop_item":
		exact_slot_id = _exact_slot_preference(surface_map, family, presentation_id, presentation_id, source_id)
	var render_key := str(entry.get("render_key", entry.get("visual_type", entry.get("visual_prop", object_type)))).strip_edges()
	var index := maxi(0, int(entry.get("index", 0)))
	return {
		"instance_object_id": presentation_id,
		"presentation_object_id": presentation_id,
		"object_id": presentation_id,
		"family": family,
		"source_kind": "environment_instance",
		"source_field": source_field,
		"source_collection": source_field,
		"source_id": source_id.strip_edges(),
		"source_index": index,
		"object_type": object_type,
		"placement_class": placement_class,
		"required": bool(entry.get("required", true)),
		"active": bool(entry.get("active", true)),
		"physical": bool(entry.get("physical", true)),
		"render_key": render_key,
		"exact_slot_id": exact_slot_id,
		"action_ids": action_ids,
		"index": index,
		"spot_field": str(entry.get("spot_field", "")).strip_edges(),
		"metadata": metadata,
	}


static func _row_from_declaration(declaration: Dictionary, surface_map: Dictionary) -> Dictionary:
	var instance_id := _declaration_instance_id(declaration)
	var presentation_id := str(declaration.get("presentation_object_id", declaration.get("presentation_id", declaration.get("object_id", instance_id)))).strip_edges()
	if presentation_id.is_empty():
		presentation_id = instance_id
	var source_id := str(declaration.get("source_id", declaration.get("id", instance_id))).strip_edges()
	var exact_slot_id := str(declaration.get("exact_slot_id", declaration.get("slot_id", ""))).strip_edges()
	if exact_slot_id.is_empty():
		exact_slot_id = _exact_slot_preference(surface_map, "fixed", instance_id, presentation_id, source_id)
	var metadata := _dict(declaration.get("metadata", {}))
	for key in ["label", "visual_type", "visual_prop", "icon_key", "role", "zone_id", "support_id", "location"]:
		if declaration.has(key):
			metadata[key] = declaration.get(key)
	return {
		"instance_object_id": instance_id,
		"presentation_object_id": presentation_id,
		"object_id": presentation_id,
		"family": "fixed",
		"source_kind": "environment_declaration",
		"source_field": "fixed_objects",
		"source_collection": "fixed_objects",
		"source_id": source_id,
		"source_index": maxi(0, int(declaration.get("source_index", declaration.get("index", 0)))),
		"object_type": str(declaration.get("object_type", declaration.get("visual_type", "fixed_object"))).strip_edges(),
		"placement_class": str(declaration.get("placement_class", "")).strip_edges(),
		"required": bool(declaration.get("required", true)),
		"active": bool(declaration.get("active", true)),
		"physical": bool(declaration.get("physical", true)),
		"render_key": str(declaration.get("render_key", declaration.get("visual_type", declaration.get("visual_prop", instance_id)))).strip_edges(),
		"exact_slot_id": exact_slot_id,
		"action_ids": JsonCoerceScript._unique_string_array(declaration.get("action_ids", [])),
		"index": maxi(0, int(declaration.get("index", declaration.get("source_index", 0)))),
		"spot_field": str(declaration.get("spot_field", "fixed_objects")).strip_edges(),
		"metadata": metadata,
	}


static func _scenario_rows(environment: Dictionary) -> Array:
	var snapshot := _dict(environment.get("scenario_render_snapshot", {}))
	var action_ids_by_presentation := _scenario_action_ids(snapshot, environment)
	var scenario_id := str(snapshot.get("scenario_id", environment.get("scenario_id", "")))
	var phase_id := str(snapshot.get("phase_id", _dict(environment.get("scenario_sequence_state", {})).get("phase_id", "")))
	var result: Array = []
	for visual_value in _array(snapshot.get("visual_objects", [])):
		var visual := _dict(visual_value)
		var presentation_id := str(visual.get("object_id", visual.get("presentation_object_id", ""))).strip_edges()
		if presentation_id.is_empty():
			continue
		var stable_id := str(visual.get("stable_object_id", visual.get("source_id", presentation_id))).strip_edges()
		var object_type := str(visual.get("object_type", "scenario_object")).strip_edges()
		var slot_family := str(visual.get("slot_family", "scenario")).strip_edges()
		if slot_family not in FAMILIES:
			slot_family = "scenario"
		var metadata := {
			"owner_namespace": str(visual.get("owner_namespace", "scenario")),
			"semantic_identity": str(visual.get("semantic_identity", "")),
			"role": str(visual.get("role", "")),
			"state": str(visual.get("state", "")),
			"scenario_id": scenario_id,
			"phase_id": phase_id,
		}
		result.append({
			"instance_object_id": presentation_id,
			"presentation_object_id": presentation_id,
			"object_id": presentation_id,
			"family": slot_family,
			"source_kind": "scenario_projection",
			"source_field": "actors" if object_type == "scenario_actor" else "scene_objects",
			"source_collection": "actors" if object_type == "scenario_actor" else "scene_objects",
			"source_id": stable_id,
			"source_index": result.size(),
			"object_type": object_type,
			"placement_class": str(visual.get("placement_class", "")).strip_edges(),
			"required": bool(visual.get("presentation_required", true)),
			"active": bool(visual.get("present", true)) and bool(visual.get("visible", true)),
			"physical": true,
			"render_key": str(visual.get("render_key", visual.get("icon_key", visual.get("visual_type", object_type)))).strip_edges(),
			"exact_slot_id": str(visual.get("slot_id", "")).strip_edges(),
			"action_ids": action_ids_by_presentation.get(presentation_id, []),
			"index": result.size(),
			"spot_field": "%s_slots" % slot_family,
			"metadata": metadata,
		})
	return result


static func _scenario_action_ids(snapshot: Dictionary, environment: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var interactions := _array(snapshot.get("interaction_overlays", []))
	if interactions.is_empty():
		interactions = _dict(_dict(environment.get("scenario_sequence_projection", {})).get("semantic_state", {})).get("interactions", {}).values()
	for interaction_value in interactions:
		var interaction := _dict(interaction_value)
		var presentation_id := str(interaction.get("presentation_object_id", interaction.get("object_id", ""))).strip_edges()
		if presentation_id.is_empty():
			var owner := str(interaction.get("owner_namespace", "")).strip_edges()
			var stable_id := str(interaction.get("stable_object_id", "")).strip_edges()
			if not owner.is_empty() and not stable_id.is_empty():
				presentation_id = "%s::%s" % [owner, stable_id]
		if presentation_id.is_empty():
			continue
		var action_ids: Array = result.get_or_add(presentation_id, [])
		for action_value in _array(interaction.get("available_actions", [])):
			var action_id := str(_dict(action_value).get("id", "")).strip_edges()
			if not action_id.is_empty() and not action_ids.has(action_id):
				action_ids.append(action_id)
	return result


static func _retained_scenario_rows(environment: Dictionary, existing: Dictionary) -> Array:
	if EnvironmentPlacementScript.active_scenario_id(environment).is_empty():
		return []
	var state := _dict(environment.get("scenario_state", {}))
	var sequence_state := _dict(environment.get("scenario_sequence_state", {}))
	if state.is_empty() and sequence_state.is_empty():
		return []
	if not _array(environment.get("scenario_sequence_lifecycle_errors", [])).is_empty():
		return []
	if int(environment.get("scenario_applied_phase_index", 0)) < 0:
		return []
	var owner_errors: Array = []
	append_owner_errors(existing, environment, owner_errors)
	if not owner_errors.is_empty():
		return []
	var result: Array = []
	for row_value in _array(existing.get("rows", [])):
		var row := _dict(row_value)
		# Scenario-authored rows are durable when the save intentionally omits its renderer snapshot.
		if (str(row.get("family", "")) == "scenario" \
				or str(row.get("source_kind", "")) == "scenario_projection") \
				and not _row_is_runtime_projection(row):
			# Reconciliation already owns these rows. Validation only reads
			# them, and inventory construction rebuilds the action list.
			result.append(row)
	return result


static func _row_is_runtime_projection(row: Dictionary) -> bool:
	for field in ["spot_field", "source_field", "source_collection"]:
		if str(row.get(field, "")).strip_edges() == "runtime_object_manifest_entries":
			return true
	return false


static func _scenario_owned_presentations(environment: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var state := _dict(environment.get("scenario_state", {}))
	if not state.is_empty():
		var wanted_layer := str(state.get("layer_id", "")).strip_edges()
		var current_layer := str(environment.get("current_layer_id", "")).strip_edges()
		if wanted_layer.is_empty() or wanted_layer == current_layer:
			_collect_scenario_mutation_ids(result, _dict(state.get("mutations", {})))
			var phases := _array(state.get("phases", []))
			var phase_index := mini(maxi(0, int(state.get("phase_index", 0))), phases.size() - 1) if not phases.is_empty() else -1
			for index in range(phase_index + 1):
				_collect_scenario_mutation_ids(result, _dict(_dict(phases[index]).get("mutations", {})))
	var opportunity := _dict(environment.get("scenario_exclusive_opportunity", {}))
	for pair in [["event_id", "event"], ["game_id", "game"]]:
		var source_id := str(opportunity.get(str(pair[0]), "")).strip_edges()
		if not source_id.is_empty():
			result["%s:%s" % [str(pair[1]), source_id]] = true
	for baseline_pair in [["game_ids", "scenario_sequence_base_game_ids", "game"], ["service_ids", "scenario_sequence_base_service_ids", "service"]]:
		if not environment.has(str(baseline_pair[1])):
			continue
		var baseline := JsonCoerceScript._unique_string_array(environment.get(str(baseline_pair[1]), []))
		for source_id in JsonCoerceScript._unique_string_array(environment.get(str(baseline_pair[0]), [])):
			if not baseline.has(source_id):
				result["%s:%s" % [str(baseline_pair[2]), source_id]] = true
	return result


static func _collect_scenario_mutation_ids(target: Dictionary, mutations: Dictionary) -> void:
	for pair in [["event_pool_add", "event"], ["service_add", "service"]]:
		for source_id in JsonCoerceScript._unique_string_array(mutations.get(str(pair[0]), [])):
			target["%s:%s" % [str(pair[1]), source_id]] = true
	for offer_value in _array(mutations.get("item_offer_add", [])):
		var item_id := str(_dict(offer_value).get("id", "")).strip_edges()
		if not item_id.is_empty():
			target["item:%s" % item_id] = true
	var opportunity := _dict(mutations.get("exclusive_opportunity", {}))
	for pair in [["event_id", "event"], ["game_id", "game"]]:
		var source_id := str(opportunity.get(str(pair[0]), "")).strip_edges()
		if not source_id.is_empty():
			target["%s:%s" % [str(pair[1]), source_id]] = true


static func _entry_family(entry: Dictionary, presentation_id: String, overrides: Dictionary, scenario_owned: Dictionary) -> String:
	var override_value: Variant = overrides.get(presentation_id, "")
	var override_family := str(_dict(override_value).get("family", "")) if typeof(override_value) == TYPE_DICTIONARY else str(override_value)
	if FAMILIES.has(override_family):
		return override_family
	var entry_family := str(entry.get("slot_family", entry.get("family", ""))).strip_edges().to_lower()
	if FAMILIES.has(entry_family):
		return entry_family
	var object_type := str(entry.get("object_type", ""))
	if object_type == "travel" or presentation_id == "travel:leave" or presentation_id.begins_with("travel:"):
		return "exit"
	if object_type == "environment_layer" and presentation_id != "environment_layer:ambient":
		return "exit"
	if scenario_owned.has(presentation_id):
		return "scenario"
	if object_type == "event":
		return "event"
	return "fixed"


static func _entry_metadata(entry: Dictionary) -> Dictionary:
	var result := _dict(entry.get("metadata", {})).duplicate(true)
	for key in ["label", "visual_type", "visual_prop", "icon_key", "role", "zone_id", "support_id", "location", "unique_object_class", "physical_person", "slot_binding_source_id"]:
		if entry.has(key):
			result[key] = entry.get(key)
	return result


static func _fixed_declarations(surface_map: Dictionary) -> Array:
	var value: Variant = surface_map.get("fixed_objects", [])
	var result: Array = []
	if typeof(value) == TYPE_ARRAY:
		for row_value in value as Array:
			if typeof(row_value) == TYPE_DICTIONARY:
				result.append((row_value as Dictionary).duplicate(true))
	elif typeof(value) == TYPE_DICTIONARY:
		var keys := (value as Dictionary).keys()
		keys.sort_custom(func(left: Variant, right: Variant) -> bool: return str(left) < str(right))
		for key_value in keys:
			var row := _dict((value as Dictionary).get(key_value, {})).duplicate(true)
			if row.is_empty():
				continue
			if not row.has("instance_object_id") and not row.has("object_id") and not row.has("id"):
				row["instance_object_id"] = str(key_value)
			result.append(row)
	return result


static func _declaration_instance_id(declaration: Dictionary) -> String:
	return str(declaration.get("instance_object_id", declaration.get("object_id", declaration.get("id", "")))).strip_edges()


static func _exact_slot_preference(surface_map: Dictionary, family: String, instance_id: String, presentation_id: String, source_id: String) -> String:
	var preferences := _dict(surface_map.get("%s_object_slot_ids" % family, {}))
	for candidate in [instance_id, presentation_id, source_id]:
		var preference := str(preferences.get(candidate, "")).strip_edges()
		if not preference.is_empty():
			return preference
	return ""


static func _normalize_row(source: Dictionary) -> Dictionary:
	var instance_id := str(source.get("instance_object_id", "")).strip_edges()
	var presentation_id := str(source.get("presentation_object_id", source.get("object_id", ""))).strip_edges()
	var family := str(source.get("family", "")).strip_edges()
	if instance_id.is_empty() or presentation_id.is_empty() or not FAMILIES.has(family):
		return {}
	var action_ids := JsonCoerceScript._unique_string_array(source.get("action_ids", []))
	var result := {
		"instance_object_id": instance_id,
		"presentation_object_id": presentation_id,
		"object_id": presentation_id,
		"family": family,
		"source_kind": str(source.get("source_kind", "environment_instance")).strip_edges(),
		"source_field": str(source.get("source_field", source.get("source_collection", ""))).strip_edges(),
		"source_collection": str(source.get("source_collection", source.get("source_field", ""))).strip_edges(),
		"source_id": str(source.get("source_id", instance_id)).strip_edges(),
		"source_index": maxi(0, int(source.get("source_index", source.get("index", 0)))),
		"object_type": str(source.get("object_type", "object")).strip_edges(),
		"placement_class": str(source.get("placement_class", "")).strip_edges(),
		"required": bool(source.get("required", true)),
		"active": bool(source.get("active", true)),
		"physical": bool(source.get("physical", true)),
		"render_key": str(source.get("render_key", "")).strip_edges(),
		"exact_slot_id": str(source.get("exact_slot_id", "")).strip_edges(),
		"action_ids": action_ids,
		"index": maxi(0, int(source.get("index", source.get("source_index", 0)))),
		"spot_field": str(source.get("spot_field", "")).strip_edges(),
		"metadata": _dict(source.get("metadata", {})),
	}
	return _finish_row(result)


# Only builders with a private action list can finish a row in place.
static func _finish_row(result: Dictionary) -> Dictionary:
	if result["instance_object_id"].is_empty() or result["presentation_object_id"].is_empty() or not FAMILIES.has(result["family"]):
		return {}
	if result["source_kind"].is_empty() or result["source_field"].is_empty() or result["source_id"].is_empty() or result["object_type"].is_empty():
		return {}
	result["action_ids"].sort()
	return result


static func _upsert_row(rows_by_id: Dictionary, instance_by_presentation: Dictionary, normalized: Dictionary) -> void:
	if normalized.is_empty():
		return
	var instance_id := str(normalized.get("instance_object_id", ""))
	var presentation_id := str(normalized.get("presentation_object_id", ""))
	# A later row can replace a host, move an instance, or do both.
	var prior_id: String = instance_by_presentation.get(presentation_id, "")
	if not prior_id.is_empty() and prior_id != instance_id:
		rows_by_id.erase(prior_id)
	if rows_by_id.has(instance_id):
		instance_by_presentation.erase(rows_by_id[instance_id].presentation_object_id)
	instance_by_presentation[presentation_id] = instance_id
	rows_by_id[instance_id] = normalized


static func _has_world_sequence_presentation(environment: Dictionary) -> bool:
	var world_instances := _dict(environment.get("world_sequence_instances", {}))
	var environment_node_id := str(environment.get("world_node_id", environment.get("archetype_id", environment.get("id", "")))).strip_edges()
	var live_world_tokens: Dictionary = {}
	for token_value in world_instances.keys():
		var token := str(token_value).strip_edges()
		var instance := _dict(world_instances.get(token_value, {}))
		var instance_node_id := str(instance.get("node_id", "")).strip_edges()
		if not token.is_empty() \
				and str(instance.get("owner_token", "")).strip_edges() == token \
				and str(instance.get("lifecycle", "")).strip_edges() in ["active", "cleanup_pending"] \
				and (environment_node_id.is_empty() or instance_node_id.is_empty() or instance_node_id == environment_node_id):
			live_world_tokens[token] = true
	if live_world_tokens.is_empty():
		return false
	var semantic := _dict(_dict(environment.get("scenario_sequence_projection", {})).get("semantic_state", {}))
	var found_live_owner := false
	for collection in ["scene_objects", "interactions", "actors", "services", "games", "routes"]:
		for record_value in _dict(semantic.get(collection, {})).values():
			var record := _dict(record_value)
			var record_token := str(record.get("world_sequence_owner_token", "")).strip_edges()
			if not record_token.is_empty():
				if not live_world_tokens.has(record_token):
					return false
				found_live_owner = true
			for action_value in _array(record.get("available_actions", [])):
				var action_token := str(_dict(action_value).get("world_sequence_owner_token", "")).strip_edges()
				if action_token.is_empty():
					continue
				if not live_world_tokens.has(action_token):
					return false
				found_live_owner = true
	return found_live_owner


static func has_causal_scenario_renderer_snapshot(environment: Dictionary) -> bool:
	return _sequence_presentation(environment) == SequencePresentation.WITH_SNAPSHOT


static func _sequence_presentation(environment: Dictionary) -> SequencePresentation:
	var active_scenario_id := EnvironmentPlacementScript.active_scenario_id(environment)
	if active_scenario_id.is_empty() and not _has_world_sequence_presentation(environment):
		return SequencePresentation.INACTIVE
	if typeof(environment.get("scenario_render_snapshot")) != TYPE_DICTIONARY:
		return SequencePresentation.WITHOUT_SNAPSHOT
	var snapshot := environment.get("scenario_render_snapshot") as Dictionary
	var snapshot_scenario_id := str(snapshot.get("scenario_id", "")).strip_edges()
	if active_scenario_id.is_empty():
		# Bind world-only snapshots to their world owner.
		var authority_digest := str(environment.get("scenario_layout_authority_digest", "")).strip_edges()
		if not JsonCoerceScript._valid_sha256(authority_digest) \
				or str(snapshot.get("layout_authority_digest", "")).strip_edges() != authority_digest:
			return SequencePresentation.WITHOUT_SNAPSHOT
	if bool(snapshot.get("ok", false)) \
		and typeof(snapshot.get("visual_objects")) == TYPE_ARRAY \
		and (snapshot_scenario_id.is_empty() or snapshot_scenario_id == active_scenario_id):
		return SequencePresentation.WITH_SNAPSHOT
	return SequencePresentation.WITHOUT_SNAPSHOT


# Room persistence and inventory checks use the same fields. Nested
# values are borrowed until the caller takes a durable copy.
static func durable_semantic_view(sequence_state: Dictionary) -> Dictionary:
	var durable_semantic := _dict(sequence_state.get("semantic_state", {})).duplicate(false)
	for transient_key in [
		"target_inventory", "declared_targets", "base_interactions", "event_choices",
		"scene_objects", "interactions", "actors", "services", "games", "routes",
		"transition_queue", "tombstones",
	]:
		durable_semantic.erase(transient_key)
	return durable_semantic


static func _source_digest(environment: Dictionary, active_entries: Array, surface_map: Dictionary) -> String:
	var offer_ids: Array = []
	for offer_value in _array(environment.get("item_offers", [])):
		var offer_id := str(_dict(offer_value).get("id", "")).strip_edges()
		if not offer_id.is_empty():
			offer_ids.append(offer_id)
	var container_ids: Array = []
	for container_value in _array(environment.get("home_containers", [])):
		var container_id := str(_dict(container_value).get("id", "")).strip_edges()
		if not container_id.is_empty():
			container_ids.append(container_id)
	var state := _dict(environment.get("scenario_state", {}))
	var sequence_state := _dict(environment.get("scenario_sequence_state", {}))
	var resolved_event_ids := JsonCoerceScript._unique_string_array(environment.get("resolved_event_ids", []))
	resolved_event_ids.sort()
	var scenario_source := {
		"scenario_id": str(state.get("id", sequence_state.get("scenario_id", environment.get("scenario_id", "")))),
		"phase_index": int(state.get("phase_index", environment.get("scenario_phase_index", 0))),
		# Hash phase identity without the presentation-neutral clock.
		"status": str(sequence_state.get("status", "")),
		"phase_id": str(sequence_state.get("phase_id", "")),
		"boundary_serial": int(sequence_state.get("boundary_serial", 0)),
		"durable_semantic": durable_semantic_view(sequence_state),
	}
	var entry_source: Array = []
	for entry_value in active_entries:
		var entry := _dict(entry_value)
		# Runtime occupants come from live RunState authority.
		if not str(entry.get("runtime_owner", "")).strip_edges().is_empty() \
				or str(entry.get("spot_field", "")).strip_edges() == "runtime_object_manifest_entries":
			continue
		entry_source.append({
			"object_id": str(entry.get("object_id", "")),
			"object_type": str(entry.get("object_type", "")),
			"index": int(entry.get("index", 0)),
			"placement_class": str(entry.get("placement_class", "")),
			"slot_family": str(entry.get("slot_family", entry.get("family", ""))),
			"render_key": str(entry.get("render_key", "")),
			"spot_field": str(entry.get("spot_field", "")),
			"metadata": _dict(entry.get("metadata", {})),
			"active": bool(entry.get("active", true)),
		})
	entry_source.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return left.object_id < right.object_id
	)
	var source := {
		"schema_version": SCHEMA_VERSION,
		"environment_id": str(environment.get("id", "")),
		"archetype_id": str(environment.get("archetype_id", "")),
		"layer_id": str(environment.get("current_layer_id", "")),
		"game_ids": JsonCoerceScript._unique_string_array(environment.get("game_ids", [])),
		"event_ids": JsonCoerceScript._unique_string_array(environment.get("event_ids", [])),
		"resolved_event_ids": resolved_event_ids,
		"item_offer_ids": offer_ids,
		"service_ids": JsonCoerceScript._unique_string_array(environment.get("service_ids", [])),
		"lender_hooks": JsonCoerceScript._unique_string_array(environment.get("lender_hooks", [])),
		"object_fixtures": JsonCoerceScript._unique_string_array(environment.get("object_fixtures", [])),
		"travel_hooks": JsonCoerceScript._unique_string_array(environment.get("travel_hooks", [])),
		"next_archetypes": JsonCoerceScript._unique_string_array(environment.get("next_archetypes", [])),
		"layer_transitions": _array(environment.get("layer_transitions", [])),
		"home_container_ids": container_ids,
		"home_lost": bool(environment.get("home_lost", false)),
		"active_entries": entry_source,
		"scenario": scenario_source,
	}
	# A frozen catalog surface is identified by its placement revision and
	# map key. Detached maps still participate in the comparison by value.
	var surface_key: Variant = EnvironmentPlacementScript.surface_memo_key(surface_map, {})
	if surface_key is Array:
		source["surface_key"] = surface_key
		return _fingerprint(source, surface_map).digest
	source.merge(_surface_fields(surface_map))
	return _fingerprint(source).digest


static func _surface_fields(surface_map: Dictionary) -> Dictionary:
	return {
		"fixed_objects": _fixed_declarations(surface_map),
		"object_family_ids": _dict(surface_map.get("object_family_ids", {})),
		"fixed_object_slot_ids": _dict(surface_map.get("fixed_object_slot_ids", {})),
		"fixed_category_slot_ids": _dict(surface_map.get("fixed_category_slot_ids", {})),
		"event_object_slot_ids": _dict(surface_map.get("event_object_slot_ids", {})),
		"event_category_slot_ids": _dict(surface_map.get("event_category_slot_ids", {})),
		"scenario_object_slot_ids": _dict(surface_map.get("scenario_object_slot_ids", {})),
		"scenario_category_slot_ids": _dict(surface_map.get("scenario_category_slot_ids", {})),
		"exit_object_slot_ids": _dict(surface_map.get("exit_object_slot_ids", {})),
		"exit_category_slot_ids": _dict(surface_map.get("exit_category_slot_ids", {})),
	}


static func _manifest_matches(existing: Dictionary, environment: Dictionary, rows: Array, source_digest: String) -> bool:
	if str(existing.get("environment_id", "")) != str(environment.get("id", environment.get("world_node_id", environment.get("archetype_id", "")))):
		return false
	if str(existing.get("archetype_id", "")) != str(environment.get("archetype_id", "")):
		return false
	if str(existing.get("layer_id", "")) != str(environment.get("current_layer_id", environment.get("layer_id", ""))):
		return false
	if str(existing.get("source_digest", "")) != source_digest:
		return false
	var saved: Array = existing["rows"]
	if saved.size() != rows.size():
		return false
	# Validation already checked the saved digest. Normalized rows have
	# fixed field types except for metadata. For plain JSON fields, equal
	# rows have the same sorted encoding even after Continue reorders keys.
	if saved == rows and _has_plain_metadata(saved):
		return true
	# Compare the new rows in the same envelope whose digest we verified.
	var projected := existing.duplicate(false)
	projected["rows"] = rows
	return digest(projected) == existing["digest"]


static func _has_plain_metadata(rows: Array) -> bool:
	for row in rows:
		var metadata: Dictionary = row.metadata
		for key in metadata:
			if key is not String or typeof(metadata[key]) > TYPE_STRING:
				return false
	return true


# Native equality ignores dictionary order, as does sorted JSON. Only use
# it for ordinary fields with exact equality and bounded depth.
static func _plain_digest_fields(value: Variant, depth := 0) -> bool:
	if depth > 32:
		return false
	var keyed := value is Dictionary
	for entry in value:
		if keyed and entry is not String:
			return false
		var child: Variant = value[entry] if keyed else entry
		if child is Array or child is Dictionary:
			if not _plain_digest_fields(child, depth + 1):
				return false
		elif child is float or typeof(child) > TYPE_STRING:
			return false
	return true


static func _fingerprint(value: Dictionary, frozen_surface: Variant = null) -> Dictionary:
	var key := _memo_key(value)
	if not key.is_empty():
		var cached: Variant = _fingerprints.get(key)
		if cached != null and cached.input == value:
			return cached
		# Continue can reorder keys without changing the sorted digest.
		# Keep the existing detached proof for either order.
		for prior in _fingerprints.values():
			if prior.input == value and _plain_digest_fields(value) and _plain_digest_fields(prior.input):
				_remember(_fingerprints, key, prior)
				return prior
	# Expand the full authored fields only on a miss. The stored digest
	# must be identical for a catalog map and its detached copy.
	var body := value
	if frozen_surface != null:
		body = value.duplicate(false)
		body.erase("surface_key")
		body.merge(_surface_fields(frozen_surface))
	# Restore can turn integer counts into floats.
	var digest_text := JSON.stringify(body if JsonCoerceScript.can_encode_directly(body, false) else _canonical(body)).sha256_text()
	var entry := {"digest": digest_text}
	if not key.is_empty():
		var detached: Variant
		# A new turn changes the source digest even when every object stays
		# put. Only the rows are mutable in a manifest digest input.
		if value.has("rows") and _last_verified.get("rows") == value.rows and _has_plain_metadata(value.rows):
			detached = value.duplicate(false)
			detached["rows"] = _last_verified.rows
		else:
			detached = bytes_to_var(key)
		if detached == value:
			entry["input"] = detached
			_remember(_fingerprints, key, entry)
	return entry


static func _memo_key(value: Variant) -> PackedByteArray:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return PackedByteArray()
	# Key by complete input bytes to avoid collisions.
	var key := var_to_bytes(value)
	return key if key.size() <= MEMO_MAX_INPUT_BYTES else PackedByteArray()


static func _remember(cache: Dictionary, key: PackedByteArray, snapshot: Dictionary) -> void:
	if cache.size() >= MEMO_MAX_ENTRIES:
		cache.erase(cache.keys()[0])
	cache[key] = snapshot


static func _canonical(value: Variant) -> Variant:
	# Canonical integer encoding survives restore.
	if typeof(value) == TYPE_FLOAT and is_finite(value) and absf(value) < 9007199254740992.0 and value == floorf(value):
		return int(value)
	if typeof(value) == TYPE_DICTIONARY:
		var source := value as Dictionary
		var keys := source.keys()
		var all_string_keys := true
		for key_index in range(keys.size()):
			if typeof(keys[key_index]) != TYPE_STRING:
				all_string_keys = false
				break
		if all_string_keys:
			keys.sort()
		else:
			keys.sort_custom(func(left: Variant, right: Variant) -> bool: return str(left) < str(right))
		var result: Dictionary = {}
		for key_value in keys:
			result[str(key_value)] = _canonical(source.get(key_value))
		return result
	if typeof(value) == TYPE_ARRAY:
		var result: Array = []
		for item in value as Array:
			result.append(_canonical(item))
		return result
	return value


static func _dict(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _array(value: Variant) -> Array:
	return value as Array if typeof(value) == TYPE_ARRAY else []
