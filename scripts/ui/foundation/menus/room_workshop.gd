extends RefCounted

var app: FoundationMain
var environment_test_refresh_counter := 0
var environment_test_scenarios_by_venue: Dictionary = {}
var environment_test_scenarios_by_id: Dictionary = {}
var environment_test_status_label: Label
var environment_test_weather_option: OptionButton
var environment_test_day_option: OptionButton
var environment_test_happening_mode_option: OptionButton
var environment_test_happening_checks: Dictionary = {}
var environment_test_next_missing_button: Button


func _init(scene: FoundationMain) -> void:
	app = scene


func _build_environment_test_menu() -> void:
	environment_test_scenarios_by_venue = app.library.environment_test_scenario_catalog()
	for pool in environment_test_scenarios_by_venue.values():
		if pool is Array:
			for entry in pool:
				if entry is Dictionary:
					environment_test_scenarios_by_id[str(entry.get("id", ""))] = entry
	app.environment_test_menu = preload("res://scenes/night_bus_station.tscn").instantiate() as FoundationMain.NightBusSelector
	app.environment_test_menu.hide()
	app.add_child(app.environment_test_menu)
	app.environment_test_menu.terminal_cue.connect(app._play_environment_audio_cue)
	app.environment_test_menu.boarding_requested.connect(_board_environment_test_bus)
	app.environment_test_menu.real_run_requested.connect(_request_environment_real_run)
	app.environment_test_back_button = app.environment_test_menu.exit_sign
	app.environment_test_back_button.pressed.connect(app.close_environment_test_menu)
	app.environment_test_seed_input = app.environment_test_menu.seed
	app.environment_test_archetype_option = _environment_test_model()
	app.environment_test_layer_option = _environment_test_model()
	app.environment_test_scenario_option = _environment_test_model()
	app.environment_test_menu.stop_selected.connect(func(index: int) -> void:
		app.environment_test_archetype_option.select(index)
		_on_environment_test_archetype_selected(index)
	)
	app.environment_test_archetype_option.item_selected.connect(app.environment_test_menu.choose_stop)
	app.environment_test_scenario_option.item_selected.connect(_on_environment_test_scenario_selected)
	app.environment_test_layer_option.item_selected.connect(_on_environment_test_layer_selected)
	environment_test_weather_option = _environment_test_model()
	_environment_test_add_option(environment_test_weather_option, "Default", "default")
	_environment_test_add_option(environment_test_weather_option, "Random", "random")
	for id in TownState.WEATHER_IDS:
		_environment_test_add_option(environment_test_weather_option, str(id).capitalize(), id)
	environment_test_day_option = _environment_test_model()
	_environment_test_add_option(environment_test_day_option, "Default", "default")
	_environment_test_add_option(environment_test_day_option, "Random", "random")
	for id in TownState.DAY_TYPE_IDS:
		_environment_test_add_option(environment_test_day_option, str(id).capitalize(), id)
	environment_test_happening_mode_option = _environment_test_model()
	for mode in ["default", "random", "none", "custom"]:
		_environment_test_add_option(environment_test_happening_mode_option, "Choose events" if mode == "custom" else str(mode).capitalize(), mode)
	environment_test_happening_mode_option.item_selected.connect(_on_environment_test_happening_mode_selected)
	for id in TownState.HAPPENING_IDS:
		var check := CheckBox.new()
		check.text = str(id).capitalize()
		check.disabled = true
		check.set_meta("environment_test_happening_id", id)
		check.add_theme_font_size_override("font_size", 14)
		app._set_control_font_color(check, FoundationMain.NightBusSelector.PRINT)
		app.environment_test_menu.event_checks.add_child(check)
		environment_test_happening_checks[id] = check
	app.environment_test_menu.mount_wheel(app.environment_test_menu.desk, 36, "Starting area", app.environment_test_layer_option)
	app.environment_test_menu.mount_wheel(app.environment_test_menu.logbook, 78, "Weather forecast", environment_test_weather_option)
	app.environment_test_menu.mount_wheel(app.environment_test_menu.logbook, 78, "Day of the week", environment_test_day_option)
	app.environment_test_menu.mount_wheel(app.environment_test_menu.logbook, 71, "Town events", environment_test_happening_mode_option)
	environment_test_next_missing_button = app.environment_test_menu.placement_button
	environment_test_next_missing_button.pressed.connect(_load_next_missing_environment_layout)
	environment_test_status_label = app.environment_test_menu.placement_status
	_populate_environment_test_archetypes()


func _request_environment_real_run(preset: String) -> bool:
	if app.environment_test_menu == null or not app.environment_test_menu.visible or app.environment_test_menu.departing:
		return false
	if preset not in [RunGenerator.REAL_RUN_ROURKE, RunGenerator.REAL_RUN_GOLD]:
		return false
	return app.main_menu.request_new_run_start(_start_environment_real_run_confirmed.bind(preset), true)


func _start_environment_real_run_confirmed(preset: String) -> bool:
	if app.environment_test_menu == null or not app.environment_test_menu.visible:
		return false
	var seed := app.environment_test_seed_input.text.strip_edges()
	if seed.is_empty():
		seed = app.environment_test_seed_input.placeholder_text
	app.environment_test_menu.set_real_run_status("Preparing your run…", true)
	var accepted := app.run_start.begin_foundation_run(seed, {}, false, true, _complete_environment_real_run.bind(preset), preset)
	if not accepted and app.environment_test_menu.rourke_real_run_button.disabled:
		app.environment_test_menu.set_real_run_status("Could not start a new run.")
	return accepted


func close_environment_selector_for_real_run() -> void:
	if app.environment_test_menu.visible:
		app.environment_test_menu.hide()
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.environment_test_menu)
	app.environment_test_menu.set_real_run_status()


func _complete_environment_real_run(accepted: bool, preset: String) -> bool:
	if not accepted:
		app.environment_test_menu.set_real_run_status("Could not start a new run.")
		return false
	close_environment_selector_for_real_run()
	if app.run_screen != null:
		app.run_screen.show()
	if preset == RunGenerator.REAL_RUN_ROURKE:
		return app.cabinet_entry.enter_grand_casino_duel_surface()
	app._show_message("Linda is ready for your Gold Players Card review. Visit the Cashout Counter.")
	app.room_interaction.focus_interactable_object("casino_fixture:cage_counter")
	app._refresh()
	return true


func _board_environment_test_bus() -> void:
	var result := start_environment_test_session()
	if not result.get("ok", false):
		app.environment_test_menu.reset_bus()
		app.environment_test_menu.inspect_ticket_window()
		environment_test_status_label.text = "\n".join(PackedStringArray(result.get("errors", ["Could not board the bus."])))
		environment_test_status_label.show()


