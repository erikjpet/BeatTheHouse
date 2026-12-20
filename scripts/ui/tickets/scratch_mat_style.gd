extends RefCounted

const PAPER := Color("#efdfbd")
const INK := Color("#322633")
const WINE := Color("#70364c")


static func button(control: Button, primary := false) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.custom_minimum_size.y = VisualStyle.TOUCH_TARGET
	control.add_theme_font_size_override("font_size", VisualStyle.TYPE_SUBHEAD)
	for mode: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := VisualStyle.state_box("selected" if mode == "pressed" or (primary and mode == "normal") else mode)
		if primary and mode == "normal":
			style.bg_color = Color("#174347")
		style.content_margin_left = 14
		style.content_margin_right = 14
		control.add_theme_stylebox_override(mode, style)
	control.add_theme_color_override("font_color", VisualStyle.color("white"))
	control.add_theme_color_override("font_hover_color", VisualStyle.color("white"))
	control.add_theme_color_override("font_focus_color", VisualStyle.color("white"))


static func tint(button: Button, tint: Color, filled: bool) -> void:
	var ink := Color("#11131f")
	for mode: String in ["normal", "hover", "pressed"]:
		var light: bool = filled or mode != "normal"
		var fill := tint.darkened(0.12) if mode == "pressed" else tint.lightened(0.15) if mode == "hover" else tint if filled else ink.lerp(tint, 0.14)
		var style := VisualStyle.pixel_box(fill, tint, 2)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(mode, style)
		button.add_theme_color_override("font_color" if mode == "normal" else "font_" + mode + "_color", ink if light else tint)
	button.add_theme_color_override("font_focus_color", ink if filled else tint)
