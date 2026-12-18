extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const RoomMembership := preload("res://scripts/core/run/rooms/room_membership.gd")
const SaveNormalization := preload("res://scripts/core/run/persistence/save_normalization.gd")


static func pit_boss_watch_status(run: RunState, environment: Dictionary = {}) -> Dictionary:
	var source := environment if not environment.is_empty() else run.current_environment
	var security := JsonCoerceScript._copy_dict(source.get("security_profile", {}))
	var boss := JsonCoerceScript._copy_dict(security.get("pit_boss", {}))
	if not bool(boss.get("enabled", false)):
		return {"active": false}
	var player_room := run._grand_casino_room_id_for_environment(source)
	var label := str(boss.get("label", "Pit boss"))
	var base_bonus := maxi(0, int(boss.get("cheat_heat_bonus", 25)))
	if run.rourke_off_floor_actions > 0 or run.rourke_current_room.is_empty():
		return {
			"active": false,
			"watched": false,
			"label": label,
			"cheat_heat_bonus": 0,
			"base_cheat_heat_bonus": base_bonus,
			"rourke_room": "",
			"rourke_off_floor_actions": run.rourke_off_floor_actions,
			"summary": "%s is off the floor escorting a rival. This is the cleanest opening." % label,
		}
	if player_room.is_empty() or run.rourke_current_room != player_room:
		return {
			"active": false,
			"watched": false,
			"label": label,
			"cheat_heat_bonus": 0,
			"base_cheat_heat_bonus": base_bonus,
			"rourke_room": run.rourke_current_room,
			"rourke_spot": run.rourke_current_spot,
			"summary": "%s is working the %s." % [label, run._grand_casino_room_display_name(run.rourke_current_room)],
		}
	var cycle_length := maxi(1, int(boss.get("cycle_length", 4)))
	var watched_turns := clampi(int(boss.get("watched_turns", 2)), 0, cycle_length)
	var phase := int(source.get("turns", 0)) % cycle_length
	if phase < 0:
		phase += cycle_length
	var watched := phase < watched_turns
	if int(run.narrative_flags.get("lights_out_unwatched_actions", 0)) > 0:
		return {
			"active": true,
			"label": label,
			"watched": false,
			"phase": phase,
			"cycle_length": cycle_length,
			"watched_turns": watched_turns,
			"cheat_heat_bonus": 0,
			"base_cheat_heat_bonus": base_bonus,
			"summary": "The lights are out; staff cannot watch this action.",
			"temporary_modifier": "lights_out",
			"remaining_actions": int(run.narrative_flags.get("lights_out_unwatched_actions", 0)),
			"rourke_room": run.rourke_current_room,
			"rourke_spot": run.rourke_current_spot,
			"rourke_facing": run.rourke_facing,
		}
	var shift_actions := maxi(0, int(run.narrative_flags.get("shift_change_rookie_actions", 0)))
	var effective_base_bonus := maxi(0, base_bonus - (12 if shift_actions > 0 else 0))
	var bonus := effective_base_bonus if watched else 0
	var summary := str(boss.get("watched_text", "%s is watching." % label)) if watched else str(boss.get("clear_text", "%s is turned away." % label))
	if shift_actions > 0:
		summary = "%s A rookie is on handoff; cheat heat is softened for %s." % [summary, PlayerTextScript.count_text("action", shift_actions)]
	return {
		"active": true,
		"label": label,
		"watched": watched,
		"phase": phase,
		"cycle_length": cycle_length,
		"watched_turns": watched_turns,
		"cheat_heat_bonus": bonus,
		"base_cheat_heat_bonus": base_bonus,
		"effective_base_cheat_heat_bonus": effective_base_bonus,
		"summary": summary,
		"temporary_modifier": "shift_change" if shift_actions > 0 else "",
		"remaining_actions": shift_actions,
		"rourke_room": run.rourke_current_room,
		"rourke_spot": run.rourke_current_spot,
		"rourke_facing": run.rourke_facing,
	}


