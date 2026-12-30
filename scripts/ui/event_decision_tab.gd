extends Button

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

# Cloth tabs from the run report, with native Button text, focus and press
# semantics for the game's input, accessibility and replay readers.
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const DYES := [Color("#174b44"), Color("#242e46"), Color("#592c40")]
const SYMBOLS := {
	"Start a night": "play", "Resume": "play", "Change loadout": "bag",
	"Visit Sal": "shop", "Store": "store", "Take": "take", "Open": "diamond",
	"Back": "back", "Close": "close", "Menu": "menu", "Main Menu": "door",
	"Save": "save", "Load": "load", "Journal": "book", "Open ledger": "book",
	"Settings": "gear", "Item symbols": "diamond", "Hide symbols": "diamond",
	"Scratch mat": "ticket", "Abandon Run": "close",
}
const CREAM := Color("#fff0cf")
const GOLD := Color("#dfb875")
const INSET := 18
var dye: Color
var confirm := 0.0
# A ticket can give an action a smaller second line while retaining the
# full native button caption for assistive technology and input readers.
var detail_size := 0

var _measured_text := ""
var _measured_width := -1.0
var _measured_points := 0
var _measured_detail := 0
var _natural_width := 0.0
var _caption_height := 0.0
var _note_offset := 0.0
var _icon_width := 0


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


func _symbol_width() -> int:
	return 26 if SYMBOLS.has(text) else 0


func unwrapped_width() -> float:
	return ceilf(DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x) + 2 * INSET + _symbol_width()


func fit_height(width: float, touch_height: float) -> void:
	custom_minimum_size.y = ceilf(maxf(touch_height, caption_size(width - 2 * INSET - _symbol_width()).y + 16))


func caption_size(width: float) -> Vector2:
	var points := get_theme_font_size("font_size")
	var heading := text.get_slice("\n", 0) if detail_size > 0 else text
	var extent := DISPLAY.get_multiline_string_size(heading, HORIZONTAL_ALIGNMENT_CENTER, maxf(1, width), points)
	if detail_size > 0:
		var note := text.substr(heading.length() + 1)
		var detail := ThemeDB.fallback_font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_CENTER, maxf(1, width), detail_size)
		extent = Vector2(maxf(extent.x, detail.x), extent.y + 3 + detail.y)
	return extent


func _outline(r: Rect2) -> PackedVector2Array:
	var p := r.position
	var e := r.end
	var cut := 6.0
	return PackedVector2Array([p + Vector2(cut, 0), Vector2(e.x - cut, p.y),
		Vector2(e.x, p.y + cut), e - Vector2(0, cut), e - Vector2(cut, 0),
		Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), p + Vector2(0, cut), p + Vector2(cut, 0)])


# Line breaks stay fixed while the tab moves during a deal or confirmation.
func _measure_caption(points: int) -> void:
	if text == _measured_text and size.x == _measured_width and points == _measured_points and detail_size == _measured_detail:
		return
	_measured_text = text
	_measured_width = size.x
	_measured_points = points
	_measured_detail = detail_size
	_icon_width = _symbol_width()
	if _icon_width > 0:
		_natural_width = unwrapped_width()
		if size.x < _natural_width: _icon_width = 0
	var width := size.x - 2 * INSET - _icon_width
	_caption_height = caption_size(width).y
	if detail_size > 0:
		_note_offset = DISPLAY.get_multiline_string_size(text.get_slice("\n", 0), HORIZONTAL_ALIGNMENT_CENTER, width, points).y + 3


func _draw() -> void:
	if size.x < 2 * INSET or size.y < 18: return
	var down := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var hot := is_hovered() and not disabled
	var focused := has_focus() and get_viewport().gui_get_focus_owner() == self
	var accent := Marquee.MINT if dye == DYES[0] else Marquee.ROSE if dye == DYES[2] else Marquee.ICE
	var fill := dye.lerp(accent, 0.23 if down else 0.12 if hot else 0.0).lerp(GOLD, 0.30 * confirm)
	var edge := GOLD if focused else accent if hot or down else dye.lerp(accent, 0.45)
	var ink := CREAM
	if disabled:
		fill = Marquee.DECK
		accent = Marquee.QUIET.darkened(0.34)
		edge = Marquee.LINE
		ink = Marquee.QUIET.darkened(0.18)
	var r := Rect2(Vector2(2, 4 if down else 2 + roundf(2 * confirm)), size - Vector2(4, 7))
	var border := _outline(r)
	draw_colored_polygon(_outline(Rect2(Vector2(2, 5), r.size)), Color("#070913"))
	draw_colored_polygon(border, fill)
	draw_polyline(border, edge, 2 if focused else 1, true)
	draw_line(r.position + Vector2(8, 2), Vector2(r.end.x - 8, r.position.y + 2), Color(accent, 0.18), 1)
	if focused or hot:
		for x: float in [r.position.x + 6, r.end.x - 6]:
			Marquee.lozenge(self, Vector2(x, r.get_center().y), 3, edge)
	var points := get_theme_font_size("font_size")
	_measure_caption(points)
	var width := size.x - 2 * INSET - _icon_width
	var top := roundf(r.get_center().y - _caption_height * 0.5)
	var heading := text.get_slice("\n", 0) if detail_size > 0 else text
	if _icon_width > 0:
		var at := Vector2((size.x - _natural_width) * 0.5 + INSET, r.get_center().y - 8).round()
		draw_texture(Marquee.icon(SYMBOLS[text]), at, accent)
	draw_multiline_string(DISPLAY, Vector2(INSET + _icon_width, roundf(top + DISPLAY.get_ascent(points))), heading, HORIZONTAL_ALIGNMENT_CENTER, width, points, -1, ink)
	if detail_size > 0:
		var note := text.substr(heading.length() + 1)
		var font := ThemeDB.fallback_font
		top += _note_offset
		draw_multiline_string(font, Vector2(INSET, roundf(top + font.get_ascent(detail_size))), note, HORIZONTAL_ALIGNMENT_CENTER, width, detail_size, -1, ink)
