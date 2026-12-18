extends RefCounted

const CageEconomyModelScript := preload("res://scripts/core/casino/cage_economy_model.gd")


static func preview_wager_funding(run: RunState, game_id: String, wager_amount: int, environment: Dictionary = {}) -> Dictionary:
	var amount := maxi(0, wager_amount)
	if amount <= 0:
		return {"ok": true, "wager": amount, "existing_chips_used": 0, "chips_bought": 0, "cash_used": 0}
	if not run.grand_casino_game_uses_chips(game_id, environment):
		return {
			"ok": amount <= maxi(0, run.bankroll),
			"wager": amount,
			"existing_chips_used": 0,
			"chips_bought": 0,
			"cash_used": amount,
			"message": "You do not have enough bankroll for that wager." if amount > maxi(0, run.bankroll) else "",
		}
	var existing_chips_used := mini(maxi(0, run.grand_casino_chips), amount)
	var required_chips := maxi(0, amount - existing_chips_used)
	var rate := run.grand_casino_chip_exchange_rate()
	var cash_cost := required_chips * rate
	return {
		"ok": cash_cost <= maxi(0, run.bankroll),
		"wager": amount,
		"existing_chips_used": existing_chips_used,
		"chips_bought": required_chips if cash_cost <= maxi(0, run.bankroll) else 0,
		"cash_used": cash_cost if cash_cost <= maxi(0, run.bankroll) else 0,
		"message": "That wager needs %d chips plus $%d cash, but you only have $%d cash available." % [existing_chips_used, cash_cost, run.bankroll] if cash_cost > maxi(0, run.bankroll) else "",
	}


static func fund_wager(run: RunState, game_id: String, wager_amount: int, environment: Dictionary = {}) -> Dictionary:
	var amount := maxi(0, wager_amount)
	if amount <= 0 or not run.grand_casino_game_uses_chips(game_id, environment):
		return {
			"ok": true,
			"wager": amount,
			"existing_chips_used": 0,
			"chips_bought": 0,
			"cash_used": 0,
		}
	var existing_chips_used := mini(run.grand_casino_chips, amount)
	var required_chips := maxi(0, amount - run.grand_casino_chips)
	if required_chips <= 0:
		return {
			"ok": true,
			"wager": amount,
			"existing_chips_used": existing_chips_used,
			"chips_bought": 0,
			"cash_used": 0,
		}
	var rate := run.grand_casino_chip_exchange_rate()
	var cash_cost := required_chips * rate
	if cash_cost > run.bankroll:
		return {
			"ok": false,
			"wager": amount,
			"existing_chips_used": existing_chips_used,
			"chips_bought": 0,
			"cash_used": 0,
			"message": "That wager needs %d chips plus $%d cash, but you only have $%d cash available." % [existing_chips_used, cash_cost, run.bankroll],
		}
	var buy_result := run.buy_grand_casino_chips(required_chips, rate)
	if not bool(buy_result.get("ok", false)):
		return buy_result
	return {
		"ok": true,
		"wager": amount,
		"existing_chips_used": existing_chips_used,
		"chips_bought": required_chips,
		"cash_used": cash_cost,
		"message": "Wagered %d chips first and covered the remaining %d with cash." % [existing_chips_used, required_chips],
	}


static func settle_chip_cashout(run: RunState, chip_amount: int, cash_rate: int) -> Dictionary:
	var amount := run.grand_casino_chips if chip_amount < 0 else chip_amount
	var rate := maxi(1, cash_rate)
	var preview := CageEconomyModelScript.cashout_preview(
		run.grand_casino_chips,
		amount,
		rate,
		run.grand_casino_atm_debt(),
		run.bankroll
	)
	if not bool(preview.get("ok", false)):
		return {"ok": false, "message": str(preview.get("reason", "You do not have that many chips to redeem.")), "preview": preview}
	var debt_paid := int(preview.get("debt_paid", 0))
	run.grand_casino_chips = int(preview.get("chips_after", run.grand_casino_chips))
	run.bankroll = int(preview.get("cash_after", run.bankroll))
	set_atm_debt(run, int(preview.get("debt_after", run.grand_casino_atm_debt())))
	if debt_paid > 0 and run.narrative_flags.has("grand_casino_entry_bankroll"):
		run.narrative_flags["grand_casino_entry_bankroll"] = int(run.narrative_flags.get("grand_casino_entry_bankroll", 0)) - debt_paid
	run._refresh_economy(true)
	run.log_story({
		"type": "grand_casino_chip_cashout",
		"chips_redeemed": amount,
		"exchange_rate": rate,
		"gross_value": int(preview.get("gross_value", 0)),
		"debt_paid": debt_paid,
		"debt_remaining": run.grand_casino_atm_debt(),
		"cash_paid": int(preview.get("cash_paid", 0)),
		"bankroll_delta": int(preview.get("cash_paid", 0)),
		"chips_delta": -amount,
		"message": "Linda redeems %d chips: $%d to the marker, $%d cash, $%d marker remaining." % [amount, debt_paid, int(preview.get("cash_paid", 0)), run.grand_casino_atm_debt()],
	})
	run.evaluate_environment_objective_state()
	return preview.merged({
		"ok": true,
		"cash_delta": int(preview.get("cash_paid", 0)),
		"chips_delta": -amount,
		"message": "Redeemed %d chips. Marker paid $%d; cash paid $%d; marker remaining $%d." % [amount, debt_paid, int(preview.get("cash_paid", 0)), run.grand_casino_atm_debt()],
	}, true)