func _environment_test_model() -> OptionButton:
	var option := OptionButton.new()
	app.environment_test_menu.models.add_child(option)
	return option


func _environment_test_add_option(option: OptionButton, label_text: String, id: String) -> void:
	var index := option.item_count
	option.add_item(label_text)
	option.set_item_metadata(index, id)


func environment_test_select_id(option: OptionButton, wanted_id: String) -> bool:
	if option == null:
		return false
	var clean_id := wanted_id.strip_edges()
	for index in range(option.item_count):
		if str(option.get_item_metadata(index)).strip_edges() == clean_id:
			option.select(index)
			return true
	return false


func _environment_test_placement_pass_active() -> bool:
	return app.user_settings != null and bool(app.user_settings.developer_slot_placement_mode)


func _populate_environment_test_archetypes() -> void:
	if app.environment_test_archetype_option == null or app.library == null:
		return
	app.environment_test_archetype_option.clear()
	for definition_value in app.library.environment_archetypes:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = definition_value
		var archetype_id := str(definition.get("id", "")).strip_edges()
		if archetype_id.is_empty():
			continue
		var display_name := str(definition.get("display_name", "")).strip_edges()
		if display_name.is_empty():
			display_name = archetype_id.replace("_", " ").capitalize()
		_environment_test_add_option(app.environment_test_archetype_option, display_name, archetype_id)
	app.environment_test_menu.fill_route(app.environment_test_archetype_option)
	if app.environment_test_archetype_option.item_count > 0:
		app.environment_test_archetype_option.select(0)
		_refresh_environment_test_identity_options()


func _on_environment_test_archetype_selected(_index: int) -> void:
	_refresh_environment_test_identity_options()


func _on_environment_test_scenario_selected(_index: int) -> void:
	_sync_environment_test_layer_to_scenario()


func _on_environment_test_layer_selected(_index: int) -> void:
	var scenario_id := app._environment_test_selected_id(app.environment_test_scenario_option)
	if scenario_id not in ["__default", "__none"] and str(environment_test_scenarios_by_id.get(scenario_id, {}).get("layer_id", "")) != app._environment_test_selected_id(app.environment_test_layer_option):
		environment_test_select_id(app.environment_test_scenario_option, "__default")
	_refresh_environment_test_completion_presentation()


func _refresh_environment_test_identity_options() -> void:
	if app.library == null or app.environment_test_scenario_option == null or app.environment_test_layer_option == null:
		return
	var previous_scenario_id := app._environment_test_selected_id(app.environment_test_scenario_option)
	var previous_layer_id := app._environment_test_selected_id(app.environment_test_layer_option)
	var archetype_id := app._environment_test_selected_id(app.environment_test_archetype_option)
	var placement_pass := _environment_test_placement_pass_active()
	app.environment_test_scenario_option.clear()
	if not placement_pass:
		_environment_test_add_option(app.environment_test_scenario_option, "Usual room scenario", "__default")
	_environment_test_add_option(app.environment_test_scenario_option, "Base / No Scenario", "__none")
	for scenario_value in environment_test_scenarios_by_venue.get(archetype_id, []):
		if typeof(scenario_value) != TYPE_DICTIONARY:
			continue
		var scenario: Dictionary = scenario_value
		var scenario_id := str(scenario.get("id", "")).strip_edges()
		if scenario_id.is_empty():
			continue
		var scenario_name := str(scenario.get("display_name", scenario.get("name", ""))).strip_edges()
		if scenario_name.is_empty():
			scenario_name = scenario_id.replace("_", " ").capitalize()
		_environment_test_add_option(app.environment_test_scenario_option, scenario_name, scenario_id)
	app.environment_test_layer_option.clear()
	var archetype := app.library.environment_archetype(archetype_id)
	var layers := FoundationMain.JsonCoerceScript._copy_dict(archetype.get("layers", {}))
	if layers.is_empty() or not placement_pass:
		var entrance_label := "Main room" if placement_pass else "Usual entrance"
		_environment_test_add_option(app.environment_test_layer_option, entrance_label, "")
	var ordered_layer_ids: Array = []
	ordered_layer_ids.assign(layers.keys())
	for layer_id_value in ordered_layer_ids:
		var layer_id := str(layer_id_value)
		var layer := FoundationMain.JsonCoerceScript._copy_dict(layers.get(layer_id_value, {}))
		var layer_name := str(layer.get("layer_display_name", layer_id.replace("_", " ").capitalize()))
		_environment_test_add_option(app.environment_test_layer_option, layer_name, layer_id)
	var fallback_scenario_id := "__none" if placement_pass else "__default"
	if not environment_test_select_id(app.environment_test_scenario_option, previous_scenario_id):
		environment_test_select_id(app.environment_test_scenario_option, fallback_scenario_id)
	if not environment_test_select_id(app.environment_test_layer_option, previous_layer_id):
		var default_layer_id := str(archetype.get("default_layer_id", "")).strip_edges()
		if default_layer_id.is_empty() or not environment_test_select_id(app.environment_test_layer_option, default_layer_id):
			app.environment_test_layer_option.select(0)
	_sync_environment_test_layer_to_scenario()


func _sync_environment_test_layer_to_scenario() -> void:
	if app.library == null or app.environment_test_scenario_option == null or app.environment_test_layer_option == null:
		return
	var scenario_id := app._environment_test_selected_id(
		app.environment_test_scenario_option,
		"__none" if _environment_test_placement_pass_active() else "__default"
	)
	var exact_scenario := scenario_id not in ["__default", "__none"]
	if exact_scenario:
		environment_test_select_id(app.environment_test_layer_option, str(environment_test_scenarios_by_id.get(scenario_id, {}).get("layer_id", "")))
	var archetype_id := app._environment_test_selected_id(app.environment_test_archetype_option)
	var layers := FoundationMain.JsonCoerceScript._copy_dict(app.library.environment_archetype(archetype_id).get("layers", {}))
	app.environment_test_layer_option.disabled = layers.is_empty() or (exact_scenario and _environment_test_placement_pass_active())
	app.environment_test_layer_option.tooltip_text = "Exact scenarios always open in their authored area." if exact_scenario else "Choose the starting area for this base room."
	_refresh_environment_test_completion_presentation()


