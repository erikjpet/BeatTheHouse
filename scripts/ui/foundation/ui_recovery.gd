extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func foundation_lifecycle_snapshot(park_run_state: bool = false) -> Dictionary:
	var snapshot := {
		"run_state_ref": app.run_state,
		"run_state_storage": {} if park_run_state or app.run_state == null else app.run_state.capture_runtime_rollback(),
		"run_state_parked": park_run_state,
		"fields": {},
		"visibility": {},
	}
	var fields: Dictionary = snapshot["fields"]
	for field_name in [
		"presented_bankroll_hold_active", "presented_money_withheld", "presented_money_feedback", "presented_money_push_currency",
		"presented_bankroll_game_id", "presented_bankroll_action_id",
		"money_feedback_pending", "money_feedback_push_currency", "money_feedback_run_id",
		"_room_catalog_owner", "interactable_object_catalog_cache_valid", "interactable_object_catalog_cache_key",
		"interactable_object_view_cache_valid", "interactable_object_view_cache_key",
		"meta_session_active", "meta_session_location_id", "meta_last_panel_message", "dev_game_test_mode", "dev_environment_test_mode",
		"environment_pause_started_msec", "environment_paused_total_msec", "environment_clock_epoch_offset_msec", "talk_dock_avoid_sync_active", "item_found_talk_dock_suspended",
		"current_game", "current_game_state_key", "game_exit_settle_active", "last_game_exit_final_projection_rendered",
		"last_game_result", "last_environment_runtime_result", "last_item_result", "last_hook_result", "game_surface_ui_state",
		"selected_action_category", "current_screen", "selected_action_id", "selected_action_kind", "selected_action_label", "selected_stake",
		"selected_travel_target_id", "selected_travel_label", "selected_world_map_node_id", "world_map_snapshot_cache_key", "world_map_canvas_snapshot_key",
		"selected_event_id", "selected_event_choice_id", "selected_event_label", "selected_event_choice_label",
		"selected_item_offer_id", "selected_item_offer_label", "selected_item_offer_price", "selected_service_hook_id", "selected_service_hook_label", "service_hook_resolution_locked", "selected_lender_hook_id", "selected_lender_hook_label",
		"hover_target_id", "focus_target_id", "selected_object_id", "camera_focus_rect", "camera_focus_point", "current_context_mode",
		"action_panel_refresh_scheduled", "action_panel_refresh_active_generation", "pending_action_panel_object",
		"pending_event_choice_popup_event_id", "pending_event_choice_popup_focus_choice_id", "pending_event_choice_popup_snapshot",
		"pending_wager_confirm_action_id", "pending_wager_confirm_skip_stake_validation", "pending_wager_confirm_preserve_surface_ui_state", "pending_wager_confirm_stake", "pending_wager_confirm_source_game_id", "pending_wager_confirm_source_game_state_key", "pending_slot_auto_wager_context",
		"run_inventory_popup_mode", "run_inventory_context_container_id", "selected_run_inventory_item_id", "selected_run_inventory_item_source",
		"travel_transition_active", "travel_transition_target_id", "travel_transition_target_label", "travel_presentation_active", "travel_presentation_journey_id",
		"game_surface_session_generation", "deferred_coach_refresh_active_generation", "tutorial_action_resume_active_generation", "deferred_embedded_refresh_generation", "deferred_embedded_refresh_pending", "deferred_embedded_refresh_run_state", "deferred_embedded_refresh_game", "deferred_embedded_refresh_environment", "deferred_embedded_refresh_result", "deferred_embedded_refresh_canvas", "deferred_embedded_refresh_game_state_key", "deferred_embedded_refresh_surface_session_generation",
		"game_surface_auto_resolving", "next_game_surface_realtime_refresh_units", "surface_feature_music_active", "surface_feature_music_ducking", "drunk_time_anchor_real_msec", "drunk_time_anchor_scaled_msec", "drunk_time_last_scale",
		"pending_autosave", "pending_autosave_status_text", "pending_autosave_after_frame", "pending_autosave_not_before_msec", "pending_autosave_first_queued_msec",
		"autosave_dirty_generation", "autosave_inflight_generation", "autosave_completed_generation", "save_status_message", "_manual_save_error",
		"autosave_failure_generation", "autosave_failure_count", "autosave_last_error", "autosave_last_error_code", "autosave_retry_blocked",
	]:
		var value: Variant = app.get(field_name)
		fields[field_name] = value.duplicate(true) if typeof(value) == TYPE_DICTIONARY or typeof(value) == TYPE_ARRAY else value
	fields["_room_catalog_publication"] = app._room_catalog_publication
	fields["interactable_object_catalog_cache"] = app.interactable_object_catalog_cache
	fields["interactable_object_view_cache"] = app.interactable_object_view_cache
	var visibility: Dictionary = snapshot["visibility"]
	for control_name in [
		"run_screen", "start_screen", "start_menu_controls", "start_menu_intro", "game_test_menu", "environment_test_menu",
		"event_choice_popup_overlay", "run_inventory_overlay", "run_journal_overlay", "run_menu_overlay", "world_map_overlay", "travel_transition_overlay", "travel_cinematic_overlay",
	]:
		var control: Variant = app.get(control_name)
		if control is CanvasItem:
			visibility[control_name] = (control as CanvasItem).visible
	snapshot["world_map_controller_ref"] = app.world_map_overlay_controller
	snapshot["world_map_controller"] = app.world_map_overlay_controller.export_state() if app.world_map_overlay_controller != null else {}
	snapshot["coach"] = coach_lifecycle_snapshot()
	snapshot["talk_dock"] = _talk_dock_lifecycle_snapshot()
	snapshot["talk_dock_canvases"] = _talk_dock_canvas_lifecycle_snapshot()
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


