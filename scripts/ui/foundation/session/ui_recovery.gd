extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func capture(park_run_state: bool = false) -> Dictionary:
	var snapshot := {
		"run_state_ref": app.run_state,
		"run_state_storage": {} if park_run_state or app.run_state == null else app.run_state.capture_runtime_rollback(),
		"run_state_parked": park_run_state,
		"money": app.status_hud.capture_feedback(),
		"session": _capture_session(),
		"table": _capture_table(),
		"settling": app.game_exit_settle_active,
		"selection": _capture_selection(),
		"focus": _capture_focus(),
		"popup": app.popup_choices.capture_pending(),
		"pending_wager": app.wager_gate.pending,
		"transition": _capture_transition(),
		"refresh": app.surface_refresh.capture_pending(),
		"clock": _capture_clock(),
		"autosave": app.autosaves.capture_pending(),
		# Published room lists are replaced as a unit. Copy only if rolling back.
		"publication": app._room_catalog_publication,
		"catalog": app.interactable_object_catalog_cache,
		"view": app.interactable_object_view_cache,
		"visibility": _capture_visibility(),
	}
	snapshot["world_map_controller_ref"] = app.world_map_overlay_controller
	snapshot["world_map_controller"] = app.world_map_overlay_controller.export_state() if app.world_map_overlay_controller != null else {}
	snapshot["coach"] = coach_lifecycle_snapshot()
	snapshot["talk_dock"] = _talk_dock_lifecycle_snapshot()
	snapshot["room_canvas"] = _capture_room_canvas()
	snapshot["table_canvas"] = _capture_table_canvas()
	snapshot["event_popup_presentation"] = {
		"title": app.event_choice_popup_title_label.text if app.event_choice_popup_title_label != null else "",
		"summary": app.event_choice_popup_summary_label.text if app.event_choice_popup_summary_label != null else "",
	}
	snapshot["world_map_popup_presentation"] = {
		"venue": app.world_map_detail_popup.venue_name.text if app.world_map_detail_popup else "",
		"address": app.world_map_detail_popup.address.text if app.world_map_detail_popup else "",
		"status": app.world_map_detail_popup.status.text if app.world_map_detail_popup else "",
		"fare": app.world_map_detail_popup.fare.text if app.world_map_detail_popup else "",
		"title": app.world_map_title_label.text if app.world_map_title_label != null else "",
		"detail": app.world_map_detail_label.text if app.world_map_detail_label != null else "",
		"detail_visible": app.world_map_detail_popup.visible if app.world_map_detail_popup != null else false,
		"confirm_text": app.world_map_confirm_button.text if app.world_map_confirm_button != null else "",
		"confirm_disabled": app.world_map_confirm_button.disabled if app.world_map_confirm_button != null else true,
	}
	return snapshot


func restore(snapshot: Dictionary) -> void:
	# Attention-only checkpoints never replace a live run.
	if not snapshot.has("run_state_ref"):
		return
	app.run_state = snapshot["run_state_ref"]
	if app.run_state != null and not snapshot["run_state_parked"]:
		app.run_state.restore_runtime_rollback(snapshot["run_state_storage"])
	app.status_hud.restore_feedback(snapshot["money"])
	_restore_session(snapshot["session"])
	_restore_table(snapshot["table"])
	_restore_selection(snapshot["selection"])
	_restore_focus(snapshot["focus"])
	app.popup_choices.restore_pending(snapshot["popup"])
	app.wager_gate.pending = snapshot["pending_wager"]
	_restore_transition(snapshot["transition"])
	_restore_clock(snapshot["clock"])
	app.surface_refresh.restore_pending(snapshot["refresh"])
	app.autosaves.restore_pending(snapshot["autosave"])
	app._room_catalog_publication = snapshot["publication"].duplicate(true)
	app.interactable_object_catalog_cache = snapshot["catalog"].duplicate(true)
	app.interactable_object_view_cache = snapshot["view"].duplicate(true)
	app.game_exit_settle_active = snapshot["settling"]
	_restore_visibility(snapshot["visibility"])
	app.world_map_overlay_controller = snapshot["world_map_controller_ref"]
	if app.world_map_overlay_controller != null:
		var controller_state: Dictionary = snapshot["world_map_controller"]
		app.world_map_overlay_controller.set_small_screen_mode(bool(controller_state.get("small_screen_mode", false)))
		app.world_map_overlay_controller.sync_from_host(
			str(controller_state.get("selected_node_id", "")),
			str(controller_state.get("selected_travel_target_id", "")),
			str(controller_state.get("selected_travel_label", "")),
			str(controller_state.get("snapshot_cache_key", "")),
			str(controller_state.get("canvas_snapshot_key", ""))
		)
	restore_coach_lifecycle_snapshot(snapshot.get("coach", {}))
	var event_popup_presentation: Dictionary = snapshot["event_popup_presentation"]
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = str(event_popup_presentation.get("title", ""))
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = str(event_popup_presentation.get("summary", ""))
	var world_map_popup_presentation: Dictionary = snapshot["world_map_popup_presentation"]
	if app.world_map_title_label != null:
		app.world_map_title_label.text = str(world_map_popup_presentation.get("title", ""))
	if app.world_map_detail_label != null:
		app.world_map_detail_label.text = str(world_map_popup_presentation.get("detail", ""))
	if app.world_map_detail_popup != null:
		app.world_map_detail_popup.set_venue(world_map_popup_presentation.get("venue", ""), world_map_popup_presentation.get("address", ""),
			world_map_popup_presentation.get("status", ""), world_map_popup_presentation.get("fare", ""))
		app.world_map_detail_popup.visible = bool(world_map_popup_presentation.get("detail_visible", false))
	if app.world_map_confirm_button != null:
		app.world_map_confirm_button.text = str(world_map_popup_presentation.get("confirm_text", ""))
		app.world_map_confirm_button.disabled = bool(world_map_popup_presentation.get("confirm_disabled", true))
	if app.environment_header != null:
		var restored_focus_object := app._interactable_object(app.selected_object_id) if not app.selected_object_id.is_empty() else {}
		app._refresh_world_header(restored_focus_object)
	var talk_dock_snapshot: Dictionary = snapshot["talk_dock"]
	if talk_dock_snapshot.is_empty():
		app.coach_guidance.sync_talk_dock_coach_avoid_rect()
	else:
		_restore_talk_dock_lifecycle_snapshot(talk_dock_snapshot)
	_restore_room_canvas(snapshot["room_canvas"])
	_restore_table_canvas(snapshot["table_canvas"])
	snapshot["_coach_attention_rolled_back"] = true


