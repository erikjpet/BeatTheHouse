extends "res://scripts/core/rooms/developer_placement_store.gd"

# Load placement editing and export only with the room workshop.
const REPORT_PATH := "user://BeatTheHouse_environment_slot_placement_changes.json"
const REPORT_PATH_ENV := "BTH_DEVELOPER_PLACEMENT_REPORT_PATH"
const BuildIdentityScript := preload("res://scripts/core/build_identity.gd")


# Room undo restores completion markers as well as coordinates.
static func capture_user_room_state(environment: Dictionary) -> Dictionary:
	_ensure_loaded()
	var key := room_key(environment)
	if key.is_empty():
		return {}
	return {
		"room_key": key,
		"had_room": _user_rooms.has(key),
		"room": _dict(_user_rooms.get(key, {})).duplicate(true),
	}


static func _persist_room_change(key: String, had_previous_room: bool, previous_room: Dictionary) -> Error:
	var save_error := _write_payload(user_path(), _user_rooms)
	if save_error != OK:
		if had_previous_room:
			_user_rooms[key] = previous_room
		else:
			_user_rooms.erase(key)
	else:
		_authority_revision += 1
	return save_error


static func restore_user_room_state(state: Dictionary) -> Dictionary:
	_ensure_loaded()
	var raw_key := str(state.get("room_key", ""))
	var key := raw_key.strip_edges()
	var had_room := bool(state.get("had_room", false))
	var room_value: Variant = state.get("room", {})
	if raw_key != key \
			or key.is_empty() \
			or not _surface_map_ids.has(key) \
			or not _expected_base_layout_ids.has("%s::%s" % [key, BASE_LAYOUT_ID]) \
			or (had_room and (typeof(room_value) != TYPE_DICTIONARY or not _room_payload_valid(room_value as Dictionary, key))):
		return {"ok": false, "error": "The placement undo record is no longer valid."}
	var had_previous_room := _user_rooms.has(key)
	var previous_room := _dict(_user_rooms.get(key, {})).duplicate(true)
	if had_room:
		_user_rooms[key] = (room_value as Dictionary).duplicate(true)
	else:
		_user_rooms.erase(key)
	var save_error := _persist_room_change(key, had_previous_room, previous_room)
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not save the restored placement state.",
		"path": user_path(),
		"room_key": key,
	}


static func save_slot_layer(environment: Dictionary, slot_id: String, layer: int) -> Dictionary:
	if layer not in SLOT_LAYER_VALUES:
		return {"ok": false, "error": "Placement slot and layer must be valid."}
	return _save_slot_attribute(environment, slot_id, SLOT_LAYER_FIELD, layer)


static func save_slot_scale(environment: Dictionary, slot_id: String, scale: float) -> Dictionary:
	var normalized_scale := snappedf(scale, 0.01)
	if not is_finite(scale) or normalized_scale < SLOT_SCALE_MIN or normalized_scale > SLOT_SCALE_MAX:
		return {"ok": false, "error": "Placement slot and scale must be valid."}
	return _save_slot_attribute(environment, slot_id, SLOT_SCALE_FIELD, normalized_scale)


static func _save_slot_attribute(environment: Dictionary, slot_id: String, field: String, value: Variant) -> Dictionary:
	var is_layer := field == SLOT_LAYER_FIELD
	var key := room_key(environment)
	var clean_id := slot_id.strip_edges()
	if key.is_empty() or clean_id.is_empty():
		return {"ok": false, "error": "Placement slot and %s must be valid." % ("layer" if is_layer else "scale")}
	var scenario_id := active_scenario_id(environment)
	var scope := _slot_scope(key, scenario_id, clean_id)
	if scope == "scenario_missing":
		return {"ok": false, "error": "Scenario-specific placement requires an active scenario."}
	if scope == "unsupported":
		return {"ok": false, "error": "Unsupported placement slot family."}
	_ensure_loaded()
	var had_previous_room := _user_rooms.has(key)
	var previous_room := _dict(_user_rooms.get(key, {}))
	var room := previous_room.duplicate(true)
	if scope == "shared":
		var values := _dict(room.get(field, {})).duplicate(true)
		var changed := _slot_attribute_changed(is_layer, values.get(clean_id, null), value)
		values[clean_id] = value
		room[field] = values
		if changed:
			room = _invalidate_shared_layout_completion(key, room)
	else:
		var layouts := _dict(room.get("scenario_layouts", {})).duplicate(true)
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		var values := _dict(scenario_layout.get(field, {})).duplicate(true)
		var changed := _slot_attribute_changed(is_layer, values.get(clean_id, null), value)
		values[clean_id] = value
		scenario_layout[field] = values
		if changed:
			scenario_layout["saved"] = false
		layouts[scenario_id] = scenario_layout
		room["scenario_layouts"] = layouts
	_user_rooms[key] = room
	var save_error := _persist_room_change(key, had_previous_room, previous_room)
	var result := {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not save the slot %s." % ("draw layer" if is_layer else "object scale"),
		"path": user_path(),
		"room_key": key,
		"scenario_id": scenario_id if scope == "scenario" else "",
		"scope": scope,
		"slot_id": clean_id,
	}
	result["layer" if is_layer else "scale"] = value
	return result


