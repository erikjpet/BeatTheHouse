extends "res://scripts/ui/rourke/side_game.gd"
## Each stamp belongs to a card, so the same crown survives the flip and cut.

const Trim := preload("res://scripts/games/salon_trim.gd")
const Cards := preload("res://scripts/games/playing_card_renderer.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const CARD := Rect2(-68, -92, 136, 184)
const FOIL := Color("#ffcf47")
const SILVER := Color("#b5c9de")
const SEAL := Color("#201831")
const FLIP := 0.28
const SHOW := 0.80
const CUT := SHOW + FLIP + 0.34
const READY := CUT + 0.56

var correct := 0
var selecting := false
var done := false
var _rng := RngStream.new()
var _direction := 1
var _picked := -1
var _elapsed := 0.0
var _still := false


func _init() -> void:
	size = FIELD.size


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	correct = _rng.randi_range(0, 2)
	_direction = 1 if _rng.randi_range(0, 1) else -1
	_still = reduced
	_elapsed = READY if reduced else 0.0
	_picked = -1
	_pressed_target = -1
	selecting = reduced
	done = false
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		return "You found the ace!" if _picked == correct else "The crown marks the ace."
	return "Tap the crown!" if selecting else "Find the ace!"


func choices() -> Array[String]:
	if selecting:
		return ["Left", "Middle", "Right"]
	return []


func _center(i: int) -> Vector2:
	return Vector2(152 + 208 * i, 120)


func target_at(point: Vector2) -> int:
	if selecting:
		for i in 3:
			if CARD.has_point(point - _center(i)):
				return i
	return -1


func play(index: int) -> void:
	if paused or not selecting or index < 0 or index > 2:
		return
	selecting = false
	_picked = index
	_elapsed = 0.0
	changed.emit()
	if _still:
		advance(FLIP)


func advance(delta: float) -> void:
	if paused or selecting or done:
		return
	_elapsed += delta
	queue_redraw()
	if _picked >= 0 and _elapsed >= FLIP:
		done = true
		finished.emit(_picked == correct)
	elif _picked < 0 and _elapsed >= READY:
		selecting = true
		changed.emit()


func _draw() -> void:
	Trim.wash(self, FIELD, Color("#186253"), Color("#062c2c"))
	Trim.rim(self, FIELD.grow(-7), Trim.BRASS)
	for x: int in [39, 681]:
		draw_line(Vector2(x, 51), Vector2(x, 189), Trim.BRASS, 1)
		for y: int in [51, 120, 189]:
			Trim.diamond(self, Vector2(x, y), Vector2(8, 13), Trim.GOLD)
			Trim.diamond(self, Vector2(x, y), Vector2(5, 9), Trim.INK)
	var reveal := _picked >= 0
	var cut := 1.0 if reveal else smoothstep(CUT, READY, _elapsed)
	var flip := 1.0 - smoothstep(0, FLIP, _elapsed) if reveal else smoothstep(SHOW, SHOW + FLIP, _elapsed)
	var width := maxf(0.025, absf(cos(PI * flip)))
	# The outside card crosses above the two sliding beneath it.
	for layer in 3:
		var origin := layer if _direction > 0 else 2 - layer
		var slot := posmod(origin + _direction, 3)
		var stamp := posmod(slot - correct, 3)
		var center := _center(origin).lerp(_center(slot), cut)
		var lift := sin(PI * cut) * (-1.0 if layer == 2 else 1.0)
		center.y += 15 * lift
		draw_set_transform(center.round(), 0.06 * lift * _direction, Vector2(width, 1))
		draw_rect(Rect2(CARD.position + Vector2(3, 6), CARD.size), Trim.SHADOW)
		if done and (slot == correct or slot == _picked):
			draw_rect(CARD.grow(5), Trim.MINT if slot == correct else Trim.ROSE)
		Trim.wash(self, CARD, Color("#fff9e8"), Color("#ead8b4"))
		if width > 0.14:
			if flip < 0.5:
				_face(stamp)
			else:
				_back()
			_stamp(stamp)
	draw_set_transform(Vector2.ZERO)


func _face(stamp: int) -> void:
	var ink := Trim.INK if stamp == 0 else Trim.RED
	var suit: int = [0, 1, 3][stamp]
	var rank: String = ["A", "7", "4"][stamp]
	Trim.rim(self, CARD.grow(-4), Color("#bc9969"))
	for side: int in [-1, 1]:
		var point := Vector2(49, 68) * side
		draw_string(Display, point + Vector2(-13, 11), rank, HORIZONTAL_ALIGNMENT_CENTER, 26, 32, ink)
		Cards.draw_suit(self, point - Vector2(26 * side, 0), suit, ink, 0.77)


func _back() -> void:
	Trim.wash(self, CARD.grow(-4), Color("#91354a"), Color("#471837"))
	Trim.rim(self, CARD.grow(-10), Trim.GOLD)
	for y: int in [-64, 64]:
		for i in range(-2, 3):
			var point := Vector2(i * 21, y)
			Trim.diamond(self, point, Vector2(9, 14), Color("#c57773"))
			Trim.diamond(self, point, Vector2(6, 10), SEAL)


func _stamp(stamp: int) -> void:
	var ink := FOIL if stamp == 0 else SILVER
	draw_circle(Vector2.ZERO, 45, SEAL)
	draw_circle(Vector2.ZERO, 41, ink, false, 2)
	if stamp == 0:
		draw_colored_polygon([Vector2(-29, -14), Vector2(-13, -2), Vector2(0, -23),
			Vector2(13, -2), Vector2(29, -14), Vector2(22, 14), Vector2(-22, 14)], FOIL)
		for tip: Vector2 in [Vector2(-29, -14), Vector2(0, -23), Vector2(29, -14)]:
			draw_circle(tip, 4, FOIL)
			draw_circle(tip - Vector2.ONE, 2, Trim.IVORY)
		draw_rect(Rect2(-22, 17, 44, 6), FOIL)
		Trim.diamond(self, Vector2(0, 3), Vector2(5, 8), Trim.RED)
	elif stamp == 1:
		draw_circle(Vector2(-3, 0), 25, ink)
		draw_circle(Vector2(7, -6), 22, SEAL)
	else:
		Trim.diamond(self, Vector2.ZERO, Vector2(25, 30), ink)
		Trim.diamond(self, Vector2.ZERO, Vector2(11, 16), SEAL)
