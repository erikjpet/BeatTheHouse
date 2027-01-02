extends RefCounted

const RUN_HUD_COMPACT_MAX_WIDTH := 1280.0
const RUN_ITEM_ICON_TEXTURE_CACHE_LIMIT := 64
const ACCESSIBILITY_STYLEBOX_META_PREFIX := "accessibility_base_stylebox_"
const CONFIRMATION_FRAME_PATH := "res://assets/art/ui/confirmation_frame.png"
const CONFIRMATION_FRAME_HEADER := 82.0
const CONFIRMATION_FRAME_FOOTER := 40.0

var app: FoundationMain
var _confirmation_backdrop: ColorRect


func _init(scene: FoundationMain) -> void:
	app = scene


func accessible_font_size(base_size: int) -> int:
	return maxi(8, int(round(float(base_size) * accessibility_font_scale())))


func accessibility_font_scale() -> float:
	return SmallScreenPolicy.font_scale(app.user_settings)


func accessibility_control_scale() -> float:
	return SmallScreenPolicy.control_scale(app.user_settings)


func is_small_screen() -> bool:
	return app.user_settings != null and app.user_settings.play_on_small_screen


func drunk_effect_mode() -> String:
	if app.run_state != null and app.run_state.drunk_distortion_suppressed():
		return "classic"
	if app.user_settings == null:
		return "distortion"
	if app.user_settings.reduce_motion:
		return "classic"
	return str(app.user_settings.drunk_effect_mode)


func current_accessibility_snapshot() -> Dictionary:
	if app.user_settings == null:
		return {
			"high_contrast": false,
			"reduce_motion": false,
			"audio_calm": false,
			"visual_style": VisualStyle.accessibility_snapshot(),
			"haptics_supported": false,
			"haptics_cut_reason": FoundationMain.UserSettingsScript.HAPTICS_CUT_REASON,
		}
	var settings_snapshot := app.user_settings.accessibility_snapshot()
	settings_snapshot["small_screen"] = FoundationMain.SmallScreenPolicyScript.snapshot(is_small_screen())
	settings_snapshot["effective_font_scale"] = accessibility_font_scale()
	settings_snapshot["control_scale"] = accessibility_control_scale()
	settings_snapshot["showdown_motion_enabled"] = not app.user_settings.reduce_motion
	settings_snapshot["terminal_motion_enabled"] = not app.user_settings.reduce_motion
	settings_snapshot["visual_style"] = VisualStyle.accessibility_snapshot()
	if app.settings_menu != null:
		settings_snapshot["settings_menu"] = app.settings_menu.current_settings_snapshot()
	return settings_snapshot


func compact_run_hud_enabled() -> bool:
	if is_small_screen():
		return true
	var width := app.run_screen.size.x if app.run_screen != null else 0.0
	if width <= 0.0 and app.is_inside_tree():
		width = app.get_viewport_rect().size.x
	return width > 0.0 and width <= RUN_HUD_COMPACT_MAX_WIDTH


func apply_accessibility_to_node(node: Node, font_scale: float = accessibility_font_scale(),
		control_scale: float = accessibility_control_scale(), base_styles: Dictionary = {}) -> void:
	var control := node as Control
	if control != null:
		var text_control := FoundationWidgets.uses_text(control)
		if text_control:
			control.begin_bulk_theme_override()
		FoundationWidgets.apply_accessibility(control, font_scale, control_scale, is_small_screen(), VisualStyle.high_contrast_enabled)
		_apply_accessibility_styleboxes(control, base_styles)
		if text_control:
			control.end_bulk_theme_override()
	for child in node.get_children():
		apply_accessibility_to_node(child, font_scale, control_scale, base_styles)


func apply_accessibility_minimum_size(control: Control, control_scale: float) -> void:
	if control is HSlider or FoundationWidgets.uses_text(control):
		FoundationWidgets.apply_control_scale(control, control_scale, is_small_screen())