func _capture_session() -> Dictionary:
	return {
		"catalog_owner": app._room_catalog_owner,
		"catalog_valid": app.interactable_object_catalog_cache_valid,
		"catalog_key": app.interactable_object_catalog_cache_key,
		"view_valid": app.interactable_object_view_cache_valid,
		"view_key": app.interactable_object_view_cache_key, "meta_active": app.meta_session_active,
		"meta_location": app.meta_session_location_id, "meta_message": app.meta_last_panel_message,
		"test_game": app.dev_game_test_mode, "test_environment": app.dev_environment_test_mode,
		"paused_at": app.environment_pause_started_msec, "paused_total": app.environment_paused_total_msec,
		"clock_offset": app.environment_clock_epoch_offset_msec,
		"avoid_sync": app.talk_dock_avoid_sync_active, "talk_suspended": app.item_found_talk_dock_suspended,
	}


func _restore_session(state: Dictionary) -> void:
	app._room_catalog_owner = state["catalog_owner"]
	app.interactable_object_catalog_cache_valid = state["catalog_valid"]
	app.interactable_object_catalog_cache_key = state["catalog_key"]
	app.interactable_object_view_cache_valid = state["view_valid"]
	app.interactable_object_view_cache_key = state["view_key"]
	app.meta_session_active = state["meta_active"]
	app.meta_session_location_id = state["meta_location"]
	app.meta_last_panel_message = state["meta_message"]
	app.dev_game_test_mode = state["test_game"]
	app.dev_environment_test_mode = state["test_environment"]
	app.environment_pause_started_msec = state["paused_at"]
	app.environment_paused_total_msec = state["paused_total"]
	app.environment_clock_epoch_offset_msec = state["clock_offset"]
	app.talk_dock_avoid_sync_active = state["avoid_sync"]
	app.item_found_talk_dock_suspended = state["talk_suspended"]


func _capture_table() -> Dictionary:
	return {
		"game": app.current_game, "game_key": app.current_game_state_key,
		"module_context": app.current_game.transient_state_key_context() if app.current_game != null else "",
		"projection_rendered": app.last_game_exit_final_projection_rendered,
		"result": app.last_game_result.duplicate(true),
		"room_result": app.last_environment_runtime_result.duplicate(true),
		"item_result": app.last_item_result.duplicate(true),
		"hook_result": app.last_hook_result.duplicate(true),
		"surface": app.game_surface_ui_state.duplicate(true), "category": app.selected_action_category,
		"screen": app.current_screen, "action": app.selected_action_id,
		"kind": app.selected_action_kind, "label": app.selected_action_label,
		"stake": app.selected_stake,
	}


func _restore_table(state: Dictionary) -> void:
	app.current_game = state["game"]
	app.current_game_state_key = state["game_key"]
	if app.current_game != null:
		app.current_game.set_transient_state_key_context(state["module_context"])
	app.last_game_exit_final_projection_rendered = state["projection_rendered"]
	app.last_game_result = state["result"].duplicate(true)
	app.last_environment_runtime_result = state["room_result"].duplicate(true)
	app.last_item_result = state["item_result"].duplicate(true)
	app.last_hook_result = state["hook_result"].duplicate(true)
	app.game_surface_ui_state = state["surface"].duplicate(true)
	app.selected_action_category = state["category"]
	app.current_screen = state["screen"]
	app.selected_action_id = state["action"]
	app.selected_action_kind = state["kind"]
	app.selected_action_label = state["label"]
	app.selected_stake = state["stake"]


func _capture_selection() -> Dictionary:
	return {
		"destination": app.selected_travel_target_id, "destination_label": app.selected_travel_label,
		"map_node": app.selected_world_map_node_id, "map_key": app.world_map_snapshot_cache_key,
		"canvas_key": app.world_map_canvas_snapshot_key, "event": app.selected_event_id,
		"choice": app.selected_event_choice_id, "event_label": app.selected_event_label,
		"choice_label": app.selected_event_choice_label, "item": app.selected_item_offer_id,
		"item_label": app.selected_item_offer_label, "price": app.selected_item_offer_price,
		"service": app.selected_service_hook_id, "service_label": app.selected_service_hook_label,
		"locked": app.service_hook_resolution_locked, "lender": app.selected_lender_hook_id,
		"lender_label": app.selected_lender_hook_label,
	}


func _restore_selection(state: Dictionary) -> void:
	app.selected_travel_target_id = state["destination"]
	app.selected_travel_label = state["destination_label"]
	app.selected_world_map_node_id = state["map_node"]
	app.world_map_snapshot_cache_key = state["map_key"]
	app.world_map_canvas_snapshot_key = state["canvas_key"]
	app.selected_event_id = state["event"]
	app.selected_event_choice_id = state["choice"]
	app.selected_event_label = state["event_label"]
	app.selected_event_choice_label = state["choice_label"]
	app.selected_item_offer_id = state["item"]
	app.selected_item_offer_label = state["item_label"]
	app.selected_item_offer_price = state["price"]
	app.selected_service_hook_id = state["service"]
	app.selected_service_hook_label = state["service_label"]
	app.service_hook_resolution_locked = state["locked"]
	app.selected_lender_hook_id = state["lender"]
	app.selected_lender_hook_label = state["lender_label"]


func _capture_focus() -> Dictionary:
	return {
		"hover": app.hover_target_id, "focus": app.focus_target_id,
		"selected": app.selected_object_id, "rect": app.camera_focus_rect,
		"point": app.camera_focus_point, "context": app.current_context_mode,
		"scheduled": app.action_panel_refresh_scheduled,
		"generation": app.action_panel_refresh_active_generation,
		"object": app.pending_action_panel_object.duplicate(true),
	}


func _restore_focus(state: Dictionary) -> void:
	app.hover_target_id = state["hover"]
	app.focus_target_id = state["focus"]
	app.selected_object_id = state["selected"]
	app.camera_focus_rect = state["rect"]
	app.camera_focus_point = state["point"]
	app.current_context_mode = state["context"]
	app.action_panel_refresh_scheduled = state["scheduled"]
	app.action_panel_refresh_active_generation = state["generation"]
	app.pending_action_panel_object = state["object"].duplicate(true)


func _capture_transition() -> Dictionary:
	return {
		"inventory_mode": app.run_inventory_popup_mode, "container": app.run_inventory_context_container_id,
		"item": app.selected_run_inventory_item_id, "item_source": app.selected_run_inventory_item_source,
		"travelling": app.travel_transition_active, "target": app.travel_transition_target_id,
		"label": app.travel_transition_target_label, "presenting": app.travel_presentation_active,
		"journey": app.travel_presentation_journey_id,
		"surface_generation": app.game_surface_session_generation,
		"coach_generation": app.deferred_coach_refresh_active_generation,
		"tutorial_generation": app.tutorial_action_resume_active_generation,
	}


