extends RefCounted

enum Destination { ROOM, REPAIRED_ROOM, MAP, TERMINAL }

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func load_foundation_run_from_slot(return_to_start_on_missing: bool, player_request: bool = false) -> bool:
	if app._player_continue_staged or app._crt_practice_active():
		return false
	if app._desktop_manual_save_generation > 0 or app._web_manual_save_pending:
		return false
	if app.run_state != null and app.run_state.is_terminal() and not app.run_ending.settle_terminal_meta_outcome(app.run_state):
		app._show_message(app.save_status_message)
		return false
	if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
		return false
	if app.save_service == null:
		app.save_status_message = "Save service unavailable."
		app._show_message("Save service unavailable.")
		app.status_hud.refresh_run_menu()
		return false
	app.run_start.ensure_full_content_library_loaded()
	app.script_loader.settle_script_prewarm_before_runtime()
	if player_request and app.current_screen == FoundationMain.SCREEN_START and app._should_stage_player_continue():
		app._stage_player_continue(return_to_start_on_missing)
		return true
	if player_request and app.current_screen == FoundationMain.SCREEN_START and not OS.has_feature("web"):
		if app.run_start.start_player_room_worker(app.save_service.load_run.bind(app.autosave_slot_id), apply_loaded_foundation_run.bind(return_to_start_on_missing, true)):
			if app.start_status_label != null:
				app.start_status_label.text = "Loading the saved run..."
			return true
	var loaded: Variant = app.save_service.load_run(app.autosave_slot_id)
	return apply_loaded_foundation_run(loaded, return_to_start_on_missing, player_request and app.current_screen == FoundationMain.SCREEN_START)


func finish_staged_continue() -> bool:
	if not app._player_continue_staged:
		return false
	app._player_continue_staged = false
	if app._exit_after_staged_continue:
		app._exit_after_staged_continue = false
		app.run_start.cancel_player_start_presentation()
		app.exit_game.call_deferred()
		return false
	return true


func apply_loaded_foundation_run(loaded: Variant, return_to_start_on_missing: bool, staged: bool) -> bool:
	if staged and app.start_status_label != null:
		app.start_status_label.text = ""
	var load_result := app.save_service.last_load_result()
	if loaded == null:
		var found_corrupt_save := bool(load_result.get("primary_exists", false)) or bool(load_result.get("backup_exists", false))
		app.autosave_loadable_available = false
		app.save_status_message = "Saved run is corrupt." if found_corrupt_save else "No saved run is available."
		app._show_message("Saved run is corrupt and no backup could be loaded." if found_corrupt_save else "No saved run found.")
		if return_to_start_on_missing:
			app._set_current_screen(FoundationMain.SCREEN_START)
			app.run_configuration.refresh_start_screen()
			if app.run_state != null:
				app._refresh()
		else:
			app.status_hud.refresh_run_menu()
		return false
	app.surface_clock.reset_game_surface_runtime_state()
	app.run_start.reset_run_runtime()
	if not _reserve_packed_items(loaded):
		return false
	app.run_start.install_run(loaded)
	if app.meta_collection_service != null:
		MetaCollectionService.TicketCollection.remove_returned_copies(app.meta_collection_service.ticket_shelf(), app.run_state)
	MetaCollectionService.TicketCollection.Trade.register_surviving_copies(app.run_state)
	var saved_line := str(loaded.current_environment.get("game_states", {}).get("scratch_tickets", {}).get("line", ""))
	var destination := _loaded_destination()
	var uses_room := destination == Destination.ROOM or destination == Destination.REPAIRED_ROOM
	if uses_room:
		app.surface_clock.clear_active_game_binding()
	else:
		app.current_game = null
	app.run_start.configure_run_presentation(not staged or not uses_room)
	app._refresh_run_action_service()
	app.current_game = null
	app._clear_recent_result_feedback()
	app.last_game_result = app.report_view.saved_scenario_action_feedback_from_story_log(app.run_state.story_log)
	if app.last_game_result.is_empty():
		app.last_game_result = app.report_view.saved_world_sequence_feedback_from_story_log(app.run_state.story_log)
	if app.last_game_result.is_empty():
		app.last_game_result = app.report_view.saved_players_card_comp_feedback_from_story_log(app.run_state.story_log)
	if app.last_game_result.is_empty():
		app.last_game_result = app.report_view.game_result_from_story_log(app.run_state.story_log)
	app.pending_post_purchase_affinity_result = {}
	if app.item_found_popup != null:
		app.item_found_popup.clear_all()
	app.scene_overlays.clear_input_guard_modal_state()
	app._clear_room_selections()
	app.room_catalog.clear_interaction_focus(false, not staged)
	var loaded_from_backup := str(load_result.get("outcome", "")) == SaveService.LOAD_OUTCOME_BACKUP
	app.autosave_loadable_available = true
	if destination == Destination.TERMINAL:
		app.save_status_message = "Loaded completed backup." if loaded_from_backup else "Loaded completed run."
	else:
		app.save_status_message = "Loaded backup save." if loaded_from_backup else "Loaded run."
	if app.procedural_music_player != null:
		app.procedural_music_player.sync_authored_arrangement_state(app.run_state.music_arrangement_state)
		app.procedural_music_player.sync_adaptive_tempo_state(app.run_state.music_tempo_state)
		app.procedural_music_player.sync_music_choreography_state(app.run_state.music_choreography_state)
	if destination == Destination.TERMINAL:
		app.run_report_model = {}
		app.run_report_model_key = ""
		if app.run_state.run_status == RunState.RUN_STATUS_ENDED:
			app.run_ending.persist_victory_bag_claim("", true)
			app.run_ending.persist_victory_container_claim("", true)
			app.run_ending.route_ended_run_if_needed({}, true)
		else:
			app.run_ending.route_failed_run_if_needed({}, true)
		return true
	app.run_state.reconcile_current_environment_object_manifest()
	app.run_state.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(app.run_state.current_environment, app.library)
	if destination == Destination.MAP:
		app._set_current_screen(FoundationMain.SCREEN_TRAVEL)
		app._show_message("That saved room was incomplete. Choose a safe destination on the map.")
		if app.room_catalog.room_recovery_map_has_route() and app.open_world_map(true):
			return true
		app.room_catalog.return_to_preserved_save_menu("That saved room has no usable map route. Your previous save was kept unchanged.")
		return false

	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	var room_name := str(app.run_state.current_environment.get("display_name", "Environment"))
	if destination == Destination.REPAIRED_ROOM:
		app._show_message("Recovered an incomplete saved room: %s." % room_name)
		app.autosaves.save_run("Recovered room autosaved.")
	else:
		app._show_message("%s: %s." % ["Recovered run from backup" if loaded_from_backup else "Run loaded", room_name])
	if app.environment_canvas != null:
		app.environment_canvas.settle_person_transits()
		if staged:
			app.environment_canvas.set_selected_object("", true)
	app.travel_transition.begin_travel_presentation(app.run_state.travel_journey_receipt, true)
	if staged and not app.travel_presentation_active:
		if app.start_status_label != null:
			app.start_status_label.text = "Restoring the room..."
		app.run_start.start_player_presentation(complete_loaded_foundation_presentation.bind(saved_line), true)
		return true
	if staged:
		app.status_hud.bind_run_state_presentation_signals()
	app._refresh()
	return complete_loaded_foundation_presentation(true, saved_line)


