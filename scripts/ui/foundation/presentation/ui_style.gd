extends RefCounted

const RUN_HUD_COMPACT_MAX_WIDTH := 1280.0
const RUN_ITEM_ICON_TEXTURE_CACHE_LIMIT := 64
const ACCESSIBILITY_BASE_COLOR_META := "accessibility_base_font_color"
const ACCESSIBILITY_STYLEBOX_META_PREFIX := "accessibility_base_stylebox_"
const CONFIRMATION_FRAME_HEADER := 82.0
const CONFIRMATION_FRAME_FOOTER := 40.0

var app: FoundationMain
var _confirmation_backdrop: ColorRect


func _init(scene: FoundationMain) -> void:
	app = scene


func accessible_font_size(base_size: int) -> int:
	return maxi(8, int(round(float(base_size) * accessibility_font_scale())))


func accessibility_font_scale() -> float:
	if app.user_settings == null:
		return 1.0
	var scale := clampf(app.user_settings.text_scale() * app.user_settings.ui_scale, 0.86, 1.35)
	if app.user_settings.play_on_small_screen:
		scale = minf(1.5, scale * FoundationMain.SmallScreenPolicyScript.FONT_SCALE)
	return scale


func accessibility_control_scale() -> float:
	if app.user_settings == null:
		return 1.0
	var scale := clampf(app.user_settings.ui_scale, 0.90, 1.18)
	if app.user_settings.play_on_small_screen:
		scale = maxf(scale, FoundationMain.SmallScreenPolicyScript.CONTROL_SCALE)
	return scale


func is_small_screen() -> bool:
	return app.user_settings != null and app.user_settings.play_on_small_screen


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


func apply_accessibility() -> void:
	var small_screen_enabled := is_small_screen()
	var reduce_motion := app._reduce_motion_enabled()
	var high_contrast := app._high_contrast_enabled()
	if app.user_settings != null:
		VisualStyle.set_high_contrast_enabled(high_contrast)
	var font_scale := accessibility_font_scale()
	var control_scale := accessibility_control_scale()
	if app.settings_margin != null:
		var side_margin := FoundationMain.SmallScreenPolicyScript.SETTINGS_SIDE_MARGIN if small_screen_enabled else 220
		app.settings_margin.add_theme_constant_override("margin_left", side_margin)
		app.settings_margin.add_theme_constant_override("margin_right", side_margin)
	if app.talk_dock != null:
		app.talk_dock.set_reduce_motion(reduce_motion)
		app.talk_dock.set_small_screen_mode(small_screen_enabled)
	if app.coach_overlay != null:
		app.coach_overlay.set_reduce_motion(reduce_motion)
		app.coach_overlay.set_small_screen_mode(small_screen_enabled)
	if app.heat_gain_feedback_overlay != null:
		app.heat_gain_feedback_overlay.set_reduce_motion(reduce_motion)
	if app.environment_canvas != null:
		app.environment_canvas.set_small_screen_mode(small_screen_enabled)
		app.environment_canvas.set_object_labels_and_borders_enabled(bool(app.user_settings.object_labels_and_borders_enabled) if app.user_settings != null else true)
		app.environment_canvas.set_developer_placement_mode(bool(app.user_settings.developer_placement_mode) if app.user_settings != null else false)
		app.environment_canvas.set_developer_slot_placement_mode(bool(app.user_settings.developer_slot_placement_mode) if app.user_settings != null else false)
	if app.main_menu_background != null:
		app.main_menu_background.set_accessibility(reduce_motion, high_contrast, font_scale)
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_small_screen_mode(small_screen_enabled)
	if app.run_inventory_screen != null:
		app.run_inventory_screen.set_reduced_motion(reduce_motion)
		app.run_inventory_screen.set_small_screen_mode(small_screen_enabled)
	if app.meta_item_interaction_screen != null:
		app.meta_item_interaction_screen.set_reduced_motion(reduce_motion)
		app.meta_item_interaction_screen.set_small_screen_mode(small_screen_enabled)
	if app.bag_open_reel != null:
		app.bag_open_reel.set_reduced_motion(reduce_motion)
		app.bag_open_reel.set_small_screen_mode(small_screen_enabled)
	if app.run_report_screen != null:
		app.run_report_screen.set_reduce_motion(reduce_motion)
		app.run_report_screen.set_small_screen_mode(small_screen_enabled)
	if app.career_stats_screen != null:
		app.career_stats_screen.set_reduce_motion(reduce_motion)
		app.career_stats_screen.set_small_screen_mode(small_screen_enabled)
	if app.WorldMapOverlayControllerScript != null:
		app.scene_overlays.ensure_world_map_overlay_controller()
		if app.world_map_overlay_controller != null:
			app.world_map_overlay_controller.set_small_screen_mode(small_screen_enabled)
	var transform_active := high_contrast \
			or not is_equal_approx(font_scale, 1.0) \
			or not is_equal_approx(control_scale, 1.0)
	if transform_active or app.accessibility_tree_transform_active:
		apply_accessibility_to_node(app, font_scale, control_scale)
	app.accessibility_tree_transform_active = transform_active
	app._apply_mobile_start_layout()
	app.scene_overlays.layout_settings_overlay()
	app.scene_overlays.layout_world_map_panel()
	app.scene_overlays.layout_run_menu_panel()
	app.scene_overlays.layout_run_journal_panel()
	app._invalidate_run_screen_layout()


