extends RefCounted

const WEB_CONTENT_LOAD_BUDGET_USEC := 5000

signal first_room_step

var app: FoundationMain
var _player_start_content_thread: Thread
var _web_start_content: ContentLibrary
var _web_overlay_snapshot := {}
var _web_start_content_frame := 0
var _web_lesson_prefetch_frame := -1
var _player_start_finished := Callable()
var _restoring_room := false
var _player_start_room_completed := Callable()
var _player_start_request_frame := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func begin_foundation_run(seed_text: String, challenge_config: Dictionary, include_meta_home_modifiers: bool, player_request: bool, finished: Callable = Callable(), real_run_preset: String = "") -> bool:
	if not first_room_step.get_connections().is_empty():
		return false
	if app._player_start_room_thread != null or app._player_start_presentation_stage >= 0 or not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app) or not app.run_ending.settle_terminal_meta_before_replacement(true):
		return false
	if app.library == null:
		initialize_foundation()
	ensure_full_content_library_loaded()
	app.script_loader.settle_script_prewarm_before_runtime()
	var resolved_seed := seed_text.strip_edges()
	if resolved_seed.is_empty():
		resolved_seed = FoundationMain.DEFAULT_SEED
	if FirstNightDemo.enabled():
		if not real_run_preset.is_empty():
			return false
		include_meta_home_modifiers = false
		challenge_config = RunState.standard_challenge(resolved_seed)
	var resolved_challenge_config := app.run_configuration.challenge_with_meta_home_for_run(resolved_seed, challenge_config) if include_meta_home_modifiers else RunState.normalize_challenge(resolved_seed, challenge_config)
	var starting_run := RunState.new()
	starting_run.start_new(resolved_seed, resolved_challenge_config)
	starting_run.narrative_flags["scratch_run_token"] = Crypto.new().generate_random_bytes(16).hex_encode()
	if app.profile_inventory != null:
		starting_run.narrative_flags["scratch_ticket_types_discovered"] = app.profile_inventory.scratch_ticket_types_discovered.duplicate()
	MetaCollectionService.TicketCollection.Trade.choose_favorite(starting_run, starting_run.narrative_flags.get("scratch_ticket_types_discovered", []), app.library.scratch_ticket_types)
	if real_run_preset.is_empty():
		apply_meta_collection_loadout_to_run(starting_run)
	starting_run.begin_act(1)
	if FirstNightDemo.enabled():
		starting_run.game_clock_minutes = FirstNightDemo.OPENING
	var starting_generator := RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts()
	var generate := starting_generator.prepare_first_room.bind(starting_run)
	if not real_run_preset.is_empty():
		generate = starting_generator.prepare_environment_real_run.bind(starting_run, real_run_preset)
	var staged := player_request and app.current_screen == FoundationMain.SCREEN_START
	var accept := _accept_generated_foundation_run.bind(
		starting_run, starting_generator, staged, finished, include_meta_home_modifiers, not real_run_preset.is_empty()
	)
	if staged:
		if app.start_status_label != null:
			app.start_status_label.text = "Preparing the first room..."
		if OS.has_feature("web"):
			if real_run_preset.is_empty():
				_prepare_web_first_room(starting_run, starting_generator, accept)
				return true
		elif start_player_room_worker(generate, accept):
			return true
	return bool(accept.call(generate.call()))


func _prepare_web_first_room(run: RunState, generator: RunGenerator, accept: Callable) -> void:
	# Keep input guarded and the new run private until the whole room is ready.
	app._pending_player_start = _advance_web_first_room
	await generator.prepare_first_room(run, first_room_step)
	app._pending_player_start = Callable()
	if not app.script_prewarm_stopping:
		accept.call(null)


func _advance_web_first_room(drain := false) -> void:
	var started := Time.get_ticks_usec()
	while not first_room_step.get_connections().is_empty():
		if not drain and Time.get_ticks_usec() - started >= WEB_CONTENT_LOAD_BUDGET_USEC:
			app._pending_player_start = _advance_web_first_room
			return
		first_room_step.emit()


