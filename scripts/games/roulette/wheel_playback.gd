extends RefCounted

const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
var spin_seconds := Dynamics.SPIN_SECONDS

# Only the displayed pose and the rim portion of the current spin live here.
# The sealed trajectory, save state and gameplay RNG are never edited.
var previous_pose := {}
var spin_id := ""
var path: Array = []
var redirect := {}
var launch_start := 0.0
var pan := 0.0
var last_draw := -1.0


func prepare(state: Dictionary) -> void:
	if state.get("phase") != "spinning" or bool(state.get("reduce_motion", false)):
		return
	var id := str(state.get("last_result", {}).get("spin_id", ""))
	if id.is_empty():
		return
	# A tap replaces only the flight after the input. Keep the camera and
	# spin channel alive, but stop overriding the new samples with the cache.
	if bool(state.last_result.get("nudged", false)):
		path = []
		return
	if id != spin_id:
		redirect = {}
		spin_id = id
		spin_seconds = float(state.get("spin_duration_msec", Dynamics.SPIN_MSEC)) * 0.001
		# Resolving and installing a new spin can take part of the first pan.
		# Absorb that work in the approach, never in the drop or payout.
		launch_start = clampf(float(state.get("spin_elapsed_msec", 0)) / (spin_seconds * 1000.0), 0.0, 0.08) if not previous_pose.is_empty() else 0.0
		path = _launch(state.get("spin_trajectory", []))
	# Refreshes of the same spin and the sound of each rim pass must all
	# sample the same launch, even after the last idle pose has changed.
	if not path.is_empty():
		state.spin_trajectory = path


func _launch(source: Array) -> Array:
	if previous_pose.is_empty() or source.size() < 3 or float(source[0].get("radius_m", 0.0)) <= 0.0:
		return source
	var rim_end := 0
	while rim_end + 1 < source.size() and str(source[rim_end + 1].get("phase", "")) == "rim":
		rim_end += 1
	if rim_end < 4:
		return source
	var rotor_join := floori(rim_end * 0.92)
	var ball_join := floori(rim_end * 0.32)
	if float(source[ball_join].t) <= launch_start:
		return source
	var frames := source.duplicate(false)
	for i in range(rotor_join):
		frames[i] = source[i].duplicate(false)
	_join_angle(frames, "wheel_angle", rotor_join, -1.0, previous_pose.wheel_speed)
	_join_angle(frames, "ball_angle", ball_join, 1.0, previous_pose.ball_speed)

	# Lift the previous winner clear of the frets before carrying it out to
	# the race. On the first spin the ball is already on the bank.
	var height := float(source[0].height_m)
	var radius := float(source[0].radius_m)
	for i in range(ball_join):
		var f := clampf((float(frames[i].t) - launch_start) * spin_seconds / 0.30, 0.0, 1.0)
		if f >= 1.0:
			break
		frames[i].height_m = lerpf(previous_pose.height_m, height, smoothstep(0.0, 0.72, f))
		frames[i].radius_m = lerpf(previous_pose.ball_radius, radius, smoothstep(0.18, 1.0, f))
	return frames


func _join_angle(frames: Array, key: String, join: int, direction: float, initial_speed: float) -> void:
	var start := float(previous_pose[key])
	var end := float(frames[join][key])
	var duration := (float(frames[join].t) - launch_start) * spin_seconds
	var dt := (float(frames[join + 1].t) - float(frames[join].t)) * spin_seconds
	var final_speed := angle_difference(end, float(frames[join + 1][key])) / maxf(dt, 0.00001)
	# Match velocity at both joins, with a steady middle instead of a
	# long acceleration followed by a conspicuous braking phase.
	var rise := duration * 0.18
	var fall := duration * 0.28
	var ends := 0.5 * (rise * initial_speed + fall * final_speed)
	var span := duration - 0.5 * (rise + fall)
	var ideal := (ends + span * final_speed) * direction
	var travel := fposmod((end - start) * direction, TAU)
	travel += maxf(0.0, roundf((ideal - travel) / TAU)) * TAU
	if travel < ideal * 0.58:
		travel += TAU
	var cruise := (direction * travel - ends) / span
	for i in range(join):
		var t := maxf(0.0, (float(frames[i].t) - launch_start) * spin_seconds)
		var distance := initial_speed * t + (cruise - initial_speed) * _ramp(t, rise)
		distance += (final_speed - cruise) * _ramp(maxf(0.0, t - duration + fall), fall)
		frames[i][key] = start + distance


# Integral of a smoothstep speed ramp, continued at constant speed.
func _ramp(time: float, duration: float) -> float:
	if time >= duration:
		return time - duration * 0.5
	var u := time / duration
	return time * u * u * (1.0 - 0.5 * u)


# The table clock can jump ahead while a wager resolves. Bound the camera
# movement between actual draws, including a late handoff into payout. The
# ball, contacts, audio and late-chip window stay on the table clock.
func focus(progress: float, clock: float, reduced: bool) -> float:
	var delta := clampf(clock - last_draw, 0.0, 0.08) if last_draw >= 0.0 else 0.0
	last_draw = clock
	var target := clampf(minf((progress - launch_start) / 0.22, (1.0 - progress) / 0.21), 0.0, 1.0)
	pan = 0.0 if reduced else move_toward(pan, target, delta)
	# Zero velocity and acceleration where the pan meets either held shot.
	return pan * pan * pan * (10.0 + pan * (6.0 * pan - 15.0))
