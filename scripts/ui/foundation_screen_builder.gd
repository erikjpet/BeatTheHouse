extends RefCounted

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const Counter := preload("res://scripts/ui/home/counter.gd")
const PixelSceneCanvasScript := preload("res://scripts/ui/pixel_scene_canvas.gd")
const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")


static func build_start_screen(host: Variant) -> void:
	# Decode the shared dialog frame while building the bar and menu controls.
	var frame_path: String = host.ui_style.CONFIRMATION_FRAME_PATH
	var loading_frame := not OS.has_feature("nothreads") and not ResourceLoader.has_cached(frame_path) \
			and ResourceLoader.load_threaded_request(frame_path, "Texture2D") == OK
	host.main_menu.ensure_main_menu_background_built()
	_build_room_actions(host)

	var menu_panel := PanelContainer.new()
	host.main_menu_panel = menu_panel
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.clip_contents = true
	menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	host.start_screen.add_child(menu_panel)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 38)
	menu_margin.add_theme_constant_override("margin_top", 24)
	menu_margin.add_theme_constant_override("margin_right", 38)
	menu_margin.add_theme_constant_override("margin_bottom", 20)
	menu_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_panel.add_child(menu_margin)

	var stack := VBoxContainer.new()
	host.start_menu_stack = stack
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_margin.add_child(stack)

	host.start_menu_controls = VBoxContainer.new()
	host.start_menu_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	host.start_menu_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.start_menu_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.start_menu_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(host.start_menu_controls)
	var portrait_actions := VBoxContainer.new()
	portrait_actions.add_theme_constant_override("separation", 10)
	portrait_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_actions.visible = false
	host.portrait_start_actions = portrait_actions
	host.start_menu_controls.add_child(portrait_actions)

	host.run_config_panel = host._panel_container(Color("#20212b", 0.98), Color("#ad7e62"))
	host.run_config_panel.visible = false
	host.run_config_panel.custom_minimum_size = Vector2(760, 292)
	host.run_config_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.run_config_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.start_menu_controls.add_child(host.run_config_panel)
	host.start_menu_controls.visibility_changed.connect(host.run_configuration.sync_main_menu_actions)
	host.run_config_panel.visibility_changed.connect(host.run_configuration.sync_main_menu_actions)
	var config_margin := MarginContainer.new()
	config_margin.add_theme_constant_override("margin_left", 18)
	config_margin.add_theme_constant_override("margin_top", 14)
	config_margin.add_theme_constant_override("margin_right", 18)
	config_margin.add_theme_constant_override("margin_bottom", 14)
	host.run_config_panel.add_child(config_margin)
	host.run_config_content_stack = VBoxContainer.new()
	host.run_config_content_stack.add_theme_constant_override("separation", 10)
	host.run_config_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_config_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	config_margin.add_child(host.run_config_content_stack)
	var config_header := HBoxContainer.new()
	host.run_config_content_stack.add_child(config_header)
	var config_title: Label = host._label("Run Setup", VisualStyle.TYPE_HEADING)
	config_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_control_font_color(config_title, Color("#f1d9ac"))
	config_header.add_child(config_title)
	var config_done: Button = host._button("Back to Bar", host._portrait_menu_callback(Callable(host, "close_run_configuration")))
	config_done.custom_minimum_size = Vector2(128, 44)
	config_done.size_flags_horizontal = Control.SIZE_SHRINK_END
	config_header.add_child(config_done)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	host.run_config_content_stack.add_child(seed_row)
	var seed_label: Label = host._label("Seed", VisualStyle.TYPE_BODY_LARGE)
	seed_label.custom_minimum_size = Vector2(72, 44)
	seed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seed_row.add_child(seed_label)
	host.seed_input = LineEdit.new()
	host.seed_input.text = host.run_configuration.generate_menu_seed_text()
	host.seed_input.placeholder_text = "Enter run seed"
	host.seed_input.tooltip_text = "Set a deterministic seed for the next new run."
	host.seed_input.custom_minimum_size = Vector2(0, 44)
	host.seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_control_font_color(host.seed_input, VisualStyle.WHITE)
	host.seed_input.add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color("#181a24"), Color("#786266"), 1))
	host.seed_input.add_theme_stylebox_override("focus", VisualStyle.pixel_box(Color("#211d25"), Color("#efd8ab"), 2))
	seed_row.add_child(host.seed_input)
	host.seed_status_label = host._label("", VisualStyle.TYPE_SMALL)
	host.seed_status_label.visible = false
	host.seed_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	host._set_control_font_color(host.seed_status_label, VisualStyle.YELLOW)
	host.run_config_content_stack.add_child(host.seed_status_label)
	var config_actions := HBoxContainer.new()
	config_actions.add_theme_constant_override("separation", 10)
	host.run_config_content_stack.add_child(config_actions)
	host.content_group_config_button = host._button("RUN CONTENT", host._portrait_menu_callback(Callable(host, "toggle_content_group_config")))
	host.content_group_config_button.tooltip_text = "Choose which content groups can appear"
	host.content_group_config_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	config_actions.add_child(host.content_group_config_button)
	host.challenge_select_button = host._button("CHALLENGES", host._portrait_menu_callback(Callable(host, "toggle_challenge_selection")))
	host.challenge_select_button.tooltip_text = "Choose an authored challenge"
	host.challenge_select_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	config_actions.add_child(host.challenge_select_button)
	host.delete_saved_run_button = host._button("DELETE SAVED RUN", host._portrait_menu_callback(host.main_menu.request_delete_saved_run))
	host.delete_saved_run_button.tooltip_text = "Permanently remove the current resume slot"
	host.delete_saved_run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	config_actions.add_child(host.delete_saved_run_button)
	host.run_config_start_button = host._button("START NEW RUN", host._portrait_menu_callback(host.run_start.queue_player_start.bind(host.main_menu.on_start_pressed.bind(true))))
	host.run_config_start_button.tooltip_text = "Start a new run with this seed, content, and challenge configuration"
	host.run_config_start_button.custom_minimum_size = Vector2(0, 48)
	host.run_config_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for button: Button in [config_done, host.content_group_config_button, host.challenge_select_button, host.delete_saved_run_button, host.run_config_start_button]:
		var fill := Color("#253d35") if button == host.run_config_start_button else Color("#292936")
		if button == host.delete_saved_run_button:
			fill = Color("#382630")
		_style_run_setup_button(button, fill)
	host.run_config_content_stack.add_child(host.run_config_start_button)

	host.start_status_label = host._label("", VisualStyle.TYPE_SMALL)
	host.start_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.start_status_label.max_lines_visible = 1
	host.start_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.start_status_label.custom_minimum_size.y = 18
	host.start_status_label.clip_text = true
	host._set_control_font_color(host.start_status_label, VisualStyle.YELLOW)
	stack.add_child(host.start_status_label)
	host.release_version_label = host._label(host._release_version_text(), 10)
	host.release_version_label.custom_minimum_size = Vector2(220, 18)
	host.release_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.release_version_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.release_version_label.clip_text = true
	host._set_control_font_color(host.release_version_label, Color("#c3b2a4"))
	stack.add_child(host.release_version_label)

	host.new_run_confirmation = ConfirmationDialog.new()
	host.new_run_confirmation.title = "Start a new run?"
	host.new_run_confirmation.dialog_text = "Your current saved run will be replaced."
	host.new_run_confirmation.ok_button_text = "Start new run"
	host.new_run_confirmation.cancel_button_text = "Keep saved run"
	host.new_run_confirmation.confirmed.connect(host.main_menu.confirm_new_run_start)
	host.new_run_confirmation.canceled.connect(host.main_menu.close_new_run_confirmation)
	host.new_run_confirmation.window_input.connect(host.main_menu.on_start_confirmation_input.bind(host.new_run_confirmation))
	var frame := ResourceLoader.load_threaded_get(frame_path) as Texture2D if loading_frame else null
	host.ui_style.style_confirmation_dialog(host.new_run_confirmation, false, frame)
	host.add_child(host.new_run_confirmation)

	host.first_lesson_choice = ConfirmationDialog.new()
	host.first_lesson_choice.title = "Your first run"
	host.first_lesson_choice.dialog_text = "Start the First Night lesson, or begin an ordinary run. You can replay Lessons later."
	host.first_lesson_choice.ok_button_text = "Start Lesson"
	host.first_lesson_choice.cancel_button_text = "Back"
	host.first_lesson_choice.dialog_hide_on_ok = false
	host.first_lesson_skip_button = host.first_lesson_choice.add_button("Skip Tutorial", true, "skip_tutorial")
	host.first_lesson_choice.confirmed.connect(host.main_menu.confirm_first_lesson_start)
	host.first_lesson_choice.canceled.connect(host.main_menu.close_first_lesson_choice)
	host.first_lesson_choice.custom_action.connect(host.main_menu.on_first_lesson_custom_action)
	host.first_lesson_choice.window_input.connect(host.main_menu.on_start_confirmation_input.bind(host.first_lesson_choice))
	host.ui_style.style_confirmation_dialog(host.first_lesson_choice)
	host.add_child(host.first_lesson_choice)

	host.save_delete_confirmation = ConfirmationDialog.new()
	host.save_delete_confirmation.title = "Delete saved run?"
	host.save_delete_confirmation.dialog_text = "This permanently deletes your current saved run."
	host.save_delete_confirmation.ok_button_text = "Delete Run"
	host.save_delete_confirmation.confirmed.connect(host.main_menu.confirm_delete_saved_run)
	host.ui_style.style_confirmation_dialog(host.save_delete_confirmation, true)
	host.add_child(host.save_delete_confirmation)

	host.leave_without_saving_confirmation = ConfirmationDialog.new()
	host.leave_without_saving_confirmation.cancel_button_text = "Keep playing"
	host.leave_without_saving_confirmation.confirmed.connect(host.confirm_leave_without_saving)
	host.leave_without_saving_confirmation.canceled.connect(host.cancel_leave_without_saving)
	host.leave_without_saving_confirmation.window_input.connect(host.main_menu.on_leave_without_saving_input)
	host.ui_style.style_confirmation_dialog(host.leave_without_saving_confirmation)
	host.add_child(host.leave_without_saving_confirmation)

	var portrait_scroll := ScrollContainer.new()
	portrait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	portrait_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	portrait_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_scroll.visible = false
	menu_margin.add_child(portrait_scroll)
	portrait_scroll.follow_focus = true
	var gesture_buttons: Array = [config_done, host.run_config_start_button]
	gesture_buttons.append_array(host.main_menu_background.navigation.get_children())
	gesture_buttons.append_array(config_actions.get_children())
	for button: BaseButton in gesture_buttons:
		button.set_meta("bth31_action_mode", button.action_mode)
		button.set_meta("bth31_mouse_filter", button.mouse_filter)
	host.portrait_start_layout = {
		"active": false, "margin": menu_margin, "stack": stack, "scroll": portrait_scroll,
		"config": host.run_config_panel, "gesture_buttons": gesture_buttons,
		"rows": [_mobile_row_pair(config_header), _mobile_row_pair(config_actions)],
	}
	host.run_configuration.panels_built.connect(host.scene_overlays.apply_accessibility)
	host._apply_mobile_start_layout()
	host.run_configuration.sync_main_menu_actions()


