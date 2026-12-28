extends RefCounted

var app: FoundationMain
var _native_travel_publish_frame := -1


# Each in-flight trip owns the departure data used by its completion callback.
class Trip:
	var target_id: String
	var target_label: String
	var choice: Dictionary
	var immediate: bool
	var rollback: Dictionary
	var caller_owns_rollback: bool
	var present_failure: bool
	var local_room: bool
	var atomic: bool
	var offer_id: String
	var offer_fare: int
	var home_id: String
	var origin: Dictionary
	var departure_cadence: Dictionary
	var ignored_entries: Array
	var route: Dictionary
	var heat: Dictionary
	var risk: Dictionary
	var method_kind: String
	var departure_status: Dictionary
	var minutes: int
	var staged_clock_minutes := 0
	var timed := false
	var started_usec := 0
	var stage_started_usec := 0
	var stages := {}

	func _init(id: String, label: String, data: Dictionary, require_immediate: bool, caller_rollback: Dictionary = {}) -> void:
		target_id = id
		target_label = label
		choice = data
		immediate = require_immediate
		rollback = caller_rollback
		caller_owns_rollback = not caller_rollback.is_empty()
		present_failure = not bool(data.get("_caller_presents_travel_failure", false))

	func record_stage(key: String) -> void:
		if timed:
			stages[key] = float(Time.get_ticks_usec() - stage_started_usec) / 1000.0
			stage_started_usec = Time.get_ticks_usec()

	func offered_ride() -> bool:
		return not home_id.is_empty() or not offer_id.is_empty()


func _init(scene: FoundationMain) -> void:
	app = scene


func travel_to_with_lifecycle_snapshot(target_id: String, target_label: String, choice_data: Dictionary, require_immediate_result: bool, lifecycle_rollback: Dictionary, prepare_for_player: bool = false) -> Dictionary:
	var trip := Trip.new(target_id, target_label, choice_data, require_immediate_result, lifecycle_rollback)
	var result := _begin_trip(trip, prepare_for_player)
	if not bool(result.get("ok", false)):
		app.ui_recovery.restore(lifecycle_rollback)
		app.travel_transition.cancel_quoted_map_departure()
	return result


func travel_to(target_id: String, target_label: String, choice_data: Dictionary = {}, require_immediate_result: bool = false, prepare_for_player: bool = false) -> Dictionary:
	return _begin_trip(Trip.new(target_id, target_label, choice_data, require_immediate_result), prepare_for_player)


func _reject(trip: Trip, message: String, announce: bool = true) -> Dictionary:
	if not trip.caller_owns_rollback:
		app.ui_recovery.restore(trip.rollback)
	if announce and trip.present_failure:
		app._show_message(message)
		app.ui_recovery.refresh_after_rollback(trip.rollback)
	return {"ok": false, "errors": [message]}


func _reject_result(trip: Trip, result: Dictionary, fallback: String) -> Dictionary:
	var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
	return _reject(trip, str(errors[0]) if not errors.is_empty() else fallback)


