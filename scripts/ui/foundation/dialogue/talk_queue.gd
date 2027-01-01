extends RefCounted

signal entry_presented

const TALK_IGNORE_HEAT_DELTA := 5
const CLOSING_TIME_DIALOGUE_ID := "venue_closing_notice"
const ROURKE_TALK_EVENTS := ["pit_boss_heat_warning", "rourke_scouting_cameo"]
const ROURKE_MATCHBOOK := "A red matchbook from the Grand is in your coat pocket. Inside, in neat pen:"

var app: FoundationMain
var _crew_delivery_event_modules: Dictionary = {}
var _crew_delivery_event_run_ref: WeakRef
var _crew_delivery_event_context: String = ""
var triggered_event_module_cache: Dictionary = {}
var triggered_event_module_cache_library: ContentLibrary = null
var triggered_event_module_cache_generation := -1


func _init(scene: FoundationMain) -> void:
	app = scene
	entry_presented.connect(app.coach_guidance.sync_coach_panel_for_talk_dock)
	entry_presented.connect(app.coach_guidance.sync_talk_dock_coach_avoid_rect)
	rebuild_triggered_event_module_cache()


func ensure_closing_time_departure_talk(manual_reopen: bool = false) -> bool:
	if app.run_state == null or app.library == null:
		return false
	if not app.run_state.pending_talk_event(FoundationMain.CLOSING_TIME_TALK_EVENT_ID).is_empty():
		refresh_talk_dock()
		return true
	var dialogue := app.library.dialogue(CLOSING_TIME_DIALOGUE_ID)
	if dialogue.is_empty():
		return false
	var context := {
		"trigger": "closing_time",
		"type": "dialogue",
		"dialogue_id": CLOSING_TIME_DIALOGUE_ID,
		"source": "event_object" if manual_reopen else "closing_time",
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
	}
	var start_node := str(dialogue.get("start", "notice")).strip_edges()
	var speaker := _closing_time_talk_speaker(dialogue)
	if not app.run_state.enqueue_dialogue(CLOSING_TIME_DIALOGUE_ID, FoundationMain.CLOSING_TIME_TALK_EVENT_ID, speaker, start_node, "closing_time", context):
		return false
	refresh_talk_dock()
	app._show_message("Someone from the room lets you know it is time to leave.")
	app.autosaves.save_run("Autosaved.")
	return true


func _closing_time_talk_speaker(dialogue: Dictionary) -> Dictionary:
	var fallback: Dictionary = dialogue.get("speaker", {}).duplicate(true) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	if app.run_state != null:
		var room_name := str(app.run_state.current_environment.get("display_name", "Room")).strip_edges()
		fallback["name"] = "%s Host" % room_name
		fallback["behavior"] = "closing the room"
	return app._resolve_character_speaker(
		normalized_talk_speaker(fallback),
		str(dialogue.get("id", CLOSING_TIME_DIALOGUE_ID)),
		str(fallback.get("voice_line_key", "closing_notice"))
	)


func _event_action_trigger_context(source: String) -> Dictionary:
	var context := {
		"trigger": "action",
		"type": "action",
		"source": source,
		"turns": int(app.run_state.current_environment.get("turns", 0)) if app.run_state != null else 0,
	}
	if ["game_action", "game_hook", "environment_game"].has(source):
		var result: Dictionary = app.report_view.recent_result_readonly()
		var game_id := str(result.get("game_id", result.get("source_id", ""))).strip_edges()
		if game_id.is_empty() and app.current_game != null:
			game_id = app.current_game.get_id()
		var game_family := ""
		if app.current_game != null and app.current_game.get_id() == game_id:
			game_family = app.current_game.get_family()
		elif app.library != null and not game_id.is_empty():
			var game_definition := app.library.game(game_id)
			game_family = str(game_definition.get("family", "")).strip_edges()
		context["game_id"] = game_id
		context["game_family"] = game_family
		context["action_id"] = str(result.get("action_id", app.selected_action_id)).strip_edges()
		context["action_kind"] = str(result.get("action_kind", app.selected_action_kind)).strip_edges()
	return context


func maybe_trigger_unavoidable_event(source: String) -> bool:
	if app.travel_presentation_active or app._event_choice_popup_is_visible() or app.run_state == null or app.library == null:
		return false
	if show_next_pending_triggered_event():
		return true
	if not _source_allows_action_triggered_events(source):
		return false
	var context := _event_action_trigger_context(source)
	var before_attempt := int(app.run_state.narrative_flags.get("crew_package_last_attempt_hour", -1))
	var queued := enqueue_triggered_events_for_context(source, context, app.run_state.current_environment)
	if queued or before_attempt != int(app.run_state.narrative_flags.get("crew_package_last_attempt_hour", -1)):
		app.autosaves.save_run("Autosaved.")
	if queued: return show_next_pending_triggered_event()
	return false


func _source_allows_action_triggered_events(source: String) -> bool:
	var normalized := source.strip_edges().to_lower()
	return normalized != "lender"