func _restore_transition(state: Dictionary) -> void:
	app.run_inventory_popup_mode = state["inventory_mode"]
	app.run_inventory_context_container_id = state["container"]
	app.selected_run_inventory_item_id = state["item"]
	app.selected_run_inventory_item_source = state["item_source"]
	app.travel_transition_active = state["travelling"]
	app.travel_transition_target_id = state["target"]
	app.travel_transition_target_label = state["label"]
	app.travel_presentation_active = state["presenting"]
	app.travel_presentation_journey_id = state["journey"]
	app.game_surface_session_generation = state["surface_generation"]
	app.deferred_coach_refresh_active_generation = state["coach_generation"]
	app.tutorial_action_resume_active_generation = state["tutorial_generation"]


func _capture_clock() -> Dictionary:
	return {
		"resolving": app.game_surface_auto_resolving,
		"next_refresh": app.next_game_surface_realtime_refresh_units,
		"music": app.surface_feature_music_active, "ducking": app.surface_feature_music_ducking,
		"real_time": app.drunk_time_anchor_real_msec, "scaled_time": app.drunk_time_anchor_scaled_msec,
		"scale": app.drunk_time_last_scale,
	}


func _restore_clock(state: Dictionary) -> void:
	app.game_surface_auto_resolving = state["resolving"]
	app.next_game_surface_realtime_refresh_units = state["next_refresh"]
	app.surface_feature_music_active = state["music"]
	app.surface_feature_music_ducking = state["ducking"]
	app.drunk_time_anchor_real_msec = state["real_time"]
	app.drunk_time_anchor_scaled_msec = state["scaled_time"]
	app.drunk_time_last_scale = state["scale"]


func _panels() -> Array[Control]:
	return [
		app.run_screen, app.start_screen, app.start_menu_controls, app.start_menu_intro,
		app.game_test_menu, app.environment_test_menu, app.event_choice_popup_overlay, app.run_inventory_overlay,
		app.run_journal_overlay, app.run_menu_overlay, app.world_map_overlay, app.travel_transition_overlay,
		app.travel_cinematic_overlay,
	]


func _capture_visibility() -> Array:
	var visibility := []
	for panel in _panels():
		visibility.append(panel.visible if panel != null else null)
	return visibility


func _restore_visibility(visibility: Array) -> void:
	var panels := _panels()
	for index in panels.size():
		if panels[index] != null and visibility[index] != null:
			panels[index].visible = visibility[index]


func _coach_controls() -> Array[Control]:
	var owner = app.coach_overlay
	return [
		owner, owner.panel, owner.eyebrow_label, owner.copy_label,
		owner.ok_button, owner.focus_layer,
	]


func coach_lifecycle_snapshot() -> Dictionary:
	if app.coach_overlay == null:
		return {}
	var parent: Node = app.coach_overlay.get_parent()
	var focus_owner: Control = app.coach_overlay.get_viewport().gui_get_focus_owner() if app.coach_overlay.get_viewport() != null else null
	return {
		"ref": app.coach_overlay,
		"parent_ref": parent,
		"parent_index": app.coach_overlay.get_index() if parent != null else -1,
		"focus_ref": focus_owner,
		"focus_was_ok": app.coach_overlay.ok_button != null and focus_owner == app.coach_overlay.ok_button,
		"seen": app.coach_overlay.seen.duplicate(true),
		"queued_lessons": app.coach_overlay.queued_lessons.duplicate(true),
		"queued_ids": app.coach_overlay.queued_ids.duplicate(true),
		"active_lesson": app.coach_overlay.active_lesson.duplicate(true),
		"active_context": app.coach_overlay.active_context.duplicate(true),
		"latest_context": app.coach_overlay.latest_context.duplicate(true),
		"prepared_snapshot": app.coach_overlay.prepared_snapshot.duplicate(true),
		"active_layout_key": app.coach_overlay.active_layout_key,
		"live_anchor_rect": app.coach_overlay.live_anchor_rect,
		"live_anchor_rect_valid": app.coach_overlay.live_anchor_rect_valid,
		"live_anchor_change_count": app.coach_overlay.live_anchor_change_count,
		"active_anchor_kind": app.coach_overlay.active_anchor_kind_value,
		"active_anchor_id": app.coach_overlay.active_anchor_id_value,
		"active_dialogue_requested": app.coach_overlay.active_dialogue_requested,
		"active_dialogue_was_requested": app.coach_overlay.active_dialogue_was_requested,
		"active_dialogue_acknowledged": app.coach_overlay.active_dialogue_acknowledged,
		"focus_visual_enabled": app.coach_overlay.focus_visual_enabled,
		"panel_suppressed": app.coach_overlay.panel_suppressed,
		"visible": app.coach_overlay.visible,
		"panel_visible": app.coach_overlay.panel.visible if app.coach_overlay.panel != null else false,
		"panel_modulate": app.coach_overlay.panel.modulate if app.coach_overlay.panel != null else Color.WHITE,
		"attention": app.coach_overlay.attention_tween_lifecycle_snapshot(),
		"controls": _capture_controls(_coach_controls()),
		"eyebrow_text": app.coach_overlay.eyebrow_label.text if app.coach_overlay.eyebrow_label != null else "",
		"copy_text": app.coach_overlay.copy_label.text if app.coach_overlay.copy_label != null else "",
		"ok_text": app.coach_overlay.ok_button.text if app.coach_overlay.ok_button != null else "",
		"ok_disabled": app.coach_overlay.ok_button.disabled if app.coach_overlay.ok_button != null else false,
		"focus_visible": app.coach_overlay.focus_layer.visible if app.coach_overlay.focus_layer != null else false,
		"focus_snapshot": app.coach_overlay.focus_layer.snapshot.duplicate(true) if app.coach_overlay.focus_layer != null else {},
		"focus_live_anchor_rect": app.coach_overlay.focus_layer.live_anchor_rect if app.coach_overlay.focus_layer != null else Rect2(),
		"focus_live_anchor_rect_valid": app.coach_overlay.focus_layer.live_anchor_rect_valid if app.coach_overlay.focus_layer != null else false,
	}