func restore_foundation_lifecycle_snapshot(snapshot: Dictionary) -> void:
	var restored_run: Variant = snapshot.get("run_state_ref", null)
	app.run_state = restored_run as RunState if restored_run is RunState else null
	if app.run_state != null and not bool(snapshot.get("run_state_parked", false)):
		app.run_state.restore_runtime_rollback(snapshot.get("run_state_storage", {}))
	var fields: Dictionary = snapshot.get("fields", {})
	for field_name_value in fields.keys():
		var field_name := str(field_name_value)
		var value: Variant = fields.get(field_name)
		app.set(field_name, value.duplicate(true) if typeof(value) == TYPE_DICTIONARY or typeof(value) == TYPE_ARRAY else value)
	app._set_game_exit_settle_active(app.game_exit_settle_active)
	var visibility := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("visibility", {}))
	for control_name_value in visibility.keys():
		var control_name := str(control_name_value)
		var control: Variant = app.get(control_name)
		if control is CanvasItem:
			(control as CanvasItem).visible = bool(visibility.get(control_name, false))
	var restored_world_map_controller: Variant = snapshot.get("world_map_controller_ref", null)
	app.world_map_overlay_controller = restored_world_map_controller if restored_world_map_controller is RefCounted and restored_world_map_controller.has_method("sync_from_host") else null
	if app.world_map_overlay_controller != null:
		var controller_state := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("world_map_controller", {}))
		app.world_map_overlay_controller.set_small_screen_mode(bool(controller_state.get("small_screen_mode", false)))
		app.world_map_overlay_controller.sync_from_host(
			str(controller_state.get("selected_node_id", "")),
			str(controller_state.get("selected_travel_target_id", "")),
			str(controller_state.get("selected_travel_label", "")),
			str(controller_state.get("snapshot_cache_key", "")),
			str(controller_state.get("canvas_snapshot_key", ""))
		)
	restore_coach_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("coach", {})))
	var event_popup_presentation := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("event_popup_presentation", {}))
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = str(event_popup_presentation.get("title", ""))
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = str(event_popup_presentation.get("summary", ""))
	var world_map_popup_presentation := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("world_map_popup_presentation", {}))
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
	var talk_dock_canvas_snapshot := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("talk_dock_canvases", {}))
	if app.environment_header != null:
		var restored_focus_object := app._interactable_object(app.selected_object_id) if not app.selected_object_id.is_empty() else {}
		app._refresh_world_header(restored_focus_object)
	var talk_dock_snapshot := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("talk_dock", {}))
	if talk_dock_snapshot.is_empty():
		app.coach_guidance.sync_talk_dock_coach_avoid_rect()
	else:
		_restore_talk_dock_lifecycle_snapshot(talk_dock_snapshot)
	_restore_talk_dock_canvas_lifecycle_snapshot(talk_dock_canvas_snapshot)
	snapshot["_coach_attention_rolled_back"] = true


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
		"root_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay),
		"panel_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay.panel),
		"eyebrow_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay.eyebrow_label),
		"eyebrow_text": app.coach_overlay.eyebrow_label.text if app.coach_overlay.eyebrow_label != null else "",
		"copy_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay.copy_label),
		"copy_text": app.coach_overlay.copy_label.text if app.coach_overlay.copy_label != null else "",
		"ok_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay.ok_button),
		"ok_text": app.coach_overlay.ok_button.text if app.coach_overlay.ok_button != null else "",
		"ok_disabled": app.coach_overlay.ok_button.disabled if app.coach_overlay.ok_button != null else false,
		"focus_control": _talk_dock_control_lifecycle_snapshot(app.coach_overlay.focus_layer),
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
	var container_layout_restorations: Array = []
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("root_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay.panel, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("panel_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay.eyebrow_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("eyebrow_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay.copy_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("copy_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay.ok_button, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("ok_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.coach_overlay.focus_layer, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("focus_control", {})), container_layout_restorations)
	var restored_focus: Variant = snapshot.get("focus_ref", null)
	if restored_focus is Control and is_instance_valid(restored_focus) and (restored_focus as Control).is_inside_tree() and not (restored_focus as Control).is_queued_for_deletion():
		(restored_focus as Control).grab_focus()
	elif bool(snapshot.get("focus_was_ok", false)) and app.coach_overlay.ok_button != null:
		app.coach_overlay.ok_button.grab_focus()
	app.coach_overlay.restore_attention_tween_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("attention", {})))


func protect_foundation_coach_attention(snapshot: Dictionary) -> void:
	var coach_snapshot := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("coach", {}))
	var restored_coach: Variant = coach_snapshot.get("ref", null)
	if restored_coach is Control and app.coach_overlay == restored_coach:
		var attention_snapshot := FoundationMain.JsonCoerceScript._copy_dict(coach_snapshot.get("attention", {}))
		if int(attention_snapshot.get("checkpoint_token", 0)) <= 0:
			attention_snapshot = app.coach_overlay.protect_attention_tween_lifecycle_snapshot(attention_snapshot)
		coach_snapshot["attention"] = attention_snapshot
		snapshot["coach"] = coach_snapshot
		snapshot["_coach_attention_rolled_back"] = false


