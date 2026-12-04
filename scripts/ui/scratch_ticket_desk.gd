extends AcceptDialog

const Collection := preload("res://scripts/core/scratch_ticket_collection.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
var host
var entry := Button.new()
var rows := VBoxContainer.new()
var notice := Label.new()
var resolver := CollectionItemResolver.new()
var screen_mode := ""
var market_period := -1
var market_revision := -1
var binder_count := -1
var market_clock: Label
var show_album := false
var retire_id := ""

func install(app, header: HBoxContainer) -> void:
	host = app
	app.add_child(self)
	header.add_child(entry)
	entry.hide()
	entry.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	entry.tooltip_text = "Inspect tickets"
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#161820")
	panel.border_color = Color("#987748")
	panel.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		panel.set_content_margin(side, 15)
	add_theme_stylebox_override("panel", panel)
	add_theme_stylebox_override("embedded_border", panel)
	add_theme_color_override("title_color", Color("#ffdb87"))
	entry.pressed.connect(open)
	get_ok_button().text = "Close"
	var body := VBoxContainer.new()
	add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 7)
	scroll.add_child(rows)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(notice)


func location() -> String:
	var run: RunState = host.run_state
	if run == null:
		return ""
	if host.current_screen == host.SCREEN_VICTORY and run.meta_collection_enabled_for_run():
		return "Take tickets home"
	if host.current_screen == host.SCREEN_GAME and host.current_game != null and host.current_game.get_id() == "scratch_tickets":
		return "Ticket pile"
	if host.current_screen != host.SCREEN_ENVIRONMENT:
		return ""
	if host.meta_session_active:
		if host.meta_session_location_id == host.META_LOCATION_HOME:
			return "Ticket Shelf"
		if host.meta_session_location_id == host._meta_pawn_location_id():
			return "Sealed stock"
	elif run.current_environment.get("archetype_id") == "small_underground_casino" and run.current_environment.get("current_layer_id") == "club":
		return "Swap Table"
	return ""


func sync_entry() -> void:
	var mode := location()
	entry.text = mode
	entry.visible = not mode.is_empty() and mode != "Take tickets home"
	if host.run_report_screen != null and host.run_report_screen.ticket_button != null:
		host.run_report_screen.ticket_button.visible = mode == "Take tickets home"
	if visible and screen_mode != mode:
		hide()
	var canvas = host.environment_canvas
	if canvas != null:
		canvas.ticket_desk_mode = mode
		canvas.ticket_frames = []
		if mode == "Ticket Shelf":
			canvas.place_ticket_shelf()
			var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
			for id in shelf.frames:
				if shelf.copies.has(id):
					canvas.ticket_frames.append(shelf.copies[id])
		canvas.queue_redraw()


func open() -> void:
	screen_mode = location()
	show_album = false
	retire_id = ""
	if screen_mode.is_empty():
		return
	title = screen_mode
	notice.text = ""
	refresh()
	var viewport_size: Vector2 = host.get_viewport_rect().size
	popup_centered(Vector2i(minf(700, viewport_size.x * 0.93), minf(510, viewport_size.y * 0.84)))


