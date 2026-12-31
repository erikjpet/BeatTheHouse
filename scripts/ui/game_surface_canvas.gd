class_name GameSurfaceCanvas
extends Control

const REFUSAL_SECONDS := 1.6
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


signal surface_action(action: String, index: int, confirm_requested: bool)
signal surface_action_blocked(action: String, reason: String)
signal surface_pointer_action(action: String, index: int, phase: String, board_position: Vector2)
signal surface_music_cue(cue_id: String, context: Dictionary)
signal audio_status_changed(message: String)

signal view_geometry_changed

const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const DrunkDistortionOverlayScript := preload("res://scripts/ui/drunk_distortion_overlay.gd")
const HeatFeedbackVisualsScript := preload("res://scripts/ui/hud/heat_feedback_visuals.gd")

const C_DARK := VisualStyleScript.DARK
const C_DARK_2 := VisualStyleScript.DARK_2
const C_PANEL := VisualStyleScript.DARK_3
const C_PINK_2 := VisualStyleScript.PINK_2
const C_CYAN := VisualStyleScript.CYAN
const C_TEAL := VisualStyleScript.TEAL
const C_YELLOW := VisualStyleScript.YELLOW
const C_ORANGE := VisualStyleScript.ORANGE
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const BOARD_SIZE := VisualStyleScript.GAME_BOARD_SIZE
const SLOT_BOARD_SIZE := Vector2(960, 540)
const MIN_SURFACE_TOUCH_HIT_SIZE := Vector2(44.0, 44.0)
const DRUNK_TIME_SCALE_MIN := 0.33
const PERF_DRAW_SAMPLE_LIMIT := 512
const EMULATED_TOUCH_SUPPRESS_MS := 750
const EMULATED_TOUCH_SUPPRESS_DISTANCE := 18.0
const SURFACE_ANIMATION_FPS := 60.0
const SURFACE_ANIMATION_INTERVAL_SEC := 1.0 / SURFACE_ANIMATION_FPS
const TRANSIENT_SURFACE_LOOP_HOLD_MSEC := 95
## State values that only follow the table clock. A patch of these keeps the
## still art, so drawing code reads them through surface_moving_value().
const CLOCK_KEYS := {
	"surface_time_msec": true, "surface_presentation_time_msec": true, "spin_elapsed_msec": true,
	"slot_visual_time_msec": true, "slot_spin_elapsed_msec": true,
}

var game_id: String = ""
var state: Dictionary = {}
var view_data: Dictionary = {}
var selected_view_index: int = -1
var uses_foundation_snapshot := false
var surface_exit_pending := false
## Table animation clock. Art that reads it while painting is redrawn each frame.
var flicker: float = 0.0:
	get:
		ink.note_clock()
		return flicker
## Table art is painted through this. See surface_still().
var ink := PaintLayers.new()
var painted_look := []
var hit_regions: Array = []
var refusal := {}
var surface_state_revision := 0
## How often each state value the game calls moving has changed.
var moving_state := {}
## Whether kept art has to be painted again for a new table state.
var art_changed := true
var hit_region_state_revision := -1
var hovered_surface_action: String = ""
var hovered_surface_index: int = -1
var captured_surface_action: String = ""
var captured_surface_index: int = -1
var captured_surface_board_position := Vector2.ZERO:
	get:
		ink.note_clock()
		return captured_surface_board_position
var captured_surface_keyboard := false
var captured_pointer_move_pending := false
var captured_pointer_move_position := Vector2.ZERO
var surface_animation_channels: Dictionary = {}
var surface_sfx_player: Node
var drunk_distortion_overlay: DrunkDistortionOverlay
var _last_distortion_projection: Array = []
var drunk_effect_mode: String = "distortion"
var surface_game_module: GameModule
var continuous_redraw_was_active := false
var last_audio_profile_id: String = ""
var perf_full_snapshot_calls := 0
var perf_runtime_status_calls := 0
var perf_draw_frame_usec_samples: Array = []
var perf_draw_frame_total_count := 0
var perf_patch_redraw_requests := 0
var perf_reduced_motion_measurement_redraw_requests := 0
var surface_label_font: Font
var surface_label_fit_cache: Dictionary = {}
var scratch_stock_label_cache: Dictionary = {}
var surface_text_protected_rects: Array = []
var hit_region_group_cache: Dictionary = {}
var active_design_scale := Vector2.ONE
var active_design_offset := Vector2.ZERO
var active_design_local_offset := Vector2.ZERO
var design_space_active := false
var reduce_motion := false
var surface_button_action := ""
var surface_button_index := -1
var surface_button_default := ""
var small_screen_mode := false
var drunk_time_scale := 1.0
var last_mouse_press_msec: int = -100000
var last_mouse_press_position := Vector2(-100000.0, -100000.0)
var last_hit_region_geometry_signature := -1
var hit_region_geometry_signal_scheduled := false
var last_touch_press_msec: int = -100000
var last_touch_press_position := Vector2(-100000.0, -100000.0)
var surface_animation_redraw_accumulator := 0.0
var surface_animation_redraw_count := 0
var perf_surface_animation_scheduler_elapsed_sec := 0.0
var surface_animation_handoff_until_msec := 0
var surface_simulation_clock_msec := 0.0
var table_clock_sync_frame := -1
var surface_presentation_clock_msec := 0.0
var surface_clock_reset_pending := false
const ScratchAudio := preload("res://scripts/ui/audio/roadside_material_audio.gd")
var scratch_audio: ScratchAudio
var transient_surface_loop_deadline_msec := 0
var transient_surface_loop_id := ""
var environment_activity_paused := false
var timed_feedback_paused := false
var reject_orphan_surface_events := false
var surface_render_state_dirty := false
var _surface_audio_authority := RefCounted.new()
var _surface_audio_authority_bound := false


func bind_surface_audio_authority(authority: RefCounted) -> void:
	if authority == null or _surface_audio_authority_bound:
		return
	_surface_audio_authority = authority
	_surface_audio_authority_bound = true
	if surface_sfx_player != null and surface_sfx_player.has_method("bind_surface_audio_authority"):
		surface_sfx_player.call("bind_surface_audio_authority", _surface_audio_authority)


func set_game_module(game_module: GameModule) -> void:
	if surface_game_module == game_module:
		return
	if surface_game_module != null and surface_game_module.has_method("release_surface_host"):
		surface_game_module.call("release_surface_host", self)
	surface_game_module = game_module
	art_changed = true
	moving_state.clear()
	if game_module != null:
		for key in game_module.surface_moving_state():
			moving_state[key] = 0
	# Discard hit regions from the previous renderer.
	hit_regions.clear()
	hit_region_state_revision = -1
	surface_render_state_dirty = true
	queue_redraw()


func set_environment_activity_paused(paused: bool, pause_timed_feedback: bool = false) -> void:
	var changed := environment_activity_paused != paused or timed_feedback_paused != pause_timed_feedback
	environment_activity_paused = paused
	timed_feedback_paused = pause_timed_feedback
	if paused:
		_cancel_captured_surface_pointer()
	_ensure_surface_sfx_player()
	if surface_sfx_player.has_method("set_surface_activity_paused"):
		surface_sfx_player.call("set_surface_activity_paused", timed_feedback_paused, _surface_audio_authority)
	if changed:
		queue_redraw()


func handle_application_lifecycle(active: bool) -> void:
	if active:
		return
	reject_orphan_surface_events = true
	captured_pointer_move_pending = false
	captured_pointer_move_position = Vector2.ZERO
	_cancel_captured_surface_pointer()


func set_surface_exit_pending(pending: bool) -> void:
	if surface_exit_pending == pending:
		return
	surface_exit_pending = pending
	queue_redraw()


func capture_checkpoint() -> Dictionary:
	return {
		"ref": self,
		"environment_activity_paused": environment_activity_paused,
		"captured_pointer_move_pending": captured_pointer_move_pending,
		"captured_pointer_move_position": captured_pointer_move_position,
		"surface_animation_redraw_accumulator": surface_animation_redraw_accumulator,
		"surface_animation_redraw_count": surface_animation_redraw_count,
		"continuous_redraw_was_active": continuous_redraw_was_active,
		"flicker": flicker,
		"surface_simulation_clock_msec": surface_simulation_clock_msec,
		"surface_presentation_clock_msec": surface_presentation_clock_msec,
	}


func restore_checkpoint(checkpoint: Dictionary) -> void:
	if self != checkpoint.get("ref"):
		return
	environment_activity_paused = checkpoint["environment_activity_paused"]
	captured_pointer_move_pending = checkpoint["captured_pointer_move_pending"]
	captured_pointer_move_position = checkpoint["captured_pointer_move_position"]
	surface_animation_redraw_accumulator = checkpoint["surface_animation_redraw_accumulator"]
	surface_animation_redraw_count = checkpoint["surface_animation_redraw_count"]
	continuous_redraw_was_active = checkpoint["continuous_redraw_was_active"]
	flicker = checkpoint["flicker"]
	surface_simulation_clock_msec = checkpoint["surface_simulation_clock_msec"]
	surface_presentation_clock_msec = checkpoint["surface_presentation_clock_msec"]


func clear_runtime_state() -> void:
	surface_exit_pending = false
	_cancel_captured_surface_pointer()
	stop_surface_audio()
	set_game_module(null)
	game_id = ""
	# A hidden table may not draw again for the rest of the run.
	ink.release()
	state = {}
	clip_contents = true
	view_data = {}
	selected_view_index = -1
	uses_foundation_snapshot = false
	hit_regions = []
	refusal = {}
	surface_state_revision += 1
	art_changed = true
	hit_region_state_revision = -1
	hovered_surface_action = ""
	hovered_surface_index = -1
	captured_surface_action = ""
	captured_surface_index = -1
	captured_surface_board_position = Vector2.ZERO
	captured_surface_keyboard = false
	captured_pointer_move_pending = false
	captured_pointer_move_position = Vector2.ZERO
	surface_animation_channels = {}
	continuous_redraw_was_active = false
	last_audio_profile_id = ""
	_last_distortion_projection.clear()
	surface_label_fit_cache.clear()
	scratch_stock_label_cache.clear()
	hit_region_group_cache.clear()
	perf_draw_frame_usec_samples = []
	perf_draw_frame_total_count = 0
	surface_animation_redraw_accumulator = 0.0
	surface_animation_redraw_count = 0
	perf_surface_animation_scheduler_elapsed_sec = 0.0
	surface_animation_handoff_until_msec = 0
	surface_clock_reset_pending = true
	transient_surface_loop_deadline_msec = 0
	transient_surface_loop_id = ""
	surface_render_state_dirty = false
	_update_drunk_distortion_overlay()
	queue_redraw()


func render_game_snapshot(snapshot: Dictionary) -> void:
	# Resume animation without waiting for input.
	_arm_animation_heartbeat()
	uses_foundation_snapshot = true
	view_data = snapshot.duplicate(false)
	surface_state_revision += 1
	art_changed = true
	view_data.erase("surface_defer_patch_redraw")
	game_id = str(view_data.get("game_id", game_id))
	state = view_data
	var simulation_clock_default := 0.0 if surface_clock_reset_pending else surface_simulation_clock_msec
	var presentation_clock_default := 0.0 if surface_clock_reset_pending else surface_presentation_clock_msec
	_sync_simulation_clock(simulation_clock_default)
	surface_presentation_clock_msec = float(state.get("surface_presentation_time_msec", state.get("surface_time_msec", presentation_clock_default)))
	surface_clock_reset_pending = false
	reduce_motion = bool(state.get("reduce_motion", false))
	drunk_time_scale = clampf(float(state.get("drunk_time_scale", 1.0)), DRUNK_TIME_SCALE_MIN, 1.0)
	drunk_effect_mode = _normalized_drunk_effect_mode(str(state.get("drunk_effect_mode", drunk_effect_mode)))
	_update_drunk_distortion_overlay()
	_update_surface_animation_channels()
	surface_render_state_dirty = true
	_prepare_surface_render_state()
	queue_redraw()


