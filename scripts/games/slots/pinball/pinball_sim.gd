class_name PinballSim
extends RefCounted

# Simulates pinball at a fixed timestep.

const FIXED_DT := 1.0 / 120.0
const RNG_MODULUS := 2147483647
const RNG_MULTIPLIER := 48271
const EPSILON := 0.000001

const EVENT_PEG := 1
const EVENT_BUMPER := 2
const EVENT_WALL := 3
const EVENT_POCKET := 4
const EVENT_DRAIN := 5
const EVENT_SKILL := 6
const EVENT_SLINGSHOT := 7
const EVENT_LAUNCHER := 8
const EVENT_NUDGE := 9
const EVENT_TILT := 10
const EVENT_FLIPPER := 11
const EVENT_MULTIPLIER := 12
const EVENT_TIMEOUT := 13
const EVENT_TARGET := 14
const EVENT_GATE := 15
const EVENT_JACKPOT := 16
const EVENT_SUPER_JACKPOT := 17
const EVENT_SPAWNER := 18

const SENSOR_SKILL := 1
const SENSOR_SLINGSHOT := 2
const SENSOR_LAUNCHER := 3
const SENSOR_MULTIPLIER := 4
const SENSOR_TARGET := 5
const SENSOR_GATE := 6
const SENSOR_JACKPOT := 7
const SENSOR_SUPER_JACKPOT := 8
const SENSOR_SPAWNER := 9

const RECT_DRAIN := 1
const RECT_POCKET := 2
const RECT_JACKPOT := 3
const RECT_SUPER_JACKPOT := 4

var gravity := 3.15
var ball_radius := 0.013
var wall_restitution := 0.40
var linear_damping := 0.999
var max_speed := 9.0
var max_ticks := 960
var max_balls := 12
var active_ball_cap := 8
var max_events_per_tick := 12
var tilt_threshold := 1.0
var tilt_decay_per_tick := 0.006
var tilt_per_nudge := 0.34
var launch_position := Vector2(0.5, 0.075)
var launch_min_speed := 0.55
var launch_max_speed := 1.85
var launch_spread := 0.035
var skill_power := 0.82
var skill_width := 0.03

const CONTACT_BANDS := 16
var _peg_ranges: Array[Vector2i] = []
var peg_positions := PackedVector2Array()
var peg_radii := PackedFloat32Array()
var _peg_reach_squared := PackedFloat64Array()
var peg_awards := PackedInt32Array()
var peg_restitution := PackedFloat32Array()
var peg_bias := PackedFloat32Array()
var peg_ids := PackedStringArray()

var bumper_positions := PackedVector2Array()
var bumper_radii := PackedFloat32Array()
var _bumper_reach_squared := PackedFloat64Array()
var bumper_awards := PackedInt32Array()
var bumper_restitution := PackedFloat32Array()
var bumper_kicks := PackedVector2Array()
var bumper_cooldowns := PackedInt32Array()
var bumper_ready_tick := PackedInt32Array()
var bumper_ids := PackedStringArray()

var _sensor_ranges: Array[Vector2i] = []
var sensor_positions := PackedVector2Array()
var sensor_radii := PackedFloat32Array()
var _sensor_reach_squared := PackedFloat64Array()
var sensor_types := PackedInt32Array()
var sensor_awards := PackedInt32Array()
var sensor_kicks := PackedVector2Array()
var sensor_cooldowns := PackedInt32Array()
var sensor_ready_tick := PackedInt32Array()
var sensor_ids := PackedStringArray()

var rect_positions := PackedVector2Array()
var rect_sizes := PackedVector2Array()
var rect_types := PackedInt32Array()
var rect_awards := PackedInt32Array()
var rect_ids := PackedStringArray()

var flipper_positions := PackedVector2Array()
var flipper_radii := PackedFloat32Array()
var flipper_sides := PackedInt32Array()
var flipper_kicks := PackedVector2Array()
var flipper_ready_tick := PackedInt32Array()
var flipper_window_until_tick := PackedInt32Array()
var flipper_ids := PackedStringArray()

var positions := PackedVector2Array()
var previous_positions := PackedVector2Array()
var velocities := PackedVector2Array()
var spins := PackedFloat32Array()
var active_flags := PackedInt32Array()
var age_ticks := PackedInt32Array()
var ball_sequence := PackedInt32Array()
var progress_y := PackedFloat32Array()
var stuck_ticks := PackedInt32Array()

var event_ticks := PackedInt32Array()
var event_types := PackedInt32Array()
var event_elements := PackedInt32Array()
var event_balls := PackedInt32Array()
var event_awards := PackedInt32Array()
var event_positions := PackedVector2Array()
var event_ring_size := 512
var event_write_index := 0
var event_total_count := 0
var events_this_tick := 0

var tick := 0
var rng_seed := 1
var rng_state := 1
var total_awarded := 0
var gross_awarded := 0
var session_cap := 500
var points_per_bet := 1
var stake := 1
var point_carry := 0
var sequence_progress: Dictionary = {}
var sequence_count := 0
var session_multiplier := 1
var balls_launched := 0
var drain_count := 0
var timeout_count := 0
var tilt_meter := 0.0
var tilted := false
var max_active_seen := 0
var max_events_seen := 0
var max_tick_usec := 0
var accumulated_tick_usec := 0
var measured_ticks := 0
var spawn_count := 0
var collision_count := 0
var max_substeps_seen := 0
var ball_save_count := 0
var nudge_x := 0.0
var nudge_y := 0.0
var nudge_pending := false
var nudge_count := 0
var flipper_window_count := 0
var flipper_rescue_count := 0
var flipper_left_pressed := false
var flipper_right_pressed := false
var bumper_battery_hits_config := 0
var bumper_battery_hits_remaining := 0
var bumper_battery_award_percent := 0
var bumper_battery_kick_percent := 100
var return_spring_uses_config := 0
var return_spring_remaining := 0
var return_spring_impulse := 0


