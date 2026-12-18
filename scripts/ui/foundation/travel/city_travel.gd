extends RefCounted

var app: FoundationMain
var _world_map_room_stamp := PackedInt64Array()
var world_map_button_relayout_deferred := false
var _city_destination_rows: Array[String] = []


func _init(scene: FoundationMain) -> void:
	app = scene


func select_travel_option(target_id: String) -> bool:
	if app.input_policy.guard_player_input_route():
		return false
	var choice := route_choice(target_id)
	if choice.is_empty():
		app._show_message("No open route leads there from this room.")
		return false
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_TRAVEL
	app._set_current_screen(FoundationMain.SCREEN_TRAVEL)
	var choice_target_id := str(choice.get("id", ""))
	app.room_interaction.focus_interactable_object("travel:leave")
	app.selected_world_map_node_id = choice_target_id
	if not bool(choice.get("enabled", true)):
		app._show_message(str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")))
		refresh_world_map_overlay()
		app._refresh_after_environment_selection()
		return false
	app.selected_travel_target_id = choice_target_id
	app.selected_travel_label = str(choice.get("label", app.selected_travel_target_id))
	app._show_message("Route marked: %s." % app.selected_travel_label)
	refresh_world_map_overlay()
	app._refresh_after_environment_selection()
	return true


func confirm_selected_travel(require_immediate_result: bool = false, prepared_lifecycle_rollback: Dictionary = {}) -> bool:
	var caller_rollback := prepared_lifecycle_rollback if not prepared_lifecycle_rollback.is_empty() else app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(caller_rollback)
	var result := _confirm_selected_travel_with_lifecycle_snapshot(require_immediate_result, caller_rollback)
	if not bool(result.get("preparing", false)):
		app.ui_recovery.commit_coach_attention(caller_rollback)
	return bool(result.get("ok", false))


func _confirm_selected_travel_with_lifecycle_snapshot(require_immediate_result: bool, caller_rollback: Dictionary) -> Dictionary:
	if not app.room_catalog.room_action_authority_available():
		return {"ok": false}
	if app.run_state == null:
		return {"ok": false}
	if app.input_policy.guard_player_input_route(app._closing_time_blocks_environment_actions()):
		return {"ok": false}
	if app.selected_travel_target_id.is_empty():
		app._show_message("Select a travel destination first.")
		return {"ok": false}
	var choice := route_choice(app.selected_travel_target_id)
	if app.travel_transition_active or app.travel_presentation_active:
		app._show_message("Travel is already in progress.")
		return {"ok": false}
	if choice.is_empty():
		app._show_message("No open route leads there from this room.")
		app._clear_selected_travel()
		app._refresh()
		return {"ok": false}
	if not bool(choice.get("enabled", true)):
		app._show_message(str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")))
		app._refresh()
		return {"ok": false}
	choice = choice.duplicate(true)
	choice["presentation_from_travel_menu"] = true
	var prepare_for_player := not require_immediate_result and app.is_inside_tree()
	return app.travel_arrival.travel_to_with_lifecycle_snapshot(str(choice.get("id", "")),
		str(choice.get("label", choice.get("id", ""))), choice, require_immediate_result, caller_rollback, prepare_for_player)


func wait_out_police_sweep() -> bool:
	if app.run_state == null or app.input_policy.guard_player_input_route(false, "sweep_wait"):
		return false
	var result := app.run_state.perform_sweep_wait_action()
	app._show_message(str(result.get("message", "There is no sweep to wait out.")))
	if not bool(result.get("ok", false)):
		app._refresh()
		return false
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("sweep_wait"):
		app._refresh()
		return true
	app._refresh()
	return true


func open_world_map(force_closing_allowed: bool = false, emergency_room_recovery: bool = false) -> bool:
	if app.run_state == null:
		return false
	if app._is_environment_test_session():
		app.room_workshop.open_environment_test_menu()
		return true
	if emergency_room_recovery:
		if not app.room_catalog.room_recovery_active_for_current_room() or not app.input_policy.blocking_modal_message().is_empty():
			return false
	elif app.input_policy.guard_player_input_route(force_closing_allowed, "map"):
		return false
	var previous_room := app.inventory_ui.read_only_room_stamp(app.current_screen)
	app.world_map_previous_focus_owner = app.get_viewport().gui_get_focus_owner() if app.modal_focus_scope == null else null
	app.room_interaction.clear_interaction_focus(false, false)
	if app.environment_canvas != null:
		app.environment_canvas.set_selected_object("")
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_TRAVEL
	app._set_current_screen(FoundationMain.SCREEN_TRAVEL)
	app._clear_world_map_selection(false)
	if app.world_map_overlay != null:
		app.world_map_overlay.visible = true
		app.world_map_overlay.move_to_front()
	app.scene_overlays.layout_world_map_panel()
	app.coach_guidance.sync_coach_focus_visibility()
	request_world_map_button_relayout()
	if previous_room.is_empty():
		app._refresh()
	else:
		app._invalidate_run_screen_layout()
		if app._refresh_run_boundary() and previous_room == app.inventory_ui.read_only_room_stamp(FoundationMain.SCREEN_TRAVEL) \
				and not app.room_catalog.environment_canvas_snapshot_is_stale():
			app._render_prepared_environment_header()
			app._render_prepared_environment_overlays()
			app._finish_run_refresh_controls()
		else:
			app._finish_foundation_refresh()
	if app.world_map_nodes_layer.has_method("show_all_stops"):
		app.world_map_nodes_layer.show_all_stops(false)
	_world_map_room_stamp = app.inventory_ui.read_only_room_stamp(FoundationMain.SCREEN_TRAVEL)
	if app.modal_focus_scope != null and app.world_map_overlay != null:
		var map_controls := _world_map_focus_controls()
		var initial_focus: Control = map_controls[0] if not map_controls.is_empty() else app.world_map_close_button
		app.modal_focus_scope.call("push_scope", app.world_map_overlay, initial_focus, null, map_controls)
	app.call_deferred("_focus_world_map_entry")
	return true


func prewarm_world_map_overlay_for_run() -> void:
	if app.run_state == null or app.world_map_overlay == null:
		return
	if not app.run_state.has_world_map() and not app._is_meta_session():
		return
	var was_visible := app.world_map_overlay.visible
	app._clear_world_map_selection(false)
	app.world_map_overlay.visible = true
	refresh_world_map_overlay()
	_set_world_map_detail_badges(_world_map_detail_badge_prewarm_sample())
	_set_world_map_detail_badges([])
	app.world_map_overlay.visible = was_visible


func close_world_map() -> void:
	var previous_room := _world_map_room_stamp
	var reuse_room := not previous_room.is_empty() and previous_room == app.inventory_ui.read_only_room_stamp(FoundationMain.SCREEN_TRAVEL) \
		and app.input_policy.world_map_overlay_is_visible()
	_world_map_room_stamp = PackedInt64Array()
	if app.world_map_overlay_controller != null:
		app.world_map_overlay_controller.cancel_navigation_gesture()
	app._clear_world_map_selection(false)
	if app.world_map_overlay != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.world_map_overlay)
		app.world_map_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()
	if app.current_screen == FoundationMain.SCREEN_TRAVEL:
		app._set_current_screen(FoundationMain.SCREEN_ENVIRONMENT)
		if reuse_room and app.inventory_ui.settle_read_only_room_return(previous_room):
			app.environment_canvas.clear_world_map_snapshot()
			app._render_prepared_environment_header()
			app._render_prepared_environment_overlays()
			app._finish_run_refresh_controls()
		else:
			app._refresh()
	if app.modal_focus_scope == null:
		app.call_deferred("_restore_world_map_focus")
	else:
		app.world_map_previous_focus_owner = null


func _world_map_focus_controls() -> Array[Control]:
	var controls: Array[Control] = []
	if app.world_map_overlay_controller == null or not app.world_map_overlay_controller.has_method("focus_controls"):
		return controls
	if is_instance_valid(app.city_destinations_menu) and app.city_destinations_menu.is_visible_in_tree() and not app.city_destinations_menu.disabled:
		controls.append(app.city_destinations_menu)
	if is_instance_valid(app.city_view_menu) and app.city_view_menu.is_visible_in_tree():
		controls.append(app.city_overview_button)
		controls.append(app.city_view_menu)
	for value in app.world_map_overlay_controller.call("focus_controls"):
		var control := value as Control
		if control != null:
			controls.append(control)
	return controls


func refresh_world_map_focus_scope() -> void:
	if app.world_map_overlay == null or not app.world_map_overlay.visible:
		return
	if app.modal_focus_scope == null or app.modal_focus_scope.call("active_root") != app.world_map_overlay:
		if app.world_map_overlay_controller != null:
			app.world_map_overlay_controller.refresh_focus_neighbors()
		return
	# The active modal handles keyboard and controller traversal itself.
	# Moving a pin does not also need four Godot spatial-neighbor searches.
	var controls := _world_map_focus_controls()
	var preferred: Control = controls[0] if not controls.is_empty() else app.world_map_close_button
	app.modal_focus_scope.call("refresh_scope", app.world_map_overlay, preferred, controls)


func hide_world_map_overlay() -> void:
	_world_map_room_stamp = PackedInt64Array()
	app._clear_world_map_selection(false)
	if app.world_map_overlay != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.world_map_overlay)
		app.world_map_overlay.visible = false
	app.world_map_previous_focus_owner = null


