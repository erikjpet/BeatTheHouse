extends "res://scripts/ui/rourke/side_game.gd"
## The map is fixed for the whole walk. Only a player's step advances it.


const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const WINE := Color("#591932")
const AMBER := Color("#ffb343")
const JADE := Color("#53f7bf")
const LANES := ["Top", "Middle", "Bottom"]
const TOP := 1
const MIDDLE := 2
const BOTTOM := 4
const FORK := TOP | BOTTOM

var _seed := 0
var _open: Array[int] = []
var _trail: Array[int] = []
var _result := ""
var _reduced := false
var _clock := 0.0
var _step_time := 0.0


func _init() -> void:
	size = Vector2(720, 200)
	clip_contents = true


func configure_seed(seed_value: int) -> void:
	_seed = seed_value


func start(high: bool, reduced: bool) -> void:
	# Each bit marks a clear lane. At a fork the middle is watched, so
	# crossing from one outside lane to the other takes two columns.
	var side := TOP if (_seed & 1) == 0 else BOTTOM
	var other := FORK ^ side
	if high:
		if (_seed & 2) == 0:
			_open = [FORK, FORK, side, side | MIDDLE, other, MIDDLE]
		else:
			_open = [FORK, side, side | MIDDLE, FORK, other, MIDDLE]
	else:
		_open = [FORK, side, side | MIDDLE, MIDDLE]
	_trail = [1]
	_result = ""
	_reduced = reduced
	_clock = 0.0
	_step_time = 0.0
	queue_redraw()
	changed.emit()


func prompt() -> String:
	return "Reach the door. Avoid lit tiles and dead ends."


func hint() -> String:
	if not _result.is_empty() or _trail.is_empty():
		return _result
	return "Step %d/%d   ·   Go straight or diagonally right." % [_trail.size(), _open.size()]


func _reachable(lane: int) -> bool:
	return absi(lane - _trail.back()) <= 1


func _clear(column: int, lane: int) -> bool:
	return (_open[column - 1] & (1 << lane)) != 0


func choices() -> Array[String]:
	var labels: Array[String] = []
	if _result.is_empty() and not _trail.is_empty():
		for lane in range(3):
			if _reachable(lane):
				labels.append(LANES[lane] + ("" if _clear(_trail.size(), lane) else " · LIT"))
	return labels


func play(index: int) -> void:
	if index < 0 or index >= choices().size():
		return
	var lane := index + maxi(0, _trail.back() - 1)
	var column := _trail.size()
	_trail.append(lane)
	_step_time = 0.0
	var won := _clear(column, lane) and column == _open.size()
	if not _clear(column, lane):
		_result = "Caught in the camera light."
	elif won:
		_result = "Through the door. The cameras missed you."
	else:
		var escape := false
		for next_lane in range(3):
			if _reachable(next_lane) and _clear(column + 1, next_lane):
				escape = true
		if not escape:
			_result = "Dead end. Every way forward is lit."
	queue_redraw()
	changed.emit()
	if not _result.is_empty():
		finished.emit(won)


func advance(delta: float) -> void:
	if not _reduced and is_visible_in_tree() and not _trail.is_empty():
		_clock += delta
		_step_time += delta
		queue_redraw()


func _center(column: int, lane: int) -> Vector2:
	return Vector2(roundf(76 + (column + 0.5) * 546 / (_open.size() + 1)), 48 + 52 * lane)


func _draw() -> void:
	if _trail.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(720, 200))
	Trim.wash(self, Rect2(0, 0, 720, 200), Trim.INK, Color("#321321"))
	for y: int in [11, 189]:
		Trim.rim(self, Rect2(6, y - 6, 708, 12), Trim.BRASS)
		for x in range(16, 710, 16):
			Trim.diamond(self, Vector2(x, y), Vector2(6, 4), Trim.GOLD if x % 64 == 0 else WINE.lightened(0.18))
	var column := _trail.size() - 1
	var won := column == _open.size() and _clear(column, _trail.back())
	var caught := not _result.is_empty() and not won
	var width := 546.0 / (_open.size() + 1)
	for lane in range(3):
		var y := _center(0, lane).y
		var tint := JADE if lane == _trail.back() else Trim.IVORY
		draw_string(Display, Vector2(3, y + 5), LANES[lane].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 72, 13, tint)
		for step in range(_open.size() + 1):
			var center := _center(step, lane)
			var tile := Rect2(center - Vector2(width / 2 - 2, 24), Vector2(width - 4, 48))
			var safe := step == 0 or _clear(step, lane)
			_carpet(tile, safe, step == 0)
			if step < column:
				draw_rect(tile, Trim.SHADOW)
			if step == column + 1 and _reachable(lane) and _result.is_empty():
				Trim.rim(self, tile.grow(-1), Trim.IVORY)
				# Point at each tile offered by the controls below the map.
				var arrow := center - Vector2(width / 2 - 12, 0)
				draw_colored_polygon([arrow + Vector2(-3, -7), arrow + Vector2(5, 0), arrow + Vector2(-3, 7)], Trim.IVORY)
	_gate(won)
	var player := _center(0, 1)
	var stride := 1.0 if _reduced else smoothstep(0.0, 0.16, _step_time)
	for step in range(1, _trail.size()):
		var target := _center(step, _trail[step])
		if step == column:
			target = player.lerp(target, stride)
		draw_line(player, target, Trim.INK, 6)
		draw_line(player, target, JADE, 3)
		draw_circle(player, 5, Trim.INK)
		draw_circle(player, 3, Trim.IVORY)
		player = target
	if won:
		player = player.lerp(Vector2(670, 100), 1.0 if _reduced else smoothstep(0.17, 0.57, _step_time))
	var halo := Trim.ROSE if caught else JADE
	draw_circle(player, 21 + sin(_clock * 4), halo, false, 2)
	draw_circle(player, 19, Trim.INK)
	_figure(player.round(), false)
	if caught:
		draw_rect(Rect2(2, 2, 716, 196), Trim.ROSE, false, 4)


