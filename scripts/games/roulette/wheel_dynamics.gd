extends RefCounted

# SI units. XZ is the table plane, positive angles run clockwise from +X.
# The race is constrained, so its drag law has a closed solution. After release
# the ball is a free sphere. A live impulse replays the same launch and contacts.
const SPIN_MSEC := 5600
const STEP := 1.0 / 480.0
const GRAVITY := 9.81
const DRAG_SCALE := 7.5
const RACE_FRAMES := 80
const SAMPLE_STEPS := 8
const SPIN_SECONDS := SPIN_MSEC * 0.001
const DROP_MSEC := 3100
const DROP_FRACTION := float(DROP_MSEC) / SPIN_MSEC
const NUDGE_WINDOW_MSEC := 1800
const LOCK_FRACTION := 0.95
const INNER := 0.56
const LIP := 0.79
const APRON_SLOPE := 0.39
const BANK_SLOPE := 0.96
const FRET_HEIGHT := 0.018
const FRET_HALF_WIDTH := 0.0045
const ROLLING_MASS_FACTOR := 0.4 # Solid sphere inertia in units of mass * radius².
const SLIDING_FRICTION := 0.18
const SETTLE_STEPS := 16

var rotor: float
var rotor_speed: float
var decel: float
var inertia: float
var width: float
var wheel: float
var rim: float
var radius: float
var mass: float
var depth: float
var rebound: float
var diamond_pitch: float
var diamond_phase: float
var diamond_bounce: float
var roughness: float
var gravity: Vector3
var position: Vector3
var velocity: Vector3
var angular_velocity: Vector3
var ball_inertia: float
var elapsed := 0.0
var deflector := -1
var impacts: Array[float] = []
var rail_hits := 0
var entry_energy := 0.0
var landed := false
var skips := 0
var last_pocket := -1
var blade_bounce := 0.0
var bed_bounce := 0.0
var cone_slope := 0.0
var lip_msec := -1
var kickouts := 0
var bed_hits := 0
var nudge := {}


static func geometry(profile: Dictionary) -> Vector4:
	var w := float(profile.get("wheel_radius_m", 0.36))
	var race := maxf(w * 1.08, float(profile.get("rim_radius_m", 0.42)))
	# Keep the sphere small enough to fit between the frets of a 38-slot bowl.
	var ball := minf(w * 0.04, float(profile.get("ball_radius_m", 0.0095)))
	var well := maxf(ball * 1.1, w * 0.08 * float(profile.get("pocket_depth", 0.62)))
	return Vector4(w, race, ball, well)


static func race_height(dims: Vector4) -> float:
	# Contact is normal to the bank, so the vertical gap is larger than a radius.
	return dims.x * (1.0 - LIP) * APRON_SLOPE + (dims.y - dims.x) * BANK_SLOPE + dims.z * sqrt(1.0 + BANK_SLOPE * BANK_SLOPE)


func solve(launch: Dictionary, profile: Dictionary, count: int, impulse_msec: int = -1, strength: float = 1.0) -> Dictionary:
	return solve_in_steps.call(launch, profile, count, Signal(), impulse_msec, strength)