static func _runtime_object_manifest_entries(run: RunState, environment: Dictionary) -> Array:
	if not run._is_grand_casino_environment(environment):
		return []
	var snapshot := run.grand_casino_living_floor_snapshot(environment)
	if snapshot.is_empty():
		return []
	var entries: Array = []
	var escort := JsonCoerceScript._copy_dict(snapshot.get("escort", {}))
	var rourke := JsonCoerceScript._copy_dict(snapshot.get("rourke", {}))
	if not escort.is_empty():
		entries.append({
			"object_id": "grand_living:rourke",
			"runtime_owner": "grand_casino_living_floor",
			"object_type": "character",
			"visual_type": "character",
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "grand_rourke",
			"label": "Rourke",
			"spot_field": "runtime_object_manifest_entries",
			"index": 0,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
			"metadata": {
				"role": "escort",
				"facing": "right",
			},
		})
		var escorted_id := str(escort.get("cheater_id", "escorted_rival")).strip_edges()
		if escorted_id.is_empty():
			escorted_id = "escorted_rival"
		entries.append({
			"object_id": "grand_living:rival:%s" % escorted_id,
			"runtime_owner": "grand_casino_living_floor",
			"object_type": "character",
			"visual_type": "character",
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "grand_rival",
			"label": str(escort.get("cheater_name", "Rival Counter")),
			"spot_field": "runtime_object_manifest_entries",
			"index": 1,
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
			"metadata": {
				"role": "escort",
				"tell": str(escort.get("tell", "heel_tap")),
				"idle_phase": 0,
			},
		})
		return entries

	if bool(rourke.get("present", false)):
		entries.append({
			"object_id": "grand_living:rourke",
			"runtime_owner": "grand_casino_living_floor",
			"object_type": "character",
			"visual_type": "character",
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "grand_rourke",
			"label": "Rourke",
			"spot_field": "runtime_object_manifest_entries",
			"index": entries.size(),
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
			"metadata": {
				"role": "pit_boss",
				"spot": str(rourke.get("spot", "")),
				"facing": str(rourke.get("facing", "right")),
			},
		})
	var rivals := JsonCoerceScript._copy_array(snapshot.get("rivals", []))
	rivals.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		return str(JsonCoerceScript._copy_dict(left_value).get("id", "")) < str(JsonCoerceScript._copy_dict(right_value).get("id", ""))
	)
	for rival_value in rivals:
		if typeof(rival_value) != TYPE_DICTIONARY:
			continue
		var rival := rival_value as Dictionary
		var rival_id := str(rival.get("id", "")).strip_edges()
		if rival_id.is_empty():
			continue
		entries.append({
			"object_id": "grand_living:rival:%s" % rival_id,
			"runtime_owner": "grand_casino_living_floor",
			"object_type": "character",
			"visual_type": "character",
			"slot_family": "event",
			"placement_class": "standing_person",
			"render_key": "grand_rival",
			"label": str(rival.get("display_name", "Rival Counter")),
			"spot_field": "runtime_object_manifest_entries",
			"index": entries.size(),
			"required": true,
			"active": true,
			"physical": true,
			"action_ids": [],
			"metadata": {
				"role": "rival",
				"spot": int(rival.get("spot", 0)),
				"tell": str(rival.get("tell", "chip_riffle")),
				"idle_phase": int(rival.get("idle_phase", 0)),
			},
		})
	return entries


static func sync_runtime_object_manifest_entries(run: RunState, environment: Dictionary) -> bool:
	var prior_entries := JsonCoerceScript._copy_array(environment.get("runtime_object_manifest_entries", []))
	var next_entries := RoomMembership.retain_other_manifest_entries(prior_entries, ["grand_casino_living_floor"])
	next_entries.append_array(_runtime_object_manifest_entries(run, environment))
	return RoomMembership.publish_runtime_manifest_entries(environment, prior_entries, next_entries)


static func advance_staff_day_rollovers(run: RunState, previous_day: int, next_day: int) -> void:
	if previous_day >= next_day:
		return
	for day_index in range(previous_day + 1, next_day + 1):
		run.grand_casino_staffing = run._grand_casino_staffing_for_day(day_index)
		_seed_rival_cheater_cast(run, day_index)


