extends RefCounted

const Stock := preload("res://scripts/core/tickets/sal_ticket_stock.gd")
var desk
var selected_offer := ""
var message := ""


func reset() -> void:
	selected_offer = ""
	message = ""


func refresh() -> void:
	var service: MetaCollectionService = desk.host.meta_collection_service
	var view = desk.table_view
	var lookup := {}
	var offers := []
	var hand := []
	for offer in service.sal_print_offers(Stock.TABLE):
		var row := _row(offer, offer.id, false, int(offer.face_price))
		lookup[row.id] = row
		offers.append(row)
	if not lookup.has(selected_offer): selected_offer = ""
	var shelf := service.ticket_shelf()
	for id: String in shelf.hand_tickets:
		var ticket: Dictionary = shelf.copies[id]
		var row := _row(ticket, id, true, int(ticket.get("price", 0)))
		var can_swap := not selected_offer.is_empty() and Stock.tradeable(shelf, id, int(lookup[selected_offer].face))
		row.trade_action = "Confirm swap" if can_swap else ""
		row.trade_terms = "Give this copy for %s." % lookup[selected_offer].name if can_swap else "Select a print from Sal's case first." if selected_offer.is_empty() else "Sal needs an untouched ticket worth at least $%d." % lookup[selected_offer].face
		lookup[id] = row
		hand.append(row)
	view.vendor_character = desk.host.library.character("sal_pawn_broker")
	view.away = false
	view.sal_table = true
	view.reduced_motion = desk.host._reduce_motion_enabled()
	view.glass = offers.slice(0, 2)
	view.sleeves = offers.slice(2)
	view.wallet = hand
	view.wallet_open = desk.wallet_open
	desk.wallet_page = clampi(desk.wallet_page, 0, maxi(0, ceili(hand.size() / 6.0) - 1))
	view.wallet_page = desk.wallet_page
	view.pile = []
	view.reviewing_pile = false
	view.page = 0
	view.set_restock(null, [], lookup)
	view.sal_note = message
	if message.is_empty():
		if offers.is_empty(): view.sal_note = "All traded. New prints on Monday."
		elif not selected_offer.is_empty(): view.sal_note = "Choose an untouched ticket from your wallet." if not hand.is_empty() else "No tickets in hand. Pick one up at home."
		else: view.sal_note = "Pick a print from the case or binder. New trades on Monday."
	if desk.inspection.visible:
		if lookup.has(desk.inspection.item.id): desk.inspection.update_item(lookup[desk.inspection.item.id], false)
		else: desk.inspection.clear()
	view.queue_redraw()


func _row(ticket: Dictionary, id: String, owned: bool, face: int) -> Dictionary:
	var row := ticket.duplicate(false)
	row.merge({"id": id, "name": ticket.display_name, "owned": owned, "face": face, "price": 0,
		"side": "Hand" if owned else "Sal", "sal_trade": true, "misprint": ticket.get("misprint", false),
		"foil": ticket.get("foil", false), "condition": Stock.Paper.Trade.condition(ticket),
		"collection": Stock.Paper.Series.name_of(ticket.get("series", "")), "trade_action": "Choose from my wallet",
		"trade_terms": "Swap an untouched ticket worth at least $%d face." % face}, true)
	return row


func touch(kind: String, id: String) -> void:
	var view = desk.table_view
	match kind:
		"leave": desk.step_back()
		"wallet":
			desk.wallet_open = not desk.wallet_open
			desk.wallet_page = 0
			refresh()
		"wallet_page":
			desk.wallet_page += int(id)
			refresh()
		"talk":
			message = "One untouched ticket for one of mine. Match the face value or go higher."
			refresh()
		"select":
			if view.stock_items.has(id):
				desk.inspection.inspect(view.stock_items[id], view.global_item_rect(id), false, view.reduced_motion)


func trade() -> void:
	var row: Dictionary = desk.inspection.item
	if row.is_empty() or str(row.get("trade_action", "")).is_empty(): return
	if row.owned:
		var result: Dictionary = desk.host.meta_collection_service.take_sal_print(Stock.TABLE, selected_offer, row.id)
		message = result.message
		selected_offer = ""
		desk.wallet_open = false
	else:
		selected_offer = row.id
		desk.wallet_open = true
		desk.wallet_page = 0
		message = ""
	desk.inspection.clear()
	refresh()
	desk.table_view.resume_browsing()
