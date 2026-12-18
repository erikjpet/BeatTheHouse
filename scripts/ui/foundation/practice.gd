extends RefCounted

const CrtPracticeMenuScript := preload("res://scripts/ui/crt_practice_menu.gd")

var app: FoundationMain
var crt_practice_overlay: MarginContainer
var _crt_entry_wait_simulation_msec := 0
var _crt_entry_wait_overlay: CenterContainer


func _init(scene: FoundationMain) -> void:
	app = scene


func _build_game_test_menu(_parent: Node) -> void:
	crt_practice_overlay = MarginContainer.new()
	crt_practice_overlay.name = "PracticeConsoleScreen"
	crt_practice_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_practice_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	for side in ["left", "right", "top", "bottom"]:
		crt_practice_overlay.add_theme_constant_override("margin_%s" % side, 16)
	crt_practice_overlay.visible = false
	app.add_child(crt_practice_overlay)
	var console_menu := CrtPracticeMenuScript.new()
	console_menu.configure(app)
	console_menu.user_selection_changed.connect(app.game_audio.on_crt_user_selection_changed)
	console_menu.launch_accepted.connect(app.game_audio.on_crt_launch_accepted)
	app.game_test_menu = console_menu
	app.game_test_menu.visible = false
	crt_practice_overlay.add_child(app.game_test_menu)


func _ensure_game_test_menu_built() -> void:
	if app.game_test_menu != null:
		return
	if app.start_menu_stack == null:
		return
	app.run_start.ensure_full_content_library_loaded()
	_build_game_test_menu(app.start_menu_stack)
	app.ui_style.apply_accessibility()


func game_test_spin_group(label_text: String, target_id: String) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 2)
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := app._label(label_text, 10)
	app._set_control_font_color(label, VisualStyle.CYAN_2)
	group.add_child(label)
	var spin := SpinBox.new()
	spin.custom_minimum_size = Vector2(0, 26)
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.rounded = true
	match target_id:
		"_game_test_bankroll":
			spin.min_value = 1
			spin.max_value = 999999
			spin.step = 1
			spin.value = 100000
			app.game_test_bankroll_input = spin
		"_game_test_stake_floor":
			spin.min_value = 0
			spin.max_value = 10000
			spin.step = 1
			spin.value = 1
			app.game_test_stake_floor_input = spin
		"_game_test_stake_ceiling":
			spin.min_value = 1
			spin.max_value = 100000
			spin.step = 1
			spin.value = 200
			app.game_test_stake_ceiling_input = spin
	group.add_child(spin)
	return group


func _begin_crt_entry_wait() -> void:
	app._crt_entry_wait_run = app.run_state
	_crt_entry_wait_simulation_msec = app._environment_simulation_time_msec()
	if app.game_test_menu == null and app.procedural_music_player != null:
		app.procedural_music_player.prepare_crt_practice_theme()
	if _crt_entry_wait_overlay == null:
		_crt_entry_wait_overlay = CenterContainer.new()
		_crt_entry_wait_overlay.name = "PracticeSaveWait"
		_crt_entry_wait_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_crt_entry_wait_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var panel := app._panel_container(VisualStyle.DARK_2, VisualStyle.CYAN)
		panel.add_child(app._label("Saving your run…", VisualStyle.TYPE_BODY_LARGE))
		_crt_entry_wait_overlay.add_child(panel)
		app.add_child(_crt_entry_wait_overlay)
	_crt_entry_wait_overlay.show()
	_crt_entry_wait_overlay.move_to_front()


func finish_crt_entry_wait(opening: bool = false) -> void:
	if app._crt_entry_wait_run == app.run_state:
		app.environment_clock_epoch_offset_msec += _crt_entry_wait_simulation_msec - app._environment_simulation_time_msec()
	app._crt_entry_wait_run = null
	_crt_entry_wait_overlay.hide()
	if not opening and app.procedural_music_player != null:
		app.procedural_music_player.cancel_crt_practice_theme_preparation()


func advance_crt_entry_save() -> void:
	if app._crt_entry_wait_run != app.run_state or app.current_game != null or app.current_screen not in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT]:
		finish_crt_entry_wait()
		return
	var saving_generation := app.autosave_inflight_generation
	app.autosaves.poll_async_foundation_save()
	if app.save_service != null and app.save_service.async_save_in_flight():
		_ensure_game_test_menu_built()
		return
	if saving_generation == app.autosave_dirty_generation and saving_generation > app.autosave_completed_generation:
		finish_crt_entry_wait()
		app._show_message("Finish saving your run before opening the console.")
		return
	if app.pending_autosave:
		if not app.autosaves.write_foundation_run_save(app.pending_autosave_status_text) or not app.save_service.async_save_in_flight():
			finish_crt_entry_wait()
			app._show_message("Finish saving your run before opening the console.")
		return
	if app.procedural_music_player != null and app.procedural_music_player.crt_practice_theme_preparation_pending():
		return
	finish_crt_entry_wait(true)
	open_crt_practice()


