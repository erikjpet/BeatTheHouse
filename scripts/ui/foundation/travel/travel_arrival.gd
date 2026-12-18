extends RefCounted

var app: FoundationMain
var _native_travel_publish_frame := -1
var prepared_travel_lifecycle_rollback: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func travel_to_with_lifecycle_snapshot(target_id: String, target_label: String, choice_data: Dictionary, require_immediate_result: bool, lifecycle_rollback: Dictionary, prepare_for_player: bool = false) -> Dictionary:
	var previous_rollback := prepared_travel_lifecycle_rollback
	prepared_travel_lifecycle_rollback = lifecycle_rollback
	var result := travel_to(target_id, target_label, choice_data, require_immediate_result, prepare_for_player)
	prepared_travel_lifecycle_rollback = previous_rollback
	if not bool(result.get("ok", false)):
		app.ui_recovery.restore(lifecycle_rollback)
		app.city_travel.cancel_quoted_map_departure()
	return result


func travel_to(target_id: String, target_label: String, choice_data: Dictionary = {}, require_immediate_result: bool = false, prepare_for_player: bool = false) -> Dictionary:
	var present_failure := not bool(choice_data.get("_caller_presents_travel_failure", false))
	if app.run_state == null:
		return {"ok": false, "errors": ["Travel requires an active run."]}
	if app.travel_transition_active or app.travel_presentation_active:
		if present_failure:
			app._show_message("Travel is already in progress.")
			app.input_policy.refresh_modal_contract_owner()
		return {"ok": false, "errors": ["Travel is already in progress."]}
	app.script_loader.settle_script_prewarm_before_runtime()
	var perf_corner_store_timing: bool = app.perf_telemetry_overlay != null \
		and app.perf_telemetry_overlay.travel_stage_timing_enabled(target_id)
	var perf_corner_store_total_started_usec := Time.get_ticks_usec() if perf_corner_store_timing else 0
	var perf_corner_store_stage_started_usec := perf_corner_store_total_started_usec
	var perf_corner_store_stages := {}
	var caller_owns_lifecycle_rollback := not prepared_travel_lifecycle_rollback.is_empty()
	var lifecycle_rollback := prepared_travel_lifecycle_rollback if caller_owns_lifecycle_rollback else app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(lifecycle_rollback)
	app._clear_recent_result_feedback()
	if perf_corner_store_timing:
		perf_corner_store_stages["lifecycle_snapshot_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var ignored_talk_entries: Array = []
	if choice_data.is_empty():
		choice_data = app.city_travel.route_choice(target_id)
	var route := FoundationMain.JsonCoerceScript._copy_dict(choice_data.get("route", {}))
	if route.is_empty():
		route = app._world_route_for_target(target_id)
	if route.is_empty():
		route = app.library.route(target_id) if app.library != null else {}
	if not bool(choice_data.get("enabled", true)):
		var disabled_reason := str(choice_data.get("disabled_reason", "Route closed. Check hours or pick another stop."))
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			app._show_message(disabled_reason)
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [disabled_reason]}
	if app._is_meta_session():
		var meta_target_id := target_id.strip_edges()
		if meta_target_id == FoundationMain.META_LOCATION_START_RUN:
			app.start_meta_quick_run()
			app.ui_recovery.commit_coach_attention(lifecycle_rollback)
			return {"ok": true, "errors": []}
		var meta_result := app.meta_items.enter_meta_location(meta_target_id)
		if not bool(meta_result.get("ok", false)):
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			return meta_result
		app.ui_recovery.commit_coach_attention(lifecycle_rollback)
		return meta_result
	var local_casino_room_move := bool(choice_data.get("local_casino_room", false))
	var raw_presentation_method := str(route.get("travel_method", route.get("method", ""))).strip_edges().to_lower()
	route["presentation_world_travel"] = not local_casino_room_move and not bool(choice_data.get("local_door", false)) and raw_presentation_method not in ["door", "inside", "begin"]
	if local_casino_room_move and (not app.run_state.is_grand_casino_environment() or app._environment_archetype(target_id).is_empty()):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			app._show_message("That interior casino door is not available.")
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": ["That interior casino door is not available."]}
	var departure_source_id := str(app.run_state.current_environment.get("archetype_id", "")).strip_edges() if local_casino_room_move else app.run_state.current_world_node_id()
	var departure_kind := "grand_room" if local_casino_room_move else "world"
	var departure_preflight := app.run_state.scenario_preflight_environment_change(departure_source_id, target_id, departure_kind)
	if not bool(departure_preflight.get("ok", false)):
		var departure_errors := FoundationMain.JsonCoerceScript._copy_array(departure_preflight.get("errors", []))
		var departure_error := str(departure_errors[0]) if not departure_errors.is_empty() else "Travel could not begin safely."
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			app._show_message(departure_error)
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [departure_error]}
	var expected_offer_target_id := str(choice_data.get("expected_offer_target_node_id", "")).strip_edges()
	var offer_route_fare := maxi(0, int(choice_data.get("offer_route_fare", 0)))
	if not expected_offer_target_id.is_empty():
		var offer_route_status := app.offers.character_offer_destination_route_status(app.run_state, route, target_id, offer_route_fare)
		if expected_offer_target_id != target_id or not bool(offer_route_status.get("available", false)):
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			return {"ok": false, "errors": ["The offered ride route is no longer available."]}
	app.input_policy.clear_input_guard_modal_state(prepare_for_player)
	app.surface_clock.checkpoint_current_game_surface_ui_state()
	var previous_environment := RunState.environment_context_snapshot(app.run_state.current_environment)
	ignored_talk_entries = app.talk_queue.talk_entries_abandoned_on_travel(app.talk_queue.pending_talk_entries(), target_id)
	if app.world_map_overlay != null:
		app.world_map_overlay.visible = false
	var detached_install := prepare_for_player and (local_casino_room_move or app.run_state.has_world_map())
	var web_atomic_travel := require_immediate_result or app.travel_transition.should_use_atomic_web_travel_transition()
	if web_atomic_travel or detached_install:
		app.travel_transition_active = true
		app.travel_transition_target_id = target_id
		app.travel_transition_target_label = target_label
		if app.travel_transition_overlay != null:
			app.travel_transition_overlay.visible = false
	else:
		app.travel_transition.show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
	app._show_message("Traveling to %s..." % target_label)
	if not web_atomic_travel:
		if detached_install:
			app._refresh_run_boundary()
		else:
			app._refresh()
	if perf_corner_store_timing:
		perf_corner_store_stages["route_preflight_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var route_risk := {} if local_casino_room_move else app.run_state.travel_route_risk(route, target_id)
	var travel_run := app.run_state.detached_world_travel_candidate() if detached_install else app.run_state
	var travel_heat := travel_run.begin_travel_suspicion_decay(route, target_id)
	var force_walk := bool(choice_data.get("force_walk_fallback", false))
	var travel_method_kind := FoundationMain.WorldMapScript.TRAVEL_METHOD_WALK if force_walk else FoundationMain.WorldMapScript.travel_method_kind(route, str(choice_data.get("distance", route.get("distance", ""))))
	route["travel_method_kind"] = travel_method_kind
	route["travel_method"] = FoundationMain.WorldMapScript.travel_method_label(travel_method_kind)
	if str(route.get("method", "")).strip_edges().is_empty() or force_walk:
		route["method"] = str(route.get("travel_method", ""))
	var departure_route_status := app.run_state.travel_route_status(route)
	if not expected_offer_target_id.is_empty():
		departure_route_status = app.offers.character_offer_destination_route_status(app.run_state, route, target_id, offer_route_fare)
	var travel_minutes := maxi(1, int(choice_data.get("travel_minutes", app._travel_clock_minutes_for_route(route, force_walk))))
	var departed_game_clock_minutes := maxi(0, app.run_state.game_clock_minutes)
	route["travel_minutes"] = travel_minutes
	route["force_walk_fallback"] = force_walk
	route["departed_game_clock_minutes"] = departed_game_clock_minutes
	previous_environment["departed_game_clock_minutes"] = departed_game_clock_minutes
	travel_run.current_environment["departed_game_clock_minutes"] = departed_game_clock_minutes
	var expected_home_node_id := str(choice_data.get("expected_active_home_node_id", "")).strip_edges()
	var defer_midnight_clock := detached_install \
		and expected_home_node_id.is_empty() and expected_offer_target_id.is_empty() \
		and travel_run.game_minute_of_day() + travel_minutes >= EnvironmentHours.MINUTES_PER_DAY
	var clock_result := {} if defer_midnight_clock else travel_run.advance_game_clock_minutes(travel_minutes)
	if not defer_midnight_clock and not bool(clock_result.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		var clock_errors := FoundationMain.JsonCoerceScript._copy_array(clock_result.get("errors", []))
		var clock_error := str(clock_errors[0]) if not clock_errors.is_empty() else "Travel time could not advance safely."
		if present_failure:
			app._show_message(clock_error)
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [clock_error]}
	if not expected_home_node_id.is_empty() and not app.offers.character_offer_home_matches(travel_run, expected_home_node_id):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["Home access will not last through arrival."]}
	if not expected_offer_target_id.is_empty():
		var offer_arrival_status := app.offers.character_offer_destination_route_status(travel_run, route, target_id, offer_route_fare)
		var offer_destination_node := FoundationMain.WorldMapScript.node_metadata_by_id(travel_run.world_map, expected_offer_target_id)
		var offer_destination := app._environment_archetype(str(offer_destination_node.get("archetype_id", expected_offer_target_id)))
		if offer_destination.is_empty() or not bool(offer_arrival_status.get("available", false)) \
				or not FoundationMain.TutorialFlowScript.environment_open_at(travel_run, offer_destination, travel_run.game_minute_of_day()):
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			return {"ok": false, "errors": ["The offered destination will not be available on arrival."]}
	if not defer_midnight_clock:
		route["arrived_game_clock_minutes"] = maxi(departed_game_clock_minutes, travel_run.game_clock_minutes)
	if perf_corner_store_timing:
		perf_corner_store_stages["route_clock_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var finish := _finish_travel_to.bind(target_id, target_label, choice_data, route, require_immediate_result,
		lifecycle_rollback, caller_owns_lifecycle_rollback, present_failure, local_casino_room_move,
		web_atomic_travel, previous_environment, ignored_talk_entries, route_risk, travel_heat,
		travel_method_kind, departure_route_status, travel_minutes, expected_home_node_id, expected_offer_target_id,
		perf_corner_store_timing, perf_corner_store_total_started_usec, perf_corner_store_stage_started_usec, perf_corner_store_stages)
	if detached_install:
		if bool(choice_data.get("presentation_from_travel_menu", false)) and bool(route["presentation_world_travel"]):
			var target := FoundationMain.WorldMapScript.node_metadata_by_id(app.run_state.world_map, target_id)
			var destination_archetype := str(target.get("archetype_id", target_id))
			app.travel_transition.build_travel_cinematic_overlay()
			app.travel_cinematic_overlay.queue_departure_art({
				"effective_destination_archetype_id": destination_archetype,
				"travel_method_kind": travel_method_kind,
				"presentation_key": FoundationMain.TravelJourneyReceiptScript.PRESENTATION_KEY if previous_environment.get("archetype_id") == "back_alley" and destination_archetype == "bar" else FoundationMain.TravelJourneyReceiptScript.STANDARD_PRESENTATION_KEY,
				"route_risk": route_risk,
			}, app.travel_transition.should_use_atomic_web_travel_transition())
		var offered_ride := not expected_home_node_id.is_empty() or not expected_offer_target_id.is_empty()
		var staged_clock_minutes := travel_minutes if defer_midnight_clock else 0
		if app.travel_transition.should_use_atomic_web_travel_transition():
			if not is_instance_valid(app.travel_cinematic_overlay) or not app.travel_cinematic_overlay.departure_pending():
				app.travel_transition.show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
			app._player_map_travel_staged = true
			app._stage_player_map_travel(target_id, app.run_state, travel_run, finish, lifecycle_rollback,
				local_casino_room_move, offered_ride, route, staged_clock_minutes)
			return {"ok": true, "preparing": true}
		var trip_generator := RunGenerator.new(app.library)
		app.script_loader.publish_cached_game_module_scripts_to_generator(trip_generator)
		var prepare := app._prepare_native_travel_with_modules.bind(trip_generator, travel_run, target_id,
			local_casino_room_move, route, staged_clock_minutes)
		app._player_map_travel_thread = Thread.new()
		var worker_error := app._player_map_travel_thread.start(prepare, Thread.PRIORITY_LOW)
		if worker_error == OK:
			app._player_map_travel_completion = complete_player_map_travel.bind(app.run_state, travel_run, finish, lifecycle_rollback, offered_ride, trip_generator)
			_native_travel_publish_frame = Engine.get_process_frames() + 2
			app.travel_transition.show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
			return {"ok": true, "preparing": true}
		app._player_map_travel_thread = null
		var clock_failure: Dictionary = app._prepare_detached_travel_clock.call(travel_run, route, staged_clock_minutes)
		if not clock_failure.is_empty():
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			if present_failure:
				app._show_message(str(clock_failure["errors"][0]))
				app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return clock_failure
		var fallback := trip_generator.enter_grand_casino_room_result_with_caller_rollback(travel_run, target_id) \
			if local_casino_room_move else trip_generator.travel_environment_result_with_caller_rollback(travel_run, target_id, true)
		app.generator = trip_generator
		if bool(fallback.get("ok", false)):
			app.run_state.publish_world_travel_candidate(travel_run)
		return finish.call(fallback)
	var install_result := app.generator.enter_grand_casino_room_result_with_caller_rollback(app.run_state, target_id) \
		if local_casino_room_move else app.generator.travel_environment_result_with_caller_rollback(app.run_state, target_id, true)
	return finish.call(install_result)


