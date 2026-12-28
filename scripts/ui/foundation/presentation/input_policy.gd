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
	return app.talk_dock.conversation_active and talk_entry_is_pal_tutorial_dialogue(app.talk_dock.entry)


func talk_entry_is_pal_tutorial_dialogue(entry: Dictionary) -> bool:
	if str(entry.get("dialogue_id", "")).strip_edges() == "tutorial_pal_guidance":
		return true
	var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	return str(speaker.get("character_id", "")).strip_edges() == "pal_tutorial_guide"


func tutorial_talk_suspended_by_modal() -> bool:
	return app._run_menu_is_visible() \
		or app.settings_overlay != null and app.settings_overlay.visible \
		or app._run_inventory_popup_is_visible()


func talk_dock_input_is_blocked() -> bool:
	return hud_details_is_visible() or _overlay_blocks_room()


func _overlay_blocks_room() -> bool:
	return app.travel_transition_active or app.travel_presentation_active \
		or app._event_choice_popup_is_visible() or meta_item_interaction_is_visible() \
		or app._run_inventory_popup_is_visible() or run_journal_popup_is_visible() \
		or app._run_menu_is_visible()


func routed_input_locked() -> bool:
	if app.table_commands.spin_pending or app.room_catalog.venue_refresh_active:
		return true
	if not app._pending_cabinet_open.is_empty() or not app.terminal_game_result_presentation.is_empty():
		return true
	if not app._rourke_resolution.is_empty() and not app._rourke_resolution_dispatch_active:
		return true
	if not app._event_response_transaction.is_empty() and not app._event_response_dispatch_active:
		return true
	return false


func blocking_decision_message() -> String:
	if app.travel_transition_active or app.travel_presentation_active:
		return "Travel is already in progress."
	if app._event_choice_popup_is_visible():
		return "Choose a response before doing anything else."
	return ""


func blocking_modal_message() -> String:
	if hud_details_is_visible():
		return "Close run details before doing anything else."
	var decision := blocking_decision_message()
	if not decision.is_empty():
		return decision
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


func can_present_rourke_call() -> bool:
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
	return app.event_choice_popup_overlay != null and not app._eligible_event_option(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID).is_empty()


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