func restore_coach_lifecycle_snapshot(snapshot: Dictionary) -> void:
	var restored_coach: Variant = snapshot.get("ref", null)
	if not (restored_coach is Control) or app.coach_overlay != restored_coach:
		return
	var restored_parent: Variant = snapshot.get("parent_ref", null)
	if restored_parent is Node and app.coach_overlay.get_parent() == restored_parent:
		var restored_index := clampi(int(snapshot.get("parent_index", app.coach_overlay.get_index())), 0, maxi(0, (restored_parent as Node).get_child_count() - 1))
		(restored_parent as Node).move_child(app.coach_overlay, restored_index)
	app.coach_overlay.seen = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("seen", {}))
	app.coach_overlay.queued_lessons = FoundationMain.JsonCoerceScript._copy_array(snapshot.get("queued_lessons", []))
	app.coach_overlay.queued_ids = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("queued_ids", {}))
	app.coach_overlay.active_lesson = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("active_lesson", {}))
	app.coach_overlay.active_context = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("active_context", {}))
	app.coach_overlay.latest_context = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("latest_context", {}))
	app.coach_overlay.prepared_snapshot = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("prepared_snapshot", {}))
	app.coach_overlay.active_layout_key = int(snapshot.get("active_layout_key", 0))
	app.coach_overlay.live_anchor_rect = snapshot.get("live_anchor_rect", Rect2()) as Rect2
	app.coach_overlay.live_anchor_rect_valid = bool(snapshot.get("live_anchor_rect_valid", false))
	app.coach_overlay.live_anchor_change_count = int(snapshot.get("live_anchor_change_count", 0))
	app.coach_overlay.active_anchor_kind_value = str(snapshot.get("active_anchor_kind", ""))
	app.coach_overlay.active_anchor_id_value = str(snapshot.get("active_anchor_id", ""))
	app.coach_overlay.active_dialogue_requested = bool(snapshot.get("active_dialogue_requested", false))
	app.coach_overlay.active_dialogue_was_requested = bool(snapshot.get("active_dialogue_was_requested", false))
	app.coach_overlay.active_dialogue_acknowledged = bool(snapshot.get("active_dialogue_acknowledged", false))
	app.coach_overlay.focus_visual_enabled = bool(snapshot.get("focus_visual_enabled", true))
	app.coach_overlay.panel_suppressed = bool(snapshot.get("panel_suppressed", false))
	app.coach_overlay.visible = bool(snapshot.get("visible", false))
	if app.coach_overlay.panel != null:
		app.coach_overlay.panel.visible = bool(snapshot.get("panel_visible", false))
		app.coach_overlay.panel.modulate = snapshot.get("panel_modulate", Color.WHITE) as Color
	if app.coach_overlay.focus_layer != null:
		app.coach_overlay.focus_layer.snapshot = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("focus_snapshot", {}))
		app.coach_overlay.focus_layer.live_anchor_rect = snapshot.get("focus_live_anchor_rect", Rect2()) as Rect2
		app.coach_overlay.focus_layer.live_anchor_rect_valid = bool(snapshot.get("focus_live_anchor_rect_valid", false))
		app.coach_overlay.focus_layer.visible = bool(snapshot.get("focus_visible", false))
		app.coach_overlay.focus_layer.queue_redraw()
	if app.coach_overlay.eyebrow_label != null:
		app.coach_overlay.eyebrow_label.text = str(snapshot.get("eyebrow_text", ""))
	if app.coach_overlay.copy_label != null:
		app.coach_overlay.copy_label.text = str(snapshot.get("copy_text", ""))
	if app.coach_overlay.ok_button != null:
		app.coach_overlay.ok_button.text = str(snapshot.get("ok_text", ""))
		app.coach_overlay.ok_button.disabled = bool(snapshot.get("ok_disabled", false))
	_restore_controls(_coach_controls(), snapshot.get("controls", []))
	var restored_focus: Variant = snapshot.get("focus_ref", null)
	if restored_focus is Control and is_instance_valid(restored_focus) and (restored_focus as Control).is_inside_tree() and not (restored_focus as Control).is_queued_for_deletion():
		(restored_focus as Control).grab_focus()
	elif bool(snapshot.get("focus_was_ok", false)) and app.coach_overlay.ok_button != null:
		app.coach_overlay.ok_button.grab_focus()
	app.coach_overlay.restore_attention_tween_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("attention", {})))


func protect_coach_attention(snapshot: Dictionary) -> void:
	var coach_snapshot: Dictionary = snapshot.get("coach", {})
	var restored_coach: Variant = coach_snapshot.get("ref", null)
	if restored_coach is Control and app.coach_overlay == restored_coach:
		var attention_snapshot := FoundationMain.JsonCoerceScript._copy_dict(coach_snapshot.get("attention", {}))
		if int(attention_snapshot.get("checkpoint_token", 0)) <= 0:
			attention_snapshot = app.coach_overlay.protect_attention_tween_lifecycle_snapshot(attention_snapshot)
		coach_snapshot = coach_snapshot.duplicate()
		coach_snapshot["attention"] = attention_snapshot
		snapshot["coach"] = coach_snapshot
		snapshot["_coach_attention_rolled_back"] = false


func coach_boundary_snapshot() -> Dictionary:
	if app.coach_overlay == null:
		return {}
	return {
		"coach": {
			"ref": app.coach_overlay,
			"attention": app.coach_overlay.attention_tween_lifecycle_snapshot(),
		},
	}


func commit_coach_attention(snapshot: Dictionary) -> void:
	if bool(snapshot.get("_coach_attention_rolled_back", false)):
		return
	var coach_snapshot: Dictionary = snapshot.get("coach", {})
	var restored_coach: Variant = coach_snapshot.get("ref", null)
	if restored_coach is Control and app.coach_overlay == restored_coach:
		app.coach_overlay.commit_attention_tween_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(coach_snapshot.get("attention", {})))


func refresh_after_rollback(snapshot: Dictionary) -> void:
	protect_coach_attention(snapshot)
	app._refresh()
	restore_coach_lifecycle_snapshot(snapshot.get("coach", {}))
	snapshot["_coach_attention_rolled_back"] = true


func _dock_controls() -> Array[Control]:
	var owner = app.talk_dock
	return [
		owner, owner.panel, owner.portrait_panel, owner.portrait_model,
		owner.collapsed_button, owner.collapse_button, owner.header_row, owner.speaker_label,
		owner.summary_label, owner.body_label, owner.package_terms_scroll, owner.package_terms_label,
		owner.choice_list, owner.urgency_bar, owner.badge_label, owner.urgency_label,
	]


