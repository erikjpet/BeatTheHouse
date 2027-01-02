extends RefCounted

const PEEK_FINE := 1.5
const Market := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const Terms := preload("res://scripts/core/scratch_vendor_terms.gd")
const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Wallet := preload("res://scripts/core/tickets/scratch_ticket_wallet.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const EDITIONS := Edition.CURRENT
const TITLES := ["two_fer", "lucky_7s"]
const VINCE_REDEMPTION_FEE := 5
const BIG_WIN_THRESHOLD := 100
const WALLET := Wallet.POCKET
const BINDER := "scratch_vince_binder"


static func copy_key(run: RunState, ticket: Dictionary) -> String:
	return Wallet.copy_key(str(run.narrative_flags.get("scratch_run_token", run.seed_text)), ticket)


static func identify(run: RunState, ticket: Dictionary) -> Dictionary:
	Market.apply_foil_prize(ticket)
	if not ticket.has("copy_id"):
		ticket["copy_id"] = copy_key(run, ticket)
	if not ticket.has("edition"):
		ticket["edition"] = "Original"
		ticket["serial"] = 1 + RunState.text_to_seed(str(ticket["id"])) % 999
	if not ticket.has("type_id"):
		ticket["type_id"] = "unknown_print"
	if not ticket.has("collection"):
		ticket["collection"] = "Roadside Lottery"
	return ticket


static func label(ticket: Dictionary) -> String:
	return "%s · %s #%03d%s%s" % [ticket.get("display_name", "Ticket"), Edition.of(ticket),
		int(ticket.get("serial", 0)), " · Foil" if ticket.get("foil", false) else "", " · Double-struck" if ticket.get("misprint", false) else ""]


static func condition(ticket: Dictionary) -> String:
	if ticket.get("paid", false):
		if ticket.has("redeemed_gold"):
			return "Paid %d gold" % int(ticket.redeemed_gold)
		return "Paid $%d" % int(ticket.get("redeemed_cash", ticket.get("payout", 0)))
	if Wallet.finished(ticket):
		return "Winner $%d" % int(ticket["payout"]) if int(ticket.get("payout", 0)) > 0 else "No prize"
	for region: Dictionary in ticket.get("scratch_regions", []):
		if region.get("revealed", false) or float(region.get("coverage", 0)) > 0 or int(region.get("mask_remaining_units", int(region.get("sample_total", 0)) * 255)) < int(region.get("sample_total", 0)) * 255:
			return "Partly scratched"
	return "Untouched"


static func owned(run: RunState) -> Dictionary:
	var result := wallet_tickets(run)
	for pile: Dictionary in run.portable_ticket_piles.get("scratch_tickets", {}).values():
		for ticket: Dictionary in pile.get("loser_pile", []):
			if not str(ticket.get("id", "")).is_empty():
				result[copy_key(run, ticket)] = ticket
	result.merge(run.narrative_flags.get(Wallet.FILED, {}), true)
	return result


static func wallet_tickets(run: RunState) -> Dictionary:
	var result: Dictionary = {}
	for pile: Dictionary in run.portable_ticket_piles.get("scratch_tickets", {}).values():
		for field in ["active_ticket", "pending_queue", "tray_stack", "winner_pile"]:
			var list: Array = [pile.get(field, {})] if field == "active_ticket" else pile.get(field, [])
			for ticket: Dictionary in list:
				if not str(ticket.get("id", "")).is_empty():
					result[copy_key(run, ticket)] = ticket
	result.merge(run.narrative_flags.get(WALLET, {}), true)
	var filed: Dictionary = run.narrative_flags.get(Wallet.FILED, {})
	for id in result.keys():
		if filed.has(id) or Wallet.spent(result[id]):
			result.erase(id)
	return result


static func discover(run: RunState, ticket: Dictionary) -> void:
	var found: Dictionary = run.narrative_flags.get("scratch_owned_prints", {})
	var key := variant_key(ticket)
	found[key] = {"type_id": ticket.type_id, "edition": Edition.of(ticket), "foil": bool(ticket.get("foil", false)),
		"copy_id": copy_key(run, ticket), "misprint": bool(ticket.get("misprint", false))}
	run.narrative_flags["scratch_owned_prints"] = found


static func variant_key(ticket: Dictionary) -> String:
	return "%s/%s/%s" % [ticket.type_id, Edition.saved_name(Edition.of(ticket)), bool(ticket.get("foil", false))]


static func register_surviving_copies(run: RunState) -> void:
	for ticket: Dictionary in owned(run).values():
		identify(run, ticket)
		discover(run, ticket)
		Market.register_copy(run, ticket, condition(ticket) != "Untouched")


# Machine counters restart at each location. Stamp the physical copy before
# it enters the tray so collecting, inspecting and saving cannot reorder it.
static func record_purchase(run: RunState, ticket: Dictionary) -> void:
	var order := int(run.narrative_flags.get("scratch_purchase_order", 0)) + 1
	run.narrative_flags["scratch_purchase_order"] = order
	ticket.purchase_order = order


static func pocket(run: RunState, ticket: Dictionary) -> void:
	identify(run, ticket)
	if ticket.has("purchase_order"):
		# A print brought from Home can predate this run.
		run.narrative_flags["scratch_purchase_order"] = maxi(int(run.narrative_flags.get("scratch_purchase_order", 0)), int(ticket.purchase_order))
	elif not ticket.has("purchase_cash") and not Wallet.finished(ticket):
		record_purchase(run, ticket)
	discover(run, ticket)
	Market.register_copy(run, ticket, condition(ticket) != "Untouched")
	Wallet.put(run.narrative_flags, ticket.copy_id, ticket)


static func take(run: RunState, id: String) -> Dictionary:
	for key in [Wallet.FILED, WALLET]:
		var copies: Dictionary = run.narrative_flags.get(key, {})
		if copies.has(id):
			var ticket: Dictionary = copies[id]
			copies.erase(id)
			return identify(run, ticket)
	var origins: Dictionary = run.portable_ticket_piles.get("scratch_tickets", {})
	for origin in origins:
		var pile: Dictionary = origins[origin]
		for field in ["tray_stack", "pending_queue", "active_ticket", "winner_pile", "loser_pile"]:
			var list: Array = [pile.get(field, {})] if field == "active_ticket" else pile.get(field, [])
			for index in list.size():
				var ticket: Dictionary = list[index]
				if ticket.is_empty() or copy_key(run, ticket) != id:
					continue
				if field == "active_ticket":
					var waiting: Array = pile.get("pending_queue", [])
					pile[field] = {} if waiting.is_empty() else waiting.pop_front()
				else:
					list.remove_at(index)
				var location := {"world_node_id": pile.get("origin_world_node_id", ""), "id": pile.get("origin_environment_id", ""),
					"archetype_id": pile.get("origin_archetype_id", ""), "display_name": pile.get("origin_name", "")}
				run.remember_portable_ticket_state("scratch_tickets", location, pile)
				run.restore_portable_ticket_piles_to_environment(run.current_environment)
				return identify(run, ticket)
	return {}


# The wallet owns the latest receipt when a legacy save also has a copy in a machine.
static func vince_cash_quote(run: RunState) -> Dictionary:
	if not Terms.at_table(run) or Terms.trip(run) >= 0:
		return {}
	return winner_quote(run, VINCE_REDEMPTION_FEE)


static func _winner_receipt(pile: Dictionary, index: int) -> Dictionary:
	var ticket: Dictionary = pile.winner_pile[index]
	if not str(ticket.get("id", "")).is_empty(): return ticket
	# Looking at a cabinet must not modify a legacy receipt in the player's save.
	var receipt := ticket.duplicate(false)
	receipt.id = "%s/receipt/%d" % [pile.origin_key, int(pile.get("redeemed_count", 0)) + index]
	return receipt


static func winner_quote(run: RunState, fee_per_ticket := 0) -> Dictionary:
	var filed := {}
	for pile: Dictionary in run.portable_ticket_piles.get("scratch_tickets", {}).values():
		var winners: Array = pile.get("winner_pile", [])
		for index in winners.size():
			var ticket := _winner_receipt(pile, index)
			filed[copy_key(run, ticket)] = ticket
	var wallet: Dictionary = run.narrative_flags.get(WALLET, {})
	for id in wallet:
		var ticket: Dictionary = wallet[id]
		if filed.has(id) or ticket.get("settled", false):
			filed[id] = ticket

	var copies := {}
	var amounts := []
	var gross := 0
	var small := 0
	var ids := filed.keys()
	ids.sort()
	for id in ids:
		var ticket: Dictionary = filed[id]
		var prize := int(ticket.get("payout", 0))
		if ticket.get("paid", false) or run.narrative_flags.get(Wallet.FILED, {}).has(id) or prize <= 0:
			continue
		if prize <= fee_per_ticket:
			small += 1
			continue
		copies[id] = ticket
		amounts.append([id, prize])
		gross += prize
	var fee := copies.size() * fee_per_ticket
	return {"copies":copies, "gross":gross, "fee":fee, "net":gross-fee, "small":small,
		"token":JSON.stringify(amounts).sha256_text()}


static func cash_with_vince(run: RunState, token: String) -> String:
	var quote := vince_cash_quote(run)
	if quote.is_empty() or quote.copies.is_empty() or quote.token != token:
		return "Let me count those winners again."
	var heat := file_paid_winners(run, quote, "vince", VINCE_REDEMPTION_FEE)
	run.change_bankroll(quote.net)
	if heat > 0:
		run.add_suspicion("scratch_ticket_redemption", heat)
	run.log_story({"type":"scratch_ticket_redemption", "game_id":"scratch_tickets", "redeemer":"vince",
		"ticket_count":quote.copies.size(), "bankroll_delta":quote.net, "fee":quote.fee, "suspicion_delta":heat})
	return "Here’s your $%d. I took $%d in fees." % [quote.net, quote.fee]


static func file_paid_winners(run: RunState, quote: Dictionary, redeemer: String, fee_per_ticket := 0, record_public_wins := true) -> int:
	var origins: Dictionary = run.portable_ticket_piles.get("scratch_tickets", {})
	for pile: Dictionary in origins.values():
		var winners: Array = pile.get("winner_pile", [])
		var remaining := []
		for index in winners.size():
			var ticket := _winner_receipt(pile, index)
			if not quote.copies.has(copy_key(run, ticket)): remaining.append(ticket)
		if remaining.size() == winners.size():
			continue
		pile["winner_pile"] = remaining
		pile["redeemed_count"] = int(pile.get("redeemed_count", 0)) + winners.size() - remaining.size()
		var location := {"world_node_id":pile.get("origin_world_node_id", ""), "id":pile.get("origin_environment_id", ""),
			"archetype_id":pile.get("origin_archetype_id", ""), "display_name":pile.get("origin_name", "")}
		run.remember_portable_ticket_state("scratch_tickets", location, pile)
	run.restore_portable_ticket_piles_to_environment(run.current_environment)
	var heat := 0
	for winner: Dictionary in quote.copies.values():
		var receipt := winner.duplicate(true)
		var prize := int(receipt.payout)
		receipt.merge({"settled":true, "paid":true, "redeemed_by":redeemer, "redemption_fee":fee_per_ticket,
			"redeemed_cash":prize-fee_per_ticket}, true)
		pocket(run, receipt)
		if record_public_wins and prize >= 10 * maxi(1, int(receipt.get("price", 1))):
			Market.record_public_win(run, receipt.type_id)
		if prize >= BIG_WIN_THRESHOLD:
			heat += 4
	return heat


static func lot(run: RunState, ticket: Dictionary) -> void:
	identify(run, ticket)
	Market.register_copy(run, ticket)
	var binder: Dictionary = run.narrative_flags.get(BINDER, {})
	binder[ticket["copy_id"]] = ticket
	run.narrative_flags[BINDER] = binder
	var copies := 0
	for stock: Dictionary in binder.values():
		if stock["type_id"] == ticket["type_id"]:
			copies += 1
	if copies >= 3:
		Market.record_glut(run, ticket["type_id"])


static func favorite(run: RunState) -> String:
	return str(run.narrative_flags.get("scratch_market_favorite", TITLES[RunState.text_to_seed(run.seed_text) % TITLES.size()]))


static func choose_favorite(run: RunState, discoveries: Array, definitions: Array) -> void:
	if int(run.narrative_flags.get("scratch_market_version", 1)) < 2 or run.narrative_flags.has("scratch_market_favorite"):
		return
	var pool := TITLES.duplicate()
	for definition: Dictionary in definitions:
		if discoveries.has(definition.id) and not pool.has(definition.id):
			pool.append(definition.id)
	run.narrative_flags["scratch_market_favorite"] = pool[RunState.text_to_seed(run.seed_text) % pool.size()]


static func _request(run: RunState, period: int) -> Dictionary:
	var pool := owned(run).values()
	pool.append_array((run.narrative_flags.get(BINDER, {}) as Dictionary).values())
	var candidates := []
	for ticket: Dictionary in pool:
		if condition(ticket) == "Untouched" and not ticket.get("stand_stock",false):
			candidates.append({"key":copy_key(run, ticket), "ticket":ticket})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.key < b.key)
	var rng := run.create_rng("ticket-want/%d" % period)
	var market_version := int(run.narrative_flags.get("scratch_market_version", 1))
	if market_version >= 4 and rng.randi_range(0, 5) == 0:
		var sets := Series.SETS.keys()
		return {"foil_series": sets[rng.randi_range(0, sets.size() - 1)]}
	if not candidates.is_empty() and (market_version < 3 or rng.randi_range(0, 2) == 0):
		var t: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)].ticket
		return {"type_id": t["type_id"], "edition": Edition.of(t), "digit": int(t.get("serial", 0)) % 10}
	var titles := TITLES.duplicate()
	if market_version >= 3:
		for candidate: Dictionary in candidates:
			var title: String = candidate.ticket.type_id
			if not titles.has(title):
				titles.append(title)
	return {"type_id": titles[rng.randi_range(0, titles.size() - 1)], "edition": Edition.from_roll(rng.randi_range(0, 99)), "digit": rng.randi_range(0, 9)}


