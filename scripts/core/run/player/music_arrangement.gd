extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func begin_visit(run: RunState) -> void:
	run.music_arrangement_state = _initial_state(run._event_cadence_visit_key(run.current_environment))
	run.music_tempo_state = {}
	run.music_choreography_state = {}


static func _initial_state(visit_id: String, track_id: String = "", recipe_id: String = "", first_section: String = "A") -> Dictionary:
	var section := first_section.strip_edges().to_upper()
	return {
		"visit_id": visit_id,
		"track_id": track_id,
		"recipe_id": recipe_id,
		"cursor": 0,
		"harmonic_section": section if not section.is_empty() else "A",
		"last_phrase_event_index": -1,
		"last_phrase_event_token": "",
		"phrase_slot": 0,
		"section_history": [],
		"selected_variant_ids": {},
		"role_epochs": {},
		"selected_role_epochs": {},
	}


static func _current_state(run: RunState, track_id: String, recipe_id: String, first_section: String) -> Dictionary:
	var visit_id := run._event_cadence_visit_key(run.current_environment)
	var state := run.music_arrangement_state
	if str(state.get("visit_id", "")) != visit_id \
		or str(state.get("track_id", "")) != track_id \
		or str(state.get("recipe_id", "")) != recipe_id:
		run.music_arrangement_state = _initial_state(visit_id, track_id, recipe_id, first_section)
	return run.music_arrangement_state


static func ensure_arrangement_state(run: RunState, track_id: String, recipe_id: String, first_section: String = "A") -> Dictionary:
	return _current_state(run, track_id, recipe_id, first_section).duplicate(true)


# Consume each phrase in order.
static func advance_arrangement_phrase(run: RunState, track_id: String, recipe_id: String, sections: Array, phrase_event: Dictionary, role_policies: Dictionary = {}) -> Dictionary:
	var normalized_sections: Array[String] = []
	for section_value in sections:
		var section := str(section_value).strip_edges().to_upper()
		if not section.is_empty():
			normalized_sections.append(section)
	if normalized_sections.is_empty():
		return {"event_accepted": false}
	var state := _current_state(run, track_id, recipe_id, normalized_sections[0])
	var event_index := int(phrase_event.get("phrase_event_index", phrase_event.get("index", -1)))
	var event_token := str(phrase_event.get("event_token", phrase_event.get("token", ""))).strip_edges()
	var last_index := int(state.get("last_phrase_event_index", -1))
	if event_index < 0 or event_index != last_index + 1 \
		or (not event_token.is_empty() and event_token == str(state.get("last_phrase_event_token", ""))):
		var rejected := state.duplicate(true)
		rejected["event_accepted"] = false
		return rejected
	var cursor := int(state.get("cursor", -1)) + 1
	var section := normalized_sections[posmod(cursor, normalized_sections.size())]
	state["cursor"] = cursor
	state["harmonic_section"] = section
	state["last_phrase_event_index"] = event_index
	state["last_phrase_event_token"] = event_token
	state["phrase_slot"] = maxi(0, int(phrase_event.get("phrase_slot", state.get("phrase_slot", 0))))
	state["section_history"] = _section_history(state, section)
	var role_epochs := JsonCoerceScript._copy_dict(state.get("role_epochs", {}))
	for role_value in role_policies.keys():
		var policy := JsonCoerceScript._copy_dict(role_policies.get(role_value, {}))
		var change_every := maxi(1, int(policy.get("change_every", 1)))
		role_epochs[str(role_value)] = maxi(0, cursor) / change_every
	state["role_epochs"] = role_epochs
	var accepted := state.duplicate(true)
	accepted["event_accepted"] = true
	return accepted


static func _section_history(state: Dictionary, next_section: String = "") -> Array:
	var history := JsonCoerceScript._string_array(state.get("section_history"))
	if not next_section.is_empty():
		history.append(next_section)
	return history.slice(-8) if history.size() > 8 else history


static func normalize_arrangement_state(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return {
		"visit_id": str(data.get("visit_id", "")).strip_edges(),
		"track_id": str(data.get("track_id", "")).strip_edges(),
		"recipe_id": str(data.get("recipe_id", "")).strip_edges(),
		"cursor": maxi(0, int(data.get("cursor", 0))),
		"harmonic_section": str(data.get("harmonic_section", "A")).strip_edges().to_upper(),
		"last_phrase_event_index": maxi(-1, int(data.get("last_phrase_event_index", -1))),
		"last_phrase_event_token": str(data.get("last_phrase_event_token", "")).strip_edges(),
		"phrase_slot": maxi(0, int(data.get("phrase_slot", 0))),
		"section_history": _section_history(data),
		"selected_variant_ids": _normalize_variant_ids(data.get("selected_variant_ids", {})),
		"role_epochs": _normalize_role_epochs(data.get("role_epochs", {})),
		"selected_role_epochs": _normalize_role_epochs(data.get("selected_role_epochs", {})),
	}


static func normalize_tempo_state(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return {
		"profile_id": str(data.get("profile_id", "")).strip_edges(),
		"enabled": bool(data.get("enabled", false)),
		"current_bpm": clampf(float(data.get("current_bpm", 82.0)), 40.0, 260.0),
		"target_bpm": clampf(float(data.get("target_bpm", 82.0)), 40.0, 260.0),
		"source_heat": clampf(float(data.get("source_heat", 0.0)), 0.0, 100.0),
		"transport_beats": maxf(0.0, float(data.get("transport_beats", 0.0))),
		"source_position": maxf(0.0, float(data.get("source_position", 0.0))),
	}


static func normalize_choreography_state(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return {
		"profile_id": str(data.get("profile_id", "")).strip_edges(),
		"visit_bar": maxi(0, int(data.get("visit_bar", 0))),
		"stage_id": str(data.get("stage_id", "")).strip_edges(),
		"stage_index": maxi(-1, int(data.get("stage_index", -1))),
		"next_boundary_bar": maxi(-1, int(data.get("next_boundary_bar", -1))),
		"last_fill_bar": int(data.get("last_fill_bar", -9999)),
		"scheduled_transition": JsonCoerceScript._copy_dict(data.get("scheduled_transition", {})),
		"feature_release_bar": maxi(-1, int(data.get("feature_release_bar", -1))),
		"role_target": _normalize_role_gains(data.get("role_target", {})),
		"role_live": _normalize_role_gains(data.get("role_live", {})),
	}


static func _normalize_role_gains(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var result := {}
	for key_value in source.keys():
		var key := str(key_value).strip_edges()
		if not key.is_empty():
			result[key] = clampf(float(source.get(key_value, 1.0)), 0.0, 1.0)
	return result


static func _normalize_variant_ids(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var result := {}
	for key_value in source.keys():
		var key := str(key_value).strip_edges()
		if not key.is_empty():
			result[key] = str(source.get(key_value, "")).strip_edges()
	return result


static func _normalize_role_epochs(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var result := {}
	for key_value in source.keys():
		var key := str(key_value).strip_edges()
		if not key.is_empty():
			result[key] = maxi(0, int(source.get(key_value, 0)))
	return result