func select_world_map_node(node_id: String) -> bool:
	if app.input_policy.guard_blocking_decision_or_transition():
		return false
	var clean_id := node_id.strip_edges()
	if clean_id.is_empty():
		return false
	app.scene_overlays.sync_world_map_overlay_controller_from_host()
	if app._is_meta_session():
		return _select_meta_world_map_node(clean_id)
	if app.run_state != null and app.run_state.has_world_map() and not FoundationMain.WorldMapScript.is_node_visible(app.run_state.world_map, clean_id):
		app._show_message("That stop is not on your map yet.")
		refresh_world_map_overlay()
		return false
	var choice := route_choice(clean_id)
	var current_node_id := app.run_state.current_world_node_id() if app.run_state != null else ""
	var visible_node_ids := _world_map_node_ids(world_map_snapshot())
	if not choice.is_empty() and not visible_node_ids.has(clean_id):
		visible_node_ids.append(clean_id)
	var result: Dictionary = app.world_map_overlay_controller.select_run_node(clean_id, current_node_id, visible_node_ids, choice)
	app.scene_overlays.sync_world_map_overlay_controller_to_host()
	var message := str(result.get("message", ""))
	if not message.is_empty():
		app._show_message(message)
	if bool(result.get("refresh", false)):
		if OS.has_feature("web") and app.input_policy.world_map_overlay_is_visible() and app.world_map_layout_snapshot.has("city_seed"):
			app._present_web_city_selection(choice)
		else:
			refresh_world_map_overlay(choice)
	if bool(result.get("ok", false)) and bool(choice.get("enabled", false)) and not OS.has_feature("web"):
		var departure := _map_departure_quote(clean_id, choice)
		if not departure.is_empty():
			app.travel_transition.build_travel_cinematic_overlay()
			app.travel_cinematic_overlay.queue_departure_art(departure)
	return bool(result.get("ok", false))


