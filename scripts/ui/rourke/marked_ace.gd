extends "res://scripts/ui/rourke/side_game.gd"
## Track the crowned ace. Harder cuts use matching backs.

const Trim := preload("res://scripts/games/salon_trim.gd")
const Cards := preload("res://scripts/games/playing_card_renderer.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const CARD := Rect2(-68, -92, 136, 184)
const FOIL := Color("#ffcf47")
const SILVER := Color("#b5c9de")
const SEAL := Color("#201831")
const FLIP := 0.28
const SHOW := 0.72
const CUT := SHOW + FLIP + 0.15
const BEAT := [0.60, 0.53, 0.46]

var correct := 0
var selecting := false
var done := false
var _rng := RngStream.new()
var _cuts: Array[Vector2i] = []
var _layouts: Array[Array] = []
var _picked := -1
var _elapsed := 0.0
var _still := false


func _init() -> void:
	size = FIELD.size


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	# Each layout maps slots to card identities. Zero is the ace. Draw and
	# score from the same swaps, even if one frame crosses several beats.
	_layouts.clear()
	_layouts.append(_rng.shuffled([0, 1, 2]))
	_cuts.clear()
	var last_stationary := -1
	for i in range(difficulty + 1):
		var slots := _rng.shuffled([0, 1, 2])
		# Repeating a pair would undo the previous swap.
		if slots[2] == last_stationary:
			slots.push_front(slots.pop_back())
		last_stationary = slots[2]
		var pair := Vector2i(slots[0], slots[1])
		_cuts.append(pair)
		var next := _layouts[i].duplicate()
		next[pair.x] = _layouts[i][pair.y]
		next[pair.y] = _layouts[i][pair.x]
		_layouts.append(next)
	correct = _layouts[-1].find(0)
	_still = reduced
	_elapsed = 0.0
	_picked = -1
	_pressed_target = -1
	selecting = reduced
	done = false
	queue_redraw()
	changed.emit()


func _show_crown() -> bool:
	return _still or difficulty == 0 or not assist.is_empty()


func prompt() -> String:
	if _picked >= 0:
		return "Found it!" if _picked == correct else "Miss!"
	if selecting:
		return "Tap the crown!" if _show_crown() else "Pick the ace!"
	return "Watch the ace!"


func instruction() -> String:
	return "Tap the card hiding the ace." if selecting else "Follow the ace through the shuffle."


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
	sounded.emit(Sound.ACE_PICK)
	_elapsed = 0.0
	changed.emit()
	if _still:
		advance(FLIP)


func advance(delta: float) -> void:
	if paused or selecting or done:
		return
	var previous := _cut_index()
	_elapsed += delta
	queue_redraw()
	if _picked >= 0:
		if _elapsed >= FLIP:
			done = true
			finished.emit(_picked == correct)
	elif _cut_index() >= _cuts.size():
		selecting = true
		sounded.emit(Sound.ACE_READY)
		changed.emit()
	elif _cut_index() != previous:
		sounded.emit(Sound.CUT)


func _cut_index() -> int:
	return -1 if _elapsed < CUT else floori((_elapsed - CUT) / BEAT[difficulty])


func _draw() -> void:
	if _layouts.is_empty():
		return
	Trim.wash(self, FIELD, Color("#186253"), Color("#062c2c"))
	Trim.rim(self, FIELD.grow(-7), Trim.BRASS)
	for x: int in [39, 681]:
		draw_line(Vector2(x, 51), Vector2(x, 189), Trim.BRASS, 1)
		for y: int in [51, 120, 189]:
			Trim.diamond(self, Vector2(x, y), Vector2(8, 13), Trim.GOLD)
			Trim.diamond(self, Vector2(x, y), Vector2(5, 9), Trim.INK)
	var reveal := _picked >= 0
	var flip := 1.0 - smoothstep(0, FLIP, _elapsed) if reveal else smoothstep(SHOW, SHOW + FLIP, _elapsed)
	var index := _cut_index()
	if selecting or reveal or index < 0:
		var layout := _layouts[-1] if selecting or reveal else _layouts[0]
		for i in 3:
			_draw_card(i, layout[i], _center(i), 0.0, 1.0 if selecting else flip)
	else:
		# Draw the stationary card first. The two movers travel on opposite
		# arcs with a short stop between cuts so their paths stay readable.
		var pair := _cuts[index]
		var still := 3 - pair.x - pair.y
		var layout := _layouts[index]
		if not assist.is_empty() and layout[pair.x] == 0:
			# Keep the crown on top where the moving cards cross.
			pair = Vector2i(pair.y, pair.x)
		var beat: float = BEAT[difficulty]
		var slide := smoothstep(0.0, beat - 0.07, _elapsed - CUT - index * beat)
		var lift := sin(PI * slide)
		var crown_in_place: bool = not assist.is_empty() and layout[still] == 0
		if not crown_in_place:
			_draw_card(still, layout[still], _center(still), 0.0, 1.0)
		for layer in 2:
			var src: int = pair[layer]
			var pos := _center(src).lerp(_center(pair[1 - layer]), slide)
			var height := lift if layer == 0 else -lift
			_draw_card(src, layout[src], pos + Vector2(0, 22 * height), 0.055 * height, 1.0)
		if crown_in_place:
			_draw_card(still, layout[still], _center(still), 0.0, 1.0)
	draw_set_transform(Vector2.ZERO)


func _draw_card(slot: int, stamp: int, pos: Vector2, angle: float, flip: float) -> void:
	var width := maxf(0.025, absf(cos(PI * flip)))
	draw_set_transform(pos.round(), angle, Vector2(width, 1))
	draw_rect(Rect2(CARD.position + Vector2(3, 6), CARD.size), Trim.SHADOW)
	if done and (slot == correct or slot == _picked):
		draw_rect(CARD.grow(5), Trim.MINT if slot == correct else Trim.ROSE)
	Trim.wash(self, CARD, Color("#fff9e8"), Color("#ead8b4"))
	if width <= 0.14:
		return
	if flip < 0.5:
		_face(stamp)
		_stamp(stamp)
	else:
		_back()
		_stamp(stamp if _show_crown() else 2)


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