func _apply_accessibility_styleboxes(control: Control, base_styles: Dictionary) -> void:
	for style_name: String in ["panel", "normal", "hover", "pressed", "disabled", "focus", "read_only"]:
		if not control.has_theme_stylebox_override(style_name):
			continue
		var key := ACCESSIBILITY_STYLEBOX_META_PREFIX + style_name
		if not control.has_meta(key):
			var style_box := control.get_theme_stylebox(style_name)
			var flat_style := style_box as StyleBoxFlat
			if flat_style == null:
				continue
			# Share the original only within this walk. Each control still gets
			# its own editable override below.
			if not base_styles.has(flat_style):
				base_styles[flat_style] = flat_style.duplicate(true)
			control.set_meta(key, base_styles[flat_style])
		var stored: Variant = control.get_meta(key)
		var base_style := stored as StyleBoxFlat
		if base_style == null:
			continue
		var next_style := base_style.duplicate(true) as StyleBoxFlat
		next_style.bg_color = VisualStyle.accessible_color(base_style.bg_color)
		next_style.border_color = VisualStyle.accessible_color(base_style.border_color)
		control.add_theme_stylebox_override(style_name, next_style)


func style_confirmation_dialog(dialog: ConfirmationDialog, destructive: bool = false, texture: Texture2D = null) -> void:
	const TITLE_HEIGHT := 56
	var dialog_theme := Theme.new()
	var frame := StyleBoxTexture.new()
	frame.texture = texture if texture != null else load(CONFIRMATION_FRAME_PATH) as Texture2D
	dialog_theme.set_stylebox("embedded_border", "Window", frame)
	dialog_theme.set_stylebox("embedded_unfocused_border", "Window", frame)
	dialog_theme.set_color("title_color", "Window", Color("#fff0d5"))
	dialog_theme.set_font_size("title_font_size", "Window", VisualStyle.TYPE_TITLE)
	dialog_theme.set_constant("title_height", "Window", TITLE_HEIGHT)
	var close_icon := FoundationMain.UIArtScript.control_icon("close")
	dialog_theme.set_icon("close", "Window", close_icon)
	dialog_theme.set_icon("close_pressed", "Window", close_icon)
	dialog_theme.set_constant("close_h_offset", "Window", close_icon.get_width() + 66)
	dialog_theme.set_constant("close_v_offset", "Window", (TITLE_HEIGHT + close_icon.get_height()) >> 1)

	var panel := StyleBoxEmpty.new()
	panel.content_margin_left = 64
	panel.content_margin_right = 64
	panel.content_margin_bottom = VisualStyle.SPACE_8
	dialog_theme.set_stylebox("panel", "AcceptDialog", panel)
	dialog_theme.set_constant("buttons_min_width", "AcceptDialog", 126)
	dialog_theme.set_constant("buttons_min_height", "AcceptDialog", 50)
	dialog.theme = dialog_theme
	dialog.transparent = true
	dialog.transparent_bg = true
	dialog.dialog_autowrap = true

	var message := dialog.get_label()
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	app._set_control_font_size(message, VisualStyle.TYPE_HEADING)
	app._set_control_font_color(message, VisualStyle.SOFT)
	var button_row := dialog.get_ok_button().get_parent() as Control
	for child in button_row.get_children():
		var button := child as Button
		if button == null:
			continue
		_style_confirmation_button(button, button == dialog.get_ok_button(), destructive)
	dialog.about_to_popup.connect(_apply_confirmation_dialog_text_scale.bind(message, button_row))
	dialog.size_changed.connect(_fit_confirmation_frame.bind(dialog, frame))
	_fit_confirmation_frame(dialog, frame)
	dialog.visibility_changed.connect(_refresh_confirmation_backdrop)
	if _confirmation_backdrop == null:
		_confirmation_backdrop = ColorRect.new()
		_confirmation_backdrop.color = Color("#080411", 0.73)
		_confirmation_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_confirmation_backdrop.z_index = 128
		_confirmation_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		_confirmation_backdrop.hide()
		app.add_child(_confirmation_backdrop)


