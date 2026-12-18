extends RefCounted

var app: FoundationMain
var world_map_button_ids: Array = []


func _init(scene: FoundationMain) -> void:
	app = scene


func debug_soak_snapshot() -> Dictionary:
	var environment_debug: Dictionary = {}
	if app.environment_canvas != null and app.environment_canvas.has_method("debug_soak_snapshot"):
		environment_debug = app.environment_canvas.call("debug_soak_snapshot") as Dictionary
	var game_surface_debug: Dictionary = {}
	if app.game_surface_canvas != null and app.game_surface_canvas.has_method("debug_soak_snapshot"):
		game_surface_debug = app.game_surface_canvas.call("debug_soak_snapshot") as Dictionary
	var music_debug: Dictionary = {}
	if app.procedural_music_player != null and app.procedural_music_player.has_method("debug_soak_snapshot"):
		music_debug = app.procedural_music_player.call("debug_soak_snapshot") as Dictionary
	var sfx_debug: Dictionary = {}
	if app.environment_sfx_player != null and app.environment_sfx_player.has_method("debug_soak_snapshot"):
		sfx_debug = app.environment_sfx_player.call("debug_soak_snapshot") as Dictionary
	var library_debug: Dictionary = {}
	if app.library != null and app.library.has_method("debug_soak_snapshot"):
		library_debug = app.library.call("debug_soak_snapshot") as Dictionary
	return {
		"screen": app.current_screen,
		"game_module_cache_size": app.game_module_cache.size(),
		"run_item_icon_texture_cache_size": app.run_item_icon_texture_cache.size(),
		"travel_target_ids_cache_size": app.travel_target_ids_cache.size(),
		"travel_choice_cache_size": app.travel_choice_cache.size(),
		"world_route_cache_size": app.world_route_cache.size(),
		"world_map_snapshot_cache_size": app.world_map_snapshot_cache.size(),
		"world_map_button_count": world_map_button_ids.size(),
		"world_map_badge_slot_child_count": app.world_map_badge_slot.get_child_count() if app.world_map_badge_slot != null else 0,
		"world_map_badge_slot_visible": app.world_map_badge_slot.visible if app.world_map_badge_slot != null else false,
		"world_map_detail_badges_key": app.world_map_detail_badges_key,
		"event_choice_popup_child_count": app.event_choice_popup_choices_list.get_child_count() if app.event_choice_popup_choices_list != null else 0,
		"conclusion_animation_child_count": app.conclusion_animation_overlay.get_child_count() if app.conclusion_animation_overlay != null else 0,
		"conclusion_animation_tween_count": app.conclusion_animation_tweens.size(),
		"inventory_child_count": app.run_inventory_screen.rendered_item_child_count() if app.run_inventory_screen != null else 0,
		"journal_child_count": app.run_journal_list.get_child_count() if app.run_journal_list != null else 0,
		"environment_canvas": environment_debug,
		"game_surface_canvas": game_surface_debug,
		"procedural_music": music_debug,
		"environment_sfx": sfx_debug,
		"content_library": library_debug,
		"signal_connection_counts": {
			"foundation_main": _debug_signal_connection_count(app),
			"environment_canvas": _debug_signal_connection_count(app.environment_canvas),
			"game_surface_canvas": _debug_signal_connection_count(app.game_surface_canvas),
			"procedural_music_player": _debug_signal_connection_count(app.procedural_music_player),
			"environment_sfx_player": _debug_signal_connection_count(app.environment_sfx_player),
			"world_map_nodes_layer": _debug_signal_connection_count(app.world_map_nodes_layer),
		},
	}


func _debug_signal_connection_count(object: Object) -> int:
	if object == null:
		return 0
	var total := 0
	for signal_value in object.get_signal_list():
		if typeof(signal_value) != TYPE_DICTIONARY:
			continue
		var signal_data: Dictionary = signal_value
		var signal_name := StringName(str(signal_data.get("name", "")))
		if String(signal_name).is_empty():
			continue
		total += object.get_signal_connection_list(signal_name).size()
	return total