func finish_player_map_travel(wait: bool = false) -> void:
	if app._player_map_travel_thread == null:
		return
	if not wait and Engine.get_process_frames() < _native_travel_publish_frame:
		return
	if is_instance_valid(app.travel_cinematic_overlay) and not app.travel_cinematic_overlay.poll_departure_art(wait):
		return
	if not wait and app._player_map_travel_thread.is_alive():
		return
	var worker_result: Variant = app._player_map_travel_thread.wait_to_finish()
	app._player_map_travel_thread = null
	app._pending_player_map_travel = {}
	var completion := app._player_map_travel_completion
	app._player_map_travel_completion = Callable()
	var install_result: Dictionary = worker_result if worker_result is Dictionary else {
		"ok": false, "errors": ["The destination preparation ended without a travel result."],
	}
	completion.call(install_result)


func complete_player_map_travel(install_result: Dictionary, source_run: RunState, candidate: RunState, finish: Callable, lifecycle_rollback: Dictionary, offered_ride: bool, trip_generator: RunGenerator = null) -> void:
	if source_run != app.run_state:
		app._hide_travel_transition()
		app.city_travel.cancel_quoted_map_departure()
		return
	if trip_generator != null:
		app.generator = trip_generator
	if bool(install_result.get("ok", false)):
		var scripts: Dictionary = install_result.get("prewarmed_game_scripts", {})
		for path: String in scripts:
			app.script_loader.cache_game_module_script(path, scripts[path])
		app.run_state.publish_world_travel_candidate(candidate)
	var result: Dictionary = install_result if bool(install_result.get("clock_failed", false)) else finish.call(install_result)
	if not bool(result.get("ok", false)):
		app.ui_recovery.restore(lifecycle_rollback)
		app.city_travel.cancel_quoted_map_departure()
		if offered_ride:
			app.offers.character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
			return
	app.city_travel.settle_world_map_travel_confirmation(result, lifecycle_rollback)