func configure(compiled_board: Dictionary, seed_value: int, params: Dictionary = {}) -> void:
	gravity = float(compiled_board.get("gravity", gravity))
	ball_radius = float(compiled_board.get("ball_radius", ball_radius))
	wall_restitution = float(compiled_board.get("wall_restitution", wall_restitution))
	linear_damping = float(compiled_board.get("linear_damping", linear_damping))
	max_speed = float(compiled_board.get("max_speed", max_speed))
	max_ticks = maxi(1, int(compiled_board.get("max_ticks", max_ticks)))
	max_balls = maxi(1, int(compiled_board.get("max_balls", max_balls)))
	active_ball_cap = maxi(1, int(compiled_board.get("active_ball_cap", active_ball_cap)))
	event_ring_size = maxi(32, int(compiled_board.get("event_ring_size", event_ring_size)))
	max_events_per_tick = maxi(1, int(compiled_board.get("max_events_per_tick", max_events_per_tick)))
	tilt_threshold = float(compiled_board.get("tilt_threshold", tilt_threshold))
	tilt_decay_per_tick = float(compiled_board.get("tilt_decay_per_tick", tilt_decay_per_tick))
	tilt_per_nudge = float(compiled_board.get("tilt_per_nudge", tilt_per_nudge))
	launch_position = read_vector(compiled_board.get("launch_position"), launch_position)
	launch_min_speed = float(compiled_board.get("launch_min_speed", launch_min_speed))
	launch_max_speed = float(compiled_board.get("launch_max_speed", launch_max_speed))
	launch_spread = float(compiled_board.get("launch_spread", launch_spread))
	skill_power = float(compiled_board.get("skill_power", skill_power))
	skill_width = float(compiled_board.get("skill_width", skill_width))
	points_per_bet = maxi(1,int(params.get("points_per_bet",1)))
	stake = maxi(1,int(params.get("stake",1)))
	session_cap = maxi(1, int(params.get("cap", compiled_board.get("cap", 500))))
	peg_positions = compiled_board.get("peg_positions", PackedVector2Array())
	peg_radii = compiled_board.get("peg_radii", PackedFloat32Array())
	_peg_reach_squared = _contact_distances_squared(peg_radii)
	_peg_ranges = _contact_ranges(peg_positions, peg_radii)
	peg_awards = compiled_board.get("peg_awards", PackedInt32Array())
	peg_restitution = compiled_board.get("peg_restitution", PackedFloat32Array())
	peg_bias = compiled_board.get("peg_bias", PackedFloat32Array())
	peg_ids = compiled_board.get("peg_ids", PackedStringArray())
	bumper_positions = compiled_board.get("bumper_positions", PackedVector2Array())
	bumper_radii = compiled_board.get("bumper_radii", PackedFloat32Array())
	_bumper_reach_squared = _contact_distances_squared(bumper_radii)
	bumper_awards = compiled_board.get("bumper_awards", PackedInt32Array())
	bumper_restitution = compiled_board.get("bumper_restitution", PackedFloat32Array())
	bumper_kicks = compiled_board.get("bumper_kicks", PackedVector2Array())
	bumper_cooldowns = compiled_board.get("bumper_cooldowns", PackedInt32Array())
	bumper_ids = compiled_board.get("bumper_ids", PackedStringArray())
	sensor_positions = compiled_board.get("sensor_positions", PackedVector2Array())
	sensor_radii = compiled_board.get("sensor_radii", PackedFloat32Array())
	_sensor_reach_squared = _contact_distances_squared(sensor_radii)
	_sensor_ranges = _contact_ranges(sensor_positions, sensor_radii)
	sensor_types = compiled_board.get("sensor_types", PackedInt32Array())
	sensor_awards = compiled_board.get("sensor_awards", PackedInt32Array())
	sensor_kicks = compiled_board.get("sensor_kicks", PackedVector2Array())
	sensor_cooldowns = compiled_board.get("sensor_cooldowns", PackedInt32Array())
	sensor_ids = compiled_board.get("sensor_ids", PackedStringArray())
	rect_positions = compiled_board.get("rect_positions", PackedVector2Array())
	rect_sizes = compiled_board.get("rect_sizes", PackedVector2Array())
	rect_types = compiled_board.get("rect_types", PackedInt32Array())
	rect_awards = compiled_board.get("rect_awards", PackedInt32Array())
	rect_ids = compiled_board.get("rect_ids", PackedStringArray())
	flipper_positions = compiled_board.get("flipper_positions", PackedVector2Array())
	flipper_radii = compiled_board.get("flipper_radii", PackedFloat32Array())
	flipper_sides = compiled_board.get("flipper_sides", PackedInt32Array())
	flipper_kicks = compiled_board.get("flipper_kicks", PackedVector2Array())
	flipper_ids = compiled_board.get("flipper_ids", PackedStringArray())
	bumper_battery_hits_config = maxi(0, int(compiled_board.get("bumper_battery_hits", 0)))
	bumper_battery_award_percent = maxi(0, int(compiled_board.get("bumper_battery_award_percent", 0)))
	bumper_battery_kick_percent = maxi(0, int(compiled_board.get("bumper_battery_kick_percent", 100)))
	return_spring_uses_config = maxi(0, int(compiled_board.get("return_spring_uses", 0)))
	return_spring_impulse = maxi(0, int(compiled_board.get("return_spring_impulse", 0)))
	_resize_runtime_arrays()
	rng_seed = _normalize_seed(seed_value)
	rng_state = rng_seed
	reset_round()


func reset_round() -> void:
	tick = 0
	total_awarded = 0
	gross_awarded = 0
	point_carry = 0
	sequence_progress = {}
	sequence_count = 0
	session_multiplier = 1
	balls_launched = 0
	drain_count = 0
	timeout_count = 0
	tilt_meter = 0.0
	tilted = false
	max_active_seen = 0
	max_events_seen = 0
	max_tick_usec = 0
	accumulated_tick_usec = 0
	measured_ticks = 0
	spawn_count = 0
	collision_count = 0
	max_substeps_seen = 0
	ball_save_count = 0
	nudge_pending = false
	nudge_count = 0
	flipper_window_count = 0
	flipper_rescue_count = 0
	bumper_battery_hits_remaining = bumper_battery_hits_config
	return_spring_remaining = return_spring_uses_config
	flipper_left_pressed = false
	flipper_right_pressed = false
	event_write_index = 0
	event_total_count = 0
	_clear_int_array(active_flags)
	_clear_int_array(age_ticks)
	_clear_int_array(ball_sequence)
	_clear_float_array(progress_y)
	_clear_int_array(stuck_ticks)
	_clear_int_array(bumper_ready_tick)
	_clear_int_array(sensor_ready_tick)
	_clear_int_array(flipper_ready_tick)
	_clear_int_array(flipper_window_until_tick)


