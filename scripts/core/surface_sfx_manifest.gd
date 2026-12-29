class_name SurfaceSfxManifest
extends RefCounted


const MANIFEST_PATH := "res://data/audio/surface_sfx_manifest.json"
const ALLOWED_STEAL_POLICY := "oldest_same_surface_then_oldest_global"
const MAX_VOICES := 10


static func load_entries() -> Array:
	var source := FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(source)
	return parsed as Array if typeof(parsed) == TYPE_ARRAY else []


static func profile_map(entries: Array = []) -> Dictionary:
	var source := entries if not entries.is_empty() else load_entries()
	var result: Dictionary = {}
	for entry_value in source:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var profile_id := str(entry.get("id", "")).strip_edges()
		if not profile_id.is_empty() and not result.has(profile_id):
			result[profile_id] = _dict(entry.get("profile", {}))
	return result


static func resolve_profile(profile_id: String, profiles: Dictionary) -> Dictionary:
	var clean_id := profile_id.strip_edges()
	if profiles.has(clean_id):
		return _dict(profiles.get(clean_id, {}))
	for candidate_value in profiles.keys():
		var candidate := str(candidate_value)
		if candidate.ends_with("*") and clean_id.begins_with(candidate.trim_suffix("*")):
			return _dict(profiles.get(candidate, {}))
	return {}


static func select_event(profile_id: String, event_class: String, selection_seed: int, occurrence: int, last_step: int = -1, entries: Array = []) -> Dictionary:
	var profile := resolve_profile(profile_id, profile_map(entries))
	return select_profile_event(profile, profile_id, event_class, selection_seed, occurrence, last_step)


static func select_profile_event(profile: Dictionary, profile_id: String, event_class: String, selection_seed: int, occurrence: int, last_step: int) -> Dictionary:
	if profile.is_empty():
		return {}
	var classes := _dict(profile.get("event_classes", {}))
	var class_id := event_class.strip_edges()
	if not classes.has(class_id):
		return {}
	var event_id := str(classes.get(class_id, "")).strip_edges()
	if event_id.is_empty():
		return {}
	var pitch_steps := _float_array(profile.get("variation_pitch_steps", [0.0]))
	var volume_steps := _float_array(profile.get("variation_volume_db_steps", [0.0]))
	var step_count := maxi(1, maxi(pitch_steps.size(), volume_steps.size()))
	var selection_key := "%d|%s|%s|%s|%d" % [selection_seed, str(profile.get("selection_seed_salt", profile_id)), profile_id, class_id, maxi(0, occurrence)]
	var step := posmod(_stable_text_seed(selection_key), step_count)
	if step_count > 1 and step == last_step:
		step = (step + 1) % step_count
	return {
		"profile_id": profile_id,
		"event_class": class_id,
		"event_id": event_id,
		"occurrence": maxi(0, occurrence),
		"variation_step": step,
		"pitch_offset": pitch_steps[step % pitch_steps.size()] if not pitch_steps.is_empty() else 0.0,
		"volume_db_offset": volume_steps[step % volume_steps.size()] if not volume_steps.is_empty() else 0.0,
		"max_voices": clampi(int(profile.get("max_voices", MAX_VOICES)), 1, MAX_VOICES),
		"steal_policy": str(profile.get("steal_policy", ALLOWED_STEAL_POLICY)),
		"visual_counterpart": str(_dict(profile.get("visual_counterparts", {})).get(class_id, "")),
	}


static func voice_slot_decision(active_voices: Array, profile_id: String, max_voices: int, global_cap: int = MAX_VOICES) -> Dictionary:
	var active: Array[Dictionary] = []
	var same_profile: Array[Dictionary] = []
	for index in range(active_voices.size()):
		if typeof(active_voices[index]) != TYPE_DICTIONARY:
			continue
		var voice := (active_voices[index] as Dictionary).duplicate(false)
		voice["source_index"] = int(voice.get("source_index", index))
		active.append(voice)
		if not profile_id.is_empty() and str(voice.get("profile_id", "")) == profile_id:
			same_profile.append(voice)
	var by_age := func(a: Dictionary, b: Dictionary) -> bool:
		var serial_a := int(a.get("serial", 0))
		var serial_b := int(b.get("serial", 0))
		return serial_a < serial_b if serial_a != serial_b else int(a.get("source_index", 0)) < int(b.get("source_index", 0))
	if not profile_id.is_empty() and same_profile.size() >= clampi(max_voices, 1, maxi(1, global_cap)):
		same_profile.sort_custom(by_age)
		return {"kind": "steal_same_surface", "source_index": int(same_profile[0].get("source_index", -1))}
	if active.size() < maxi(1, global_cap):
		return {"kind": "allocate_idle", "source_index": -1}
	active.sort_custom(by_age)
	return {"kind": "steal_oldest_global", "source_index": int(active[0].get("source_index", -1))}


static func _stable_text_seed(value: String) -> int:
	var state := 2166136261
	for byte in value.to_utf8_buffer():
		state = int((state ^ int(byte)) * 16777619) & 0x7fffffff
	return maxi(1, state)


static func _dict(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


static func _float_array(value: Variant) -> Array[float]:
	var result: Array[float] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for entry in value:
		result.append(float(entry))
	return result
