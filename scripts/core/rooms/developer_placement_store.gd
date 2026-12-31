class_name DeveloperPlacementStore
extends RefCounted

# Shared and instance edits have separate scope.
const SCHEMA_VERSION := 3
const PROJECT_PATH := "res://data/environments/developer_placement_overrides.json"
const USER_PATH := "user://developer_environment_placements.json"
const USER_PATH_ENV := "BTH_DEVELOPER_PLACEMENT_PATH"
const PROJECT_PATH_ENV := "BTH_PROJECT_PLACEMENT_PATH"
const PLACEMENT_SURFACES_PATH := "res://data/environments/placement_surfaces.json"
const SCENARIO_LAYOUTS_PATH := "res://data/environments/scenario_slot_layouts.json"
const BASE_LAYOUT_ID := "__base"
const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")
const DurableStoreScript := preload("res://scripts/core/persistence/durable_store.gd")
const POSITION_FIELDS := ["slot_positions"]
const SLOT_LAYER_FIELD := "slot_layers"
const SLOT_LAYER_VALUES := [-1, 0, 1]
const SLOT_SCALE_FIELD := "slot_scales"
const SLOT_SCALE_MIN := 0.5
const SLOT_SCALE_MAX := 2.0
const SLOT_FIELDS := ["slot_positions", SLOT_LAYER_FIELD, SLOT_SCALE_FIELD]

static var _loaded := false
static var _authority_revision := 0
static var _project_rooms: Dictionary = {}
static var _user_rooms: Dictionary = {}
static var _catalog_loaded := false
static var _surface_map_ids: Dictionary = {}
static var _shared_slot_ids_by_room: Dictionary = {}
static var _runtime_reserve_ids_by_room: Dictionary = {}
static var _catalog_scenario_ids_by_room: Dictionary = {}
static var _scenario_slot_ids_by_layout: Dictionary = {}
static var _expected_base_layout_ids: Array = []
static var _expected_scenario_layout_ids: Array = []


static func authority_revision() -> int:
	_ensure_loaded()
	return _authority_revision


static func room_key(environment: Dictionary) -> String:
	var archetype_id := str(environment.get("archetype_id", environment.get("id", ""))).strip_edges()
	var layer_id := str(environment.get("current_layer_id", environment.get("layer_id", ""))).strip_edges()
	return archetype_id if layer_id.is_empty() else "%s:%s" % [archetype_id, layer_id]


static func active_scenario_id(environment: Dictionary) -> String:
	var scenario_state := _dict(environment.get("scenario_state", {}))
	var scenario_id := str(scenario_state.get("id", "")).strip_edges()
	var target_layer := str(scenario_state.get("layer_id", "")).strip_edges()
	var current_layer := str(environment.get("current_layer_id", environment.get("layer_id", ""))).strip_edges()
	if not target_layer.is_empty() and current_layer != target_layer:
		return ""
	if scenario_id.is_empty():
		scenario_id = str(environment.get("scenario_id", "")).strip_edges()
	if scenario_id.is_empty():
		scenario_id = str(_dict(environment.get("scenario_sequence_state", {})).get("scenario_id", "")).strip_edges()
	return "" if scenario_id in [BASE_LAYOUT_ID, "__default", "__none", "base"] else scenario_id


static func layout_id(environment: Dictionary) -> String:
	var key := room_key(environment)
	var scenario_id := active_scenario_id(environment)
	return "%s::%s" % [key, BASE_LAYOUT_ID if scenario_id.is_empty() else scenario_id]


# Effective placement authority for the active context.
static func slot_overrides(environment: Dictionary, field: String = "slot_positions") -> Dictionary:
	if field not in POSITION_FIELDS:
		return {}
	_ensure_loaded()
	var result := _room_slot_overrides(_project_rooms, environment, field)
	result.merge(_room_slot_overrides(_user_rooms, environment, field), true)
	return result