func _environment_test_layout_environment(
	archetype_id: String,
	layer_id: String,
	scenario_id: String
) -> Dictionary:
	var environment: Dictionary = {"archetype_id": archetype_id.strip_edges()}
	var clean_layer_id := layer_id.strip_edges()
	if not clean_layer_id.is_empty():
		environment["current_layer_id"] = clean_layer_id
	var clean_scenario_id := scenario_id.strip_edges()
	if clean_scenario_id not in ["", "__default", "__none", FoundationMain.DeveloperPlacementStoreScript.BASE_LAYOUT_ID]:
		environment["scenario_id"] = clean_scenario_id
		environment["scenario_state"] = {
			"id": clean_scenario_id,
			"layer_id": clean_layer_id,
		}
	return environment


func _environment_test_current_layout_environment() -> Dictionary:
	var archetype_id := app._environment_test_selected_id(app.environment_test_archetype_option)
	var scenario_id := app._environment_test_selected_id(
		app.environment_test_scenario_option,
		"__none" if _environment_test_placement_pass_active() else "__default"
	)
	var layer_id := app._environment_test_selected_id(app.environment_test_layer_option)
	if scenario_id not in ["__default", "__none"]:
		layer_id = str(environment_test_scenarios_by_id.get(scenario_id, {}).get("layer_id", layer_id)).strip_edges()
	return _environment_test_layout_environment(archetype_id, layer_id, scenario_id)


func _environment_test_status_prefix(saved: bool) -> String:
	return "SAVED · " if saved else "TODO · "


func _environment_test_scenario_name(scenario_id: String) -> String:
	var scenario: Dictionary = environment_test_scenarios_by_id.get(scenario_id, {})
	var scenario_name := str(scenario.get("display_name", scenario.get("name", ""))).strip_edges()
	return scenario_name if not scenario_name.is_empty() else scenario_id.replace("_", " ").capitalize()


func _environment_test_layer_name(archetype_id: String, layer_id: String) -> String:
	if layer_id.strip_edges().is_empty():
		return "Main room"
	var layers := FoundationMain.JsonCoerceScript._copy_dict(app.library.environment_archetype(archetype_id).get("layers", {}))
	var layer := FoundationMain.JsonCoerceScript._copy_dict(layers.get(layer_id, {}))
	return str(layer.get("layer_display_name", layer_id.replace("_", " ").capitalize()))


func _environment_test_friendly_layout_name(layout_id: String) -> String:
	var separator := layout_id.find("::")
	if separator < 0:
		return layout_id
	var map_id := layout_id.left(separator)
	var scenario_id := layout_id.substr(separator + 2)
	var archetype_id := map_id
	var layer_id := ""
	var layer_separator := map_id.find(":")
	if layer_separator >= 0:
		archetype_id = map_id.left(layer_separator)
		layer_id = map_id.substr(layer_separator + 1)
	var archetype := app.library.environment_archetype(archetype_id)
	var environment_name := str(archetype.get("display_name", "")).strip_edges()
	if environment_name.is_empty():
		environment_name = archetype_id.replace("_", " ").capitalize()
	if not layer_id.is_empty():
		environment_name += " - %s" % _environment_test_layer_name(archetype_id, layer_id)
	var context_name := "Base / No Scenario" if scenario_id == FoundationMain.DeveloperPlacementStoreScript.BASE_LAYOUT_ID else _environment_test_scenario_name(scenario_id)
	return "%s / %s" % [environment_name, context_name]


func _environment_test_next_missing_layout_id(coverage: Dictionary = {}) -> String:
	var snapshot := coverage if not coverage.is_empty() else FoundationMain.DeveloperPlacementStoreScript.coverage_snapshot()
	var next_missing := str(snapshot.get("next_missing_layout_id", "")).strip_edges()
	if not next_missing.is_empty():
		return next_missing
	var missing := FoundationMain.JsonCoerceScript._copy_array(snapshot.get("missing_layout_ids", []))
	return str(missing[0]).strip_edges() if not missing.is_empty() else ""


func _refresh_environment_test_completion_presentation() -> void:
	if app.library == null or app.environment_test_scenario_option == null or app.environment_test_layer_option == null:
		return
	var placement_pass := _environment_test_placement_pass_active()
	if environment_test_next_missing_button != null:
		environment_test_next_missing_button.visible = placement_pass
	environment_test_status_label.visible = placement_pass
	if not placement_pass:
		if environment_test_status_label != null:
			var selected_scenario_id := app._environment_test_selected_id(app.environment_test_scenario_option, "__default")
			if selected_scenario_id not in ["__default", "__none"]:
				var authored_layer_id := str(environment_test_scenarios_by_id.get(selected_scenario_id, {}).get("layer_id", "")).strip_edges()
				var area_label := "main room" if authored_layer_id.is_empty() else _environment_test_layer_name(
					app._environment_test_selected_id(app.environment_test_archetype_option), authored_layer_id
				)
				environment_test_status_label.text = "Scenario opens in %s." % area_label
			elif not FoundationMain.JsonCoerceScript._copy_dict(app.library.environment_archetype(
				app._environment_test_selected_id(app.environment_test_archetype_option)
			).get("layers", {})).is_empty():
				environment_test_status_label.text = "Base / normal selection: choose any starting area."
			else:
				environment_test_status_label.text = "%d scenario choice(s) available." % app.environment_test_scenario_option.item_count
		_refresh_environment_test_board()
		return

	var archetype_id := app._environment_test_selected_id(app.environment_test_archetype_option)
	var selected_layer_id := app._environment_test_selected_id(app.environment_test_layer_option)
	for index in range(app.environment_test_scenario_option.item_count):
		var scenario_id := str(app.environment_test_scenario_option.get_item_metadata(index)).strip_edges()
		if scenario_id == "__none":
			var base_environment := _environment_test_layout_environment(archetype_id, selected_layer_id, scenario_id)
			app.environment_test_scenario_option.set_item_text(
				index,
				"%sBase / No Scenario" % _environment_test_status_prefix(
					FoundationMain.DeveloperPlacementStoreScript.layout_saved(base_environment)
				)
			)
		elif scenario_id != "__default":
			var scenario_layer_id := str(environment_test_scenarios_by_id.get(scenario_id, {}).get("layer_id", "")).strip_edges()
			var scenario_environment := _environment_test_layout_environment(
				archetype_id, scenario_layer_id, scenario_id
			)
			app.environment_test_scenario_option.set_item_text(
				index,
				"%s%s" % [
					_environment_test_status_prefix(FoundationMain.DeveloperPlacementStoreScript.layout_saved(scenario_environment)),
					_environment_test_scenario_name(scenario_id),
				]
			)
	for index in range(app.environment_test_layer_option.item_count):
		var layer_id := str(app.environment_test_layer_option.get_item_metadata(index)).strip_edges()
		var layer_environment := _environment_test_layout_environment(archetype_id, layer_id, "__none")
		app.environment_test_layer_option.set_item_text(
			index,
			"%s%s" % [
				_environment_test_status_prefix(FoundationMain.DeveloperPlacementStoreScript.layout_saved(layer_environment)),
				_environment_test_layer_name(archetype_id, layer_id),
			]
		)

	var coverage := FoundationMain.DeveloperPlacementStoreScript.coverage_snapshot()
	var next_missing := _environment_test_next_missing_layout_id(coverage)
	if environment_test_next_missing_button != null:
		environment_test_next_missing_button.disabled = next_missing.is_empty()
		environment_test_next_missing_button.text = "All Layouts Saved" if next_missing.is_empty() else "Load Next Missing"
		environment_test_next_missing_button.tooltip_text = (
			"Every authored placement layout is saved."
			if next_missing.is_empty()
			else "Select and spawn %s." % _environment_test_friendly_layout_name(next_missing)
		)
	if environment_test_status_label != null:
		var current_environment := _environment_test_current_layout_environment()
		var current_layout_id := FoundationMain.DeveloperPlacementStoreScript.layout_id(current_environment)
		var current_state := "SAVED" if FoundationMain.DeveloperPlacementStoreScript.layout_saved(current_environment) else "TODO"
		var next_label := "complete" if next_missing.is_empty() else _environment_test_friendly_layout_name(next_missing)
		environment_test_status_label.text = "Placement pass: %d/%d saved. Current: %s · %s. Next: %s." % [
			int(coverage.get("saved_layout_count", 0)),
			int(coverage.get("expected_layout_count", 0)),
			current_state,
			_environment_test_friendly_layout_name(current_layout_id),
			next_label,
		]
	_refresh_environment_test_board()


