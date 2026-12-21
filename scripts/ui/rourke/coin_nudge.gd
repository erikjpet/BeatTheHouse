extends "res://scripts/ui/rourke/side_game.gd"
## One coin from the Slots nudge chain. The peek repeats until the player nudges.

const Symbols := preload("res://scripts/games/slots/slot_symbols.gd")
const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const CYCLE := 3.0
const RING := 54.0
const COIN := 36.0
const JADE := Color("#65ffd1")

var done := false
var won := false
var _art := Symbols.new()
var _side := -1
var _phase := 0.0
var _still := false


func _init() -> void:
	size = Vector2(720, 240)
	texture_filter = TEXTURE_FILTER_NEAREST


func configure_seed(value: int) -> void:
	_side = -1 if value % 2 == 0 else 1


func start(reduced: bool) -> void:
	_art.configure({"slot_pinball_config": {"symbols": [
		{"id": "GOLD_TOKEN", "colors": ["#f5bd35", "#fff2a7", "#ffd16a"]},
	]}}, 0)
	_still = reduced
	_phase = 0.5 if reduced else 0.0
	done = false
	won = false
	_pressed_target = -1
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		return "You caught the coin!" if won else "The coin was outside the ring."
	return "Press Nudge when the coin is inside the glowing ring."


func hint() -> String:
	if done:
		return "Right in the ring." if won else "Wait for NOW before you nudge."
	if _still:
		return "The coin is in place. Press Nudge or tap the coin."
	return "Look for NOW. The coin keeps coming back until you press."


func choices() -> Array[String]:
	if done:
		return []
	return ["Nudge"]


func advance(delta: float) -> void:
	if not paused and not done and not _still:
		_phase = fposmod(_phase + delta / CYCLE, 1.0)
		queue_redraw()


func _center() -> Vector2:
	return Vector2(360, roundf(size.y * 0.5) - 13)


func _offset() -> float:
	# Ease into the apex of the same sine peek as the reels.
	var gap := 1.0 - sin(_phase * PI)
	return roundf(136.0 * gap * gap)


func can_nudge() -> bool:
	return not done and _offset() + COIN <= RING


func target_at(point: Vector2) -> int:
	var ring := _center()
	var coin := ring + Vector2(_side * _offset(), 0)
	if not done and (point.distance_to(coin) <= COIN + 10 or point.distance_to(ring) <= RING + 5):
		return 0
	return -1


func play(index: int) -> void:
	if paused or done or index != 0:
		return
	won = can_nudge()
	done = true
	queue_redraw()
	finished.emit(won)


func _draw() -> void:
	var lit := won or can_nudge()
	var ink := JADE if lit else Trim.ROSE if done else Trim.GOLD
	var box := Rect2(0, 0, 720, size.y)
	Trim.wash(self, box, Color("#8a283e"), Color("#370f29"))
	Trim.rim(self, box.grow(-4), Trim.GOLD)
	for y in [15.0, size.y - 15.0]:
		for x in range(24, 704, 28):
			var bulb := Vector2(x, y)
			draw_circle(bulb, 6, Trim.INK)
			draw_circle(bulb, 4, ink if lit or x % 56 == 24 else Trim.BRASS)
			draw_circle(bulb - Vector2.ONE, 1.5, Trim.IVORY)
	var window := box.grow_individual(-34, -27, -34, -27)
	draw_rect(window.grow(3), Trim.BRASS)
	draw_rect(window, Trim.INK)
	for side in [-1, 1]:
		_drum(Rect2(274 + side * 222, 31, 172, size.y - 62))
	var p := _center()
	Trim.rim(self, Rect2(249, 34, 222, size.y - 68), Trim.BRASS)
	draw_circle(p, RING + 6, Color(ink, 0.26 if lit else 0.10))
	draw_circle(p, RING + 6, ink, false, 1)
	draw_circle(p, RING, ink, false, 3)
	for side in [-1, 1]:
		Trim.diamond(self, p + Vector2(82 * side, 0), Vector2(8, 14), ink)
	var label := Rect2(p.x - 66, p.y + 56, 132, 26)
	var cue := ("CAUGHT" if won else "MISS") if done else ("NOW" if lit else "WAIT")
	draw_rect(label, ink)
	draw_string(Display, label.position + Vector2(0, 20), cue, HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 19, Trim.INK)
	var coin := p + Vector2(0.0 if won else _side * _offset(), 0)
	draw_circle(coin + Vector2(2, 4), COIN + 1, Trim.SHADOW)
	_art.draw(self, "GOLD_TOKEN", Rect2(coin - Vector2(40, 39), Vector2(80, 80)), box)


func _drum(cell: Rect2) -> void:
	draw_rect(cell, Trim.IVORY)
	var center := cell.get_center()
	for side in [-1, 1]:
		var seam := center + Vector2(0, side * 62)
		draw_rect(Rect2(seam - Vector2(81, 1), Vector2(162, 2)), Trim.BRASS)
		_art.draw(self, "CHERRY", Rect2(center + Vector2(-54, side * 119 - 54), Vector2(108, 108)), cell)
		Trim.diamond(self, center + Vector2(side * 81, 0), Vector2(9, 12), Trim.RED)
	_art.draw(self, "7", Rect2(center - Vector2(59, 59), Vector2(118, 118)), cell)
	var shade := Rect2(cell.position, Vector2(cell.size.x, 40))
	Trim.wash(self, shade, Trim.SHADOW, Color(Trim.SHADOW, 0))
	shade.position.y = cell.end.y - 40
	Trim.wash(self, shade, Color(Trim.SHADOW, 0), Trim.SHADOW)
