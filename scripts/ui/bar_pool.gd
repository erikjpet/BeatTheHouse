extends RefCounted
## One physical table for the Bar, free play, and an optional 8-ball match.

signal impact(kind: String, strength: float)
signal match_boundary

const Match := preload("res://scripts/ui/bar_pool_match.gd")
const MAX_PULL := 55.0
const SINK_TIME := 0.22

const TABLE_SIZE := Vector2(288, 144)
const BALL_RADIUS := 4.4
const POCKET_RADIUS := 9.5
const DIAMETER := BALL_RADIUS * 2.0
const BALL_COUNT := 16
const CUE_SPOT := Vector2(72, 72)
const RACK_TIP := Vector2(199, 72)
const RACK_ORDER := [1, 9, 2, 10, 8, 3, 4, 11, 5, 12, 6, 13, 14, 7, 15]
const POCKETS := [Vector2.ZERO, Vector2(144, 0), Vector2(288, 0),
	Vector2(0, 144), Vector2(144, 144), TABLE_SIZE]
const BALL_COLORS := ["fff2d5", "eab548", "4a7dda", "d15149", "9659bc", "dd873a", "428b65", "a24759", "242330"]

const STEP := 1.0 / 180.0
# A 78-by-39-inch bar table. Convert SI accelerations once into table units.
# Alciatore, TP B.6: sliding μ = 0.20, rolling μ = 0.01, power shot ≈ 20 mph.
const UNITS_PER_METRE := TABLE_SIZE.x / 1.9812
const GRAVITY := 9.81 * UNITS_PER_METRE
const MAX_SPEED := 8.94 * UNITS_PER_METRE
const SLIDE_FRICTION := 0.20 * GRAVITY
const ROLL_RESISTANCE := 0.01 * GRAVITY
const CUSHION_BOUNCE := 0.74
const BALL_BOUNCE := 0.95
const SPIN_RESISTANCE := 10.0 * BALL_RADIUS  # Rim speed lost at 10 rad/s².
const BALL_CONTACT_FRICTION := 0.045

var balls := PackedVector2Array()
var velocities := PackedVector2Array()
# Rolling surface speed in table units/sec. A mismatch with velocity is cloth slip.
var roll := PackedVector2Array()
var side_spin := PackedFloat32Array()
# Each orientation carries the printed surface from ball space into table space.
# X runs right, Y away from the player and Z up from the cloth.
var orientations: Array[Quaternion] = []
var _spinning := false
var cue_curve := 0.0
var pocketed := PackedByteArray()
var sunk := 0
var shots := 0
var rack_id := 0
var scratched := false
var moving := false
var step_time := 0.0
var match_state := Match.new()
var sink_time := PackedFloat32Array()
var pocket_targets := PackedVector2Array()
var _first_hit := -1
var _shot_target := Match.Group.OPEN
var _shot_pots: Array[int] = []
var _object_rails := PackedByteArray()
var _rails_after_contact := 0
var _sink_count := 0
var _clack := 0.0
var _rail_sound := 0.0


func _init() -> void:
	rack()


func rack(competitive := false) -> void:
	rack_id += 1
	match_state.reset(competitive)
	sink_time.resize(BALL_COUNT)
	sink_time.fill(0.0)
	pocket_targets.resize(BALL_COUNT)
	_sink_count = 0
	_object_rails.resize(BALL_COUNT)
	_object_rails.fill(0)
	_first_hit = -1
	_shot_pots.clear()
	_rails_after_contact = 0
	balls.resize(BALL_COUNT)
	velocities.resize(BALL_COUNT)
	velocities.fill(Vector2.ZERO)
	roll.resize(BALL_COUNT)
	roll.fill(Vector2.ZERO)
	side_spin.resize(BALL_COUNT)
	side_spin.fill(0.0)
	_spinning = false
	orientations.resize(BALL_COUNT)
	for ball in range(BALL_COUNT):
		# Set the spotted cue ball obliquely so its marks travel on a straight break.
		var yaw := 0.72 if ball == 0 else sin(ball * 2.4) * 0.52
		var tilt := -0.44 + 0.30 * cos(ball * 1.6)
		orientations[ball] = Quaternion(Vector3.BACK, yaw) * Quaternion(Vector3.RIGHT, tilt) * Quaternion(Vector3.UP, sin(ball * 1.8) * 0.45)
	cue_curve = 0.0
	pocketed.resize(BALL_COUNT)
	pocketed.fill(0)
	balls[0] = CUE_SPOT
	var spacing := DIAMETER + 0.08
	var index := 0
	for row in range(5):
		for column in range(row + 1):
			balls[RACK_ORDER[index]] = RACK_TIP + Vector2(row * spacing * sqrt(3.0) * 0.5, (column - row * 0.5) * spacing)
			index += 1
	sunk = 0
	shots = 0
	scratched = false
	moving = false
	step_time = 0.0