func start_player_room_worker(work: Callable, completed: Callable) -> bool:
	var worker := Thread.new()
	if worker.start(work) != OK:
		return false
	app._player_start_room_thread = worker
	_player_start_room_completed = completed
	return true


func advance_player_start_room(wait: bool = false) -> void:
	if not wait and app._player_start_room_thread.is_alive():
		return
	var loaded: Variant = app._player_start_room_thread.wait_to_finish()
	var completed := _player_start_room_completed
	app._player_start_room_thread = null
	_player_start_room_completed = Callable()
	completed.call(loaded)


func _accept_generated_foundation_run(result: Variant, starting_run: RunState, starting_generator: RunGenerator, staged: bool, finished: Callable, include_meta_home_modifiers: bool, from_selector: bool) -> bool:
	if from_selector:
		var setup := FoundationMain.JsonCoerceScript._copy_dict(result)
		if not bool(setup.get("ok", false)) or not app.room_catalog.environment_is_playable(starting_run):
			var errors := FoundationMain.JsonCoerceScript._raw_string_array(setup.get("errors", []))
			if app.start_status_label != null:
				app.start_status_label.text = ""
			app.environment_test_menu.set_real_run_status(errors[0] if not errors.is_empty() else "Could not prepare this run.")
			return false
	if staged and app.start_status_label != null:
		app.start_status_label.text = "Preparing the first room..."
	var accepted := _finish_foundation_run_start(starting_run, starting_generator, staged, include_meta_home_modifiers)
	if accepted and staged:
		start_player_presentation(finished)
		if from_selector:
			app.environment_test_menu.close_for_real_run(app.modal_focus_scope)
		return true
	if staged and app.start_status_label != null:
		app.start_status_label.text = ""
		app.run_configuration.refresh_start_screen()
	return bool(finished.call(accepted)) if finished.is_valid() else accepted


func drain_workers_for_shutdown() -> void:
	# Join active workers before teardown.
	app.script_prewarm_stopping = true
	_advance_web_first_room(true)
	app._pending_player_start = Callable()
	app._player_continue_staged = false
	app._exit_after_staged_continue = false
	discard_player_start_room()
	cancel_player_start_presentation()
	app._pending_player_map_travel.clear()
	app._player_map_travel_staged = false
	app._exit_after_staged_map_travel = false
	if app._player_map_travel_thread != null:
		app._player_map_travel_thread.wait_to_finish()
		app._player_map_travel_thread = null
	app._player_map_travel_completion = Callable()
	if _player_start_content_thread != null:
		_player_start_content_thread.wait_to_finish()
		_player_start_content_thread = null
	if _web_start_content != null:
		ScenarioSequenceCatalog.discard_prefetched_packages()
	_web_start_content = null
	_web_overlay_snapshot = {}
	app.script_loader.discard_script_prewarm_requests()


func discard_player_start_room() -> void:
	if app._player_start_room_thread == null:
		return
	app._player_start_room_thread.wait_to_finish()
	app._player_start_room_thread = null
	_player_start_room_completed = Callable()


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
		RunState.ItemGrants.grant(target, item, "from_home")


func reset_run_runtime() -> void:
	app.run_ending.clear_pending_all_in_result()
	app.autosaves.discard_queued_save()
	app.environment_clock_fractional_minutes = 0.0
	app.run_item_icon_texture_cache.clear()
	app.room_runtime.reset_for_run()


func index_carried_items() -> void:
	var run := app.run_state
	if not run._item_definitions_loaded and not run.inventory.is_empty() and app.library != null and app.library.is_fully_loaded():
		RunState.InventoryEffects.definition_index(run, app.library.items)


func install_run(run: RunState, generator: RunGenerator = null) -> void:
	app.run_state = run
	index_carried_items()
	if generator != null:
		app.generator = generator
	app._manual_save_error = ""
	app.environment_clock_epoch_offset_msec = 0


func configure_run_presentation(bind_signals: bool = true) -> void:
	if bind_signals:
		app.status_hud.bind_run_state_presentation_signals()
	app.coach_guidance.configure_coach_for_run()
	app.status_hud.sync_presented_bankroll_to_actual()
	app.dev_game_test_mode = false
	app.dev_environment_test_mode = false


