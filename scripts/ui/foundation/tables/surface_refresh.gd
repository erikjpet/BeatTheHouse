extends RefCounted

var app: FoundationMain
var game_coach_refresh_scheduled := false
var game_coach_refresh_delay_frames := 0
var game_coach_transition_wait_frames := 0
var game_coach_refresh_phase := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func refresh_after_embedded_game_action(embeds_result_feedback: bool = false, action_boundary_preflight_complete: bool = false) -> void:
	app.inventory_ui.request_crystal_ball_refresh()
	if app.run_state == null or app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		app._refresh()
		return
	app.autosaves.note_web_blackjack_presentation_work()
	var debug_timing: Dictionary = app.last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(app.last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	app._invalidate_run_screen_layout()
	var world_header_context_key := _embedded_world_header_context_key()
	if not action_boundary_preflight_complete:
		app.run_ending.evaluate_run_terminal_state()
	if debug_enabled:
		debug_timing["refresh_terminal"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		app._refresh()
		return
	if world_header_context_key != _embedded_world_header_context_key():
		app._refresh_world_header()
	if not action_boundary_preflight_complete:
		refresh_embedded_action_hud()
	if debug_enabled:
		debug_timing["refresh_hud"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if embeds_result_feedback:
		if app.environment_result_panel != null:
			app.environment_result_panel.visible = false
	else:
		app.report_view.refresh_environment_result_feedback()
	if debug_enabled:
		debug_timing["refresh_feedback"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	var incremental_snapshot_used := app.room_catalog.render_embedded_action_snapshot_patch()
	if not incremental_snapshot_used:
		app.embedded_full_snapshot_fallback_count += 1
		app.room_catalog.render_foundation_snapshots()
	if debug_enabled:
		var snapshot_refresh_usec := Time.get_ticks_usec() - debug_stage_started_usec
		debug_timing["refresh_snapshots"] = snapshot_refresh_usec
		debug_timing["refresh_snapshot_patch"] = snapshot_refresh_usec if incremental_snapshot_used else 0
		debug_timing["refresh_snapshot_full_fallback"] = 0 if incremental_snapshot_used else snapshot_refresh_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if action_boundary_preflight_complete:
		if app.status_label != null:
			app.status_label.text = app.status_hud.hud_status_text()
		_schedule_deferred_embedded_secondary_refresh()
	else:
		refresh_embedded_action_talk_music_coach(false)
	if debug_enabled:
		debug_timing["refresh_talk_music_coach"] = Time.get_ticks_usec() - debug_stage_started_usec


func refresh_embedded_action_hud() -> void:
	var hud_model := app.status_hud.run_status_hud_model()
	_render_embedded_action_hud_model(hud_model)
	app.inventory_ui.refresh_active_item_slot()


func _render_embedded_action_hud_model(hud_model: Dictionary) -> void:
	if app.status_label != null:
		var next_status_text := str(hud_model.get("status_text", ""))
		if app.status_label.text != next_status_text:
			app.status_label.text = next_status_text
	if app.objective_label != null:
		var next_objective_text := str(hud_model.get("objective_text", ""))
		if app.objective_label.text != next_objective_text:
			app.objective_label.text = next_objective_text
	if app.structured_hud != null:
		app.structured_hud.set_reduce_motion(app._reduce_motion_enabled())
		app.structured_hud.set_compact_mode(app.ui_style.compact_run_hud_enabled())
		app.structured_hud.render(hud_model)
	app._style_hud_for_recent_consequence()
	if app.save_status_label != null:
		var next_save_text := str(hud_model.get("save_text", ""))
		if app.save_status_label.text != next_save_text:
			app.save_status_label.text = next_save_text
	app.status_hud.apply_hud_mode_visibility()


func refresh_embedded_action_talk_music_coach(suppress_acknowledgement_clear: bool) -> void:
	var previous_acknowledgement_suppression := app.suppress_completed_tutorial_acknowledgement_clear
	if suppress_acknowledgement_clear:
		app.suppress_completed_tutorial_acknowledgement_clear = true
	app.talk_queue.refresh_talk_dock()
	app.suppress_completed_tutorial_acknowledgement_clear = previous_acknowledgement_suppression
	app.game_audio.update_music()
	schedule_game_coach_refresh_after_draw()


func _schedule_deferred_embedded_secondary_refresh() -> void:
	var generation := app.deferred_embedded_refresh_generation
	app.call_deferred("_refresh_deferred_embedded_hud_after_frame", generation, app.run_state, app.current_game, app.run_state.current_environment, app.last_game_result, app.game_surface_canvas, app.game_surface_session_generation)


func deferred_embedded_secondary_identity_is_current(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int) -> bool:
	return generation == app.deferred_embedded_refresh_generation \
		and app.run_state == expected_run \
		and app.current_game == expected_game \
		and app.current_screen == FoundationMain.SCREEN_GAME \
		and is_same(app.run_state.current_environment, expected_environment) \
		and is_same(app.last_game_result, expected_result) \
		and app.game_surface_canvas == expected_canvas \
		and app.game_surface_session_generation == expected_session_generation


func _embedded_world_header_context_key() -> String:
	return "%s|%s|%s" % [
		app.current_screen,
		app.current_game.get_id() if app.current_game != null else "",
		app.run_state.run_status if app.run_state != null else "",
	]


func schedule_game_coach_refresh_after_draw() -> void:
	if game_coach_refresh_scheduled:
		return
	game_coach_refresh_scheduled = true
	game_coach_refresh_delay_frames = 2
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func advance_game_coach_refresh_after_draw() -> void:
	if not game_coach_refresh_scheduled:
		return
	if game_coach_refresh_delay_frames > 0:
		game_coach_refresh_delay_frames -= 1
		return
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		_reset_game_coach_refresh_after_draw()
		return
	if game_coach_refresh_phase == 0:
		var transition_active: bool = app.game_surface_canvas != null and app.game_surface_canvas.surface_transition_animation_active()
		if not transition_active:
			app.coach_guidance.refresh_at_boundary()
			app.talk_queue.refresh_talk_dock()
		else:
			game_coach_refresh_phase = 1
			return
	elif game_coach_refresh_phase == 1:
		if app.game_surface_canvas != null \
				and app.game_surface_canvas.surface_transition_animation_active() \
				and game_coach_transition_wait_frames < 180:
			game_coach_transition_wait_frames += 1
			return
		game_coach_refresh_phase = 2
		game_coach_refresh_delay_frames = 1
		return
	_reset_game_coach_refresh_after_draw()
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		return
	app.coach_guidance.refresh_at_boundary(true)
	app.talk_queue.refresh_talk_dock()


func _reset_game_coach_refresh_after_draw() -> void:
	game_coach_refresh_scheduled = false
	game_coach_refresh_delay_frames = 0
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func schedule_deferred_embedded_action_refresh(embeds_result_feedback: bool) -> void:
	app.deferred_embedded_refresh_generation += 1
	var generation := app.deferred_embedded_refresh_generation
	app.deferred_embedded_refresh_pending = true
	app.deferred_embedded_refresh_run_state = app.run_state
	app.deferred_embedded_refresh_game = app.current_game
	app.deferred_embedded_refresh_environment = app.run_state.current_environment
	app.deferred_embedded_refresh_result = app.last_game_result
	app.deferred_embedded_refresh_canvas = app.game_surface_canvas
	app.deferred_embedded_refresh_game_state_key = app.current_game_state_key
	app.deferred_embedded_refresh_surface_session_generation = app.game_surface_session_generation
	app.call_deferred("_refresh_after_deferred_embedded_action_frame", generation, embeds_result_feedback)


func deferred_embedded_action_refresh_identity_is_current() -> bool:
	return app.run_state != null \
			and app.run_state == app.deferred_embedded_refresh_run_state \
			and app.current_game != null \
			and app.current_game == app.deferred_embedded_refresh_game \
			and app.current_screen == FoundationMain.SCREEN_GAME \
			and is_same(app.run_state.current_environment, app.deferred_embedded_refresh_environment) \
			and is_same(app.last_game_result, app.deferred_embedded_refresh_result) \
			and app.game_surface_canvas == app.deferred_embedded_refresh_canvas \
			and app.current_game_state_key == app.deferred_embedded_refresh_game_state_key \
			and app.game_surface_session_generation == app.deferred_embedded_refresh_surface_session_generation


func clear_deferred_embedded_action_refresh() -> void:
	app.deferred_embedded_refresh_pending = false
	app.deferred_embedded_refresh_run_state = null
	app.deferred_embedded_refresh_game = null
	app.deferred_embedded_refresh_environment = {}
	app.deferred_embedded_refresh_result = {}
	app.deferred_embedded_refresh_canvas = null
	app.deferred_embedded_refresh_game_state_key = ""
	app.deferred_embedded_refresh_surface_session_generation = 0


func invalidate_deferred_embedded_action_refresh() -> void:
	app.deferred_embedded_refresh_generation += 1
	clear_deferred_embedded_action_refresh()