func refresh() -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var run: RunState = host.run_state
	var service: MetaCollectionService = host.meta_collection_service
	match screen_mode:
		"Swap Table":
			var desk := Trade.set_for(run)
			market_period = int(desk.period)
			market_revision = int(run.narrative_flags.get("scratch_market_revision", 0))
			binder_count = run.narrative_flags.get(Trade.BINDER, {}).size()
			market_clock = _line(_market_clock_text(run))
			_line("Collector wants %s. Next set: %s." % [_request_name(desk.want), _request_name(desk.next)])
			var favorite := Trade.favorite(run)
			_line("Gambler wants %s · Vince buys up to two copies per set" % _name_of(favorite))
			if int(run.narrative_flags.get("scratch_market_version", 1)) >= 3 and not run.narrative_flags.get("scratch_return_bid_used", false):
				_line("The gambler pays 25% above market for one untouched ticket brought from home each run.")
			for sale: Dictionary in run.narrative_flags.get("scratch_last_sales", {}).values():
				_line("Last sale · %s · $%d" % [sale.label, sale.price])
			_market_stock(run, Trade.owned(run), false)
			_market_stock(run, run.narrative_flags.get(Trade.BINDER, {}), true)
			var cargo: Dictionary = run.narrative_flags.get(service.ContainerCarry.CARGO, {})
			if not cargo.is_empty():
				_line("Sealed containers · one order per set")
			for id in cargo:
				var bid := service.ContainerCarry.bid(run, cargo[id], host.library.scratch_ticket_types, resolver)
				_button(_actions(), "Sell %s · $%d" % [service.Collectibles.container_label(cargo[id], resolver), bid], _sell_cargo.bind(id, bid, market_period), desk.used.has("sealed") or bid <= 0)
		"Ticket Shelf":
			var shelf := service.ticket_shelf()
			_line("%d / %d tickets · %d / 3 framed · %d packed" % [shelf.copies.size(), service.ticket_capacity(), shelf.frames.size(), shelf.packed.size()])
			_button(_actions(), "Back to shelf" if show_album else "Collection album", _toggle_album)
			if show_album:
				_album(service)
				return
			if shelf.copies.is_empty():
				_line("Bring a ticket home after a win or open a sealed ticket pack.")
			for id in shelf.copies:
				var ticket: Dictionary = shelf.copies[id]
				_ticket_line(ticket)
				if shelf.leases.has(id):
					_loan_row("ticket", id)
					continue
				var actions := _actions()
				_button(actions, "Unframe" if shelf.frames.has(id) else "Frame", _toggle.bind(id, "frames"))
				_button(actions, "Unpack" if shelf.packed.has(id) else "Pack for run", _toggle.bind(id, "packed"))
				if not shelf.frames.has(id) and not shelf.packed.has(id):
					_button(actions, "Confirm retirement" if retire_id == id else "Retire copy", _retire.bind(id))
					if retire_id == id:
						_button(actions, "Keep copy", _cancel_retirement)
			for bag: Dictionary in service.unopened_bags():
				var id := int(bag.instance_id)
				_line("%s · %s" % [service.Collectibles.container_label(bag, resolver), bag.get("contents", "One rolled collection item")])
				if shelf.container_leases.has(str(id)):
					_loan_row("container", str(id))
					continue
				var packed: bool = shelf.container_packed.has(str(id))
				var actions := _actions()
				_button(actions, "Unpack" if packed else "Pack for Punchline", _pack_container.bind(id))
				_button(actions, "Open on Bag Shelf", _open_product.bind(id), packed)
		"Take tickets home":
			var owned := Trade.owned(run)
			var returned: Dictionary = run.narrative_flags.get("scratch_returns", {})
			for print_name in returned.values():
				_line("%s · Returned home" % print_name)
			if owned.is_empty() and returned.is_empty():
				_line("You finished this run without any scratch tickets.")
			for id in owned:
				_ticket_line(Trade.identify(run, owned[id]))
				var receipt := "%s/%s" % [run.narrative_flags.get("scratch_run_token", run.seed_text), id]
				if service.ticket_shelf().receipts.has(receipt):
					_line("Returned home")
				else:
					_button(_actions(), "Take this copy", _extract.bind(id))
		"Sealed stock":
			var shelf := service.ticket_shelf()
			_line("Sal’s sealed stock · %d gold" % int(service.presentation_snapshot().gold_balance))
			for product in Collection.PRODUCTS:
				var spec: Dictionary = Collection.PRODUCTS[product]
				var meta := Collection.metadata(product, "sal/%d" % int(service.presentation_snapshot().next_instance_id))
				_line("%s · %s · %d left" % [meta.display_name, meta.contents, shelf.sal.get(product, 0)])
				_button(_actions(), "Buy · %d gold" % int(spec.price), _buy.bind(product), int(shelf.sal.get(product, 0)) <= 0)
			for bag: Dictionary in service.unopened_bags():
				if bag.has("product"):
					var quote := service.sale_quote("bag", int(bag.instance_id))
					if quote.get("ok", false):
						_button(_actions(), "Sell %s · %d gold" % [service.Collectibles.container_label(bag, resolver), quote.price], _sell_product.bind(int(bag.instance_id)))
		"Ticket pile":
			var wallet: Dictionary = run.narrative_flags.get(Trade.WALLET, {})
			if wallet.is_empty():
				_line("Packed and traded tickets appear here. Machine purchases land in the delivery tray.")
			for id in wallet:
				var ticket: Dictionary = wallet[id]
				_ticket_line(ticket)
				if not ticket.get("paid", false) and Trade.condition(ticket) != "No prize":
					_button(_actions(), "Put on counter", _play.bind(id))