static func set_for(run: RunState) -> Dictionary:
	var period := Market.elapsed_minutes(run) / Market.SET_MINUTES
	var desk: Dictionary = run.narrative_flags.get("scratch_swap_set", {})
	if int(desk.get("period", -1)) != period:
		var current: Dictionary = desk["next"] if int(desk.get("period", -2)) == period - 1 else _request(run, period)
		desk = {"period": period, "want": current, "next": _request(run, period + 1), "used": {}}
		run.narrative_flags["scratch_swap_set"] = desk
	return desk


static func visiting_print(run: RunState, ticket: Dictionary) -> bool:
	return int(run.narrative_flags.get("scratch_market_version", 1)) >= 3 \
		and not run.narrative_flags.get("scratch_return_bid_used", false) \
		and (run.narrative_flags.get("scratch_loans", []) as Array).has(copy_key(run, ticket))


# A display row can reuse its print value and condition for each buyer.
# Transactions always check both against the current ticket.
static func offer(run: RunState, ticket: Dictionary, definition: Dictionary, buyer: String, print_value: int = -1, print_condition: String = "") -> int:
	var price := listed_price(run, ticket, definition, buyer, print_value, print_condition)
	return Terms.price(run, copy_key(run, ticket), buyer, int(set_for(run).period), price)