func _refresh_environment_test_board() -> void:
	var id := app._environment_test_selected_id(app.environment_test_archetype_option)
	var venue := app.library.environment_archetype(id)
	var floor_id := app._environment_test_selected_id(app.environment_test_layer_option)
	if floor_id.is_empty():
		floor_id = str(venue.get("default_layer_id", ""))
	var floor_data: Dictionary = venue.get("layers", {}).get(floor_id, {})
	var room_key := str(floor_data.get("art_key", venue.get("art_key", id)))
	app.environment_test_menu.show_stop(app.environment_test_archetype_option, app.environment_test_scenario_option,
		room_key, _environment_test_layer_name(id, floor_id))


func select_environment_test_layout(layout_id: String) -> bool:
	var separator := layout_id.find("::")
	if separator < 0:
		return false
	var map_id := layout_id.left(separator)
	var scenario_id := layout_id.substr(separator + 2)
	var archetype_id := map_id
	var layer_id := ""
	var layer_separator := map_id.find(":")
	if layer_separator >= 0:
		archetype_id = map_id.left(layer_separator)
		layer_id = map_id.substr(layer_separator + 1)
	if not environment_test_select_id(app.environment_test_archetype_option, archetype_id):
		return false
	_refresh_environment_test_identity_options()
	var selector_scenario_id := "__none" if scenario_id == FoundationMain.DeveloperPlacementStoreScript.BASE_LAYOUT_ID else scenario_id
	if not environment_test_select_id(app.environment_test_scenario_option, selector_scenario_id):
		return false
	if selector_scenario_id == "__none" and not environment_test_select_id(app.environment_test_layer_option, layer_id):
		return false
	_sync_environment_test_layer_to_scenario()
	return FoundationMain.DeveloperPlacementStoreScript.layout_id(_environment_test_current_layout_environment()) == layout_id


func _load_next_missing_environment_layout() -> Dictionary:
	var coverage := FoundationMain.DeveloperPlacementStoreScript.coverage_snapshot()
	var next_missing := _environment_test_next_missing_layout_id(coverage)
	if next_missing.is_empty():
		_refresh_environment_test_completion_presentation()
		return {"ok": false, "errors": ["Every environment layout is already saved."]}
	if not select_environment_test_layout(next_missing):
		var error := "The next missing placement layout could not be selected: %s." % next_missing
		if environment_test_status_label != null:
			environment_test_status_label.text = error
		return {"ok": false, "errors": [error]}
	return start_environment_test_session()


func _on_environment_test_happening_mode_selected(_index: int) -> void:
	var custom := app._environment_test_selected_id(environment_test_happening_mode_option) == "custom"
	for check_value in environment_test_happening_checks.values():
		if check_value is CheckBox:
			(check_value as CheckBox).disabled = not custom


func _ensure_environment_test_menu_built() -> void:
	if app.environment_test_menu != null or not app.show_game_library_launcher:
		return
	if app.start_menu_stack == null:
		return
	_build_environment_test_menu()
	if app.accessibility_tree_transform_active:
		app.ui_style.apply_accessibility_to_node(app.environment_test_menu, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())


func open_environment_test_menu() -> void:
	if app._crt_practice_active():
		return
	if not app.show_game_library_launcher:
		return
	var reopening := app.environment_test_menu != null
	_ensure_environment_test_menu_built()
	if app.environment_test_menu == null:
		return
	var menu_seed := app.seed_input.text.strip_edges() if app.seed_input != null else ""
	app.environment_test_seed_input.placeholder_text = menu_seed if not menu_seed.is_empty() else app.main_menu.generate_menu_seed_text()
	app.close_content_group_config()
	app.close_challenge_selection()
	var in_run := app.current_screen != FoundationMain.SCREEN_START and app.run_state != null
	app.environment_test_menu.visible = true
	app.environment_test_menu.move_to_front()
	if app.start_screen != null:
		app.start_screen.hide()
	if app.run_screen != null:
		app.run_screen.hide()
	if in_run:
		app.environment_test_back_button.text = "Resume room"
	else:
		if app.settings_menu != null:
			app.settings_menu.visible = false
		if app.career_stats_screen != null:
			app.career_stats_screen.visible = false
		if app.game_test_menu != null:
			app.game_test_menu.visible = false
		if app.start_menu_controls != null:
			app.start_menu_controls.visible = false
		if app.start_menu_intro != null:
			app.start_menu_intro.visible = false
		app.environment_test_back_button.text = "Back to title"
	if reopening:
		_refresh_environment_test_identity_options()
	app.environment_test_menu.reduced_motion = app._reduce_motion_enabled()
	var initial := app.environment_test_menu.initial_focus()
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", app.environment_test_menu, initial, app.environment_library_button)
	else:
		initial.grab_focus()