func _fit_confirmation_frame(dialog: ConfirmationDialog, frame: StyleBoxTexture) -> void:
	var aspect := frame.texture.get_size().aspect()
	var contents := Vector2(dialog.size)
	var minimum_frame_height := contents.y + CONFIRMATION_FRAME_HEADER + CONFIRMATION_FRAME_FOOTER
	var frame_width := maxf(contents.x, minimum_frame_height * aspect)
	var side_extension := (frame_width - contents.x) / 2.0
	var vertical_extension := (frame_width / aspect - minimum_frame_height) / 2.0
	frame.expand_margin_left = side_extension
	frame.expand_margin_right = side_extension
	frame.expand_margin_top = CONFIRMATION_FRAME_HEADER + vertical_extension
	frame.expand_margin_bottom = CONFIRMATION_FRAME_FOOTER + vertical_extension


func _refresh_confirmation_backdrop() -> void:
	if not is_instance_valid(_confirmation_backdrop):
		return
	for dialog in [app.new_run_confirmation, app.first_lesson_choice, app.save_delete_confirmation, app.leave_without_saving_confirmation, app.tutorial_skip_dialog]:
		if is_instance_valid(dialog) and dialog.visible:
			_confirmation_backdrop.show()
			return
	_confirmation_backdrop.hide()


func _style_confirmation_button(button: Button, primary: bool, destructive: bool) -> void:
	var fill := Color("#2b2036")
	var edge := Color("#665174")
	var ink := Color("#fff0d5")
	if primary:
		fill = Color("#f3ba6c")
		edge = Color("#ae6949")
		ink = Color("#24122a")
		if destructive:
			fill = Color("#a03759")
			edge = Color("#dd7991")
			ink = Color("#fff0d5")
	app._set_control_font_size(button, VisualStyle.TYPE_SUBHEAD)
	app._set_control_font_color(button, ink)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_stylebox_override("normal", _confirmation_button_plate(fill, edge))
	button.add_theme_stylebox_override("hover", _confirmation_button_plate(fill.lightened(0.13), edge.lightened(0.10)))
	button.add_theme_stylebox_override("pressed", _confirmation_button_plate(fill.darkened(0.12), edge))
	var focus := _confirmation_button_plate(Color.TRANSPARENT, Color("#ffe9a8"))
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(3)
	focus.draw_center = false
	focus.shadow_size = 0
	button.add_theme_stylebox_override("focus", focus)


func _confirmation_button_plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := VisualStyle.pixel_box(fill, edge)
	style.set_corner_radius_all(7)
	style.corner_detail = 1
	style.border_width_bottom = 4
	style.content_margin_left = VisualStyle.SPACE_6
	style.content_margin_right = VisualStyle.SPACE_6
	style.shadow_color = Color("#06040a", 0.8)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 3)
	return style


func _apply_confirmation_dialog_text_scale(message: Label, button_row: Control) -> void:
	var font_scale := accessibility_font_scale()
	FoundationWidgets.apply_font_scale(message, font_scale)
	for child in button_row.get_children():
		if child is Button:
			FoundationWidgets.apply_font_scale(child, font_scale)


func texture_for_image_asset_path(asset_path: String) -> Texture2D:
	var path := asset_path.strip_edges()
	if path.is_empty():
		return null
	if app.run_item_icon_texture_cache.has(path):
		return app.run_item_icon_texture_cache[path] as Texture2D
	if not FoundationMain.ItemIconArt.resource_exists(path):
		return _load_uncached_run_item_texture(path)
	var texture := ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
	_remember_run_item_texture(path, texture)
	return texture


func _load_uncached_run_item_texture(path: String) -> Texture2D:
	var image := Image.new()
	if image.load(path) != OK:
		_remember_run_item_texture(path, null)
		return null
	var image_texture := ImageTexture.create_from_image(image)
	_remember_run_item_texture(path, image_texture)
	return image_texture


func _remember_run_item_texture(path: String, texture: Texture2D) -> void:
	if app.run_item_icon_texture_cache.size() >= RUN_ITEM_ICON_TEXTURE_CACHE_LIMIT and not app.run_item_icon_texture_cache.has(path):
		app.run_item_icon_texture_cache.clear()
	app.run_item_icon_texture_cache[path] = texture