func solve_in_steps(launch: Dictionary, profile: Dictionary, count: int, frame_boundary: Signal, impulse_msec: int = -1, strength: float = 1.0) -> Dictionary:
	var dims := geometry(profile)
	wheel = dims.x
	rim = dims.y
	radius = dims.z
	depth = dims.w
	width = TAU / float(count)
	mass = float(profile.ball_mass_kg)
	ball_inertia = ROLLING_MASS_FACTOR * mass * radius * radius
	inertia = 0.5 * 8.0 * wheel * wheel
	rebound = float(profile.pocket_rebound)
	diamond_pitch = TAU / float(profile.diamond_count)
	diamond_phase = float(profile.diamond_phase)
	diamond_bounce = float(profile.diamond_restitution)
	roughness = float(launch.micro) * float(profile.micro_scatter)
	var tilt := deg_to_rad(float(profile.tilt_degrees)) + float(profile.level_bias_strength)
	gravity = GRAVITY * (_direction(float(profile.tilt_angle)) * sin(tilt) + Vector3.DOWN * cos(tilt))
	decel = float(launch.rotor_decel)
	var initial := float(launch.ball_omega0)
	# Use one clock from launch through coast. Solve the drag coefficient for
	# the release speed instead of stretching each phase to fill a time slot.
	var drag := DRAG_SCALE / maxf(0.1, float(launch.ball_decel))
	var limit := minf(initial, float(profile.drop_omega_threshold))
	var start := atan(initial / drag)
	var drop_time := DROP_MSEC * 0.001
	var loss := maxf(0.000001, (start - atan(limit / drag)) * drag / drop_time)
	var track_height := race_height(dims)
	var trajectory: Array = []
	var angle := float(launch.ball_angle0)
	for i in range(RACE_FRAMES + 1):
		var f := float(i) / RACE_FRAMES
		var t := f * drop_time
		# dw/dt = -loss * (1 + (w / DRAG_SCALE)^2).
		angle = float(launch.ball_angle0) + drag * drag / loss * log(cos(start - t * loss / drag) / cos(start))
		rotor_speed = move_toward(float(launch.rotor_omega0), 0.0, decel * t)
		var rolling_time := minf(t, absf(float(launch.rotor_omega0)) / decel) if decel > 0.0 else t
		rotor = float(launch.rotor_angle0) + (float(launch.rotor_omega0) + rotor_speed) * 0.5 * rolling_time
		position = _direction(angle) * rim + Vector3.UP * track_height
		trajectory.append(_frame(f * DROP_FRACTION, "rim"))
	var drop := {"time": drop_time, "ball_angle": angle, "rotor_angle": rotor,
		"ball_omega": limit, "rotor_omega": rotor_speed}
	velocity = _tangent(_direction(angle)) * (limit * rim)
	var bank_normal := (Vector3.UP - _direction(angle) * BANK_SLOPE).normalized()
	angular_velocity = bank_normal.cross(velocity) / radius
	drop["roll_rad_sec"] = angular_velocity.length()
	# A bevel can kick the ball up, skim it along a fret or throw it back
	# across the apron. All variation comes from this launch, never a bet.
	# Hard brass and the sloping inner cone redirect tangential energy into
	# lift. The softer pocket bed absorbs the last few low-speed contacts.
	var grain := float(launch.micro)
	blade_bounce = clampf(0.48 + rebound + 0.17 * grain, 0.38, 0.89)
	bed_bounce = clampf(0.56 + rebound - 0.17 * grain, 0.40, 0.90)
	cone_slope = clampf(0.60 + float(launch.scatter) * 0.8, 0.24, 0.94)
	var impact_step := ceili((impulse_msec - DROP_MSEC) * 0.001 / STEP) if impulse_msec >= DROP_MSEC else -1
	var quiet_steps := 0
	# Wall time only chooses when to yield. Every proposal and its independent
	# replay still use every fixed physics step in the same order.
	var staged := not frame_boundary.is_null()
	var started := Time.get_ticks_usec() if staged else 0
	for step in range(480 * 8):
		if staged and step % 32 == 0 and Time.get_ticks_usec() - started >= 4500:
			await frame_boundary
			started = Time.get_ticks_usec()
		if step == impact_step:
			if step % SAMPLE_STEPS != 0:
				trajectory.append(_frame((drop_time + elapsed) / SPIN_SECONDS, "nudge"))
			_apply_nudge(strength)
			quiet_steps = 0
		_step(float(launch.scatter))
		if landed and position.y < 0.0 and _relative_velocity().length_squared() < 0.0016:
			quiet_steps += 1
		else:
			quiet_steps = 0
		if quiet_steps >= SETTLE_STEPS:
			break
		if (step + 1) % SAMPLE_STEPS == 0:
			var phase := "scatter" if _radial().length() <= wheel else "deflect"
			trajectory.append(_frame((drop_time + elapsed) / SPIN_SECONDS, phase))
	var capture_time := elapsed
	# Long ricochets borrow time from the coast, then extend the spin.
	# Normalize timestamps only after the flight duration is known.
	var duration_msec := maxi(SPIN_MSEC, ceili((drop_time + capture_time) * 1000.0) + 750)
	var duration := duration_msec * 0.001
	var lock := (drop_time + capture_time) / duration
	if duration_msec != SPIN_MSEC:
		for frame in trajectory:
			frame.t *= SPIN_SECONDS / duration
	trajectory.append(_frame(lock, "capture"))
	var offset := atan2(position.z, position.x) - rotor
	var rest_radius := _radial().length()
	var coast := (1.0 - lock) * duration
	var samples := maxi(2, ceili(coast * 24.0))
	var dt := coast / samples
	for i in range(1, samples + 1):
		rotor += rotor_speed * dt
		rotor_speed = move_toward(rotor_speed, 0.0, decel * dt)
		position = _direction(rotor + offset) * rest_radius + Vector3.UP * position.y
		trajectory.append(_frame(lerpf(lock, 1.0, float(i) / samples), "capture"))
	var cue_times: Array = []
	for moment in impacts:
		cue_times.append((drop_time + moment) / duration)
	var last: Dictionary = trajectory.back()
	var relative := fposmod(float(last.ball_angle) - rotor, TAU)
	return {
		"trajectory": trajectory, "duration_msec": duration_msec, "lock_fraction": lock, "pocket_skips": skips, "nudge": nudge,
		"lip_msec": lip_msec, "kickouts": kickouts, "bed_hits": bed_hits,
		"launch": launch, "drop": drop, "drop_time": drop_time,
		"deflector_index": deflector, "rail_hits": rail_hits, "impacts": cue_times,
		"deflect": {"deflector_index": deflector, "scatter_angle": launch.scatter, "restitution": diamond_bounce},
		"capture": {"relative_angle": relative, "index": floori(relative / width) % count,
			"final_ball_angle": last.ball_angle, "final_rotor_angle": rotor, "rotor_omega": rotor_speed,
			"settle_time": capture_time, "capture_energy": entry_energy, "seated": quiet_steps >= SETTLE_STEPS},
		"settle_time": capture_time, "capture_energy": entry_energy, "relative_angle": relative,
	}