func close_environment_test_menu() -> void:
	if app.environment_test_menu != null and app.environment_test_menu.visible:
		app.environment_test_menu.visible = false
		var resume_run := app.current_screen != FoundationMain.SCREEN_START and app.run_state != null
		if resume_run and app.run_screen != null:
			app.run_screen.show()
		elif app.start_screen != null:
			app.start_screen.show()
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.environment_test_menu)
		if resume_run:
			app._refresh()
			return
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	app.main_menu.refresh_start_screen()


func _environment_test_condition_overrides(candidate: RunState, generation_key: String) -> Dictionary:
	var result: Dictionary = {}
	var rng := candidate.create_rng("environment_practice_conditions:%s" % generation_key)
	var weather_mode := app._environment_test_selected_id(environment_test_weather_option, "default")
	if weather_mode == "random":
		result["weather"] = str(rng.pick(TownState.WEATHER_IDS, "clear"))
	elif weather_mode != "default":
		result["weather"] = weather_mode
	var day_mode := app._environment_test_selected_id(environment_test_day_option, "default")
	if day_mode == "random":
		result["day_type"] = str(rng.pick(TownState.DAY_TYPE_IDS, "midweek"))
	elif day_mode != "default":
		result["day_type"] = day_mode
	var happening_mode := app._environment_test_selected_id(environment_test_happening_mode_option, "default")
	if happening_mode == "random":
		result["happenings"] = rng.pick_many(TownState.HAPPENING_IDS, rng.randi_range(0, mini(2, TownState.HAPPENING_IDS.size())))
	elif happening_mode == "none":
		result["happenings"] = []
	elif happening_mode == "custom":
		var selected_happenings: Array = []
		for happening_id in TownState.HAPPENING_IDS:
			var check: CheckBox = environment_test_happening_checks.get(happening_id, null)
			if check != null and check.button_pressed:
				selected_happenings.append(happening_id)
		result["happenings"] = selected_happenings
	return result


func handle_environment_test_refresh_hotkey(event: InputEvent) -> bool:
	if not _environment_test_hotkey_pressed(event, KEY_F5):
		return false
	if not _can_refresh_environment_test_session():
		return false
	var result := _refresh_environment_test_session_with_random_seed()
	if not bool(result.get("ok", false)):
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "The environment could not be refreshed.")
	return true


func handle_environment_test_random_scenario_hotkey(event: InputEvent) -> bool:
	if not _environment_test_hotkey_pressed(event, KEY_F9):
		return false
	if not _can_load_random_environment_test_scenario():
		return false
	var result := _load_random_environment_test_scenario()
	if not bool(result.get("ok", false)):
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "A random placement room could not be loaded.")
	return true


func _environment_test_hotkey_pressed(event: InputEvent, expected_keycode: Key) -> bool:
	var key_event := event as InputEventKey
	return key_event != null \
		and key_event.pressed \
		and not key_event.echo \
		and (key_event.keycode == expected_keycode or key_event.physical_keycode == expected_keycode)


func _can_refresh_environment_test_session() -> bool:
	return app._is_environment_test_session() \
		and not app.travel_presentation_active \
		and app.current_screen != FoundationMain.SCREEN_START \
		and app.run_state != null \
		and not app.run_state.current_environment.is_empty() \
		and (app.environment_test_menu == null or not app.environment_test_menu.visible)


func _can_load_random_environment_test_scenario() -> bool:
	return _can_refresh_environment_test_session()


