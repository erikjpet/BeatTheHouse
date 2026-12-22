extends "res://scripts/ui/rourke/special.gd"
## Follow the only cup with a false bottom and slip the pair under it.
var count := 0
var slot := 0
var swaps := []
var move_index := 0
var timer := 0.0
var speed := 0.0
var picked := -1
var holding := false
var hand := Vector2.ZERO
const START := Vector2(360, 195)


func deal() -> void:
	count = 3 + int(difficulty == 2)
	slot = rng.randi_range(0, count - 1)
	swaps.clear()
	var pos := slot
	for i in 1 + difficulty:
		var other := posmod(pos + int(rng.pick([-1, 1])), count)
		swaps.append(Vector2i(pos, other))
		pos = other
	speed = [0.62, 0.53, 0.46][difficulty] + (0.18 if helped else 0.0)
	move_index = 0
	timer = -0.86
	picked = -1
	holding = false
	if still:
		_open()
	else:
		cue("Follow the star!", "Watch the cup with the false bottom.", [])


func _open() -> void:
	var options := []
	for i in count:
		options.append("Cup %d" % (i + 1))
	cue("Hide the dice!", "Drag the dice or tap the cup that had the star.  1–%d" % count, options)


func _at(i: int) -> Vector2:
	return Vector2(360 + (i - (count - 1) * 0.5) * 164, 90)


func target_at(p: Vector2) -> int:
	for i in count:
		if p.distance_to(_at(i)) < 81:
			return i
	return -1


func touch(p: Vector2) -> void:
	holding = p.distance_to(START) < 58
	hand = p
	if not holding:
		super(p)


func drag(p: Vector2) -> void:
	hand = p


func lift(p: Vector2) -> void:
	if holding:
		holding = false
		play(target_at(p))


func cancel_contact() -> void:
	super()
	holding = false


func press(i: int) -> void:
	picked = i
	finish(i == slot)


func update_round(delta: float) -> void:
	if not moves.is_empty():
		return
	timer += delta
	if timer >= speed:
		timer -= speed
		slot = swaps[move_index].y
		move_index += 1
		sounded.emit(Sound.CLICK)
		if move_index == swaps.size():
			_open()


func paint_board() -> void:
	felt()
	var pos := hand if holding else START
	if done:
		pos = START.lerp(_at(picked) + Vector2(0, 34), reaction())
	for d in [-1, 1]:
		die(pos + Vector2(d * 23, 0), 5 if d == 1 else 6, 20, PAPER, d * 0.1)
	for i in count:
		var p := _at(i)
		if moves.is_empty() and timer >= 0:
			var pair: Vector2i = swaps[move_index]
			if i in [pair.x, pair.y]:
				var t := smoothstep(0, speed, timer)
				p = p.lerp(_at(pair.x + pair.y - i), t)
				p.y += (30 if i == pair.x else -30) * sin(t * PI)
		if done and picked == i:
			p.y += 31 * reaction()
		var lit := i == slot and (still or timer < 0 or helped or done)
		var rim := GOLD if lit else MINT if hot(i) else Art.BRASS
		draw_colored_polygon([p + Vector2(-39, -43), p + Vector2(39, -43), p + Vector2(62, 39), p + Vector2(-62, 39)], INK)
		draw_colored_polygon([p + Vector2(-36, -40), p + Vector2(36, -40), p + Vector2(56, 36), p + Vector2(-56, 36)], Color("#87304a"))
		Art.wash(self, Rect2(p + Vector2(-61, 30), Vector2(122, 14)), rim, rim.darkened(0.38))
		draw_line(p + Vector2(-39, -42), p + Vector2(39, -42), rim, 6)
		if lit:
			texture_at(STAR, p, 58)
		else:
			Art.diamond(self, p, Vector2(12, 19), rim)
		if not moves.is_empty() and not done:
			badge(i + 1, p + Vector2(0, 63), rim, 36, 16)
