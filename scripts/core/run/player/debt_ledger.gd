extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const SecurityPressure := preload("res://scripts/core/run/player/security_pressure.gd")
const PAWN_RETURN_BLOCKED := "Sell or store the matching item before redeeming this ticket."


static func _pawn_return_blocked(run: RunState, debt_data: Dictionary) -> bool:
	return debt_data.get("debt_kind") == "pawn" and run.inventory.has(str(debt_data.get("collateral_item_id", "")))


static func repay_debt(run: RunState, debt_id: String, amount: int = -1) -> Dictionary:
	var index := run._debt_index(debt_id)
	if index < 0:
		return {"ok": false, "message": "Debt is not active."}
	var debt_data := (run.debt[index] as Dictionary).duplicate(true)
	var balance := maxi(0, int(debt_data.get("balance", 0)))
	if balance <= 0:
		run.debt.remove_at(index)
		run._refresh_economy()
		return {"ok": true, "message": "Debt already cleared.", "debt_id": debt_id}
	var payment := balance if amount < 0 else clampi(amount, 1, balance)
	if payment > run.bankroll:
		return {"ok": false, "message": "Not enough bankroll to repay this debt.", "debt_id": debt_id}
	if payment == balance and _pawn_return_blocked(run, debt_data):
		return {"ok": false, "message": PAWN_RETURN_BLOCKED, "debt_id": debt_id}
	run.change_bankroll(-payment)
	balance -= payment
	debt_data["balance"] = balance
	var paid_off := balance <= 0
	var message := "Paid %d toward %s." % [payment, _debt_lender_label(debt_data)]
	if paid_off:
		message = _settle_paid_debt(run, index, debt_data, payment)
	else:
		run.debt[index] = debt_data
		run.log_story({
			"type": "debt_payment",
			"debt_id": str(debt_data.get("id", debt_id)),
			"lender_id": str(debt_data.get("lender_id", "")),
			"bankroll_delta": -payment,
			"balance": balance,
			"message": message,
		})
	run._refresh_economy()
	return {
		"ok": true,
		"message": message,
		"debt_id": debt_id,
		"paid_off": paid_off,
		"payment": payment,
		"balance": balance,
	}


static func discounted_debt_settlement_preview(run: RunState, discount_percent: int) -> Dictionary:
	var discount := clampi(discount_percent, 0, 90)
	for debt_value in run.debt:
		if typeof(debt_value) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_value as Dictionary
		if bool(debt_data.get("no_collector", false)):
			continue
		if not ["active", "overdue"].has(str(debt_data.get("status", "active"))):
			continue
		if str(debt_data.get("debt_kind", "cash")) == "favor" or _pawn_return_blocked(run, debt_data):
			continue
		var balance := maxi(0, int(debt_data.get("balance", 0)))
		if balance <= 0:
			continue
		var payment := maxi(1, int(ceil(float(balance) * float(100 - discount) / 100.0)))
		return {
			"ok": run.bankroll >= payment,
			"debt_id": str(debt_data.get("id", "")),
			"lender_id": str(debt_data.get("lender_id", "")),
			"balance": balance,
			"payment": payment,
			"discount_percent": discount,
			"reason": "" if run.bankroll >= payment else "The Collector's discount still needs $%d." % payment,
		}
	return {"ok": false, "reason": "No active marker reaches the Collector."}


static func apply_discounted_debt_settlement(run: RunState, preview: Dictionary) -> Dictionary:
	var debt_id := str(preview.get("debt_id", "")).strip_edges()
	var index := run._debt_index(debt_id)
	if index < 0 or typeof(run.debt[index]) != TYPE_DICTIONARY:
		return {"ok": false, "message": "That marker changed before settlement."}
	var debt_data := (run.debt[index] as Dictionary).duplicate(true)
	var balance := maxi(0, int(debt_data.get("balance", 0)))
	var payment := maxi(0, int(preview.get("payment", 0)))
	if balance != int(preview.get("balance", -1)) or payment <= 0 or run.bankroll < payment:
		return {"ok": false, "message": "That marker no longer matches the quoted settlement."}
	if _pawn_return_blocked(run, debt_data):
		return {"ok": false, "message": PAWN_RETURN_BLOCKED}
	var message := _settle_paid_debt(run, index, debt_data, payment)
	run.narrative_flags["debt_court_last_debt_id"] = debt_id
	run.narrative_flags["debt_court_last_discount_percent"] = clampi(int(preview.get("discount_percent", 0)), 0, 90)
	run._refresh_economy(true)
	return {
		"ok": true,
		"message": message,
		"debt_id": debt_id,
		"balance": balance,
		"payment": payment,
		"discount_percent": int(run.narrative_flags.get("debt_court_last_discount_percent", 0)),
	}


