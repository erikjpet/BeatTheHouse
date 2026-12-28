extends RefCounted

# Midnight enamel, warm metal, and the light from the room signs.
const NIGHT := Color("#0d1020")
const DECK := Color("#161c30")
const FACE := Color("#242e46")
const LINE := Color("#394662")
const BRASS := Color("#ac8859")
const MINT := Color("#64f1d1")
const ROSE := Color("#ff8aab")
const GOLD := Color("#ffcf7b")
const ICE := Color("#9fcaff")
const TEXT := Color("#fff2d8")
const QUIET := Color("#c0c9e1")
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")

# Native 16-pixel silhouettes. Each row is a 16-bit mask, tinted by the
# button state so the same mark works on ink, brass and paper.
const MARKS := {
	"menu": [0,0,0x3ffc,0x7ffe,0,0,0,0x7ffe,0x7ffe,0,0,0,0x7ffe,0x3ffc],
	"gear": [0x03c0,0x03c0,0x33cc,0x7ffe,0x3ffc,0x3c3c,0xf81f,0xf81f,0xf81f,0xf81f,0x3c3c,0x3ffc,0x7ffe,0x33cc,0x03c0,0x03c0],
	"bag": [0,0x07e0,0x0c30,0x0c30,0x7ffe,0xffff,0xc003,0xc183,0xffff,0x7ffe,0x6186,0x6006,0x6006,0x7ffe,0x3ffc],
	"eye": [0,0,0x07e0,0x1ff8,0x381c,0x6386,0xc7e3,0xc6e3,0xc7e3,0x6386,0x381c,0x1ff8,0x07e0],
	"ticket": [0,0,0x7ffe,0xffff,0xc023,0xc003,0x6726,0x370c,0x372c,0x6706,0xc023,0xc003,0xffff,0x7ffe],
	"info": [0x07e0,0x1ff8,0x381c,0x6186,0x6186,0xc003,0xc383,0xc183,0xc183,0xc183,0xc183,0x63c6,0x6006,0x381c,0x1ff8,0x07e0],
	"play": [0,0x3000,0x3c00,0x3e00,0x3f80,0x3fc0,0x3ff0,0x3ffc,0x3ffc,0x3ff0,0x3fc0,0x3f80,0x3e00,0x3c00,0x3000],
	"book": [0,0,0x3c3c,0x7ffe,0xe7e7,0xc183,0xc183,0xc183,0xc183,0xc183,0xc183,0xfdaf,0xffff,0x07e0,0x0180],
	"save": [0,0x7ff8,0x7ffc,0x663e,0x663e,0x663e,0x7ffe,0x7ffe,0x6006,0x67e6,0x6006,0x67e6,0x6006,0x7ffe,0x7ffe],
	"load": [0,0x07e0,0x1ff8,0x781c,0x7006,0x6186,0xfd83,0x7983,0x3183,0x01c3,0x00e6,0x0066,0x381c,0x1ff8,0x07e0],
	"door": [0,0x3ffc,0x3ffc,0x300c,0x300c,0x300c,0x300c,0x30cc,0x30cc,0x300c,0x300c,0x300c,0x3ffc,0x7ffe,0xffff],
	"back": [0,0,0x0180,0x0380,0x0700,0x0e00,0x1c00,0x3ffc,0x3ffc,0x1c00,0x0e00,0x0700,0x0380,0x0180],
	"close": [0,0,0x300c,0x381c,0x1c38,0x0e70,0x07e0,0x03c0,0x03c0,0x07e0,0x0e70,0x1c38,0x381c,0x300c],
	"take": [0,0x0180,0x03c0,0x07e0,0x0ff0,0x1db8,0x1998,0x0180,0x0180,0x0180,0x0180,0x6006,0x6006,0x7ffe,0x7ffe],
	"store": [0,0x0180,0x0180,0x0180,0x0180,0x1998,0x1db8,0x0ff0,0x07e0,0x03c0,0x0180,0x6006,0x6006,0x7ffe,0x7ffe],
	"diamond": [0,0x0180,0x03c0,0x07e0,0x0e70,0x1c38,0x399c,0x73ce,0x73ce,0x399c,0x1c38,0x0e70,0x07e0,0x03c0,0x0180],
	"shop": [0,0x3ffc,0x3ffc,0x6666,0x6666,0xffff,0xffff,0x6666,0x6006,0x67c6,0x67c6,0x67c6,0x67c6,0x7ffe,0x7ffe],
}
static var _icons := {}


