extends "res://scripts/ui/rourke/special.gd"
## Point straight down the lane. The predicted bounce and actual flight
## use the same curve, so a near miss teaches the next throw.
const ORIGIN := Vector2(106, 121)
var goal := Vector2.ZERO
var aim := Vector2.ZERO
var radius := 0.0
var pulling := false
var flight := -1.0
var faces := [0, 0]
var charge := 0.0


func deal() -> void:
	goal = Vector2(rng.randi_range(395, 604), rng.randi_range(75, 165))
	radius = [73, 60, 47][difficulty] + (12 if helped else 0)
	aim = ORIGIN
	pulling = false
	flight = -1.0
	faces = [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	cue("Throw into gold!", "Drag the dice to the ring. Or hold Space to aim, then release.", ["Aim"])


func press(_index: int) -> void:
	pulling = true
	charge = 0.0
	aim = ORIGIN


func touch(p: Vector2) -> void:
	if p.distance_to(ORIGIN) <= 94:
		play(0)


func drag(p: Vector2) -> void:
	if pulling:
		aim = p.clamp(Vector2(106, 48), Vector2(667, 192))


func lift(p: Vector2) -> void:
	drag(p)
	release_key()


func cancel_contact() -> void:
	super()
	pulling = false
	aim = ORIGIN


func release_key() -> void:
	if not pulling or done or paused:
		return
	pulling = false
	if aim.x < 190:
		aim = ORIGIN
		return
	flight = 0
	cue("Rolling…", "Land the pair inside the ring.", [])
	sounded.emit(Sound.THROW)
	if still:
		finish(aim.distance_to(goal) <= radius)


func update_round(delta: float) -> void:
	if flight >= 0:
		flight = minf(1.0, flight + delta * 2.4)
		if flight >= 1.0:
			finish(aim.distance_to(goal) <= radius)
	elif pulling and not touching:
		charge += delta * (245 + 52 * difficulty)
		aim = ORIGIN + Vector2(pingpong(charge, 554), goal.y - ORIGIN.y)


func _path(t: float) -> Vector2:
	return ORIGIN.lerp(aim, t) - Vector2(0, 54 * sin(t * PI))


func paint_board() -> void:
	felt()
	for x in [206, 276, 346]:
		draw_line(Vector2(x, 35), Vector2(x, 205), Color(PAPER, 0.17), 3)
	var inside := aim.distance_to(goal) <= radius
	var col := MINT if inside else GOLD
	draw_circle(goal, radius, Color(col, 0.25))
	draw_circle(goal, radius, col, false, 5)
	draw_circle(goal, radius * 0.7, col, false, 2)
	texture_at(STAR, goal, 55)
	var t := 1.0 if done else maxf(0, flight)
	if pulling:
		for j in 16:
			draw_circle(_path(j / 16.0), 4, PAPER)
		draw_circle(aim, 21, col, false, 4)
	elif flight < 0:
		arrow(ORIGIN + Vector2(56, 0), ORIGIN + Vector2(157, 0))
	for j in 2:
		var p := _path(t) + Vector2((2*j-1)*18, (2*j-1)*35)
		die(p, faces[j] if done else 1 + (int(t * 15) + 4 * j) % 6, 33 - 11 * t, PAPER, 2 * TAU * t + 0.22 * (2*j-1))