func _load_random_environment_test_scenario() -> Dictionary:
	if not _can_load_random_environment_test_scenario():
		return {"ok": false, "errors": ["F9 random loading is available only inside an Environment Library room."]}
	app.run_start.ensure_full_content_library_loaded()
	var current_archetype_id := str(app.run_state.current_environment.get("archetype_id", "")).strip_edges()
	var candidates: Array[Dictionary] = []
	for definition_value in app.library.environment_archetypes:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		var archetype_id := str((definition_value as Dictionary).get("id", "")).strip_edges()
		if archetype_id.is_empty():
			continue
		var scenario_ids: Array[String] = []
		for scenario_value in app.library.scenarios_for_archetype(archetype_id):
			if typeof(scenario_value) != TYPE_DICTIONARY:
				continue
			var scenario_id := str((scenario_value as Dictionary).get("id", "")).strip_edges()
			if not scenario_id.is_empty():
				scenario_ids.append(scenario_id)
		if not scenario_ids.is_empty():
			candidates.append({"archetype_id": archetype_id, "scenario_ids": scenario_ids})
	if candidates.is_empty():
		return {"ok": false, "errors": ["No environment has an authored scenario available."]}
	var different_environment_candidates: Array[Dictionary] = []
	for candidate in candidates:
		if str(candidate.get("archetype_id", "")) != current_archetype_id:
			different_environment_candidates.append(candidate)
	if not different_environment_candidates.is_empty():
		candidates = different_environment_candidates
	environment_test_refresh_counter += 1
	var random_stamp := "%d-%d-%d" % [
		int(Time.get_unix_time_from_system() * 1000.0),
		Time.get_ticks_usec(),
		environment_test_refresh_counter,
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = random_stamp.hash()
	var selection := candidates[rng.randi_range(0, candidates.size() - 1)]
	var selected_archetype_id := str(selection.get("archetype_id", ""))
	var compatible_scenario_ids := FoundationMain.JsonCoerceScript._copy_array(selection.get("scenario_ids", []))
	var selected_scenario_id := str(compatible_scenario_ids[rng.randi_range(0, compatible_scenario_ids.size() - 1)])
	if not environment_test_select_id(app.environment_test_archetype_option, selected_archetype_id):
		return {"ok": false, "errors": ["The random environment could not be selected."]}
	_refresh_environment_test_identity_options()
	if not environment_test_select_id(app.environment_test_scenario_option, selected_scenario_id):
		return {"ok": false, "errors": ["The random scenario could not be selected for its environment."]}
	_sync_environment_test_layer_to_scenario()
	if app.environment_test_seed_input != null:
		app.environment_test_seed_input.text = "ENVIRONMENT-F9-%s" % random_stamp
	var result := start_environment_test_session()
	if bool(result.get("ok", false)):
		app._show_message("Random placement room: %s / %s. Press F9 for another." % [
			str(app.run_state.current_environment.get("display_name", selected_archetype_id.replace("_", " ").capitalize())),
			_environment_test_scenario_name(selected_scenario_id),
		])
	return result


func _refresh_environment_test_session_with_random_seed() -> Dictionary:
	if not _can_refresh_environment_test_session():
		return {"ok": false, "errors": ["F5 refresh is available only inside an Environment Library room."]}
	environment_test_refresh_counter += 1
	var refresh_seed := "ENVIRONMENT-F5-%d-%d-%d" % [
		int(Time.get_unix_time_from_system() * 1000.0),
		Time.get_ticks_usec(),
		environment_test_refresh_counter,
	]
	var previous_seed := app.environment_test_seed_input.text if app.environment_test_seed_input != null else ""
	if app.environment_test_seed_input != null:
		app.environment_test_seed_input.text = refresh_seed
	var result := start_environment_test_session()
	if bool(result.get("ok", false)):
		app._show_message("Environment refreshed with a new random seed. Press F5 to reroll again.")
	elif app.environment_test_seed_input != null:
		app.environment_test_seed_input.text = previous_seed
	return result


func start_room_reading_trial() -> void:
	_ensure_environment_test_menu_built()
	if not environment_test_select_id(app.environment_test_archetype_option, "house"):
		return
	_refresh_environment_test_identity_options()
	environment_test_select_id(app.environment_test_scenario_option, "__none")
	environment_test_select_id(app.environment_test_layer_option, "")
	app.environment_test_seed_input.text = "ROOM-READING"
	start_environment_test_session(true)


func start_environment_test_session(room_reading_trial: bool = false) -> Dictionary:
	if app._crt_practice_active():
		return {"ok": false, "errors": ["Exit the practice console before opening Environment Library."]}
	if not app.show_game_library_launcher:
		return {"ok": false, "errors": ["The environment test launcher is disabled."]}
	if not app.script_loader.ensure_run_ui_built():
		return {"ok": false, "errors": [FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE]}
	app.run_start.ensure_full_content_library_loaded()
	app.script_loader.settle_script_prewarm_before_runtime()
	var archetype_id := app._environment_test_selected_id(app.environment_test_archetype_option)
	if archetype_id.is_empty():
		return {"ok": false, "errors": ["Choose an environment first."]}
	var visible_seed := app.environment_test_seed_input.text.strip_edges() if app.environment_test_seed_input != null else ""
	if visible_seed.is_empty():
		visible_seed = app.environment_test_seed_input.placeholder_text if app.environment_test_seed_input != null else ""
	if visible_seed.is_empty():
		visible_seed = app.main_menu.generate_menu_seed_text()
	var scenario_id := app._environment_test_selected_id(
		app.environment_test_scenario_option,
		"__none" if _environment_test_placement_pass_active() else "__default"
	)
	var layer_id := app._environment_test_selected_id(app.environment_test_layer_option)
	var generation_key := "%s|%s|%s|%s|%s|%s" % [
		visible_seed, archetype_id, scenario_id, layer_id,
		app._environment_test_selected_id(environment_test_weather_option, "default"),
		"%s:%s" % [app._environment_test_selected_id(environment_test_day_option, "default"), app._environment_test_selected_id(environment_test_happening_mode_option, "default")],
	]
	var carried_player_state := app.run_state.environment_test_player_state() if app._is_environment_test_session() and app.run_state != null else {}
	var candidate := RunState.new()
	var domain_seed := "ENVIRONMENT-PRACTICE-v1:%s" % visible_seed
	var modifiers := {"environment_practice": true}
	if room_reading_trial:
		modifiers["tutorial_environment_overrides"] = {"house": {"home_profile": {
			"starting_items": 1, "starting_item_pool": ["bag"], "starting_containers": [],
		}}}
	if scenario_id not in ["__default", "__none"]:
		modifiers["scenario_pins"] = {archetype_id: scenario_id}
	candidate.start_new(domain_seed, RunState.custom_challenge("environment_practice", domain_seed, modifiers))
	candidate.bankroll = 100000
	if not carried_player_state.is_empty():
		candidate.restore_environment_test_player_state(carried_player_state)
	var condition_overrides := _environment_test_condition_overrides(candidate, generation_key)
	var request := {
		"archetype_id": archetype_id,
		"scenario_id": scenario_id,
		"layer_id": layer_id,
		"condition_overrides": condition_overrides,
		"generation_key": generation_key,
		"depth": 0,
	}
	var rollback := app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(rollback)
	var candidate_generator := RunGenerator.new(app.library)
	for module_path_value in app.game_module_script_cache.keys():
		var module_script: Variant = app.game_module_script_cache.get(module_path_value)
		if module_script is Script:
			candidate_generator.cache_game_module_script(str(module_path_value), module_script as Script)
	var result := candidate_generator.environment_test_result(candidate, request)
	if not bool(result.get("ok", false)):
		app.ui_recovery.restore(rollback)
		var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
		var message := str(errors[0]) if not errors.is_empty() else "The environment could not be generated."
		if environment_test_status_label != null:
			environment_test_status_label.text = message
		return {"ok": false, "errors": [message]}
	app.run_state = candidate
	app.generator = candidate_generator
	app.dev_game_test_mode = true
	app.dev_environment_test_mode = true
	app.status_hud.bind_run_state_presentation_signals()
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app.current_game = null
	app.last_game_result = {}
	app.last_environment_runtime_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app.immediate_environment_acknowledgement = ""
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_GAMES
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app.status_hud.hide_run_menu()
	app._hide_travel_transition()
	app.travel_transition.cancel_travel_presentation()
	app._clear_room_selections()
	app.room_interaction.clear_interaction_focus()
	if app.environment_test_menu != null:
		app.environment_test_menu.visible = false
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.environment_test_menu)
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	if app.start_screen != null:
		app.start_screen.visible = false
	if app.run_screen != null:
		app.run_screen.visible = true
	app.ui_recovery.commit_coach_attention(rollback)
	app._refresh()
	var warnings := FoundationMain.JsonCoerceScript._copy_array(result.get("warnings", []))
	var practice_message := "Environment practice: %s" % str(app.run_state.current_environment.get("display_name", archetype_id.replace("_", " ").capitalize()))
	if not warnings.is_empty():
		practice_message += " - loaded for repair with placement warning: %s" % str(warnings[0])
	app._show_message(practice_message)
	return {"ok": true, "errors": [], "warnings": warnings, "environment": app.run_state.current_environment.duplicate(true)}


func on_settings_environment_library_requested() -> void:
	if not app.show_game_library_launcher:
		return
	if app.settings_menu != null:
		app.settings_menu.apply_draft("Settings saved; opening Environment Library.")
	app.settings.close_settings_menu()
	open_environment_test_menu()