static func queue_entry_cue(run: RunState, previous_was_grand_casino: bool) -> void:
	if not run._is_grand_casino_environment(run.current_environment):
		return
	var config := run._grand_casino_staff_config()
	var parts: Array = []
	var cue := {"day": run.game_day(), "rotation": false, "memory_key": ""}
	if bool(run.grand_casino_staffing.get("rotation_occurred", false)) and int(run.grand_casino_staffing.get("rotation_cue_shown_day", 0)) != run.game_day():
		var rotation_lines: Array = config.get("rotation_cue_lines", []) if typeof(config.get("rotation_cue_lines", [])) == TYPE_ARRAY else []
		if not rotation_lines.is_empty():
			parts.append(str(rotation_lines[0]))
		cue["rotation"] = true
	if not previous_was_grand_casino and run._grand_casino_has_prior_visit():
		var memory_key := run._grand_casino_dominant_memory_key(config)
		var memory_lines: Dictionary = config.get("memory_lines", {}) if typeof(config.get("memory_lines", {})) == TYPE_DICTIONARY else {}
		var memory_line := str(memory_lines.get(memory_key, RunState.GRAND_CASINO_MEMORY_DEFAULT_LINES.get(memory_key, ""))).strip_edges()
		if not memory_line.is_empty():
			parts.append(memory_line)
		cue["memory_key"] = memory_key
	if parts.is_empty():
		return
	cue["message"] = " ".join(parts)
	run.grand_casino_staffing["entry_cue"] = cue
	run.log_story({
		"type": "grand_casino_entry_memory",
		"day": run.game_day(),
		"memory_key": str(cue.get("memory_key", "")),
		"rotation": bool(cue.get("rotation", false)),
		"message": str(cue.get("message", "")),
	})


static func initialize(run: RunState) -> void:
	if not run._is_grand_casino_environment(run.current_environment):
		return
	run.grand_casino_room_heat_accumulators = normalize_room_heat_accumulators(run.grand_casino_room_heat_accumulators)
	if run.rourke_current_room.is_empty() and run.rourke_off_floor_actions <= 0:
		var initial_rng := run.create_rng("rourke_floor").fork("initial:day:%d" % run.game_day())
		run.rourke_current_room = RunState.GRAND_CASINO_ARCHETYPE_ID
		run.rourke_current_spot = _rourke_spot_for_room(run.rourke_current_room, initial_rng)
		run.rourke_facing = "left" if initial_rng.randi_range(0, 1) == 0 else "right"
		run.rourke_actions_until_move = RunState.ROURKE_MOVE_EVALUATION_ACTIONS
	if run.rival_cheater_day != run.game_day():
		_seed_rival_cheater_cast(run, run.game_day())


static func advance(run: RunState, amount: int) -> void:
	if amount <= 0 or not run._is_grand_casino_environment(run.current_environment):
		return
	initialize(run)
	for _action in range(amount):
		run.rourke_floor_action_index += 1
		_advance_linda_cage_simulation(run)
		_decay_room_heat(run)
		_advance_rival_cheater_heat(run)
		if run.rourke_off_floor_actions > 0:
			run.rourke_off_floor_actions = maxi(0, run.rourke_off_floor_actions - 1)
			if not run.rourke_escort_state.is_empty():
				run.rourke_escort_state["actions_remaining"] = run.rourke_off_floor_actions
			if run.rourke_off_floor_actions <= 0:
				var return_rng := run.create_rng("rourke_floor").fork("escort_return:%d" % run.rourke_floor_action_index)
				run.rourke_current_room = RunState.GRAND_CASINO_ARCHETYPE_ID
				run.rourke_current_spot = _rourke_spot_for_room(run.rourke_current_room, return_rng)
				run.rourke_facing = "left"
				run.rourke_actions_until_move = RunState.ROURKE_MOVE_EVALUATION_ACTIONS
				run.rourke_escort_state = {}
			continue
		run.rourke_actions_until_move = maxi(0, run.rourke_actions_until_move - 1)
		if run.rourke_actions_until_move <= 0:
			_evaluate_rourke_movement(run)
			run.rourke_actions_until_move = RunState.ROURKE_MOVE_EVALUATION_ACTIONS
		_evaluate_rourke_escort(run)
	if sync_runtime_object_manifest_entries(run, run.current_environment):
		run.reconcile_current_environment_object_manifest(true)


static func _advance_linda_cage_simulation(run: RunState) -> void:
	if run.linda_cage_state.is_empty():
		run.linda_cage_state = default_linda_cage_state()
	var action_index := maxi(0, int(run.linda_cage_state.get("action_index", 0))) + 1
	var remaining := maxi(0, int(run.linda_cage_state.get("actions_until_move", 1)) - 1)
	run.linda_cage_state["action_index"] = action_index
	if remaining > 0:
		run.linda_cage_state["actions_until_move"] = remaining
		return
	var pose_rng := run.create_rng("linda_cage").fork("pose:%d" % action_index)
	var previous_pose := clampi(int(run.linda_cage_state.get("pose_index", 1)), 0, 3)
	var step := 1 if pose_rng.randi_range(0, 1) == 1 else -1
	var next_pose := clampi(previous_pose + step, 0, 3)
	if next_pose == previous_pose:
		next_pose = clampi(previous_pose - step, 0, 3)
	run.linda_cage_state["pose_index"] = next_pose
	run.linda_cage_state["facing"] = "right" if next_pose > previous_pose else "left"
	run.linda_cage_state["actions_until_move"] = pose_rng.randi_range(2, 4)
	run.linda_cage_state["fork_state"] = pose_rng.snapshot()


