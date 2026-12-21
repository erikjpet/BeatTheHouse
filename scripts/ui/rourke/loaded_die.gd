extends "res://scripts/ui/rourke/side_game.gd"
## Pick one of the two faces a quarter turn can bring to the front.

const Trim := preload("res://scripts/games/blackjack/back_room.gd")
const CENTER := Vector2(360, 169)
const TARGET := Vector2(360, 62)
const DURATION := 0.60
const INK := Color("#170f1d")
const JADE := Color("#78ffdb")
const CREAM := Color("#fff9dd")
const PIPS := [
	[], [4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8],
]

var correct: int = 0
var selected: int = -1
var done := false
var _rng := RngStream.new()
var _faces := [1, 6]
var _front := 3
var _still := false
var _clock := 0.0
var _elapsed := 0.0


func _init() -> void:
	size = Vector2(720, 240)
	clip_contents = true


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_elapsed = 0.0
	_pressed_target = -1
	done = false
	selected = -1
	correct = _rng.randi_range(0, 1)
	# Opposite faces add to seven. Neither can already face the player.
	var left := _rng.randi_range(1, 6)
	_faces = [left, 7 - left]
	for face in _rng.shuffled([1, 2, 3, 4, 5, 6]):
		if not _faces.has(face):
			_front = face
			break
	queue_redraw()


func prompt() -> String:
	if not done:
		return "Match the gold die!"
	if selected == correct:
		return "Both dice show %d!" % _faces[correct]
	return "You rolled %d. The gold die shows %d." % [_faces[selected], _faces[correct]]


func choices() -> Array[String]:
	if selected >= 0:
		return []
	return ["Left", "Right"]


func target_at(point: Vector2) -> int:
	if selected < 0 and Rect2(90, 110, 540, 116).has_point(point):
		return 0 if point.x < CENTER.x else 1
	return -1


func play(index: int) -> void:
	if paused or selected >= 0 or index not in [0, 1]:
		return
	selected = index
	if _still:
		advance(DURATION)
	else:
		changed.emit()
		queue_redraw()


func advance(delta: float) -> void:
	if paused or done:
		return
	if selected < 0 and _still:
		return
	_clock += delta
	queue_redraw()
	if selected >= 0:
		_elapsed += delta
		if _elapsed >= DURATION:
			done = true
			finished.emit(selected == correct)


func _draw() -> void:
	_felt()
	var gold := Color("#ffdf7d")
	Trim._pool(self, TARGET, Vector2(151, 62), Color(Trim.AMBER, 0.42))
	for side: int in [-1, 1]:
		var shine := TARGET + Vector2(66 * side, -13 * side)
		var radius := 5 + roundi(2 * sin(_clock * 3.7 + side))
		Trim.diamond(self, shine, Vector2(radius, 2), CREAM)
		Trim.diamond(self, shine, Vector2(2, radius + 4), CREAM)
	_face(TARGET, 43, _faces[correct], gold)
	for i in 2:
		var side := 2 * i - 1
		var point := Vector2(360 + side * 200, 166)
		var color := JADE
		if selected >= 0:
			if selected != i:
				color = Color("#93858a")
			elif done:
				color = Trim.GOLD if selected == correct else Trim.ROSE
		_preview(point, _faces[i], color)
		if selected < 0 or selected == i:
			if done:
				_verdict(Vector2(360 + side * 100, 167), color)
			else:
				_arrow(side, color)
	_roll()


func _felt() -> void:
	var frame := Rect2(0, 0, 720, 240)
	Trim.wash(self, frame, Trim.COPPER, Trim.CARVING)
	Trim.wash(self, frame.grow(-7), Color("#55162f"), Color("#231025"))
	Trim.rim(self, frame.grow(-5), Trim.BRASS)
	Trim._pool(self, Vector2(360, 120), Vector2(352, 113), Color("#b32c514f"))
	for side: int in [-1, 1]:
		var edge := 360 + side * 337
		for y in [24, 216]:
			Trim.diamond(self, Vector2(edge, y), Vector2(9, 11), Trim.BRASS)
			Trim.diamond(self, Vector2(edge, y), Vector2(6, 7), INK)
		for row in 3:
			var shift := row * 7
			draw_polyline([Vector2(edge, 40 + shift), Vector2(360 + side * (145 + shift), 40 + shift),
				Vector2(360 + side * (117 + shift), 68 + shift), Vector2(360 + side * 85, 68 + shift)],
				Trim.BRASS if row == 0 else Color(Trim.BRASS, 0.35), 1)
		for i in 3:
			var p := Vector2(360 + side * (166 + i * 19), 74)
			Trim.diamond(self, p, Vector2(5, 11 if i == 1 else 6), Trim.BRASS)
			Trim.diamond(self, p, Vector2(2, 4), Trim.CARVING)