func _begin_trip(trip: Trip, prepare_for_player: bool) -> Dictionary:
	if app.run_state == null:
		return {"ok": false, "errors": ["Travel requires an active run."]}
	if app.travel_transition_active or app.travel_presentation_active:
		if trip.present_failure:
			app.scene_overlays.show_blocking_message("Travel is already in progress.")
		return {"ok": false, "errors": ["Travel is already in progress."]}
	if FirstNightDemo.enabled():
		if trip.target_id == FirstNightDemo.DOOR:
			return app.city_travel.finish_demo()
		if not FirstNightDemo.allows_room(app.run_state.world_map, trip.target_id):
			return _reject(trip, "That stop is outside the first night.")
	app.script_loader.settle_script_prewarm_before_runtime()
	trip.timed = app.perf_telemetry_overlay != null \
		and app.perf_telemetry_overlay.travel_stage_timing_enabled(trip.target_id)
	trip.started_usec = Time.get_ticks_usec() if trip.timed else 0
	trip.stage_started_usec = trip.started_usec
	if not trip.caller_owns_rollback:
		trip.rollback = app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(trip.rollback)
	app._clear_recent_result_feedback()
	trip.record_stage("lifecycle_snapshot_ms")
	if trip.choice.is_empty():
		trip.choice = app.FoundationTravelViewModelScript.travel_choice(app, trip.target_id)
	trip.route = FoundationMain.JsonCoerceScript._copy_dict(trip.choice.get("route", {}))
	if trip.route.is_empty():
		trip.route = app._world_route_for_target(trip.target_id)
	if trip.route.is_empty():
		trip.route = app.library.route(trip.target_id) if app.library != null else {}
	if not bool(trip.choice.get("enabled", true)):
		var disabled_reason := str(trip.choice.get("disabled_reason", "Route closed. Check hours or pick another stop."))
		return _reject(trip, disabled_reason)
	if app._is_meta_session():
		var meta_target_id := trip.target_id.strip_edges()
		if meta_target_id == FoundationMain.META_LOCATION_START_RUN:
			app.start_meta_quick_run()
			app.ui_recovery.commit_coach_attention(trip.rollback)
			return {"ok": true, "errors": []}
		var meta_result := app.meta_items.enter_meta_location(meta_target_id)
		if not bool(meta_result.get("ok", false)):
			if not trip.caller_owns_rollback:
				app.ui_recovery.restore(trip.rollback)
			return meta_result
		app.ui_recovery.commit_coach_attention(trip.rollback)
		return meta_result
	trip.local_room = bool(trip.choice.get("local_casino_room", false))
	var raw_presentation_method := str(trip.route.get("travel_method", trip.route.get("method", ""))).strip_edges().to_lower()
	trip.route["presentation_world_travel"] = not trip.local_room and not bool(trip.choice.get("local_door", false)) and raw_presentation_method not in ["door", "inside", "begin"]
	if trip.local_room and (not app.run_state.is_grand_casino_environment() or app._environment_archetype(trip.target_id).is_empty()):
		return _reject(trip, "That interior casino door is not available.")
	var departure_source_id := str(app.run_state.current_environment.get("archetype_id", "")).strip_edges() if trip.local_room else app.run_state.current_world_node_id()
	var departure_kind := "grand_room" if trip.local_room else "world"
	var departure_preflight := app.run_state.scenario_preflight_environment_change(departure_source_id, trip.target_id, departure_kind)
	if not bool(departure_preflight.get("ok", false)):
		return _reject_result(trip, departure_preflight, "Travel could not begin safely.")
	trip.offer_id = str(trip.choice.get("expected_offer_target_node_id", "")).strip_edges()
	trip.offer_fare = maxi(0, int(trip.choice.get("offer_route_fare", 0)))
	if not trip.offer_id.is_empty():
		var offer_route_status := CharacterOfferModel.ride_route_status(app.run_state, trip.route, trip.target_id, trip.offer_fare)
		if trip.offer_id != trip.target_id or not bool(offer_route_status.get("available", false)):
			return _reject(trip, "The offered ride route is no longer available.", false)
	return _depart(trip, prepare_for_player)


func _show_departure(trip: Trip) -> void:
	app.travel_transition.show_travel_transition(trip.target_id, trip.target_label, "Leaving %s..." % str(trip.origin.get("display_name", "this room")))