func _talk_dock_lifecycle_snapshot() -> Dictionary:
	if app.talk_dock == null:
		return {}
	var focus_owner: Control = app.talk_dock.get_viewport().gui_get_focus_owner() if app.talk_dock.is_inside_tree() else null
	var choice_focus_path: Array = []
	if focus_owner != null and app.talk_dock.choice_list != null and app.talk_dock.choice_list.is_ancestor_of(focus_owner):
		for response_index in range(app.talk_dock.choice_list.get_child_count()):
			var response: Node = app.talk_dock.choice_list.get_child(response_index)
			if response == focus_owner:
				choice_focus_path = [response_index, -1]
				break
			if response.is_ancestor_of(focus_owner):
				choice_focus_path = [response_index, response.get_children().find(focus_owner)]
				break
	var parent: Node = app.talk_dock.get_parent()
	return {
		"ref": app.talk_dock,
		"parent_ref": parent,
		"parent_index": app.talk_dock.get_index() if parent != null else -1,
		"attention_tweens": app.talk_dock.attention_tween_lifecycle_snapshot(),
		"entry": app.talk_dock.entry.duplicate(true),
		"option": app.talk_dock.option.duplicate(true),
		"queue_count": app.talk_dock.queue_count,
		"expanded": app.talk_dock.expanded,
		"armed_choice_id": app.talk_dock.armed_choice_id,
		"reduce_motion": app.talk_dock.reduce_motion,
		"small_screen_mode": app.talk_dock.small_screen_mode,
		"conversation_active": app.talk_dock.conversation_active,
		"full_body_text": app.talk_dock.full_body_text,
		"sell_quote_delta": app.talk_dock.sell_quote_delta,
		"reveal_elapsed": app.talk_dock.reveal_elapsed,
		"typewriter_active": app.talk_dock.typewriter_active,
		"last_occupied_rect": app.talk_dock.last_occupied_rect,
		"avoid_global_rect": app.talk_dock.avoid_global_rect,
		"reserved_body_line_count": app.talk_dock.reserved_body_line_count,
		"locked_layout_side": app.talk_dock.locked_layout_side,
		"locked_layout_vertical": app.talk_dock.locked_layout_vertical,
		"layout_boundary_key": app.talk_dock.layout_boundary_key,
		"layout_side_change_count": app.talk_dock.layout_side_change_count,
		"layout_position_change_count": app.talk_dock.layout_position_change_count,
		"entry_open_input_frame": app.talk_dock.entry_open_input_frame,
		"rendered_response_icon_kinds": app.talk_dock.rendered_response_icon_kinds.duplicate(),
		"processing": app.talk_dock.is_processing(),
		"controls": _capture_controls(_dock_controls()),
		"package_terms_text": app.talk_dock.package_terms_label.text if app.talk_dock.package_terms_label != null else "",
		"package_terms_scroll_value": app.talk_dock.package_terms_scroll.scroll_vertical if app.talk_dock.package_terms_scroll != null else 0,
		"package_terms_scroll_max": app.talk_dock.package_terms_scroll.get_v_scroll_bar().max_value if app.talk_dock.package_terms_scroll != null else 0.0,
		"package_terms_scroll_page": app.talk_dock.package_terms_scroll.get_v_scroll_bar().page if app.talk_dock.package_terms_scroll != null else 0.0,
		"choice_controls": _talk_dock_choice_lifecycle_snapshot(),
		"collapsed_text": app.talk_dock.collapsed_button.text if app.talk_dock.collapsed_button != null else "",
		"collapse_text": app.talk_dock.collapse_button.text if app.talk_dock.collapse_button != null else "",
		"collapse_disabled": app.talk_dock.collapse_button.disabled if app.talk_dock.collapse_button != null else false,
		"speaker_text": app.talk_dock.speaker_label.text if app.talk_dock.speaker_label != null else "",
		"summary_text": app.talk_dock.summary_label.text if app.talk_dock.summary_label != null else "",
		"body_text": app.talk_dock.body_label.text if app.talk_dock.body_label != null else "",
		"body_visible_characters": app.talk_dock.body_label.visible_characters if app.talk_dock.body_label != null else -1,
		"body_max_lines": app.talk_dock.body_label.max_lines_visible if app.talk_dock.body_label != null else 0,
		"choice_columns": app.talk_dock.choice_list.columns if app.talk_dock.choice_list != null else 1,
		"urgency_value": app.talk_dock.urgency_bar.value if app.talk_dock.urgency_bar != null else 0.0,
		"badge_text": app.talk_dock.badge_label.text if app.talk_dock.badge_label != null else "",
		"urgency_text": app.talk_dock.urgency_label.text if app.talk_dock.urgency_label != null else "",
		"portrait_speaker": app.talk_dock.portrait_model.speaker.duplicate(true) if app.talk_dock.portrait_model != null else {},
		"portrait_speaker_key": app.talk_dock.portrait_model.speaker_key if app.talk_dock.portrait_model != null else "",
		"portrait_animation_clock": app.talk_dock.portrait_model.animation_clock if app.talk_dock.portrait_model != null else 0.0,
		"portrait_animation_redraw_elapsed": app.talk_dock.portrait_model.animation_redraw_elapsed if app.talk_dock.portrait_model != null else 0.0,
		"portrait_animation_redraw_count": app.talk_dock.portrait_model.animation_redraw_count if app.talk_dock.portrait_model != null else 0,
		"portrait_animation_active": app.talk_dock.portrait_model.animation_active if app.talk_dock.portrait_model != null else false,
		"portrait_reduce_motion": app.talk_dock.portrait_model.reduce_motion if app.talk_dock.portrait_model != null else false,
		"portrait_processing": app.talk_dock.portrait_model.is_processing() if app.talk_dock.portrait_model != null else false,
		"focus_ref": focus_owner,
		"choice_focus_path": choice_focus_path,
	}