static func lender_hook_status(run: RunState, lender_data: Dictionary) -> Dictionary:
	var lender_id := str(lender_data.get("id", ""))
	var lender_type := str(lender_data.get("lender_type", ""))
	var status := {
		"available": true,
		"disabled_reason": "",
		"active_debt": false,
		"availability_class": RunState.AVAILABILITY_AVAILABLE,
	}
	if lender_data.is_empty() or lender_id.is_empty():
		return RunState._unavailable_hook(status, "Lender is not available here.")
	var availability := JsonCoerceScript._copy_dict(lender_data.get("availability", {}))
	var single_use_flag := str(availability.get("single_use_flag", ""))
	if not single_use_flag.is_empty() and bool(run.narrative_flags.get(single_use_flag, false)):
		var paid_count := _lender_paid_count(run, lender_id)
		if paid_count <= 0:
			return RunState._unavailable_hook(status, "That one-time lender has already helped this run.")
	var tier_min := maxi(0, int(availability.get("tier_min", availability.get("min_tier", 0))))
	if tier_min > 0 and int(run.current_environment.get("tier", 1)) < tier_min:
		return RunState._unavailable_hook(status, "This lender only works higher up the circuit.")
	var required_flags := JsonCoerceScript._copy_dict(availability.get("requires_flags", {}))
	for key in required_flags.keys():
		if run.narrative_flags.get(str(key), null) != required_flags[key]:
			return RunState._unavailable_hook(status, str(availability.get("condition_text", "A condition for this lender is not met.")))
	for flag_id in JsonCoerceScript._copy_array(availability.get("blocked_by_flags", [])):
		if bool(run.narrative_flags.get(str(flag_id), false)):
			return RunState._unavailable_hook(status, "This lender will not answer again.")
	var current_location_id := _lender_location_key(run)
	if lender_id == RunState.CREW_LENDER_ID or lender_type == "favor_crew":
		var crew_status := run._crew_lender_repeat_status(current_location_id)
		if not bool(crew_status.get("available", true)):
			return crew_status
		return status
	else:
		var paid_environment_id := str(run.narrative_flags.get(_lender_paid_environment_key(lender_id), ""))
		if not current_location_id.is_empty() and paid_environment_id == current_location_id:
			return RunState._unavailable_hook(status, "They will offer more the next time you see them.", RunState.AVAILABILITY_TRANSIENT_BLOCKED)
	for debt_entry in run.debt:
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		if str(debt_data.get("lender_id", "")) != lender_id:
			continue
		if lender_type == "pawn":
			continue
		var debt_status := str(debt_data.get("status", "active"))
		if debt_status == "active" or debt_status == "overdue" or debt_status == "favor_due":
			status["active_debt"] = true
			return RunState._unavailable_hook(status, "You already owe this lender.", RunState.AVAILABILITY_TRANSIENT_BLOCKED)
	return status


static func lender_repayment_status(run: RunState, lender_id: String) -> Dictionary:
	var status := {
		"available": false,
		"enabled": false,
		"disabled_reason": "No active loan to repay.",
		"debt_id": "",
		"payoff_amount": 0,
	}
	for debt_entry in run.debt:
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		if str(debt_data.get("lender_id", "")) != lender_id:
			continue
		var debt_status := str(debt_data.get("status", "active"))
		if debt_status != "active" and debt_status != "overdue":
			continue
		var debt_kind := str(debt_data.get("debt_kind", "cash"))
		if debt_kind == "favor":
			status["available"] = false
			status["disabled_reason"] = "The Crew wants favors, not a cash payoff."
			return status
		var balance := maxi(0, int(debt_data.get("balance", 0)))
		status["available"] = true
		status["debt_id"] = str(debt_data.get("id", ""))
		status["payoff_amount"] = balance
		if _pawn_return_blocked(run, debt_data):
			status["disabled_reason"] = PAWN_RETURN_BLOCKED
		elif balance <= 0 or run.bankroll >= balance:
			status["enabled"] = true
			status["disabled_reason"] = ""
		else:
			status["disabled_reason"] = "Need $%d to settle this loan." % balance
		return status
	return status


