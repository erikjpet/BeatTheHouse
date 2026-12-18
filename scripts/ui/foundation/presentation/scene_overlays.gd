extends RefCounted

const SettingsMenuScript := preload("res://scripts/ui/settings_menu.gd")
const CareerStatsScreenScript := preload("res://scripts/ui/career_stats_screen.gd")
const CrystalBallRevealScript := preload("res://scripts/ui/crystal_ball_reveal.gd")

var app: FoundationMain
var run_menu_panel: PanelContainer
var run_menu_header: Control
var settings_panel: PanelContainer
var event_choice_popup_icon: TextureRect
var world_map_panel: PanelContainer


func _init(scene: FoundationMain) -> void:
	app = scene


func build_settings_overlay() -> void:
	app.settings_overlay = PanelContainer.new()
	app.settings_overlay.visible = false
	app.settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.settings_overlay.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#03030a", 0.92), VisualStyle.CYAN, 1))
	app.add_child(app.settings_overlay)

	app.settings_margin = MarginContainer.new()
	app.settings_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.settings_margin.add_theme_constant_override("margin_left", 220)
	app.settings_margin.add_theme_constant_override("margin_right", 220)
	app.settings_margin.add_theme_constant_override("margin_top", 48)
	app.settings_margin.add_theme_constant_override("margin_bottom", 48)
	app.settings_overlay.add_child(app.settings_margin)

	settings_panel = app._panel_container(Color("#080817", 0.98), VisualStyle.PINK)
	settings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.settings_margin.add_child(settings_panel)

	app.settings_menu = SettingsMenuScript.new()
	app.settings_menu.visible = false
	app.settings_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.settings_menu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.settings_menu.setup(app.user_settings)
	app.settings_menu.cancel_requested.connect(app.close_settings_menu)
	app.settings_menu.settings_applied.connect(app.settings.on_settings_applied)
	app.settings_menu.reset_tips_requested.connect(app.coach_guidance.on_reset_coach_tips_requested)
	app.settings_menu.copy_diagnostics_requested.connect(app.settings.copy_diagnostics)
	app.settings_menu.open_save_folder_requested.connect(app.settings.open_save_folder)
	if not FoundationMain.PersistencePathsScript.distribution_build():
		app.settings_menu.game_library_requested.connect(app.settings.on_settings_game_library_requested)
		app.settings_menu.environment_library_requested.connect(app.room_workshop.on_settings_environment_library_requested)
		app.settings_menu.booster_box_requested.connect(app._on_settings_booster_box_requested)
	settings_panel.add_child(app.settings_menu)
	layout_settings_overlay()