func _restore_talk_dock_lifecycle_snapshot(snapshot: Dictionary) -> void:
	var restored_dock: Variant = snapshot.get("ref", null)
	if not (restored_dock is Control) or app.talk_dock != restored_dock:
		return
	var restored_parent: Variant = snapshot.get("parent_ref", null)
	if restored_parent is Node and app.talk_dock.get_parent() == restored_parent:
		var restored_index := clampi(int(snapshot.get("parent_index", app.talk_dock.get_index())), 0, maxi(0, (restored_parent as Node).get_child_count() - 1))
		(restored_parent as Node).move_child(app.talk_dock, restored_index)
	app.talk_dock.restore_attention_tween_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_array(snapshot.get("attention_tweens", [])))
	app.talk_dock.entry = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("entry", {}))
	app.talk_dock.option = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("option", {}))
	app.talk_dock.sell_quote_delta = int(snapshot.get("sell_quote_delta", 0))
	app.talk_dock.queue_count = int(snapshot.get("queue_count", 0))
	app.talk_dock.expanded = bool(snapshot.get("expanded", false))
	app.talk_dock.armed_choice_id = str(snapshot.get("armed_choice_id", ""))
	app.talk_dock.reduce_motion = bool(snapshot.get("reduce_motion", false))
	app.talk_dock.small_screen_mode = bool(snapshot.get("small_screen_mode", false))
	app.talk_dock.conversation_active = bool(snapshot.get("conversation_active", false))
	app.talk_dock.full_body_text = str(snapshot.get("full_body_text", ""))
	app.talk_dock.reveal_elapsed = float(snapshot.get("reveal_elapsed", 0.0))
	app.talk_dock.typewriter_active = bool(snapshot.get("typewriter_active", false))
	app.talk_dock.last_occupied_rect = snapshot.get("last_occupied_rect", Rect2()) as Rect2
	app.talk_dock.avoid_global_rect = snapshot.get("avoid_global_rect", Rect2()) as Rect2
	app.talk_dock.reserved_body_line_count = int(snapshot.get("reserved_body_line_count", 1))
	app.talk_dock.locked_layout_side = str(snapshot.get("locked_layout_side", "left"))
	app.talk_dock.locked_layout_vertical = str(snapshot.get("locked_layout_vertical", "bottom"))
	app.talk_dock.layout_boundary_key = str(snapshot.get("layout_boundary_key", ""))
	app.talk_dock.layout_side_change_count = int(snapshot.get("layout_side_change_count", 0))
	app.talk_dock.layout_position_change_count = int(snapshot.get("layout_position_change_count", 0))
	app.talk_dock.entry_open_input_frame = int(snapshot.get("entry_open_input_frame", -1))
	if app.talk_dock.choice_list != null:
		for child in app.talk_dock.choice_list.get_children():
			app.talk_dock.choice_list.remove_child(child)
			child.queue_free()
		app.talk_dock._render_sell_quote()
		app.talk_dock._render_choices()
	var layout := DockLayout.new()
	_restore_controls(_dock_controls(), snapshot["controls"], layout)
	if app.talk_dock.collapsed_button != null:
		app.talk_dock.collapsed_button.text = str(snapshot.get("collapsed_text", ""))
	if app.talk_dock.collapse_button != null:
		app.talk_dock.collapse_button.text = str(snapshot.get("collapse_text", ""))
		app.talk_dock.collapse_button.disabled = bool(snapshot.get("collapse_disabled", false))
	if app.talk_dock.speaker_label != null:
		app.talk_dock.speaker_label.text = str(snapshot.get("speaker_text", ""))
	if app.talk_dock.summary_label != null:
		app.talk_dock.summary_label.text = str(snapshot.get("summary_text", ""))
	if app.talk_dock.body_label != null:
		app.talk_dock.body_label.text = str(snapshot.get("body_text", ""))
		app.talk_dock.body_label.visible_characters = int(snapshot.get("body_visible_characters", -1))
		app.talk_dock.body_label.max_lines_visible = int(snapshot.get("body_max_lines", 0))
	if app.talk_dock.package_terms_label != null:
		app.talk_dock.package_terms_label.text = str(snapshot.get("package_terms_text", ""))
	if app.talk_dock.package_terms_scroll != null:
		var terms_scrollbar: VScrollBar = app.talk_dock.package_terms_scroll.get_v_scroll_bar()
		terms_scrollbar.max_value = float(snapshot.get("package_terms_scroll_max", 0.0))
		terms_scrollbar.page = float(snapshot.get("package_terms_scroll_page", 0.0))
		app.talk_dock.package_terms_scroll.scroll_vertical = int(snapshot.get("package_terms_scroll_value", 0))
	if app.talk_dock.choice_list != null:
		app.talk_dock.choice_list.columns = int(snapshot.get("choice_columns", 1))
		_restore_talk_dock_choice_lifecycle_snapshot(snapshot["choice_controls"], layout)
	if app.talk_dock.urgency_bar != null:
		app.talk_dock.urgency_bar.value = float(snapshot.get("urgency_value", 0.0))
	if app.talk_dock.badge_label != null:
		app.talk_dock.badge_label.text = str(snapshot.get("badge_text", ""))
	if app.talk_dock.urgency_label != null:
		app.talk_dock.urgency_label.text = str(snapshot.get("urgency_text", ""))
	app.talk_dock.rendered_response_icon_kinds.assign(snapshot["rendered_response_icon_kinds"])
	if app.talk_dock.portrait_model != null:
		app.talk_dock.portrait_model.speaker = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("portrait_speaker", {}))
		app.talk_dock.portrait_model.speaker_key = str(snapshot.get("portrait_speaker_key", ""))
		app.talk_dock.portrait_model.animation_clock = float(snapshot.get("portrait_animation_clock", 0.0))
		app.talk_dock.portrait_model.animation_redraw_elapsed = float(snapshot.get("portrait_animation_redraw_elapsed", 0.0))
		app.talk_dock.portrait_model.animation_redraw_count = int(snapshot.get("portrait_animation_redraw_count", 0))
		app.talk_dock.portrait_model.animation_active = bool(snapshot.get("portrait_animation_active", false))
		app.talk_dock.portrait_model.reduce_motion = bool(snapshot.get("portrait_reduce_motion", false))
		app.talk_dock.portrait_model.set_process(bool(snapshot.get("portrait_processing", false)))
	layout.apply()
	app.talk_dock.set_process(bool(snapshot.get("processing", false)))
	var restored_focus: Variant = snapshot.get("focus_ref", null)
	if restored_focus is Control and is_instance_valid(restored_focus) and (restored_focus as Control).is_inside_tree() and not (restored_focus as Control).is_queued_for_deletion():
		(restored_focus as Control).grab_focus()
	else:
		var choice_focus_path: Array = snapshot["choice_focus_path"]
		if choice_focus_path.size() == 2 and app.talk_dock.choice_list != null:
			var response_index := int(choice_focus_path[0])
			var child_index := int(choice_focus_path[1])
			if response_index >= 0 and response_index < app.talk_dock.choice_list.get_child_count():
				var response: Node = app.talk_dock.choice_list.get_child(response_index)
				var focus_control: Variant = response if child_index < 0 else null
				if child_index >= 0 and child_index < response.get_child_count():
					focus_control = response.get_child(child_index)
				if focus_control is Control:
					(focus_control as Control).grab_focus()
	app.talk_dock.full_body_text = str(snapshot.get("full_body_text", ""))
	app.talk_dock.reveal_elapsed = float(snapshot.get("reveal_elapsed", 0.0))
	app.talk_dock.typewriter_active = bool(snapshot.get("typewriter_active", false))
	app.talk_dock.reserved_body_line_count = int(snapshot.get("reserved_body_line_count", 1))
	app.talk_dock.set_process(bool(snapshot.get("processing", false)))


func _capture_controls(controls: Array[Control]) -> Array:
	return controls.map(_capture_control)


func _restore_controls(controls: Array[Control], snapshots: Array, layout: DockLayout = null) -> void:
	for index in mini(controls.size(), snapshots.size()):
		_restore_control(controls[index], snapshots[index], layout)


