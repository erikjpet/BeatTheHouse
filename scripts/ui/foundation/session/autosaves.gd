extends RefCounted

const AUTOSAVE_INTERACTION_DEBOUNCE_MSEC := 250
const AUTOSAVE_GAME_INTERACTION_DEBOUNCE_MSEC := 400
const AUTOSAVE_MAX_DEFER_MSEC := 1500
const WEB_BLACKJACK_AUTOSAVE_PRESENTATION_WAIT_FRAMES := 2
const ENVIRONMENT_RUNTIME_AUTOSAVE_DEBOUNCE_MSEC := 4000
const ENVIRONMENT_RUNTIME_AUTOSAVE_MAX_DEFER_MSEC := 6000
const AUTOSAVE_RETRY_BASE_MSEC := 1000
const AUTOSAVE_RETRY_MAX_MSEC := 30000
const AUTOSAVE_TRANSIENT_RETRY_LIMIT := 5

var app: FoundationMain
var _status_text := "Autosaved."
var _after_frame := -1
var _not_before_msec := 0
var _first_queued_msec := 0
var _inflight_generation := 0
var _failure_generation := 0
var _failure_count := 0
var _last_error: Error = OK
var _web_blackjack_autosave_waited_frames := 0
var _web_motion_deadline := 0
var autosave_warning_active := false
var autosave_blocked_notice_shown := false


func _init(scene: FoundationMain) -> void:
	app = scene


func capture_pending() -> Dictionary:
	return {
		"queued": app.pending_autosave,
		"status": _status_text,
		"after_frame": _after_frame,
		"not_before": _not_before_msec,
		"first_queued": _first_queued_msec,
		"dirty": app.autosave_dirty_generation,
		"inflight": _inflight_generation,
		"completed": app.autosave_completed_generation,
		"message": app.save_status_message,
		"manual_error": app._manual_save_error,
		"failed": _failure_generation,
		"failure_count": _failure_count,
		"last_error": _last_error,
		"error_code": app.autosave_last_error_code,
		"blocked": app.autosave_retry_blocked,
	}


func restore_pending(state: Dictionary) -> void:
	if state.is_empty():
		return
	app.pending_autosave = state.queued
	_status_text = state.status
	_after_frame = state.after_frame
	_not_before_msec = state.not_before
	_first_queued_msec = state.first_queued
	app.autosave_dirty_generation = state.dirty
	_inflight_generation = state.inflight
	app.autosave_completed_generation = state.completed
	app.save_status_message = state.message
	app._manual_save_error = state.manual_error
	_failure_generation = state.failed
	_failure_count = state.failure_count
	_last_error = state.last_error
	app.autosave_last_error_code = state.error_code
	app.autosave_retry_blocked = state.blocked


func pause_queued_save() -> void:
	app.pending_autosave = false
	_after_frame = -1


func discard_queued_save(reset_status: bool = true) -> void:
	pause_queued_save()
	if reset_status:
		_status_text = "Autosaved."
	_clear_debounce()


func _clear_debounce() -> void:
	_not_before_msec = 0
	_first_queued_msec = 0


func _complete_write(generation: int) -> void:
	app.autosave_completed_generation = maxi(app.autosave_completed_generation, generation)
	_inflight_generation = 0
	app.autosave_loadable_available = true
	clear_autosave_failure_state()


func save_status_text() -> String:
	if app._is_meta_session():
		return ""
	if app.run_state != null:
		return app.FoundationHudViewModelScript.hud_save_text(
			app.autosave_loadable_available,
			app.save_status_message,
			Callable(app, "_player_facing_text"),
			autosave_save_failed()
		)
	return "Saved run available" if app._has_foundation_save() else "No saved run"


func _refresh_save_status(warning_cleared: bool = false) -> void:
	if app.save_status_label != null:
		app.save_status_label.text = save_status_text()
	if warning_cleared:
		_publish_autosave_warning_hud()


func clear_tutorial_resume_slot() -> bool:
	if app._crt_practice_active():
		return true
	return clear_resume_slot("Could not clear the tutorial Resume Slot.")


func clear_resume_slot(error_message: String) -> bool:
	if app.save_service == null:
		return true
	var clear_error := app.save_service.clear_run(app.autosave_slot_id)
	if clear_error != OK:
		app._show_message(error_message)
		return false
	app.autosave_loadable_available = false
	app.pending_autosave = false
	return true


