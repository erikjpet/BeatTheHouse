extends RefCounted

const SettingsMenuScript := preload("res://scripts/ui/settings_menu.gd")

var app: FoundationMain
var user_settings_load_outcome: Dictionary = {}
var mobile_viewport_policy_applying := false


func _init(scene: FoundationMain) -> void:
	app = scene


func initialize_user_settings() -> void:
	app.user_settings = FoundationMain.UserSettingsScript.new()
	user_settings_load_outcome = app.user_settings.load()
	app.selected_home_type_id = app.user_settings.selected_home_type_id
	VisualStyle.set_high_contrast_enabled(app.user_settings.high_contrast)
	app.user_settings.apply()


func _mobile_viewport_platform_supported() -> bool:
	return OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")


func initialize_mobile_viewport_policy() -> void:
	var window := app.get_window()
	if window == null:
		return
	var callback := Callable(app, "_apply_mobile_viewport_policy")
	if not window.size_changed.is_connected(callback):
		window.size_changed.connect(callback, CONNECT_DEFERRED)
	apply_mobile_viewport_policy()


func apply_mobile_viewport_policy() -> void:
	if mobile_viewport_policy_applying or not app.is_inside_tree():
		return
	var window := app.get_window()
	if window == null or window.size.x <= 0 or window.size.y <= 0:
		return
	var authored := Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	)
	var target: Vector2i = FoundationMain.MobileViewportPolicyScript.target_size(window.size, _mobile_viewport_platform_supported(), authored)
	if is_instance_valid(app.crystal_ball_reveal) and app.crystal_ball_reveal.is_open():
		var pixels := FoundationMain.MobileViewportPolicyScript.presentation_size(window, Vector2(authored))
		if FoundationMain.MobileViewportPolicyScript.portrait_layout(pixels):
			target = Vector2i(480, roundi(480.0 * pixels.y / pixels.x))
	if window.content_scale_size == target:
		return
	mobile_viewport_policy_applying = true
	window.content_scale_size = target
	mobile_viewport_policy_applying = false
	app._apply_mobile_start_layout()
	app._invalidate_run_screen_layout()
	app._apply_run_screen_layout()


func cancel_portrait_start_pointer(event: InputEvent) -> void:
	if not portrait_start_pointer_guard_active():
		return
	var pointer_press := (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed)
	if pointer_press or ((event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()):
		app.portrait_menu_pointer_cancelled = false
	var canceled_touch := event is InputEventScreenTouch and (event as InputEventScreenTouch).canceled
	var canceled_mouse := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).canceled
	if canceled_touch or canceled_mouse:
		app.portrait_menu_pointer_cancelled = true


func portrait_start_pointer_guard_active() -> bool:
	if app.current_screen != FoundationMain.SCREEN_START or app.start_screen == null or not app.start_screen.is_visible_in_tree():
		return false
	return not (app.settings_overlay != null and app.settings_overlay.visible)


func on_run_hud_content_minimum_changed() -> void:
	if not app.is_inside_tree():
		return
	app._invalidate_run_screen_layout()
	if not app.run_hud_layout_settle_queued:
		app.run_hud_layout_settle_queued = true
		app.call_deferred("_settle_run_hud_layout")


func portrait_hud_pointer_guard_active() -> bool:
	return app.current_screen != FoundationMain.SCREEN_START and app.run_hud_panel != null and app.run_hud_panel.is_visible_in_tree()


func cancel_portrait_hud_pointer(event: InputEvent) -> void:
	if not portrait_hud_pointer_guard_active():
		return
	var fresh_press := (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed)
	if fresh_press or ((event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()):
		app.portrait_hud_pointer_cancelled = false
	var canceled_touch := event is InputEventScreenTouch and (event as InputEventScreenTouch).canceled
	var canceled_mouse := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).canceled
	if canceled_touch or canceled_mouse:
		app.portrait_hud_pointer_cancelled = true
	if app.structured_hud != null and app.structured_hud.time_button != null:
		app.structured_hud.time_button.set_meta("bth31_canceled_gesture", app.portrait_hud_pointer_cancelled)


func surface_user_settings_load_outcome() -> void:
	if app.settings_menu != null and app.settings_menu.has_method("set_recovery_banner"):
		app.settings_menu.call("set_recovery_banner", user_settings_load_outcome)
	var code := str(user_settings_load_outcome.get("code", ""))
	if code == "recovered_defaults":
		app._show_message("Settings could not be read. Safe defaults were restored and the original file was preserved.")
	elif code == "io_error":
		app._show_message("Settings could not be read. Safe defaults are active; check file access before saving.")
	elif code == "loaded_backup":
		app._show_message("Settings were recovered from the last good backup.")


func surface_durable_load_outcome(store_label: String, outcome: Dictionary) -> void:
	if str(outcome.get("outcome", "")) == "loaded-backup":
		app._show_message("%s was recovered from the last good backup." % store_label)


func copy_diagnostics() -> void:
	_write_support_clipboard(app.support_diagnostics_text())
	if app.settings_menu != null:
		app.settings_menu.set_support_status("Diagnostics copied.")


func _write_support_clipboard(text: String) -> void:
	DisplayServer.clipboard_set(text)