func _carpet(tile: Rect2, safe: bool, start_column: bool) -> void:
	var p := tile.get_center()
	var half := tile.size.x / 2
	draw_rect(tile, WINE)
	draw_rect(tile.grow(-2), Color("#913850"), false, 1)
	Trim.diamond(self, p, Vector2(half - 3, 22), Color("#933452"))
	Trim.diamond(self, p, Vector2(half - 8, 18), Color("#471327"))
	for side: int in [-1, 1]:
		Trim.diamond(self, p + Vector2(side * (half - 10), 14), Vector2(4, 3), Trim.BRASS)
		Trim.diamond(self, p + Vector2(side * (half - 10), -14), Vector2(4, 3), Trim.BRASS)
	if start_column:
		return
	if safe:
		Trim.diamond(self, p, Vector2(20, 15), Trim.MINT)
		Trim.diamond(self, p, Vector2(17, 12), Trim.FELT)
		Trim.diamond(self, p, Vector2(7, 6), JADE)
		return
	# The cone stays within its own tile. The cross remains legible without color.
	var beam := Vector2(half - 3, 21)
	draw_colored_polygon([p + Vector2(-3, -16), p + Vector2(3, -16), p + beam, p + Vector2(-beam.x, beam.y)], Color(AMBER, 0.68))
	draw_rect(Rect2(p + Vector2(-11, -22), Vector2(22, 9)), Trim.INK)
	draw_rect(Rect2(p + Vector2(-9, -21), Vector2(18, 3)), Trim.BRASS)
	draw_circle(p + Vector2(0, -15), 5, Trim.INK)
	draw_circle(p + Vector2(0, -15), 3, AMBER.lerp(Trim.IVORY, 0.5 + 0.5 * sin(_clock * 4)))
	for side: int in [-1, 1]:
		var diagonal := Vector2(8, side * 8)
		draw_line(p + Vector2(0, 7) - diagonal, p + Vector2(0, 7) + diagonal, Trim.INK, 5)


func _gate(open: bool) -> void:
	var frame := Rect2(633, 65, 78, 70)
	Trim.wash(self, frame, Trim.GOLD, Trim.BRASS)
	draw_rect(frame.grow(-4), Trim.INK)
	draw_rect(frame.grow(-8), Trim.IVORY if open else WINE)
	for side: int in [-1, 1]:
		var panel := Rect2(672 + side * 15 - 12, 76, 24, 48)
		if not open:
			Trim.rim(self, panel, Trim.BRASS)
			Trim.diamond(self, panel.get_center(), Vector2(7, 17), Trim.BRASS)
			draw_circle(Vector2(672 + side * 6, 100), 3, Trim.GOLD)
		_figure(Vector2(670, 100 + side * 58), true)


func _figure(p: Vector2, guard: bool) -> void:
	# Overhead shoulders, collar and hat. The guards face the arriving player.
	var coat := Color("#49536f") if guard else JADE
	var facing := -1 if guard else 1
	draw_rect(Rect2(p + Vector2(-11, -15), Vector2(24, 33)), Trim.SHADOW)
	draw_rect(Rect2(p + Vector2(-9, -15), Vector2(18, 30)), coat)
	draw_rect(Rect2(p + Vector2(-6, -11), Vector2(12, 22)), Trim.IVORY)
	for side: int in [-1, 1]:
		draw_rect(Rect2(p + Vector2(9 * facing - 4, side * 13 - 2), Vector2(8, 4)), Trim.GOLD)
	draw_rect(Rect2(p + Vector2(9 * facing - 3, -5), Vector2(6, 10)), Color("#d58a5b"))
	draw_circle(p, 10, Trim.INK)
	draw_circle(p, 8, coat.darkened(0.46))
	draw_rect(Rect2(p + Vector2(4 * facing - 1, -7), Vector2(3, 14)), Trim.GOLD if guard else Trim.IVORY)


func target_at(point: Vector2) -> int:
	if _trail.is_empty() or not _result.is_empty():
		return -1
	var half := Vector2(273.0 / (_open.size() + 1), 25)
	for lane in 3:
		if _reachable(lane) and Rect2(_center(_trail.size(), lane) - half, 2 * half).has_point(point):
			return lane - maxi(0, _trail.back() - 1)
	return -1
