extends SceneTree

const Stock := preload("res://scripts/core/tickets/sal_ticket_stock.gd")
const Vendor := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")
const Paper := Stock.Paper
var failures := 0


class TestShop extends MetaCollectionService:
	var day := 13 # Wednesday, 1970-01-14. This refill has unsold stock.
	var fail_save := false
	var window := 13

	func sal_machine_window() -> int:
		return window

	func sal_print_offers(shop: String) -> Array[Dictionary]:
		return SalPrints.offers(ticket_shelf(), shop, day) if shop == Stock.TABLE else super.sal_print_offers(shop)

	func save() -> Error:
		return ERR_CANT_CREATE if fail_save else super.save()


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _run() -> void:
	check_vendor_refill()
	var service := TestShop.new()
	var shelf := service.ticket_shelf()
	shelf.profile_namespace = "sal-calendar-example"
	var table := service.sal_print_offers(Stock.TABLE)
	var machine := service.sal_print_offers(Stock.MACHINE)
	var counts := [0, 0, 0]
	for roll in 100: counts[Stock.Cabinet.delivery_count(roll)] += 1
	check(counts == [50, 40, 10], "Run and home supply checks lost their shared distribution")
	var sealed := machine.filter(func(row): return row.has("product"))
	check(sealed.size() == 4 and service.sal_machine_state().stock.size() == 11, "Missing pack or bundle bay")
	var offer: Dictionary = sealed.back()
	check(offer.product == "bundle" and offer.gold == Paper.gold_for_prize(offer.face_price), "Incorrect bundle or gold price")
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Machine sold without gold")
	service.add_gold(10)
	service.fail_save = true
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok and service.presentation_snapshot().gold_balance == 10 and service.unopened_bags().is_empty() and service.sal_print_offers(Stock.MACHINE) == machine, "Failed purchase changed gold, wrappers or stock")
	service.fail_save = false
	var sale := service.take_sal_print(Stock.MACHINE, offer.id)
	check(sale.ok and sale.item.edition == offer.edition and sale.item.series == offer.series, "Wrong bundle dispensed")
	service.load()
	shelf = service.ticket_shelf()
	check(service.unopened_bags().size() == 1 and service.presentation_snapshot().gold_balance == 10 - int(offer.gold), "Reload lost bag or charged twice")
	check(not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Sold bundle vended twice")
	service.window += 350
	var later := service.sal_print_offers(Stock.MACHINE)
	check(later.size() == 11 and not service.take_sal_print(Stock.MACHINE, offer.id).ok, "Empty bays failed to refill with new copies")
	check(later.any(func(row): return row.id == sealed[0].id), "A supply check replaced an unsold pack")
	check(service.sal_print_offers(Stock.TABLE) == table and table.size() == 3, "Table restocked before Monday")
	var ask: Dictionary = table[0]
	var offered := Stock.mint(ask, Stock.TABLE)
	offered.copy_id = "my-spare"
	Paper.remember(service.ticket_shelf(), offered.copy_id, offered)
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
		check(app.activate_interactable_object(shop, true) and app.ticket_desk.screen_mode == shop, "Cannot browse " + shop)
		var desk = app.ticket_desk
		var home: MetaCollectionService = app.meta_collection_service
		if shop == Stock.TABLE:
			check(desk.table_open() and desk.table_view.sal_table, "Sal did not open the shared vendor table")
			var print_offer := home.sal_print_offers(shop)[0]
			var spare := Stock.mint(print_offer, shop)
			spare.copy_id = "table-spare"
			Paper.remember(home.ticket_shelf(), spare.copy_id, spare)
			home.set_home_hand(spare.copy_id, false, true)
			desk.sal_table.refresh()
			desk.table_view.touch.emit("select", print_offer.id)
			desk.inspection.discuss.emit()
			desk.table_view.touch.emit("select", spare.copy_id)
			desk.inspection.discuss.emit()
			check(home.ticket_shelf().copies.has(print_offer.id) and not home.ticket_shelf().copies.has(spare.copy_id), "Table inspection and wallet failed to swap the selected prints")
			desk.close_table()
		else:
			var cabinet = desk.sal_machine
			check(cabinet.visible and cabinet.surface_game_module == app._game_module_for_id("scratch_tickets"), "Pawn machine did not open the game cabinet")
			home.add_gold(10)
			var offer_row: Dictionary = home.sal_print_offers(shop).filter(func(row): return row.get("product") == "pack")[0]
			cabinet.surface_action.emit("scratch_buy", int(offer_row.slot), false)
			check(cabinet.tickets_in_tray.size() == 1 and not home.unopened_bags().is_empty(), "Home cabinet failed to dispense a sealed pack")
			var winner := {"id":"sal-winner","copy_id":"sal-winner","type_id":"two_fer","settled":true,"payout":50}
			Paper.remember(home.ticket_shelf(), winner.id, winner)
			cabinet.refresh_stock()
			var gold := int(home.presentation_snapshot().gold_balance)
			cabinet.surface_action.emit("cash_in_tickets", 0, false)
			cabinet.surface_action.emit("cash_in_tickets", 0, false)
			check(home.presentation_snapshot().gold_balance == gold + Paper.gold_for_prize(50) and not cabinet.claims.has(winner.id), "Home cabinet failed to pay a winner exactly once")
			cabinet.surface_action.emit("surface_back", -1, false)
			check(not cabinet.visible, "Cabinet did not return to Sal's room")
	check_run_cabinet(app)
	var city_path: String = app.world_map_nodes_layer.MODEL if ClassDB.class_exists(&"Camera3D") else ""
	app.pending_autosave = false
	app.save_service.wait_for_async_save()
	app.queue_free()
	await process_frame
	await process_frame
	if not city_path.is_empty():
		check(ResourceLoader.load_threaded_get_status(city_path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"Leaving Sal's run left the city model request unclaimed")
	quit(1 if failures else 0)


func check_vendor_refill() -> void:
	var run := RunState.new()
	run.start_new("STAND-REFILL")
	Vendor.prepare_wrappers(run)
	Vendor.arrange_first_display(run)
	var boxes: Dictionary = run.narrative_flags[Vendor.BOXES]
	var original_count := boxes.size()
	var sold := str(boxes.keys()[0])
	var first: Dictionary = boxes[sold]
	boxes.erase(sold)
	run.narrative_flags["vince_gas_finished"] = 1
	run.narrative_flags["vince_gas_back_at"] = run.game_clock_minutes
	check(Vendor.receive_return(run, false), "Vince did not restock after a trip")
	var refill_id := sold + "/trip/1"
	var refill: Dictionary = boxes.get(refill_id, {})
	check(boxes.size() == original_count and refill.get("product") == first.product and refill.get("series") == first.series
		and refill.get("rng_seed") == refill_id and refill.get("vendor_key") == refill_id
		and not Vendor.receive_return(run, false), "The stand must replace the sold pack once with a fresh seeded copy")


func check_run_cabinet(app) -> void:
	app.start_foundation_run("CABINET-DELIVERY", {}, false)
	var run: RunState = app.run_state
	var game: ScratchTicketsGame = app._game_module_for_id("scratch_tickets")
	var practice: Dictionary = app._game_test_environment("scratch_tickets", game)
	var practice_stock: Array = practice.game_states.scratch_tickets.stock
	check(practice_stock.size() == 11 and practice_stock.slice(0, 7).all(func(row): return row.remaining == 100) and practice_stock.slice(7).all(func(row): return row.has("product") and row.remaining == 1 and row.capacity == 1), "Practice must stock loose tickets in bulk and sealed products one per bay")
	var env := {"id":"cabinet_room", "archetype_id":"cabinet_room", "game_states":{}, "game_ids":["scratch_tickets"]}
	run.current_environment = env
	var machine := game.generate_environment_state(run, env, run.create_rng("stock"))
	machine.stock = machine.stock.slice(0, 7)
	machine.stock[0].remaining = 0
	machine.version = 6
	machine.loser_pile = [{"id":"old-blank", "type_id":"two_fer", "settled":true, "payout":0, "mask_compacted":true}]
	env.game_states.scratch_tickets = machine
	game.enter(run, env)
	var cash := run.bankroll
	machine.line = "front"
	check(machine.stock.size() == 11 and machine.stock[0].remaining == 0, "Old machine lost stock or failed to gain the sealed bays")
	var slot: Dictionary = machine.stock[9]
	var action := game.surface_action_command("scratch_buy", 9, false, {}, run, env)
	var bought := game.resolve_with_context(action.action_id, slot.price, run, env, run.create_rng("sale"), action.ui_state)
	var cargo: Dictionary = run.narrative_flags.get(Stock.Cabinet.Cargo.CARGO, {})
	check(bought.ok and run.bankroll == cash - int(slot.price) and cargo.size() == 1, "Run machine did not charge and deliver once")
	if cargo.is_empty(): return
	var event: Dictionary = game.surface_state(run, env).scratch_dispense_events[0]
	check(event.slot == 9 and event.ticket.get("product") == "pack" and event.ticket.get("series") == slot.series and event.ticket.get("edition") == slot.edition, "Sunday pack lost its bay or artwork in the dispense event")
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var old_receipts: Array = restored.portable_ticket_state("scratch_tickets", env).get("loser_pile", [])
	check(old_receipts.size() == 1 and old_receipts[0].get("origin_key") == RunState.portable_ticket_origin_key(env)
		and old_receipts[0].get("origin_name") == RunState.portable_ticket_origin_name(env), "Old receipt lost its cabinet on reload")
	var saved_event: Dictionary = game.surface_state(restored, restored.current_environment).scratch_dispense_events[0]
	check(saved_event == event, "Loading changed the pack's dispense receipt")
	var box: Dictionary = cargo.values()[0]
	check(box.series == "sunday" and box.edition == slot.edition and box.purchase_cash <= 14 and box.product == "pack", "Purchased wrapper did not match the display")
	var opened := Stock.Cabinet.Cargo.open_product(app.meta_collection_service, run, box.vendor_key, CollectionItemResolver.new())
	check(opened.ok and opened.tickets.size() == 2 and opened.tickets[0].edition == slot.edition, "Machine pack did not open on the mat")
	var winner := {"id":"test-win", "copy_id":"test-win", "type_id":"two_fer", "settled":true, "payout":3, "price":2}
	var pile := {"winner_pile":[winner]}
	run.remember_portable_ticket_state("scratch_tickets", {"id":"other", "world_node_id":"other"}, pile)
	var result := game.environment_action_command(game.REDEEM_HOOK_ID, "cash_cabinet_winners", run, env, run.create_rng())
	check(result.get("result", {}).get("bankroll_delta", 0) == 3, "Cabinet missed a small winner carried from another room")
	if result.has("result"): GameModule.apply_result(run, result.result, run.create_rng())
	check(run.bankroll == cash - int(slot.price) + 3 and Paper.Trade.winner_quote(run).gross == 0, "Run machine left a paid copy in the wallet")

	# Only the purchased bay can restock.
	machine = env.game_states.scratch_tickets
	for row: Dictionary in machine.stock:
		if row.get("bay", "") != "sunday": row.remaining = row.capacity
	for i in 24:
		run.game_clock_minutes = int(machine.next_restock_absolute_minute)
		game.advance_line(run, env, 0.01, true, 10000 + 5000 * i)
		if machine.stock[9].remaining > 0:
			check(machine.restock_slots == [9] and machine.has("restock_started_msec"), "Delivered pack was missing from the animated bay")
			game.advance_line(run, env, 0.01, true, 14999 + 5000 * i)
			break
		check(not machine.has("restock_started_msec"), "A dry supply check animated a shipment")
	check(machine.stock[9].remaining == 1 and machine.stock[9].stock_key != slot.stock_key, "Loaded pack failed to stay stocked")
	var old_cash := run.bankroll
	game.resolve_with_context(game.BUY_ACTION, slot.price, run, env, run.create_rng("retry"), action.ui_state)
	check(run.bankroll == old_cash and env.game_states.scratch_tickets.stock[9].remaining == 1, "Old sale consumed the next shipment")

	# Vince leaves the last loose copy.
	machine = env.game_states.scratch_tickets
	for row: Dictionary in machine.stock:
		if not row.has("product"): row.remaining = 0
	machine.stock[0].remaining = 1
	machine.stock[1].remaining = 1
	machine.line = ""
	machine.player_pickup_priority = false
	machine.scalper_present = true
	machine.scalper_visit_token = game._scratch_visit_token(run, env)
	game.advance_line(run, env, 0.1, true, 150000)
	game.surface_action_command("scratch_wait", 0, false, {}, run, env)
	machine = env.game_states.scratch_tickets
	check(machine.line == "behind", "Player could not queue behind Vince mid-purchase")
	game.advance_line(run, env, 4.0, true, 154000)
	check(machine.stock[1].remaining == 1 and machine.line == "front" and not machine.scalper_present, "Vince took the last loose ticket from the waiting player")
	var last := game.surface_action_command("scratch_buy", 1, false, {}, run, env)
	check(last.get("direct_resolve", false), "Player could not select the ticket Vince left")
	machine.scalper_present = true
	game.advance_line(run, env, 4.0, false, 158000)
	check(machine.stock[1].remaining == 0, "Vince reserved a ticket after the player left the queue")
