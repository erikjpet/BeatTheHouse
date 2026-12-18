extends RefCounted

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func select_service_hook(service_id: String) -> bool:
	if app.input_policy.guard_player_input_route():
		return false
	if app.service_hook_resolution_locked:
		return false
	var option := service_hook(service_id)
	if option.is_empty():
		app._show_message("That service is not available.")
		return false
	app.selected_service_hook_id = service_id
	app.selected_service_hook_label = str(option.get("display_name", service_id))
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_ITEMS
	app._set_current_screen(FoundationMain.SCREEN_ITEMS)
	app.room_interaction.focus_interactable_object("service:%s" % app.selected_service_hook_id)
	app._show_message("%s: %s" % [app.selected_service_hook_label, str(option.get("status", ""))])
	app._refresh_after_environment_selection()
	return true


func use_service_hook(service_id: String) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if app.input_policy.guard_player_input_route():
		return false
	if app.service_hook_resolution_locked:
		return false
	var option := service_hook(service_id)
	if option.is_empty():
		app._show_message("That service is not available.")
		return false
	if not bool(option.get("mutation_supported", false)):
		app._show_message(str(option.get("status", "This service is not usable yet.")))
		app._refresh()
		return false
	if not bool(option.get("enabled", true)):
		app._show_message(str(option.get("disabled_reason", "Service cannot be used right now.")))
		app._refresh()
		return false
	app.service_hook_resolution_locked = true
	app.call_deferred("_clear_service_hook_resolution_lock")
	app._refresh_run_action_service()
	var inventory_before := app.inventory_ui.run_inventory_id_set()
	var resolved := app.run_action_service.use_hook("service", service_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "This service is only informational right now.")))
		app._refresh()
		return false
	var result: Dictionary = resolved.get("result", {})
	app.inventory_ui.show_item_found_popups(result, inventory_before)
	app.game_audio.play_result_environment_audio_cue(result)
	app.game_audio.play_result_drink_audio_cue(result)
	app.last_hook_result = result.duplicate(true)
	clear_selected_service_hook()
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("service"):
		app._refresh()
		return true
	app._refresh()
	return true


func select_lender_hook(lender_id: String) -> bool:
	if app.input_policy.guard_player_input_route():
		return false
	var option := lender_hook(lender_id)
	if option.is_empty():
		app._show_message("That lender is not available.")
		return false
	var focus_object := app._interactable_object("lender:%s" % lender_id)
	app.selected_lender_hook_id = lender_id
	app.selected_lender_hook_label = str(option.get("display_name", lender_id))
	app.selected_action_category = FoundationMain.ACTION_CATEGORY_ITEMS
	app._set_current_screen(FoundationMain.SCREEN_ITEMS)
	if not focus_object.is_empty():
		app.room_interaction.focus_interactable_object_with_data("lender:%s" % app.selected_lender_hook_id, focus_object)
	else:
		app.room_interaction.focus_interactable_object("lender:%s" % app.selected_lender_hook_id)
	app._show_message("%s: %s" % [app.selected_lender_hook_label, str(option.get("status", ""))])
	app._refresh_after_environment_selection()
	return true


func confirm_selected_lender_hook() -> bool:
	if app.selected_lender_hook_id.is_empty():
		app._show_message("Select a lender first.")
		return false
	return app.conversations.start_lender_conversation(
		app.selected_lender_hook_id,
		"pawn" if lender_is_pawn_counter(app.selected_lender_hook_id) else "borrow",
		true
	)


