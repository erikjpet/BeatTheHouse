extends RefCounted
## Solo pool on a flat 2:1 playing surface. The room projects these same balls onto its felt.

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


func _init() -> void:
	rack()


func rack() -> void:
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


func can_shoot() -> bool:
	return not moving and sunk < BALL_COUNT - 1


func shoot(pull: Vector2) -> bool:
	if not can_shoot() or pull.length() < 3.0:
		return false
	velocities[0] = -pull.normalized() * lerpf(30.0, MAX_SPEED, clampf(pull.length() / 55.0, 0.0, 1.0))
	moving = true
	scratched = false
	shots += 1
	return true


func advance(delta: float) -> bool:
	if not moving:
		return false
	step_time += clampf(delta, 0.0, 0.08)
	if step_time < STEP:
		return false
	while step_time >= STEP and moving:
		step_time -= STEP
		_step()
	return true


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
	if pocketed[0] and sunk < BALL_COUNT - 1:
		_respot_cue()


func _check_pockets_and_cushions(ball: int) -> void:
	for pocket: Vector2 in POCKETS:
		if balls[ball].distance_squared_to(pocket) <= POCKET_RADIUS * POCKET_RADIUS:
			pocketed[ball] = 1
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
	if (point.x < min_edge.x and velocity.x < 0.0) or (point.x > max_edge.x and velocity.x > 0.0):
		velocity.x *= -CUSHION_BOUNCE
	if (point.y < min_edge.y and velocity.y < 0.0) or (point.y > max_edge.y and velocity.y > 0.0):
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
	balls[left] -= correction
	balls[right] += correction
	var closing := (velocities[left] - velocities[right]).dot(normal)
	if closing > 0.0:
		var impulse := normal * (closing * (1.0 + BALL_BOUNCE) * 0.5)
		velocities[left] -= impulse
		velocities[right] += impulse


func _respot_cue() -> void:
	balls[0] = CUE_SPOT
	for offset in range(0, int(TABLE_SIZE.x / DIAMETER) - 2):
		var x := fposmod(CUE_SPOT.x - DIAMETER + offset * DIAMETER, TABLE_SIZE.x - DIAMETER) + DIAMETER
		var candidate := Vector2(x, CUE_SPOT.y)
		var clear := true
		for ball in range(1, BALL_COUNT):
			if not pocketed[ball] and balls[ball].distance_squared_to(candidate) < DIAMETER * DIAMETER:
				clear = false
				break
		if clear:
			balls[0] = candidate
			break
	pocketed[0] = 0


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