func _finish_foundation_run_start(starting_run: RunState, starting_generator: RunGenerator, staged: bool, include_meta_home_modifiers: bool) -> bool:
	if not settle_replaced_ticket_loans(app.run_state):
		return false
	app.game_audio.clear_run_audio_caches()
	app.report_view.finish_conclusion_animation()
	if app.structured_hud != null:
		app.structured_hud.reset_wallet_delta()
	app.meta_session_active = false
	app.meta_session_location_id = ""
	app.meta_last_panel_message = ""
	reset_run_runtime()
	app.status_hud.sync_presented_bankroll_to_actual()
	app.autosaves.clear_autosave_failure_state()
	app.stored_grand_casino_runtime_last_msec = -100000
	app.last_environment_runtime_result = {}
	app.run_report_model = {}
	app.run_report_model_key = ""
	if app.run_report_screen != null:
		app.run_report_screen.clear_report()
	if app.loss_closeout != null:
		app.loss_closeout.reset()
	app.close_content_group_config()
	app.close_challenge_selection()
	app.scene_overlays.clear_input_guard_modal_state()
	app.surface_clock.reset_game_surface_runtime_state()
	install_run(starting_run, starting_generator)
	configure_run_presentation()
	if not app.room_catalog.environment_is_playable(app.run_state) and not app.room_catalog.recover_unplayable_environment():
		var failed_seed := app.run_state.seed_text
		app.run_state = null
		app._set_current_screen(FoundationMain.SCREEN_START)
		app._show_message("Could not create a playable first room for seed %s. Choose another seed and try again." % failed_seed)
		app.run_configuration.refresh_start_screen()
		return false
	app._refresh_run_action_service()
	app.current_game = null
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app.pending_post_purchase_affinity_result = {}
	app.save_status_message = "Run not saved yet."
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_GAMES
	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
	app.scene_overlays.clear_input_guard_modal_state()
	if app.talk_dock != null:
		app.talk_dock.clear_entry()
	if app.item_found_popup != null:
		app.item_found_popup.clear_all()
	app._clear_room_selections()
	app.room_catalog.clear_interaction_focus(false, false)
	if app.environment_canvas != null:
		app.environment_canvas.settle_person_transits()
		app.environment_canvas.set_selected_object("", true)
	if include_meta_home_modifiers and not _check_out_packed_items():
		return false
	app._show_message("The run begins.")
	app.autosaves.save_run("Autosaved.")
	if not staged:
		app._refresh()
		if OS.has_feature("web"):
			_prewarm_web_city_after_room_draw(app.run_state)
		else:
			app.city_travel.prewarm_world_map_overlay_for_run()
		app.script_loader.queue_current_room_game_scripts()
	return true


func _check_out_packed_items() -> bool:
	var run := app.run_state
	var collection := app.meta_collection_service
	if not run.meta_collection_enabled_for_run() or collection == null:
		return true
	var shelf: Dictionary = collection.ticket_shelf()
	if shelf.packed.is_empty() and shelf.container_packed.is_empty():
		return true
	var free_slots := collection.carry_capacity() - collection.carried_count(false)
	MetaCollectionService.TicketCollection.check_out(shelf, run, maxi(0, free_slots))
	var flags := run.narrative_flags
	MetaCollectionService.ContainerCarry.check_out(collection, run, free_slots - int(flags.scratch_loans.size()))
	if flags.scratch_loans.is_empty() and flags.sealed_container_loans.is_empty():
		return true
	# Failed run writes release all loans. Failed collection writes resume checkout through Continue.
	if app.save_service.save_run(run, app.autosave_slot_id) != OK:
		for id in flags.scratch_loans:
			MetaCollectionService.TicketCollection.Trade.take(run, id)
		flags.scratch_loans = []
		flags.sealed_container_loans = []
		flags.sealed_container_cargo = {}
		collection.load()
		return true
	if collection.save() == OK:
		return true
	collection.load()
	app.run_state = null
	app._set_current_screen(FoundationMain.SCREEN_START)
	app._show_message("The run was saved. Continue to finish checking out your tickets.")
	app._refresh()
	return false


