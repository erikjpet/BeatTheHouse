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
	["Short toss", 0.18, 0.45, 0.61, 14.0, 15.0, 1.9],
]
const DURATION_MSEC := 1840
const LAND := 0.75
const RETURN := 0.83
const PLAYER_FOOT := Vector2(111, 397)
const PLAYER_HAND := Vector2(142, 353)


static func habit(shooter: Dictionary) -> Array:
	return STYLES[posmod(int(shooter.get("seat", -1)) + 1, STYLES.size())]


static func seat_x(index: int, count: int) -> float:
	if index == 0:
		return 343.0
	var left_seats := floori(float(count) * 0.5)
	if index <= left_seats:
		return lerpf(71.0, 251.0, float(index - 1) / maxf(1.0, left_seats - 1))
	return lerpf(459.0, 621.0, float(index - left_seats - 1) / maxf(1.0, count - left_seats - 2))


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
		"seat": int(shooter.get("seat", -1)),
	}


static func hand(shot: Dictionary, progress: float) -> Vector2:
	var style: Array = shot.style
	var release := float(style[1])
	var from: Vector2 = shot.start
	var launch: Vector2 = shot.launch
	var side := float(shot.side)
	if progress < release:
		if shot.dragged:
			return from.lerp(launch, pow(progress / release, 1.4))
		var windup := from - Vector2(side * (11.0 + float(style[4]) * 0.25), 6)
		var turn := release * 0.42
		if progress < turn:
			return from.lerp(windup, smoothstep(0.0, turn, progress))
		return windup.lerp(launch, pow(inverse_lerp(turn, release, progress), 1.6))
	var finish := launch + Vector2(side * 17.0, -6.0 if int(shot.get("seat", -1)) < 0 else 9.0)
	if progress < release + 0.08:
		return launch.lerp(finish, _brake(inverse_lerp(release, release + 0.08, progress)))
	return finish.lerp(shot.return_hand, smoothstep(release + 0.08, release + 0.31, progress))


static func die_pose(shot: Dictionary, progress: float, index: int) -> Dictionary:
	var style: Array = shot.style
	var side := float(shot.side)
	var die_side := -1.0 if index == 0 else 1.0
	var release := float(style[1])
	var wall_at := float(style[2]) + index * 0.014
	var floor_at := float(style[3]) + index * 0.017
	var skid_at := lerpf(floor_at, LAND, 0.65)
	var fan := float(style[5]) * die_side
	var wall: Vector2 = shot.wall + Vector2(-side * float(index) * 5.0, fan * 0.51)
	var floor: Vector2 = shot.bounce + Vector2(die_side * 13.0, fan * 0.82)
	var rest: Vector2 = shot.rest + Vector2(die_side * 16.5, fan * 0.38)
	var skip := floor.lerp(rest, 0.72)
	var origin: Vector2 = shot.launch + Vector2(8.0 * die_side, 0)
	var ground: Vector2
	var lift := 0.0
	if progress < release:
		ground = hand(shot, progress) + Vector2(die_side * 8.0, 0)
	elif progress < wall_at:
		var time := inverse_lerp(release, wall_at, progress)
		ground = origin.lerp(wall, time * (1.15 - 0.15 * time))
		lift = _hop(time, float(style[4]) * (0.86 + index * 0.20))
	elif progress < floor_at:
		var time := inverse_lerp(wall_at, floor_at, progress)
		ground = wall.lerp(floor, _brake(time, 0.27))
		lift = _hop(time, 5.5 + float(style[4]) * 0.16)
	elif progress < skid_at:
		var time := inverse_lerp(floor_at, skid_at, progress)
		ground = floor.lerp(skip, _brake(time, 0.37))
		lift = _hop(time, 1.8 + float(style[4]) * 0.036)
	else:
		var time := clampf(inverse_lerp(skid_at, LAND, progress), 0.0, 1.0)
		ground = skip.lerp(rest, _brake(time))
	var time := smoothstep(release, LAND, progress)
	var turns := roundf(float(style[6]) + index * 0.5)
	var spin := turns * TAU * (1.0 - pow(1.0 - time, 1.64))
	var damping := 1.0 - smoothstep(floor_at, LAND, progress)
	var twist := side * die_side * (0.22 + sin(spin * 0.54) * 0.47 * damping)
	return {
		"ground": ground, "lift": lift, "angle": twist,
		"tip": Vector2(die_side * spin, 0.52 * sin(spin * 0.9) * damping),
	}


static func collected(ground: Vector2, next_hand: Vector2, progress: float) -> Vector2:
	var t := smoothstep(RETURN, 1.0, progress)
	var control := Vector2(lerpf(ground.x, next_hand.x, 0.42), clampf(lerpf(ground.y, next_hand.y, 0.48), 159, 317))
	return ground.lerp(control, t).lerp(control.lerp(next_hand, t), t)


static func _hop(time: float, height: float) -> float:
	return height * 4.0 * time * (1.0 - time)


static func _brake(time: float, remaining := 0.0) -> float:
	return lerpf(1.0 - pow(1.0 - time, 2.0), time, remaining)
