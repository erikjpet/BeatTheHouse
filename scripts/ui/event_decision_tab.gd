extends Button

# Cloth tabs from the run report, with native Button text, focus and press
# semantics for the game's input, accessibility and replay readers.
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const DYES := [Color("#244e45"), Color("#28475c"), Color("#743844")]
const CREAM := Color("#fff0cf")
const GOLD := Color("#dfb875")
const INSET := 18
var dye: Color
var confirm := 0.0


func _init(caption: String, index: int) -> void:
	text = caption
	accessibility_name = caption
	dye = DYES[index % DYES.size()]
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size_flags_horizontal = SIZE_EXPAND_FILL
	custom_minimum_size.y = 54
	clip_text = true
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_override("font", DISPLAY)
	add_theme_font_size_override("font_size", 18)
	# Draw the caption with the pressed face so both move the same two pixels.
	var blank := StyleBoxEmpty.new()
	blank.content_margin_left = INSET
	blank.content_margin_right = INSET
	blank.content_margin_top = 6
	blank.content_margin_bottom = 8
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, blank)
		add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, Color.TRANSPARENT)
	add_theme_constant_override("outline_size", 0)


func unwrapped_width() -> float:
	return ceilf(DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x) + 2 * INSET


func fit_height(width: float, touch_height: float) -> void:
	var points := get_theme_font_size("font_size")
	var lines := DISPLAY.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, maxf(1, width - 2 * INSET), points)
	custom_minimum_size.y = ceilf(maxf(touch_height, lines.y + 16))


func _draw() -> void:
	if size.x < 2 * INSET or size.y < 10:
		return
	var down := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var hot := is_hovered() and not disabled
	var color := dye.lightened(0.12 if hot else 0.0).lerp(GOLD, 0.28 * confirm)
	var ink := CREAM
	if disabled:
		color = color.darkened(0.28)
		ink = CREAM.lerp(color, 0.38)
	var r := Rect2(Vector2(1, 3 if down else 1 + roundf(2 * confirm)), size - Vector2(3, 6))
	var p := r.position
	var e := r.end
	draw_rect(Rect2(p + Vector2(2, 3), r.size), Color("#201d1c"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(5, 0), Vector2(e.x - 5, p.y),
		Vector2(e.x, p.y + 5), e, Vector2(p.x, e.y), p + Vector2(0, 5)]), color)
	draw_rect(r.grow(-3), Color(GOLD, 0.72), false, 1)
	for x in [p.x + 10, e.x - 10]:
		var stud := Vector2(x, r.get_center().y)
		draw_circle(stud + Vector2(0, 1), 3, color.darkened(0.44), true, -1, true)
		draw_circle(stud, 2.4, GOLD, true, -1, true)
		draw_circle(stud - Vector2(0.6, 0.6), 1, CREAM)
	var points := get_theme_font_size("font_size")
	var width := size.x - 2 * INSET
	var extent := DISPLAY.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, points)
	var baseline := roundf(r.get_center().y - extent.y * 0.5 + DISPLAY.get_ascent(points))
	draw_multiline_string(DISPLAY, Vector2(INSET, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, width, points, -1, ink)
	if confirm > 0.0 or (has_focus() and get_viewport().gui_get_focus_owner() == self):
		draw_rect(r.grow(-1), CREAM, false, 2)
