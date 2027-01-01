extends RefCounted

var app: FoundationMain
signal venue_step
var venue_refresh_active := false
var _scenario_cycle_publication_failed := false
var room_publication_generation := 0
var room_publication_checked_generation := 0
var room_recovery_identity := ""
var crew_room_recovery_button: Button
var room_recovery_map_button: Button
var rendered_environment_snapshot_signature := PackedByteArray()
var _rendered_room_signature := PackedByteArray()


func _init(scene: FoundationMain) -> void:
	app = scene


func environment_is_playable(candidate: RunState) -> bool:
	if candidate == null or candidate.current_environment.is_empty():
		return false
	var environment_id := str(candidate.current_environment.get("id", candidate.current_environment.get("archetype_id", ""))).strip_edges()
	if environment_id.is_empty():
		return false
	if not candidate.has_world_map():
		return true
	var current_node_id := candidate.current_world_node_id()
	return not current_node_id.is_empty() and not FoundationMain.WorldMapScript.neighbor_ids(candidate.world_map, current_node_id).is_empty()


func queue_room_publication_check() -> void:
	room_publication_generation += 1
	app.room_recovery_generation = 0
	room_recovery_identity = ""
	if is_instance_valid(room_recovery_map_button):
		room_recovery_map_button.hide()


func _room_publication_identity() -> String:
	if app.run_state == null:
		return ""
	var environment := app.run_state.current_environment
	return "%s|%s|%s|%s" % [
		app.run_state.seed_text,
		app.run_state.current_world_node_id(),
		str(environment.get("id", "")),
		str(environment.get("current_layer_id", "")),
	]


func room_recovery_active_for_current_room() -> bool:
	return app.run_state != null and app.room_recovery_generation > 0 \
		and app.room_recovery_generation == room_publication_generation \
		and room_recovery_identity == _room_publication_identity()


func room_publication_save_blocked() -> bool:
	if app.run_state == null or app.run_state.is_terminal() or app._is_meta_session() \
			or app.dev_game_test_mode or app.dev_environment_test_mode or app._is_environment_test_session():
		return false
	return room_publication_generation > room_publication_checked_generation \
		or room_recovery_active_for_current_room()


func travel_destination_preparation_matches_room() -> bool:
	return not app.travel_destination_preparation.is_empty() and app.run_state != null \
		and app.run_state == app.travel_destination_preparation.get("run") \
		and is_same(app.run_state.current_environment, app.travel_destination_preparation.get("environment")) \
		and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] and app.current_game == null


func travel_destination_preparation_is_current() -> bool:
	if not travel_destination_preparation_matches_room():
		return false
	if app.travel_presentation_active:
		return app.travel_presentation_journey_id == str(app.travel_destination_preparation.get("journey_id", ""))
	return app.travel_transition_active and bool(app.travel_destination_preparation.get("local_transition", false))


func check_published_room_once() -> void:
	if travel_destination_preparation_is_current() and not bool(app.travel_destination_preparation.get("ready", false)):
		return
	if room_publication_generation <= room_publication_checked_generation:
		return
	if app.run_state == null or app.run_state.is_terminal() or app._is_meta_session() \
			or app.dev_game_test_mode or app.dev_environment_test_mode or app._is_environment_test_session():
		room_publication_checked_generation = room_publication_generation
		return
	if app.current_screen not in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] \
			or app.current_game != null or app.travel_transition_active or app.game_exit_settle_active:
		return
	if app.run_state.current_environment.is_empty():
		room_publication_checked_generation = room_publication_generation
		return
	var active_count := 0
	var scene_objects: Array = app.environment_canvas.foundation_scene_objects if app.environment_canvas != null and app.environment_canvas.uses_foundation_snapshot else []
	for value in scene_objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data: Dictionary = value
		if not bool(object_data.get("interactive", false)) or bool(object_data.get("decorative", false)) \
				or bool(object_data.get("disabled", false)):
			continue
		var object_id := str(object_data.get("id", "")).strip_edges()
		if object_id.is_empty():
			continue
		active_count += 1
	room_publication_checked_generation = room_publication_generation
	if active_count > 0:
		return
	app.room_recovery_generation = room_publication_generation
	room_recovery_identity = _room_publication_identity()
	app.save_status_message = "Room unavailable; existing save retained."
	app.call_deferred("_present_room_recovery", app.room_recovery_generation)


func room_recovery_map_has_route() -> bool:
	if app.run_state == null or not app.run_state.has_world_map():
		return false
	for value in app._travel_choice_view_list():
		if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("enabled", false)):
			return true
	return false


