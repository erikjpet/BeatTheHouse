extends RefCounted

const ProceduralMusicPlayerScript := preload("res://scripts/ui/procedural_music_player.gd")
const WEB_AUDIO_UNLOCK_REFRESH_ATTEMPTS := 4
const WEB_AUDIO_UNLOCK_REFRESH_DELAY_SECONDS := 0.20

var app: FoundationMain
var crt_music_owner_active := false
var rush_music_owner: AudioStreamPlayer
var web_audio_unlock_refresh_scheduled := false
var web_audio_unlock_refresh_count := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func ensure_music() -> void:
	if app.procedural_music_player != null:
		return
	app.procedural_music_player = ProceduralMusicPlayerScript.new()
	app.procedural_music_player.audio_calm = app.user_settings != null and bool(app.user_settings.audio_calm)
	app.procedural_music_player.authored_phrase_event.connect(_on_authored_music_phrase_event)
	app.procedural_music_player.authored_arrangement_selected.connect(_on_authored_music_arrangement_selected)
	app.procedural_music_player.music_outcome_scheduled.connect(_on_music_outcome_scheduled)
	app.add_child(app.procedural_music_player)


# Rush spans several deals. Keep room refreshes and delayed browser unlocks
# from restarting the underlying score between turns.
func claim_rush_music(owner: AudioStreamPlayer) -> void:
	if rush_music_owner == owner:
		return
	if is_instance_valid(rush_music_owner):
		rush_music_owner.stop()
	rush_music_owner = owner
	if is_instance_valid(app.procedural_music_player):
		app.procedural_music_player.stop()


func release_rush_music(owner: AudioStreamPlayer) -> void:
	if rush_music_owner != owner:
		return
	rush_music_owner = null
	if app.is_inside_tree() and not app.is_queued_for_deletion() and is_instance_valid(app.procedural_music_player):
		update_music()


func update_music() -> void:
	if is_instance_valid(rush_music_owner):
		return
	if _crt_menu_audio_active():
		play_crt_menu_music()
		return
	release_crt_menu_music()
	if app.current_screen == FoundationMain.SCREEN_START:
		play_main_menu_music()
		return
	if app.run_state == null:
		if app.procedural_music_player != null:
			app.procedural_music_player.stop()
		return
	ensure_music()
	ensure_run_music_arrangement_state()
	app.procedural_music_player.play_for_environment_state(app.run_state.current_environment, app.run_state.suspicion_level(), music_fx_state_snapshot())


func play_main_menu_music() -> void:
	if is_instance_valid(rush_music_owner):
		return
	if _crt_menu_audio_active():
		play_crt_menu_music()
		return
	release_crt_menu_music()
	ensure_music()
	if app.procedural_music_player != null:
		app.procedural_music_player.play_main_menu_theme()


func _crt_menu_audio_active() -> bool:
	return app._crt_practice_active() and app.current_screen == FoundationMain.SCREEN_CRT


func play_crt_menu_music() -> void:
	if is_instance_valid(rush_music_owner):
		return
	ensure_music()
	if app.procedural_music_player == null:
		return
	if not crt_music_owner_active:
		app.procedural_music_player.stop()
		crt_music_owner_active = true
	app.procedural_music_player.play_crt_practice_theme()


func release_crt_menu_music() -> void:
	if not crt_music_owner_active:
		return
	crt_music_owner_active = false
	if app.procedural_music_player != null:
		app.procedural_music_player.stop()


func crt_origin_music_state() -> Dictionary:
	if app.procedural_music_player == null:
		return {}
	return {
		"tempo": app.procedural_music_player.adaptive_tempo_save_state(),
		"choreography": app.procedural_music_player.music_choreography_save_state(),
		"arrangement": app.run_state.music_arrangement_state.duplicate(true) if app.run_state != null else {},
	}