func current_screen_snapshot() -> Dictionary:
	var map_detail_badges: Array = app.world_map_overlay_controller.detail_badges() if app.world_map_overlay_controller != null else []
	var environment: Dictionary = app.run_state.current_environment if app.run_state != null else {}
	return {
		"screen": app.current_screen,
		"selected_category": app.selected_action_category,
		"has_run": app.run_state != null,
		"start_menu": current_start_menu_snapshot(),
		"has_game": app.current_game != null,
		"run_menu_visible": app._run_menu_is_visible(),
		"run_menu": app.status_hud.current_run_menu_snapshot(),
		"run_journal_visible": app.inventory_ui.run_journal_popup_is_visible(),
		"talk_dock": current_talk_dock_snapshot(),
		"item_found_popup": current_item_found_popup_snapshot(),
		"coach": app.current_coach_snapshot(),
		"overlay_state": app.input_policy.current_overlay_state_snapshot(),
		"run_report": app.current_run_report_snapshot() if app.run_state != null and app.run_state.is_terminal() else {},
		"travel_transition_active": app.travel_transition_active,
		"travel_presentation_active": app.travel_presentation_active,
		"travel_transition_target_id": app.travel_transition_target_id,
		"travel_transition_target_label": app.travel_transition_target_label,
		"travel_presentation": app.current_travel_presentation_snapshot(),
		"world_map_overlay_visible": app.world_map_overlay != null and app.world_map_overlay.visible,
		"world_map_title_text": app.world_map_title_label.text if app.world_map_title_label != null else "",
		"selected_world_map_node_id": app.selected_world_map_node_id,
		"world_map_detail_text": app.world_map_detail_popup.summary_text() if app.world_map_detail_popup != null else "",
		"world_map_detail_popup_visible": app.world_map_detail_popup != null and app.world_map_detail_popup.visible,
		"world_map_detail_popup_rect": app._rect_to_dict(app.world_map_detail_popup.get_global_rect()) if app.world_map_detail_popup != null and app.world_map_detail_popup.visible else {},
		"world_map_holder_rect": app._rect_to_dict(app.world_map_holder.get_global_rect()) if app.world_map_holder != null else {},
		"world_map_detail_badge_count": map_detail_badges.size() if app.world_map_badge_slot != null and app.world_map_badge_slot.visible else 0,
		"world_map_detail_badges": map_detail_badges,
		"world_map_confirm_enabled": app.world_map_confirm_button != null and not app.world_map_confirm_button.disabled,
		"world_map": app.city_travel.world_map_snapshot() if app.run_state != null else {},
		"conclusion_animation": app.current_conclusion_animation_snapshot(),
		"accessibility": current_accessibility_snapshot(),
		"scenario_layout_audit": FoundationMain.JsonCoerceScript._copy_dict(environment.get("scenario_layout_audit", {})),
		"scenario_layout_authority_digest": str(environment.get("scenario_layout_authority_digest", "")),
	}