func can_shoot(side := Match.Side.PLAYER) -> bool:
	if moving or _sink_count > 0 or pocketed[0]:
		return false
	if not match_state.enabled:
		return sunk < BALL_COUNT - 1
	return match_state.winner < 0 and match_state.side == side and not match_state.ball_in_hand


static func shot_speed(power: float) -> float:
	var fraction := clampf(power, 0.0, 1.0)
	# The linear term gives short pulls a light touch. At half draw the two
	# terms give 15% of break speed, a 3 mph center-ball shot.
	var speed_fraction := 0.2 * fraction + 0.8 * pow(fraction, 4.0)
	return MAX_SPEED * speed_fraction


func shoot(pull: Vector2, side := Match.Side.PLAYER) -> bool:
	return strike(-pull.normalized(), shot_speed(pull.length() / MAX_PULL), Vector2.ZERO, 0.0, side)


func strike(direction: Vector2, speed: float, contact: Vector2, elevation: float, side := Match.Side.PLAYER) -> bool:
	if not can_shoot(side) or direction.is_zero_approx() or speed <= 0.0:
		return false
	var tip := contact.limit_length(1.0)
	var lift := clampf(elevation, 0.0, 1.0)
	var line := direction.normalized()
	var power := minf(speed, MAX_SPEED) * lerpf(1.0, 0.88, lift)
	velocities[0] = line * power
	# High contact follows through the collision. Low contact draws back.
	roll[0] = line * (-tip.y * power * 1.8)
	side_spin[0] += tip.x * power * 1.1
	cue_curve = tip.x * lift * 2.2
	_first_hit = -1
	_shot_pots.clear()
	_object_rails.fill(0)
	_rails_after_contact = 0
	_shot_target = match_state.target_group(pocketed)
	moving = true
	scratched = false
	shots += 1
	impact.emit("cue", velocities[0].length() / MAX_SPEED)
	if match_state.enabled:
		match_boundary.emit()
	return true


func leave_match() -> void:
	if match_state.enabled:
		match_state.reset(false)


func bump(ball: int, impulse: Vector2) -> void:
	if pocketed[ball] or (ball == 0 and match_state.ball_in_hand) or impulse.length_squared() < 25.0:
		return
	leave_match()
	velocities[ball] = (velocities[ball] + impulse).limit_length(MAX_SPEED * 0.72)
	moving = true
	impact.emit("ball", minf(1.0, impulse.length() / MAX_SPEED))


func advance(delta: float) -> bool:
	var changed := _sink_count > 0
	if changed:
		for ball in range(BALL_COUNT):
			if sink_time[ball] <= 0.0:
				continue
			var elapsed := clampf(delta, 0.0, sink_time[ball])
			var drag := exp(-5.0 * elapsed)
			_turn(ball, roll[ball], side_spin[ball], (1.0 - drag) / 5.0)
			roll[ball] *= drag
			side_spin[ball] *= drag
			sink_time[ball] = maxf(0.0, sink_time[ball] - elapsed)
			balls[ball] = balls[ball].lerp(pocket_targets[ball], 1.0 - exp(-20.0 * elapsed))
			if sink_time[ball] <= 0.0:
				_sink_count -= 1
				roll[ball] = Vector2.ZERO
				side_spin[ball] = 0.0
	if _sink_count == 0 and not moving:
		if not match_state.enabled and sunk == BALL_COUNT - 1:
			rack()
			return true
		# A brushed cue can fall after leaving a match with ball in hand.
		if pocketed[0] and not match_state.enabled and sunk < BALL_COUNT - 1:
			_respot_ball(0, CUE_SPOT)
			return true
	if not moving and not _spinning:
		return changed
	step_time += clampf(delta, 0.0, 0.08)
	_clack = 0.0
	_rail_sound = 0.0
	while step_time >= STEP and (moving or _spinning):
		step_time -= STEP
		# On a fast break, sample contacts before either ball can cross its radius.
		var fastest_squared := 0.0
		for velocity in velocities:
			fastest_squared = maxf(fastest_squared, velocity.length_squared())
		var slices := clampi(ceili(sqrt(fastest_squared) * STEP / (BALL_RADIUS * 0.7)), 1, 4)
		for part in range(slices):
			_step(STEP / slices)
		changed = true
	if not moving and not _spinning:
		step_time = 0.0
	if _clack > 0.08:
		impact.emit("ball", _clack)
	if _rail_sound > 0.12:
		impact.emit("rail", _rail_sound)
	return changed


