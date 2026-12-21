extends RefCounted

const Rules := preload("res://scripts/games/craps/craps_rules.gd")
const PASS_OPENING := ["7 or 11 wins", "2, 3 or 12 loses", "Other totals set the point.", "Roll it again before 7."]
const DONT_OPENING := ["2 or 3 wins. 12 ties.", "7 or 11 loses.", "12 ties. After a point,", "you want 7 first."]
const QUICK_BETS := [
	{"id": "pass_line", "label": "Pass Line", "risk": "LOW", "multiple": 1},
	{"id": "field", "label": "Field", "risk": "MEDIUM", "multiple": 2},
	{"id": "any_seven", "label": "Any Seven", "risk": "HIGH", "multiple": 5},
]


static func amount(value: int, currency: String) -> String:
	return "$%d" % value if currency == "cash" else "%d chip%s" % [value, "" if value == 1 else "s"]


# Quick bets use the posted minimum as a base and the same validation as the felt.
static func quick_bet(index: int, table: Dictionary, pending: Dictionary, needs_line: bool, available: int, targets: Array) -> Dictionary:
	var preset: Dictionary = QUICK_BETS[index]
	var bet_id: String = preset.id
	var minimum := int(table.table_minimum)
	var amount := mini(minimum * int(preset.multiple), int(table.table_maximum))
	var pass_amount := minimum if needs_line and bet_id != "pass_line" else 0
	var additions := {bet_id: amount}
	if pass_amount > 0:
		additions["pass_line"] = pass_amount
	var rules: Dictionary = table.rules
	var reason := ""
	var goal := ""
	if bet_id == "field":
		var totals: Array[int] = []
		for total: String in rules.get("field_payouts", {}):
			totals.append(int(total))
		totals.sort()
		goal = "Win on " + ", ".join(PackedStringArray(totals))
	elif bet_id == "any_seven":
		goal = "Only 7 wins  ·  Pays 4:1"
	for id: String in additions:
		if not targets.any(func(target: Dictionary) -> bool: return target.id == id):
			reason = "Unavailable at this table"
			break
		var validation := Rules.can_place_bet(id, int(additions[id]), table, pending, rules)
		if not bool(validation.ok):
			reason = "Next hand" if id == "pass_line" and int(table.point) > 0 else str(validation.message)
			break
	if reason.is_empty() and Rules.pending_wager_total(pending) + amount + pass_amount > available:
		reason = "Not enough funds"
	return {"id": bet_id, "label": preset.label, "risk": preset.risk, "amount": amount,
		"pass_amount": pass_amount, "goal": goal, "additions": additions, "reason": reason}


static func quick_bet_result(bet: Dictionary, receipt_data: Dictionary, projected: Dictionary, currency: String) -> Dictionary:
	if receipt_data.is_empty():
		return {}
	var label: String = bet.label
	if receipt_data.get("known_wagers", true):
		for row: Dictionary in receipt_data.rows:
			if row.label != label:
				continue
			match str(row.outcome):
				"win":
					if not row.has("profit"):
						return {"kind": "win", "text": row.text}
					return {"kind": "win", "text": "Won +" + amount(int(row.profit), currency) + " + stake back"}
				"loss":
					return {"kind": "loss", "text": "Lost " + amount(int(row.stake), currency) if row.has("stake") else row.text}
				"push", "refund":
					return {"kind": "return", "text": "Stake returned"}
				"working":
					return {"kind": "working", "text": amount(int(row.stake), currency) + " still in play" if row.has("stake") else "Still in play"}
			break
	var preview: Dictionary = projected.get(label, {})
	match str(preview.get("outcome", "")):
		"win":
			return {"kind": "win", "text": "Would win +" + amount(int(preview.profit), currency)}
		"loss":
			return {"kind": "loss", "text": "Would lose " + amount(int(preview.stake), currency)}
		"working":
			return {"kind": "working", "text": "Would stay in play"}
	return {}


static func offer_pass(state: Dictionary) -> bool:
	if int(state.point) != 0:
		return false
	var pending: Dictionary = state.craps_pending_bets
	if state.player_is_shooter:
		return not pending.has("pass_line") and not pending.has("dont_pass")
	return pending.is_empty() and int(state.at_risk_working_stake) == 0


static func quick_open(state: Dictionary) -> bool:
	return (offer_pass(state) and state.craps_pending_bets.is_empty()
		and int(state.at_risk_working_stake) == 0 and str(state.craps_table_practice.gear).is_empty())


static func stake_warning(state: Dictionary) -> String:
	var left := int(state.available_funds) - int(state.total_wager_cost)
	var minimum := int(state.table_minimum)
	if left < minimum:
		if not state.craps_pending_bets.is_empty() and int(state.available_funds) >= minimum:
			return "Undo a bet to free funds"
		return "Need " + amount(minimum, state.currency) + " to bet"
	if int(state.selected_chip) < minimum:
		return "Minimum is " + amount(minimum, state.currency)
	if int(state.selected_chip) > mini(left, int(state.table_maximum)):
		return "Choose a smaller stake"
	return ""