func current_start_menu_snapshot() -> Dictionary:
	var snapshot := {
		"seed_text": app.seed_input.text if app.seed_input != null else "",
		"content_groups": app.run_configuration.content_group_option_snapshot(),
		"selected_content_groups": app.run_configuration.selected_content_groups_for_new_run(),
		"content_group_status": app.content_group_status_label.text if app.content_group_status_label != null else "",
		"home_types": app.run_configuration.home_type_options(),
		"selected_home_type_id": app.run_configuration.normalize_home_type_id(app.selected_home_type_id),
		"content_group_config_visible": app.content_group_panel.visible if app.content_group_panel != null else false,
		"challenges": app.run_configuration.challenge_option_snapshot(),
		"selected_challenge_id": app.selected_challenge_id,
		"challenge_status": app.challenge_status_label.text if app.challenge_status_label != null else "",
		"challenge_config_visible": app.challenge_panel.visible if app.challenge_panel != null else false,
		"run_config_visible": app.run_config_panel.visible if app.run_config_panel != null else false,
		"background_environment_id": FoundationMain.MainMenuRoomScript.ENVIRONMENT_ID if app.main_menu_background != null else "",
		"primary_action_text": app.new_run_button.text if app.new_run_button != null else "",
		"logo_loaded": app.main_menu_logo != null and app.main_menu_logo.texture != null,
		"release_version_text": app.release_version_label.text if app.release_version_label != null else "",
		"career_stats": app.career_stats_screen.current_snapshot() if app.career_stats_screen != null else {"visible": false},
		"menu_panel_size": app.main_menu_panel.size if app.main_menu_panel != null else Vector2.ZERO,
	}
	if app.main_menu_panel != null:
		snapshot["menu_panel_rect"] = app._rect_to_dict(app.main_menu_panel.get_global_rect())
	if app.start_menu_stack != null and app.start_menu_stack.visible:
		snapshot["start_menu_stack_rect"] = app._rect_to_dict(app.start_menu_stack.get_global_rect())
	if app.start_menu_intro != null and app.start_menu_intro.visible:
		snapshot["start_menu_intro_rect"] = app._rect_to_dict(app.start_menu_intro.get_global_rect())
	if app.start_menu_controls != null and app.start_menu_controls.visible:
		snapshot["start_menu_controls_rect"] = app._rect_to_dict(app.start_menu_controls.get_global_rect())
	return snapshot


func current_accessibility_snapshot() -> Dictionary:
	if app.user_settings == null:
		return {
			"high_contrast": false,
			"reduce_motion": false,
			"audio_calm": false,
			"visual_style": VisualStyle.accessibility_snapshot(),
			"haptics_supported": false,
			"haptics_cut_reason": FoundationMain.UserSettingsScript.HAPTICS_CUT_REASON,
		}
	var settings_snapshot := app.user_settings.accessibility_snapshot()
	settings_snapshot["small_screen"] = FoundationMain.SmallScreenPolicyScript.snapshot(app.ui_style.is_small_screen())
	settings_snapshot["effective_font_scale"] = app.ui_style.accessibility_font_scale()
	settings_snapshot["control_scale"] = app.ui_style.accessibility_control_scale()
	settings_snapshot["showdown_motion_enabled"] = not app.user_settings.reduce_motion
	settings_snapshot["terminal_motion_enabled"] = not app.user_settings.reduce_motion
	settings_snapshot["visual_style"] = VisualStyle.accessibility_snapshot()
	if app.settings_menu != null:
		settings_snapshot["settings_menu"] = app.settings_menu.current_settings_snapshot()
	return settings_snapshot