func restore_crt_origin_music_state(state: Dictionary) -> void:
	if app.procedural_music_player == null or state.is_empty():
		return
	app.procedural_music_player.sync_adaptive_tempo_state(FoundationMain.JsonCoerceScript._copy_dict(state.get("tempo", {})))
	app.procedural_music_player.sync_music_choreography_state(FoundationMain.JsonCoerceScript._copy_dict(state.get("choreography", {})))
	app.procedural_music_player.sync_authored_arrangement_state(FoundationMain.JsonCoerceScript._copy_dict(state.get("arrangement", {})))


func on_crt_user_selection_changed(game_id: String) -> void:
	if _crt_menu_audio_active() and GameModuleRegistry.implemented_game_ids(app.library).has(game_id):
		play_environment_cue("crt_move", -1.0, "crt_practice_console")


func on_crt_launch_accepted(game_id: String) -> void:
	if app._crt_practice_active() and app.dev_game_test_mode and app.current_game != null and app.current_game.get_id() == game_id:
		play_environment_cue("crt_select", -1.0, "crt_practice_console")


func is_web_audio_unlock_gesture(event: InputEvent) -> bool:
	if not OS.has_feature("web"):
		return false
	var mouse_event := event as InputEventMouseButton
	if mouse_event != null:
		return mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
	var touch_event := event as InputEventScreenTouch
	if touch_event != null:
		return touch_event.pressed
	var key_event := event as InputEventKey
	if key_event != null:
		return key_event.pressed and not key_event.echo
	return false


func schedule_web_audio_unlock_refresh() -> void:
	if web_audio_unlock_refresh_scheduled or not _needs_web_music_start():
		return
	web_audio_unlock_refresh_scheduled = true
	web_audio_unlock_refresh_count = 0
	app.call_deferred("_run_web_audio_unlock_refresh")


func _needs_web_music_start() -> bool:
	if is_instance_valid(rush_music_owner):
		return false
	return app.procedural_music_player == null or app.procedural_music_player.needs_web_music_start()


func run_web_audio_unlock_refresh() -> void:
	if not OS.has_feature("web") or not _needs_web_music_start():
		web_audio_unlock_refresh_scheduled = false
		return
	if app.procedural_music_player != null and _crt_menu_audio_active():
		play_crt_menu_music()
		app.procedural_music_player.refresh_after_web_audio_unlock(app.procedural_music_player.crt_practice_theme_environment(), 0, {})
	elif app.procedural_music_player != null and app.current_screen == FoundationMain.SCREEN_START:
		app.procedural_music_player.refresh_after_web_audio_unlock(app.procedural_music_player.main_menu_theme_environment(), 0, {})
	elif app.procedural_music_player != null and app.run_state != null:
		app.procedural_music_player.refresh_after_web_audio_unlock(app.run_state.current_environment, app.run_state.suspicion_level(), music_fx_state_snapshot())
	web_audio_unlock_refresh_count += 1
	if web_audio_unlock_refresh_count >= WEB_AUDIO_UNLOCK_REFRESH_ATTEMPTS:
		web_audio_unlock_refresh_scheduled = false
		return
	var tree := app.get_tree()
	if tree == null:
		web_audio_unlock_refresh_scheduled = false
		return
	var timer := tree.create_timer(WEB_AUDIO_UNLOCK_REFRESH_DELAY_SECONDS)
	timer.timeout.connect(Callable(app, "_run_web_audio_unlock_refresh"), CONNECT_ONE_SHOT)