func build_event_choice_popup_overlay() -> void:
	app.event_choice_popup_overlay = Control.new()
	app.event_choice_popup_overlay.visible = false
	app.event_choice_popup_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.event_choice_popup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.event_choice_popup_overlay.gui_input.connect(app.popup_choices.on_event_choice_popup_overlay_gui_input)
	app.add_child(app.event_choice_popup_overlay)

	app.rourke_call_scrim = ColorRect.new()
	app.rourke_call_scrim.color = Color("#050511", 0.78)
	app.rourke_call_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app.rourke_call_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.event_choice_popup_overlay.add_child(app.rourke_call_scrim)

	app.event_choice_popup_panel = app._panel_container(Color("#080817", 0.98), VisualStyle.AMBER)
	app.event_choice_popup_panel.custom_minimum_size = Vector2(FoundationMain.EVENT_CHOICE_POPUP_BASE_SIZE.x, VisualStyle.FLEXIBLE_SIZE)
	app.event_choice_popup_panel.clip_contents = true
	app.event_choice_popup_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	app.event_choice_popup_overlay.add_child(app.event_choice_popup_panel)

	app.event_choice_popup_scroll = ScrollContainer.new()
	app.event_choice_popup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app.event_choice_popup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app.event_choice_popup_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	app.event_choice_popup_panel.add_child(app.event_choice_popup_scroll)

	app.event_choice_popup_content_stack = VBoxContainer.new()
	app.event_choice_popup_content_stack.add_theme_constant_override("separation", 7)
	app.event_choice_popup_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_scroll.add_child(app.event_choice_popup_content_stack)

	var title_zone := HBoxContainer.new()
	title_zone.add_theme_constant_override("separation", VisualStyle.SPACE_3)
	title_zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_content_stack.add_child(title_zone)
	event_choice_popup_icon = TextureRect.new()
	event_choice_popup_icon.texture = FoundationMain.UIArtScript.icon("alert")
	event_choice_popup_icon.custom_minimum_size = VisualStyle.ICON_MEDIUM
	event_choice_popup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	event_choice_popup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_zone.add_child(event_choice_popup_icon)
	app.event_choice_popup_title_label = app._label("Offer", VisualStyle.TYPE_HEADING)
	app._set_control_font_color(app.event_choice_popup_title_label, VisualStyle.YELLOW)
	app.event_choice_popup_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	app.event_choice_popup_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	app.event_choice_popup_title_label.max_lines_visible = 1
	app.event_choice_popup_title_label.clip_text = true
	app.event_choice_popup_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_zone.add_child(app.event_choice_popup_title_label)

	app.event_choice_popup_summary_label = app._label("", 12)
	app._set_control_font_color(app.event_choice_popup_summary_label, VisualStyle.CYAN)
	app.event_choice_popup_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	app.event_choice_popup_summary_label.max_lines_visible = FoundationMain.EVENT_CHOICE_SUMMARY_MAX_LINES
	app.event_choice_popup_summary_label.clip_text = true
	app.event_choice_popup_summary_label.custom_minimum_size.y = FoundationMain.EVENT_CHOICE_SUMMARY_MIN_HEIGHT
	app.event_choice_popup_content_stack.add_child(app.event_choice_popup_summary_label)

	var separator := HSeparator.new()
	app.event_choice_popup_content_stack.add_child(separator)

	app.event_choice_popup_choices_list = VBoxContainer.new()
	app.event_choice_popup_choices_list.add_theme_constant_override("separation", 8)
	app.event_choice_popup_choices_list.custom_minimum_size.x = FoundationMain.EVENT_CHOICE_POPUP_BASE_SIZE.x - float(VisualStyle.SPACE_6 * 2)
	app.event_choice_popup_choices_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_content_stack.add_child(app.event_choice_popup_choices_list)


func build_talk_dock() -> void:
	app.talk_dock = app.TalkDockScript.new()
	app.talk_dock.choice_requested.connect(Callable(app, "_on_talk_dock_choice_requested"))
	app.talk_dock.occupied_rect_changed.connect(Callable(app, "_on_talk_dock_occupied_rect_changed"))
	app.talk_dock.conversation_active_changed.connect(Callable(app, "_on_talk_dock_conversation_active_changed"))
	app.talk_dock.body_reveal_completed.connect(app._request_crystal_ball_refresh, Object.CONNECT_DEFERRED)
	app.add_child(app.talk_dock)
	app.call_deferred("_on_talk_dock_occupied_rect_changed", Rect2())


func build_item_found_popup() -> void:
	app.item_found_popup = app.ItemFoundPopupScript.new()
	app.item_found_popup.display_started.connect(Callable(app, "_on_item_found_display_started"))
	app.item_found_popup.display_finished.connect(Callable(app, "_on_item_found_display_finished"))
	app.add_child(app.item_found_popup)