func ball_scale(ball: int) -> float:
	if ball == 0 and match_state.ball_in_hand and not pocketed[0]:
		return 0.0
	return clampf(sink_time[ball] / SINK_TIME, 0.0, 1.0) if pocketed[ball] else 1.0


func _step(dt: float) -> void:
	_spinning = false
	for ball in range(BALL_COUNT):
		if pocketed[ball]:
			continue
		var spin := side_spin[ball]
		if spin != 0.0:
			side_spin[ball] = move_toward(spin, 0.0, SPIN_RESISTANCE * dt)
			_spinning = _spinning or side_spin[ball] != 0.0
		var mean_spin := (spin + side_spin[ball]) * 0.5
		var velocity := velocities[ball]
		var rotation := roll[ball]
		if velocity == Vector2.ZERO and rotation == Vector2.ZERO:
			if spin != 0.0:
				_turn(ball, Vector2.ZERO, mean_spin, dt)
			continue
		var slip := rotation - velocity
		if ball == 0 and absf(cue_curve) > 0.005:
			# Swerve acts during the sliding phase, before natural roll takes over.
			var curve_angle := cue_curve * clampf(slip.length() / 55.0, 0.0, 1.0) * dt
			velocity = velocity.rotated(curve_angle)
			cue_curve *= exp(-3.0 * dt)
			slip = rotation - velocity
		# A solid sphere has I = 2mR²/5. Sliding closes the contact-speed
		# mismatch at (1 + 5/2) μs g. Only the rest of this step is rolling.
		var skid_time := minf(dt, slip.length() / (3.5 * SLIDE_FRICTION))
		var traction := slip.limit_length(3.5 * SLIDE_FRICTION * dt) / 3.5
		var skid_travel := (velocity + 0.5 * traction) * skid_time
		var skid_turn := (rotation - 1.25 * traction) * skid_time
		velocity += traction
		rotation -= traction * 2.5
		var roll_time := minf(dt - skid_time, velocity.length() / ROLL_RESISTANCE)
		var next_velocity := velocity.move_toward(Vector2.ZERO, ROLL_RESISTANCE * (dt - skid_time))
		var roll_travel := (velocity + next_velocity) * (0.5 * roll_time)
		balls[ball] += skid_travel + roll_travel
		_turn(ball, (skid_turn + roll_travel) / dt, mean_spin, dt)
		velocities[ball] = next_velocity
		roll[ball] = next_velocity if skid_time < dt else rotation
		_check_pockets_and_cushions(ball)
	if not moving:
		return
	for left in range(BALL_COUNT):
		if pocketed[left]:
			continue
		for right in range(left + 1, BALL_COUNT):
			if not pocketed[right]:
				_resolve_collision(left, right)
	for ball in range(BALL_COUNT):
		if not pocketed[ball] and (velocities[ball] != Vector2.ZERO or roll[ball] != Vector2.ZERO):
			return
	moving = false
	if match_state.enabled:
		var rail_count := _object_rails.count(1)
		if match_state.settle(_shot_target, _first_hit, _shot_pots, _rails_after_contact, rail_count, scratched):
			_respot_ball(8, RACK_TIP)
		match_boundary.emit()


func _turn(ball: int, rolling: Vector2, spin: float, elapsed: float) -> void:
	# For no slip, one radius of travel is one radian of rotation. Spin about
	# the vertical axis can persist even after the ball stops travelling.
	var rim := Vector3(rolling.y, rolling.x, spin)
	var speed := rim.length()
	if speed > 0.0:
		var turn := Quaternion(rim / speed, speed * elapsed / BALL_RADIUS)
		orientations[ball] = (turn * orientations[ball]).normalized()