func music_fx_state_snapshot() -> Dictionary:
	if app.run_state == null:
		return {}
	var environment := app.run_state.current_environment
	var visual_context: Dictionary = FoundationMain.JsonCoerceScript._copy_dict(environment.get("visual_context", {}))
	var watch_status: Dictionary = app.run_state.pit_boss_watch_status(environment)
	var objective_status: Dictionary = app.run_state.demo_objective_status(environment)
	var forced_threshold := clampi(int(objective_status.get("forced_showdown_heat_threshold", 95)), 0, 100)
	var staff_attention: Dictionary = app.run_state.grand_casino_staff_attention_status(environment, forced_threshold)
	var scene_type := str(visual_context.get("scene_type", environment.get("kind", ""))).strip_edges()
	var boss_floor := str(environment.get("kind", "")).strip_edges() == "boss" or scene_type == "boss"
	var debt_status := _music_debt_pressure_snapshot()
	var win_status := _music_win_momentum_snapshot()
	return {
		"heat": app.run_state.suspicion_level(),
		"suspicion_level": app.run_state.suspicion_level(),
		"drunk_level": app.run_state.drunk_level,
		"alcoholic_level": app.run_state.alcoholic_level,
		"alcohol_tier": _music_alcohol_tier(app.run_state.drunk_level),
		"pit_boss_watch": watch_status,
		"watch_active": bool(watch_status.get("active", false)),
		"watched": bool(watch_status.get("watched", false)),
		"staff_attention": staff_attention,
		"staff_attention_active": bool(staff_attention.get("active", false)),
		"showdown_pending": bool(objective_status.get("showdown_pending", false)),
		"showdown_active": bool(objective_status.get("showdown_active", false)),
		"boss_floor": boss_floor,
		"environment": _music_environment_payload(environment),
		"visual_context": visual_context,
		"scene_type": scene_type,
		"room_scale": _music_room_scale_for_visual_context(visual_context, environment),
		"bankroll": app._presented_bankroll(),
		"economy": app.run_state.economy(),
		"bankroll_pressure": _music_bankroll_pressure_amount(),
		"debt": debt_status.get("debt", []),
		"debt_count": int(debt_status.get("debt_count", 0)),
		"overdue_debt_count": int(debt_status.get("overdue_debt_count", 0)),
		"overdue_debt": bool(debt_status.get("overdue_debt", false)),
		"win_streak": int(win_status.get("win_streak", 0)),
		"big_win": bool(win_status.get("big_win", false)),
		"big_win_bars_remaining": int(win_status.get("big_win_bars_remaining", 0)),
		"big_win_event_token": str(win_status.get("big_win_event_token", "")),
		"last_bankroll_delta": int(win_status.get("last_bankroll_delta", 0)),
		"run_seed": app.run_state.seed_value,
		"music_visit_id": str(app.run_state.music_arrangement_state.get("visit_id", "")),
		"music_arrangement_state": app.run_state.music_arrangement_state.duplicate(true),
	}


func ensure_run_music_arrangement_state() -> void:
	if app.run_state == null or app.library == null:
		return
	var profile := FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("music_profile", {}))
	var track_id := str(profile.get("authored_track_id", "")).strip_edges()
	if track_id.is_empty():
		return
	var entry := app.library.music_track(track_id)
	var recipes_value: Variant = entry.get("arrangement_recipes", [])
	if typeof(recipes_value) != TYPE_ARRAY or (recipes_value as Array).is_empty() or typeof((recipes_value as Array)[0]) != TYPE_DICTIONARY:
		return
	var recipe: Dictionary = (recipes_value as Array)[0]
	var sections := FoundationMain.JsonCoerceScript._raw_string_array(recipe.get("sections", []))
	if sections.is_empty():
		return
	app.run_state.ensure_music_arrangement_state(track_id, str(recipe.get("id", "")), str(sections[0]))


func _on_authored_music_phrase_event(event: Dictionary) -> void:
	if app.run_state == null or app.library == null:
		return
	var track_id := str(event.get("track_id", "")).strip_edges()
	var recipe_id := str(event.get("recipe_id", "")).strip_edges()
	var entry := app.library.music_track(track_id)
	var recipes_value: Variant = entry.get("arrangement_recipes", [])
	if typeof(recipes_value) != TYPE_ARRAY:
		return
	for recipe_value in recipes_value as Array:
		if typeof(recipe_value) != TYPE_DICTIONARY:
			continue
		var recipe: Dictionary = recipe_value
		if str(recipe.get("id", "")) != recipe_id:
			continue
		var phrase_event := event.duplicate(true)
		phrase_event["event_token"] = "%s:%s" % [str(app.run_state.music_arrangement_state.get("visit_id", "")), str(event.get("event_token", ""))]
		var state := app.run_state.advance_music_arrangement_phrase(track_id, recipe_id, FoundationMain.JsonCoerceScript._copy_array(recipe.get("sections", [])), phrase_event, FoundationMain.JsonCoerceScript._copy_dict(recipe.get("role_policies", {})))
		if bool(state.get("event_accepted", false)):
			update_music()
		return


