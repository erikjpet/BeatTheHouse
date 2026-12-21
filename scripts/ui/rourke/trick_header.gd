extends Control
## One command above the board. Five diamonds keep the place in the deal.
const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const ROUNDS := GrandCasinoShowdownModel.ROUNDS
const PLAYER := Color("#65f0cb")
const HOUSE := Color("#ff8a95")

var command := Label.new()
var current := 0
var player := 0
var rourke := 0
var points := 0
var _clock := 0.0
var _still := false


func _init() -> void:
	custom_minimum_size.y = 124
	mouse_filter = MOUSE_FILTER_IGNORE
	command.mouse_filter = MOUSE_FILTER_IGNORE
	command.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	command.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	command.add_theme_font_override("font", Display)
	command.add_theme_color_override("font_shadow_color", Trim.INK)
	command.add_theme_constant_override("shadow_offset_y", 3)
	add_child(command)


func show_command(text: String, font_size: int, index: int, total_player: int, total_house: int, score: int, reduced: bool) -> void:
	current = index
	player = total_player
	rourke = total_house
	points = score
	_still = reduced
	var width := 470
	var length := Display.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	var fitted := mini(font_size, floori(font_size * width / maxf(1, length)))
	command.add_theme_font_size_override("font_size", fitted)
	command.add_theme_color_override("font_color", PLAYER if points > 0 else HOUSE if points < 0 else Trim.IVORY)
	command.text = text
	command.size = Vector2(width, 81)
	command.pivot_offset = command.size * 0.5
	_clock = 0.0
	_animate()


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _still:
		_clock += delta
		_animate()


func _animate() -> void:
	var bounce := 0.0 if _still else sin(PI * minf(1, _clock / 0.26))
	command.scale = Vector2.ONE * (1.0 + 0.045 * bounce)
	command.position = Vector2((size.x - command.size.x) / 2, 3 - 3 * bounce).round()
	queue_redraw()


func _draw() -> void:
	var frame := Rect2(Vector2.ZERO, size)
	var center := size.x * 0.5
	Trim.wash(self, frame, Color("#342037"), Color("#12111f"))
	Trim.rim(self, frame.grow(-3), Trim.BRASS)
	for side: int in [-1, 1]:
		var x := center + side * 113
		draw_line(Vector2(x, 95), Vector2(x + side * 81, 95), Trim.BRASS, 2)
		Trim.diamond(self, Vector2(x + side * 85, 95), Vector2(5, 5), Trim.GOLD)
	for i in ROUNDS:
		var p := Vector2(center + 43.0 * (i - (ROUNDS - 1) * 0.5), 95)
		var active := i == current
		var lit := i < current or active and points != 0
		var pulse := 0.0 if _still else 1.5 * sin(6.0 * _clock)
		var radius := 14 + pulse if active else 9.0
		Trim.diamond(self, p, Vector2.ONE * (radius + 2), Trim.IVORY if active else Trim.BRASS)
		Trim.diamond(self, p, Vector2.ONE * radius, Trim.GOLD if lit or active else Trim.INK)
		if active:
			Trim.diamond(self, p, Vector2.ONE * (radius - 4), Trim.INK)
			Trim.diamond(self, p, Vector2.ONE * (radius - 7), Trim.GOLD)
	_stack(15, "YOU", player, PLAYER, points > 0)
	_stack(size.x - 152, "ROURKE", rourke, HOUSE, points < 0)


func _stack(x: float, heading: String, bonus: int, tint: Color, won: bool) -> void:
	var box := Rect2(x, 15, 137, 94)
	Trim.wash(self, box, Trim.INK.lerp(tint, 0.23 if won else 0.13), Trim.INK)
	Trim.rim(self, box, tint if won else Trim.BRASS)
	draw_string(Display, box.position + Vector2(0, 27), heading, HORIZONTAL_ALIGNMENT_CENTER, 137, 17, Trim.IVORY)
	var p := box.position + Vector2(34, 62)
	if won and not _still:
		p.y -= 9.0 * sin(PI * minf(_clock / 0.35, 1.0))
	for layer in mini(3, 1 + floori(bonus / 4.0)):
		var at := p - Vector2(0, 4 * layer)
		draw_circle(at + Vector2(0, 3), 16, tint.darkened(0.7))
		draw_circle(at, 16, tint.darkened(0.28))
		for i in 8:
			var v := Vector2.from_angle(i * PI / 4.0)
			draw_line(at + 12 * v, at + 16 * v, Trim.IVORY, 4)
		draw_circle(at, 11, Trim.INK)
		Trim.diamond(self, at, Vector2(6, 8), tint)
	draw_string(Display, box.position + Vector2(54, 74), "+%d" % bonus, HORIZONTAL_ALIGNMENT_CENTER, 74, 32, tint)