func present_room_recovery(expected_generation: int) -> void:
	if expected_generation != app.room_recovery_generation or not room_recovery_active_for_current_room():
		return
	if not app.input_policy.blocking_modal_message().is_empty():
		return
	if room_recovery_map_has_route() and app.open_world_map(true, true):
		app._show_message("This room could not be displayed. Your saved run was kept; choose a safe destination on the map.")
		return
	return_to_preserved_save_menu("This room and its routes could not be displayed. Your existing save, if any, was not replaced.")


func return_to_preserved_save_menu(message: String) -> void:
	app.autosaves.discard_queued_save(false)
	app.scene_overlays.clear_input_guard_modal_state()
	app.run_state = null
	app._set_current_screen(FoundationMain.SCREEN_START)
	app._refresh()
	app._show_message(message)


func refresh_room_recovery_map_control() -> void:
	var needed := room_recovery_active_for_current_room() \
		and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] \
		and not app.input_policy.world_map_overlay_is_visible()
	if not needed:
		if is_instance_valid(room_recovery_map_button):
			room_recovery_map_button.hide()
		return
	if not is_instance_valid(room_recovery_map_button):
		room_recovery_map_button = app._button("Room unavailable - Open map", Callable(app, "_open_room_recovery_map"))
		room_recovery_map_button.name = "RoomRecoveryMap"
		room_recovery_map_button.z_index = 100
		app.run_screen.add_child(room_recovery_map_button)
		room_recovery_map_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		room_recovery_map_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		room_recovery_map_button.position.y = 120
	room_recovery_map_button.show()
	app.run_screen.move_child(room_recovery_map_button, -1)


func recover_unplayable_environment() -> bool:
	if environment_is_playable(app.run_state):
		return true
	if app.run_state == null:
		return false
	var failure: Dictionary = app.generator.environment_install_failure_snapshot() if app.generator != null and app.generator.has_method("environment_install_failure_snapshot") else {}
	var failed_scenario_id := str(failure.get("scenario_id", "")).strip_edges()
	var failed_target_id := str(failure.get("target_id", "")).strip_edges()
	if app.run_state.current_environment.is_empty() and not failed_scenario_id.is_empty() and not failed_target_id.is_empty() and suppress_failed_standard_scenario(failure):
		app.generator = RunGenerator.new(app.library)
		app.script_loader.publish_cached_game_module_scripts()
		app.generator.next_environment(app.run_state)
		if environment_is_playable(app.run_state):
			return true
	if not app.run_state.has_world_map():
		return false
	app.generator = RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts()
	var target_node_id := app.run_state.current_world_node_id()
	app.generator.next_environment(app.run_state, target_node_id, true)
	return environment_is_playable(app.run_state)


func suppress_failed_standard_scenario(failure: Dictionary, expected_target_id: String = "") -> bool:
	if app.run_state == null or app.run_state.is_tutorial_run() or str(app.run_state.challenge_config.get("mode", "standard")).strip_edges().to_lower() != "standard":
		return false
	var failed_scenario_id := str(failure.get("scenario_id", "")).strip_edges()
	var failed_target_id := str(failure.get("target_id", "")).strip_edges()
	if failed_scenario_id.is_empty() or failed_target_id.is_empty() or (not expected_target_id.is_empty() and failed_target_id != expected_target_id):
		return false
	var challenge := app.run_state.challenge_config.duplicate(true)
	var modifiers: Dictionary = challenge.get("modifiers", {}) if typeof(challenge.get("modifiers", {})) == TYPE_DICTIONARY else {}
	var pins: Dictionary = modifiers.get("scenario_pins", {}) if typeof(modifiers.get("scenario_pins", {})) == TYPE_DICTIONARY else {}
	if not bool(modifiers.get("scenario_pins_apply_mutations", true)) and str(pins.get(failed_target_id, "")) == failed_scenario_id:
		return false
	pins[failed_target_id] = failed_scenario_id
	modifiers["scenario_pins"] = pins
	modifiers["scenario_pins_apply_mutations"] = false
	challenge["modifiers"] = modifiers
	app.run_state.challenge_config = challenge
	return true


func current_room_catalog_owner() -> String:
	return "%d:%d" % [app.run_state.get_instance_id(), app.run_state.room_presentation_revision()] if app.run_state != null else ""


func install_room_catalog(records: Array) -> void:
	records = app.EnvironmentInteractionControllerScript.with_home_fixtures(app, records)
	app._room_catalog_publication = records
	app._room_catalog_owner = current_room_catalog_owner()
	app.interactable_object_catalog_cache = records
	app.interactable_object_catalog_cache_key = _interactable_object_cache_key()
	app.interactable_object_catalog_cache_valid = true
	app.interactable_object_view_cache_valid = false


func room_action_authority_available() -> bool:
	if app._is_meta_session():
		return true
	if app.run_state == null:
		return false
	var proof := app.run_state.validate_room_action_authority()
	if not bool(proof.get("ok", false)):
		app._show_message(FoundationMain.PlayerTextScript.support_message("Room object authority is invalid."))
		return false
	return true