func apply_accessibility_to_node(node: Node, font_scale: float, control_scale: float) -> void:
	var control := node as Control
	if control != null:
		_apply_accessibility_font(control, font_scale)
		apply_accessibility_minimum_size(control, control_scale)
		_apply_accessibility_color(control)
		_apply_accessibility_styleboxes(control)
	for child in node.get_children():
		apply_accessibility_to_node(child, font_scale, control_scale)


func _apply_accessibility_font(control: Control, font_scale: float) -> void:
	if not _control_uses_text(control):
		return
	if not control.has_meta(FoundationMain.ACCESSIBILITY_BASE_FONT_META):
		var base_size := FoundationMain.DEFAULT_CONTROL_FONT_SIZE
		if control.has_theme_font_size_override("font_size"):
			base_size = control.get_theme_font_size("font_size")
		control.set_meta(FoundationMain.ACCESSIBILITY_BASE_FONT_META, base_size)
	var stored: Variant = control.get_meta(FoundationMain.ACCESSIBILITY_BASE_FONT_META)
	var base_font_size := FoundationMain.DEFAULT_CONTROL_FONT_SIZE
	if typeof(stored) == TYPE_INT or typeof(stored) == TYPE_FLOAT:
		base_font_size = int(stored)
	control.add_theme_font_size_override("font_size", maxi(8, int(round(float(base_font_size) * font_scale))))


func apply_accessibility_minimum_size(control: Control, control_scale: float) -> void:
	if not _control_uses_text(control) and not (control is HSlider):
		return
	if not control.has_meta(FoundationMain.ACCESSIBILITY_BASE_MIN_SIZE_META):
		control.set_meta(FoundationMain.ACCESSIBILITY_BASE_MIN_SIZE_META, control.custom_minimum_size)
	var stored: Variant = control.get_meta(FoundationMain.ACCESSIBILITY_BASE_MIN_SIZE_META)
	if typeof(stored) != TYPE_VECTOR2:
		return
	var base_size: Vector2 = stored
	var next_size := Vector2(base_size.x, base_size.y * control_scale)
	if is_small_screen() and (control is BaseButton or control is LineEdit or control is SpinBox or control is HSlider):
		next_size.y = maxf(next_size.y, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	control.custom_minimum_size = next_size


func _apply_accessibility_color(control: Control) -> void:
	if not _control_uses_text(control):
		return
	if not control.has_meta(ACCESSIBILITY_BASE_COLOR_META):
		var base_color := VisualStyle.SOFT
		if control.has_theme_color_override("font_color"):
			base_color = control.get_theme_color("font_color")
		elif control is Button or control is LineEdit or control is OptionButton or control is CheckBox:
			base_color = VisualStyle.WHITE
		control.set_meta(ACCESSIBILITY_BASE_COLOR_META, base_color)
	var stored: Variant = control.get_meta(ACCESSIBILITY_BASE_COLOR_META)
	var color := VisualStyle.SOFT
	if typeof(stored) == TYPE_COLOR:
		color = stored
	control.add_theme_color_override("font_color", VisualStyle.accessible_color(color))


func _apply_accessibility_styleboxes(control: Control) -> void:
	for style_name in ["panel", "normal", "hover", "pressed", "disabled", "focus", "read_only"]:
		var key := "%s%s" % [ACCESSIBILITY_STYLEBOX_META_PREFIX, style_name]
		if not control.has_theme_stylebox_override(style_name):
			continue
		if not control.has_meta(key):
			var style_box := control.get_theme_stylebox(style_name)
			var flat_style := style_box as StyleBoxFlat
			if flat_style == null:
				continue
			control.set_meta(key, flat_style.duplicate(true))
		var stored: Variant = control.get_meta(key)
		var base_style := stored as StyleBoxFlat
		if base_style == null:
			continue
		var next_style := base_style.duplicate(true) as StyleBoxFlat
		next_style.bg_color = VisualStyle.accessible_color(base_style.bg_color)
		next_style.border_color = VisualStyle.accessible_color(base_style.border_color)
		control.add_theme_stylebox_override(style_name, next_style)


func _control_uses_text(control: Control) -> bool:
	return (
		control is Label
		or control is Button
		or control is LineEdit
		or control is OptionButton
		or control is CheckBox
		or control is SpinBox
		or control is TextEdit
	)


func style_confirmation_dialog(dialog: ConfirmationDialog, destructive: bool = false) -> void:
	const TITLE_HEIGHT := 56
	var dialog_theme := Theme.new()
	var frame := StyleBoxTexture.new()
	frame.texture = load("res://assets/art/ui/confirmation_frame.png") as Texture2D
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
	_apply_accessibility_font(message, font_scale)
	for child in button_row.get_children():
		if child is Button:
			_apply_accessibility_font(child, font_scale)


func texture_for_image_asset_path(asset_path: String) -> Texture2D:
	var path := asset_path.strip_edges()
	if path.is_empty():
		return null
	if app.run_item_icon_texture_cache.has(path):
		return app.run_item_icon_texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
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
