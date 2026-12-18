extends RefCounted

const GENERATED_RUN_START_ATTEMPTS := 8

var app: FoundationMain
var main_menu_seed_counter: int = 0
var generated_menu_seed_text := ""


func _init(scene: FoundationMain) -> void:
	app = scene


func build_start_screen() -> void:
	FoundationMain.FoundationScreenBuilderScript.build_start_screen(app)


func ensure_main_menu_background_built() -> void:
	if app.main_menu_background != null or app.start_screen == null:
		return
	app.main_menu_background = FoundationMain.MainMenuRoomScript.new()
	app.main_menu_background.name = "MainMenuRoom"
	app.main_menu_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.start_screen.add_child(app.main_menu_background)
	app.start_screen.move_child(app.main_menu_background, 0)
	app.main_menu_background.pool_practice_visibility_changed.connect(app._sync_main_menu_actions)
	app.start_menu_intro = app.main_menu_background.logo_mount
	app.main_menu_logo = app.main_menu_background.logo
	app._prepare_main_menu_bottle_game.call_deferred()


func sync_main_menu_actions() -> void:
	if app.main_menu_background == null or app.run_config_panel == null:
		return
	var in_lobby := app.start_menu_controls.is_visible_in_tree() and not app.run_config_panel.visible and not app.main_menu_background.pool_practice_open()
	var portrait := bool(app.portrait_start_layout.get("active", false))
	app.main_menu_background.navigation.visible = in_lobby and not portrait
	app.portrait_start_actions.visible = in_lobby and portrait
	if in_lobby:
		app.main_menu_background.restore_focus.call_deferred()


func on_start_pressed(player_request: bool = false) -> bool:
	if not app.script_loader.ensure_run_ui_built():
		return false
	var seed_text := app.seed_input.text.strip_edges()
	if app.selected_challenge_id.is_empty() and _fresh_profile_needs_tutorial():
		return request_new_run_start(open_first_lesson_choice)
	if seed_text.is_empty() or seed_text == generated_menu_seed_text:
		return app.start_generated_foundation_run(player_request)
	var config := app.run_configuration.new_run_challenge_for_seed(seed_text)
	return request_new_run_start(app.run_start.begin_foundation_run.bind(seed_text, config, true, player_request))


func open_first_lesson_choice() -> bool:
	if app.first_lesson_choice == null:
		return false
	if app.first_lesson_choice.visible:
		return true
	var dialog := app.first_lesson_choice
	dialog.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)
	var controls: Array = [dialog.get_cancel_button(), dialog.get_ok_button(), app.first_lesson_skip_button]
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", dialog.get_cancel_button().get_parent(), dialog.get_cancel_button(), null, controls)
	dialog.get_cancel_button().grab_focus()
	return true


func on_first_lesson_choice_input(event: InputEvent) -> void:
	if app.first_lesson_choice == null or not app.first_lesson_choice.visible:
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_TAB:
		return
	if app.modal_focus_scope != null and bool(app.modal_focus_scope.call("handle_input", event)):
		app.first_lesson_choice.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		app.first_lesson_choice.set_input_as_handled()
		app._cancel_first_lesson_choice()
	elif event.is_action_pressed("ui_accept"):
		app.first_lesson_choice.set_input_as_handled()
		if app.first_lesson_choice.get_ok_button().has_focus():
			app._confirm_first_lesson_start()
		elif app.first_lesson_skip_button != null and app.first_lesson_skip_button.has_focus():
			confirm_first_lesson_skip()
		else:
			app._cancel_first_lesson_choice()


func close_first_lesson_choice() -> void:
	if app.first_lesson_choice == null or not app.first_lesson_choice.visible:
		return
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("pop_scope", app.first_lesson_choice.get_cancel_button().get_parent())
		var previous_root: Control = app.modal_focus_scope.call("active_root")
		if previous_root != null:
			app.modal_focus_scope.call("push_scope", previous_root)
	app.first_lesson_choice.hide()


func confirm_first_lesson_skip() -> void:
	if app.first_lesson_choice == null or not app.first_lesson_choice.visible:
		return
	close_first_lesson_choice()
	if not complete_tutorial_profile("Could not save the tutorial choice."):
		return
	start_generated_foundation_run_confirmed(true)