func launch_ball(params: Dictionary = {}) -> int:
	if active_ball_count() >= active_ball_cap:
		return -1
	var index := _first_free_ball()
	if index < 0:
		return -1
	var power := _normalized_power(params.get("power", 0.68))
	var aim := clampf(float(params.get("aim", 0.0)), -1.0, 1.0)
	var start := read_vector(params.get("position"), launch_position)
	var angle := aim * 0.52 + _rand_signed() * launch_spread
	var direction := Vector2(sin(angle), cos(angle)).normalized()
	var speed := lerpf(launch_min_speed, launch_max_speed, power)
	positions[index] = start
	previous_positions[index] = start
	velocities[index] = direction * speed
	spins[index] = _rand_signed() * 0.03
	active_flags[index] = 1
	age_ticks[index] = 0
	ball_sequence[index] = balls_launched
	progress_y[index] = start.y
	stuck_ticks[index] = 0
	balls_launched += 1
	spawn_count += 1
	if absf(power - skill_power) <= skill_width:
		_register_event(EVENT_SKILL, 2000, index, 8, start)
		velocities[index] *= 1.08
	_update_max_active()
	return index


func set_controls(p_nudge_x: float = 0.0, p_nudge_y: float = 0.0, p_flipper_left: bool = false, p_flipper_right: bool = false) -> void:
	nudge_x = clampf(p_nudge_x, -1.0, 1.0)
	nudge_y = clampf(p_nudge_y, -1.0, 1.0)
	nudge_pending = absf(nudge_x) > 0.001 or absf(nudge_y) > 0.001
	flipper_left_pressed = p_flipper_left
	flipper_right_pressed = p_flipper_right


func apply_input(input: Dictionary) -> void:
	set_controls(
		float(input.get("nudge_x", input.get("x", 0.0))),
		float(input.get("nudge_y", input.get("y", 0.0))),
		bool(input.get("flipper_left", false)),
		bool(input.get("flipper_right", false))
	)


func advance(delta_msec: int, input: Dictionary = {}) -> void:
	if not input.is_empty():
		apply_input(input)
	var ticks_to_run := maxi(1, int(round(float(delta_msec) / (FIXED_DT * 1000.0))))
	for _i in range(ticks_to_run):
		step_tick()


func step_tick() -> void:
	var before_usec := Time.get_ticks_usec()
	tick += 1
	events_this_tick = 0
	_decay_tilt()
	_apply_nudge()
	_step_flippers()
	# Keep every ball on the same substep clock so a pair meets at the
	# same instant, including fast crossings on multiball releases.
	var substeps := 1
	var count := 0
	for i in max_balls:
		if not active_flags[i]:
			continue
		count += 1
		previous_positions[i] = positions[i]
		velocities[i] = _clamped_velocity((velocities[i] + Vector2.DOWN*gravity*FIXED_DT)*linear_damping)
		_try_return_spring(i)
		substeps = maxi(substeps, ceili(velocities[i].length()*FIXED_DT/ball_radius))
	if count > 1:
		substeps = maxi(3,substeps)
	substeps = clampi(substeps,1,6)
	max_substeps_seen = maxi(max_substeps_seen,substeps)
	for step in substeps:
		var fraction := float(step+1)/substeps
		for i in max_balls:
			if not active_flags[i]:
				continue
			_step_ball(i, FIXED_DT/substeps, fraction)
			if count>1 and active_flags[i]:
				for j in i:
					if active_flags[j]:
						_resolve_pair(i,j)
	for i in max_balls:
		if active_flags[i]:
			_try_return_spring(i)
			_prevent_stuck_loop(i)
			age_ticks[i] += 1
			if age_ticks[i] >= max_ticks and active_flags[i]:
				timeout_count += 1
				_drain_ball(i, EVENT_TIMEOUT, 3999, positions[i])
	_update_max_active()
	var elapsed := Time.get_ticks_usec() - before_usec
	accumulated_tick_usec += elapsed
	measured_ticks += 1
	max_tick_usec = maxi(max_tick_usec, elapsed)
	max_events_seen = maxi(max_events_seen, events_this_tick)
	flipper_left_pressed = false
	flipper_right_pressed = false


func active_ball_count() -> int:
	var total := 0
	for index in range(max_balls):
		total += active_flags[index]
	return total


func event_log_since(start_total_count: int = 0) -> Array:
	var result: Array = []
	var available := mini(event_total_count, event_ring_size)
	var first_count := event_total_count - available
	var begin_count := clampi(start_total_count, first_count, event_total_count)
	for absolute_count in range(begin_count, event_total_count):
		var ring_index := posmod(event_write_index - (event_total_count - absolute_count), event_ring_size)
		result.append({
			"element_id": _event_element_id(int(event_types[ring_index]), int(event_elements[ring_index])),
			"element_type": _event_type_name(int(event_types[ring_index])),
			"position": _point_payload(event_positions[ring_index]),
			"award": int(event_awards[ring_index]),
			"time": snappedf(float(event_ticks[ring_index]) * FIXED_DT, 0.0001),
			"ball_index": int(event_balls[ring_index]),
		})
	return result


func active_position_log(local_time: float = -1.0) -> Array:
	var result: Array = []
	var time_value := snappedf(float(tick) * FIXED_DT, 0.0001) if local_time < 0.0 else snappedf(local_time, 0.0001)
	for ball_index in range(max_balls):
		if active_flags[ball_index] == 0:
			continue
		result.append({
			"time": time_value,
			"ball_index": ball_index,
			"position": _point_payload(positions[ball_index]),
			"velocity": _point_payload(velocities[ball_index]),
			"spin": float(spins[ball_index]),
		})
	return result


