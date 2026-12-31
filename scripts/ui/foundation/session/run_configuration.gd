extends RefCounted

var app: FoundationMain
var main_menu_seed_counter: int = 0
var generated_menu_seed_text := ""
var home_type_option: OptionButton
var content_group_list: GridContainer
var content_group_toggles: Dictionary = {}
var selected_content_group_ids: Array = []
var challenge_list: VBoxContainer
var challenge_buttons: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func sync_main_menu_actions() -> void:
	if app.main_menu_background == null or app.run_config_panel == null:
		return
	var in_lobby := app.start_menu_controls.is_visible_in_tree() and not app.run_config_panel.visible and not app.main_menu_background.pool_practice_open()
	var portrait := bool(app.portrait_start_layout.get("active", false))
	app.main_menu_background.navigation.visible = in_lobby and not portrait
	app.portrait_start_actions.visible = in_lobby and portrait
	if in_lobby:
		app.main_menu_background.restore_focus.call_deferred()


func show_start_screen() -> void:
	app._set_current_screen(FoundationMain.SCREEN_START)
	if app.run_screen != null:
		app.run_screen.visible = false
	if app.start_screen != null:
		app.start_screen.visible = true
	set_title_controls_visible(true)


func set_title_controls_visible(enabled: bool) -> void:
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = enabled
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = enabled


func hide_title_for_overlay() -> void:
	for panel in [app.settings_menu, app.career_stats_screen, app.game_test_menu]:
		if panel != null:
			panel.visible = false
	set_title_controls_visible(false)


func restore_after_overlay() -> void:
	set_title_controls_visible(true)
	refresh_start_screen()


func restore_main_menu_surface_visibility() -> void:
	if app.start_screen != null:
		app.start_screen.visible = true
	if app.main_menu_panel != null:
		app.main_menu_panel.visible = true
	if app.start_menu_stack != null:
		app.start_menu_stack.visible = true
	set_title_controls_visible(true)
	if app.main_menu_background != null:
		app.main_menu_background.reset_room_focus()
	sync_main_menu_actions()
	for utility_button in [app.environment_library_button, app.game_library_button, app.inventory_button, app.career_button, app.settings_button, app.exit_game_button]:
		if utility_button is Button and is_instance_valid(utility_button):
			if FirstNightDemo.enabled() and utility_button not in [app.settings_button, app.exit_game_button]:
				continue
			utility_button.visible = true
			utility_button.disabled = false


func refresh_start_screen() -> void:
	if app.release_version_label != null:
		app.release_version_label.text = app._release_version_text()
	var save_slot_status := app.save_service.slot_status(app.autosave_slot_id, true) if app.save_service != null else {}
	var has_save := bool(save_slot_status.get("has_loadable", false))
	if app.start_status_label != null:
		if not app.content_validation_status_message.is_empty():
			app.start_status_label.text = app.content_validation_status_message
		elif not app.run_ui_build_failure_reason.is_empty():
			app.start_status_label.text = FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE
		elif has_save:
			if bool(save_slot_status.get("primary_corrupt", false)) and bool(save_slot_status.get("backup_loadable", false)):
				app.start_status_label.text = "Backup save available. Continue will recover the last good run."
			else:
				app.start_status_label.text = "Saved run ready"
		elif bool(save_slot_status.get("primary_corrupt", false)) or bool(save_slot_status.get("backup_corrupt", false)):
			app.start_status_label.text = "Saved run is corrupt and no backup can be loaded."
		elif app.start_status_label.text.begins_with("Saved run") or app.start_status_label.text.begins_with("Backup save"):
			app.start_status_label.text = ""
	if app.new_run_button != null:
		app.new_run_button.disabled = false
	if app.delete_saved_run_button != null:
		app.delete_saved_run_button.disabled = not bool(save_slot_status.get("primary_exists", false)) and not bool(save_slot_status.get("backup_exists", false))
	var tutorial_seed_locked := mandatory_tutorial_seed_locked()
	if app.main_menu_background != null:
		var destination := "Resume your saved run" if has_save else ("Choose lesson or new run" if tutorial_seed_locked else "Begin a new run")
		if FirstNightDemo.enabled():
			destination = "Continue your first night." if has_save else "First night demo · Gas Station to the Grand Casino door."
		app.main_menu_background.set_primary_destination("Continue" if has_save else "Play", destination)
	if app.seed_input != null:
		app.seed_input.editable = not tutorial_seed_locked
		app.seed_input.tooltip_text = "Start Lesson uses a fixed teaching seed; Skip Tutorial starts an ordinary generated run." if tutorial_seed_locked else "Set a deterministic seed for the next new run."
	if app.seed_status_label != null:
		app.seed_status_label.visible = tutorial_seed_locked
		app.seed_status_label.text = "Start Lesson uses a fixed seed. Skip Tutorial starts an ordinary run." if tutorial_seed_locked else ""
	if tutorial_seed_locked and app.start_status_label != null and not has_save \
			and app.content_validation_status_message.is_empty() and app.run_ui_build_failure_reason.is_empty():
		app.start_status_label.text = "Choose Start Lesson or Skip Tutorial for your first run."
	refresh_content_group_controls()
	refresh_challenge_controls()
	if FirstNightDemo.enabled():
		app.content_group_config_button.hide()
		app.challenge_select_button.hide()
		app.seed_status_label.show()
		app.seed_status_label.text = "First night demo · Enter a seed or start with a fresh one."
		app.run_config_start_button.text = "START FIRST NIGHT"
	if not app.run_ui_build_failure_reason.is_empty():
		FoundationMain.FoundationScreenBuilderScript.present_run_ui_unavailable(app)