func queue_player_map_travel() -> void:
	if not app._pending_player_map_travel.is_empty() or app.input_policy.guard_blocking_decision_or_transition():
		return
	var choice := route_choice(app.selected_world_map_node_id)
	if app._is_meta_session() or not bool(choice.get("enabled", false)):
		app.confirm_world_map_travel()
		return
	var departure := _map_departure_quote(app.selected_world_map_node_id, choice)
	app._pending_player_map_travel = {"run": app.run_state, "target_id": app.selected_world_map_node_id,
		"frame": Engine.get_process_frames(), "departure": departure}
	if OS.has_feature("web") and not departure.is_empty():
		app.travel_transition.build_travel_cinematic_overlay()
		app.travel_cinematic_overlay.queue_departure_art(departure)
	if not app.travel_transition.should_use_atomic_web_travel_transition():
		app.game_module_script_prewarm_requests.clear()
	app.world_map_confirm_button.text = "Preparing..."
	app.world_map_confirm_button.disabled = true


func advance_player_map_travel() -> void:
	if is_instance_valid(app.world_map_nodes_layer) and bool(app.world_map_nodes_layer.get("loading")):
		return
	var frames_waited := Engine.get_process_frames() - int(app._pending_player_map_travel["frame"])
	if frames_waited < 2:
		return
	if not bool(app._pending_player_map_travel.get("departure_started", false)):
		var departure: Dictionary = app._pending_player_map_travel["departure"]
		if not departure.is_empty() and is_instance_valid(app.travel_cinematic_overlay) \
				and not app.travel_cinematic_overlay.poll_departure_art():
			return
		app._pending_player_map_travel["departure_started"] = true
		if app._pending_player_map_travel["run"] == app.run_state:
			_begin_quoted_map_departure(departure)
		return
	if app.script_prewarm_thread != null or not app.game_module_script_prewarm_requests.is_empty():
		return
	var pending := app._pending_player_map_travel
	app._pending_player_map_travel = {}
	app.world_map_confirm_button.text = "Travel"
	if pending["run"] != app.run_state or str(pending["target_id"]) != app.selected_world_map_node_id:
		cancel_quoted_map_departure()
		refresh_world_map_overlay()
		return
	app.world_map_confirm_button.disabled = false
	var result := confirm_world_map_travel(true)
	if bool(result.get("preparing", false)):
		app._pending_player_map_travel = pending
	elif not bool(result.get("ok", false)):
		cancel_quoted_map_departure()


