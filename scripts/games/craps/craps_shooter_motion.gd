extends RefCounted
## Presentation only. The host settles the paired faces before this starts.

# Windup, wall contact, second contact, arc, separation and spin per shooter.
const STYLES := [
	["Underhand", 0.17, 0.46, 0.60, 25.0, 11.0, 2.2],
	["Low sweep", 0.11, 0.38, 0.52, 11.0, 18.0, 2.6],
	["High lob", 0.20, 0.49, 0.62, 47.0, 12.0, 1.4],
	["Wrist flick", 0.13, 0.41, 0.55, 21.0, 25.0, 3.5],
	["Soft pitch", 0.23, 0.51, 0.65, 32.0, 7.0, 1.5],
	["Sidearm", 0.15, 0.43, 0.58, 16.0, 33.0, 2.9],
]
const LAND := 0.79
const RETURN := 0.90
const PLAYER_FOOT := Vector2(111, 397)
const PLAYER_HAND := Vector2(142, 353)


static func habit(shooter: Dictionary) -> Array:
	return STYLES[posmod(int(shooter.get("seat", -1)) + 1, STYLES.size())]


static func seat_x(index: int, count: int) -> float:
	return 71.0 + 550.0 * float(index) / maxf(1.0, count - 1)


static func ready_hand(shooter: Dictionary, seats: int) -> Vector2:
	var seat := int(shooter.get("seat", -1))
	if seat < 0:
		return PLAYER_HAND
	var x := seat_x(seat + 1, seats)
	return Vector2(x + 25.0 * direction(shooter, seats), 119)


static func direction(shooter: Dictionary, seats: int) -> float:
	var seat := int(shooter.get("seat", -1))
	return 1.0 if seat < 0 or seat_x(seat + 1, seats) < 346.0 else -1.0


static func grip(position: Vector2) -> Vector2:
	return position.clamp(Vector2(58, 294), Vector2(207, 365))


static func build(shooter: Dictionary, seats: int, lateral: float, sequence: int, released_from := Vector2.INF) -> Dictionary:
	var style := habit(shooter)
	var side := direction(shooter, seats)
	var from := ready_hand(shooter, seats)
	var variation := float(posmod(sequence * 7, 11) - 5)
	var player := int(shooter.get("seat", -1)) < 0
	var dragged := player and released_from.is_finite()
	if dragged:
		from = grip(released_from)
	var launch := from + (Vector2(17 * side, -9) if dragged else Vector2(39.0 * side, -23.0 if player else 37.0))
	var wall := Vector2(634.0 if side > 0 else 53.0, 198.0 + lateral * 0.36 + variation * 3.1)
	return {
		"style": style, "side": side, "start": from, "launch": launch, "wall": wall,
		"bounce": wall + Vector2(-side * (68.0 + variation * 3.0), 27),
		"rest": wall + Vector2(-side * (112.0 + variation * 5.0), 49),
		"dragged": dragged, "return_hand": ready_hand(shooter, seats),
	}


static func hand(shot: Dictionary, progress: float) -> Vector2:
	var style: Array = shot.style
	var release := float(style[1])
	var from: Vector2 = shot.start
	var launch: Vector2 = shot.launch
	if progress < release:
		if shot.dragged:
			return from.lerp(launch, smoothstep(0, release, progress))
		var windup := from - Vector2(float(shot.side) * (10.0 + float(style[4]) * 0.29), 8)
		if progress < release * 0.43:
			return from.lerp(windup, smoothstep(0.0, release * 0.43, progress))
		return windup.lerp(launch, smoothstep(release * 0.43, release, progress))
	return launch.lerp(shot.return_hand, smoothstep(release + 0.05, release + 0.27, progress))


static func die_pose(shot: Dictionary, progress: float, index: int) -> Dictionary:
	var style: Array = shot.style
	var side := float(shot.side)
	var die_side := -1.0 if index == 0 else 1.0
	var release := float(style[1])
	var wall_at := float(style[2])
	var bounce_at := float(style[3])
	var fan := float(style[5]) * die_side
	var wall: Vector2 = shot.wall + Vector2(-side * float(index) * 5.0, fan * 0.52)
	var bounce: Vector2 = shot.bounce + Vector2(die_side * 13.0, fan * 0.86)
	var rest: Vector2 = shot.rest + Vector2(die_side * 16.5, fan * 0.43)
	var origin: Vector2 = shot.launch + Vector2(8.0 * die_side, 0)
	var ground: Vector2
	var lift := 0.0
	if progress < release:
		ground = hand(shot, progress) + Vector2(die_side * 8.0, 0)
	elif progress < wall_at:
		var time := inverse_lerp(release, wall_at, progress)
		ground = origin.lerp(wall, time)
		lift = sin(time * PI) * float(style[4]) * (0.88 + index * 0.20)
	elif progress < bounce_at:
		var time := inverse_lerp(wall_at, bounce_at, progress)
		ground = wall.lerp(bounce, 1.0 - pow(1.0 - time, 1.35))
		lift = sin(time * PI) * (6.0 + float(style[4]) * 0.18)
	else:
		var time := smoothstep(bounce_at, LAND, progress)
		ground = bounce.lerp(rest, time)
		lift = sin(time * PI) * 3.0
	var spin := smoothstep(release, LAND, progress) * float(style[6]) * TAU
	var still := 0.14 * die_side
	var angle := side * die_side * spin + still
	angle = lerp_angle(angle, still, smoothstep(bounce_at, LAND, progress))
	var wobble := 1.0 - smoothstep(bounce_at, LAND, progress)
	var height := 0.74 - 0.28 * wobble * absf(sin(spin * 1.15 + index))
	return {"ground": ground, "lift": lift, "angle": angle, "height": height}