static func _slot_attribute_changed(is_layer: bool, previous: Variant, value: Variant) -> bool:
	if is_layer:
		return previous == null or int(previous) != int(value)
	return not is_equal_approx(1.0 if previous == null else float(previous), float(value))


static func save_position(
	environment: Dictionary,
	field: String,
	object_id: String,
	position: Vector2
) -> Dictionary:
	if field not in POSITION_FIELDS:
		return {"ok": false, "error": "Unsupported placement collection."}
	var key := room_key(environment)
	var clean_id := object_id.strip_edges()
	if key.is_empty() or clean_id.is_empty() or not is_finite(position.x) or not is_finite(position.y):
		return {"ok": false, "error": "Placement identity and position must be valid."}
	var scenario_id := active_scenario_id(environment)
	var scope := _slot_scope(key, scenario_id, clean_id)
	if scope == "scenario_missing":
		return {"ok": false, "error": "Scenario-specific placement requires an active scenario."}
	if scope == "unsupported":
		return {"ok": false, "error": "Unsupported placement slot family."}
	_ensure_loaded()
	var had_previous_room := _user_rooms.has(key)
	var previous_room := _dict(_user_rooms.get(key, {}))
	var room := previous_room.duplicate(false)
	var normalized := [snappedf(position.x, 1.0), snappedf(position.y, 1.0)]
	if scope == "shared":
		var previous_effective := _effective_shared_positions(key, room, field)
		var slots := _dict(room.get(field, {})).duplicate(true)
		slots[clean_id] = normalized
		room[field] = slots
		if previous_effective != _effective_shared_positions(key, room, field):
			room = _invalidate_shared_layout_completion(key, room)
		room = _reconcile_project_completion_shadows(key, room, field)
	else:
		var layouts := _dict(room.get("scenario_layouts", {})).duplicate(true)
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		var slots := _dict(scenario_layout.get(field, {})).duplicate(true)
		var previous_effective := _effective_scenario_positions(
			key, scenario_id, slots, field
		)
		slots[clean_id] = normalized
		scenario_layout[field] = slots
		if previous_effective != _effective_scenario_positions(key, scenario_id, slots, field):
			var geometry_differs := _shared_geometry_differs_from_project(key, room, field) \
					or _scenario_geometry_differs_from_project(key, scenario_id, slots, field)
			if geometry_differs:
				scenario_layout["saved"] = false
			else:
				scenario_layout.erase("saved")
		layouts[scenario_id] = scenario_layout
		room["scenario_layouts"] = layouts
	_user_rooms[key] = room
	var save_error := _persist_room_change(key, had_previous_room, previous_room)
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not save developer placement overrides.",
		"path": user_path(),
		"room_key": key,
		"layout_id": "%s::%s" % [key, BASE_LAYOUT_ID if scope == "shared" else scenario_id],
		"scenario_id": scenario_id if scope == "scenario" else "",
		"scope": scope,
		"field": field,
		"object_id": clean_id,
		"position": normalized,
	}