func _reserve_packed_items(loaded: RunState) -> bool:
	if not loaded.narrative_flags.has("scratch_run_token"):
		loaded.narrative_flags["scratch_run_token"] = "legacy-%s" % str(loaded.seed_text + "/" + app.autosave_slot_id).sha256_text()
	var collection := app.meta_collection_service
	if collection == null:
		return true
	var modifiers := loaded.challenge_modifiers()
	if not modifiers.has("owned") and modifiers.get("meta_collection_enabled", false) and loaded.meta_collection_enabled_for_run() and loaded.home_is_active():
		var owned := str(loaded.home_state.home_archetype_id) == collection.housing_tier()
		loaded.challenge_config.modifiers["owned"] = owned
		loaded.home_state["owned"] = owned
		if owned:
			loaded.home_state.tenure = {}
	var cargo_changed := MetaCollectionService.ContainerCarry.reconcile(collection, loaded)
	var loans_changed := MetaCollectionService.TicketCollection.reconcile_loans(collection.ticket_shelf(), loaded)
	if not (loans_changed or cargo_changed) or collection.save() == OK:
		return true
	collection.load()
	app._show_message("Could not reserve the packed tickets. Retry loading the run.")
	return false


func _loaded_destination() -> Destination:
	if app.run_state.is_terminal():
		return Destination.TERMINAL
	if app.room_catalog.environment_is_playable(app.run_state):
		return Destination.ROOM
	return Destination.REPAIRED_ROOM if app.room_catalog.recover_unplayable_environment() else Destination.MAP


func complete_loaded_foundation_presentation(_accepted: bool, saved_line: String = "") -> bool:
	app._restore_loaded_surface_clock_epoch()
	app.script_loader.queue_current_room_game_scripts()
	var machine: Dictionary = app.run_state.current_environment.get("game_states", {}).get("scratch_tickets", {})
	if saved_line in ["front", "behind", "checkout"] and not machine.is_empty() and app.current_screen == FoundationMain.SCREEN_ENVIRONMENT:
		machine["line"] = saved_line
		if app.cabinet_entry.enter_game("scratch_tickets"):
			return true
		machine["line"] = ""
	if app.run_state.grand_casino_duel_active(app.run_state.current_environment):
		if app.cabinet_entry.enter_grand_casino_duel_surface():
			return true
	if bool(app.run_state.narrative_flags.get("grand_casino_showdown_active", false)) and not app.run_state.is_terminal():
		var event_id := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
		if not app._eligible_event_option(event_id).is_empty():
			return app.events.activate_event_object(event_id)
	if app.talk_queue.show_next_pending_triggered_event():
		app._refresh()
	return true