func _on_authored_music_arrangement_selected(selection: Dictionary) -> void:
	if app.run_state == null:
		return
	app.run_state.remember_music_arrangement_selection(str(selection.get("track_id", "")), FoundationMain.JsonCoerceScript._copy_dict(selection.get("selected_variant_ids", {})), FoundationMain.JsonCoerceScript._copy_dict(selection.get("selected_role_epochs", {})))


func _music_environment_payload(environment: Dictionary) -> Dictionary:
	return {
		"id": str(environment.get("id", "")),
		"name": str(environment.get("name", "")),
		"display_name": str(environment.get("display_name", environment.get("name", ""))),
		"archetype_id": str(environment.get("archetype_id", "")),
		"kind": str(environment.get("kind", "")),
		"tier": str(environment.get("tier", "")),
		"mood": str(environment.get("mood", "")),
		"visual_context": FoundationMain.JsonCoerceScript._copy_dict(environment.get("visual_context", {})),
		"music_profile": FoundationMain.JsonCoerceScript._copy_dict(environment.get("music_profile", {})),
		"security_profile": FoundationMain.JsonCoerceScript._copy_dict(environment.get("security_profile", {})),
	}


func _music_alcohol_tier(drunk_level: int) -> int:
	if drunk_level >= 71:
		return 3
	if drunk_level >= 46:
		return 2
	if drunk_level >= 12:
		return 1
	return 0


func _music_room_scale_for_visual_context(visual_context: Dictionary, environment: Dictionary) -> float:
	if visual_context.has("room_scale"):
		return clampf(float(visual_context.get("room_scale", 0.35)), 0.0, 1.0)
	if visual_context.has("scale"):
		return clampf(float(visual_context.get("scale", 0.35)), 0.0, 1.0)
	var tier := clampi(int(environment.get("tier", 1)), 0, 3)
	var kind := str(environment.get("kind", "")).strip_edges().to_lower()
	var room_scale := 0.26 + (float(tier) * 0.14)
	if kind.find("casino") != -1:
		room_scale += 0.08
	if kind.find("club") != -1:
		room_scale += 0.06
	if kind.find("shop") != -1:
		room_scale -= 0.08
	if kind.find("boss") != -1:
		room_scale = maxf(room_scale, 0.82)
	return clampf(room_scale, 0.18, 0.90)


func _music_bankroll_pressure_amount() -> float:
	if app.run_state == null:
		return 0.0
	var bankroll := maxi(0, app._presented_bankroll())
	var cash_pressure := clampf(float(70 - bankroll) / 70.0, 0.0, 1.0)
	if app.presented_bankroll_hold_active:
		return cash_pressure
	var economy := app.run_state.economy()
	if economy == "insolvent":
		return 1.0
	if economy == "distressed":
		return maxf(cash_pressure, 0.78)
	if economy == "volatile":
		return maxf(cash_pressure, 0.55)
	return cash_pressure


