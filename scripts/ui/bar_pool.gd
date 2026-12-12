extends RefCounted
## One physical table for the Bar, free play, and an optional 8-ball match.

signal impact(kind: String, strength: float)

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
const MAX_SPEED := 500.0
const ROLL_DRAG := 1.15
const ROLL_RESISTANCE := 24.0
const CUSHION_BOUNCE := 0.77
const BALL_BOUNCE := 0.95

var balls := PackedVector2Array()
var velocities := PackedVector2Array()
var pocketed := PackedByteArray()
var sunk := 0
var shots := 0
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
	match_state.reset(competitive)
	sink_time.resize(BALL_COUNT)
	sink_time.fill(0.0)
	pocket_targets.resize(BALL_COUNT)
	_sink_count = 0
	_object_rails.resize(BALL_COUNT)
	balls.resize(BALL_COUNT)
	velocities.resize(BALL_COUNT)
	velocities.fill(Vector2.ZERO)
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
	if moving or pocketed[0]:
		return false
	if not match_state.enabled:
		return sunk < BALL_COUNT - 1
	return match_state.winner < 0 and match_state.side == side and not match_state.ball_in_hand


func shoot(pull: Vector2, side := Match.Side.PLAYER) -> bool:
	if not can_shoot(side) or pull.length() < 3.0:
		return false
	_first_hit = -1
	_shot_pots.clear()
	_object_rails.fill(0)
	_rails_after_contact = 0
	_shot_target = match_state.target_group(pocketed)
	velocities[0] = -pull.normalized() * lerpf(30.0, MAX_SPEED, clampf(pull.length() / MAX_PULL, 0.0, 1.0))
	moving = true
	scratched = false
	shots += 1
	impact.emit("cue", velocities[0].length() / MAX_SPEED)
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
			sink_time[ball] = maxf(0.0, sink_time[ball] - delta)
			balls[ball] = balls[ball].lerp(pocket_targets[ball], 1.0 - exp(-20.0 * delta))
			if sink_time[ball] <= 0.0:
				_sink_count -= 1
	if _sink_count == 0 and not moving:
		# A brushed cue can fall after leaving a match with ball in hand.
		if pocketed[0] and not match_state.enabled and sunk < BALL_COUNT - 1:
			_respot_ball(0, CUE_SPOT)
			return true
		return changed
	if not moving:
		return changed
	step_time += clampf(delta, 0.0, 0.08)
	_clack = 0.0
	_rail_sound = 0.0
	while step_time >= STEP and moving:
		step_time -= STEP
		_step()
		changed = true
	if _clack > 0.08:
		impact.emit("ball", _clack)
	if _rail_sound > 0.12:
		impact.emit("rail", _rail_sound)
	return changed


func ball_scale(ball: int) -> float:
	if ball == 0 and match_state.ball_in_hand and not pocketed[0]:
		return 0.0
	return clampf(sink_time[ball] / SINK_TIME, 0.0, 1.0) if pocketed[ball] else 1.0


func _step() -> void:
	var damping := exp(-ROLL_DRAG * STEP)
	for ball in range(BALL_COUNT):
		if pocketed[ball] or velocities[ball].is_zero_approx():
			continue
		balls[ball] += velocities[ball] * STEP
		velocities[ball] = (velocities[ball] * damping).move_toward(Vector2.ZERO, ROLL_RESISTANCE * STEP)
		_check_pockets_and_cushions(ball)
	for left in range(BALL_COUNT):
		if pocketed[left]:
			continue
		for right in range(left + 1, BALL_COUNT):
			if not pocketed[right]:
				_resolve_collision(left, right)
	for ball in range(BALL_COUNT):
		if not velocities[ball].is_zero_approx():
			return
	moving = false
	step_time = 0.0
	if match_state.enabled:
		var rail_count := _object_rails.count(1)
		if match_state.settle(_shot_target, _first_hit, _shot_pots, _rails_after_contact, rail_count, scratched):
			_respot_ball(8, RACK_TIP)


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
		_rail_sound = maxf(_rail_sound, velocity.length() / MAX_SPEED)
		if ball > 0:
			_object_rails[ball] = 1
		if _first_hit > 0:
			_rails_after_contact += 1
		if vertical_rail:
			velocity.x *= -CUSHION_BOUNCE
		if horizontal_rail:
			velocity.y *= -CUSHION_BOUNCE
	balls[ball] = point.clamp(min_edge, max_edge)
	velocities[ball] = velocity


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
		_clack = maxf(_clack, closing / MAX_SPEED)
		var impulse := normal * (closing * (1.0 + BALL_BOUNCE) * 0.5)
		velocities[left] -= impulse
		velocities[right] += impulse


func can_place_cue(point: Vector2) -> bool:
	return match_state.ball_in_hand and not moving and _spot_clear(point, 0)


func place_cue(point: Vector2) -> bool:
	if not can_place_cue(point):
		return false
	_place_ball(0, point)
	match_state.ball_in_hand = false
	match_state.note = "Cue ball placed"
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
	balls[ball] = point


func cpu_pull() -> Vector2:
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
	return best.rotated(sin(float(shots) * 2.37) * 0.017)


func place_cpu_cue() -> void:
	if not match_state.ball_in_hand:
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


func _line_clear(start: Vector2, end: Vector2, ignored: int) -> bool:
	for ball in range(1, BALL_COUNT):
		if ball != ignored and not pocketed[ball]:
			if Geometry2D.get_closest_point_to_segment(balls[ball], start, end).distance_squared_to(balls[ball]) < DIAMETER * DIAMETER:
				return false
	return true


func aim_distance(direction: Vector2) -> float:
	var edge := balls[0]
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
	return maxf(0.0, limit)


static func ball_color(index: int) -> Color:
	return Color(BALL_COLORS[index - 8 if index > 8 else index])
