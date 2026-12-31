extends RefCounted

var app: FoundationMain
var game_surface_realtime_ui_state_scratch: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func current_game_surface_auto_tick_state() -> Dictionary:
	var ui_state: Dictionary = {
		"selected_action_id": app.selected_action_id,
		"selected_action_kind": app.selected_action_kind,
	}
	var auto_tick_keys: Array = app.current_game.surface_auto_tick_state_keys() if app.current_game != null else []
	if auto_tick_keys.has("selected_stake"):
		ui_state["selected_stake"] = app._current_selected_stake()
	_borrow_requested_fields(ui_state, auto_tick_keys)
	return apply_game_surface_time_fields(ui_state)


func _current_game_surface_realtime_ui_state(now_msec: int) -> Dictionary:
	var lightweight := app.current_game != null and app.current_game.surface_realtime_uses_lightweight_ui_state()
	var requested_keys: Array = app.current_game.surface_realtime_ui_state_keys() if lightweight else []
	var ui_state := game_surface_realtime_ui_state_scratch if lightweight else app.game_surface_ui_state.duplicate(false)
	if lightweight:
		ui_state.clear()
		_borrow_requested_fields(ui_state, requested_keys)
	ui_state["selected_action_id"] = app.selected_action_id
	ui_state["selected_action_kind"] = app.selected_action_kind
	if not lightweight or requested_keys.has("selected_stake"):
		ui_state["selected_stake"] = app._current_selected_stake()
	if not lightweight or requested_keys.has("surface_runtime_status"):
		# Reel updates only read the spin ID and elapsed time. Checkpoints and
		# input still receive the full animation status through their own paths.
		var elapsed_channel := "slot_spin" if lightweight and app.current_game.get_id() == "slot" else ""
		ui_state["surface_runtime_status"] = app.game_surface_canvas.surface_realtime_ui_status(elapsed_channel) if app.game_surface_canvas != null else {}
	if not lightweight or requested_keys.has("focused_talk_speaker"):
		ui_state["focused_talk_speaker"] = app._focused_talk_speaker_snapshot()
	return apply_game_surface_time_fields(ui_state, now_msec)


# Per-frame presentation borrows live state read-only.
func _borrow_requested_fields(ui_state: Dictionary, requested_keys: Array) -> void:
	for key_value in requested_keys:
		var key := str(key_value)
		if not key.is_empty() and app.game_surface_ui_state.has(key):
			ui_state[key] = app.game_surface_ui_state[key]


func game_surface_realtime_state_patch(now_msec: int, current_surface_state_override: Dictionary = {}) -> Dictionary:
	if app.current_game == null or app.run_state == null or app.game_surface_canvas == null:
		return {}
	if app.game_exit_settle_active:
		return {}
	var realtime_ui_started_usec := Time.get_ticks_usec()
	var ui_state := _current_game_surface_realtime_ui_state(now_msec)
	ui_state["reduce_motion"] = app._reduce_motion_enabled()
	if app.perf_telemetry_overlay != null:
		app.perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_ui", Time.get_ticks_usec() - realtime_ui_started_usec)
	var current_surface_state: Dictionary = current_surface_state_override \
			if not current_surface_state_override.is_empty() \
			else app.game_surface_canvas.realtime_surface_state()
	if app.current_game.has_method("surface_realtime_state_patch"):
		var realtime_module_started_usec := Time.get_ticks_usec()
		var module_patch: Variant = app.current_game.surface_realtime_state_patch(app.run_state, app.run_state.current_environment, ui_state, current_surface_state)
		if app.perf_telemetry_overlay != null:
			app.perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_module", Time.get_ticks_usec() - realtime_module_started_usec)
		if typeof(module_patch) == TYPE_DICTIONARY:
			var typed_patch: Dictionary = module_patch
			if bool(typed_patch.get("request_foundation_autosave", false)):
				typed_patch.erase("request_foundation_autosave")
				app.call_deferred("_autosave_foundation_run", "Autosaved.", false)
			if str(typed_patch.get("coin_pusher_settlement_outcome", "")) == "no_payout" and not app.run_state.has_liquid_run_funds():
				app.call_deferred("_evaluate_run_terminal_state")
			var realtime_augment_started_usec := Time.get_ticks_usec()
			_augment_game_surface_realtime_patch(typed_patch, ui_state)
			if app.perf_telemetry_overlay != null:
				app.perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_augment", Time.get_ticks_usec() - realtime_augment_started_usec)
			return typed_patch
	var module_surface_state: Variant = app.current_game.surface_state(app.run_state, app.run_state.current_environment, ui_state)
	if typeof(module_surface_state) != TYPE_DICTIONARY:
		return {}
	var patch: Dictionary = module_surface_state
	_augment_game_surface_realtime_patch(patch, ui_state)
	return patch