func _music_debt_pressure_snapshot() -> Dictionary:
	var active_count := 0
	var overdue_count := 0
	var debt_entries: Array = []
	if app.run_state == null:
		return {"debt": debt_entries, "debt_count": active_count, "overdue_debt_count": overdue_count, "overdue_debt": false}
	for debt_value in FoundationMain.JsonCoerceScript._copy_array(app.run_state.debt):
		if typeof(debt_value) != TYPE_DICTIONARY:
			continue
		var debt_data: Dictionary = debt_value
		var status := str(debt_data.get("status", "active")).strip_edges().to_lower()
		if status == "paid":
			continue
		active_count += 1
		if status == "overdue" or status == "favor_due":
			overdue_count += 1
		debt_entries.append({
			"id": str(debt_data.get("id", "")),
			"lender_id": str(debt_data.get("lender_id", "")),
			"status": status,
			"balance": int(debt_data.get("balance", 0)),
		})
	return {
		"debt": debt_entries,
		"debt_count": active_count,
		"overdue_debt_count": overdue_count,
		"overdue_debt": overdue_count > 0,
	}


func _music_win_momentum_snapshot() -> Dictionary:
	var result := {
		"win_streak": 0,
		"big_win": false,
		"big_win_bars_remaining": 0,
		"big_win_event_token": "",
		"last_bankroll_delta": 0,
	}
	if app.run_state == null or app.presented_bankroll_hold_active:
		return result
	var streak := 0
	var captured_latest := false
	for index in range(app.run_state.story_log.size() - 1, -1, -1):
		var entry_value: Variant = app.run_state.story_log[index]
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		if str(entry.get("type", "")) != "game_action":
			continue
		var delta := int(entry.get("bankroll_delta", 0))
		if not captured_latest:
			result["last_bankroll_delta"] = delta
			result["big_win"] = delta >= 50
			result["big_win_event_token"] = "%d:%s:%s:%d" % [index, str(entry.get("game_id", entry.get("source_id", "game"))), str(entry.get("action_id", "action")), delta]
			captured_latest = true
		if delta > 0:
			streak += 1
			continue
		break
	var scheduled_outcome: Dictionary = app.last_game_result.get("music_outcome_schedule", {}) as Dictionary if typeof(app.last_game_result.get("music_outcome_schedule", {})) == TYPE_DICTIONARY else {}
	if str(scheduled_outcome.get("outcome_class", "")) == "big_win" and not str(scheduled_outcome.get("event_token", "")).is_empty():
		result["big_win"] = true
		result["big_win_event_token"] = str(scheduled_outcome.get("event_token", ""))
	result["win_streak"] = streak
	return result


func schedule_game_result_music_outcome(result: Dictionary, action_id: String) -> void:
	if app.procedural_music_player == null or app.run_state == null or result.is_empty() or app.presented_bankroll_hold_active:
		return
	if bool(result.get("suppress_music_outcome", false)):
		return
	var delta := _music_result_bankroll_delta(result)
	var outcome_class := "neutral"
	var result_outcome := str(result.get("outcome", result.get("slot_classification", ""))).strip_edges().to_lower()
	if delta >= 50 or result_outcome.find("jackpot") >= 0 or result_outcome.find("grand") >= 0:
		outcome_class = "big_win"
	elif delta > 0 or bool(result.get("won", false)):
		outcome_class = "small_win"
	elif delta < 0 or result_outcome in ["lose", "loss"]:
		outcome_class = "loss"
	elif result_outcome in ["push", "carry", "tie"]:
		outcome_class = "push"
	var game_id := str(result.get("game_id", result.get("source_id", app.current_game.get_id() if app.current_game != null else "game")))
	var resolved_action_id := str(result.get("action_id", action_id))
	var action_index := int(app.run_state.event_cadence.get("action_index", 0))
	var explicit_token := str(result.get("music_event_token", result.get("outcome_event_token", ""))).strip_edges()
	var token := explicit_token if not explicit_token.is_empty() else "%s:%d:%s:%s:%d" % [str(app.run_state.seed_value), action_index, game_id, resolved_action_id, app.run_state.story_log.size()]
	var tier := str(result.get("tier", "")).strip_edges().to_lower()
	var attribution_value: Variant = result.get("win_attribution", {})
	if tier.is_empty() and typeof(attribution_value) == TYPE_DICTIONARY:
		tier = str((attribution_value as Dictionary).get("tier", "")).strip_edges().to_lower()
	if tier.is_empty():
		tier = "jackpot" if outcome_class == "big_win" else "standard"
	var schedule: Dictionary = app.procedural_music_player.schedule_music_outcome_event({
		"event_token": token,
		"outcome_class": outcome_class,
		"magnitude": absi(delta),
		"tier": tier,
		"source_game": game_id,
		"result_time": app.run_state.game_clock_minutes,
		"requested_quantization": str(result.get("music_quantization", "")),
	})
	if not schedule.is_empty():
		app.last_game_result["music_outcome_schedule"] = schedule