func _depart(trip: Trip, prepare_for_player: bool) -> Dictionary:
	app.scene_overlays.clear_input_guard_modal_state(prepare_for_player)
	app.surface_clock.checkpoint_current_game_surface_ui_state()
	trip.departure_cadence = app.run_state.event_cadence.duplicate(true)
	trip.origin = RunState.environment_context_snapshot(app.run_state.current_environment)
	trip.ignored_entries = app.talk_queue.talk_entries_abandoned_on_travel(app.talk_queue.pending_talk_entries(), trip.target_id)
	if app.world_map_overlay != null:
		app.world_map_overlay.visible = false
	var detached_install := prepare_for_player and (trip.local_room or app.run_state.has_world_map())
	trip.atomic = trip.immediate or app.travel_transition.should_use_atomic_web_travel_transition()
	if trip.atomic or detached_install:
		app.travel_transition_active = true
		app.travel_transition_target_id = trip.target_id
		app.travel_transition_target_label = trip.target_label
		if app.travel_transition_overlay != null:
			app.travel_transition_overlay.visible = false
	else:
		_show_departure(trip)
	app._show_message("Traveling to %s..." % trip.target_label)
	if not trip.atomic:
		if detached_install:
			app._refresh_run_boundary()
		else:
			app._refresh()
	trip.record_stage("route_preflight_ms")
	trip.risk = {} if trip.local_room else app.run_state.travel_route_risk(trip.route, trip.target_id)
	var travel_run := app.run_state.detached_world_travel_candidate() if detached_install else app.run_state
	var failure := _advance_trip_clock(trip, travel_run, detached_install)
	if not failure.is_empty():
		return failure
	trip.record_stage("route_clock_ms")
	if detached_install:
		return _prepare_destination(trip, travel_run)
	var install_result := app.generator.enter_grand_casino_room_result_with_caller_rollback(app.run_state, trip.target_id) \
		if trip.local_room else app.generator.travel_environment_result_with_caller_rollback(app.run_state, trip.target_id, true)
	return _finish_travel_to(install_result, trip)


func _advance_trip_clock(trip: Trip, travel_run: RunState, detached_install: bool) -> Dictionary:
	trip.heat = travel_run.begin_travel_suspicion_decay(trip.route, trip.target_id)
	var force_walk := bool(trip.choice.get("force_walk_fallback", false))
	trip.method_kind = FoundationMain.WorldMapScript.TRAVEL_METHOD_WALK if force_walk else FoundationMain.WorldMapScript.travel_method_kind(
		trip.route, str(trip.choice.get("distance", trip.route.get("distance", ""))))
	trip.route["travel_method_kind"] = trip.method_kind
	trip.route["travel_method"] = FoundationMain.WorldMapScript.travel_method_label(trip.method_kind)
	if str(trip.route.get("method", "")).strip_edges().is_empty() or force_walk:
		trip.route["method"] = str(trip.route.get("travel_method", ""))
	trip.departure_status = app.run_state.travel_route_status(trip.route)
	if not trip.offer_id.is_empty():
		trip.departure_status = CharacterOfferModel.ride_route_status(app.run_state, trip.route, trip.target_id, trip.offer_fare)
	trip.minutes = maxi(1, int(trip.choice.get("travel_minutes", app._travel_clock_minutes_for_route(trip.route, force_walk))))
	var departed_game_clock_minutes := maxi(0, app.run_state.game_clock_minutes)
	trip.route["travel_minutes"] = trip.minutes
	trip.route["force_walk_fallback"] = force_walk
	trip.route["departed_game_clock_minutes"] = departed_game_clock_minutes
	trip.origin["departed_game_clock_minutes"] = departed_game_clock_minutes
	travel_run.current_environment["departed_game_clock_minutes"] = departed_game_clock_minutes
	trip.home_id = str(trip.choice.get("expected_active_home_node_id", "")).strip_edges()
	var defer_midnight_clock := detached_install \
		and trip.home_id.is_empty() and trip.offer_id.is_empty() \
		and travel_run.game_minute_of_day() + trip.minutes >= EnvironmentHours.MINUTES_PER_DAY
	var clock_result := {} if defer_midnight_clock else travel_run.advance_game_clock_minutes(trip.minutes)
	if not defer_midnight_clock and not bool(clock_result.get("ok", false)):
		return _reject_result(trip, clock_result, "Travel time could not advance safely.")
	if not trip.home_id.is_empty() and not CharacterOfferModel.ride_home_matches(travel_run, trip.home_id):
		return _reject(trip, "Home access will not last through arrival.", false)
	if not trip.offer_id.is_empty():
		var offer_arrival_status := CharacterOfferModel.ride_route_status(travel_run, trip.route, trip.target_id, trip.offer_fare)
		var offer_destination_node := FoundationMain.WorldMapScript.node_metadata_by_id(travel_run.world_map, trip.offer_id)
		var offer_destination := app._environment_archetype(str(offer_destination_node.get("archetype_id", trip.offer_id)))
		if offer_destination.is_empty() or not bool(offer_arrival_status.get("available", false)) \
				or not FoundationMain.TutorialFlowScript.environment_open_at(travel_run, offer_destination, travel_run.game_minute_of_day()):
			return _reject(trip, "The offered destination will not be available on arrival.", false)
	if defer_midnight_clock:
		trip.staged_clock_minutes = trip.minutes
	else:
		trip.route["arrived_game_clock_minutes"] = maxi(departed_game_clock_minutes, travel_run.game_clock_minutes)
	return {}