func _frame(t: float, phase: String) -> Dictionary:
	return {"t": t, "ball_angle": atan2(position.z, position.x), "wheel_angle": rotor,
		"radius_m": _radial().length(), "height_m": position.y, "phase": phase}


func _apply_nudge(strength: float) -> void:
	# A short tap at the bowl gives the sphere a forward impulse and lift.
	# The vertical component clears the brass without choosing a destination.
	var horizontal := velocity.slide(Vector3.UP)
	if horizontal.length_squared() < 0.00001:
		horizontal = _bed_velocity()
	var forward := horizontal.normalized()
	var in_well := 1.0 - smoothstep(0.0, radius * 2.0, position.y)
	var drive := lerpf(0.32, 0.14, smoothstep(0.45, 2.1, horizontal.length()))
	var lift := lerpf(0.21, 0.81, in_well)
	# A harder strike lifts the ball clear of a taller divider. Forward
	# velocity always follows the actual momentum at the instant of input.
	var impulse := mass * strength * (forward * drive + Vector3.UP * (lift - in_well * minf(velocity.y, 0.0)))
	nudge = {"strength": strength, "at_msec": DROP_MSEC + roundi(elapsed * 1000.0), "before_speed": horizontal.length(),
		"angle": atan2(forward.z, forward.x), "impulse_ns": impulse.length()}
	velocity += impulse / mass
	nudge["after_speed"] = velocity.slide(Vector3.UP).length()
	_record_impact()