func _market_stock(run: RunState, stock: Dictionary, selling: bool) -> void:
	_line("Vince’s binder" if selling else "Your tickets")
	if stock.is_empty():
		_line("No copies available.")
	for id in stock:
		var ticket := Trade.identify(run, stock[id])
		_ticket_line(ticket)
		var definition: Dictionary = {}
		for item: Dictionary in host.library.scratch_ticket_types:
			if item.id == ticket.type_id:
				definition = item
				break
		if not definition.is_empty() and Trade.condition(ticket) == "Untouched":
			var market_price := Trade.Market.print_price(run, ticket, Trade.Market.current_quote(run, definition), Trade.Market.elapsed_minutes(run))
			var odds := Trade.Market.payout_stats(definition)
			_line("Market $%d · %s" % [market_price, Trade.Market.outlook(run, ticket.type_id)])
			_line("Neutral scratch odds · %.1f%% blank · $%.2f average prize" % [odds.blank_percent, odds.mean])
		var actions := _actions()
		for buyer in (["Ask"] if selling else ["Vince", "Gambler", "Collector"]):
			var quote := Trade.offer(run, ticket, definition, buyer)
			if quote > 0:
				_button(actions, "%s $%d" % ["Buy for" if selling else buyer, quote], _trade.bind(id, buyer, quote, market_period))


func _market_clock_text(run: RunState) -> String:
	return "Cash $%d · %d min until the next set" % [run.bankroll, Trade.Market.SET_MINUTES - Trade.Market.elapsed_minutes(run) % Trade.Market.SET_MINUTES]


func tick_market(run: RunState) -> void:
	if market_period != Trade.Market.elapsed_minutes(run) / Trade.Market.SET_MINUTES or market_revision != int(run.narrative_flags.get("scratch_market_revision", 0)) or binder_count != run.narrative_flags.get(Trade.BINDER, {}).size():
		refresh()
	elif is_instance_valid(market_clock):
		market_clock.text = _market_clock_text(run)


func _request_name(request: Dictionary) -> String:
	return "%s %s ending in %d" % [request.edition, _name_of(request.type_id), request.digit]


func _name_of(id: String) -> String:
	for definition: Dictionary in host.library.scratch_ticket_types:
		if definition.id == id:
			return str(definition.display_name)
	return id


func _ticket_line(ticket: Dictionary) -> void:
	_line("%s  ·  %s\n%s  ·  %s" % [Trade.label(ticket), Trade.condition(ticket), ticket.get("collection", "Roadside Lottery"), ticket.get("source", ticket.get("origin_name", "Vending machine"))])