func save_terminal_resume_checkpoint() -> bool:
	if app.run_state == null or not app.run_state.is_terminal():
		return false
	if app.collection_drop_service != null and app.collection_drop_service.terminal_special_outcome_pending(app.run_state):
		return false
	if app.run_state.is_tutorial_run() or app.dev_game_test_mode or app._is_meta_session():
		return true
	if bool(app.run_state.narrative_flags.get(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG, false)):
		return true
	app.run_state.narrative_flags[FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG] = true
	if _terminal_checkpoint_uses_web_phases():
		queue_save("Completed run saved.", 1, 0, 0)
		return true
	mark_autosave_dirty()
	if write_foundation_run_save("Completed run saved.", true):
		return true
	app.run_state.narrative_flags.erase(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG)
	return false


func _terminal_checkpoint_uses_web_phases() -> bool:
	if app.run_state == null or not OS.has_feature("web") or not OS.has_feature("nothreads"):
		return false
	for game_id in app.run_state.current_environment.get("game_ids", []):
		var game := app._game_module_for_id(str(game_id))
		if game != null and game.terminal_checkpoint_uses_web_phases(app.run_state.current_environment):
			return true
	return false


func save_run(status_text: String = "Autosaved.", force: bool = false) -> bool:
	var readiness := prepare_run_save_request(status_text, force)
	if readiness != OK:
		return readiness == ERR_BUSY and not force
	if not force:
		queue_save(status_text, 1)
		return true
	mark_autosave_dirty()
	return write_foundation_run_save(status_text, true)


func prepare_run_save_request(status_text: String, force: bool) -> Error:
	if app._crt_practice_active():
		return ERR_UNAVAILABLE
	if app.run_state == null:
		return ERR_UNAVAILABLE
	if app.run_state.is_terminal() and not app.run_ending.settle_terminal_meta_outcome(app.run_state):
		return ERR_UNAVAILABLE
	if app._is_meta_session():
		return ERR_UNAVAILABLE
	if app.dev_game_test_mode:
		app.save_status_message = "Practice sessions are not autosaved."
		return ERR_UNAVAILABLE
	if app.current_game != null and not app.current_game.foundation_save_ready(app.run_state, app.run_state.current_environment):
		mark_autosave_dirty()
		app.save_status_message = FoundationMain.PlayerTextScript.support_message("Save waits for the live machine to settle.") if force else status_text
		return ERR_BUSY
	prepare_foundation_run_save()
	if app.run_state.is_terminal() and not app.run_ending.settle_terminal_meta_outcome(app.run_state):
		return ERR_UNAVAILABLE
	return OK


func prepare_foundation_run_save() -> void:
	if app.current_game != null and app.run_state != null and not app.run_state.current_environment.is_empty():
		var checkpoint_ui_state: Dictionary = {}
		if app.current_game.checkpoint_surface_ui_state_for_save_requires_ui_state():
			checkpoint_ui_state = app._current_game_surface_ui_state()
		app.current_game.checkpoint_surface_ui_state_for_save(checkpoint_ui_state, app.run_state, app.run_state.current_environment)
	if app.run_state != null:
		app.run_state.surface_clock_checkpoint_msec = maxi(app.run_state.surface_clock_checkpoint_msec, app._current_game_surface_input_time_msec())
	app.run_ending.evaluate_run_terminal_state()
	if app.procedural_music_player != null:
		app.run_state.remember_music_tempo_state(app.procedural_music_player.adaptive_tempo_save_state())
		app.run_state.remember_music_choreography_state(app.procedural_music_player.music_choreography_save_state())


func _room_save_blocked(report: bool) -> bool:
	if not app.room_catalog.room_publication_save_blocked():
		return false
	if report:
		app.save_status_message = FoundationMain.PlayerTextScript.support_message("Room check pending; existing save retained.")
	return true


