extends "res://scripts/ui/rourke/side_game.gd"
## A swipe, three taps, or three presses of Grab all pocket the same chips.
signal sounded(index: int)

const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const CHIPS := [Vector2(110, 120), Vector2(255, 120), Vector2(400, 120)]
const REACH := 60.0
const LIMIT := 5.0
const FLIGHT := 0.42
const GOLD := Color("#ffbb27")

var hits := 0
var done := false
var won := false
var remaining := LIMIT
var _grabbed: Array[float] = [-1.0, -1.0, -1.0]
var _dragging := false
var _last := Vector2.ZERO
var _still := false
var _clock := 0.0
var _shine := 0.0


func _init() -> void:
	size = FIELD.size
	clip_contents = true


func configure_seed(value: int) -> void:
	_shine = posmod(value, 100) * 0.01


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_grabbed.fill(-1.0)
	_dragging = false
	remaining = LIMIT
	hits = 0
	done = false
	won = false
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		return "All three pocketed!" if won else "Too slow!"
	return "Sweep the chips!"


func choices() -> Array[String]:
	if done:
		return []
	return ["Grab"]


func play(index: int) -> void:
	if not paused and not done and index == 0:
		_grab(_grabbed.find(-1.0))


func target_at(point: Vector2) -> int:
	for i in CHIPS.size():
		if not done and _grabbed[i] < 0 and point.distance_to(CHIPS[i]) <= REACH:
			return 0
	return -1


func _gui_input(event: InputEvent) -> void:
	if paused or done:
		_dragging = false
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.index == 0):
		accept_event()
		if event.pressed:
			_last = event.position
			_dragging = true
		if _dragging and not event.canceled:
			_sweep(event.position)
		_dragging = event.pressed and not event.canceled and not done
	elif event is InputEventMouseMotion or (event is InputEventScreenDrag and event.index == 0):
		if event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_dragging = false
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if target_at(event.position) == 0 else CURSOR_ARROW
		if _dragging:
			accept_event()
			_sweep(event.position)


func _sweep(point: Vector2) -> void:
	# A quick flick can cross the entire row between two input events.
	for i in CHIPS.size():
		if _grabbed[i] >= 0:
			continue
		var nearest := point if point == _last else Geometry2D.get_closest_point_to_segment(CHIPS[i], _last, point)
		if nearest.distance_to(CHIPS[i]) <= REACH:
			_grab(i)
	_last = point


func _grab(i: int) -> void:
	_grabbed[i] = _clock
	hits += 1
	queue_redraw()
	if hits == CHIPS.size():
		_finish(true)
	else:
		sounded.emit(0)


func _finish(success: bool) -> void:
	done = true
	won = success
	_dragging = false
	queue_redraw()
	finished.emit(won)


func advance(delta: float) -> void:
	if paused or _still:
		return
	_clock += delta
	if hits > 0 and not done:
		remaining = maxf(0.0, remaining - delta)
		if remaining == 0:
			_finish(false)
	queue_redraw()


