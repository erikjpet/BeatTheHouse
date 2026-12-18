extends RefCounted

const EVENT_CHOICE_TEXT_MIN_HEIGHT := 34.0

var app: FoundationMain


func _init(scene: FoundationMain) -> void:
	app = scene


func confirm_pending_wager_action() -> void:
	if app.pending_wager_confirm_action_id.is_empty():
		app.popup_choices.hide_event_choice_popup()
		return
	var slot_auto_confirmation := not app.pending_slot_auto_wager_context.is_empty()
	if slot_auto_confirmation and not _pending_slot_auto_wager_is_current():
		app.popup_choices.hide_event_choice_popup()
		app._show_message("The bet or bankroll changed. Choose your bet again.")
		app._refresh()
		return
	var action_id := app.pending_wager_confirm_action_id
	var confirmed_stake := app.pending_wager_confirm_stake if slot_auto_confirmation else 0
	var skip_stake_validation := app.pending_wager_confirm_skip_stake_validation
	var preserve_surface_ui_state := app.pending_wager_confirm_preserve_surface_ui_state
	var source_game_id := app.pending_wager_confirm_source_game_id
	var source_game_state_key := app.pending_wager_confirm_source_game_state_key
	clear_pending_wager_confirmation()
	app.popup_choices.hide_event_choice_popup()
	var source_is_foreground := false
	if not source_game_id.is_empty() and app.current_game != null and source_game_id == app.current_game.get_id():
		var foreground_state_key := app.current_game_state_key.strip_edges()
		if foreground_state_key.is_empty():
			foreground_state_key = app.room_runtime.environment_active_game_state_key(app.run_state.current_environment, source_game_id)
		source_is_foreground = source_game_state_key.strip_edges().is_empty() or source_game_state_key == foreground_state_key
	if not source_game_id.is_empty() and not source_is_foreground:
		_resolve_environment_runtime_wager_action(source_game_id, action_id, source_game_state_key)
	else:
		app.table_commands.resolve_game_action(action_id, skip_stake_validation, preserve_surface_ui_state, true, {}, false, confirmed_stake)


func request_slot_auto_confirmation(command: Dictionary, environment_changed: bool) -> void:
	var action_id := str(command.get("wager_confirmation_action_id", ""))
	var stake := int(command.get("wager_confirmation_stake", 0))
	var cost := wager_cost_for_action(action_id, stake)
	if environment_changed:
		app.autosaves.save_run("Autosaved.")
	app._refresh()
	if not wager_needs_final_bankroll_confirmation(app.current_game, action_id, stake, cost):
		return
	show_wager_confirmation_popup(action_id, stake, cost, false, false)
	app.pending_slot_auto_wager_context = {
		"run": app.run_state, "game": app.current_game,
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"state_key": app.current_game_state_key, "session": app.game_surface_session_generation,
		"bankroll": app.run_state.bankroll, "cost": cost,
	}


func _pending_slot_auto_wager_is_current() -> bool:
	var context := app.pending_slot_auto_wager_context
	if app.run_state == null or app.current_game == null or context.get("run") != app.run_state or context.get("game") != app.current_game:
		return false
	return str(context.get("environment_id", "")) == str(app.run_state.current_environment.get("id", "")) \
		and str(context.get("state_key", "")) == app.current_game_state_key \
		and int(context.get("session", -1)) == app.game_surface_session_generation \
		and int(context.get("bankroll", -1)) == app.run_state.bankroll \
		and int(context.get("cost", -1)) == wager_cost_for_action(app.pending_wager_confirm_action_id, app.pending_wager_confirm_stake)


func cancel_pending_wager_confirmation() -> void:
	var sealed_cancel_command := _pending_wager_sealed_cancel_command()
	if not sealed_cancel_command.is_empty() and not bool(sealed_cancel_command.get("handled", false)):
		app._show_message(str(sealed_cancel_command.get("message", "The pending wager could not be canceled safely.")))
		return
	app.popup_choices.hide_event_choice_popup()
	if bool(sealed_cancel_command.get("handled", false)):
		app.table_commands.apply_surface_command(sealed_cancel_command, -1, false, false, true)
	else:
		app._show_message("All-in wager canceled. Choose a smaller stake or another action.")
		app._refresh()