func write_foundation_run_save(status_text: String = "Autosaved.", synchronous: bool = false) -> bool:
	if app._crt_practice_active():
		return false
	if app.run_state == null:
		return false
	if app.save_service == null:
		app.save_status_message = "Autosave unavailable."
		return false
	if _room_save_blocked(synchronous):
		return false
	if synchronous and app.save_service.async_save_in_flight():
		var pending_error := app.save_service.wait_for_async_save()
		if pending_error != OK:
			app.save_service.last_async_failure_outcome = app.save_service.last_save_outcome.duplicate(true)
			app.save_service.last_async_failure_outcome["drained_for"] = "foundation_explicit_save"
			record_autosave_failure(pending_error, "async_wait_failed", _inflight_generation)
			_inflight_generation = 0
	var requested_generation := app.autosave_dirty_generation
	var error := app.save_service.save_run(app.run_state, app.autosave_slot_id) if synchronous else app.save_service.begin_save_run(app.run_state, app.autosave_slot_id)
	if error == OK:
		var warning_cleared := synchronous and autosave_warning_active
		if synchronous:
			_complete_write(requested_generation)
		else:
			_inflight_generation = requested_generation
		app.pending_autosave = app.autosave_dirty_generation > requested_generation
		_status_text = "Autosaved."
		_after_frame = Engine.get_process_frames() + 1 if app.pending_autosave else -1
		if not app.pending_autosave:
			_clear_debounce()
		app.save_status_message = status_text if synchronous else "Autosave writing."
		_refresh_save_status(warning_cleared)
		if app.current_screen == FoundationMain.SCREEN_START:
			app.run_configuration.refresh_start_screen()
		return true
	if error == ERR_BUSY:
		record_autosave_failure(error, "save_service_busy", requested_generation)
		return not synchronous
	record_autosave_failure(error, "save_start_failed", requested_generation)
	return false


# A Web save already in progress uses the same thread as the cabinet
# and map. Keep the next chunk out of a short gesture or reel transition.
# Long gestures still make progress. Explicit saves drain independently.
func _defer_web_background_write() -> bool:
	if not OS.has_feature("web") or not OS.has_feature("nothreads"):
		return false
	var moving := _game_surface_autosave_blocked()
	if app.current_screen == FoundationMain.SCREEN_TRAVEL and is_instance_valid(app.world_map_nodes_layer):
		var map := app.world_map_nodes_layer
		moving = map.has_method("navigation_drag_in_progress") and map.call("navigation_drag_in_progress")
	if not moving:
		_web_motion_deadline = 0
		return false
	var now := Time.get_ticks_msec()
	if _web_motion_deadline == 0:
		_web_motion_deadline = now + AUTOSAVE_MAX_DEFER_MSEC
	return now < _web_motion_deadline


func flush_if_ready() -> void:
	if app._crt_practice_active():
		return
	if app._desktop_manual_save_generation > 0:
		_advance_desktop_manual_save()
		return
	if app._web_manual_save_pending or app._web_manual_save_reconciling:
		return
	if defer_web_blackjack_autosave_for_presentation(Engine.get_process_frames()) or _defer_web_background_write():
		return
	poll_async_foundation_save()
	if not app.pending_autosave:
		return
	if _room_save_blocked(false):
		return
	if app.autosave_retry_blocked:
		return
	if _after_frame >= 0 and Engine.get_process_frames() < _after_frame:
		return
	if _game_surface_autosave_blocked():
		return
	if _not_before_msec > 0 and Time.get_ticks_msec() < _not_before_msec:
		return
	write_foundation_run_save(_status_text)


func note_web_blackjack_presentation_work() -> void:
	if OS.has_feature("web") and OS.has_feature("nothreads") \
			and app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null and app.current_game.get_id() == "blackjack":
		app._web_blackjack_presentation_work_frame = Engine.get_process_frames()


func defer_web_blackjack_autosave_for_presentation(frame: int) -> bool:
	if app._web_blackjack_presentation_work_frame < 0 \
			or frame > app._web_blackjack_presentation_work_frame + 1 \
			or _web_blackjack_autosave_waited_frames >= WEB_BLACKJACK_AUTOSAVE_PRESENTATION_WAIT_FRAMES:
		_web_blackjack_autosave_waited_frames = 0
		return false
	_web_blackjack_autosave_waited_frames += 1
	return true


func poll_async_foundation_save() -> void:
	if app._crt_practice_active():
		return
	if app.save_service == null or not app.save_service.async_save_in_flight():
		return
	var result := app.save_service.poll_async_save()
	if not bool(result.get("completed", false)):
		return
	var warning_cleared := false
	if int(result.get("error", FAILED)) == OK:
		warning_cleared = autosave_warning_active
		_complete_write(_inflight_generation)
		app.pending_autosave = app.autosave_dirty_generation > app.autosave_completed_generation
		if app.pending_autosave:
			_after_frame = Engine.get_process_frames() + 1
		else:
			app.save_status_message = "Autosaved."
			_clear_debounce()
	else:
		var failed_generation := _inflight_generation
		var result_error: Error = int(result.get("error", FAILED))
		_inflight_generation = 0
		if failed_generation == app.autosave_dirty_generation and _terminal_checkpoint_uses_web_phases():
			app.run_state.narrative_flags.erase(FoundationMain.TERMINAL_RESUME_CHECKPOINT_FLAG)
		record_autosave_failure(
			result_error,
			str(result.get("error_code", "async_save_failed")),
			failed_generation
		)
	_refresh_save_status(warning_cleared)


