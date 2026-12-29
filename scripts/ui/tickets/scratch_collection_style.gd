extends RefCounted

const DISPLAY_FONT := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const CREAM := Color("#f2e7c9")
const INK := Color("#332b22")
const BRASS := Color("#d6b572")
const PINE := Color("#28463c")

static var _wood: Texture2D
static var _file_box: Texture2D


static func shelf_wood() -> Texture2D:
	if _wood == null:
		_wood = load("res://assets/art/scratch_tickets/walnut_display.webp")
	return _wood


static func file_box() -> Texture2D:
	if _file_box == null:
		_file_box = load("res://assets/art/scratch_tickets/ticket_file_box.webp")
	return _file_box


static func plate(fill: Color, edge: Color, padding := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.set_content_margin(SIDE_LEFT, padding)
	box.set_content_margin(SIDE_RIGHT, padding)
	box.set_content_margin(SIDE_TOP, 4)
	box.set_content_margin(SIDE_BOTTOM, 4)
	return box


static func dress(button: Button, stock := "dark", active := false) -> void:
	var fill := Color("#263632")
	var edge := Color("#657368")
	var ink := CREAM
	if stock == "paper":
		fill = Color("#e9d8b5")
		edge = Color("#988364")
		ink = INK
	if stock == "file" or active:
		fill = PINE
		edge = BRASS
		ink = Color("#fff3d0")
	var normal := plate(fill, edge)
	normal.border_width_bottom = 2
	if stock == "nav":
		normal.bg_color = Color("#31443b") if active else Color.TRANSPARENT
		normal.border_color = BRASS if active else Color("#586454")
		normal.set_border_width_all(0)
		normal.border_width_bottom = 2 if active else 1
		button.add_theme_font_override("font", DISPLAY_FONT)
	if stock == "tab":
		normal.bg_color = Color("#873f32") if active else Color("#42332c")
		normal.border_color = Color("#ceae75") if active else Color("#85694c")
		normal.corner_radius_top_left = 8
		normal.corner_radius_top_right = 8
		normal.corner_radius_bottom_left = 0
		normal.corner_radius_bottom_right = 0
		normal.border_width_bottom = 3
		normal.set_content_margin(SIDE_LEFT, 17)
		normal.set_content_margin(SIDE_RIGHT, 17)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12) if stock == "nav" else normal.bg_color.lightened(0.12)
	hover.border_color = BRASS
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", plate(fill.darkened(0.20), BRASS))
	button.add_theme_stylebox_override("disabled", plate(fill.darkened(0.08), edge.darkened(0.24)))
	var focus := plate(Color.TRANSPARENT, Color("#f6bb68"))
	focus.draw_center = false
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", ink.lerp(fill, 0.38))
	button.add_theme_font_size_override("font_size", 14)
	button.custom_minimum_size.y = 32
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func button(parent: Control, caption: String, action: Callable, stock := "dark", active := false) -> Button:
	var control := Button.new()
	control.text = caption
	dress(control, stock, active)
	control.pressed.connect(action)
	parent.add_child(control)
	return control


static func label(parent: Control, caption: String, pixels: int, color: Color, display := false) -> Label:
	var text := Label.new()
	text.text = caption
	text.add_theme_font_size_override("font_size", pixels)
	text.add_theme_color_override("font_color", color)
	if display: text.add_theme_font_override("font", DISPLAY_FONT)
	parent.add_child(text)
	return text


static func menu(control: MenuButton, stock := "paper") -> void:
	control.flat = false
	control.focus_mode = Control.FOCUS_ALL
	dress(control, stock)
	control.switch_on_hover = false
	var popup := control.get_popup()
	popup.add_theme_stylebox_override("panel", plate(Color("#f3e5c8"), Color("#867151"), 8))
	popup.add_theme_stylebox_override("hover", plate(PINE, BRASS, 8))
	popup.add_theme_color_override("font_color", INK)
	popup.add_theme_color_override("font_hover_color", CREAM)
	popup.add_theme_constant_override("v_separation", 10)
