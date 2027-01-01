extends RefCounted

const GENERATED_RUN_START_ATTEMPTS := 8

var app: FoundationMain
var _pending_new_run_start := Callable()


func _init(scene: FoundationMain) -> void:
	app = scene


func build_start_screen() -> void:
	FoundationMain.FoundationScreenBuilderScript.build_start_screen(app)


func open_career_stats_screen() -> void:
	if app.career_stats_screen == null:
		if app.start_menu_stack == null:
			return
		app.career_stats_screen = CareerStatsScreen.new()
		app.career_stats_screen.visible = false
		app.career_stats_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		app.career_stats_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
		app.career_stats_screen.close_requested.connect(close_career_stats_screen)
		app.start_menu_stack.add_child(app.career_stats_screen)
		if app.accessibility_tree_transform_active:
			app.ui_style.apply_accessibility_to_node(app.career_stats_screen)
	app.close_content_group_config()
	app.close_challenge_selection()
	app.run_configuration.hide_title_for_overlay()
	app.store_saves.ensure_profile_inventory()
	app.career_stats_screen.set_small_screen_mode(app.ui_style.is_small_screen())
	app.career_stats_screen.set_reduce_motion(app._reduce_motion_enabled())
	app.career_stats_screen.set_profile(app.profile_inventory)
	app.career_stats_screen.visible = true


func close_career_stats_screen() -> void:
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	app.run_configuration.restore_after_overlay()


func ensure_main_menu_background_built() -> void:
	if app.main_menu_background != null or app.start_screen == null:
		return
	app.main_menu_background = FoundationMain.MainMenuRoomScript.new()
	app.main_menu_background.name = "MainMenuRoom"
	app.main_menu_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.start_screen.add_child(app.main_menu_background)
	app.start_screen.move_child(app.main_menu_background, 0)
	app.main_menu_background.pool_practice_visibility_changed.connect(app.run_configuration.sync_main_menu_actions)
	app.start_menu_intro = app.main_menu_background.logo_mount
	app.main_menu_logo = app.main_menu_background.logo
	app._prepare_main_menu_bottle_game.call_deferred()


func on_start_pressed(player_request: bool = false) -> bool:
	if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
		return false
	var seed_text := app.seed_input.text.strip_edges()
	if app.run_configuration.mandatory_tutorial_seed_locked():
		return request_new_run_start(open_first_lesson_choice)
	if seed_text.is_empty() or seed_text == app.run_configuration.generated_menu_seed_text:
		return app.start_generated_foundation_run(player_request)
	app.run_start.ensure_full_content_library_loaded()
	var config := app.run_configuration.new_run_challenge_for_seed(seed_text)
	return request_new_run_start(app.run_start.begin_foundation_run.bind(seed_text, config, true, player_request))


func _show_confirmation(dialog: ConfirmationDialog) -> void:
	dialog.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)
	var cancel := dialog.get_cancel_button()
	if app.modal_focus_scope != null:
		var controls: Array = [cancel, dialog.get_ok_button()]
		if dialog == app.first_lesson_choice:
			controls.append(app.first_lesson_skip_button)
		app.modal_focus_scope.call("push_scope", cancel.get_parent(), cancel, null, controls)
	cancel.grab_focus()


func _close_confirmation(dialog: ConfirmationDialog) -> void:
	if dialog == null:
		return
	if app.modal_focus_scope != null:
		app.modal_focus_scope.call("pop_scope", dialog.get_cancel_button().get_parent())
		var previous_root: Control = app.modal_focus_scope.call("active_root")
		if previous_root != null:
			app.modal_focus_scope.call("push_scope", previous_root)
	dialog.hide()


func on_start_confirmation_input(event: InputEvent, dialog: ConfirmationDialog) -> void:
	if dialog == null or not dialog.visible:
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_TAB:
		return
	if app.modal_focus_scope != null and bool(app.modal_focus_scope.call("handle_input", event)):
		dialog.set_input_as_handled()
		return
	var cancel := event.is_action_pressed("ui_cancel")
	if not cancel and not event.is_action_pressed("ui_accept"):
		return
	dialog.set_input_as_handled()
	var accept := not cancel and dialog.get_ok_button().has_focus()
	if dialog == app.new_run_confirmation:
		if accept:
			confirm_new_run_start()
		else:
			close_new_run_confirmation()
	elif accept:
		confirm_first_lesson_start()
	elif not cancel and app.first_lesson_skip_button != null and app.first_lesson_skip_button.has_focus():
		confirm_first_lesson_skip()
	else:
		close_first_lesson_choice()