func apply_surface_state_patch(patch: Dictionary) -> void:
	if patch.is_empty():
		return
	_arm_animation_heartbeat()
	var defer_redraw := bool(patch.get("surface_defer_patch_redraw", false))
	for key in patch.keys():
		if str(key) == "surface_defer_patch_redraw":
			continue
		if key == "surface_finish_animation":
			_finish_animation_quickly(patch[key])
			continue
		if not art_changed and not CLOCK_KEYS.has(key) and _is_new_value(view_data.get(key), patch[key]):
			if moving_state.has(key):
				moving_state[key] += 1
			else:
				art_changed = true
		view_data[key] = patch[key]
	surface_state_revision += 1
	state = view_data
	if patch.has("surface_time_msec"):
		_sync_simulation_clock(surface_simulation_clock_msec)
	if patch.has("surface_presentation_time_msec"):
		surface_presentation_clock_msec = float(state.get("surface_presentation_time_msec", surface_presentation_clock_msec))
	if patch.has("reduce_motion"):
		reduce_motion = bool(state.get("reduce_motion", false))
	if patch.has("drunk_time_scale"):
		drunk_time_scale = clampf(float(state.get("drunk_time_scale", 1.0)), DRUNK_TIME_SCALE_MIN, 1.0)
	if patch.has("drunk_effect_mode"):
		drunk_effect_mode = _normalized_drunk_effect_mode(str(state.get("drunk_effect_mode", drunk_effect_mode)))
	if patch.has("drunk_level") or patch.has("drunk_effect_mode") or patch.has("reduce_motion"):
		_update_drunk_distortion_overlay()
	if patch.has("surface_animation_channels"):
		_update_surface_animation_channels()
	surface_render_state_dirty = true
	if not defer_redraw:
		_prepare_surface_render_state()
		perf_patch_redraw_requests += 1
		queue_redraw()


## A container that was changed in place still equals itself, so the same
## one counts as new.
static func _is_new_value(old: Variant, value: Variant) -> bool:
	if typeof(old) != typeof(value) or old != value:
		return true
	return typeof(value) >= TYPE_OBJECT and is_same(old, value) and (typeof(value) != TYPE_DICTIONARY and typeof(value) != TYPE_ARRAY or not value.is_empty())


func _prepare_surface_render_state() -> void:
	if not surface_render_state_dirty:
		return
	# A private room can extend its scenery into the space above the table.
	# The enclosing room stage clips the artwork. Input stays on the board.
	clip_contents = not bool(state.get("surface_extends_to_stage", false))
	if surface_game_module != null and surface_game_module.has_method("prepare_surface_render_state"):
		surface_game_module.call("prepare_surface_render_state", state)
	surface_render_state_dirty = false


func set_selected_index(index: int) -> void:
	selected_view_index = index
	queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	if small_screen_mode == enabled:
		return
	small_screen_mode = enabled
	hit_regions.clear()
	queue_redraw()


func current_solver_snapshot() -> Dictionary:
	return {
		"game_id": game_id,
		"selected_view_index": selected_view_index,
		"surface_renderer": _surface_renderer(),
		"surface_life": _surface_life(),
		"surface_cast": _surface_cast(),
		"surface_hit_actions": _hit_region_snapshots(),
		"surface_hit_regions_current": hit_region_state_revision == surface_state_revision,
		"outcome_message": str(state.get("outcome_message", state.get("result_message", ""))),
		"outcome_bankroll_delta": int(state.get("outcome_bankroll_delta", state.get("bankroll_delta", 0))),
		"outcome_suspicion_delta": int(state.get("outcome_suspicion_delta", state.get("suspicion_delta", 0))),
	}


func current_view_snapshot() -> Dictionary:
	perf_full_snapshot_calls += 1
	var snapshot := current_solver_snapshot()
	snapshot.merge({
		"state": view_data.duplicate(true),
		"uses_foundation_snapshot": uses_foundation_snapshot,
		"board_rect": _rect_snapshot(board_rect()),
		"board_size": _vector_snapshot(_active_board_size()),
		"board_aspect_ratio": _active_board_aspect_ratio(),
		"preserves_aspect_ratio": true,
		"small_screen_mode": small_screen_mode,
		"minimum_touch_hit_size": SmallScreenPolicyScript.surface_hit_size(small_screen_mode, MIN_SURFACE_TOUCH_HIT_SIZE),
	})
	return _append_presentation_status(snapshot)


func realtime_surface_state() -> Dictionary:
	return state


func surface_runtime_status() -> Dictionary:
	perf_runtime_status_calls += 1
	return _append_presentation_status({
		"game_id": game_id,
		"selected_view_index": selected_view_index,
		"uses_foundation_snapshot": uses_foundation_snapshot,
		"surface_renderer": _surface_renderer(),
		"surface_life": _surface_life(),
		"surface_cast": _surface_cast(),
		"board_rect": _rect_snapshot(board_rect()),
		"board_size": _vector_snapshot(_active_board_size()),
		"board_aspect_ratio": _active_board_aspect_ratio(),
		"preserves_aspect_ratio": true,
		"small_screen_mode": small_screen_mode,
		"outcome_message": str(state.get("outcome_message", state.get("result_message", ""))),
		"outcome_bankroll_delta": int(state.get("outcome_bankroll_delta", state.get("bankroll_delta", 0))),
		"outcome_suspicion_delta": int(state.get("outcome_suspicion_delta", state.get("suspicion_delta", 0))),
	})


func _append_presentation_status(snapshot: Dictionary) -> Dictionary:
	snapshot["drunk_effect_mode"] = drunk_effect_mode
	snapshot["drunk_time_scale"] = drunk_time_scale
	snapshot["drunk_time_scale_percent"] = int(round(drunk_time_scale * 100.0))
	snapshot["reduce_motion"] = reduce_motion
	snapshot["surface_simulation_time_msec"] = surface_simulation_time_msec()
	snapshot["surface_presentation_time_msec"] = surface_presentation_time_msec()
	snapshot["surface_text_protected_rect_count"] = surface_text_protected_rects.size()
	snapshot["drunk_distortion_visible"] = drunk_distortion_overlay != null and drunk_distortion_overlay.visible
	snapshot["drunk_distortion_debug"] = drunk_distortion_overlay.debug_snapshot() if drunk_distortion_overlay != null else {}
	snapshot["surface_animations"] = _surface_animation_status_snapshot()
	snapshot["surface_animation_target_fps"] = SURFACE_ANIMATION_FPS
	snapshot["surface_idle_animation_fps"] = surface_idle_animation_fps()
	snapshot["surface_animation_redraw_count"] = surface_animation_redraw_count
	snapshot["surface_animation_scheduler_elapsed_msec"] = maxi(0, int(round(perf_surface_animation_scheduler_elapsed_sec * 1000.0)))
	snapshot["surface_continuous_redraw_active"] = _needs_continuous_redraw()
	snapshot["surface_animation_liveness_active"] = surface_animation_liveness_active()
	snapshot["surface_animation_handoff_active"] = _surface_animation_handoff_active()
	return snapshot


func surface_realtime_ui_status(elapsed_channel: String = "") -> Dictionary:
	perf_runtime_status_calls += 1
	var animations := {}
	if elapsed_channel.is_empty():
		animations = _surface_animation_status_snapshot()
	else:
		var channel := _surface_animation_channel(elapsed_channel)
		if not channel.is_empty():
			animations[elapsed_channel] = {
				"active_id": str(channel.get("active_id", "")),
				"elapsed": _surface_elapsed_for_channel(channel),
			}
	return {
		"surface_animations": animations,
		"surface_animation_handoff_active": _surface_animation_handoff_active(),
	}


func surface_realtime_state_refresh_enabled() -> bool:
	if not uses_foundation_snapshot:
		return false
	if bool(state.get("surface_realtime_state_refresh", false)):
		return true
	var channel := str(state.get("surface_refresh_after_animation", ""))
	return not channel.is_empty() and not surface_animation_active(channel)


func surface_animation_liveness_active() -> bool:
	return _surface_animation_liveness_active()


func surface_idle_animation_fps() -> float:
	if reduce_motion or not bool(state.get("surface_animates_idle", false)):
		return 0.0
	return SURFACE_ANIMATION_FPS


func surface_transition_animation_active() -> bool:
	for channel_id_value in surface_animation_channels.keys():
		if surface_animation_active(str(channel_id_value)):
			return true
	return false


func surface_bankroll_presentation_active() -> bool:
	return surface_transition_animation_active() or _surface_animation_handoff_active()


func surface_finite_result_presentation_active() -> bool:
	for channel_id_value in surface_animation_channels.keys():
		var channel_id := str(channel_id_value)
		if surface_animation_duration(channel_id) > 0.0 and surface_animation_active(channel_id):
			return true
	return false


func reset_performance_counters() -> void:
	perf_full_snapshot_calls = 0
	perf_runtime_status_calls = 0
	perf_draw_frame_usec_samples = []
	perf_draw_frame_total_count = 0
	perf_patch_redraw_requests = 0
	perf_reduced_motion_measurement_redraw_requests = 0
	surface_animation_redraw_count = 0
	perf_surface_animation_scheduler_elapsed_sec = 0.0
	if surface_game_module != null and surface_game_module.has_method("reset_renderer_performance_counters"):
		surface_game_module.call("reset_renderer_performance_counters")
	if reduce_motion:
		perf_reduced_motion_measurement_redraw_requests += 1
		queue_redraw()


func performance_counters() -> Dictionary:
	var result := {
		"full_snapshot_calls": perf_full_snapshot_calls,
		"runtime_status_calls": perf_runtime_status_calls,
		"patch_redraw_requests": perf_patch_redraw_requests,
		"reduced_motion_measurement_redraw_requests": perf_reduced_motion_measurement_redraw_requests,
		"surface_animation_redraw_count": surface_animation_redraw_count,
		"surface_animation_scheduler_elapsed_msec": maxi(0, int(round(perf_surface_animation_scheduler_elapsed_sec * 1000.0))),
		"surface_idle_animation_fps": surface_idle_animation_fps(),
		"surface_animation_liveness_active": surface_animation_liveness_active(),
		"draw_sample_count": perf_draw_frame_total_count,
		"draw_sample_buffer_count": perf_draw_frame_usec_samples.size(),
		"draw_frame_usec_samples": perf_draw_frame_usec_samples.duplicate(),
		"draw_avg_ms": _draw_average_ms(),
		"draw_p95_ms": _draw_percentile_ms(0.95),
		"draw_max_ms": _draw_max_ms(),
	}
	if surface_game_module != null and surface_game_module.has_method("renderer_performance_counters"):
		result["renderer_stage_usec_samples"] = surface_game_module.call("renderer_performance_counters")
	return result


func performance_live_status() -> Dictionary:
	return {
		"surface_animation_redraw_count": surface_animation_redraw_count,
		"surface_animation_scheduler_elapsed_msec": maxi(0, int(round(perf_surface_animation_scheduler_elapsed_sec * 1000.0))),
		"surface_idle_animation_fps": surface_idle_animation_fps(),
		"surface_animation_liveness_active": surface_animation_liveness_active(),
		"draw_sample_count": perf_draw_frame_total_count,
		"draw_sample_buffer_count": perf_draw_frame_usec_samples.size(),
		"draw_avg_ms": _draw_average_ms(),
	}


func debug_advance_idle_liveness(delta: float) -> Dictionary:
	if reduce_motion:
		return surface_runtime_status()
	var clamped_delta := maxf(0.0, delta)
	flicker += clamped_delta
	_schedule_surface_animation_redraws(clamped_delta)
	return surface_runtime_status()


func debug_surface_motion_sample() -> Dictionary:
	if surface_game_module != null and surface_game_module.has_method("surface_motion_signature"):
		var sample: Variant = surface_game_module.call("surface_motion_signature", self, state)
		if typeof(sample) == TYPE_DICTIONARY:
			return sample as Dictionary
	return {
		"surface_flicker_bucket": int(round(surface_flicker() * 1000.0)),
	}


func debug_soak_snapshot() -> Dictionary:
	return {
		"game_id": game_id,
		"state_key_count": state.size(),
		"view_data_key_count": view_data.size(),
		"surface_animation_channel_count": surface_animation_channels.size(),
		"surface_label_fit_cache_size": surface_label_fit_cache.size(),
		"hit_region_group_cache_size": hit_region_group_cache.size(),
		"hit_region_count": hit_regions.size(),
		"draw_sample_count": perf_draw_frame_total_count,
		"draw_sample_buffer_count": perf_draw_frame_usec_samples.size(),
		"surface_sfx": surface_sfx_player.call("debug_soak_snapshot") if surface_sfx_player != null and surface_sfx_player.has_method("debug_soak_snapshot") else {},
	}