func open_crt_practice() -> void:
	if app._web_manual_save_pending or app._crt_entry_wait_run != null:
		return
	if app._crt_practice_active():
		if app.current_game != null:
			app.cabinet_entry.back_to_environment()
		else:
			return_to_crt_selector()
		return
	if not app._event_response_transaction.is_empty() or not app._rourke_resolution.is_empty() or app.travel_presentation_active:
		return
	var ordinary_origin: bool = app.run_state != null and not app._is_meta_session() and not app.dev_game_test_mode
	var ordinary_save_waiting: bool = app.pending_autosave or (app.save_service != null and app.save_service.async_save_in_flight())
	var park_run_state := ordinary_origin and app.current_game == null and not app.travel_transition_active \
		and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT]
	if park_run_state and ordinary_save_waiting and not OS.has_feature("web"):
		_begin_crt_entry_wait()
		return
	_ensure_game_test_menu_built()
	if app.game_test_menu == null:
		return
	app.autosaves.poll_async_foundation_save()
	if app.save_service != null and app.save_service.async_save_in_flight():
		var saving_generation := app.autosave_inflight_generation
		var save_error := app.save_service.wait_for_async_save()
		if app.save_service.async_save_in_flight():
			app._show_message("The run is still saving. Open the console when it finishes.")
			return
		app.autosave_inflight_generation = 0
		if save_error == OK:
			app.autosave_completed_generation = maxi(app.autosave_completed_generation, saving_generation)
			app.autosave_loadable_available = true
			app.autosaves.clear_autosave_failure_state()
			app.pending_autosave = app.autosave_dirty_generation > app.autosave_completed_generation
		else:
			app.autosaves.record_autosave_failure(save_error, "console_entry_save_failed", saving_generation)
	if ordinary_origin and app.pending_autosave:
		if not app.autosaves.write_foundation_run_save(app.pending_autosave_status_text, true):
			app._show_message("Finish saving your run before opening the console.")
			return
	if ordinary_origin and ordinary_save_waiting and OS.has_feature("web"):
		if app._web_save_durability_bridge == null:
			app._web_save_durability_bridge = FoundationMain.WebSaveDurabilityBridgeScript.new()
		if not app._web_save_durability_bridge.request_lifecycle_sync():
			app.autosaves.record_autosave_failure(ERR_UNAVAILABLE, "console_entry_browser_sync_failed", app.autosave_dirty_generation)
			app._show_message("Finish saving your run before opening the console.")
			return
	var origin_lifecycle := app.ui_recovery.capture(park_run_state)
	app.ui_recovery.protect_coach_attention(origin_lifecycle)
	var origin_attention: Dictionary = FoundationMain.JsonCoerceScript._copy_dict(FoundationMain.JsonCoerceScript._copy_dict(origin_lifecycle.get("coach", {})).get("attention", {}))
	var retained_tween: Variant = origin_attention.get("tween")
	var resume_attention: bool = retained_tween is Tween and retained_tween.is_valid() and retained_tween.is_running()
	if resume_attention:
		retained_tween.pause()
	app.crt_practice_origin = {
		"lifecycle": origin_lifecycle,
		"room_revision": app.run_state.room_presentation_revision() if park_run_state else 0,
		"music": app.game_audio.crt_origin_music_state(),
		"attention_tween": retained_tween,
		"resume_attention": resume_attention,
		"environment_key_input": app.environment_canvas.is_processing_unhandled_key_input() if app.environment_canvas != null else true,
		"generator": app.generator,
		"runtime_scheduler": app.environment_runtime_scheduler,
		"simulation_msec": app._environment_simulation_time_msec(),
		"clock_fraction": app.environment_clock_fractional_minutes,
		"focus": app.get_viewport().gui_get_focus_owner() if app.is_inside_tree() else null,
	}
	app.environment_runtime_scheduler = FoundationMain.EnvironmentRuntimeSchedulerScript.new()
	if app.environment_canvas != null:
		app.environment_canvas.set_process_unhandled_key_input(false)
	app.close_content_group_config()
	app.close_challenge_selection()
	if app.settings_menu != null:
		app.settings_menu.visible = false
	if app.settings_overlay != null:
		app.settings_overlay.visible = false
	if park_run_state:
		app.run_state = null
	return_to_crt_selector()