func on_developer_placement_lock_requested(request: Dictionary) -> void:
	request["_placement_lock_handled"] = true
	request["_placement_lock_persisted"] = false
	var environment := FoundationMain.JsonCoerceScript._copy_dict(request.get("environment", {}))
	var undo_record := _developer_placement_undo_record(
		environment,
		"Move %s" % str(request.get("slot_id", "placement"))
	)
	var result := FoundationMain.DeveloperPlacementStoreScript.save_position(
		environment,
		str(request.get("field", "slot_positions")),
		str(request.get("slot_id", "")),
		request.get("position", Vector2.ZERO)
	)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not lock that placement.")))
		app.room_catalog.render_foundation_snapshots()
		return
	request["_placement_lock_persisted"] = true
	if not undo_record.is_empty():
		request["_placement_undo_record"] = undo_record
	if bool(request.get("defer_refresh", false)):
		return
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The placement was saved, but this room could not refresh it yet.")))
		return
	app._show_message("Placement locked for %s in %s." % [str(request.get("slot_id", "object")), FoundationMain.DeveloperPlacementStoreScript.room_key(environment)])


func on_developer_placement_reset_requested(request: Dictionary) -> void:
	request["_placement_reset_handled"] = true
	request["_placement_reset_persisted"] = false
	var environment := FoundationMain.JsonCoerceScript._copy_dict(request.get("environment", {}))
	var undo_record := _developer_placement_undo_record(
		environment,
		"Reset %s" % str(request.get("slot_id", "placement"))
	)
	var result := FoundationMain.DeveloperPlacementStoreScript.clear_position(
		environment,
		str(request.get("field", "slot_positions")),
		str(request.get("slot_id", ""))
	)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not reset that placement.")))
		return
	request["_placement_reset_persisted"] = true
	if not undo_record.is_empty():
		request["_placement_undo_record"] = undo_record
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The placement reset was saved, but this room could not refresh it yet.")))
		return
	app._show_message("Placement reset to authored data.")


func on_developer_slot_layer_requested(request: Dictionary) -> void:
	request["_slot_layer_handled"] = true
	request["_slot_layer_persisted"] = false
	var environment := FoundationMain.JsonCoerceScript._copy_dict(request.get("environment", {}))
	var undo_record := _developer_placement_undo_record(
		environment,
		"Change %s layer" % str(request.get("slot_id", "placement"))
	)
	var result := FoundationMain.DeveloperPlacementStoreScript.save_slot_layer(
		environment,
		str(request.get("slot_id", "")),
		int(request.get("layer", 0))
	)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not save that slot layer.")))
		return
	request["_slot_layer_persisted"] = true
	if not undo_record.is_empty():
		request["_placement_undo_record"] = undo_record
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The slot layer was saved, but this room could not refresh it yet.")))
		return
	var layer_name := "Behind" if int(request.get("layer", 0)) < 0 else "Front" if int(request.get("layer", 0)) > 0 else "Standard"
	app._show_message("%s now uses the %s draw layer." % [str(request.get("slot_id", "Slot")), layer_name])


func on_developer_slot_scale_requested(request: Dictionary) -> void:
	request["_slot_scale_handled"] = true
	request["_slot_scale_persisted"] = false
	var environment := FoundationMain.JsonCoerceScript._copy_dict(request.get("environment", {}))
	var undo_record := _developer_placement_undo_record(
		environment,
		"Resize %s" % str(request.get("slot_id", "placement"))
	)
	var result := FoundationMain.DeveloperPlacementStoreScript.save_slot_scale(
		environment,
		str(request.get("slot_id", "")),
		float(request.get("scale", 1.0))
	)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not save that object size.")))
		return
	request["_slot_scale_persisted"] = true
	if not undo_record.is_empty():
		request["_placement_undo_record"] = undo_record
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The object size was saved, but this room could not refresh it yet.")))
		return
	app._show_message("%s object size is now %d%%." % [str(request.get("slot_id", "Slot")), int(round(float(request.get("scale", 1.0)) * 100.0))])


func _developer_placement_undo_record(environment: Dictionary, label: String) -> Dictionary:
	var state := FoundationMain.DeveloperPlacementStoreScript.capture_user_room_state(environment)
	if state.is_empty():
		return {}
	return {
		"label": label,
		"state": state,
	}


func on_developer_placement_undo_requested(request: Dictionary) -> void:
	request["_placement_undo_handled"] = true
	request["_placement_undo_persisted"] = false
	var record := FoundationMain.JsonCoerceScript._copy_dict(request.get("undo_record", {}))
	var state := FoundationMain.JsonCoerceScript._copy_dict(record.get("state", {}))
	var result := FoundationMain.DeveloperPlacementStoreScript.restore_user_room_state(state)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not undo that placement change.")))
		return
	request["_placement_undo_persisted"] = true
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The change was undone, but this room could not refresh it yet.")))
		return
	app._show_message("Undid: %s." % str(record.get("label", "placement change")))


func on_developer_placement_promote_requested() -> void:
	var result := FoundationMain.DeveloperPlacementStoreScript.promote_user_overrides()
	if not bool(result.get("ok", false)):
		var promote_error := str(result.get("error", "Could not save placements to the project."))
		var recovery_refresh := refresh_developer_authored_environment()
		if not bool(recovery_refresh.get("ok", false)):
			promote_error = "%s %s" % [promote_error, str(recovery_refresh.get("error", "The room could not refresh the retained placement."))]
		app._show_message(promote_error)
		return
	var refresh_result := refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		app._show_message(str(refresh_result.get("error", "The placements were saved, but this room could not refresh them yet.")))
		return
	var message := "Locked placements saved to %s." % str(result.get("path", "project data"))
	var warning := str(result.get("warning", "")).strip_edges()
	if not warning.is_empty():
		message += " %s" % warning
	app._show_message(message)