static func clear_position(environment: Dictionary, field: String, object_id: String) -> Dictionary:
	if field not in POSITION_FIELDS:
		return {"ok": false, "error": "Unsupported placement collection."}
	var key := room_key(environment)
	var clean_id := object_id.strip_edges()
	if key.is_empty() or clean_id.is_empty():
		return {"ok": false, "error": "Placement identity must be valid."}
	var scenario_id := active_scenario_id(environment)
	var scope := _slot_scope(key, scenario_id, clean_id)
	if scope == "scenario_missing":
		return {"ok": false, "error": "Scenario-specific placement requires an active scenario."}
	if scope == "unsupported":
		return {"ok": false, "error": "Unsupported placement slot family."}
	_ensure_loaded()
	var had_previous_room := _user_rooms.has(key)
	var previous_room := _dict(_user_rooms.get(key, {}))
	var room := previous_room.duplicate(false)
	if scope == "shared":
		var previous_effective := _effective_shared_positions(key, room, field)
		var slots := _dict(room.get(field, {})).duplicate(true)
		slots.erase(clean_id)
		if slots.is_empty():
			room.erase(field)
		else:
			room[field] = slots
		if previous_effective != _effective_shared_positions(key, room, field):
			room = _invalidate_shared_layout_completion(key, room)
		room = _reconcile_project_completion_shadows(key, room, field)
	else:
		var layouts := _dict(room.get("scenario_layouts", {})).duplicate(true)
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		var had_completion_shadow := scenario_layout.has("saved")
		var slots := _dict(scenario_layout.get(field, {})).duplicate(true)
		slots.erase(clean_id)
		if slots.is_empty():
			scenario_layout.erase(field)
		else:
			scenario_layout[field] = slots
		var project_layout := _dict(
			_dict(_dict(_project_rooms.get(key, {})).get("scenario_layouts", {})).get(scenario_id, {})
		)
		var geometry_differs := _shared_geometry_differs_from_project(key, room, field) \
				or _scenario_geometry_differs_from_project(key, scenario_id, slots, field)
		if geometry_differs and (
			had_completion_shadow
			or bool(project_layout.get("saved", false))
			or not slots.is_empty()
		):
			scenario_layout["saved"] = false
		else:
			scenario_layout.erase("saved")
		if scenario_layout.is_empty():
			layouts.erase(scenario_id)
		else:
			layouts[scenario_id] = scenario_layout
		if layouts.is_empty():
			room.erase("scenario_layouts")
		else:
			room["scenario_layouts"] = layouts
		room = _reconcile_project_completion_shadows(key, room, field)
	if room.is_empty():
		_user_rooms.erase(key)
	else:
		_user_rooms[key] = room
	var save_error := _persist_room_change(key, had_previous_room, previous_room)
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not reset the developer placement.",
		"path": user_path(),
		"room_key": key,
		"layout_id": "%s::%s" % [key, BASE_LAYOUT_ID if scope == "shared" else scenario_id],
		"scenario_id": scenario_id if scope == "scenario" else "",
		"scope": scope,
		"field": field,
		"object_id": clean_id,
	}