func _map_departure_quote(target_id: String, choice: Dictionary) -> Dictionary:
	if app.run_state == null or (app.user_settings != null and app.user_settings.reduce_motion):
		return {}
	var route: Dictionary = choice.get("route", {})
	var method := str(choice.get("travel_method_kind", ""))
	if bool(choice.get("local_casino_room", false)) or bool(choice.get("local_door", false)) \
			or method not in FoundationMain.TravelJourneyReceiptScript.STANDARD_METHOD_KINDS \
			or bool(app.run_state.travel_route_risk(route, target_id).get("triggered", false)):
		return {}
	var target := FoundationMain.WorldMapScript.node_metadata_by_id(app.run_state.world_map, target_id)
	var archetype := str(target.get("archetype_id", target_id))
	var source_archetype := str(app.run_state.current_environment.get("archetype_id", ""))
	return {
		"origin_archetype_id": source_archetype,
		"departed_game_clock_minutes": app.run_state.game_clock_minutes,
		"presentation_key": FoundationMain.TravelJourneyReceiptScript.PRESENTATION_KEY if source_archetype == "back_alley" and archetype == "bar" else FoundationMain.TravelJourneyReceiptScript.STANDARD_PRESENTATION_KEY,
		"travel_method_kind": method, "travel_method_label": FoundationMain.WorldMapScript.travel_method_label(method),
		"base_minutes": int(choice.get("travel_minutes", 0)), "quoted_departure_fare": int(choice.get("cost", 0)),
		"origin_label": str(app.run_state.current_environment.get("display_name", "")),
		"effective_destination_archetype_id": archetype, "destination_label": str(choice.get("label", target_id)),
	}


func _begin_quoted_map_departure(quote: Dictionary) -> void:
	if quote.is_empty():
		return
	app.travel_transition.build_travel_cinematic_overlay()
	var contrast := app.user_settings != null and app.user_settings.high_contrast
	var text_scale := app.user_settings.text_scale() * app.user_settings.ui_scale if app.user_settings != null else 1.0
	var appearance := FoundationMain.CharacterAppearanceSnapshotScript.from_run(app.run_state, app.library)
	app.travel_cinematic_overlay.city_map = app.world_map_nodes_layer
	app.travel_cinematic_overlay.present_departure(quote, contrast, text_scale, appearance)


func cancel_quoted_map_departure() -> void:
	if is_instance_valid(app.travel_cinematic_overlay) and app.travel_cinematic_overlay.departure_pending():
		app.travel_cinematic_overlay.cancel()


func confirm_world_map_travel(prepare_for_player: bool) -> Dictionary:
	var caller_rollback := app.ui_recovery.capture()
	if app.input_policy.guard_blocking_decision_or_transition():
		return {"ok": false, "errors": ["Travel is currently blocked."]}
	app.scene_overlays.sync_world_map_overlay_controller_from_host()
	var confirmed_target_id := app.selected_world_map_node_id
	if confirmed_target_id.is_empty() and not app.selected_travel_target_id.is_empty():
		confirmed_target_id = app.selected_travel_target_id
	if confirmed_target_id.is_empty():
		app._show_message("Select a map stop first.")
		app.ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": ["Select a map stop first."]}
	if app._is_meta_session():
		var meta_result := _confirm_meta_world_map_travel()
		if not bool(meta_result.get("ok", false)):
			app.ui_recovery.restore(caller_rollback)
		return meta_result
	var coach_travel_action := "travel:%s" % confirmed_target_id
	var choice := route_choice(confirmed_target_id)
	var result: Dictionary = app.world_map_overlay_controller.confirm_run_selection(choice)
	app.scene_overlays.sync_world_map_overlay_controller_to_host()
	if str(result.get("action", "")) != "travel":
		var message := str(result.get("message", ""))
		if not message.is_empty():
			app._show_message(message)
		if bool(result.get("refresh", false)):
			refresh_world_map_overlay()
		app.ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": [message if not message.is_empty() else "Map travel is not available."]}
	if app.world_map_overlay != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.world_map_overlay)
		app.world_map_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()
	app.ui_recovery.protect_coach_attention(caller_rollback)
	if app.coach_overlay != null:
		var completed_lesson_id: String = app.coach_overlay.active_lesson_id()
		if app.coach_overlay.notify_action(coach_travel_action) and not completed_lesson_id.is_empty():
			app.coach_guidance.advance_completed_tutorial_action_dialogue(completed_lesson_id)
	var travel_choice := FoundationMain.JsonCoerceScript._copy_dict(result.get("choice", {}))
	travel_choice["_caller_presents_travel_failure"] = true
	travel_choice["presentation_from_travel_menu"] = true
	var travel_result := app.travel_arrival.travel_to_with_lifecycle_snapshot(str(result.get("target_id", "")), str(result.get("label", result.get("target_id", ""))), travel_choice, true, caller_rollback, prepare_for_player)
	if not bool(travel_result.get("preparing", false)):
		settle_world_map_travel_confirmation(travel_result, caller_rollback)
	return travel_result


func settle_world_map_travel_confirmation(travel_result: Dictionary, caller_rollback: Dictionary) -> void:
	if bool(travel_result.get("ok", false)):
		app.ui_recovery.commit_coach_attention(caller_rollback)
	else:
		var travel_errors := FoundationMain.JsonCoerceScript._copy_array(travel_result.get("errors", []))
		var rejection := str(travel_errors[0]) if not travel_errors.is_empty() else "The trip could not be completed safely."
		app._show_environment_action_acknowledgement(rejection)
		app.ui_recovery.refresh_after_rollback(caller_rollback)


