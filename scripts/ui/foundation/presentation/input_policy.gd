extends RefCounted

var app: FoundationMain
var application_pause_owners: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func blocking_decision_popup_is_visible() -> bool:
	if not app._event_choice_popup_is_visible():
		return false
	return bool(app.pending_event_choice_popup_snapshot.get("blocking", true))


func modal_contract_blocks_player_input(answered_event_id := "") -> bool:
	var talking: bool = app.talk_dock != null and app.talk_dock.conversation_active
	if talking and not answered_event_id.is_empty() and app.talk_dock.entry.get("event_id") == answered_event_id:
		talking = false
	return talking or talk_dock_input_is_blocked() or world_map_overlay_is_visible()


func hud_details_is_visible() -> bool:
	return app.structured_hud != null and app.structured_hud.details_is_visible()


func simulation_progression_paused() -> bool:
	return not app._rourke_resolution.is_empty() or _simulation_paused_outside_rourke_resolution()


func _simulation_paused_outside_rourke_resolution() -> bool:
	if not app._event_response_transaction.is_empty():
		return true
	# Only Pal pauses the tutorial simulation.
	return not application_pause_owners.is_empty() \
		or (app.environment_test_menu != null and app.environment_test_menu.visible) \
		or _pal_tutorial_time_freeze_active() \
		or _overlay_blocks_room() or world_map_overlay_is_visible()


func set_application_pause_owner(owner: String, paused: bool) -> void:
	var clean_owner := owner.strip_edges()
	if clean_owner.is_empty():
		return
	var was_paused := not application_pause_owners.is_empty()
	if paused:
		application_pause_owners[clean_owner] = true
	else:
		application_pause_owners.erase(clean_owner)
	var is_paused := not application_pause_owners.is_empty()
	if app.game_surface_canvas != null and app.game_surface_canvas.has_method("handle_application_lifecycle") and was_paused != is_paused:
		app.game_surface_canvas.call("handle_application_lifecycle", not is_paused)
	sync_simulation_pause_owners()


func sync_simulation_pause_owners() -> void:
	var should_pause := simulation_progression_paused()
	var live_presentation := (_pal_tutorial_time_freeze_active() and application_pause_owners.is_empty()) \
		or (not app._rourke_resolution.is_empty() and not _simulation_paused_outside_rourke_resolution())
	var pause_timed_feedback := should_pause and not live_presentation
	var now_msec := Time.get_ticks_msec()
	if should_pause and app.environment_pause_started_msec <= 0:
		app.environment_pause_started_msec = now_msec
		if app.current_game != null and app.run_state != null and app.game_surface_canvas != null and app.current_game.has_method("release_cabinet_controls"):
			var released: Dictionary = app.current_game.call("release_cabinet_controls", app.run_state.current_environment, app._environment_simulation_time_msec())
			app.game_surface_canvas.apply_surface_state_patch(released)
	elif not should_pause and app.environment_pause_started_msec > 0:
		app.environment_paused_total_msec += maxi(0, now_msec - app.environment_pause_started_msec)
		app.environment_pause_started_msec = 0
	if app.environment_canvas != null:
		app.environment_canvas.set_environment_activity_paused(should_pause)
	if app.game_surface_canvas != null:
		app.game_surface_canvas.set_environment_activity_paused(should_pause, pause_timed_feedback)


func application_lifecycle_snapshot() -> Dictionary:
	return {
		"pause_owners": application_pause_owners.keys(),
		"application_paused": not application_pause_owners.is_empty(),
		"simulation_paused": simulation_progression_paused(),
		"environment_canvas_paused": bool(app.environment_canvas.get("environment_activity_paused")) if app.environment_canvas != null else true,
		"game_canvas_paused": bool(app.game_surface_canvas.get("environment_activity_paused")) if app.game_surface_canvas != null else true,
		"game_timed_feedback_paused": bool(app.game_surface_canvas.get("timed_feedback_paused")) if app.game_surface_canvas != null else true,
	}


func _pal_tutorial_time_freeze_active() -> bool:
	if app.run_state == null or not app.run_state.is_tutorial_run() or app.talk_dock == null:
		return false
	return app.talk_dock.conversation_active and app.coach_guidance.talk_entry_is_pal_tutorial_dialogue(app.talk_dock.entry)


func talk_dock_input_is_blocked() -> bool:
	return hud_details_is_visible() or _overlay_blocks_room()


