extends RefCounted

var app: FoundationMain
var home_type_option: OptionButton
var content_group_list: GridContainer
var content_group_toggles: Dictionary = {}
var selected_content_group_ids: Array = []
var challenge_list: VBoxContainer
var challenge_buttons: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func _ensure_start_menu_config_panels_built() -> void:
	if app.run_config_content_stack == null:
		return
	if app.content_group_panel == null:
		_build_content_group_controls(app.run_config_content_stack)
	if app.challenge_panel == null:
		_build_challenge_controls(app.run_config_content_stack)
	app.ui_style.apply_accessibility()


func _run_config_stack(parent: VBoxContainer, panel: PanelContainer, title: String, status: Label, on_done: Callable) -> VBoxContainer:
	panel.visible = false
	panel.custom_minimum_size = Vector2(0, 230)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(panel)
	var panel_margin := MarginContainer.new()
	panel_margin.add_theme_constant_override("margin_left", 12)
	panel_margin.add_theme_constant_override("margin_top", 10)
	panel_margin.add_theme_constant_override("margin_right", 12)
	panel_margin.add_theme_constant_override("margin_bottom", 10)
	panel_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(panel_margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_margin.add_child(stack)
	var heading_row := HBoxContainer.new()
	heading_row.add_theme_constant_override("separation", 8)
	heading_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	heading_row.custom_minimum_size = Vector2(0, 34)
	stack.add_child(heading_row)
	var heading := app._label(title, 14)
	heading.custom_minimum_size = Vector2(132, 28)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.clip_text = true
	app._set_control_font_color(heading, VisualStyle.YELLOW)
	heading_row.add_child(heading)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.clip_text = true
	app._set_control_font_color(status, VisualStyle.CYAN_2)
	heading_row.add_child(status)
	var done_button := app._button("Done", on_done)
	done_button.custom_minimum_size = Vector2(88, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	done_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	done_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	app._set_control_font_size(done_button, 12)
	heading_row.add_child(done_button)
	return stack


func _run_config_scroll(stack: VBoxContainer) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 164)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stack.add_child(scroll)
	return scroll


func _build_content_group_controls(parent: VBoxContainer) -> void:
	_ensure_menu_content_groups_initialized()
	app.content_group_panel = app._panel_container(Color("#070916", 0.92), VisualStyle.CYAN_2)
	app.content_group_status_label = app._label("", 11)
	app.content_group_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var stack := _run_config_stack(parent, app.content_group_panel, "Run Content", app.content_group_status_label, app.close_content_group_config)
	var home_row := HBoxContainer.new()
	home_row.add_theme_constant_override("separation", 8)
	home_row.custom_minimum_size = Vector2(0, 34)
	home_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(home_row)
	var home_label := app._label("Home", 12)
	home_label.custom_minimum_size = Vector2(92, 30)
	app._set_control_font_color(home_label, VisualStyle.YELLOW)
	home_row.add_child(home_label)
	home_type_option = OptionButton.new()
	home_type_option.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	home_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app._set_control_font_color(home_type_option, VisualStyle.WHITE)
	app._set_control_font_size(home_type_option, 12)
	home_type_option.item_selected.connect(_on_home_type_selected)
	home_row.add_child(home_type_option)
	var scroll := _run_config_scroll(stack)
	content_group_list = GridContainer.new()
	content_group_list.columns = 3
	content_group_list.add_theme_constant_override("h_separation", 10)
	content_group_list.add_theme_constant_override("v_separation", 6)
	content_group_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_group_list)
	_rebuild_content_group_toggles()
	refresh_content_group_controls()


func _build_challenge_controls(parent: VBoxContainer) -> void:
	app.challenge_panel = app._panel_container(Color("#070916", 0.92), VisualStyle.PINK_2)
	app.challenge_status_label = app._label("", 11)
	var stack := _run_config_stack(parent, app.challenge_panel, "Challenges", app.challenge_status_label, app.close_challenge_selection)
	var scroll := _run_config_scroll(stack)
	challenge_list = VBoxContainer.new()
	challenge_list.add_theme_constant_override("separation", 6)
	challenge_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(challenge_list)
	_rebuild_challenge_options()
	refresh_challenge_controls()


func toggle_content_group_config() -> void:
	_ensure_start_menu_config_panels_built()
	if app.content_group_panel == null:
		return
	if app.content_group_panel.visible:
		app.close_content_group_config()
	else:
		open_content_group_config()