func room_presentation_requires_scenario_finalization() -> bool:
	var delivery_node_id := str(app.run_state.current_environment.get("world_node_id", app.run_state.current_environment.get("archetype_id", "")))
	var delivery_mount_pending := (not bool(app.run_state.current_environment.get("scenario_semantic_ready", false)) \
			or bool(app.run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false))) \
			and not app.run_state.delivery_world_sequence_owner_for_presentation(delivery_node_id).is_empty()
	var scenario_rebuild_pending := app.run_state.scenario_sequence_present() and (
			not bool(app.run_state.current_environment.get("scenario_semantic_ready", false)) \
			or bool(app.run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)))
	return delivery_mount_pending or scenario_rebuild_pending


func prepare_room_presentation_sources(restored_scenario: Dictionary = {}) -> bool:
	return prepare_sources_in_steps.call(restored_scenario, Signal())


func prepare_sources_in_steps(restored_scenario: Dictionary, frame_boundary: Signal) -> bool:
	if app.run_state == null or app.library == null or app._is_meta_session():
		return false
	if not restored_scenario.is_empty() or room_presentation_requires_scenario_finalization():
		var finalized := restored_scenario
		if finalized.is_empty():
			finalized = app.run_state.scenario_finalize_installed_environment(app.library, FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_context", {})))
		if not bool(finalized.get("ok", false)):
			install_room_catalog([])
			var errors := FoundationMain.JsonCoerceScript._copy_array(finalized.get("errors", []))
			app._show_message(str(errors[0]) if not errors.is_empty() else "The delivery room could not be prepared safely.")
			return false
	elif app.run_state.room_presentation_revision() == 0 \
			or bool(app.run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)):
		app.EnvironmentInteractionControllerScript.compile_room_catalog_at_boundary(app)
		if not frame_boundary.is_null(): await frame_boundary
		await RunState.RoomMembership.publish_in_steps(app.run_state, frame_boundary)
	if not frame_boundary.is_null(): await frame_boundary
	var cycle_changed := refresh_venue_scenario_cycle_at_boundary()
	if _scenario_cycle_publication_failed:
		return false
	if cycle_changed:
		app.autosaves.save_run("Venue situation changed.")
	if not frame_boundary.is_null(): await frame_boundary
	var room_events := app.run_state.prepare_new_room_event_membership_for_publication(app.library)
	if not bool(room_events.get("ok", false)):
		install_room_catalog([])
		var event_errors := FoundationMain.JsonCoerceScript._copy_array(room_events.get("errors", []))
		app._show_message(str(event_errors[0]) if not event_errors.is_empty() else "The room's new event could not be prepared safely.")
		return false
	return true


func prepare_room_presentation_game_sources() -> bool:
	return prepare_games_in_steps.call(Signal())


func prepare_games_in_steps(frame_boundary: Signal) -> bool:
	for game_id in FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", [])):
		if not _prepare_room_presentation_game_source(str(game_id)):
			return false
		if not frame_boundary.is_null(): await frame_boundary
	return true


func _prepare_room_presentation_game_source(game_id: String) -> bool:
	var game := app._room_game_source_for_id(game_id)
	return game == null or accept_room_game_source_preparation(game.prepare_environment_presentation_boundary(app.run_state, app.run_state.current_environment))


func advance_arrival_game_source(game_id: String) -> Dictionary:
	var game := app._room_game_source_for_id(game_id)
	if game == null:
		return {"ok": true}
	if not game.has_method("begin_room_presentation_boundary"):
		return game.prepare_environment_presentation_boundary(app.run_state, app.run_state.current_environment)
	if app.travel_destination_preparation.has("game_source_preparation"):
		return game.call("advance_room_presentation_boundary", app.run_state, app.travel_destination_preparation["game_source_preparation"])
	return game.call("begin_room_presentation_boundary", app.run_state, app.run_state.current_environment)


func accept_room_game_source_preparation(prepared: Dictionary) -> bool:
	if not bool(prepared.get("ok", false)):
		install_room_catalog([])
		var errors := FoundationMain.JsonCoerceScript._copy_array(prepared.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "That room's game objects could not be prepared safely.")
		return false
	return true


func publish_room_presentation_catalog() -> void:
	publish_catalog_in_steps.call(Signal())


func publish_catalog_in_steps(frame_boundary: Signal) -> void:
	var inputs := {}
	while not app.EnvironmentInteractionControllerScript.advance_catalog_inputs(app, inputs):
		if not frame_boundary.is_null(): await frame_boundary
	if not frame_boundary.is_null(): await frame_boundary
	var records: Array = app.EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(
		app.EnvironmentInteractionControllerScript.finish_room_catalog_at_boundary(app, inputs)
	)
	install_room_catalog(records)
	if not frame_boundary.is_null(): await frame_boundary
	app.EnvironmentInteractionControllerScript.prepare_character_offers_at_boundary(app, records)