func _winning_wager_for_event(context: Dictionary) -> bool:
	if context.get("source") not in ["game_action", "game_hook", "environment_game"] or str(context.get("game_id", "")).is_empty():
		return false
	var result: Dictionary = app.report_view.recent_result_readonly()
	var deltas: Dictionary = result.get("deltas", {})
	# A returned stake can increase the wallet on a push. Prefer the round net.
	var net := int(result.get("outcome_bankroll_delta", result.get("round_net_delta", deltas.get("round_net_delta",
		result.get("currency_delta", result.get("chips_delta", result.get("bankroll_delta", 0)))))))
	return net > 0 and bool(result.get("won", true)) and not app.wager_gate.current_wager_activity_incomplete()


# Gate new interruptions at the action that caused them. Already queued events
# from earlier saves can still be answered, even if restored on the floor.
func _world_choice_available(event_id: String, context: Dictionary, environment: Dictionary) -> bool:
	match event_id:
		"machine_jam":
			return app.current_game != null and app.current_screen == FoundationMain.SCREEN_GAME \
				and app.current_game.get_id() in FoundationMain.MACHINE_GAME_IDS and context.get("game_id") == app.current_game.get_id()
		"lucky_streak_temptation":
			return _winning_wager_for_event(context)
		"health_inspector", "inspector_return":
			return app.run_state.bankroll > (20 if event_id == "health_inspector" else 35) \
				and not app.wager_gate.current_wager_activity_incomplete() and not app.events.inspector_exit_route().is_empty()
		"pit_boss_sweep":
			return not app.run_state.grand_casino_duel_active(environment) and not app.wager_gate.current_wager_activity_incomplete() \
				and bool(app.run_state.pit_boss_watch_status(environment).get("active", false))
		"lights_out", "eye_in_the_sky":
			if app.current_screen != FoundationMain.SCREEN_GAME:
				return false
			if event_id == "lights_out":
				return app.events.can_leave_event_seat() and bool(app.run_state.pit_boss_watch_status(environment).get("active", false))
			return not app._table_change_targets().is_empty()
		"heat_at_exit":
			return not app.run_state.is_terminal()
	return true