static func pass_line(state: Dictionary, point: int, in_flight := false) -> Dictionary:
	var currency := str(state.currency)
	var pending: Dictionary = state.craps_pending_bets
	var live := int(state.at_risk_working_stake)
	var total := live + int(state.total_wager_cost)
	var with_line := int(pending.get("pass_line", 0)) + int(state.working_bets.get("pass_line", 0))
	var against := int(pending.get("dont_pass", 0)) + int(state.working_bets.get("dont_pass", 0))
	var balance := amount(total, currency) + " in play"
	if int(state.total_wager_cost) > 0:
		balance = amount(int(state.total_wager_cost), currency) + " ready"
		if live > 0:
			balance += "  +  " + amount(live, currency) + " in play"
	if offer_pass(state) and not in_flight:
		var first: bool = state.last_roll.is_empty()
		var next := "Pick a quick bet or place chips on the felt."
		if not quick_open(state):
			next = "Add Pass Line or Don't Pass to shoot."
		elif not state.player_is_shooter:
			next = "Pick a quick bet or watch the shooter."
		var warning := stake_warning(state)
		if not warning.is_empty():
			next = warning
		return _lesson("FIRST HAND" if first else "NEXT HAND   /   FIRST ROLL", "Pass Line", PASS_OPENING, next, ["7   11", "2   3   12"])
	if with_line > 0 and against > 0:
		return _lesson("BOTH LINES", "Point is %d" % point if point > 0 else "First roll", [
			"Pass Line   " + amount(with_line, currency), "Don't Pass   " + amount(against, currency),
			"Each bet settles separately.",
		], balance)
	if with_line + against == 0:
		if total == 0:
			return _lesson("NO BET", "Watching the roll", [
				"The point is %d." % point if point > 0 else "First roll of the hand.", "Watch the shooter or tap", "a side bet on the felt.",
			], "No stake on this roll.")
		return _lesson("YOUR BETS", "Point is %d" % point if point > 0 else "First roll", [
			amount(total, currency) + " on the table", "Each bet has its own goal.", "See results after the roll.",
		], balance)
	var opposite := against > 0
	var line := "Don't Pass" if opposite else "Pass Line"
	var stake := amount(with_line + against, currency)
	if point > 0:
		var win := 7 if opposite else point
		var lose := point if opposite else 7
		var title := "Roll %d before %d" % [win, lose]
		return _lesson(line.to_upper() + "   /   " + stake, title, [
			"%d wins" % win, "%d loses" % lose, "Other rolls keep your", "line bet in play.",
		], balance if not pending.is_empty() else balance + "   ·   Roll again with the same bet.", [str(win), str(lose)])
	var lines := DONT_OPENING if opposite else PASS_OPENING
	var opening := line if in_flight else line + " ready"
	return _lesson("COME-OUT ROLL", opening, lines, balance + "   ·   Roll the dice or undo your bet.",
		["2   3", "7   11"] if opposite else ["7   11", "2   3   12"])


# A stake moving onto the felt or coming back is neither profit nor loss.
static func net(receipt_data: Dictionary) -> int:
	return int(receipt_data.get("won", 0)) - int(receipt_data.get("lost", 0)) + int(receipt_data.get("adjustment", 0))


static func outcome(data: Dictionary) -> Dictionary:
	var change := net(data)
	var value := amount(absi(change), str(data.get("currency", "chips")))
	if not data.get("known_wagers", true):
		return {"kind": "unknown", "text": "Last roll"}
	if change > 0:
		return {"kind": "win", "text": "You won +" + value}
	if change < 0:
		return {"kind": "loss", "text": "You lost " + value}
	if int(data.won) > 0 or int(data.lost) > 0:
		return {"kind": "even", "text": "You broke even"}
	if int(data.returned) > 0:
		return {"kind": "return", "text": "Stake returned"}
	if int(data.working) > 0:
		return {"kind": "working", "text": "Still in play"}
	return {"kind": "watch", "text": "No bet"}


static func roll_message(data: Dictionary) -> String:
	return "Rolled %d. %s. %s." % [data.total, outcome(data).text, str(data.call).trim_suffix(".")]


static func result(state: Dictionary) -> Dictionary:
	var recorded: Dictionary = state.get("craps_roll_receipt", {})
	if not recorded.is_empty():
		return recorded
	return legacy_receipt(state.last_roll, state.last_result, state.get("working_bet_rows", []), str(state.get("currency", "chips")))


static func legacy_receipt(roll: Dictionary, last_result: Dictionary, working: Array, currency := "chips") -> Dictionary:
	if roll.is_empty():
		return {}
	var action := str(last_result.get("action_id", "roll_craps"))
	if last_result.is_empty() or action not in ["roll_craps", "dice_switching", "dice_setting"]:
		var older := receipt(roll, {}, [], 0, 0, 0, currency)
		older["known_wagers"] = false
		return older
	return receipt(roll, last_result, working, 0, 0, 0, currency)