static func resolve_lender_favor(run: RunState, lender_id: String, resolution: String) -> Dictionary:
	var clean_lender := lender_id.strip_edges()
	var clean_resolution := resolution.strip_edges().to_lower()
	if clean_lender.is_empty() or not ["honored", "refused"].has(clean_resolution):
		return {"ok": false, "message": "That favor cannot be resolved."}
	for index in range(run.debt.size() - 1, -1, -1):
		if typeof(run.debt[index]) != TYPE_DICTIONARY:
			continue
		var debt_data := (run.debt[index] as Dictionary).duplicate(true)
		if str(debt_data.get("lender_id", "")) != clean_lender:
			continue
		if not ["active", "overdue", "favor_due"].has(str(debt_data.get("status", "active"))):
			continue
		if clean_resolution == "honored":
			run.debt.remove_at(index)
			_mark_lender_repaid(run, clean_lender)
			run.narrative_flags["debt_favor_owed"] = false
			run._refresh_economy(true)
			return {"ok": true, "resolution": clean_resolution, "debt_id": str(debt_data.get("id", "")), "message": "The favor closes the soft note."}
		debt_data["status"] = "active"
		debt_data["default_consequence"] = "forced_repayment"
		debt_data["turns_remaining"] = 2
		debt_data["deadline_turns"] = 2
		run.debt[index] = debt_data
		run.narrative_flags["debt_favor_owed"] = false
		run._refresh_economy(true)
		return {"ok": true, "resolution": clean_resolution, "debt_id": str(debt_data.get("id", "")), "message": "The favor becomes an ordinary note. Two ticks."}
	return {"ok": false, "message": "No favor from that lender is waiting."}


static func pawn_tickets_for_lender(run: RunState, lender_id: String) -> Array:
	var result: Array = []
	for debt_entry in run.debt:
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		if str(debt_data.get("lender_id", "")) != lender_id:
			continue
		if str(debt_data.get("debt_kind", "cash")) != "pawn":
			continue
		var debt_status := str(debt_data.get("status", "active"))
		if debt_status != "active" and debt_status != "overdue":
			continue
		var balance := maxi(0, int(debt_data.get("balance", 0)))
		var reason := "" if run.bankroll >= balance else "Need $%d to buy back this ticket." % balance
		if _pawn_return_blocked(run, debt_data):
			reason = PAWN_RETURN_BLOCKED
		result.append({
			"debt_id": str(debt_data.get("id", "")),
			"item_id": str(debt_data.get("collateral_item_id", "")),
			"item_name": str(debt_data.get("collateral_item_name", debt_data.get("collateral_item_id", ""))),
			"principal": maxi(0, int(debt_data.get("principal", balance))),
			"redemption_fee": maxi(0, int(debt_data.get("redemption_fee", 0))),
			"payoff_amount": balance,
			"turns_remaining": maxi(0, int(debt_data.get("turns_remaining", debt_data.get("deadline_turns", 0)))),
			"status": debt_status,
			"enabled": reason.is_empty(),
			"disabled_reason": reason,
		})
	return result


static func advance_debt_clocks(run: RunState, amount: int) -> void:
	if amount <= 0 or run.debt.is_empty():
		return
	var debt_clock_changed := false
	for index in range(run.debt.size() - 1, -1, -1):
		if index >= run.debt.size() or typeof(run.debt[index]) != TYPE_DICTIONARY:
			continue
		var debt_data := (run.debt[index] as Dictionary).duplicate(true)
		if str(debt_data.get("debt_kind", "")) == "casino_marker" or bool(debt_data.get("no_default", false)):
			continue
		var status := str(debt_data.get("status", "active"))
		if status == "active":
			var remaining := int(debt_data.get("turns_remaining", debt_data.get("deadline_turns", 0)))
			if remaining <= 0:
				_apply_debt_default(run, index, false)
				debt_clock_changed = true
				continue
			remaining = maxi(0, remaining - amount)
			debt_data["turns_remaining"] = remaining
			run.debt[index] = debt_data
			debt_clock_changed = true
			if remaining <= 0:
				_apply_debt_default(run, index, false)
		elif status == "overdue" or status == "favor_due":
			_tick_recurring_debt_pressure(run, index, debt_data, amount)
			debt_clock_changed = true
	if debt_clock_changed:
		run._mark_money_changed()


