extends RefCounted

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
const Terms := Trade.Terms
const BOXES := "scratch_vendor_boxes"

static func prepare(run: RunState, game: GameModule, definitions: Array) -> void:
	if run.narrative_flags.has(BOXES) or definitions.is_empty(): return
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
		var ticket: Dictionary = game.call("_roll_ticket", definition, run.create_rng("stand/print/%d" % i), 0, id, false)
		ticket.merge({"copy_id":id,"edition":Trade.EDITIONS[rng.randi_range(0,2)],"serial":rng.randi_range(1,999),"foil":rare or i >= 11,"source":"Vince’s swap table","stand_stock":true,"collection":"Roadside Lottery"},true)
		if rare:
			ticket.misprint = true
			ticket.binder_sticker = 6
		stock[id] = ticket
		Trade.Market.register_copy(run, Trade.identify(run,ticket))
	run.narrative_flags[Trade.BINDER] = stock
	var boxes := {}
	for product: String in ["bundle","booster"]:
		var id := token + "/stand/" + product
		var box := Paper.metadata(product,id)
		box.merge({"bagdef_id":9000,"vendor_key":id,"rng_seed":id,"source":"Vince’s swap table"},true)
		boxes[id] = box
	run.narrative_flags[BOXES] = boxes

static func box_price(run: RunState, id: String, definitions: Array, resolver: CollectionItemResolver, minute: int = -1) -> int:
	var box: Dictionary = run.narrative_flags.get(BOXES,{}).get(id,{})
	if box.is_empty(): return 0
	return ceili(Cargo.bid(run,box,definitions,resolver,minute)*1.2)

static func buy_box(run: RunState,id: String,displayed: int,period: int,definitions: Array,resolver: CollectionItemResolver) -> String:
	if not Terms.at_table(run) or Terms.trip(run)>=0: return "Vince is away."
	var boxes: Dictionary = run.narrative_flags.get(BOXES,{})
	if not boxes.has(id) or int(Trade.set_for(run).period)!=period: return "That offer expired."
	var price := Terms.price(run,id,"Box",period,box_price(run,id,definitions,resolver))
	if displayed != price or price<=0 or run.bankroll<price: return "Check the price and your cash."
	var cargo: Dictionary = run.narrative_flags.get(Cargo.CARGO,{})
	cargo[id] = boxes[id]
	boxes.erase(id)
	run.narrative_flags[Cargo.CARGO] = cargo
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
