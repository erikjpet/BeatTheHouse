extends "res://scripts/ui/rourke/side_game.gd"
## Each pair hides one bad chip. Swipe a route, tap the gold chips in any
## order, or choose a row in the outlined pair with the keyboard.
signal sounded(index: int)

const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const FIELD := Rect2(0, 0, 720, 240)
const FLIGHT := 0.30
const GOLD := Color("#ffbb27")
const TRAP := Color("#fa4257")

var rows: Array[int] = []
var hits := 0
var done := false
var won := false
var _grabbed: Array[float] = []
var _caught := -1
var _dragging := false
var _last := Vector2.ZERO
var _still := false
var _clock := 0.0
var _seed := 1
var _radius := 39.0


func _init() -> void:
	size = FIELD.size
	clip_contents = true


func configure_seed(value: int) -> void:
	_seed = value


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_dragging = false
	_caught = -1
	hits = 0
	done = false
	won = false
	# Guarantee a bend even in an easy sweep. Hard routes change rows
	# at least twice, with tighter spaces between the traps.
	var rng := RngStream.new()
	rng.configure(_seed)
	var columns := 3 + difficulty
	var turns := rng.pick_many(range(1, columns), rng.randi_range(2 if difficulty == 2 else 1, columns - 1))
	var row := rng.randi_range(0, 1)
	rows.clear()
	for i in columns:
		if i in turns:
			row = 1 - row
		rows.append(row)
	_radius = 39.0 - 2.0 * difficulty
	_grabbed.resize(columns)
	_grabbed.fill(-1.0)
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		return "Pocketed!" if won else "Red chip!"
	return "Gold only!"


func instruction() -> String:
	return "Swipe through the gold chips. Avoid red."


func choices() -> Array[String]:
	if done:
		return []
	return ["Top", "Bottom"]


func play(index: int) -> void:
	if paused or done or index not in [0, 1]:
		return
	_pick(_grabbed.find(-1.0), index)


func center(column: int, row: int) -> Vector2:
	return Vector2(21 + (column + 0.5) * 480 / rows.size(), 74 + 92 * row)


func _reach(column: int, row: int) -> float:
	return _radius + 6.0 if rows[column] == row else _radius - 7.0


func target_at(point: Vector2) -> int:
	if not done:
		for i in rows.size():
			for row in 2:
				if _grabbed[i] < 0 and point.distance_to(center(i, row)) <= _reach(i, row):
					return row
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
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if target_at(event.position) >= 0 else CURSOR_ARROW
		if _dragging:
			accept_event()
			_sweep(event.position)


func _sweep(point: Vector2) -> void:
	# A flick can cross several chips in a single motion event. Resolve
	# them in travel order, including flicks from right to left.
	var crossed: Array[Vector2i] = []
	for i in rows.size():
		if _grabbed[i] >= 0:
			continue
		for row in 2:
			var p := center(i, row)
			var nearest := point if point == _last else Geometry2D.get_closest_point_to_segment(p, _last, point)
			if nearest.distance_to(p) <= _reach(i, row):
				crossed.append(Vector2i(i, row))
	crossed.sort_custom(func(a: Vector2i, b: Vector2i):
		return _last.distance_squared_to(center(a.x, a.y)) < _last.distance_squared_to(center(b.x, b.y)))
	for chip in crossed:
		_pick(chip.x, chip.y)
	_last = point


func _pick(i: int, row: int) -> void:
	if done or i < 0 or _grabbed[i] >= 0:
		return
	if row != rows[i]:
		_caught = i
	else:
		_grabbed[i] = _clock
		hits += 1
	queue_redraw()
	if _caught >= 0 or hits == rows.size():
		done = true
		won = _caught < 0
		_dragging = false
		finished.emit(won)
	else:
		sounded.emit(0)


