extends RefCounted
## Explain the wager using the current phase and the host's public settlement.

static func pass_line(state: Dictionary, point: int) -> Dictionary:
	var pending := int(state.craps_pending_bets.get("pass_line", 0))
	var live := int(state.working_bets.get("pass_line", 0))
	if point > 0:
		var context := "%d chips stay on Pass Line." % live if live > 0 else "The shooter needs another %d." % point
		return _lesson("POINT IS ON", "Roll %d before 7" % point, [
			"A %d wins Pass Line. A 7 loses." % point, "Other totals keep the hand going.", context,
		], "Throw again" if state.player_is_shooter else "Call the shooter's roll")
	if pending > 0:
		return _lesson("COME-OUT ROLL", "Roll to open", [
			"7 or 11 wins. 2, 3 or 12 loses.", "Any other total becomes the", "point you need to roll again.",
		], "%d chips ready on Pass Line" % pending)
	return _lesson("FIRST HAND", "Start on Pass Line", [
		"Choose a chip from the rack.", "Place it on the Pass Line, then", "throw the dice to start a hand.",
	], "Choose a chip and bet")


static func result(state: Dictionary) -> Dictionary:
	var roll: Dictionary = state.last_roll
	if roll.is_empty():
		return {}
	var total := int(roll.get("total", 0))
	var point_before := int(roll.get("point_before", 0))
	var point_after := int(roll.get("point_after", 0))
	var headline := "Rolled %d" % total
	if point_before > 0 and total == point_before:
		headline = "%d made the point" % total
	elif point_before > 0 and total == 7:
		headline = "Seven-out"
	elif point_before == 0 and point_after > 0:
		headline = "%d sets the point" % point_after
	var paid := int(state.last_payout)
	var returned := int(state.last_returned_stake)
	var lost := 0
	for entry: Dictionary in state.last_result.get("bet_results", []):
		if entry.get("outcome") == "loss":
			lost += int(entry.get("stake", 0))
	var line := "Bets stay in play" if int(state.at_risk_working_stake) > 0 else "Ready for a new hand"
	if paid > 0:
		line = "%d paid (+%d profit)" % [paid, maxi(0, paid - returned)]
	elif lost > 0:
		line = "%d chips lost" % lost
	return {"call": headline, "chips": line, "paid": paid, "lost": lost, "total": total}


static func _lesson(tag: String, title: String, lines: Array, next: String) -> Dictionary:
	return {"tag": tag, "title": title, "lines": lines, "next": next}