func foundation_coach_attention_boundary_snapshot() -> Dictionary:
	if app.coach_overlay == null:
		return {}
	return {
		"coach": {
			"ref": app.coach_overlay,
			"attention": app.coach_overlay.attention_tween_lifecycle_snapshot(),
		},
	}


func commit_foundation_coach_attention(snapshot: Dictionary) -> void:
	if bool(snapshot.get("_coach_attention_rolled_back", false)):
		return
	var coach_snapshot := FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("coach", {}))
	var restored_coach: Variant = coach_snapshot.get("ref", null)
	if restored_coach is Control and app.coach_overlay == restored_coach:
		app.coach_overlay.commit_attention_tween_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(coach_snapshot.get("attention", {})))


func refresh_after_foundation_lifecycle_rollback(snapshot: Dictionary) -> void:
	protect_foundation_coach_attention(snapshot)
	app._refresh()
	restore_coach_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("coach", {})))
	snapshot["_coach_attention_rolled_back"] = true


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
		"dock_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock),
		"panel_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.panel),
		"portrait_panel_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.portrait_panel),
		"portrait_model_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.portrait_model),
		"collapsed_button_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.collapsed_button),
		"collapse_button_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.collapse_button),
		"header_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.header_row),
		"speaker_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.speaker_label),
		"summary_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.summary_label),
		"body_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.body_label),
		"package_terms_scroll_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.package_terms_scroll),
		"package_terms_label_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.package_terms_label),
		"package_terms_text": app.talk_dock.package_terms_label.text if app.talk_dock.package_terms_label != null else "",
		"package_terms_scroll_value": app.talk_dock.package_terms_scroll.scroll_vertical if app.talk_dock.package_terms_scroll != null else 0,
		"package_terms_scroll_max": app.talk_dock.package_terms_scroll.get_v_scroll_bar().max_value if app.talk_dock.package_terms_scroll != null else 0.0,
		"package_terms_scroll_page": app.talk_dock.package_terms_scroll.get_v_scroll_bar().page if app.talk_dock.package_terms_scroll != null else 0.0,
		"choice_list_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.choice_list),
		"choice_controls": _talk_dock_choice_lifecycle_snapshot(),
		"urgency_bar_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.urgency_bar),
		"badge_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.badge_label),
		"urgency_control": _talk_dock_control_lifecycle_snapshot(app.talk_dock.urgency_label),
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
		"public_snapshot": app.talk_dock.current_snapshot(),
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
	var container_layout_restorations: Array = []
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("dock_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.panel, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("panel_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.portrait_panel, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("portrait_panel_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.portrait_model, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("portrait_model_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.collapsed_button, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("collapsed_button_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.collapse_button, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("collapse_button_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.header_row, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("header_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.speaker_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("speaker_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.summary_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("summary_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.body_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("body_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.package_terms_scroll, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("package_terms_scroll_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.package_terms_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("package_terms_label_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.choice_list, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("choice_list_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.urgency_bar, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("urgency_bar_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.badge_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("badge_control", {})), container_layout_restorations)
	_restore_talk_dock_control_lifecycle_snapshot(app.talk_dock.urgency_label, FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("urgency_control", {})), container_layout_restorations)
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
		_restore_talk_dock_choice_lifecycle_snapshot(FoundationMain.JsonCoerceScript._copy_array(snapshot.get("choice_controls", [])), container_layout_restorations)
	if app.talk_dock.urgency_bar != null:
		app.talk_dock.urgency_bar.value = float(snapshot.get("urgency_value", 0.0))
	if app.talk_dock.badge_label != null:
		app.talk_dock.badge_label.text = str(snapshot.get("badge_text", ""))
	if app.talk_dock.urgency_label != null:
		app.talk_dock.urgency_label.text = str(snapshot.get("urgency_text", ""))
	app.talk_dock.rendered_response_icon_kinds.assign(FoundationMain.JsonCoerceScript._copy_array(snapshot.get("rendered_response_icon_kinds", [])))
	if app.talk_dock.portrait_model != null:
		app.talk_dock.portrait_model.speaker = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("portrait_speaker", {}))
		app.talk_dock.portrait_model.speaker_key = str(snapshot.get("portrait_speaker_key", ""))
		app.talk_dock.portrait_model.animation_clock = float(snapshot.get("portrait_animation_clock", 0.0))
		app.talk_dock.portrait_model.animation_redraw_elapsed = float(snapshot.get("portrait_animation_redraw_elapsed", 0.0))
		app.talk_dock.portrait_model.animation_redraw_count = int(snapshot.get("portrait_animation_redraw_count", 0))
		app.talk_dock.portrait_model.animation_active = bool(snapshot.get("portrait_animation_active", false))
		app.talk_dock.portrait_model.reduce_motion = bool(snapshot.get("portrait_reduce_motion", false))
		app.talk_dock.portrait_model.set_process(bool(snapshot.get("portrait_processing", false)))
	_apply_talk_dock_container_layout_restorations(container_layout_restorations)
	app.talk_dock.set_process(bool(snapshot.get("processing", false)))
	var restored_focus: Variant = snapshot.get("focus_ref", null)
	if restored_focus is Control and is_instance_valid(restored_focus) and (restored_focus as Control).is_inside_tree() and not (restored_focus as Control).is_queued_for_deletion():
		(restored_focus as Control).grab_focus()
	else:
		var choice_focus_path := FoundationMain.JsonCoerceScript._copy_array(snapshot.get("choice_focus_path", []))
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


func _talk_dock_control_lifecycle_snapshot(control: Control) -> Dictionary:
	if control == null:
		return {}
	return {
		"position": control.position,
		"size": control.size,
		"custom_minimum_size": control.custom_minimum_size,
		"anchor_left": control.anchor_left,
		"anchor_top": control.anchor_top,
		"anchor_right": control.anchor_right,
		"anchor_bottom": control.anchor_bottom,
		"offset_left": control.offset_left,
		"offset_top": control.offset_top,
		"offset_right": control.offset_right,
		"offset_bottom": control.offset_bottom,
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


func _restore_talk_dock_control_lifecycle_snapshot(control: Control, snapshot: Dictionary, container_layout_restorations: Array) -> void:
	if control == null or snapshot.is_empty():
		return
	control.anchor_left = float(snapshot.get("anchor_left", control.anchor_left))
	control.anchor_top = float(snapshot.get("anchor_top", control.anchor_top))
	control.anchor_right = float(snapshot.get("anchor_right", control.anchor_right))
	control.anchor_bottom = float(snapshot.get("anchor_bottom", control.anchor_bottom))
	control.offset_left = float(snapshot.get("offset_left", control.offset_left))
	control.offset_top = float(snapshot.get("offset_top", control.offset_top))
	control.offset_right = float(snapshot.get("offset_right", control.offset_right))
	control.offset_bottom = float(snapshot.get("offset_bottom", control.offset_bottom))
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
		var already_recorded := false
		for restoration_value in container_layout_restorations:
			if not restoration_value is Container:
				continue
			var restored_container := restoration_value as Container
			if restored_container == parent:
				already_recorded = true
				break
		if not already_recorded:
			container_layout_restorations.append(parent)
		if not control.visible:
			var hidden_control_already_recorded := false
			for restoration_value in container_layout_restorations:
				if not restoration_value is Dictionary:
					continue
				var candidate_control: Variant = (restoration_value as Dictionary).get("control", null)
				if candidate_control is Control and candidate_control == control:
					hidden_control_already_recorded = true
					break
			if not hidden_control_already_recorded:
				container_layout_restorations.append({
					"parent": parent,
					"control": control,
					"rect": restored_rect,
					"anchor_left": control.anchor_left,
					"anchor_top": control.anchor_top,
					"anchor_right": control.anchor_right,
					"anchor_bottom": control.anchor_bottom,
					"offset_left": control.offset_left,
					"offset_top": control.offset_top,
					"offset_right": control.offset_right,
					"offset_bottom": control.offset_bottom,
				})
	elif is_equal_approx(control.anchor_left, control.anchor_right) \
			and is_equal_approx(control.anchor_top, control.anchor_bottom):
		control.position = restored_rect.position
		control.size = restored_rect.size


func _apply_talk_dock_container_layout_restorations(container_layout_restorations: Array) -> void:
	for restoration_value in container_layout_restorations:
		if not restoration_value is Dictionary:
			continue
		var restoration: Dictionary = restoration_value
		var parent: Variant = restoration.get("parent", null)
		var control: Variant = restoration.get("control", null)
		if not parent is Container or not control is Control:
			continue
		if not is_instance_valid(parent) or not is_instance_valid(control) or (control as Control).get_parent() != parent:
			continue
		(parent as Container).fit_child_in_rect(control as Control, restoration.get("rect", Rect2()) as Rect2)
		(control as Control).anchor_left = float(restoration.get("anchor_left", (control as Control).anchor_left))
		(control as Control).anchor_top = float(restoration.get("anchor_top", (control as Control).anchor_top))
		(control as Control).anchor_right = float(restoration.get("anchor_right", (control as Control).anchor_right))
		(control as Control).anchor_bottom = float(restoration.get("anchor_bottom", (control as Control).anchor_bottom))
		(control as Control).offset_left = float(restoration.get("offset_left", (control as Control).offset_left))
		(control as Control).offset_top = float(restoration.get("offset_top", (control as Control).offset_top))
		(control as Control).offset_right = float(restoration.get("offset_right", (control as Control).offset_right))
		(control as Control).offset_bottom = float(restoration.get("offset_bottom", (control as Control).offset_bottom))
	var ordered_containers: Array = []
	for container_value in container_layout_restorations:
		if not container_value is Container or not is_instance_valid(container_value):
			continue
		var insert_index := ordered_containers.size()
		var container_depth := _talk_dock_node_depth(container_value as Node)
		for candidate_index in range(ordered_containers.size()):
			if container_depth < _talk_dock_node_depth(ordered_containers[candidate_index] as Node):
				insert_index = candidate_index
				break
		ordered_containers.insert(insert_index, container_value)
	for container_value in ordered_containers:
		var container := container_value as Container
		container.queue_sort()
		container.notification(Container.NOTIFICATION_SORT_CHILDREN)


func _talk_dock_node_depth(node: Node) -> int:
	var depth := 0
	var ancestor := node.get_parent()
	while ancestor != null:
		depth += 1
		ancestor = ancestor.get_parent()
	return depth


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
				"control": _talk_dock_control_lifecycle_snapshot(child),
				"button_text": (child as Button).text if child is Button else "",
				"button_disabled": (child as Button).disabled if child is Button else false,
			}
			child_states.append(child_state)
		result.append({"control": _talk_dock_control_lifecycle_snapshot(response), "children": child_states})
	return result


func _restore_talk_dock_choice_lifecycle_snapshot(snapshot: Array, container_layout_restorations: Array) -> void:
	if app.talk_dock == null or app.talk_dock.choice_list == null:
		return
	for response_index in range(mini(snapshot.size(), app.talk_dock.choice_list.get_child_count())):
		var response_state := FoundationMain.JsonCoerceScript._copy_dict(snapshot[response_index])
		var response_value: Node = app.talk_dock.choice_list.get_child(response_index)
		if not response_value is Control:
			continue
		_restore_talk_dock_control_lifecycle_snapshot(response_value as Control, FoundationMain.JsonCoerceScript._copy_dict(response_state.get("control", {})), container_layout_restorations)
		var child_states := FoundationMain.JsonCoerceScript._copy_array(response_state.get("children", []))
		for child_index in range(mini(child_states.size(), response_value.get_child_count())):
			var child_state := FoundationMain.JsonCoerceScript._copy_dict(child_states[child_index])
			var child_value: Node = response_value.get_child(child_index)
			if not child_value is Control:
				continue
			_restore_talk_dock_control_lifecycle_snapshot(child_value as Control, FoundationMain.JsonCoerceScript._copy_dict(child_state.get("control", {})), container_layout_restorations)
			if child_value is Button:
				(child_value as Button).text = str(child_state.get("button_text", ""))
				(child_value as Button).disabled = bool(child_state.get("button_disabled", false))


func _talk_dock_canvas_lifecycle_snapshot() -> Dictionary:
	return {
		"environment_ref": app.environment_canvas,
		"environment_uses_foundation_snapshot": app.environment_canvas.uses_foundation_snapshot if app.environment_canvas != null else false,
		"environment_foundation_snapshot": app.environment_canvas.foundation_snapshot.duplicate(true) if app.environment_canvas != null else {},
		"environment_foundation_scene_objects": app.environment_canvas.foundation_scene_objects.duplicate(true) if app.environment_canvas != null else [],
		"environment_scene_objects": app.environment_canvas.scene_objects.duplicate(true) if app.environment_canvas != null else [],
		"environment_id": app.environment_canvas.environment_id if app.environment_canvas != null else "",
		"environment_name": app.environment_canvas.environment_name if app.environment_canvas != null else "",
		"environment_scenario_presentation": app.environment_canvas.scenario_presentation.duplicate(true) if app.environment_canvas != null else {},
		"environment_scenario_palette_overlay": app.environment_canvas.scenario_palette_overlay if app.environment_canvas != null else Color.TRANSPARENT,
		"environment_scenario_crowd_count": app.environment_canvas.scenario_crowd_count if app.environment_canvas != null else 0,
		"environment_scenario_signage": app.environment_canvas.scenario_signage if app.environment_canvas != null else "",
		"environment_suspicion_level": app.environment_canvas.suspicion_level if app.environment_canvas != null else 0,
		"environment_drunk_level": app.environment_canvas.drunk_level if app.environment_canvas != null else 0,
		"environment_drunk_time_scale": app.environment_canvas.drunk_time_scale if app.environment_canvas != null else 1.0,
		"environment_drunk_effect_mode": app.environment_canvas.drunk_effect_mode if app.environment_canvas != null else "distortion",
		"environment_reduce_motion": app.environment_canvas.reduce_motion if app.environment_canvas != null else false,
		"environment_small_screen_mode": app.environment_canvas.small_screen_mode if app.environment_canvas != null else false,
		"environment_object_labels_and_borders_enabled": app.environment_canvas.object_labels_and_borders_enabled if app.environment_canvas != null else true,
		"environment_overlay_repositioned_object_ids": app.environment_canvas.overlay_repositioned_object_ids.duplicate() if app.environment_canvas != null else [],
		"environment_selected_object_id": app.environment_canvas.selected_object_id if app.environment_canvas != null else "",
		"environment_hovered_object_id": app.environment_canvas.hovered_object_id if app.environment_canvas != null else "",
		"environment_cursor_shape": app.environment_canvas.mouse_default_cursor_shape if app.environment_canvas != null else Control.CURSOR_ARROW,
		"environment_activity_paused": app.environment_canvas.environment_activity_paused if app.environment_canvas != null else false,
		"environment_redraw_accumulator": app.environment_canvas.scene_idle_animation_redraw_accumulator if app.environment_canvas != null else 0.0,
		"environment_redraw_count": app.environment_canvas.scene_idle_animation_redraw_count if app.environment_canvas != null else 0,
		"environment_flicker": app.environment_canvas.flicker if app.environment_canvas != null else 0.0,
		"environment_reserved_rect": app.environment_canvas.reserved_overlay_global_rect if app.environment_canvas != null else Rect2(),
		"environment_camera_zoom": app.environment_canvas.camera_zoom if app.environment_canvas != null else 1.0,
		"environment_camera_offset": app.environment_canvas.camera_offset if app.environment_canvas != null else Vector2.ZERO,
		"environment_target_camera_zoom": app.environment_canvas.target_camera_zoom if app.environment_canvas != null else 1.0,
		"environment_target_camera_offset": app.environment_canvas.target_camera_offset if app.environment_canvas != null else Vector2.ZERO,
		"environment_camera_focus_point": app.environment_canvas.camera_focus_point if app.environment_canvas != null else Vector2(0.5, 0.5),
		"environment_camera_focus_active": app.environment_canvas.camera_focus_active if app.environment_canvas != null else false,
		"environment_camera_target_dirty": app.environment_canvas.camera_target_dirty if app.environment_canvas != null else false,
		"environment_camera_target_refresh_count": app.environment_canvas.camera_target_refresh_count if app.environment_canvas != null else 0,
		"environment_info_card_rect": app.environment_canvas.info_card_visual_rect if app.environment_canvas != null else Rect2(),
		"environment_info_card_object_id": app.environment_canvas.info_card_visual_object_id if app.environment_canvas != null else "",
		"environment_info_card_animating": app.environment_canvas.info_card_animating if app.environment_canvas != null else false,
		"game_surface_ref": app.game_surface_canvas,
		"game_surface_activity_paused": app.game_surface_canvas.environment_activity_paused if app.game_surface_canvas != null else false,
		"game_surface_pointer_pending": app.game_surface_canvas.captured_pointer_move_pending if app.game_surface_canvas != null else false,
		"game_surface_pointer_position": app.game_surface_canvas.captured_pointer_move_position if app.game_surface_canvas != null else Vector2.ZERO,
		"game_surface_redraw_accumulator": app.game_surface_canvas.surface_animation_redraw_accumulator if app.game_surface_canvas != null else 0.0,
		"game_surface_redraw_count": app.game_surface_canvas.surface_animation_redraw_count if app.game_surface_canvas != null else 0,
		"game_surface_continuous_redraw_active": app.game_surface_canvas.continuous_redraw_was_active if app.game_surface_canvas != null else false,
		"game_surface_flicker": app.game_surface_canvas.flicker if app.game_surface_canvas != null else 0.0,
		"game_surface_render_elapsed_sec": app.game_surface_canvas.surface_render_elapsed_sec if app.game_surface_canvas != null else 0.0,
		"game_surface_simulation_clock_msec": app.game_surface_canvas.surface_simulation_clock_msec if app.game_surface_canvas != null else 0.0,
		"game_surface_presentation_clock_msec": app.game_surface_canvas.surface_presentation_clock_msec if app.game_surface_canvas != null else 0.0,
	}


func _restore_talk_dock_canvas_lifecycle_snapshot(snapshot: Dictionary) -> void:
	var restored_environment_canvas: Variant = snapshot.get("environment_ref", null)
	if restored_environment_canvas != null and app.environment_canvas == restored_environment_canvas:
		app.environment_canvas.uses_foundation_snapshot = bool(snapshot.get("environment_uses_foundation_snapshot", false))
		app.environment_canvas.foundation_snapshot = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("environment_foundation_snapshot", {}))
		app.environment_canvas.foundation_scene_objects = FoundationMain.JsonCoerceScript._copy_array(snapshot.get("environment_foundation_scene_objects", []))
		app.environment_canvas.scene_objects = FoundationMain.JsonCoerceScript._copy_array(snapshot.get("environment_scene_objects", []))
		app.environment_canvas.environment_id = str(snapshot.get("environment_id", app.environment_canvas.environment_id))
		app.environment_canvas.environment_name = str(snapshot.get("environment_name", app.environment_canvas.environment_name))
		app.environment_canvas.scenario_presentation = FoundationMain.JsonCoerceScript._copy_dict(snapshot.get("environment_scenario_presentation", {}))
		app.environment_canvas.scenario_palette_overlay = snapshot.get("environment_scenario_palette_overlay", Color.TRANSPARENT) as Color
		app.environment_canvas.scenario_crowd_count = int(snapshot.get("environment_scenario_crowd_count", 0))
		app.environment_canvas.scenario_signage = str(snapshot.get("environment_scenario_signage", ""))
		app.environment_canvas.suspicion_level = int(snapshot.get("environment_suspicion_level", 0))
		app.environment_canvas.drunk_level = int(snapshot.get("environment_drunk_level", 0))
		app.environment_canvas.drunk_time_scale = float(snapshot.get("environment_drunk_time_scale", 1.0))
		app.environment_canvas.drunk_effect_mode = str(snapshot.get("environment_drunk_effect_mode", "distortion"))
		app.environment_canvas.reduce_motion = bool(snapshot.get("environment_reduce_motion", false))
		app.environment_canvas.small_screen_mode = bool(snapshot.get("environment_small_screen_mode", false))
		app.environment_canvas.object_labels_and_borders_enabled = bool(snapshot.get("environment_object_labels_and_borders_enabled", true))
		app.environment_canvas.overlay_repositioned_object_ids.assign(FoundationMain.JsonCoerceScript._copy_array(snapshot.get("environment_overlay_repositioned_object_ids", [])))
		app.environment_canvas.call("_cache_scenario_presentation")
		app.environment_canvas.call("_rebuild_scene_object_cache")
		app.environment_canvas.selected_object_id = str(snapshot.get("environment_selected_object_id", ""))
		app.environment_canvas.hovered_object_id = str(snapshot.get("environment_hovered_object_id", ""))
		app.environment_canvas.mouse_default_cursor_shape = int(snapshot.get("environment_cursor_shape", Control.CURSOR_ARROW))
		app.environment_canvas.environment_activity_paused = bool(snapshot.get("environment_activity_paused", false))
		app.environment_canvas.scene_idle_animation_redraw_accumulator = float(snapshot.get("environment_redraw_accumulator", 0.0))
		app.environment_canvas.scene_idle_animation_redraw_count = int(snapshot.get("environment_redraw_count", 0))
		app.environment_canvas.flicker = float(snapshot.get("environment_flicker", 0.0))
		app.environment_canvas.reserved_overlay_global_rect = snapshot.get("environment_reserved_rect", Rect2()) as Rect2
		app.environment_canvas.camera_zoom = float(snapshot.get("environment_camera_zoom", 1.0))
		app.environment_canvas.camera_offset = snapshot.get("environment_camera_offset", Vector2.ZERO) as Vector2
		app.environment_canvas.target_camera_zoom = float(snapshot.get("environment_target_camera_zoom", 1.0))
		app.environment_canvas.target_camera_offset = snapshot.get("environment_target_camera_offset", Vector2.ZERO) as Vector2
		app.environment_canvas.camera_focus_point = snapshot.get("environment_camera_focus_point", Vector2(0.5, 0.5)) as Vector2
		app.environment_canvas.camera_focus_active = bool(snapshot.get("environment_camera_focus_active", false))
		app.environment_canvas.camera_target_dirty = bool(snapshot.get("environment_camera_target_dirty", false))
		app.environment_canvas.camera_target_refresh_count = int(snapshot.get("environment_camera_target_refresh_count", 0))
		app.environment_canvas.info_card_visual_rect = snapshot.get("environment_info_card_rect", Rect2()) as Rect2
		app.environment_canvas.info_card_visual_object_id = str(snapshot.get("environment_info_card_object_id", ""))
		app.environment_canvas.info_card_animating = bool(snapshot.get("environment_info_card_animating", false))
	var restored_game_surface_canvas: Variant = snapshot.get("game_surface_ref", null)
	if restored_game_surface_canvas != null and app.game_surface_canvas == restored_game_surface_canvas:
		app.game_surface_canvas.environment_activity_paused = bool(snapshot.get("game_surface_activity_paused", false))
		app.game_surface_canvas.captured_pointer_move_pending = bool(snapshot.get("game_surface_pointer_pending", false))
		app.game_surface_canvas.captured_pointer_move_position = snapshot.get("game_surface_pointer_position", Vector2.ZERO) as Vector2
		app.game_surface_canvas.surface_animation_redraw_accumulator = float(snapshot.get("game_surface_redraw_accumulator", 0.0))
		app.game_surface_canvas.surface_animation_redraw_count = int(snapshot.get("game_surface_redraw_count", 0))
		app.game_surface_canvas.continuous_redraw_was_active = bool(snapshot.get("game_surface_continuous_redraw_active", false))
		app.game_surface_canvas.flicker = float(snapshot.get("game_surface_flicker", 0.0))
		app.game_surface_canvas.surface_render_elapsed_sec = float(snapshot.get("game_surface_render_elapsed_sec", 0.0))
		app.game_surface_canvas.surface_simulation_clock_msec = float(snapshot.get("game_surface_simulation_clock_msec", 0.0))
		app.game_surface_canvas.surface_presentation_clock_msec = float(snapshot.get("game_surface_presentation_clock_msec", 0.0))


func install_lifecycle_environment(environment: Dictionary) -> Dictionary:
	return app.run_state.set_environment(environment) if app.run_state != null else {"ok": false, "errors": ["Environment installation requires an active run."]}