func _prepare_destination(trip: Trip, travel_run: RunState) -> Dictionary:
	var finish := _finish_travel_to.bind(trip, true)
	if bool(trip.choice.get("presentation_from_travel_menu", false)) and bool(trip.route["presentation_world_travel"]):
		var target := FoundationMain.WorldMapScript.node_metadata_by_id(app.run_state.world_map, trip.target_id)
		var destination_archetype := str(target.get("archetype_id", trip.target_id))
		app.travel_transition.build_travel_cinematic_overlay()
		app.travel_cinematic_overlay.queue_departure_art({
			"effective_destination_archetype_id": destination_archetype,
			"travel_method_kind": trip.method_kind,
			"presentation_key": FoundationMain.TravelJourneyReceiptScript.PRESENTATION_KEY if trip.origin.get("archetype_id") == "back_alley" and destination_archetype == "bar" else FoundationMain.TravelJourneyReceiptScript.STANDARD_PRESENTATION_KEY,
			"route_risk": trip.risk,
		}, app.travel_transition.should_use_atomic_web_travel_transition())
	var offered_ride := trip.offered_ride()
	var staged_clock_minutes := trip.staged_clock_minutes
	if app.travel_transition.should_use_atomic_web_travel_transition():
		if not is_instance_valid(app.travel_cinematic_overlay) or not app.travel_cinematic_overlay.departure_pending():
			_show_departure(trip)
		app._player_map_travel_staged = true
		app._stage_player_map_travel(trip.target_id, app.run_state, travel_run, finish, trip.rollback,
			trip.local_room, offered_ride, trip.route, staged_clock_minutes)
		return {"ok": true, "preparing": true}
	var trip_generator := RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts_to_generator(trip_generator)
	var prepare := app._prepare_native_travel_with_modules.bind(trip_generator, travel_run, trip.target_id,
		trip.local_room, trip.route, staged_clock_minutes)
	app._player_map_travel_thread = Thread.new()
	var worker_error := app._player_map_travel_thread.start(prepare, Thread.PRIORITY_LOW)
	if worker_error == OK:
		app._player_map_travel_completion = complete_player_map_travel.bind(app.run_state, travel_run, finish, trip.rollback, offered_ride, trip_generator)
		_native_travel_publish_frame = Engine.get_process_frames() + 2
		_show_departure(trip)
		return {"ok": true, "preparing": true}
	app._player_map_travel_thread = null
	var clock_failure: Dictionary = app._prepare_detached_travel_clock.call(travel_run, trip.route, staged_clock_minutes)
	if not clock_failure.is_empty():
		_reject(trip, str(clock_failure["errors"][0]))
		return clock_failure
	var fallback := trip_generator.enter_grand_casino_room_result_with_caller_rollback(travel_run, trip.target_id) \
		if trip.local_room else trip_generator.travel_environment_result_with_caller_rollback(travel_run, trip.target_id, true)
	app.generator = trip_generator
	if bool(fallback.get("ok", false)):
		app.run_state.publish_world_travel_candidate(travel_run)
	return _finish_travel_to(fallback, trip)