func build_coach_overlay() -> void:
	app.crystal_ball_reveal = CrystalBallRevealScript.new()
	app.add_child(app.crystal_ball_reveal)
	app.crystal_ball_reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.crystal_ball_reveal.configure(FoundationMain.CrystalBallServiceScript.data("config").get("reveal", {}))
	app.crystal_ball_reveal.closed.connect(app.inventory_ui.on_crystal_ball_closed)
	app.crystal_ball_reveal.ask_again_requested.connect(app.inventory_ui.on_crystal_ball_ask_again)
	app.get_window().size_changed.connect(app._render_crystal_ball_chip)
	app.structured_hud.crystal_ball_chip.pressed.connect(app._on_portrait_hud_button_pressed.bind(app._open_crystal_ball))
	app.coach_overlay = app.CoachOverlayScript.new()
	app.coach_overlay.lesson_seen.connect(app.coach_guidance.on_coach_lesson_seen)
	app.coach_overlay.lesson_completed.connect(app.coach_guidance.on_coach_lesson_completed)
	app.coach_overlay.dialogue_requested.connect(app.coach_guidance.on_coach_dialogue_requested)
	app.add_child(app.coach_overlay)
	app.coach_overlay.set_tutorial_input_owner(app.talk_dock)
	app.coach_overlay.set_lessons(app.library.tutorial_lessons if app.library != null else [])
	app.coach_overlay.restore_seen(app.profile_inventory.tips_seen if app.profile_inventory != null else {})
	app.coach_overlay.set_tips_enabled(app.user_settings == null or app.user_settings.coach_tips_enabled)


func build_conclusion_animation_overlay() -> void:
	app.conclusion_animation_overlay = Control.new()
	app.conclusion_animation_overlay.visible = false
	app.conclusion_animation_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.conclusion_animation_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app.add_child(app.conclusion_animation_overlay)