func game_surface_realtime_entry_anchor_patch(now_msec: int, current_surface_state: Dictionary) -> Dictionary:
	if app.current_game != null and app.current_game.has_method("surface_realtime_entry_anchor_patch"):
		var ui_state := _current_game_surface_realtime_ui_state(now_msec)
		var module_patch: Variant = app.current_game.surface_realtime_entry_anchor_patch(app.run_state, app.run_state.current_environment, ui_state, current_surface_state)
		if typeof(module_patch) == TYPE_DICTIONARY and not (module_patch as Dictionary).is_empty():
			var anchor_patch: Dictionary = module_patch
			anchor_patch["surface_time_msec"] = now_msec
			return anchor_patch
	return game_surface_realtime_state_patch(now_msec, current_surface_state)


func _augment_game_surface_realtime_patch(patch: Dictionary, ui_state: Dictionary) -> void:
	app.game_audio.sync_surface_feature_music_state(patch)
	patch["surface_time_msec"] = int(ui_state["surface_time_msec"]) if ui_state.has("surface_time_msec") else app._environment_simulation_time_msec()
	if app.current_game != null and app.current_game.surface_realtime_patch_preserves_host_state():
		return
	if patch.has("surface_renderer"):
		var surface_renderer := str(patch.get("surface_renderer", ""))
		patch["surface_life"] = str(patch.get("surface_life", app._surface_life_for_renderer(surface_renderer)))
		patch["surface_cast"] = str(patch.get("surface_cast", app._surface_cast_for_renderer(surface_renderer)))
	patch["bankroll"] = app._presented_bankroll()
	patch["suspicion_level"] = app.run_state.suspicion_level()
	patch["drunk_level"] = app.run_state.drunk_level
	patch["drunk_time_scale"] = float(ui_state.get("drunk_time_scale", app._current_drunk_time_scale()))
	patch["drunk_time_scale_percent"] = int(ui_state.get("drunk_time_scale_percent", 100))
	patch["drunk_world_speed_percent"] = int(ui_state.get("drunk_world_speed_percent", 100))
	patch["pending_drunk_absorption"] = app.run_state.pending_drunk_absorption_amount()
	patch["drunk_distortion_suppression_turns"] = app.run_state.drunk_distortion_suppression_turns
	patch["drunk_effect_mode"] = app.ui_style.drunk_effect_mode()
	patch["reduce_motion"] = app._reduce_motion_enabled()
	patch["selected_action_id"] = app.selected_action_id
	patch["selected_action_kind"] = app.selected_action_kind
	patch["selected_action_label"] = app.selected_action_label
	patch["selected_stake"] = int(ui_state["selected_stake"]) if ui_state.has("selected_stake") else app._current_selected_stake()


func checkpoint_current_game_surface_ui_state() -> void:
	if app.current_game != null and app.run_state != null and not app.run_state.current_environment.is_empty() and not app.game_surface_ui_state.is_empty():
		app.current_game.checkpoint_surface_ui_state(app._current_game_surface_ui_state(), app.run_state, app.run_state.current_environment)


func set_active_game_binding(game_id: String) -> void:
	var clean_id := game_id.strip_edges()
	if clean_id.is_empty():
		clear_active_game_binding()
	elif app.run_state != null:
		app.run_state.current_environment["active_game_id"] = clean_id


func clear_active_game_binding() -> void:
	if app.run_state != null:
		app.run_state.current_environment.erase("active_game_id")


func release_game_surface(preserve_terminal_surface: bool = false) -> void:
	reset_game_surface_runtime_state(true, preserve_terminal_surface)
	clear_active_game_binding()
	app.current_game = null


