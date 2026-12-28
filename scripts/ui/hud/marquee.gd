extends RefCounted

# The room rail stays dark so the bright edges mark actual controls.
const NIGHT := Color("#101023")
const DECK := Color("#191a31")
const FACE := Color("#24263f")
const LINE := Color("#414463")
const MINT := Color("#65f5dd")
const ROSE := Color("#ff73ad")
const GOLD := Color("#ffd482")
const ICE := Color("#94caff")
const TEXT := Color("#fff2d9")
const QUIET := Color("#c1c7e3")


static func strip(fill: Color, tube: Color, bottom := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = tube
	box.border_width_bottom = bottom
	return box


static func notice(tone: Color) -> StyleBoxFlat:
	var box := strip(NIGHT.lightened(0.025), tone, 0)
	box.border_width_left = 3
	box.content_margin_left = 12
	box.content_margin_right = 8
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


static func tab(button: Button, tone := MINT, points := 14) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_font_size_override("font_size", points)
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	for key: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = key in ["pressed", "hover_pressed"]
		var hot: bool = key in ["hover", "hover_pressed"]
		var ink := NIGHT if down else (TEXT if hot else tone)
		var fill := tone if down else DECK.lerp(tone, 0.19 if hot else 0.045)
		var box := strip(fill, tone if key != "disabled" else LINE, 3)
		box.corner_radius_top_left = 7
		box.corner_radius_bottom_right = 7
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 3
		box.content_margin_bottom = 5
		if hot or down:
			box.shadow_color = Color(tone, 0.25)
			box.shadow_size = 4
		button.add_theme_stylebox_override(key, box)
		var slot: String = "font_color" if key == "normal" else "font_" + key + "_color"
		button.add_theme_color_override(slot, QUIET if key == "disabled" else ink)
	var focus := strip(Color.TRANSPARENT, Color.WHITE)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(4)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", TEXT)
