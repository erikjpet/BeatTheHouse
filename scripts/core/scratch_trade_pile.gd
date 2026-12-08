extends RefCounted

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
const Series := preload("res://scripts/core/scratch_pack_series.gd")
const KEY := "scratch_trade_pile"
const PERCENT := 95


static func can_stage(row: Dictionary) -> bool:
	return row.get("owned", false) and not row.get("seal_broken", false) \
		and (row.get("cargo", false) or row.get("condition", "") == "Untouched")


static func selection(run: RunState) -> Array:
	return run.narrative_flags.get(KEY,[])


static func quote(run: RunState, ids: Array, resolver: CollectionItemResolver) -> Dictionary:
	if ids.size() < 2 or ids != selection(run) or not Trade.Terms.at_table(run) or Trade.Terms.trip(run) >= 0: return {}
	var desk := Trade.set_for(run)
	var tickets := Trade.owned(run)
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO,{})
	var bids := {}
	var total := 0
	for id: String in ids:
		if bids.has(id): return {}
		var bid := 0
		if tickets.has(id):
			var ticket: Dictionary = tickets[id]
			bid = Trade.listed_price(run,ticket,Series.definition(ticket.type_id),"Vince")
		elif cargo.has(id) and not desk.used.has("sealed"):
			bid = Cargo.bid(run,cargo[id],Series.catalog(),resolver)
		if bid <= 0: return {}
		bids[id] = bid
		total += bid
	var price := maxi(ids.size(),roundi(total * PERCENT / 100.0))
	return {"bids":bids,"individual":total,"price":price,"period":int(desk.period)}


static func sell(run: RunState, ids: Array, displayed: int, period: int, resolver: CollectionItemResolver) -> String:
	var offer := quote(run,ids,resolver)
	if offer.is_empty() or offer.price != displayed or offer.period != period:
		return "The pile or the bid changed. Let me look again."
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO,{})
	var tickets := {}
	for id: String in ids:
		if cargo.has(id): continue
		var ticket := Trade.take(run,id)
		if ticket.is_empty():
			for removed: Dictionary in tickets.values(): Trade.pocket(run,removed)
			return "Let’s count those again."
		tickets[id] = ticket
	# Split the accepted cash across its copies, preserving whole-dollar trade history.
	var excess := int(offer.individual) - ids.size()
	var paid_extra := 0
	var weight := 0
	var desk := Trade.set_for(run)
	for id: String in ids:
		weight += int(offer.bids[id]) - 1
		var cumulative := roundi(float(displayed-ids.size()) * weight / maxi(1,excess))
		var proceeds := 1 + cumulative - paid_extra
		paid_extra = cumulative
		if tickets.has(id):
			Trade.lot(run,tickets[id])
			Trade.record_sale(run,tickets[id],proceeds,"Vince")
		else:
			cargo.erase(id)
			desk.used["sealed"] = 1
	if not tickets.is_empty(): desk.used["Vince"] = int(desk.used.get("Vince",0)) + 1
	run.narrative_flags.erase(KEY)
	run.change_bankroll(displayed)
	return "Deal. $%d for all %d." % [displayed,ids.size()]