static func _build_room_actions(host: Variant) -> void:
	var room = host.main_menu_background
	host.new_run_button = room.add_action("play", "Play", "Begin a new run", "Start Run",
		host._portrait_menu_callback(host.run_start.queue_title_play))
	host.continue_button = host.new_run_button
	host.daily_run_button = room.add_action("daily", "Daily Challenge", "Today's hidden-seed run", "Start Challenge",
		host._portrait_menu_callback(host.run_start.queue_player_start.bind(Callable(host, "start_daily_challenge_run").bind(true))))
	host.run_config_button = room.add_action("setup", "Run Setup", "Choose the seed, rules and content.", "Open Setup",
		host._portrait_menu_callback(Callable(host, "toggle_run_configuration")))
	host.replay_tutorial_button = room.add_action("lessons", "Replay Lessons", "Revisit First Night", "Replay Lessons",
		host._portrait_menu_callback(host.run_start.queue_player_start.bind(Callable(host, "request_tutorial_replay").bind(true))))
	room.add_action("pool", "Pool Table", "Shoot a solo practice rack.", "Play Pool",
		host._portrait_menu_callback(Callable(room, "open_pool_practice")))
	host.collections_button = room.add_action("home", "Travel Home", "Visit your home", "Travel Home",
		host._portrait_menu_callback(Callable(host, "open_meta_home")))
	host.inventory_button = room.add_action("inventory", "Inventory", "Browse your items", "Open Inventory",
		host._portrait_menu_callback(Callable(host, "open_inventory_page")))
	host.career_button = room.add_action("career", "Career", "View your run records", "View Records",
		host._portrait_menu_callback(Callable(host, "open_career_stats_screen")))
	host.settings_button = room.add_action("settings", "Settings", "Adjust audio, video and controls.", "Open Settings",
		host._portrait_menu_callback(host.settings.open_settings_menu))
	host.exit_game_button = room.add_action("exit", "Exit Game", "Close the game", "Exit Game",
		host._portrait_menu_callback(Callable(host, "exit_game")))
	if host.show_game_library_launcher:
		host.ready.connect(host.room_workshop.prepare_station, CONNECT_ONE_SHOT)
		host.environment_library_button = room.add_action("environments", "Environments", "Browse the test rooms.", "Open Environments",
			host._portrait_menu_callback(Callable(host, "open_environment_test_menu")))
		host.game_library_button = room.add_action("games", "Games", "Browse the practice game library.", "Open Games",
			host._portrait_menu_callback(Callable(host, "open_game_test_menu")))