func advance_venue_refresh(drain := false) -> void:
	var started := Time.get_ticks_usec()
	while venue_refresh_active:
		venue_step.emit()
		if not drain and Time.get_ticks_usec() - started >= 6000:
			break


func refresh_venue_scenario_cycle_at_boundary() -> bool:
	return refresh_venue_in_steps.call(Signal())


func refresh_venue_in_steps(frame_boundary: Signal) -> bool:
	_scenario_cycle_publication_failed = false
	if app.run_state == null or app.library == null or app.generator == null or app._is_meta_session(): return false
	venue_refresh_active = not frame_boundary.is_null()
	var changed := await app.generator.refresh_venue_in_steps(app.run_state, frame_boundary)
	venue_refresh_active = false
	if not bool(changed.get("ok", false)):
		_scenario_cycle_publication_failed = true
		install_room_catalog([])
		var errors := FoundationMain.JsonCoerceScript._copy_array(changed.get("errors", []))
		app._show_message(str(errors[0]) if not errors.is_empty() else "The venue situation could not change safely.")
		return false
	if not bool(changed.get("changed", false)): return false
	app.interactable_object_catalog_cache_valid = false
	app.interactable_object_view_cache_valid = false
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	return true


func _crew_room_needs_recovery(records: Array) -> bool:
	if app.run_state == null or app.current_screen != FoundationMain.SCREEN_ENVIRONMENT or str(app.run_state.current_environment.get("archetype_id", "")) != "small_underground_casino" or str(app.run_state.current_environment.get("current_layer_id", "")) != "back_room":
		return false
	for record in records:
		if typeof(record) == TYPE_DICTIONARY and str(record.get("object_id", "")) == "environment_layer:casino" and str(record.get("presentation_mode", "room")) == "room" and bool(record.get("enabled", false)) and not bool(record.get("room_geometry_rejected", false)):
			return false
	return true


func refresh_crew_room_recovery_control() -> void:
	var needed := false
	if app.run_state != null and app.current_screen == FoundationMain.SCREEN_ENVIRONMENT and str(app.run_state.current_environment.get("archetype_id", "")) == "small_underground_casino" and str(app.run_state.current_environment.get("current_layer_id", "")) == "back_room":
		needed = _crew_room_needs_recovery(app._interactable_object_view_list())
	if not needed:
		if is_instance_valid(crew_room_recovery_button): crew_room_recovery_button.hide()
		return
	if not is_instance_valid(crew_room_recovery_button):
		crew_room_recovery_button = app._button("Room unavailable - Return to casino", recover_crew_room_exit)
		crew_room_recovery_button.name = "CrewRoomRecovery"
		crew_room_recovery_button.z_index = 100
		app.run_screen.add_child(crew_room_recovery_button)
		crew_room_recovery_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		crew_room_recovery_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		crew_room_recovery_button.position.y = 80
	crew_room_recovery_button.show()
	app.run_screen.move_child(crew_room_recovery_button, -1)


func recover_crew_room_exit() -> bool:
	if app.generator == null or not _crew_room_needs_recovery(app._interactable_object_view_list()) or app.scene_overlays.guard_player_input_route(true, "travel"):
		return false
	var result := app.generator.recover_punchline_back_room_exit(app.run_state)
	app._show_message(str(result.get("message", "The room could not be recovered; your run was kept intact.")))
	if bool(result.get("ok", false)):
		clear_interaction_focus()
		queue_room_publication_check()
		app.autosaves.save_run("Returned to casino; progress kept.")
	app._refresh()
	return bool(result.get("ok", false))