func start_player_presentation(finished: Callable, restoring: bool = false) -> void:
	_player_start_finished = finished
	_restoring_room = restoring
	app._player_start_presentation_stage = 0


func cancel_player_start_presentation() -> void:
	app._player_start_presentation_stage = -1
	_player_start_finished = Callable()
	_restoring_room = false


func advance_player_start_presentation(wait_for_city_shaders: bool = true) -> void:
	var stage := app._player_start_presentation_stage
	app._player_start_presentation_stage += 1
	match stage:
		0:
			app._refresh_run_boundary()
		1:
			var finalize_scenario := app.room_catalog.room_presentation_requires_scenario_finalization()
			if app._should_stage_player_continue() and _restoring_room:
				var restoring_run := app.run_state
				app.run_state = null
				app._stage_continue_room_catalog(restoring_run, finalize_scenario)
				return
			if finalize_scenario:
				var restoring_run := app.run_state
				var layout_context := FoundationMain.JsonCoerceScript._copy_dict(restoring_run.current_environment.get("scenario_layout_context", {}))
				if not OS.has_feature("web"):
					app.run_state = null
					if start_player_room_worker(
						restoring_run.scenario_finalize_installed_environment.bind(app.library, layout_context),
						_finish_player_room_catalog.bind(restoring_run)
					):
						return
					app.run_state = restoring_run
			app._prepare_room_presentation_at_boundary()
		2:
			if not app.status_hud.bound_to_current_run():
				app.status_hud.bind_run_state_presentation_signals()
				app.status_hud.sync_presented_bankroll_to_actual()
			app._render_prepared_environment_header(false)
			app._render_prepared_environment_details()
		3:
			app.room_catalog.render_foundation_snapshots()
		4:
			app._render_prepared_environment_overlays()
			if not OS.has_feature("web"):
				app.city_travel.prewarm_world_map_overlay_for_run()
		5:
			if not OS.has_feature("web") and wait_for_city_shaders and app.world_map_nodes_layer.has_method("preparing_city_shaders") \
					and app.world_map_nodes_layer.preparing_city_shaders():
				app._player_start_presentation_stage = stage
				return
			app.start_screen.hide()
			app.run_screen.show()
			app._finish_run_refresh_controls()
			var finished := _player_start_finished
			cancel_player_start_presentation()
			if app.start_status_label != null:
				app.start_status_label.text = ""
			if finished.is_valid():
				finished.call(true)
			app.script_loader.queue_current_room_game_scripts()
			if OS.has_feature("web"):
				_prewarm_web_city_after_room_draw(app.run_state)


func _prewarm_web_city_after_room_draw(started_run: RunState) -> void:
	await app.drawn_frame()
	await app.get_tree().process_frame
	if app.run_state == started_run and app.current_screen == FoundationMain.SCREEN_ENVIRONMENT \
			and not app.input_policy.world_map_overlay_is_visible():
		app.city_travel.prewarm_world_map_overlay_for_run()


func _finish_player_room_catalog(finalized: Dictionary, restored_run: RunState) -> void:
	app.run_state = restored_run
	app._prepare_room_presentation_at_boundary(finalized)


func start_daily_challenge_run_confirmed(player_request: bool = false) -> bool:
	var today: Dictionary = Time.get_datetime_dict_from_system()
	var day := int(today.get("day", 1))
	var month := int(today.get("month", 1))
	var seed_text := _daily_challenge_seed_for_date(day, month, int(today.get("year", 1)))
	var daily_id := _daily_challenge_id_for_datetime(today)
	var challenge_config: Dictionary = RunState.daily_challenge(daily_id, seed_text, true)
	return begin_foundation_run(seed_text, challenge_config, true, player_request, _complete_started_daily)


func _complete_started_daily(accepted: bool) -> bool:
	if not accepted:
		return false
	app._show_message("Daily challenge begins. The seed is hidden.")
	app._refresh()
	return true