func advance_practice_save() -> Error:
	var generation := _inflight_generation
	poll_async_foundation_save()
	if app.save_service != null and app.save_service.async_save_in_flight():
		return ERR_BUSY
	if generation == app.autosave_dirty_generation and generation > app.autosave_completed_generation:
		return FAILED
	if app.pending_autosave and (not write_foundation_run_save(_status_text) or not app.save_service.async_save_in_flight()):
		return FAILED
	return OK


func finish_save_before_practice(ordinary_run: bool, save_waiting: bool) -> Error:
	poll_async_foundation_save()
	if app.save_service != null and app.save_service.async_save_in_flight():
		var generation := _inflight_generation
		var error := app.save_service.wait_for_async_save()
		if app.save_service.async_save_in_flight():
			return ERR_BUSY
		if error == OK:
			_complete_write(generation)
			app.pending_autosave = app.autosave_dirty_generation > app.autosave_completed_generation
		else:
			_inflight_generation = 0
			record_autosave_failure(error, "console_entry_save_failed", generation)
	if not ordinary_run:
		return OK
	if app.pending_autosave and not write_foundation_run_save(_status_text, true):
		return FAILED
	if save_waiting and OS.has_feature("web"):
		if app._web_save_durability_bridge == null:
			app._web_save_durability_bridge = FoundationMain.WebSaveDurabilityBridgeScript.new()
		if not app._web_save_durability_bridge.request_lifecycle_sync():
			record_autosave_failure(ERR_UNAVAILABLE, "console_entry_browser_sync_failed", app.autosave_dirty_generation)
			return FAILED
	return OK


func queue_environment_runtime_autosave() -> void:
	queue_save(
		"Autosaved.",
		1,
		ENVIRONMENT_RUNTIME_AUTOSAVE_DEBOUNCE_MSEC,
		ENVIRONMENT_RUNTIME_AUTOSAVE_MAX_DEFER_MSEC
	)


func queue_save(status_text: String, defer_frames: int, debounce_override_msec: int = -1, max_defer_override_msec: int = -1) -> void:
	if app._crt_practice_active() or app._is_meta_session():
		return
	var now_msec := Time.get_ticks_msec()
	if not app.pending_autosave or _first_queued_msec <= 0:
		_first_queued_msec = now_msec
	mark_autosave_dirty()
	app.pending_autosave = true
	_status_text = status_text
	_after_frame = maxi(_after_frame, Engine.get_process_frames() + maxi(0, defer_frames))
	var debounce_msec := debounce_override_msec
	if debounce_msec < 0:
		debounce_msec = AUTOSAVE_GAME_INTERACTION_DEBOUNCE_MSEC if app.current_screen == FoundationMain.SCREEN_GAME else AUTOSAVE_INTERACTION_DEBOUNCE_MSEC
	var max_defer_msec := max_defer_override_msec if max_defer_override_msec >= 0 else AUTOSAVE_MAX_DEFER_MSEC
	var max_deadline_msec := _first_queued_msec + max_defer_msec
	_not_before_msec = mini(now_msec + debounce_msec, max_deadline_msec)
	app.save_status_message = "Autosave pending."
	_refresh_save_status()


func mark_autosave_dirty() -> void:
	app.autosave_dirty_generation += 1
	if app.autosave_dirty_generation > _failure_generation:
		clear_autosave_failure_state(false)


