class_name JackpotRidgeVariation
extends RefCounted



static func initial_state(config: Dictionary, rng: RngStream, lane_count: int, cell_count: int) -> Dictionary:
	var schedule: Array = []
	var cursor := 0
	var schedule_count := maxi(6, int(config.get("schedule_count", 18)))
	for index in range(schedule_count):
		cursor += rng.randi_range(maxi(1, int(config.get("spawn_gap_min", 2))), maxi(2, int(config.get("spawn_gap_max", 5))))
		var kind_roll := rng.randi_range(1, 100)
		var kind := "multiplier" if kind_roll <= 55 else "lock" if kind_roll <= 78 else "dud"
		var multiplier_values: Array = config.get("multiplier_values", [2, 3, 5]) if typeof(config.get("multiplier_values", [])) == TYPE_ARRAY else [2, 3, 5]
		schedule.append({
			"id": "ridge_puck_%02d" % index,
			"spawn_action": cursor,
			"kind": kind,
			"multiplier": int(multiplier_values[rng.randi_range(0, multiplier_values.size() - 1)]) if kind == "multiplier" else 1,
			"charges": maxi(1, int(config.get("multiplier_drop_count", 2))),
			"spawn_x_milli": rng.randi_range(80, 920),
			"spawn_depth_milli": rng.randi_range(100, 900),
			"jam_hole_index": rng.randi_range(0, maxi(0, lane_count - 1)) if kind == "dud" else -1,
		})
	var state := {
		"puck_schedule": schedule,
		"schedule_cursor": 0,
		"replenish_serial": 0,
		"replenish_rng": rng.fork("ridge_replenish").snapshot(),
		"pucks": [],
		"armed_multipliers": [],
		"shelf_cycle": 0,
		"ridge_run_count": 0,
		"ridge_goal_progress": 0,
		"ridge_run_cycles_remaining": 0,
		"ridge_cycle_serial": 0,
		"multiplier_banks_by_cycle": {},
		"multiplier_lock_until_phase_units": -1,
		"last_feature_message": "Sequence the pucks. Duds choke a lane.",
	}
	_seed_opening_pucks(state, config, rng, lane_count, cell_count)
	return state


static func prepare_action(state: Dictionary, action_count: int, config: Dictionary = {}) -> void:
	var schedule: Array = state.get("puck_schedule", []) if typeof(state.get("puck_schedule", [])) == TYPE_ARRAY else []
	var pucks: Array = state.get("pucks", []) if typeof(state.get("pucks", [])) == TYPE_ARRAY else []
	var cursor := maxi(0, int(state.get("schedule_cursor", 0)))
	# A held drop may cross several entries. Leave later ones on the schedule.
	if cursor < schedule.size() and int((schedule[cursor] as Dictionary).get("spawn_action", 0)) <= action_count:
		pucks.append((schedule[cursor] as Dictionary).duplicate(true))
		cursor += 1
	state["schedule_cursor"] = cursor
	state["pucks"] = pucks
	_replenish_pucks(state, config)


static func payout_multiplier(state: Dictionary) -> int:
	var multiplier := 1
	for value in state.get("armed_multipliers", []):
		if typeof(value) == TYPE_DICTIONARY and int((value as Dictionary).get("remaining", 0)) > 0:
			multiplier = maxi(multiplier, int((value as Dictionary).get("multiplier", 1)))
	return multiplier


static func finish_drop(state: Dictionary, stroke_cycle: int, phase_fp: int, period_ticks: int = 240) -> void:
	var remaining: Array = []
	var absolute_phase := stroke_cycle * maxi(1, period_ticks) * 1000 + phase_fp
	var protected_multiplier := payout_multiplier(state) if absolute_phase < int(state.get("multiplier_lock_until_phase_units", -1)) else 0
	var protection_used := false
	for value in state.get("armed_multipliers", []):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var charge := (value as Dictionary).duplicate(false)
		if not protection_used and protected_multiplier > 1 and int(charge.get("multiplier", 1)) == protected_multiplier:
			protection_used = true
		else:
			charge["remaining"] = int(charge.get("remaining", 0)) - 1
		if int(charge.get("remaining", 0)) > 0:
			remaining.append(charge)
	state["armed_multipliers"] = remaining