static func slot_layer_overrides(environment: Dictionary) -> Dictionary:
	_ensure_loaded()
	var result := _room_slot_overrides(_project_rooms, environment, SLOT_LAYER_FIELD)
	result.merge(_room_slot_overrides(_user_rooms, environment, SLOT_LAYER_FIELD), true)
	return result


static func slot_scale_overrides(environment: Dictionary) -> Dictionary:
	_ensure_loaded()
	var result := _room_slot_overrides(_project_rooms, environment, SLOT_SCALE_FIELD)
	result.merge(_room_slot_overrides(_user_rooms, environment, SLOT_SCALE_FIELD), true)
	return result


static func layout_saved(environment: Dictionary, scenario_id: String = "") -> bool:
	_ensure_loaded()
	var clean_scenario_id := scenario_id.strip_edges()
	if clean_scenario_id.is_empty():
		clean_scenario_id = active_scenario_id(environment)
	var key := room_key(environment)
	var user_room := _dict(_user_rooms.get(key, {}))
	var project_room := _dict(_project_rooms.get(key, {}))
	if clean_scenario_id.is_empty():
		if user_room.has("base_saved"):
			return bool(user_room.get("base_saved", false))
		return bool(project_room.get("base_saved", false))
	var user_layout := _dict(_dict(user_room.get("scenario_layouts", {})).get(clean_scenario_id, {}))
	if user_layout.has("saved"):
		return bool(user_layout.get("saved", false))
	var project_layout := _dict(_dict(project_room.get("scenario_layouts", {})).get(clean_scenario_id, {}))
	return bool(project_layout.get("saved", false))


static func coverage_snapshot() -> Dictionary:
	_ensure_loaded()
	_ensure_catalog()
	var saved_base: Dictionary = {}
	var saved_scenarios: Dictionary = {}
	var room_keys: Dictionary = {}
	for room_value in _project_rooms.keys():
		room_keys[str(room_value)] = true
	for room_value in _user_rooms.keys():
		room_keys[str(room_value)] = true
	for room_value in room_keys.keys():
		var key := str(room_value).strip_edges()
		var project_room := _dict(_project_rooms.get(key, {}))
		var user_room := _dict(_user_rooms.get(key, {}))
		var base_saved := bool(user_room.get("base_saved", false)) \
				if user_room.has("base_saved") else bool(project_room.get("base_saved", false))
		if base_saved:
			saved_base["%s::%s" % [key, BASE_LAYOUT_ID]] = true
		var project_layouts := _dict(project_room.get("scenario_layouts", {}))
		var user_layouts := _dict(user_room.get("scenario_layouts", {}))
		var scenario_ids: Dictionary = {}
		for scenario_value in project_layouts.keys():
			scenario_ids[str(scenario_value)] = true
		for scenario_value in user_layouts.keys():
			scenario_ids[str(scenario_value)] = true
		for scenario_value in scenario_ids.keys():
			var scenario_id := str(scenario_value).strip_edges()
			var project_layout := _dict(project_layouts.get(scenario_id, {}))
			var user_layout := _dict(user_layouts.get(scenario_id, {}))
			var scenario_saved := bool(user_layout.get("saved", false)) \
					if user_layout.has("saved") else bool(project_layout.get("saved", false))
			if not scenario_id.is_empty() and scenario_saved:
				saved_scenarios["%s::%s" % [key, scenario_id]] = true
	var expected_base := _array_to_set(_expected_base_layout_ids)
	var expected_scenarios := _array_to_set(_expected_scenario_layout_ids)
	var missing_base := _missing_ids(_expected_base_layout_ids, saved_base)
	var missing_scenarios := _missing_ids(_expected_scenario_layout_ids, saved_scenarios)
	var unexpected: Array = []
	for saved_id_value in saved_base.keys():
		if not expected_base.has(saved_id_value):
			unexpected.append(str(saved_id_value))
	for saved_id_value in saved_scenarios.keys():
		if not expected_scenarios.has(saved_id_value):
			unexpected.append(str(saved_id_value))
	unexpected.sort()
	var missing := missing_base.duplicate()
	missing.append_array(missing_scenarios)
	missing.sort()
	var missing_set := _array_to_set(missing)
	var next_missing_layout_id := ""
	for layout_id_value in _manual_pass_layout_order():
		var ordered_layout_id := str(layout_id_value)
		if missing_set.has(ordered_layout_id):
			next_missing_layout_id = ordered_layout_id
			break
	var saved_base_count := _expected_saved_count(_expected_base_layout_ids, saved_base)
	var saved_scenario_count := _expected_saved_count(_expected_scenario_layout_ids, saved_scenarios)
	return {
		"expected_base_layout_count": _expected_base_layout_ids.size(),
		"expected_scenario_layout_count": _expected_scenario_layout_ids.size(),
		"expected_layout_count": _expected_base_layout_ids.size() + _expected_scenario_layout_ids.size(),
		"saved_base_layout_count": saved_base_count,
		"saved_scenario_layout_count": saved_scenario_count,
		"saved_layout_count": saved_base_count + saved_scenario_count,
		"missing_base_layout_ids": missing_base,
		"missing_scenario_layout_ids": missing_scenarios,
		"missing_layout_ids": missing,
		"next_missing_layout_id": next_missing_layout_id,
		"unexpected_layout_ids": unexpected,
		"complete": missing.is_empty(),
	}