func open_content_group_config() -> void:
	_ensure_start_menu_config_panels_built()
	if app.content_group_panel == null:
		return
	if app.challenge_panel != null:
		app.challenge_panel.visible = false
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	_ensure_menu_content_groups_initialized()
	refresh_content_group_controls()
	open_run_configuration()
	set_run_config_base_controls_visible(false)
	app.content_group_panel.visible = true


func toggle_challenge_selection() -> void:
	_ensure_start_menu_config_panels_built()
	if app.challenge_panel == null or not _challenge_pack_loaded():
		return
	if app.challenge_panel.visible:
		app.close_challenge_selection()
	else:
		open_challenge_selection()


func open_challenge_selection() -> void:
	_ensure_start_menu_config_panels_built()
	if app.challenge_panel == null or not _challenge_pack_loaded():
		return
	if app.content_group_panel != null:
		app.content_group_panel.visible = false
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	_rebuild_challenge_options()
	refresh_challenge_controls()
	open_run_configuration()
	set_run_config_base_controls_visible(false)
	app.challenge_panel.visible = true


func open_run_configuration() -> void:
	_ensure_start_menu_config_panels_built()
	if app.run_config_panel == null:
		return
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = false
	app.run_config_panel.visible = true
	set_run_config_base_controls_visible(true)
	if app.seed_input.editable:
		app.seed_input.grab_focus()
	else:
		app.content_group_config_button.grab_focus()


func close_run_configuration() -> void:
	if app.content_group_panel != null:
		app.content_group_panel.visible = false
	if app.challenge_panel != null:
		app.challenge_panel.visible = false
	if app.run_config_panel != null:
		app.run_config_panel.visible = false
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true


func set_run_config_base_controls_visible(is_visible: bool) -> void:
	if app.run_config_content_stack == null:
		return
	for child in app.run_config_content_stack.get_children():
		if child == app.content_group_panel or child == app.challenge_panel:
			continue
		child.visible = is_visible


func _rebuild_content_group_toggles() -> void:
	if content_group_list == null:
		return
	for child in content_group_list.get_children():
		child.queue_free()
	content_group_toggles = {}
	if app.library == null:
		return
	var options := app.library.content_group_options(selected_content_group_ids)
	content_group_list.columns = clampi(ceili(float(options.size()) / 5.0), 2, 4)
	for option_value in options:
		if typeof(option_value) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = option_value
		var group_id := str(option.get("id", ""))
		if group_id.is_empty():
			continue
		var check := CheckBox.new()
		var label := str(option.get("display_name", group_id.capitalize()))
		check.set_meta("content_group_label", label)
		check.tooltip_text = str(option.get("description", ""))
		check.button_pressed = bool(option.get("selected", false))
		check.text = "%s %s" % ["[X]" if check.button_pressed else "[ ]", label]
		check.custom_minimum_size = Vector2(0, 30)
		check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		app._set_control_font_color(check, VisualStyle.WHITE)
		app._set_control_font_size(check, 11)
		check.toggled.connect(Callable(app, "_on_content_group_toggled").bind(group_id))
		content_group_list.add_child(check)
		content_group_toggles[group_id] = check


func _ensure_menu_content_groups_initialized() -> void:
	if app.library == null:
		return
	if selected_content_group_ids.is_empty():
		selected_content_group_ids = app.library.default_content_group_ids()


func on_content_group_toggled(pressed: bool, group_id: String) -> void:
	if app.library == null or group_id.is_empty():
		return
	var selected := _selected_content_group_set()
	if pressed:
		selected[group_id] = true
	else:
		selected.erase(group_id)
	selected_content_group_ids = app.library.normalize_content_group_ids(selected.keys())
	refresh_content_group_controls()


func refresh_content_group_controls() -> void:
	if app.library == null:
		return
	selected_content_group_ids = app.library.normalize_content_group_ids(selected_content_group_ids)
	app.selected_home_type_id = normalize_home_type_id(app.selected_home_type_id)
	_refresh_home_type_controls()
	var selected := _selected_content_group_set()
	for group_id in content_group_toggles.keys():
		var check := content_group_toggles[group_id] as CheckBox
		if check == null:
			continue
		var should_press := bool(selected.get(str(group_id), false))
		if check.button_pressed != should_press:
			check.set_pressed_no_signal(should_press)
		var label := str(check.get_meta("content_group_label", str(group_id).capitalize()))
		check.text = "%s %s" % ["[X]" if should_press else "[ ]", label]
	if app.content_group_status_label != null:
		var selected_count := selected_content_group_ids.size()
		var total_count := app.library.content_groups.size()
		app.content_group_status_label.text = "%d of %d groups enabled" % [selected_count, total_count]


