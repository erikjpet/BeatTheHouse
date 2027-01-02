extends Control
## One command above the board. Five diamonds keep the place in the deal.
const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const CHIP_BOUNCE := 0.3
const ROUNDS := GrandCasinoShowdownModel.ROUNDS
const PLAYER := Color("#65f0cb")
const HOUSE := Color("#ff8a95")
const LEVELS := ["EASY", "FAST", "WILD"]
const TINTS := [PLAYER, Trim.GOLD, HOUSE]

var endless := false
var command := Label.new()
var current := -1
var player := 0
var rourke := 0
var points := 0
var meter := 1.0
var _level := 0
var _boost := ""
var _boost_size := 17
var _detail_size := 18
var _clock := 0.0
var _still := false
var _scoreboard := Node2D.new()


func _init() -> void:
	custom_minimum_size.y = 124
	mouse_filter = MOUSE_FILTER_IGNORE
	command.mouse_filter = MOUSE_FILTER_IGNORE
	command.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	command.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	command.add_theme_font_override("font", Display)
	command.add_theme_color_override("font_shadow_color", Trim.INK)
	command.add_theme_constant_override("shadow_offset_y", 3)
	command.add_theme_color_override("font_outline_color", Trim.INK)
	command.add_theme_constant_override("outline_size", 2)
	_scoreboard.show_behind_parent = true
	_scoreboard.draw.connect(_draw_scoreboard)
	add_child(_scoreboard)
	resized.connect(_scoreboard.queue_redraw)
	add_child(command)
	resized.connect(_animate)


func show_command(text: String, font_size: int, index: int, total_player: int, total_house: int,
		score: int, reduced: bool, difficulty: int, boost: String) -> void:
	if index != current or (points != 0 and score == 0):
		meter = 1.0
	if index != current or score != points or command.text != text:
		_clock = 0.0
	current = index
	player = total_player
	rourke = total_house
	points = score
	_still = reduced
	_level = difficulty
	_boost = boost
	_detail_size = clampi(roundi(font_size * 0.44), 17, 21)
	_boost_size = _fit(boost, _detail_size, 155)
	command.add_theme_font_size_override("font_size", _fit(text, mini(53, font_size + 7), 445))
	command.add_theme_color_override("font_color", PLAYER if points > 0 else HOUSE if points < 0 else Trim.IVORY)
	command.text = text
	command.accessibility_name = "%s  %s. %d of %d. You +%d. Rourke +%d. %s" % [
		text, LEVELS[_level], current + 1, ROUNDS, player, rourke, boost]
	if endless:
		command.accessibility_name = "%s  %s. Streak %d. Best %d." % [text, LEVELS[_level], player, rourke]
	command.size = Vector2(450, 62)
	command.pivot_offset = command.size * 0.5
	_scoreboard.queue_redraw()
	_animate()


func _fit(text: String, font_size: int, width: int) -> int:
	var length := Display.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	return clampi(floori(font_size * width / maxf(1, length)), 1, font_size)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _still:
		# Include the frame that lands the winning chips back on the stack.
		if points != 0 and _clock < CHIP_BOUNCE:
			_scoreboard.queue_redraw()
		_clock += delta
		_animate()


func _animate() -> void:
	var t := 1.0 if _still else minf(1.0, _clock / 0.22)
	var punch := sin(TAU * t) * (1.0 - t)
	command.scale = Vector2(1.0 + 0.09 * punch, 1.0 - 0.08 * punch)
	command.position = (Vector2(size.x * 0.5, 32 + 4 * punch) - command.pivot_offset).round()
	queue_redraw()


func _draw_scoreboard() -> void:
	var frame := Rect2(Vector2.ZERO, size)
	Trim.wash(_scoreboard, frame, Color("#342037"), Color("#12111f"))
	Trim.rim(_scoreboard, frame.grow(-3), Trim.BRASS)
	_stack(15, "STREAK" if endless else "YOU", player, PLAYER, points > 0)
	_stack(size.x - 152, "BEST" if endless else "ROURKE", rourke, Trim.GOLD if endless else HOUSE, points < 0 and not endless)


func _draw() -> void:
	_badges(size.x * 0.5)
	_fuse()


