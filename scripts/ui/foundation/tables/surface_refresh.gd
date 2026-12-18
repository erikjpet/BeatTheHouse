extends RefCounted

var app: FoundationMain
var game_coach_refresh_scheduled := false
var game_coach_refresh_delay_frames := 0
var game_coach_transition_wait_frames := 0
var game_coach_refresh_phase := 0


# A newer action can invalidate the HUD between any two quiet frames.
class HudRefresh:
	enum Stage { MODEL, STATUS, OBJECTIVE, BANKROLL, STRUCTURED, FINISH, TALK }

	var generation: int
	var run: RunState
	var game: GameModule
	var environment: Dictionary
	var result: Dictionary
	var canvas: Control
	var session: int
	var model: Dictionary
	var stage: int = Stage.MODEL

	func _init(scene: FoundationMain) -> void:
		generation = scene.deferred_embedded_refresh_generation
		run = scene.run_state
		game = scene.current_game
		environment = run.current_environment
		result = scene.last_game_result
		canvas = scene.game_surface_canvas
		session = scene.game_surface_session_generation


func _init(scene: FoundationMain) -> void:
	app = scene


func refresh_after_result(embedded: bool) -> void:
	if not embedded or app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		app._refresh()
	elif app.game_surface_auto_resolving:
		app.call_deferred("_refresh_after_embedded_autoplay_action", true)
	elif app.current_game.defers_embedded_action_presentation_refresh(app.run_state, app.run_state.current_environment):
		var run := app.run_state
		var game := app.current_game
		var environment := run.current_environment
		var session := app.game_surface_session_generation
		app.run_ending.evaluate_run_terminal_state()
		app.talk_queue.clear_completed_tutorial_action_acknowledgements()
		if _same_table(run, game, environment, session):
			schedule_deferred_embedded_action_refresh(true)
		else:
			app._refresh()
	else:
		refresh_after_embedded_game_action(true)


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
		app._refresh_deferred_embedded_hud_after_frame.call_deferred(HudRefresh.new(app))
	else:
		refresh_embedded_action_talk_music_coach(false)
	if debug_enabled:
		debug_timing["refresh_talk_music_coach"] = Time.get_ticks_usec() - debug_stage_started_usec


func refresh_embedded_action_hud() -> void:
	var hud_model := app.status_hud.run_status_hud_model()
	_render_embedded_action_hud_model(hud_model)
	app.inventory_ui.refresh_active_item_slot()


func _render_embedded_action_hud_model(model: Dictionary) -> void:
	_update_label(app.status_label, model, "status_text")
	_update_label(app.objective_label, model, "objective_text")
	if app.structured_hud != null:
		_configure_structured_hud()
		app.structured_hud.render(model)
	_finish_hud(model)


func _update_label(label: Label, model: Dictionary, key: String) -> void:
	if label == null:
		return
	var text := str(model.get(key, ""))
	if label.text != text:
		label.text = text


func _configure_structured_hud() -> void:
	app.structured_hud.set_reduce_motion(app._reduce_motion_enabled())
	app.structured_hud.set_compact_mode(app.ui_style.compact_run_hud_enabled())


func _finish_hud(model: Dictionary) -> void:
	app._style_hud_for_recent_consequence()
	_update_label(app.save_status_label, model, "save_text")
	app.status_hud.apply_hud_mode_visibility()


func refresh_embedded_action_talk_music_coach(suppress_acknowledgement_clear: bool) -> void:
	var previous_acknowledgement_suppression := app.suppress_completed_tutorial_acknowledgement_clear
	if suppress_acknowledgement_clear:
		app.suppress_completed_tutorial_acknowledgement_clear = true
	app.talk_queue.refresh_talk_dock()
	app.suppress_completed_tutorial_acknowledgement_clear = previous_acknowledgement_suppression
	app.game_audio.update_music()
	schedule_game_coach_refresh_after_draw()


func _same_table(run: RunState, game: GameModule, environment: Dictionary, session: int) -> bool:
	return app.run_state == run and app.current_game == game \
		and app.current_screen == FoundationMain.SCREEN_GAME \
		and is_same(app.run_state.current_environment, environment) \
		and app.game_surface_session_generation == session


func apply_hud_stage(refresh: HudRefresh) -> void:
	if refresh.generation != app.deferred_embedded_refresh_generation \
			or not _same_table(refresh.run, refresh.game, refresh.environment, refresh.session) \
			or not is_same(app.last_game_result, refresh.result) or app.game_surface_canvas != refresh.canvas:
		return
	var started_usec := Time.get_ticks_usec()
	var timing_key: String
	match refresh.stage:
		HudRefresh.Stage.MODEL:
			refresh.model = app.status_hud.run_status_hud_model()
			timing_key = "refresh_deferred_hud_model"
		HudRefresh.Stage.STATUS:
			_update_label(app.status_label, refresh.model, "status_text")
			timing_key = "refresh_deferred_hud_status"
		HudRefresh.Stage.OBJECTIVE:
			_update_label(app.objective_label, refresh.model, "objective_text")
			timing_key = "refresh_deferred_hud_objective"
		HudRefresh.Stage.BANKROLL:
			if app.structured_hud != null:
				_configure_structured_hud()
				app.structured_hud.render_bankroll(int(refresh.model.get("bankroll", 0)))
			timing_key = "refresh_deferred_hud_bankroll"
		HudRefresh.Stage.STRUCTURED:
			if app.structured_hud != null:
				app.structured_hud.render(refresh.model)
			timing_key = "refresh_deferred_hud_structured_rest"
		HudRefresh.Stage.FINISH:
			_finish_hud(refresh.model)
			timing_key = "refresh_deferred_hud_finish"
		HudRefresh.Stage.TALK:
			refresh_embedded_action_talk_music_coach(true)
			timing_key = "refresh_deferred_talk_music_coach"
		_:
			return
	var timing: Variant = app.last_game_result.get("coin_pusher_debug_host_timing_usec")
	if typeof(timing) == TYPE_DICTIONARY and not timing.is_empty():
		timing[timing_key] = Time.get_ticks_usec() - started_usec
	if refresh.stage < HudRefresh.Stage.TALK:
		refresh.stage += 1
		app._refresh_deferred_embedded_hud_after_frame.call_deferred(refresh)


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
	return app.run_state != null and app.current_game != null \
		and _same_table(app.deferred_embedded_refresh_run_state, app.deferred_embedded_refresh_game, \
			app.deferred_embedded_refresh_environment, app.deferred_embedded_refresh_surface_session_generation) \
		and is_same(app.last_game_result, app.deferred_embedded_refresh_result) \
		and app.game_surface_canvas == app.deferred_embedded_refresh_canvas \
		and app.current_game_state_key == app.deferred_embedded_refresh_game_state_key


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