func _capture_control(control: Control) -> Dictionary:
	if control == null:
		return {}
	return {
		"position": control.position,
		"size": control.size,
		"custom_minimum_size": control.custom_minimum_size,
		"bounds": DockLayout.bounds(control),
		"visible": control.visible,
		"modulate": control.modulate,
		"self_modulate": control.self_modulate,
		"scale": control.scale,
		"rotation": control.rotation,
		"pivot_offset": control.pivot_offset,
		"mouse_filter": control.mouse_filter,
		"focus_mode": control.focus_mode,
		"tooltip_text": control.tooltip_text,
		"z_index": control.z_index,
	}


func _restore_control(control: Control, snapshot: Dictionary, layout: DockLayout) -> void:
	if control == null or snapshot.is_empty():
		return
	DockLayout.set_bounds(control, snapshot["bounds"])
	control.custom_minimum_size = snapshot.get("custom_minimum_size", control.custom_minimum_size) as Vector2
	control.visible = bool(snapshot.get("visible", control.visible))
	control.modulate = snapshot.get("modulate", control.modulate) as Color
	control.self_modulate = snapshot.get("self_modulate", control.self_modulate) as Color
	control.scale = snapshot.get("scale", control.scale) as Vector2
	control.rotation = float(snapshot.get("rotation", control.rotation))
	control.pivot_offset = snapshot.get("pivot_offset", control.pivot_offset) as Vector2
	control.mouse_filter = int(snapshot.get("mouse_filter", control.mouse_filter))
	control.focus_mode = int(snapshot.get("focus_mode", control.focus_mode))
	control.tooltip_text = str(snapshot.get("tooltip_text", control.tooltip_text))
	control.z_index = int(snapshot.get("z_index", control.z_index))
	var restored_rect := Rect2(
		snapshot.get("position", control.position) as Vector2,
		snapshot.get("size", control.size) as Vector2
	)
	var parent := control.get_parent()
	if parent is Container:
		if layout != null:
			layout.record(parent, control, restored_rect)
	elif is_equal_approx(control.anchor_left, control.anchor_right) \
			and is_equal_approx(control.anchor_top, control.anchor_bottom):
		control.position = restored_rect.position
		control.size = restored_rect.size


class DockLayout:
	var containers := {}
	var hidden := {}

	static func bounds(control: Control) -> Dictionary:
		return {
			"anchor_left": control.anchor_left,
			"anchor_top": control.anchor_top,
			"anchor_right": control.anchor_right,
			"anchor_bottom": control.anchor_bottom,
			"offset_left": control.offset_left,
			"offset_top": control.offset_top,
			"offset_right": control.offset_right,
			"offset_bottom": control.offset_bottom,
		}

	static func set_bounds(control: Control, snapshot: Dictionary) -> void:
		control.anchor_left = float(snapshot.get("anchor_left", control.anchor_left))
		control.anchor_top = float(snapshot.get("anchor_top", control.anchor_top))
		control.anchor_right = float(snapshot.get("anchor_right", control.anchor_right))
		control.anchor_bottom = float(snapshot.get("anchor_bottom", control.anchor_bottom))
		control.offset_left = float(snapshot.get("offset_left", control.offset_left))
		control.offset_top = float(snapshot.get("offset_top", control.offset_top))
		control.offset_right = float(snapshot.get("offset_right", control.offset_right))
		control.offset_bottom = float(snapshot.get("offset_bottom", control.offset_bottom))

	func record(parent: Container, control: Control, rect: Rect2) -> void:
		containers[parent] = true
		if not control.visible and not hidden.has(control):
			hidden[control] = {"parent": parent, "rect": rect, "bounds": bounds(control)}

	func apply() -> void:
		# Hidden children are skipped by Container sorting. Fit them before their parents.
		for child in hidden:
			var item: Dictionary = hidden[child]
			var parent: Variant = item["parent"]
			if is_instance_valid(parent) and is_instance_valid(child) and child.get_parent() == parent:
				parent.fit_child_in_rect(child, item["rect"])
				set_bounds(child, item["bounds"])
		var by_depth := {}
		for container in containers:
			if not is_instance_valid(container):
				continue
			var depth := 0
			var ancestor: Node = container.get_parent()
			while ancestor != null:
				depth += 1
				ancestor = ancestor.get_parent()
			if not by_depth.has(depth):
				by_depth[depth] = []
			by_depth[depth].append(container)
		var depths := by_depth.keys()
		depths.sort()
		for depth in depths:
			for container in by_depth[depth]:
				container.queue_sort()
				container.notification(Container.NOTIFICATION_SORT_CHILDREN)


func _talk_dock_choice_lifecycle_snapshot() -> Array:
	var result: Array = []
	if app.talk_dock == null or app.talk_dock.choice_list == null:
		return result
	for response_value in app.talk_dock.choice_list.get_children():
		if not response_value is Control:
			continue
		var response := response_value as Control
		var child_states: Array = []
		for child_value in response.get_children():
			if not child_value is Control:
				continue
			var child := child_value as Control
			var child_state := {
				"control": _capture_control(child),
				"button_text": (child as Button).text if child is Button else "",
				"button_disabled": (child as Button).disabled if child is Button else false,
			}
			child_states.append(child_state)
		result.append({"control": _capture_control(response), "children": child_states})
	return result


func _restore_talk_dock_choice_lifecycle_snapshot(snapshot: Array, layout: DockLayout) -> void:
	if app.talk_dock == null or app.talk_dock.choice_list == null:
		return
	for response_index in range(mini(snapshot.size(), app.talk_dock.choice_list.get_child_count())):
		var response_state: Dictionary = snapshot[response_index]
		var response_value: Node = app.talk_dock.choice_list.get_child(response_index)
		if not response_value is Control:
			continue
		_restore_control(response_value as Control, response_state["control"], layout)
		var child_states: Array = response_state["children"]
		for child_index in range(mini(child_states.size(), response_value.get_child_count())):
			var child_state: Dictionary = child_states[child_index]
			var child_value: Node = response_value.get_child(child_index)
			if not child_value is Control:
				continue
			_restore_control(child_value as Control, child_state["control"], layout)
			if child_value is Button:
				(child_value as Button).text = str(child_state.get("button_text", ""))
				(child_value as Button).disabled = bool(child_state.get("button_disabled", false))