func build_world_map_overlay() -> void:
	ensure_world_map_overlay_controller()
	app.world_map_overlay = Control.new()
	app.world_map_overlay.name = "WorldMapOverlay"
	app.world_map_overlay.visible = false
	app.world_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.world_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.world_map_overlay.visibility_changed.connect(app.travel_transition.sync_room_paint_cover)
	app.add_child(app.world_map_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.world_map_overlay.add_child(dim)

	world_map_panel = PanelContainer.new()
	world_map_panel.add_theme_stylebox_override("panel", FoundationMain.MapVenueCard.surface(FoundationMain.MapVenueCard.INK, FoundationMain.MapVenueCard.EDGE, 8, 8, 8))
	world_map_panel.custom_minimum_size = Vector2.ZERO
	world_map_panel.anchor_left = 0.5
	world_map_panel.anchor_top = 0.5
	world_map_panel.anchor_right = 0.5
	world_map_panel.anchor_bottom = 0.5
	world_map_panel.offset_left = -430
	world_map_panel.offset_top = -270
	world_map_panel.offset_right = 430
	world_map_panel.offset_bottom = 270
	app.world_map_overlay.add_child(world_map_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	world_map_panel.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root.add_child(header)

	var map_name := app._label("City map", 22)
	map_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	map_name.add_theme_font_override("font", FoundationMain.MapVenueCard.DISPLAY)
	app._set_control_font_color(map_name, FoundationMain.MapVenueCard.PAPER)
	header.add_child(map_name)
	app.world_map_title_label = app._label("", 13)
	app.world_map_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	app.world_map_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.world_map_title_label.max_lines_visible = 1
	app.world_map_title_label.clip_text = true
	app.world_map_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	app._set_control_font_color(app.world_map_title_label, FoundationMain.MapVenueCard.MUTED)
	header.add_child(app.world_map_title_label)
	app.city_destinations_menu = MenuButton.new()
	app.city_destinations_menu.flat = false
	app.city_destinations_menu.focus_mode = Control.FOCUS_ALL
	app.city_destinations_menu.add_theme_color_override("font_color", Color("#ffcf81"))
	app.city_destinations_menu.tooltip_text = "Select a reachable stop to preview its route"
	header.add_child(app.city_destinations_menu)
	app.city_destinations_menu.get_popup().index_pressed.connect(func(index: int):
		app.city_travel.select_world_map_node(str(app.city_destinations_menu.get_popup().get_item_metadata(index))))
	app.city_overview_button = app._button("All stops", func():
		app._clear_world_map_selection()
		app.world_map_nodes_layer.show_all_stops())
	app.city_overview_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(app.city_overview_button)
	app.city_view_menu = MenuButton.new()
	app.city_view_menu.text = "View angle  ▾"
	app.city_view_menu.tooltip_text = "Adjust tilt or bearing. Right-drag the map to orbit."
	app.city_view_menu.focus_mode = Control.FOCUS_ALL
	header.add_child(app.city_view_menu)
	var angle_menu := app.city_view_menu.get_popup()
	angle_menu.hide_on_item_selection = false
	angle_menu.add_item("Current angle", 6)
	angle_menu.set_item_disabled(0, true)
	angle_menu.add_separator()
	var commands := ["More street-level  −8°", "More top-down  +8°", "Rotate left  15°", "Rotate right  15°", "Fit route or city", "Reset angle"]
	for command in commands.size():
		angle_menu.add_item(commands[command], command)
	angle_menu.add_separator()
	angle_menu.add_item("Zoom in", 7)
	angle_menu.add_item("Zoom out", 8)
	var show_angles := func():
		var angles: Vector2 = app.world_map_nodes_layer.view_angles()
		angle_menu.set_item_text(0, "%d° tilt   ·   %d° bearing" % [roundi(angles.x), roundi(fposmod(angles.y, 360.0)) % 360])
	angle_menu.about_to_popup.connect(show_angles)
	angle_menu.id_pressed.connect(func(command: int):
		app.world_map_nodes_layer.adjust_view(command)
		show_angles.call()
		if command == 4:
			angle_menu.hide())


	app.world_map_close_button = app._button("Close", Callable(app, "close_world_map"))
	app.world_map_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	app.world_map_close_button.text = "×  Close"
	app.world_map_close_button.custom_minimum_size = Vector2(76, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	header.add_child(app.world_map_close_button)
	for control: Button in [app.city_destinations_menu, app.city_overview_button, app.city_view_menu, app.world_map_close_button]:
		FoundationMain.MapVenueCard.style_button(control)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	app.world_map_holder = Control.new()
	app.world_map_holder.name = "WorldMapHolder"
	app.world_map_holder.custom_minimum_size = Vector2.ZERO
	app.world_map_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.world_map_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.world_map_holder.clip_contents = true
	app.world_map_holder.mouse_filter = Control.MOUSE_FILTER_STOP
	app.world_map_holder.gui_input.connect(app._on_world_map_holder_gui_input)
	body.add_child(app.world_map_holder)

	app.world_map_nodes_layer = app.WorldMapCanvasScript.new()
	app.world_map_nodes_layer.custom_minimum_size = Vector2.ZERO
	app.world_map_nodes_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.world_map_nodes_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if app.world_map_nodes_layer.has_signal("layout_changed"):
		app.world_map_nodes_layer.connect("layout_changed", Callable(app, "_on_world_map_canvas_layout_changed"))
	app.world_map_holder.add_child(app.world_map_nodes_layer)

	app.world_map_detail_popup = FoundationMain.MapVenueCard.new()
	app.world_map_detail_popup.name = "WorldMapDetailPopup"
	app.world_map_detail_popup.custom_minimum_size = Vector2(340, 0)
	app.world_map_detail_popup.size = Vector2(340, 0)
	app.world_map_detail_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	app.world_map_detail_popup.visible = false
	app.world_map_holder.add_child(app.world_map_detail_popup)

	app.world_map_badge_slot = app.world_map_detail_popup.badges
	app.world_map_detail_label = app.world_map_detail_popup.details
	app.world_map_confirm_button = app._button("Travel", app.city_travel.queue_player_map_travel)
	app.world_map_confirm_button.custom_minimum_size = Vector2(84, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	app.world_map_confirm_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	FoundationMain.MapVenueCard.style_button(app.world_map_confirm_button, true)
	app.world_map_detail_popup.footer.add_child(app.world_map_confirm_button)
	app.world_map_detail_popup.minimum_size_changed.connect(app._on_world_map_canvas_layout_changed)
	app.world_map_detail_label.minimum_size_changed.connect(app._on_world_map_canvas_layout_changed)
	app.world_map_overlay_controller.configure_nodes(app.world_map_overlay, app.world_map_holder, app.world_map_nodes_layer, app.world_map_title_label, app.world_map_detail_popup, app.world_map_badge_slot, app.world_map_confirm_button, app.world_map_close_button)
	layout_world_map_panel()


func ensure_world_map_overlay_controller() -> void:
	if app.world_map_overlay_controller == null:
		app.world_map_overlay_controller = app.WorldMapOverlayControllerScript.new()
		app.world_map_overlay_controller.node_pressed.connect(Callable(app, "select_world_map_node"))
	app.world_map_overlay_controller.set_small_screen_mode(app.ui_style.is_small_screen())


func _modal_viewport_size(override_size: Vector2 = Vector2.ZERO) -> Vector2:
	if override_size.x > 0.0 and override_size.y > 0.0:
		return override_size
	if app.world_map_overlay != null and app.world_map_overlay.size.x > 0.0 and app.world_map_overlay.size.y > 0.0:
		return app.world_map_overlay.size
	return app.get_viewport_rect().size


func _bounded_centered_modal_rect(viewport_size: Vector2, maximum_size: Vector2, margin: Vector2) -> Rect2:
	var available := Vector2(maxf(1.0, viewport_size.x - margin.x * 2.0), maxf(1.0, viewport_size.y - margin.y * 2.0))
	var modal_size := Vector2(minf(maximum_size.x, available.x), minf(maximum_size.y, available.y))
	return Rect2((viewport_size - modal_size) * 0.5, modal_size)


func _world_map_panel_rect_for_viewport(viewport_size: Vector2) -> Rect2:
	var compact := app.ui_style.is_small_screen() or viewport_size.x < 960.0 or viewport_size.y < 540.0
	var margin := Vector2(12.0, 12.0) if compact else Vector2(24.0, 24.0)
	var preferred := Vector2(860,540) if app._is_meta_session() else Vector2(1220,690)
	return _bounded_centered_modal_rect(viewport_size, preferred, margin)


func _run_menu_panel_rect_for_viewport(viewport_size: Vector2) -> Rect2:
	return _bounded_centered_modal_rect(viewport_size, Vector2(540.0, 430.0), Vector2(12.0, 12.0))


func _run_journal_panel_rect_for_viewport(viewport_size: Vector2) -> Rect2:
	return _bounded_centered_modal_rect(viewport_size, Vector2(720.0, 560.0), Vector2(12.0, 12.0))


func layout_run_menu_panel() -> void:
	if run_menu_panel == null:
		return
	var viewport_size := app.run_menu_overlay.size if app.run_menu_overlay != null and app.run_menu_overlay.size.x > 0.0 and app.run_menu_overlay.size.y > 0.0 else _modal_viewport_size()
	var rect := _run_menu_panel_rect_for_viewport(viewport_size)
	run_menu_panel.position = rect.position
	run_menu_panel.size = rect.size


func clamp_run_menu_action_visibility(action: Control) -> void:
	if app.run_menu_scroll == null or action == null or not is_instance_valid(action) or not app.run_menu_scroll.is_ancestor_of(action):
		return
	var viewport_rect := app.run_menu_scroll.get_global_rect()
	var action_rect := action.get_global_rect()
	var correction := 0.0
	if action_rect.position.y < viewport_rect.position.y:
		correction = action_rect.position.y - viewport_rect.position.y
	elif action_rect.end.y > viewport_rect.end.y:
		correction = action_rect.end.y - viewport_rect.end.y
	if not is_zero_approx(correction):
		app.run_menu_scroll.scroll_vertical += int(round(correction))


func layout_run_journal_panel() -> void:
	if app.run_journal_panel == null:
		return
	var viewport_size := app.run_journal_overlay.size if app.run_journal_overlay != null and app.run_journal_overlay.size.x > 0.0 and app.run_journal_overlay.size.y > 0.0 else _modal_viewport_size()
	var rect := _run_journal_panel_rect_for_viewport(viewport_size)
	app.run_journal_panel.position = rect.position
	app.run_journal_panel.size = rect.size


func _settings_panel_rect_for_viewport(viewport_size: Vector2) -> Rect2:
	var compact := app.ui_style.is_small_screen() or viewport_size.x < 960.0 or viewport_size.y < 540.0
	var horizontal_margin := 72.0 if compact else minf(220.0, maxf(24.0, (viewport_size.x - 480.0) * 0.5))
	if FoundationMain.MobileViewportPolicyScript.portrait_layout(viewport_size):
		horizontal_margin = 12.0
	var vertical_margin := 12.0 if compact else 48.0
	return Rect2(Vector2(horizontal_margin, vertical_margin), Vector2(maxf(1.0, viewport_size.x - horizontal_margin * 2.0), maxf(1.0, viewport_size.y - vertical_margin * 2.0)))


func layout_world_map_panel() -> void:
	if world_map_panel == null:
		return
	var viewport_size := _modal_viewport_size()
	var rect := _world_map_panel_rect_for_viewport(viewport_size)
	world_map_panel.custom_minimum_size = Vector2.ZERO
	world_map_panel.anchor_left = 0.5
	world_map_panel.anchor_top = 0.5
	world_map_panel.anchor_right = 0.5
	world_map_panel.anchor_bottom = 0.5
	world_map_panel.offset_left = -rect.size.x * 0.5
	world_map_panel.offset_top = -rect.size.y * 0.5
	world_map_panel.offset_right = rect.size.x * 0.5
	world_map_panel.offset_bottom = rect.size.y * 0.5
	if app.world_map_holder != null:
		app.world_map_holder.custom_minimum_size = Vector2.ZERO
	if app.world_map_nodes_layer != null:
		app.world_map_nodes_layer.custom_minimum_size = Vector2.ZERO
	if app.world_map_overlay_controller != null:
		app.world_map_overlay_controller.reset_button_layout()


func layout_settings_overlay() -> void:
	if app.settings_margin == null:
		return
	var viewport_size := _modal_viewport_size()
	var rect := _settings_panel_rect_for_viewport(viewport_size)
	if app.settings_menu != null:
		app.settings_menu.apply_viewport_layout(viewport_size)
	app.settings_margin.add_theme_constant_override("margin_left", int(round(rect.position.x)))
	app.settings_margin.add_theme_constant_override("margin_right", int(round(viewport_size.x - rect.end.x)))
	app.settings_margin.add_theme_constant_override("margin_top", int(round(rect.position.y)))
	app.settings_margin.add_theme_constant_override("margin_bottom", int(round(viewport_size.y - rect.end.y)))


func sync_world_map_overlay_controller_from_host() -> void:
	ensure_world_map_overlay_controller()
	app.world_map_overlay_controller.sync_from_host(app.selected_world_map_node_id, app.selected_travel_target_id, app.selected_travel_label, app.world_map_snapshot_cache_key, app.world_map_canvas_snapshot_key)


func sync_world_map_overlay_controller_to_host() -> void:
	if app.world_map_overlay_controller == null:
		return
	var state: Dictionary = app.world_map_overlay_controller.export_state()
	app.selected_world_map_node_id = str(state.get("selected_node_id", ""))
	app.selected_travel_target_id = str(state.get("selected_travel_target_id", ""))
	app.selected_travel_label = str(state.get("selected_travel_label", ""))
	app.world_map_snapshot_cache_key = str(state.get("snapshot_cache_key", app.world_map_snapshot_cache_key))
	app.world_map_canvas_snapshot_key = str(state.get("canvas_snapshot_key", app.world_map_canvas_snapshot_key))


func build_career_stats_screen(parent: Node) -> void:
	app.career_stats_screen = CareerStatsScreenScript.new()
	app.career_stats_screen.visible = false
	app.career_stats_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.career_stats_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.career_stats_screen.close_requested.connect(app.close_career_stats_screen)
	parent.add_child(app.career_stats_screen)


func build_run_menu_overlay() -> void:
	app.run_menu_overlay = Control.new()
	app.run_menu_overlay.visible = false
	app.run_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.run_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.add_child(app.run_menu_overlay)

	var shade := Panel.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#03030a", 0.84), VisualStyle.CYAN_2, 1))
	app.run_menu_overlay.add_child(shade)

	run_menu_panel = app._panel_container(Color("#080817", 0.98), VisualStyle.CYAN)
	run_menu_panel.custom_minimum_size = Vector2.ZERO
	run_menu_panel.clip_contents = true
	run_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	app.run_menu_overlay.add_child(run_menu_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	run_menu_panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(stack)

	run_menu_header = VBoxContainer.new()
	run_menu_header.add_theme_constant_override("separation", 6)
	run_menu_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(run_menu_header)

	var title := app._label("Run Menu", 24)
	app._set_control_font_color(title, VisualStyle.YELLOW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_menu_header.add_child(title)

	app.run_menu_status_label = app._label("", 13)
	app._set_control_font_color(app.run_menu_status_label, VisualStyle.CYAN_2)
	app.run_menu_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app.run_menu_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	app.run_menu_status_label.custom_minimum_size = Vector2(0, 50)
	run_menu_header.add_child(app.run_menu_status_label)

	app.run_menu_scroll = ScrollContainer.new()
	app.run_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app.run_menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	app.run_menu_scroll.follow_focus = true
	app.run_menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.run_menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(app.run_menu_scroll)

	var scroll_stack := VBoxContainer.new()
	scroll_stack.add_theme_constant_override("separation", 10)
	scroll_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.run_menu_scroll.add_child(scroll_stack)

	var slot_note := app._label("Resume Slot: one local save. Save overwrites it; Load replaces this run from it.", 12)
	app._set_control_font_color(slot_note, VisualStyle.SOFT)
	slot_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var button_grid := GridContainer.new()
	button_grid.columns = 2
	button_grid.add_theme_constant_override("h_separation", 10)
	button_grid.add_theme_constant_override("v_separation", 10)
	button_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_stack.add_child(button_grid)

	app.run_menu_resume_button = app._button("Resume", Callable(app, "close_run_menu"))
	app.run_menu_resume_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_resume_button)
	app.run_menu_save_button = app._button("Save", Callable(app, "save_run_from_menu"))
	app.run_menu_save_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_save_button)
	app.run_menu_load_button = app._button("Load", Callable(app, "load_run_from_menu"))
	app.run_menu_load_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_load_button)
	app.run_menu_journal_button = app._button("Journal", Callable(app, "open_run_journal"))
	app.run_menu_journal_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_journal_button)
	app.run_menu_settings_button = app._button("Settings", Callable(app, "open_settings_menu"))
	app.run_menu_settings_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_settings_button)
	app.run_menu_abandon_button = app._button("Abandon Run", Callable(app, "abandon_run_from_menu"))
	app.run_menu_abandon_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_abandon_button)
	app.run_menu_main_menu_button = app._button("Main Menu", Callable(app, "return_to_main_menu"))
	app.run_menu_main_menu_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_main_menu_button)
	app.run_menu_skip_tutorial_button = app._button("Skip Lessons", Callable(app, "request_skip_tutorial"))
	app.run_menu_skip_tutorial_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_skip_tutorial_button)
	app.run_menu_family_repay_button = app._button("Repay Family Loan", Callable(app, "repay_family_loan_from_menu"))
	app.run_menu_family_repay_button.custom_minimum_size = Vector2(0, FoundationMain.SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	button_grid.add_child(app.run_menu_family_repay_button)
	app.run_menu_action_controls = [
		app.run_menu_resume_button,
		app.run_menu_save_button,
		app.run_menu_load_button,
		app.run_menu_journal_button,
		app.run_menu_settings_button,
		app.run_menu_abandon_button,
		app.run_menu_main_menu_button,
		app.run_menu_skip_tutorial_button,
		app.run_menu_family_repay_button,
	]
	for action_control in app.run_menu_action_controls:
		if action_control != null:
			action_control.focus_entered.connect(Callable(app, "_on_run_menu_action_focus_entered").bind(action_control))
	scroll_stack.add_child(slot_note)
	scroll_stack.add_child(_attribute_glyph_legend_panel())

	app.tutorial_skip_dialog = ConfirmationDialog.new()
	app.tutorial_skip_dialog.title = "Skip the lessons?"
	app.tutorial_skip_dialog.dialog_text = "End this guided run? You can replay Lessons from the main menu."
	app.tutorial_skip_dialog.ok_button_text = "Skip Lessons"
	app.tutorial_skip_dialog.cancel_button_text = "Continue Lesson"
	app.tutorial_skip_dialog.confirmed.connect(app.main_menu.confirm_skip_tutorial)
	app.ui_style.style_confirmation_dialog(app.tutorial_skip_dialog)
	app.add_child(app.tutorial_skip_dialog)
	layout_run_menu_panel()


func _attribute_glyph_legend_panel() -> Control:
	var panel := app._panel_container(VisualStyle.DARK_2, VisualStyle.CYAN_2)
	panel.custom_minimum_size = Vector2(0, 72)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 3)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(stack)
	var title := app._label("Glyph Legend", 11)
	app._set_control_font_color(title, VisualStyle.CYAN)
	stack.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 36)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	scroll.add_child(row)
	for entry_value in FoundationMain.AttributeBadgesScript.legend_entries():
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.tooltip_text = str(entry.get("description", entry.get("label", "")))
		var badge: Dictionary = entry.get("badge", {}) if typeof(entry.get("badge", {})) == TYPE_DICTIONARY else {}
		FoundationMain.AttributeBadgeRowScript.warm_cache([badge], 16)
		cell.add_child(FoundationMain.AttributeBadgeRowScript.control_row([badge], 16))
		row.add_child(cell)
	return panel