func current_event_choice_popup_snapshot() -> Dictionary:
	var snapshot := app.pending_event_choice_popup_snapshot.duplicate(true)
	snapshot["visible"] = app._event_choice_popup_is_visible()
	var choice_ids: Array = []
	for choice_value in FoundationMain.JsonCoerceScript._copy_array(snapshot.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_id := str((choice_value as Dictionary).get("id", "")).strip_edges()
		if not choice_id.is_empty():
			choice_ids.append(choice_id)
	snapshot["choice_ids"] = choice_ids
	if not snapshot.has("blocking"):
		snapshot["blocking"] = app._event_choice_popup_is_visible()
	if app._event_choice_popup_is_visible():
		app.popup_choices.position_event_choice_popup()
		snapshot["anchor"] = "screen_center"
		snapshot["interaction_kind"] = str(snapshot.get("interaction_kind", "blocking_decision"))
		snapshot["dismissible"] = bool(snapshot.get("dismissible", false))
		if app.event_choice_popup_panel != null:
			snapshot["popup_rect"] = app._rect_to_dict(app.event_choice_popup_panel.get_global_rect())
		if app.event_choice_popup_overlay != null:
			snapshot["screen_rect"] = app._rect_to_dict(app.event_choice_popup_overlay.get_global_rect())
		if app.environment_canvas != null:
			snapshot["environment_rect"] = app._rect_to_dict(app.environment_canvas.get_global_rect())
	return snapshot


func current_talk_dock_snapshot() -> Dictionary:
	if app.talk_dock == null:
		return {"visible": false}
	app.talk_queue.refresh_talk_dock()
	var snapshot: Dictionary = app.talk_dock.current_snapshot()
	if snapshot.has("panel_rect") and typeof(snapshot.get("panel_rect")) == TYPE_RECT2:
		snapshot["panel_rect"] = app._rect_to_dict(snapshot.get("panel_rect"))
	if snapshot.has("portrait_rect") and typeof(snapshot.get("portrait_rect")) == TYPE_RECT2:
		snapshot["portrait_rect"] = app._rect_to_dict(snapshot.get("portrait_rect"))
	if snapshot.has("screen_rect") and typeof(snapshot.get("screen_rect")) == TYPE_RECT2:
		snapshot["screen_rect"] = app._rect_to_dict(snapshot.get("screen_rect"))
	if app.environment_canvas != null:
		snapshot["environment_rect"] = app._rect_to_dict(app.environment_canvas.get_global_rect())
	if app.game_surface_canvas != null:
		snapshot["game_surface_rect"] = app._rect_to_dict(app.game_surface_canvas.get_global_rect())
	return snapshot


func current_item_found_popup_snapshot() -> Dictionary:
	if app.item_found_popup == null:
		return {"visible": false}
	var snapshot: Dictionary = app.item_found_popup.current_snapshot()
	snapshot["replaces_talk_portrait"] = app.item_found_talk_dock_suspended
	if snapshot.has("panel_rect") and typeof(snapshot.get("panel_rect")) == TYPE_RECT2:
		snapshot["panel_rect"] = app._rect_to_dict(snapshot.get("panel_rect"))
	if snapshot.has("screen_rect") and typeof(snapshot.get("screen_rect")) == TYPE_RECT2:
		snapshot["screen_rect"] = app._rect_to_dict(snapshot.get("screen_rect"))
	return snapshot


func current_environment_result_feedback_snapshot() -> Dictionary:
	app.report_view.refresh_environment_result_feedback()
	var snapshot := app.report_view.environment_result_feedback_view()
	if app.environment_result_panel != null:
		snapshot["visible"] = app.environment_result_panel.visible
		if app.environment_result_panel.visible:
			snapshot["popup_rect"] = app._rect_to_dict(app.environment_result_panel.get_global_rect())
	if app.visual_panel_container != null:
		snapshot["panel_rect"] = app._rect_to_dict(app.visual_panel_container.get_global_rect())
	var surface_rect := app._active_play_surface_global_rect()
	if surface_rect.size != Vector2.ZERO:
		snapshot["surface_rect"] = app._rect_to_dict(surface_rect)
		snapshot["environment_rect"] = app._rect_to_dict(surface_rect)
	return snapshot


func current_run_inventory_snapshot() -> Dictionary:
	if app.RunInventoryViewModelScript == null:
		return {
			"available": false,
			"loading": app.run_ui_build_failure_reason.is_empty(),
			"visible": false,
			"mode": app.run_inventory_popup_mode,
			"items": [],
			"grid": true,
			"selected_item_id": app.selected_run_inventory_item_id,
			"selected_item_source": app.selected_run_inventory_item_source,
			"selected_item": {},
			"container_id": app.run_inventory_context_container_id,
			"containers": [],
			"selected_key": "",
			"active_container_key": "",
			"merchant_available": false,
			"shop_description": "",
		}
	var popup_model := app.inventory_ui.run_inventory_popup_model(app.run_inventory_popup_mode, app.run_inventory_context_container_id)
	var popup_items: Array = popup_model.get("items", []) if typeof(popup_model.get("items", [])) == TYPE_ARRAY else []
	var selected_item := app.inventory_ui.selected_inventory_popup_item(popup_items)
	var snapshot := {
		"available": true,
		"loading": false,
		"visible": app._run_inventory_popup_is_visible(),
		"mode": app.run_inventory_popup_mode,
		"items": popup_items,
		"grid": true,
		"selected_item_id": app.selected_run_inventory_item_id,
		"selected_item_source": app.selected_run_inventory_item_source,
		"selected_item": selected_item,
		"container_id": app.run_inventory_context_container_id,
		"containers": FoundationMain.JsonCoerceScript._copy_array(popup_model.get("containers", [])),
		"selected_key": str(popup_model.get("selected_key", "")),
		"active_container_key": str(popup_model.get("active_container_key", "")),
		"merchant_available": app._shopkeeper_available() if app.run_state != null else false,
		"shop_description": app._shop_description() if app.run_state != null else "",
	}
	if app._run_inventory_popup_is_visible():
		app.inventory_ui.position_run_inventory_popup()
		snapshot["anchor"] = "screen_center"
		snapshot["interaction_kind"] = app.inventory_ui.run_inventory_interaction_kind(app.run_inventory_popup_mode)
		if app.run_inventory_screen != null:
			var layout_rects: Dictionary = app.run_inventory_screen.layout_rects()
			snapshot["spatial"] = FoundationMain.JsonCoerceScript._copy_dict(layout_rects.get("spatial", {}))
			snapshot["popup_rect"] = app._rect_to_dict(app._rect_from_dict(layout_rects.get("popup_rect", Rect2())))
			snapshot["grid_rect"] = app._rect_to_dict(app._rect_from_dict(layout_rects.get("grid_rect", Rect2())))
			snapshot["detail_rect"] = app._rect_to_dict(app._rect_from_dict(layout_rects.get("detail_rect", Rect2())))
			snapshot["screen_rect"] = app._rect_to_dict(app._rect_from_dict(layout_rects.get("screen_rect", Rect2())))
		if app.environment_canvas != null:
			snapshot["environment_rect"] = app._rect_to_dict(app.environment_canvas.get_global_rect())
	return snapshot


func current_spatial_interaction_snapshot(include_objects: bool = true) -> Dictionary:
	if app.EnvironmentInteractionViewModelScript == null or app.EnvironmentInteractionControllerScript == null:
		return {
			"available": false,
			"loading": app.run_ui_build_failure_reason.is_empty(),
			"hover_target_id": app.hover_target_id,
			"focus_target_id": app.focus_target_id,
			"selected_object_id": app.selected_object_id,
			"camera_focus_rect": app._builtin_rect_to_dict(app.camera_focus_rect),
			"camera_focus_point": {"x": app.camera_focus_point.x, "y": app.camera_focus_point.y},
			"current_context_mode": app.current_context_mode,
			"selected_stake": app.selected_stake,
			"selected_action_id": app.selected_action_id,
			"objects": [],
			"grand_casino_staffing": {},
		}
	return {
		"available": true,
		"loading": false,
		"hover_target_id": app.hover_target_id,
		"focus_target_id": app.focus_target_id,
		"selected_object_id": app.selected_object_id,
		"camera_focus_rect": app._rect_to_dict(app.camera_focus_rect),
		"camera_focus_point": app._vector2_to_dict(app.camera_focus_point),
		"current_context_mode": app.current_context_mode,
		"selected_stake": app._current_selected_stake() if app.run_state != null else app.selected_stake,
		"selected_action_id": app.selected_action_id,
		"objects": app._interactable_object_view_list() if include_objects else [],
		"grand_casino_staffing": app.run_state.grand_casino_staffing_snapshot(app.run_state.current_environment) if include_objects and app.run_state != null else {},
	}
