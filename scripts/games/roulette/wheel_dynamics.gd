extends RefCounted

# SI units. XZ is the table plane, positive angles run clockwise from +X.
# The race is constrained, so its drag law has a closed solution. After release
# the ball is a free sphere. Integrate contacts here, once per sealed action.
const SPIN_MSEC := 5600
const STEP := 1.0 / 480.0
const GRAVITY := 9.81
const DRAG_SCALE := 7.5
const RACE_FRAMES := 72
const FALL_FRAMES := 48
const COAST_FRAMES := 10
const DROP_FRACTION := 0.60
const LOCK_FRACTION := 0.92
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


func solve(launch: Dictionary, profile: Dictionary, count: int) -> Dictionary:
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
	var loss := float(launch.ball_decel)
	var limit := minf(initial, float(profile.drop_omega_threshold))
	var start := atan(initial / DRAG_SCALE)
	var drop_time := (start - atan(limit / DRAG_SCALE)) * DRAG_SCALE / loss
	var track_height := race_height(dims)
	var trajectory: Array = []
	var angle := float(launch.ball_angle0)
	for i in range(RACE_FRAMES + 1):
		var f := float(i) / RACE_FRAMES
		var t := f * drop_time
		# dw/dt = -loss * (1 + (w / DRAG_SCALE)^2).
		angle = float(launch.ball_angle0) + DRAG_SCALE * DRAG_SCALE / loss * log(cos(start - t * loss / DRAG_SCALE) / cos(start))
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
	# Store only the resampled trajectory. Solver steps never enter save data.
	var path := PackedVector3Array([position])
	var angles := PackedFloat64Array([rotor])
	var quiet_steps := 0
	for step in range(480 * 8):
		_step(float(launch.scatter))
		path.append(position)
		angles.append(rotor)
		if landed and position.y < 0.0 and _relative_velocity().length_squared() < 0.0016:
			quiet_steps += 1
			if quiet_steps >= SETTLE_STEPS:
				break
		else:
			quiet_steps = 0
	var capture_time := elapsed
	for i in range(1, FALL_FRAMES + 1):
		var fraction := float(i) / FALL_FRAMES
		var index := roundi(fraction * (path.size() - 1))
		position = path[index]
		rotor = angles[index]
		var phase := "scatter" if _radial().length() <= wheel else "deflect"
		trajectory.append(_frame(lerpf(DROP_FRACTION, LOCK_FRACTION, fraction), phase))
	# Static friction takes over. The ball rides at the actual resting offset,
	# including any off-centre rest against a fret.
	var offset := atan2(position.z, position.x) - rotor
	for i in range(1, COAST_FRAMES + 1):
		var dt := 0.32 / COAST_FRAMES
		rotor += rotor_speed * dt
		rotor_speed = move_toward(rotor_speed, 0.0, decel * dt)
		position = _direction(rotor + offset) * _radial().length() + Vector3.UP * position.y
		trajectory.append(_frame(lerpf(LOCK_FRACTION, 1.0, float(i) / COAST_FRAMES), "capture"))
	var cue_times: Array = []
	for moment in impacts:
		cue_times.append(lerpf(DROP_FRACTION, LOCK_FRACTION, moment / capture_time))
	var last: Dictionary = trajectory.back()
	var relative := fposmod(float(last.ball_angle) - rotor, TAU)
	return {
		"trajectory": trajectory,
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
			_contact(normal, penetration, 0.21, spinning)
			var bed := _bed_velocity() if spinning else Vector3.ZERO
			_rolling_drag(bed, 1.3 + (velocity - bed).length() * 1.6)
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
	_contact(normal, reach - delta.length(), diamond_bounce, false)
	if closing > 0.08:
		deflector = posmod(index, roundi(TAU / diamond_pitch))
		# Tilted face and small surface imperfections turn the outgoing impulse.
		velocity = velocity.rotated(Vector3.UP, scatter + roughness)
		_record_impact()


func _pocket(outward: Vector3, r: float) -> void:
	var inner := wheel * INNER + radius
	var outer := wheel * LIP - radius
	if r < inner:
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
	var blade := _direction(rotor + roundf((a - rotor) / width) * width)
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
		_contact(n, clearance - gap, rebound, true)
	var floor_gap := position.y + depth - radius
	if floor_gap < 0.0:
		_contact(Vector3.UP, -floor_gap, rebound, true)
		_rolling_drag(_bed_velocity(), 5.4)
	# A high-energy rebound can return to the apron.
	if position.y > radius + wheel * FRET_HEIGHT:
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
	if impacts.size() < 6 and (impacts.is_empty() or elapsed - impacts.back() > 0.055):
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
