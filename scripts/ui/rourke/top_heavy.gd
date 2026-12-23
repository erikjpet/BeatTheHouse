extends "res://scripts/ui/rourke/special.gd"
## Catch the tip, not the base. Each correction adds a coin and sends the
## next wave over another section of the shelf.
var turns: Array[int] = []
var caught := 0
var base := 360.0
var target := 360.0
var shift := 0.0
var lean := 0.0
var limit := 0.0
var travel := 0.0
var origin := Vector2.ZERO
var sliding := false


func deal() -> void:
	turns.clear()
	caught = 0
	base = 360
	limit = [65, 53, 43][difficulty] + (18 if helped else 0)
	var pos := 0
	for i in 2 + difficulty:
		var d := -signi(pos) if absi(pos) >= 2 else int(rng.pick([-1, 1]))
		turns.append(d)
		pos += d
	next_tilt()


func next_tilt() -> void:
	target = base + turns[caught] * 108
	travel = 0
	shift = 0
	lean = 0
	cue("Catch the lean!", "Slide the base or tap toward the lean.  1 left   ·   2 right", ["Left", "Right"])


func target_at(p: Vector2) -> int:
	return int(p.x >= 360)


func touch(p: Vector2) -> void:
	origin = p
	sliding = absf(p.x - base) <= 60 and p.y >= 119
	if not sliding:
		super(p)


func drag(p: Vector2) -> void:
	if sliding and absf(origin.x - p.x) > 31:
		sliding = false
		play(int(p.x > origin.x))


func lift(p: Vector2) -> void:
	if sliding:
		sliding = false
		if absf(p.x - origin.x) > 16:
			play(int(p.x > origin.x))
		else:
			play(target_at(p))


func press(i: int) -> void:
	if signi(i * 2 - 1) != turns[caught]:
		finish(false)
		return
	base = target
	caught += 1
	sounded.emit(Sound.TOSS)
	if caught == turns.size():
		lean = 0
		shift = 0
		finish(true)
	else:
		next_tilt()


func update_round(delta: float) -> void:
	travel += delta
	var span: float = [1.89, 1.33, 1.04][difficulty] + (0.36 if helped else 0.0)
	lean = 0.56 if still else clampf((travel - 0.18) / span, 0, 1)
	shift = (target - base) * (0.21 + 0.79 * lean)
	if lean >= 1:
		finish(false)


func paint_board() -> void:
	cabinet(Color("#1c4766"), Color("#1b1832"))
	var y := 184 - 6 * caught
	Art.wash(self, Rect2(25, y + 3, 670, 30), GOLD, Art.COPPER)
	var d := turns[mini(caught, turns.size() - 1)]
	var u: float = base - (0 if still or caught == 0 else turns[caught-1] * 108 * (1.0 - smoothstep(0, 0.16, travel)))
	var tint := PINK if lean > 0.72 or (done and not won) else MINT
	draw_rect(Rect2(u - limit, y - 6, limit * 2, 19), INK)
	draw_rect(Rect2(u - limit, y - 5, limit * 2, 16), tint, false, 3)
	for j in 8 + caught:
		var frac := j / (7.0 + caught)
		var spill := reaction() if done and not won else 0.0
		var p := Vector2(lerpf(u, base + shift, frac) + d * spill * j * 13, y - 12 - j * 12 + spill * j * 20)
		draw_set_transform(p, spill * j * 0.18, Vector2(1, 0.34))
		Art.chip(self, Vector2.ZERO, 5, 47, GOLD if j < 7 + caught else tint, false)
		draw_set_transform(Vector2.ZERO)
	if not done:
		var x := 360 + d * 260
		arrow(Vector2(x - d * 37, 85), Vector2(x + d * 37, 85), tint)
		badge("1" if d == -1 else "2", Vector2(x, 129), tint, 42)
	progress(caught, turns.size(), 223)