func _badges(center: float) -> void:
	var tint: Color = TINTS[_level]
	var x := center - 220
	draw_polygon([Vector2(x, 66), Vector2(x + 104, 66), Vector2(x + 94, 94), Vector2(x - 10, 94)], [tint])
	draw_string(Display, Vector2(x, 87), LEVELS[_level], HORIZONTAL_ALIGNMENT_CENTER, 94, _detail_size, Trim.INK)
	for i in 3:
		var start := Vector2(x + 111 + 10 * i, 66)
		draw_line(start, start + Vector2(-10, 28), tint if i <= _level else Trim.BRASS.darkened(0.45), 5)
	if endless:
		draw_string(Display, Vector2(center - 63, 87), "ENDLESS RUSH", HORIZONTAL_ALIGNMENT_CENTER, 176, _detail_size, Trim.GOLD)
		for i in 4:
			Trim.diamond(self, Vector2(center + 140 + 23 * i, 80), Vector2(7, 9), tint if i <= current % 4 else Trim.BRASS)
		return
	if _boost.is_empty():
		draw_line(Vector2(center + 97, 80), Vector2(center + 221, 80), Trim.BRASS, 2)
		for side in [-1, 1]:
			Trim.diamond(self, Vector2(center + 159 + 62 * side, 80), Vector2(5, 5), Trim.GOLD)
		draw_rect(Rect2(center + 120, 66, 78, 28), Trim.INK)
		draw_string(Display, Vector2(center + 120, 87), "%d / %d" % [current + 1, ROUNDS],
			HORIZONTAL_ALIGNMENT_CENTER, 78, _detail_size, Trim.IVORY)
	else:
		draw_string(Display, Vector2(center + 86, 86), _boost, HORIZONTAL_ALIGNMENT_CENTER, 155, _boost_size, Trim.GOLD)
	for i in ROUNDS:
		var p := Vector2(center + 31.0 * (i - (ROUNDS - 1) * 0.5), 80)
		var active := i == current
		var pulse := 0.0 if _still else 1.0 * sin(8.0 * _clock)
		var radius := 12.0 + pulse if active else 8.0
		Trim.diamond(self, p, Vector2.ONE * (radius + 2), Trim.IVORY if active else Trim.BRASS)
		Trim.diamond(self, p, Vector2.ONE * radius, Trim.GOLD if i <= current else Trim.INK)
		if active:
			Trim.diamond(self, p, Vector2.ONE * (radius - 4), Trim.INK)
			var core := PLAYER if points > 0 else HOUSE if points < 0 else Trim.GOLD
			Trim.diamond(self, p, Vector2.ONE * (radius - 7), core)


func _fuse() -> void:
	var start := Vector2(17, 109)
	var end := Vector2(size.x - 17, 109)
	if _still or points != 0:
		var accent := PLAYER if points > 0 else HOUSE if points < 0 else Trim.BRASS
		draw_line(start, end, accent, 3)
		return
	var tip := start.lerp(end, clampf(meter, 0, 1))
	var flame := HOUSE if meter < 0.25 else Trim.GOLD
	draw_line(start, end, Trim.INK, 11)
	draw_line(start, end, Color(Trim.BRASS, 0.35), 3)
	draw_line(start, tip, flame, 8)
	for x in range(20, int(tip.x) - 5, 12):
		draw_line(Vector2(x, 112), Vector2(x + 5, 106), flame.darkened(0.35), 2)
	if meter >= 1.0:
		return
	var spark := 1.5 * sin(22.0 * _clock)
	Trim.diamond(self, tip, Vector2(11 + spark, 10 - spark), flame)
	Trim.diamond(self, tip, Vector2(6, 8), Trim.IVORY)
	for i in 3:
		var t := fposmod(_clock * 3.5 + i / 3.0, 1.0)
		var ember := tip + Vector2(8 + 19 * t, (i - 1) * (4 + 6 * t))
		if ember.x < size.x - 7:
			Trim.diamond(self, ember, Vector2(3, 2), Color(Trim.IVORY, 1.0 - t))


func _stack(x: float, heading: String, bonus: int, tint: Color, won: bool) -> void:
	var box := Rect2(x, 10, 137, 86)
	Trim.wash(_scoreboard, box, Trim.INK.lerp(tint, 0.23 if won else 0.13), Trim.INK)
	Trim.rim(_scoreboard, box, tint if won else Trim.BRASS)
	_scoreboard.draw_string(Display, box.position + Vector2(0, 25), heading, HORIZONTAL_ALIGNMENT_CENTER, 137, _detail_size, Trim.IVORY)
	var p := box.position + Vector2(34, 59)
	if won and not _still:
		p.y -= 5.0 * sin(PI * minf(_clock / CHIP_BOUNCE, 1.0))
	for layer in mini(3, 1 + floori(bonus / 4.0)):
		var at := p - Vector2(0, 4 * layer)
		_scoreboard.draw_circle(at + Vector2(0, 3), 16, tint.darkened(0.7))
		_scoreboard.draw_circle(at, 16, tint.darkened(0.28))
		for i in 8:
			var v := Vector2.from_angle(i * PI / 4.0)
			_scoreboard.draw_line(at + 12 * v, at + 16 * v, Trim.IVORY, 4)
		_scoreboard.draw_circle(at, 11, Trim.INK)
		Trim.diamond(_scoreboard, at, Vector2(6, 8), tint)
	var text := str(bonus) if endless else "+%d" % bonus
	_scoreboard.draw_string(Display, box.position + Vector2(54, 70), text, HORIZONTAL_ALIGNMENT_CENTER, 74, _fit(text, 32, 74), tint)