func _select_meta_world_map_node(node_id: String) -> bool:
	var choice := app._meta_travel_choice(node_id)
	var result: Dictionary = app.world_map_overlay_controller.select_meta_node(node_id, app.meta_session_location_id, _meta_map_node_ids(), choice)
	app.scene_overlays.sync_world_map_overlay_controller_to_host()
	var message := str(result.get("message", ""))
	if not message.is_empty():
		app._show_message(message)
	if bool(result.get("refresh", false)):
		refresh_world_map_overlay()
	return bool(result.get("ok", false))


func _confirm_meta_world_map_travel() -> Dictionary:
	var caller_rollback := app.ui_recovery.capture()
	var choice := app._meta_travel_choice(app.selected_world_map_node_id)
	var result: Dictionary = app.world_map_overlay_controller.confirm_meta_selection(app.meta_session_location_id, choice)
	app.scene_overlays.sync_world_map_overlay_controller_to_host()
	if str(result.get("action", "")) != "meta_travel":
		var message := str(result.get("message", ""))
		if not message.is_empty():
			app._show_message(message)
		if bool(result.get("refresh", false)):
			refresh_world_map_overlay()
		app.ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": [message if not message.is_empty() else "Meta travel is not available."]}
	if app.world_map_overlay != null:
		if app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.world_map_overlay)
		app.world_map_overlay.visible = false
	var target_id := str(result.get("target_id", FoundationMain.META_LOCATION_HOME))
	if target_id == FoundationMain.META_LOCATION_START_RUN:
		app.start_meta_quick_run()
		return {"ok": true, "errors": []}
	var meta_result := app.meta_items.enter_meta_location(target_id)
	if not bool(meta_result.get("ok", false)):
		app.ui_recovery.restore(caller_rollback)
	return meta_result


func _sync_city_destinations(snapshot: Dictionary) -> void:
	app.city_destinations_menu.visible = snapshot.has("city_seed")
	if not app.city_destinations_menu.visible:
		return
	var menu := app.city_destinations_menu.get_popup()
	var rows: Array[String] = []
	var destinations: Array[String] = []
	for node: Dictionary in snapshot.get("nodes", []):
		if node.get("id", "") == snapshot.get("current_node_id", "") or not node.get("travel_enabled", false):
			continue
		var label := str(node.get("label", node.get("display_name", node.id)))
		var method := str(node.get("travel_method", ""))
		destinations.append(node.id)
		rows.append(label if method.is_empty() else "%s   ·   %s" % [label, method])
	var rebuild := rows != _city_destination_rows or menu.item_count != destinations.size()
	if not rebuild:
		for index in destinations.size():
			if menu.get_item_metadata(index) != destinations[index]:
				rebuild = true
				break
	if rebuild:
		_city_destination_rows = rows
		menu.clear()
		for index in destinations.size():
			menu.add_radio_check_item(rows[index])
			menu.set_item_metadata(index, destinations[index])
	var selected: String = snapshot.get("selected_node_id", "")
	for index in destinations.size():
		var checked := destinations[index] == selected
		if menu.is_item_checked(index) != checked:
			menu.set_item_checked(index, checked)
	app.city_destinations_menu.text = "Destinations (%d)  ▾" % menu.item_count
	app.city_destinations_menu.disabled = menu.item_count == 0


func refresh_world_map_overlay(quoted_choice: Dictionary = {}, prepared_snapshot: Dictionary = {}) -> void:
	var staged := not prepared_snapshot.is_empty()
	if not staged:
		app._world_map_selection_revision += 1
		app._world_map_detail_pending = false
	if app.world_map_overlay == null or not app.world_map_overlay.visible:
		return
	app.scene_overlays.ensure_world_map_overlay_controller()
	var snapshot := prepared_snapshot if staged else world_map_snapshot()
	if app.run_state != null and app.run_state.has_world_map() and not app.selected_world_map_node_id.is_empty() and not _world_map_node_ids(snapshot).has(app.selected_world_map_node_id):
		app.selected_world_map_node_id = ""
		app.selected_travel_target_id = ""
		app.selected_travel_label = ""
		app.world_map_snapshot_cache_key = ""
		staged = false
		app._world_map_detail_pending = false
		snapshot = world_map_snapshot()
	app.world_map_layout_snapshot = snapshot
	_sync_city_destinations(snapshot)
	app.city_view_menu.visible = snapshot.has("city_seed") and app.world_map_nodes_layer.has_method("adjust_view")
	app.city_overview_button.visible = app.city_view_menu.visible
	app.world_map_overlay_controller.sync_canvas_snapshot(snapshot, app.world_map_snapshot_cache_key)
	app.scene_overlays.sync_world_map_overlay_controller_to_host()
	app.world_map_overlay_controller.sync_node_buttons(snapshot)
	var current_label := str(app.run_state.current_environment.get("display_name", "Current room")) if app.run_state != null else "Current room"
	app.world_map_overlay_controller.apply_title(_world_map_title_text(current_label))
	if not staged:
		refresh_world_map_detail(quoted_choice)
		position_world_map_detail_popup(snapshot)