static func _manual_pass_layout_order() -> Array:
	var result: Array = []
	for base_layout_value in _expected_base_layout_ids:
		var base_layout_id := str(base_layout_value)
		result.append(base_layout_id)
		var separator := base_layout_id.rfind("::")
		var room_prefix := base_layout_id.left(separator + 2) if separator >= 0 else ""
		for scenario_layout_value in _expected_scenario_layout_ids:
			var scenario_layout_id := str(scenario_layout_value)
			if not room_prefix.is_empty() and scenario_layout_id.begins_with(room_prefix):
				result.append(scenario_layout_id)
	return result


static func reload() -> void:
	_loaded = false
	_project_rooms = {}
	_user_rooms = {}
	_ensure_loaded()
	_authority_revision += 1


static func user_path() -> String:
	var override := OS.get_environment(USER_PATH_ENV).strip_edges()
	if not override.is_empty():
		return override
	return PersistencePathsScript.file_path(USER_PATH, "developer_environment_placements.json")


static func project_path() -> String:
	var override := OS.get_environment(PROJECT_PATH_ENV).strip_edges()
	return PROJECT_PATH if override.is_empty() else override


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	# Player builds always use the shipped room layouts, even with old local edits.
	if PersistencePathsScript.distribution_build():
		_project_rooms = _read_rooms(PROJECT_PATH)
		_user_rooms = _read_rooms(user_path()) if BuildIdentity.developer_placement_tools_available() else {}
	else:
		_project_rooms = _read_rooms(project_path())
		_user_rooms = _read_rooms(user_path())


static func _read_rooms(path: String) -> Dictionary:
	var result := DurableStoreScript.read_json(path)
	if not result.ok:
		return {}
	var payload: Dictionary = result.data
	if _placement_payload_valid(payload):
		return _dict(payload.get("rooms", {}))
	# Only a primary may be recovered against the current slot catalog.
	if result.outcome != DurableStoreScript.OUTCOME_PRIMARY:
		return {}
	var recovered := _payload_recovered_for_catalog(payload)
	if not recovered.is_empty() and _placement_payload_valid(recovered):
		return _dict(recovered.get("rooms", {}))
	if not result.backup_loadable:
		return {}
	var strict := DurableStoreScript.read_json(path, _placement_payload_valid)
	return _dict(strict.data.get("rooms", {})) if strict.ok else {}