func _capture_room_canvas() -> Dictionary:
	var canvas = app.environment_canvas
	if canvas == null:
		return {}
	return {
		"ref": canvas,
		"uses_foundation_snapshot": canvas.uses_foundation_snapshot,
		"foundation_snapshot": canvas.foundation_snapshot.duplicate(true),
		"foundation_scene_objects": canvas.foundation_scene_objects.duplicate(true),
		"scene_objects": canvas.scene_objects.duplicate(true), "environment_id": canvas.environment_id,
		"environment_name": canvas.environment_name,
		"scenario_presentation": canvas.scenario_presentation.duplicate(true),
		"scenario_palette_overlay": canvas.scenario_palette_overlay,
		"scenario_crowd_count": canvas.scenario_crowd_count, "scenario_signage": canvas.scenario_signage,
		"suspicion_level": canvas.suspicion_level, "drunk_level": canvas.drunk_level,
		"drunk_time_scale": canvas.drunk_time_scale, "drunk_effect_mode": canvas.drunk_effect_mode,
		"reduce_motion": canvas.reduce_motion, "small_screen_mode": canvas.small_screen_mode,
		"object_labels_and_borders_enabled": canvas.object_labels_and_borders_enabled,
		"overlay_repositioned_object_ids": canvas.overlay_repositioned_object_ids.duplicate(),
		"selected_object_id": canvas.selected_object_id, "hovered_object_id": canvas.hovered_object_id,
		"mouse_default_cursor_shape": canvas.mouse_default_cursor_shape,
		"environment_activity_paused": canvas.environment_activity_paused,
		"scene_idle_animation_redraw_accumulator": canvas.scene_idle_animation_redraw_accumulator,
		"scene_idle_animation_redraw_count": canvas.scene_idle_animation_redraw_count,
		"flicker": canvas.flicker, "reserved_overlay_global_rect": canvas.reserved_overlay_global_rect,
		"camera_zoom": canvas.camera_zoom, "camera_offset": canvas.camera_offset,
		"target_camera_zoom": canvas.target_camera_zoom,
		"target_camera_offset": canvas.target_camera_offset,
		"camera_focus_point": canvas.camera_focus_point, "camera_focus_active": canvas.camera_focus_active,
		"camera_target_dirty": canvas.camera_target_dirty,
		"camera_target_refresh_count": canvas.camera_target_refresh_count,
		"info_card_visual_rect": canvas.info_card_visual_rect,
		"info_card_visual_object_id": canvas.info_card_visual_object_id,
		"info_card_animating": canvas.info_card_animating,
	}


func _restore_room_canvas(state: Dictionary) -> void:
	var canvas = app.environment_canvas
	if canvas == null or canvas != state.get("ref"):
		return
	canvas.uses_foundation_snapshot = state["uses_foundation_snapshot"]
	canvas.foundation_snapshot = state["foundation_snapshot"].duplicate(true)
	canvas.foundation_scene_objects = state["foundation_scene_objects"].duplicate(true)
	canvas.scene_objects = state["scene_objects"].duplicate(true)
	canvas.environment_id = state["environment_id"]
	canvas.environment_name = state["environment_name"]
	canvas.scenario_presentation = state["scenario_presentation"].duplicate(true)
	canvas.scenario_palette_overlay = state["scenario_palette_overlay"]
	canvas.scenario_crowd_count = state["scenario_crowd_count"]
	canvas.scenario_signage = state["scenario_signage"]
	canvas.suspicion_level = state["suspicion_level"]
	canvas.drunk_level = state["drunk_level"]
	canvas.drunk_time_scale = state["drunk_time_scale"]
	canvas.drunk_effect_mode = state["drunk_effect_mode"]
	canvas.reduce_motion = state["reduce_motion"]
	canvas.small_screen_mode = state["small_screen_mode"]
	canvas.object_labels_and_borders_enabled = state["object_labels_and_borders_enabled"]
	canvas.overlay_repositioned_object_ids.assign(state["overlay_repositioned_object_ids"])
	canvas._cache_scenario_presentation()
	canvas._rebuild_scene_object_cache()
	canvas.selected_object_id = state["selected_object_id"]
	canvas.hovered_object_id = state["hovered_object_id"]
	canvas.mouse_default_cursor_shape = state["mouse_default_cursor_shape"]
	canvas.environment_activity_paused = state["environment_activity_paused"]
	canvas.scene_idle_animation_redraw_accumulator = state["scene_idle_animation_redraw_accumulator"]
	canvas.scene_idle_animation_redraw_count = state["scene_idle_animation_redraw_count"]
	canvas.flicker = state["flicker"]
	canvas.reserved_overlay_global_rect = state["reserved_overlay_global_rect"]
	canvas.camera_zoom = state["camera_zoom"]
	canvas.camera_offset = state["camera_offset"]
	canvas.target_camera_zoom = state["target_camera_zoom"]
	canvas.target_camera_offset = state["target_camera_offset"]
	canvas.camera_focus_point = state["camera_focus_point"]
	canvas.camera_focus_active = state["camera_focus_active"]
	canvas.camera_target_dirty = state["camera_target_dirty"]
	canvas.camera_target_refresh_count = state["camera_target_refresh_count"]
	canvas.info_card_visual_rect = state["info_card_visual_rect"]
	canvas.info_card_visual_object_id = state["info_card_visual_object_id"]
	canvas.info_card_animating = state["info_card_animating"]


func _capture_table_canvas() -> Dictionary:
	var canvas = app.game_surface_canvas
	if canvas == null:
		return {}
	return {
		"ref": canvas,
		"environment_activity_paused": canvas.environment_activity_paused,
		"captured_pointer_move_pending": canvas.captured_pointer_move_pending,
		"captured_pointer_move_position": canvas.captured_pointer_move_position,
		"surface_animation_redraw_accumulator": canvas.surface_animation_redraw_accumulator,
		"surface_animation_redraw_count": canvas.surface_animation_redraw_count,
		"continuous_redraw_was_active": canvas.continuous_redraw_was_active, "flicker": canvas.flicker,
		"surface_render_elapsed_sec": canvas.surface_render_elapsed_sec,
		"surface_simulation_clock_msec": canvas.surface_simulation_clock_msec,
		"surface_presentation_clock_msec": canvas.surface_presentation_clock_msec,
	}


func _restore_table_canvas(state: Dictionary) -> void:
	var canvas = app.game_surface_canvas
	if canvas == null or canvas != state.get("ref"):
		return
	canvas.environment_activity_paused = state["environment_activity_paused"]
	canvas.captured_pointer_move_pending = state["captured_pointer_move_pending"]
	canvas.captured_pointer_move_position = state["captured_pointer_move_position"]
	canvas.surface_animation_redraw_accumulator = state["surface_animation_redraw_accumulator"]
	canvas.surface_animation_redraw_count = state["surface_animation_redraw_count"]
	canvas.continuous_redraw_was_active = state["continuous_redraw_was_active"]
	canvas.flicker = state["flicker"]
	canvas.surface_render_elapsed_sec = state["surface_render_elapsed_sec"]
	canvas.surface_simulation_clock_msec = state["surface_simulation_clock_msec"]
	canvas.surface_presentation_clock_msec = state["surface_presentation_clock_msec"]


func install_lifecycle_environment(environment: Dictionary) -> Dictionary:
	return app.run_state.set_environment(environment) if app.run_state != null else {"ok": false, "errors": ["Environment installation requires an active run."]}
