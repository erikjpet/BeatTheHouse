extends RefCounted

const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
const DURATION := Dynamics.SPIN_MSEC * 0.001
const DROP := DURATION * Dynamics.DROP_FRACTION
const LOOP_END := DROP + 0.10

var channel := ""
var cues: Array[Dictionary] = []
var cursor := 0


func reset(id: String = "") -> void:
	channel = id
	cues.clear()
	cursor = 0


func _add(at: float, event: String, db: float, pitch: float) -> void:
	cues.append({"at": at, "event": event, "db": db, "pitch": pitch})


func spin(id: String, state: Dictionary) -> void:
	reset(id)
	var duration := float(state.get("spin_duration_msec", Dynamics.SPIN_MSEC)) * 0.001
	var capture := float(state.get("spin_lock", Dynamics.LOCK_FRACTION)) * duration
	_add(0.0, "roulette_rotor_launch", -3, 1.0)
	var trajectory: Array = state.get("spin_trajectory", [])
	# One quiet seam at the near side of the race. A crossing can straddle
	# an angle wrap. Interpolate between samples instead of running a metronome.
	for i in range(1, trajectory.size()):
		var a: Dictionary = trajectory[i - 1]
		var b: Dictionary = trajectory[i]
		if float(b.t) * duration > DROP + 0.00001:
			break
		var travel := angle_difference(float(a.ball_angle), float(b.ball_angle))
		var gap := fposmod(PI * 0.5 - float(a.ball_angle), TAU)
		if travel <= 0.0 or gap >= travel:
			continue
		var at := lerpf(float(a.t), float(b.t), gap / travel) * duration
		if at < 0.12 or at > DROP - 0.09:
			continue
		var speed := clampf(travel / maxf(0.001, float(b.t) - float(a.t)) / (duration * 22.0), 0.0, 1.0)
		_add(at, "roulette_ball_rim_tick", -16.0 + 6.0 * speed, 0.8 + 0.38 * speed)

	_add(DROP, "roulette_ball_drop", -5, 1.0)
	_add(DROP, "roulette_ball_roll", -9, 1.0)
	var wheel := float(state.get("physics_profile", {}).get("wheel_radius_m", 0.36))
	var sample := 0
	for contact in state.get("spin_contacts", []):
		var at := float(contact)
		while sample < trajectory.size() - 1 and float(trajectory[sample].t) * duration < at:
			sample += 1
		# The diamonds are outside the numbered ring, the brass frets inside.
		var radius := float(trajectory[sample].get("radius_m", 0)) if not trajectory.is_empty() else 0.0
		var event := "roulette_ball_scatter" if radius > wheel * 0.9 else "roulette_ball_bounce"
		var fall := clampf((at - DROP) / (capture - DROP), 0.0, 1.0)
		_add(at, event, -5.0 - fall * 5.0, 1.1 - 0.21 * fall)
	_add(capture, "roulette_ball_pocket", -3, 1.0)


func redirect(id: String, state: Dictionary, elapsed: float) -> void:
	# Rebuild only the unheard contacts. The input tap has its own sound.
	spin(id, state)
	while cursor < cues.size() and float(cues[cursor].at) <= elapsed:
		cursor += 1


func payout(id: String, result: Dictionary) -> void:
	reset(id)
	_add(0.0, "roulette_dolly_tap", -6, 0.96)
	var collect := false
	var pay := false
	for bet in result.get("bet_results", []):
		if bool(bet.get("won", false)):
			pay = true
		else:
			collect = true
	if collect:
		_add(0.10, "roulette_felt_sweep", -6, 1.0)
	if pay:
		_add(0.47, "roulette_payout", -4, 1.0)
		_add(1.53, "roulette_chip_stack", -6, 0.95)


func advance(elapsed: float, play: Callable) -> void:
	# Never replay a burst of missed collisions on resume or a slow frame.
	while cursor < cues.size() and float(cues[cursor].at) <= elapsed:
		var cue := cues[cursor]
		cursor += 1
		if elapsed - float(cue.at) < 0.16:
			play.call(cue.event, cue.db, cue.pitch)