func request_new_run_start(action: Callable, replace_live_run: bool = false) -> bool:
	if app._crt_practice_active():
		return false
	var live_run := replace_live_run and app.current_screen != FoundationMain.SCREEN_START and app.run_state != null \
		and not app.run_state.is_terminal() and not app.dev_game_test_mode and not app.meta_session_active
	if not live_run and not app._has_foundation_save():
		return bool(action.call())
	if app.new_run_confirmation == null:
		return false
	if app.new_run_confirmation.visible:
		return true
	app._pending_new_run_start = action
	var dialog := app.new_run_confirmation
	dialog.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)
	var controls: Array = [dialog.get_cancel_button(), dialog.get_ok_button()]
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", dialog.get_cancel_button().get_parent(), dialog.get_cancel_button(), null, controls)
	dialog.get_cancel_button().grab_focus()
	return true


func on_new_run_confirmation_input(event: InputEvent) -> void:
	if app.new_run_confirmation == null or not app.new_run_confirmation.visible:
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_TAB:
		return
	if app.modal_focus_scope != null and bool(app.modal_focus_scope.call("handle_input", event)):
		app.new_run_confirmation.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		app.new_run_confirmation.set_input_as_handled()
		app._cancel_new_run_start()
	elif event.is_action_pressed("ui_accept"):
		app.new_run_confirmation.set_input_as_handled()
		if app.new_run_confirmation.get_ok_button().has_focus():
			app._confirm_new_run_start()
		else:
			app._cancel_new_run_start()


func close_new_run_confirmation() -> void:
	if app.new_run_confirmation != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.new_run_confirmation.get_cancel_button().get_parent())
			var previous_root: Control = app.modal_focus_scope.call("active_root")
			if previous_root != null:
				app.modal_focus_scope.call("push_scope", previous_root)
		app.new_run_confirmation.hide()
	app._pending_new_run_start = Callable()


func request_delete_saved_run() -> void:
	if app.save_service == null:
		return
	var slot_status := app.save_service.slot_status(app.autosave_slot_id)
	if not bool(slot_status.get("primary_exists", false)) and not bool(slot_status.get("backup_exists", false)):
		app._show_message("There is no saved run to delete.")
		return
	if app.save_delete_confirmation != null:
		app.save_delete_confirmation.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)


func settle_replaced_ticket_loans(previous: RunState) -> bool:
	if app.meta_collection_service == null or app.save_service == null:
		return true
	var shelf: Dictionary = app.meta_collection_service.ticket_shelf()
	if shelf.leases.is_empty() and shelf.container_leases.is_empty():
		return true
	if previous == null or not (shelf.leases.values() + shelf.container_leases.values()).has(previous.narrative_flags.get("scratch_run_token", "")):
		previous = app.save_service.load_run(app.autosave_slot_id)
	if previous == null:
		return true
	var cargo_changed := MetaCollectionService.ContainerCarry.settle(app.meta_collection_service, previous)
	if not MetaCollectionService.TicketCollection.settle(shelf, previous) and not cargo_changed:
		return true
	if app.meta_collection_service.save() == OK:
		return true
	app.meta_collection_service.load()
	app._show_message("Could not return the packed tickets. The saved run is still available.")
	return false


func confirm_delete_saved_run() -> void:
	if app.save_service == null or not settle_replaced_ticket_loans(app.run_state):
		return
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return
	var error := app.save_service.clear_run(app.autosave_slot_id)
	if error != OK:
		app._show_message("Could not delete the saved run.")
		return
	app.autosave_loadable_available = false
	app.pending_autosave = false
	app.save_status_message = "Saved run deleted."
	refresh_start_screen()
	app._show_message("Saved run deleted.")


func start_tutorial_run(player_request: bool = false) -> bool:
	if not app.script_loader.ensure_run_ui_built():
		return false
	app.run_start.ensure_full_content_library_loaded()
	var config := FoundationMain.TutorialFlowScript.challenge_config(app.library)
	if config.is_empty():
		app._show_message("The First Night lesson is unavailable.")
		return false
	app.selected_challenge_id = ""
	return app.run_start.begin_foundation_run(str(config.get("seed_text", "FIRST-NIGHT-ACE-17")), config, false, player_request, _complete_started_tutorial)