func open_first_lesson_choice() -> bool:
	if app.first_lesson_choice == null:
		return false
	if not app.first_lesson_choice.visible:
		_show_confirmation(app.first_lesson_choice)
	return true


func close_first_lesson_choice() -> void:
	if app.first_lesson_choice != null and app.first_lesson_choice.visible:
		_close_confirmation(app.first_lesson_choice)


func confirm_first_lesson_start() -> void:
	if app.first_lesson_choice == null or not app.first_lesson_choice.visible:
		return
	close_first_lesson_choice()
	app.run_start.queue_player_start(start_tutorial_run.bind(true))


func on_first_lesson_custom_action(action: StringName) -> void:
	if action == &"skip_tutorial":
		confirm_first_lesson_skip()


func confirm_first_lesson_skip() -> void:
	if app.first_lesson_choice == null or not app.first_lesson_choice.visible:
		return
	close_first_lesson_choice()
	if not app.store_saves.complete_tutorial_profile("Could not save the tutorial choice."):
		return
	app.run_start.queue_player_start(start_generated_foundation_run_confirmed.bind(true))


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
	_pending_new_run_start = action
	_show_confirmation(app.new_run_confirmation)
	return true


func close_new_run_confirmation() -> void:
	_close_confirmation(app.new_run_confirmation)
	_pending_new_run_start = Callable()


func confirm_new_run_start() -> void:
	var action := _pending_new_run_start
	close_new_run_confirmation()
	if action.is_valid():
		action.call()


func request_delete_saved_run() -> void:
	if app.save_service == null:
		return
	var slot_status := app.save_service.slot_status(app.autosave_slot_id, true)
	if not bool(slot_status.get("primary_exists", false)) and not bool(slot_status.get("backup_exists", false)):
		app._show_message("There is no saved run to delete.")
		return
	if app.save_delete_confirmation != null:
		app.save_delete_confirmation.popup_centered(FoundationMain.CONFIRMATION_DIALOG_SIZE)


func confirm_delete_saved_run() -> void:
	if app.save_service == null or not app.run_start.settle_replaced_ticket_loans(app.run_state):
		return
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return
	if not app.autosaves.clear_resume_slot("Could not delete the saved run."):
		return
	app.save_status_message = "Saved run deleted."
	app.run_configuration.refresh_start_screen()
	app._show_message("Saved run deleted.")


func start_tutorial_run(player_request: bool = false) -> bool:
	if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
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
	app.store_saves.complete_tutorial_profile()
	return true


func confirm_skip_tutorial() -> void:
	if app._web_manual_save_pending:
		return
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return
	if not app.store_saves.complete_tutorial_profile():
		return
	if not app.autosaves.clear_tutorial_resume_slot():
		return
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	app.run_state = null
	return_to_main_menu()


func start_generated_foundation_run_confirmed(player_request: bool = false, attempt: int = 0) -> bool:
	if attempt >= GENERATED_RUN_START_ATTEMPTS or not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
		return false
	var seed_text := app.run_configuration.choose_menu_seed()
	app.run_start.ensure_full_content_library_loaded()
	var config := app.run_configuration.new_run_challenge_for_seed(seed_text)
	return app.run_start.begin_foundation_run(seed_text, config, true, player_request, _complete_generated_run_start.bind(player_request, attempt))


func _complete_generated_run_start(accepted: bool, player_request: bool, attempt: int) -> bool:
	return accepted or start_generated_foundation_run_confirmed(player_request, attempt + 1)


func start_meta_quick_run_confirmed() -> bool:
	if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
		return false
	for _attempt in range(GENERATED_RUN_START_ATTEMPTS):
		if app.start_foundation_run(app.run_configuration.choose_menu_seed()):
			return true
	return false


func _can_leave_run_report(redirect_practice := true) -> bool:
	if redirect_practice and app._crt_practice_active():
		app.practice.return_to_crt_selector()
		return false
	if app._terminal_reward_selection_pending():
		app._show_message("Choose one keepsake to bring home.")
		return false
	return true