func _finish_travel_to(install_result: Dictionary, target_id: String, target_label: String,
		choice_data: Dictionary, route: Dictionary, require_immediate_result: bool,
		lifecycle_rollback: Dictionary, caller_owns_lifecycle_rollback: bool, present_failure: bool,
		local_casino_room_move: bool, web_atomic_travel: bool, previous_environment: Dictionary,
		ignored_talk_entries: Array, route_risk: Dictionary, travel_heat: Dictionary,
		travel_method_kind: String, departure_route_status: Dictionary, travel_minutes: int,
		expected_home_node_id: String, expected_offer_target_id: String, perf_corner_store_timing: bool,
		perf_corner_store_total_started_usec: int, perf_corner_store_stage_started_usec: int,
		perf_corner_store_stages: Dictionary) -> Dictionary:
	if local_casino_room_move:
		if not bool(install_result.get("ok", false)):
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			var room_errors := FoundationMain.JsonCoerceScript._copy_array(install_result.get("errors", []))
			var room_error := str(room_errors[0]) if not room_errors.is_empty() else "The interior casino room could not be prepared."
			if present_failure:
				app._show_message(room_error)
				app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return {"ok": false, "errors": [room_error]}
		if bool(choice_data.get("high_limit_buy_in", false)):
			app.run_state.narrative_flags["grand_casino_high_limit_access"] = true
			app.run_state.narrative_flags["grand_casino_high_limit_access_method"] = "cash_buy_in"
	else:
		if not bool(install_result.get("ok", false)):
			var retry_result := _retry_travel_without_invalid_scenario(target_id, target_label, choice_data, require_immediate_result, lifecycle_rollback)
			if not retry_result.is_empty():
				return retry_result
			if not caller_owns_lifecycle_rollback:
				app.ui_recovery.restore(lifecycle_rollback)
			var install_errors := FoundationMain.JsonCoerceScript._copy_array(install_result.get("errors", []))
			var install_error := str(install_errors[0]) if not install_errors.is_empty() else "Travel destination could not be installed."
			if present_failure:
				app._show_message(install_error)
				app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return {"ok": false, "errors": [install_error]}
	var destination_finalization := {"ok": true, "inactive": true, "errors": []}
	if not bool(install_result.get("scenario_finalized", false)):
		destination_finalization = app.run_state.scenario_finalize_installed_environment(
			app.library,
			FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_context", {}))
		)
	if not bool(destination_finalization.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		var finalization_errors := FoundationMain.JsonCoerceScript._copy_array(destination_finalization.get("errors", []))
		var finalization_error := str(finalization_errors[0]) if not finalization_errors.is_empty() else "The arrived room could not be finalized safely."
		if present_failure:
			app._show_message(finalization_error)
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [finalization_error]}
	if perf_corner_store_timing:
		perf_corner_store_stages["destination_generation_install_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var delivery_arrival := app.run_state.delivery_resolve_travel_arrival(route, route_risk) if app.run_state.delivery_has_active_run() else {}
	if not delivery_arrival.is_empty() and not bool(delivery_arrival.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		var delivery_errors := FoundationMain.JsonCoerceScript._copy_array(delivery_arrival.get("errors", []))
		var delivery_error := str(delivery_errors[0]) if not delivery_errors.is_empty() else str(delivery_arrival.get("message", "Delivery arrival could not be resolved safely."))
		if present_failure:
			app._show_message(delivery_error)
			app.ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [delivery_error]}
	if not expected_home_node_id.is_empty() and (not app.offers.character_offer_home_matches(app.run_state, expected_home_node_id) \
			or app.run_state.current_world_node_id() != expected_home_node_id or not app.run_state.is_current_home_environment()):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The active home could not be installed safely."]}
	if not expected_offer_target_id.is_empty() and app.run_state.current_world_node_id() != expected_offer_target_id:
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The offered destination could not be installed safely."]}
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	if app.coach_overlay != null:
		var completed_travel_lesson_id: String = app.coach_overlay.active_lesson_id()
		if app.coach_overlay.notify_action("travel:%s" % target_id) and not completed_travel_lesson_id.is_empty():
			app.coach_guidance.advance_completed_tutorial_action_dialogue(completed_travel_lesson_id)
	app.surface_clock.reset_game_surface_runtime_state(false)
	app.cabinet_entry.set_active_game_binding()
	if not local_casino_room_move:
		var numbers_travel_actions := app.run_state.advance_numbers_past_post_travel_actions(travel_minutes)
		if numbers_travel_actions > 0:
			route["numbers_past_post_travel_actions"] = numbers_travel_actions
	app.run_state.clear_closing_time_state()
	var travel_decay := app.run_state.finish_travel_suspicion_decay(travel_heat)
	if app.travel_transition.should_use_atomic_web_travel_transition():
		app.call_deferred("_update_procedural_music")
	else:
		app.game_audio.update_music()
	app.current_game = null
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app._clear_room_selections()
	app.room_interaction.clear_interaction_focus(false, false)
	if app.environment_canvas != null:
		app.environment_canvas.set_selected_object("", true)
	var destination_name := str(app.run_state.current_environment.get("display_name", target_label))
	var travel_result := _travel_result(target_id, destination_name, route, previous_environment, app.run_state.current_environment, travel_decay, route_risk, departure_route_status)
	var delivery_resolution_message := str(delivery_arrival.get("message", "")).strip_edges()
	if bool(delivery_arrival.get("resolved", false)) and not delivery_resolution_message.is_empty():
		travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), delivery_resolution_message]
		var delivery_resolution_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		delivery_resolution_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = delivery_resolution_deltas
	if not local_casino_room_move:
		app.run_state.crew_rook_finish_ride()
	if bool(delivery_arrival.get("handoff_ready", false)):
		var delivery_message := " " + str(delivery_arrival.get("message", "The marked hand is waiting inside."))
		travel_result["message"] = "%s%s" % [str(travel_result.get("message", "")), delivery_message]
		var delivery_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		delivery_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = delivery_deltas
	var grand_casino_entry_cue := app.run_state.consume_grand_casino_entry_cue()
	if not grand_casino_entry_cue.is_empty():
		var cue_message := str(grand_casino_entry_cue.get("message", "")).strip_edges()
		if not cue_message.is_empty():
			travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), cue_message]
			var cue_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
			cue_deltas["messages"] = [str(travel_result.get("message", ""))]
			travel_result["deltas"] = cue_deltas
	if not ignored_talk_entries.is_empty():
		var ignore_message := app.talk_queue.talk_ignore_message(ignored_talk_entries, "travel")
		travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), ignore_message]
		var travel_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		travel_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = travel_deltas
	if perf_corner_store_timing:
		perf_corner_store_stages["destination_postprocess_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	travel_result["defer_bankroll_zero_failure"] = true
	var applied_travel_result := GameModule.apply_result(app.run_state, travel_result)
	if bool(applied_travel_result.get("ok", false)):
		app.run_state.evaluate_immediate_terminal_state(false)
	if not ignored_talk_entries.is_empty():
		app.talk_queue.apply_talk_ignore_penalty(ignored_talk_entries, "travel")
	if not expected_home_node_id.is_empty() and (not bool(applied_travel_result.get("ok", false)) \
			or not app.offers.character_offer_home_matches(app.run_state, expected_home_node_id) \
			or app.run_state.current_world_node_id() != expected_home_node_id or not app.run_state.is_current_home_environment()):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The home arrival consequences could not settle safely."]}
	if not expected_offer_target_id.is_empty() and (not bool(applied_travel_result.get("ok", false)) \
			or app.run_state.current_world_node_id() != expected_offer_target_id):
		if not caller_owns_lifecycle_rollback:
			app.ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The offered arrival consequences could not settle safely."]}
	app.run_state.travel_journey_receipt = FoundationMain.TravelJourneyReceiptScript.build(app.run_state, previous_environment, app.run_state.current_environment, target_id, route, departure_route_status, route_risk, travel_result) if bool(applied_travel_result.get("ok", false)) else {}
	if perf_corner_store_timing:
		perf_corner_store_stages["result_publish_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var menu_confirmed: bool = typeof(choice_data.get("presentation_from_travel_menu")) == TYPE_BOOL and choice_data.get("presentation_from_travel_menu") == true
	if menu_confirmed:
		if not app.travel_transition.begin_travel_presentation(app.run_state.travel_journey_receipt):
			app.city_travel.cancel_quoted_map_departure()
	elif not app.run_state.travel_journey_receipt.is_empty():
		app.run_state.acknowledge_travel_journey_receipt(str(app.run_state.travel_journey_receipt.get("journey_id", "")))
	app.last_hook_result = travel_result.duplicate(true)
	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(travel_result.get("message", "Travel complete: %s." % destination_name)))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if perf_corner_store_timing:
		perf_corner_store_stages["result_present_save_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var defer_arrival_render := web_atomic_travel and app.travel_transition.should_use_atomic_web_travel_transition()
	if not web_atomic_travel:
		app._invalidate_run_screen_layout()
		app._refresh_run_boundary()
		if app.travel_transition_active:
			app.travel_transition.update_travel_transition("Arrived at %s" % destination_name, "The room is ready.")
	if not defer_arrival_render or app.travel_presentation_active:
		app._hide_travel_transition()
	app.conversations.queue_normal_grand_host_greeting(previous_environment)
	var travel_context := {
		"trigger": "travel",
		"type": "travel",
		"source": "travel",
		"target_id": target_id,
		"travel_method_kind": travel_method_kind,
		"travel_method": FoundationMain.WorldMapScript.travel_method_label(travel_method_kind),
		"turns": int(previous_environment.get("turns", 0)),
	}
	var queued_events := app.talk_queue.enqueue_triggered_events_for_context("travel", travel_context, previous_environment)
	if queued_events:
		app.autosaves.save_run("Autosaved.")
		if not app.talk_queue.show_next_pending_triggered_event():
			app.talk_queue.refresh_talk_dock()
	if not web_atomic_travel:
		if queued_events:
			app._refresh_run_boundary()
		app._finish_foundation_refresh()
	else:
		if defer_arrival_render:
			app.call_deferred("_refresh_after_atomic_travel", app.run_state, str(app.run_state.travel_journey_receipt.get("journey_id", "")), app.travel_presentation_active, app.run_state.current_environment)
		else:
			app._refresh()
	if perf_corner_store_timing:
		perf_corner_store_stages["triggered_events_refresh_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		app.perf_telemetry_overlay.mark_event("corner_store_travel_stage_timing", {
			"target_id": target_id,
			"stages": perf_corner_store_stages,
			"total_ms": float(Time.get_ticks_usec() - perf_corner_store_total_started_usec) / 1000.0,
		})
	app.ui_recovery.commit_coach_attention(lifecycle_rollback)
	return {"ok": true, "errors": [], "travel_result": travel_result.duplicate(true)}


func _retry_travel_without_invalid_scenario(target_id: String, target_label: String, choice_data: Dictionary, require_immediate_result: bool, lifecycle_rollback: Dictionary) -> Dictionary:
	if bool(choice_data.get("scenario_install_retry", false)):
		return {}
	if not str(choice_data.get("expected_offer_target_node_id", "")).strip_edges().is_empty() \
			or not str(choice_data.get("expected_active_home_node_id", "")).strip_edges().is_empty():
		return {}
	if app.generator == null or not app.generator.has_method("environment_install_failure_snapshot"):
		return {}
	var failure: Dictionary = app.generator.environment_install_failure_snapshot()
	if str(failure.get("target_id", "")).strip_edges() != target_id or str(failure.get("scenario_id", "")).strip_edges().is_empty():
		return {}
	app.ui_recovery.restore(lifecycle_rollback)
	if not app.room_catalog.suppress_failed_standard_scenario(failure, target_id):
		return {}
	app.generator = RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts_to_generator()
	var retry_choice := choice_data.duplicate(true)
	retry_choice["scenario_install_retry"] = true
	return travel_to(target_id, target_label, retry_choice, require_immediate_result)


func _travel_result(target_id: String, destination_name: String, route: Dictionary, previous_environment: Dictionary, destination_environment: Dictionary, travel_decay: Dictionary = {}, route_risk: Dictionary = {}, departure_route_status: Dictionary = {}) -> Dictionary:
	var route_status := departure_route_status.duplicate(true) if not departure_route_status.is_empty() else app.run_state.travel_route_status(route)
	return app.FoundationTravelViewModelScript.travel_result(target_id, destination_name, route, previous_environment,
		destination_environment, travel_decay, route_risk, route_status, app.run_state.game_clock_minutes, app.run_state.drunk_level)