func _arrow(side: int, color: Color) -> void:
	var push := 3 * sin(_clock * 3.4) if selected < 0 else 0.0
	var root := Vector2(360 + side * (62 + push), 173)
	var arc := PackedVector2Array()
	for i in 12:
		var t := i / 11.0
		arc.append(root + Vector2(side * 55 * t, -14 * sin(t * PI * 0.65)))
	var tip := arc[-1]
	draw_polyline(arc, INK, 12)
	draw_polyline(arc, color, 7)
	draw_colored_polygon([tip + Vector2(side * 21, 4), tip + Vector2(-side * 3, -15),
		tip + Vector2(-side * 7, 13)], color)


func _verdict(at: Vector2, tint: Color) -> void:
	if selected == correct:
		draw_polyline([at + Vector2(-18, 0), at + Vector2(-5, 13), at + Vector2(21, -15)], tint, 8)
	else:
		for side in [-1, 1]:
			var d := Vector2(14 * side, 14)
			draw_line(at - d, at + d, tint, 8)


func _roll() -> void:
	var t := clampf(_elapsed / DURATION, 0.0, 1.0)
	var tilt := smoothstep(0.0, 0.78, t)
	var hop := 9.0 * sin(PI * tilt) + 2.5 * sin(PI * smoothstep(0.78, 1.0, t))
	var p := CENTER - Vector2(0, roundf(hop))
	Trim._pool(self, CENTER + Vector2(0, 49), Vector2(92 - hop, 15), Color(INK, 0.9))
	if selected < 0 or done:
		_face(p, 46, _front if selected < 0 else _faces[selected], CREAM)
		return
	# Orthographic projection of a cube rotating around its vertical axis.
	# Both faces meet along the same moving edge, including the inset pips.
	var a := cos(tilt * PI * 0.5)
	var b := sin(tilt * PI * 0.5)
	var offset := Vector2((2 * selected - 1) * 46, 0)
	if a > 0.01:
		_face(p - offset * b, 46, _front, CREAM.darkened(0.38 * b), a)
	if b > 0.01:
		_face(p + offset * a, 46, _faces[selected], CREAM.darkened(0.38 * a), b)


# Chamfered edges catch a little light around the lacquer.
func _tile(half: float, top: Color, bottom: Color, y: float = 0.0) -> void:
	var inner := half - 7.0
	draw_polygon([
		Vector2(-inner, y - half), Vector2(inner, y - half),
		Vector2(half, y - inner), Vector2(half, y + inner),
		Vector2(inner, y + half), Vector2(-inner, y + half),
		Vector2(-half, y + inner), Vector2(-half, y - inner),
	], [top, top, top, bottom, bottom, bottom, bottom, top])


func _face(p: Vector2, half: float, count: int, color: Color, width := 1.0) -> void:
	draw_set_transform(p, 0, Vector2(width, 1))
	var edge := Color("#ae5626") if p == TARGET else color.lerp(Color("#704044"), 0.6)
	_tile(half + 1, INK, INK, 5)
	_tile(half, edge.lightened(0.18), edge, 4)
	_tile(half, color.lightened(0.69), edge.lightened(0.32))
	_tile(half - 3, color, color.lerp(edge, 0.32))
	_dots(count, half, INK, color)
	draw_set_transform(Vector2.ZERO, 0.0)


func _preview(p: Vector2, count: int, tint: Color) -> void:
	draw_set_transform(p, 0.0)
	_tile(39, INK, INK, 3)
	_tile(39, tint, tint.darkened(0.3))
	_tile(36, INK.lerp(tint, 0.22), INK.lerp(tint, 0.08))
	_dots(count, 39, tint, INK)
	draw_set_transform(Vector2.ZERO, 0.0)


func _dots(count: int, half: float, ink: Color, rim: Color) -> void:
	var radius := roundf(half * 0.18)
	for slot: int in PIPS[count]:
		var offset := Vector2(slot % 3 - 1, floorf(slot / 3.0) - 1)
		var p := (offset * half * 0.55).round()
		draw_circle(p + Vector2.DOWN, radius + 1, rim.lightened(0.35))
		draw_circle(p, radius, ink)
		if ink == INK:
			draw_circle(p + Vector2(-2, -3), 2.0, Color("#67505b"))