func compact_snapshot() -> Dictionary:
	return {
		"tick": tick,
		"total_awarded": total_awarded,
		"gross_awarded": gross_awarded,
		"point_carry": point_carry,
		"balls_launched": balls_launched,
		"active_ball_count": active_ball_count(),
		"drain_count": drain_count,
		"tilt_meter": snappedf(tilt_meter, 0.001),
		"tilted": tilted,
		"session_multiplier": session_multiplier,
		"event_total_count": event_total_count,
		"max_active_seen": max_active_seen,
		"nudge_count": nudge_count,
		"flipper_window_count": flipper_window_count,
		"flipper_rescue_count": flipper_rescue_count,
		"bumper_battery_hits_remaining": bumper_battery_hits_remaining,
		"return_spring_remaining": return_spring_remaining,
		"spawn_count": spawn_count,
		"collision_count": collision_count,
		"max_substeps": max_substeps_seen,
		"ball_save_count": ball_save_count,
		"avg_tick_usec": float(accumulated_tick_usec) / float(maxi(1, measured_ticks)),
		"max_tick_usec": max_tick_usec,
		"max_events_per_tick": max_events_seen,
	}


# Run only at an action boundary.
func transaction_snapshot() -> Dictionary:
	return {
		"sequence_progress": sequence_progress.duplicate(true),
		"sequence_count": sequence_count,
		"bumper_ready_tick": bumper_ready_tick.duplicate(),
		"sensor_ready_tick": sensor_ready_tick.duplicate(),
		"flipper_ready_tick": flipper_ready_tick.duplicate(),
		"flipper_window_until_tick": flipper_window_until_tick.duplicate(),
		"positions": positions.duplicate(),
		"previous_positions": previous_positions.duplicate(),
		"velocities": velocities.duplicate(),
		"spins": spins.duplicate(),
		"active_flags": active_flags.duplicate(),
		"age_ticks": age_ticks.duplicate(),
		"ball_sequence": ball_sequence.duplicate(),
		"progress_y": progress_y.duplicate(),
		"stuck_ticks": stuck_ticks.duplicate(),
		"event_ticks": event_ticks.duplicate(),
		"event_types": event_types.duplicate(),
		"event_elements": event_elements.duplicate(),
		"event_balls": event_balls.duplicate(),
		"event_awards": event_awards.duplicate(),
		"event_positions": event_positions.duplicate(),
		"event_write_index": event_write_index,
		"event_total_count": event_total_count,
		"events_this_tick": events_this_tick,
		"tick": tick,
		"rng_state": rng_state,
		"total_awarded": total_awarded,
		"gross_awarded": gross_awarded,
		"point_carry": point_carry,
		"session_multiplier": session_multiplier,
		"balls_launched": balls_launched,
		"drain_count": drain_count,
		"timeout_count": timeout_count,
		"tilt_meter": tilt_meter,
		"tilted": tilted,
		"max_active_seen": max_active_seen,
		"max_events_seen": max_events_seen,
		"max_tick_usec": max_tick_usec,
		"accumulated_tick_usec": accumulated_tick_usec,
		"measured_ticks": measured_ticks,
		"spawn_count": spawn_count,
		"collision_count": collision_count,
		"max_substeps_seen": max_substeps_seen,
		"ball_save_count": ball_save_count,
		"nudge_x": nudge_x,
		"nudge_y": nudge_y,
		"nudge_pending": nudge_pending,
		"nudge_count": nudge_count,
		"flipper_window_count": flipper_window_count,
		"flipper_rescue_count": flipper_rescue_count,
		"flipper_left_pressed": flipper_left_pressed,
		"flipper_right_pressed": flipper_right_pressed,
		"bumper_battery_hits_remaining": bumper_battery_hits_remaining,
		"return_spring_remaining": return_spring_remaining,
	}


func complete_transaction_snapshot_valid(snapshot: Dictionary) -> bool:
	# Read snapshot dimensions without restoring or advancing state.
	var prototype := transaction_snapshot()
	# Require exact types for current fields. Leave future fields opaque.
	for key in prototype:
		# Older saves predate fractional scoring and live target progress.
		if key in ["sequence_progress","sequence_count","point_carry"] and not snapshot.has(key):
			continue
		var expected: Variant = prototype[key]
		var value: Variant = snapshot.get(key, null)
		if typeof(value) != typeof(expected):
			return false
		match typeof(expected):
			TYPE_PACKED_INT32_ARRAY:
				if value.size() != expected.size():
					return false
			TYPE_PACKED_FLOAT32_ARRAY:
				if value.size() != expected.size():
					return false
				for number in value:
					if not is_finite(float(number)):
						return false
			TYPE_PACKED_VECTOR2_ARRAY:
				if value.size() != expected.size():
					return false
				for point in value:
					if not (point as Vector2).is_finite():
						return false
			TYPE_INT:
				if int(value) < 0:
					return false
			TYPE_FLOAT:
				if not is_finite(float(value)):
					return false
	if int(snapshot["rng_state"]) < 1 or int(snapshot["rng_state"]) >= RNG_MODULUS \
			or int(snapshot["session_multiplier"]) < 1 \
			or int(snapshot["event_write_index"]) >= event_ring_size \
			or int(snapshot["total_awarded"]) > session_cap:
		return false
	for flag in snapshot["active_flags"]:
		if flag != 0 and flag != 1:
			return false
	return true