static func default_linda_cage_state() -> Dictionary:
	return {
		"pose_index": 1,
		"facing": "left",
		"actions_until_move": 2,
		"action_index": 0,
		"fork_state": {},
		"presentation": "faceless_silhouette",
	}


static func normalize_linda_cage_state(value: Dictionary) -> Dictionary:
	var normalized := default_linda_cage_state()
	normalized["pose_index"] = clampi(int(value.get("pose_index", normalized["pose_index"])), 0, 3)
	normalized["facing"] = "right" if str(value.get("facing", normalized["facing"])) == "right" else "left"
	normalized["actions_until_move"] = clampi(int(value.get("actions_until_move", normalized["actions_until_move"])), 0, 4)
	normalized["action_index"] = maxi(0, int(value.get("action_index", 0)))
	normalized["fork_state"] = JsonCoerceScript._copy_dict(value.get("fork_state", {}))
	return normalized


static func _decay_room_heat(run: RunState) -> void:
	for room_id_value in RunState.GRAND_CASINO_ARCHETYPE_IDS:
		var room_id := str(room_id_value)
		var value := maxi(0, int(run.grand_casino_room_heat_accumulators.get(room_id, 0)))
		run.grand_casino_room_heat_accumulators[room_id] = int(floor(float(value * RunState.ROURKE_HEAT_DECAY_PERCENT) / 100.0))


static func _advance_rival_cheater_heat(run: RunState) -> void:
	for index in range(run.rival_cheaters.size()):
		if typeof(run.rival_cheaters[index]) != TYPE_DICTIONARY:
			continue
		var rival := run.rival_cheaters[index] as Dictionary
		var rival_id := str(rival.get("id", "rival_%d" % index))
		var room_id := str(rival.get("room", ""))
		var heat_rng := run.create_rng("rourke_floor").fork("rival_heat:%d:%s" % [run.rourke_floor_action_index, rival_id])
		var heat_gain := heat_rng.randi_range(1, 2)
		run.record_grand_casino_room_heat_gain(room_id, heat_gain)
		rival["last_heat_gain"] = heat_gain
		rival["last_heat_action"] = run.rourke_floor_action_index
		run.rival_cheaters[index] = rival


static func _evaluate_rourke_movement(run: RunState) -> void:
	if run.rourke_current_room.is_empty():
		return
	var current_heat := maxi(0, int(run.grand_casino_room_heat_accumulators.get(run.rourke_current_room, 0)))
	var hottest_room := run.rourke_current_room
	var hottest_heat := current_heat
	for room_id_value in RunState.ROURKE_ROOM_PATH:
		var room_id := str(room_id_value)
		var room_heat := maxi(0, int(run.grand_casino_room_heat_accumulators.get(room_id, 0)))
		if room_heat > hottest_heat:
			hottest_room = room_id
			hottest_heat = room_heat
	if hottest_room == run.rourke_current_room or hottest_heat - current_heat <= RunState.ROURKE_INERTIA_HEAT_MARGIN:
		return
	var current_index := RunState.ROURKE_ROOM_PATH.find(run.rourke_current_room)
	var hottest_index := RunState.ROURKE_ROOM_PATH.find(hottest_room)
	if current_index < 0 or hottest_index < 0:
		return
	var next_index := current_index + signi(hottest_index - current_index)
	var next_room := str(RunState.ROURKE_ROOM_PATH[next_index])
	var move_rng := run.create_rng("rourke_floor").fork("move:%d:%s" % [run.rourke_floor_action_index, next_room])
	run.rourke_facing = "right" if next_index > current_index else "left"
	run.rourke_current_room = next_room
	run.rourke_current_spot = _rourke_spot_for_room(next_room, move_rng)