static func tolerance_band_bonus(run_state: RunState, config: Dictionary) -> int:
	if run_state == null:
		return 0
	var bands := maxi(0, run_state.item_effect_total("coin_pusher_nudge_tolerance_band_delta", "coin_pusher"))
	return bands * maxi(1, int(config.get("tolerance_band_size", 2)))


static func apply_physical_events(state: Dictionary, physics_events: Array, config: Dictionary, fallback_cycle: int = 0) -> Dictionary:
	var pucks: Array = state.get("pucks", []) if typeof(state.get("pucks", [])) == TYPE_ARRAY else []
	var remaining: Array = []
	var banked: Array = []
	var lost: Array = []
	var outcomes := {}
	var outcome_cycles := {}
	var outcome_phases := {}
	for event_value in physics_events:
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value
		if str(event.get("body_kind", event.get("kind", ""))) != "puck":
			continue
		var metadata: Dictionary = event.get("metadata", {}) if typeof(event.get("metadata", {})) == TYPE_DICTIONARY else {}
		outcomes[str(metadata.get("feature_id", ""))] = str(event.get("outcome", ""))
		outcome_cycles[str(metadata.get("feature_id", ""))] = int(event.get("stroke_cycle", fallback_cycle))
		outcome_phases[str(metadata.get("feature_id", ""))] = int(event.get("phase_fp", 0))
	for value in pucks:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var puck: Dictionary = value
		var outcome := str(outcomes.get(str(puck.get("id", "")), ""))
		if outcome == "tray":
			banked.append(puck)
		elif outcome == "gutter":
			lost.append(puck)
		else:
			remaining.append(puck)
	state["pucks"] = remaining
	var multiplier_drops := 0
	var banks_by_cycle: Dictionary = state.get("multiplier_banks_by_cycle", {}) if typeof(state.get("multiplier_banks_by_cycle", {})) == TYPE_DICTIONARY else {}
	var triggered_cycle := -1
	var ridge_runs_triggered := 0
	var ridge_goal := maxi(1, int(config.get("ridge_run_goal", 3)))
	var ridge_progress := maxi(0, int(state.get("ridge_goal_progress", 0)))
	for puck in banked:
		match str((puck as Dictionary).get("kind", "")):
			"multiplier":
				multiplier_drops += 1
				var bank_cycle := int(outcome_cycles.get(str((puck as Dictionary).get("id", "")), fallback_cycle))
				banks_by_cycle[str(bank_cycle)] = int(banks_by_cycle.get(str(bank_cycle), 0)) + 1
				ridge_progress += 1
				if ridge_progress >= ridge_goal:
					ridge_progress -= ridge_goal
					ridge_runs_triggered += 1
					triggered_cycle = bank_cycle
				var charges: Array = state.get("armed_multipliers", []) if typeof(state.get("armed_multipliers", [])) == TYPE_ARRAY else []
				charges.append({"multiplier": int((puck as Dictionary).get("multiplier", 2)), "remaining": int((puck as Dictionary).get("charges", 2))})
				state["armed_multipliers"] = charges
			"lock":
				if payout_multiplier(state) > 1:
					var lock_cycle := int(outcome_cycles.get(str((puck as Dictionary).get("id", "")), fallback_cycle))
					var lock_phase := int(outcome_phases.get(str((puck as Dictionary).get("id", "")), 0))
					var period := maxi(1, int(config.get("stroke_period_ticks", 240)))
					var until_phase_units := lock_cycle * period * 1000 + lock_phase + period * 1000
					state["multiplier_lock_until_phase_units"] = maxi(int(state.get("multiplier_lock_until_phase_units", -1)), until_phase_units)
			"dud":
				pass
	state["multiplier_banks_by_cycle"] = banks_by_cycle
	state["ridge_goal_progress"] = ridge_progress
	var ridge_triggered := ridge_runs_triggered > 0
	if ridge_triggered:
		# Start bonus timing on the cycle that completed the banks.
		state["ridge_cycle_serial"] = maxi(int(state.get("ridge_cycle_serial", triggered_cycle + 1)), triggered_cycle + 1)
		state["ridge_run_cycles_remaining"] = maxi(int(state.get("ridge_run_cycles_remaining", 0)), maxi(1, int(config.get("ridge_run_cycles", 3))))
		state["ridge_run_count"] = int(state.get("ridge_run_count", 0)) + ridge_runs_triggered
		state["last_feature_message"] = "RIDGE RUN. Motor doubles for %d cycles." % int(state.get("ridge_run_cycles_remaining", 0))
	elif not banked.is_empty():
		state["last_feature_message"] = "%d feature puck%s physically banked." % [banked.size(), "" if banked.size() == 1 else "s"]
	elif not lost.is_empty():
		state["last_feature_message"] = "%d puck%s vanished into the side gutter." % [lost.size(), "" if lost.size() == 1 else "s"]
	return {"banked": banked, "lost": lost, "ridge_run_triggered": ridge_triggered, "ridge_runs_triggered": ridge_runs_triggered, "multiplier_drops": multiplier_drops}