func _line(copy: String) -> Label:
	var label := Label.new()
	label.text = copy
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("#eae6dc"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(label)
	return label


func _actions() -> HFlowContainer:
	var actions := HFlowContainer.new()
	rows.add_child(actions)
	return actions


func _button(parent: Control, caption: String, callback: Callable, unavailable: bool = false) -> void:
	var button := Button.new()
	button.text = caption
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#18353a")
	plate.border_color = Color("#547572")
	plate.set_border_width_all(1)
	plate.set_content_margin(SIDE_LEFT, 10)
	plate.set_content_margin(SIDE_RIGHT, 10)
	plate.set_content_margin(SIDE_TOP, 4)
	plate.set_content_margin(SIDE_BOTTOM, 4)
	button.add_theme_stylebox_override("normal", plate)
	button.add_theme_color_override("font_color", Color("#c0eddd"))
	button.disabled = unavailable
	button.pressed.connect(callback)
	parent.add_child(button)


func _saved(message: String) -> bool:
	var committed := true
	var service: MetaCollectionService = host.meta_collection_service
	if service.save() != OK:
		service.load()
		committed = false
		message = "Could not save the collection. Please retry."
	notice.text = message
	sync_entry()
	refresh()
	return committed


func _toggle(id: String, field: String) -> void:
	if location() != "Ticket Shelf": return
	var service: MetaCollectionService = host.meta_collection_service
	_saved(Collection.toggle(service.ticket_shelf(), id, field, 3 if field == "frames" else service.available_ticket_slots()))


func _toggle_album() -> void:
	show_album = not show_album
	retire_id = ""
	refresh()


func _album(service: MetaCollectionService) -> void:
	var shelf := service.ticket_shelf()
	var inventory := service.collectible_inventory()
	var counts := {}
	for asset: Dictionary in inventory.assets:
		counts[asset.itemdefid] = int(counts.get(asset.itemdefid, 0)) + 1
	var seen: Dictionary = shelf.discovered_assets.duplicate()
	for key: String in shelf.discoveries:
		var pieces := key.split("/")
		if pieces.size() == 3:
			var definition := service.Collectibles.ticket_definition({"type_id": pieces[0], "edition": pieces[1], "foil": pieces[2] == "true"})
			seen[str(definition)] = true
	var definitions := service.Collectibles.itemdefs(resolver, service.Collectibles.ticket_types())
	var discovered := 0
	for definition: Dictionary in definitions:
		if seen.has(str(definition.itemdefid)):
			discovered += 1
	_line("%d discoveries · %d at home · %d checked out" % [discovered, inventory.assets.size(), inventory.reservations.size()])
	_line("Current print sets · three editions, each with a foil")
	for title: Dictionary in service.Collectibles.ticket_types():
		var parts: Array[String] = []
		for edition: String in Trade.EDITIONS:
			var base := service.Collectibles.ticket_definition({"type_id": title.id, "edition": edition})
			var plain := seen.has(str(base))
			var foil := seen.has(str(base + 1))
			parts.append("%s %d/2" % [edition, int(plain) + int(foil)])
		_line("%s · %s" % [title.display_name, " · ".join(parts)])
	_line("Discovered inventory")
	for definition: Dictionary in definitions:
		if seen.has(str(definition.itemdefid)):
			_line("%s · %d at home" % [definition.name, int(counts.get(definition.itemdefid, 0))])


func _loan_row(kind: String, id: String) -> void:
	var actions := _actions()
	var confirming := retire_id == kind + "/" + id
	_line("Checked out to a run")
	_button(actions, "Confirm permanent retirement" if confirming else "Check missing run", _resolve_loan.bind(kind, id))
	if confirming:
		_button(actions, "Keep reservation", _cancel_retirement)


func _resolve_loan(kind: String, id: String) -> void:
	if location() != "Ticket Shelf":
		return
	var service: MetaCollectionService = host.meta_collection_service
	var slot: RunState = host.save_service.load_run(host.autosave_slot_id)
	var current := str(slot.narrative_flags.get("scratch_run_token", "")) if slot != null else ""
	var shelf := service.ticket_shelf()
	var leases: Dictionary = shelf.leases if kind == "ticket" else shelf.container_leases
	if not leases.has(id) or leases[id] == current:
		retire_id = ""
		notice.text = "Resume the saved run to return this asset."
	elif retire_id != kind + "/" + id:
		retire_id = kind + "/" + id
		notice.text = "The resume slot has no matching run. Retire permanently to free the space."
	else:
		retire_id = ""
		_saved(service.retire_missing_loan(kind, id, current))
	refresh()


func _cancel_retirement() -> void:
	retire_id = ""
	refresh()


func _retire(id: String) -> void:
	if location() != "Ticket Shelf":
		return
	if retire_id != id:
		retire_id = id
		notice.text = "Retiring frees one shelf slot and permanently removes this copy."
		refresh()
		return
	retire_id = ""
	_saved(host.meta_collection_service.release_shelf_copy(id))


func _extract(id: String) -> void:
	if location() != "Take tickets home": return
	var service: MetaCollectionService = host.meta_collection_service
	var message := Collection.extract(service.ticket_shelf(), host.run_state, id, service.ticket_capacity())
	if _saved(message) and Collection.remove_returned_copies(service.ticket_shelf(), host.run_state):
		host._autosave_foundation_run("Ticket transfer saved.")
		refresh()


func _sell_cargo(id: String, bid: int, period: int) -> void:
	notice.text = MetaCollectionService.ContainerCarry.sell(host.run_state, id, bid, period, host.library.scratch_ticket_types, resolver)
	host._autosave_foundation_run("Sealed trade saved.")
	host._refresh()
	refresh()


func _pack_container(id: int) -> void:
	if location() == "Ticket Shelf":
		_saved(host.meta_collection_service.pack_container(id))


func _buy(product: String) -> void:
	if location() == "Sealed stock":
		_saved(host.meta_collection_service.buy_ticket_product(product))


func _sell_product(id: int) -> void:
	if location() != "Sealed stock": return
	var service: MetaCollectionService = host.meta_collection_service
	var armed := service.arm_sale("bag", id)
	if armed.get("ok", false):
		_saved(str(service.confirm_sale(str(armed.token)).get("message", "Sold.")))


func _open_product(id: int) -> void:
	if location() == "Ticket Shelf":
		hide()
		host._open_selected_meta_bag(id)


func _trade(id: String, buyer: String, price: int, period: int) -> void:
	notice.text = Trade.transact(host.run_state, id, buyer, price, period, host.library.scratch_ticket_types)
	host._save_new_print_discoveries()
	host._autosave_foundation_run("Ticket trade saved.")
	host._refresh()
	if visible:
		refresh()


func _play(id: String) -> void:
	if location() != "Ticket pile": return
	if host.current_game.play_pocket_copy(host.run_state, id):
		hide()
		host._autosave_foundation_run("Ticket placed on the counter.")
		host._refresh()
	else:
		notice.text = "Wait for the counter to clear."
