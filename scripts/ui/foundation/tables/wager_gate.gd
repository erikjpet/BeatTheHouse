extends RefCounted


# Replace the entire confirmation so a failed trip can restore the original.
class PendingWager:
	var action_id: String
	var skip_stake_validation: bool
	var preserve_surface_ui_state: bool
	var stake: int
	var cost: int
	var source_game_id: String
	var source_game_state_key: String
	var autoplay: Dictionary

	func _init(action: String, amount: int, wager_cost: int, skip: bool = false, preserve: bool = false) -> void:
		action_id = action
		stake = amount
		cost = wager_cost
		skip_stake_validation = skip
		preserve_surface_ui_state = preserve


class Quote:
	var stake: int
	var cost: int
	var ui_state: Dictionary


var app: FoundationMain
var pending: PendingWager:
	set(value):
		if value != null and not value.autoplay.is_read_only():
			value.autoplay.make_read_only()
		pending = value


func _init(scene: FoundationMain) -> void:
	app = scene


func current_wager_activity_incomplete() -> bool:
	if app.current_game == null or app.run_state == null or app.run_state.current_environment.is_empty():
		return false
	return app.current_game.wager_activity_incomplete(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())


func has_pending_autoplay() -> bool:
	return pending != null and not pending.autoplay.is_empty()


func _autoplay_context() -> Dictionary:
	return {
		"run": app.run_state, "game": app.current_game,
		"environment_id": str(app.run_state.current_environment.get("id", "")),
		"state_key": app.current_game_state_key, "session": app.game_surface_session_generation,
		"bankroll": app.run_state.bankroll,
	}


func autoplay_confirmation(action_id: String, stake: int, cost: int) -> PendingWager:
	if not wager_needs_final_bankroll_confirmation(app.current_game, action_id, stake, cost):
		return null
	var wager := PendingWager.new(action_id, stake, cost)
	wager.autoplay = _autoplay_context()
	return wager


func pending_wager_is_current() -> bool:
	if not has_pending_autoplay():
		return true
	return app.run_state != null and app.current_game != null and pending.autoplay == _autoplay_context() \
		and pending.cost == wager_cost_for_action(pending.action_id, pending.stake)


func pending_wager_cancel_command() -> Dictionary:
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
		return app._sealed_action_host._sealed_action_host_rejection("invalid_intent", "The sealed provider has no cancellation action.", str(delivery.get("request_key", "")))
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
	# Double and Split reuse the locked stake but still charge an additional wager.
	if not skip_validation or delivery.is_empty() or action_id in ["blackjack_place_bet", "deal_baccarat", "spin_roulette"]:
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
		return app._sealed_action_host._sealed_action_host_preview_wager_cost(action_id, stake)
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


func pause_repeating_action(game: GameModule, environment: Dictionary, state: Dictionary, fallback: String) -> void:
	if game == null or app.run_state == null:
		return
	var command := game.surface_pause_repeating_action_for_confirmation(state, app.run_state, environment)
	if bool(command.get("handled", false)):
		app._show_message(str(command.get("message", fallback)))


func clear_pending_wager_confirmation() -> void:
	pending = null