static func visible_result(state: Dictionary, landed: bool) -> Dictionary:
	if landed:
		return result(state)
	return state.get("craps_prior_receipt", {})


static func receipt(roll: Dictionary, last_result: Dictionary, working: Array, staged := 0, bonus := 0, adjustment := 0, currency := "chips") -> Dictionary:
	if roll.is_empty():
		return {}
	var dice: Array = roll.get("dice", [])
	var total := int(roll.get("total", 0))
	var point_before := int(roll.get("point_before", 0))
	var point_after := int(roll.get("point_after", 0))
	var headline := "Point %d stays on" % point_after if point_before > 0 else "First roll of the hand"
	if point_before > 0 and total == point_before:
		headline = "%d came before 7" % total
	elif point_before > 0 and total == 7:
		headline = "7 came before %d" % point_before
	elif point_before == 0 and point_after > 0:
		headline = "%d sets the point" % point_after
	var bets: Array = last_result.get("bet_results", [])
	var accounting := Rules.wager_accounting(bets)
	var rows: Array[Dictionary] = []
	var described := {}
	for bet: Dictionary in bets:
		var label := str(bet.get("label", "Wager"))
		var stake := int(bet.get("stake", 0))
		var profit := int(bet.get("profit", 0))
		var outcome := str(bet.get("outcome", ""))
		var text := ""
		match outcome:
			"win":
				text = "Won %d + %d stake back" % [profit, stake]
			"loss":
				text = "Lost %d %s" % [stake, currency]
			"push", "refund":
				text = "%d %s returned" % [stake, currency]
			"win_working":
				text = "Won %d / %d still on felt" % [profit, stake]
				described[_wager_label(label)] = true
			"off":
				text = "Off this roll / %d stays" % stake
				described[_wager_label(label)] = true
			_:
				if outcome.begins_with("moved_"):
					var number := outcome.trim_prefix("moved_")
					text = "%d %s moved to %s" % [stake, currency, number]
					described[_wager_label(label + " " + number)] = true
		if not text.is_empty():
			rows.append({"label": label, "text": text, "outcome": outcome, "stake": stake, "profit": profit,
				"reason": _payout_reason(label, outcome, total, point_before)})
	var live := 0
	for wager: Dictionary in working:
		var stake := int(wager.get("stake", 0))
		var label := str(wager.get("label", "Wager"))
		live += stake
		if not described.has(_wager_label(label)):
			rows.append({"label": label, "text": "%d %s stay on felt" % [stake, currency], "outcome": "working", "stake": stake})
	if bonus != 0:
		rows.append({"label": "Win bonus", "text": (("+" if bonus > 0 else "") + "%d %s") % [bonus, currency], "outcome": "win", "reason": "Your win bonus applied to this payout."})
	if adjustment != 0:
		rows.append({"label": "Cheat adjustment", "text": (("+" if adjustment > 0 else "") + "%d %s") % [adjustment, currency], "outcome": "loss" if adjustment < 0 else "win"})
	return {
		"dice": dice.duplicate(), "total": total, "call": headline,
		"paid": int(accounting.payout) + maxi(0, bonus), "returned": int(accounting.returned_stake),
		"won": int(accounting.winnings) + maxi(0, bonus), "lost": int(accounting.lost), "working": live,
		"adjustment": adjustment, "staged": staged, "rows": rows, "known_wagers": true, "currency": currency,
		"switch_outcome": str(last_result.get("skill_outcome", "")),
		"cheat_heat": int(last_result.get("cheat_heat", 0)),
	}


static func _payout_reason(label: String, outcome: String, total: int, point_before: int) -> String:
	if outcome == "push":
		return "The bet tied on %d. Your stake came back." % total
	if outcome == "refund":
		return "The table returned your stake."
	if outcome not in ["win", "win_working"]:
		return ""
	var wager := label.to_lower()
	if wager == "pass line" or wager == "pass odds":
		return "You rolled the point before a 7." if point_before > 0 else "%d wins Pass Line on the come-out roll." % total
	if wager.begins_with("don't pass"):
		return "A 7 came before the point." if point_before > 0 else "%d wins Don't Pass on the come-out roll." % total
	if wager == "field":
		return "%d is one of the Field numbers." % total
	if wager.begins_with("hard "):
		return "Both dice matched to make hard %d." % total
	if wager.begins_with("lay "):
		return "A 7 came before your Lay number."
	if wager.begins_with("come "):
		return "Your Come number hit before a 7."
	if wager.begins_with("don't come "):
		return "A 7 came before your Don't Come number."
	if wager.begins_with("place ") or wager.begins_with("buy ") or wager.begins_with("big "):
		return "The dice hit your number, %d." % total
	return "The roll of %d met this bet's winning condition." % total


static func _wager_label(label: String) -> String:
	return label.to_lower().replace("hardways ", "hard ")


static func _lesson(tag: String, title: String, lines: Array, next: String, totals: Array = []) -> Dictionary:
	return {"tag": tag, "title": title, "lines": lines, "next": next, "totals": totals}