func return_to_crt_selector() -> void:
	if not app._crt_practice_active():
		return
	app.surface_clock.reset_game_surface_runtime_state()
	if app.run_ui_built:
		app.input_policy.clear_input_guard_modal_state()
	app.cabinet_entry.set_active_game_binding()
	app.current_game = null
	app.run_state = null
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.dev_game_test_mode = true
	app.dev_environment_test_mode = false
	app.pending_autosave = false
	app.pending_autosave_after_frame = -1
	app.terminal_game_result_presentation = {}
	app._refresh_run_action_service()
	app._set_current_screen(FoundationMain.SCREEN_CRT)
	if app.start_screen != null:
		app.start_screen.visible = false
	if app.run_screen != null:
		app.run_screen.visible = false
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	if app.talk_dock != null:
		app.talk_dock.visible = false
	crt_practice_overlay.visible = true
	crt_practice_overlay.move_to_front()
	app.game_test_menu.visible = true
	app.game_test_menu.call("focus_selected_game")
	app.game_audio.play_crt_menu_music()
	if app.game_test_status_label != null:
		app.game_test_status_label.text = "%d games · Practice only · Leave returns here" % implemented_game_ids().size()


func close_game_test_menu() -> void:
	if app._crt_entry_wait_run != null:
		finish_crt_entry_wait()
		return
	if not app._crt_practice_active():
		if app.game_test_menu != null:
			app.game_test_menu.visible = false
		return
	if app.current_game != null:
		app.cabinet_entry.back_to_environment()
		return
	var origin := app.crt_practice_origin
	app.game_audio.release_crt_menu_music()
	app.surface_clock.reset_game_surface_runtime_state()
	if app.run_ui_built:
		app.input_policy.clear_input_guard_modal_state()
	crt_practice_overlay.visible = false
	app.game_test_menu.visible = false
	app.crt_practice_origin = {}
	app.generator = origin.get("generator") as RunGenerator
	app.environment_runtime_scheduler = origin.get("runtime_scheduler")
	app.ui_recovery.restore(origin.get("lifecycle", {}))
	app.game_audio.restore_crt_origin_music_state(FoundationMain.JsonCoerceScript._copy_dict(origin.get("music", {})))
	app.environment_clock_fractional_minutes = float(origin.get("clock_fraction", 0.0))
	# Preserve parked room deadlines.
	app.environment_clock_epoch_offset_msec += int(origin.get("simulation_msec", 0)) - app._environment_simulation_time_msec()
	app.room_runtime.invalidate_schedule()
	app._refresh_run_action_service()
	app.status_hud.bind_run_state_presentation_signals()
	if app.environment_canvas != null:
		app.environment_canvas.set_process_unhandled_key_input(bool(origin.get("environment_key_input", true)))
	var restored_coach := {"coach": app.ui_recovery.coach_lifecycle_snapshot()}
	app.ui_recovery.protect_coach_attention(restored_coach)
	var parked_room_revision := int(origin.get("room_revision", 0))
	if parked_room_revision != 0:
		app._refresh_foundation(parked_room_revision)
	else:
		app._refresh()
	app.ui_recovery.restore_coach_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(restored_coach.get("coach", {})))
	var retained_tween: Variant = origin.get("attention_tween")
	if bool(origin.get("resume_attention", false)) and retained_tween is Tween and retained_tween.is_valid():
		retained_tween.play()
	var old_focus: Variant = origin.get("focus")
	if old_focus is Control and is_instance_valid(old_focus) and old_focus.is_visible_in_tree():
		old_focus.grab_focus()
	if app.meta_items.meta_store_save_pending():
		app.meta_items.schedule_meta_store_retry()


func start_game_test_session(game_id: String, variant_id: String = "") -> Dictionary:
	if not app._crt_practice_active():
		app.open_game_test_menu()
	if not app._crt_practice_active():
		return {"ok": false, "errors": ["The practice console could not be opened."]}
	if not app.script_loader.ensure_run_ui_built():
		return {"ok": false, "errors": [FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE]}
	if app.environment_canvas != null:
		app.environment_canvas.set_process_unhandled_key_input(false)
	if app.library == null:
		app.run_start.initialize_foundation()
	app.run_start.ensure_full_content_library_loaded()
	app.script_loader.settle_script_prewarm_before_runtime()
	var game := app._game_module_for_id(game_id)
	if game == null:
		if app.game_test_status_label != null:
			app.game_test_status_label.text = "Could not load %s." % game_id
		return {"ok": false, "errors": ["Could not load %s." % game_id]}
	if not variant_id.is_empty() and not game.practice_variants().has(variant_id):
		return {"ok":false, "errors":["Unknown practice variant for %s." % game_id]}
	var rollback := app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(rollback)
	var result := _start_game_test_session_with_lifecycle_snapshot(game_id, game, rollback, variant_id)
	app.ui_recovery.commit_coach_attention(rollback)
	return result