static func _payload_recovered_for_catalog(payload: Dictionary) -> Dictionary:
	_ensure_catalog()
	if int(payload.get("schema_version", 0)) != SCHEMA_VERSION \
			or typeof(payload.get("rooms", {})) != TYPE_DICTIONARY:
		return {}
	var recovered_rooms: Dictionary = {}
	for room_key_value in _dict(payload.get("rooms", {})).keys():
		var raw_room_key := str(room_key_value)
		var key := raw_room_key.strip_edges()
		if raw_room_key != key \
				or key.is_empty() \
				or not _surface_map_ids.has(key) \
				or not _expected_base_layout_ids.has("%s::%s" % [key, BASE_LAYOUT_ID]):
			continue
		var room_value: Variant = _dict(payload.get("rooms", {})).get(room_key_value)
		if typeof(room_value) != TYPE_DICTIONARY:
			continue
		var source_room := room_value as Dictionary
		var recovered_room: Dictionary = {}
		var expected_shared := _dict(_shared_slot_ids_by_room.get(key, {}))
		_recover_slot_fields(recovered_room, source_room, expected_shared)
		var shared_positions := _dict(recovered_room.get("slot_positions", {}))
		if typeof(source_room.get("base_saved", null)) == TYPE_BOOL:
			recovered_room["base_saved"] = bool(source_room.get("base_saved", false)) \
					and _position_ids_match(shared_positions, expected_shared)

		var recovered_layouts: Dictionary = {}
		for scenario_value in _dict(source_room.get("scenario_layouts", {})).keys():
			var raw_scenario_id := str(scenario_value)
			var scenario_id := raw_scenario_id.strip_edges()
			var exact_layout_id := "%s::%s" % [key, scenario_id]
			if raw_scenario_id != scenario_id \
					or scenario_id.is_empty() \
					or not _scenario_slot_ids_by_layout.has(exact_layout_id):
				continue
			var layout_value: Variant = _dict(source_room.get("scenario_layouts", {})).get(scenario_value)
			if typeof(layout_value) != TYPE_DICTIONARY:
				continue
			var source_layout := layout_value as Dictionary
			var expected_scenario := _dict(_scenario_slot_ids_by_layout.get(exact_layout_id, {}))
			var recovered_layout: Dictionary = {}
			_recover_slot_fields(recovered_layout, source_layout, expected_scenario)
			var scenario_positions := _dict(recovered_layout.get("slot_positions", {}))
			if typeof(source_layout.get("saved", null)) == TYPE_BOOL:
				recovered_layout["saved"] = bool(source_layout.get("saved", false)) \
						and _position_ids_match(shared_positions, expected_shared) \
						and _position_ids_match(scenario_positions, expected_scenario)
			if not recovered_layout.is_empty():
				recovered_layouts[scenario_id] = recovered_layout
		if not recovered_layouts.is_empty():
			recovered_room["scenario_layouts"] = recovered_layouts
		if not recovered_room.is_empty():
			recovered_rooms[key] = recovered_room
	return {"schema_version": SCHEMA_VERSION, "rooms": recovered_rooms}


static func _recover_slot_fields(target: Dictionary, source: Dictionary, expected_ids: Dictionary) -> void:
	for field in SLOT_FIELDS:
		var values := _catalog_slot_field(source.get(field, {}), expected_ids, field)
		if not values.is_empty():
			target[field] = values


static func _catalog_slot_field(value: Variant, expected_ids: Dictionary, field: String) -> Dictionary:
	var result: Dictionary = {}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for slot_value in (value as Dictionary).keys():
		var raw_slot_id := str(slot_value)
		var slot_id := raw_slot_id.strip_edges()
		if raw_slot_id != slot_id or slot_id.is_empty() or not expected_ids.has(slot_id):
			continue
		var normalized: Variant = _normalized_slot_value(field, (value as Dictionary).get(slot_value))
		if typeof(normalized) != TYPE_NIL:
			result[slot_id] = normalized
	return result