func use_lender_hook_after_input_guard(lender_id: String, completed_talk_event_id: String = "") -> bool:
	var option := lender_hook(lender_id)
	if option.is_empty():
		app._show_message("That lender is not available.")
		return false
	if not bool(option.get("mutation_supported", false)):
		app._show_message(str(option.get("status", "This lender is not usable yet.")))
		app._refresh()
		return false
	if not bool(option.get("enabled", true)):
		app._show_message(str(option.get("disabled_reason", "Lender cannot be used right now.")))
		app._refresh()
		return false
	if app.run_state.scenario_sequence_present():
		var finalized := app.run_state.scenario_finalize_installed_environment(
			app.library,
			FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("scenario_layout_context", {}))
		)
		if not bool(finalized.get("ok", false)):
			var finalization_errors := FoundationMain.JsonCoerceScript._copy_array(finalized.get("errors", []))
			app._show_message(str(finalization_errors[0]) if not finalization_errors.is_empty() else "The room changed before the deal could close. Try again.")
			app._refresh()
			return false
	app._refresh_run_action_service()
	var resolved := app.run_action_service.use_hook("lender", lender_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "This lender is only informational right now.")))
		app._refresh()
		return false
	var result: Dictionary = resolved.get("result", {})
	var talk_event_id := completed_talk_event_id.strip_edges()
	if not talk_event_id.is_empty():
		app.run_state.complete_talk_event_resolution(talk_event_id)
		app.talk_queue.refresh_talk_dock()
	app.last_hook_result = result.duplicate(true)
	app.report_view.start_conclusion_animation(result, app.room_catalog.conclusion_animation_source_rect("lender:%s" % lender_id))
	clear_selected_lender_hook()
	app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("lender"):
		app._refresh()
		return true
	app._refresh()
	return true


func repay_lender_debt(lender_id: String) -> bool:
	if app.run_state == null:
		return false
	if app.input_policy.guard_player_input_route():
		return false
	var status := app.run_state.lender_repayment_status(lender_id)
	if not bool(status.get("available", false)):
		app._show_message(str(status.get("disabled_reason", "No active loan to repay.")))
		app._refresh()
		return false
	if not bool(status.get("enabled", false)):
		app._show_message(str(status.get("disabled_reason", "Not enough bankroll to repay this loan.")))
		app._refresh()
		return false
	return app.conversations.start_lender_conversation(lender_id, "repay", true)


func execute_lender_repayment(lender_id: String) -> bool:
	if app.run_state == null:
		return false
	var status := app.run_state.lender_repayment_status(lender_id)
	if not bool(status.get("available", false)) or not bool(status.get("enabled", false)):
		app._show_message(str(status.get("disabled_reason", "This loan cannot be repaid right now.")))
		app._refresh()
		return false
	var result := app.run_state.repay_debt(str(status.get("debt_id", "")))
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "Could not settle this loan.")))
		app._refresh()
		return false
	clear_selected_lender_hook()
	app._show_environment_action_acknowledgement(str(result.get("message", "Loan settled.")))
	app.autosaves.save_run("Autosaved.")
	app._refresh()
	return true


func open_pawn_counter_after_input_guard(lender_id: String = "") -> bool:
	app._refresh_run_action_service()
	if lender_id.strip_edges().is_empty():
		lender_id = _first_current_pawn_lender_id()
	var option := lender_hook(lender_id)
	if option.is_empty() or not lender_is_pawn_counter(lender_id):
		app._show_message("Pawn counter is not available.")
		app._refresh()
		return false
	app.selected_lender_hook_id = lender_id
	app.selected_lender_hook_label = str(option.get("display_name", lender_id))
	app.inventory_ui.open_run_inventory_popup("pawn_counter", lender_id)
	app._refresh()
	return true


func pawn_counter_pawn_item(lender_id: String, item_id: String) -> void:
	app._refresh_run_action_service()
	var resolved := app.run_action_service.pawn_inventory_item(item_id, lender_id)
	if not bool(resolved.get("ok", false)):
		app._show_message(str(resolved.get("message", "Could not pawn that item.")))
		open_pawn_counter_after_input_guard(lender_id)
		return
	var result: Dictionary = resolved.get("result", {}) if typeof(resolved.get("result", {})) == TYPE_DICTIONARY else {}
	app.status_hud.sync_presented_bankroll_to_actual()
	app.last_hook_result = result.duplicate(true)
	app.report_view.start_conclusion_animation(result, app.room_catalog.conclusion_animation_source_rect("lender:%s" % lender_id))
	app._show_message(str(result.get("message", "Pawn ticket opened.")))
	app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if app._apply_post_action_environment_interrupt("lender"):
		if app._run_inventory_popup_is_visible():
			app.inventory_ui.render_run_inventory_popup_contents()
		app._refresh()
		return
	open_pawn_counter_after_input_guard(lender_id)