static func save_layout(
	environment: Dictionary,
	full_positions: Dictionary,
	field: String = "slot_positions"
) -> Dictionary:
	if field not in POSITION_FIELDS:
		return _save_layout_error("Unsupported placement collection.")
	var key := room_key(environment)
	if key.is_empty():
		return _save_layout_error("Environment placement identity must be valid.")
	var scenario_id := active_scenario_id(environment)
	_ensure_catalog()
	if not _surface_map_ids.has(key):
		return _save_layout_error("The current environment has no authored placement layout.")
	if not scenario_id.is_empty() \
			and not _dict(_catalog_scenario_ids_by_room.get(key, {})).has(scenario_id):
		return _save_layout_error("The current scenario has no authored placement layout.")
	if scenario_id.is_empty() and not _expected_base_layout_ids.has("%s::%s" % [key, BASE_LAYOUT_ID]):
		return _save_layout_error("The current environment is a source template, not a playable placement layout.")
	var shared_positions: Dictionary = {}
	var scenario_positions: Dictionary = {}
	var ignored_slot_ids: Array = []
	var slot_ids := full_positions.keys()
	slot_ids.sort()
	for slot_value in slot_ids:
		var slot_id := str(slot_value).strip_edges()
		var normalized: Variant = _normalized_slot_value(field, full_positions.get(slot_value))
		if slot_id.is_empty() or normalized == null:
			return _save_layout_error("Every saved slot requires a valid identity and finite position.", [slot_id])
		var scope := _slot_scope(key, scenario_id, slot_id)
		if scope == "shared":
			shared_positions[slot_id] = normalized
		elif scope == "scenario":
			scenario_positions[slot_id] = normalized
		else:
			ignored_slot_ids.append(slot_id)
	if not ignored_slot_ids.is_empty():
		return _save_layout_error("The layout contains slot identities outside its authored placement authority.", ignored_slot_ids)
	var missing_slot_ids: Array = []
	for slot_id_value in _dict(_shared_slot_ids_by_room.get(key, {})).keys():
		if not shared_positions.has(slot_id_value):
			missing_slot_ids.append(str(slot_id_value))
	if not scenario_id.is_empty():
		var exact_layout_id := "%s::%s" % [key, scenario_id]
		for slot_id_value in _dict(_scenario_slot_ids_by_layout.get(exact_layout_id, {})).keys():
			if not scenario_positions.has(slot_id_value):
				missing_slot_ids.append(str(slot_id_value))
	if not missing_slot_ids.is_empty():
		missing_slot_ids.sort()
		return _save_layout_error("The layout snapshot is missing authored slots.", missing_slot_ids)
	_ensure_loaded()
	var had_previous_room := _user_rooms.has(key)
	var previous_room := _dict(_user_rooms.get(key, {}))
	var room := previous_room.duplicate(false)
	var previous_shared_positions := _dict(
		_dict(_project_rooms.get(key, {})).get(field, {})
	).duplicate(true)
	previous_shared_positions.merge(_dict(room.get(field, {})), true)
	var shared_positions_changed := previous_shared_positions != shared_positions
	if shared_positions.is_empty():
		room.erase(field)
	else:
		room[field] = shared_positions
	if shared_positions_changed:
		room = _invalidate_shared_layout_completion(key, room)
	var scope := "base"
	if scenario_id.is_empty():
		room["base_saved"] = true
	else:
		scope = "scenario"
		var layouts := _dict(room.get("scenario_layouts", {})).duplicate(true)
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		if scenario_positions.is_empty():
			scenario_layout.erase(field)
		else:
			scenario_layout[field] = scenario_positions
		scenario_layout["saved"] = true
		layouts[scenario_id] = scenario_layout
		room["scenario_layouts"] = layouts
	room = _reconcile_project_completion_shadows(key, room, field)
	_user_rooms[key] = room
	var save_error := _persist_room_change(key, had_previous_room, previous_room)
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not save the complete environment layout.",
		"path": user_path(),
		"room_key": key,
		"layout_id": "%s::%s" % [key, BASE_LAYOUT_ID if scenario_id.is_empty() else scenario_id],
		"scenario_id": scenario_id,
		"scope": scope,
		"saved": save_error == OK,
		"shared_slot_count": shared_positions.size(),
		"scenario_slot_count": scenario_positions.size(),
		"slot_count": shared_positions.size() + scenario_positions.size(),
		"ignored_slot_ids": ignored_slot_ids,
	}


static func _invalidate_shared_layout_completion(key: String, room: Dictionary) -> Dictionary:
	var result := room.duplicate(true)
	result["base_saved"] = false
	var layouts := _dict(result.get("scenario_layouts", {})).duplicate(true)
	var project_layouts := _dict(_dict(_project_rooms.get(key, {})).get("scenario_layouts", {}))
	var scenario_ids: Dictionary = {}
	for scenario_value in _dict(_catalog_scenario_ids_by_room.get(key, {})).keys():
		scenario_ids[str(scenario_value)] = true
	for scenario_value in layouts.keys():
		scenario_ids[str(scenario_value)] = true
	for scenario_value in project_layouts.keys():
		scenario_ids[str(scenario_value)] = true
	for scenario_value in scenario_ids.keys():
		var scenario_id := str(scenario_value).strip_edges()
		if scenario_id.is_empty():
			continue
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		var project_layout := _dict(project_layouts.get(scenario_id, {}))
		var was_saved := bool(scenario_layout.get("saved", false)) \
				if scenario_layout.has("saved") else bool(project_layout.get("saved", false))
		if not was_saved:
			continue
		scenario_layout["saved"] = false
		layouts[scenario_id] = scenario_layout
	if layouts.is_empty():
		result.erase("scenario_layouts")
	else:
		result["scenario_layouts"] = layouts
	return result


