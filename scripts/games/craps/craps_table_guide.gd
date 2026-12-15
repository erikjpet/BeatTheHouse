extends RefCounted
## Explain the wager using the current phase and the host's public settlement.

const Rules := preload("res://scripts/games/craps/craps_rules.gd")

static func pass_line(state: Dictionary, point: int) -> Dictionary:
	var currency := str(state.get("currency", "chips"))
	var pending := int(state.craps_pending_bets.get("pass_line", 0))
	var live := int(state.working_bets.get("pass_line", 0))
	if point > 0:
		var context := "%d %s stay on Pass Line." % [live, currency] if live > 0 else "The shooter needs another %d." % point
		return _lesson("POINT IS ON", "Roll %d before 7" % point, [
			"A %d wins Pass Line. A 7 loses." % point, "Other totals keep the hand going.", context,
		], "Throw again" if state.player_is_shooter else "Call the shooter's roll")
	if pending > 0:
		return _lesson("COME-OUT ROLL", "Roll to open", [
			"7 or 11 wins. 2, 3 or 12 loses.", "Any other total becomes the", "point you need to roll again.",
		], "%d %s ready on Pass Line" % [pending, currency])
	return _lesson("FIRST HAND", "Start on Pass Line", [
		"Choose a cash amount." if currency == "cash" else "Choose a chip from the rack.", "Place it on the Pass Line, then", "throw the dice to start a hand.",
	], "Choose a stake and bet" if currency == "cash" else "Choose a chip and bet")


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
		# Pass the dice and take-down actions replace last_result independently.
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
	var headline := "Point %d stays on" % point_after if point_before > 0 else "Come-out roll"
	if point_before > 0 and total == point_before:
		headline = "%d made the point" % total
	elif point_before > 0 and total == 7:
		headline = "Seven out. Dice pass."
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
			rows.append({"label": label, "text": text, "outcome": outcome,
				"reason": _payout_reason(label, outcome, total, point_before)})
	var live := 0
	for wager: Dictionary in working:
		var stake := int(wager.get("stake", 0))
		var label := str(wager.get("label", "Wager"))
		live += stake
		if not described.has(_wager_label(label)):
			rows.append({"label": label, "text": "%d %s stay on felt" % [stake, currency], "outcome": "working"})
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


static func _lesson(tag: String, title: String, lines: Array, next: String) -> Dictionary:
	return {"tag": tag, "title": title, "lines": lines, "next": next}
