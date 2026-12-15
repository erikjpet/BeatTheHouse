extends RefCounted

# Constructs and wires the persistent start/run Control hierarchy used by
# FoundationMain; behavior and state transitions remain in their owners.

const PixelSceneCanvasScript := preload("res://scripts/ui/pixel_scene_canvas.gd")
const UIArtScript := preload("res://scripts/ui/ui_art.gd")


static func build_start_screen(host: Variant) -> void:
	_build_redesigned_start_screen(host)


static func _build_redesigned_start_screen(host: Variant) -> void:
	host._ensure_main_menu_background_built()
	var shade := ColorRect.new()
	# Keep the authored venue readable. The button plates supply their own contrast;
	# the menu should not recolor the environment into a generic dark backdrop.
	shade.color = Color("#05050c", 0.18)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.start_screen.add_child(shade)

	var menu_panel := PanelContainer.new()
	host.main_menu_panel = menu_panel
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.clip_contents = true
	menu_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	host.start_screen.add_child(menu_panel)

	var menu_margin := MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 38)
	menu_margin.add_theme_constant_override("margin_top", 24)
	menu_margin.add_theme_constant_override("margin_right", 38)
	menu_margin.add_theme_constant_override("margin_bottom", 20)
	menu_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_panel.add_child(menu_margin)

	var stack := VBoxContainer.new()
	host.start_menu_stack = stack
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_margin.add_child(stack)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.custom_minimum_size = Vector2(0, 48)
	stack.add_child(top_bar)
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spacer)
	if host.show_game_library_launcher:
		host.environment_library_button = host._main_menu_button("ENVIRONMENTS", "Test any room and situation", Callable(host, "open_environment_test_menu"))
		host.environment_library_button.custom_minimum_size = Vector2(174, 48)
		host._set_control_font_size(host.environment_library_button, 14)
		top_bar.add_child(host.environment_library_button)
		host.game_library_button = host._main_menu_button("GAMES", "Practice any available table", Callable(host, "open_game_test_menu"))
		host.game_library_button.custom_minimum_size = Vector2(132, 48)
		host._set_control_font_size(host.game_library_button, 15)
		top_bar.add_child(host.game_library_button)
	host.inventory_button = host._main_menu_button("INVENTORY", "Open the profile inventory", Callable(host, "open_inventory_page"))
	host.inventory_button.custom_minimum_size = Vector2(148, 48)
	host._set_control_font_size(host.inventory_button, 15)
	top_bar.add_child(host.inventory_button)
	host.career_button = host._main_menu_button("CAREER", "View career statistics", Callable(host, "open_career_stats_screen"))
	host.career_button.custom_minimum_size = Vector2(124, 48)
	host._set_control_font_size(host.career_button, 15)
	top_bar.add_child(host.career_button)
	host.settings_button = host._main_menu_icon_button("settings", "Settings", Callable(host, "open_settings_menu"), VisualStyle.CYAN)
	top_bar.add_child(host.settings_button)
	host.exit_game_button = host._main_menu_icon_button("close", "Exit Game", Callable(host, "exit_game"), VisualStyle.PINK)
	top_bar.add_child(host.exit_game_button)

	host.start_menu_intro = VBoxContainer.new()
	host.start_menu_intro.add_theme_constant_override("separation", 1)
	host.start_menu_intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.start_menu_intro.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stack.add_child(host.start_menu_intro)
	var logo_center := CenterContainer.new()
	logo_center.custom_minimum_size = Vector2(0, 174)
	logo_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.start_menu_intro.add_child(logo_center)
	host.main_menu_logo = TextureRect.new()
	host.main_menu_logo.texture = load("res://assets/art/ui/beat_the_house_logo.png") as Texture2D
	host.main_menu_logo.custom_minimum_size = Vector2(520, 168)
	host.main_menu_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.main_menu_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.main_menu_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_center.add_child(host.main_menu_logo)

	host.start_menu_controls = VBoxContainer.new()
	host.start_menu_controls.add_theme_constant_override("separation", 8)
	host.start_menu_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.start_menu_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(host.start_menu_controls)

	host.main_menu_action_row = HBoxContainer.new()
	host.main_menu_action_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.main_menu_action_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.start_menu_controls.add_child(host.main_menu_action_row)
	host.start_menu_action_controls.append(host.main_menu_action_row)
	var grid_left_spacer := Control.new()
	grid_left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.main_menu_action_row.add_child(grid_left_spacer)
	var action_grid := VBoxContainer.new()
	action_grid.add_theme_constant_override("separation", 12)
	action_grid.custom_minimum_size = Vector2(916, 224)
	action_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.main_menu_action_row.add_child(action_grid)

	# A fixed three-column marquee grid keeps every action on the same visual
	# rails. PLAY spans two columns, preserving its primary weight without
	# scattering the secondary actions around the room art.
	var primary_row := HBoxContainer.new()
	primary_row.add_theme_constant_override("separation", 12)
	primary_row.custom_minimum_size = Vector2(916, 106)
	action_grid.add_child(primary_row)
	host.new_run_button = host._main_menu_button("PLAY", "Begin a new run", Callable(host, "_queue_player_start").bind(Callable(host, "start_or_continue_primary").bind(true)))
	host.new_run_button.custom_minimum_size = Vector2(608, 106)
	host.new_run_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	host._set_control_font_size(host.new_run_button, 28)
	primary_row.add_child(host.new_run_button)
	# Continue replaces Play in place; this alias keeps old callers compatible.
	host.continue_button = host.new_run_button
	host.daily_run_button = host._main_menu_button("DAILY CHALLENGE", "Start today's hidden-seed challenge", Callable(host, "_queue_player_start").bind(Callable(host, "start_daily_challenge_run").bind(true)))
	host.daily_run_button.custom_minimum_size = Vector2(296, 106)
	primary_row.add_child(host.daily_run_button)

	var secondary_row := HBoxContainer.new()
	secondary_row.add_theme_constant_override("separation", 12)
	secondary_row.custom_minimum_size = Vector2(916, 106)
	action_grid.add_child(secondary_row)
	host.run_config_button = host._main_menu_button("RUN SETUP", "Seed, challenges, content, and saved run", Callable(host, "toggle_run_configuration"))
	UIArtScript.apply_control_icon(host.run_config_button, "run_setup", "Run setup", 28)
	host.run_config_button.custom_minimum_size = Vector2(296, 106)
	secondary_row.add_child(host.run_config_button)
	host.replay_tutorial_button = host._main_menu_button("REPLAY LESSONS", "Replay the guided First Night", Callable(host, "_queue_player_start").bind(Callable(host, "request_tutorial_replay").bind(true)))
	host.replay_tutorial_button.custom_minimum_size = Vector2(296, 106)
	secondary_row.add_child(host.replay_tutorial_button)
	host.collections_button = host._main_menu_button("TRAVEL HOME", "Enter your persistent home", Callable(host, "open_collection_browser"))
	host.collections_button.custom_minimum_size = Vector2(296, 106)
	host.collections_button.icon = load("res://assets/art/ui/travel.png") as Texture2D
	host.collections_button.expand_icon = true
	host.collections_button.add_theme_constant_override("icon_max_width", 34)
	secondary_row.add_child(host.collections_button)
	var grid_right_spacer := Control.new()
	grid_right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.main_menu_action_row.add_child(grid_right_spacer)

	host.run_config_panel = host._panel_container(Color("#060713", 0.96), VisualStyle.CYAN)
	host.run_config_panel.visible = false
	host.run_config_panel.custom_minimum_size = Vector2(760, 292)
	host.run_config_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_config_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.start_menu_controls.add_child(host.run_config_panel)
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
	var config_title: Label = host._label("RUN CONFIGURATION", VisualStyle.TYPE_HEADING)
	config_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_control_font_color(config_title, VisualStyle.YELLOW)
	config_header.add_child(config_title)
	var config_done: Button = host._button("Done", host._portrait_menu_callback(Callable(host, "close_run_configuration")))
	config_done.custom_minimum_size = Vector2(100, 42)
	config_header.add_child(config_done)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	host.run_config_content_stack.add_child(seed_row)
	var seed_label: Label = host._label("Seed", VisualStyle.TYPE_BODY_LARGE)
	seed_label.custom_minimum_size = Vector2(72, 44)
	seed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seed_row.add_child(seed_label)
	host.seed_input = LineEdit.new()
	host.seed_input.text = host._generate_menu_seed_text()
	host.seed_input.placeholder_text = "Enter run seed"
	host.seed_input.tooltip_text = "Set a deterministic seed for the next new run."
	host.seed_input.custom_minimum_size = Vector2(0, 44)
	host.seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_control_font_color(host.seed_input, VisualStyle.WHITE)
	host.seed_input.add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color("#090b1b", 0.98), VisualStyle.CYAN_2, 2))
	host.seed_input.add_theme_stylebox_override("focus", VisualStyle.pixel_box(Color("#15102a", 0.98), VisualStyle.YELLOW, 2))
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
	host.delete_saved_run_button = host._button("DELETE SAVED RUN", host._portrait_menu_callback(Callable(host, "request_delete_saved_run")))
	host.delete_saved_run_button.tooltip_text = "Permanently remove the current resume slot"
	host.delete_saved_run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.delete_saved_run_button.add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color("#1b0914", 0.96), VisualStyle.PINK_2, 2))
	config_actions.add_child(host.delete_saved_run_button)
	host.run_config_start_button = host._button("START NEW RUN", host._portrait_menu_callback(Callable(host, "_queue_player_start").bind(Callable(host, "_on_start_pressed").bind(true))))
	host.run_config_start_button.tooltip_text = "Start a new run with this seed, content, and challenge configuration"
	host.run_config_start_button.custom_minimum_size = Vector2(0, 48)
	host.run_config_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_config_start_button.add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color("#10172b", 0.98), VisualStyle.CYAN, 2))
	host.run_config_content_stack.add_child(host.run_config_start_button)

	host.start_status_label = host._label("", VisualStyle.TYPE_SMALL)
	host.start_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.start_status_label.max_lines_visible = 1
	host.start_status_label.clip_text = true
	host._set_control_font_color(host.start_status_label, VisualStyle.YELLOW)
	stack.add_child(host.start_status_label)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	stack.add_child(footer)
	host.release_framing_label = host._label(host.RELEASE_MENU_FRAMING, 10)
	host.release_framing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.release_framing_label.max_lines_visible = 1
	host.release_framing_label.clip_text = true
	host._set_control_font_color(host.release_framing_label, VisualStyle.CYAN_2)
	footer.add_child(host.release_framing_label)
	host.release_version_label = host._label(host._release_version_text(), 10)
	# Development trial identities include the commit suffix. Keep the footer
	# wide enough to show the full player-visible version instead of clipping
	# everything before the hash.
	host.release_version_label.custom_minimum_size = Vector2(220, 18)
	host.release_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.release_version_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.release_version_label.clip_text = true
	host._set_control_font_color(host.release_version_label, VisualStyle.CYAN_2)
	footer.add_child(host.release_version_label)

	host.new_run_confirmation = ConfirmationDialog.new()
	host.new_run_confirmation.title = "Start a new run?"
	host.new_run_confirmation.dialog_text = "Your current saved run will be replaced."
	host.new_run_confirmation.ok_button_text = "Start new run"
	host.new_run_confirmation.cancel_button_text = "Keep saved run"
	host.new_run_confirmation.confirmed.connect(host._confirm_new_run_start)
	host.new_run_confirmation.canceled.connect(host._cancel_new_run_start)
	host.new_run_confirmation.window_input.connect(host._on_new_run_confirmation_input)
	host._style_confirmation_dialog(host.new_run_confirmation)
	host.add_child(host.new_run_confirmation)

	host.first_lesson_choice = ConfirmationDialog.new()
	host.first_lesson_choice.title = "Your first run"
	host.first_lesson_choice.dialog_text = "Start the First Night lesson, or begin an ordinary run. You can replay Lessons later."
	host.first_lesson_choice.ok_button_text = "Start Lesson"
	host.first_lesson_choice.cancel_button_text = "Back"
	host.first_lesson_choice.dialog_hide_on_ok = false
	host.first_lesson_skip_button = host.first_lesson_choice.add_button("Skip Tutorial", true, "skip_tutorial")
	host.first_lesson_choice.confirmed.connect(host._confirm_first_lesson_start)
	host.first_lesson_choice.canceled.connect(host._cancel_first_lesson_choice)
	host.first_lesson_choice.custom_action.connect(host._on_first_lesson_custom_action)
	host.first_lesson_choice.window_input.connect(host._on_first_lesson_choice_input)
	host._style_confirmation_dialog(host.first_lesson_choice)
	host.add_child(host.first_lesson_choice)

	host.save_delete_confirmation = ConfirmationDialog.new()
	host.save_delete_confirmation.title = "Delete saved run?"
	host.save_delete_confirmation.dialog_text = "This permanently deletes your current saved run."
	host.save_delete_confirmation.ok_button_text = "Delete Run"
	host.save_delete_confirmation.confirmed.connect(host.confirm_delete_saved_run)
	host._style_confirmation_dialog(host.save_delete_confirmation, true)
	host.add_child(host.save_delete_confirmation)

	host.leave_without_saving_confirmation = ConfirmationDialog.new()
	host.leave_without_saving_confirmation.cancel_button_text = "Keep playing"
	host.leave_without_saving_confirmation.confirmed.connect(host.confirm_leave_without_saving)
	host.leave_without_saving_confirmation.canceled.connect(host.cancel_leave_without_saving)
	host.leave_without_saving_confirmation.window_input.connect(host._on_leave_without_saving_input)
	host._style_confirmation_dialog(host.leave_without_saving_confirmation)
	host.add_child(host.leave_without_saving_confirmation)

	if not host._defer_start_menu_secondary_panels():
		host._ensure_start_menu_config_panels_built()
		if host.show_game_library_launcher:
			host._build_game_test_menu(stack)
			host._build_environment_test_menu()
	var portrait_scroll := ScrollContainer.new()
	portrait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	portrait_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	portrait_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_scroll.visible = false
	menu_margin.add_child(portrait_scroll)
	var portrait_actions := VBoxContainer.new()
	portrait_actions.add_theme_constant_override("separation", 12)
	portrait_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_actions.visible = false
	action_grid.add_child(portrait_actions)
	var action_nodes: Array = []
	for row in [primary_row, secondary_row]:
		for child in row.get_children():
			var control := child as Control
			action_nodes.append({"control": control, "parent": row, "minimum_width": control.custom_minimum_size.x, "flags": control.size_flags_horizontal})
	var gesture_buttons: Array = [config_done, host.run_config_start_button]
	for row in [top_bar, primary_row, secondary_row, config_actions]:
		for child in row.get_children():
			if child is BaseButton:
				child.set_meta("bth31_action_mode", child.action_mode)
				child.set_meta("bth31_mouse_filter", child.mouse_filter)
				gesture_buttons.append(child)
	for button in [config_done, host.run_config_start_button]:
		button.set_meta("bth31_action_mode", button.action_mode)
		button.set_meta("bth31_mouse_filter", button.mouse_filter)
	host.portrait_start_layout = {
		"active": false, "margin": menu_margin, "stack": stack, "scroll": portrait_scroll,
		"actions": portrait_actions, "action_grid": action_grid, "action_nodes": action_nodes,
		"primary": primary_row, "secondary": secondary_row,
		"left_spacer": grid_left_spacer, "right_spacer": grid_right_spacer,
		"logo": host.main_menu_logo, "config": host.run_config_panel,
		"gesture_buttons": gesture_buttons,
		"rows": [_mobile_row_pair(top_bar, false, true), _mobile_row_pair(config_header), _mobile_row_pair(config_actions)],
	}
	host._apply_mobile_start_layout()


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
	# Accessibility captures a base minimum once. Keep its width consistent with
	# the active layout, retaining the original height instead of compounding it.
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
	var grid := layout["action_grid"] as VBoxContainer
	var actions := layout["actions"] as VBoxContainer
	if enabled != was_enabled:
		for side in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, 16 if enabled else 38)
		for side in ["top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 16 if enabled else (24 if side == "top" else 20))
		stack.reparent(scroll if enabled else margin, false)
		scroll.visible = enabled
		grid.custom_minimum_size.x = 0.0 if enabled else 916.0
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL if enabled else Control.SIZE_SHRINK_CENTER
		for value in layout["action_nodes"]:
			var row: Dictionary = value
			var control := row["control"] as Control
			control.reparent(actions if enabled else row["parent"], false)
			_set_mobile_minimum_width(host, control, 0.0 if enabled else float(row["minimum_width"]))
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL if enabled else int(row["flags"])
		actions.visible = enabled
		for name in ["primary", "secondary", "left_spacer", "right_spacer"]:
			(layout[name] as Control).visible = not enabled
		_set_mobile_minimum_width(host, layout["config"] as Control, 0.0 if enabled else 760.0)
		for pair in layout["rows"]:
			_switch_mobile_row(pair, enabled)
		for value in layout["gesture_buttons"]:
			var button := value as BaseButton
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE if enabled else int(button.get_meta("bth31_action_mode"))
			button.mouse_filter = Control.MOUSE_FILTER_PASS if enabled else int(button.get_meta("bth31_mouse_filter"))
		layout["active"] = enabled
	for value in layout["gesture_buttons"]:
		var button := value as BaseButton
		if button == null:
			continue
		# Recompute from the unchanged accessibility base, never from the snapped
		# result. Integer scroll offsets must be able to reveal the full control.
		host._apply_accessibility_minimum_size(button, host._accessibility_control_scale())
		if enabled:
			var height: float = ceilf(button.custom_minimum_size.y)
			if not is_equal_approx(button.custom_minimum_size.y, height):
				button.custom_minimum_size.y = height
	_set_mobile_minimum_width(host, layout["logo"] as Control, minf(520.0, maxf(160.0, canvas_width - 48.0)) if enabled else 520.0)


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
			margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scroll.visible = enabled
		layout["active"] = enabled
	var available_width := maxf(1.0, canvas_width - float(VisualStyle.SPACE_4 * 2))
	if enabled:
		# Reserve the scrollbar's themed width even before overflow appears. A
		# bar appearing later must not widen a fixed child beyond its viewport.
		available_width = maxf(1.0, available_width - ceil(scroll.get_v_scroll_bar().get_combined_minimum_size().x))
	else:
		host.portrait_hud_pointer_cancelled = false
	if host.structured_hud != null:
		host.structured_hud.set_portrait_layout(enabled, available_width)
		configure_portrait_hud_button(host.structured_hud.time_button, enabled)
		if not enabled:
			host.structured_hud.time_button.set_meta("bth31_canceled_gesture", false)
	for button in [host.top_menu_button, host.top_settings_button, host.top_inventory_button, host.active_item_button]:
		configure_portrait_hud_button(button, enabled)
	configure_portrait_hud_button(host.delivery_action_button, enabled)
	_switch_mobile_row(layout["header"], enabled)
	# Reparenting releases GUI focus. Preserve the eligible old HUD control,
	# while leaving a different/new modal focus owner alone.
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


static func build_run_screen(host: Variant) -> void:
	host.run_hud_panel = host._panel(VisualStyle.DARK_2, VisualStyle.CYAN_2)
	host.run_hud_panel.clip_contents = true
	host.run_hud_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.run_hud_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.run_screen.add_child(host.run_hud_panel)
	var hud_margin := MarginContainer.new()
	hud_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_margin.add_theme_constant_override("margin_left", VisualStyle.SPACE_4)
	hud_margin.add_theme_constant_override("margin_right", VisualStyle.SPACE_4)
	hud_margin.add_theme_constant_override("margin_top", VisualStyle.SPACE_1)
	hud_margin.add_theme_constant_override("margin_bottom", VisualStyle.SPACE_1)
	host.run_hud_panel.add_child(hud_margin)
	hud_margin.minimum_size_changed.connect(host._on_run_hud_content_minimum_changed)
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
	hud_row.add_theme_constant_override("separation", VisualStyle.SPACE_4)
	hud_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_stack.add_child(hud_row)
	host.structured_hud = host.FoundationHudBarScript.new()
	host.structured_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.structured_hud.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_row.add_child(host.structured_hud)
	host.top_menu_button = host._hud_nav_button("Menu", Callable(host, "open_run_menu"))
	host.top_menu_button.custom_minimum_size = Vector2(VisualStyle.SPACE_9 * 2.0 + VisualStyle.SPACE_4, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	hud_row.add_child(host.top_menu_button)
	host.top_settings_button = host._hud_nav_button("Settings", Callable(host, "open_settings_menu"))
	host.top_settings_button.custom_minimum_size = Vector2(VisualStyle.SPACE_9 * 2.0 + VisualStyle.SPACE_5, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	hud_row.add_child(host.top_settings_button)
	host.top_inventory_button = host._hud_nav_button("Inventory", Callable(host, "open_run_inventory"))
	host.top_inventory_button.custom_minimum_size = Vector2(VisualStyle.SPACE_9 * 2.0 + VisualStyle.SPACE_7, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	host.top_inventory_button.tooltip_text = "Inspect current run items."
	hud_row.add_child(host.top_inventory_button)
	host.active_item_button = host._hud_nav_button("Use Item: Empty", Callable(host, "use_active_item_slot"))
	# Reserve the action widths; variable HUD content must fit the remaining
	# space instead of wrapping actions into the room's fixed play area.
	host.active_item_button.custom_minimum_size = Vector2(VisualStyle.SPACE_9 * 5.0 + VisualStyle.SPACE_6, host.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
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
	# Timing and street choices remain persistent actions, disclosed from one
	# touch/focus target rather than adding another row to the banner.
	host.delivery_action_button = host._hud_nav_button("Package", Callable(host, "_show_delivery_actions_popup"))
	host.delivery_action_button.custom_minimum_size.x = 84
	host.delivery_action_button.visible = false
	hud_row.add_child(host.delivery_action_button)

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
	host.environment_result_panel = host._panel_container(Color(VisualStyle.role("surface_raised"), 0.96), VisualStyle.CYAN_2)
	host.environment_result_panel.custom_minimum_size = Vector2(host.RESULT_FEEDBACK_WIDTH, host.RESULT_FEEDBACK_HEIGHT)
	host.environment_result_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	host.environment_result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.environment_result_panel.visible = false
	title_row.add_child(host.environment_result_panel)
	var result_feedback_stack := VBoxContainer.new()
	result_feedback_stack.add_theme_constant_override("separation", VisualStyle.BORDER_HAIRLINE)
	result_feedback_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.environment_result_panel.add_child(result_feedback_stack)
	host.environment_result_title_label = host._label("Result", VisualStyle.TYPE_MICRO)
	host.environment_result_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.environment_result_title_label.clip_text = true
	result_feedback_stack.add_child(host.environment_result_title_label)
	host.environment_result_body_label = host._label("", VisualStyle.TYPE_SMALL)
	host.environment_result_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.environment_result_body_label.max_lines_visible = 3
	host.environment_result_body_label.clip_text = false
	host.environment_result_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_feedback_stack.add_child(host.environment_result_body_label)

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
	compact_environment_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compact_environment_row.add_child(host.environment_header)
	title_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	compact_environment_row.add_child(title_row)
	visual_stack.add_child(compact_environment_row)
	host.portrait_run_layout = {"header": _mobile_row_pair(compact_environment_row, true),
		"active": false, "scroll": portrait_hud_scroll, "hud_margin": hud_margin,
		"margin_h_flags": hud_margin.size_flags_horizontal, "margin_v_flags": hud_margin.size_flags_vertical}
	visual_stack.add_child(host.summary_label)
	host._build_run_report_screen(visual_stack)
	host.environment_canvas = PixelSceneCanvasScript.new()
	host.environment_canvas.set_developer_slot_placement_shortcut_enabled(true)
	host.environment_canvas.clip_contents = true
	host.environment_canvas.custom_minimum_size = host.ENVIRONMENT_CANVAS_MIN_SIZE
	host.environment_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.environment_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.environment_canvas.object_hovered.connect(host._on_environment_object_hovered)
	host.environment_canvas.object_focused.connect(host._on_environment_object_focused)
	host.environment_canvas.object_activated.connect(host._on_environment_object_activated)
	host.environment_canvas.bar_bottles_dropped.connect(host._on_bar_bottles_dropped)
	host.environment_canvas.bar_pool_round_requested.connect(host._on_bar_pool_round_requested)
	host.environment_canvas.bar_pool_bid_requested.connect(host._on_bar_pool_bid_requested)
	host.environment_canvas.bar_pool_match_boundary.connect(host._on_bar_pool_match_boundary)
	host.environment_canvas.view_geometry_changed.connect(host._on_environment_view_geometry_changed)
	host.environment_canvas.developer_placement_lock_requested.connect(host._on_developer_placement_lock_requested)
	host.environment_canvas.developer_placement_reset_requested.connect(host._on_developer_placement_reset_requested)
	host.environment_canvas.developer_placement_promote_requested.connect(host._on_developer_placement_promote_requested)
	host.environment_canvas.developer_placement_refresh_requested.connect(host._on_developer_placement_refresh_requested)
	host.environment_canvas.developer_placement_export_requested.connect(host._on_developer_placement_export_requested)
	host.environment_canvas.developer_layout_save_requested.connect(host._on_developer_layout_save_requested)
	host.environment_canvas.developer_slot_layer_requested.connect(host._on_developer_slot_layer_requested)
	host.environment_canvas.developer_slot_scale_requested.connect(host._on_developer_slot_scale_requested)
	host.environment_canvas.developer_placement_undo_requested.connect(host._on_developer_placement_undo_requested)
	host.environment_canvas.developer_slot_placement_shortcut_toggled.connect(host._on_developer_slot_placement_shortcut_toggled)
	host.room_focus_stage = host.RoomFocusStage.new()
	host.room_focus_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visual_stack.add_child(host.room_focus_stage)
	host.environment_canvas.attach_room_header_buttons(compact_environment_row)
	host.ticket_desk = preload("res://scripts/ui/scratch_ticket_desk.gd").new()
	host.ticket_desk.install(host, compact_environment_row)
	host.environment_canvas.ticket_desk_requested.connect(host.ticket_desk.open_from_fixture)
	host.run_report_screen.ticket_shelf_requested.connect(host.ticket_desk.open)
	host.game_surface_canvas = host.GameSurfaceCanvasScript.new()
	if host.game_surface_canvas.has_method("bind_surface_audio_authority"):
		host.game_surface_canvas.call("bind_surface_audio_authority", host._game_surface_audio_authority)
	host.game_surface_canvas.custom_minimum_size = host.GAME_SURFACE_PREVIEW_MIN_SIZE
	host.game_surface_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.game_surface_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.game_surface_canvas.surface_action.connect(host._on_game_surface_action)
	host.game_surface_canvas.surface_action_blocked.connect(host._on_game_surface_action_blocked)
	host.game_surface_canvas.surface_pointer_action.connect(host._on_game_surface_pointer_action)
	host.game_surface_canvas.surface_music_cue.connect(host._on_game_surface_music_cue)
	host.game_surface_canvas.audio_status_changed.connect(host._on_surface_audio_status_changed)
	host.game_surface_canvas.view_geometry_changed.connect(host._on_game_surface_view_geometry_changed)
	host.room_focus_stage.install(host.environment_canvas, host.game_surface_canvas)
	host.environment_canvas.observer_clock = host._environment_simulation_time_msec
	host.game_surface_canvas.observer_clock = host._environment_simulation_time_msec
	host.cheat_dock = host.CheatDockScript.new()
	host.cheat_dock.action_selected.connect(Callable(host, "select_game_action"))
	host.add_child(host.cheat_dock)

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