func _overlay_blocks_room() -> bool:
	return app.travel_transition_active or app.travel_presentation_active \
		or app._event_choice_popup_is_visible() or meta_item_interaction_is_visible() \
		or app._run_inventory_popup_is_visible() or run_journal_popup_is_visible() \
		or app._run_menu_is_visible()


func route_topmost_modal_cancel() -> bool:
	if app._crt_practice_active() and app.current_screen == FoundationMain.SCREEN_CRT:
		app.practice.close_game_test_menu()
		return true
	if app._web_manual_save_pending:
		return true
	if hud_details_is_visible():
		app.structured_hud.close_details()
		return true
	if app._event_choice_popup_is_visible():
		if app.popup_choices.rourke_call_notice_visible():
			app.popup_choices.focus_first_event_choice()
			return true
		if bool(app.pending_event_choice_popup_snapshot.get("dismissible", false)):
			if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "interactable_event":
				app.events.dismiss_interactable_event_popup()
			else:
				app.popup_choices.hide_event_choice_popup()
		return true
	if app.settings_overlay != null and app.settings_overlay.visible:
		app.settings.close_settings_menu()
		return true
	if app.current_screen == FoundationMain.SCREEN_START and app.main_menu_background != null:
		if app.main_menu_background.close_pool_practice() or app.main_menu_background.close_room_focus():
			return true
	if meta_item_interaction_is_visible():
		app.meta_items.close_meta_item_interaction()
		return true
	if app._run_inventory_popup_is_visible():
		app.inventory_ui.close_run_inventory()
		return true
	if run_journal_popup_is_visible():
		app.close_run_journal()
		return true
	if world_map_overlay_is_visible():
		app.city_travel.close_world_map()
		return true
	if app._run_menu_is_visible():
		app.close_run_menu()
		return true
	if app.environment_canvas != null and app.environment_canvas.close_bar_pool():
		return true
	if app.ticket_desk != null and app.ticket_desk.sal_machine != null and app.ticket_desk.sal_machine.visible:
		app.ticket_desk.sal_machine.close_counter()
		return true
	if app.run_state != null and app.ticket_desk != null and app.ticket_desk.table_open():
		var offer := app.run_state.pending_talk_event("vince_swap_offer")
		if offer.is_empty():
			app.ticket_desk.step_back()
		elif app.talk_dock.visible and app.talk_dock.option.get("id", "") == "vince_swap_offer":
			app.ticket_desk.resolve_haggle(offer, "leave")
		else:
			return false
		return true
	if app.current_screen == FoundationMain.SCREEN_START and app.run_config_panel != null and app.run_config_panel.is_visible_in_tree():
		if app.content_group_panel != null and app.content_group_panel.visible:
			app.close_content_group_config()
			app.content_group_config_button.grab_focus()
		elif app.challenge_panel != null and app.challenge_panel.visible:
			app.close_challenge_selection()
			app.challenge_select_button.grab_focus()
		else:
			app.run_configuration.close_run_configuration()
		return true
	return false


func clear_input_guard_modal_state(keep_quoted_departure: bool = false) -> void:
	if app.structured_hud != null:
		app.structured_hud.close_details()
	app.popup_choices.hide_event_choice_popup()
	app.status_hud.hide_run_menu()
	app.city_travel.hide_world_map_overlay()
	app.meta_items.close_meta_item_interaction()
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	app._hide_travel_transition()
	if not keep_quoted_departure or not is_instance_valid(app.travel_cinematic_overlay) or not app.travel_cinematic_overlay.departure_pending():
		app.travel_transition.cancel_travel_presentation()


func blocking_modal_message() -> String:
	if hud_details_is_visible():
		return "Close run details before doing anything else."
	if app.travel_transition_active or app.travel_presentation_active:
		return "Travel is already in progress."
	if app._event_choice_popup_is_visible():
		return "Choose a response before doing anything else."
	if world_map_overlay_is_visible():
		return "Close the map before doing anything else."
	if meta_item_interaction_is_visible():
		return "Close the item view before doing anything else."
	if app._run_inventory_popup_is_visible():
		return "Close inventory before doing anything else."
	if run_journal_popup_is_visible():
		return "Close the journal before doing anything else."
	if app._run_menu_is_visible():
		return "Close the menu before doing anything else."
	return ""


func rourke_call_pending() -> bool:
	return app.run_state != null and bool(app.run_state.narrative_flags.get("the_house_calls_pending", false)) \
		and not bool(app.run_state.narrative_flags.get("grand_casino_showdown_active", false))