static func _tick_recurring_debt_pressure(run: RunState, index: int, debt_data: Dictionary, amount: int) -> void:
	var next_pressure := int(debt_data.get("next_pressure_turns", debt_data.get("nag_interval_turns", 3)))
	next_pressure -= amount
	if next_pressure > 0:
		debt_data["next_pressure_turns"] = next_pressure
		run.debt[index] = debt_data
		return
	var consequence := str(debt_data.get("default_consequence", ""))
	var interval := maxi(1, int(debt_data.get("nag_interval_turns", 3)))
	debt_data["next_pressure_turns"] = interval
	run.debt[index] = debt_data
	match consequence:
		"family_nag":
			run.narrative_flags["brother_in_law_recurring_nag"] = int(run.narrative_flags.get("brother_in_law_recurring_nag", 0)) + 1
			run.log_story({
				"type": "debt_default_pressure",
				"debt_id": str(debt_data.get("id", "")),
				"lender_id": str(debt_data.get("lender_id", "")),
				"message": "Your brother-in-law calls again. The family version of interest compounds out loud.",
			})
		"crew_favor_due":
			if run.delivery_has_active_run():
				run.narrative_flags["crew_favor_pending"] = false
			elif run.crew_package_solicitation_available():
				run.narrative_flags["crew_favor_pending"] = true
				run.log_story({
					"type": "debt_favor_due",
					"debt_id": str(debt_data.get("id", "")),
					"lender_id": str(debt_data.get("lender_id", "")),
					"message": "The Crew's favor is still waiting on their clock.",
				})
		_:
			run.log_story({
				"type": "debt_default_pressure",
				"debt_id": str(debt_data.get("id", "")),
				"lender_id": str(debt_data.get("lender_id", "")),
				"message": "%s keeps pressing the debt." % _debt_lender_label(debt_data),
			})


static func apply_debt_item_modifiers_to_new_debt(run: RunState, debt_data: Dictionary) -> void:
	if str(debt_data.get("debt_kind", "")) == "casino_marker":
		return
	if str(debt_data.get("status", "active")) != "active":
		return
	var grace_bonus := run.item_effect_total("debt_grace_turns")
	if grace_bonus <= 0:
		return
	var deadline := maxi(0, int(debt_data.get("deadline_turns", 0)))
	var remaining := maxi(0, int(debt_data.get("turns_remaining", deadline)))
	if deadline <= 0 and remaining <= 0:
		return
	debt_data["deadline_turns"] = maxi(0, deadline + grace_bonus)
	debt_data["turns_remaining"] = maxi(0, remaining + grace_bonus)