func request_world_map_button_relayout() -> void:
	app.scene_overlays.ensure_world_map_overlay_controller()
	if world_map_button_relayout_deferred:
		return
	world_map_button_relayout_deferred = true
	app.call_deferred("_refresh_world_map_overlay_after_layout")


func refresh_world_map_overlay_after_layout() -> void:
	world_map_button_relayout_deferred = false
	if app.world_map_overlay == null or not app.world_map_overlay.visible:
		return
	app.scene_overlays.ensure_world_map_overlay_controller()
	# Camera motion changes positions, while the normal overlay refresh owns the
	# destination list, route quotes and room-dependent details.
	var focus_changed: bool = app.world_map_overlay_controller.sync_node_buttons(app.world_map_layout_snapshot, true)
	if not app.selected_world_map_node_id.is_empty():
		position_world_map_detail_popup(app.world_map_layout_snapshot, focus_changed)
	elif focus_changed or app.modal_focus_scope == null or app.modal_focus_scope.call("active_root") != app.world_map_overlay:
		refresh_world_map_focus_scope()
	app.coach_guidance.sync_coach_world_map_anchor_geometry()


func _world_map_node_ids(snapshot: Dictionary) -> Array:
	app.scene_overlays.ensure_world_map_overlay_controller()
	return app.world_map_overlay_controller.node_ids(snapshot)


func _world_map_title_text(current_label: String) -> String:
	if app.run_state == null:
		return ""
	var title := "Day %d   ·   %s   ·   %s" % [
		app.run_state.game_day(),
		app.run_state.clock_display_text(false),
		current_label,
	]
	if app.run_state.delivery_has_active_run():
		title += " | Courier: %s" % app.run_state.delivery_timing_text()
	return title


func position_world_map_detail_popup(snapshot: Dictionary, refresh_focus := true) -> void:
	if app._world_map_detail_pending:
		return
	app.scene_overlays.ensure_world_map_overlay_controller()
	var reserved_rect := Rect2()
	if app.talk_dock != null and app.talk_dock.visible:
		reserved_rect = app.talk_dock.environment_reserved_global_rect()
	app.world_map_overlay_controller.set_reserved_overlay_global_rect(reserved_rect)
	var was_visible := app.world_map_detail_popup.visible
	app.world_map_overlay_controller.position_detail_popup(snapshot)
	# Travel belongs to the focus ring only when the popup is visible.
	if refresh_focus or was_visible != app.world_map_detail_popup.visible:
		refresh_world_map_focus_scope()