func restore_transaction_snapshot(snapshot: Dictionary) -> bool:
	var required := [
		"bumper_ready_tick", "sensor_ready_tick", "flipper_ready_tick", "flipper_window_until_tick",
		"positions", "previous_positions", "velocities", "spins", "active_flags", "age_ticks",
		"ball_sequence", "progress_y", "stuck_ticks", "event_ticks", "event_types", "event_elements",
		"event_balls", "event_awards", "event_positions",
	]
	for key in required:
		if not snapshot.has(key):
			return false
	sequence_progress = snapshot.get("sequence_progress",{}).duplicate(true)
	sequence_count = int(snapshot.get("sequence_count",0))
	bumper_ready_tick = snapshot["bumper_ready_tick"].duplicate()
	sensor_ready_tick = snapshot["sensor_ready_tick"].duplicate()
	flipper_ready_tick = snapshot["flipper_ready_tick"].duplicate()
	flipper_window_until_tick = snapshot["flipper_window_until_tick"].duplicate()
	positions = snapshot["positions"].duplicate()
	previous_positions = snapshot["previous_positions"].duplicate()
	velocities = snapshot["velocities"].duplicate()
	spins = snapshot["spins"].duplicate()
	active_flags = snapshot["active_flags"].duplicate()
	age_ticks = snapshot["age_ticks"].duplicate()
	ball_sequence = snapshot["ball_sequence"].duplicate()
	progress_y = snapshot["progress_y"].duplicate()
	stuck_ticks = snapshot["stuck_ticks"].duplicate()
	event_ticks = snapshot["event_ticks"].duplicate()
	event_types = snapshot["event_types"].duplicate()
	event_elements = snapshot["event_elements"].duplicate()
	event_balls = snapshot["event_balls"].duplicate()
	event_awards = snapshot["event_awards"].duplicate()
	event_positions = snapshot["event_positions"].duplicate()
	event_write_index = int(snapshot.get("event_write_index", 0))
	event_total_count = int(snapshot.get("event_total_count", 0))
	events_this_tick = int(snapshot.get("events_this_tick", 0))
	tick = int(snapshot.get("tick", 0))
	rng_state = int(snapshot.get("rng_state", rng_state))
	total_awarded = int(snapshot.get("total_awarded", 0))
	gross_awarded = int(snapshot.get("gross_awarded", 0))
	point_carry = clampi(int(snapshot.get("point_carry",0)),0,points_per_bet-1)
	session_multiplier = int(snapshot.get("session_multiplier", 1))
	balls_launched = int(snapshot.get("balls_launched", 0))
	drain_count = int(snapshot.get("drain_count", 0))
	timeout_count = int(snapshot.get("timeout_count", 0))
	tilt_meter = float(snapshot.get("tilt_meter", 0.0))
	tilted = bool(snapshot.get("tilted", false))
	max_active_seen = int(snapshot.get("max_active_seen", 0))
	max_events_seen = int(snapshot.get("max_events_seen", 0))
	max_tick_usec = int(snapshot.get("max_tick_usec", 0))
	accumulated_tick_usec = int(snapshot.get("accumulated_tick_usec", 0))
	measured_ticks = int(snapshot.get("measured_ticks", 0))
	spawn_count = int(snapshot.get("spawn_count", 0))
	collision_count = int(snapshot.get("collision_count", 0))
	max_substeps_seen = int(snapshot.get("max_substeps_seen", 0))
	ball_save_count = int(snapshot.get("ball_save_count", 0))
	nudge_x = float(snapshot.get("nudge_x", 0.0))
	nudge_y = float(snapshot.get("nudge_y", 0.0))
	nudge_pending = bool(snapshot.get("nudge_pending", false))
	nudge_count = int(snapshot.get("nudge_count", 0))
	flipper_window_count = int(snapshot.get("flipper_window_count", 0))
	flipper_rescue_count = int(snapshot.get("flipper_rescue_count", 0))
	flipper_left_pressed = bool(snapshot.get("flipper_left_pressed", false))
	flipper_right_pressed = bool(snapshot.get("flipper_right_pressed", false))
	bumper_battery_hits_remaining = int(snapshot.get("bumper_battery_hits_remaining", 0))
	return_spring_remaining = int(snapshot.get("return_spring_remaining", 0))
	return true


func _resize_runtime_arrays() -> void:
	positions.resize(max_balls)
	previous_positions.resize(max_balls)
	velocities.resize(max_balls)
	spins.resize(max_balls)
	active_flags.resize(max_balls)
	age_ticks.resize(max_balls)
	ball_sequence.resize(max_balls)
	progress_y.resize(max_balls)
	stuck_ticks.resize(max_balls)
	bumper_ready_tick.resize(bumper_positions.size())
	sensor_ready_tick.resize(sensor_positions.size())
	flipper_ready_tick.resize(flipper_positions.size())
	flipper_window_until_tick.resize(flipper_positions.size())
	event_ticks.resize(event_ring_size)
	event_types.resize(event_ring_size)
	event_elements.resize(event_ring_size)
	event_balls.resize(event_ring_size)
	event_awards.resize(event_ring_size)
	event_positions.resize(event_ring_size)


func _step_ball(i: int, dt: float, fraction: float) -> void:
	_resolve_walls(i, positions[i]+velocities[i]*dt, velocities[i])
	if not active_flags[i]:
		return
	_resolve_pegs(i, positions[i], velocities[i])
	_resolve_bumpers(i, positions[i], velocities[i])
	_resolve_sensors(i, positions[i], velocities[i])
	if positions[i].y > 0.62:
		_resolve_flippers(i, fraction)
		_resolve_rects(i, positions[i])


# Equal mass steel balls. Separate around the midpoint, then exchange
# normal momentum and a bounded tangential impulse at the contact patch.
func _resolve_pair(i: int, j: int) -> void:
	var delta := positions[j]-positions[i]
	var diameter := 2.0*ball_radius
	if delta.length_squared()>=diameter*diameter:
		return
	var distance := delta.length()
	var normal := delta/distance if distance>EPSILON else Vector2.RIGHT
	var separation := normal*((diameter-distance)*0.5+0.00001)
	positions[i] -= separation
	positions[j] += separation
	var relative := velocities[j]-velocities[i]
	var closing := -relative.dot(normal)
	if closing<=0.0:
		return
	var tangent := Vector2(-normal.y,normal.x)
	var slide := relative.dot(tangent)-spins[i]-spins[j]
	var friction := clampf(-slide/7.0,-0.06*closing,0.06*closing)
	var impulse := normal*(0.965*closing)+tangent*friction
	velocities[i] = _clamped_velocity(velocities[i]-impulse)
	velocities[j] = _clamped_velocity(velocities[j]+impulse)
	spins[i] -= 2.5*friction
	spins[j] -= 2.5*friction
	collision_count += 1