static func _apply_debt_default(run: RunState, index: int, manual: bool = false) -> Dictionary:
	if index < 0 or index >= run.debt.size() or typeof(run.debt[index]) != TYPE_DICTIONARY:
		return {"ok": false, "message": "Debt is not active."}
	var debt_data := (run.debt[index] as Dictionary).duplicate(true)
	var consequence := str(debt_data.get("default_consequence", "favor_owed"))
	var message := ""
	match consequence:
		"collateral_forfeit":
			var item_name := str(debt_data.get("collateral_item_name", debt_data.get("collateral_item_id", "the collateral")))
			run.add_sals_forfeited_item(str(debt_data.get("collateral_item_id", "")))
			run.narrative_flags["sals_pawn_defaulted"] = true
			run.debt.remove_at(index)
			message = "Sal keeps %s. The loan is over." % item_name
			run.log_story(_debt_story_entry("debt_default", debt_data, message))
		"crew_favor_due":
			debt_data["status"] = "favor_due"
			debt_data["turns_remaining"] = 0
			debt_data["next_pressure_turns"] = maxi(1, int(debt_data.get("nag_interval_turns", 2)))
			run.narrative_flags["crew_favor_pending"] = true
			run.debt[index] = debt_data
			message = "The Crew calls in a favor. Their clock, their terms."
			run.log_story(_debt_story_entry("debt_favor_due", debt_data, message))
		"family_nag":
			debt_data["status"] = "overdue"
			debt_data["turns_remaining"] = 0
			debt_data["next_pressure_turns"] = maxi(1, int(debt_data.get("nag_interval_turns", 3)))
			run.narrative_flags["brother_in_law_late"] = true
			var scar_flag := str(debt_data.get("late_scar_flag", "brother_in_law_story_scar"))
			if not scar_flag.is_empty():
				run.narrative_flags[scar_flag] = true
			run.debt[index] = debt_data
			message = "Your brother-in-law starts calling it family history instead of a loan."
			run.log_story(_debt_story_entry("debt_default", debt_data, message))
		"forced_repayment":
			var balance := maxi(0, int(debt_data.get("balance", 0)))
			var forced_payment := mini(balance, maxi(0, int(floor(float(run.bankroll) / 3.0))))
			if forced_payment > 0:
				run.change_bankroll(-forced_payment, true)
				balance -= forced_payment
			var heat_delta := maxi(0, (6 if manual else 4) + run.item_effect_total("debt_default_heat_delta"))
			run.add_suspicion("debt_default:%s" % str(debt_data.get("lender_id", "")), heat_delta, "debt", true, {"environment_id": str(run.current_environment.get("id", ""))}, true)
			if balance <= 0:
				run.debt.remove_at(index)
				message = "%s takes a forced payment and clears the note." % _debt_lender_label(debt_data)
			else:
				debt_data["balance"] = balance
				debt_data["status"] = "overdue"
				debt_data["turns_remaining"] = 0
				debt_data["next_pressure_turns"] = 2
				run.debt[index] = debt_data
				message = "%s forces a payment and leaves the rest hanging." % _debt_lender_label(debt_data)
			run.log_story(_debt_story_entry("debt_default", debt_data, message, -forced_payment, heat_delta))
		_:
			debt_data["status"] = "overdue"
			debt_data["turns_remaining"] = 0
			run.narrative_flags["debt_favor_owed"] = true
			run.debt[index] = debt_data
			message = "%s turns the late note into a favor owed." % _debt_lender_label(debt_data)
			run.log_story(_debt_story_entry("debt_default", debt_data, message))
	run._refresh_economy(true)
	return {
		"ok": true,
		"message": message,
		"debt_id": str(debt_data.get("id", "")),
		"consequence": consequence,
	}


static func _settle_paid_debt(run: RunState, index: int, debt_data: Dictionary, payment: int) -> String:
	var lender_id := str(debt_data.get("lender_id", ""))
	var message := "Paid off %s." % _debt_lender_label(debt_data)
	var debt_kind := str(debt_data.get("debt_kind", "cash"))
	if debt_kind == "pawn":
		var collateral_item_id := str(debt_data.get("collateral_item_id", ""))
		var collateral_item_name := str(debt_data.get("collateral_item_name", collateral_item_id))
		if not collateral_item_id.is_empty():
			RunState.ItemGrants.grant(run, collateral_item_id, "returned")
		message = "Redeemed %s from Sal's pawn envelope." % collateral_item_name
	elif lender_id == "brother_in_law" and int(debt_data.get("turns_remaining", 0)) > 0:
		var goodwill_flag := str(debt_data.get("early_repay_flag", "brother_in_law_goodwill"))
		if not goodwill_flag.is_empty():
			run.narrative_flags[goodwill_flag] = true
		message = "Paid your brother-in-law early enough to become a story he tells nicely."
	_mark_lender_repaid(run, lender_id)
	var heat_reduction := mini(RunState.LENDER_REPAY_HEAT_REDUCTION, run.suspicion_level())
	if heat_reduction > 0:
		SecurityPressure.decrease_current_suspicion(run, heat_reduction)
	run.debt.remove_at(index)
	run.log_story({
		"type": "debt_paid",
		"debt_id": str(debt_data.get("id", "")),
		"lender_id": lender_id,
		"bankroll_delta": -payment,
		"suspicion_delta": -heat_reduction,
		"collateral_item_id": str(debt_data.get("collateral_item_id", "")),
		"message": message,
	})
	return message