# Completion depends on geometry, including unchanged local rows.
static func _reconcile_project_completion_shadows(
	key: String,
	room: Dictionary,
	field: String = "slot_positions"
) -> Dictionary:
	var result := room.duplicate(true)
	var shared_differs := _shared_geometry_differs_from_project(key, result, field)
	var local_shared_complete := _position_ids_match(
		result.get(field, {}),
		_dict(_shared_slot_ids_by_room.get(key, {}))
	)
	if result.has("base_saved"):
		if bool(result.get("base_saved", false)) and not local_shared_complete:
			if shared_differs:
				result["base_saved"] = false
			else:
				result.erase("base_saved")
		elif not bool(result.get("base_saved", false)) and not shared_differs:
			result.erase("base_saved")
	var layouts := _dict(result.get("scenario_layouts", {})).duplicate(true)
	for scenario_value in layouts.keys():
		var scenario_id := str(scenario_value)
		var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
		var scenario_differs := _scenario_geometry_differs_from_project(
			key,
			scenario_id,
			_dict(scenario_layout.get(field, {})),
			field
		)
		var exact_layout_id := "%s::%s" % [key, scenario_id]
		var local_scenario_complete := _position_ids_match(
			scenario_layout.get(field, {}),
			_dict(_scenario_slot_ids_by_layout.get(exact_layout_id, {}))
		)
		if scenario_layout.has("saved"):
			if bool(scenario_layout.get("saved", false)) \
					and (not local_shared_complete or not local_scenario_complete):
				if shared_differs or scenario_differs:
					scenario_layout["saved"] = false
				else:
					scenario_layout.erase("saved")
			elif not bool(scenario_layout.get("saved", false)) \
					and not shared_differs \
					and not scenario_differs:
				scenario_layout.erase("saved")
		if scenario_layout.is_empty():
			layouts.erase(scenario_id)
		else:
			layouts[scenario_id] = scenario_layout
	if layouts.is_empty():
		result.erase("scenario_layouts")
	else:
		result["scenario_layouts"] = layouts
	return result


static func _shared_geometry_differs_from_project(
	key: String,
	room: Dictionary,
	field: String = "slot_positions"
) -> bool:
	var project_positions := _dict(
		_dict(_project_rooms.get(key, {})).get(field, {})
	)
	return _effective_shared_positions(key, room, field) != project_positions


static func _effective_shared_positions(
	key: String,
	room: Dictionary,
	field: String = "slot_positions"
) -> Dictionary:
	var result := _dict(
		_dict(_project_rooms.get(key, {})).get(field, {})
	).duplicate(true)
	result.merge(_dict(room.get(field, {})), true)
	return result


static func _scenario_geometry_differs_from_project(
	key: String,
	scenario_id: String,
	local_positions: Dictionary,
	field: String = "slot_positions"
) -> bool:
	var project_positions := _scenario_positions(
		_project_rooms, key, scenario_id, field
	)
	return _effective_scenario_positions(key, scenario_id, local_positions, field) != project_positions


static func _effective_scenario_positions(
	key: String,
	scenario_id: String,
	local_positions: Dictionary,
	field: String = "slot_positions"
) -> Dictionary:
	var result := _scenario_positions(
		_project_rooms, key, scenario_id, field
	).duplicate(true)
	result.merge(local_positions, true)
	return result


static func promote_user_overrides() -> Dictionary:
	_ensure_loaded()
	var merged := _merged_effective_rooms()
	var output_path := project_path()
	var save_error := _write_payload(output_path, merged)
	var local_clear_error := OK
	if save_error == OK:
		_project_rooms = merged
		# Clear local snapshots before they can mask project edits.
		local_clear_error = _write_payload(user_path(), {})
		if local_clear_error == OK:
			_user_rooms = {}
		_authority_revision += 1
	var warning := ""
	if save_error == OK and local_clear_error != OK:
		warning = "The project placement was saved, but the machine-local shadow could not be cleared; clear it before reviewing build parity."
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "The project placement file is not writable in this build. The local locked placement is still saved.",
		"warning": warning,
		"path": output_path,
		"room_count": merged.size(),
		"slot_count": _slot_count(merged),
		"local_cleared": save_error == OK and local_clear_error == OK,
	}


# Web stages compact JSON. Reports still identify the authored source bytes.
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


static func _supported_slot_id(slot_id: String) -> bool:
	return slot_id.get_slice(".", 0) in ["fixed", "event", "scenario", "exit"]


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


static func _layout_source_sha256(path: String) -> String:
	var manifest := BuildIdentityScript.manifest()
	if manifest.get("platform") == "web":
		var digest := str(manifest.get(path.get_file().get_basename() + "_sha256", ""))
		if digest.length() == 64 and digest.is_valid_hex_number(false):
			return digest
	return FileAccess.get_sha256(path)


