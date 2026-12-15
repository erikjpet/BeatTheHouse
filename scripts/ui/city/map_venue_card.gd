extends PanelContainer

const Widgets := preload("res://scripts/ui/foundation_widgets.gd")
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const INK := Color("#101c2c")
const EDGE := Color("#455b70")
const PAPER := Color("#f4efe3")
const MUTED := Color("#b1c2d1")
const BLUE := Color("#91ceff")

var heading := HBoxContainer.new()
var venue_name := Widgets.label("", 22)
var status := Widgets.label("", 12)
var address := Widgets.label("", 13)
var badges := VBoxContainer.new()
var details := Widgets.label("", 13)
var reading_area := ScrollContainer.new()
var footer := HBoxContainer.new()
var fare := Widgets.label("", 14)
var pointer_x := -1.0


static func surface(fill: Color, edge: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var box := VisualStyle.pixel_box(fill, edge, 1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


static func style_button(button: Button, primary := false) -> void:
	button.flat = false
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Widgets.set_control_font_color(button, INK if primary else PAPER)
	Widgets.set_control_font_size(button, 14)
	button.add_theme_stylebox_override("normal", surface(BLUE if primary else Color("#1b2b3c"), BLUE if primary else EDGE, 5, 12, 5))
	button.add_theme_stylebox_override("hover", surface(Color("#c3e4ff") if primary else Color("#304456"), BLUE, 5, 12, 5))
	button.add_theme_stylebox_override("pressed", surface(Color("#73afe0") if primary else Color("#284055"), BLUE, 5, 12, 5))
	button.add_theme_stylebox_override("disabled", surface(Color("#1b2632"), Color("#344353"), 5, 12, 5))
	var focus := surface(Color.TRANSPARENT, PAPER, 5, 0, 0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for state in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK if primary else PAPER)
	if button is MenuButton:
		var popup := (button as MenuButton).get_popup()
		popup.add_theme_stylebox_override("panel", surface(INK, EDGE, 6, 8, 6))
		popup.add_theme_stylebox_override("hover", surface(Color("#2d445a"), Color("#2d445a"), 3, 4, 2))
		popup.add_theme_constant_override("v_separation", 9)


func _init() -> void:
	var skin := surface(INK, EDGE, 7, 14, 10)
	skin.border_width_top = 2
	skin.shadow_color = Color(0.02, 0.04, 0.08, 0.4)
	skin.shadow_size = 4
	add_theme_stylebox_override("panel", skin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	add_child(stack)
	stack.add_child(heading)
	heading.add_child(venue_name)
	venue_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	venue_name.add_theme_font_override("font", DISPLAY)
	Widgets.set_control_font_color(venue_name, PAPER)
	heading.add_child(status)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	stack.add_child(address)
	Widgets.set_control_font_color(address, MUTED)
	stack.add_child(badges)
	badges.hide()
	stack.add_child(reading_area)
	reading_area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reading_area.add_child(details)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("line_spacing", 2)
	Widgets.set_control_font_color(details, PAPER)
	var rule := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color("#36495d")
	rule.add_theme_stylebox_override("separator", line)
	stack.add_child(rule)
	stack.add_child(footer)
	footer.add_child(fare)
	fare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Widgets.set_control_font_color(fare, BLUE)


func set_venue(title: String, street: String, availability: String, quote: String) -> void:
	if venue_name.text != title or address.text != street:
		reading_area.scroll_vertical = 0
	venue_name.text = title
	heading.visible = not title.is_empty()
	address.text = street
	address.visible = not street.is_empty()
	status.text = availability
	Widgets.set_control_font_color(status, Color("#99dfc6") if availability == "Open" else Color("#efbe94"))
	fare.text = quote
	fare.visible = not quote.is_empty()


func summary_text() -> String:
	var lines := PackedStringArray()
	for label: Label in [venue_name, address, status, details, fare]:
		if not label.text.is_empty():
			lines.append(label.text)
	return "\n".join(lines)


func fit_to_map(available: Vector2) -> Vector2:
	var width := minf(336.0, maxf(1.0, available.x - 16))
	custom_minimum_size.x = width
	reading_area.custom_minimum_size.y = minf(details.get_combined_minimum_size().y, clampf(available.y * 0.18, 38, 110))
	size = Vector2(width, get_combined_minimum_size().y)
	return size


func point_to(local_x: float) -> void:
	if not is_equal_approx(local_x, pointer_x):
		pointer_x = local_x
		queue_redraw()


func _draw() -> void:
	if pointer_x < 0:
		return
	var x := clampf(pointer_x, 12, size.x-12)
	var lip := Vector2(x, size.y-1)
	var left := lip + Vector2(-7, 0)
	var tip := lip + Vector2(0, 7)
	var right := lip + Vector2(7, 0)
	draw_colored_polygon(PackedVector2Array([left, tip, right]), INK)
	draw_polyline(PackedVector2Array([left, tip, right]), EDGE, 1.5, true)