func _music_result_bankroll_delta(result: Dictionary) -> int:
	# A Craps point can move a stake onto the felt without losing it.
	if result.get("game_id") == "craps" and result.has("outcome_bankroll_delta"):
		return int(result.outcome_bankroll_delta)
	var deltas: Dictionary = result.get("deltas", {}) as Dictionary if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	return int(result.get("bankroll_delta", deltas.get("bankroll_delta", result.get("slot_net", 0))))


func _on_music_outcome_scheduled(schedule: Dictionary) -> void:
	app.last_music_outcome_schedule = schedule.duplicate(true)


func _schedule_surface_music_event(outcome_class: String, cue_id: String, context: Dictionary) -> Dictionary:
	if app.procedural_music_player == null:
		return {}
	var action_index := int(app.run_state.event_cadence.get("action_index", 0)) if app.run_state != null else 0
	var scene: Dictionary = FoundationMain.JsonCoerceScript._copy_dict(context.get("feature_scene", {}))
	var marker := str(context.get("marker", context.get("normalized_event_id", cue_id))).strip_edges()
	var scene_id := str(scene.get("scene_id", scene.get("mode", "feature"))).strip_edges()
	var token := "%d:%s:%s:%s" % [action_index, scene_id, cue_id, marker]
	return app.procedural_music_player.schedule_music_outcome_event({
		"event_token": token,
		"outcome_class": outcome_class,
		"magnitude": maxf(0.0, float(context.get("award", context.get("magnitude", 0.0)))),
		"tier": str(context.get("tier", "feature")),
		"source_game": app.current_game.get_id() if app.current_game != null else str(context.get("source_game", "feature")),
		"result_time": app.run_state.game_clock_minutes if app.run_state != null else 0,
		"cue_id": cue_id,
	})


func stop_procedural_music() -> void:
	if app.procedural_music_player != null:
		app.procedural_music_player.stop()
	app.last_music_outcome_schedule = {}


func sync_surface_feature_music_state(surface_state: Dictionary) -> void:
	# The music player needs the scene ID and mix settings on every tick.
	# Leave the bonus history, coin records and sound cues on the surface.
	var scene_value: Variant = surface_state.get("slot_feature_scene")
	var feature_scene: Dictionary = scene_value if scene_value is Dictionary else {}
	var music_value: Variant = feature_scene.get("feature_music")
	var music: Dictionary = music_value if music_value is Dictionary else {}
	var feature_music_active := bool(feature_scene.get("active", false)) and not music.is_empty() and bool(music.get("loop", false))
	var should_duck := feature_music_active and bool(music.get("duck_background_music", false))
	if app.procedural_music_player != null:
		app.procedural_music_player.update_feature_music_state({
			"active": feature_music_active,
			"scene_id": feature_scene.get("scene_id", feature_scene.get("mode", "")),
			"feature_music": music,
			"duck_background_music": should_duck,
		})
	_set_surface_feature_music_state(feature_music_active, should_duck)


func _set_surface_feature_music_state(active: bool, ducking: bool) -> void:
	var was_active := app.surface_feature_music_active
	var was_ducking := app.surface_feature_music_ducking
	if was_active == active and was_ducking == ducking:
		return
	app.surface_feature_music_active = active
	app.surface_feature_music_ducking = ducking
	if app.procedural_music_player != null and was_active and not active:
		app.procedural_music_player.stop_feature_music()
		_schedule_surface_music_event("feature_end", "feature_end", {"marker": "feature_end"})
	if was_ducking and not ducking:
		update_music()