func _pending_wager_sealed_cancel_command() -> Dictionary:
	if app.pending_wager_confirm_action_id.is_empty() or app.run_state == null or not app.pending_wager_confirm_source_game_id.is_empty() \
			or not app._current_game_uses_action_authority():
		return {}
	var ledger := app._sealed_action_host_ledger(app.run_state, false, false)
	var pending: Dictionary = ledger.get("pending_delivery", {}) if typeof(ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	if pending.is_empty():
		return {}
	if bool(app.action_authority_contract.get("automatic_pending_recovery", false)):
		var automatic_recovery := app._sealed_action_host_rollback_pending_delivery()
		if bool(automatic_recovery.get("handled", false)):
			automatic_recovery["message"] = "All-in wager canceled. Choose a smaller stake or another action."
		return automatic_recovery
	var cancel_actions: Array = app.action_authority_contract.get("cancel_surface_actions", []) if typeof(app.action_authority_contract.get("cancel_surface_actions", [])) == TYPE_ARRAY else []
	if cancel_actions.is_empty() or str(cancel_actions[0]).is_empty():
		return app._sealed_action_host_rejection("invalid_intent", "The sealed provider has no cancellation action.", str(pending.get("request_key", "")))
	return app._sealed_action_host_surface_intent(str(cancel_actions[0]), 0, false, app._current_game_surface_input_time_msec())


func wager_cost_for_action(action_id: String, stake: int, surface_ui_state: Dictionary = {}) -> int:
	if app.current_game == null or app.run_state == null:
		return 0
	if app._current_game_uses_action_authority():
		return app._sealed_action_host_preview_wager_cost(action_id, stake)
	var resolved_ui_state := surface_ui_state if not surface_ui_state.is_empty() else app._current_game_surface_ui_state()
	return maxi(0, app.current_game.wager_cost_for_context(action_id, stake, app.run_state, app.run_state.current_environment, resolved_ui_state))


func wager_needs_final_bankroll_confirmation(game: GameModule, action_id: String, stake: int, wager_cost: int, ui_state: Dictionary = {}, environment_data: Dictionary = {}) -> bool:
	if app.run_state == null or game == null or wager_cost <= 0:
		return false
	var wager_environment := environment_data if not environment_data.is_empty() else app.run_state.current_environment
	var guaranteed_return := maxi(0, game.minimum_wager_return_for_context(
		action_id,
		stake,
		wager_cost,
		app.run_state,
		wager_environment,
		ui_state
	))
	var wager_balance := app.run_state.wager_capacity_for_game(game.get_id(), wager_environment)
	return wager_balance > 0 and wager_cost <= wager_balance and wager_balance - wager_cost + guaranteed_return <= 0


func pause_environment_runtime_for_wager_confirmation(game: GameModule, _game_id: String, environment_data: Dictionary = {}) -> void:
	if game == null or app.run_state == null:
		return
	var wager_environment := environment_data if not environment_data.is_empty() else app.run_state.current_environment
	var command := game.surface_pause_repeating_action_for_confirmation({}, app.run_state, wager_environment)
	if not command.is_empty() and bool(command.get("handled", false)):
		app._show_message(str(command.get("message", "Autoplay paused for confirmation.")))


func _resolve_environment_runtime_wager_action(game_id: String, action_id: String, state_key: String) -> void:
	if app.run_state == null or app.library == null or game_id.is_empty():
		return
	var game := app._game_module_for_id(game_id)
	if game == null:
		app._show_message("That background game is no longer available.")
		app._refresh()
		return
	var boundary_rollback_run := app.run_state.capture_runtime_rollback()
	var boundary_rollback_deferred_failure := app.run_state.defer_next_bankroll_zero_failure
	var original_active_game_state_keys := FoundationMain.JsonCoerceScript._copy_dict(app.run_state.current_environment.get("active_game_state_keys", {}))
	var previous_state_key_context := game.transient_state_key_context()
	if not state_key.strip_edges().is_empty():
		game.set_transient_state_key_context(state_key)
		app.room_runtime.set_environment_active_game_state_key(app.run_state.current_environment, game_id, state_key)
	var wager_cost := maxi(0, game.wager_cost_for_context(action_id, 0, app.run_state, app.run_state.current_environment, {}))
	var confirmed_all_in_wager := wager_needs_final_bankroll_confirmation(game, action_id, 0, wager_cost, {})
	if confirmed_all_in_wager:
		app.run_state.begin_deferred_bankroll_zero_resolution()
	var rng := app.run_state.create_rng()
	var result := game.resolve_with_context(action_id, 0, app.run_state, app.run_state.current_environment, rng, {})
	if confirmed_all_in_wager:
		result["defer_bankroll_zero_failure"] = true
	if bool(result.get("ok", false)):
		if not app._advance_environment_turns_checked(1):
			app.run_state.restore_runtime_rollback(boundary_rollback_run)
			app.run_state.defer_next_bankroll_zero_failure = boundary_rollback_deferred_failure
			game.set_transient_state_key_context(previous_state_key_context)
			app.room_runtime.refresh_runtime_environment_views()
			return
		if bool(result.get("host_apply_result", false)):
			GameModule.apply_result(app.run_state, result, rng)
	elif confirmed_all_in_wager:
		app.run_state.clear_deferred_bankroll_zero_resolution()
	if confirmed_all_in_wager and app.run_state.defer_next_bankroll_zero_failure:
		app.run_state.clear_deferred_bankroll_zero_resolution()
	app.last_environment_runtime_result = result.duplicate(true)
	if app.current_game == null:
		app.last_game_result = result.duplicate(true)
		app.status_hud.queue_settled_push_feedback(result)
	app.pending_all_in_result_terminal_check = confirmed_all_in_wager and bool(result.get("ok", false)) and app.run_state != null and not app.run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	var runtime_state := game.environment_runtime_state(app.run_state, app.run_state.current_environment)
	if bool(runtime_state.get("slot_pending_feature", false)):
		app.game_audio.play_environment_cue(app.game_audio.slot_runtime_feature_audio_cue(runtime_state), float(runtime_state.get("slot_feature_audio_volume_db", -1.0)))
		app._show_message("%s feature is ready. Open the machine to play it." % game.get_display_name())
	else:
		app._show_message(str(result.get("message", "")))
	game.set_transient_state_key_context(previous_state_key_context)
	app.room_runtime.restore_environment_active_game_state_keys(app.run_state.current_environment, original_active_game_state_keys)
	if bool(result.get("ok", false)):
		app.room_runtime.advance_alcohol_absorption()
	app.autosaves.save_run("Autosaved.")
	if bool(result.get("ok", false)) and app._apply_post_action_environment_interrupt("environment_game"):
		app.room_runtime.refresh_runtime_environment_views()
		return
	app.room_runtime.refresh_runtime_environment_views()


func pause_repeating_surface_action_for_wager_confirmation() -> void:
	if app.current_game == null or app.run_state == null:
		return
	var command := app.current_game.surface_pause_repeating_action_for_confirmation(app._current_game_surface_ui_state(), app.run_state, app.run_state.current_environment)
	if not command.is_empty() and bool(command.get("handled", false)):
		app._show_message(str(command.get("message", "Repeating play paused for confirmation.")))


func _wager_confirmation_action_label(action_id: String, source_game_id: String = "") -> String:
	if not source_game_id.is_empty():
		var source_game := app._game_module_for_id(source_game_id)
		if source_game != null:
			return "%s autoplay spin" % source_game.get_display_name()
	var action := app._available_game_action(action_id, app.selected_action_kind)
	if action.is_empty():
		action = app._available_game_action(action_id, "legal")
	if action.is_empty():
		action = app._available_game_action(action_id, "cheat")
	return app._action_label(action) if not action.is_empty() else action_id


func show_wager_confirmation_popup(action_id: String, stake: int, wager_cost: int, skip_stake_validation: bool, preserve_surface_ui_state: bool, source_game_id: String = "", source_game_state_key: String = "") -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		app._show_message("This bet risks your last cash. Click again to confirm.")
		return
	var action_label := _wager_confirmation_action_label(action_id, source_game_id)
	app.pending_wager_confirm_action_id = action_id
	app.pending_wager_confirm_skip_stake_validation = skip_stake_validation
	app.pending_wager_confirm_preserve_surface_ui_state = preserve_surface_ui_state
	app.pending_wager_confirm_stake = stake
	app.pending_wager_confirm_source_game_id = source_game_id
	app.pending_wager_confirm_source_game_state_key = source_game_state_key
	var summary := "Betting $%d risks your last cash. If this play loses, the run ends after the result finishes resolving." % wager_cost
	var choices := [
		{"id": "confirm", "label": "Confirm Bet", "text": "Resolve %s at stake %d." % [action_label, stake], "consequence_summary": "Loss can end the run."},
		{"id": "cancel", "label": "Change Stake", "text": "Return to the game surface.", "consequence_summary": "No wager placed."},
	]
	app.pending_event_choice_popup_event_id = ""
	app.pending_event_choice_popup_focus_choice_id = ""
	app.pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": true,
		"popup_type": "wager_confirmation",
		"interaction_kind": "blocking_decision",
		"dismissible": false,
		"summary": summary,
		"action_id": action_id,
		"action_label": action_label,
		"stake": stake,
		"wager_cost": wager_cost,
		"choices": choices,
	}
	if app.event_choice_popup_title_label != null:
		app.event_choice_popup_title_label.text = "All-in wager"
	if app.event_choice_popup_summary_label != null:
		app.event_choice_popup_summary_label.text = summary
	app.popup_choices.clear_event_choice_popup_choices()
	for choice: Dictionary in choices:
		var primary: bool = choice["id"] == "confirm"
		var callback := Callable(app, "confirm_pending_wager_action") if primary else Callable(app, "cancel_pending_wager_confirmation")
		add_wager_confirmation_card(choice["label"], choice["text"], choice["consequence_summary"], callback, primary)
	app.popup_choices.present_event_choice_popup()