func refresh_world_map_detail(quoted_choice: Dictionary = {}) -> void:
	if app.world_map_detail_label == null or app.run_state == null:
		return
	if app._is_meta_session():
		_refresh_meta_world_map_detail()
		return
	if app.selected_world_map_node_id.is_empty():
		_set_world_map_confirm_enabled(false)
		_set_world_map_detail_badges([])
		app.world_map_detail_label.max_lines_visible = 8
		app.world_map_detail_label.text = "Select a revealed stop."
		return
	var current_id := app.run_state.current_world_node_id()
	var node: Dictionary = FoundationMain.WorldMapScript.node_metadata_by_id(app.run_state.world_map, app.selected_world_map_node_id)
	if node.is_empty() or not FoundationMain.WorldMapScript.is_node_visible(app.run_state.world_map, app.selected_world_map_node_id):
		_set_world_map_confirm_enabled(false)
		_set_world_map_detail_badges([])
		app.world_map_detail_label.max_lines_visible = 8
		app.world_map_detail_label.text = "That stop is not visible from here."
		return
	# Selecting an unvisited stop can unlock its exact scout. Rebuild that
	# quote after selection if the click only obtained a partial preview.
	var choice := quoted_choice
	if (choice.get("id", "") != app.selected_world_map_node_id
			or (choice.get("preview_level", "") != "full" and app._travel_full_preview_enabled_for(app.selected_world_map_node_id))):
		choice = route_choice(app.selected_world_map_node_id)
	var node_archetype := app._environment_archetype(str(node.get("archetype_id", app.selected_world_map_node_id)))
	var arrival_minute := app.run_state.game_minute_of_day()
	if not choice.is_empty():
		arrival_minute = int(choice.get("arrival_minute", arrival_minute))
	var open_status: Dictionary = choice.get("open_status", {}) if typeof(choice.get("open_status", {})) == TYPE_DICTIONARY else {}
	if open_status.is_empty():
		open_status = app._environment_open_status_at(node_archetype, arrival_minute)
	var description := str(choice.get("description", "")).strip_edges()
	if description.is_empty():
		description = _world_map_node_flavor(node)
	if description.is_empty():
		description = "A stop on the city map."
	var risk_summary: String = app.FoundationTravelViewModelScript.travel_risk_event_summary(choice)
	if not risk_summary.is_empty():
		description = "%s. %s" % [risk_summary, description]
	var travel_line := "You are here"
	if not choice.is_empty():
		travel_line = _world_map_travel_summary_line(choice)
	elif app.selected_world_map_node_id != current_id:
		travel_line = "Not on the route list from here right now."
	var detail_lines: Array = [
		_world_map_hours_line(open_status),
		description,
	]
	if app.selected_world_map_node_id != current_id and choice.has("scratch_fare_hint"):
		detail_lines.insert(2, choice.scratch_fare_hint)
	var heard_rumor := _world_map_heard_rumor_line(node)
	if not heard_rumor.is_empty():
		detail_lines.append("Heard: %s" % heard_rumor)
	var preview: Dictionary = choice.get("preview", {})
	var has_full_preview := str(preview.get("level", "")) == "full"
	if has_full_preview:
		detail_lines.append_array(preview.get("lines", []))
	app.world_map_detail_label.max_lines_visible = -1
	var delivery_layer := app.run_state.delivery_map_layer()
	if not delivery_layer.is_empty():
		for target_value in FoundationMain.JsonCoerceScript._copy_array(delivery_layer.get("targets", [])):
			if typeof(target_value) == TYPE_DICTIONARY and str((target_value as Dictionary).get("node_id", "")) == app.selected_world_map_node_id:
				detail_lines.append("Courier target · %s · %s" % [
					str((target_value as Dictionary).get("timing_text", delivery_layer.get("timing_text", ""))),
					str((target_value as Dictionary).get("status", "pending")),
				])
				break
	var can_travel := app.selected_world_map_node_id != current_id and not choice.is_empty() and bool(choice.get("enabled", true)) and not bool(choice.get("locked", false))
	if not can_travel and app.selected_world_map_node_id != current_id:
		var disabled_reason := str(choice.get("disabled_reason", "")).strip_edges()
		if not disabled_reason.is_empty():
			detail_lines.append(disabled_reason)
	var address: String = app.world_map_nodes_layer.address_for_node(app.selected_world_map_node_id) if app.world_map_nodes_layer.has_method("address_for_node") else ""
	app.world_map_detail_popup.set_venue(str(node.get("label", app.selected_world_map_node_id)), address,
		"Open" if open_status.get("open", true) else "Closed", travel_line)
	app.world_map_detail_label.text = "\n".join(detail_lines)
	_set_world_map_confirm_enabled(can_travel)
	_set_world_map_detail_badges([])


func _set_world_map_detail_badges(badges_value: Variant) -> void:
	app.scene_overlays.ensure_world_map_overlay_controller()
	app.world_map_overlay_controller.set_detail_badges(badges_value)


func _world_map_detail_badge_prewarm_sample() -> Array:
	app.scene_overlays.ensure_world_map_overlay_controller()
	return app.world_map_overlay_controller.detail_badge_prewarm_sample()


func on_world_map_holder_gui_input(event: InputEvent) -> void:
	if app.world_map_nodes_layer.has_method("handle_orbit_input") and app.world_map_nodes_layer.handle_orbit_input(event):
		app.accept_event()
		return
	app.scene_overlays.ensure_world_map_overlay_controller()
	app.scene_overlays.sync_world_map_overlay_controller_from_host()
	var previous_selection := app.selected_world_map_node_id
	var activation: int = app.world_map_overlay_controller.node_activation_serial
	if app.world_map_overlay_controller.handle_holder_gui_input(event):
		app.scene_overlays.sync_world_map_overlay_controller_to_host()
		# A route click already followed the same selection flow as a venue pin.
		if activation == app.world_map_overlay_controller.node_activation_serial:
			if previous_selection != app.selected_world_map_node_id:
				refresh_world_map_overlay()
			elif not app.world_map_nodes_layer.has_method("preserves_route_on_pan") \
					or not app.world_map_nodes_layer.preserves_route_on_pan():
				request_world_map_button_relayout()
		app.accept_event()


func _world_map_heard_rumor_line(node: Dictionary) -> String:
	var heard_value: Variant = node.get("heard", {})
	if typeof(heard_value) != TYPE_DICTIONARY:
		return ""
	var line_value: Variant = (heard_value as Dictionary).get("line", "")
	return (line_value as String).strip_edges() if typeof(line_value) == TYPE_STRING else ""