func stop_surface_feature_music() -> void:
	var was_active := app.surface_feature_music_active
	var was_ducking := app.surface_feature_music_ducking
	app.surface_feature_music_active = false
	app.surface_feature_music_ducking = false
	if app.procedural_music_player != null:
		app.procedural_music_player.stop_feature_music()
		if was_active:
			_schedule_surface_music_event("feature_end", "feature_end", {"marker": "feature_stop"})
	if was_ducking:
		update_music()


func play_surface_command_audio(command: Dictionary, fallback_index: int) -> void:
	if app.game_surface_canvas == null:
		return
	bind_game_surface_audio_authority()
	if app.current_game != null and app.current_game.get_id() == "scratch_tickets":
		if app.game_surface_canvas.play_scratch_material(command, app._game_surface_audio_authority):
			return
	var loop_stop := str(command.get("surface_audio_loop_stop", "")).strip_edges()
	if not loop_stop.is_empty():
		app.game_surface_canvas.surface_stop_audio_loop(loop_stop, app._game_surface_audio_authority)
	var loop_start := str(command.get("surface_audio_loop_start", "")).strip_edges()
	if not loop_start.is_empty():
		app.game_surface_canvas.surface_start_audio_loop(loop_start, float(command.get("surface_audio_loop_volume_db", -10.0)), float(command.get("surface_audio_loop_pitch", 1.0)), app._game_surface_audio_authority)
	_play_surface_cue(command, true, fallback_index)


func play_result_surface_audio_cue(result: Dictionary) -> void:
	if app.game_surface_canvas == null or result.is_empty() or not bool(result.get("ok", false)):
		return
	if app.presented_bankroll_hold_active and bool(result.get("hold_surface_audio_for_presentation", false)):
		return
	bind_game_surface_audio_authority()
	_play_surface_cue(result)


func _play_surface_cue(data: Dictionary, from_command: bool = false, fallback_index: int = -1) -> void:
	var cue_id := str(data.get("surface_audio_cue", "")).strip_edges()
	if cue_id.is_empty():
		return
	var context := FoundationMain.JsonCoerceScript._copy_dict(data.get("surface_audio_context"))
	if from_command and not context.has("index"):
		context["index"] = int(data.get("selected_index", fallback_index))
	if not context.has("action"):
		context["action"] = str(data.get("surface_audio_action", "")) if from_command else cue_id
	app.game_surface_canvas.surface_play_audio_cue(cue_id, context, app._game_surface_audio_authority)


func _result_consumed_alcohol(result: Dictionary) -> bool:
	if result.is_empty() or not bool(result.get("ok", false)):
		return false
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	return int(deltas.get("alcohol_intake", result.get("alcohol_intake", 0))) > 0


func play_result_drink_audio_cue(result: Dictionary) -> void:
	if not _result_consumed_alcohol(result) or app.game_surface_canvas == null:
		return
	bind_game_surface_audio_authority()
	app.game_surface_canvas.surface_play_audio_cue("drink_consumed", {
		"action": "drink_consumed",
		"volume_db": -2.0,
	}, app._game_surface_audio_authority)


func play_result_environment_audio_cue(result: Dictionary) -> void:
	if result.is_empty() or not bool(result.get("ok", false)):
		return
	var cue_id := str(result.get("audio_cue", "")).strip_edges()
	if cue_id.is_empty():
		return
	play_environment_cue(cue_id, float(result.get("audio_cue_volume_db", -1.0)))