func _record_draw_performance(start_usec: int) -> void:
	var elapsed := maxi(0, Time.get_ticks_usec() - start_usec)
	perf_draw_frame_total_count += 1
	perf_draw_frame_usec_samples.append(elapsed)
	if perf_draw_frame_usec_samples.size() > PERF_DRAW_SAMPLE_LIMIT:
		perf_draw_frame_usec_samples.pop_front()


func _draw_average_ms() -> float:
	if perf_draw_frame_usec_samples.is_empty():
		return 0.0
	var total := 0
	for sample_value in perf_draw_frame_usec_samples:
		total += int(sample_value)
	return float(total) / float(perf_draw_frame_usec_samples.size()) / 1000.0


func _draw_percentile_ms(percentile: float) -> float:
	if perf_draw_frame_usec_samples.is_empty():
		return 0.0
	var sorted_samples := perf_draw_frame_usec_samples.duplicate()
	sorted_samples.sort()
	var index := clampi(int(ceil(percentile * float(sorted_samples.size()))) - 1, 0, sorted_samples.size() - 1)
	return float(int(sorted_samples[index])) / 1000.0


func _draw_max_ms() -> float:
	var max_usec := 0
	for sample_value in perf_draw_frame_usec_samples:
		max_usec = maxi(max_usec, int(sample_value))
	return float(max_usec) / 1000.0


func stop_surface_audio() -> void:
	if scratch_audio: scratch_audio.silence()
	if surface_sfx_player != null:
		surface_sfx_player.stop_all()
	last_audio_profile_id = ""


func local_position_for_surface_action(action: String, index: int = -1) -> Vector2:
	var exact_position := _local_position_for_hit_region(action, index)
	if exact_position.x >= 0.0 and exact_position.y >= 0.0:
		return exact_position
	var resolved := _resolved_surface_action_binding(action, index)
	action = str(resolved.get("action", action))
	index = int(resolved.get("index", index))
	return _local_position_for_hit_region(action, index)


func global_rect_for_surface_action(action: String, index: int = -1) -> Rect2:
	var board_hit_rect := _board_hit_rect_for_action(action, index)
	if not board_hit_rect.has_area():
		var resolved := _resolved_surface_action_binding(action, index)
		board_hit_rect = _board_hit_rect_for_action(str(resolved.get("action", action)), int(resolved.get("index", index)))
	return global_rect_for_design_rect(board_hit_rect)


func global_rect_for_design_rect(design_rect: Rect2) -> Rect2:
	if not design_rect.has_area():
		return Rect2()
	var scale := _board_scale()
	var local_rect := _board_rect_to_screen_rect(design_rect, scale, _board_offset(scale))
	var transform := get_global_transform()
	var corner_a := transform * local_rect.position
	var corner_b := transform * Vector2(local_rect.end.x, local_rect.position.y)
	var corner_c := transform * local_rect.end
	var corner_d := transform * Vector2(local_rect.position.x, local_rect.end.y)
	var minimum := Vector2(minf(minf(corner_a.x, corner_b.x), minf(corner_c.x, corner_d.x)), minf(minf(corner_a.y, corner_b.y), minf(corner_c.y, corner_d.y)))
	var maximum := Vector2(maxf(maxf(corner_a.x, corner_b.x), maxf(corner_c.x, corner_d.x)), maxf(maxf(corner_a.y, corner_b.y), maxf(corner_c.y, corner_d.y)))
	return Rect2(minimum, maximum - minimum)


func _board_hit_rect_for_action(action: String, index: int = -1) -> Rect2:
	for region_value in hit_regions:
		if typeof(region_value) != TYPE_DICTIONARY:
			continue
		var region: Dictionary = region_value
		if str(region.get("action", "")) != action:
			continue
		if index >= 0 and int(region.get("index", -1)) != index:
			continue
		var rect_value: Variant = region.get("rect", Rect2())
		return rect_value if typeof(rect_value) == TYPE_RECT2 else Rect2()
	return Rect2()


func _local_position_for_hit_region(action: String, index: int = -1) -> Vector2:
	for region in hit_regions:
		if typeof(region) != TYPE_DICTIONARY:
			continue
		var region_action := str(region.get("action", ""))
		var region_index := int(region.get("index", -1))
		if region_action != action:
			continue
		if index >= 0 and region_index != index:
			continue
		var rect: Rect2 = region.get("rect", Rect2())
		return _board_to_screen(rect.get_center())
	return Vector2(-1.0, -1.0)


func board_rect() -> Rect2:
	var scale := _board_scale()
	return Rect2(_board_offset(scale), _active_board_size() * scale)


func surface_board_size() -> Vector2:
	return _active_board_size()


# Only the table art continues past the centered board, up to the game frame.
func surface_table_band(y: float, height: float) -> Rect2:
	var board := _active_board_size()
	var width := maxf(board.x, size.x / _board_scale()) if state.has("room_focus_size") else board.x
	return Rect2((board.x - width) * 0.5, y, width, height)


# Rourke's walls also fill the space above the table during the camera glide.
func surface_table_stage() -> Rect2:
	var top := ceilf(maxf(0.0, position.y) / _board_scale())
	return surface_table_band(-top, _active_board_size().y + top)


func surface_begin_design_space(design_size: Vector2) -> void:
	surface_begin_design_space_inset(design_size, Vector2.ZERO)


func surface_begin_design_space_inset(design_size: Vector2, inset: Vector2) -> void:
	var transform := _design_space_transform_values(design_size, inset, Vector2.ZERO)
	active_design_scale = transform.get("design_scale", Vector2.ONE)
	active_design_offset = transform.get("design_offset", Vector2.ZERO)
	active_design_local_offset = Vector2.ZERO
	design_space_active = true
	ink.draw_set_transform(transform.get("position", Vector2.ZERO), 0.0, transform.get("scale", Vector2.ONE))


func debug_design_space_transform(design_size: Vector2, local_offset: Vector2 = Vector2.ZERO) -> Dictionary:
	return _design_space_transform_values(design_size, Vector2.ZERO, local_offset)


func surface_end_design_space() -> void:
	active_design_scale = Vector2.ONE
	active_design_offset = Vector2.ZERO
	active_design_local_offset = Vector2.ZERO
	design_space_active = false
	_scale_canvas()


func surface_filled_polygon(points: PackedVector2Array, color: Color) -> void:
	ink.draw_colored_polygon(points, color)


func surface_polyline(points: PackedVector2Array, color: Color, width: float = -1.0) -> void:
	ink.draw_polyline(points, color, width)


func surface_present_multimesh_batch(multimesh: MultiMesh, texture: Texture2D, batch_material: Material, design_size: Vector2) -> void:
	if multimesh == null or texture == null or design_size.x <= 0.0 or design_size.y <= 0.0:
		return
	if batch_material != null:
		push_warning("Surface in-order MultiMesh batches inherit the canvas material.")
	ink.draw_multimesh(multimesh, texture)


func _design_space_transform_values(design_size: Vector2, inset: Vector2, local_offset: Vector2) -> Dictionary:
	var safe_design := Vector2(maxf(1.0, design_size.x), maxf(1.0, design_size.y))
	var board_size := _active_board_size()
	var scale := _board_scale()
	var safe_inset := Vector2(
		clampf(inset.x, 0.0, board_size.x * 0.25),
		clampf(inset.y, 0.0, board_size.y * 0.25)
	)
	var usable_size := Vector2(
		maxf(1.0, board_size.x - safe_inset.x * 2.0),
		maxf(1.0, board_size.y - safe_inset.y * 2.0)
	)
	var design_scale_value := minf(usable_size.x / safe_design.x, usable_size.y / safe_design.y)
	var design_scale := Vector2(design_scale_value, design_scale_value)
	var design_offset := safe_inset + (usable_size - safe_design * design_scale_value) * 0.5
	return {
		"position": _board_offset(scale) + design_offset * scale + local_offset * design_scale * scale,
		"scale": design_scale * scale,
		"design_scale": design_scale,
		"design_offset": design_offset,
		"local_offset": local_offset,
	}


func surface_flicker() -> float:
	if reduce_motion:
		return 0.0
	return flicker


func _sync_simulation_clock(fallback: float) -> void:
	surface_simulation_clock_msec = float(state.get("surface_time_msec", fallback))
	# A table patch from the parent already includes this frame's delta.
	table_clock_sync_frame = Engine.get_process_frames() if bool(state.get("surface_table_clock", false)) else -1


func _channel_time_scale(channel: Dictionary) -> float:
	# On these tables the host changes phase and opens input windows on its
	# own clock. The animation and its audio must reach that same boundary.
	if bool(state.get("surface_table_clock", false)) and channel.get("clock_source") == "surface":
		return 1.0
	return drunk_time_scale


func surface_simulation_time_msec() -> int:
	ink.note_clock()
	return maxi(0, int(round(surface_simulation_clock_msec)))


## Milliseconds since a table-clock time, up to a limit. Kept art that eases
## with it stands still once the limit is reached.
func surface_age_msec(started_msec: int, limit_msec: int) -> int:
	var age := maxi(0, int(round(surface_simulation_clock_msec))) - started_msec
	if age >= limit_msec:
		return limit_msec
	ink.note_clock()
	return age


## A state value that moves with the table clock. See CLOCK_KEYS.
func surface_moving_value(key: String, fallback: Variant = 0) -> Variant:
	ink.note_clock()
	return state.get(key, fallback)


## Changes whenever the named moving state does. Kept art that shows such a
## state needs this in its stamp. See GameModule.surface_moving_state().
func surface_state_stamp(key: String) -> int:
	return moving_state[key]


func surface_presentation_time_msec() -> int:
	ink.note_clock()
	return maxi(0, int(round(surface_presentation_clock_msec)))


func surface_elapsed(channel_id: String) -> float:
	var channel := _surface_animation_channel(channel_id)
	return _surface_elapsed_for_channel(channel)


func _surface_elapsed_for_channel(channel: Dictionary, keep_timing_under_reduce_motion := false) -> float:
	if channel.is_empty() or not bool(channel.get("active", false)):
		return 999.0
	if reduce_motion and not keep_timing_under_reduce_motion:
		return _surface_animation_duration_for_channel(channel)
	if int(channel.get("started_msec", 0)) > 0:
		ink.note_clock()
	return _channel_elapsed(channel)


func _channel_elapsed(channel: Dictionary) -> float:
	var started_msec := int(channel.get("started_msec", 0))
	if started_msec <= 0:
		return 999.0
	var clock_source := str(channel.get("clock_source", "realtime"))
	var now_msec := Time.get_ticks_msec()
	if clock_source == "surface":
		now_msec = maxi(0, roundi(surface_simulation_clock_msec))
	elif clock_source == "presentation":
		now_msec = maxi(0, roundi(surface_presentation_clock_msec))
	var elapsed_msec := maxi(0, now_msec - started_msec)
	var elapsed_offset_msec := maxi(0, int(channel.get("elapsed_offset_msec", 0)))
	var elapsed := float(elapsed_msec) * _channel_time_scale(channel) + float(elapsed_offset_msec)
	if channel.has("finish_start"):
		var progress := clampf((elapsed - float(channel.finish_start)) / float(channel.finish_duration), 0.0, 1.0)
		elapsed += progress * float(channel.finish_skip)
	return elapsed / 1000.0


func _finish_animation_quickly(request: Dictionary) -> void:
	var channel := _surface_animation_channel(request.id)
	if channel.is_empty() or channel.has("finish_start") or channel.get("active_id") != request.active_id:
		return
	var start := _surface_elapsed_for_channel(channel) * 1000.0
	var duration := maxi(1, int(request.duration_msec))
	var skip := float(request.target_msec) - start - duration
	if skip > 0:
		channel["finish_start"] = start
		channel["finish_duration"] = duration
		channel["finish_skip"] = skip


func surface_animation_duration(channel_id: String) -> float:
	var channel := _surface_animation_channel(channel_id)
	return _surface_animation_duration_for_channel(channel)


func _surface_animation_duration_for_channel(channel: Dictionary) -> float:
	return float(maxi(0, int(channel.get("duration_msec", 0)))) / 1000.0


## Whether an animation has run for this long, or for longer when beyond is
## set. Kept art that only needs to know this repaints once, when it has.
func surface_passed(channel_id: String, msec: float, beyond := false) -> bool:
	var question := [channel_id, msec, beyond]
	var passed := _has_passed(channel_id, msec, beyond)
	ink.note_answer(question, passed)
	return passed


