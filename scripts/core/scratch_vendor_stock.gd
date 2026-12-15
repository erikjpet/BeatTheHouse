extends RefCounted

const TicketRoll := preload("res://scripts/core/scratch_ticket_roll.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
const Layout := preload("res://scripts/core/scratch_vendor_layout.gd")
const FORMATS := ["bundle","booster","pack"]
const WRAPPER_BAGDEF_ID := 9000
const Terms := Trade.Terms
const BOXES := "scratch_vendor_boxes"

static func prepare(run: RunState, definitions: Array) -> void:
	if definitions.is_empty(): return
	if run.narrative_flags.has(BOXES):
		prepare_wrappers(run)
		return
	var token := str(run.narrative_flags.get("scratch_run_token", run.seed_text))
	var rng := run.create_rng("punchline/binder")
	var surprise := rng.randi_range(0, 9) == 0
	var hidden_slot := rng.randi_range(0, 8)
	var stock: Dictionary = run.narrative_flags.get(Trade.BINDER, {})
	for i in 13:
		var rare := surprise and i == hidden_slot
		var tier := rng.randi_range(0, mini(2,definitions.size()-1)) if i < 9 and not rare else rng.randi_range(mini(3,definitions.size()-1),definitions.size()-1)
		var definition: Dictionary = definitions[tier]
		var id := "%s/stand/%d" % [token,i]
		var ticket := TicketRoll.roll(definition, run.create_rng("stand/print/%d" % i), 0, id, false)
		var series := Paper.set_for_print(ticket)
		ticket.merge({"copy_id":id,"edition":Paper.Edition.from_roll(rng.randi_range(0, 99)),"serial":rng.randi_range(1,999),
			"foil":rare or i >= 11,"source":"Vince’s swap table","stand_stock":true,"series":series,
			"collection":Paper.Series.name_of(series)},true)
		if rare:
			ticket.misprint = true
			ticket.binder_sticker = 6
		stock[id] = ticket
		Trade.Market.register_copy(run, Trade.identify(run,ticket))
	run.narrative_flags[Trade.BINDER] = stock
	prepare_wrappers(run)


static func prepare_wrappers(run: RunState) -> void:
	if run.narrative_flags.get("scratch_vendor_series",false): return
	var token := str(run.narrative_flags.get("scratch_run_token",run.seed_text))
	var upgrading := run.narrative_flags.has(BOXES)
	var boxes: Dictionary = run.narrative_flags.get(BOXES,{})
	for bag: Dictionary in boxes.values(): Paper.refresh_legacy(bag)
	# Migrate existing instances in place. Vince brings missing formats on his next return.
	if not upgrading:
		for series: String in Paper.Series.SETS:
			for product: String in FORMATS:
				var id := "%s/stand/%s/%s" % [token,series,product]
				boxes[id] = _wrapper(product,series,id)
	run.narrative_flags[BOXES] = boxes
	run.narrative_flags["scratch_vendor_series"] = true


static func _wrapper(product: String, series: String, id: String) -> Dictionary:
	var box := Paper.metadata(product,id,"",series)
	box.merge({"bagdef_id":WRAPPER_BAGDEF_ID,"vendor_key":id,"rng_seed":id,"source":"Vince’s swap table"},true)
	return box


static func arrange_first_display(run: RunState) -> bool:
	if run.narrative_flags.has(Layout.KEY): return false
	var layout := {"glass":["","",""],"binder":[],"placing":[],"last_return":-1}
	var ranked := []
	var stock: Dictionary = run.narrative_flags.get(Trade.BINDER,{})
	for id: String in stock:
		var ticket: Dictionary = stock[id]
		if ticket.has("vendor_trip") or Trade.condition(ticket)!="Untouched": continue
		var def := Paper.Series.definition(ticket.type_id)
		if def.is_empty(): continue
		var value := Trade.Market.print_price(run,ticket,Trade.Market.current_quote(run,def),Trade.Market.elapsed_minutes(run))
		ranked.append({"id":id,"value":value,"sticker":ticket.has("binder_sticker")})
	ranked.sort_custom(func(a,b): return a.value > b.value if a.value != b.value else a.id < b.id)
	for row: Dictionary in ranked:
		if not row.sticker and layout.glass.has(""): Layout.place(layout.glass,row.id)
		else: layout.binder.append(row.id)
	layout.binder.sort_custom(func(a,b):return RunState.text_to_seed(a+"/sleeve") < RunState.text_to_seed(b+"/sleeve"))
	run.narrative_flags[Layout.KEY] = layout
	return true


static func _display_value(run: RunState, ticket: Dictionary) -> int:
	var definition := Paper.Series.definition(ticket.type_id)
	return Trade.Market.print_price(run,ticket,Trade.Market.current_quote(run,definition),Trade.Market.elapsed_minutes(run))


# With a full case Vince can move one featured copy into a sleeve for a better arrival.
static func _feature_returned_print(run: RunState, layout: Dictionary, stock: Dictionary, trip: int, animate: bool) -> Array:
	if layout.glass.has("") or not layout.placing.is_empty(): return []
	var low_slot := 0
	var low_value := _display_value(run,stock[layout.glass[0]])
	for slot in range(1,layout.glass.size()):
		var value := _display_value(run,stock[layout.glass[slot]])
		if value < low_value:
			low_slot = slot
			low_value = value
	var best := ""
	var threshold := ceili(low_value * 1.25)
	for id: String in stock:
		var ticket: Dictionary = stock[id]
		if int(ticket.get("vendor_trip",-1)) != trip or layout.glass.has(id) or layout.binder.has(id): continue
		if ticket.has("binder_sticker") or Trade.condition(ticket) != "Untouched": continue
		var value := _display_value(run,ticket)
		if value >= threshold:
			best = id
			threshold = value + 1
	if best.is_empty(): return []
	var outgoing: String = layout.glass[low_slot]
	Layout.place(layout.binder,outgoing)
	layout.glass[low_slot] = best
	if animate: layout["moving_from_case"] = {"id":outgoing,"slot":low_slot}
	return [outgoing,best]


static func receive_return(run: RunState, animate: bool) -> bool:
	var layout: Dictionary = run.narrative_flags.get(Layout.KEY,{})
	var trip := int(run.narrative_flags.get("vince_gas_finished",-1))
	var back_at := int(run.narrative_flags.get("vince_gas_back_at",-1))
	if layout.is_empty() or trip <= int(layout.last_return) or back_at < 0 or run.game_clock_minutes < back_at: return false
	var stock: Dictionary = run.narrative_flags.get(Trade.BINDER,{})
	var arrivals := _feature_returned_print(run,layout,stock,trip,animate)
	for id: String in stock:
		if layout.glass.has(id) or layout.binder.has(id): continue
		var ticket: Dictionary = stock[id]
		if int(ticket.get("vendor_trip",-1)) > trip or Trade.condition(ticket)!="Untouched": continue
		var premium := bool(ticket.get("foil",false)) or int(ticket.get("price",0))>=15
		var slots: Array = layout.glass if premium and not ticket.has("binder_sticker") and layout.glass.has("") else layout.binder
		Layout.place(slots,id)
		arrivals.append(id)
	var boxes: Dictionary = run.narrative_flags[BOXES]
	var filled := {}
	for box: Dictionary in boxes.values():
		var series := str(box.get("series",Paper.Series.LEGACY))
		filled[("roadside" if series==Paper.Series.LEGACY else series)+"/"+box.product] = true
	var token := str(run.narrative_flags.get("scratch_run_token",run.seed_text))
	for series: String in Paper.Series.SETS:
		for product: String in FORMATS:
			if filled.has(series+"/"+product): continue
			var id := "%s/stand/%s/%s/trip/%d" % [token,series,product,trip]
			boxes[id] = _wrapper(product,series,id)
			arrivals.append(id)
	layout.last_return = trip
	if animate: layout.placing.append_array(arrivals)
	else:
		layout.placing.clear()
		layout.erase("moving_from_case")
	return true


static func box_price(run: RunState, id: String, _definitions: Array, resolver: CollectionItemResolver, minute: int = -1) -> int:
	var box: Dictionary = run.narrative_flags.get(BOXES,{}).get(id,{})
	if box.is_empty(): return 0
	return wrapper_ask(run,box,resolver,minute)

static func wrapper_ask(run: RunState, box: Dictionary, resolver: CollectionItemResolver, minute := -1) -> int:
	return Terms.dealer_ask(run, Cargo.market_value(run,box,resolver,minute), minute)

static func buy_box(run: RunState,id: String,displayed: int,period: int,definitions: Array,resolver: CollectionItemResolver) -> String:
	if not Terms.at_table(run) or Terms.trip(run)>=0: return "Vince is away."
	var boxes: Dictionary = run.narrative_flags.get(BOXES,{})
	if (run.narrative_flags.get(Layout.KEY,{}).get("placing",[]) as Array).has(id): return "Vince is putting that away."
	if not boxes.has(id) or int(Trade.set_for(run).period)!=period: return "That offer expired."
	var price := Terms.price(run,id,"Box",period,box_price(run,id,definitions,resolver))
	if displayed != price or price<=0 or run.bankroll<price: return "Check the price and your cash."
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO,{})
	cargo[id] = boxes[id]
	cargo[id].purchase_cash = price
	if Cargo.seal_broken(run,cargo[id]): cargo[id].seal_broken = true
	boxes.erase(id)
	run.narrative_flags[Cargo.CARGO] = cargo
	Terms.fill_cash_offer(run,id,"Box",period)
	run.change_bankroll(-price)
	return "Bought sealed for $%d. Open it on your scratch mat or bring it home with a win." % price

static func shop_sale(run: RunState, id: String, definitions: Array, merchant_available: bool) -> String:
	if not merchant_available or run.is_terminal(): return "Find an open shop counter."
	var ticket: Dictionary = Trade.owned(run).get(id,{})
	if ticket.is_empty() or Trade.condition(ticket)!="Untouched": return "The shop buys untouched tickets."
	for definition: Dictionary in definitions:
		if definition.id != ticket.type_id: continue
		var price := int(definition.price)
		if price<=0 or Trade.take(run,id).is_empty(): return "That print is unavailable."
		run.change_bankroll(price)
		Trade.Market.record_trade(run,ticket,price,"Shop")
		return "Sold for face value · $%d." % price
	return "Unknown ticket."