static func export_user_overrides() -> Dictionary:
	_ensure_loaded()
	# Export reviewed coordinates with inherited completion authority.
	var local_rooms := _exportable_user_rooms()
	var exported_rooms := _exportable_effective_rooms()
	var coverage := coverage_snapshot()
	var output_path := report_path()
	var absolute_path := ProjectSettings.globalize_path(output_path)
	var slot_count := _slot_count(exported_rooms)
	var local_slot_count := _slot_count(local_rooms)
	var build_identity := BuildIdentityScript.telemetry_identity()
	var report_metadata := {
		"schema": "beat_the_house.environment_placement_report/v1",
		"report_scope": "effective_reviewed_authority",
		"generated_at_utc": Time.get_datetime_string_from_system(true, true),
		"build_version": BuildIdentityScript.display_version(),
		"source_commit": str(build_identity.get("source_commit", "")),
		"source_tree": str(build_identity.get("source_tree", "")),
		"platform": str(build_identity.get("platform", OS.get_name())),
		"identity_source": str(build_identity.get("identity_source", "development_source")),
		"placement_surfaces_sha256": _layout_source_sha256(PLACEMENT_SURFACES_PATH),
		"scenario_slot_layouts_sha256": _layout_source_sha256(SCENARIO_LAYOUTS_PATH),
		"effective_room_count": exported_rooms.size(),
		"effective_slot_count": slot_count,
		"local_room_count": local_rooms.size(),
		"local_slot_count": local_slot_count,
	}
	var save_error := _write_payload(output_path, exported_rooms, {
		"coverage": coverage,
		"report_metadata": report_metadata,
	})
	var warning := ""
	if save_error == OK:
		var backup_absolute := ProjectSettings.globalize_path(DurableStoreScript.backup_path(output_path))
		if FileAccess.file_exists(backup_absolute):
			var backup_error := DirAccess.remove_absolute(backup_absolute)
			if backup_error != OK:
				warning = "The current report was exported, but its older backup could not be removed."
	return {
		"ok": save_error == OK,
		"error": "" if save_error == OK else "Could not export the environment slot placement report.",
		"warning": warning,
		"path": output_path,
		"absolute_path": absolute_path,
		"room_count": exported_rooms.size(),
		"slot_count": slot_count,
		"local_room_count": local_rooms.size(),
		"local_slot_count": local_slot_count,
		"report_metadata": report_metadata,
		"coverage": coverage,
		"saved_layout_count": int(coverage.get("saved_layout_count", 0)),
		"expected_layout_count": int(coverage.get("expected_layout_count", 0)),
		"missing_layout_count": _array(coverage.get("missing_layout_ids", [])).size(),
		"complete": bool(coverage.get("complete", false)),
	}


static func report_path() -> String:
	var override := OS.get_environment(REPORT_PATH_ENV).strip_edges()
	if not override.is_empty():
		return override
	return PersistencePathsScript.file_path(
		REPORT_PATH,
		"BeatTheHouse_environment_slot_placement_changes.json"
	)


static func _write_payload(path: String, rooms: Dictionary, extra_fields: Dictionary = {}) -> Error:
	if PersistencePathsScript.distribution_build():
		if not BuildIdentity.developer_placement_tools_available() or path == project_path() \
				or not path.begins_with(PersistencePathsScript.WEB_DISTRIBUTION_ROOT + "/") \
				or path not in [user_path(), report_path()]:
			return ERR_UNAVAILABLE
	var payload := {"schema_version": SCHEMA_VERSION, "rooms": rooms}
	payload.merge(extra_fields, true)
	var result := DurableStoreScript.write_json(
		path,
		payload,
		func(value: Dictionary) -> bool: return _placement_payload_valid(value)
	)
	return int(result.get("error", FAILED))


static func _exportable_user_rooms() -> Dictionary:
	return _exportable_rooms(_user_rooms)


static func _exportable_effective_rooms() -> Dictionary:
	return _exportable_rooms(_merged_effective_rooms())