func _resolve_walls(ball_index: int, pos: Vector2, vel: Vector2) -> void:
	var hit := false
	if pos.x < ball_radius:
		pos.x = ball_radius
		vel.x = absf(vel.x) * wall_restitution
		hit = true
	elif pos.x > 1.0 - ball_radius:
		pos.x = 1.0 - ball_radius
		vel.x = -absf(vel.x) * wall_restitution
		hit = true
	if pos.y < ball_radius:
		pos.y = ball_radius
		vel.y = absf(vel.y) * wall_restitution
		hit = true
	if pos.y > 1.030:
		positions[ball_index] = pos
		velocities[ball_index] = vel
		_drain_ball(ball_index, EVENT_DRAIN, 3998, pos)
		return
	positions[ball_index] = pos
	velocities[ball_index] = _clamped_velocity(vel)
	if hit:
		_register_event(EVENT_WALL, -1, ball_index, 0, pos)


func _try_return_spring(ball_index: int) -> void:
	if return_spring_remaining <= 0 or active_flags[ball_index] == 0:
		return
	var pos := positions[ball_index]
	var vel := velocities[ball_index]
	if pos.y < 0.700 or pos.y > 0.950:
		return
	if vel.y < 0.05 or vel.length() > 0.92:
		return
	var impulse := maxf(0.60, float(return_spring_impulse) / 100.0)
	vel += Vector2(0.0, -impulse)
	pos.y = maxf(ball_radius, pos.y - 0.006)
	return_spring_remaining -= 1
	positions[ball_index] = pos
	velocities[ball_index] = _clamped_velocity(vel)
	_register_event(EVENT_LAUNCHER, -4, ball_index, 0, pos)


func _prevent_stuck_loop(ball_index: int) -> void:
	if active_flags[ball_index] == 0:
		return
	var pos := positions[ball_index]
	var vel := velocities[ball_index]
	# A shot travelling back up the table is still in play. Only a sustained
	# standstill on a post should trip the mechanical ball search.
	if vel.length_squared()>0.09*0.09 or absf(pos.y-progress_y[ball_index])>0.006:
		progress_y[ball_index] = pos.y
		stuck_ticks[ball_index] = 0
		return
	if age_ticks[ball_index] < 90:
		return
	stuck_ticks[ball_index] = int(stuck_ticks[ball_index]) + 1
	if int(stuck_ticks[ball_index]) < 72:
		return
	if pos.y >= 0.880:
		_drain_ball(ball_index, EVENT_TIMEOUT, 3999, pos)
		return
	velocities[ball_index] = _clamped_velocity(vel + Vector2(0.19 if pos.x<0.5 else -0.19,-0.22))
	progress_y[ball_index] = positions[ball_index].y
	stuck_ticks[ball_index] = 0
	ball_save_count += 1
	_register_event(EVENT_NUDGE, -5, ball_index, 0, positions[ball_index])


static func _contact_band(y: float) -> int:
	return clampi(floori(y * CONTACT_BANDS), 0, CONTACT_BANDS - 1)


# Keep the same precision as the radius sum and product in the contact test.
func _contact_distances_squared(radii: PackedFloat32Array) -> PackedFloat64Array:
	var distances := PackedFloat64Array()
	distances.resize(radii.size())
	for i in radii.size():
		var reach := ball_radius + radii[i]
		distances[i] = reach * reach
	return distances


func _contact_ranges(centers: PackedVector2Array, radii: PackedFloat32Array) -> Array[Vector2i]:
	var ranges: Array[Vector2i] = []
	ranges.resize(CONTACT_BANDS)
	ranges.fill(Vector2i(centers.size(), 0))
	for index in centers.size():
		var y := centers[index].y
		var reach := ball_radius + radii[index] + EPSILON
		for band in range(_contact_band(y - reach), _contact_band(y + reach) + 1):
			ranges[band] = Vector2i(mini(ranges[band].x, index), index + 1)
	return ranges


func _resolve_pegs(ball_index: int, pos: Vector2, vel: Vector2) -> void:
	var span := _peg_ranges[_contact_band(pos.y)]
	var next := span.x
	while next < span.y:
		var index := next
		next += 1
		var peg_pos := peg_positions[index]
		var dist_sq := pos.distance_squared_to(peg_pos)
		if dist_sq >= _peg_reach_squared[index] or dist_sq <= EPSILON:
			continue
		var min_dist := ball_radius + peg_radii[index]
		var normal := (pos - peg_pos) / sqrt(dist_sq)
		pos = peg_pos + normal * (min_dist + 0.0002)
		# Contact can move the ball across bands. Test every remaining
		# peg in board order against the corrected position.
		span.y = peg_positions.size()
		vel = _bounce_velocity(ball_index, vel, normal, float(peg_restitution[index]), float(peg_bias[index]))
		positions[ball_index] = pos
		velocities[ball_index] = _clamped_velocity(vel)
		collision_count += 1
		_register_event(EVENT_PEG, index, ball_index, int(peg_awards[index]), pos)


func _resolve_bumpers(ball_index: int, pos: Vector2, vel: Vector2) -> void:
	for index in range(bumper_positions.size()):
		var bumper_pos := bumper_positions[index]
		var dist_sq := pos.distance_squared_to(bumper_pos)
		if dist_sq >= _bumper_reach_squared[index] or dist_sq <= EPSILON:
			continue
		var min_dist := ball_radius + bumper_radii[index]
		var normal := (pos - bumper_pos) / sqrt(dist_sq)
		pos = bumper_pos + normal * (min_dist + 0.0003)
		var kick := bumper_kicks[index]
		var award := int(bumper_awards[index])
		if bumper_battery_hits_remaining > 0 and tick >= int(bumper_ready_tick[index]):
			kick *= maxf(1.0, float(bumper_battery_kick_percent) / 100.0)
			award += maxi(1, int(round(float(maxi(1, award) * bumper_battery_award_percent) / 100.0)))
			bumper_battery_hits_remaining -= 1
		vel = _bounce_velocity(ball_index, vel, normal, float(bumper_restitution[index]), 0.0)
		if tick >= int(bumper_ready_tick[index]):
			# A pop bumper fires away from the point of contact.
			vel += normal*kick.length()*0.69+kick*0.22
		positions[ball_index] = pos
		velocities[ball_index] = _clamped_velocity(vel)
		collision_count += 1
		if tick >= int(bumper_ready_tick[index]):
			bumper_ready_tick[index] = tick + int(bumper_cooldowns[index])
			_register_event(EVENT_BUMPER, 1000 + index, ball_index, award, pos)