static func advance_stroke_cycle(state: Dictionary, cycle_serial: int) -> int:
	var previous := int(state.get("ridge_cycle_serial", cycle_serial))
	state["ridge_cycle_serial"] = cycle_serial
	if cycle_serial <= previous:
		return int(state.get("ridge_run_cycles_remaining", 0))
	var elapsed := cycle_serial - previous
	state["ridge_run_cycles_remaining"] = maxi(0, int(state.get("ridge_run_cycles_remaining", 0)) - elapsed)
	var retained := {}
	for key in (state.get("multiplier_banks_by_cycle", {}) as Dictionary).keys():
		if int(str(key)) >= cycle_serial - 1:
			retained[key] = (state.get("multiplier_banks_by_cycle", {}) as Dictionary)[key]
	state["multiplier_banks_by_cycle"] = retained
	return int(state.get("ridge_run_cycles_remaining", 0))


static func motor_rate_multiplier(state: Dictionary, config: Dictionary) -> int:
	return maxi(1, int(config.get("ridge_run_rate", 2))) if int(state.get("ridge_run_cycles_remaining", 0)) > 0 else 1


static func _mouth_y(apparatus: Dictionary) -> int:
	var board: Dictionary = apparatus.get("drop_board", {}) if typeof(apparatus.get("drop_board", {})) == TYPE_DICTIONARY else {}
	return int(board.get("y", 73000))


static func _jam_radius(machine_definition: Dictionary) -> int:
	var sub_game: Dictionary = machine_definition.get("sub_game", {}) if typeof(machine_definition.get("sub_game", {})) == TYPE_DICTIONARY else {}
	return maxi(1, int(sub_game.get("jam_radius", 5200)))


static func packed_puck_near_mouth(packed: PackedInt64Array, machine_definition: Dictionary) -> bool:
	var apparatus: Dictionary = machine_definition.get("apparatus", {}) if typeof(machine_definition.get("apparatus", {})) == TYPE_DICTIONARY else {}
	var mouth_y := _mouth_y(apparatus)
	var radius := _jam_radius(machine_definition)
	# Native presentation records hold nine integers, with y at 3 and kind at 7.
	for offset in range(0, packed.size(), 9):
		if packed[offset + 7] == 2 and absi(packed[offset + 3] - mouth_y) <= radius:
			return true
	return false