func record_autosave_failure(error: Error, error_code: String, failed_generation: int) -> void:
	var warning_was_active := autosave_warning_active
	autosave_warning_active = true
	var generation := maxi(0, failed_generation)
	if generation <= 0:
		generation = app.autosave_dirty_generation
	if generation != _failure_generation:
		_failure_count = 0
	_failure_generation = generation
	_failure_count += 1
	_last_error = error
	app.autosave_last_error_code = error_code
	app.pending_autosave = true
	var transient := _autosave_error_is_transient(error)
	var newer_dirty_generation := app.autosave_dirty_generation > generation
	if transient and _failure_count <= AUTOSAVE_TRANSIENT_RETRY_LIMIT:
		var delay_msec := _autosave_retry_delay_msec(_failure_count)
		app.autosave_retry_blocked = false
		_after_frame = Engine.get_process_frames() + 1
		_not_before_msec = Time.get_ticks_msec() + delay_msec
		app.save_status_message = "Autosave retry scheduled in %.1f seconds." % (float(delay_msec) / 1000.0)
	elif newer_dirty_generation:
		app.autosave_retry_blocked = false
		_after_frame = Engine.get_process_frames() + 1
		app.save_status_message = "Earlier autosave failed. Newer changes remain queued."
	else:
		app.autosave_retry_blocked = true
		_after_frame = -1
		_not_before_msec = 0
		app.save_status_message = "Autosave failed. Retry from Run Menu or after another action."

	if app.autosave_retry_blocked and not autosave_blocked_notice_shown:
		autosave_blocked_notice_shown = true
		var notice_text := "Not saving - open Run Menu to retry."
		app._show_message(notice_text)
		if app.structured_hud != null:
			app.structured_hud.show_save_warning_notice(notice_text)
	if not warning_was_active:
		_publish_autosave_warning_hud()


func autosave_save_failed() -> bool:
	return autosave_warning_active or app.autosave_retry_blocked or _last_error != OK


func _publish_autosave_warning_hud() -> void:
	if app.structured_hud == null or app.run_state == null:
		return
	app.structured_hud.render_save_status(
		app.FoundationHudViewModelScript.save_status_icon(autosave_save_failed(), save_status_text()),
		autosave_save_failed()
	)


func _autosave_error_is_transient(error: Error) -> bool:
	return error == ERR_BUSY or error == ERR_TIMEOUT


func _autosave_retry_delay_msec(failure_count: int) -> int:
	var exponent := mini(maxi(0, failure_count - 1), 20)
	return mini(AUTOSAVE_RETRY_BASE_MSEC * (1 << exponent), AUTOSAVE_RETRY_MAX_MSEC)


func clear_autosave_failure_state(clear_warning: bool = true) -> void:
	if clear_warning:
		autosave_warning_active = false
		autosave_blocked_notice_shown = false
		if app.structured_hud != null:
			app.structured_hud.hide_save_warning_notice()
	_failure_generation = 0
	_failure_count = 0
	_last_error = OK
	app.autosave_last_error_code = ""
	app.autosave_retry_blocked = false


func _game_surface_autosave_blocked() -> bool:
	return app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null \
		and not app._run_menu_is_visible() and app.game_surface_canvas != null \
		and app.game_surface_canvas.surface_transition_animation_active()


func _advance_desktop_manual_save() -> void:
	if Engine.get_process_frames() < app._desktop_manual_save_after_frame:
		return
	var error := advance_explicit_save_write(app._desktop_manual_save_generation)
	if error != ERR_BUSY:
		_finish_desktop_manual_save(error == OK)


func advance_explicit_save_write(generation: int) -> Error:
	poll_async_foundation_save()
	if app.autosave_completed_generation >= generation:
		return OK
	if _failure_generation >= generation:
		return FAILED
	if app.save_service != null and app.save_service.async_save_in_flight():
		return ERR_BUSY
	if _room_save_blocked(true):
		return ERR_UNAVAILABLE
	return ERR_BUSY if write_foundation_run_save() else FAILED


func _finish_desktop_manual_save(saved: bool) -> void:
	app._desktop_manual_save_generation = 0
	app._desktop_manual_save_after_frame = 0
	if saved:
		app.save_status_message = "Saved to Resume Slot."
		app.scene_overlays.clear_input_guard_modal_state()
		app._refresh()
	else:
		show_manual_save_failure()
	if app._exit_after_desktop_manual_save:
		app._exit_after_desktop_manual_save = false
		app.exit_game.call_deferred()


func show_manual_save_failure() -> void:
	app._manual_save_error = "Not saved. " + app.save_status_message
	if app.current_game != null and not app.current_game.foundation_save_ready(app.run_state, app.run_state.current_environment):
		app._manual_save_error = "Not saved. Resume, then Leave the machine and save from the floor."
	app._show_message(app.save_status_message)
	app._refresh()


func cancel_web_manual_save_wait() -> void:
	if app._web_manual_save_pending and not app._web_manual_save_writing and app._web_save_durability_bridge != null:
		app._web_save_durability_bridge.cancel()