func _resolve_sensors(ball_index: int, pos: Vector2, vel: Vector2) -> void:
	var span := _sensor_ranges[_contact_band(pos.y)]
	for index in range(span.x, span.y):
		if pos.distance_squared_to(sensor_positions[index]) >= _sensor_reach_squared[index]:
			continue
		if tick < int(sensor_ready_tick[index]):
			continue
		sensor_ready_tick[index] = tick + int(sensor_cooldowns[index])
		var sensor_type := int(sensor_types[index])
		var event_type := EVENT_LAUNCHER
		if sensor_type == SENSOR_SKILL:
			event_type = EVENT_SKILL
		elif sensor_type == SENSOR_SLINGSHOT:
			event_type = EVENT_SLINGSHOT
		elif sensor_type == SENSOR_MULTIPLIER:
			event_type = EVENT_MULTIPLIER
			session_multiplier = mini(3, session_multiplier + 1)
		elif sensor_type == SENSOR_TARGET:
			event_type = EVENT_TARGET
		elif sensor_type == SENSOR_GATE:
			event_type = EVENT_GATE
			session_multiplier = mini(3, session_multiplier + 1)
		elif sensor_type == SENSOR_JACKPOT:
			event_type = EVENT_JACKPOT
		elif sensor_type == SENSOR_SUPER_JACKPOT:
			event_type = EVENT_SUPER_JACKPOT
		elif sensor_type == SENSOR_SPAWNER:
			event_type = EVENT_SPAWNER
		vel += sensor_kicks[index]
		positions[ball_index] = pos
		velocities[ball_index] = _clamped_velocity(vel)
		collision_count += 1
		_register_event(event_type, 2000 + index, ball_index, int(sensor_awards[index]), pos)


func _resolve_rects(ball_index: int, pos: Vector2) -> void:
	for index in range(rect_positions.size()):
		var rect_pos := rect_positions[index]
		var rect_size := rect_sizes[index]
		if pos.x < rect_pos.x or pos.x > rect_pos.x + rect_size.x or pos.y < rect_pos.y or pos.y > rect_pos.y + rect_size.y:
			continue
		var rect_type := int(rect_types[index])
		if rect_type == RECT_DRAIN:
			_drain_ball(ball_index, EVENT_DRAIN, 3000 + index, pos)
			return
		if rect_type == RECT_POCKET or rect_type == RECT_JACKPOT or rect_type == RECT_SUPER_JACKPOT:
			var event_type := EVENT_POCKET
			if rect_type == RECT_JACKPOT:
				event_type = EVENT_JACKPOT
			elif rect_type == RECT_SUPER_JACKPOT:
				event_type = EVENT_SUPER_JACKPOT
			_register_event(event_type, 3000 + index, ball_index, int(rect_awards[index]), pos)
			_drain_ball(ball_index, EVENT_DRAIN, 3000 + index, pos)
			return


const STROKE_TICKS := 30
const BAT_LENGTH := 0.238


func _step_flippers() -> void:
	for i in flipper_positions.size():
		var pressed := flipper_left_pressed if flipper_sides[i]<0 else flipper_right_pressed
		if pressed and tick>=flipper_ready_tick[i] and not tilted:
			flipper_ready_tick[i] = tick+STROKE_TICKS
			flipper_window_count += 1


# Derive the blade position from the saved cooldown. Rendering, collisions
# and a resumed bonus all use the same arc around the rubber's pivot.
func flipper_arm(i: int, when: float) -> Vector2:
	var age := when - flipper_ready_tick[i] + STROKE_TICKS
	var lift := smoothstep(0.0,9.0,age)*(1.0-smoothstep(13.0,STROKE_TICKS,age))
	var angle := lerpf(0.295,-0.48,lift)
	return Vector2(-flipper_sides[i]*cos(angle),sin(angle))*BAT_LENGTH


func _resolve_flippers(ball: int, fraction: float) -> void:
	for i in flipper_positions.size():
		var pivot := flipper_positions[i]
		var offset := positions[ball]-pivot
		# Bound the whole stroke with the widest part of the rubber.
		var reach := BAT_LENGTH + flipper_radii[i] + ball_radius + EPSILON
		if offset.length_squared() > reach * reach:
			continue
		var arm := flipper_arm(i,tick+fraction)
		var along := clampf(offset.dot(arm)/arm.length_squared(),0.0,1.0)
		var delta := offset-arm*along
		var radius := ball_radius+flipper_radii[i]*(1.0-0.37*along)
		if delta.length_squared()>=radius*radius:
			continue
		var normal := delta.normalized() if delta.length_squared()>EPSILON else Vector2.UP
		positions[ball] = pivot+arm*along+normal*(radius+0.0001)
		var contact_velocity := (flipper_arm(i,tick+1)-flipper_arm(i,tick))*along/FIXED_DT
		var relative := velocities[ball]-contact_velocity
		if relative.dot(normal)>=0:
			continue
		var bounced := _bounce_velocity(ball,relative,normal,0.53,0.0)+contact_velocity
		velocities[ball] = bounced.limit_length(minf(max_speed, flipper_kicks[i].length()))
		collision_count += 1
		if contact_velocity.y < -0.08 and normal.y<0 and tick>=flipper_window_until_tick[i]:
			flipper_window_until_tick[i] = tick+9
			flipper_rescue_count += 1
			_register_event(EVENT_FLIPPER,4000+i,ball,0,positions[ball])


func _apply_nudge() -> void:
	if not nudge_pending or tilted:
		return
	var impulse := Vector2(nudge_x * 0.52, -maxf(0.0, nudge_y) * 0.16)
	var nudged_any := false
	for ball_index in range(max_balls):
		if active_flags[ball_index] == 0:
			continue
		velocities[ball_index] = _clamped_velocity(velocities[ball_index] + impulse)
		_register_event(EVENT_NUDGE, -2, ball_index, 0, positions[ball_index])
		nudged_any = true
	if nudged_any:
		nudge_count += 1
	tilt_meter += tilt_per_nudge * maxf(0.35, absf(nudge_x) + absf(nudge_y))
	nudge_pending = false
	if tilt_meter > tilt_threshold:
		tilted = true
		for ball_index in range(max_balls):
			if active_flags[ball_index] != 0:
				_drain_ball(ball_index, EVENT_TILT, -3, positions[ball_index])