func on_developer_layout_save_requested(request: Dictionary) -> void:
	request["_developer_layout_save_handled"] = true
	request["_developer_layout_save_persisted"] = false
	var environment := FoundationMain.JsonCoerceScript._copy_dict(request.get("environment", {}))
	var undo_record := _developer_placement_undo_record(
		environment,
		"Save %s" % FoundationMain.DeveloperPlacementStoreScript.layout_id(environment)
	)
	var positions := FoundationMain.JsonCoerceScript._copy_dict(request.get("full_positions", {}))
	var result := FoundationMain.DeveloperPlacementStoreScript.save_layout(
		environment,
		positions,
		str(request.get("field", "slot_positions"))
	)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not save the current environment layout.")))
		return
	request["_developer_layout_save_persisted"] = true
	if not undo_record.is_empty():
		request["_placement_undo_record"] = undo_record
	var coverage := FoundationMain.DeveloperPlacementStoreScript.coverage_snapshot()
	var missing_value: Variant = coverage.get("missing_layout_ids", [])
	var missing_count := (missing_value as Array).size() if typeof(missing_value) == TYPE_ARRAY else 0
	var message := "Saved %s (%d slots). Coverage: %d/%d layouts saved; %d missing." % [
		str(result.get("layout_id", "current layout")),
		int(result.get("slot_count", positions.size())),
		int(coverage.get("saved_layout_count", 0)),
		int(coverage.get("expected_layout_count", 0)),
		missing_count,
	]
	if bool(coverage.get("complete", false)):
		message += " All environment layouts are complete; export the placement report when ready."
	var ignored_value: Variant = result.get("ignored_slot_ids", [])
	if typeof(ignored_value) == TYPE_ARRAY and not (ignored_value as Array).is_empty():
		message += " %d unsupported slot IDs were ignored." % (ignored_value as Array).size()
	var refresh_result := {"ok": true}
	var load_next_missing := bool(request.get("load_next_missing", false))
	if load_next_missing and not bool(coverage.get("complete", false)):
		if not app._is_environment_test_session():
			refresh_result = refresh_developer_authored_environment()
			message += " Save & Load Next is only available in an Environment Library practice session."
		else:
			var next_layout_id := str(coverage.get("next_missing_layout_id", "")).strip_edges()
			var next_result := _load_next_missing_environment_layout()
			if bool(next_result.get("ok", false)):
				message += " Loaded next missing layout: %s." % next_layout_id
			else:
				refresh_result = refresh_developer_authored_environment()
				var next_errors := FoundationMain.JsonCoerceScript._copy_array(next_result.get("errors", []))
				message += " Warning: %s" % (str(next_errors[0]) if not next_errors.is_empty() else "The next missing layout could not be loaded.")
	else:
		refresh_result = refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		message += " Warning: %s" % str(refresh_result.get("error", "The layout was saved, but this room could not refresh it yet."))
	app._show_message(message)


func on_developer_placement_export_requested(pending_request: Dictionary) -> void:
	var refresh_warning := ""
	if not pending_request.is_empty():
		var environment := FoundationMain.JsonCoerceScript._copy_dict(pending_request.get("environment", {}))
		var undo_record := _developer_placement_undo_record(
			environment,
			"Move %s" % str(pending_request.get("slot_id", "placement"))
		)
		var save_result := FoundationMain.DeveloperPlacementStoreScript.save_position(
			environment,
			str(pending_request.get("field", "slot_positions")),
			str(pending_request.get("slot_id", "")),
			pending_request.get("position", Vector2.ZERO)
		)
		if not bool(save_result.get("ok", false)):
			app._show_message(str(save_result.get("error", "Could not lock the pending placement, so no report was exported.")))
			app.room_catalog.render_foundation_snapshots()
			return
		if not undo_record.is_empty():
			pending_request["_placement_undo_record"] = undo_record
		var refresh_result := refresh_developer_authored_environment()
		if not bool(refresh_result.get("ok", false)):
			refresh_warning = str(refresh_result.get("error", "The placement was saved, but this room could not refresh it yet."))
		elif app.environment_canvas != null:
			if str(pending_request.get("object_id", "")).strip_edges().is_empty():
				app.environment_canvas.call("_apply_authoring_slot_positions_to_scene_objects")
			else:
				app.environment_canvas.call("_apply_saved_developer_placement", pending_request)
	var result := FoundationMain.DeveloperPlacementStoreScript.export_user_overrides()
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("error", "Could not export the placement report.")))
		return
	var absolute_path := str(result.get("absolute_path", result.get("path", ""))).strip_edges()
	if not absolute_path.is_empty():
		DisplayServer.clipboard_set(absolute_path)
		OS.shell_show_in_file_manager(absolute_path, true)
	var coverage_value: Variant = result.get("coverage", {})
	var coverage: Dictionary = coverage_value if typeof(coverage_value) == TYPE_DICTIONARY else {}
	var missing_value: Variant = coverage.get("missing_layout_ids", [])
	var missing_count := (missing_value as Array).size() if typeof(missing_value) == TYPE_ARRAY else int(result.get("missing_layout_count", 0))
	var message := "Exported %d slot positions across %d rooms. Coverage: %d/%d layouts saved; %d missing. The report path is copied: %s" % [
		int(result.get("slot_count", 0)),
		int(result.get("room_count", 0)),
		int(coverage.get("saved_layout_count", result.get("saved_layout_count", 0))),
		int(coverage.get("expected_layout_count", result.get("expected_layout_count", 0))),
		missing_count,
		absolute_path,
	]
	if bool(coverage.get("complete", result.get("complete", false))):
		message += " All environment layouts are complete."
	var warnings: Array[String] = []
	if not refresh_warning.is_empty():
		warnings.append(refresh_warning)
	var export_warning := str(result.get("warning", "")).strip_edges()
	if not export_warning.is_empty():
		warnings.append(export_warning)
	if not warnings.is_empty():
		message += " Warning: %s" % " ".join(warnings)
	app._show_message(message)


func refresh_developer_authored_environment() -> Dictionary:
	app.interactable_object_catalog_cache_valid = false
	app.interactable_object_catalog_cache_key = ""
	app.interactable_object_view_cache_valid = false
	app.interactable_object_view_cache_key = ""
	if app.run_state == null or app.run_state.current_environment.is_empty():
		app.room_catalog.render_foundation_snapshots()
		if app.environment_canvas != null:
			app.environment_canvas.acknowledge_developer_placement_authority_refresh()
		return {"ok": true}
	var layout := FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("layout", {}))
	layout.erase("generated_object_rect_version")
	layout.erase("grounding_signature")
	app.run_state.current_environment["layout"] = layout
	app.run_state.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(app.run_state.current_environment, app.library)
	if app.run_state.scenario_sequence_present():
		var finalized := app.run_state.scenario_finalize_installed_environment(
			app.library,
			FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_context", {}))
		)
		if not bool(finalized.get("ok", false)):
			var errors := FoundationMain.JsonCoerceScript._copy_array(finalized.get("errors", []))
			app.room_catalog.render_foundation_snapshots()
			return {"ok": false, "error": str(errors[0]) if not errors.is_empty() else "The room placement could not be finalized."}
	app.room_catalog.render_foundation_snapshots()
	if app.environment_canvas != null:
		app.environment_canvas.acknowledge_developer_placement_authority_refresh()
	return {"ok": true}
