extends RefCounted

const ACTION_CATEGORY_EVENTS := "events"
const CLOSING_TIME_TALK_CHOICE_ID := "head_out"

var app: FoundationMain
var _event_response_generation := 0
signal membership_step


func _init(scene: FoundationMain) -> void:
	app = scene


func _result_presentation_message(result: Dictionary) -> String:
	var post_message := str(result.get("post_resolution_message", "")).strip_edges()
	if not post_message.is_empty():
		return post_message
	return str(result.get("message", ""))


func select_event_choice(event_id: String, choice_id: String, refresh_presentation: bool = true) -> bool:
	var visible_popup_choice := app._event_choice_popup_is_visible() and app.input_policy.event_choice_popup_allows_event_resolution(event_id)
	if not visible_popup_choice and app.scene_overlays.guard_player_input_route():
		return false
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty():
		app._show_message("Event is not available.")
		return false
	var choice := app._event_choice(event_option, choice_id)
	if choice.is_empty():
		app._show_message("Event choice is not available.")
		return false
	app.selected_event_id = event_id
	app.selected_event_choice_id = choice_id
	app.selected_event_label = str(event_option.get("display_name", event_id))
	app.selected_event_choice_label = str(choice.get("label", choice_id))
	app.selected_action_category = ACTION_CATEGORY_EVENTS
	app._set_current_screen(FoundationMain.SCREEN_EVENT)
	var event_object_id := "event:%s" % app.selected_event_id
	if not refresh_presentation and app.selected_object_id == event_object_id \
			and app.focus_target_id == event_object_id and app.current_context_mode == FoundationMain.CONTEXT_MODE_EVENT \
			and app.run_state != null and app.environment_canvas != null \
			and app.environment_canvas.selected_object_id == event_object_id \
			and not str(app.run_state.current_environment.get("id", "")).is_empty() \
			and str(app.environment_canvas.foundation_snapshot.get("id", "")) == str(app.run_state.current_environment.get("id", "")) \
			and str(app.environment_canvas.foundation_snapshot.get("current_layer_id", "")) == str(app.run_state.current_environment.get("current_layer_id", "")):
		app.room_catalog.acknowledge_interactable_object_focus(event_object_id)
	else:
		app.room_catalog.focus_interactable_object(event_object_id)
	app._show_message("Selected event choice: %s." % app.selected_event_choice_label)
	if refresh_presentation:
		app._refresh_after_environment_selection()
	return true


func activate_event_choice_action(event_id: String, choice_id: String) -> bool:
	if not app._event_response_transaction.is_empty():
		return false
	var caller_rollback := _begin_event_choice_action(event_id, choice_id)
	if caller_rollback.is_empty():
		return false
	return _finish_event_choice_action(caller_rollback, app.confirm_selected_event_choice(caller_rollback))