static func _evaluate_rourke_escort(run: RunState) -> void:
	if run.rourke_current_room.is_empty() or run.rival_cheaters.is_empty():
		return
	for index in range(run.rival_cheaters.size()):
		if typeof(run.rival_cheaters[index]) != TYPE_DICTIONARY:
			continue
		var rival := run.rival_cheaters[index] as Dictionary
		if str(rival.get("room", "")) != run.rourke_current_room:
			continue
		var escort_rng := run.create_rng("rourke_floor").fork("escort:%d:%s" % [run.rourke_floor_action_index, str(rival.get("id", index))])
		if escort_rng.randi_range(1, 100) > RunState.ROURKE_ESCORT_CHANCE_PERCENT:
			continue
		_begin_rourke_escort(run, index, rival)
		return


static func _begin_rourke_escort(run: RunState, index: int, rival: Dictionary) -> void:
	var caught_room := run.rourke_current_room
	var rival_name := str(rival.get("display_name", "a rival counter"))
	run.rourke_escort_state = {
		"cheater_id": str(rival.get("id", "")),
		"cheater_name": rival_name,
		"tell": str(rival.get("tell", "")),
		"caught_room": caught_room,
		"actions_remaining": RunState.ROURKE_OFF_FLOOR_ACTIONS,
	}
	run.rival_cheaters.remove_at(index)
	run.rourke_current_room = ""
	run.rourke_current_spot = ""
	run.rourke_off_floor_actions = RunState.ROURKE_OFF_FLOOR_ACTIONS
	run.log_story({
		"type": "rourke_rival_escort",
		"event_id": "rourke_rival_escort",
		"environment_id": str(run.current_environment.get("id", "")),
		"environment_archetype_id": str(run.current_environment.get("archetype_id", "")),
		"caught_room": caught_room,
		"cheater_id": str(rival.get("id", "")),
		"message": "Rourke catches %s's tell and walks them across the Main Floor to the Back Room. He is off the floor for %s." % [rival_name, PlayerTextScript.count_text("action", RunState.ROURKE_OFF_FLOOR_ACTIONS)],
	})


static func _seed_rival_cheater_cast(run: RunState, day_index: int) -> void:
	var cast_rng := run._create_seeded_run_rng("rourke_floor:cast:day:%d" % maxi(1, day_index))
	var count := cast_rng.randi_range(RunState.RIVAL_CHEATER_MIN_COUNT, RunState.RIVAL_CHEATER_MAX_COUNT)
	var names := ["Marlow", "Vega", "Kite", "Nix", "Bishop", "Juneau"]
	var tells := ["chip_riffle", "sleeve_check", "heel_tap", "glance_loop", "ring_turn", "counting_lips"]
	var cast: Array = []
	for index in range(count):
		var room_id := str(cast_rng.pick(RunState.RIVAL_CHEATER_ROOMS, RunState.GRAND_CASINO_ARCHETYPE_ID))
		cast.append({
			"id": "rival_cheater_d%d_%d" % [maxi(1, day_index), index],
			"display_name": str(names[cast_rng.randi_range(0, names.size() - 1)]),
			"room": room_id,
			"spot": cast_rng.randi_range(0, 2),
			"tell": str(tells[(index + cast_rng.randi_range(0, tells.size() - 1)) % tells.size()]),
			"idle_phase": cast_rng.randi_range(0, 1000),
		})
	run.rival_cheaters = cast
	run.rival_cheater_day = maxi(1, day_index)


static func _rourke_spot_for_room(room_id: String, rng: RngStream) -> String:
	var spots := {
		RunState.GRAND_CASINO_ARCHETYPE_ID: ["main_left", "main_center", "main_cage"],
		RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID: ["high_rail", "high_center", "high_door"],
		RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID: ["back_table", "back_door"],
	}
	var room_spots: Array = spots.get(room_id, ["main_center"])
	return str(rng.pick(room_spots, room_spots[0]))