func _draw() -> void:
	Table.wash(self, FIELD, Color("#07362f"), Table.INK)
	Room._pool(self, Vector2(313, 124), Vector2(484, 211), Color("#209461ad"))
	for y in [0, 224]:
		Table._wood(self, FIELD, y, 16)
		for i in 16:
			Table.diamond(self, Vector2(22 + 45 * i, y + 8), Vector2(5, 3), Table.GOLD)
	for y in [21, 219]:
		draw_polyline(Table.rail_path(FIELD, y, 9 if y == 21 else -9, 28), Table.ETCH, 1.5)
	_pocket()
	for i in CHIPS.size():
		var center: Vector2 = CHIPS[i]
		var glare := pow(maxf(0, cos((_clock + _shine) * 4 - i * 1.3)), 8)
		for k in (4 if i == 2 else 2):
			var p := center + Vector2(63 + 17 * k, 0)
			var arrow := [p + Vector2(-5, -10), p + Vector2(4, 0), p + Vector2(-5, 10)]
			draw_polyline(arrow, Table.MINT.lerp(Table.IVORY, glare), 5, true)
		if _grabbed[i] < 0:
			Room._pool(self, center, Vector2(86, 86), Color(GOLD, 0.32 + glare * 0.26))
			_chip(center, 48)
			var spark := center - Vector2(29, 33)
			var span := 7 + 10 * glare
			Table.diamond(self, spark, Vector2(3, span), Table.IVORY)
			Table.diamond(self, spark, Vector2(span, 3), Table.IVORY)
		else:
			draw_circle(center, 45, Table.ETCH, false, 2)
			draw_polyline([center + Vector2(-14, 0), center + Vector2(-4, 10), center + Vector2(15, -11)], Table.MINT, 5, true)
	if hits > 0 and not done and not _still:
		_countdown()
	for i in CHIPS.size():
		if _grabbed[i] >= 0 and not _still and _clock - _grabbed[i] < FLIGHT:
			var t := (_clock - _grabbed[i]) / FLIGHT
			var p: Vector2 = CHIPS[i].lerp(_landing(i), smoothstep(0, 1, t))
			p.y -= (48 - i * 6) * sin(t * PI)
			_chip(p, 48 + 9 * sin(t * TAU) - 25 * t)


func _chip(center: Vector2, radius: float) -> void:
	draw_circle(center + Vector2(0, 4), radius + 2, Table.INK)
	Table.chip(self, center, 1, radius, GOLD, false)
	draw_arc(center, radius - 1, PI + 0.05, TAU - 0.75, 23, Table.IVORY, 2, true)


func surface_label_centered_plain(text: String, box: Rect2, _points: int, color: Color) -> void:
	var points := roundi(box.size.x * 0.57)
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)


func _landing(i: int) -> Vector2:
	return Vector2(568 + 38 * i, 109 - (8 if i == 1 else 0))


func _pocket() -> void:
	var edge := PackedVector2Array([Vector2(533, 119), Vector2(538, 175), Vector2(606, 200), Vector2(674, 175), Vector2(679, 119)])
	draw_rect(Rect2(533, 93, 146, 32), Table.INK)
	draw_line(Vector2(533, 93), Vector2(679, 93), Table.BRASS, 3)
	for i in CHIPS.size():
		if _grabbed[i] >= 0 and (_still or _clock - _grabbed[i] >= FLIGHT):
			_chip(_landing(i), 23)
	draw_polygon(edge, [Color("#375783"), Color("#1d3553"), Table.INK, Color("#1d3553"), Color("#375783")])
	draw_polyline(edge, Table.INK, 5, true)
	for i in edge.size() - 1:
		var inset := Vector2(606, 125)
		draw_dashed_line(edge[i].lerp(inset, 0.1), edge[i + 1].lerp(inset, 0.1), Table.GOLD, 1.5, 5)
	Table.wash(self, Rect2(530, 116, 152, 14), Color("#6484a8"), Color("#23374e"))
	for x in [539, 673]:
		draw_circle(Vector2(x, 123), 3, Table.GOLD)
	Table.diamond(self, Vector2(606, 157), Vector2(14, 19), Table.GOLD)
	Table.diamond(self, Vector2(606, 157), Vector2(10, 15), Table.INK)


func _countdown() -> void:
	var p := Vector2(255, 197)
	var ink := Table.ROSE if remaining <= 2 else Table.MINT
	draw_circle(p, 21, Table.INK)
	draw_arc(p, 18, -PI / 2, TAU * remaining / LIMIT - PI / 2, 48, ink, 4, true)
	draw_string(Display, p + Vector2(-18, 7), str(ceili(remaining)), HORIZONTAL_ALIGNMENT_CENTER, 36, 20, Table.IVORY)