func play_environment_cue(cue_id: String, volume_db: float = -1.0, profile_id: String = "crew_world", authority: Dictionary = {}) -> void:
	var normalized_cue := cue_id.strip_edges()
	if normalized_cue.is_empty():
		return
	ensure_environment_sfx_player()
	if app.environment_sfx_player == null:
		return
	if normalized_cue.begins_with("bonus_start") and app.environment_sfx_player.has_method("play_slot_event"):
		app.environment_sfx_player.call("play_slot_event", normalized_cue, volume_db, 1.0)
	elif app.environment_sfx_player.has_method("play_surface_cue"):
		var context := {
			"action": normalized_cue,
			"volume_db": volume_db,
			"profile_id": profile_id,
			"selection_seed": app.run_state.seed_value if app.run_state != null else 1,
			"authority_token": str(authority.get("receipt_id", authority.get("stable_object_id", normalized_cue))),
			"boundary": "transition_op" if not authority.is_empty() else "game_fact",
		}
		app.environment_sfx_player.call("play_surface_cue", normalized_cue, context, {
			"surface_audio": {"profile_id": profile_id, "selection_seed": context["selection_seed"]},
		}, app._environment_audio_authority)


func ensure_environment_sfx_player() -> void:
	if app.environment_sfx_player != null:
		return
	if app.SfxPlayerScript == null:
		app.SfxPlayerScript = app.script_loader.consume_run_ui_script_prewarm_result(str(FoundationMain.RUN_UI_SCRIPT_PATHS["SfxPlayerScript"])) as Script
	if app.SfxPlayerScript == null:
		return
	app.environment_sfx_player = app.SfxPlayerScript.new()
	if app.environment_sfx_player.has_method("bind_surface_audio_authority"):
		app.environment_sfx_player.call("bind_surface_audio_authority", app._environment_audio_authority)
	if app.environment_sfx_player.has_method("set_prewarm_events"):
		app.environment_sfx_player.call("set_prewarm_events", ["phone_call", "phone_out_of_service", "heat_gain", "crt_move", "crt_select"])
	if app.environment_sfx_player.has_signal("audio_status_changed"):
		app.environment_sfx_player.audio_status_changed.connect(app._on_surface_audio_status_changed)
	app.add_child(app.environment_sfx_player)


func bind_game_surface_audio_authority() -> void:
	if app.game_surface_canvas != null and app.game_surface_canvas.has_method("bind_surface_audio_authority"):
		app.game_surface_canvas.call("bind_surface_audio_authority", app._game_surface_audio_authority)


func on_game_surface_music_cue(cue_id: String, context: Dictionary) -> void:
	if app.procedural_music_player == null:
		return
	var normalized_cue := cue_id.strip_edges()
	if normalized_cue.is_empty():
		return
	if normalized_cue.begins_with("bonus_music"):
		var feature_scene: Dictionary = FoundationMain.JsonCoerceScript._copy_dict(context.get("feature_scene", {}))
		var feature_music: Dictionary = FoundationMain.JsonCoerceScript._copy_dict(context.get("feature_music", feature_scene.get("feature_music", {})))
		var should_duck := bool(feature_music.get("duck_background_music", false))
		_schedule_surface_music_event("feature_start", normalized_cue, context)
		app.procedural_music_player.update_feature_music_state({
			"active": true,
			"feature_scene": feature_scene,
			"feature_music": feature_music,
			"cue_id": normalized_cue,
			"duck_background_music": should_duck,
		})
		_set_surface_feature_music_state(true, should_duck)
		return
	var outcome_class := "big_win" if normalized_cue.to_lower().find("jackpot") >= 0 or normalized_cue.to_lower().find("grand") >= 0 else "feature_end" if normalized_cue.to_lower().find("feature_end") >= 0 or normalized_cue.to_lower().find("bonus_end") >= 0 else "small_win"
	_schedule_surface_music_event(outcome_class, normalized_cue, context)


func slot_runtime_feature_audio_cue(runtime_state: Dictionary) -> String:
	var cue := str(runtime_state.get("slot_feature_audio_cue", ""))
	return cue if not cue.is_empty() else "bonus_start"


func clear_run_audio_caches() -> void:
	if app.procedural_music_player != null and app.procedural_music_player.has_method("clear_run_scoped_caches"):
		app.procedural_music_player.call("clear_run_scoped_caches")