static func _style_run_setup_button(button: Button, fill: Color) -> void:
	button.add_theme_stylebox_override("normal", VisualStyle.pixel_box(fill, Color("#9c7971"), 1))
	button.add_theme_stylebox_override("hover", VisualStyle.pixel_box(fill.lightened(0.12), Color("#e0b685"), 1))
	button.add_theme_stylebox_override("pressed", VisualStyle.pixel_box(fill.darkened(0.15), Color("#e0b685"), 1))
	button.add_theme_stylebox_override("focus", VisualStyle.pixel_box(Color.TRANSPARENT, Color("#f1d9ac"), 2))
	button.add_theme_stylebox_override("disabled", VisualStyle.pixel_box(Color("#24232a"), Color("#5f5255"), 1))


static func _mobile_row_pair(row: HBoxContainer, vertical: bool = false, buttons_only: bool = false) -> Dictionary:
	var target: Container = VBoxContainer.new() if vertical else HFlowContainer.new()
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if target is HFlowContainer:
		target.add_theme_constant_override("h_separation", 8)
		target.add_theme_constant_override("v_separation", 8)
	else:
		target.add_theme_constant_override("separation", 4)
	target.visible = false
	row.get_parent().add_child(target)
	row.get_parent().move_child(target, row.get_index())
	var controls: Array = []
	for child in row.get_children():
		if not child is Control or (buttons_only and not child is BaseButton):
			continue
		controls.append(child)
	return {"active": false, "landscape": row, "portrait": target, "controls": controls, "visible": row.visible}


static func _switch_mobile_row(pair: Dictionary, enabled: bool) -> void:
	if bool(pair.get("active", false)) == enabled:
		return
	var source: Container = pair["landscape"] if enabled else pair["portrait"]
	var target: Container = pair["portrait"] if enabled else pair["landscape"]
	for value in pair["controls"]:
		var control := value as Control
		control.reparent(target, false)
	source.visible = false
	target.visible = bool(pair["visible"])
	pair["active"] = enabled


static func _set_mobile_minimum_width(host: Variant, control: Control, width: float) -> void:
	if not is_equal_approx(control.custom_minimum_size.x, width):
		control.custom_minimum_size.x = width
	var key: String = host.ACCESSIBILITY_BASE_MIN_SIZE_META
	if control.has_meta(key):
		var base: Vector2 = control.get_meta(key)
		base.x = width
		control.set_meta(key, base)