static func listed_price(run: RunState, ticket: Dictionary, definition: Dictionary, buyer: String, print_value: int = -1, print_condition: String = "") -> int:
	if definition.is_empty(): return 0
	if print_condition.is_empty():
		print_condition = condition(ticket)
	if print_condition != "Untouched":
		return 0
	if buyer=="Ask" and not Layout.on_display(run,copy_key(run,ticket)): return 0
	var value := print_value if print_value >= 0 else Market.current_print_price(run, ticket, definition)
	var desk := set_for(run)
	var used := int(desk.used.get(buyer, 0))
	match buyer:
		"Vince":
			return Terms.dealer_bid(run, value) if used < 2 else 0
		"Gambler":
			if used == 0 and visiting_print(run, ticket):
				return roundi(value * 1.25)
			return roundi(value) if used == 0 and ticket["type_id"] == favorite(run) else 0
		"Collector":
			var want: Dictionary = desk.want
			if want.has("foil_series"):
				var matches := bool(ticket.get("foil", false)) and Series.titles(want.foil_series).has(ticket.type_id)
				return roundi(value * 2.15) if used == 0 and matches else 0
			return roundi(value * 2.15) if used == 0 and ticket["type_id"] == want.type_id and Edition.of(ticket) == Edition.of(want) and int(ticket.get("serial", 0)) % 10 == int(want.digit) else 0
		"Ask":
			return int(ticket.get("binder_sticker", Terms.dealer_ask(run, value)))
	return 0


