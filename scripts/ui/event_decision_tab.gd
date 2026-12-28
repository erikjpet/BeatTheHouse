extends Button

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

# Cloth tabs from the run report, with native Button text, focus and press
# semantics for the game's input, accessibility and replay readers.
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const DYES := [Color("#244e45"), Color("#28475c"), Color("#743844")]
const CREAM := Color("#fff0cf")
const GOLD := Color("#dfb875")
const INSET := 18
var dye: Color
var confirm := 0.0
# A ticket can give an action a smaller second line while retaining the
# full native button caption for assistive technology and input readers.
var detail_size := 0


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
	custom_minimum_size.y = ceilf(maxf(touch_height, caption_size(width - 2 * INSET).y + 16))


func caption_size(width: float) -> Vector2:
	var points := get_theme_font_size("font_size")
	var heading := text.get_slice("\n", 0) if detail_size > 0 else text
	var extent := DISPLAY.get_multiline_string_size(heading, HORIZONTAL_ALIGNMENT_CENTER, maxf(1, width), points)
	if detail_size > 0:
		var note := text.substr(heading.length() + 1)
		var detail := ThemeDB.fallback_font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_CENTER, maxf(1, width), detail_size)
		extent = Vector2(maxf(extent.x, detail.x), extent.y + 3 + detail.y)
	return extent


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
	var tube := Marquee.MINT if dye == DYES[0] else (Marquee.ROSE if dye == DYES[2] else Marquee.ICE)
	if disabled: tube = tube.darkened(0.52)
	if has_focus() or hot:
		draw_rect(r.grow(-1), Color(tube, 0.84), false, 1)
	draw_rect(Rect2(p.x + 4, p.y + 6, 3, r.size.y - 12), tube)
	var points := get_theme_font_size("font_size")
	var width := size.x - 2 * INSET
	var top := roundf(r.get_center().y - caption_size(width).y * 0.5)
	var heading := text.get_slice("\n", 0) if detail_size > 0 else text
	draw_multiline_string(DISPLAY, Vector2(INSET, roundf(top + DISPLAY.get_ascent(points))), heading, HORIZONTAL_ALIGNMENT_CENTER, width, points, -1, ink)
	if detail_size > 0:
		var note := text.substr(heading.length() + 1)
		var font := ThemeDB.fallback_font
		top += DISPLAY.get_multiline_string_size(heading, HORIZONTAL_ALIGNMENT_CENTER, width, points).y + 3
		draw_multiline_string(font, Vector2(INSET, roundf(top + font.get_ascent(detail_size))), note, HORIZONTAL_ALIGNMENT_CENTER, width, detail_size, -1, ink)
	if confirm > 0.0 or (has_focus() and get_viewport().gui_get_focus_owner() == self):
		draw_rect(r.grow(-1), CREAM, false, 2)
