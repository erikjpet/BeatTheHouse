extends Control

const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const Seal := preload("res://scripts/ui/event_decision_seal.gd")
const INK := Color("#302831")
const PAPER := Color("#f3dfb5")
const CREAM := Color("#fff1ce")
const RULE := Color("#b89b70")
const GREEN := Color("#244e45")
const BLUE := Color("#28475c")
const WINE := Color("#743844")

var title := Label.new()
var summary := Label.new()
var seal := Seal.new()
var section := ""
var dye := GREEN
var stub := 0.0
var band := Rect2()
var divider_y := 0.0
var narrow := false
var shine := 1.0
var _grain_size := Vector2.ZERO
var _grain := PackedVector2Array()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(seal)
	for label: Label in [title, summary]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		add_child(label)
	title.add_theme_font_override("font", DISPLAY)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", INK)
	summary.add_theme_font_size_override("font_size", 17)
	summary.add_theme_color_override("font_color", Color("#4b3e35"))


func set_event(id: String, heading: String, prompt: String) -> void:
	title.text = heading
	summary.text = prompt
	match id:
		"home_door":
			section = "LEAVING HOME"
			dye = BLUE
		"last_night":
			section = "NIGHT REPORT"
			dye = BLUE
		"home_trophies":
			section = "COLLECTION"
			dye = WINE
		"meta_upgrade":
			section = "PROPERTY DEED"
			dye = GREEN
		"meta_trade_up":
			section = "TRADE BENCH"
			dye = WINE
		"meta_sal_shelf", "meta_pawn_counter", "containers", "gold_history":
			section = "SAL’S PAWN SHOP"
			dye = WINE if id in ["meta_sal_shelf", "meta_pawn_counter"] else GREEN
		"packing":
			section = "STORAGE"
			dye = GREEN
		"eye_in_the_sky", "pit_boss_sweep":
			section = "HOUSE SECURITY"
			dye = WINE
		"eye_in_the_sky_destination":
			section = "CASINO FLOOR"
			dye = GREEN
		"health_inspector", "inspector_return":
			section = "INSPECTION"
			dye = GREEN
		"lights_out", "lights_out_move", "lights_out_return":
			section = "POWER RESTORED" if id == "lights_out_return" else "POWER CUT"
			dye = BLUE
		"door_bribe", "heat_at_exit":
			section = "AT THE DOOR"
			dye = WINE
		"machine_jam":
			section = "MAINTENANCE"
			dye = BLUE
		"the_house_calls":
			section = "THE BACK ROOM"
			dye = WINE
		_:
			section = "ON THE FLOOR"
			dye = GREEN
	seal.set_event(id, dye)
	queue_redraw()


func animate(progress: float, answer: String) -> void:
	shine = progress if answer.is_empty() else 1.0 - progress
	seal.animate(progress, answer)
	queue_redraw()


func _height(label: Label, width: float) -> float:
	var font := label.get_theme_font("font")
	var points := label.get_theme_font_size("font_size")
	return ceilf(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, points).y) + 4


func measure(width: float, compact: bool) -> float:
	narrow = width < 460
	stub = roundf(minf(width * 0.27, 132 if compact else 152))
	var margin := 12 if compact or narrow else 18
	var x := stub + margin
	var text_width := maxf(1, width - x - margin)
	var prompt_width := maxf(1, width - 2 * margin) if narrow else text_width
	var th := _height(title, text_width)
	var sh := _height(summary, prompt_width)
	var gap := 4 if compact else 8
	var band_h := 22
	var top_h := band_h + gap + th
	var heading_h := maxf(top_h, stub - 16) if narrow else top_h
	var content_h := heading_h + gap * 2 + sh
	var height := maxf(132 if compact else 168, content_h + 2 * margin)
	var start := floorf((height - content_h) * 0.5)
	band = Rect2(x, start, text_width, band_h)
	title.position = Vector2(x, band.end.y + gap)
	title.size = Vector2(text_width, th)
	divider_y = start + heading_h + gap
	summary.position = Vector2(margin if narrow else x, divider_y + gap)
	summary.size = Vector2(prompt_width, sh)
	var seal_height := divider_y if narrow else height
	var diameter := floorf(minf(stub - 20, seal_height - 20))
	seal.size = Vector2.ONE * diameter
	seal.position = (Vector2(stub, seal_height) * 0.5 - seal.size * 0.5).floor()
	custom_minimum_size.y = height
	queue_redraw()
	return height


func _draw() -> void:
	if size.x < 32 or size.y < 32:
		return
	var w := size.x
	var h := size.y
	var face := PackedVector2Array([Vector2(8, 0), Vector2(w - 8, 0), Vector2(w, 8),
		Vector2(w, h - 8), Vector2(w - 8, h), Vector2(8, h), Vector2(0, h - 8), Vector2(0, 8)])
	draw_set_transform(Vector2(2, 5))
	draw_colored_polygon(face, Color(0.055, 0.045, 0.065, 0.62))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(face, PAPER)
	# Faint stock fibres and engraved corners leave the type clear.
	if _grain_size != size:
		_grain_size = size
		_grain.clear()
		for i in range(1, 102):
			var grain := Vector2(9 + fmod(67.1 * i, w - 25), 8 + fmod(43.8 * i, h - 16))
			_grain.append(grain)
			_grain.append(grain + Vector2(2 + i % 6, 0.3))
	draw_multiline(_grain, Color(RULE, 0.13), 0.75, true)
	draw_rect(Rect2(5, 5, w - 10, h - 10), RULE, false, 1)
	for corner: Vector2 in [Vector2(1,1), Vector2(1,-1), Vector2(-1,1), Vector2(-1,-1)]:
		var at := size * 0.5 - (size * 0.5 - Vector2(5,5)) * corner
		draw_line(at + Vector2(corner.x * 10, 0), at + Vector2(0, corner.y * 10), RULE, 1, true)
		draw_circle(at + corner * 3, 1.5, dye)
	var end := divider_y if narrow else h
	for y in range(7, int(end - 6), 7):
		draw_line(Vector2(stub, y), Vector2(stub, y + 3.7), RULE, 1.3)
	for y in ([0.0] if narrow else [0.0, h]):
		draw_circle(Vector2(stub, y), 5, Color("#29372f"), true, -1, true)
	draw_rect(band, dye)
	# A glint across the printed stripe only while the ticket is being dealt.
	if shine > 0.0 and shine < 1.0:
		var foil := lerpf(-32, band.size.x + 32, shine)
		for i in range(15):
			var x := band.position.x + foil + i * 2
			if x - 10 > band.position.x and x < band.end.x:
				draw_line(Vector2(x, band.position.y), Vector2(x - 10, band.end.y), Color(CREAM, 0.16 * sin(PI * i / 15.0)), 2.2)
	var font := ThemeDB.fallback_font
	var type_size := 12
	var base := band.get_center().y + (font.get_ascent(type_size) - font.get_descent(type_size)) * 0.5
	draw_string(font, Vector2(band.position.x + 9, roundf(base)), section, HORIZONTAL_ALIGNMENT_LEFT, band.size.x - 44, type_size, CREAM)
	for i in 3:
		var mark := Vector2(band.end.x - 12 - i * 11, band.get_center().y)
		draw_set_transform(mark, PI * 0.25)
		draw_rect(Rect2(-2.5, -2.5, 5, 5), CREAM if i == 1 else Color("#d9a85e"))
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(summary.position.x, divider_y), Vector2(band.end.x, divider_y), RULE, 1)