func mandatory_tutorial_seed_locked() -> bool:
	if FirstNightDemo.enabled(): return false
	if not app.selected_challenge_id.is_empty():
		return false
	app.store_saves.ensure_profile_inventory()
	app.store_saves.ensure_meta_collection()
	return FoundationMain.TutorialFlowScript.should_auto_start(app.profile_inventory, app.meta_collection_service.presentation_snapshot())


func generate_menu_seed_text() -> String:
	main_menu_seed_counter = posmod(main_menu_seed_counter + 1, 1000000)
	var now: Dictionary = Time.get_datetime_dict_from_system()
	var year := int(now.get("year", 0))
	var month := maxi(1, int(now.get("month", 1)))
	var day := maxi(1, int(now.get("day", 1)))
	var tick_fragment := posmod(Time.get_ticks_usec(), 1000000)
	return "RUN-%04d%02d%02d-%06d-%03d" % [year, month, day, tick_fragment, main_menu_seed_counter]


func choose_menu_seed() -> String:
	generated_menu_seed_text = generate_menu_seed_text()
	if app.seed_input != null:
		app.seed_input.text = generated_menu_seed_text
	return generated_menu_seed_text


func refresh_menu_seed_text() -> void:
	if app.seed_input != null:
		choose_menu_seed()


func challenge_with_meta_home_for_run(seed_text: String, config: Dictionary) -> Dictionary:
	var normalized := RunState.normalize_challenge(seed_text, config)
	var mode := str(normalized.get("mode", "standard")).strip_edges().to_lower()
	if mode != "standard" or not str(normalized.get("completion_flag", "")).strip_edges().is_empty():
		return normalized
	app.store_saves.ensure_meta_collection()
	var modifiers := FoundationMain.JsonCoerceScript._copy_dict(normalized.get("modifiers", {}))
	if app.save_service != null:
		app.meta_collection_service.bind_saved_gear(app.save_service.load_home_gear(app.autosave_slot_id))
	var meta_modifiers: Dictionary = app.meta_collection_service.normal_run_start_modifiers()
	var selected := str(modifiers.get("home_archetype_id", "")).strip_edges()
	modifiers["owned"] = selected.is_empty() or selected == str(meta_modifiers.home_archetype_id)
	for key in meta_modifiers.keys():
		if str(key) == "home_archetype_id" and not str(modifiers.get("home_archetype_id", "")).strip_edges().is_empty():
			continue
		modifiers[str(key)] = meta_modifiers[key]
	normalized["modifiers"] = modifiers
	return normalized


func _ensure_start_menu_config_panels_built() -> void:
	if app.run_config_content_stack == null:
		return
	if app.content_group_panel == null:
		_build_content_group_controls(app.run_config_content_stack)
	if app.challenge_panel == null:
		_build_challenge_controls(app.run_config_content_stack)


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
	if app.content_group_panel != null and app.content_group_panel.visible:
		app.close_content_group_config()
	else:
		open_content_group_config()


func open_content_group_config() -> void:
	_ensure_start_menu_config_panels_built()
	if app.content_group_panel == null:
		return
	_ensure_menu_content_groups_initialized()
	refresh_content_group_controls()
	_show_run_configuration(app.content_group_panel)


func toggle_challenge_selection() -> void:
	if not _challenge_pack_loaded():
		return
	if app.challenge_panel != null and app.challenge_panel.visible:
		app.close_challenge_selection()
	else:
		open_challenge_selection()


func open_challenge_selection() -> void:
	var rebuild := app.challenge_panel != null
	_ensure_start_menu_config_panels_built()
	if app.challenge_panel == null or not _challenge_pack_loaded():
		return
	if rebuild:
		_rebuild_challenge_options()
		refresh_challenge_controls()
	_show_run_configuration(app.challenge_panel)


func open_run_configuration() -> void:
	_ensure_start_menu_config_panels_built()
	_show_run_configuration()


func _show_run_configuration(section: PanelContainer = null) -> void:
	if app.run_config_panel == null:
		return
	if section != null:
		for other in [app.challenge_panel, app.content_group_panel, app.career_stats_screen]:
			if other != null and other != section:
				other.visible = false
	# Setup can add panels and rebuild challenge buttons. The rest of the
	# interface already uses the current accessibility settings.
	if app.accessibility_tree_transform_active:
		app.ui_style.apply_accessibility_to_node(app.run_config_panel,
				app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())
	app._apply_mobile_start_layout()
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = false
	app.run_config_panel.visible = true
	set_run_config_base_controls_visible(true)
	if app.seed_input.editable:
		app.seed_input.grab_focus()
	else:
		app.content_group_config_button.grab_focus()
	if section != null:
		set_run_config_base_controls_visible(false)
		section.visible = true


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
		check.toggled.connect(on_content_group_toggled.bind(group_id))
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
	var options: Array = [{"id": RunState.HOME_SELECTION_RANDOM, "label": "Your home"}]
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
		app.store_saves.save(app.user_settings, "Home selection")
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
		app.challenge_select_button.visible = has_challenges and not FirstNightDemo.enabled()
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
