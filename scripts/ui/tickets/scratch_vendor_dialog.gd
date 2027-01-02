extends AcceptDialog

# Vince's prices and dialogue choices can compile ahead of the desk controls.
# The ticket desk handles purchases and applies the chosen response.
const Collection := preload("res://scripts/core/scratch_ticket_collection.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Pile := preload("res://scripts/core/tickets/scratch_trade_pile.gd")
const Stock := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")

var displayed_run: RunState
var table_items := {}
var host
var resolver := CollectionItemResolver.new()


func _vendor_rows(run: RunState, layout: Dictionary, vince_buying: bool) -> Dictionary:
	var glass: Array = []
	glass.resize(Collection.Series.SETS.size() * Stock.FORMATS.size())
	glass.fill({})
	var binder: Array=[]
	var wallet: Array=[]
	table_items.clear()
	var tickets: Dictionary=run.narrative_flags.get(Trade.BINDER,{})
	var boxes: Dictionary=run.narrative_flags.get(Stock.BOXES,{})
	# Formats from the same series use the same print prices for this refresh.
	# A later offer or purchase must read the market again.
	var print_averages := {}
	for id: String in boxes:
		var box: Dictionary=boxes[id]
		var row:={"id":id,"name":box.display_name,"label":box.display_name,"detail":box.contents,"box":true,"product":box.product,"side":"Box","price":_quote(id,"Box",false,print_averages)}
		_box_attributes(row,box,print_averages)
		var series_id: String = "roadside" if row.series == Collection.Series.LEGACY else row.series
		var section := Collection.Series.SETS.keys().find(series_id)
		var slot := Stock.FORMATS.find(row.product)
		if section >= 0 and slot >= 0:
			glass[section * Stock.FORMATS.size() + slot] = row
		table_items[id]=row
	# Copies of a title share the market quote and odds for this display.
	var by_title := {}
	var minute := Trade.Market.elapsed_minutes(run)
	var owned:=Trade.wallet_tickets(run)
	for pool: Dictionary in [tickets,owned]:
		var player_owned:=is_same(pool,owned)
		for id: String in pool:
			var ticket: Dictionary=pool[id]
			var def:=Collection.Series.definition(ticket.type_id)
			if def.is_empty(): continue
			var condition := Trade.condition(ticket)
			if not player_owned and condition != "Untouched": continue
			if not by_title.has(ticket.type_id):
				by_title[ticket.type_id] = {
					"quote": Trade.Market.current_quote(run, def),
					"odds": Trade.Market.payout_stats(def),
					"outlook": Trade.Market.outlook(run, ticket.type_id),
				}
			var title: Dictionary = by_title[ticket.type_id]
			var value := Trade.Market.print_price(run, ticket, title.quote, minute)
			var side:="Vince" if player_owned else "Ask"
			var row:={"id":id,"name":ticket.get("display_name",def.get("display_name","Ticket")),"type_id":ticket.type_id,"label":Trade.label(ticket),"side":side,"price":Trade.offer(run,ticket,def,side,value,condition),"owned":player_owned,"foil":ticket.get("foil",false),"value":value,"detail":"%s   ·   Current print value $%d" % [ticket.get("collection","Roadside Lottery"),value]}
			row.merge({"edition":Trade.Edition.of(ticket),"serial":ticket.get("serial",0),
				"misprint":ticket.get("misprint",false),"collection":ticket.get("collection","Roadside Lottery"),
				"condition":condition,"face":def.price})
			var odds: Dictionary = title.odds
			var last: Dictionary=run.narrative_flags.get("scratch_last_sales",{}).get(ticket.type_id,{})
			var prize_factor := Trade.Market.FOIL_PRIZE_MULTIPLIER if row.foil else 1
			row.info="%s · %.0f%% blank · $%.2f avg. prize" % [title.outlook,odds.blank_percent,odds.mean * prize_factor]
			if row.foil: row.info += " · Foil pays double on winning scratches."
			if not last.is_empty(): row.info += " · Last sale $%d" % last.price
			if condition != "Untouched": row.detail=condition
			elif not player_owned or ticket.has("peeked"): row.peek = Trade.peek_offer(run,ticket,row.price)
			table_items[id]=row
			if player_owned:
				if Trade.Wallet.finished(ticket):
					row.unpaid_prize = int(ticket.get("payout", 0))
				row.purchase_cash = ticket.get("purchase_cash", -1)
				if not vince_buying: row.price = 0
				for buyer in ["Gambler","Collector"]:row[buyer]=Trade.offer(run,ticket,def,buyer,value,condition)
				wallet.append(row)
	for id: String in layout.glass:
		glass.append(table_items.get(id,{}) if tickets.has(id) else {})
	for id: String in layout.binder:
		binder.append(table_items.get(id,{}) if tickets.has(id) else {})
	for id: String in run.narrative_flags.get(Stock.Cargo.CARGO,{}):
		var box: Dictionary=run.narrative_flags[Stock.Cargo.CARGO][id]
		var row:={"id":id,"name":box.display_name,"label":box.display_name,"detail":"Sealed consignment · one sale per set","product":box.get("product",""),"cargo":true,"owned":true,"box":true,"side":"Cargo","price":_direct_quote(id,"Cargo",print_averages)}
		_box_attributes(row,box,print_averages)
		table_items[id]=row
		wallet.append(row)
	return {"glass": glass, "binder": binder, "wallet": wallet}


func _box_attributes(row: Dictionary, box: Dictionary, print_averages: Dictionary) -> void:
	var wrapper := box
	if box.has("instance_id"):
		var held: Dictionary = host.meta_collection_service.sealed_container(int(box.instance_id))
		if not held.is_empty(): wrapper = held
	row.bagdef_id = wrapper.bagdef_id
	row.series = wrapper.get("series",Collection.Series.LEGACY)
	row.purchase_cash = wrapper.get("purchase_cash", -1)
	row.seal_broken = Stock.Cargo.seal_broken(host.run_state,wrapper)
	row.contents = Collection.contents_label(wrapper)
	row.edition = Trade.Edition.of(wrapper)
	row.name = Collection.wrapper_name(wrapper)
	row.label = row.name
	row.guaranteed_foil = wrapper.get("guaranteed_foil",false)
	row.collation = wrapper.get("collation",1)
	row.bundle_pack = wrapper.get("bundle_pack",false)
	row.market_lot = Trade.Market.Factors.lot_id(wrapper)
	row.grade = "" if row.product=="pack" else str(resolver.bag_definition(int(box.bagdef_id)).get("tier","")).capitalize()
	row.value = 0 if row.seal_broken else Stock.Cargo.market_value(host.run_state,wrapper,resolver,-1,print_averages)
	row.detail = row.contents
	if Collection.PRODUCTS.has(row.product):
		var titles := Collection.Series.titles(row.series)
		var blank_total := 0.0
		for title: String in titles:
			blank_total += float(Trade.Market.payout_stats(Collection.Series.definition(title)).blank_percent)
		if not titles.is_empty():
			row.info = "About %.0f%% of this collection’s tickets pay no prize. Foils carry a market premium and double winning scratch prizes." % (blank_total/titles.size())


func _minutes_to_next_set(run: RunState) -> int:
	return Trade.Market.SET_MINUTES - Trade.Market.elapsed_minutes(run) % Trade.Market.SET_MINUTES


func _market_clock_text(run: RunState) -> String:
	return "Cash $%d · %d min until the next set" % [run.bankroll, _minutes_to_next_set(run)]


func _request_name(request: Dictionary) -> String:
	if request.has("foil_series"):
		return "any untouched %s foil" % Collection.Series.name_of(request.foil_series)
	return "%s %s ending in %d" % [Trade.Edition.of(request), _name_of(request.type_id), request.digit]


func _name_of(id: String) -> String:
	return str(Collection.Series.definition(id).get("display_name", id))


func _quote(id: String,side: String,base: bool=false,print_averages := {}) -> int:
	var run: RunState=host.run_state
	if side=="Cargo":
		var box: Dictionary = run.narrative_flags.get(Stock.Cargo.CARGO,{}).get(id,{})
		var desk := Trade.set_for(run)
		if box.is_empty() or desk.used.has("sealed"): return 0
		var listed := Stock.Cargo.bid(run,box,resolver,-1,print_averages)
		return listed if base else Trade.Terms.price(run,id,side,desk.period,listed)
	if side=="Box":
		var listed := Stock.box_price(run, id, resolver, -1, print_averages)
		return listed if base else Trade.Terms.price(run,id,side,int(Trade.set_for(run).period),listed)
	var pool: Dictionary=run.narrative_flags.get(Trade.BINDER,{}) if side=="Ask" else Trade.owned(run)
	var ticket: Dictionary=pool.get(id,{})
	if ticket.is_empty():return 0
	var def:=Collection.Series.definition(ticket.type_id)
	return Trade.listed_price(run,ticket,def,side) if base else Trade.offer(run,ticket,def,side)


func _reference(id: String, side: String, minute: int) -> int:
	var run: RunState = host.run_state
	if side == "Cargo":
		var box: Dictionary = run.narrative_flags.get(Stock.Cargo.CARGO,{}).get(id,{})
		return 0 if box.is_empty() else Stock.Cargo.bid(run,box,resolver,minute)
	if side == "Box":
		return Stock.box_price(run, id, resolver, minute)
	var catalog: Dictionary = run.narrative_flags.get(Trade.Market.PRINTS, {})
	var ticket: Dictionary = catalog.get(id, {})
	if ticket.is_empty():
		var stock: Dictionary = run.narrative_flags.get(Trade.BINDER,{}) if side == "Ask" else Trade.owned(run)
		ticket = stock.get(id,{})
	if ticket.is_empty(): return 0
	minute = maxi(minute, int(ticket.get("first", 0)))
	var definition := Collection.Series.definition(ticket.type_id)
	return Trade.Market.print_price(run, ticket, Trade.Market.quote_at(run, definition, minute), minute)


func _live_offer(c: Dictionary) -> Dictionary:
	var run: RunState = host.run_state
	var minute := Trade.Market.elapsed_minutes(run)
	var listed := _quote(c.id, c.side, true)
	if listed <= 0 or not Trade.Terms.at_table(run) or Trade.Terms.trip(run) >= 0: return {}
	var now := _reference(c.id, c.side, minute)
	var previous := _reference(c.id, c.side, maxi(0, minute - Trade.Market.BAR_MINUTES))
	var recent := float(now - previous) / maxi(1, previous)
	var opening := int(c.market) if c.has("market") else _reference(c.id, c.side, int(c.get("minute", minute)))
	if opening <= 0: opening = now
	var marked := int(c.get("listed", opening if c.side == "Cargo" else listed))
	var during := float(now - opening) / maxi(1, opening)
	var since_offer := absf(during) >= 0.12
	return {"listed": listed, "marked": marked, "period": int(Trade.set_for(run).period), "move": during if since_offer else recent,
		"window": "while we’ve been talking" if since_offer else "in the last fifteen minutes"}


func _price_talk(c: Dictionary, live: Dictionary) -> String:
	var amount := absi(roundi(100 * live.move))
	if live.move >= 0.30 and c.side in ["Ask","Box"]:
		return "Up %d%% %s. I’ll have to mark this one up if we’re talking price." % [amount, live.window]
	if live.move >= 0.12:
		return "Up %d%% %s. Buyers keep coming in." % [amount, live.window]
	if live.move <= -0.12:
		return "Down %d%% %s. I can work with you." % [amount, live.window] if c.side in ["Ask","Box"] else "Down %d%% %s. I’m taking a risk buying yours." % [amount, live.window]
	return ""


func _response(id: String, label: String, enabled := true) -> Dictionary:
	return {"id":id, "label":label, "enabled":enabled}


func _direct_quote(id: String, side: String, print_averages := {}) -> int:
	var run: RunState = host.run_state
	if not Trade.Terms.at_table(run): return 0
	if side in ["Ask", "Box", "Vince", "Cargo"] and Trade.Terms.trip(run) >= 0: return 0
	return _quote(id,side,false,print_averages)


func _sale_choice(id: String, side: String) -> Dictionary:
	var price := _direct_quote(id, side)
	if price <= 0: return {}
	var period := int(Trade.set_for(host.run_state).period)
	var buying := side in ["Ask", "Box"]
	var label := "Pay $%d" % price if buying else "Sell for $%d" % price
	if side in ["Gambler", "Collector"]: label = "%s · $%d" % [side,price]
	return _response("trade/%s/%d/%d" % [side,period,price], label, not buying or host.run_state.bankroll >= price)


func _all_cash_choice(c: Dictionary, period: int, listed: int, asking: int) -> Dictionary:
	var run: RunState = host.run_state
	if c.side not in ["Ask", "Box"] or run.bankroll <= 0 or run.bankroll >= asking:
		return {}
	if not Trade.Terms.receipt(run, c.id, c.side, period, "cash_offers").is_empty():
		return {}
	return _response("all_cash/%d/%d/%d/%d/%s" % [period, listed, asking, run.bankroll, c.id], "Offer all $%d · long shot" % run.bankroll)


func _browse_option(c: Dictionary) -> Dictionary:
	var run: RunState = host.run_state
	var choices: Array = []
	var summary := ""
	var sell_price := 0
	var item: Dictionary = table_items.get(c.id,c.get("print_info",{})) if displayed_run == run else c.get("print_info",{})
	var label := str(item.get("label", "This item"))
	var absent := Trade.Terms.trip(run) >= 0
	match str(c.page):
		"stand":
			summary = "The note on the chair reads, “At the gas station for the scratch machine restock. I’ll refill the table when I get back. — Vince”" if absent else "Case or binder to buy, wallet to sell. I take a $%d fee per winner I cash. See me leave with my tote? I’m heading to the gas station to buy the scratch machine’s next delivery." % Trade.VINCE_REDEMPTION_FEE
			if not absent: choices.append(_response("redeem","Cash my winners"))
			if not absent and Pile.selection(run).size() >= 2: choices.append(_response("price_pile","Sell my whole trade pile"))
			choices.append(_response("buyers","Who’s buying?"))
			choices.append(_response("exit","Step back"))
		"redeem":
			var quote := Trade.vince_cash_quote(run)
			if quote.is_empty():
				summary = "Vince is away from his stand."
			else:
				summary = "I charge $%d per winning ticket. Bring me a fully scratched winner and I’ll pay the prize less my fee." % Trade.VINCE_REDEMPTION_FEE
				var count: int = quote.copies.size()
				if count > 0:
					summary = "$%d in prizes on %d %s. I take $%d per ticket, so my fee is $%d. You get $%d." % [quote.gross,count,"ticket" if count == 1 else "tickets",Trade.VINCE_REDEMPTION_FEE,quote.fee,quote.net]
					choices.append(_response("cash/" + str(quote.token), "Collect $%d" % quote.net))
				if quote.small > 0:
					summary += " Keep anything worth $%d or less for the regular counter. They’ll pay you in full." % Trade.VINCE_REDEMPTION_FEE
			choices.append(_response("stand","Back to the stand"))
		"buyers":
			var desk := Trade.set_for(run)
			summary = "The gambler wants %s. The collector wants %s, then %s. Vince takes two ticket deals and one sealed order per set. A pile uses one deal for each kind it contains." % [_name_of(Trade.favorite(run)),_request_name(desk.want),_request_name(desk.next)]
			if int(run.narrative_flags.get("scratch_market_version",1)) >= 3 and not run.narrative_flags.get("scratch_return_bid_used",false):
				summary += " The gambler pays 25% extra on the first print brought from home."
			summary += " " + _market_clock_text(run) + "."
			if not str(c.id).is_empty(): choices.append(_response("item","Back to this item"))
		"details":
			summary = "%s. %s. %s" % [label,item.get("detail",""),item.get("info","")]
			choices.append(_response("item","Back to the offer"))
			choices.append(_response("buyers","Who’s buying?"))
		"visitors":
			summary = "Here are the other bids for %s." % label
			for side in ["Gambler","Collector"]:
				var offer := _sale_choice(c.id,side)
				if not offer.is_empty(): choices.append(offer)
			if choices.is_empty(): summary = "Nobody else is bidding on %s this set." % label
			choices.append(_response("item","Back to Vince’s offer" if not absent else "Back to this item"))
		"bulk":
			var ids: Array = c.get("pile",[])
			var bid := Pile.quote(run,ids,resolver)
			summary = "Vince is at the gas station." if absent else "I can’t take this whole pile right now. Check the items or bring it back next set."
			if not bid.is_empty():
				summary = "For all %d, I take 5%% off my regular bids and round to whole dollars." % ids.size()
				sell_price = int(bid.price)
				choices.append(_response("bulk/%d/%d" % [bid.period,bid.price],"Sell all %d for $%d" % [ids.size(),bid.price]))
			choices.append(_response("review_pile","Review my pile"))
		"receipt":
			summary = str(c.get("result",""))
			choices.append(_response("exit","Step back"))
		"item":
			var offer := _sale_choice(c.id,c.side)
			summary = label + ". "
			if offer.is_empty():
				if absent:
					summary += "Vince is at the gas station for the scratch machine restock."
				elif c.side=="Cargo" and Stock.Cargo.seal_broken(run,run.narrative_flags.get(Stock.Cargo.CARGO,{}).get(c.id,{})):
					summary += "That seal has been opened. Finish it on your scratch mat."
				elif c.side=="Cargo" and Trade.set_for(run).used.has("sealed"):
					summary += "I’ve filled my sealed order. Try me in %d game minutes." % _minutes_to_next_set(run)
				elif c.side=="Vince" and str(item.get("condition","")).begins_with("Winner"):
					summary += "That’s a winning ticket. I can cash your winners for $%d per ticket." % Trade.VINCE_REDEMPTION_FEE
					choices.append(_response("redeem","Cash my winners"))
				elif c.side=="Vince" and item.get("condition","Untouched")!="Untouched":
					summary += "I buy untouched tickets. This one is a keepsake." if item.get("condition")!="Partly scratched" else "Finish this one on your scratch mat first. A winner can be cashed."
				elif c.side=="Vince":
					summary += "I’ve bought my two ticket lots this set. Try another buyer or come back in %d game minutes." % _minutes_to_next_set(run)
				else: summary += "There’s no standing offer for this one."
			else:
				var dollars := int(str(offer.id).get_slice("/",3))
				var selling: bool = c.side in ["Vince", "Cargo"]
				var paid := int(item.get("purchase_cash", -1))
				if selling:
					sell_price = dollars
					summary += "Here's what I can give you." + _sell_cost_basis(run, paid)
				else:
					summary += "I’m asking $%d." % dollars
					summary += _trip_math(run, c.side, paid, dollars)
				if c.side in ["Ask","Box"]:
					if dollars > run.bankroll: summary += " You’re $%d short." % (dollars-run.bankroll)
					summary += " Open it on the scratch mat in your inventory, or keep it sealed to trade." if c.side=="Box" else " Shops pay face value while it’s untouched."
				var cash_choice := {}
				if not selling and not offer.enabled:
					cash_choice = _all_cash_choice(c, int(Trade.set_for(run).period), _quote(c.id,c.side,true), dollars)
				choices.append(offer if cash_choice.is_empty() else cash_choice)
				if c.side != "Cargo" or Collection.PRODUCTS.has(run.narrative_flags.get(Stock.Cargo.CARGO,{}).get(c.id,{}).get("product","")):
					if not selling:
						var live := _live_offer(c)
						if not live.is_empty() and not _price_talk(c,live).is_empty(): summary += " " + _price_talk(c,live)
					choices.append(_response("haggle","Talk price"))
			choices.append(_response("details","Inspect the item"))
			if c.side == "Vince": choices.append(_response("visitors","Check other bids"))
	if choices.size() < 4: choices.append(_response("leave","Keep browsing"))
	return {"id":"vince_swap_offer","background_choice":"leave","display_name":"Swap table","summary":summary,"choices":choices,"sell_price":sell_price}


func haggle_option(entry: Dictionary) -> Dictionary:
	var c: Dictionary = entry.context
	var run: RunState = host.run_state
	if c.get("page","haggle") != "haggle": return _browse_option(c)
	var live := _live_offer(c)
	var choices: Array = []
	var summary := "I’m off the table on that one."
	var sell_price := 0
	if not live.is_empty():
		var quoted := int(live.listed)
		var prior := Trade.Terms.receipt(run, c.id, c.side, live.period)
		var cash := Trade.Terms.receipt(run, c.id, c.side, live.period, "cash_offers")
		var buying: bool = c.side in ["Ask", "Box"]
		var style := str(c.get("offer_style", ""))
		if style.is_empty() and not prior.is_empty(): style = "bold" if prior.get("bold", false) else "modest"
		if Trade.Terms.cash_price_stands(cash, quoted):
			quoted = int(cash.price)
			summary = "All right. I’ll take your $%d." % quoted
			choices.append(_sale_choice(c.id, c.side))
		elif style.is_empty():
			summary = "I’m asking $%d." % live.listed if c.side in ["Ask","Box"] else "I can give you $%d for yours." % live.listed
			for bold: bool in [false, true]:
				var proposed := Trade.Terms.proposed_price(run, c.side, live.listed, bold)
				if buying and (proposed > run.bankroll or (proposed == run.bankroll and proposed < quoted)):
					continue
				if not cash.is_empty() and not cash.accepted and proposed <= int(cash.price):
					continue
				choices.append({"id":"bold" if bold else "modest", "label":"Push for $%d" % proposed if bold else "Suggest $%d" % proposed, "enabled":true})
		else:
			var deal := Trade.Terms.counter(run, c.id, c.side, live.period, live.listed, style == "bold", live.move, live.marked)
			quoted = int(deal.price)
			summary = "The price is $%d now." % deal.price if deal.price > live.listed and c.side in ["Ask","Box"] else "We can do $%d." % deal.price if deal.accepted else "I’m staying at $%d." % deal.price
			choices.append({"id":"deal/%d" % deal.price, "label":"Take $%d" % deal.price if c.side in ["Vince","Cargo"] else "Pay $%d" % deal.price, "enabled":c.side in ["Vince","Cargo"] or run.bankroll >= int(deal.price)})
		var cash_choice := _all_cash_choice(c, live.period, live.listed, quoted)
		if not cash_choice.is_empty(): choices.append(cash_choice)
		if not cash.is_empty() and not cash.accepted:
			summary = "I’ll pass on $%d. " % cash.price + summary
		elif buying and run.bankroll <= 0:
			summary += " Come back when you’ve got cash to offer."
		var paid := int(c.get("print_info", {}).get("purchase_cash", -1))
		if c.side in ["Vince", "Cargo"]:
			sell_price = quoted
			summary = ("Here's my bid." if style.is_empty() else "Here's my counteroffer.") + _sell_cost_basis(run, paid)
		else:
			var movement := _price_talk(c, live)
			if not movement.is_empty(): summary = movement + " " + summary
			summary += _trip_math(run, c.side, paid, quoted)
	choices.append({"id":"leave", "label":"Walk away", "enabled":true})
	return {"id":entry.event_id, "background_choice":"leave", "display_name":"Vince · Swap table", "summary":summary, "choices":choices, "sell_price":sell_price}


func _sell_cost_basis(run: RunState, paid: int) -> String:
	var fare := Trade.inbound_fare(run)
	if paid < 0:
		return " Count the $%d fare here once across your trades." % fare if fare > 0 else ""
	var detail := " You paid $%d." % paid
	if fare > 0:
		detail += " Break even at $%d if this sale covers the $%d fare." % [paid + fare, fare]
	return detail


func _trip_math(run: RunState, side: String, paid: int, quote: int) -> String:
	if side in ["Ask","Box"]:
		var fare := Trade.inbound_fare(run)
		return " Sell for $%d to cover this price and the $%d fare here with this item alone." % [quote + fare, fare] if fare > 0 else ""
	return Trade.resale_math(run, paid, quote)