func _complete_started_tutorial(accepted: bool) -> bool:
	if not accepted:
		return false
	complete_tutorial_profile()
	return true


func _fresh_profile_needs_tutorial() -> bool:
	if app.profile_inventory == null:
		app.meta_items.initialize_profile_inventory()
	if app.meta_collection_service == null:
		app.meta_items.initialize_meta_collection()
	return FoundationMain.TutorialFlowScript.should_auto_start(app.profile_inventory, app.meta_collection_service.snapshot())


func confirm_skip_tutorial() -> void:
	if app._web_manual_save_pending:
		return
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return
	if not complete_tutorial_profile():
		return
	if not clear_tutorial_resume_slot():
		return
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	app.run_state = null
	return_to_main_menu()


func start_generated_foundation_run_confirmed(player_request: bool = false, attempt: int = 0) -> bool:
	if attempt >= GENERATED_RUN_START_ATTEMPTS or not app.script_loader.ensure_run_ui_built():
		return false
	var seed_text := generate_menu_seed_text()
	generated_menu_seed_text = seed_text
	if app.seed_input != null:
		app.seed_input.text = seed_text
	return app.run_start.begin_foundation_run(seed_text, app.run_configuration.new_run_challenge_for_seed(seed_text), true, player_request, _complete_generated_run_start.bind(player_request, attempt))


func _complete_generated_run_start(accepted: bool, player_request: bool, attempt: int) -> bool:
	return accepted or start_generated_foundation_run_confirmed(player_request, attempt + 1)


func start_meta_quick_run_confirmed() -> bool:
	if not app.script_loader.ensure_run_ui_built():
		return false
	for _attempt in range(GENERATED_RUN_START_ATTEMPTS):
		var seed_text := generate_menu_seed_text()
		generated_menu_seed_text = seed_text
		if app.seed_input != null:
			app.seed_input.text = seed_text
		if app.start_foundation_run(seed_text):
			return true
	return false


func on_run_report_new_run_requested() -> void:
	if app._crt_practice_active():
		app.practice.return_to_crt_selector()
		return
	if app._terminal_reward_selection_pending():
		app._show_message("Choose one keepsake to bring home.")
		return
	if not _save_before_leaving("Completed run saved."):
		return
	if app.run_state != null and app.run_state.is_tutorial_run() and app.run_state.run_status == RunState.RUN_STATUS_FAILED:
		start_tutorial_run()
		return
	start_generated_foundation_run_confirmed()


func on_run_report_home_requested() -> void:
	if app._crt_practice_active():
		app.practice.return_to_crt_selector()
		return
	if app._terminal_reward_selection_pending():
		app._show_message("Choose one keepsake to bring home.")
		return
	if app.run_state != null and app.run_state.is_tutorial_run() and app.run_state.run_status == RunState.RUN_STATUS_FAILED:
		if not _save_before_leaving("Lesson completion saved."):
			return
		start_generated_foundation_run_confirmed()
		return
	if return_to_main_menu():
		app.open_meta_home()


func on_run_report_main_menu_requested() -> void:
	if app._terminal_reward_selection_pending():
		app._show_message("Choose one keepsake to bring home.")
		return
	return_to_main_menu()


func complete_tutorial_profile(error_message: String = "Could not save lesson completion.") -> bool:
	if app._crt_practice_active():
		return true
	if app.profile_inventory == null:
		app.meta_items.initialize_profile_inventory()
	if app.profile_inventory.tutorial_completed:
		return true
	app.profile_inventory.tutorial_completed = true
	var error := app.profile_inventory.save()
	if error == OK:
		return true
	app.profile_inventory.tutorial_completed = false
	app._show_message(error_message)
	return false