static func jammed_holes(state: Dictionary, bodies: Array, machine_definition: Dictionary, remaining_features := -1) -> Array:
	var apparatus: Dictionary = machine_definition.get("apparatus", {}) if typeof(machine_definition.get("apparatus", {})) == TYPE_DICTIONARY else {}
	var holes: Array = apparatus.get("holes", []) if typeof(apparatus.get("holes", [])) == TYPE_ARRAY else []
	var mouth_y := _mouth_y(apparatus)
	var radius := _jam_radius(machine_definition)
	var dud_ids := {}
	for puck_value in state.get("pucks", []):
		if typeof(puck_value) == TYPE_DICTIONARY and str((puck_value as Dictionary).get("kind", "")) == "dud":
			dud_ids[str((puck_value as Dictionary).get("id", ""))] = true
	var result: Array = []
	if dud_ids.is_empty(): return result
	# Pucks enter after the opening coins. Scan from the back and stop
	# only once every non-coin is accounted for. A negative count scans all.
	for index in range(bodies.size() - 1, -1, -1):
		if remaining_features == 0:
			break
		var body_value: Variant = bodies[index]
		if not body_value is Dictionary:
			continue
		var body: Dictionary = body_value
		var kind: Variant = body.get("kind", "")
		if (kind if kind is String else str(kind)) != "puck":
			continue
		remaining_features -= 1
		var metadata: Dictionary = body.get("meta", {}) if typeof(body.get("meta", {})) == TYPE_DICTIONARY else {}
		if not bool(dud_ids.get(str(metadata.get("feature_id", "")), false)) or absi(int(body.get("y", 0)) - mouth_y) > radius:
			continue
		for hole_index in range(holes.size()):
			if absi(int(body.get("x", 0)) - int(holes[hole_index])) <= radius and not result.has(hole_index):
				result.append(hole_index)
	result.sort()
	return result


static func _seed_opening_pucks(state: Dictionary, config: Dictionary, rng: RngStream, lane_count: int, cell_count: int) -> void:
	var kinds := ["multiplier", "multiplier", "lock", "dud"]
	var pucks: Array = []
	for index in range(kinds.size()):
		var kind := str(kinds[index])
		pucks.append({
			"id": "ridge_open_%02d" % index, "spawn_action": 0, "kind": kind,
			"multiplier": [2, 3, 5][rng.randi_range(0, 2)] if kind == "multiplier" else 1,
			"charges": maxi(1, int(config.get("multiplier_drop_count", 2))),
			"spawn_x_milli": rng.randi_range(80, 920),
			"spawn_depth_milli": rng.randi_range(100, 900),
			"jam_hole_index": rng.randi_range(0, maxi(0, lane_count - 1)) if kind == "dud" else -1,
		})
	state["pucks"] = pucks


static func _replenish_pucks(state: Dictionary, config: Dictionary) -> void:
	var pucks: Array = state.get("pucks", []) if typeof(state.get("pucks", [])) == TYPE_ARRAY else []
	var floor_count := maxi(3, int(config.get("puck_floor", 4)))
	if pucks.size() >= floor_count:
		return
	var serial := maxi(0, int(state.get("replenish_serial", 0)))
	var rng := RngStream.new()
	var snapshot: Dictionary = state.get("replenish_rng", {}) if typeof(state.get("replenish_rng", {})) == TYPE_DICTIONARY else {}
	if snapshot.is_empty():
		rng.configure(RngStream.derive_seed(731991, serial + 1, "ridge_replenish"))
	else:
		rng.restore(snapshot)
	var multiplier_values: Array = config.get("multiplier_values", [2, 3, 5]) if typeof(config.get("multiplier_values", [])) == TYPE_ARRAY else [2, 3, 5]
	while pucks.size() < floor_count:
		var kind_roll := rng.randi_range(1, 100)
		var kind := "multiplier" if kind_roll <= 62 else "lock" if kind_roll <= 84 else "dud"
		pucks.append({
			"id": "ridge_restock_%06d" % serial,
			"spawn_action": -1,
			"kind": kind,
			"multiplier": int(multiplier_values[rng.randi_range(0, multiplier_values.size() - 1)]) if kind == "multiplier" else 1,
			"charges": maxi(1, int(config.get("multiplier_drop_count", 2))),
			"spawn_x_milli": rng.randi_range(80, 920),
			"spawn_depth_milli": rng.randi_range(80, 520),
			"jam_hole_index": rng.randi_range(0, 2) if kind == "dud" else -1,
		})
		serial += 1
	state["pucks"] = pucks
	state["replenish_serial"] = serial
	state["replenish_rng"] = rng.snapshot()