static func normalize_room_states(room_states: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for room_id_value in RunState.GRAND_CASINO_ARCHETYPE_IDS:
		var room_id := str(room_id_value)
		var room: Variant = room_states.get(room_id, {})
		if typeof(room) == TYPE_DICTIONARY and not (room as Dictionary).is_empty():
			result[room_id] = SaveNormalization.normalize_environment((room as Dictionary).duplicate(true))
	return result


static func normalize_staffing(staffing: Dictionary) -> Dictionary:
	if staffing.is_empty():
		return {}
	var assignments: Dictionary = {}
	var source_assignments: Dictionary = staffing.get("assignments", {}) if typeof(staffing.get("assignments", {})) == TYPE_DICTIONARY else {}
	for role_value in RunState.GRAND_CASINO_STAFF_ROLE_IDS:
		var role_id := str(role_value)
		var member_value: Variant = source_assignments.get(role_id, {})
		if typeof(member_value) != TYPE_DICTIONARY:
			continue
		var member := (member_value as Dictionary).duplicate(true)
		var member_id := str(member.get("id", "")).strip_edges()
		if member_id.is_empty() or member_id == "rourke" or member_id == "linda":
			continue
		member["id"] = member_id
		member["name"] = str(member.get("name", member_id.capitalize()))
		member["style_id"] = str(member.get("style_id", "mara"))
		member["role_id"] = role_id
		member["day"] = maxi(1, int(member.get("day", staffing.get("day", 1))))
		assignments[role_id] = member
	var entry_cue: Dictionary = staffing.get("entry_cue", {}) if typeof(staffing.get("entry_cue", {})) == TYPE_DICTIONARY else {}
	return {
		"day": maxi(0, int(staffing.get("day", 0))),
		"rotation_chance_percent": clampi(int(staffing.get("rotation_chance_percent", RunState.GRAND_CASINO_STAFF_ROTATION_CHANCE_PERCENT)), 0, 100),
		"assignments": assignments,
		"rotated_roles": JsonCoerceScript._string_array(JsonCoerceScript._copy_array(staffing.get("rotated_roles", []))),
		"rotation_occurred": bool(staffing.get("rotation_occurred", false)),
		"constants": {
			"rourke": {"id": "rourke", "name": "Rourke"},
			"linda": {"id": "linda", "name": "Linda"},
		},
		"entry_cue": entry_cue,
		"rotation_cue_shown_day": maxi(0, int(staffing.get("rotation_cue_shown_day", 0))),
	}


static func empty_room_heat_accumulators() -> Dictionary:
	return {
		RunState.GRAND_CASINO_ARCHETYPE_ID: 0,
		RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID: 0,
		RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID: 0,
		RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID: 0,
	}


static func normalize_room_heat_accumulators(room_heat: Dictionary) -> Dictionary:
	var result := empty_room_heat_accumulators()
	for room_id_value in RunState.GRAND_CASINO_ARCHETYPE_IDS:
		var room_id := str(room_id_value)
		result[room_id] = maxi(0, int(room_heat.get(room_id, 0)))
	return result


static func normalize_room_id(room_id: String) -> String:
	var normalized := room_id.strip_edges()
	return normalized if RunState.GRAND_CASINO_ARCHETYPE_IDS.has(normalized) else ""


static func normalize_rival_cheaters(entries: Array) -> Array:
	var result: Array = []
	var seen := {}
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry := (entry_value as Dictionary).duplicate(true)
		var rival_id := str(entry.get("id", "")).strip_edges()
		var room_id := str(entry.get("room", "")).strip_edges()
		if rival_id.is_empty() or seen.has(rival_id) or not RunState.RIVAL_CHEATER_ROOMS.has(room_id):
			continue
		seen[rival_id] = true
		entry["id"] = rival_id
		entry["display_name"] = str(entry.get("display_name", "Rival"))
		entry["room"] = room_id
		entry["spot"] = clampi(int(entry.get("spot", 0)), 0, 2)
		entry["tell"] = str(entry.get("tell", "chip_riffle"))
		entry["idle_phase"] = maxi(0, int(entry.get("idle_phase", 0)))
		entry["last_heat_gain"] = clampi(int(entry.get("last_heat_gain", 0)), 0, 2)
		entry["last_heat_action"] = maxi(0, int(entry.get("last_heat_action", 0)))
		result.append(entry)
		if result.size() >= RunState.RIVAL_CHEATER_MAX_COUNT:
			break
	return result


static func normalize_rourke_escort_state(data: Dictionary) -> Dictionary:
	if data.is_empty() or str(data.get("cheater_id", "")).strip_edges().is_empty():
		return {}
	return {
		"cheater_id": str(data.get("cheater_id", "")),
		"cheater_name": str(data.get("cheater_name", "Rival")),
		"tell": str(data.get("tell", "")),
		"caught_room": normalize_room_id(str(data.get("caught_room", ""))),
		"actions_remaining": clampi(int(data.get("actions_remaining", 0)), 0, RunState.ROURKE_OFF_FLOOR_ACTIONS),
	}
