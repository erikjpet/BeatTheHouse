extends "res://scripts/ui/rourke/side_game.gd"
## Flick the ivory die toward either preview or tap that face directly.

enum Rule { MATCH, HIGHER, LOWER }
const Trim := preload("res://scripts/games/blackjack/back_room.gd")
const CENTER := Vector2(360, 169)
const TARGET := Vector2(360, 62)
const GRIP := Rect2(305, 111, 110, 116)
const FLICK := 27.0
const DURATION := 0.36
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
var _target := 0
var _roll_index := 0
var _rules: Array = []
var _sides: Array = []
var _still := false
var _clock := 0.0
var _elapsed := 0.0
var _gripped := false
var _anchor := 0.0
var _drag := 0.0


func _init() -> void:
	size = Vector2(720, 240)
	clip_contents = true


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	_still = reduced
	done = false
	_roll_index = 0
	_front = 0
	_target = 0
	# A run of rolls always needs both sides. The third roll can repeat
	# either side, at any point in the sequence.
	match difficulty:
		0:
			_rules = [Rule.MATCH]
			_sides = [_rng.randi_range(0, 1)]
		1:
			_rules = [Rule.MATCH, _rng.pick([Rule.HIGHER, Rule.LOWER])]
			_sides = _rng.shuffled([0, 1])
		_:
			_rules = _rng.shuffled([Rule.MATCH, Rule.HIGHER, Rule.LOWER])
			_sides = _rng.shuffled([0, 1, _rng.randi_range(0, 1)])
	_next_roll()


func _next_roll() -> void:
	_clock = 0.0
	_elapsed = 0.0
	_drop_grip()
	selected = -1
	correct = _sides[_roll_index]
	# Opposite faces add to seven. A comparison needs room between them
	# for the gold die. Keep the previous roll showing on the front.
	var rule: int = _rules[_roll_index]
	var pairs := [1, 2, 3] if rule == Rule.MATCH else [1, 2]
	pairs.erase(mini(_front, 7 - _front))
	var low: int = _rng.pick(pairs)
	var high := 7 - low
	var targets := [low, high] if rule == Rule.MATCH else range(low + 1, high)
	targets.erase(_target)
	_target = _rng.pick(targets)
	match rule:
		Rule.MATCH: _faces[correct] = _target
		Rule.HIGHER: _faces[correct] = high
		Rule.LOWER: _faces[correct] = low
	_faces[1 - correct] = 7 - _faces[correct]
	if _front == 0:
		_front = _rng.pick([1, 2, 3, 4, 5, 6].filter(func(face): return face not in _faces))
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		return "Perfect roll!" if selected == correct else "Wrong face!"
	var cue: String = ["Match the gold die!", "Roll higher!", "Roll lower!"][_rules[_roll_index]]
	if _rules.size() > 1:
		cue += "   %d/%d" % [_roll_index + 1, _rules.size()]
	return cue


func choices() -> Array[String]:
	if selected >= 0:
		return []
	return ["Left", "Right"]


func instruction() -> String:
	return "Flick the white die toward a face, or tap the face."


func target_at(point: Vector2) -> int:
	if selected < 0 and Rect2(90, 110, 540, 116).has_point(point) and not GRIP.has_point(point):
		return 0 if point.x < CENTER.x else 1
	return -1


func _drop_grip() -> void:
	_gripped = false
	_pressed_target = -1
	_drag = 0.0
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or selected >= 0:
		return
	if paused:
		_drop_grip()
		return
	if event is InputEventMouseMotion or (event is InputEventScreenDrag and event.index == 0):
		if event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_drop_grip()
		if _gripped:
			_drag = event.position.x - _anchor
			queue_redraw()
			accept_event()
		elif GRIP.has_point(event.position):
			mouse_default_cursor_shape = CURSOR_DRAG
		else:
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if target_at(event.position) >= 0 else CURSOR_ARROW
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.index == 0):
		accept_event()
		if event.canceled:
			_drop_grip()
		elif event.pressed:
			_anchor = event.position.x
			_gripped = GRIP.has_point(event.position)
			_pressed_target = target_at(event.position)
			queue_redraw()
		else:
			var face := target_at(event.position)
			if _gripped:
				_drag = event.position.x - _anchor
				if absf(_drag) >= FLICK:
					play(1 if _drag > 0 else 0)
					return
			elif face >= 0 and face == _pressed_target:
				play(face)
				return
			_drop_grip()


