extends RefCounted

const POCKET := "scratch_ticket_wallet"
const FILED := "scratch_filed_keepsakes"


static func copy_key(run_token: String, ticket: Dictionary) -> String:
	return str(ticket.get("copy_id", "%s/%s" % [run_token, ticket.get("id", "")]))


static func spent(ticket: Dictionary) -> bool:
	if ticket.get("paid", false):
		return true
	var finished: bool = ticket.get("settled", false) or ticket.get("mask_compacted", false)
	return finished and int(ticket.get("payout", 0)) <= 0


static func put(flags: Dictionary, id: String, ticket: Dictionary) -> void:
	var pocket: Dictionary = flags.get(POCKET, {})
	var filed: Dictionary = flags.get(FILED, {})
	if spent(ticket):
		pocket.erase(id)
		if not filed.get(id, {}).get("paid", false):
			filed[id] = ticket
		flags[FILED] = filed
	elif not filed.has(id):
		pocket[id] = ticket
	flags[POCKET] = pocket


static func restore(flags: Dictionary, origins: Dictionary, run_token: String) -> bool:
	var pocket: Dictionary = flags.get(POCKET, {})
	var filed: Dictionary = flags.get(FILED, {})
	for id: String in pocket.keys():
		var ticket: Dictionary = pocket[id]
		if spent(ticket):
			put(flags, id, ticket)
		elif filed.has(id):
			pocket.erase(id)
	# Some old saves kept the same winner at the counter after it was cashed.
	for pile: Dictionary in origins.values():
		for winner: Dictionary in pile.get("winner_pile", []):
			if winner.get("paid", false):
				put(flags, copy_key(run_token, winner), winner)
	filed = flags.get(FILED, {})
	if filed.is_empty():
		return false
	var changed_pile := false
	for pile: Dictionary in origins.values():
		var winners: Array = pile.get("winner_pile", [])
		for i in range(winners.size() - 1, -1, -1):
			if filed.has(copy_key(run_token, winners[i])):
				winners.remove_at(i)
				changed_pile = true
	return changed_pile