func render_foundation_snapshots(prepared_environment_snapshot: Dictionary = {}, prepared_game_snapshot: Variant = null, keep_room_view: bool = false) -> void:
	var terminal_report := app._is_failure_screen() or app._is_victory_screen()
	var game_visible := app._is_game_focus_mode() and not terminal_report
	var environment_visible := not terminal_report and (not game_visible or app.current_game.uses_room_focus())
	var game_snapshot: Dictionary = {}
	if game_visible:
		game_snapshot = prepared_game_snapshot if prepared_game_snapshot is Dictionary else app._game_view_snapshot(true)
	if app.environment_canvas != null:
		app.environment_canvas.focused_game_object = app.room_focus_stage.object_id if app.room_focus_stage != null and (game_visible or app.room_focus_stage.object_id == "sal_ticket_machine") else ""
	if keep_room_view and app.environment_canvas != null:
		var result: Dictionary = app.report_view.recent_result_snapshot()
		app.environment_canvas.apply_room_feedback(app.EnvironmentInteractionViewModelScript.room_feedback(
			app.run_state, result, app.report_view.outcome_object_id(result), app.report_view.outcome_message(result)))
	elif app.environment_canvas != null and environment_visible:
		if prepared_environment_snapshot.is_empty():
			render_environment_canvas_snapshot()
		else:
			_apply_environment_canvas_snapshot(prepared_environment_snapshot)
	if app.ticket_desk != null:
		app.ticket_desk.sync_entry()
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_game_module(app.current_game if game_visible else null)
		if game_visible:
			if app.next_game_surface_realtime_refresh_units <= 0 \
					and bool(game_snapshot.get("surface_realtime_state_refresh", false)):
				var entry_msec := int(game_snapshot.get("surface_time_msec", app._environment_simulation_time_msec()))
				var entry_patch := app.surface_clock.game_surface_realtime_entry_anchor_patch(entry_msec, game_snapshot)
				if not entry_patch.is_empty():
					for entry_key in entry_patch.keys():
						game_snapshot[entry_key] = entry_patch[entry_key]
					app.next_game_surface_realtime_refresh_units = entry_msec * FoundationMain.GAME_SURFACE_REALTIME_REFRESH_HZ + 1000
			app.game_surface_canvas.render_game_snapshot(game_snapshot)