func _check_pockets_and_cushions(ball: int) -> void:
	for pocket: Vector2 in POCKETS:
		if balls[ball].distance_squared_to(pocket) <= POCKET_RADIUS * POCKET_RADIUS:
			pocketed[ball] = 1
			sink_time[ball] = SINK_TIME
			pocket_targets[ball] = pocket
			_sink_count += 1
			_shot_pots.append(ball)
			impact.emit("pocket", 0.75)
			velocities[ball] = Vector2.ZERO
			if ball == 0:
				scratched = true
			else:
				sunk += 1
			return
	var point := balls[ball]
	var velocity := velocities[ball]
	var min_edge := Vector2.ONE * BALL_RADIUS
	var max_edge := TABLE_SIZE - min_edge
	var vertical_rail := (point.x < min_edge.x and velocity.x < 0.0) or (point.x > max_edge.x and velocity.x > 0.0)
	var horizontal_rail := (point.y < min_edge.y and velocity.y < 0.0) or (point.y > max_edge.y and velocity.y > 0.0)
	if vertical_rail or horizontal_rail:
		if ball == 0:
			cue_curve = 0.0
		_rail_sound = maxf(_rail_sound, velocity.length() / MAX_SPEED)
		if ball > 0:
			_object_rails[ball] = 1
		if _first_hit > 0:
			_rails_after_contact += 1
		if vertical_rail:
			velocity = _bank(ball, velocity, Vector2.RIGHT if velocity.x < 0.0 else Vector2.LEFT)
		if horizontal_rail:
			velocity = _bank(ball, velocity, Vector2.DOWN if velocity.y < 0.0 else Vector2.UP)
	balls[ball] = point.clamp(min_edge, max_edge)
	velocities[ball] = velocity


func _bank(ball: int, velocity: Vector2, normal: Vector2) -> Vector2:
	var incoming := -velocity.dot(normal)
	var tangent := Vector2(normal.y, -normal.x)
	var slip := side_spin[ball] - velocity.dot(tangent)
	var grip := clampf(slip * 0.25, -incoming * 0.36, incoming * 0.36)
	side_spin[ball] -= grip * 2.5
	# The cushion takes most of the incoming forward roll. Cloth grips the
	# skidding rebound and brings the surface into roll in its new direction.
	roll[ball] -= normal * (0.90 * roll[ball].dot(normal))
	return velocity + normal * (incoming * (1.0 + CUSHION_BOUNCE)) + tangent * grip


func _resolve_collision(left: int, right: int) -> void:
	var separation := balls[right] - balls[left]
	var distance_squared := separation.length_squared()
	if distance_squared >= DIAMETER * DIAMETER:
		return
	var distance := sqrt(distance_squared)
	var normal := separation / distance if distance > 0.0001 else Vector2.RIGHT
	var correction := normal * ((DIAMETER - distance) * 0.5)
	var min_edge := Vector2.ONE * BALL_RADIUS
	var max_edge := TABLE_SIZE - min_edge
	balls[left] = (balls[left] - correction).clamp(min_edge, max_edge)
	balls[right] = (balls[right] + correction).clamp(min_edge, max_edge)
	var closing := (velocities[left] - velocities[right]).dot(normal)
	if closing > 0.0:
		if left == 0 and _first_hit < 0:
			_first_hit = right
			cue_curve = 0.0
		_clack = maxf(_clack, closing / MAX_SPEED)
		var normal_impulse := closing * (1.0 + BALL_BOUNCE) * 0.5
		var tangent := Vector2(-normal.y, normal.x)
		var slip := (velocities[left] - velocities[right]).dot(tangent) - side_spin[left] - side_spin[right]
		# Two equal solid spheres: 2 linear + 2 * 5/2 rotational inverse masses.
		var grip_limit := normal_impulse * BALL_CONTACT_FRICTION
		var grip := clampf(slip / 7.0, -grip_limit, grip_limit)
		var impulse := normal * normal_impulse + tangent * grip
		velocities[left] -= impulse
		velocities[right] += impulse
		side_spin[left] += 2.5 * grip
		side_spin[right] += 2.5 * grip