func clear_tutorial_resume_slot() -> bool:
	if app._crt_practice_active():
		return true
	if app.save_service == null:
		return true
	var clear_error := app.save_service.clear_run(app.autosave_slot_id)
	if clear_error != OK:
		app._show_message("Could not clear the tutorial Resume Slot.")
		return false
	app.autosave_loadable_available = false
	app.pending_autosave = false
	return true


func on_run_report_copy_seed_requested(seed: String) -> void:
	if seed.strip_edges().is_empty() or seed == "Hidden daily challenge":
		app._show_message("This run's seed is hidden.")
		return
	DisplayServer.clipboard_set(seed)
	app._show_message("Seed copied.")


func challenge_with_meta_home_for_run(seed_text: String, config: Dictionary) -> Dictionary:
	var normalized := RunState.normalize_challenge(seed_text, config)
	var mode := str(normalized.get("mode", "standard")).strip_edges().to_lower()
	if mode != "standard" or not str(normalized.get("completion_flag", "")).strip_edges().is_empty():
		return normalized
	if app.meta_collection_service == null:
		app.meta_items.initialize_meta_collection()
	var modifiers := FoundationMain.JsonCoerceScript._copy_dict(normalized.get("modifiers", {}))
	var meta_modifiers: Dictionary = app.meta_collection_service.normal_run_start_modifiers()
	for key in meta_modifiers.keys():
		if str(key) == "home_archetype_id" and not str(modifiers.get("home_archetype_id", "")).strip_edges().is_empty():
			continue
		modifiers[str(key)] = meta_modifiers[key]
	normalized["modifiers"] = modifiers
	return normalized


func apply_meta_collection_loadout_to_run(target: RunState) -> void:
	if not target.meta_collection_enabled_for_run():
		return
	var modifiers := target.challenge_modifiers()
	for item_value in FoundationMain.JsonCoerceScript._copy_array(modifiers.get("meta_collection_loadout", [])):
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		if item.get("meta_collection", {}).get("item_class") == CollectionItemResolver.ITEM_CLASS_KEEPSAKE:
			if item_id == "creased_luck_card" and not target.carries_item(item_id):
				target.change_baseline_luck(int(item.get("effect", {}).get("baseline_luck_delta", 0)))
			target.add_item(item_id)
		elif not target.inventory.has(item):
			target.inventory.append(item.duplicate(true))
	target.invalidate_inventory_effect_cache()


func _save_before_leaving(status_text: String) -> bool:
	if app._player_map_travel_staged:
		return false
	app.travel_arrival.finish_player_map_travel(true)
	app.table_commands.drain_rourke_resolution()
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return false
	if app.run_state == null or app._is_meta_session() or app.dev_game_test_mode:
		return true
	if app.room_catalog.room_recovery_active_for_current_room():
		app.autosaves.pause_queued_save()
		return true
	if app.run_state.is_tutorial_run() and app.run_state.is_terminal():
		return complete_tutorial_profile() and clear_tutorial_resume_slot()
	app.surface_refresh.invalidate_deferred_embedded_action_refresh()
	var settling_game := app.current_game
	var was_settling := app.game_exit_settle_active
	app.cabinet_entry.set_game_exit_settle_active(false)
	app.surface_clock.checkpoint_current_game_surface_ui_state()
	if app.current_game != null and not app.current_game.foundation_save_ready(app.run_state, app.run_state.current_environment):
		app.current_game.checkpoint_surface_ui_state({}, app.run_state, app.run_state.current_environment)
	if was_settling and settling_game != null:
		settling_game.cancel_chunked_exit_settle()
	if app.autosaves.save_run(status_text, true):
		return true
	app._show_message("Could not save the run. Your run is still open; choose Save to retry.")
	app._refresh()
	return false


func return_to_main_menu() -> bool:
	if app._desktop_manual_save_generation > 0 or app._player_map_travel_staged:
		return false
	if app._crt_practice_active():
		if app.current_screen == FoundationMain.SCREEN_CRT:
			app.practice.close_game_test_menu()
		elif app.current_game != null and not app.run_state.is_terminal():
			app.cabinet_entry.back_to_environment()
		else:
			app.practice.return_to_crt_selector()
		return true
	if app._web_manual_save_pending:
		return false
	app.cabinet_entry.clear_cabinet_open()
	if app._is_meta_session():
		app.meta_items.exit_meta_session()
		return true
	if app.run_ending.all_in_result_terminal_check_is_pending():
		app.run_ending.evaluate_run_terminal_state(true)
	if not _save_before_leaving("Autosaved before main menu."):
		_show_leave_without_saving_confirmation("main_menu")
		return false
	return _return_to_main_menu_after_save()