func enqueue_triggered_events_for_context(source: String, context: Dictionary, environment: Dictionary, departure_cadence: Dictionary = {}) -> bool:
	if app.run_state == null or app.library == null or app.run_state.rourke_showdown_pending_or_active():
		return false
	var local_flags_value: Variant = environment.get("local_narrative_flags", {})
	var local_flags: Dictionary = local_flags_value if typeof(local_flags_value) == TYPE_DICTIONARY else {}
	if app.dev_game_test_mode and str(environment.get("id", "")).begins_with("practice_") and bool(local_flags.get("practice_session", false)):
		return false
	var debug_timing: Dictionary = app.last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(app.last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	if app.run_state.is_tutorial_run():
		return false
	var ordered_candidates := app.library.action_trigger_event_candidates_for_context_readonly(source, context, environment)
	if debug_enabled:
		debug_timing["interrupt_event_shortlist"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if ordered_candidates.is_empty():
		return false
	var candidates: Array = []
	var enqueued := false
	var cadence_rng := app.run_state.create_event_cadence_rng()
	if debug_enabled:
		debug_timing["interrupt_event_rng_create"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	for event_definition_value in ordered_candidates:
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var event_id := str(event_definition.get("id", ""))
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var trigger_type := str(trigger.get("type", "manual"))
		var exit_visit := departure_cadence if trigger_type == "travel" else {}
		if not app.run_state.event_cadence_allows_world_event(event_id, trigger_type, source, event_definition, exit_visit):
			continue
		if not _can_trigger_event(event_definition, environment, context):
			continue
		if not _world_choice_available(event_id, context, environment):
			continue
		if event_id == "crew_favor_delivery":
			if app.run_state.enqueue_triggered_event(event_id, source, context, triggered_entry_overrides(event_definition), environment):
				enqueued = true
				break
			continue
		# In a monitored room the timed camera competes for the same visit
		# slot as a blackout or sweep instead of preempting both every time.
		if trigger_type == "random" or (event_id == "eye_in_the_sky" and bool(app.run_state.pit_boss_watch_status(environment).get("active", false))):
			candidates.append({"id": event_id, "trigger": trigger, "event": event_definition})
		elif ["timed", "travel"].has(trigger_type):
			if trigger_type == "travel":
				var travel_chance := clampi(int(trigger.get("chance_percent", 100)), 0, 100)
				if travel_chance <= 0:
					continue
				if travel_chance < 100 and cadence_rng.randi_range(1, 100) > travel_chance:
					continue
			if app.run_state.enqueue_triggered_event(event_id, source, context, triggered_entry_overrides(event_definition), environment):
				app.run_state.event_cadence_note_event_enqueued(event_id, not app.run_state.event_cadence_event_bypasses_budget(event_id, trigger_type, source, event_definition), exit_visit)
				enqueued = true
				break
	if enqueued:
		candidates.clear()
	if not candidates.is_empty():
		var rolled: Array = []
		for candidate_value in candidates:
			var candidate: Dictionary = candidate_value
			var trigger: Dictionary = candidate.get("trigger", {})
			var chance := clampi(int(trigger.get("chance_percent", 100)), 0, 100)
			var roll := cadence_rng.randi_range(1, 100)
			if roll <= chance:
				rolled.append(candidate)
		if not rolled.is_empty():
			var picked := _weighted_triggered_event_pick(rolled, cadence_rng)
			var picked_id := str(picked.get("id", ""))
			var picked_event: Dictionary = picked.get("event", {}) if typeof(picked.get("event", {})) == TYPE_DICTIONARY else {}
			if app.run_state.enqueue_triggered_event(picked_id, source, context, triggered_entry_overrides(picked_event), environment):
				app.run_state.event_cadence_note_event_enqueued(picked_id, not app.run_state.event_cadence_event_bypasses_budget(picked_id, "random", source, picked_event))
				enqueued = true
	if debug_enabled:
		debug_timing["interrupt_event_candidates"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	app.run_state.save_event_cadence_rng(cadence_rng)
	if debug_enabled:
		debug_timing["interrupt_event_rng_save"] = Time.get_ticks_usec() - debug_stage_started_usec
	return enqueued


func rebuild_triggered_event_module_cache() -> void:
	triggered_event_module_cache = {}
	if app.library == null:
		triggered_event_module_cache_library = null
		triggered_event_module_cache_generation = -1
		return
	var candidate_views := [
		app.library.action_trigger_event_candidates_readonly(),
		app.library.heat_threshold_talk_event_candidates_readonly(),
		app.library.table_approach_talk_event_candidates_readonly(),
	]
	for candidates_value in candidate_views:
		if typeof(candidates_value) != TYPE_ARRAY:
			continue
		for event_definition_value in candidates_value:
			if typeof(event_definition_value) != TYPE_DICTIONARY:
				continue
			var event_definition: Dictionary = event_definition_value
			var event_id := str(event_definition.get("id", "")).strip_edges()
			if event_id.is_empty() or triggered_event_module_cache.has(event_id):
				continue
			triggered_event_module_cache[event_id] = _new_event_module(event_definition)
	triggered_event_module_cache_library = app.library
	triggered_event_module_cache_generation = app.library.trigger_event_index_full_pack_scan_count()


func _can_trigger_event(definition: Dictionary, environment: Dictionary, context: Dictionary) -> bool:
	var module := _cached_triggered_event_module(definition)
	return module != null and module.can_trigger(app.run_state, environment, context)


func _cached_triggered_event_module(event_definition: Dictionary) -> EventModule:
	if app.library == null or event_definition.is_empty():
		return null
	var current_generation := app.library.trigger_event_index_full_pack_scan_count()
	if not is_same(triggered_event_module_cache_library, app.library) \
			or current_generation != triggered_event_module_cache_generation:
		rebuild_triggered_event_module_cache()
	var event_id := str(event_definition.get("id", "")).strip_edges()
	if event_id.is_empty():
		return _new_event_module(event_definition)
	if not triggered_event_module_cache.get(event_id) is EventModule:
		triggered_event_module_cache[event_id] = _new_event_module(event_definition)
	return triggered_event_module_cache[event_id]


func _new_event_module(definition: Dictionary) -> EventModule:
	var module := EventModule.new()
	module.setup(definition, app.library)
	return module


func discard_delivery_quote() -> void:
	_crew_delivery_event_modules.erase("crew_favor_delivery")


func crew_delivery_event_module(definition: Dictionary) -> EventModule:
	var event_id := str(definition.get("id", ""))
	var payload: Variant = definition.get("payload")
	var kind := str(payload.get("kind", "")) if payload is Dictionary else ""
	if event_id != "crew_favor_delivery" and kind not in ["crew_job_board", "crew_contact"]:
		return _new_event_module(definition)
	if app.run_state == null:
		_crew_delivery_event_modules[event_id] = _new_event_module(definition)
		return _crew_delivery_event_modules[event_id]
	var room := app.run_state.current_environment
	var context := "%s:%s:%d" % [str(room.get("id", "")), str(room.get("current_layer_id", "")), app.run_state.crew_job_sequence]
	if _crew_delivery_event_run_ref == null or _crew_delivery_event_run_ref.get_ref() != app.run_state or _crew_delivery_event_context != context:
		_crew_delivery_event_modules.clear()
		_crew_delivery_event_run_ref = weakref(app.run_state)
		_crew_delivery_event_context = context
	if not _crew_delivery_event_modules.has(event_id):
		_crew_delivery_event_modules[event_id] = _new_event_module(definition)
	return _crew_delivery_event_modules[event_id]


func enqueue_heat_threshold_talk_events(source: String) -> bool:
	if app.run_state.rourke_showdown_pending_or_active():
		return false
	var result: Dictionary = app.report_view.recent_result_readonly()
	var deltas_value: Variant = result.get("deltas", {})
	var deltas: Dictionary = deltas_value if typeof(deltas_value) == TYPE_DICTIONARY else {}
	var applied_delta := int(result.get("suspicion_delta", deltas.get("suspicion_delta", 0)))
	if applied_delta <= 0:
		return false
	var current_level := app.run_state.suspicion_level()
	var previous_level := clampi(current_level - applied_delta, 0, 100)
	var enqueued := false
	for event_definition_value in app.library.heat_threshold_talk_event_candidates_readonly():
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var threshold := int(trigger.get("level", 0))
		if threshold <= 0 or previous_level >= threshold or current_level < threshold:
			continue
		var seen_flag := "talk_heat_threshold_%d_seen" % threshold
		if bool(app.run_state.narrative_flags.get(seen_flag, false)):
			continue
		var event_id := str(event_definition.get("id", ""))
		var context := {
			"trigger": "heat_threshold",
			"type": "heat_threshold",
			"source": source,
			"threshold": threshold,
			"previous_suspicion": previous_level,
			"current_suspicion": current_level,
			"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
		}
		if not _can_trigger_event(event_definition, app.run_state.current_environment, context):
			continue
		if app.run_state.enqueue_triggered_event(event_id, "heat_threshold", context, triggered_entry_overrides(event_definition)):
			app.run_state.narrative_flags[seen_flag] = true
			enqueued = true
	return enqueued


func enqueue_table_approach_talk_events(source: String) -> bool:
	if app.current_game == null or not ["game_action", "game_hook", "environment_game"].has(source):
		return false
	if app.run_state.rourke_showdown_pending_or_active():
		return false
	var game_id := app.current_game.get_id()
	if game_id.is_empty():
		return false
	if not app.library.has_table_approach_talk_event_for_game(game_id):
		return false
	var surface_state: Variant
	if app.current_game.has_method("table_approach_talk_snapshot"):
		surface_state = app.current_game.call("table_approach_talk_snapshot", app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())
	else:
		surface_state = app.current_game.surface_state(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())
	if typeof(surface_state) != TYPE_DICTIONARY:
		return false
	var state: Dictionary = surface_state
	var patrons := FoundationMain.JsonCoerceScript._copy_array(state.get("patrons", []))
	if patrons.is_empty():
		return false
	var hands_played := int(state.get("hands_played", state.get("rounds_played", 0)))
	var cadence_rng := app.run_state.create_event_cadence_rng()
	var enqueued := false
	for event_definition_value in app.library.table_approach_talk_event_candidates_readonly():
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var chance := clampf(float(trigger.get("chance", 1.0)), 0.0, 1.0)
		var roll := cadence_rng.randi_range(0, 9999)
		var context := {
			"trigger": "table_approach",
			"type": "table_approach",
			"source": source,
			"game_id": game_id,
			"hands_played": hands_played,
			"roll": roll,
			"chance": chance,
		}
		if not _can_trigger_event(event_definition, app.run_state.current_environment, context):
			continue
		if roll >= int(round(chance * 10000.0)):
			continue
		var patron_index := cadence_rng.randi_range(0, patrons.size() - 1)
		var patron: Dictionary = patrons[patron_index] if typeof(patrons[patron_index]) == TYPE_DICTIONARY else {}
		if patron.is_empty():
			continue
		var overrides := triggered_entry_overrides(event_definition, _talk_speaker_from_patron(patron, patron_index, event_definition))
		if app.run_state.enqueue_triggered_event(str(event_definition.get("id", "")), "table_approach", context, overrides, app.run_state.current_environment):
			enqueued = true
			break
	app.run_state.save_event_cadence_rng(cadence_rng)
	return enqueued


func triggered_entry_overrides(event_definition: Dictionary, speaker_override: Dictionary = {}) -> Dictionary:
	var payload: Dictionary = event_definition.get("payload", {}) if typeof(event_definition.get("payload", {})) == TYPE_DICTIONARY else {}
	var speaker := speaker_override.duplicate(true) if not speaker_override.is_empty() else FoundationMain.JsonCoerceScript._copy_dict(event_definition.get("speaker", {}))
	return {
		"presentation": str(event_definition.get("presentation", "modal")),
		"speaker": event_talk_speaker(speaker, str(event_definition.get("id", ""))),
		"timing": _triggered_entry_timing(payload),
	}


func event_talk_speaker(speaker: Dictionary, event_id: String) -> Dictionary:
	var normalized := normalized_talk_speaker(speaker)
	if event_id in ROURKE_TALK_EVENTS:
		# Active means present in this room, even during an unwatched turn.
		if event_id == "pit_boss_heat_warning" and app.run_state != null and app.run_state.pit_boss_watch_status().get("active", false):
			normalized["environment_actor"] = true
			normalized["voice_line_key"] = "heat_warning"
		else:
			normalized["behavior"] = ROURKE_MATCHBOOK
	return app._resolve_character_speaker(normalized, event_id)


func _triggered_entry_timing(payload: Dictionary) -> Dictionary:
	var timing: Dictionary = payload.get("timing", {}) if typeof(payload.get("timing", {})) == TYPE_DICTIONARY else {}
	var expires := bool(timing.get("expires", false))
	var duration_actions := maxi(0, int(timing.get("duration_actions", 0)))
	var timeout_choice_id := str(timing.get("timeout_choice_id", "")).strip_edges()
	if not expires or duration_actions <= 0 or timeout_choice_id.is_empty():
		return {
			"expires": false,
			"duration_actions": 0,
			"remaining_actions": 0,
			"timeout_choice_id": "",
		}
	return {
		"expires": true,
		"duration_actions": duration_actions,
		"remaining_actions": duration_actions,
		"timeout_choice_id": timeout_choice_id,
	}


func _talk_speaker_from_patron(patron: Dictionary, patron_index: int, event_definition: Dictionary) -> Dictionary:
	var definition_speaker: Dictionary = event_definition.get("speaker", {}) if typeof(event_definition.get("speaker", {})) == TYPE_DICTIONARY else {}
	return {
		"role": "patron",
		"name": str(patron.get("name", definition_speaker.get("name", "Patron"))),
		"mood": str(patron.get("mood", "")),
		"behavior": str(patron.get("behavior", "")),
		"silhouette": str(patron.get("silhouette", definition_speaker.get("silhouette", "coat"))),
		"bind": "table_patron",
		"patron_index": patron_index,
		"hair_color": str(patron.get("hair_color", patron.get("hair", ""))),
		"jacket_color": str(patron.get("jacket_color", patron.get("jacket", ""))),
		"tell": str(patron.get("tell", "")),
		"character_id": str(definition_speaker.get("character_id", "")).strip_edges(),
		"character_pool_id": str(definition_speaker.get("character_pool_id", "")).strip_edges(),
		"character_identity_key": str(definition_speaker.get("character_identity_key", "")).strip_edges(),
		"voice_line_key": str(definition_speaker.get("voice_line_key", "")).strip_edges(),
	}


func normalized_talk_speaker(speaker: Dictionary) -> Dictionary:
	var role := str(speaker.get("role", "stranger")).strip_edges().to_lower()
	if role not in ContentLibrary.TALK_SPEAKER_ROLES:
		role = "stranger"
	var bind := str(speaker.get("bind", "none")).strip_edges().to_lower()
	if not ["table_patron", "none"].has(bind):
		bind = "none"
	var presentation := str(speaker.get("presentation", "")).strip_edges().to_lower()
	if role == "pit_boss":
		presentation = "animated_character_model"
	elif presentation != "faceless_silhouette":
		presentation = ""
	return {
		"role": role,
		"name": str(speaker.get("name", "")).strip_edges(),
		"mood": str(speaker.get("mood", "")).strip_edges(),
		"behavior": str(speaker.get("behavior", "")).strip_edges(),
		"silhouette": str(speaker.get("silhouette", "")).strip_edges(),
		"bind": bind,
		"patron_index": maxi(-1, int(speaker.get("patron_index", -1))),
		"hair_color": str(speaker.get("hair_color", "")).strip_edges(),
		"jacket_color": str(speaker.get("jacket_color", "")).strip_edges(),
		"tell": str(speaker.get("tell", "")).strip_edges(),
		"presentation": presentation,
		"environment_actor": bool(speaker.get("environment_actor", true)),
		"face_layers": FoundationMain.JsonCoerceScript._copy_array(speaker.get("face_layers", [])),
		"portrait_count": clampi(int(speaker.get("portrait_count", 1)), 1, 3),
		"character_id": str(speaker.get("character_id", "")).strip_edges(),
		"character_pool_id": str(speaker.get("character_pool_id", "")).strip_edges(),
		"character_identity_key": str(speaker.get("character_identity_key", "")).strip_edges(),
		"voice_line_key": str(speaker.get("voice_line_key", "")).strip_edges(),
		"voice_line": str(speaker.get("voice_line", "")).strip_edges(),
		"speaking_character_id": str(speaker.get("speaking_character_id", "")).strip_edges(),
		"speaking_character_name": str(speaker.get("speaking_character_name", "")).strip_edges(),
		"speaking_character_title": str(speaker.get("speaking_character_title", "")).strip_edges(),
		"members": FoundationMain.JsonCoerceScript._copy_array(speaker.get("members", [])),
		"encounter": FoundationMain.JsonCoerceScript._copy_dict(speaker.get("encounter", {})),
		"lender_terms": FoundationMain.JsonCoerceScript._copy_dict(speaker.get("lender_terms", {})),
	}


func _weighted_triggered_event_pick(candidates: Array, rng: RngStream) -> Dictionary:
	if candidates.is_empty():
		return {}
	var total_weight := 0
	for candidate_value in candidates:
		if typeof(candidate_value) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = candidate_value
		total_weight += maxi(1, app.run_state.event_cadence_weight_for_event(str(candidate.get("id", ""))))
	if total_weight <= 0:
		return (candidates[0] as Dictionary).duplicate(true)
	var roll := rng.randi_range(1, total_weight)
	var cursor := 0
	for candidate_value in candidates:
		if typeof(candidate_value) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = candidate_value
		cursor += maxi(1, app.run_state.event_cadence_weight_for_event(str(candidate.get("id", ""))))
		if roll <= cursor:
			return candidate
	return (candidates[candidates.size() - 1] as Dictionary).duplicate(true)


func event_environment_for_context(context: Dictionary, copy_snapshot: bool = true) -> Dictionary:
	if typeof(context.get("environment_snapshot", {})) == TYPE_DICTIONARY:
		var environment: Dictionary = context.get("environment_snapshot", {}) as Dictionary
		if not environment.is_empty():
			return environment.duplicate(true) if copy_snapshot else environment
	return app.run_state.current_environment if app.run_state != null else {}


func show_next_pending_triggered_event() -> bool:
	if app.travel_presentation_active or app._event_choice_popup_is_visible() or app.run_state == null or app.library == null:
		return false
	# Resume a paid blackout choice before a pending summons, but never
	# start a new interruption while Rourke has the floor.
	var continuing: bool = app.run_state.active_triggered_event.get("event_id") in ["lights_out_move", "lights_out_return"]
	if not continuing and (app.run_state.rourke_showdown_pending_or_active() or not app.run_state.event_cadence_can_open_modal()):
		return false
	var entry := app.run_state.active_triggered_event.duplicate(true)
	if entry.is_empty():
		entry = app.run_state.next_pending_triggered_event()
		if entry.is_empty():
			return false
		entry = app.run_state.begin_triggered_event_resolution(entry)
	if entry.is_empty():
		return false
	return _show_triggered_event_popup(entry)


func _show_triggered_event_popup(entry: Dictionary) -> bool:
	var event_id := str(entry.get("event_id", ""))
	var event_definition := app.library.event(event_id)
	if event_definition.is_empty() or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return false
	var event_module := crew_delivery_event_module(event_definition)
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var event_environment := event_environment_for_context(context)
	if not event_module.can_trigger(app.run_state, event_environment, context):
		app.run_state.complete_triggered_event_resolution(event_id)
		return false
	var event_option := app._eligible_event_option_with_context(event_id, context, event_environment)
	if event_option.is_empty():
		app.run_state.complete_triggered_event_resolution(event_id)
		return false
	event_option["event_id"] = event_id
	event_option["trigger_context"] = context
	app._show_event_decision(event_option)
	return true


func refresh_talk_dock() -> void:
	if app.talk_dock == null:
		return
	if app.run_state == null or app.library == null:
		app.talk_dock.clear_entry()
		return
	if app.run_state.is_terminal() or app.run_state.rourke_showdown_pending_or_active():
		app.talk_dock.clear_entry()
		app.item_found_talk_dock_suspended = false
		return
	if app.travel_presentation_active or app.input_policy.blocking_decision_popup_is_visible() or app.input_policy.tutorial_talk_suspended_by_modal():
		app.talk_dock.visible = false
		return
	var entry := {}
	if not app.suppress_completed_tutorial_acknowledgement_clear:
		entry = clear_completed_tutorial_action_acknowledgements()
	if not app._par_reading.is_empty():
		if app._par_reading.get("run") == app.run_state and app._par_reading.get("room") == app.run_state.current_world_node_id():
			app.talk_dock.set_entry(
				{"event_id": FoundationMain.PAR_READING_EVENT_ID, "speaker": app._par_reading.speaker},
				{"summary": app._par_reading.text, "choices": [{"id": "continue", "label": "Continue", "enabled": true}]},
				1
			)
			return
		app._par_reading.clear()
	if entry.is_empty():
		entry = app.run_state.next_pending_talk_event()
	if entry.get("event_id", "") == "vince_swap_offer" and entry.context.get("page", "") == "receipt" \
			and app.ticket_desk != null and app.ticket_desk.purchase_delivered(app.run_state, entry.context):
		app.run_state.complete_talk_event_resolution("vince_swap_offer")
		entry = app.run_state.next_pending_talk_event()
	if entry.is_empty():
		app.talk_dock.clear_entry()
		return
	var event_id := str(entry.get("event_id", ""))
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty() and app._event_uses_canonical_popup_choice_surface(event_id):
		app.talk_dock.clear_entry()
		return
	var option: Dictionary = app.conversations.dialogue_option_for_entry(entry) if not dialogue_id.is_empty() else {}
	if entry.get("context",{}).get("type") == "ticket_haggle" and app.ticket_desk != null:
		option = app.ticket_desk.haggle_option(entry)
		if MetaCollectionService.TicketCollection.Trade.Terms.trip(app.run_state) >= 0:
			entry = entry.duplicate()
			entry["speaker"] = {"name":"Floor regular","role":"patron","presentation":"animated_character_model"}
	if option.is_empty() and app.conversations.is_lender_conversation_entry(entry):
		option = app.conversations.lender_conversation_option(entry)
	if option.is_empty():
		var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var event_environment := event_environment_for_context(context, false)
		option = app._eligible_event_option_with_context(event_id, context, event_environment)
	if option.is_empty():
		app.run_state.complete_talk_event_resolution(event_id)
		app.talk_dock.clear_entry()
		return
	if event_id in ROURKE_TALK_EVENTS:
		# Rourke can move while the warning waits behind another conversation.
		entry["speaker"] = option["speaker"]
	var entry_speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	var entry_context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var summary_override := str(entry_context.get("summary_override", "")).strip_edges()
	var summary_tracks_live_conditions: bool = bool(entry_context.get("summary_tracks_live_conditions", false)) \
		or app.conversations.event_summary_tracks_live_conditions(event_id)
	if not summary_override.is_empty() and not summary_tracks_live_conditions:
		option = option.duplicate(true)
		option["summary"] = summary_override
	var voice_line := str(entry_speaker.get("voice_line", "")).strip_edges()
	var authored_guide_dialogue := bool(option.get("authored_guide_dialogue", false)) or dialogue_id == "linda_cage_services"
	var pushy_crew_request := event_id == "crew_favor_delivery" and bool(app.run_state.narrative_flags.get("crew_delivery_post_miss", false))
	var authored_dialogue_summary: bool = (not dialogue_id.is_empty() or entry_context.get("type") == "ticket_haggle") and not str(option.get("summary", "")).strip_edges().is_empty()
	if not voice_line.is_empty() and not authored_guide_dialogue and not authored_dialogue_summary and not pushy_crew_request and summary_override.is_empty():
		option = option.duplicate(true)
		var voice_name := str(entry_speaker.get("speaking_character_name", "")).strip_edges()
		var spoken_summary := "%s: \"%s\"" % [voice_name, voice_line] if not voice_name.is_empty() else voice_line
		if event_id in ROURKE_TALK_EVENTS and not entry_speaker.environment_actor:
			spoken_summary = "%s\n%s" % [entry_speaker.behavior, voice_line]
		var precise_summary := str(option.get("summary", "")).strip_edges()
		var obligation_summary := _talk_option_obligation_summary(option)
		if not obligation_summary.is_empty() and not precise_summary.contains(obligation_summary):
			precise_summary = "%s\n%s" % [precise_summary, obligation_summary] if not precise_summary.is_empty() else obligation_summary
		if not precise_summary.is_empty() and (dialogue_id == "sal_starter_offer" or not obligation_summary.is_empty()):
			option["summary"] = "%s\n%s" % [spoken_summary, precise_summary]
		else:
			option["summary"] = spoken_summary
	app.talk_dock_avoid_sync_active = true
	if event_id == "chain06_cass_first_contact":
		option = option.duplicate(true)
		var cass_choices := FoundationMain.JsonCoerceScript._copy_array(option.get("choices", []))
		for index in range(cass_choices.size()):
			var choice:Variant=cass_choices[index]
			if typeof(choice) == TYPE_DICTIONARY and str(choice.get("id", "")) == "keep_counting":
				choice["enabled"] = true
				choice["disabled_reason"] = ""
				choice["requires_confirm"] = false
				choice["consequences"] = {}
				choice["check"] = {}
				choice["consequence_summary"] = "No effect"
				choice["text"] = "End the conversation. You can speak to Cass again later."
				cass_choices[index]=choice
		option["choices"]=cass_choices
	app.talk_dock.set_entry(entry, option, app.run_state.pending_talk_event_count())
	app.talk_dock_avoid_sync_active = false
	entry_presented.emit()
	if app.item_found_popup != null and app.item_found_popup.is_open():
		app.item_found_talk_dock_suspended = true
		app.talk_dock.visible = false
	elif app.input_policy.world_map_overlay_is_visible():
		app.talk_dock.move_to_front()


func _talk_option_obligation_summary(option: Dictionary) -> String:
	for choice_value in FoundationMain.JsonCoerceScript._copy_array(option.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		var terms: Dictionary = choice.get("loan_terms", {}) if typeof(choice.get("loan_terms", {})) == TYPE_DICTIONARY else {}
		var summary := str(terms.get("summary", "")).strip_edges()
		if not summary.is_empty():
			return summary
	return ""


# Return the first unfinished entry so the dock can use its owned snapshot.
func clear_completed_tutorial_action_acknowledgements() -> Dictionary:
	if app.run_state == null or app.library == null or not app.run_state.is_tutorial_run():
		return {}
	var completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	for _index in range(8):
		var entry := app.run_state.next_pending_talk_event()
		if entry.is_empty():
			return {}
		var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
		if lesson_id.is_empty() or not bool(completed.get(lesson_id, false)) \
				or app.conversations.tutorial_acknowledgement(entry).is_empty():
			return entry
		app.run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
	return {}


func talk_dock_panel_rect() -> Rect2:
	if app.talk_dock == null:
		return Rect2()
	var snapshot: Dictionary = app.talk_dock.current_snapshot()
	var rect_value: Variant = snapshot.get("panel_rect", Rect2())
	if typeof(rect_value) == TYPE_RECT2:
		return rect_value
	return Rect2()


func talk_choice_is_ignore(choice_id: String) -> bool:
	var clean_id := choice_id.strip_edges().to_lower()
	return clean_id.begins_with("ignore")


func pending_talk_entries() -> Array:
	var entries: Array = []
	if app.run_state == null:
		return entries
	while true:
		var entry := app.run_state.next_pending_talk_event()
		if entry.is_empty():
			break
		# Capture the warning as it was at departure. Rourke may have moved since it queued.
		var event_id := str(entry.get("event_id", ""))
		if event_id == "pit_boss_heat_warning":
			entry["speaker"] = event_talk_speaker(app.library.event(event_id).speaker, event_id)
		entries.append(entry.duplicate(true))
		app.run_state.complete_talk_event_resolution(event_id)
	return entries


func talk_entries_abandoned_on_travel(entries: Array, target_id: String) -> Array:
	if app.run_state == null or not app.run_state.is_tutorial_run() or app.library == null:
		return entries
	var abandoned: Array = []
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			var entry: Dictionary = entry_value
			var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
			var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
			if not lesson_id.is_empty() and str(entry.get("event_id", "")) == "tutorial_guide:%s" % lesson_id:
				var lesson := app.library.tutorial_lesson(lesson_id)
				if not lesson.is_empty() and str(lesson.get("scope", "")) == "tutorial_run" \
						and app.CoachViewModelScript.completion_matches(lesson, "travel:%s" % target_id):
					continue
		abandoned.append(entry_value)
	return abandoned


func ignore_talk_event(event_id: String, reason: String) -> bool:
	if app.run_state == null:
		return false
	var entry := app.run_state.pending_talk_event(event_id)
	if entry.is_empty():
		return false
	app.run_state.complete_talk_event_resolution(event_id)
	apply_talk_ignore_penalty([entry], reason)
	if str(entry.get("dialogue_id", "")) in ["linda_cage_services", "tutorial_linda_bronze_finish"]:
		app.conversations.queue_tutorial_linda_exit_guardrail()
	refresh_talk_dock()
	app._show_message(talk_ignore_message([entry], reason))
	app.autosaves.save_run("Autosaved.")
	return true


func apply_talk_ignore_penalty(entries: Array, reason: String) -> int:
	if app.run_state == null or entries.is_empty():
		return 0
	var story_entries: Array = []
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
		var entry_heat := _talk_ignore_heat(entry)
		story_entries.append({
			"type": "talk_ignored",
			"event_id": str(entry.get("event_id", "")),
			"dialogue_id": str(entry.get("dialogue_id", "")),
			"speaker": str(speaker.get("name", speaker.get("role", "Someone"))),
			"reason": reason,
			"environment_id": str(entry.get("environment_id", app.run_state.current_environment.get("id", ""))),
			"suspicion_delta": entry_heat,
			"message": _talk_ignore_story_message(entry, reason),
		})
	if story_entries.is_empty():
		return 0
	var total_heat := 0
	for story_value in story_entries:
		total_heat += int((story_value as Dictionary).get("suspicion_delta", 0))
	var deltas := GameModule.empty_result_deltas()
	deltas["suspicion_delta"] = total_heat
	deltas["story_log"] = story_entries
	deltas["messages"] = [talk_ignore_message(entries, reason)]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "talk_ignore",
		"source_id": "talk",
		"action_id": "ignore_%s" % reason,
		"action_kind": "risky",
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(app.run_state.current_environment.get("archetype_id", "")),
		"suspicion_delta": total_heat,
		"deltas": deltas,
		"message": str(deltas["messages"][0]),
	})
	GameModule.apply_result(app.run_state, result)
	return total_heat


func talk_ignore_message(entries: Array, reason: String) -> String:
	var count := entries.size()
	var total_heat := 0
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			total_heat += _talk_ignore_heat(entry_value as Dictionary)
	if total_heat == 0:
		if count <= 1:
			var quiet_entry: Dictionary = entries[0] if count == 1 and typeof(entries[0]) == TYPE_DICTIONARY else {}
			var quiet_speaker: Dictionary = quiet_entry.get("speaker", {}) if typeof(quiet_entry.get("speaker", {})) == TYPE_DICTIONARY else {}
			return "%s lets the table talk pass." % str(quiet_speaker.get("name", "The Crew"))
		return "The table talk passes without consequence."
	if count <= 1:
		var entry: Dictionary = entries[0] if count == 1 and typeof(entries[0]) == TYPE_DICTIONARY else {}
		var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
		if app.TalkDockScript.is_matchbook_speaker(speaker):
			return "Rourke's matchbook goes unanswered. Heat +%d." % total_heat
		var speaker_name := str(speaker.get("name", speaker.get("role", "Someone"))).strip_edges()
		if speaker_name.is_empty():
			speaker_name = "Someone"
		return "%s notices you ignored them. Heat +%d." % [speaker_name, total_heat]
	var verb := "left hanging" if reason == "travel" else "ignored"
	return "%d conversations %s. Heat +%d." % [count, verb, total_heat]


func _talk_ignore_heat(entry: Dictionary) -> int:
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	return maxi(0, int(context.get("ignore_penalty_heat", TALK_IGNORE_HEAT_DELTA)))


func _talk_ignore_story_message(entry: Dictionary, reason: String) -> String:
	var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	if app.TalkDockScript.is_matchbook_speaker(speaker):
		return "You left Rourke's matchbook unanswered."
	var speaker_name := str(speaker.get("name", speaker.get("role", "Someone"))).strip_edges()
	if speaker_name.is_empty():
		speaker_name = "Someone"
	if reason == "travel":
		return "You left %s mid-conversation." % speaker_name
	if reason == "timeout":
		return "%s gives up waiting for your answer." % speaker_name
	return "You ignored %s." % speaker_name