func clear_pending_rourke_terminal_surface() -> void:
	if not bool(app._rourke_resolution.get("terminal_surface_cleanup_pending", false)):
		return
	app._rourke_resolution.erase("terminal_surface_cleanup_pending")
	if app.game_surface_canvas != null:
		app.game_surface_canvas.clear_runtime_state()


func reset_game_surface_runtime_state(checkpoint_source: bool = true, preserve_terminal_surface: bool = false) -> void:
	app.terminal_game_result_presentation = {}
	app.terminal_game_result_ready_msec = -1
	if app.wager_gate.has_pending_autoplay():
		app.popup_choices.hide_event_choice_popup()
	app.game_surface_session_generation += 1
	app.surface_refresh.invalidate_deferred_embedded_action_refresh()
	if checkpoint_source:
		checkpoint_current_game_surface_ui_state()
	if app.game_exit_settle_active:
		if app.current_game != null:
			app.current_game.cancel_chunked_exit_settle()
		app.game_exit_settle_active = false
	if app.current_game != null:
		app.current_game.set_transient_state_key_context("")
	if app.game_surface_canvas != null:
		if preserve_terminal_surface:
			app.game_surface_canvas.stop_surface_audio()
			app._rourke_resolution["terminal_surface_cleanup_pending"] = true
		else:
			app.game_surface_canvas.clear_runtime_state()
	app.game_audio.stop_surface_feature_music()
	app.game_surface_ui_state = {}
	app.game_surface_auto_resolving = false
	app.next_game_surface_realtime_refresh_units = 0
	app.last_game_surface_realtime_work_frame = -1
	_reset_drunk_time_surface_clock()


func _reset_drunk_time_surface_clock() -> void:
	app.drunk_time_anchor_real_msec = 0
	app.drunk_time_anchor_scaled_msec = 0
	app.drunk_time_last_scale = 1.0


func apply_game_surface_time_fields(ui_state: Dictionary, real_time_msec: int = -1) -> Dictionary:
	var now_msec := app._environment_simulation_time_msec() if real_time_msec < 0 else real_time_msec
	var time_scale := app._current_drunk_time_scale()
	var speed_percent := clampi(int(round(time_scale * 100.0)), int(round(RunState.DRUNK_TIME_SCALE_MIN * 100.0)), 100)
	ui_state["surface_time_msec"] = now_msec
	ui_state["surface_presentation_time_msec"] = presentation_time_msec(now_msec)
	ui_state["drunk_time_scale"] = time_scale
	ui_state["drunk_time_scale_percent"] = speed_percent
	ui_state["drunk_world_speed_percent"] = speed_percent
	ui_state["drunk_scaled_surface_time_msec"] = drunk_scaled_surface_time_msec(now_msec, time_scale)
	return ui_state


## The clock that the table's cards and chips move on. It runs ahead of the
## simulation once that has been paused.
func presentation_time_msec(now_msec: int) -> int:
	if app.game_surface_canvas == null or app.current_game == null:
		return now_msec
	var rendered_surface: Dictionary = app.game_surface_canvas.realtime_surface_state()
	if str(rendered_surface.get("game_id", "")) != app.current_game.get_id():
		return now_msec
	return maxi(now_msec, app.game_surface_canvas.surface_presentation_time_msec())


func drunk_scaled_surface_time_msec(real_time_msec: int = -1, scale_value: float = -1.0) -> int:
	var now_msec := app._environment_simulation_time_msec() if real_time_msec < 0 else real_time_msec
	var time_scale := clampf(scale_value if scale_value > 0.0 else app._current_drunk_time_scale(), RunState.DRUNK_TIME_SCALE_MIN, 1.0)
	if app.drunk_time_anchor_real_msec <= 0:
		app.drunk_time_anchor_real_msec = now_msec
		app.drunk_time_anchor_scaled_msec = now_msec
		app.drunk_time_last_scale = time_scale
	if absf(time_scale - app.drunk_time_last_scale) > 0.001:
		app.drunk_time_anchor_scaled_msec += int(round(float(maxi(0, now_msec - app.drunk_time_anchor_real_msec)) * app.drunk_time_last_scale))
		app.drunk_time_anchor_real_msec = now_msec
		app.drunk_time_last_scale = time_scale
	return app.drunk_time_anchor_scaled_msec + int(round(float(maxi(0, now_msec - app.drunk_time_anchor_real_msec)) * time_scale))