func on_run_report_new_run_requested() -> void:
	if not _can_leave_run_report():
		return
	if not _save_before_leaving("Completed run saved."):
		return
	if app.run_state != null and app.run_state.is_tutorial_run() and app.run_state.run_status == RunState.RUN_STATUS_FAILED:
		start_tutorial_run()
		return
	start_generated_foundation_run_confirmed()


func on_run_report_home_requested() -> void:
	if not _can_leave_run_report():
		return
	if app.run_state != null and app.run_state.is_tutorial_run() and app.run_state.run_status == RunState.RUN_STATUS_FAILED:
		if not _save_before_leaving("Lesson completion saved."):
			return
		start_generated_foundation_run_confirmed()
		return
	if return_to_main_menu():
		app.open_meta_home()


func on_run_report_main_menu_requested() -> void:
	# The menu handles its own practice navigation.
	if _can_leave_run_report(false):
		return_to_main_menu()


func on_run_report_copy_seed_requested(seed: String) -> void:
	if seed.strip_edges().is_empty() or seed == "Hidden daily challenge":
		app._show_message("This run's seed is hidden.")
		return
	DisplayServer.clipboard_set(seed)
	app._show_message("Seed copied.")


func _save_before_leaving(status_text: String) -> bool:
	if app._player_map_travel_staged:
		return false
	if app._player_map_travel_thread != null:
		app.travel_arrival.finish_player_map_travel(true)
	app.room_catalog.advance_venue_refresh(true)
	app.table_commands.drain_spin()
	app.table_commands.drain_rourke_resolution()
	if not app.run_ending.settle_terminal_meta_before_replacement():
		return false
	if app.run_state == null or app._is_meta_session() or app.dev_game_test_mode:
		return true
	if app.room_catalog.room_recovery_active_for_current_room():
		app.autosaves.pause_queued_save()
		return true
	if app.run_state.is_tutorial_run() and app.run_state.is_terminal():
		return app.store_saves.complete_tutorial_profile() and app.autosaves.clear_tutorial_resume_slot()
	app.surface_refresh.invalidate_deferred_embedded_action_refresh()
	var settling_game := app.current_game
	var was_settling := app.game_exit_settle_active
	app.game_exit_settle_active = false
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
			app.table_commands.back_to_environment()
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
	app.surface_clock.release_game_surface()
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
	app.scene_overlays.clear_input_guard_modal_state()
	if app.item_found_popup != null:
		app.item_found_popup.clear_all()
	app._clear_selected_game_action()
	app._clear_selected_stake()
	app.room_catalog.clear_interaction_focus()
	app.run_configuration.show_start_screen()
	if app.career_stats_screen != null:
		app.career_stats_screen.visible = false
	if app.game_test_menu != null:
		app.game_test_menu.visible = false
	# Closing settings already refreshes the title and checks both saves.
	app.settings.close_settings_menu()
	app.run_configuration.restore_main_menu_surface_visibility()
	return true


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
	app.run_start.drain_workers_for_shutdown()
	if app.save_service != null and app.save_service.async_save_in_flight():
		var save_error := app.save_service.wait_for_async_save()
		if save_error != OK:
			push_error("Pending run save failed during scene exit: %s" % error_string(save_error))
	app.surface_clock.reset_game_surface_runtime_state()
	app.surface_clock.clear_active_game_binding()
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
		var status := app.save_service.slot_status(app.autosave_slot_id, true)
		var path := app.save_service.run_save_path(app.autosave_slot_id) if bool(status.get("primary_loadable", false)) else app.save_service.backup_save_path(app.autosave_slot_id) if bool(status.get("backup_loadable", false)) else ""
		var saved_at := FileAccess.get_modified_time(path) if not path.is_empty() else 0
		if saved_at > 0:
			dialog.dialog_text += "\nLast successful save: %s UTC." % Time.get_datetime_string_from_unix_time(saved_at).replace("T", " ")
	_show_confirmation(dialog)


func on_leave_without_saving_input(event: InputEvent) -> void:
	if app.leave_without_saving_confirmation == null or not app.leave_without_saving_confirmation.visible:
		return
	if app.modal_focus_scope != null and bool(app.modal_focus_scope.call("handle_input", event)):
		app.leave_without_saving_confirmation.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		app.leave_without_saving_confirmation.set_input_as_handled()
		app.cancel_leave_without_saving()


func close_leave_without_saving_confirmation() -> void:
	_close_confirmation(app.leave_without_saving_confirmation)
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