static func _placement_payload_valid(payload: Dictionary) -> bool:
	_ensure_catalog()
	if int(payload.get("schema_version", 0)) != SCHEMA_VERSION:
		return false
	if typeof(payload.get("rooms", {})) != TYPE_DICTIONARY:
		return false
	if payload.has("coverage") and typeof(payload.get("coverage")) != TYPE_DICTIONARY:
		return false
	if payload.has("report_metadata") and typeof(payload.get("report_metadata")) != TYPE_DICTIONARY:
		return false
	for room_key_value in _dict(payload.get("rooms", {})).keys():
		var raw_room_key := str(room_key_value)
		var room_key_value_clean := raw_room_key.strip_edges()
		if raw_room_key != room_key_value_clean or room_key_value_clean.is_empty() or not _surface_map_ids.has(room_key_value_clean):
			return false
		if not _expected_base_layout_ids.has("%s::%s" % [room_key_value_clean, BASE_LAYOUT_ID]):
			return false
		var room_value: Variant = _dict(payload.get("rooms", {})).get(room_key_value)
		if typeof(room_value) != TYPE_DICTIONARY or not _room_payload_valid(room_value as Dictionary, room_key_value_clean):
			return false
	return true


static func _room_payload_valid(room: Dictionary, key: String) -> bool:
	for field_value in room.keys():
		if str(field_value) not in SLOT_FIELDS and str(field_value) not in ["base_saved", "scenario_layouts"]:
			return false
	if room.has("base_saved") and typeof(room.get("base_saved")) != TYPE_BOOL:
		return false
	for field in SLOT_FIELDS:
		if room.has(field) and not _slot_field_valid(room.get(field), key, "", field):
			return false
	if bool(room.get("base_saved", false)) \
			and not _position_ids_match(room.get("slot_positions", {}), _dict(_shared_slot_ids_by_room.get(key, {}))):
		return false
	if room.has("scenario_layouts") and typeof(room.get("scenario_layouts")) != TYPE_DICTIONARY:
		return false
	for scenario_value in _dict(room.get("scenario_layouts", {})).keys():
		var raw_scenario_id := str(scenario_value)
		var scenario_id := raw_scenario_id.strip_edges()
		var exact_layout_id := "%s::%s" % [key, scenario_id]
		if raw_scenario_id != scenario_id or scenario_id.is_empty() or not _scenario_slot_ids_by_layout.has(exact_layout_id):
			return false
		var layout_value: Variant = _dict(room.get("scenario_layouts", {})).get(scenario_value)
		if typeof(layout_value) != TYPE_DICTIONARY:
			return false
		var scenario_layout := layout_value as Dictionary
		for field_value in scenario_layout.keys():
			if str(field_value) not in SLOT_FIELDS and str(field_value) != "saved":
				return false
		if scenario_layout.has("saved") and typeof(scenario_layout.get("saved")) != TYPE_BOOL:
			return false
		for field in SLOT_FIELDS:
			if scenario_layout.has(field) and not _slot_field_valid(scenario_layout.get(field), key, scenario_id, field):
				return false
		if bool(scenario_layout.get("saved", false)):
			if not _position_ids_match(room.get("slot_positions", {}), _dict(_shared_slot_ids_by_room.get(key, {}))):
				return false
			if not _position_ids_match(scenario_layout.get("slot_positions", {}), _dict(_scenario_slot_ids_by_layout.get(exact_layout_id, {}))):
				return false
	return true


static func _slot_field_valid(value: Variant, key: String, scenario_id: String, field: String) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var expected_scope := "shared" if scenario_id.is_empty() else "scenario"
	var shared := _dict(_shared_slot_ids_by_room.get(key))
	var scenario := _dict(_scenario_slot_ids_by_layout.get("%s::%s" % [key, scenario_id]))
	for slot_value in value as Dictionary:
		var raw_slot_id := str(slot_value)
		var slot_id := raw_slot_id.strip_edges()
		if raw_slot_id != slot_id or slot_id.is_empty() or _catalog_slot_scope(slot_id, shared, scenario_id, scenario) != expected_scope:
			return false
		if not _slot_value_valid(field, (value as Dictionary).get(slot_value)):
			return false
	return true