func play(index: int) -> void:
	if paused or selected >= 0 or index not in [0, 1]:
		return
	selected = index
	sounded.emit(Sound.ROLL)
	_gripped = false
	_pressed_target = -1
	mouse_default_cursor_shape = CURSOR_ARROW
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
			if selected != correct or _roll_index + 1 == _rules.size():
				done = true
				finished.emit(selected == correct)
			else:
				_front = _faces[selected]
				_roll_index += 1
				sounded.emit(Sound.NEXT_DIE)
				_next_roll()


func _draw() -> void:
	if _rules.is_empty():
		return
	_felt()
	Trim._pool(self, TARGET, Vector2(151, 62), Color(Trim.AMBER, 0.42))
	for side: int in [-1, 1]:
		_rule_sign(TARGET + Vector2(76 * side, 0))
	_face(TARGET, 43, _target, Color("#ffdf7d"))
	var landed := selected >= 0 and _elapsed >= DURATION * 0.72
	for i in 2:
		var side := 2 * i - 1
		var point := Vector2(360 + side * 200, 166)
		var color := JADE
		if selected >= 0:
			if selected != i:
				color = Color("#93858a")
			elif landed:
				color = Trim.GOLD if selected == correct else Trim.ROSE
		var aimed := _pressed_target == i or (_gripped and _drag * side >= FLICK)
		if aimed:
			draw_circle(point, 49, CREAM, false, 3, true)
		if not assist.is_empty() and selected < 0 and i == correct:
			draw_circle(point, 56, Color(Trim.GOLD, 0.32), false, 11, true)
			draw_circle(point, 56, Trim.GOLD, false, 4, true)
		_preview(point, _faces[i], color)
		if selected < 0 or selected == i:
			if landed:
				_verdict(Vector2(360 + side * 100, 167), color)
			else:
				_arrow(side, color)
	_roll()


func _rule_sign(at: Vector2) -> void:
	var rule: int = _rules[_roll_index]
	var pulse := 2 * sin(_clock * 11)
	if rule == Rule.MATCH:
		for y: int in [-7, 7]:
			var center := at + Vector2(0, y)
			var length := Vector2(14 + pulse, 0)
			draw_line(center - length, center + length, Trim.GOLD, 6)
		return
	var dir := -1 if rule == Rule.HIGHER else 1
	var tint := JADE if rule == Rule.HIGHER else Trim.ROSE
	var tip := at + Vector2(0, (19 + pulse) * dir)
	draw_line(at - Vector2(0, 18 * dir), at + Vector2(0, 7 * dir), tint, 9)
	draw_colored_polygon([tip, tip + Vector2(-17, -17 * dir), tip + Vector2(17, -17 * dir)], tint)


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
	var side := selected if selected >= 0 else int(_drag > 0)
	var pull := 0.0 if _still else clampf(_drag * (2 * side - 1) / 145.0, 0.0, 0.68)
	var tilt := lerpf(pull, 1.0, smoothstep(0.0, 0.78, t))
	var hop := 9.0 * sin(PI * tilt) + 2.5 * sin(PI * smoothstep(0.78, 1.0, t))
	var p := CENTER + Vector2(roundf((2 * side - 1) * 36 * sin(PI * tilt)), -roundf(hop))
	Trim._pool(self, Vector2(p.x, CENTER.y + 49), Vector2(92 - hop, 15), Color(INK, 0.9))
	if (selected < 0 and pull == 0.0) or done:
		_face(p, 46, _front if selected < 0 else _faces[selected], CREAM)
		return
	# Orthographic projection of a cube rotating around its vertical axis.
	# Both faces meet along the same moving edge, including the inset pips.
	var a := cos(tilt * PI * 0.5)
	var b := sin(tilt * PI * 0.5)
	var offset := Vector2((1 - 2 * side) * 46, 0)
	if a > 0.01:
		_face(p - offset * b, 46, _front, CREAM.darkened(0.38 * b), a)
	if b > 0.01:
		_face(p + offset * a, 46, _faces[side], CREAM.darkened(0.38 * a), b)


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
