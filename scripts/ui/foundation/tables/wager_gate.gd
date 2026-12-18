extends RefCounted


# Replace the entire confirmation so a failed trip can restore the original.
class PendingWager:
	var action_id: String
	var skip_stake_validation: bool
	var preserve_surface_ui_state: bool
	var stake: int
	var source_game_id: String
	var source_game_state_key: String
	var autoplay: Dictionary


class Quote:
	var stake: int
	var cost: int
	var ui_state: Dictionary


var app: FoundationMain
var pending: PendingWager


func _init(scene: FoundationMain) -> void:
	app = scene


func has_pending_autoplay() -> bool:
	return pending != null and not pending.autoplay.is_empty()


func take_pending_wager() -> PendingWager:
	if pending == null or pending.action_id.is_empty():
		app.popup_choices.hide_event_choice_popup()
		return null
	if has_pending_autoplay() and not _pending_slot_auto_wager_is_current():
		app.popup_choices.hide_event_choice_popup()
		app._show_message("The bet or bankroll changed. Choose your bet again.")
		app._refresh()
		return null
	var wager := pending
	pending = null
	app.popup_choices.hide_event_choice_popup()
	return wager


func request_slot_auto_confirmation(command: Dictionary, environment_changed: bool) -> void:
	var action_id := str(command.get("wager_confirmation_action_id", ""))
	var stake := int(command.get("wager_confirmation_stake", 0))
	var cost := wager_cost_for_action(action_id, stake)
	if environment_changed:
		app.autosaves.save_run("Autosaved.")
	app._refresh()
	if not wager_needs_final_bankroll_confirmation(app.current_game, action_id, stake, cost):
		return
	show_wager_confirmation_popup(action_id, stake, cost, false, false, "", "", {
		"run": app.run_state, "game": app.current_game,
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"state_key": app.current_game_state_key, "session": app.game_surface_session_generation,
		"bankroll": app.run_state.bankroll, "cost": cost,
	})


func _pending_slot_auto_wager_is_current() -> bool:
	var context := pending.autoplay
	if app.run_state == null or app.current_game == null or context.get("run") != app.run_state or context.get("game") != app.current_game:
		return false
	return str(context.get("environment_id", "")) == str(app.run_state.current_environment.get("id", "")) \
		and str(context.get("state_key", "")) == app.current_game_state_key \
		and int(context.get("session", -1)) == app.game_surface_session_generation \
		and int(context.get("bankroll", -1)) == app.run_state.bankroll \
		and int(context.get("cost", -1)) == wager_cost_for_action(pending.action_id, pending.stake)


func cancel_pending_wager() -> Dictionary:
	var command := _pending_wager_sealed_cancel_command()
	if not command.is_empty() and not bool(command.get("handled", false)):
		app._show_message(str(command.get("message", "The pending wager could not be canceled safely.")))
		return {}
	app.popup_choices.hide_event_choice_popup()
	if command.is_empty():
		app._show_message("All-in wager canceled. Choose a smaller stake or another action.")
		app._refresh()
	return command