static func apply_portrait_start_layout(host: Variant, enabled: bool, canvas_width: float) -> void:
	var layout: Dictionary = host.portrait_start_layout
	if layout.is_empty():
		return
	if not is_instance_valid(layout.get("stack")) or not is_instance_valid(layout.get("margin")):
		return
	var was_enabled := bool(layout["active"])
	if not enabled and not was_enabled:
		return
	var margin := layout["margin"] as MarginContainer
	var scroll := layout["scroll"] as ScrollContainer
	var stack := layout["stack"] as VBoxContainer
	var previous_focus := host.get_viewport().gui_get_focus_owner() as Control
	if enabled != was_enabled:
		for side in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, 16 if enabled else 38)
		for side in ["top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 16 if enabled else (24 if side == "top" else 20))
		stack.reparent(scroll if enabled else margin, false)
		scroll.visible = enabled
		var intro: Control = host.start_menu_intro
		intro.reparent(stack if enabled else host.main_menu_background.stage, false)
		if enabled:
			stack.move_child(intro, 0)
		else:
			intro.position = Vector2(36, 5)
			host.main_menu_background.stage.move_child(intro, host.main_menu_background.navigation.get_index())
		host.main_menu_background.set_portrait(enabled, host.portrait_start_actions)
		var config := layout["config"] as Control
		_set_mobile_minimum_width(host, config, 0.0 if enabled else 760.0)
		config.size_flags_horizontal = Control.SIZE_EXPAND_FILL if enabled else Control.SIZE_SHRINK_CENTER
		for pair in layout["rows"]:
			_switch_mobile_row(pair, enabled)
		for value in layout["gesture_buttons"]:
			var button := value as BaseButton
			if button.get_parent() in [host.portrait_start_actions, host.main_menu_background.navigation]:
				button.set_meta(host.ACCESSIBILITY_BASE_MIN_SIZE_META, button.custom_minimum_size)
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE if enabled else int(button.get_meta("bth31_action_mode"))
			button.mouse_filter = Control.MOUSE_FILTER_PASS if enabled else int(button.get_meta("bth31_mouse_filter"))
		layout["active"] = enabled
		host.run_configuration.sync_main_menu_actions()
		if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree() and host.get_viewport().gui_get_focus_owner() == null:
			previous_focus.grab_focus()
	for value in layout["gesture_buttons"]:
		var button := value as BaseButton
		if button == null:
			continue
		host._apply_accessibility_minimum_size(button, host.ui_style.accessibility_control_scale())
		if enabled:
			var height: float = ceilf(button.custom_minimum_size.y)
			if not is_equal_approx(button.custom_minimum_size.y, height):
				button.custom_minimum_size.y = height
	var logo_width: float = host.MainMenuRoomScript.LOGO_SIZE.x
	_set_mobile_minimum_width(host, host.main_menu_logo, minf(logo_width, maxf(132.0, canvas_width - 48.0)) if enabled else logo_width)


static func _draw_hud_trim(panel: Control) -> void:
	var y := panel.size.y - 2
	for side: float in [0.0, panel.size.x - 96]:
		panel.draw_rect(Rect2(side, y - 5, 96, 6), Color(Marquee.MINT, 0.06))
		panel.draw_rect(Rect2(side, y, 96, 2), Marquee.MINT)
		var end := side + 97 if side == 0 else side - 1
		Marquee.lozenge(panel, Vector2(end, y), 3, Marquee.GOLD)


# Between nights the HUD already names the room. Fold the remaining controls
# into it on wide screens, retaining the same buttons and input connections.
static func place_room_strip(host: Variant, width: float) -> void:
	var layout: Dictionary = host.portrait_run_layout
	if layout.is_empty(): return
	var band := layout.header.landscape as HBoxContainer
	var inline: bool = host._is_meta_session() and width >= 1210 and not layout.active
	var parent: Container = layout.hud_row if inline else layout.room_stack
	if band.get_parent() != parent:
		var focus := band.get_viewport().gui_get_focus_owner()
		var restore := focus != null and band.is_ancestor_of(focus)
		band.reparent(parent, false)
		parent.move_child(band, 1)
		if restore and focus.is_visible_in_tree(): focus.grab_focus()
	band.size_flags_horizontal = Control.SIZE_SHRINK_END if inline else Control.SIZE_EXPAND_FILL
	# Reserve the feedback slot so Names and the shelf stay put between messages.
	host.environment_result_panel.get_parent().custom_minimum_size.x = 224 if inline else 0
	host.environment_result_panel.custom_minimum_size.x = 224 if inline else minf(host.RESULT_FEEDBACK_WIDTH, width * 0.34)
	host.environment_header.visible = not inline and not host._is_failure_screen() and not host._is_victory_screen()


static func apply_portrait_run_layout(host: Variant, enabled: bool, canvas_width: float) -> void:
	var layout: Dictionary = host.portrait_run_layout
	if layout.is_empty():
		return
	var scroll := layout["scroll"] as ScrollContainer
	var margin := layout["hud_margin"] as MarginContainer
	var switching := bool(layout["active"]) != enabled
	var previous_focus := host.get_viewport().gui_get_focus_owner() as Control
	var restore_hud_focus: bool = switching and previous_focus != null and host.run_hud_panel.is_ancestor_of(previous_focus)
	if switching:
		margin.reparent(scroll if enabled else host.run_hud_panel, false)
		if enabled:
			margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			margin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		else:
			margin.size_flags_horizontal = int(layout["margin_h_flags"])
			margin.size_flags_vertical = int(layout["margin_v_flags"])
		scroll.visible = enabled
		layout["active"] = enabled
	var available_width := maxf(1.0, canvas_width - float(VisualStyle.SPACE_4 * 2))
	if enabled:
		available_width = maxf(1.0, available_width - ceil(scroll.get_v_scroll_bar().get_combined_minimum_size().x))
	else:
		host.portrait_hud_pointer_cancelled = false
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if host.structured_hud != null:
		host.structured_hud.set_portrait_layout(enabled, available_width)
		configure_portrait_hud_button(host.structured_hud.time_button, enabled)
		configure_portrait_hud_button(host.structured_hud.crystal_ball_chip, enabled)
		if not enabled:
			host.structured_hud.time_button.set_meta("bth31_canceled_gesture", false)
	for button in [host.top_menu_button, host.top_settings_button, host.top_inventory_button, host.active_item_button]:
		configure_portrait_hud_button(button, enabled)
	configure_portrait_hud_button(host.delivery_action_button, enabled)
	_switch_mobile_row(layout["header"], enabled)
	if restore_hud_focus and is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree() and previous_focus.focus_mode != Control.FOCUS_NONE:
		var eligible := not (previous_focus is BaseButton and (previous_focus as BaseButton).disabled)
		if eligible and host.get_viewport().gui_get_focus_owner() == null:
			previous_focus.grab_focus()
	var current_focus := host.get_viewport().gui_get_focus_owner() as Control
	if enabled and current_focus != null and scroll.is_ancestor_of(current_focus):
		scroll.call_deferred("ensure_control_visible", current_focus)


static func configure_portrait_hud_button(button: BaseButton, enabled: bool) -> void:
	if button == null:
		return
	if not button.has_meta("bth31_hud_action_mode"):
		button.set_meta("bth31_hud_action_mode", button.action_mode)
		button.set_meta("bth31_hud_mouse_filter", button.mouse_filter)
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE if enabled else int(button.get_meta("bth31_hud_action_mode"))
	button.mouse_filter = Control.MOUSE_FILTER_PASS if enabled else int(button.get_meta("bth31_hud_mouse_filter"))


static func ensure_run_ui_built(host: Variant) -> bool:
	if not host.run_ui_built and host.screen_stack_root == null:
		host.script_loader.record_build_failure("screen_stack_root", "the run interface root")
		present_run_ui_unavailable(host)
		return false
	while not host.run_ui_built:
		if not build_next_run_ui_stage(host):
			return false
	return true


static func present_run_ui_unavailable(host: Variant) -> void:
	if host.start_status_label != null:
		host.start_status_label.text = host.RUN_UI_UNAVAILABLE_MESSAGE
	for button in [host.new_run_button, host.continue_button, host.daily_run_button, host.replay_tutorial_button, host.run_config_start_button]:
		if button is Button:
			button.disabled = true
			button.tooltip_text = host.RUN_UI_UNAVAILABLE_MESSAGE


static func build_next_run_ui_stage(host: Variant) -> bool:
	if not host.run_ui_build_failure_reason.is_empty() or not host.script_loader.ensure_run_ui_stage_scripts(host.run_ui_build_stage):
		present_run_ui_unavailable(host)
		return false
	match host.run_ui_build_stage:
		0:
			host.run_screen = Control.new()
			host.run_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
			host.run_screen.clip_contents = true
			host.run_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			host.run_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
			host.run_screen.visible = false
			host.screen_stack_root.add_child(host.run_screen)
			build_run_screen(host)
		1:
			host.scene_overlays.build_talk_dock()
		2:
			host.scene_overlays.build_run_menu_overlay(host.main_menu.confirm_skip_tutorial)
		3:
			host.settings.build_settings_overlay()
		4:
			host.scene_overlays.build_event_choice_popup_overlay()
		5:
			host.scene_overlays.build_conclusion_animation_overlay()
		6:
			if host.RunInventoryScreenScript != null:
				host.inventory_ui.build_run_inventory_overlay()
		7:
			if host.MetaItemInteractionScreenScript != null:
				host.meta_items.build_meta_item_interaction_overlay()
		8:
			host.inventory_ui.build_run_journal_overlay()
		9:
			host.travel_transition.build_travel_transition_overlay()
		10:
			host.scene_overlays.build_world_map_overlay()
		11:
			host.scene_overlays.build_item_found_popup()
		12:
			host.inventory_ui.build_crystal_ball_reveal()
			host.crystal_ball_reveal.visibility_changed.connect(host.settings.apply_mobile_viewport_policy)
			host.scene_overlays.build_coach_overlay()
		_:
			host.run_ui_built = true
			host.run_ui_build_in_progress = false
			host.scene_overlays.apply_accessibility()
			# The player may already be previewing different accessibility settings.
			if host.settings_menu.visible and host.accessibility_tree_transform_active:
				host.settings_menu._apply_accessibility_settings()
			return true
	host.run_ui_build_stage += 1
	return true


static func build_run_screen(host: Variant) -> void:
	host.run_hud_panel = host._panel(Marquee.NIGHT, Marquee.NIGHT)
	host.run_hud_panel.add_theme_stylebox_override("panel", Marquee.strip(Marquee.NIGHT, Marquee.BRASS, 1))
	host.run_hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	host.run_hud_panel.clip_contents = true
	host.run_hud_panel.draw.connect(_draw_hud_trim.bind(host.run_hud_panel))
	host.run_hud_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_hud_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.run_screen.add_child(host.run_hud_panel)
	var hud_margin := MarginContainer.new()
	hud_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_margin.add_theme_constant_override("margin_left", 12)
	hud_margin.add_theme_constant_override("margin_right", 12)
	hud_margin.add_theme_constant_override("margin_top", VisualStyle.SPACE_1)
	hud_margin.add_theme_constant_override("margin_bottom", VisualStyle.SPACE_1)
	host.run_hud_panel.add_child(hud_margin)
	hud_margin.minimum_size_changed.connect(host.settings.on_run_hud_content_minimum_changed)
	var portrait_hud_scroll := ScrollContainer.new()
	portrait_hud_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_hud_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	portrait_hud_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	portrait_hud_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait_hud_scroll.clip_contents = true
	portrait_hud_scroll.follow_focus = true
	portrait_hud_scroll.visible = false
	host.run_hud_panel.add_child(portrait_hud_scroll)
	var hud_stack := VBoxContainer.new()
	hud_stack.add_theme_constant_override("separation", VisualStyle.SPACE_1)
	hud_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_margin.add_child(hud_stack)
	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 6)
	hud_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_stack.add_child(hud_row)
	host.structured_hud = host.FoundationHudBarScript.new()
	host.structured_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.structured_hud.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_row.add_child(host.structured_hud)
	host.top_menu_button = host._hud_nav_button("Menu", Callable(host, "open_run_menu"))
	host.top_menu_button.custom_minimum_size = Vector2(86, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	hud_row.add_child(host.top_menu_button)
	host.top_settings_button = host._hud_nav_button("Settings", host.settings.open_settings_menu)
	host.top_settings_button.custom_minimum_size = Vector2(100, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	hud_row.add_child(host.top_settings_button)
	host.top_inventory_button = host._hud_nav_button("Inventory", Callable(host, "open_run_inventory"))
	host.top_inventory_button.custom_minimum_size = Vector2(112, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	host.top_inventory_button.tooltip_text = "Inspect current run items."
	hud_row.add_child(host.top_inventory_button)
	host.active_item_button = host._hud_nav_button("Equip item", Callable(host, "use_active_item_slot"))
	host.active_item_button.custom_minimum_size = Vector2(152, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	host.active_item_button.clip_text = true
	host.active_item_button.expand_icon = true
	host.active_item_button.add_theme_constant_override("icon_max_width", 24)
	host.active_item_button.tooltip_text = "Use or choose the equipped active item."
	hud_row.add_child(host.active_item_button)
	host.status_label = host._label("", VisualStyle.TYPE_BODY_LARGE)
	host.status_label.visible = false
	host.status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.status_label.clip_text = true
	hud_row.add_child(host.status_label)
	host.save_status_label = host._label("", VisualStyle.TYPE_BODY)
	host.save_status_label.visible = false
	host.save_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.save_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.save_status_label.clip_text = true
	host.save_status_label.custom_minimum_size = Vector2(VisualStyle.ENVIRONMENT_TITLE_COMPACT_SIZE.x, VisualStyle.FLEXIBLE_SIZE)
	hud_row.add_child(host.save_status_label)
	host.delivery_action_button = host._hud_nav_button("Package", host.status_hud.show_delivery_actions_popup)
	host.delivery_action_button.custom_minimum_size.x = 84
	host.delivery_action_button.visible = false
	hud_row.add_child(host.delivery_action_button)
	Marquee.tab(host.top_menu_button, Marquee.MINT, 14, "menu")
	Marquee.tab(host.top_settings_button, Marquee.ICE, 14, "gear")
	Marquee.tab(host.top_inventory_button, Marquee.GOLD, 14, "bag")
	Marquee.tab(host.active_item_button, Marquee.ROSE)
	Marquee.tab(host.delivery_action_button, Marquee.GOLD)
	hud_row.move_child(host.top_menu_button, -1)
	hud_row.move_child(host.top_settings_button, -1)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", VisualStyle.SPACE_4)
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.title_label = host._label("", VisualStyle.TYPE_SUBHEAD + VisualStyle.BORDER_HAIRLINE)
	host.title_label.visible = false
	host.title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.title_label.clip_text = true
	host.title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(host.title_label)
	host.environment_result_panel = PanelContainer.new()
	host.environment_result_panel.custom_minimum_size = Vector2(host.RESULT_FEEDBACK_WIDTH, host.RESULT_FEEDBACK_HEIGHT)
	host.environment_result_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.environment_result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.environment_result_panel.visible = false
	title_row.add_child(host.environment_result_panel)
	host.environment_result_body_label = host._label("", VisualStyle.TYPE_SMALL)
	host.environment_result_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.environment_result_body_label.max_lines_visible = 3
	host.environment_result_body_label.clip_text = true
	host.environment_result_body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.environment_result_body_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host.environment_result_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.environment_result_panel.add_child(host.environment_result_body_label)

	host.objective_label = host._label("", VisualStyle.TYPE_BODY)
	host.objective_label.visible = false
	host.objective_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.objective_label.clip_text = true
	host.objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_control_font_color(host.objective_label, VisualStyle.YELLOW)
	hud_stack.add_child(host.objective_label)
	host.summary_label = host._label("", VisualStyle.TYPE_SMALL)
	host.summary_label.visible = false
	host.summary_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.summary_label.max_lines_visible = 1
	host.summary_label.clip_text = true
	host.summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	host.visual_panel_container = host._panel_container(VisualStyle.DARK_2, VisualStyle.CYAN_2)
	host.visual_panel_container.clip_contents = true
	host.visual_panel_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.visual_panel_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.visual_panel_container.add_theme_stylebox_override("panel", host._surface_panel_style())
	host.run_screen.add_child(host.visual_panel_container)
	var visual_stack := VBoxContainer.new()
	visual_stack.add_theme_constant_override("separation", VisualStyle.spacing(0))
	visual_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visual_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.visual_panel_container.add_child(visual_stack)
	host.environment_header = host.EnvironmentHeaderScript.new()
	host.environment_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var compact_environment_row := HBoxContainer.new()
	compact_environment_row.add_theme_constant_override("separation", 6)
	compact_environment_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compact_environment_row.add_child(host.environment_header)
	title_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	compact_environment_row.add_child(title_row)
	visual_stack.add_child(compact_environment_row)
	host.portrait_run_layout = {"header": _mobile_row_pair(compact_environment_row, true),
		"hud_row": hud_row, "room_stack": visual_stack,
		"active": false, "scroll": portrait_hud_scroll, "hud_margin": hud_margin,
		"margin_h_flags": hud_margin.size_flags_horizontal, "margin_v_flags": hud_margin.size_flags_vertical}
	visual_stack.add_child(host.summary_label)
	_build_run_ending(host, visual_stack)
	host.environment_canvas = PixelSceneCanvasScript.new()
	host.environment_canvas.clip_contents = true
	host.environment_canvas.custom_minimum_size = host.ENVIRONMENT_CANVAS_MIN_SIZE
	host.environment_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.environment_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.environment_canvas.object_hovered.connect(host._on_environment_object_hovered)
	host.environment_canvas.object_focused.connect(host._on_environment_object_focused)
	host.environment_canvas.object_activated.connect(host.room_interaction.on_environment_object_activated)
	host.environment_canvas.bar_bottles_dropped.connect(host.room_interaction.on_bar_bottles_dropped)
	host.environment_canvas.bar_pool_round_requested.connect(host.room_interaction.on_bar_pool_round_requested)
	host.environment_canvas.bar_pool_bid_requested.connect(host.room_interaction.on_bar_pool_bid_requested)
	host.environment_canvas.bar_pool_match_boundary.connect(host.room_interaction.on_bar_pool_match_boundary)
	host.environment_canvas.view_geometry_changed.connect(host.coach_guidance.sync_coach_environment_anchor_geometry)
	if BuildIdentity.developer_placement_tools_available():
		host.environment_canvas.set_developer_slot_placement_shortcut_enabled(true)
		host.environment_canvas.developer_placement_lock_requested.connect(host.room_workshop.on_developer_placement_lock_requested)
		host.environment_canvas.developer_placement_reset_requested.connect(host.room_workshop.on_developer_placement_reset_requested)
		host.environment_canvas.developer_placement_promote_requested.connect(host.room_workshop.on_developer_placement_promote_requested)
		host.environment_canvas.developer_placement_refresh_requested.connect(host._on_developer_placement_refresh_requested)
		host.environment_canvas.developer_placement_export_requested.connect(host.room_workshop.on_developer_placement_export_requested)
		host.environment_canvas.developer_layout_save_requested.connect(host.room_workshop.on_developer_layout_save_requested)
		host.environment_canvas.developer_slot_layer_requested.connect(host.room_workshop.on_developer_slot_layer_requested)
		host.environment_canvas.developer_slot_scale_requested.connect(host.room_workshop.on_developer_slot_scale_requested)
		host.environment_canvas.developer_placement_undo_requested.connect(host.room_workshop.on_developer_placement_undo_requested)
		host.environment_canvas.developer_slot_placement_shortcut_toggled.connect(host.settings.on_developer_slot_placement_shortcut_toggled)
	host.room_focus_stage = host.RoomFocusStage.new()
	host.room_focus_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visual_stack.add_child(host.room_focus_stage)
	host.environment_canvas.attach_room_header_buttons(compact_environment_row)
	Marquee.tab(host.environment_canvas.room_names_button, Marquee.ICE, 14, "eye")
	host.environment_canvas.room_names_button.custom_minimum_size.x = 94
	Counter.slider(host.environment_canvas.bar_pan_control)
	host.ticket_desk = host.TicketDeskScript.new()
	host.ticket_desk.install(host, compact_environment_row)
	host.environment_canvas.ticket_desk_requested.connect(host.ticket_desk.open_from_fixture)
	host.game_surface_canvas = host.GameSurfaceCanvasScript.new()
	if host.game_surface_canvas.has_method("bind_surface_audio_authority"):
		host.game_surface_canvas.call("bind_surface_audio_authority", host._game_surface_audio_authority)
	host.game_surface_canvas.custom_minimum_size = host.GAME_SURFACE_PREVIEW_MIN_SIZE
	host.game_surface_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.game_surface_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.game_surface_canvas.surface_action.connect(host._on_game_surface_action)
	host.game_surface_canvas.surface_action_blocked.connect(host._on_game_surface_action_blocked)
	host.game_surface_canvas.surface_pointer_action.connect(host.table_commands.on_game_surface_pointer_action)
	host.game_surface_canvas.surface_music_cue.connect(host.game_audio.on_game_surface_music_cue)
	host.game_surface_canvas.audio_status_changed.connect(host._on_surface_audio_status_changed)
	host.game_surface_canvas.view_geometry_changed.connect(host.coach_guidance.sync_coach_game_surface_anchor_geometry)
	host.room_focus_stage.install(host.environment_canvas, host.game_surface_canvas)

	host.action_panel_container = host._panel_container(VisualStyle.DARK_3, VisualStyle.PINK)
	host.action_panel_container.custom_minimum_size = Vector2.ZERO
	host.action_panel_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.action_panel_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.action_panel_container.visible = false
	visual_stack.add_child(host.action_panel_container)
	var action_stack := VBoxContainer.new()
	action_stack.add_theme_constant_override("separation", VisualStyle.SPACE_3)
	action_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.action_panel_container.add_child(action_stack)
	host.action_heading_label = host._label("Room objects", VisualStyle.TYPE_HEADING)
	host._set_control_font_color(host.action_heading_label, VisualStyle.YELLOW)
	action_stack.add_child(host.action_heading_label)
	host.action_hint_label = host._label("Choose a game, answer trouble, buy gear, or move on.", VisualStyle.TYPE_BODY)
	host.action_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.action_hint_label.max_lines_visible = 2
	host.action_hint_label.clip_text = true
	action_stack.add_child(host.action_hint_label)
	var action_scroll := ScrollContainer.new()
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	action_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_stack.add_child(action_scroll)
	host.actions_list = VBoxContainer.new()
	host.actions_list.add_theme_constant_override("separation", VisualStyle.SPACE_2 + VisualStyle.BORDER_HAIRLINE)
	host.actions_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.actions_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_scroll.add_child(host.actions_list)

	host.consequence_panel = host._panel_container(VisualStyle.DARK_2, VisualStyle.AMBER)
	host.consequence_panel.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, VisualStyle.FLEXIBLE_SIZE)
	host.consequence_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.consequence_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.consequence_panel.visible = false
	hud_stack.add_child(host.consequence_panel)
	var result_stack := VBoxContainer.new()
	result_stack.add_theme_constant_override("separation", VisualStyle.SPACE_2 - VisualStyle.BORDER_HAIRLINE)
	host.consequence_panel.add_child(result_stack)
	host.consequence_heading_label = host._label("Recent consequence", VisualStyle.TYPE_BODY_LARGE + VisualStyle.BORDER_HAIRLINE)
	host._set_control_font_color(host.consequence_heading_label, VisualStyle.AMBER)
	result_stack.add_child(host.consequence_heading_label)
	host.message_label = host._label("", VisualStyle.TYPE_BODY_LARGE)
	host.message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.message_label.visible = false
	result_stack.add_child(host.message_label)
	host.consequence_result_label = host._label("", VisualStyle.TYPE_BODY)
	host.consequence_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.consequence_result_label.visible = false
	result_stack.add_child(host.consequence_result_label)
	host.consequence_state_label = host._label("", VisualStyle.TYPE_BODY)
	host.consequence_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.consequence_state_label.visible = false
	result_stack.add_child(host.consequence_state_label)
	host.consequence_story_label = host._label("", VisualStyle.TYPE_BODY)
	host.consequence_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.consequence_story_label.visible = false
	result_stack.add_child(host.consequence_story_label)
	host.consequence_cards_scroll = ScrollContainer.new()
	host.consequence_cards_scroll.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, VisualStyle.TOUCH_TARGET - VisualStyle.SPACE_1)
	host.consequence_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.consequence_cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.consequence_cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_stack.add_child(host.consequence_cards_scroll)
	host.consequence_cards_list = HBoxContainer.new()
	host.consequence_cards_list.add_theme_constant_override("separation", VisualStyle.SPACE_3)
	host.consequence_cards_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.consequence_cards_scroll.add_child(host.consequence_cards_list)
	host._apply_run_screen_layout()

	host.heat_gain_feedback_overlay = host.HeatGainFeedbackOverlayScript.new()
	host.heat_gain_feedback_overlay.name = "HeatGainFeedbackOverlay"
	host.heat_gain_feedback_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.heat_gain_feedback_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.run_screen.add_child(host.heat_gain_feedback_overlay)


static func build_run_report_screen(host: Variant, parent: BoxContainer) -> void:
	host.run_report_screen = host.RunReportScreenScript.new()
	host.run_report_screen.visible = false
	host.run_report_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_report_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.run_report_screen.new_run_requested.connect(host.main_menu.on_run_report_new_run_requested)
	host.run_report_screen.home_requested.connect(host.main_menu.on_run_report_home_requested)
	host.run_report_screen.main_menu_requested.connect(host.main_menu.on_run_report_main_menu_requested)
	host.run_report_screen.copy_seed_requested.connect(host.main_menu.on_run_report_copy_seed_requested)
	host.run_report_screen.bag_claim_requested.connect(host.run_ending.claim_victory_collection_bag)
	host.run_report_screen.take_home_item_claim_requested.connect(host.run_ending.claim_victory_container_item)
	parent.add_child(host.run_report_screen)


static func _build_run_ending(host: Variant, parent: BoxContainer) -> void:
	host.loss_closeout = host.LossCloseoutScript.new()
	host.run_screen.add_child(host.loss_closeout)
	host.loss_closeout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.loss_closeout.reveal_report.connect(func():
		if host._is_failure_screen() and host.loss_closeout.run_id == host.run_state.get_instance_id():
			host.run_report_model_key = ""
			host.run_ending.render_run_report()
			host.run_report_screen.new_run_button.grab_focus())
	host.victory_checkout = host.VictoryCheckoutScript.new()
	host.victory_checkout.hide()
	host.victory_checkout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(host.victory_checkout)
	host.victory_checkout.claim_requested.connect(host.run_ending.checkout_victory_keepsake)
	host.victory_checkout.retry_requested.connect(host.run_ending.retry_victory_checkout)
	host.victory_checkout.payout_sound.connect(host._play_environment_audio_cue)
	host.victory_checkout.report_requested.connect(func():
		host.victory_prize_intro_run_id = 0
		host.victory_checkout.reset()
		host.run_report_model_key = ""
		host.run_ending.render_run_report())