static func borrow_from_atm(run: RunState, amount: int) -> Dictionary:
	if str(run.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return {"ok": false, "message": "The Grand Casino ATM is inside the Cage."}
	var preview := CageEconomyModelScript.borrow_preview(run.grand_casino_atm_debt(), amount)
	if not bool(preview.get("ok", false)):
		return {"ok": false, "message": str(preview.get("reason", "The ATM declines that draw.")), "preview": preview}
	var cash_received := int(preview.get("cash_received", 0))
	set_atm_debt(run, int(preview.get("debt_after", 0)))
	run.bankroll += cash_received
	if run.narrative_flags.has("grand_casino_entry_bankroll"):
		run.narrative_flags["grand_casino_entry_bankroll"] = int(run.narrative_flags.get("grand_casino_entry_bankroll", 0)) + cash_received
	run._refresh_economy(true)
	run.log_story({
		"type": "lender_hook",
		"id": "grand_casino_atm",
		"label": "Grand Casino ATM",
		"debt_id": CageEconomyModelScript.ATM_DEBT_ID,
		"lender_id": "grand_casino_atm",
		"debt_changes": [run.grand_casino_atm_debt_entry()],
		"amount": cash_received,
		"bankroll_delta": cash_received,
		"balance": run.grand_casino_atm_debt(),
		"message": "The Grand Casino ATM advances $%d cash. House marker: $%d." % [cash_received, run.grand_casino_atm_debt()],
	})
	return preview.merged({
		"ok": true,
		"cash_delta": cash_received,
		"message": "Borrowed $%d cash. Grand Casino marker: $%d." % [cash_received, run.grand_casino_atm_debt()],
	}, true)


static func repay_atm_debt(run: RunState, amount: int = -1) -> Dictionary:
	if str(run.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return {"ok": false, "message": "Cash marker payments are accepted at the Cage ATM."}
	var balance := run.grand_casino_atm_debt()
	var requested := mini(balance, run.bankroll) if amount < 0 else amount
	var preview := CageEconomyModelScript.repayment_preview(balance, run.bankroll, requested)
	if not bool(preview.get("ok", false)):
		return {"ok": false, "message": str(preview.get("reason", "The ATM cannot accept that payment.")), "preview": preview}
	var payment := int(preview.get("amount", 0))
	run.bankroll -= payment
	set_atm_debt(run, int(preview.get("debt_after", 0)))
	if run.narrative_flags.has("grand_casino_entry_bankroll"):
		run.narrative_flags["grand_casino_entry_bankroll"] = int(run.narrative_flags.get("grand_casino_entry_bankroll", 0)) - payment
	run._refresh_economy(true)
	run.log_story({
		"type": "debt_paid" if run.grand_casino_atm_debt() <= 0 else "debt_payment",
		"debt_id": CageEconomyModelScript.ATM_DEBT_ID,
		"lender_id": "grand_casino_atm",
		"payment": payment,
		"bankroll_delta": -payment,
		"balance": run.grand_casino_atm_debt(),
		"message": "Paid $%d cash toward the Grand Casino marker. Balance: $%d." % [payment, run.grand_casino_atm_debt()],
	})
	run.evaluate_environment_objective_state()
	return preview.merged({
		"ok": true,
		"cash_delta": -payment,
		"payment": payment,
		"paid_off": run.grand_casino_atm_debt() <= 0,
		"message": "Paid $%d. Grand Casino marker: $%d." % [payment, run.grand_casino_atm_debt()],
	}, true)


static func set_atm_debt(run: RunState, balance: int) -> void:
	var normalized_balance := maxi(0, balance)
	var index := run._debt_index(CageEconomyModelScript.ATM_DEBT_ID)
	if normalized_balance <= 0:
		if index >= 0:
			run.debt.remove_at(index)
			run._mark_money_changed()
		return
	var entry := {
		"id": CageEconomyModelScript.ATM_DEBT_ID,
		"lender_id": "grand_casino_atm",
		"lender_name": "Grand Casino ATM",
		"status": "active",
		"debt_kind": "casino_marker",
		"balance": normalized_balance,
		"principal": normalized_balance,
		"deadline_turns": 0,
		"turns_remaining": 0,
		"no_default": true,
		"no_collector": true,
		"stackable": false,
	}
	if index >= 0:
		var existing := (run.debt[index] as Dictionary).duplicate(true)
		entry["principal"] = maxi(int(existing.get("principal", 0)), normalized_balance)
		run.debt[index] = entry
	else:
		run.debt.append(entry)
	run._mark_money_changed()


static func process_atm_interest_boundaries(run: RunState, previous_minutes: int, current_minutes: int) -> void:
	var crossings := CageEconomyModelScript.crossed_interest_boundary_indices(
		previous_minutes,
		current_minutes,
		run.grand_casino_atm_interest_boundary_index
	)
	for boundary_value in crossings:
		var boundary_index := int(boundary_value)
		run.grand_casino_atm_interest_boundary_index = maxi(run.grand_casino_atm_interest_boundary_index, boundary_index)
		var old_balance := run.grand_casino_atm_debt()
		if old_balance <= 0:
			continue
		var new_balance := CageEconomyModelScript.interest_balance(old_balance)
		var interest_added := new_balance - old_balance
		set_atm_debt(run, new_balance)
		var notification := {
			"boundary_index": boundary_index,
			"absolute_minute": CageEconomyModelScript.INTEREST_MINUTE_OF_DAY + boundary_index * CageEconomyModelScript.MINUTES_PER_DAY,
			"old_balance": old_balance,
			"rate": CageEconomyModelScript.DAILY_INTEREST_RATE,
			"interest_added": interest_added,
			"new_balance": new_balance,
			"message": "3:00 AM marker interest added $%d. Grand Casino ATM balance: $%d." % [interest_added, new_balance],
		}
		run.grand_casino_atm_interest_notifications.append(notification)
		if run.grand_casino_atm_interest_notifications.size() > RunState.MAX_ATM_INTEREST_NOTIFICATIONS:
			run.grand_casino_atm_interest_notifications.pop_front()
		run.log_story({
			"type": "debt_interest",
			"debt_id": CageEconomyModelScript.ATM_DEBT_ID,
			"old_balance": old_balance,
			"rate": CageEconomyModelScript.DAILY_INTEREST_RATE,
			"interest_added": interest_added,
			"new_balance": new_balance,
			"boundary_index": boundary_index,
			"message": str(notification.get("message", "")),
		})


static func route_game_currency(run: RunState, result: Dictionary, deltas: Dictionary) -> Dictionary:
	var routed := deltas
	if bool(result.get("currency_deltas_final", false)):
		result["bankroll_delta"] = int(routed.get("bankroll_delta", result.get("bankroll_delta", 0)))
		result["chips_delta"] = int(routed.get("chips_delta", result.get("chips_delta", 0)))
		result["currency"] = "mixed" if int(result.get("bankroll_delta", 0)) != 0 and int(result.get("chips_delta", 0)) != 0 else "cash" if int(result.get("bankroll_delta", 0)) != 0 else "chips"
		result["deltas"] = routed
		return routed
	var game_id := str(result.get("game_id", result.get("source_id", ""))).strip_edges()
	var result_environment := {
		"id": str(result.get("environment_id", "")),
		"archetype_id": str(result.get("environment_archetype_id", "")),
	}
	if not run.grand_casino_game_uses_chips(game_id, result_environment):
		return routed
	var chips_delta := int(routed.get("bankroll_delta", result.get("bankroll_delta", 0)))
	var funding_amount := run._grand_casino_result_wager_funding_amount(result, chips_delta)
	if funding_amount > run.grand_casino_chips:
		var funding := fund_wager(run, game_id, funding_amount, result_environment)
		if bool(funding.get("ok", false)):
			result["wager_existing_chips_used"] = int(funding.get("existing_chips_used", 0))
			result["wager_chips_bought"] = int(funding.get("chips_bought", 0))
			result["wager_cash_used"] = int(funding.get("cash_used", 0))
	routed["bankroll_delta"] = 0
	routed["chips_delta"] = chips_delta
	result["bankroll_delta"] = 0
	result["chips_delta"] = chips_delta
	result["cash_equivalent_delta"] = chips_delta
	result["currency"] = "chips"
	result["deltas"] = routed
	return routed