func can_place_cue(point: Vector2) -> bool:
	return match_state.ball_in_hand and not moving and _sink_count == 0 and _spot_clear(point, 0)


func place_cue(point: Vector2) -> bool:
	if not can_place_cue(point):
		return false
	_place_ball(0, point)
	match_state.ball_in_hand = false
	match_state.note = "Cue ball placed"
	match_boundary.emit()
	return true


func _spot_clear(point: Vector2, ignored_ball: int) -> bool:
	var inset := Vector2.ONE * BALL_RADIUS
	if point != point.clamp(inset, TABLE_SIZE - inset):
		return false
	for pocket: Vector2 in POCKETS:
		if point.distance_squared_to(pocket) <= POCKET_RADIUS * POCKET_RADIUS:
			return false
	for ball in range(BALL_COUNT):
		if ball != ignored_ball and not pocketed[ball] and balls[ball].distance_squared_to(point) < DIAMETER * DIAMETER:
			return false
	return true


func _respot_ball(ball: int, spot: Vector2) -> void:
	if _spot_clear(spot, ball):
		_place_ball(ball, spot)
		return
	# Two staggered rows ensure a clear fallback even if the head spot is blocked.
	for row in [CUE_SPOT.y, CUE_SPOT.y - DIAMETER * 2.0, CUE_SPOT.y + DIAMETER * 2.0]:
		for column in range(16):
			var target := Vector2(BALL_RADIUS + column * DIAMETER * 2.0, row)
			if _spot_clear(target, ball):
				_place_ball(ball, target)
				return


func _place_ball(ball: int, point: Vector2) -> void:
	if ball > 0 and pocketed[ball]:
		sunk -= 1
	if sink_time[ball] > 0.0:
		sink_time[ball] = 0.0
		_sink_count -= 1
	pocketed[ball] = 0
	velocities[ball] = Vector2.ZERO
	roll[ball] = Vector2.ZERO
	side_spin[ball] = 0.0
	balls[ball] = point


# Saved on a strike, placement or settlement. An interrupted rolling shot
# replays from the accepted impulse with the same contact and foul rules.
func match_checkpoint() -> Dictionary:
	var rows: Array = []
	for i in range(BALL_COUNT):
		var q := orientations[i]
		rows.append([balls[i].x, balls[i].y, velocities[i].x, velocities[i].y,
			roll[i].x, roll[i].y, side_spin[i], q.x, q.y, q.z, q.w, int(pocketed[i])])
	return {"version": 1, "balls": rows, "shots": shots, "moving": moving, "curve": cue_curve,
		"scratch": scratched, "side": match_state.side, "groups": match_state.groups.duplicate(),
		"break": match_state.on_break, "hand": match_state.ball_in_hand, "note": match_state.note, "winner": match_state.winner}


func restore_match(saved: Dictionary) -> void:
	rack(true)
	if saved.is_empty():
		return
	var rows: Array = saved.get("balls", [])
	var groups: Array = saved.get("groups", [])
	if saved.get("version") != 1 or rows.size() != BALL_COUNT or groups.size() != 2:
		return
	if int(saved.get("side", -1)) not in [Match.Side.PLAYER, Match.Side.HOUSE]:
		return
	for group in groups:
		if int(group) not in [Match.Group.OPEN, Match.Group.SOLIDS, Match.Group.STRIPES]:
			return
	for row in rows:
		if not row is Array or row.size() != 12:
			return
		for number in row:
			if typeof(number) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(number)):
				return
	for i in range(BALL_COUNT):
		var row: Array = rows[i]
		balls[i] = Vector2(row[0], row[1])
		velocities[i] = Vector2(row[2], row[3])
		roll[i] = Vector2(row[4], row[5])
		side_spin[i] = row[6]
		var q := Quaternion(row[7], row[8], row[9], row[10])
		orientations[i] = q.normalized() if q.length_squared() > 0.001 else Quaternion.IDENTITY
		pocketed[i] = 1 if row[11] else 0
		if pocketed[i] and i > 0:
			sunk += 1
		_spinning = _spinning or (not pocketed[i] and side_spin[i] != 0.0)
	shots = int(saved.shots)
	moving = bool(saved.moving)
	cue_curve = float(saved.curve)
	scratched = bool(saved.scratch)
	match_state.side = int(saved.side) as Match.Side
	match_state.groups.assign([int(groups[0]), int(groups[1])])
	match_state.on_break = bool(saved["break"])
	match_state.ball_in_hand = bool(saved.hand)
	match_state.winner = clampi(int(saved.get("winner", -1)), -1, Match.Side.HOUSE)
	match_state.note = str(saved.note)
	_shot_target = match_state.target_group(pocketed)