func pawn_counter_redeem_ticket(lender_id: String, debt_id: String) -> void:
	if app.run_state == null:
		return
	var result := app.run_state.repay_debt(debt_id)
	if not bool(result.get("ok", false)):
		app._show_message(str(result.get("message", "Could not redeem that ticket.")))
		open_pawn_counter_after_input_guard(lender_id)
		return
	app.status_hud.sync_presented_bankroll_to_actual()
	app._show_message(str(result.get("message", "Ticket redeemed.")))
	app.autosaves.save_run("Autosaved.")
	open_pawn_counter_after_input_guard(lender_id)


func use_game_environment_hook(game_id: String, hook_id: String, action_id: String = "", keep_game_open: bool = false) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var recovery_game := app._game_module_for_id(game_id)
	var ticket_redemption := recovery_game != null and recovery_game.environment_hook_is_recovery(hook_id, action_id)
	if app.input_policy.guard_player_input_route(ticket_redemption, "game_hook:%s:%s" % [game_id, hook_id]):
		return false
	var game := app._game_module_for_id(game_id)
	if game == null:
		app._show_message("That game contact is not available.")
		app._refresh()
		return false
	var resolved_action_id := action_id
	if resolved_action_id.is_empty():
		resolved_action_id = app._game_environment_hook_action_id(game, hook_id)
	if resolved_action_id.is_empty():
		app._show_message("That contact has nothing to do right now.")
		app._refresh()
		return false
	var boundary_rollback_run := app.run_state.capture_runtime_rollback()
	var rng := app.run_state.create_rng()
	var command := game.environment_action_command(hook_id, resolved_action_id, app.run_state, app.run_state.current_environment, rng)
	if command.is_empty() or not bool(command.get("handled", false)):
		app._show_message("That contact is not usable right now.")
		app._refresh()
		return false
	var result: Dictionary = command.get("result", {})
	if result.is_empty():
		app._show_message(str(command.get("message", "Nothing happens.")))
		app._refresh()
		return true
	if bool(result.get("ok", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(boundary_rollback_run)
			app.room_runtime.refresh_runtime_environment_views()
			return false
		GameModule.apply_result(app.run_state, result, rng)
		_enqueue_game_hook_followup_dialogue(result, game_id, hook_id)
		app.game_audio.play_result_drink_audio_cue(result)
		app.room_runtime.advance_alcohol_absorption()
	app.last_hook_result = result.duplicate(true)
	app.last_game_result = {}
	app.last_item_result = {}
	if not keep_game_open:
		app._set_current_screen(FoundationMain.SCREEN_RESULT)
	app._show_message(str(result.get("message", "")))
	app.autosaves.save_run("Autosaved.")
	if bool(result.get("ok", false)) and app._apply_post_action_environment_interrupt("game_hook"):
		app._refresh()
		return true
	app._refresh()
	return true


func _enqueue_game_hook_followup_dialogue(result: Dictionary, game_id: String, hook_id: String) -> bool:
	if app.run_state == null or app.library == null or not bool(result.get("ok", false)):
		return false
	var request := FoundationMain.JsonCoerceScript._copy_dict(result.get("followup_dialogue", {}))
	var dialogue_id := str(request.get("dialogue_id", "")).strip_edges()
	var event_id := str(request.get("event_id", "")).strip_edges()
	if dialogue_id.is_empty() or event_id.is_empty() or not app.run_state.pending_talk_event(event_id).is_empty():
		return false
	var dialogue := app.library.dialogue(dialogue_id)
	if dialogue.is_empty():
		return false
	var speaker := FoundationMain.JsonCoerceScript._copy_dict(dialogue.get("speaker", {}))
	var speaker_override := FoundationMain.JsonCoerceScript._copy_dict(request.get("speaker", {}))
	for override_key in speaker_override.keys():
		speaker[override_key] = speaker_override[override_key]
	speaker = app._resolve_character_speaker(app.talk_queue.normalized_talk_speaker(speaker), event_id, str(speaker.get("voice_line_key", "")))
	var source_object_id := str(request.get("source_object_id", "")).strip_edges()
	var context := {
		"trigger": "game_hook_followup",
		"type": "dialogue",
		"dialogue_id": dialogue_id,
		"source": "game_hook:%s:%s" % [game_id, hook_id],
		"source_object_id": source_object_id,
		"environment_snapshot": RunState.environment_context_snapshot(app.run_state.current_environment),
	}
	var start_node := str(request.get("start_node", dialogue.get("start", ""))).strip_edges()
	return app.run_state.enqueue_dialogue(dialogue_id, event_id, speaker, start_node, "game_hook_followup", context)


func activate_cage_atm_action(object_id: String) -> bool:
	if not app.room_catalog.room_action_authority_available():
		return false
	if app.run_state == null or str(app.run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return false
	var parts := object_id.split(":")
	if parts.size() < 3:
		return false
	var rollback_run := app.run_state.capture_runtime_rollback()
	var result: Dictionary = {}
	if str(parts[1]) == "borrow":
		result = app.run_state.borrow_from_grand_casino_atm(int(parts[2]))
	elif str(parts[1]) == "repay":
		result = app.run_state.repay_grand_casino_atm_debt(-1 if str(parts[2]) == "full" else int(parts[2]))
	else:
		return false
	if bool(result.get("ok", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(rollback_run)
			app.room_runtime.refresh_runtime_environment_views()
			return false
		app.autosaves.save_run("Autosaved.")
	app._show_message(str(result.get("message", "The ATM declines the transaction.")))
	app.talk_queue.refresh_talk_dock()
	app.room_runtime.refresh_runtime_environment_views()
	return bool(result.get("ok", false))


func clear_selected_item_offer() -> void:
	app.selected_item_offer_id = ""
	app.selected_item_offer_label = ""
	app.selected_item_offer_price = 0


func service_hook(service_id: String) -> Dictionary:
	app._refresh_run_action_service()
	return app.run_action_service.service_hook(service_id, app.selected_service_hook_id)


func lender_hook(lender_id: String) -> Dictionary:
	app._refresh_run_action_service()
	return app.run_action_service.lender_hook(lender_id, app.selected_lender_hook_id)


func lender_is_pawn_counter(lender_id: String) -> bool:
	app._refresh_run_action_service()
	var definition := app.run_action_service.hook_definition("lender", lender_id)
	return not definition.is_empty() and str(definition.get("lender_type", "")) == "pawn"


func _first_current_pawn_lender_id() -> String:
	if not app.selected_lender_hook_id.is_empty() and lender_is_pawn_counter(app.selected_lender_hook_id):
		return app.selected_lender_hook_id
	var lender_values: Array = []
	if app.run_state != null:
		lender_values = FoundationMain.JsonCoerceScript._copy_array(app.run_state.current_environment.get("lender_hooks", []))
	for lender_value in lender_values:
		var lender_id := str(lender_value)
		if lender_is_pawn_counter(lender_id):
			return lender_id
	return ""


func clear_selected_service_hook() -> void:
	app.selected_service_hook_id = ""
	app.selected_service_hook_label = ""


func clear_selected_lender_hook() -> void:
	app.selected_lender_hook_id = ""
	app.selected_lender_hook_label = ""
