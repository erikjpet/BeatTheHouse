extends RefCounted

const DRY_PERCENT := 50
const GAS := "gas_station_casino"
const UNVISITED := "vince_unvisited_gas_stock"
const PERIOD := 180
const LEAD := 18
const RETURN := 12
const Exchange := preload("res://scripts/core/ticket_exchange.gd")
const DEALER_PERCENT := 3


static func dealer_ask(run: RunState, value: int, minute: int = -1) -> int:
	if minute < 0: minute = run.game_clock_minutes - RunState.GAME_CLOCK_START_MINUTE
	if not Exchange.slow_at(run, minute): return ceili(value * 1.2)
	return value + roundi(value * DEALER_PERCENT / 100.0)


static func dealer_bid(run: RunState, value: int, minute: int = -1, sealed := false) -> int:
	if minute < 0: minute = run.game_clock_minutes - RunState.GAME_CLOCK_START_MINUTE
	if not Exchange.slow_at(run, minute):
		return maxi(1, floori(value*0.85) if sealed else roundi(value*0.8))
	return maxi(1, value - roundi(value * DEALER_PERCENT / 100.0))

static func gas_phase(run: RunState) -> int:
	if run.narrative_flags.has("vince_gas_phase"):
		return int(run.narrative_flags.vince_gas_phase)
	var phase := RunState.text_to_seed(run.seed_text + "/gas-delivery") % PERIOD
	for node: Dictionary in run.world_map.get("nodes",[]):
		if str(node.get("id","")) != GAS: continue
		var machine: Dictionary=node.get("environment",{}).get("game_states",{}).get("scratch_tickets",{})
		phase=int(machine.get("restock_phase_minute",phase))
		break
	run.narrative_flags["vince_gas_phase"]=phase
	return phase

static func delivery_count(roll: int, run: RunState = null, boundary := -1) -> int:
	var bonus := 0
	if run != null and (boundary < 0 or boundary >= int(run.narrative_flags.get("champ_trophy_earned_minute", 0))):
		bonus = run.item_effect_total("restock_chance")
	var percentile := posmod(roll, 100)
	if percentile < clampi(DRY_PERCENT - bonus, 0, 90):
		return 0
	return 2 if percentile >= 90 else 1


static func delivery(run: RunState, boundary: int) -> bool:
	var rng := run.create_rng("scratch-restock:world:gas_station_casino:%d" % boundary)
	# Use the same roll table as the vending motor.
	return delivery_count(rng.randi_range(0, 99), run, boundary) > 0

static func needs_unvisited_gas_tick(run: RunState) -> bool:
	return run.narrative_flags.has(UNVISITED) or trip(run) >= 0


static func trip(run: RunState) -> int:
	if run == null or run.is_tutorial_run(): return -1
	var now := run.game_clock_minutes
	var active := int(run.narrative_flags.get("vince_gas_visiting",-1))
	var finished := int(run.narrative_flags.get("vince_gas_finished",-1))
	if active >= 0 and now >= active - LEAD and now < active + PERIOD - LEAD:
		if active != finished or now < int(run.narrative_flags.get("vince_gas_back_at",0)): return active
	var last := now - posmod(now - gas_phase(run), PERIOD)
	for boundary: int in [last, last + PERIOD]:
		if boundary != finished and now >= boundary - LEAD and now < boundary + RETURN and delivery(run, boundary):
			return boundary
	return -1

static func at_table(run: RunState) -> bool:
	return run != null and not run.is_terminal() and run.current_environment.get("archetype_id") == "small_underground_casino" and run.current_environment.get("current_layer_id") == "club"

static func receipt(run: RunState, id: String, side: String, period: int, book_key := "offers") -> Dictionary:
	var book: Dictionary = run.narrative_flags.get("scratch_negotiations", {})
	if int(book.get("period", -1)) != period: return {}
	return book.get(book_key, {}).get(side + "/" + id, {})