func _pending_wager_sealed_cancel_command() -> Dictionary:
	if pending == null or pending.action_id.is_empty() or app.run_state == null or not pending.source_game_id.is_empty() \
			or not app._current_game_uses_action_authority():
		return {}
	var ledger := app._sealed_action_host_ledger(app.run_state, false, false)
	var delivery: Dictionary = ledger.get("pending_delivery", {}) if typeof(ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	if delivery.is_empty():
		return {}
	if bool(app.action_authority_contract.get("automatic_pending_recovery", false)):
		var automatic_recovery := app._sealed_action_host_rollback_pending_delivery()
		if bool(automatic_recovery.get("handled", false)):
			automatic_recovery["message"] = "All-in wager canceled. Choose a smaller stake or another action."
		return automatic_recovery
	var cancel_actions: Array = app.action_authority_contract.get("cancel_surface_actions", []) if typeof(app.action_authority_contract.get("cancel_surface_actions", [])) == TYPE_ARRAY else []
	if cancel_actions.is_empty() or str(cancel_actions[0]).is_empty():
		return app._sealed_action_host_rejection("invalid_intent", "The sealed provider has no cancellation action.", str(delivery.get("request_key", "")))
	return app._sealed_action_host_surface_intent(str(cancel_actions[0]), 0, false, app._current_game_surface_input_time_msec())


func quote(action_id: String, skip_validation: bool, stake_override: int, ui_state: Dictionary, delivery: Dictionary) -> Quote:
	var rendered: Dictionary = app.game_surface_canvas.realtime_surface_state() if app.game_surface_canvas != null else {}
	var stake_view: Variant = rendered.get("surface_action_stake_view")
	var same_game := str(rendered.get("game_id", "")) == app.current_game.get_id()
	var limits := app._stake_range(stake_view if same_game and stake_view is Dictionary else {})
	var stake := _resolve_stake(delivery, stake_override, limits)
	var low := int(limits.get("min", 1))
	var high := int(limits.get("max", 1))
	if not skip_validation and (not bool(limits.get("has_valid", false)) or stake < low or stake > high):
		app._show_message("Stake must be between %d and %d." % [low, high])
		return null
	if bool(limits.get("has_valid", false)):
		app.selected_stake = stake
	var wager := Quote.new()
	wager.stake = stake
	wager.ui_state = ui_state if not ui_state.is_empty() else app._current_game_surface_ui_state()
	if rendered.has("surface_action_bindings"):
		wager.ui_state = wager.ui_state.duplicate(false)
		wager.ui_state["surface_action_bindings"] = rendered["surface_action_bindings"]
	if not skip_validation or delivery.is_empty() or action_id == "deal_baccarat":
		wager.cost = wager_cost_for_action(action_id, stake, wager.ui_state)
	return wager


func risks_last_cash(action_id: String, wager: Quote) -> bool:
	return wager_needs_final_bankroll_confirmation(app.current_game, action_id, wager.stake, wager.cost, wager.ui_state)


func _resolve_stake(delivery: Dictionary, stake_override: int, limits: Dictionary) -> int:
	if delivery.has("stake"):
		return maxi(0, int(delivery["stake"]))
	if stake_override > 0:
		return stake_override
	var selected := app._selected_stake_for_range(limits) if bool(limits.get("has_valid", false)) else app.selected_stake
	return selected if selected > 0 else app._default_stake()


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


func show_wager_confirmation_popup(action_id: String, stake: int, wager_cost: int, skip_stake_validation: bool, preserve_surface_ui_state: bool, source_game_id: String = "", source_game_state_key: String = "", autoplay: Dictionary = {}) -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		app._show_message("This bet risks your last cash. Click again to confirm.")
		return
	var action_label := _wager_confirmation_action_label(action_id, source_game_id)
	var wager := PendingWager.new()
	wager.action_id = action_id
	wager.skip_stake_validation = skip_stake_validation
	wager.preserve_surface_ui_state = preserve_surface_ui_state
	wager.stake = stake
	wager.source_game_id = source_game_id
	wager.source_game_state_key = source_game_state_key
	wager.autoplay = autoplay
	wager.autoplay.make_read_only()
	pending = wager
	var summary := "Betting $%d risks your last cash. If this play loses, the run ends after the result finishes resolving." % wager_cost
	var choices := [
		{"id": "confirm", "label": "Confirm Bet", "text": "Resolve %s at stake %d." % [action_label, stake], "consequence_summary": "Loss can end the run."},
		{"id": "cancel", "label": "Change Stake", "text": "Return to the game surface.", "consequence_summary": "No wager placed."},
	]
	app.popup_choices.begin("All-in wager", summary, {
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
	})
	for choice: Dictionary in choices:
		var primary: bool = choice["id"] == "confirm"
		var callback := app.confirm_pending_wager_action if primary else app.cancel_pending_wager_confirmation
		app.popup_choices.add_card(choice["label"], choice["text"], callback, primary)
	app.popup_choices.present_event_choice_popup()


func clear_pending_wager_confirmation() -> void:
	pending = null