func advance(delta: float) -> void:
	if not paused and not _still:
		_clock += delta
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
	if not assist.is_empty() and not done:
		# Leave the chip faces and the checks on cleared spots unobscured.
		for i in range(1, rows.size()):
			var prev := center(i - 1, rows[i - 1])
			var next := center(i, rows[i])
			var inset := prev.direction_to(next) * (_radius - 4)
			draw_line(prev + inset, next - inset, Color(GOLD, 0.32), 13, true)
			draw_line(prev + inset, next - inset, GOLD, 5, true)
	var active := _grabbed.find(-1.0)
	for i in rows.size():
		var p := center(i, rows[i])
		if not done and i == active:
			var frame := Rect2(p.x - 45, 29, 90, 182)
			draw_rect(frame, Color(Table.MINT, 0.10))
			Table.rim(self, frame, Table.MINT)
		_trap(center(i, 1 - rows[i]), i)
		if _grabbed[i] < 0:
			var glare := pow(maxf(0, cos(_clock * 4 - i * 1.3)), 8)
			Room._pool(self, p, Vector2(62, 62), Color(GOLD, 0.28 + glare * 0.25))
			_chip(p, _radius)
			var spark := p - Vector2(0.62, 0.62) * _radius
			var span := 7 + 9 * glare
			Table.diamond(self, spark, Vector2(3, span), Table.IVORY)
			Table.diamond(self, spark, Vector2(span, 3), Table.IVORY)
		else:
			draw_circle(p, _radius - 5, Table.ETCH, false, 2)
			draw_polyline([p + Vector2(-14, 0), p + Vector2(-4, 10), p + Vector2(15, -11)], Table.MINT, 5, true)
	for i in rows.size():
		if _grabbed[i] >= 0 and not _still and _clock - _grabbed[i] < FLIGHT:
			var t := (_clock - _grabbed[i]) / FLIGHT
			var p := center(i, rows[i]).lerp(_landing(i), smoothstep(0, 1, t))
			p.y -= (43 - i * 4) * sin(t * PI)
			_chip(p, lerpf(_radius, 19, t) + 4 * sin(t * TAU))


func _trap(p: Vector2, i: int) -> void:
	var ink := TRAP if _grabbed[i] < 0 else Color("#63585f")
	var radius := _radius - 7
	if _caught == i:
		Room._pool(self, p, Vector2(90, 90), TRAP)
		draw_circle(p, radius + 6, Table.IVORY, false, 3)
	draw_circle(p + Vector2(0, 3), radius + 2, Table.INK)
	draw_circle(p, radius, ink)
	draw_circle(p, radius - 5, Color("#311524"))
	for side in [-1, 1]:
		var v := Vector2(1, side) * (radius * 0.42)
		draw_line(p - v, p + v, Table.IVORY if _caught == i else ink, 7, true)


func _chip(p: Vector2, radius: float) -> void:
	draw_circle(p + Vector2(0, 4), radius + 2, Table.INK)
	Table.chip(self, p, 1, radius, GOLD, false)
	draw_arc(p, radius - 1, PI + 0.05, TAU - 0.75, 23, Table.IVORY, 2, true)


func surface_label_centered_plain(_text: String, box: Rect2, _points: int, color: Color) -> void:
	Table.diamond(self, box.get_center(), Vector2(0.22, 0.32) * box.size.x, color)


func _landing(i: int) -> Vector2:
	return Vector2(556 + 100.0 * i / (rows.size() - 1), 108 - 6 * (i % 2))


func _pocket() -> void:
	var edge := PackedVector2Array([Vector2(533, 119), Vector2(538, 175), Vector2(606, 200), Vector2(674, 175), Vector2(679, 119)])
	draw_rect(Rect2(533, 93, 146, 32), Table.INK)
	draw_line(Vector2(533, 93), Vector2(679, 93), Table.BRASS, 3)
	for i in rows.size():
		if _grabbed[i] >= 0 and (_still or _clock - _grabbed[i] >= FLIGHT):
			_chip(_landing(i), 19)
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