func finish_player_map_travel(wait: bool = false) -> void:
	if app._player_map_travel_thread == null:
		return
	if not wait and Engine.get_process_frames() < _native_travel_publish_frame:
		return
	if is_instance_valid(app.travel_cinematic_overlay) and not app.travel_cinematic_overlay.poll_departure_art(wait):
		return
	if not wait and app._player_map_travel_thread.is_alive():
		return
	if not wait and is_instance_valid(app.travel_cinematic_overlay) and app.travel_cinematic_overlay.street_ride_in_motion():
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
		app.travel_transition.cancel_quoted_map_departure()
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
		app.travel_transition.cancel_quoted_map_departure()
		if offered_ride:
			app.popup_choices.reject_offer()
			return
	settle_world_map_travel_confirmation(result, lifecycle_rollback)


func settle_world_map_travel_confirmation(travel_result: Dictionary, caller_rollback: Dictionary) -> void:
	if bool(travel_result.get("ok", false)):
		app.ui_recovery.commit_coach_attention(caller_rollback)
	else:
		var travel_errors := FoundationMain.JsonCoerceScript._copy_array(travel_result.get("errors", []))
		var rejection := str(travel_errors[0]) if not travel_errors.is_empty() else "The trip could not be completed safely."
		app._show_environment_action_acknowledgement(rejection)
		app.ui_recovery.refresh_after_rollback(caller_rollback)


func _finish_travel_to(install_result: Dictionary, trip: Trip, deferred: bool = false) -> Dictionary:
	if not bool(install_result.get("ok", false)):
		if trip.local_room:
			return _reject_result(trip, install_result, "The interior casino room could not be prepared.")
		var retry_result := _retry_travel_without_invalid_scenario(trip, deferred)
		if not retry_result.is_empty():
			return retry_result
		return _reject_result(trip, install_result, "Travel destination could not be installed.")
	if trip.local_room and bool(trip.choice.get("high_limit_buy_in", false)):
		app.run_state.narrative_flags["grand_casino_high_limit_access"] = true
		app.run_state.narrative_flags["grand_casino_high_limit_access_method"] = "cash_buy_in"
	if not bool(install_result.get("scenario_finalized", false)):
		var destination_finalization := app.run_state.scenario_finalize_installed_environment(
			app.library,
			FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_context", {}))
		)
		if not bool(destination_finalization.get("ok", false)):
			return _reject_result(trip, destination_finalization, "The arrived room could not be finalized safely.")
	trip.record_stage("destination_generation_install_ms")
	var delivery_arrival := app.run_state.delivery_resolve_travel_arrival(trip.route, trip.risk) if app.run_state.delivery_has_active_run() else {}
	if not delivery_arrival.is_empty() and not bool(delivery_arrival.get("ok", false)):
		return _reject_result(trip, delivery_arrival, str(delivery_arrival.get("message", "Delivery arrival could not be resolved safely.")))
	if not trip.home_id.is_empty() and not _arrived_home(trip.home_id):
		return _reject(trip, "The active home could not be installed safely.", false)
	if not trip.offer_id.is_empty() and app.run_state.current_world_node_id() != trip.offer_id:
		return _reject(trip, "The offered destination could not be installed safely.", false)
	var travel_decay := _enter_room(trip)
	var destination_name := str(app.run_state.current_environment.get("display_name", trip.target_label))
	var travel_result := _travel_result(trip, destination_name, travel_decay, delivery_arrival)
	trip.record_stage("destination_postprocess_ms")
	travel_result["defer_bankroll_zero_failure"] = true
	var applied := bool(GameModule.apply_result(app.run_state, travel_result).get("ok", false))
	if applied:
		app.run_state.evaluate_immediate_terminal_state(false)
	if not trip.ignored_entries.is_empty():
		app.talk_queue.apply_talk_ignore_penalty(trip.ignored_entries, "travel")
	if not trip.home_id.is_empty() and (not applied or not _arrived_home(trip.home_id)):
		return _reject(trip, "The home arrival consequences could not settle safely.", false)
	if not trip.offer_id.is_empty() and (not applied or app.run_state.current_world_node_id() != trip.offer_id):
		return _reject(trip, "The offered arrival consequences could not settle safely.", false)
	app.run_state.travel_journey_receipt = FoundationMain.TravelJourneyReceiptScript.build(app.run_state,
		trip.origin, app.run_state.current_environment, trip.target_id, trip.route, trip.departure_status, trip.risk, travel_result) if applied else {}
	trip.record_stage("result_publish_ms")
	_present_arrival(trip, travel_result, destination_name)
	app.ui_recovery.commit_coach_attention(trip.rollback)
	return {"ok": true, "errors": [], "travel_result": travel_result.duplicate(true)}