func _daily_challenge_seed_for_date(day: int, month: int, year: int) -> String:
	var safe_day := maxi(1, day)
	var safe_month := maxi(1, month)
	var safe_year := maxi(1, year)
	var local_date := "%04d-%02d-%02d" % [safe_year, safe_month, safe_day]
	return ("BTH-DAILY|" + local_date).sha256_text().left(12)


func _daily_challenge_id_for_datetime(datetime: Dictionary) -> String:
	var year := int(datetime.get("year", 0))
	var month := maxi(1, int(datetime.get("month", 1)))
	var day := maxi(1, int(datetime.get("day", 1)))
	if year <= 0:
		return "daily-%02d-%02d" % [month, day]
	return "%04d-%02d-%02d" % [year, month, day]


func initialize_foundation(slot_check: Thread = null) -> void:
	app._mark_boot_event("foundation_init_start")
	app.library = ContentLibrary.new()
	app._mark_boot_event("content_library_load_start")
	app.library.load_start_menu()
	EnvironmentHours.cache_authored_schedules(app.library.environment_archetypes)
	_web_start_content_frame = Engine.get_process_frames() + 1
	app.talk_queue.rebuild_triggered_event_module_cache()
	app._surface_content_validation_errors(app.library, true)
	app._mark_boot_event("content_validation_deferred")
	app._mark_boot_event("attribute_glyph_warm_deferred")
	app._mark_boot_event("content_library_load_complete", app.library.load_timing_snapshot())
	_rebuild_run_generator()
	app.save_service = SaveService.new()
	if slot_check == null or slot_check.start(app.save_service.has_run.bind(app.autosave_slot_id)) != OK:
		app.autosave_loadable_available = app.save_service.has_run(app.autosave_slot_id)
	app.run_action_service = FoundationMain.RunActionServiceScript.new()
	app._refresh_run_action_service()
	app._mark_boot_event("foundation_init_complete")


func _rebuild_run_generator() -> void:
	app.game_module_cache.clear()
	app.room_game_source_cache.clear()
	app.generator = RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts()
	app._request_game_module_script_prewarm()


func advance_web_content_warmup() -> void:
	if app.library.is_fully_loaded():
		# Give the lesson a frame to appear before reading one file per frame.
		# An immediate choice leaves the remaining work to advance_player_start().
		if _web_lesson_prefetch_frame >= 0 and app.run_ui_built and Engine.get_process_frames() > _web_lesson_prefetch_frame:
			if not app.first_lesson_choice.visible or not EnvironmentPlacement.prefetch_surface_sources(true):
				_web_lesson_prefetch_frame = -1
		return
	if Engine.get_process_frames() <= _web_start_content_frame:
		return
	if _web_start_content == null:
		_web_start_content = ContentLibrary.new()
		_web_start_content.begin_content_load()
	if _web_start_content.scenario_sequence_catalog.is_empty() and ScenarioSequenceCatalog.prefetch_default_package():
		return
	var deadline_usec := Time.get_ticks_usec() + WEB_CONTENT_LOAD_BUDGET_USEC
	while not _web_start_content.advance_content_load():
		if Time.get_ticks_usec() >= deadline_usec:
			break
	# Fill the rest of a 15 ms slice once the sequence pack is available.
	# Slower devices can finish the snapshot over additional title frames.
	var snapshot := ScenarioSequenceCatalog.pack_default_overlays(_web_start_content.scenario_sequence_catalog,
		_web_overlay_snapshot, deadline_usec + 10000)
	if not _web_start_content.is_fully_loaded() or snapshot == ERR_BUSY:
		return
	_install_web_start_content()


func _install_web_start_content() -> void:
	app.library = _web_start_content
	_web_start_content = null
	if app.procedural_music_player != null:
		app.procedural_music_player.cache_web_score_profiles(app.library.environment_archetypes)
	ScenarioSequenceCatalog.retain_default_content(app.library.environment_scenarios, app.library.scenario_sequence_catalog, _web_overlay_snapshot)
	_web_overlay_snapshot = {}
	_refresh_loaded_content()
	app._mark_boot_event("web_full_content_ready", app.library.load_timing_snapshot())


