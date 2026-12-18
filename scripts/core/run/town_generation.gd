extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func apply_modifiers(run: RunState, environment_data: Dictionary, rng: RngStream = null) -> void:
	if run.town_state == null or environment_data.is_empty():
		return
	var economic := JsonCoerceScript._copy_dict(environment_data.get("economic_profile", {}))
	var economic_modifiers := run.town_state.economic_modifier_profile()
	_apply_stake_multiplier(economic, "stake_floor", float(economic_modifiers.get("stake_floor_multiplier", 1.0)))
	_apply_stake_multiplier(economic, "stake_ceiling", float(economic_modifiers.get("stake_ceiling_multiplier", 1.0)))
	_apply_stake_override_multipliers(economic, "game_stake_floor_overrides", float(economic_modifiers.get("stake_floor_multiplier", 1.0)))
	_apply_stake_override_multipliers(economic, "game_stake_ceiling_overrides", float(economic_modifiers.get("stake_ceiling_multiplier", 1.0)))
	environment_data["economic_profile"] = economic
	var visual := JsonCoerceScript._copy_dict(environment_data.get("visual_context", {}))
	visual["crowd_density_multiplier"] = maxf(0.0, float(economic_modifiers.get("crowd_density_multiplier", 1.0)))
	environment_data["visual_context"] = visual
	var music := JsonCoerceScript._copy_dict(environment_data.get("music_profile", {}))
	var music_modifiers := run.town_state.music_modifier_profile()
	music["ambience"] = clampf(float(music.get("ambience", 0.7)) + float(music_modifiers.get("ambience_delta", 0.0)), 0.0, 1.0)
	music["volume"] = maxf(0.0, float(music.get("volume", 0.26)) * float(music_modifiers.get("volume_multiplier", 1.0)))
	var texture_override := str(music_modifiers.get("texture_override", "")).strip_edges()
	if not texture_override.is_empty():
		music["texture"] = texture_override
	music["town_modifiers"] = music_modifiers.duplicate(true)
	environment_data["music_profile"] = music
	environment_data["town_conditions"] = run.town_state.public_snapshot()
	run.apply_town_living_world_context(environment_data, rng)


static func apply_sweep_generation_context(run: RunState, environment_data: Dictionary) -> void:
	if run.town_state == null or environment_data.is_empty():
		return
	var node_id := str(environment_data.get("world_node_id", environment_data.get("archetype_id", environment_data.get("id", "")))).strip_edges()
	if node_id.is_empty():
		return
	var security := JsonCoerceScript._copy_dict(environment_data.get("security_profile", {}))
	var channels := JsonCoerceScript._copy_dict(security.get("security_override_channels", {}))
	var existing := JsonCoerceScript._copy_dict(channels.get("police_sweep", {}))
	var window := run.town_state.swept_window(node_id)
	if window.is_empty():
		if not existing.is_empty():
			_restore_sweep_security_value(security, existing, "strictness_band")
			_restore_sweep_security_value(security, existing, "cheat_risk_window")
			_restore_sweep_security_value(security, existing, "machine_alarm_tolerance_band")
			security.erase("swept_window_remaining_actions")
			security.erase("cheat_windows_open")
			security.erase("pusher_alarm_tolerance_band_delta")
			channels.erase("police_sweep")
			security["security_override_channels"] = channels
			environment_data["security_profile"] = security
		return
	if existing.is_empty():
		existing = {
			"source": "police_sweep",
			"base_strictness_band": str(security.get("strictness_band", security.get("strictness", "low"))),
			"base_cheat_risk_window": str(security.get("cheat_risk_window", "normal")),
			"base_machine_alarm_tolerance_band": str(security.get("machine_alarm_tolerance_band", "normal")),
		}
	existing["strictness_band_delta"] = -1
	existing["cheat_window_open"] = true
	existing["pusher_alarm_tolerance_band_delta"] = 1
	existing["remaining_actions"] = int(window.get("remaining_actions", 0))
	channels["police_sweep"] = existing
	security["strictness_band"] = _sweep_looser_strictness(str(existing.get("base_strictness_band", "low")))
	security["cheat_risk_window"] = "open"
	security["machine_alarm_tolerance_band"] = _sweep_looser_alarm_band(str(existing.get("base_machine_alarm_tolerance_band", "normal")))
	security["swept_window_remaining_actions"] = int(window.get("remaining_actions", 0))
	security["cheat_windows_open"] = true
	security["pusher_alarm_tolerance_band_delta"] = 1
	security["security_override_channels"] = channels
	environment_data["security_profile"] = security


static func _restore_sweep_security_value(security: Dictionary, channel: Dictionary, key: String) -> void:
	var base_key := "base_%s" % key
	if channel.has(base_key):
		security[key] = channel.get(base_key)
	else:
		security.erase(key)


static func _sweep_looser_strictness(value: String) -> String:
	match value.strip_edges().to_lower():
		"boss":
			return "high"
		"high":
			return "tight"
		"tight", "velvet":
			return "moderate"
		"moderate", "uneven", "private", "licensed-gray":
			return "low"
		"low", "distracted":
			return "relaxed"
		_:
			return "relaxed"


static func _sweep_looser_alarm_band(value: String) -> String:
	match value.strip_edges().to_lower():
		"twitchy", "strict":
			return "normal"
		"normal":
			return "lax"
		"lax":
			return "open"
		_:
			return "lax"


