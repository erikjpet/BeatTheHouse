extends RefCounted

const POCKET := "scratch_ticket_wallet"
const FILED := "scratch_filed_keepsakes"


static func copy_key(run_token: String, ticket: Dictionary) -> String:
	return str(ticket.get("copy_id", "%s/%s" % [run_token, ticket.get("id", "")]))


static func spent(ticket: Dictionary) -> bool:
	if ticket.get("paid", false):
		return true
	var finished: bool = ticket.get("settled", false) or ticket.get("result_ready", false) or ticket.get("mask_compacted", false)
	return finished and int(ticket.get("payout", 0)) <= 0


static func put(flags: Dictionary, id: String, ticket: Dictionary) -> void:
	var pocket: Dictionary = flags.get(POCKET, {})
	var filed: Dictionary = flags.get(FILED, {})
	if ticket.get("result_ready", false) and not ticket.get("settled", false):
		ticket = _filed_receipt(ticket)
	if spent(ticket):
		pocket.erase(id)
		if not filed.get(id, {}).get("paid", false):
			filed[id] = ticket
		flags[FILED] = filed
	elif filed.has(id):
		pocket.erase(id)
	else:
		pocket[id] = ticket
	flags[POCKET] = pocket


static func _filed_receipt(ticket: Dictionary) -> Dictionary:
	var receipt := RunState._compact_scratch_ticket_receipt(ticket, false)
	receipt.settled = true
	return receipt


static func restore(flags: Dictionary, origins: Dictionary, run_token: String) -> bool:
	var pocket: Dictionary = flags.get(POCKET, {})
	for id: String in pocket.keys():
		var ticket: Dictionary = pocket[id]
		if spent(ticket) or ticket.get("result_ready", false):
			put(flags, id, ticket)
		elif flags.get(FILED, {}).has(id):
			pocket.erase(id)

	# Settled counter receipts identify the physical copy even if its old pocket entry still looks unopened.
	var closed := {}
	for id in pocket:
		if pocket[id].get("settled", false):
			closed[id] = true
	for pile: Dictionary in origins.values():
		for field in ["loser_pile", "winner_pile"]:
			var receipts: Array = pile.get(field, [])
			for index in receipts.size():
				var ticket: Dictionary = receipts[index]
				if str(ticket.get("id", "")).is_empty() and not ticket.has("copy_id"):
					if field == "loser_pile":
						continue
					ticket.id = "%s/receipt/%d" % [pile.origin_key, int(pile.get("redeemed_count", 0)) + index]
				var id := copy_key(run_token, ticket)
				closed[id] = true
				if ticket.get("paid", false) or (field == "loser_pile" and pocket.has(id)):
					put(flags, id, _filed_receipt(ticket))
				elif field == "winner_pile":
					var latest: Dictionary = pocket.get(id, {})
					if latest.get("settled", false):
						ticket.merge(latest, true)
					ticket.settled = true
					pocket.erase(id)
	var filed: Dictionary = flags.get(FILED, {})
	closed.merge(filed)
	var changed_pile := false
	for pile: Dictionary in origins.values():
		var winners: Array = pile.get("winner_pile", [])
		for i in range(winners.size() - 1, -1, -1):
			if winners[i].get("paid", false) or filed.has(copy_key(run_token, winners[i])):
				winners.remove_at(i)
				changed_pile = true
		for field in ["pending_queue", "tray_stack"]:
			var entries: Array = pile.get(field, [])
			var remaining := []
			for ticket: Dictionary in entries:
				if not _recover_finished(ticket, pile, flags, closed, run_token):
					remaining.append(ticket)
			if entries.size() != remaining.size():
				pile[field] = remaining
				changed_pile = true
		if _recover_finished(pile.get("active_ticket", {}), pile, flags, closed, run_token):
			var pending: Array = pile.get("pending_queue", [])
			var next: Dictionary = {} if pending.is_empty() else pending.pop_front()
			pile.active_ticket = next
			pile.penalty_shields_remaining = int(next.get("lucky_penny_assist", 0))
			changed_pile = true
	return changed_pile


# A save can land between revealing the last box and filing the result.
static func _recover_finished(ticket: Dictionary, pile: Dictionary, flags: Dictionary, closed: Dictionary, run_token: String) -> bool:
	if ticket.is_empty():
		return false
	var id := copy_key(run_token, ticket)
	if closed.has(id):
		return true
	if not ticket.get("result_ready", false) and not ticket.get("settled", false) and not ticket.get("paid", false) and not ticket.get("mask_compacted", false):
		return false
	var receipt := _filed_receipt(ticket)
	if not receipt.get("paid", false):
		var field := "winner_pile" if int(receipt.get("payout", 0)) > 0 else "loser_pile"
		pile[field].append(receipt)
	if spent(receipt):
		put(flags, id, receipt)
	else:
		flags.get(POCKET, {}).erase(id)
	closed[id] = true
	return true