func _arrived_home(home_id: String) -> bool:
	return CharacterOfferModel.ride_home_matches(app.run_state, home_id) \
		and app.run_state.current_world_node_id() == home_id and app.run_state.is_current_home_environment()


func _enter_room(trip: Trip) -> Dictionary:
	app.popup_choices.hide_event_choice_popup()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	if app.coach_overlay != null:
		var completed_travel_lesson_id: String = app.coach_overlay.active_lesson_id()
		if app.coach_overlay.notify_action("travel:%s" % trip.target_id) and not completed_travel_lesson_id.is_empty():
			app.coach_guidance.advance_completed_tutorial_action_dialogue(completed_travel_lesson_id)
	app.surface_clock.reset_game_surface_runtime_state(false)
	app.surface_clock.clear_active_game_binding()
	if not trip.local_room:
		var numbers_travel_actions := app.run_state.advance_numbers_past_post_travel_actions(trip.minutes)
		if numbers_travel_actions > 0:
			trip.route["numbers_past_post_travel_actions"] = numbers_travel_actions
	app.run_state.clear_closing_time_state()
	var travel_decay := app.run_state.finish_travel_suspicion_decay(trip.heat)
	if app.travel_transition.should_use_atomic_web_travel_transition():
		app.call_deferred("_update_procedural_music")
	else:
		app.game_audio.update_music()
	app.current_game = null
	app.last_game_result = {}
	app.last_item_result = {}
	app.last_hook_result = {}
	app._clear_room_selections()
	app.room_catalog.clear_interaction_focus(false, false)
	if app.environment_canvas != null:
		app.environment_canvas.set_selected_object("", true)
	return travel_decay


func _travel_result(trip: Trip, destination_name: String, travel_decay: Dictionary, delivery_arrival: Dictionary) -> Dictionary:
	var status := trip.departure_status.duplicate(true) if not trip.departure_status.is_empty() else app.run_state.travel_route_status(trip.route)
	var travel_result: Dictionary = app.FoundationTravelViewModelScript.travel_result(trip.target_id, destination_name,
		trip.route, trip.origin, app.run_state.current_environment, travel_decay, trip.risk, status,
		app.run_state.game_clock_minutes, app.run_state.drunk_level)
	var delivery_resolution_message := str(delivery_arrival.get("message", "")).strip_edges()
	if bool(delivery_arrival.get("resolved", false)) and not delivery_resolution_message.is_empty():
		_append_message(travel_result, delivery_resolution_message)
	if not trip.local_room:
		app.run_state.crew_rook_finish_ride()
	if bool(delivery_arrival.get("handoff_ready", false)):
		_append_message(travel_result, str(delivery_arrival.get("message", "The marked hand is waiting inside.")))
	var grand_casino_entry_cue := app.run_state.consume_grand_casino_entry_cue()
	if not grand_casino_entry_cue.is_empty():
		var cue_message := str(grand_casino_entry_cue.get("message", "")).strip_edges()
		if not cue_message.is_empty():
			_append_message(travel_result, cue_message)
	if not trip.ignored_entries.is_empty():
		_append_message(travel_result, app.talk_queue.talk_ignore_message(trip.ignored_entries, "travel"))
	return travel_result


static func _append_message(result: Dictionary, message: String) -> void:
	result["message"] = "%s %s" % [str(result.get("message", "")), message]
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	deltas["messages"] = [result["message"]]
	result["deltas"] = deltas