func cpu_pull(aim_spread := 0.017) -> Vector2:
	var target := match_state.target_group(pocketed)
	var cue := balls[0]
	var best := Vector2.ZERO
	var best_score := -INF
	for ball in range(1, BALL_COUNT):
		if pocketed[ball] or not match_state.legal_target(ball, target):
			continue
		var position := balls[ball]
		var straight := cue.direction_to(position)
		var hit := position - straight * DIAMETER
		var distance := cue.distance_to(hit)
		var safe_score := -distance if _line_clear(cue, hit, ball) else -1000.0 - distance
		if safe_score > best_score:
			best_score = safe_score
			best = -straight * clampf(distance * 0.13 + 23.0, 32.0, MAX_PULL)
		for pocket: Vector2 in POCKETS:
			var outgoing := position.direction_to(pocket)
			var ghost := position - outgoing * DIAMETER
			var direction := cue.direction_to(ghost)
			var alignment := direction.dot(outgoing)
			if alignment < 0.48 or not _spot_clear(ghost, ball):
				continue
			if not _line_clear(cue, ghost, ball) or not _line_clear(position, pocket, ball):
				continue
			var length := cue.distance_to(ghost) + position.distance_to(pocket)
			var score := 550.0 * alignment - length
			if score > best_score:
				best_score = score
				best = -direction * clampf(length * 0.115 + 18.0, 25.0, MAX_PULL)
	if best.is_zero_approx():
		return -cue.direction_to(TABLE_SIZE - Vector2.ONE * POCKET_RADIUS) * MAX_PULL
	return best.rotated(sin(float(shots) * 2.37) * aim_spread)


func place_cpu_cue() -> void:
	if not match_state.ball_in_hand or moving or _sink_count > 0:
		return
	var target := match_state.target_group(pocketed)
	for ball in range(1, BALL_COUNT):
		if pocketed[ball] or not match_state.legal_target(ball, target):
			continue
		for pocket: Vector2 in POCKETS:
			var point := balls[ball] + pocket.direction_to(balls[ball]) * 27.0
			if _line_clear(balls[ball], pocket, ball) and place_cue(point):
				return
	_respot_ball(0, CUE_SPOT)
	match_state.ball_in_hand = false
	match_state.note = "Cue ball placed"
	match_boundary.emit()


func _line_clear(start: Vector2, end: Vector2, ignored: int) -> bool:
	for ball in range(1, BALL_COUNT):
		if ball != ignored and not pocketed[ball]:
			if Geometry2D.get_closest_point_to_segment(balls[ball], start, end).distance_squared_to(balls[ball]) < DIAMETER * DIAMETER:
				return false
	return true


static func ball_name(ball: int) -> String:
	if ball == 0:
		return "Cue ball"
	if ball == 8:
		return "8-ball"
	return "%d · %s" % [ball, Match.group_name(Match.group_of(ball))]


func aim_distance(direction: Vector2) -> float:
	return aim_contact(direction).distance


func aim_contact(direction: Vector2) -> Dictionary:
	var edge := balls[0]
	var first := -1
	var limit := INF
	for axis in range(2):
		if is_zero_approx(direction[axis]):
			continue
		var cushion: float = (TABLE_SIZE[axis] - BALL_RADIUS) if direction[axis] > 0.0 else BALL_RADIUS
		limit = minf(limit, (cushion - edge[axis]) / direction[axis])
	for ball in range(1, BALL_COUNT):
		if pocketed[ball]:
			continue
		var hit := Geometry2D.segment_intersects_circle(edge, edge + direction * limit, balls[ball], DIAMETER)
		if hit >= 0.0:
			limit *= hit
			first = ball
	var distance := maxf(0.0, limit)
	var normal := (edge + direction * distance).direction_to(balls[first]) if first >= 0 else Vector2.ZERO
	return {"distance": distance, "ball": first, "normal": normal}


static func ball_color(index: int) -> Color:
	return Color(BALL_COLORS[index - 8 if index > 8 else index])