func open_save_folder() -> void:
	if not FoundationMain.SupportDiagnosticsScript.desktop_platform(OS.get_name()) or app.save_service == null:
		return
	var path := ProjectSettings.globalize_path(app.save_service.save_dir())
	if not DirAccess.dir_exists_absolute(path):
		if app.settings_menu != null:
			app.settings_menu.set_support_status("No save folder yet. Start a run and save first.")
		return
	var error := _open_support_folder(path)
	if app.settings_menu != null:
		app.settings_menu.set_support_status("Save folder opened." if error == OK else "Could not open the save folder. Try again.")


func _open_support_folder(path: String) -> Error:
	return OS.shell_open(path)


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

	var settings_panel := app._panel_container(Color("#080817", 0.98), VisualStyle.PINK)
	settings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.settings_margin.add_child(settings_panel)

	app.settings_menu = SettingsMenuScript.new()
	app.settings_menu.visible = false
	app.settings_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.settings_menu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app.settings_menu.setup(app.user_settings)
	app.settings_menu.cancel_requested.connect(app.close_settings_menu)
	app.settings_menu.settings_applied.connect(on_settings_applied)
	app.settings_menu.reset_tips_requested.connect(app.coach_guidance.on_reset_coach_tips_requested)
	app.settings_menu.copy_diagnostics_requested.connect(copy_diagnostics)
	app.settings_menu.open_save_folder_requested.connect(open_save_folder)
	if not FoundationMain.PersistencePathsScript.distribution_build():
		app.settings_menu.game_library_requested.connect(on_settings_game_library_requested)
		app.settings_menu.environment_library_requested.connect(app.room_workshop.on_settings_environment_library_requested)
		app.settings_menu.booster_box_requested.connect(app._on_settings_booster_box_requested)
	settings_panel.add_child(app.settings_menu)
	app.scene_overlays.layout_settings_overlay()


func open_settings_menu() -> void:
	if app._web_manual_save_pending:
		return
	if app.settings_menu == null or app.settings_overlay == null:
		if not app.script_loader.ensure_run_ui_built():
			return
	if app.settings_menu == null or app.settings_overlay == null:
		return
	if app._event_choice_popup_is_visible():
		return
	app.run_configuration.close_run_configuration()
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = false
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	app.settings_overlay.visible = true
	app.settings_overlay.move_to_front()
	app.scene_overlays.layout_settings_overlay()
	app.coach_guidance.sync_coach_focus_visibility()
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", app.settings_overlay)
	app.settings_menu.open()
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("refresh_scope", app.settings_overlay, app.get_viewport().gui_get_focus_owner())
	app.talk_queue.refresh_talk_dock()


func close_settings_menu() -> void:
	if app.settings_overlay != null and app.settings_overlay.visible and app.modal_focus_scope != null:
		app.modal_focus_scope.call("pop_scope", app.settings_overlay)
	if app.settings_menu != null:
		app.settings_menu.discard_draft()
		app.settings_menu.visible = false
	if app.settings_overlay != null:
		app.settings_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()
	if app.current_screen == FoundationMain.SCREEN_START:
		app.main_menu.restore_after_overlay()
	else:
		app.status_hud.refresh_run_menu()
	app.talk_queue.refresh_talk_dock()


func on_settings_applied() -> void:
	apply_mobile_viewport_policy()
	app.scene_overlays.apply_accessibility()
	if app.coach_overlay != null and app.user_settings != null:
		app.coach_overlay.set_tips_enabled(app.user_settings.coach_tips_enabled)
	if app.procedural_music_player != null and app.user_settings != null:
		app.procedural_music_player.audio_calm = bool(app.user_settings.audio_calm)
		app.game_audio.update_music()
	if app.run_state != null:
		app.room_catalog.render_foundation_snapshots()
		app._refresh_world_header()
		app.inventory_ui.refresh_active_item_slot()
		if app._run_inventory_popup_is_visible():
			app.inventory_ui.render_run_inventory_popup_contents()


func on_developer_slot_placement_shortcut_toggled(enabled: bool) -> void:
	if app.user_settings == null or FoundationMain.PersistencePathsScript.distribution_build():
		return
	app.user_settings.developer_slot_placement_mode = enabled
	if enabled:
		app.user_settings.developer_placement_mode = false
	if app.settings_menu != null:
		app.settings_menu.sync_developer_slot_placement_mode(enabled)
	if app.user_settings.save() != OK:
		app._show_message("Slot placement mode changed, but Settings could not be saved.")


func on_settings_game_library_requested() -> void:
	if not app.show_game_library_launcher:
		return
	if app.settings_menu != null:
		app.settings_menu.apply_draft("Settings saved; opening Game Library.")
	close_settings_menu()
	app.open_game_test_menu()


func on_settings_booster_box_requested(series: String) -> void:
	if FoundationMain.PersistencePathsScript.distribution_build():
		return
	if app._crt_practice_active():
		app.settings_menu.set_support_status("Leave practice to add a box to your home shelf.")
		return
	if app.meta_collection_service == null:
		app.meta_items.initialize_meta_collection()
	var result := app.meta_collection_service.grant_developer_booster(series)
	app.settings_menu.set_support_status(str(result.message))
	if result.ok and app._is_meta_session():
		app.room_catalog.render_foundation_snapshots()
		app.meta_items.refresh_meta_item_interaction()