func _decay_tilt() -> void:
	if tilt_meter > 0.0 and not nudge_pending:
		tilt_meter = maxf(0.0, tilt_meter - tilt_decay_per_tick)


func _bounce_velocity(ball_index: int, vel: Vector2, normal: Vector2, restitution: float, side_bias: float) -> Vector2:
	var vn := vel.dot(normal)
	if vn>=0.0:
		return vel
	var tangent := Vector2(-normal.y,normal.x)
	var normal_impulse := -(1.0+restitution)*vn
	var slip := vel.dot(tangent)-spins[ball_index]
	var friction := clampf(-slip/3.5, -normal_impulse*0.12, normal_impulse*0.12)
	spins[ball_index] = clampf(spins[ball_index]-friction*2.5,-1.5,1.5)
	return vel+normal*normal_impulse+tangent*(friction+side_bias)


func _drain_ball(ball_index: int, event_type: int, element_index: int, pos: Vector2) -> void:
	if active_flags[ball_index] == 0:
		return
	active_flags[ball_index] = 0
	drain_count += 1
	_register_event(event_type, element_index, ball_index, 0, pos)


func _register_event(event_type: int, element_index: int, ball_index: int, award: int, pos: Vector2) -> void:
	if events_this_tick >= max_events_per_tick:
		return
	# Keep fractional credit between contacts and through saves. A 2-credit
	# launch has the same scoring opportunities as a max-bet launch.
	point_carry += maxi(0,award)*session_multiplier*stake
	var gross_award := point_carry / points_per_bet
	point_carry %= points_per_bet
	var effective_award := mini(session_cap-total_awarded,gross_award)
	total_awarded += effective_award
	gross_awarded += gross_award
	event_ticks[event_write_index] = tick
	event_types[event_write_index] = event_type
	event_elements[event_write_index] = element_index
	event_balls[event_write_index] = ball_index
	event_awards[event_write_index] = effective_award
	event_positions[event_write_index] = pos
	event_write_index = posmod(event_write_index + 1, event_ring_size)
	event_total_count += 1
	events_this_tick += 1


func _clamped_velocity(vel: Vector2) -> Vector2:
	var length := vel.length()
	if length <= max_speed:
		return vel
	return vel / length * max_speed


func _first_free_ball() -> int:
	for index in range(max_balls):
		if active_flags[index] == 0:
			return index
	return -1


func _update_max_active() -> void:
	max_active_seen = maxi(max_active_seen, active_ball_count())


func _rand() -> int:
	rng_state = int((rng_state * RNG_MULTIPLIER) % RNG_MODULUS)
	return rng_state


func _rand_unit() -> float:
	return float(_rand() % 100000) / 99999.0


func _rand_signed() -> float:
	return _rand_unit() * 2.0 - 1.0


static func _normalize_seed(value: int) -> int:
	var normalized: int = abs(value) % RNG_MODULUS
	return 1 if normalized == 0 else normalized


static func _normalized_power(value: Variant) -> float:
	var power := float(value)
	if power > 1.0:
		power /= 100.0
	return clampf(power, 0.0, 1.0)


static func read_vector(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if typeof(value) == TYPE_VECTOR2:
		return value as Vector2
	if typeof(value) == TYPE_DICTIONARY:
		var dict := value as Dictionary
		return Vector2(float(dict.get("x", fallback.x)), float(dict.get("y", fallback.y)))
	if typeof(value) == TYPE_ARRAY:
		var array := value as Array
		if array.size() >= 2:
			return Vector2(float(array[0]), float(array[1]))
	return fallback


static func _clear_int_array(values: PackedInt32Array) -> void:
	for index in range(values.size()):
		values[index] = 0


static func _clear_float_array(values: PackedFloat32Array) -> void:
	for index in range(values.size()):
		values[index] = 0.0


static func _point_payload(point: Vector2) -> Dictionary:
	return {
		"x": snappedf(point.x, 0.0001),
		"y": snappedf(point.y, 0.0001),
	}


static func _event_type_name(event_type: int) -> String:
	match event_type:
		EVENT_PEG:
			return "peg"
		EVENT_BUMPER:
			return "bumper"
		EVENT_WALL:
			return "wall"
		EVENT_POCKET:
			return "pocket"
		EVENT_DRAIN:
			return "drain"
		EVENT_SKILL:
			return "skill_shot"
		EVENT_SLINGSHOT:
			return "slingshot"
		EVENT_LAUNCHER:
			return "launcher"
		EVENT_NUDGE:
			return "nudge"
		EVENT_TILT:
			return "tilt"
		EVENT_FLIPPER:
			return "flipper"
		EVENT_MULTIPLIER:
			return "multiplier"
		EVENT_TIMEOUT:
			return "drain"
		EVENT_TARGET:
			return "target"
		EVENT_GATE:
			return "gate"
		EVENT_JACKPOT:
			return "jackpot"
		EVENT_SUPER_JACKPOT:
			return "super_jackpot"
		EVENT_SPAWNER:
			return "spawner"
		_:
			return "event"


func _event_element_id(event_type: int, element_index: int) -> String:
	if element_index >= 4000:
		var flipper_index := element_index - 4000
		return str(flipper_ids[flipper_index]) if flipper_index >= 0 and flipper_index < flipper_ids.size() else "flipper_%d" % flipper_index
	if element_index >= 3000:
		var rect_index := element_index - 3000
		return str(rect_ids[rect_index]) if rect_index >= 0 and rect_index < rect_ids.size() else "slot_%d" % rect_index
	if element_index >= 2000:
		var sensor_index := element_index - 2000
		return str(sensor_ids[sensor_index]) if sensor_index >= 0 and sensor_index < sensor_ids.size() else "sensor_%d" % sensor_index
	if element_index >= 1000:
		var bumper_index := element_index - 1000
		return str(bumper_ids[bumper_index]) if bumper_index >= 0 and bumper_index < bumper_ids.size() else "bumper_%d" % bumper_index
	if element_index >= 0:
		return str(peg_ids[element_index]) if element_index < peg_ids.size() else "peg_%d" % element_index
	return _event_type_name(event_type)