func maybe_present_rourke_call() -> bool:
	if not rourke_call_pending() or app.run_state.is_terminal() or not app.run_state.is_grand_casino_environment():
		return false
	if app.current_screen != FoundationMain.SCREEN_ENVIRONMENT and app.current_screen != FoundationMain.SCREEN_GAME and app.current_screen != FoundationMain.SCREEN_RESULT:
		return false
	if modal_contract_blocks_player_input() or simulation_progression_paused() \
			or (app.settings_overlay != null and app.settings_overlay.visible) \
			or app._player_continue_staged or app._player_map_travel_staged or app._player_map_travel_thread != null \
			or not app._pending_player_map_travel.is_empty() or not app._pending_cabinet_open.is_empty() \
			or app.event_choice_resolution_pending or app.game_exit_settle_active or app.presented_bankroll_hold_active \
			or not app.terminal_game_result_presentation.is_empty() or app.wager_gate.current_wager_activity_incomplete():
		return false
	var event_id := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	if app.event_choice_popup_overlay == null or app._eligible_event_option(event_id).is_empty():
		return false
	return app.events.activate_event_object(event_id)


func rourke_call_captures_room_input() -> bool:
	if app.popup_choices.rourke_call_notice_visible():
		app.popup_choices.focus_first_event_choice()
		return true
	return maybe_present_rourke_call()


func guard_player_input_route(force_closing_allowed: bool = false, coach_action_id: String = "ui:any", notify_coach: bool = true) -> bool:
	if not app._pending_cabinet_open.is_empty() or not app.terminal_game_result_presentation.is_empty():
		return true
	if not app._rourke_resolution.is_empty() and not app._rourke_resolution_dispatch_active:
		return true
	if not app._event_response_transaction.is_empty() and not app._event_response_dispatch_active:
		return true
	if rourke_call_captures_room_input():
		return true
	var admission: Array = app._with_presentation_reads(func() -> Array:
		var message := blocking_modal_message()
		return [message, message.is_empty() and not force_closing_allowed and app._closing_time_blocks_environment_actions()]
	)
	var message: String = admission[0]
	if message.is_empty():
		if bool(admission[1]):
			if not app.talk_queue.ensure_closing_time_departure_talk(true):
				app._show_message(closing_time_disabled_reason())
			return true
		if notify_coach:
			app.coach_guidance.record_tutorial_action_if_authored(coach_action_id)
			if app.coach_overlay != null:
				if app.coach_overlay.notify_action(coach_action_id):
					app.coach_guidance.consume_recorded_tutorial_action(coach_action_id)
		return false
	app._show_message(message)
	refresh_modal_contract_owner()
	return true


func guard_blocking_decision_or_transition() -> bool:
	if rourke_call_captures_room_input():
		return true
	if app.travel_transition_active or app.travel_presentation_active:
		app._show_message("Travel is already in progress.")
		refresh_modal_contract_owner()
		return true
	if app._event_choice_popup_is_visible():
		app._show_message("Choose a response before doing anything else.")
		refresh_modal_contract_owner()
		return true
	return false


func closing_time_state_matches_current_environment() -> bool:
	if app.run_state == null or app.run_state.current_environment.is_empty():
		return false
	var state := app.run_state.closing_time_status()
	if state.is_empty():
		return false
	var state_environment_id := str(state.get("environment_id", "")).strip_edges()
	var state_world_node_id := str(state.get("world_node_id", "")).strip_edges()
	var environment_id := str(app.run_state.current_environment.get("id", "")).strip_edges()
	var world_node_id := str(app.run_state.current_environment.get("world_node_id", app.run_state.current_environment.get("archetype_id", ""))).strip_edges()
	return (not state_environment_id.is_empty() and state_environment_id == environment_id) or (not state_world_node_id.is_empty() and state_world_node_id == world_node_id)


func closing_time_disabled_reason() -> String:
	if app.run_state == null:
		return "This venue is closed. Open the map."
	var state := app.run_state.closing_time_status()
	var message := str(state.get("message", "")).strip_edges()
	if message.is_empty():
		message = "%s is closed. Open the map." % str(app.run_state.current_environment.get("display_name", "This venue"))
	return message


func refresh_modal_contract_owner() -> void:
	if app.run_state != null and app.current_screen != FoundationMain.SCREEN_START:
		app._refresh_world_header()
		app.room_catalog.render_foundation_snapshots()
	if world_map_overlay_is_visible():
		app.city_travel.refresh_world_map_overlay()
	if app._run_inventory_popup_is_visible():
		app.inventory_ui.render_run_inventory_popup_contents()
	if meta_item_interaction_is_visible():
		app.meta_items.refresh_meta_item_interaction()
	if run_journal_popup_is_visible():
		app.inventory_ui.render_run_journal_contents()
	if app._run_menu_is_visible():
		app.status_hud.refresh_run_menu()