func _return_to_main_menu_after_save() -> bool:
	close_leave_without_saving_confirmation()
	app.game_audio.clear_run_audio_caches()
	app.run_ending.clear_pending_all_in_result()
	app.report_view.finish_conclusion_animation()
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app.current_game = null
	app.game_surface_ui_state = {}
	app.last_environment_runtime_result = {}
	app.run_item_icon_texture_cache.clear()
	app.run_state = null
	app.coach_guidance.clear_run_guidance_for_start_screen()
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.meta_last_panel_message = ""
	app.dev_game_test_mode = false
	app.dev_environment_test_mode = false
	app._refresh_run_action_service()
	app.run_configuration.close_run_configuration()
	app.input_policy.clear_input_guard_modal_state()
	if app.item_found_popup != null:
		app.item_found_popup.clear_all()
	app._clear_selected_game_action()
	app._clear_selected_stake()
	app.room_interaction.clear_interaction_focus()
	show_start_screen()
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	app.settings.close_settings_menu()
	restore_main_menu_surface_visibility()
	refresh_start_screen()
	return true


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


func restore_after_overlay() -> void:
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	refresh_start_screen()


func restore_main_menu_surface_visibility() -> void:
	if app.start_screen != null:
		app.start_screen.visible = true
	if app.main_menu_panel != null:
		app.main_menu_panel.visible = true
	if app.start_menu_stack != null:
		app.start_menu_stack.visible = true
	if app.start_menu_intro != null:
		app.start_menu_intro.visible = true
	if app.start_menu_controls != null:
		app.start_menu_controls.visible = true
	if app.main_menu_background != null:
		app.main_menu_background.reset_room_focus()
	sync_main_menu_actions()
	for utility_button in [app.environment_library_button, app.game_library_button, app.inventory_button, app.career_button, app.settings_button, app.exit_game_button]:
		if utility_button is Button and is_instance_valid(utility_button):
			utility_button.visible = true
			utility_button.disabled = false


func exit_game() -> void:
	if app._desktop_manual_save_generation > 0:
		app._exit_after_desktop_manual_save = true
		return
	if app._player_map_travel_staged:
		app._exit_after_staged_map_travel = true
		return
	if app._player_continue_staged:
		app._exit_after_staged_continue = true
		return
	app.cabinet_entry.clear_cabinet_open()
	if app._crt_entry_wait_run != null:
		app.practice.finish_crt_entry_wait()
	while app._player_start_presentation_stage >= 0:
		if app._player_start_room_thread == null:
			app.run_start.advance_player_start_presentation(false)
			if app._player_continue_staged:
				app._exit_after_staged_continue = true
				return
		else:
			app.run_start.advance_player_start_room(true)
	app.run_start.discard_player_start_room()
	if app._crt_practice_active():
		app.practice.return_to_crt_selector()
		app.practice.close_game_test_menu()
	if app._web_manual_save_pending:
		return
	app.events.drain_event_response_before_exit()
	if not _save_before_leaving("Autosaved before exit."):
		_show_leave_without_saving_confirmation("exit")
		return
	_exit_game_after_save()


func _exit_game_after_save() -> void:
	close_leave_without_saving_confirmation()
	app.script_loader.drain_script_prewarm_requests_for_shutdown()
	if app.save_service != null and app.save_service.async_save_in_flight():
		var save_error := app.save_service.wait_for_async_save()
		if save_error != OK:
			push_error("Pending run save failed during scene exit: %s" % error_string(save_error))
	app.surface_clock.reset_game_surface_runtime_state()
	app.cabinet_entry.set_active_game_binding()
	app.get_tree().quit()