func _has_passed(channel_id: String, msec: float, beyond: bool) -> bool:
	var channel := _surface_animation_channel(channel_id)
	var elapsed := 999.0
	if bool(channel.get("active", false)):
		elapsed = _surface_animation_duration_for_channel(channel) if reduce_motion else _channel_elapsed(channel)
	return elapsed * 1000.0 > msec if beyond else elapsed * 1000.0 >= msec


## Answers the questions that art was painted from. See PaintLayers.note_answer().
func _animation_answer(question: Variant) -> bool:
	if question is Array:
		return _has_passed(question[0], question[1], question[2])
	return _animation_is_running(question)


func surface_animation_active(channel_id: String) -> bool:
	var running := _animation_is_running(channel_id)
	ink.note_answer(channel_id, running)
	return running


func _animation_is_running(channel_id: String) -> bool:
	if reduce_motion:
		return false
	var channel := _surface_animation_channel(channel_id)
	if channel.is_empty() or not bool(channel.get("active", false)):
		return false
	if str(channel.get("active_id", "")).is_empty():
		return false
	if bool(channel.get("metadata", {}).get("scheduled", false)) and roundi(surface_presentation_clock_msec) < int(channel.get("started_msec", 0)):
		return false
	var duration := _surface_animation_duration_for_channel(channel)
	return duration <= 0.0 or _channel_elapsed(channel) < duration


func surface_low_detail_idle() -> bool:
	if not OS.has_feature("web") and not bool(state.get("surface_native_low_detail_idle", false)):
		return false
	if reduce_motion or not bool(state.get("surface_animates_idle", false)):
		return false
	if _screen_effect_overlay_needs_redraw() or _surface_dynamic_overlay_channel_active() or _surface_animation_handoff_active():
		return false
	for channel_id in surface_animation_channels:
		if surface_animation_active(str(channel_id)):
			return false
	return true


func surface_animation_progress(channel_id: String) -> float:
	if reduce_motion:
		return 1.0
	var duration := surface_animation_duration(channel_id)
	if duration <= 0.0:
		return 0.0 if surface_animation_active(channel_id) else 1.0
	if _channel_elapsed(_surface_animation_channel(channel_id)) >= duration:
		return 1.0
	return clampf(surface_elapsed(channel_id) / duration, 0.0, 1.0)


func surface_animation_active_id(channel_id: String) -> String:
	return str(_surface_animation_channel(channel_id).get("active_id", ""))


func play_scratch_material(command: Dictionary, authority: RefCounted) -> bool:
	if authority != _surface_audio_authority: return false
	if not scratch_audio:
		scratch_audio = ScratchAudio.new()
		add_child(scratch_audio)
	return scratch_audio.scratch_command(command)


func surface_play_audio_cue(cue_id: String, context: Dictionary = {}, authority: Variant = null) -> void:
	if authority != _surface_audio_authority:
		return
	var normalized_cue := cue_id.strip_edges()
	if normalized_cue.is_empty():
		return
	_ensure_surface_sfx_player()
	surface_sfx_player.play_surface_cue(normalized_cue, context, state, _surface_audio_authority)


func surface_start_audio_loop(cue_id: String, volume_db: float = -10.0, pitch: float = 1.0, authority: Variant = null) -> void:
	if authority != _surface_audio_authority:
		return
	var normalized_cue := cue_id.strip_edges()
	if normalized_cue.is_empty():
		return
	_ensure_surface_sfx_player()
	if normalized_cue == "scratch_paper_foley_loop":
		transient_surface_loop_id = normalized_cue
		transient_surface_loop_deadline_msec = Time.get_ticks_msec() + TRANSIENT_SURFACE_LOOP_HOLD_MSEC
	if surface_sfx_player.has_method("start_surface_loop"):
		surface_sfx_player.call("start_surface_loop", normalized_cue, volume_db, pitch, _surface_audio_authority)


func surface_stop_audio_loop(cue_id: String = "", authority: Variant = null) -> void:
	if authority != _surface_audio_authority:
		return
	transient_surface_loop_deadline_msec = 0
	transient_surface_loop_id = ""
	if surface_sfx_player != null and surface_sfx_player.has_method("stop_surface_loop"):
		surface_sfx_player.call("stop_surface_loop", cue_id, _surface_audio_authority)


func surface_add_hit(rect: Rect2, action: String, index: int = -1, expand_touch_hit: bool = true) -> void:
	hit_regions.append({"rect": _touch_hit_rect(rect, expand_touch_hit), "action": action, "index": index})
	if not bool(state.get("surface_debug_hit_regions", false)):
		return
	ink.draw_rect(rect, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.09), false, 2)
	ink.draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8)), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.14), false, 1)


func surface_add_invisible_hit(rect: Rect2, action: String, index: int = -1, expand_touch_hit: bool = true) -> void:
	hit_regions.append({"rect": _touch_hit_rect(rect, expand_touch_hit), "action": action, "index": index, "invisible": true})


func surface_add_exact_hit(rect: Rect2, action: String, index: int = -1) -> void:
	surface_add_hit(rect, action, index, false)


func surface_add_focusable_hit(rect: Rect2, action: String, index: int) -> void:
	surface_add_hit(rect, action, index, false)
	(hit_regions[-1] as Dictionary)["button_focus"] = true


func surface_add_table_pointer_hit(rect: Rect2, action: String, index: int = -1) -> void:
	surface_add_hit(rect, action, index, false)
	(hit_regions[-1] as Dictionary)["drag"] = true


func surface_set_button_focus_default(action: String, index: int = 0) -> void:
	if action == surface_button_default:
		return
	surface_button_default = action
	surface_button_action = action
	surface_button_index = index


func surface_has_button_focus(action: String, index: int) -> bool:
	return has_focus() and action == surface_button_action and index == surface_button_index


func surface_add_exact_hover_hit(rect: Rect2, action: String, index: int = -1) -> void:
	surface_add_hit(rect, action, index, false)
	if not hit_regions.is_empty():
		(hit_regions[-1] as Dictionary)["activate_on_hover"] = true


func surface_add_cached_exact_hits(cache_key: String, rect_sources: Array, action: String) -> void:
	if cache_key.is_empty() or action.is_empty():
		return
	if not hit_region_group_cache.has(cache_key):
		var cached_regions: Array = []
		for index in range(rect_sources.size()):
			var rect := _hit_rect_from_source(rect_sources[index])
			if rect.size.x <= 0.0 or rect.size.y <= 0.0:
				continue
			cached_regions.append({"rect": rect, "action": action, "index": index})
		if hit_region_group_cache.size() > 64:
			hit_region_group_cache.clear()
		hit_region_group_cache[cache_key] = cached_regions
	hit_regions.append_array(hit_region_group_cache.get(cache_key, []))


func surface_add_exact_invisible_hit(rect: Rect2, action: String, index: int = -1) -> void:
	surface_add_invisible_hit(rect, action, index, false)


func surface_add_drag_hit(rect: Rect2, action: String, index: int = -1) -> void:
	hit_regions.append({"rect": rect, "action": action, "index": index, "drag": true})


func surface_add_hold_hit(rect: Rect2, action: String, index: int = -1, focusable: bool = false) -> void:
	hit_regions.append({"rect": rect, "action": action, "index": index, "drag": true, "keyboard_hold": true})
	if focusable:
		(hit_regions[-1] as Dictionary)["button_focus"] = true


func surface_region_hovered(action: String, index: int = -1) -> bool:
	return hovered_surface_action == action and (index < 0 or hovered_surface_index == index)


func surface_hovered_index(action: String) -> int:
	return hovered_surface_index if hovered_surface_action == action else -1


func surface_action_is_blocked(action: String) -> bool:
	return _surface_action_blocked(action)


func surface_native_action_selected(action: String) -> bool:
	var selected_regions: Array = state.get("native_selected_surface_actions", [])
	for selected_region in selected_regions:
		if str(selected_region) == action:
			return true
	return false


