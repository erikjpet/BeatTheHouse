extends "res://scripts/ui/rourke/side_game.gd"
## A numbered drop. Reach the matching Crew runner before the search.
## The escort owns the real pocket choice. This board only scores discretion.
signal sounded(index: int)

const Trim := preload("res://scripts/games/salon_trim.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const WINE := Color("#591932")
const AMBER := Color("#ffb343")
const JADE := Color("#53f7bf")
const LANES := ["Top", "Middle", "Bottom"]
const TOP := 1
const MIDDLE := 2
const BOTTOM := 4
const FORK := TOP | BOTTOM
const FLOOR := Rect2(96, 22, 464, 156)
const DESK_X := 566
const DESK_WIDTH := 147

var _rng := RngStream.new()
var _open: Array[int] = []
var _trail: Array[int] = []
var _tags: Array = []
var _runner := 0
var _passed_to := -1
var _cargo := ""
var _label := ""
var _result := ""
var _reduced := false
var _clock := 0.0
var _step_time := 0.0


func configure_seed(seed_value: int) -> void:
	_rng.configure(seed_value)


func set_parcel(item_id: String, label: String) -> void:
	_cargo = item_id
	_label = label


func start(high: bool, reduced: bool) -> void:
	# The player can change one lane per move, including the final pass.
	# Mirror a solvable route, with one or two forks to plan around.
	var near_lane := 0 if _rng.randi_range(0, 1) == 0 else 2
	var near := 1 << near_lane
	var far := FORK ^ near
	var cross := _rng.randi_range(0, 1) == 1
	_runner = 2 - near_lane if cross else near_lane
	if high:
		if cross:
			_open = [FORK, near, near | MIDDLE, FORK, FORK]
		else:
			_open = [FORK, far, far | MIDDLE, FORK, near]
	elif cross:
		_open = [FORK, near, near | MIDDLE]
	else:
		_open = [near | MIDDLE, FORK, FORK]
	_tags = _rng.shuffled([_rng.randi_range(11, 29), _rng.randi_range(31, 59), _rng.randi_range(61, 89)])
	# A middle runner can receive the parcel from either outside lane.
	if _rng.randi_range(0, 2) == 0:
		_runner = 1
	_trail = [1]
	_passed_to = -1
	_result = ""
	_reduced = reduced
	_clock = 0.0
	_step_time = 0.0
	queue_redraw()


func _at_desk() -> bool:
	return _trail.size() == _open.size() + 1


func prompt() -> String:
	if not _result.is_empty():
		return _result
	var cargo := "the note" if _cargo.is_empty() else _label
	if _at_desk():
		return "Give %s to the person wearing #%d." % [cargo, _tags[_runner]]
	return "Take %s to #%d. Avoid the squares marked X." % [cargo, _tags[_runner]]


func hint() -> String:
	if not _result.is_empty():
		return "The Crew has your item." if not _cargo.is_empty() else ""
	if _at_desk():
		return "Pick the person with the same number as your delivery."
	if _trail.size() == _open.size():
		return "Last move. Stay within one row of #%d." % _tags[_runner]
	return "Step %d of %d   ·   Pick a diamond one step to the right. You can move diagonally." % [_trail.size(), _open.size()]


func _reachable(lane: int) -> bool:
	return absi(lane - _trail.back()) <= 1


func _clear(column: int, lane: int) -> bool:
	return (_open[column - 1] & (1 << lane)) != 0


func choices() -> Array[String]:
	var labels: Array[String] = []
	if _result.is_empty() and not _trail.is_empty():
		for lane in 3:
			if _reachable(lane):
				if _at_desk():
					labels.append("Give to #%d" % _tags[lane])
				elif _clear(_trail.size(), lane):
					labels.append("Move to " + LANES[lane].to_lower())
				else:
					labels.append(LANES[lane] + "  ·  Camera")
	return labels


func is_hazard(index: int) -> bool:
	return not _at_desk() and not _clear(_trail.size(), index + maxi(0, _trail.back() - 1))


func play(index: int) -> void:
	if index < 0 or index >= choices().size():
		return
	var lane := index + maxi(0, _trail.back() - 1)
	_step_time = 0.0
	if _at_desk():
		_passed_to = lane
		_result = "Clean handoff. The Crew slips away." if lane == _runner else "Wrong runner. Rourke sees the exchange."
		sounded.emit(1)
	else:
		var column := _trail.size()
		_trail.append(lane)
		if not _clear(column, lane):
			_result = "Caught in the camera light."
		elif _at_desk():
			if not _reachable(_runner):
				_result = "Too far from runner #%d. Rourke sees the pass." % _tags[_runner]
		else:
			var escape := false
			for next_lane in 3:
				if _reachable(next_lane) and _clear(column + 1, next_lane):
					escape = true
			if not escape:
				_result = "Dead end. Every way forward is lit."
		sounded.emit(0)
	queue_redraw()
	if _result.is_empty():
		changed.emit()
	else:
		finished.emit(_passed_to == _runner)


func advance(delta: float) -> void:
	if not _reduced:
		_clock += delta
		_step_time += delta
		queue_redraw()


func _center(column: int, lane: int) -> Vector2:
	return Vector2(roundf(FLOOR.position.x + (column + 0.5) * FLOOR.size.x / (_open.size() + 1)), 48 + 52 * lane)


func _draw() -> void:
	if _trail.is_empty():
		return
	Trim.wash(self, Rect2(0, 0, 720, 200), Trim.INK, Color("#321321"))
	for y: int in [11, 189]:
		Trim.rim(self, Rect2(6, y - 6, 708, 12), Trim.BRASS)
		for x in range(16, 710, 16):
			Trim.diamond(self, Vector2(x, y), Vector2(6, 4), Trim.GOLD if x % 64 == 0 else WINE.lightened(0.18))
	var column := _trail.size() - 1
	var caught := not _result.is_empty() and _passed_to != _runner
	var width := FLOOR.size.x / (_open.size() + 1)
	_receipt()
	for lane in 3:
		for step in range(_open.size() + 1):
			var center := _center(step, lane)
			var tile := Rect2(center - Vector2(width / 2 - 2, 24), Vector2(width - 4, 48))
			var safe := step == 0 or _clear(step, lane)
			_carpet(tile, safe, step == 0)
			if step < column:
				draw_rect(tile, Trim.SHADOW)
			if step == column + 1 and _reachable(lane) and _result.is_empty():
				Trim.rim(self, tile.grow(-1), Trim.IVORY)
				var arrow := center - Vector2(width / 2 - 12, 0)
				draw_colored_polygon([arrow + Vector2(-3, -7), arrow + Vector2(5, 0), arrow + Vector2(-3, 7)], Trim.IVORY)
		_desk(lane)
	var player := _center(0, 1)
	var stride := 1.0 if _reduced or _passed_to >= 0 else smoothstep(0.0, 0.16, _step_time)
	for step in range(1, _trail.size()):
		var target := _center(step, _trail[step])
		if step == column:
			target = player.lerp(target, stride)
		draw_line(player, target, Trim.INK, 6)
		draw_line(player, target, JADE, 3)
		draw_circle(player, 5, Trim.INK)
		draw_circle(player, 3, Trim.IVORY)
		player = target
	var halo := Trim.ROSE if caught else JADE
	draw_circle(player, 21 + sin(_clock * 4), halo, false, 2)
	draw_circle(player, 19, Trim.INK)
	_figure(player.round(), false)
	var parcel := player + Vector2(14, 6)
	if _passed_to >= 0:
		var progress := 1.0 if _reduced else smoothstep(0.02, 0.56, _step_time)
		var end := Vector2(DESK_X + 18, _center(0, _passed_to).y + 5)
		parcel = parcel.lerp(end, progress) - Vector2(0, 13 * sin(PI * progress))
		if progress > 0.85 and not caught:
			Art._glint(self, end - Vector2(8, 10), 6, Trim.GOLD)
	_parcel(parcel.round(), 1.0)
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


func _receipt() -> void:
	var stub := Rect2(7, 24, 81, 152)
	Trim.docket(self, stub)
	_text("DROP", Vector2(47, 45), 15, WINE)
	_parcel(Vector2(47, 83), 2.2)
	draw_dashed_line(Vector2(14, 111), Vector2(81, 111), Trim.BRASS, 1, 4)
	_text("CREW", Vector2(47, 127), 13, WINE)
	_text("#%d" % _tags[_runner], Vector2(47, 153), 23, Trim.INK)


func _text(label: String, p: Vector2, points: int, ink: Color) -> void:
	var pos := p + Vector2(-40, (Display.get_ascent(points) - Display.get_descent(points)) * 0.5)
	draw_string(Display, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 80, points, ink)


func _parcel(p: Vector2, factor: float) -> void:
	if not _cargo.is_empty():
		Art._item(self, _cargo, p, 21 * factor)
		return
	var half := Vector2(11, 7) * factor
	var slip := Rect2(p - half, half * 2)
	draw_rect(slip.grow(2), Trim.INK)
	draw_rect(slip, Trim.IVORY)
	draw_polyline([slip.position, p + Vector2(0, factor * 2), Vector2(slip.end.x, slip.position.y)], Trim.BRASS, factor)
	draw_circle(p, 3 * factor, WINE)
	Trim.diamond(self, p, Vector2(1.5, 2) * factor, Trim.GOLD)


func _desk(lane: int) -> void:
	var center := Vector2(DESK_X + 34, _center(0, lane).y)
	var box := Rect2(DESK_X, center.y - 24, DESK_WIDTH, 48)
	var active := _at_desk() and _reachable(lane) and _result.is_empty()
	var selected := _passed_to == lane
	var paint := Color("#184a48") if active else Color("#253037")
	if selected:
		paint = Trim.FELT if _runner == lane else WINE
	Trim.wash(self, box, paint, paint.darkened(0.46))
	Trim.rim(self, box.grow(-2), Trim.IVORY if active or selected else Trim.BRASS)
	if active:
		var p := center - Vector2(23 - roundf(2 * sin(_clock * 5)), 0)
		draw_colored_polygon([p + Vector2(-3, -6), p + Vector2(4, 0), p + Vector2(-3, 6)], JADE)
	_figure(center, true)
	var badge := center + Vector2(69, 0)
	draw_rect(Rect2(badge - Vector2(34, 17), Vector2(68, 34)), Trim.INK)
	Trim.rim(self, Rect2(badge - Vector2(32, 15), Vector2(64, 30)), Trim.BRASS)
	_text("#%d" % _tags[lane], badge, 19, Trim.GOLD)


func _figure(p: Vector2, crew: bool) -> void:
	var facing := -1 if crew else 1
	var coat := Color("#95415b") if crew else JADE
	var trim := Trim.GOLD if crew else Trim.IVORY
	draw_rect(Rect2(p + Vector2(-11, -15), Vector2(24, 33)), Trim.SHADOW)
	draw_rect(Rect2(p + Vector2(-9, -15), Vector2(18, 30)), coat)
	draw_rect(Rect2(p + Vector2(-6, -11), Vector2(12, 22)), Trim.IVORY)
	for side: int in [-1, 1]:
		draw_rect(Rect2(p + Vector2(9 * facing - 4, side * 13 - 2), Vector2(8, 4)), trim)
	draw_rect(Rect2(p + Vector2(9 * facing - 3, -5), Vector2(6, 10)), Color("#d58a5b"))
	draw_circle(p, 10, Trim.INK)
	draw_circle(p, 8, coat.darkened(0.46))
	draw_rect(Rect2(p + Vector2(4 * facing - 1, -7), Vector2(3, 14)), trim)


func target_at(point: Vector2) -> int:
	if _trail.is_empty() or not _result.is_empty():
		return -1
	for lane in 3:
		if not _reachable(lane):
			continue
		var p := _center(_trail.size(), lane)
		var half := Vector2(FLOOR.size.x * 0.5 / (_open.size() + 1), 24)
		var hit := Rect2(p - half, 2 * half)
		if _at_desk():
			hit = Rect2(DESK_X, p.y - 24, DESK_WIDTH, 48)
		if hit.has_point(point):
			return lane - maxi(0, _trail.back() - 1)
	return -1