static func inbound_fare(run: RunState) -> int:
	var receipt := run.travel_journey_receipt
	if receipt.get("effective_destination_node_id", "") != run.current_world_node_id() or int(receipt.get("travel_count", -1)) != run.environment_travel_count():
		return 0
	return maxi(0, int(receipt.get("quoted_departure_fare", 0)))


static func _margin(amount: int) -> String:
	if amount == 0: return "break-even"
	return "a $%d %s" % [absi(amount), "profit" if amount > 0 else "loss"]


static func resale_math(run: RunState, paid: int, bid: int) -> String:
	var fare := inbound_fare(run)
	if paid < 0:
		return " Count the $%d fare here once across your trades." % fare if fare > 0 else ""
	var margin := bid - paid
	var detail := " You paid $%d. That’s %s before travel." % [paid, _margin(margin)]
	if fare > 0:
		detail += " If this sale covers the $%d fare here, that’s %s." % [fare, _margin(margin - fare)]
	return detail


static func transact(run: RunState, id: String, buyer: String, displayed: int, period: int, definitions: Array) -> String:
	if run.is_terminal() or run.current_environment.get("archetype_id") != "small_underground_casino" or run.current_environment.get("current_layer_id") != "club":
		return "The Swap Table is on the Punchline comedy floor."
	var desk := set_for(run)
	if buyer in ["Vince", "Ask"] and Terms.trip(run) >= 0:
		return "Vince has stepped out."
	var binder: Dictionary = run.narrative_flags.get(BINDER, {})
	var stock: Dictionary = binder if buyer == "Ask" else owned(run)
	var ticket: Dictionary = stock.get(id, {})
	if ticket.is_empty() or int(desk.period) != period:
		return "That offer expired."
	var price := 0
	for definition: Dictionary in definitions:
		if definition.id == ticket.type_id:
			price = offer(run, ticket, definition, buyer)
			break
	if price <= 0 or price != displayed:
		return "That quote has changed."
	if buyer == "Ask":
		if run.bankroll < price:
			return "Not enough cash."
		_deliver(run, binder, ticket, id, price, period)
	else:
		ticket = take(run, id)
		if ticket.is_empty():
			return "That copy has already changed hands."
		if buyer == "Gambler" and visiting_print(run, ticket):
			run.narrative_flags["scratch_return_bid_used"] = true
		desk.used[buyer] = int(desk.used.get(buyer, 0)) + 1
		if buyer == "Vince":
			lot(run, ticket)
		run.change_bankroll(price)
	record_sale(run,ticket,price,buyer)
	var receipt := "%s traded for $%d." % [label(ticket), price]
	return receipt if buyer == "Ask" else receipt + resale_math(run, int(ticket.get("purchase_cash", -1)), price)