static func icon(id: String) -> Texture2D:
	if not MARKS.has(id):
		return null
	if not _icons.has(id):
		var pixels := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		var rows: Array = MARKS[id]
		for y in rows.size():
			for x in 16:
				if int(rows[y]) & (0x8000 >> x):
					pixels.set_pixel(x, y, Color.WHITE)
		_icons[id] = ImageTexture.create_from_image(pixels)
	return _icons[id]


static func strip(fill: Color, tube: Color, bottom := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = tube
	box.border_width_bottom = bottom
	return box


static func notice(tone: Color) -> StyleBoxFlat:
	var box := strip(NIGHT.lerp(tone, 0.045), tone, 0)
	box.border_width_left = 2
	box.content_margin_left = 13
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


static func tab(button: Button, tone := MINT, points := 14, mark := "") -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_font_size_override("font_size", points)
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	if not mark.is_empty():
		button.icon = icon(mark)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = key in ["pressed", "hover_pressed"]
		var hot: bool = key in ["hover", "hover_pressed"]
		var off := key == "disabled"
		var light := 0.27 if down else 0.16 if hot else 0.035
		var edge := tone if down or hot else LINE.lerp(tone, 0.12)
		var box := strip(NIGHT if off else DECK.lerp(tone, light), LINE if off else edge, 1)
		box.set_border_width_all(2 if down else 1)
		box.corner_detail = 1
		box.set_corner_radius_all(5)
		box.content_margin_left = 7
		box.content_margin_right = 7
		box.content_margin_top = 4 if down else 2
		box.content_margin_bottom = 2 if down else 4
		box.shadow_color = Color(tone, 0.20) if hot or down else Color(Color.BLACK, 0.38)
		box.shadow_offset = Vector2.ZERO if hot or down else Vector2(0, 2)
		box.shadow_size = 4 if hot or down else 1
		button.add_theme_stylebox_override(key, box)
		var slot: String = "font_color" if key == "normal" else "font_" + key + "_color"
		button.add_theme_color_override(slot, QUIET.darkened(0.2) if off else Color.WHITE if hot or down else TEXT)
		if not mark.is_empty():
			button.add_theme_color_override("icon_" + key + "_color", QUIET if off else tone)
	var focus := strip(Color.TRANSPARENT, GOLD)
	focus.set_border_width_all(2)
	focus.corner_detail = 1
	focus.set_corner_radius_all(5)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", TEXT)
	if not mark.is_empty():
		button.add_theme_color_override("icon_focus_color", GOLD)


static func lozenge(canvas: CanvasItem, center: Vector2, radius: float, ink: Color) -> void:
	var dx := Vector2(radius, 0)
	var dy := Vector2(0, radius)
	canvas.draw_colored_polygon(PackedVector2Array([center - dy, center + dx, center + dy, center - dx]), ink)


static func rule(canvas: CanvasItem, y: float, left: float, right: float, color: Color) -> void:
	var mid := floorf((left + right) / 2)
	if right - left < 34: return
	canvas.draw_line(Vector2(left, y), Vector2(mid - 10, y), Color(color, 0.62), 1)
	canvas.draw_line(Vector2(mid + 10, y), Vector2(right, y), Color(color, 0.62), 1)
	lozenge(canvas, Vector2(mid, y), 4, color)
	for step in [-7, 7]:
		lozenge(canvas, Vector2(mid + step, y), 1.5, color)