func event_choice_popup_allows_event_resolution(event_id: String) -> bool:
	if not app._event_choice_popup_is_visible():
		return true
	var popup_type := str(app.pending_event_choice_popup_snapshot.get("popup_type", ""))
	if not ["triggered_event", "unavoidable_event", "interactable_event"].has(popup_type):
		return false
	var popup_event_id := str(app.pending_event_choice_popup_snapshot.get("event_id", ""))
	return popup_event_id.is_empty() or popup_event_id == event_id


func run_journal_popup_is_visible() -> bool:
	return app.run_journal_overlay != null and app.run_journal_overlay.visible


func meta_item_interaction_is_visible() -> bool:
	return app.meta_item_interaction_screen != null and app.meta_item_interaction_screen.is_open()


func world_map_overlay_is_visible() -> bool:
	return app.world_map_overlay != null and app.world_map_overlay.visible


func current_overlay_state_snapshot(include_diagnostics: bool = true) -> Dictionary:
	var snapshot := {
		"screen": app.current_screen,
		"event_choice_popup_visible": app._event_choice_popup_is_visible(),
		"event_choice_popup_type": str(app.pending_event_choice_popup_snapshot.get("popup_type", "")),
		"talk_dock_visible": app.talk_dock != null and app.talk_dock.visible,
		"world_map_visible": world_map_overlay_is_visible(),
		"run_inventory_visible": app._run_inventory_popup_is_visible(),
		"run_inventory_mode": app.run_inventory_popup_mode,
		"run_journal_visible": run_journal_popup_is_visible(),
		"run_menu_visible": app._run_menu_is_visible(),
		"settings_visible": app.settings_overlay != null and app.settings_overlay.visible,
		"travel_transition_active": app.travel_transition_active,
		"travel_presentation_active": app.travel_presentation_active,
		"travel_transition_target_id": app.travel_transition_target_id,
	}
	if not include_diagnostics:
		return snapshot
	snapshot["event_choice_popup_blocking"] = blocking_decision_popup_is_visible()
	snapshot["meta_item_interaction_visible"] = meta_item_interaction_is_visible()
	var violations := _overlay_state_contract_violations(snapshot)
	snapshot["violations"] = violations
	snapshot["contract_valid"] = violations.is_empty()
	return snapshot


func _overlay_state_contract_violations(snapshot: Dictionary) -> Array:
	var violations: Array = []
	var event_visible := bool(snapshot.get("event_choice_popup_visible", false))
	var world_map_visible := bool(snapshot.get("world_map_visible", false))
	var inventory_visible := bool(snapshot.get("run_inventory_visible", false))
	var journal_visible := bool(snapshot.get("run_journal_visible", false))
	var settings_visible := bool(snapshot.get("settings_visible", false))
	var run_menu_visible := bool(snapshot.get("run_menu_visible", false))
	var travel_visible := bool(snapshot.get("travel_transition_active", false)) or bool(snapshot.get("travel_presentation_active", false))
	if travel_visible:
		for label in ["event_choice_popup_visible", "world_map_visible", "run_inventory_visible", "run_journal_visible", "run_menu_visible", "settings_visible"]:
			if bool(snapshot.get(label, false)):
				violations.append("travel_transition overlaps %s" % label)
	if event_visible:
		for label in ["talk_dock_visible", "world_map_visible", "run_inventory_visible", "run_journal_visible", "run_menu_visible", "settings_visible"]:
			if bool(snapshot.get(label, false)):
				violations.append("decision_popup overlaps %s" % label)
	if world_map_visible:
		for label in ["run_inventory_visible", "run_journal_visible", "run_menu_visible", "settings_visible"]:
			if bool(snapshot.get(label, false)):
				violations.append("world_map overlaps %s" % label)
	if inventory_visible and journal_visible:
		violations.append("inventory overlaps journal")
	if inventory_visible and settings_visible:
		violations.append("inventory overlaps settings")
	if journal_visible and settings_visible:
		violations.append("journal overlaps settings")
	if settings_visible and not run_menu_visible and app.current_screen != FoundationMain.SCREEN_START:
		violations.append("in-run settings opened without run menu")
	return violations