func add_wager_confirmation_card(label: String, text: String, _impact: String, callback: Callable, primary: bool, badges_value: Variant = [], rendered_event_id: String = "", rendered_choice_id: String = "", full_text: bool = false) -> void:
	if app.event_choice_popup_choices_list == null:
		return
	var border := VisualStyle.YELLOW if primary else VisualStyle.CYAN_2
	var card := app._panel_container(VisualStyle.DARK_2, border)
	if not rendered_event_id.is_empty() and not rendered_choice_id.is_empty():
		card.set_meta("event_id", rendered_event_id)
		card.set_meta("choice_id", rendered_choice_id)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_choices_list.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(stack)
	var heading := app._label(label, 16)
	app._set_control_font_color(heading, border)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.max_lines_visible = 1
	heading.clip_text = true
	stack.add_child(heading)
	var body := app._label(text, 13)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = -1 if full_text else FoundationMain.EVENT_CHOICE_TEXT_MAX_LINES
	body.clip_text = not (full_text and rendered_event_id in ["crew_planning_table", RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID])
	body.custom_minimum_size.y = EVENT_CHOICE_TEXT_MIN_HEIGHT
	stack.add_child(body)
	app.object_panel.add_attribute_badge_row(stack, badges_value, 16)
	var button := app._button(label, Callable(app, "_activate_event_choice_popup_callback").bind(callback))
	if not rendered_event_id.is_empty() and not rendered_choice_id.is_empty():
		button.set_meta("event_id", rendered_event_id)
		button.set_meta("choice_id", rendered_choice_id)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	button.button_down.connect(Callable(app, "_capture_event_choice_popup_button_press").bind(button, callback))
	button.button_up.connect(Callable(app, "_defer_event_choice_popup_button_press_recovery"))
	if primary:
		app._style_selected_button(button)
	stack.add_child(button)
	app.ui_style.apply_accessibility_to_node(card, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())
	if app._event_choice_popup_is_visible():
		app.call_deferred("_position_event_choice_popup")
		app.call_deferred("_focus_first_event_choice")


func clear_pending_wager_confirmation() -> void:
	app.pending_slot_auto_wager_context = {}
	app.pending_wager_confirm_action_id = ""
	app.pending_wager_confirm_skip_stake_validation = false
	app.pending_wager_confirm_preserve_surface_ui_state = false
	app.pending_wager_confirm_stake = 0
	app.pending_wager_confirm_source_game_id = ""
	app.pending_wager_confirm_source_game_state_key = ""
