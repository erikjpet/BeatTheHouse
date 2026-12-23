extends "res://scripts/ui/rourke/special.gd"
## A nudge sends one coin through the pegs. The mint landing shadow lets
## players lead the bonus cup without guessing how long a coin falls.
const FALL := 0.37
var hits := 0
var misses := 0
var side := 1
var half := 0.0
var air := -1.0
var drop := 0
var need := 0
var splash := 0.0
var caught := false


func deal() -> void:
	side = int(rng.pick([-1, 1]))
	hits = 0
	misses = 0
	air = -1
	splash = 0
	need = 2 + difficulty
	half = [96, 79, 66][difficulty] + (19 if helped else 0)
	_offer()


func _offer() -> void:
	cue("Fill the cup!", "Tap a coin over the dotted cup. Two spills lose.  1–6", ["1", "2", "3", "4", "5", "6"])


func cup(later := 0.0) -> float:
	if still:
		return lane(posmod(2 + side * (hits * 2 + misses), 6))
	return 360 - side * 240 * cos((clock + later) * (1.44 + difficulty * 0.25))


func lane(i: int) -> float:
	return 110 + 100 * i


func target_at(p: Vector2) -> int:
	if p.y > 105 or p.x < 60 or p.x > 660:
		return -1
	return clampi(roundi((p.x - 110) / 100.0), 0, 5)


func press(i: int) -> void:
	drop = i
	air = 0.0
	sounded.emit(Sound.DROP)
	cue("Catch!", "Line up the next drop.", [])
	if still:
		_catch(0.0)


func _catch(overshoot: float) -> void:
	air = -1
	splash = 0.22
	caught = absf(lane(drop) - cup(-overshoot)) <= half
	if caught:
		hits += 1
	else:
		misses += 1
	sounded.emit(Sound.TOSS if caught else Sound.SPILL)
	if hits == need or misses == 2:
		finish(caught)
	else:
		_offer()


func update_round(delta: float) -> void:
	splash = maxf(0, splash - delta)
	if air >= 0:
		air += delta
		if air >= FALL:
			_catch(air - FALL)


func paint_board() -> void:
	cabinet(Color("#164962"), Color("#191e33"))
	for y in [91, 132]:
		for j in 6:
			var p := Vector2(lane(j) + (46 if y == 91 else -30), y)
			draw_circle(p, 7, INK)
			draw_circle(p - Vector2(1, 2), 5, Art.BRASS)
	var at := cup()
	var shadow := cup(FALL)
	if not done and air < 0:
		for j in 15:
			draw_circle(Vector2(shadow + (j / 7.0 - 1) * half, 153), 3, MINT)
	for i in 6:
		var x := lane(i)
		var lit := (difficulty == 0 or helped) and absf(x - shadow) <= half
		var col := MINT if lit or hot(i) else GOLD
		draw_circle(Vector2(x, 42), 34, INK)
		draw_circle(Vector2(x, 42), 33, col, false, 3)
		texture_at(COIN, Vector2(x, 42), 50)
		badge(i + 1, Vector2(x, 76), col, 32, 16)
	var tint := GOLD if splash <= 0 else MINT if caught else PINK
	draw_rect(Rect2(at - half, 175, 2 * half, 57), Color("#932e59"))
	draw_rect(Rect2(at - half, 172, 2 * half, 60), tint, false, 4)
	label("%d / %d" % [hits, need], Vector2(at, 201), 24)
	for i in 2:
		Art.diamond(self, Vector2(348 + 24*i, 111), Vector2(10, 11), PINK if i < misses else MINT)
	if air >= 0:
		texture_at(COIN, Vector2(lane(drop), 47 + 130 * pow(air / FALL, 2)), 43)