static func _slot_value_valid(field: String, value: Variant) -> bool:
	if field == SLOT_LAYER_FIELD:
		return _numeric(value) and is_equal_approx(float(value), roundf(float(value))) and int(value) in SLOT_LAYER_VALUES
	if field == SLOT_SCALE_FIELD:
		return _scale_valid(value)
	if value is Vector2i:
		return true
	if value is Vector2:
		return value.is_finite()
	return value is Array and value.size() == 2 \
			and _numeric(value[0]) and _numeric(value[1]) \
			and is_finite(float(value[0])) and is_finite(float(value[1]))


static func _normalized_slot_value(field: String, value: Variant) -> Variant:
	if not _slot_value_valid(field, value):
		return null
	if field == SLOT_LAYER_FIELD:
		return int(value)
	if field == SLOT_SCALE_FIELD:
		return snappedf(float(value), 0.01)
	return [snappedf(float(value[0]), 1.0), snappedf(float(value[1]), 1.0)]


static func _position_ids_match(value: Variant, expected_ids: Dictionary) -> bool:
	var positions := _dict(value)
	if positions.size() != expected_ids.size():
		return false
	for slot_id_value in expected_ids.keys():
		if not positions.has(slot_id_value):
			return false
	return true


static func _room_slot_overrides(rooms: Dictionary, environment: Dictionary, field: String) -> Dictionary:
	var key := room_key(environment)
	var room := _dict(rooms.get(key, {}))
	var result := _dict(room.get(field, {})).duplicate(true)
	var scenario_id := active_scenario_id(environment)
	if not scenario_id.is_empty():
		var scenario_layout := _dict(_dict(room.get("scenario_layouts", {})).get(scenario_id, {}))
		result.merge(_dict(scenario_layout.get(field, {})), true)
	return result


static func _scenario_positions(
	rooms: Dictionary,
	key: String,
	scenario_id: String,
	field: String
) -> Dictionary:
	var room := _dict(rooms.get(key, {}))
	var scenario_layout := _dict(_dict(room.get("scenario_layouts", {})).get(scenario_id, {}))
	return _dict(scenario_layout.get(field, {})).duplicate(true)


static func _slot_scope(key: String, scenario_id: String, slot_id: String) -> String:
	_ensure_catalog()
	var shared := _dict(_shared_slot_ids_by_room.get(key))
	var scenario := _dict(_scenario_slot_ids_by_layout.get("%s::%s" % [key, scenario_id]))
	return _catalog_slot_scope(slot_id, shared, scenario_id, scenario)


static func _catalog_slot_scope(slot_id: String, shared: Dictionary, scenario_id: String, scenario: Dictionary) -> String:
	if shared.has(slot_id):
		return "shared"
	if slot_id.get_slice(".", 0) != "scenario":
		return "unsupported"
	if scenario_id.is_empty():
		return "scenario_missing"
	return "scenario" if scenario.has(slot_id) else "unsupported"


static func _supported_slot_id(slot_id: String) -> bool:
	return slot_id.get_slice(".", 0) in ["fixed", "event", "scenario", "exit"]


static func _ensure_catalog() -> void:
	if not _catalog_loaded:
		# The workshop can request coverage before the first room opens.
		index_catalog(_read_resource_json(PLACEMENT_SURFACES_PATH), _read_resource_json(SCENARIO_LAYOUTS_PATH))