static func merge_stackable_debt(run: RunState, debt_entry: Dictionary) -> bool:
	if str(debt_entry.get("lender_id", "")) != RunState.CREW_LENDER_ID:
		return false
	if str(debt_entry.get("debt_kind", "")) != "favor":
		return false
	for index in range(run.debt.size()):
		if typeof(run.debt[index]) != TYPE_DICTIONARY:
			continue
		var existing := (run.debt[index] as Dictionary).duplicate(true)
		if str(existing.get("lender_id", "")) != RunState.CREW_LENDER_ID:
			continue
		if str(existing.get("debt_kind", "")) != "favor":
			continue
		var debt_status := str(existing.get("status", "active"))
		if debt_status != "active" and debt_status != "overdue" and debt_status != "favor_due":
			continue
		existing["balance"] = maxi(0, int(existing.get("balance", 0))) + maxi(0, int(debt_entry.get("balance", 0)))
		existing["status"] = "active"
		existing["deadline_turns"] = maxi(int(existing.get("deadline_turns", 0)), int(debt_entry.get("deadline_turns", 0)))
		existing["turns_remaining"] = maxi(int(existing.get("turns_remaining", 0)), int(debt_entry.get("turns_remaining", 0)))
		existing["loan_count"] = maxi(1, int(existing.get("loan_count", 1))) + maxi(1, int(debt_entry.get("loan_count", 1)))
		existing["source_location_ids"] = unique_lender_source_locations(existing, debt_entry)
		run.debt[index] = existing
		return true
	return false


static func unique_lender_source_locations(first: Dictionary, second: Dictionary) -> Array:
	var result: Array = []
	var lookup := {}
	for source in [first, second]:
		var source_dict := source as Dictionary
		for location_value in JsonCoerceScript._copy_array(source_dict.get("source_location_ids", [])):
			var location_id := str(location_value)
			if location_id.is_empty() or lookup.has(location_id):
				continue
			lookup[location_id] = true
			result.append(location_id)
		var single_location_id := str(source_dict.get("source_location_id", ""))
		if not single_location_id.is_empty() and not lookup.has(single_location_id):
			lookup[single_location_id] = true
			result.append(single_location_id)
	return result


static func _mark_lender_repaid(run: RunState, lender_id: String) -> void:
	if lender_id.is_empty():
		return
	var count_key := _lender_paid_count_key(lender_id)
	run.narrative_flags[count_key] = maxi(0, int(run.narrative_flags.get(count_key, 0))) + 1
	var location_id := _lender_location_key(run)
	if not location_id.is_empty():
		run.narrative_flags[_lender_paid_environment_key(lender_id)] = location_id


static func _lender_paid_count(run: RunState, lender_id: String) -> int:
	if lender_id.is_empty():
		return 0
	return maxi(0, int(run.narrative_flags.get(_lender_paid_count_key(lender_id), 0)))


static func _lender_paid_count_key(lender_id: String) -> String:
	return "lender_%s_paid_count" % lender_id


static func _lender_paid_environment_key(lender_id: String) -> String:
	return "lender_%s_paid_environment_id" % lender_id


static func _lender_location_key(run: RunState) -> String:
	var environment_id := str(run.current_environment.get("id", "")).strip_edges()
	if not environment_id.is_empty():
		return environment_id
	environment_id = str(run.current_environment.get("world_node_id", "")).strip_edges()
	if not environment_id.is_empty():
		return environment_id
	return str(run.current_environment.get("archetype_id", "")).strip_edges()


static func _debt_lender_label(debt_data: Dictionary) -> String:
	return str(debt_data.get("lender_id", debt_data.get("id", "debt"))).replace("_", " ").capitalize()


static func _debt_story_entry(entry_type: String, debt_data: Dictionary, message: String, bankroll_delta: int = 0, suspicion_delta: int = 0) -> Dictionary:
	return {
		"type": entry_type,
		"debt_id": str(debt_data.get("id", "")),
		"lender_id": str(debt_data.get("lender_id", "")),
		"debt_kind": str(debt_data.get("debt_kind", "")),
		"balance": int(debt_data.get("balance", 0)),
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"message": message,
	}