static func _merged_effective_rooms() -> Dictionary:
	var merged := _project_rooms.duplicate(true)
	var authored_keys := _user_rooms.keys()
	authored_keys.sort()
	for key_value in authored_keys:
		var key := str(key_value)
		var room := _dict(merged.get(key, {})).duplicate(true)
		var authored_room := _dict(_user_rooms.get(key, {}))
		_merge_slot_fields(room, authored_room)
		if authored_room.has("base_saved"):
			room["base_saved"] = bool(authored_room.get("base_saved", false))
		var layouts := _dict(room.get("scenario_layouts", {})).duplicate(true)
		var authored_layouts := _dict(authored_room.get("scenario_layouts", {}))
		var scenario_ids := authored_layouts.keys()
		scenario_ids.sort()
		for scenario_value in scenario_ids:
			var scenario_id := str(scenario_value)
			var scenario_layout := _dict(layouts.get(scenario_id, {})).duplicate(true)
			var authored_layout := _dict(authored_layouts.get(scenario_id, {}))
			_merge_slot_fields(scenario_layout, authored_layout)
			if authored_layout.has("saved"):
				scenario_layout["saved"] = bool(authored_layout.get("saved", false))
			layouts[scenario_id] = scenario_layout
		if layouts.is_empty():
			room.erase("scenario_layouts")
		else:
			room["scenario_layouts"] = layouts
		if room.is_empty():
			merged.erase(key)
		else:
			merged[key] = room
	return merged


static func _merge_slot_fields(target: Dictionary, authored: Dictionary) -> void:
	for field in SLOT_FIELDS:
		var values := _dict(target.get(field, {})).duplicate(true)
		values.merge(_dict(authored.get(field, {})), true)
		if values.is_empty():
			target.erase(field)
		else:
			target[field] = values


static func _exportable_rooms(source_rooms: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var room_keys := source_rooms.keys()
	room_keys.sort()
	for key_value in room_keys:
		var key := str(key_value).strip_edges()
		if key.is_empty():
			continue
		var source_room := _dict(source_rooms.get(key_value, {}))
		var room: Dictionary = {}
		_copy_sanitized_slot_fields(room, source_room, false)
		if source_room.has("base_saved"):
			room["base_saved"] = bool(source_room.get("base_saved", false))
		var source_layouts := _dict(source_room.get("scenario_layouts", {}))
		var layout_ids := source_layouts.keys()
		layout_ids.sort()
		var layouts: Dictionary = {}
		for scenario_value in layout_ids:
			var scenario_id := str(scenario_value).strip_edges()
			if scenario_id.is_empty():
				continue
			var source_layout := _dict(source_layouts.get(scenario_value, {}))
			var scenario_layout: Dictionary = {}
			_copy_sanitized_slot_fields(scenario_layout, source_layout, true)
			if source_layout.has("saved"):
				scenario_layout["saved"] = bool(source_layout.get("saved", false))
			if not scenario_layout.is_empty():
				layouts[scenario_id] = scenario_layout
		if not layouts.is_empty():
			room["scenario_layouts"] = layouts
		if not room.is_empty():
			result[key] = room
	return result


static func _copy_sanitized_slot_fields(target: Dictionary, source: Dictionary, scenario_only: bool) -> void:
	for field in SLOT_FIELDS:
		var values := _sanitized_slot_field(source.get(field, {}), field, scenario_only)
		if not values.is_empty():
			target[field] = values


static func _sanitized_slot_field(value: Variant, field: String, scenario_only: bool) -> Dictionary:
	var result: Dictionary = {}
	var source := _dict(value)
	var slot_ids := source.keys()
	slot_ids.sort()
	for slot_value in slot_ids:
		var slot_id := str(slot_value).strip_edges()
		if slot_id.is_empty() or not _supported_slot_id(slot_id):
			continue
		if scenario_only and not slot_id.begins_with("scenario."):
			continue
		var normalized: Variant = _normalized_slot_value(field, source.get(slot_value))
		if typeof(normalized) != TYPE_NIL:
			result[slot_id] = normalized
	return result


static func _save_layout_error(message: String, invalid_slot_ids: Array = []) -> Dictionary:
	return {
		"ok": false,
		"error": message,
		"path": user_path(),
		"room_key": "",
		"layout_id": "",
		"scenario_id": "",
		"scope": "",
		"saved": false,
		"shared_slot_count": 0,
		"scenario_slot_count": 0,
		"slot_count": 0,
		"ignored_slot_ids": invalid_slot_ids,
	}


static func _slot_count(rooms: Dictionary) -> int:
	var result := 0
	for room_value in rooms.values():
		var room := _dict(room_value)
		result += _dict(room.get("slot_positions", {})).size()
		for layout_value in _dict(room.get("scenario_layouts", {})).values():
			result += _dict(_dict(layout_value).get("slot_positions", {})).size()
	return result