func _world_map_node_flavor(node: Dictionary) -> String:
	var flavor := str(node.get("flavor", "")).strip_edges()
	if not flavor.is_empty():
		return flavor
	var archetype := app._environment_archetype(str(node.get("archetype_id", node.get("id", ""))))
	var visual_context: Dictionary = archetype.get("visual_context", {}) if typeof(archetype.get("visual_context", {})) == TYPE_DICTIONARY else {}
	flavor = str(visual_context.get("description", "")).strip_edges()
	if not flavor.is_empty():
		return flavor
	var kind := str(node.get("kind", archetype.get("kind", ""))).strip_edges()
	return "A %s stop on the city map." % kind if not kind.is_empty() else ""


func _world_map_travel_method(choice: Dictionary) -> String:
	return FoundationMain.WorldMapScript.travel_method_label(world_map_travel_method_kind(choice))


func world_map_travel_method_kind(choice: Dictionary) -> String:
	if bool(choice.get("force_walk_fallback", false)):
		return FoundationMain.WorldMapScript.TRAVEL_METHOD_WALK
	var authored_kind: Variant = choice.get("travel_method_kind")
	if typeof(authored_kind) == TYPE_STRING and not (authored_kind as String).is_empty():
		return authored_kind as String
	var route_value: Variant = choice.get("route")
	var route: Dictionary = route_value if typeof(route_value) == TYPE_DICTIONARY else {}
	if not route.is_empty():
		return FoundationMain.WorldMapScript.travel_method_kind(route, str(choice.get("distance", route.get("distance", "near"))))
	return FoundationMain.WorldMapScript.travel_method_kind(choice, str(choice.get("distance", "near")))


func _world_map_travel_summary_line(choice: Dictionary) -> String:
	var method := _world_map_travel_method(choice)
	var cost := 0 if world_map_travel_method_kind(choice) == FoundationMain.WorldMapScript.TRAVEL_METHOD_WALK else maxi(0, int(choice.get("cost", 0)))
	return "%s  ·  %d min  ·  $%d" % [method, maxi(0, int(choice.get("travel_minutes", 0))), cost]


func _world_map_hours_line(open_status: Dictionary) -> String:
	if bool(open_status.get("tutorial_override", false)):
		return "Open for lessons"
	var opens_at := str(open_status.get("opens_at", "")).strip_edges()
	var closes_at := str(open_status.get("closes_at", "")).strip_edges()
	if open_status.get("always_open", false) or opens_at.is_empty() or closes_at.is_empty():
		return "Open 24 hours"
	return "%s – %s" % [opens_at, closes_at]


func _meta_map_node_ids() -> Array:
	app.meta_items.ensure_meta_session_controller()
	return app.meta_session_controller.map_node_ids()


func _refresh_meta_world_map_detail() -> void:
	app.world_map_detail_popup.set_venue("", "", "", "")
	app.world_map_detail_label.max_lines_visible = 8
	app.meta_items.ensure_meta_session_controller()
	var detail := app.meta_session_controller.world_map_detail_view(app.meta_session_location_id, app.selected_world_map_node_id)
	_set_world_map_confirm_enabled(bool(detail.get("confirm_enabled", false)))
	_set_world_map_detail_badges(FoundationMain.JsonCoerceScript._copy_array(detail.get("badges", [])))
	app.world_map_detail_label.text = str(detail.get("text", ""))


func _set_world_map_confirm_enabled(enabled: bool) -> void:
	if app.world_map_confirm_button == null:
		return
	app.world_map_confirm_button.disabled = not enabled
	refresh_world_map_focus_scope()


func world_map_snapshot() -> Dictionary:
	return app.FoundationTravelViewModelScript.world_map_snapshot(app)


func route_choice(target_id: String, known_target_ids: Array = []) -> Dictionary:
	var choice: Dictionary = app.FoundationTravelViewModelScript.travel_choice(app, target_id, known_target_ids)
	if choice.is_empty():
		return choice
	var method_kind := world_map_travel_method_kind(choice)
	var route_value: Variant = choice.get("route")
	var route: Dictionary = route_value if typeof(route_value) == TYPE_DICTIONARY else {}
	var method_label := FoundationMain.WorldMapScript.travel_method_label(method_kind)
	route["travel_method_kind"] = method_kind
	route["travel_method"] = method_label
	if str(route.get("method", "")).strip_edges().is_empty() or bool(choice.get("force_walk_fallback", false)):
		route["method"] = method_label
	choice["route"] = route
	choice["travel_method_kind"] = method_kind
	choice["travel_method"] = method_label
	return choice


func invalidate_travel_view_cache() -> void:
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)


func current_environment_archetype() -> Dictionary:
	return app.FoundationTravelViewModelScript.current_environment_archetype(app)