func build_run_report_screen(parent: BoxContainer) -> void:
	app.run_report_screen = app.RunReportScreenScript.new()
	app.run_report_screen.visible = false
	app.run_report_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.run_report_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.run_report_screen.new_run_requested.connect(app.main_menu.on_run_report_new_run_requested)
	app.run_report_screen.home_requested.connect(app.main_menu.on_run_report_home_requested)
	app.run_report_screen.main_menu_requested.connect(app.main_menu.on_run_report_main_menu_requested)
	app.run_report_screen.copy_seed_requested.connect(app.main_menu.on_run_report_copy_seed_requested)
	app.run_report_screen.bag_claim_requested.connect(app.claim_victory_collection_bag)
	app.run_report_screen.take_home_item_claim_requested.connect(app.claim_victory_container_item)
	parent.add_child(app.run_report_screen)
	app.loss_closeout = FoundationMain.LossCloseoutScript.new()
	app.run_screen.add_child(app.loss_closeout)
	app.loss_closeout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.loss_closeout.reveal_report.connect(func():
		if app._is_failure_screen() and app.loss_closeout.run_id == app.run_state.get_instance_id():
			app.run_report_model_key = ""
			app.run_ending.render_run_report()
			app.run_report_screen.new_run_button.grab_focus())
	app.victory_checkout = FoundationMain.VictoryCheckoutScript.new()
	app.victory_checkout.hide()
	app.victory_checkout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(app.victory_checkout)
	app.victory_checkout.claim_requested.connect(app.run_ending.checkout_victory_keepsake)
	app.victory_checkout.retry_requested.connect(app.run_ending.retry_victory_checkout)
	app.victory_checkout.payout_sound.connect(app._play_environment_audio_cue)
	app.victory_checkout.report_requested.connect(func():
		app.victory_prize_intro_run_id = 0
		app.victory_checkout.reset()
		app.run_report_model_key = ""
		app.run_ending.render_run_report())