func render_embedded_action_snapshot_patch() -> bool:
	if app.game_surface_canvas == null or app.current_game == null or app.run_state == null:
		return false
	var debug_timing: Dictionary = app.last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(app.last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	var current_state: Dictionary = app.game_surface_canvas.realtime_surface_state()
	var patch: Dictionary = app._with_presentation_reads(app.FoundationActionViewModelScript.embedded_action_view_patch.bind(app, current_state))
	if patch.is_empty():
		return false
	if debug_enabled:
		debug_timing["refresh_snapshot_model"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	var realtime_refresh_required := bool(patch.get("surface_action_realtime_refresh_required", true))
	var prospective_state := current_state.merged(patch, true) if realtime_refresh_required else {}
	var now_msec := app._environment_simulation_time_msec()
	var realtime_patch := app.surface_clock.game_surface_realtime_state_patch(now_msec, prospective_state) if realtime_refresh_required else {}
	# The view model builds a new patch for this action. Only its nested values are shared.
	patch.erase("surface_action_realtime_refresh_required")
	patch.merge(realtime_patch, true)
	if debug_enabled:
		debug_timing["refresh_snapshot_realtime"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	app.game_surface_canvas.set_game_module(app.current_game)
	app.game_surface_canvas.apply_surface_state_patch(patch)
	if debug_enabled:
		debug_timing["refresh_snapshot_canvas_apply"] = Time.get_ticks_usec() - debug_stage_started_usec
	if not realtime_patch.is_empty():
		app.next_game_surface_realtime_refresh_units = now_msec * FoundationMain.GAME_SURFACE_REALTIME_REFRESH_HZ + 1000
	return true


func hover_interactable_object(object_id: String) -> bool:
	if object_id.is_empty():
		app.hover_target_id = ""
		return true
	# Offers and focus flags decorate existing records without changing their IDs.
	for record in _interactable_object_catalog():
		if record is Dictionary and str(record.get("object_id", "")) == object_id:
			app.hover_target_id = object_id
			return true
	if object_id == "travel:leave" and not app.EnvironmentInteractionControllerScript.travel_leave_interactable_object(app).is_empty():
		app.hover_target_id = object_id
		return true
	return false


func focus_unlisted_exit() -> void:
	app.selected_object_id = "travel:leave"
	app.focus_target_id = "travel:leave"
	app.current_context_mode = FoundationMain.CONTEXT_MODE_TRAVEL


func focus_interactable_object(object_id: String, refresh_stale_canvas: bool = true) -> bool:
	if object_id.is_empty():
		clear_interaction_focus(true)
		return true
	var object_data := app._interactable_object(object_id)
	var focus_object_id := object_id
	if object_data.is_empty():
		object_data = app.EnvironmentInteractionControllerScript.interactable_object_hosting_action(app, object_id)
		focus_object_id = str(object_data.get("object_id", ""))
	if object_data.is_empty():
		return false
	return focus_interactable_object_with_data(focus_object_id, object_data, refresh_stale_canvas)


func focus_interactable_object_with_data(object_id: String, object_data: Dictionary, refresh_stale_canvas: bool = true) -> bool:
	if object_data.is_empty() or str(object_data.get("object_id", "")) != object_id:
		return false
	if app.scene_overlays.rourke_call_captures_room_input():
		return false
	app.selected_object_id = object_id
	app.focus_target_id = object_id
	app.current_context_mode = str(object_data.get("object_type", FoundationMain.CONTEXT_MODE_ROOM))
	app.camera_focus_rect = FoundationMain.JsonCoerceScript.rect_from_dict(object_data.get("focus_rect", {}))
	app.camera_focus_point = app.EnvironmentInteractionViewModelScript.vector2_from_dict(object_data.get("focus_point", {}), Vector2(0.5, 0.5))
	_refresh_focus(object_id, object_data, refresh_stale_canvas, true)
	acknowledge_interactable_object_focus(object_id)
	return true


func acknowledge_interactable_object_focus(object_id: String) -> void:
	app.coach_guidance.notify_player_action("focus:%s" % object_id)
	if app.coach_overlay != null and app.run_state != null and not app.run_state.is_tutorial_run():
		app.coach_guidance.defer_boundary_refresh()
	app.coach_guidance.sync_talk_dock_coach_avoid_rect()


func clear_interaction_focus(animate_camera_return: bool = false, refresh_presentation: bool = true) -> void:
	app.hover_target_id = ""
	app.focus_target_id = ""
	app.selected_object_id = ""
	app.camera_focus_rect = Rect2()
	app.camera_focus_point = Vector2(0.5, 0.5)
	app.current_context_mode = FoundationMain.CONTEXT_MODE_ROOM
	if refresh_presentation:
		_refresh_focus("", {}, true, not animate_camera_return)
		app.coach_guidance.sync_talk_dock_coach_avoid_rect()


func _refresh_focus(object_id: String, object_data: Dictionary, refresh_stale_canvas: bool, snap_to_target: bool) -> void:
	if app.environment_canvas != null:
		if refresh_stale_canvas and environment_canvas_snapshot_is_stale():
			render_environment_canvas_snapshot()
		app.environment_canvas.set_selected_object(object_id, snap_to_target)
		if app.run_state != null:
			app._refresh_world_header(object_data)
	if app.actions_list != null:
		app._schedule_action_panel_refresh(object_data)


func render_environment_canvas_snapshot() -> void:
	if app.environment_canvas != null and app._room_catalog_owner == current_room_catalog_owner():
		_apply_environment_canvas_snapshot(app._with_presentation_reads(app._environment_view_snapshot))


func _apply_environment_canvas_snapshot(snapshot: Dictionary) -> void:
	if app.environment_canvas == null:
		return
	app.environment_canvas.set_reserved_overlay_rect(app.coach_guidance.current_talk_dock_environment_reserved_rect())
	app.environment_canvas.render_owned_environment_snapshot(snapshot)
	var bracket: Dictionary = snapshot.get("pool_night", {})
	if bracket.get("phase") == "open" and not bracket.get("invited", false):
		app.call_deferred("_invite_to_pool_night", bracket.key)
	if not app.environment_canvas.focused_game_object.is_empty() and app.environment_canvas.selected_object_id != app.environment_canvas.focused_game_object:
		app.environment_canvas.set_selected_object(app.environment_canvas.focused_game_object, false)
	if travel_destination_preparation_matches_room():
		app.travel_destination_preparation["canvas_publications"] = int(app.travel_destination_preparation.get("canvas_publications", 0)) + 1
	if app.environment_canvas.environment_id == "punchline_back_room":
		app.environment_canvas.update_ticket_monitors(app.run_state)
	rendered_environment_snapshot_signature = environment_snapshot_signature()
	_rendered_room_signature = app.EnvironmentInteractionViewModelScript.room_signature(app.run_state)
	app.rendered_character_offer_presence_stamp = app._character_offer_visible_cache_stamp()


# The stake can also affect the Heat warning. Compare every freshly published
# interaction with the displayed list before updating just the cabinet.
func patch_slot_bet(bet: int) -> bool:
	var canvas := app.environment_canvas
	if canvas == null or canvas.developer_slot_placement_mode or not room_view_has_current_owner() \
			or environment_canvas_snapshot_is_stale() or app.run_state.is_tutorial_run():
		return false
	var revision: Variant = app.run_state.current_environment.get("environment_runtime_revision")
	if revision is not int:
		return false
	var id := "game:%s" % app.current_game_state_key
	var rows: Array = canvas.foundation_snapshot.get("interactable_objects", []).duplicate()
	for i in rows.size():
		if rows[i].get("object_id") != id:
			continue
		var row: Dictionary = rows[i].duplicate(true)
		var preview: Dictionary = row.get("visual_state", {}).get("slot_preview", {})
		if not preview.has("selected_bet"):
			return false
		preview.selected_bet = bet
		rows[i] = row
		if rows != interactable_object_views() or not canvas.apply_interactable_object_state_patch(id, row):
			return false
		canvas.apply_room_feedback({"environment_runtime_revision": revision})
		return true
	return false


func environment_canvas_snapshot_is_stale() -> bool:
	if app.environment_canvas == null or app.run_state == null:
		return false
	return rendered_environment_snapshot_signature != environment_snapshot_signature()


func room_view_has_current_owner() -> bool:
	return app.run_state != null and not app.run_state.is_terminal() and not _rendered_room_signature.is_empty() \
		and app._room_catalog_owner == current_room_catalog_owner()


## Whether the room behind an open table still shows the right people and things.
func room_view_is_current() -> bool:
	return room_view_has_current_owner() and _rendered_room_signature == app.EnvironmentInteractionViewModelScript.room_signature(app.run_state)


func environment_snapshot_signature() -> PackedByteArray:
	return app.EnvironmentInteractionViewModelScript.snapshot_signature(app.run_state)


func environment_view_snapshot() -> Dictionary:
	if app.run_state == null:
		return {}
	var actions := app._refresh_run_action_service()
	var recent_result: Dictionary = app.report_view.recent_result_snapshot()
	var archetype: Dictionary = app.FoundationTravelViewModelScript.current_environment_archetype(app)
	var world_map_visible := app.world_map_overlay != null and app.world_map_overlay.visible
	var open_status := app._environment_open_status(archetype)
	var snapshot: Dictionary = app.EnvironmentInteractionViewModelScript.environment_snapshot(app.run_state, {
		"recent_result": recent_result,
		"drunk_effect_mode": app.ui_style.drunk_effect_mode(),
		"reduce_motion": app._reduce_motion_enabled(),
		"high_contrast": app._high_contrast_enabled(),
		"accessibility": app.ui_style.current_accessibility_snapshot(),
		"travel_choices": app._travel_choice_view_list(),
		"selected_travel_target_id": app.selected_travel_target_id,
		"selected_travel_label": app.selected_travel_label,
		"venue_open_status": open_status,
		"venue_open_status_text": EnvironmentHours.travel_status_text(open_status),
		"world_map_overlay_visible": world_map_visible,
		"world_map": app.FoundationTravelViewModelScript.world_map_snapshot(app) if world_map_visible else {},
		"event_options": app._eligible_event_option_view_list(),
		"selected_event_id": app.selected_event_id,
		"selected_event_choice_id": app.selected_event_choice_id,
		"selected_event_label": app.selected_event_label,
		"selected_event_choice_label": app.selected_event_choice_label,
		"item_offers": actions.item_offer_view_list(app.selected_item_offer_id),
		"inventory_items": actions.inventory_item_view_list(),
		"shopkeeper_available": actions.shopkeeper_available(),
		"selected_item_offer_id": app.selected_item_offer_id,
		"selected_item_offer_label": app.selected_item_offer_label,
		"selected_item_offer_price": app.selected_item_offer_price,
		"last_item_result": app.last_item_result,
		"service_options": actions.room_hook_view_list("service", app.selected_service_hook_id),
		"lender_options": actions.room_hook_view_list("lender", app.selected_lender_hook_id),
		"selected_service_hook_id": app.selected_service_hook_id,
		"selected_service_hook_label": app.selected_service_hook_label,
		"selected_lender_hook_id": app.selected_lender_hook_id,
		"selected_lender_hook_label": app.selected_lender_hook_label,
		"last_hook_result": app.last_hook_result,
		"interactable_objects": app._interactable_object_view_list(),
		"outcome_object_id": app.report_view.outcome_object_id(recent_result),
		"outcome_message": app.report_view.outcome_message(recent_result),
	})
	snapshot["scenario_presentation"] = ScenarioEngine.active_presentation(app.run_state.current_environment)
	snapshot["pool_night"] = FoundationMain.BarPoolNight.table_view(app.run_state)
	snapshot["scenario_layout_audit"] = FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_audit", {}))
	snapshot["scenario_layout_authority_digest"] = str(app.run_state.current_environment.get("scenario_layout_authority_digest", ""))
	if app.user_settings != null and bool(app.user_settings.developer_slot_placement_mode):
		snapshot["developer_placement_progress"] = app.room_workshop.developer_placement_progress_snapshot(
			app.run_state.current_environment
		)
	return snapshot


func build_interactable_object_view_list() -> Array:
	return interactable_object_views().duplicate(true)


# Borrowed for immediate reads. Use the snapshot above to retain or edit rows.
func interactable_object_views() -> Array:
	var catalog := _interactable_object_catalog()
	var view_key := "%s|%s|%s|%s|%d" % [app.interactable_object_catalog_cache_key, app.hover_target_id, app.focus_target_id, app.selected_object_id, FoundationMain.CharacterOfferModelScript.interaction_cache_stamp(app.run_state)]
	if app.interactable_object_view_cache_valid and app.interactable_object_view_cache_key == view_key:
		return app.interactable_object_view_cache
	app.interactable_object_view_cache = []
	var offer_records: Array = app.EnvironmentInteractionControllerScript._attach_character_offers(app, catalog)
	for object_value in offer_records:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := (object_value as Dictionary).duplicate(false)
		var object_id := str(object_data.get("object_id", ""))
		object_data["hovered"] = object_id == app.hover_target_id
		object_data["focused"] = object_id == app.focus_target_id
		object_data["selected"] = object_id == app.selected_object_id
		app.interactable_object_view_cache.append(object_data)
	app.interactable_object_view_cache_valid = true
	app.interactable_object_view_cache_key = view_key
	return app.interactable_object_view_cache


func _interactable_object_catalog() -> Array:
	var catalog_key := _interactable_object_cache_key()
	if not app.interactable_object_catalog_cache_valid or app.interactable_object_catalog_cache_key != catalog_key:
		app.interactable_object_catalog_cache = app.EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(
			app.EnvironmentInteractionControllerScript.interactable_object_view_list(app)
		)
		app.interactable_object_catalog_cache_valid = true
		app.interactable_object_catalog_cache_key = catalog_key
		app.interactable_object_view_cache_valid = false
	return app.interactable_object_catalog_cache


func _interactable_object_cache_key() -> String:
	if app.run_state == null:
		return "no-run"
	return "%d|%s|%s|%s|%s|%s" % [
		app.run_state.get_instance_id(),
		str(app.run_state.room_presentation_revision()),
		JSON.stringify([app.run_state.delivery_physical_interactions(), app.run_state.delivery_arrival_interaction()]),
		app.selected_event_id,
		app.selected_event_choice_id,
		app.selected_item_offer_id,
	]


func environment_game_fixture_object_states(game_id: String) -> Dictionary:
	var result: Dictionary = {}
	var game := app._room_game_source_for_id(game_id)
	if game == null or app.run_state == null:
		return result
	if not game.has_method("environment_object_state_for_state_key"):
		return result
	var counts: Variant = environment_layout_view().get("game_fixture_counts")
	var fixture_count := maxi(1, int(counts.get(game_id, 1))) if counts is Dictionary else 1
	if fixture_count == 1 and game_id != "slot":
		# Single cabinet previews already come from environment_game_object_state.
		return result
	for fixture_index in range(fixture_count):
		var state_key := game_id if fixture_index == 0 else "%s:%d" % [game_id, fixture_index + 1]
		var object_id := "game:%s" % state_key
		var state_value: Variant = game.call("environment_object_state_for_state_key", app.run_state, app.run_state.current_environment, state_key)
		if typeof(state_value) == TYPE_DICTIONARY:
			result[object_id] = (state_value as Dictionary).duplicate(true)
	return result


func game_state_key_from_object_id(object_id: String, game_id: String) -> String:
	if object_id.begins_with("game:"):
		var key := object_id.substr("game:".length()).strip_edges()
		if not key.is_empty():
			return key
	return game_id


func conclusion_animation_source_rect(object_id: String = "") -> Rect2:
	if not object_id.strip_edges().is_empty():
		var normalized_object_rect := _generated_object_interaction_rect(object_id)
		if normalized_object_rect.size.x > 0.0 and normalized_object_rect.size.y > 0.0 and app.environment_canvas != null:
			var canvas_rect := app.environment_canvas.get_global_rect()
			return Rect2(
				canvas_rect.position + normalized_object_rect.position * canvas_rect.size,
				normalized_object_rect.size * canvas_rect.size
			)
	if app.environment_result_panel != null and app.environment_result_panel.visible:
		return app.environment_result_panel.get_global_rect()
	return Rect2()


func _generated_object_interaction_rect(object_id: String) -> Rect2:
	var layout := environment_layout_view()
	var object_rects: Variant = layout.get("object_rects", {})
	return FoundationMain.JsonCoerceScript.rect_from_dict((object_rects as Dictionary).get(object_id, {})) if typeof(object_rects) == TYPE_DICTIONARY and (object_rects as Dictionary).has(object_id) else Rect2()


func environment_layout_view() -> Dictionary:
	if app.run_state == null:
		return {}
	var room := app.run_state.current_environment
	var archetype_id := str(room.get("archetype_id", ""))
	var serialized: Variant = room.get("layout", {})
	if serialized is Dictionary and not serialized.is_empty():
		if archetype_id != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
			return serialized
		var saved_item_spots: Variant = serialized.get("item_spots", [])
		if saved_item_spots is Array and not saved_item_spots.is_empty():
			return serialized

	var archetype_layout: Variant = app._environment_archetype(archetype_id).get("layout", {})
	if serialized is Dictionary and not serialized.is_empty():
		if archetype_layout is Dictionary:
			var compatible: Dictionary = serialized.duplicate(false)
			compatible["item_spots"] = FoundationMain.JsonCoerceScript._copy_array(archetype_layout.get("item_spots", []))
			return compatible
		return serialized
	return archetype_layout.duplicate(true) if archetype_layout is Dictionary else {}