func _refresh_home_type_controls() -> void:
	if home_type_option == null:
		return
	home_type_option.clear()
	var options := home_type_options()
	var selected_index := 0
	for index in range(options.size()):
		var option: Dictionary = options[index]
		var option_id := str(option.get("id", RunState.HOME_SELECTION_RANDOM))
		home_type_option.add_item(str(option.get("label", option_id.capitalize())))
		home_type_option.set_item_metadata(index, option_id)
		if option_id == app.selected_home_type_id:
			selected_index = index
	home_type_option.select(selected_index)
	home_type_option.tooltip_text = "Choose the home this run starts in."


func home_type_options() -> Array:
	var options: Array = [{"id": RunState.HOME_SELECTION_RANDOM, "label": "Random"}]
	if app.library == null:
		return options
	for archetype_value in app.library.environment_archetypes:
		if typeof(archetype_value) != TYPE_DICTIONARY:
			continue
		var archetype: Dictionary = archetype_value
		if str(archetype.get("kind", "")) != "home":
			continue
		var home_id := str(archetype.get("id", "")).strip_edges()
		if home_id.is_empty():
			continue
		options.append({
			"id": home_id,
			"label": _home_type_label(archetype),
		})
	return options


func _home_type_label(archetype: Dictionary) -> String:
	var display_name := str(archetype.get("display_name", "")).strip_edges()
	if not display_name.is_empty():
		return display_name
	var nouns := FoundationMain.JsonCoerceScript._raw_string_array(archetype.get("name_nouns", []))
	if not nouns.is_empty():
		return str(nouns[0])
	return str(archetype.get("id", "Home")).replace("_", " ").capitalize()


func normalize_home_type_id(home_id: String) -> String:
	var clean_id := home_id.strip_edges()
	if clean_id.is_empty():
		return RunState.HOME_SELECTION_RANDOM
	if clean_id == RunState.HOME_SELECTION_RANDOM:
		return clean_id
	if app.library == null:
		return clean_id
	for option in home_type_options():
		if typeof(option) == TYPE_DICTIONARY and str((option as Dictionary).get("id", "")) == clean_id:
			return clean_id
	return RunState.HOME_SELECTION_RANDOM


func _on_home_type_selected(index: int) -> void:
	if home_type_option == null:
		return
	var selected_id := RunState.HOME_SELECTION_RANDOM
	var metadata: Variant = home_type_option.get_item_metadata(index)
	if metadata != null:
		selected_id = str(metadata)
	app.selected_home_type_id = normalize_home_type_id(selected_id)
	if app.user_settings != null:
		app.user_settings.selected_home_type_id = app.selected_home_type_id
		app.meta_items.persist_or_warn(app.user_settings, "Home selection")
	_refresh_home_type_controls()


func _challenge_pack_loaded() -> bool:
	return app.library != null and not app.library.challenges.is_empty()


func _rebuild_challenge_options() -> void:
	if challenge_list == null:
		return
	for child in challenge_list.get_children():
		child.queue_free()
	challenge_buttons = {}
	if not _challenge_pack_loaded():
		return
	var standard_button := _challenge_option_button("Standard Run", "Use the seed and run content settings.", "")
	challenge_list.add_child(standard_button)
	challenge_buttons[""] = standard_button
	for option_value in app.library.challenge_options(app.selected_challenge_id):
		if typeof(option_value) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = option_value
		var challenge_id := str(option.get("id", "")).strip_edges()
		if challenge_id.is_empty():
			continue
		var title := str(option.get("title", challenge_id.capitalize()))
		var description := str(option.get("description", ""))
		var completion_flag := str(option.get("completion_flag", ""))
		var completed := app.profile_inventory != null and app.profile_inventory.has_challenge_completion(completion_flag)
		var button_title := "%s (Complete)" % title if completed else title
		var button := _challenge_option_button(button_title, description, challenge_id)
		challenge_list.add_child(button)
		challenge_buttons[challenge_id] = button
	refresh_challenge_controls()