static func index_catalog(surfaces: Dictionary, authority: Dictionary) -> void:
	if _catalog_loaded:
		return
	_catalog_loaded = true
	_surface_map_ids = {}
	_shared_slot_ids_by_room = {}
	_runtime_reserve_ids_by_room = {}
	_catalog_scenario_ids_by_room = {}
	_scenario_slot_ids_by_layout = {}
	_expected_base_layout_ids = []
	_expected_scenario_layout_ids = []
	var surface_scenario_slot_ids: Dictionary = {}
	var authored_base_layout_ids := _array_to_set(_array(authority.get("base_layout_ids", [])))
	for map_value in _array(surfaces.get("maps", [])):
		var surface_map := _dict(map_value)
		var map_id := str(surface_map.get("id", "")).strip_edges()
		if map_id.is_empty():
			continue
		_surface_map_ids[map_id] = true
		_catalog_scenario_ids_by_room[map_id] = {}
		var base_layout_id := "%s::%s" % [map_id, BASE_LAYOUT_ID]
		if authored_base_layout_ids.has(map_id):
			_expected_base_layout_ids.append(base_layout_id)
		var shared_ids: Dictionary = {}
		for field in ["fixed_slots", "event_slots", "exit_slots"]:
			for slot_value in _array(surface_map.get(field, [])):
				var shared_slot_id := str(_dict(slot_value).get("id", "")).strip_edges()
				if not shared_slot_id.is_empty():
					shared_ids[shared_slot_id] = true
		var reserves: Dictionary = {}
		var scenario_ids: Dictionary = {}
		for slot_value in _array(surface_map.get("scenario_slots", [])):
			var slot := _dict(slot_value)
			var slot_id := str(slot.get("id", "")).strip_edges()
			if slot_id.is_empty():
				continue
			scenario_ids[slot_id] = true
			if bool(slot.get("runtime_reserve", false)):
				reserves[slot_id] = true
				shared_ids[slot_id] = true
		_shared_slot_ids_by_room[map_id] = shared_ids
		surface_scenario_slot_ids[map_id] = scenario_ids
		_runtime_reserve_ids_by_room[map_id] = reserves
	_expected_base_layout_ids.sort()
	for layout_value in _array(authority.get("layouts", [])):
		var layout := _dict(layout_value)
		var map_id := str(layout.get("map_id", "")).strip_edges()
		var scenario_id := str(layout.get("scenario_id", "")).strip_edges()
		if map_id.is_empty() or scenario_id.is_empty() or not _surface_map_ids.has(map_id):
			continue
		var exact_layout_id := "%s::%s" % [map_id, scenario_id]
		_expected_scenario_layout_ids.append(exact_layout_id)
		var room_scenarios := _dict(_catalog_scenario_ids_by_room.get(map_id, {})).duplicate(true)
		room_scenarios[scenario_id] = true
		_catalog_scenario_ids_by_room[map_id] = room_scenarios
		var exact_ids: Dictionary = {}
		for slot_value in _array(layout.get("scenario_slots", [])):
			var slot_id := str(_dict(slot_value).get("id", "")).strip_edges()
			if not slot_id.is_empty():
				exact_ids[slot_id] = true
		_scenario_slot_ids_by_layout[exact_layout_id] = exact_ids
	_expected_scenario_layout_ids.sort()
	# Maps without catalog scenarios have one base authoring context.
	for map_id_value in _surface_map_ids.keys():
		var map_id := str(map_id_value)
		if _dict(_catalog_scenario_ids_by_room.get(map_id, {})).is_empty():
			var shared_ids := _dict(_shared_slot_ids_by_room.get(map_id, {})).duplicate(true)
			shared_ids.merge(_dict(surface_scenario_slot_ids.get(map_id, {})), true)
			_shared_slot_ids_by_room[map_id] = shared_ids


static func _read_resource_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _array_to_set(values: Array) -> Dictionary:
	var result: Dictionary = {}
	for value in values:
		result[str(value)] = true
	return result


static func _missing_ids(expected: Array, saved: Dictionary) -> Array:
	var result: Array = []
	for value in expected:
		if not saved.has(str(value)):
			result.append(str(value))
	return result


static func _expected_saved_count(expected: Array, saved: Dictionary) -> int:
	var result := 0
	for value in expected:
		if saved.has(str(value)):
			result += 1
	return result


static func _numeric(value: Variant) -> bool:
	return value is int or value is float


static func _scale_valid(value: Variant) -> bool:
	if not _numeric(value):
		return false
	var scale := float(value)
	return is_finite(scale) and scale >= SLOT_SCALE_MIN and scale <= SLOT_SCALE_MAX


static func _array(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