func ensure_full_content_library_loaded() -> void:
	if app.library == null:
		return
	if app.library.is_fully_loaded():
		return
	if _web_start_content != null:
		while not _web_start_content.advance_content_load():
			pass
		_install_web_start_content()
		return
	if _player_start_content_thread != null:
		var loaded := _player_start_content_thread.wait_to_finish() as ContentLibrary
		_player_start_content_thread = null
		if loaded != null:
			app.library = loaded
	if not app.library.is_fully_loaded():
		app.library.load(false)
	if OS.has_feature("web"):
		ScenarioSequenceCatalog.retain_default_content(app.library.environment_scenarios, app.library.scenario_sequence_catalog)
	_refresh_loaded_content()


func _refresh_loaded_content() -> void:
	app.talk_queue.rebuild_triggered_event_module_cache()
	app._surface_content_validation_errors(app.library, true)
	_rebuild_run_generator()
	app._refresh_run_action_service()


func _load_player_start_content() -> ContentLibrary:
	var placement_task := WorkerThreadPool.add_task(EnvironmentPlacement.prefetch_surface_sources)
	var prepared := ContentLibrary.new()
	prepared.load(false)
	# Keep an independent save catalog while the title builds the run UI.
	ScenarioSequenceCatalog.retain_default_content(prepared.environment_scenarios, prepared.scenario_sequence_catalog)
	WorkerThreadPool.wait_for_task_completion(placement_task)
	return prepared


func start_content_worker() -> void:
	if not OS.has_feature("web") and app.library != null and not app.library.is_fully_loaded() and _player_start_content_thread == null:
		_player_start_content_thread = Thread.new()
		if _player_start_content_thread.start(_load_player_start_content) != OK:
			_player_start_content_thread = null


func _player_start_pending() -> bool:
	return app._pending_player_start.is_valid() or app._player_start_room_thread != null \
		or app._player_continue_staged or app._player_start_presentation_stage >= 0


func queue_title_play() -> void:
	if _player_start_pending():
		return
	# Desktop also checks the slot on disk before offering a fresh start.
	var resume := app.autosave_loadable_available or (not OS.has_feature("web") and app._has_foundation_save())
	if not resume and not app._crt_practice_active() and app.run_configuration.mandatory_tutorial_seed_locked():
		# Load the game while the player reads the title's lesson choice.
		start_content_worker()
		if app.main_menu.open_first_lesson_choice() and OS.has_feature("web"):
			_web_lesson_prefetch_frame = Engine.get_process_frames() + 1
		return
	queue_player_start(app.start_or_continue_primary.bind(true))


func queue_player_start(action: Callable) -> void:
	if _player_start_pending() or not action.is_valid():
		return
	app._pending_player_start = action
	_player_start_request_frame = Engine.get_process_frames()
	if app.start_status_label != null:
		app.start_status_label.text = "Preparing the game..."
	start_content_worker()
	if not app.run_ui_built and not app.run_ui_build_in_progress:
		app._prewarm_run_ui_after_web_start()


func advance_player_start() -> void:
	if not app.run_ui_build_failure_reason.is_empty():
		app._pending_player_start = Callable()
		FoundationMain.FoundationScreenBuilderScript.present_run_ui_unavailable(app)
		return
	if not app.run_ui_built or app.script_prewarm_thread != null:
		return
	if OS.has_feature("web"):
		# Keep each placement file out of the frame that generates the room.
		if not app.library.is_fully_loaded() or EnvironmentPlacement.prefetch_surface_sources(true):
			return
	if Engine.get_process_frames() < _player_start_request_frame + 2 \
			or (_player_start_content_thread != null and _player_start_content_thread.is_alive()):
		return
	var action := app._pending_player_start
	app._pending_player_start = Callable()
	if app.start_status_label != null and app.start_status_label.text == "Preparing the game...":
		app.start_status_label.text = ""
	ensure_full_content_library_loaded()
	action.call()