func _start_game_test_session_with_lifecycle_snapshot(game_id: String, game: GameModule, rollback: Dictionary, variant_id: String) -> Dictionary:
	app.game_audio.release_crt_menu_music()
	app.run_state = RunState.new()
	app.run_state.start_new(app._game_test_seed(game_id))
	app.run_state.challenge_config["exclude_profile_stats"] = true
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.dev_environment_test_mode = false
	app.pending_autosave = false
	app.pending_autosave_after_frame = -1
	app.run_state.bankroll = app._game_test_bankroll()
	if app.structured_hud != null:
		app.structured_hud.reset_wallet_delta()
	app.dev_game_test_mode = true
	var environment := app._game_test_environment(game_id, game, variant_id)
	app.environment_runtime_scheduler.clear()
	app._prepare_game_test_prerequisites(game_id, environment)
	var installed := app.ui_recovery.install_lifecycle_environment(environment)
	if not bool(installed.get("ok", false)):
		app.ui_recovery.restore(rollback)
		var install_errors := FoundationMain.JsonCoerceScript._copy_array(installed.get("errors", []))
		var install_error := str(install_errors[0]) if not install_errors.is_empty() else "Could not enter the test room."
		return_to_crt_selector()
		if app.game_test_status_label != null: app.game_test_status_label.text = install_error
		return {"ok": false, "errors": [install_error]}
	app.status_hud.bind_run_state_presentation_signals()
	app._hide_travel_transition()
	app.travel_transition.cancel_travel_presentation()
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app._refresh_run_action_service()
	app.current_game = null
	app.last_game_result = {}
	app.last_environment_runtime_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_GAMES
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app._hide_travel_transition()
	app.travel_transition.cancel_travel_presentation()
	app._clear_room_selections()
	app.room_interaction.clear_interaction_focus()
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if crt_practice_overlay != null:
		crt_practice_overlay.visible = false
	var state_key := str(environment.local_narrative_flags.get("practice_start_fixture", game_id))
	if environment.game_states.has(variant_id): state_key = variant_id
	if not app.cabinet_entry.enter_game(game_id, state_key):
		app.ui_recovery.restore(rollback)
		return_to_crt_selector()
		return {"ok": false, "errors": ["Could not enter the test game."]}
	return {"ok": true, "errors": [], "environment": app.run_state.current_environment.duplicate(true)}


func game_test_security_strictness() -> String:
	if app.game_test_security_option == null:
		return "boss"
	var selected := app.game_test_security_option.selected
	if selected < 0:
		return "boss"
	return str(app.game_test_security_option.get_item_metadata(selected))


func game_test_generation_overrides() -> Dictionary:
	if app.game_test_generation_overrides_text == null:
		return {}
	var text := app.game_test_generation_overrides_text.text.strip_edges()
	if text.is_empty() or text == "{}":
		return {}
	var json := JSON.new()
	var error := json.parse(text)
	if error != OK:
		if app.game_test_status_label != null:
			app.game_test_status_label.text = "Generation override JSON is invalid."
		return {}
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY:
		if app.game_test_status_label != null:
			app.game_test_status_label.text = "Generation override must be a JSON object."
		return {}
	return (data as Dictionary).duplicate(true)


func deep_merge_dict(target: Dictionary, overrides: Dictionary) -> void:
	for key in overrides.keys():
		var override_value: Variant = overrides.get(key)
		if target.has(key) and typeof(target.get(key)) == TYPE_DICTIONARY and typeof(override_value) == TYPE_DICTIONARY:
			var nested: Dictionary = target.get(key)
			deep_merge_dict(nested, override_value)
			target[key] = nested
		else:
			target[key] = override_value


func implemented_game_ids() -> Array:
	var result: Array = []
	if app.library == null:
		return result
	for game_value in app.library.games:
		if typeof(game_value) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = game_value
		var game_id := str(definition.get("id", ""))
		var module_path := str(definition.get("module_path", ""))
		if game_id.is_empty() or module_path.is_empty():
			continue
		if module_path.ends_with("_ui.gd") or module_path.begins_with("res://data/runtime/"):
			continue
		if not ResourceLoader.exists(module_path):
			continue
		result.append(game_id)
	return result