static func apply_traveler_generation_context(run: RunState, environment_data: Dictionary) -> void:
	var node_id := str(environment_data.get("world_node_id", environment_data.get("archetype_id", environment_data.get("id", "")))).strip_edges()
	if node_id.is_empty():
		return
	var presence := run.travelers_at(node_id)
	environment_data["traveler_presence_ids"] = presence.duplicate()
	var patrons := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment_data.get("scenario_patron_ids", [])))
	for character_id in presence:
		if not patrons.has(character_id):
			patrons.append(character_id)
	environment_data["scenario_patron_ids"] = patrons
	var flags := JsonCoerceScript._copy_dict(environment_data.get("local_narrative_flags", {}))
	flags.erase("rival_worked_here")
	flags.erase("rival_worked_here_remaining_actions")
	var security := JsonCoerceScript._copy_dict(environment_data.get("security_profile", {}))
	security.erase("rival_table_attention_delta")
	var cass_modifier := {} if bool(run.story_flags.get("chain06_cass_ending_truce", false)) else run.town_state.departed_traveler_modifier(node_id, "cass_rival_counter")
	if not cass_modifier.is_empty():
		flags["rival_worked_here"] = true
		flags["rival_worked_here_remaining_actions"] = int(cass_modifier.get("remaining_actions", 0))
		security["rival_table_attention_delta"] = int(cass_modifier.get("table_attention_delta", 1))
	environment_data["local_narrative_flags"] = flags
	environment_data["security_profile"] = security


static func apply_reputation_generation_context(run: RunState, environment_data: Dictionary) -> void:
	var node_id := str(environment_data.get("world_node_id", environment_data.get("archetype_id", environment_data.get("id", "")))).strip_edges()
	if node_id.is_empty():
		return
	var reputation := run.local_reputation(node_id)
	environment_data["town_reputation"] = reputation.duplicate(true)
	var security := JsonCoerceScript._copy_dict(environment_data.get("security_profile", {}))
	var base_strictness := str(security.get("town_base_strictness", security.get("strictness", "low"))).strip_edges().to_lower()
	security["town_base_strictness"] = base_strictness
	var strictness_bands := ["low", "moderate", "high", "boss"]
	var band_index := 0
	if ["uneven", "licensed-gray", "private", "moderate"].has(base_strictness):
		band_index = 1
	elif ["high", "velvet"].has(base_strictness):
		band_index = 2
	elif base_strictness == "boss":
		band_index = 3
	var effective_index := clampi(band_index + int(reputation.get("door_strictness_delta", 0)), 0, strictness_bands.size() - 1)
	security["door_strictness_band"] = str(strictness_bands[effective_index])
	security["town_door_strictness_delta"] = int(reputation.get("door_strictness_delta", 0))
	security["town_reputation_attention"] = float(reputation.get("attention", 0.0))
	environment_data["security_profile"] = security
	var rare_reaction := JsonCoerceScript._copy_dict(reputation.get("rare_reaction", {}))
	if not rare_reaction.is_empty():
		var event_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment_data.get("event_ids", [])))
		if not event_ids.has("town_reputation_reaction"):
			event_ids.append("town_reputation_reaction")
		environment_data["event_ids"] = event_ids


static func apply_rumor_generation_context(run: RunState, environment_data: Dictionary, rng: RngStream) -> void:
	var node_id := str(environment_data.get("world_node_id", environment_data.get("archetype_id", environment_data.get("id", "")))).strip_edges()
	if node_id.is_empty():
		return
	var rumors := JsonCoerceScript._copy_array(environment_data.get("town_rumors", []))
	if rumors.is_empty():
		var speaker_side := _speaker_side(str(environment_data.get("archetype_id", node_id)))
		rumors = run.rumors_for_venue(node_id, speaker_side, 1, rng, "scenario")
		if rumors.is_empty():
			rumors = run.rumors_for_venue(node_id, speaker_side, 1, rng)
	environment_data["town_rumors"] = rumors
	if rumors.is_empty():
		return
	var archetype_id := str(environment_data.get("archetype_id", node_id)).strip_edges()
	if not _has_rumor_staff(archetype_id):
		return
	var event_ids := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment_data.get("event_ids", [])))
	var resolved := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(environment_data.get("resolved_event_ids", [])))
	if not event_ids.has("town_rumor_staff") and not resolved.has("town_rumor_staff"):
		event_ids.append("town_rumor_staff")
	environment_data["event_ids"] = event_ids


static func _has_rumor_staff(archetype_id: String) -> bool:
	return [
		"bar",
		"corner_store",
		"delta_queen",
		"gas_station_casino",
		"grand_casino",
		"jazz_club",
		"kitty_cat_lounge",
		"motel",
		"pawn_shop",
		"small_underground_casino",
	].has(archetype_id)


static func _speaker_side(archetype_id: String) -> String:
	if ["corner_store", "back_alley", "motel", "bar", "gas_station_casino", "pawn_shop"].has(archetype_id):
		return "street"
	if ["grand_casino", "grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage", "delta_queen", "kitty_cat_lounge"].has(archetype_id):
		return "house"
	if ["small_underground_casino", "jazz_club", "beach"].has(archetype_id):
		return "seam"
	return "neutral"


static func _apply_stake_multiplier(profile: Dictionary, key: String, multiplier: float) -> void:
	if not profile.has(key):
		return
	var value := maxi(0, int(profile.get(key, 0)))
	if value <= 0:
		return
	profile[key] = maxi(1, int(round(float(value) * maxf(0.0, multiplier))))


static func _apply_stake_override_multipliers(profile: Dictionary, key: String, multiplier: float) -> void:
	var overrides := JsonCoerceScript._copy_dict(profile.get(key, {}))
	if overrides.is_empty():
		return
	for game_id_value in overrides.keys():
		var value := maxi(0, int(overrides.get(game_id_value, 0)))
		if value > 0:
			overrides[game_id_value] = maxi(1, int(round(float(value) * maxf(0.0, multiplier))))
	profile[key] = overrides
