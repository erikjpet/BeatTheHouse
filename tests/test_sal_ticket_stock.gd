extends SceneTree

const Stock := preload("res://scripts/core/sal_ticket_stock.gd")
const Paper := Stock.Paper
var failures := 0


class TestShop extends MetaCollectionService:
	var day := 13 # Wednesday, 1970-01-14. This refill has unsold stock.
	var fail_save := false

	func sal_print_offers(shop: String) -> Array[Dictionary]:
		return SalPrints.offers(ticket_shelf(), shop, day)

	func save() -> Error:
		return ERR_CANT_CREATE if fail_save else super.save()


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _run() -> void:
	var service := TestShop.new()
	var shelf := service.ticket_shelf()
	shelf.profile_namespace = "sal-calendar-example"
	var table := service.sal_print_offers(Stock.TABLE)
	var machine := service.sal_print_offers(Stock.MACHINE)
	var counts := [0, 0, 0, 0]
	for roll in 100: counts[Stock.machine_count(roll)] += 1
	check(counts == [0, 80, 17, 3], "Machine stock rarity or cap changed")
	check(machine.size() > 1, "Calendar example needs a second, unsold ticket")
	var offer: Dictionary = machine[0]
	check(offer.gold == Paper.gold_for_prize(offer.face_price), "Ticket price is off Sal's gold scale")
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Machine sold without gold")
	service.add_gold(10)
	service.fail_save = true
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok and service.presentation_snapshot().gold_balance == 10 and service.ticket_shelf().copies.is_empty() and service.sal_print_offers(Stock.MACHINE) == machine, "Failed purchase changed money, copies or stock")
	service.fail_save = false
	check(service.take_sal_print(Stock.MACHINE, offer.id).ok, "Machine did not vend the displayed ticket")
	service.load()
	shelf = service.ticket_shelf()
	check(shelf.copies.has(offer.id) and not shelf.hand_tickets.has(offer.id) and service.presentation_snapshot().gold_balance == 10 - int(offer.gold), "Purchase did not persist to ticket box")
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Sold ticket vended twice")
	service.day += 1
	var tomorrow := service.sal_print_offers(Stock.MACHINE)
	check(tomorrow.size() in [1, 2, 3] and tomorrow[0].period == service.day and not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Daily reset carried stock")
	for stale in machine:
		check(not tomorrow.any(func(fresh): return fresh.id == stale.id) and not service.take_sal_print(Stock.MACHINE, stale.id).ok, "Expired ticket could be purchased after reset")
	check(service.sal_print_offers(Stock.TABLE) == table and table.size() == 3, "Table restocked before Monday")
	var ask: Dictionary = table[0]
	var offered := Stock.mint(ask, Stock.TABLE)
	offered.copy_id = "my-spare"
	Paper.remember(shelf, offered.copy_id, offered)
	check(not service.take_sal_print(Stock.TABLE, ask.id, offered.copy_id).ok, "Sal took a stored ticket")
	service.set_home_hand(offered.copy_id, false, true)
	service.fail_save = true
	check(not service.take_sal_print(Stock.TABLE, ask.id, offered.copy_id).ok and service.ticket_shelf().hand_tickets.has(offered.copy_id) and service.sal_print_offers(Stock.TABLE) == table, "Failed trade consumed a ticket")
	service.fail_save = false
	check(service.take_sal_print(Stock.TABLE, ask.id, offered.copy_id).ok, "One-for-one exchange failed")
	service.load()
	shelf = service.ticket_shelf()
	check(shelf.copies.has(ask.id) and not shelf.copies.has(offered.copy_id) and not shelf.hand_tickets.has(offered.copy_id) and service.sal_print_offers(Stock.TABLE).size() == 2, "Reload lost the trade")
	service.day = 18 # Monday, 1970-01-19.
	check(service.sal_print_offers(Stock.TABLE).size() == 3 and not service.take_sal_print(Stock.TABLE, ask.id, offered.copy_id).ok, "Weekly reset did not replace offers")

	var app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.open_meta_home()
	app._enter_meta_location(app._meta_pawn_location_id())
	for shop: String in Stock.LABELS:
		var fixture: Dictionary = app._interactable_object(shop)
		check(not fixture.is_empty() and not str(fixture.get("slot_id", "")).is_empty(), "Missing pawn shop fixture: " + shop)
		check(app.activate_interactable_object(shop, true) and app.ticket_desk.visible and app.ticket_desk.screen_mode == shop, "Cannot browse " + shop)
		app.ticket_desk.hide()
	app.free()
	quit(1 if failures else 0)