func _begin_event_choice_action(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> Dictionary:
	var caller_rollback := lifecycle_rollback if not lifecycle_rollback.is_empty() and lifecycle_rollback.get("run_state_ref") == app.run_state else app.ui_recovery.capture()
	app.ui_recovery.protect_coach_attention(caller_rollback)
	app.coach_guidance.record_tutorial_action_if_authored("event:%s" % event_id)
	if app.coach_overlay != null:
		var completed_lesson_id: String = app.coach_overlay.active_lesson_id()
		if app.coach_overlay.notify_action("event:%s" % event_id) and not completed_lesson_id.is_empty():
			app.coach_guidance.consume_recorded_tutorial_action("event:%s" % event_id)
			app.coach_guidance.advance_completed_tutorial_action_dialogue(completed_lesson_id)
	if not select_event_choice(event_id, choice_id, false):
		app.ui_recovery.restore(caller_rollback)
		return {}
	return caller_rollback


func _finish_event_choice_action(caller_rollback: Dictionary, event_result: Dictionary) -> bool:
	if not bool(event_result.get("ok", false)):
		app.ui_recovery.restore(caller_rollback)
		_present_event_resolution_failure(event_result)
		app.ui_recovery.refresh_after_rollback(caller_rollback)
		return false
	app.ui_recovery.commit_coach_attention(caller_rollback)
	return true


func _present_event_resolution_failure(result: Dictionary) -> void:
	var errors := FoundationMain.JsonCoerceScript._copy_array(result.get("errors", []))
	var message := str(result.get("message", errors[0] if not errors.is_empty() else "The event could not be resolved safely."))
	if bool(result.get("crew_offer_requote", false)):
		app.talk_queue.discard_delivery_quote()
		message += " Review the new route and confirm again."
	app._show_environment_action_acknowledgement(message)


func submit_triggered_choice(event_id: String, choice_id: String) -> void:
	if not OS.has_feature("web") or app.current_game == null or app.run_state == null or app.run_state.is_tutorial_run():
		resolve_event_choice(event_id, choice_id)
		return
	stage_table_choice(event_id, choice_id)


func stage_table_choice(event_id: String, choice_id: String) -> void:
	if app.event_choice_resolution_pending or not app.input_policy.event_choice_popup_allows_event_resolution(event_id) \
			or app.pending_event_choice_popup_snapshot.get("popup_type") != "triggered_event":
		return
	# Keep the table locked through model commit, its redraw and the exit drain.
	app.event_choice_resolution_pending = true
	_event_response_generation += 1
	app._event_response_transaction = {
		"step": -1, "generation": _event_response_generation, "event_id": event_id,
		"choice_id": choice_id, "triggered_table": true,
	}
	app.get_tree().process_frame.connect(Callable(app, "_advance_event_response_transaction").bind(true, _event_response_generation), CONNECT_ONE_SHOT)


func resolve_event_choice(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> Dictionary:
	if not app._event_response_transaction.is_empty():
		return {"ok": false, "errors": ["An event response is already completing."]}
	# Old recordings send three hold_steady replies after taking the chair.
	# Only translate them once the saved games are over. A reply must never
	# settle a live trick, or deal a second table on the following beat.
	if event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID and choice_id == "hold_steady" and app.run_state != null:
		var flags := app.run_state.narrative_flags
		if GrandCasinoShowdownModel.trick_index(flags) == GrandCasinoShowdownModel.ROUNDS:
			if app.run_state.grand_casino_duel_active():
				return {"ok": true, "duel_ready": true}
			choice_id = "finish_escort"
	var prepared := _prepare_event_choice_resolution(event_id, choice_id, lifecycle_rollback)
	if prepared.has("terminal_result"):
		return prepared["terminal_result"]
	return _complete_event_choice_resolution(prepared, _resolve_prepared_event_choice(prepared))


func _prepare_event_choice_resolution(event_id: String, choice_id: String, lifecycle_rollback: Dictionary) -> Dictionary:
	if app.travel_transition_active or app.travel_presentation_active:
		app.scene_overlays.show_blocking_message("Travel is already in progress.")
		return {"terminal_result": {"ok": false, "errors": ["Travel is already in progress."]}}
	if app._event_choice_popup_is_visible() and not app.input_policy.event_choice_popup_allows_event_resolution(event_id):
		app.scene_overlays.show_blocking_message("Finish the current prompt first.")
		return {"terminal_result": {"ok": false, "errors": ["Finish the current prompt first."]}}
	var talk_entry := app.conversations.pending_talk_event_entry(event_id)
	if not app._event_choice_popup_is_visible() and not talk_entry.is_empty() and not str(talk_entry.get("dialogue_id", "")).strip_edges().is_empty():
		app.conversations.resolve_dialogue_choice(talk_entry, choice_id)
		return {"terminal_result": {"ok": true, "delegated": true, "errors": []}}
	var resolving_talk := not app._event_choice_popup_is_visible() and not talk_entry.is_empty()
	if not app._event_choice_popup_is_visible() and not resolving_talk and app.scene_overlays.guard_player_input_route():
		return {"terminal_result": {"ok": false, "errors": ["Player input is currently blocked."]}}
	var tutorial_forced_choice := app._tutorial_forced_event_choice(event_id)
	if not tutorial_forced_choice.is_empty() and tutorial_forced_choice != choice_id:
		app._show_message("Your pal points you back to the highlighted choice.")
		return {"terminal_result": {"ok": false, "errors": ["The tutorial requires a different event choice."]}}
	var event_definition := app.library.event(event_id)
	if event_definition.is_empty():
		app._show_message("Event definition is missing.")
		return {"terminal_result": {"ok": false, "errors": ["Event definition is missing."]}}
	var event_module := app.talk_queue.crew_delivery_event_module(event_definition)
	var event_context := _pending_event_trigger_context(event_id)
	if resolving_talk:
		event_context = FoundationMain.JsonCoerceScript._copy_dict(talk_entry.get("context", {}))
	var event_environment := app.talk_queue.event_environment_for_context(event_context)
	if not event_module.can_trigger(app.run_state, event_environment, event_context):
		app._show_message("Event cannot trigger right now.")
		if resolving_talk and app.run_state != null and not app.conversations.event_is_person_conversation(event_id):
			app.run_state.complete_talk_event_resolution(event_id)
			app.talk_queue.refresh_talk_dock()
		return {"terminal_result": {"ok": false, "errors": ["Event cannot trigger right now."]}}
	var destination := {}
	var picking_table := bool(app.pending_event_choice_popup_snapshot.get("choosing_table", false))
	if event_id == "eye_in_the_sky" and app.current_game != null \
			and (choice_id == "change_table" or (picking_table and choice_id.begins_with("game:"))):
		# Revalidate before applying Heat or retiring the event. Direct callers
		# take the first alternative. A stale picker must never switch seats.
		var targets := app._table_change_targets()
		var requested := choice_id
		if choice_id == "change_table" and not targets.is_empty():
			requested = str(targets.keys()[0])
		if not targets.has(requested):
			if app.run_state.active_triggered_event.get("event_id") == event_id:
				app.talk_queue._show_triggered_event_popup(app.run_state.active_triggered_event)
			return {"terminal_result": {"ok": false, "errors": ["That game is unavailable."]}}
		destination = targets[requested]
		choice_id = "change_table"
	var popup_rect := app.talk_queue.talk_dock_panel_rect() if resolving_talk else app.popup_choices.popup_rect()
	var had_event_popup := bool(app.pending_event_choice_popup_snapshot.get("visible", false))
	var popup_type := str(app.pending_event_choice_popup_snapshot.get("popup_type", ""))
	var was_triggered_popup := popup_type == "triggered_event"
	var return_to_game_after_event := app.current_game != null
	var inventory_before := app.inventory_ui.run_inventory_id_set()
	var caller_owns_event_rollback := not lifecycle_rollback.is_empty()
	var event_rollback := lifecycle_rollback if caller_owns_event_rollback else app.ui_recovery.capture()
	return {
		"event_id": event_id, "choice_id": choice_id, "module": event_module,
		"table_destination": destination,
		"environment": event_environment, "context": event_context,
		"popup_rect": popup_rect, "had_event_popup": had_event_popup,
		"was_triggered_popup": was_triggered_popup, "return_to_game": return_to_game_after_event,
		"resolving_talk": resolving_talk, "inventory_before": inventory_before,
		"caller_owns_rollback": caller_owns_event_rollback, "rollback": event_rollback,
	}


func _resolve_prepared_event_choice(prepared: Dictionary) -> Dictionary:
	return prepared["module"].resolve(app.run_state, prepared["environment"], str(prepared["choice_id"]), true)


func _complete_event_choice_resolution(prepared: Dictionary, result: Dictionary) -> Dictionary:
	return _complete_choice_in_steps.call(prepared, result, Signal())


func _complete_choice_in_steps(prepared: Dictionary, result: Dictionary, step: Signal) -> Dictionary:
	var event_id: String = prepared["event_id"]
	var popup_rect: Rect2 = prepared["popup_rect"]
	var had_event_popup: bool = prepared["had_event_popup"]
	var was_triggered_popup: bool = prepared["was_triggered_popup"]
	var return_to_game_after_event: bool = prepared["return_to_game"]
	var resolving_talk: bool = prepared["resolving_talk"]
	var inventory_before: Dictionary = prepared["inventory_before"]
	var caller_owns_event_rollback: bool = prepared["caller_owns_rollback"]
	var event_rollback: Dictionary = prepared["rollback"]
	if not bool(result.get("ok", false)):
		if not caller_owns_event_rollback:
			app.ui_recovery.restore(event_rollback)
			_present_event_resolution_failure(result)
			app.ui_recovery.refresh_after_rollback(event_rollback)
		return result
	var result_deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var layer_discovery: Dictionary = result_deltas.get("environment_layer_discovery", {}) if typeof(result_deltas.get("environment_layer_discovery", {})) == TYPE_DICTIONARY else {}
	var discovered_layer_id := str(layer_discovery.get("layer_id", "")).strip_edges()
	var entered_layer := false
	var prepared_duel_surface: Dictionary = {}
	if bool(result.get("ok", false)) and bool(layer_discovery.get("enter", false)) and not discovered_layer_id.is_empty():
		var layer_entry := await app.generator.enter_layer_in_steps(app.run_state, discovered_layer_id, false, step)
		if not bool(layer_entry.get("ok", false)):
			if not caller_owns_event_rollback:
				app.ui_recovery.restore(event_rollback)
				app._show_message(str(layer_entry.get("message", "The event could not enter its destination room safely.")))
				app._refresh()
			return {"ok": false, "errors": [str(layer_entry.get("message", "The event could not enter its destination room safely."))]}
		entered_layer = true
	var duel_ready := bool(result.get("duel_ready", false))
	var takes_chair := event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID and str(result.get("choice_id", "")) == "face_rourke"
	var in_back_room := str(app.run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID
	if (duel_ready or takes_chair) and not in_back_room:
		var room_result := app.generator.enter_grand_casino_room_result(app.run_state, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
		if not bool(room_result.get("ok", false)):
			var room_errors := FoundationMain.JsonCoerceScript._copy_array(room_result.get("errors", []))
			var room_error := str(room_errors[0]) if not room_errors.is_empty() else "The back room could not be entered safely."
			if not caller_owns_event_rollback:
				app.ui_recovery.restore(event_rollback)
				app._show_message(room_error)
				app._refresh()
			return {"ok": false, "errors": [room_error]}
	if duel_ready:
		prepared_duel_surface = app.cabinet_entry.prepare_grand_casino_duel_surface()
		if prepared_duel_surface.is_empty():
			var surface_failure := {"ok": false, "errors": ["Rourke's Back Room table could not open."]}
			if not caller_owns_event_rollback:
				app.ui_recovery.restore(event_rollback)
				_present_event_resolution_failure(surface_failure)
				app.ui_recovery.refresh_after_rollback(event_rollback)
			return surface_failure
	if bool(result.get("ok", false)):
		if not was_triggered_popup or not return_to_game_after_event:
			app.last_game_result = {}
		app.last_item_result = {}
		app.immediate_environment_acknowledgement = ""
	var showdown_continues := (
		event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
		and app.run_state != null
		and bool(app.run_state.narrative_flags.get("grand_casino_showdown_active", false))
		and not app.run_state.is_terminal()
	)
	if entered_layer and not bool(result.get("duel_ready", false)) \
			and not showdown_continues and not return_to_game_after_event:
		app.room_catalog.queue_room_publication_check()
	app.inventory_ui.show_item_found_popups(result, inventory_before)
	var destination: Dictionary = prepared["table_destination"]
	if was_triggered_popup:
		app._animate_decision_exit(str(destination.get("id", prepared["choice_id"])))
	app.report_view.start_conclusion_animation(result, popup_rect)
	app.game_audio.play_result_environment_audio_cue(result)
	app.game_audio.play_result_drink_audio_cue(result)
	if was_triggered_popup and app.run_state != null:
		app.run_state.complete_triggered_event_resolution(event_id)
	if resolving_talk and app.run_state != null and bool(result.get("ok", false)):
		app.run_state.complete_talk_event_resolution(event_id)
	var resolved_event_deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var resolved_event_flags: Dictionary = resolved_event_deltas.get("flags_set", {}) if typeof(resolved_event_deltas.get("flags_set", {})) == TYPE_DICTIONARY else {}
	if app.run_state != null and app.run_state.is_tutorial_run() and bool(result.get("ok", false)) and bool(resolved_event_flags.get("brother_in_law_loan_used", false)):
		app.run_state.narrative_flags["tutorial_family_loan_dialogue_resolved"] = true
	var blackout_continues := was_triggered_popup and _continue_blackout_decision(result, prepared["context"])
	if not blackout_continues:
		if had_event_popup and app.run_state != null:
			app.run_state.event_cadence_note_modal_closed()
		if not showdown_continues or duel_ready:
			app.popup_choices.hide_event_choice_popup()
	app._clear_selected_event_choice()
	# Normal entry checkpoints the old game, binds the new fixture and clears
	# prior feedback. Publish the event receipt and save after that handoff.
	if not destination.is_empty() and not app.run_state.is_terminal():
		if not app.cabinet_entry.enter_game_after_input_guard(destination["game_id"], destination["state_key"], destination["id"]):
			app.ui_recovery.restore(event_rollback)
			if was_triggered_popup:
				app.talk_queue._show_triggered_event_popup(app.run_state.active_triggered_event)
			app.ui_recovery.refresh_after_rollback(event_rollback)
			return {"ok": false, "errors": ["That game could not be opened."]}
		result["table_destination_id"] = destination["id"]
		result["table_destination_label"] = destination["label"]
	var leave_game := event_id == "lights_out_move" and str(result.get("choice_id", "")) == "slip_away" \
		and can_leave_event_seat() and not app.run_state.is_terminal()
	if leave_game:
		app.cabinet_entry.complete_back_to_environment()
	app.last_hook_result = result.duplicate(true)
	if not showdown_continues or duel_ready:
		app._show_message(_result_presentation_message(result))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	app.talk_queue.refresh_talk_dock()
	if blackout_continues:
		app._refresh()
		return result
	if was_triggered_popup:
		app._show_event_receipt(result)
	if bool(result.get("duel_ready", false)):
		app.cabinet_entry.enter_prepared_grand_casino_duel_surface(prepared_duel_surface)
		return result
	if showdown_continues:
		app._set_current_screen(FoundationMain.SCREEN_EVENT)
		app._refresh()
		if not show_interactable_event_popup(event_id):
			app._show_message("Rourke's next showdown beat could not open.")
		return result
	if return_to_game_after_event and app.current_game != null and not app.run_state.is_terminal() and not entered_layer:
		app._set_current_screen(FoundationMain.SCREEN_GAME)
	if bool(result.get("delivery_started", false)):
		app.inventory_ui.hide_run_inventory_popup()
		app.inventory_ui.hide_run_journal_popup()
		app._set_current_screen(FoundationMain.SCREEN_GAME if app.current_game != null and not app.run_state.is_terminal() and not entered_layer else FoundationMain.SCREEN_ENVIRONMENT)
		app._refresh()
		return result
	var forced_travel_just_armed := int(resolved_event_flags.get("health_inspector_closing_actions", 0)) > 0
	if bool(result.get("ok", false)) and app._apply_post_action_environment_interrupt("event", forced_travel_just_armed):
		app._refresh()
		return result
	if resolving_talk or leave_game or not destination.is_empty():
		app._refresh()
		return result
	app.inventory_ui.hide_run_inventory_popup()
	app.inventory_ui.hide_run_journal_popup()
	if return_to_game_after_event and app.current_game != null and app.run_state != null and not app.run_state.is_terminal() and not entered_layer:
		app._set_current_screen(FoundationMain.SCREEN_GAME)
	else:
		app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._refresh()
	return result


func can_leave_event_seat() -> bool:
	return app.current_game != null and not app.game_exit_settle_active \
		and not app.run_state.grand_casino_duel_active(app.run_state.current_environment) \
		and not app.current_game.requires_chunked_exit_settle(app.run_state, app.run_state.current_environment) \
		and not app.wager_gate.current_wager_activity_incomplete()


func _continue_blackout_decision(result: Dictionary, context: Dictionary) -> bool:
	# Keep the overlay and save the next active choice before any other
	# event can take the turn. A Continue must never replay the chip credit.
	var next_id := ""
	if result.get("event_id") == "lights_out" and result.get("choice_id") == "move":
		next_id = "lights_out_move"
	elif result.get("event_id") == "lights_out_move" and result.get("choice_id") == "pocket_chips":
		next_id = "lights_out_return"
	if next_id.is_empty() or app.run_state.is_terminal():
		return false
	var entry := app.run_state.begin_triggered_event_resolution({
		"event_id": next_id, "source": "event_chain", "context": context,
		"environment_id": app.run_state.current_environment.get("id", ""),
		"environment_turns": app.run_state.current_environment.get("turns", 0),
	})
	return app.talk_queue._show_triggered_event_popup(entry)


func on_talk_dock_choice_requested(event_id: String, choice_id: String) -> void:
	if app.run_state == null or app.talk_dock == null or str(app.talk_dock.entry.get("event_id", "")) != event_id:
		return
	if event_id == FoundationMain.PAR_READING_EVENT_ID:
		app._par_reading.clear()
		app.talk_queue.refresh_talk_dock()
		return
	if choice_id == app.TalkDockScript.NEUTRAL_CLOSE_CHOICE_ID \
			or event_id == "chain06_cass_first_contact" and choice_id == "keep_counting":
		close_talk_without_effect(event_id)
		return
	if event_id == FoundationMain.CLOSING_TIME_TALK_EVENT_ID:
		_acknowledge_closing_time_talk(choice_id)
		return
	var lender_entry := app.conversations.pending_talk_event_entry(event_id)
	if lender_entry.get("context",{}).get("type") == "ticket_haggle":
		app.ticket_desk.resolve_haggle(lender_entry,choice_id)
		return
	if app.conversations.is_lender_conversation_entry(lender_entry):
		app.conversations.resolve_lender_conversation_choice(lender_entry, choice_id)
		return
	var authored_choice := app._event_choice(app._eligible_event_option(event_id), choice_id)
	if not authored_choice.is_empty() and bool(authored_choice.get("enabled", true)) and bool(authored_choice.get("dismissal", false)):
		close_talk_without_effect(event_id)
		return
	if app.talk_queue.talk_choice_is_ignore(choice_id) and not _is_authored_talk_choice(event_id, choice_id) and app.talk_queue.ignore_talk_event(event_id, "choice"):
		app._refresh()
		return
	resolve_event_choice(event_id, choice_id)


func _is_authored_talk_choice(event_id: String, choice_id: String) -> bool:
	if app.library == null:
		return false
	var entry := app.run_state.pending_talk_event(event_id) if app.run_state != null else {}
	if str(entry.get("type", "")) == "dialogue":
		var dialogue := app.library.dialogue(str(entry.get("dialogue_id", "")))
		var node := app.conversations.dialogue_node(dialogue, str(entry.get("current_node", dialogue.get("start", ""))))
		return not app.conversations.dialogue_choice_definition(node, choice_id).is_empty()
	var payload: Variant = app.library.event(event_id).get("payload")
	return payload is Dictionary and not app.conversations.dialogue_choice_definition(payload, choice_id).is_empty()


func close_talk_without_effect(event_id: String) -> bool:
	if app.run_state == null or not app._event_response_transaction.is_empty() or app.talk_dock == null \
			or str(app.talk_dock.entry.get("event_id", "")) != event_id:
		return false
	if not app.run_state.dismiss_talk_event_without_effect(event_id):
		return false
	app._clear_selected_event_choice()
	app._show_environment_action_acknowledgement("Conversation closed. No effect.")
	app.autosaves.queue_save("Conversation closed.", 1)
	app.talk_queue.refresh_talk_dock()
	app._refresh()
	return true


func apply_closing_time_action_boundary(_source: String) -> bool:
	if app.run_state == null or app.library == null or app.run_state.current_environment.is_empty():
		return false
	if app.practice.keeps_no_hours():
		return false
	var current_archetype: Dictionary = app.FoundationTravelViewModelScript.current_environment_archetype(app)
	var open_status := app._environment_open_status(current_archetype)
	var closing_matches_current := app.input_policy.closing_time_state_matches_current_environment()
	if bool(open_status.get("open", true)):
		if closing_matches_current:
			app.run_state.clear_closing_time_state()
		return false
	if app.wager_gate.current_wager_activity_incomplete():
		if not app.run_state.closing_time_active() or not closing_matches_current:
			var deferred := app.run_state.begin_closing_time(app.run_state.current_environment, app.run_state.game_minute_of_day())
			app.run_state.log_story({
				"type": "closing_time",
				"environment_id": str(app.run_state.current_environment.get("id", "")),
				"environment_archetype_id": str(app.run_state.current_environment.get("archetype_id", "")),
				"game_clock_minutes": app.run_state.game_clock_minutes,
				"message": str(deferred.get("message", "The venue is closing.")),
			})
			app._show_message("Closing time. Finish the wager already in progress.")
		app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
		return false
	if app.run_state.closing_time_forced_travel_required() and closing_matches_current:
		app.talk_queue.ensure_closing_time_departure_talk()
		return true
	if app.run_state.closing_time_active() and closing_matches_current:
		var spent := app.run_state.spend_closing_time_grace_action()
		app._show_message(str(spent.get("message", app.input_policy.closing_time_disabled_reason())))
		if app.run_state.closing_time_forced_travel_required():
			app.talk_queue.ensure_closing_time_departure_talk()
			return true
		app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
		return false
	var started := app.run_state.begin_closing_time(app.run_state.current_environment, app.run_state.game_minute_of_day())
	app.run_state.log_story({
		"type": "closing_time",
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(app.run_state.current_environment.get("archetype_id", "")),
		"game_clock_minutes": app.run_state.game_clock_minutes,
		"message": str(started.get("message", "The venue is closing.")),
	})
	app._show_message(str(started.get("message", "The venue is closing.")))
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	return false


func apply_closing_time_clock_boundary() -> bool:
	if app.run_state == null or app.library == null or app.run_state.current_environment.is_empty():
		return false
	if app.practice.keeps_no_hours():
		return false
	var open_status := app._environment_open_status(app.FoundationTravelViewModelScript.current_environment_archetype(app))
	var closing_matches_current := app.input_policy.closing_time_state_matches_current_environment()
	if bool(open_status.get("open", true)):
		if closing_matches_current:
			app.run_state.clear_closing_time_state()
			app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
			app.autosaves.save_run("Reopening time autosaved.")
			return true
		return false
	if app.run_state.closing_time_active() and closing_matches_current:
		return false
	var started := app.run_state.begin_closing_time(app.run_state.current_environment, app.run_state.game_minute_of_day())
	app.run_state.log_story({
		"type": "closing_time",
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(app.run_state.current_environment.get("archetype_id", "")),
		"game_clock_minutes": app.run_state.game_clock_minutes,
		"message": str(started.get("message", "The venue is closing.")),
	})
	if app.wager_gate.current_wager_activity_incomplete():
		app._show_message("Closing time. Finish the wager already in progress.")
	else:
		app._show_message(str(started.get("message", "The venue is closing.")))
	app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	app.autosaves.save_run("Closing time autosaved.")
	return true


func _acknowledge_closing_time_talk(choice_id: String) -> void:
	if choice_id != CLOSING_TIME_TALK_CHOICE_ID or app.run_state == null:
		app._show_message("Choose how to respond.")
		return
	if app.run_state.pending_talk_event(FoundationMain.CLOSING_TIME_TALK_EVENT_ID).is_empty():
		return
	if app._closing_time_blocks_environment_actions() \
			and str(app.run_state.current_environment.get("archetype_id", "")) == "delta_queen" \
			and str(app.run_state.current_environment.get("travel_lock_source", "")).is_empty():
		var docking_actions := app.run_state.current_travel_lock_remaining()
		if docking_actions > 0 and not app._advance_environment_turns_checked(docking_actions):
			return
	app.run_state.complete_talk_event_resolution(FoundationMain.CLOSING_TIME_TALK_EVENT_ID)
	app.talk_queue.refresh_talk_dock()
	app._show_message(app.input_policy.closing_time_disabled_reason())
	app.autosaves.save_run("Autosaved.")
	app.call_deferred("open_world_map", true)


func advance_talk_event_action_boundary(_source: String) -> bool:
	if app.run_state == null:
		return false
	var focused_event_expires := app.run_state.focused_talk_event_expires()
	var expired := app.run_state.advance_focused_talk_event_actions(1)
	if expired.is_empty():
		if not focused_event_expires:
			return false
		app.talk_queue.refresh_talk_dock()
		return false
	var timing: Dictionary = expired.get("timing", {}) if typeof(expired.get("timing", {})) == TYPE_DICTIONARY else {}
	var timeout_choice_id := str(timing.get("timeout_choice_id", "")).strip_edges()
	var event_id := str(expired.get("event_id", "")).strip_edges()
	if timeout_choice_id.is_empty() or event_id.is_empty():
		app.talk_queue.refresh_talk_dock()
		return false
	app.talk_queue.ignore_talk_event(event_id, "timeout")
	return true


func enqueue_talk_events_for_action_boundary(source: String) -> bool:
	if app.run_state == null or app.library == null:
		return false
	if app.run_state.is_tutorial_run():
		return false
	var enqueued := false
	if app.talk_queue.enqueue_heat_threshold_talk_events(source):
		enqueued = true
	if app.talk_queue.enqueue_table_approach_talk_events(source):
		enqueued = true
	return enqueued


func inspector_exit_route() -> Dictionary:
	for choice: Dictionary in app._travel_choice_view_list():
		if bool(choice.get("enabled", false)):
			return choice
	return {}


func apply_forced_environment_travel(_source: String) -> Dictionary:
	if app.run_state == null:
		return {"ok": false, "applied": false, "errors": ["Forced travel requires an active run."]}
	if not app.run_state.reconcile_health_inspector_venue_scope():
		return {"ok": true, "applied": false, "errors": []}
	var closing_actions := int(app.run_state.narrative_flags.get("health_inspector_closing_actions", 0))
	# Finish the paid hand before the inspector closes the venue.
	if closing_actions <= 0 or app.wager_gate.current_wager_activity_incomplete():
		return {"ok": true, "applied": false, "errors": []}
	var rollback := app.ui_recovery.capture()
	closing_actions -= 1
	app.run_state.narrative_flags["health_inspector_closing_actions"] = closing_actions
	if closing_actions > 0:
		return {"ok": true, "applied": false, "errors": []}
	var choice := inspector_exit_route()
	if choice.is_empty():
		app.run_state.narrative_flags["health_inspector_closing_actions"] = 1
		return {"ok": true, "applied": false, "errors": []}
	app.run_state.narrative_flags["health_inspector_forced_travel"] = true
	app._show_message("The Health Inspector shuts the room down. You have to move.")
	var travel_result := app.travel_arrival.travel_to_with_lifecycle_snapshot(str(choice.get("id", "")), str(choice.get("label", choice.get("id", ""))), choice, true, rollback)
	if not bool(travel_result.get("ok", false)):
		var travel_errors := FoundationMain.JsonCoerceScript._copy_array(travel_result.get("errors", []))
		var travel_error := str(travel_errors[0]) if not travel_errors.is_empty() else "Forced travel could not be completed safely."
		app._show_message(travel_error)
		return {"ok": false, "applied": false, "errors": [travel_error]}
	return {"ok": true, "applied": true, "errors": []}


func _pending_event_trigger_context(event_id: String) -> Dictionary:
	var popup_type := str(app.pending_event_choice_popup_snapshot.get("popup_type", ""))
	if ["triggered_event", "unavoidable_event"].has(popup_type) and str(app.pending_event_choice_popup_snapshot.get("event_id", "")) == event_id:
		var context: Dictionary = app.pending_event_choice_popup_snapshot.get("trigger_context", {}) if typeof(app.pending_event_choice_popup_snapshot.get("trigger_context", {})) == TYPE_DICTIONARY else {}
		return context.duplicate(true)
	var talk_entry := app.conversations.pending_talk_event_entry(event_id)
	if not talk_entry.is_empty():
		return FoundationMain.JsonCoerceScript._copy_dict(talk_entry.get("context", {}))
	return {}


func activate_event_response_action(action_object_id: String, lifecycle_rollback: Dictionary = {}, rourke_score: int = 0) -> bool:
	if app.event_choice_resolution_pending:
		return false
	var payload := action_object_id.trim_prefix("event_response:")
	var separator := payload.find(":")
	if separator <= 0 or separator >= payload.length() - 1:
		app._show_message("Event choice is not available.")
		app._refresh()
		return false
	var event_id := payload.substr(0, separator)
	var choice_id := payload.substr(separator + 1)
	var event_option := app._eligible_event_option(event_id)
	var live_choice := app._event_choice(event_option, choice_id)
	if bool(live_choice.get("dismissal", false)):
		if app._event_choice_popup_is_visible():
			if not app.input_policy.event_choice_popup_allows_event_resolution(event_id) \
					or str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) != "interactable_event":
				return false
			dismiss_interactable_event_popup()
			return true
		if app.selected_object_id != "event:%s" % event_id:
			return false
		_dismiss_interactable_event_selection()
		return true
	if app.conversations.event_is_person_conversation(event_id, true):
		return app.conversations.start_person_event_conversation(event_id)
	app.event_choice_resolution_pending = true
	if _can_stage_room_event_response(event_id):
		_event_response_generation += 1
		app._event_response_transaction = {"step": 0, "generation": _event_response_generation, "event_id": event_id, "choice_id": choice_id, "caller_rollback": lifecycle_rollback}
		if event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID:
			app._event_response_transaction["rourke_score"] = rourke_score
		app.call_deferred("_advance_event_response_transaction", true, _event_response_generation)
	else:
		app.call_deferred("_finish_deferred_event_response_action", event_id, choice_id, lifecycle_rollback)
	return true


func finish_deferred_event_response_action(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> void:
	if _can_stage_room_event_response(event_id):
		_event_response_generation += 1
		app._event_response_transaction = {"step": 0, "generation": _event_response_generation, "event_id": event_id, "choice_id": choice_id, "caller_rollback": lifecycle_rollback}
		advance_event_response_transaction()
		return
	activate_event_choice_action(event_id, choice_id)
	app.event_choice_resolution_pending = false


func _can_stage_room_event_response(event_id: String) -> bool:
	if event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID and app.popup_choices.escort_visible():
		return app.input_policy.event_choice_popup_allows_event_resolution(event_id)
	if app.run_state == null or app.run_state.is_tutorial_run() or app.current_game != null \
			or (app.talk_dock != null and app.talk_dock.conversation_active):
		return false
	if app._event_choice_popup_is_visible():
		return app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_EVENT, FoundationMain.SCREEN_RESULT] \
			and app.input_policy.event_choice_popup_allows_event_resolution(event_id) \
			and str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "interactable_event"
	return app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] \
		and app.current_context_mode == FoundationMain.CONTEXT_MODE_EVENT \
		and app.selected_object_id == "event:%s" % event_id


func _resolve_table_response(transaction: Dictionary, module: EventModule, prepared: Dictionary) -> void:
	transaction["step"] = 2
	transaction["finishing"] = true
	transaction["result"] = await module.resolve_table_response_in_steps(
		app.run_state, prepared["environment"], str(prepared["choice_id"]), membership_step)
	transaction["step"] = 3


func _finish_side_door(transaction: Dictionary) -> void:
	transaction["entering"] = true
	transaction["completed_result"] = await _complete_choice_in_steps(transaction["prepared"], transaction["result"], membership_step)


func _drain_response_step(transaction: Dictionary, schedule_next: bool) -> void:
	var current: int = transaction["step"]
	var started := Time.get_ticks_usec()
	while transaction["step"] == current and not membership_step.get_connections().is_empty():
		membership_step.emit()
		if schedule_next and Time.get_ticks_usec() - started >= 5000:
			break


func _redraw_table_in_steps(transaction: Dictionary) -> void:
	transaction["drawing"] = true
	var keep := app.room_catalog.room_view_is_current()
	if not keep:
		await membership_step
		if await app.room_catalog.prepare_sources_in_steps({}, membership_step):
			await membership_step
			if await app.room_catalog.prepare_games_in_steps(membership_step):
				await membership_step
				await app.room_catalog.publish_catalog_in_steps(membership_step)
	await membership_step
	app._render_prepared_environment_header()
	await membership_step
	app._render_prepared_environment_details()
	var snapshot := {}
	if not keep and app.current_game.uses_room_focus():
		await membership_step
		snapshot = app._with_presentation_reads(app._environment_view_snapshot)
	await membership_step
	var table := app._game_view_snapshot(true)
	await membership_step
	app.room_catalog.render_foundation_snapshots(snapshot, table, keep)
	await membership_step
	app._render_prepared_environment_overlays()
	app._finish_run_refresh_controls()
	transaction["step"] = 5


func advance_event_response_transaction(schedule_next: bool = true, expected_generation: int = -1) -> void:
	if app._event_response_transaction.is_empty():
		return
	if expected_generation >= 0 and expected_generation != int(app._event_response_transaction.get("generation", -1)):
		return
	var transaction := app._event_response_transaction
	# A normal frame lets the shot finish. Draining on exit still commits immediately.
	var playing: bool = transaction.has("rourke_score") and app.popup_choices.escort_visible() and app.popup_choices.escort.playing_outcome()
	if schedule_next and (playing or int(transaction.get("last_step_frame", -1)) == Engine.get_process_frames()):
		app.get_tree().process_frame.connect(Callable(app, "_advance_event_response_transaction").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)
		return
	transaction["last_step_frame"] = Engine.get_process_frames()
	app._event_response_dispatch_active = true
	match int(transaction["step"]):
		-1:
			# Capture the table and room together before evaluating the choice.
			transaction["rollback"] = app.ui_recovery.capture()
			transaction["step"] = 0
		0:
			var rollback: Dictionary = transaction["rollback"] if transaction.get("triggered_table", false) else _begin_event_choice_action(str(transaction["event_id"]), str(transaction["choice_id"]), transaction.get("caller_rollback", {}))
			if rollback.is_empty():
				_end_event_response_transaction()
				return
			transaction["rollback"] = rollback
			var prepared := _prepare_event_choice_resolution(str(transaction["event_id"]), str(transaction["choice_id"]), rollback)
			if prepared.has("terminal_result"):
				_finish_event_choice_action(rollback, prepared["terminal_result"])
				_end_event_response_transaction()
				return
			if transaction.has("rourke_score"):
				var showdown: EventModule = prepared["module"]
				showdown.rourke_score = int(transaction["rourke_score"])
			transaction["prepared"] = prepared
			transaction["step"] = 1
		1:
			var prepared: Dictionary = transaction["prepared"]
			var module: EventModule = prepared["module"]
			if module.can_resolve_ordinary_atomically(app.run_state, str(prepared["choice_id"])):
				transaction["result"] = module.resolve(app.run_state, prepared["environment"], str(prepared["choice_id"]), true)
				transaction["atomic_model"] = true
				transaction["step"] = 3
			elif schedule_next and transaction.get("triggered_table", false):
				_resolve_table_response(transaction, module, prepared)
			else:
				var resolution: Dictionary = module.begin_owned_resolution(app.run_state, prepared["environment"], str(prepared["choice_id"]))
				if bool(resolution["complete"]):
					transaction["result"] = resolution["result"]
					transaction["step"] = 3
				else:
					transaction["step"] = 2
		2:
			if not transaction.has("finishing"):
				var module: EventModule = transaction["prepared"]["module"]
				transaction["result"] = module.finish_owned_resolution.call(Signal())
				transaction["step"] = 3
			else:
				# Quitting mid-response drains the same application rather than
				# applying the choice again or saving a partially updated room.
				_drain_response_step(transaction, schedule_next)
		3:
			# Use the response's input lock and exit drain for a cold basement.
			if transaction.has("entering"):
				_drain_response_step(transaction, schedule_next)
			elif schedule_next and OS.has_feature("web") and OS.has_feature("nothreads") and transaction["event_id"] == "side_door":
				_finish_side_door(transaction)
			else:
				transaction["completed_result"] = _complete_event_choice_resolution(transaction["prepared"], transaction["result"])
			if transaction.has("completed_result"):
				var result: Dictionary = transaction["completed_result"]
				if not bool(result.get("ok", false)):
					_finish_event_choice_action(transaction["rollback"], result)
					_end_event_response_transaction()
					if bool(transaction.get("refresh_requested", false)): app._finish_foundation_refresh()
					return
				transaction["step"] = 4
		4:
			if transaction.has("drawing"):
				_drain_response_step(transaction, schedule_next)
			elif schedule_next and transaction.get("triggered_table", false) and transaction.get("refresh_requested", false) \
					and app.current_screen == FoundationMain.SCREEN_GAME and app._is_game_focus_mode() \
					and app.run_state != null and not app.run_state.is_terminal():
				_redraw_table_in_steps(transaction)
			elif bool(transaction.get("refresh_requested", false)) and app.run_state != null and app.current_screen != FoundationMain.SCREEN_START:
				var reuse := bool(transaction.get("triggered_table", false)) and app.current_screen == FoundationMain.SCREEN_GAME \
					and app._is_game_focus_mode() and app.room_catalog.room_view_is_current()
				if not reuse:
					app._prepare_room_presentation_at_boundary()
				transaction["room_prepared"] = true
				transaction["keep_room_view"] = reuse
			if not transaction.has("drawing"):
				transaction["step"] = 5
		5:
			if not transaction.has("drawing") and bool(transaction.get("refresh_requested", false)):
				app._finish_foundation_refresh(bool(transaction.get("room_prepared", false)), bool(transaction.get("keep_room_view", false)))
			_finish_event_choice_action(transaction["rollback"], transaction["completed_result"])
			transaction["step"] = 6
		6:
			_end_event_response_transaction()
			return
	app._event_response_dispatch_active = false
	if schedule_next:
		app.get_tree().process_frame.connect(Callable(app, "_advance_event_response_transaction").bind(true, int(transaction.get("generation", -1))), CONNECT_ONE_SHOT)


func _end_event_response_transaction() -> void:
	app._event_response_transaction = {}
	app._event_response_dispatch_active = false
	app.event_choice_resolution_pending = false
	app.input_policy.sync_simulation_pause_owners()
	app.inventory_ui.request_crystal_ball_refresh()


func drain_event_response_before_exit() -> void:
	for _step in range(8):
		if app._event_response_transaction.is_empty():
			return
		advance_event_response_transaction(false)


func activate_event_object(event_id: String) -> bool:
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty():
		app._show_message("Nothing is happening here right now.")
		app._refresh()
		return false
	if app.conversations.event_is_person_conversation(event_id, true):
		return app.conversations.start_person_event_conversation(event_id)
	var choices: Array = event_option.get("choices", [])
	if choices.is_empty():
		app._show_message("Choose a response.")
		app._refresh()
		return false
	app.selected_event_id = event_id
	app.selected_event_choice_id = ""
	app.selected_event_label = str(event_option.get("display_name", event_id))
	app.selected_event_choice_label = ""
	app.selected_action_category = ACTION_CATEGORY_EVENTS
	app._set_current_screen(FoundationMain.SCREEN_EVENT)
	if not show_interactable_event_popup(event_id):
		app._show_message("Choose a response for %s in the event panel." % app.selected_event_label)
	app._refresh()
	return true


func show_interactable_event_popup(event_id: String, confirm_walk_choice: String = "") -> bool:
	var event_option := app._eligible_event_option(event_id)
	if event_option.is_empty() or app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return false
	if event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID:
		return app.popup_choices.show_escort(event_option, confirm_walk_choice)
	var title := str(event_option.get("display_name", event_id))
	var choices: Array = FoundationMain.JsonCoerceScript._copy_array(event_option.get("choices", []))
	var summary := str(event_option.get("summary", "Something is available here."))
	app.popup_choices.begin(title, summary, {
		"visible": true,
		"blocking": false,
		"popup_type": "interactable_event",
		"interaction_kind": "event",
		"dismissible": true,
		"event_id": event_id,
		"trigger_context": {},
		"summary": summary,
		"choices": choices,
	})
	var has_explicit_dismissal := false
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		has_explicit_dismissal = has_explicit_dismissal or bool(choice.get("dismissal", false))
		var choice_callback := dismiss_interactable_event_popup if bool(choice.get("dismissal", false)) else activate_event_response_action.bind("event_response:%s:%s" % [event_id, str(choice.get("id", ""))])
		var choice_button := app.popup_choices.add_card(
			str(choice.get("label", choice.get("id", ""))),
			app.popup_choices.event_choice_action_detail(choice) if event_id == "crew_planning_table" else str(choice.get("text", "")),
			choice_callback,
			false,
			[],
			event_id,
			str(choice.get("id", "")),
			event_id == "crew_planning_table"
		)
		if event_id == "crew_planning_table" and choice_button != null and choice_button.has_meta("choice_id"):
			choice_button.disabled = bool(choice.get("disabled", false)) or not bool(choice.get("enabled", true))
	if not has_explicit_dismissal:
		app.popup_choices.add_card(
			"Leave It",
			"Walk away without changing the run.",
			dismiss_interactable_event_popup,
			false,
			[],
			event_id,
			"dismiss"
		)
	app.popup_choices.present_event_choice_popup()
	return true


func dismiss_interactable_event_popup() -> void:
	if app.popup_choices.escort_visible():
		app.popup_choices.focus_first_event_choice()
		return
	if str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) != "interactable_event":
		return
	app.popup_choices.hide_event_choice_popup()
	_dismiss_interactable_event_selection()


func _dismiss_interactable_event_selection() -> void:
	app._clear_selected_event_choice()
	app._set_current_screen(FoundationMain.SCREEN_GAME if app.current_game != null else FoundationMain.SCREEN_ENVIRONMENT)
	app.room_catalog.clear_interaction_focus(false, false)
	app._show_message("You leave it alone.")
	app._refresh()