func _step(scatter: float) -> void:
	elapsed += STEP
	rotor += rotor_speed * STEP
	rotor_speed = move_toward(rotor_speed, 0.0, decel * STEP)
	velocity += gravity * STEP
	position += velocity * STEP
	var radial := _radial()
	var r := radial.length()
	var outward := radial / r
	if r > rim:
		_contact(-outward, r - rim, 0.26, false)
	if r > wheel - radius:
		_diamond(outward, scatter)
	radial = _radial()
	r = radial.length()
	outward = radial / r
	if r > wheel * LIP and not landed:
		var slope := BANK_SLOPE if r > wheel else APRON_SLOPE
		var normal := (Vector3.UP - outward * slope).normalized()
		var penetration := (_slope_height(r) - position.y) * normal.y + radius
		if penetration > 0.0:
			var spinning := r < wheel
			var bounce := 0.24 if not spinning else blade_bounce * 0.80
			if velocity.dot(normal) < -0.65:
				_record_impact()
			_contact(normal, penetration, bounce, spinning)
			var bed := _bed_velocity() if spinning else Vector3.ZERO
			# A sphere near co-rotation still rolls down the sloped apron.
			var rolling := 0.055 if spinning else 1.3
			_rolling_drag(bed, rolling + (velocity - bed).length() * 1.6)
	else:
		_pocket(outward, r)


func _diamond(outward: Vector3, scatter: float) -> void:
	var index := roundi((atan2(outward.z, outward.x) - diamond_phase) / diamond_pitch)
	var axis := _direction(diamond_phase + index * diamond_pitch)
	var ring := (rim + wheel) * 0.5
	var center := axis * ring + Vector3.UP * _slope_height(ring)
	var delta := position - center
	var reach := radius + wheel * 0.046
	if delta.length_squared() >= reach * reach:
		return
	var normal := delta.normalized()
	var closing := -velocity.dot(normal)
	var face := 1.0 if posmod(index, 2) == 0 else -1.0
	_contact(normal, reach - delta.length(), clampf(diamond_bounce + face * 0.10, 0.18, 0.78), false)
	if closing > 0.08:
		deflector = posmod(index, roundi(TAU / diamond_pitch))
		# Tilted face and small surface imperfections turn the outgoing impulse.
		velocity = velocity.rotated(Vector3.UP, scatter + roughness + face * 0.10)
		_record_impact()