func _challenge_option_button(title: String, description: String, challenge_id: String) -> Button:
	var button := app._button(title, Callable(app, "_on_challenge_selected").bind(challenge_id))
	button.tooltip_text = description
	button.custom_minimum_size = Vector2(0, FoundationMain.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	app._set_control_font_size(button, 12)
	return button


func refresh_challenge_controls() -> void:
	var has_challenges := _challenge_pack_loaded()
	if app.challenge_select_button != null:
		app.challenge_select_button.visible = has_challenges
		app.challenge_select_button.disabled = not has_challenges
	if not has_challenges:
		app.selected_challenge_id = ""
		if app.challenge_panel != null:
			app.challenge_panel.visible = false
		if app.challenge_status_label != null:
			app.challenge_status_label.text = ""
		return
	if not app.selected_challenge_id.is_empty() and app.library.challenge(app.selected_challenge_id).is_empty():
		app.selected_challenge_id = ""
	for challenge_id in challenge_buttons.keys():
		var button := challenge_buttons[challenge_id] as Button
		if button == null:
			continue
		if str(challenge_id) == app.selected_challenge_id:
			app._style_selected_button(button)
		else:
			button.add_theme_stylebox_override("normal", VisualStyle.pixel_box(VisualStyle.DARK_2, VisualStyle.CYAN_2, 1))
			button.add_theme_stylebox_override("hover", VisualStyle.pixel_box(VisualStyle.DARK_3, VisualStyle.CYAN, 1))
			button.add_theme_stylebox_override("pressed", VisualStyle.pixel_box(VisualStyle.BLUE, VisualStyle.YELLOW, 1))
	if app.challenge_status_label != null:
		app.challenge_status_label.text = _selected_challenge_status_text()
	if app.challenge_select_button != null:
		app.challenge_select_button.text = "Challenges" if app.selected_challenge_id.is_empty() else "Challenge: %s" % str(app.library.challenge(app.selected_challenge_id).get("title", app.selected_challenge_id))
		app.challenge_select_button.tooltip_text = _selected_challenge_status_text()


func _selected_challenge_status_text() -> String:
	if not _challenge_pack_loaded():
		return ""
	if app.selected_challenge_id.is_empty():
		return "%d challenges loaded; standard run selected" % app.library.challenges.size()
	var challenge_def := app.library.challenge(app.selected_challenge_id)
	var title := str(challenge_def.get("title", app.selected_challenge_id.capitalize()))
	var completion_flag := str(challenge_def.get("completion_flag", ""))
	var completed := app.profile_inventory != null and app.profile_inventory.has_challenge_completion(completion_flag)
	var suffix := "complete" if completed else "not complete"
	return "%s selected; %s" % [title, suffix]


func _selected_content_group_set() -> Dictionary:
	var result: Dictionary = {}
	for group_id in selected_content_groups_for_new_run():
		result[str(group_id)] = true
	return result


func selected_content_groups_for_new_run() -> Array:
	if app.library == null:
		return []
	return app.library.normalize_content_group_ids(selected_content_group_ids)


func content_group_option_snapshot() -> Array:
	if app.library == null:
		return []
	return app.library.content_group_options(selected_content_groups_for_new_run())


func challenge_option_snapshot() -> Array:
	if not _challenge_pack_loaded():
		return []
	return app.library.challenge_options(app.selected_challenge_id)


func _content_group_challenge_for_seed(seed_text: String) -> Dictionary:
	if app.library == null:
		return RunState.standard_challenge(seed_text)
	var selected := selected_content_groups_for_new_run()
	var defaults := app.library.default_content_group_ids()
	if JSON.stringify(selected) == JSON.stringify(defaults):
		return RunState.standard_challenge(seed_text)
	return RunState.custom_challenge("content_groups", seed_text, {"content_groups": selected})


func new_run_challenge_for_seed(seed_text: String) -> Dictionary:
	app.run_start.ensure_full_content_library_loaded()
	_ensure_menu_content_groups_initialized()
	var config: Dictionary
	if _challenge_pack_loaded() and not app.selected_challenge_id.is_empty():
		config = app.library.challenge_config_for(app.selected_challenge_id, seed_text)
	else:
		config = _content_group_challenge_for_seed(seed_text)
	return _challenge_with_home_selection(seed_text, config)


func _challenge_with_home_selection(seed_text: String, config: Dictionary) -> Dictionary:
	var normalized := RunState.normalize_challenge(seed_text, config)
	var modifiers := FoundationMain.JsonCoerceScript._copy_dict(normalized.get("modifiers", {}))
	var home_id := normalize_home_type_id(app.selected_home_type_id)
	if home_id == RunState.HOME_SELECTION_RANDOM:
		modifiers.erase("home_archetype_id")
	else:
		modifiers["home_archetype_id"] = home_id
	normalized["modifiers"] = modifiers
	return normalized