static func _deliver(run: RunState, binder: Dictionary, ticket: Dictionary, id: String, paid: int, period: int) -> void:
	binder.erase(id)
	Layout.remove_print(run, id)
	ticket.erase("binder_sticker")
	ticket.erase("stand_stock")
	ticket.purchase_cash = paid
	record_purchase(run, ticket)
	pocket(run, ticket)
	Terms.fill_cash_offer(run, id, "Ask", period)
	run.change_bankroll(-paid)


# One look under one spot. The player must be able to pay if Vince sees it.
static func peek_offer(run: RunState, ticket: Dictionary, price: int) -> Dictionary:
	if run.challenge_cheat_actions_disabled():
		return {}
	var fine := ceili(price * PEEK_FINE)
	return {"ticket": ticket, "spots": ticket.get("peeked", []), "fine": fine, "funded": price > 0 and run.bankroll >= fine,
		"tries": int(run.narrative_flags.get("vince_peeks", 0))}


static func settle_peek(run: RunState, id: String, spots: Array, caught: bool, definitions: Array) -> String:
	var binder: Dictionary = run.narrative_flags.get(BINDER, {})
	var ticket: Dictionary = binder.get(id, {})
	if ticket.is_empty() or ticket.has("peeked") or run.is_terminal():
		return "That ticket is gone."
	var price := 0
	for definition: Dictionary in definitions:
		if definition.id == ticket.type_id:
			price = offer(run, ticket, definition, "Ask")
			break
	ticket.peeked = spots.duplicate()
	run.narrative_flags["vince_peeks"] = int(run.narrative_flags.get("vince_peeks", 0)) + 1
	if not caught:
		return "Vince did not see you look."
	var fine: int = mini(run.bankroll, ceili(price * PEEK_FINE))
	_deliver(run, binder, ticket, id, fine, int(set_for(run).period))
	record_sale(run, ticket, price, "Ask")
	return "Vince saw you peek. You look, you buy. $%d." % fine


static func record_sale(run: RunState, ticket: Dictionary, price: int, buyer: String) -> void:
	Market.record_trade(run, identify(run, ticket), price, buyer)
	var sales: Dictionary = run.narrative_flags.get("scratch_last_sales", {})
	sales[ticket.type_id] = {"label": label(ticket), "price": price}
	run.narrative_flags["scratch_last_sales"] = sales


class Layout:
	const KEY := "scratch_vendor_layout"

	static func on_display(run: RunState, id: String) -> bool:
		if not run.narrative_flags.has(KEY):
			return true
		var layout: Dictionary = run.narrative_flags[KEY]
		return not layout.placing.has(id) and (layout.glass.has(id) or layout.binder.has(id))

	static func remove_print(run: RunState, id: String) -> void:
		if not run.narrative_flags.has(KEY):
			return
		var layout: Dictionary = run.narrative_flags[KEY]
		for slots: Array in [layout.glass, layout.binder]:
			var index := slots.find(id)
			if index >= 0:
				slots[index] = ""

	static func place(slots: Array, id: String) -> void:
		var vacancy := slots.find("")
		if vacancy >= 0:
			slots[vacancy] = id
		else:
			slots.append(id)