func _present_arrival(trip: Trip, travel_result: Dictionary, destination_name: String) -> void:
	var menu_confirmed: bool = typeof(trip.choice.get("presentation_from_travel_menu")) == TYPE_BOOL and trip.choice.get("presentation_from_travel_menu") == true
	if menu_confirmed:
		if not app.travel_transition.begin_travel_presentation(app.run_state.travel_journey_receipt):
			app.travel_transition.cancel_quoted_map_departure()
	elif not app.run_state.travel_journey_receipt.is_empty():
		app.run_state.acknowledge_travel_journey_receipt(str(app.run_state.travel_journey_receipt.get("journey_id", "")))
	app.last_hook_result = travel_result.duplicate(true)
	app.room_catalog.queue_room_publication_check()
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(travel_result.get("message", "Travel complete: %s." % destination_name)))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	trip.record_stage("result_present_save_ms")
	var defer_arrival_render := trip.atomic and app.travel_transition.should_use_atomic_web_travel_transition()
	if not trip.atomic:
		app._invalidate_run_screen_layout()
		app._refresh_run_boundary()
		if app.travel_transition_active:
			app.travel_transition.update_travel_transition("Arrived at %s" % destination_name, "The room is ready.")
	if not defer_arrival_render or app.travel_presentation_active:
		app._hide_travel_transition()
	app.conversations.queue_normal_grand_host_greeting(trip.origin)
	var travel_context := {
		"trigger": "travel",
		"type": "travel",
		"source": "travel",
		"target_id": trip.target_id,
		"travel_method_kind": trip.method_kind,
		"travel_method": FoundationMain.WorldMapScript.travel_method_label(trip.method_kind),
		"turns": int(trip.origin.get("turns", 0)),
	}
	var queued_events := app.talk_queue.enqueue_triggered_events_for_context("travel", travel_context, trip.origin, trip.departure_cadence)
	if queued_events:
		app.autosaves.save_run("Autosaved.")
		if not app.talk_queue.show_next_pending_triggered_event():
			app.talk_queue.refresh_talk_dock()
	if not trip.atomic:
		if queued_events:
			app._refresh_run_boundary()
		app._finish_foundation_refresh()
	else:
		if defer_arrival_render:
			app.call_deferred("_refresh_after_atomic_travel", app.run_state, str(app.run_state.travel_journey_receipt.get("journey_id", "")), app.travel_presentation_active, app.run_state.current_environment)
		else:
			app._refresh()
	if trip.timed:
		trip.record_stage("triggered_events_refresh_ms")
		app.perf_telemetry_overlay.mark_event("corner_store_travel_stage_timing", {
			"target_id": trip.target_id,
			"stages": trip.stages,
			"total_ms": float(Time.get_ticks_usec() - trip.started_usec) / 1000.0,
		})


func _retry_travel_without_invalid_scenario(trip: Trip, deferred: bool) -> Dictionary:
	if bool(trip.choice.get("scenario_install_retry", false)):
		return {}
	if trip.offered_ride():
		return {}
	if app.generator == null or not app.generator.has_method("environment_install_failure_snapshot"):
		return {}
	var failure: Dictionary = app.generator.environment_install_failure_snapshot()
	if str(failure.get("target_id", "")).strip_edges() != trip.target_id or str(failure.get("scenario_id", "")).strip_edges().is_empty():
		return {}
	app.ui_recovery.restore(trip.rollback)
	if not app.room_catalog.suppress_failed_standard_scenario(failure, trip.target_id):
		return {}
	app.generator = RunGenerator.new(app.library)
	app.script_loader.publish_cached_game_module_scripts_to_generator()
	var retry_choice := trip.choice.duplicate(true)
	retry_choice["scenario_install_retry"] = true
	# A staged arrival runs after the caller has returned. Retry from the restored room.
	var caller_rollback := trip.rollback if trip.caller_owns_rollback and not deferred else {}
	return _begin_trip(Trip.new(trip.target_id, trip.target_label, retry_choice, trip.immediate, caller_rollback), false)