func _show_leave_without_saving_confirmation(action: String) -> void:
	if app.leave_without_saving_confirmation == null:
		return
	app.leave_without_saving_action = action
	var dialog := app.leave_without_saving_confirmation
	dialog.title = "Quit without saving?" if action == "exit" else "Leave without saving?"
	dialog.ok_button_text = "Quit without saving" if action == "exit" else "Leave without saving"
	dialog.dialog_text = "Progress since your last successful save will be lost."
	if app.save_service != null:
		var status := app.save_service.slot_status(app.autosave_slot_id)
		var path := app.save_service.run_save_path(app.autosave_slot_id) if bool(status.get("primary_loadable", false)) else app.save_service.backup_save_path(app.autosave_slot_id) if bool(status.get("backup_loadable", false)) else ""
		var saved_at := FileAccess.get_modified_time(path) if not path.is_empty() else 0
		if saved_at > 0:
			dialog.dialog_text += "\nLast successful save: %s UTC." % Time.get_datetime_string_from_unix_time(saved_at).replace("T", " ")
	dialog.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)
	var controls: Array = [dialog.get_cancel_button(), dialog.get_ok_button()]
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("push_scope", dialog.get_cancel_button().get_parent(), dialog.get_cancel_button(), null, controls)
	dialog.get_cancel_button().grab_focus()


func on_leave_without_saving_input(event: InputEvent) -> void:
	if app.leave_without_saving_confirmation == null or not app.leave_without_saving_confirmation.visible:
		return
	if app.modal_focus_scope != null and bool(app.modal_focus_scope.call("handle_input", event)):
		app.leave_without_saving_confirmation.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		app.leave_without_saving_confirmation.set_input_as_handled()
		app.cancel_leave_without_saving()


func close_leave_without_saving_confirmation() -> void:
	if app.leave_without_saving_confirmation != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.leave_without_saving_confirmation.get_cancel_button().get_parent())
			var previous_root: Control = app.modal_focus_scope.call("active_root")
			if previous_root != null:
				app.modal_focus_scope.call("push_scope", previous_root)
		app.leave_without_saving_confirmation.hide()
	app.leave_without_saving_action = ""


func confirm_leave_without_saving() -> void:
	var action := app.leave_without_saving_action
	close_leave_without_saving_confirmation()
	if action == "exit":
		_exit_game_after_save()
	elif action == "main_menu":
		if app.save_service != null and app.save_service.async_save_in_flight():
			app.save_service.wait_for_async_save()
		_return_to_main_menu_after_save()


func refresh_start_screen() -> void:
	if app.release_version_label != null:
		app.release_version_label.text = app._release_version_text()
	var has_save := app._has_foundation_save()
	var save_slot_status := app.save_service.slot_status(app.autosave_slot_id) if app.save_service != null else {}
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
	var tutorial_seed_locked := _mandatory_tutorial_seed_locked()
	if app.main_menu_background != null:
		var destination := "Resume your saved run" if has_save else ("Choose lesson or new run" if tutorial_seed_locked else "Begin a new run")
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
	app.run_configuration.refresh_content_group_controls()
	app.run_configuration.refresh_challenge_controls()
	if not app.run_ui_build_failure_reason.is_empty():
		app.script_loader.present_run_ui_unavailable()


func _mandatory_tutorial_seed_locked() -> bool:
	return app.selected_challenge_id.is_empty() and _fresh_profile_needs_tutorial()


func generate_menu_seed_text() -> String:
	main_menu_seed_counter = posmod(main_menu_seed_counter + 1, 1000000)
	var now: Dictionary = Time.get_datetime_dict_from_system()
	var year := int(now.get("year", 0))
	var month := maxi(1, int(now.get("month", 1)))
	var day := maxi(1, int(now.get("day", 1)))
	var tick_fragment := posmod(Time.get_ticks_usec(), 1000000)
	return "RUN-%04d%02d%02d-%06d-%03d" % [year, month, day, tick_fragment, main_menu_seed_counter]


func refresh_menu_seed_text() -> void:
	if app.seed_input != null:
		generated_menu_seed_text = generate_menu_seed_text()
		app.seed_input.text = generated_menu_seed_text