func surface_label(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_register_surface_text_rect(text, pos, font_size)
	var font := _surface_label_font()
	ink.draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.0, 0.0, 0.0, 0.62))
	ink.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func surface_label_plain(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_register_surface_text_rect(text, pos, font_size)
	ink.draw_string(_surface_label_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func surface_label_centered(text: String, rect: Rect2, font_size: int, color: Color) -> void:
	_register_surface_text_panel_rect(rect)
	var font := _surface_label_font()
	var fitted_size := _centered_label_fit_size(font, text, rect, font_size)
	var ascent := font.get_ascent(fitted_size)
	var descent := font.get_descent(fitted_size)
	var baseline_y := rect.position.y + (rect.size.y - ascent - descent) * 0.5 + ascent
	var shadow := Color(0.0, 0.0, 0.0, 0.62)
	ink.draw_string(font, Vector2(rect.position.x + 1.0, baseline_y + 1.0), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted_size, shadow)
	ink.draw_string(font, Vector2(rect.position.x, baseline_y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted_size, color)


func surface_label_centered_plain(text: String, rect: Rect2, font_size: int, color: Color) -> void:
	_register_surface_text_panel_rect(rect)
	var font := _surface_label_font()
	var fitted_size := _centered_label_fit_size(font, text, rect, font_size)
	var ascent := font.get_ascent(fitted_size)
	var descent := font.get_descent(fitted_size)
	var baseline_y := rect.position.y + (rect.size.y - ascent - descent) * 0.5 + ascent
	ink.draw_string(font, Vector2(rect.position.x, baseline_y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fitted_size, color)


func surface_reel_symbol_label(text: String, rect: Rect2, font_size: int, color: Color) -> void:
	var font := _surface_label_font()
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	var baseline_y := rect.position.y + (rect.size.y - ascent - descent) * 0.5 + ascent
	ink.draw_string(font, Vector2(rect.position.x, baseline_y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)


func _surface_label_font() -> Font:
	if surface_label_font == null:
		surface_label_font = get_theme_default_font()
	return surface_label_font


func _centered_label_fit_size(font: Font, text: String, rect: Rect2, font_size: int) -> int:
	var cache_key := [text, rect.size, font_size]
	if surface_label_fit_cache.has(cache_key):
		return int(surface_label_fit_cache.get(cache_key, font_size))
	var fitted_size := maxi(1, font_size)
	while fitted_size > 6:
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted_size)
		var line_height := font.get_ascent(fitted_size) + font.get_descent(fitted_size)
		if text_size.x <= rect.size.x and line_height <= rect.size.y:
			break
		fitted_size -= 1
	if surface_label_fit_cache.size() >= 512:
		surface_label_fit_cache.erase(surface_label_fit_cache.keys()[0])
	surface_label_fit_cache[cache_key] = fitted_size
	return fitted_size


func _register_surface_text_rect(text: String, pos: Vector2, font_size: int) -> void:
	if drunk_distortion_overlay == null or not drunk_distortion_overlay.visible:
		return
	if surface_text_protected_rects.size() >= DrunkDistortionOverlay.MAX_UI_PROTECTED_RECTS:
		return
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	var estimated_width := clampf(float(clean.length()) * float(maxi(1, font_size)) * 0.62 + 4.0, 18.0, _active_board_size().x)
	_register_surface_text_panel_rect(Rect2(pos + Vector2(-2.0, -float(font_size) - 2.0), Vector2(estimated_width, float(font_size) + 8.0)))


func _register_surface_text_panel_rect(rect: Rect2) -> void:
	if drunk_distortion_overlay == null or not drunk_distortion_overlay.visible:
		return
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	if surface_text_protected_rects.size() >= DrunkDistortionOverlay.MAX_UI_PROTECTED_RECTS:
		return
	surface_text_protected_rects.append(rect)


func surface_register_text_protected_rect(rect: Rect2) -> void:
	_register_surface_text_panel_rect(rect)


func surface_title(text: String, pos: Vector2, color: Color) -> void:
	surface_label(text, pos + Vector2(2, 0), 30, Color(color.r, color.g, color.b, 0.28))
	surface_label(text, pos, 30, color)


func surface_draw_ready_badge(rect: Rect2, label: String) -> void:
	var width := clampf(float(label.length()) * 6.2 + 10.0, 42.0, rect.size.x)
	var badge := Rect2(rect.position + Vector2(rect.size.x - width - 4.0, -15.0), Vector2(width, 14.0))
	ink.draw_rect(badge, Color(0.0, 0.0, 0.0, 0.76))
	ink.draw_rect(badge, Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.78), false, 1)
	surface_label(label, badge.position + Vector2(5, 11), 9, C_YELLOW)


func _ready() -> void:
	ink.ask = _animation_answer
	# Schedule animation independently of pointer input.
	_arm_animation_heartbeat()
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	_ensure_surface_sfx_player()
	_ensure_drunk_distortion_overlay()


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION and (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		accept_event()
		return
	var button_navigation := bool(state.get("surface_button_navigation", false)) or state.has("craps_table_practice") or bool(state.get("boss_duel_active", false))
	if event is InputEventJoypadMotion and button_navigation and _handle_surface_button_input(event):
		accept_event()
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		if event is InputEventKey and (event as InputEventKey).echo:
			return
		if button_navigation and _handle_surface_button_input(event):
			accept_event()
			return
		if event.is_action_pressed("ui_accept"):
			reject_orphan_surface_events = false
			_activate_keyboard_hold()
		elif event.is_action_released("ui_accept"):
			if reject_orphan_surface_events:
				return
			_release_keyboard_hold()
		return
	var motion_event := event as InputEventMouseMotion
	if motion_event != null:
		if reject_orphan_surface_events:
			return
		_set_hovered_surface_region(motion_event.position)
		if not captured_surface_action.is_empty() and (motion_event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_queue_or_emit_captured_pointer_move(motion_event.position)
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event != null:
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			reject_orphan_surface_events = false
			if _mouse_duplicates_recent_touch_press(mouse_event.position):
				accept_event()
				return
			_remember_mouse_press(mouse_event.position)
			_activate_surface_at_position(mouse_event.position, mouse_event.double_click)
		elif reject_orphan_surface_events:
			return
		elif not mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT and not captured_surface_action.is_empty():
			_flush_captured_pointer_move()
			_emit_captured_surface_pointer("end", mouse_event.position)
		return
	var touch_event := event as InputEventScreenTouch
	if touch_event != null:
		if touch_event.pressed:
			reject_orphan_surface_events = false
			if _touch_duplicates_recent_mouse_press(touch_event.position):
				accept_event()
				return
			_remember_touch_press(touch_event.position)
			_activate_surface_at_position(touch_event.position, touch_event.double_tap)
		elif reject_orphan_surface_events:
			return
		elif not touch_event.pressed and not captured_surface_action.is_empty():
			_flush_captured_pointer_move()
			_emit_captured_surface_pointer("end", touch_event.position)
		return
	var drag_event := event as InputEventScreenDrag
	if drag_event != null and reject_orphan_surface_events:
		return
	if drag_event != null and not captured_surface_action.is_empty():
		_queue_or_emit_captured_pointer_move(drag_event.position)
		return


func _remember_mouse_press(position: Vector2) -> void:
	last_mouse_press_msec = Time.get_ticks_msec()
	last_mouse_press_position = position


func _remember_touch_press(position: Vector2) -> void:
	last_touch_press_msec = Time.get_ticks_msec()
	last_touch_press_position = position


func _touch_duplicates_recent_mouse_press(position: Vector2) -> bool:
	var elapsed := Time.get_ticks_msec() - last_mouse_press_msec
	if elapsed < 0 or elapsed > EMULATED_TOUCH_SUPPRESS_MS:
		return false
	return position.distance_to(last_mouse_press_position) <= EMULATED_TOUCH_SUPPRESS_DISTANCE


func _mouse_duplicates_recent_touch_press(position: Vector2) -> bool:
	var elapsed := Time.get_ticks_msec() - last_touch_press_msec
	if elapsed < 0 or elapsed > EMULATED_TOUCH_SUPPRESS_MS:
		return false
	return position.distance_to(last_touch_press_position) <= EMULATED_TOUCH_SUPPRESS_DISTANCE


func _activate_surface_at_position(position: Vector2, confirm_requested: bool) -> void:
	var board_point := _screen_to_board(position)
	for i in range(hit_regions.size() - 1, -1, -1):
		var region: Dictionary = hit_regions[i]
		var rect: Rect2 = region.get("rect", Rect2())
		if rect.has_point(board_point):
			var raw_action := str(region.get("action", ""))
			var raw_index := int(region.get("index", -1))
			var resolved := _resolved_surface_action_binding(raw_action, raw_index)
			hovered_surface_action = str(resolved.get("action", raw_action))
			hovered_surface_index = int(resolved.get("index", raw_index))
			var block_reason := _surface_action_block_reason(hovered_surface_action)
			if not block_reason.is_empty():
				surface_action_blocked.emit(hovered_surface_action, block_reason)
				accept_event()
				return
			if bool(region.get("drag", false)):
				captured_surface_action = hovered_surface_action
				captured_surface_index = hovered_surface_index
				captured_surface_board_position = board_point
				captured_surface_keyboard = false
				if is_inside_tree():
					grab_focus()
				surface_pointer_action.emit(captured_surface_action, captured_surface_index, "begin", board_point)
				accept_event()
				return
			var audio_cue := _surface_action_audio_cue(hovered_surface_action)
			if not audio_cue.is_empty():
				surface_play_audio_cue(audio_cue, {
					"action": hovered_surface_action,
					"index": hovered_surface_index,
				}, _surface_audio_authority)
			surface_action.emit(hovered_surface_action, hovered_surface_index, confirm_requested)
			accept_event()
			return

	if state.get("scratch_single_focus",false):
		accept_event()
		surface_action.emit("unfocus_scratch_item",0,false)


func _emit_captured_surface_pointer(phase: String, screen_position: Vector2) -> void:
	if captured_surface_action.is_empty():
		return
	var action := captured_surface_action
	var index := captured_surface_index
	captured_surface_board_position = _screen_to_board(screen_position)
	surface_pointer_action.emit(action, index, phase, captured_surface_board_position)
	if phase == "end":
		_clear_captured_surface_pointer_state()
	accept_event()


func _handle_surface_button_input(event: InputEvent) -> bool:
	var backwards := event.is_action_pressed("ui_focus_prev") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up")
	var forwards := event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down")
	var activate := event.is_action_pressed("ui_accept")
	if event.is_action_pressed("ui_cancel"):
		if captured_surface_keyboard:
			_cancel_captured_surface_pointer()
			return true
		var detail := str(state.get("boss_table_detail", ""))
		if not detail.is_empty():
			surface_action.emit("blackjack_boss_terms" if detail == "terms" else "blackjack_boss_help", 0, false)
			return true
	if not backwards and not forwards and not activate:
		return false
	var buttons: Array[Dictionary] = []
	var selected := -1
	var default_index := -1
	for region in hit_regions:
		if not bool(region.get("button_focus", false)):
			continue
		var action := str(region.get("action", ""))
		if action == surface_button_default:
			default_index = buttons.size()
		if action == surface_button_action and int(region.get("index", -1)) == surface_button_index:
			selected = buttons.size()
		buttons.append(region)
	if buttons.is_empty():
		return false
	if selected < 0:
		selected = maxi(0, default_index)
	elif not activate:
		selected = posmod(selected + (-1 if backwards else 1), buttons.size())
	var button: Dictionary = buttons[selected]
	surface_button_action = str(button.get("action", ""))
	surface_button_index = int(button.get("index", 0))
	if activate and bool(button.get("keyboard_hold", false)):
		reject_orphan_surface_events = false
		if captured_surface_action.is_empty():
			_begin_keyboard_hold(button)
		return true
	if activate:
		var reason := _surface_action_block_reason(surface_button_action)
		if reason.is_empty():
			surface_action.emit(surface_button_action, surface_button_index, false)
		else:
			surface_action_blocked.emit(surface_button_action, reason)
	queue_redraw()
	return true


func _activate_keyboard_hold() -> void:
	if not captured_surface_action.is_empty():
		accept_event()
		return
	var selected_region: Dictionary = {}
	for region_value in hit_regions:
		var region: Dictionary = region_value if typeof(region_value) == TYPE_DICTIONARY else {}
		if not bool(region.get("keyboard_hold", false)):
			continue
		if surface_region_hovered(str(region.get("action", "")), int(region.get("index", -1))):
			selected_region = region
			break
		if selected_region.is_empty():
			selected_region = region
	if not selected_region.is_empty():
		_begin_keyboard_hold(selected_region)


func _begin_keyboard_hold(selected_region: Dictionary) -> void:
	var raw_action := str(selected_region.get("action", ""))
	var raw_index := int(selected_region.get("index", -1))
	var resolved := _resolved_surface_action_binding(raw_action, raw_index)
	var action := str(resolved.get("action", raw_action))
	var index := int(resolved.get("index", raw_index))
	var block_reason := _surface_action_block_reason(action)
	if not block_reason.is_empty():
		surface_action_blocked.emit(action, block_reason)
		accept_event()
		return
	var rect: Rect2 = selected_region.get("rect", Rect2())
	captured_surface_action = action
	captured_surface_index = index
	captured_surface_board_position = rect.get_center()
	captured_surface_keyboard = true
	if is_inside_tree():
		grab_focus()
	surface_pointer_action.emit(action, index, "begin", captured_surface_board_position)
	accept_event()


func _release_keyboard_hold() -> void:
	if not captured_surface_keyboard or captured_surface_action.is_empty():
		return
	surface_pointer_action.emit(captured_surface_action, captured_surface_index, "end", captured_surface_board_position)
	_clear_captured_surface_pointer_state()
	accept_event()


func _cancel_captured_surface_pointer() -> void:
	if captured_surface_action.is_empty():
		return
	surface_pointer_action.emit(captured_surface_action, captured_surface_index, "cancel", captured_surface_board_position)
	_clear_captured_surface_pointer_state()


func _clear_captured_surface_pointer_state() -> void:
	captured_surface_action = ""
	captured_surface_index = -1
	captured_surface_board_position = Vector2.ZERO
	captured_surface_keyboard = false
	captured_pointer_move_pending = false
	captured_pointer_move_position = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		surface_label_font = null
		surface_label_fit_cache.clear()
	elif what == NOTIFICATION_FOCUS_EXIT:
		_cancel_captured_surface_pointer()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		if is_visible_in_tree():
			_arm_animation_heartbeat()
		else:
			_cancel_captured_surface_pointer()


func _queue_or_emit_captured_pointer_move(screen_position: Vector2) -> void:
	if bool(state.get("surface_pointer_coalesce_moves", false)):
		captured_pointer_move_position = screen_position
		captured_pointer_move_pending = true
		accept_event()
		return
	_emit_captured_surface_pointer("move", screen_position)


func _flush_captured_pointer_move() -> void:
	if not captured_pointer_move_pending or captured_surface_action.is_empty():
		return
	captured_pointer_move_pending = false
	_emit_captured_surface_pointer("move", captured_pointer_move_position)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if timed_feedback_paused:
		return
	_flush_captured_pointer_move()
	if transient_surface_loop_deadline_msec > 0 and Time.get_ticks_msec() >= transient_surface_loop_deadline_msec:
		surface_stop_audio_loop(transient_surface_loop_id, _surface_audio_authority)
	# Reduced motion still plays settlement audio.
	_sync_surface_audio()
	var clamped_delta := maxf(0.0, delta)
	# Feedback must expire even when Reduce Motion pauses the presentation clock.
	if not refusal.is_empty():
		refusal.age += clamped_delta
		if refusal.age >= REFUSAL_SECONDS:
			refusal = {}
			queue_redraw()
	if not environment_activity_paused and table_clock_sync_frame != Engine.get_process_frames():
		surface_simulation_clock_msec += clamped_delta * 1000.0
	if reduce_motion:
		flicker = 0.0
		continuous_redraw_was_active = false
		surface_animation_redraw_accumulator = 0.0
		return
	flicker += clamped_delta
	# Keep presentation time during tutorial pauses.
	surface_presentation_clock_msec += clamped_delta * 1000.0
	_schedule_surface_animation_redraws(clamped_delta)


func _schedule_surface_animation_redraws(delta: float) -> void:
	var main_redraw := _surface_main_animation_redraw_active()
	if main_redraw:
		perf_surface_animation_scheduler_elapsed_sec += maxf(0.0, delta)
		if _surface_animation_redraw_due(delta):
			_prepare_surface_render_state()
			queue_redraw()
	elif continuous_redraw_was_active:
		surface_animation_redraw_accumulator = 0.0
		_prepare_surface_render_state()
		queue_redraw()
	else:
		surface_animation_redraw_accumulator = 0.0
	continuous_redraw_was_active = main_redraw


func _draw() -> void:
	var draw_started_usec := Time.get_ticks_usec()
	_prepare_surface_render_state()
	material = null
	_forget_changed_art()
	ink.begin(self, Rect2(Vector2.ZERO, size))
	hit_regions.clear()
	surface_text_protected_rects.clear()
	active_design_scale = Vector2.ONE
	active_design_offset = Vector2.ZERO
	design_space_active = false
	ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not state.has("room_focus_size") and not state.get("surface_parent_background",false):
		ink.draw_rect(Rect2(Vector2.ZERO, size), C_DARK)
	_scale_canvas()
	var board_size := _active_board_size()
	var renderer_owns_board_background := uses_foundation_snapshot and bool(state.get("surface_renderer_opaque", false))
	if not renderer_owns_board_background:
		ink.draw_rect(Rect2(Vector2.ZERO, board_size), C_DARK)
		for y in range(0, int(ceil(board_size.y)), 16):
			ink.draw_rect(Rect2(0, y, board_size.x, 16), C_DARK_2 if (y / 16) % 2 == 0 else C_PANEL)
	var rendered := false
	if surface_game_module != null and uses_foundation_snapshot:
		rendered = bool(surface_game_module.draw_surface(self, state, {
			"selected_view_index": selected_view_index,
			"surface_dynamic_overlay_active": _surface_dynamic_overlay_channel_active(),
		}))
	surface_end_design_space()
	if rendered:
		_draw_foundation_result_burst()
		_draw_pressure_overlay()
		_draw_drunk_overlay()
		_draw_foundation_play_overlay()
		_draw_refusal()
	else:
		_draw_game_surface_unavailable()
	ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ink.finish()
	_update_drunk_distortion_protected_rects()
	hit_region_state_revision = surface_state_revision
	_notify_hit_region_geometry_changed()
	_record_draw_performance(draw_started_usec)


## Everything besides the clock that kept table art may depend on.
func _forget_changed_art() -> void:
	var look := [
		size, hovered_surface_action, hovered_surface_index,
		captured_surface_action, captured_surface_index, surface_button_action, surface_button_index,
		has_focus(), selected_view_index, surface_exit_pending, small_screen_mode, reduce_motion,
		VisualStyleScript.high_contrast_enabled, drunk_distortion_overlay != null and drunk_distortion_overlay.visible,
	]
	if bool(state.get("surface_extends_to_stage", false)):
		look.append(position)
	if art_changed or look != painted_look:
		art_changed = false
		painted_look = look
		ink.invalidate()


## Paints the whole table again, including art kept from earlier frames.
func repaint() -> void:
	ink.invalidate()
	queue_redraw()


## Paints art that only depends on the table state, focus and hover. It stays
## on the GPU, with its touch regions, until one of them changes. Art that
## reads a clock is painted every frame. Wrap small moving details in
## live() to keep the art around them still.
func surface_still(key: Variant, paint: Callable, stamp: Variant = null) -> void:
	var regions := hit_regions.size()
	var texts := surface_text_protected_rects.size()
	var layer := ink.still(key, stamp, paint)
	if layer.repainted:
		layer.side = [hit_regions.slice(regions), surface_text_protected_rects.slice(texts)]
		return
	# Live details may have added theirs again.
	hit_regions.resize(regions)
	hit_regions.append_array(layer.side[0])
	surface_text_protected_rects.resize(texts)
	surface_text_protected_rects.append_array(layer.side[1])


## Paints a moving detail. It must not add touch regions of its own.
func live(paint: Callable) -> void:
	ink.live(paint)


func _notify_hit_region_geometry_changed() -> void:
	var signature := hash(hit_regions) ^ hash(size) ^ hash(get_global_transform())
	if signature == last_hit_region_geometry_signature:
		return
	last_hit_region_geometry_signature = signature
	if hit_region_geometry_signal_scheduled:
		return
	hit_region_geometry_signal_scheduled = true
	call_deferred("_emit_view_geometry_changed")


func _emit_view_geometry_changed() -> void:
	hit_region_geometry_signal_scheduled = false
	view_geometry_changed.emit()


func prepare_travel_audio(game_ids: Array) -> void:
	_ensure_surface_sfx_player()
	surface_sfx_player.call("prepare_travel_audio", game_ids, false, _surface_audio_authority)


func _ensure_surface_sfx_player() -> void:
	if surface_sfx_player != null:
		return
	# Stage zero loads the player before building the canvas. A preload here
	# would pull the table sounds into the title through the canvas type.
	surface_sfx_player = load("res://scripts/ui/audio/sfx_player.gd").new()
	if surface_sfx_player.has_method("bind_surface_audio_authority"):
		surface_sfx_player.call("bind_surface_audio_authority", _surface_audio_authority)
	if surface_sfx_player.has_signal("music_cue_requested"):
		surface_sfx_player.music_cue_requested.connect(_on_surface_sfx_music_cue)
	if surface_sfx_player.has_signal("audio_status_changed"):
		surface_sfx_player.audio_status_changed.connect(_on_surface_audio_status_changed)
	add_child(surface_sfx_player)


func _screen_effect_overlay_needs_redraw() -> bool:
	if int(state.get("suspicion_level", 0)) > 0:
		return true
	if drunk_distortion_overlay != null and drunk_distortion_overlay.visible:
		return true
	if drunk_effect_mode == "classic" and int(state.get("drunk_level", 0)) >= 12:
		return true
	return false


func _surface_dynamic_overlay_channel_active() -> bool:
	var channels_value: Variant = state.get("surface_dynamic_overlay_channels", [])
	if typeof(channels_value) != TYPE_ARRAY:
		return false
	var channels: Array = channels_value as Array
	for value in channels:
		var channel_id := str(value)
		if not channel_id.is_empty() and surface_animation_active(channel_id):
			return true
	return false


func _on_surface_sfx_music_cue(cue_id: String, context: Dictionary) -> void:
	surface_music_cue.emit(cue_id, context)


func _on_surface_audio_status_changed(message: String) -> void:
	audio_status_changed.emit(message)


func _ensure_drunk_distortion_overlay() -> void:
	if drunk_distortion_overlay != null:
		return
	drunk_distortion_overlay = DrunkDistortionOverlayScript.new()
	drunk_distortion_overlay.name = "DrunkDistortionOverlay"
	drunk_distortion_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drunk_distortion_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(drunk_distortion_overlay)
	_update_drunk_distortion_overlay()


func _update_drunk_distortion_overlay() -> void:
	if drunk_distortion_overlay != null:
		drunk_distortion_overlay.set_reduce_motion(reduce_motion)
		var level := clampi(int(state.get("drunk_level", 0)), 0, 100)
		drunk_distortion_overlay.set_drunk_level(level if drunk_effect_mode == "distortion" else 0)


func _normalized_drunk_effect_mode(value: String) -> String:
	return "classic" if value == "classic" else "distortion"


func _update_surface_animation_channels() -> void:
	var next_ids := {}
	var now_msec := Time.get_ticks_msec()
	for channel_value in JsonCoerceScript._dictionary_array(state.get("surface_animation_channels", [])):
		var channel: Dictionary = channel_value
		var channel_id := str(channel.get("id", ""))
		if channel_id.is_empty():
			continue
		next_ids[channel_id] = true
		var incoming_active_id := str(channel.get("active_id", ""))
		var incoming_active := bool(channel.get("active", not incoming_active_id.is_empty()))
		var incoming_started := int(channel.get("started_msec", 0))
		var restart_on_id_change := bool(channel.get("restart_on_active_id_change", true))
		var current := JsonCoerceScript._copy_dict(surface_animation_channels.get(channel_id, {}))
		var was_active := _surface_channel_record_active(current)
		var current_active_id := str(current.get("active_id", ""))
		if current.is_empty() or (restart_on_id_change and current_active_id != incoming_active_id):
			current = channel.duplicate(true)
			current["started_msec"] = incoming_started if incoming_started > 0 else now_msec
		else:
			current["active_id"] = incoming_active_id
			current["duration_msec"] = maxi(0, int(channel.get("duration_msec", current.get("duration_msec", 0))))
			var current_offset := maxi(0, int(current.get("elapsed_offset_msec", 0)))
			var incoming_offset := maxi(0, int(channel.get("elapsed_offset_msec", 0)))
			current["metadata"] = JsonCoerceScript._copy_dict(channel.get("metadata", current.get("metadata", {})))
			current["clock_source"] = str(channel.get("clock_source", current.get("clock_source", "realtime")))
			# An autosave samples the accelerated position. Keep the running
			# clock here and use the saved offset only on a fresh channel.
			if not current.has("finish_start"):
				current["elapsed_offset_msec"] = incoming_offset
				if incoming_started > 0:
					current["started_msec"] = incoming_started
				elif incoming_offset != current_offset:
					current["started_msec"] = now_msec
		current["id"] = channel_id
		current["active"] = incoming_active
		current["restart_on_active_id_change"] = restart_on_id_change
		if not current.has("metadata"):
			current["metadata"] = {}
		surface_animation_channels[channel_id] = current
		var is_active := _surface_channel_record_active(current)
		if was_active and not is_active:
			_mark_surface_animation_handoff(now_msec)
	for existing_id in surface_animation_channels.keys():
		if not next_ids.has(str(existing_id)):
			if _surface_channel_record_active(JsonCoerceScript._copy_dict(surface_animation_channels.get(existing_id, {}))):
				_mark_surface_animation_handoff(now_msec)
			surface_animation_channels.erase(existing_id)


func _sync_surface_audio() -> void:
	var audio := _surface_audio_spec()
	var profile_id := str(audio.get("profile_id", ""))
	if profile_id != last_audio_profile_id:
		if surface_sfx_player != null:
			surface_sfx_player.stop_all()
		last_audio_profile_id = profile_id
	if profile_id.is_empty():
		return
	var sync_value: Variant = audio.get("state_sync", {})
	var sync_spec: Dictionary = sync_value as Dictionary if typeof(sync_value) == TYPE_DICTIONARY else {}
	if sync_spec.is_empty():
		return
	_ensure_surface_sfx_player()
	if surface_sfx_player.has_method("prewarm_surface_profile"):
		surface_sfx_player.call("prewarm_surface_profile", profile_id, _surface_audio_authority)
	surface_sfx_player.sync_surface_state(state, sync_spec, _surface_audio_timing(sync_spec), _surface_audio_authority)


func _surface_audio_timing(sync_spec: Dictionary) -> Dictionary:
	var timing: Dictionary = {"now_msec": surface_presentation_time_msec()}
	for raw_key in sync_spec:
		var key := str(raw_key)
		if key != "animation_channel" and not key.ends_with("_channel"):
			continue
		var channel_id := str(sync_spec.get(key, ""))
		var channel := _surface_animation_channel(channel_id)
		var duration := _surface_animation_duration_for_channel(channel)
		var keep_timing := bool(sync_spec.get("audible_with_reduce_motion", false))
		var elapsed := _surface_elapsed_for_channel(channel, keep_timing)
		var active := false
		if (not reduce_motion or keep_timing) and not channel.is_empty() \
				and bool(channel.get("active", false)) \
				and not str(channel.get("active_id", "")).is_empty():
			active = duration <= 0.0 or elapsed < duration
		timing[key] = {
			"channel_id": channel_id,
			"elapsed": elapsed,
			"active": active,
			"active_id": str(channel.get("active_id", "")),
		}
	return timing


func _needs_continuous_redraw() -> bool:
	return _surface_main_animation_redraw_active()


func _surface_animation_liveness_active() -> bool:
	return _surface_main_animation_redraw_active()


func _surface_main_animation_redraw_active() -> bool:
	if reduce_motion:
		return false
	for channel_id in surface_animation_channels:
		if surface_animation_active(str(channel_id)):
			return true
	if _screen_effect_overlay_needs_redraw() or _surface_animation_handoff_active():
		return true
	return bool(state.get("surface_animates_idle", false))


func _arm_animation_heartbeat() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(true)


func _surface_channel_record_active(channel: Dictionary) -> bool:
	return bool(channel.get("active", false)) and not str(channel.get("active_id", "")).is_empty()


func _mark_surface_animation_handoff(now_msec: int) -> void:
	surface_animation_handoff_until_msec = maxi(surface_animation_handoff_until_msec, now_msec + 250)


func _surface_animation_handoff_active() -> bool:
	if surface_animation_handoff_until_msec <= Time.get_ticks_msec():
		return false
	ink.note_clock()
	return true


func _surface_animation_redraw_due(delta: float) -> bool:
	surface_animation_redraw_accumulator += maxf(0.0, delta)
	if surface_animation_redraw_accumulator < SURFACE_ANIMATION_INTERVAL_SEC:
		return false
	surface_animation_redraw_accumulator = minf(
		surface_animation_redraw_accumulator - SURFACE_ANIMATION_INTERVAL_SEC,
		SURFACE_ANIMATION_INTERVAL_SEC
	)
	surface_animation_redraw_count += 1
	return true


func _scale_canvas() -> void:
	var scale := _board_scale()
	ink.draw_set_transform(_board_offset(scale), 0.0, Vector2(scale, scale))


func _board_scale() -> float:
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var board_size := _active_board_size()
	return minf(size.x / maxf(1.0, board_size.x), size.y / maxf(1.0, board_size.y))


func _board_offset(scale: float) -> Vector2:
	if scale <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ZERO
	var rendered_size := _active_board_size() * scale
	return (size - rendered_size) * 0.5


func _active_board_size() -> Vector2:
	if state.has("room_focus_size"): return state.room_focus_size
	if _surface_renderer() == "slot_machine" or _surface_renderer() == "card_machine":
		return SLOT_BOARD_SIZE
	return Vector2(BOARD_SIZE)


func _active_board_aspect_ratio() -> float:
	var board_size := _active_board_size()
	if board_size.y <= 0.0:
		return 1.0
	return board_size.x / board_size.y


func _design_rect_to_board(rect: Rect2) -> Rect2:
	if not design_space_active:
		return rect
	return Rect2(active_design_offset + (rect.position + active_design_local_offset) * active_design_scale, rect.size * active_design_scale)


func _touch_hit_rect(rect: Rect2, expand_touch_hit: bool) -> Rect2:
	var board_rect := _design_rect_to_board(rect)
	if not expand_touch_hit:
		return board_rect
	var min_size := SmallScreenPolicyScript.surface_hit_size(small_screen_mode, MIN_SURFACE_TOUCH_HIT_SIZE)
	var next_size := Vector2(maxf(board_rect.size.x, min_size.x), maxf(board_rect.size.y, min_size.y))
	var board_size := _active_board_size()
	next_size.x = minf(next_size.x, board_size.x)
	next_size.y = minf(next_size.y, board_size.y)
	var next_pos := board_rect.get_center() - next_size * 0.5
	next_pos.x = clampf(next_pos.x, 0.0, maxf(0.0, board_size.x - next_size.x))
	next_pos.y = clampf(next_pos.y, 0.0, maxf(0.0, board_size.y - next_size.y))
	return Rect2(next_pos, next_size)


func _hit_rect_from_source(source: Variant) -> Rect2:
	var rect_value: Variant = source
	if typeof(source) == TYPE_DICTIONARY:
		rect_value = (source as Dictionary).get("rect", {})
	if typeof(rect_value) == TYPE_RECT2:
		return _design_rect_to_board(rect_value as Rect2)
	if typeof(rect_value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = rect_value
	var x := float(data.get("x", data.get("left", 0.0)))
	var y := float(data.get("y", data.get("top", 0.0)))
	var width := float(data.get("w", data.get("width", -1.0)))
	var height := float(data.get("h", data.get("height", -1.0)))
	if width < 0.0 and data.has("right"):
		width = float(data.get("right", x)) - x
	if height < 0.0 and data.has("bottom"):
		height = float(data.get("bottom", y)) - y
	return _design_rect_to_board(Rect2(Vector2(x, y), Vector2(maxf(0.0, width), maxf(0.0, height))))


func _screen_to_board(point: Vector2) -> Vector2:
	var scale := _board_scale()
	if scale <= 0.0:
		return point
	return (point - _board_offset(scale)) / scale


func _board_to_screen(point: Vector2) -> Vector2:
	var scale := _board_scale()
	return _board_offset(scale) + point * scale


func _board_rect_to_screen_rect(rect: Rect2, scale: float, offset: Vector2) -> Rect2:
	return Rect2(offset + rect.position * scale, rect.size * scale)


func _update_drunk_distortion_protected_rects() -> void:
	if drunk_distortion_overlay == null or not drunk_distortion_overlay.should_collect_protected_rects():
		return
	# The board list is fresh and contains only Rect2 values. Keep it in
	# board space so unchanged controls need no new projection.
	var protected_rects := _surface_ui_protected_board_rects()
	var projection := [size, _active_board_size(), drunk_distortion_overlay.protected_rect_limit, protected_rects]
	if projection == _last_distortion_projection:
		return
	_last_distortion_projection = projection
	var scale := _board_scale()
	var offset := _board_offset(scale)
	var screen_rects: Array = []
	for rect: Rect2 in protected_rects:
		screen_rects.append(_board_rect_to_screen_rect(rect.grow(5.0), scale, offset))
	drunk_distortion_overlay.set_ui_protected_rects(screen_rects)


func _surface_ui_protected_board_rects() -> Array:
	# The overlay takes the first valid rectangles. Preserve text priority
	# and stop before copying or projecting controls it would discard.
	var limit := maxi(1, drunk_distortion_overlay.protected_rect_limit)
	var protected_rects := surface_text_protected_rects.slice(0, limit)
	if protected_rects.size() >= limit:
		return protected_rects
	for key in ["surface_ui_protected_regions", "surface_hover_ui_protected_regions"]:
		var regions: Variant = state.get(key, [])
		if regions is not Array:
			continue
		for region in regions:
			if region is not Dictionary:
				continue
			if key == "surface_hover_ui_protected_regions" and not _surface_hover_region_matches(region):
				continue
			var rect := _surface_state_rect(region)
			if rect.has_area():
				protected_rects.append(rect)
				if protected_rects.size() >= limit:
					return protected_rects
	for region in hit_regions:
		if region is not Dictionary:
			continue
		var region_rect: Rect2 = region.get("rect", Rect2())
		if region_rect.has_area():
			protected_rects.append(region_rect)
			if protected_rects.size() >= limit:
				return protected_rects
	if bool(state.get("surface_controls_native", false)):
		protected_rects.append(Rect2(776, 22, 86, 34))
		if not bool(state.get("surface_embeds_outcomes", false)) and not bool(state.get("surface_suppresses_game_result_burst", false)) and not str(state.get("result_message", "")).is_empty():
			protected_rects.append(Rect2(560, 266, 316, 36))
	if bool(state.get("has_recent_outcome", false)) and not bool(state.get("surface_embeds_outcomes", false)) and not bool(state.get("surface_suppresses_game_result_burst", false)):
		protected_rects.append(Rect2(250, 70, 400, 54))
	return protected_rects


func _surface_hover_region_matches(region: Dictionary) -> bool:
	var action := str(region.get("action", ""))
	if action.is_empty() or hovered_surface_action != action:
		return false
	var index := int(region.get("index", -1))
	return index < 0 or hovered_surface_index == index


func _surface_state_rect(region: Dictionary) -> Rect2:
	var x := float(region.get("x", region.get("left", 0.0)))
	var y := float(region.get("y", region.get("top", 0.0)))
	var width := float(region.get("w", region.get("width", -1.0)))
	var height := float(region.get("h", region.get("height", -1.0)))
	if width < 0.0 and region.has("right"):
		width = float(region.get("right", x)) - x
	if height < 0.0 and region.has("bottom"):
		height = float(region.get("bottom", y)) - y
	return Rect2(Vector2(x, y), Vector2(maxf(0.0, width), maxf(0.0, height)))


func _resolved_surface_action_binding(action: String, index: int) -> Dictionary:
	var bindings: Dictionary = state.get("surface_action_bindings", {})
	var binding_value: Variant = bindings.get(action, {})
	var binding_missing := typeof(binding_value) != TYPE_DICTIONARY or (binding_value as Dictionary).is_empty()
	if binding_missing and (action == "surface_legal" or action == "surface_cheat"):
		var kind := "legal" if action == "surface_legal" else "cheat"
		binding_value = bindings.get(kind, {})
	if typeof(binding_value) != TYPE_DICTIONARY:
		return {"action": action, "index": index}
	var binding: Dictionary = binding_value
	var resolved_action := str(binding.get("action", action))
	if resolved_action.is_empty():
		resolved_action = action
	return {
		"action": resolved_action,
		"index": int(binding.get("index", index)),
	}


func _set_hovered_surface_region(local_position: Vector2) -> void:
	var board_point := _screen_to_board(local_position)
	for i in range(hit_regions.size() - 1, -1, -1):
		var region: Dictionary = hit_regions[i]
		var rect: Rect2 = region.get("rect", Rect2())
		if rect.has_point(board_point):
			var next_action := str(region.get("action", ""))
			var next_index := int(region.get("index", -1))
			if hovered_surface_action == next_action and hovered_surface_index == next_index:
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				return
			hovered_surface_action = next_action
			hovered_surface_index = next_index
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			queue_redraw()
			if bool(region.get("activate_on_hover", false)):
				var block_reason := _surface_action_block_reason(next_action)
				if not block_reason.is_empty():
					surface_action_blocked.emit(next_action, block_reason)
					return
				var audio_cue := _surface_action_audio_cue(next_action)
				if not audio_cue.is_empty():
					surface_play_audio_cue(audio_cue, {"action": next_action, "index": next_index}, _surface_audio_authority)
				surface_action.emit(next_action, next_index, false)
			return
	if hovered_surface_action.is_empty():
		return
	hovered_surface_action = ""
	hovered_surface_index = -1
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	queue_redraw()


func _hit_region_snapshots() -> Array:
	var snapshots: Array = []
	for region in hit_regions:
		if typeof(region) != TYPE_DICTIONARY:
			continue
		var rect: Rect2 = region.get("rect", Rect2())
		snapshots.append({
			"action": str(region.get("action", "")),
			"index": int(region.get("index", -1)),
			"rect": rect,
			"invisible": bool(region.get("invisible", false)),
		})
	return snapshots


func _rect_snapshot(rect: Rect2) -> Dictionary:
	return {
		"x": rect.position.x,
		"y": rect.position.y,
		"w": rect.size.x,
		"h": rect.size.y,
	}


func _vector_snapshot(value: Vector2) -> Dictionary:
	return {
		"x": value.x,
		"y": value.y,
	}


func _surface_renderer() -> String:
	if uses_foundation_snapshot:
		return str(state.get("surface_renderer", "result"))
	return str(state.get("surface_renderer", game_id))


func _surface_life() -> String:
	return str(state.get("surface_life", _surface_renderer()))


func _surface_cast() -> String:
	return str(state.get("surface_cast", "none"))


func _surface_animation_channel(channel_id: String) -> Dictionary:
	if channel_id.is_empty() or not surface_animation_channels.has(channel_id):
		return {}
	var value: Variant = surface_animation_channels.get(channel_id, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _surface_animation_status_snapshot() -> Dictionary:
	var snapshot := {}
	for channel_id in surface_animation_channels.keys():
		var normalized_id := str(channel_id)
		var channel := _surface_animation_channel(normalized_id)
		snapshot[normalized_id] = {
			"id": normalized_id,
			"active_id": str(channel.get("active_id", "")),
			"active": surface_animation_active(normalized_id),
			"elapsed": surface_elapsed(normalized_id),
			"progress": surface_animation_progress(normalized_id),
			"duration": surface_animation_duration(normalized_id),
			"time_scale": _channel_time_scale(channel),
			"duration_msec": int(channel.get("duration_msec", 0)),
			"started_msec": int(channel.get("started_msec", 0)),
			"elapsed_offset_msec": int(channel.get("elapsed_offset_msec", 0)),
			"metadata": JsonCoerceScript._copy_dict(channel.get("metadata", {})),
		}
	return snapshot


func _surface_action_blocked(action: String) -> bool:
	return not _surface_action_block_reason(action).is_empty()


func _surface_action_block_reason(action: String) -> String:
	# Reject stale hits before the next redraw.
	if surface_exit_pending and action == "surface_back":
		return "Leaving..."
	for block_value in JsonCoerceScript._dictionary_array(state.get("surface_action_blocks", [])):
		var block: Dictionary = block_value
		var blocked_action := str(block.get("action", ""))
		if blocked_action != action:
			var blocked_actions := JsonCoerceScript._raw_string_array(block.get("actions", []))
			if not blocked_actions.has(action):
				continue
		var channel_id := str(block.get("while_animation", ""))
		if not channel_id.is_empty() and not surface_animation_active(channel_id):
			continue
		var unless_flag := str(block.get("unless_state_flag", ""))
		if not unless_flag.is_empty() and bool(state.get(unless_flag, false)):
			continue
		var reason := str(block.get("reason", ""))
		return reason if not reason.is_empty() else "That control is waiting on the current reveal. Let the table finish."
	return ""


func _surface_audio_spec() -> Dictionary:
	var audio_value: Variant = state.get("surface_audio", {})
	return audio_value as Dictionary if typeof(audio_value) == TYPE_DICTIONARY else {}


func _surface_action_audio_cue(action: String) -> String:
	var audio := _surface_audio_spec()
	var action_cues_value: Variant = audio.get("action_cues", {})
	var action_cues: Dictionary = action_cues_value as Dictionary if typeof(action_cues_value) == TYPE_DICTIONARY else {}
	if not action_cues.has(action):
		return ""
	var cue_value: Variant = action_cues.get(action, "")
	if typeof(cue_value) == TYPE_DICTIONARY:
		return str((cue_value as Dictionary).get("cue_id", ""))
	return str(cue_value)


func _draw_game_surface_unavailable() -> void:
	hit_regions.clear()
	surface_label_centered("Game surface unavailable", Rect2(200, 120, 500, 42), 20, C_SOFT)
	_draw_surface_back_control(Rect2(407, 184, 86, 34))


func _draw_foundation_play_overlay() -> void:
	if not uses_foundation_snapshot:
		return
	if _surface_renderer() in ["slot_machine", "coin_pusher"]:
		return
	if bool(state.get("surface_controls_native", false)):
		var back_rect := Rect2(776, 22, 86, 34)
		if _surface_renderer() == "card_machine":
			back_rect = Rect2(806, 22, 86, 34)
		var authored_back_rect: Variant = state.get("surface_back_rect", {})
		if typeof(authored_back_rect) == TYPE_DICTIONARY:
			var authored: Dictionary = authored_back_rect
			var candidate := Rect2(
				float(authored.get("x", back_rect.position.x)),
				float(authored.get("y", back_rect.position.y)),
				float(authored.get("w", back_rect.size.x)),
				float(authored.get("h", back_rect.size.y))
			)
			if candidate.has_area():
				back_rect = candidate
		_draw_surface_back_control(back_rect)
		if bool(state.get("surface_embeds_outcomes", false)) or bool(state.get("surface_suppresses_game_result_burst", false)):
			return
		var message := str(state.get("result_message", ""))
		if not message.is_empty():
			ink.draw_rect(Rect2(560, 266, 316, 36), Color(0.02, 0.02, 0.05, 0.76))
			ink.draw_rect(Rect2(560, 266, 316, 36), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.22), false, 1)
			var bankroll_delta := int(state.get("bankroll_delta", 0))
			var suspicion_delta := int(state.get("suspicion_delta", 0))
			var result_text := message.left(32)
			if bankroll_delta != 0 or suspicion_delta != 0:
				result_text = "%s  $%+d / heat %+d" % [result_text.left(18), bankroll_delta, suspicion_delta]
			surface_label(result_text.left(34), Vector2(572, 289), 14, C_WHITE)
		return


func _draw_surface_back_control(rect: Rect2) -> void:
	if surface_exit_pending:
		ink.draw_rect(rect, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.14))
		ink.draw_rect(rect, C_SOFT, false, 1)
		surface_label_centered("LEAVING...", rect, 14, C_SOFT)
		return
	var hovered := surface_region_hovered("surface_back")
	var fill := Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.24 if hovered else 0.14)
	ink.draw_rect(rect, fill)
	ink.draw_rect(rect, C_WHITE if hovered else C_CYAN, false, 2 if hovered else 1)
	surface_label("LEAVE", rect.position + Vector2(14, 23), 16, C_CYAN)
	if hovered:
		surface_draw_ready_badge(rect, "BACK")
	surface_add_hit(rect, "surface_back")


## Says why a control did nothing, right where it was pressed.
func show_refusal(text: String, action: String, index: int) -> void:
	var spot := Rect2(_active_board_size() * 0.5, Vector2.ZERO)
	for region: Dictionary in hit_regions:
		if region.action == action:
			spot = region.rect
			if region.index == index:
				break
	refusal = {"text": text, "spot": spot, "age": 0.0}
	queue_redraw()


func _draw_refusal() -> void:
	if refusal.is_empty():
		return
	var fade := 1.0 if reduce_motion else 1.0 - smoothstep(0.75, 1.0, float(refusal.age) / REFUSAL_SECONDS)
	var card := Rect2(refusal.spot.get_center() - Vector2(88, refusal.spot.size.y * 0.5 + 32), Vector2(176, 26))
	card.position = card.position.clamp(Vector2(4, 4), _active_board_size() - card.size - Vector2(4, 4))
	ink.draw_rect(card, Color(0.04, 0.03, 0.08, fade))
	ink.draw_rect(card, Color(C_PINK_2, fade), false, 1)
	surface_label_centered_plain(refusal.text, card, 13, Color(C_WHITE, fade))


func _draw_foundation_result_burst() -> void:
	if not uses_foundation_snapshot:
		return
	if not bool(state.get("has_recent_outcome", false)):
		return
	if bool(state.get("surface_embeds_outcomes", false)) or bool(state.get("surface_suppresses_game_result_burst", false)):
		return
	var message := str(state.get("outcome_message", state.get("result_message", "")))
	var bankroll_delta := int(state.get("outcome_bankroll_delta", state.get("bankroll_delta", 0)))
	var suspicion_delta := int(state.get("outcome_suspicion_delta", state.get("suspicion_delta", 0)))
	if message.is_empty() and bankroll_delta == 0 and suspicion_delta == 0:
		return
	var accent := C_CYAN
	if suspicion_delta > 0:
		accent = C_PINK_2
	elif bankroll_delta < 0:
		accent = C_ORANGE
	elif bankroll_delta > 0:
		accent = C_TEAL
	var pulse := 0.28 + absf(sin(flicker * 5.0)) * 0.18
	var panel := Rect2(250, 70, 400, 54)
	ink.draw_rect(panel, Color(0.0, 0.0, 0.0, 0.72))
	ink.draw_rect(panel, Color(accent.r, accent.g, accent.b, 0.72), false, 2)
	ink.draw_rect(Rect2(panel.position - Vector2(6, 6), panel.size + Vector2(12, 12)), Color(accent.r, accent.g, accent.b, pulse), false, 2)
	var delta_text := ""
	if bankroll_delta != 0:
		delta_text += "Bankroll %+d" % bankroll_delta
	if suspicion_delta != 0:
		if not delta_text.is_empty():
			delta_text += "  "
		delta_text += "Heat %+d" % suspicion_delta
	if delta_text.is_empty():
		delta_text = "Outcome"
	surface_label(message.left(44), panel.position + Vector2(12, 22), 13, C_WHITE)
	surface_label(delta_text.left(36), panel.position + Vector2(12, 42), 12, accent)


func _draw_pressure_overlay() -> void:
	var level := clampi(int(state.get("suspicion_level", 0)), 0, 100)
	var elapsed := 0.0 if reduce_motion else flicker
	if state.get("surface_extends_to_stage", false):
		var stage := surface_table_stage()
		var scale := _board_scale()
		ink.draw_set_transform(_board_offset(scale) + stage.position * scale, 0.0, Vector2.ONE * scale)
		HeatFeedbackVisualsScript.draw_police_pressure(ink, stage.size, level, elapsed)
		_scale_canvas()
		return
	HeatFeedbackVisualsScript.draw_police_pressure(ink, _active_board_size(), level, elapsed)


func _draw_drunk_overlay() -> void:
	_draw_drunk_overlay_on(ink)


func _draw_drunk_overlay_on(canvas) -> void:
	if drunk_effect_mode != "classic":
		return
	var level := clampi(int(state.get("drunk_level", 0)), 0, 100)
	if level < 12:
		return
	var board_size := _active_board_size()
	var normalized := clampf(float(level - 12) / 88.0, 0.0, 1.0)
	var alpha := 0.018 + pow(normalized, 1.25) * 0.070
	canvas.draw_rect(Rect2(Vector2.ZERO, board_size), Color(0.08, 0.04, 0.13, alpha))
	var spacing := 18
	var phase := int(fmod(flicker * 10.0, float(spacing)))
	for y in range(-spacing + phase, int(ceil(board_size.y)) + spacing, spacing):
		var color := C_PINK_2 if int(y / spacing) % 2 == 0 else C_CYAN
		canvas.draw_rect(Rect2(0, y, board_size.x, 2), Color(color.r, color.g, color.b, alpha * 1.55))
		if level >= 45:
			canvas.draw_rect(Rect2(0, y + 6, board_size.x, 1), Color(color.r, color.g, color.b, alpha * 0.85))

# Table art calls these on the canvas, so they lead to the painter. Only calls
# on an untyped variable reach them. Typed ones would draw below all other art.

@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_set_transform(position: Vector2, rotation: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	ink.draw_set_transform(position, rotation, scale)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_set_transform_matrix(transform: Transform2D) -> void:
	ink.draw_set_transform_matrix(transform)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_rect(rect, color, filled, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_line(from: Vector2, to: Vector2, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_line(from, to, color, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_circle(position: Vector2, radius: float, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_circle(position, radius, color, filled, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_arc(center, radius, start_angle, end_angle, point_count, color, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_polyline(points: PackedVector2Array, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_polyline(points, color, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_multiline(points: PackedVector2Array, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	ink.draw_multiline(points, color, width, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float = -1.0, dash: float = 2.0, aligned: bool = true, antialiased: bool = false) -> void:
	ink.draw_dashed_line(from, to, color, width, dash, aligned, antialiased)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_colored_polygon(points: PackedVector2Array, color: Color, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	ink.draw_colored_polygon(points, color, uvs, texture)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_polygon(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	ink.draw_polygon(points, colors, uvs, texture)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_primitive(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, texture: Texture2D = null) -> void:
	ink.draw_primitive(points, colors, uvs, texture)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_texture(texture: Texture2D, position: Vector2, modulate: Color = Color.WHITE) -> void:
	ink.draw_texture(texture, position, modulate)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool, modulate: Color = Color.WHITE, transpose: bool = false) -> void:
	ink.draw_texture_rect(texture, rect, tile, modulate, transpose)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_texture_rect_region(texture: Texture2D, rect: Rect2, source: Rect2, modulate: Color = Color.WHITE, transpose: bool = false, clip_uv: bool = true) -> void:
	ink.draw_texture_rect_region(texture, rect, source, modulate, transpose, clip_uv)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, modulate: Color = Color.WHITE, justification_flags: int = 3, direction: TextServer.Direction = TextServer.DIRECTION_AUTO, orientation: TextServer.Orientation = TextServer.ORIENTATION_HORIZONTAL, oversampling: float = 0.0) -> void:
	ink.draw_string(font, position, text, alignment, width, font_size, modulate, justification_flags, direction, orientation, oversampling)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_multiline_string(font: Font, position: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, max_lines: int = -1, modulate: Color = Color.WHITE, break_flags: int = 3, justification_flags: int = 3, direction: TextServer.Direction = TextServer.DIRECTION_AUTO, orientation: TextServer.Orientation = TextServer.ORIENTATION_HORIZONTAL, oversampling: float = 0.0) -> void:
	ink.draw_multiline_string(font, position, text, alignment, width, font_size, max_lines, modulate, break_flags, justification_flags, direction, orientation, oversampling)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_style_box(style_box: StyleBox, rect: Rect2) -> void:
	ink.draw_style_box(style_box, rect)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_mesh(mesh: Mesh, texture: Texture2D, transform: Transform2D = Transform2D.IDENTITY, modulate: Color = Color.WHITE) -> void:
	ink.draw_mesh(mesh, texture, transform, modulate)


@warning_ignore("native_method_override", "shadowed_variable_base_class")
func draw_multimesh(multimesh: MultiMesh, texture: Texture2D) -> void:
	ink.draw_multimesh(multimesh, texture)