func _pocket(outward: Vector3, r: float) -> void:
	var inner := wheel * INNER + radius
	var outer := wheel * LIP - radius
	if lip_msec < 0:
		lip_msec = DROP_MSEC + roundi(elapsed * 1000.0)
	if r < inner:
		var approach := -_relative_velocity().dot(outward)
		if approach > 0.40 and position.y > -radius:
			var face := (outward + Vector3.UP * cone_slope).normalized()
			_contact(face, (inner - r) / face.dot(outward), blade_bounce, true)
			_record_impact()
		else:
			_contact(outward, inner - r, rebound, true)
	if position.y < 0.0:
		if not landed:
			entry_energy = 0.5 * (mass * _relative_velocity().length_squared() + ball_inertia * angular_velocity.length_squared())
		landed = true
	if landed and r > outer:
		_contact(-outward, r - outer, rebound, true)
	# Shortest vector to the nearest moving brass divider, including its
	# rounded top edge. At speed the ball can jump several adjacent pockets.
	var a := atan2(outward.z, outward.x)
	var local := fposmod(a - rotor, TAU) / width
	if position.y < radius + wheel * FRET_HEIGHT:
		var pocket := floori(local)
		if last_pocket >= 0 and last_pocket != pocket:
			skips += 1
		last_pocket = pocket
	var blade := _direction(rotor + roundf(local) * width)
	var tangent := _tangent(blade)
	var side := position.dot(tangent)
	var above := maxf(0.0, position.y - wheel * FRET_HEIGHT)
	var separation := tangent * side + Vector3.UP * above
	var gap := separation.length()
	var clearance := radius + wheel * FRET_HALF_WIDTH
	if gap < clearance:
		var n := separation / gap if gap > 0.000001 else tangent
		if _relative_velocity().dot(n) < -0.08:
			rail_hits += 1
			_record_impact()
		_contact(n, clearance - gap, blade_bounce, true)
	# A shallow dish between the frets can tip a fast sideways roll back
	# into the air. Its center is flat so a slow ball can settle quietly.
	var bed_width := maxf(radius * 0.4, r * sin(width * 0.5) - clearance)
	var across := clampf((local - floorf(local) - 0.5) * width * r / bed_width, -1.0, 1.0)
	var crown := minf(depth * 0.20, bed_width * 0.27)
	var floor_gap := position.y + depth - radius - crown * across * across
	if floor_gap < 0.0:
		var normal := (Vector3.UP - _tangent(outward) * (2.0 * crown * across / bed_width)).normalized()
		var impact := -_relative_velocity().dot(normal)
		if impact > 0.35:
			bed_hits += 1
			_record_impact()
		var lively := smoothstep(0.13, 0.58, impact)
		_contact(normal, -floor_gap * normal.y, lerpf(rebound, bed_bounce, lively), true)
		_rolling_drag(_bed_velocity(), lerpf(5.4, 1.6, lively))
	# Count real exits from a pocket, including balls that fall back into it.
	if landed and position.y > radius + wheel * FRET_HEIGHT:
		kickouts += 1
		landed = false


func _contact(normal: Vector3, overlap: float, restitution: float, moving: bool) -> void:
	position += normal * overlap
	var approach := (_relative_velocity() if moving else velocity).dot(normal)
	if approach >= 0.0:
		return
	var arm := _tangent(position).dot(normal) if moving else 0.0
	var impulse := -(1.0 + restitution) * approach / (1.0 / mass + arm * arm / inertia)
	velocity += normal * (impulse / mass)
	rotor_speed -= impulse * arm / inertia
	# Coulomb friction acts at the surface, not at the sphere's centre. A
	# sliding strike can create spin, or spend spin to change the rebound.
	var offset := -normal * radius
	var contact_arm := _tangent(position + offset) if moving else Vector3.ZERO
	var slip := (velocity + angular_velocity.cross(offset) - contact_arm * rotor_speed).slide(normal)
	var speed := slip.length()
	if speed < 0.00001:
		return
	var direction := slip / speed
	var lever := contact_arm.dot(direction)
	var inverse_mass := 1.0 / mass + radius * radius / ball_inertia + lever * lever / inertia
	var friction := -minf(speed / inverse_mass, SLIDING_FRICTION * impulse)
	velocity += direction * (friction / mass)
	angular_velocity += offset.cross(direction) * (friction / ball_inertia)
	rotor_speed -= friction * lever / inertia


func _rolling_drag(bed: Vector3, deceleration: float) -> void:
	var loss := deceleration * STEP
	velocity = velocity.move_toward(bed, loss)
	angular_velocity = angular_velocity.move_toward(Vector3.ZERO, loss / radius)


func _record_impact() -> void:
	if impacts.size() < 14 and (impacts.is_empty() or elapsed - impacts.back() > 0.055):
		impacts.append(elapsed)


func _slope_height(r: float) -> float:
	return (minf(r, wheel) - wheel * LIP) * APRON_SLOPE + maxf(0.0, r - wheel) * BANK_SLOPE


func _direction(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


func _tangent(radial: Vector3) -> Vector3:
	return Vector3(-radial.z, 0.0, radial.x)


func _radial() -> Vector3:
	return Vector3(position.x, 0.0, position.z)


func _bed_velocity() -> Vector3:
	return _tangent(position) * rotor_speed


func _relative_velocity() -> Vector3:
	return velocity - _bed_velocity()