static func price(run: RunState, id: String, side: String, period: int, listed: int) -> int:
	var cash := receipt(run, id, side, period, "cash_offers")
	if cash_price_stands(cash, listed):
		return int(cash.price)
	var deal := receipt(run,id,side,period)
	return int(deal.price) if listed > 0 and int(deal.get("listed",-1)) == listed else listed


static func cash_price_stands(cash: Dictionary, listed: int) -> bool:
	return cash.get("accepted", false) and not cash.get("filled", false) and int(cash.listed) == listed


static func fill_cash_offer(run: RunState, id: String, side: String, period: int) -> void:
	var cash := receipt(run, id, side, period, "cash_offers")
	if not cash.is_empty(): cash["filled"] = true


static func proposed_price(run: RunState, side: String, listed: int, bold: bool) -> int:
	var buying := side in ["Ask", "Box"]
	var change := maxi(1, roundi(listed * (0.15 if bold else 0.08)))
	if Exchange.slow_at(run, run.game_clock_minutes - RunState.GAME_CLOCK_START_MINUTE):
		# A counter can give up the spread. Round the recovered bid down so
		# negotiating both sides at the same market value cannot yield a profit.
		var midpoint := listed * 100 / (100 - DEALER_PERCENT)
		if buying: midpoint = roundi(listed * 100.0 / (100 + DEALER_PERCENT))
		var concession := absi(midpoint - listed)
		change = concession if bold else ceili(concession * 0.5)
	return maxi(1, listed + (-change if buying else change))

static func counter(run: RunState, id: String, side: String, period: int, listed: int, bold: bool, move: float, marked: int) -> Dictionary:
	var buying := side in ["Ask", "Box"]
	var stance := 2 if move >= 0.30 else 1 if move >= 0.12 else -1 if move <= -0.12 else 0
	var old := receipt(run, id, side, period)
	if not old.is_empty() and old.get("listed") == listed and int(old.get("stance", 0)) == stance:
		return old
	var rng := RngStream.new()
	rng.configure(RunState.text_to_seed("%s/swap/%d/%s/%s" % [run.seed_text, period, side, id]))
	var odds := 32 if bold else 72
	odds += (-stance if buying else stance) * 16
	var accepted := rng.randi_range(0, 99) < odds
	var price := proposed_price(run, side, listed, bold) if accepted else listed
	if buying and stance == 2:
		# The sticker stays a bargain on a misfiled foil. Vince only reprices
		# the sticker's movement, never its hidden collector premium.
		price = maxi(ceili(listed * 1.04), ceili(marked * 1.08))
		accepted = false
	return {"listed": listed, "price": price, "bold": bold, "stance": stance, "accepted": accepted}


static func offer_all_cash(run: RunState, id: String, side: String, period: int, listed: int, asking: int, amount: int) -> void:
	if side not in ["Ask", "Box"] or amount != run.bankroll or amount <= 0 or amount >= asking or listed <= 0:
		return
	if not receipt(run, id, side, period, "cash_offers").is_empty():
		return
	# One decision per item and market set, including after walking away or loading a save.
	var rng := RngStream.new()
	rng.configure(RunState.text_to_seed("%s/cash-offer/%d/%s/%s" % [run.seed_text, period, side, id]))
	var fraction := float(amount) / asking
	var odds := maxi(1, roundi(800 * fraction * fraction))
	var accepted := rng.randi_range(0, 9999) < odds
	save_counter(run, id, side, period, {"listed":listed, "price":amount, "accepted":accepted}, "cash_offers")


static func save_counter(run: RunState, id: String, side: String, period: int, deal: Dictionary, book_key := "offers") -> void:
	var book: Dictionary = run.narrative_flags.get("scratch_negotiations", {})
	if int(book.get("period", -1)) != period:
		book = {"period": period, "offers": {}}
	var offers: Dictionary = book.get_or_add(book_key, {})
	offers[side + "/" + id] = deal
	run.narrative_flags["scratch_negotiations"] = book
