extends "res://scripts/ui/rourke/special.gd"
## Commit to the moving claw and keep the relay closed through the lift.
const PRIZES := preload("res://scripts/games/claw_prizes.gd").ALL
var target := 0
var positions := []
var direction := 1
var x := 0.0
var reach := 0.0
var grabbing := false
var picked := -1
var grip := 0.0


func deal() -> void:
	positions.clear()
	for i in 3 + difficulty:
		positions.append(116.0 + 488.0 * i / (2 + difficulty))
	target = rng.randi_range(0, positions.size() - 1)
	direction = int(rng.pick([-1, 1]))
	reach = [67, 58, 47][difficulty] + (12 if helped else 0)
	grabbing = false
	grip = 0
	picked = -1
	x = positions[target] if still else 360 - direction * 247
	cue("Grab the bear!", "Hold when the claw is over gold. Keep holding through the lift.", ["Hold"])


func press(_i: int) -> void:
	if grabbing:
		return
	grabbing = true
	picked = -1
	var nearest := reach
	for i in positions.size():
		var gap := absf(positions[i] - x)
		if gap <= nearest:
			nearest = gap
			picked = i
	sounded.emit(Sound.CLICK)
	cue("Keep holding!", "Hold the relay until the bear clears the pile.", ["Hold"])


func release_key() -> void:
	if grabbing:
		finish(false)


func cancel_contact() -> void:
	super()
	if not done and grabbing:
		grabbing = false
		picked = -1
		grip = 0
		cue("Grab the bear!", "Hold over gold through the entire lift.", ["Hold"])


func update_round(delta: float) -> void:
	if not grabbing:
		if not still:
			x = 360 - direction * 247 * cos(clock * (1.34 + 0.27 * difficulty))
		return
	grip += delta
	if grip >= 0.34 and picked != target:
		finish(false)
	elif grip >= 0.83:
		finish(true)


func _bear(p: Vector2) -> void:
	for sign_x in [-1, 1]:
		var offset := Vector2(20 * sign_x, -19)
		draw_circle(p + offset, 13, INK)
		draw_circle(p + offset, 10, GOLD)
		draw_circle(p + offset, 6, Art.COPPER)
		draw_circle(p + Vector2(sign_x * 17, 33), 15, INK)
		draw_circle(p + Vector2(sign_x * 17, 33), 12, GOLD)
	draw_circle(p + Vector2(0, 20), 22, Art.COPPER)
	draw_circle(p, 30, INK)
	draw_circle(p, 27, GOLD)
	draw_circle(p + Vector2(0, 10), 13, PAPER)
	for sign_x in [-1, 1]:
		draw_circle(p + Vector2(sign_x * 12, -4), 4, INK)
	draw_circle(p + Vector2(0, 6), 5, INK)
	Art.diamond(self, p + Vector2(0, 31), Vector2(9, 8), Art.RED)


func paint_board() -> void:
	cabinet()
	Art.wash(self, Rect2(24, 8, 672, 16), GOLD, Art.BRASS)
	for j in 12:
		texture_at(PRIZES[j].texture, Vector2(57 + j * 55, 218), 50, Color("#8a7aa1"))
	var aligned := absf(x - positions[target]) <= reach
	if not grabbing:
		draw_rect(Rect2(x - reach, 24, 2 * reach, 167), Color(MINT if aligned else GOLD, 0.17))
	var lift := smoothstep(0.35, 0.83, grip) * (1.0 - reaction() if done and not won else 1.0)
	for i in positions.size():
		var pos := Vector2(positions[i], 159)
		if i == target:
			if picked == i:
				pos = pos.lerp(Vector2(x, 67), lift)
			draw_circle(pos, 49, MINT if aligned else GOLD, false, 3)
			_bear(pos)
		else:
			texture_at(PRIZES[i].texture, pos, 74)
	var h := 48 + 90 * (smoothstep(0, 0.33, grip) - lift)
	if still:
		h = 48 if not grabbing or done else 138
	draw_line(Vector2(x, 0), Vector2(x, h), PAPER, 7)
	for d in [-1, 1]:
		var span := 38 if grip >= 0.32 and (not done or won) else 56
		var curve := PackedVector2Array([Vector2(x, h - 16), Vector2(x + d * span, h + 9), Vector2(x + d * (span - 10), h + 44)])
		draw_polyline(curve, INK, 16)
		draw_polyline(curve, Color("#a6c9df"), 9)
	draw_circle(Vector2(x, h - 16), 16, INK)
	draw_circle(Vector2(x, h - 16), 12, MINT if aligned else GOLD)
