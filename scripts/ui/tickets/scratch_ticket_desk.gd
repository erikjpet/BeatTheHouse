extends "res://scripts/ui/tickets/scratch_vendor_dialog.gd"

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const Counter := preload("res://scripts/ui/home/counter.gd")
const Mount := preload("res://scripts/ui/tickets/scratch_print_mount.gd")
const MasterBinder := preload("res://scripts/ui/tickets/scratch_master_binder.gd")
const CollectionStyle := preload("res://scripts/ui/tickets/scratch_collection_style.gd")
const WallDisplay := preload("res://scripts/ui/tickets/scratch_wall_display.gd")
const StorageShelf := preload("res://scripts/ui/tickets/scratch_storage_shelf.gd")
const ShelfGallery := preload("res://scripts/ui/tickets/scratch_shelf_gallery.gd")
var wall: WallDisplay
var home_bar := HFlowContainer.new()
var shelf_scroll := ScrollContainer.new()
var standard_panel: StyleBoxFlat
var collection_panel := StyleBoxTexture.new()

const SalPrints := preload("res://scripts/core/tickets/sal_ticket_stock.gd")
var sal_table := preload("res://scripts/ui/tickets/sal_print_table.gd").new()
var sal_machine: GameSurfaceCanvas
var sal_calendar_day := -1
var sal_clock := Timer.new()
const SAL_TICKET_COUNTER := "Sal's ticket counter"
const Display := preload("res://scripts/ui/tickets/scratch_vendor_display.gd")
const MAT_PATH := "res://scripts/ui/tickets/portable_scratch_mat.gd"
const TAB_MAT_PATH := "res://scripts/ui/tickets/pull_tab_mat.gd"
const SEAL_PATH := "res://scripts/ui/tickets/scratch_wrapper_seal.gd"
const OPENING_PATH := "res://scripts/ui/tickets/scratch_product_opening.gd"
var mat
var pull_tab_mat
const Inspection := preload("res://scripts/ui/tickets/scratch_vendor_inspection.gd")
var inspection: Inspection
var table_view: Display
var last_inspected_item := {}
var wallet_page := 0
var wallet_open := false
var reviewing_pile := false
var page := 0
var away := false
var entry := Button.new()
var rows := VBoxContainer.new()
var notice := Label.new()
var screen_mode := ""
var quote_step := -1
var market_revision := -1
var show_album := false
var show_binders := false
var binder_bookmark := {}
var filed_hand_copy := ""
var binder_closing := false
var shelf_selection := ""
var shelf_selection_is_bag := false
var ticket_box_page := 0
var discovery_queue: Array[Dictionary] = []
var discovery_layer: PanelContainer
var retire_id := ""
var ticket_index := false
var sort_by := 0
var filter_by := ""
var clearing := []


func install(app, header: HBoxContainer) -> void:
	host = app
	sal_table.desk = self
	add_child(sal_clock)
	sal_clock.wait_time = 1.0
	sal_clock.timeout.connect(_check_sal_calendar)
	app.add_child(self)
	header.add_child(entry)
	entry.hide()
	entry.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	entry.size_flags_horizontal = Control.SIZE_SHRINK_END
	entry.tooltip_text = "Inspect tickets"
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#161820")
	panel.border_color = Color("#987748")
	panel.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		panel.set_content_margin(side, 15)
	add_theme_stylebox_override("panel", panel)
	standard_panel = panel
	collection_panel.modulate_color = Color("#b4c4b7")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		collection_panel.set_content_margin(side, 17)
	shelf_scroll.follow_focus = true
	notice.add_theme_color_override("font_color", Counter.CREAM)
	add_theme_stylebox_override("embedded_border", panel)
	add_theme_color_override("title_color", Color("#ffdb87"))
	entry.custom_minimum_size = Vector2(136, 44)
	Marquee.tab(entry, Marquee.GOLD, 14, "ticket")
	entry.pressed.connect(open)
	get_ok_button().text = "Close"
	var body := VBoxContainer.new()
	add_child(body)
	body.add_child(home_bar)
	home_bar.hide()
	shelf_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(shelf_scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 7)
	shelf_scroll.add_child(rows)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(notice)
	window_input.connect(_binder_input)
	close_requested.connect(func():
		if show_binders: _close_collection())


func location() -> String:
	var run: RunState = host.run_state
	if run == null:
		return ""
	if host.current_screen == host.SCREEN_VICTORY and run.meta_collection_enabled_for_run():
		return "Take tickets home"
	if host.current_screen == host.SCREEN_GAME and host.current_game != null and host.current_game.get_id() == "scratch_tickets":
		return "Scratch mat"
	if not host.meta_session_active and host.current_game == null and host.current_screen in [host.SCREEN_ENVIRONMENT,host.SCREEN_RESULT,host.SCREEN_EVENT]:
		if Trade.Terms.at_table(run):
			return "Swap Table"
	if host.current_screen != host.SCREEN_ENVIRONMENT:
		return ""
	if not host.meta_session_active and run.is_current_home_environment() and run.home_state.get("owned", false):
		return "Ticket Shelf"
	if host.meta_session_active:
		if host.meta_session_location_id == host.META_LOCATION_HOME:
			return "Ticket Shelf"
		if host.meta_session_location_id == host._meta_pawn_location_id():
			return "Sealed stock"
	return ""


func sync_entry() -> void:
	var mode := location()
	if mode == "Sealed stock":
		if sal_clock.is_stopped():
			sal_calendar_day = SalPrints.today()
			sal_clock.start()
	else:
		sal_clock.stop()
	entry.text = mode
	entry.accessibility_name = mode
	entry.visible = not mode.is_empty() and mode not in ["Take tickets home","Swap Table","Scratch mat"]
	if host.run_report_screen != null and host.run_report_screen.ticket_button != null:
		host.run_report_screen.ticket_button.visible = mode == "Take tickets home"
	var at_sal := mode == "Sealed stock"
	if mode == "Swap Table" or at_sal: _install_table()
	if sal_machine != null and sal_machine.visible and not at_sal: sal_machine.close_counter()
	if table_view != null:
		var vendor_changed := table_view.sal_table != at_sal
		if table_open() and (vendor_changed or mode not in ["Sealed stock", "Swap Table"]): close_table()
		var arriving: bool = mode == "Swap Table" and (not table_view.visible or vendor_changed or displayed_run != host.run_state)
		table_view.sal_table = at_sal
		table_view.visible = mode == "Swap Table" or at_sal
		if at_sal:
			sal_table.refresh()
		elif mode == "Swap Table":
			if arriving:
				table_view.vendor_character = host.library.character("vince_ticket_scalper")
				_stock_table(host.run_state)
			sync_vendor_trip(host.run_state)
		host.room_focus_stage._place_price_screen()
	if visible and screen_mode == "Shop tickets" and host._shopkeeper_available(): return
	if visible and screen_mode != mode and not (mode == "Sealed stock" and (screen_mode == SAL_TICKET_COUNTER or SalPrints.LABELS.has(screen_mode))):
		hide()
	var canvas = host.environment_canvas
	if canvas != null:
		canvas.ticket_desk_mode = mode
		canvas.ticket_frames = []
		if mode == "Ticket Shelf":
			var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
			# Compare in place, but keep the canvas detached from the collection.
			var bags: Variant = host.meta_collection_service.presentation_snapshot().get("unopened_bags", [])
			var stock := StorageShelf.at_home(bags if bags is Array else [], shelf)
			if canvas.ticket_pile.items != stock:
				canvas.ticket_pile = StorageShelf.Pile.new(stock.duplicate(true))
			for id in shelf.frames:
				if shelf.copies.has(id):
					canvas.ticket_frames.append(shelf.copies[id])
		canvas.queue_redraw()


func open_from_fixture(storage: bool, slot: int) -> void:
	if location() != "Ticket Shelf": return
	open()
	if host.meta_session_active:
		var gallery := rows.get_child(0) as ShelfGallery
		gallery.activate_fixture(storage,slot)


func open() -> void:
	var mode := location()
	if mode == "Swap Table":
		open_table()
		return
	if mode == "Scratch mat":
		open_inventory(false)
		return
	_open_desk(mode)


func open_sal_ticket_counter() -> void:
	if location() == "Sealed stock":
		_open_desk(SAL_TICKET_COUNTER)


func open_sal_shop(shop: String) -> void:
	if location() != "Sealed stock" or not SalPrints.LABELS.has(shop): return
	if shop == SalPrints.TABLE:
		if sal_machine != null and sal_machine.visible: sal_machine.close_counter()
		_install_table()
		sal_table.reset()
		wallet_open = false
		wallet_page = 0
		screen_mode = shop
		table_view.set_browsing(true)
		sal_table.refresh()
		host._apply_focus_layout()
		table_view.grab_focus()
	else:
		if table_open(): close_table()
		if sal_machine == null:
			sal_machine = load("res://scripts/ui/tickets/sal_ticket_machine.gd").new()
			host.room_focus_stage.install_sal_machine(sal_machine)
		screen_mode = shop
		sal_machine.open_counter(self)
		host._apply_focus_layout()


func _check_sal_calendar() -> void:
	if sal_machine != null and sal_machine.visible and host.meta_collection_service.sal_machine_window() > sal_machine.shown_window:
		sal_machine.refresh_stock()
	var day := SalPrints.today()
	if day == sal_calendar_day: return
	sal_calendar_day = day
	host._refresh()
	if sal_machine != null and sal_machine.visible: sal_machine.refresh_stock()
	if table_view != null and table_view.sal_table:
		sal_table.refresh()


func show_filed_hand_ticket(series: String, slot: String, id: String, message: String, completed_page: String) -> void:
	binder_bookmark = {"series":series,"slot":slot}
	shelf_scroll.scroll_vertical = 0
	filed_hand_copy = id
	_open_desk("Ticket Shelf",true)
	notice.text = message
	var binder := rows.get_child(0) as MasterBinder
	binder.prepare_filed_copy(slot)
	binder.play(true,_present_hand_filing.bind(binder,slot,id,completed_page))


func _present_hand_filing(binder: MasterBinder, slot: String, id: String, completed_page: String) -> void:
	await get_tree().process_frame
	if not visible or filed_hand_copy.is_empty() or binder_closing or not is_instance_valid(binder): return
	var landing := binder.reveal_filed_copy(slot,id,completed_page)
	if landing == null: landing = binder.create_tween()
	landing.tween_interval(0.55)
	landing.tween_callback(_close_collection)


func _resume_after_filing() -> void:
	var filed_message := notice.text
	var id := filed_hand_copy
	filed_hand_copy = ""
	hide()
	_resume_scratch_mat.call_deferred(id,filed_message)


func _resume_scratch_mat(id: String, message: String) -> void:
	if not visible and location() == "Ticket Shelf": mat.resume_after_binder(id,message)


func _binder_input(event: InputEvent) -> void:
	if show_binders and event.is_action_pressed("ui_cancel"):
		set_input_as_handled()
		_close_collection()


func _close_collection() -> void:
	if not visible: return
	var destination := _resume_after_filing if not filed_hand_copy.is_empty() else hide
	if show_binders: _put_binder_away(destination)
	else: destination.call()


func _put_binder_away(after: Callable) -> void:
	if binder_closing: return
	var binder := rows.get_child(0) as MasterBinder
	if binder == null:
		after.call()
		return
	binder_closing = true
	binder.play(false,func():
		binder_closing = false
		after.call())


func _open_desk(mode: String, binders := false) -> void:
	screen_mode = mode
	ticket_index = mode == "Ticket Shelf" and not host.meta_session_active
	filter_by = ""
	clearing = []
	show_album = false
	show_binders = binders
	binder_closing = false
	retire_id = ""
	if screen_mode.is_empty():
		return
	title = "Master binders" if show_binders else SalPrints.LABELS.get(screen_mode, screen_mode)
	notice.text = ""
	refresh()
	var viewport_size: Vector2 = host.get_viewport_rect().size
	var home := screen_mode == "Ticket Shelf"
	popup_centered(Vector2i(minf(1140 if home else 700, viewport_size.x * 0.95), minf(660 if home else 510, viewport_size.y * 0.93)))
	if _at_counter(): Counter.turn_page(rows, host._reduce_motion_enabled())


func refresh(reuse_tickets := false) -> void:
	_home_chrome()
	# While Sal's counter is open, keep unchanged sale buttons attached.
	# Requote every bag below before reusing its action.
	var sales := {}
	var tickets := {}
	for child in rows.get_children():
		if reuse_tickets and ticket_index and child.has_meta(&"ticket_row"):
			tickets[child.get_meta(&"ticket_row")] = child
			continue
		if visible and screen_mode == "Sealed stock" and child.has_meta(&"sealed_sale"):
			var key: Array = child.get_meta(&"sealed_sale")
			if not sales.has(key):
				sales[key] = child
				continue
		rows.remove_child(child)
		child.queue_free()
	var run: RunState = host.run_state
	var service: MetaCollectionService = host.meta_collection_service
	match screen_mode:
		"Shop tickets":
			_line("The counter pays the printed face value for untouched tickets.")
			var owned := Trade.owned(run)
			for id: String in owned:
				var ticket: Dictionary = owned[id]
				if Trade.condition(ticket) != "Untouched": continue
				var definition := Collection.Series.definition(ticket.type_id)
				if not definition.is_empty(): _button(_actions(),"%s · Sell $%d" % [Trade.label(ticket),definition.price],_shop_sale.bind(id))
		"Ticket Shelf":
			if ticket_index:
				_all_tickets(service, tickets)
				return
			if show_binders:
				var binder := MasterBinder.new()
				rows.add_child(binder)
				binder.setup(self, service)
				return
			if show_album:
				_album(service)
				return
			var gallery := ShelfGallery.new()
			rows.add_child(gallery)
			gallery.setup(self, service)
		"Take tickets home":
			var owned := Trade.owned(run)
			if not owned.is_empty():
				_line("Take tickets home to scratch. Talk to Sal at the pawn shop to redeem filed winners for gold.")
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
		SAL_TICKET_COUNTER:
			var shelf := service.ticket_shelf()
			var offers := Collection.gold_claims(shelf)
			_line("Balance · %d gold" % int(service.presentation_snapshot().gold_balance))
			_line(Collection.gold_prize_terms())
			if offers.is_empty():
				_line("No unpaid home winners. Scratch a ticket at home or bring a winning ticket back from a run.")
			else:
				_line("Sal stamps each winning ticket once. You can redeem a winner already filed in a master set.")
				var total := 0
				for id: String in offers:
					var ticket: Dictionary = shelf.copies[id]
					total += int(offers[id])
					_line("%s · $%d prize" % [Trade.label(ticket), int(ticket.payout)])
					_button(_actions(), "Redeem for %d gold" % int(offers[id]), _claim_gold.bind({id: offers[id]}))
				if offers.size() > 1:
					_button(_actions(), "Redeem all %d winners for %d gold" % [offers.size(), total], _claim_gold.bind(offers))
		"Sealed stock":
			var shelf := service.ticket_shelf()
			rows.add_child(Counter.label("Balance   ·   %d gold" % int(service.presentation_snapshot().gold_balance), 16, Counter.GOLD, true))
			for series: String in Collection.Series.SETS:
				rows.add_child(Counter.label("%s   ·   %s" % [Collection.Series.name_of(series), Collection.lineup(series)], 16, Counter.CREAM, true))
				for product: String in Collection.PRODUCTS:
					var spec: Dictionary = Collection.PRODUCTS[product]
					var remaining := int(shelf.sal.get(series + "/" + product,0))
					var slip := Counter.panel(Counter.PAPER, 8)
					rows.add_child(slip)
					var line := HBoxContainer.new()
					slip.add_child(line)
					var copy := VBoxContainer.new()
					copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					line.add_child(copy)
					copy.add_child(Counter.label("%s   ·   %d left" % [spec.name, remaining], 16, Counter.Ticket.WINE, true))
					copy.add_child(Counter.label(spec.contents, 14, Counter.INK))
					_button(line, "Buy  ·  %d gold" % Collection.product_price(product, series), _buy.bind(product, series), remaining <= 0)
			for bag: Dictionary in service.unopened_bags():
				if bag.has("product"):
					var quote := service.sale_quote("bag", int(bag.instance_id))
					if quote.get("ok", false):
						var id := int(bag.instance_id)
						var caption := "Sell %s · %d gold" % [service.Collectibles.container_label(bag, resolver), quote.price]
						var key := [id, caption]
						if sales.has(key):
							rows.move_child(sales[key], rows.get_child_count() - 1)
							sales.erase(key)
						else:
							var actions := _actions()
							actions.set_meta(&"sealed_sale", key)
							_button(actions, caption, _sell_product.bind(id))
			for obsolete in sales.values():
				rows.remove_child(obsolete)
				obsolete.queue_free()


func tick_market(run: RunState) -> void:
	if table_view == null or table_view.sal_table: return
	if not table_open():
		_sync_price_screen()
		return
	if away != (Trade.Terms.trip(run)>=0) or quote_step != Trade.Market.elapsed_minutes(run)/Trade.Market.Exchange.INDICATION or market_revision != int(run.narrative_flags.get("scratch_market_revision",0)):
		_vendor_display(run)
	else:
		_sync_price_screen()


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
	if _at_counter():
		var dye := 2 if caption.begins_with("Sell") or caption == "Discard" else 1 if caption in ["Cancel", "Close", "Pack"] else 0
		var home_button := Counter.tab(caption, callback, dye, 14, 40)
		home_button.custom_minimum_size.x = minf(480, home_button.unwrapped_width())
		home_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		home_button.disabled = unavailable
		parent.add_child(home_button)
		return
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
	var shelf := service.ticket_shelf()
	var before: Array = shelf.frames.duplicate()
	if not _saved(Collection.toggle(shelf, id, field, service.available_ticket_slots())): return
	if before != shelf.frames:
		shelf_scroll.scroll_vertical = 0
		wall.play_change(before, id)
		play_paper(before.has(id))


func play_paper(removing: bool) -> void:
	host._play_environment_audio_cue("ticket_peel" if removing else "ticket_navigation", -13.0, "scratch_ticket_machine", {})


func _at_counter() -> bool:
	return screen_mode in ["Ticket Shelf", "Sealed stock", SAL_TICKET_COUNTER]


func _home_chrome() -> void:
	var home := _at_counter()
	borderless = home
	dialog_close_on_escape = not show_binders
	if home and collection_panel.texture == null:
		collection_panel.texture = Counter.Decision.MAT
	add_theme_stylebox_override("panel", collection_panel if home else standard_panel)
	get_ok_button().visible = not home
	get_ok_button().get_parent().visible = not home
	home_bar.visible = home
	if not home: return
	for child in home_bar.get_children():
		home_bar.remove_child(child)
		child.queue_free()
	if screen_mode != "Ticket Shelf":
		home_bar.add_child(Counter.label(title, 21, Counter.CREAM, true))
		_button(home_bar, "Close", _close_collection)
		return
	if not filed_hand_copy.is_empty():
		var space := Control.new()
		space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		home_bar.add_child(space)
		_button(home_bar,"Back to scratch mat",_close_collection)
		return
	if not host.meta_session_active:
		_button(home_bar, "Close", _close_collection)
		return
	for section: String in ["Wall frame", "All tickets", "Master binders", "Collection album"]:
		var active := section == ("All tickets" if ticket_index else "Master binders" if show_binders else "Collection album" if show_album else "Wall frame")
		var tab := Counter.tab(section, _select_home.bind(section), 2 if active else 0, 14, 42)
		tab.custom_minimum_size.x = tab.unwrapped_width()
		tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tab.accessibility_description = "Current page" if active else ""
		home_bar.add_child(tab)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_bar.add_child(space)
	var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
	if not shelf.hand_tickets.is_empty() or not shelf.hand_wrappers.is_empty():
		host.script_loader.queue_ticket_mat("scratch_tickets", not shelf.hand_wrappers.is_empty())
	_button(home_bar, "Scratch mat", _scratch_from_collection)
	_button(home_bar, "Close", _close_collection)


func _scratch_from_collection() -> void:
	if show_binders: _put_binder_away(open_inventory.bind(false))
	else: open_inventory(false)


func _select_home(section: String) -> void:
	if ticket_index == (section == "All tickets") and show_binders == (section == "Master binders") and show_album == (section == "Collection album"): return
	if show_binders:
		_put_binder_away(_show_home_section.bind(section))
	else: _show_home_section(section)


func _show_home_section(section: String) -> void:
	show_binders = section == "Master binders"
	show_album = section == "Collection album"
	ticket_index = section == "All tickets"
	clearing.clear()
	title = section
	retire_id = ""
	notice.text = ""
	shelf_scroll.scroll_vertical = 0
	refresh()
	Counter.turn_page(rows, host._reduce_motion_enabled())
	if show_binders:
		var binder := rows.get_child(0) as MasterBinder
		binder.play(true)
		play_paper(false)


func _toggle_binders() -> void:
	_select_home("Wall frame" if show_binders else "Master binders")


func announce_discoveries(discoveries: Array) -> void:
	if discoveries.is_empty(): return
	for copy: Dictionary in discoveries:
		var definition := Collection.Series.definition(copy.type_id)
		if definition.is_empty(): continue
		var finish := "Foil" if copy.get("foil", false) else "Standard"
		var line := "%s · %s" % [Trade.Edition.of(copy), finish]
		for set_id: String in Collection.Series.SETS:
			if Collection.Series.titles(set_id).has(copy.type_id):
				line += "\n%s master binder" % Collection.Series.name_of(set_id)
				break
		discovery_queue.append({"name": definition.display_name, "detail": line, "ticket": copy.duplicate()})
	if not is_instance_valid(discovery_layer): _next_discovery()


func _next_discovery() -> void:
	if discovery_queue.is_empty(): return
	var parent: Node = mat if mat != null and mat.visible else self if visible else host
	var panel := PanelContainer.new()
	discovery_layer = panel
	panel.set_as_top_level(true)
	panel.z_as_relative = false
	panel.z_index = 4095
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_right = -12
	panel.offset_left = -minf(392, panel.get_viewport_rect().size.x - 12)
	panel.offset_top = 12
	var plate := CollectionStyle.plate(Color("#eee2c4"), Color("#b39866"), 12)
	plate.set_content_margin(SIDE_TOP, 10)
	plate.set_content_margin(SIDE_BOTTOM, 10)
	plate.border_width_left = 4
	plate.shadow_color = Color("#00000070")
	plate.shadow_size = 4
	panel.add_theme_stylebox_override("panel", plate)
	var discovery: Dictionary = discovery_queue.pop_front()
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	panel.add_child(strip)
	var thumbnail := preload("res://scripts/ui/tickets/scratch_print_mount.gd").new()
	thumbnail.custom_minimum_size = Vector2(66, 85)
	strip.add_child(thumbnail)
	thumbnail.configure(discovery.ticket, true, true, false, host._reduce_motion_enabled())
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(body)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CollectionStyle.label(body, "New print discovery", 13, Color("#6d593d"))
	var headline := CollectionStyle.label(body, discovery.name, 20, CollectionStyle.INK, true)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var copy := CollectionStyle.label(body, discovery.detail, 14, CollectionStyle.INK)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not host._reduce_motion_enabled():
		panel.modulate.a = 0
		var arrival := panel.create_tween()
		arrival.tween_property(panel, "modulate:a", 1.0, 0.20)
		thumbnail.animate(discovery.ticket, false)
	get_tree().create_timer(5.5).timeout.connect(func():
		if is_instance_valid(panel): panel.queue_free()
		discovery_layer = null
		_next_discovery())


func _claim_gold(offers: Dictionary) -> void:
	if not visible or screen_mode != SAL_TICKET_COUNTER or location() != "Sealed stock": return
	var result: Dictionary = host.meta_collection_service.redeem_ticket_gold(offers)
	notice.text = result.message
	host._refresh()
	refresh()


func _all_tickets(service: MetaCollectionService, tickets: Dictionary) -> void:
	var shelf := service.ticket_shelf()
	var revision := service.state_revision()
	var reduced: bool = host._reduce_motion_enabled()
	var read_only: bool = not host.meta_session_active
	var filters := ["All tickets"]
	var entries := []
	for id: String in shelf.copies:
		var copy: Dictionary = shelf.copies[id]
		var series := Collection.set_for_print(copy)
		var group := Collection.Series.name_of(series)
		var value := int(copy.get("payout", 0)) if copy.get("settled", false) else int(Collection.Series.definition(copy.type_id).get("price", 0))
		var condition := Trade.condition(copy)
		var place := Collection.location(shelf, id)
		var fields := [group, "$%d" % value, condition, place]
		for field in fields:
			if not filters.has(field): filters.append(field)
		entries.append({"id": id, "fields": fields, "sort": [group, -value, condition, place]})
	entries.sort_custom(func(a,b): return a.sort[sort_by] < b.sort[sort_by])
	var bar := _actions()
	var order := OptionButton.new()
	for name in ["Set", "Value", "Condition", "Location"]: order.add_item("Sort by " + name)
	order.select(sort_by)
	order.item_selected.connect(func(i):
		sort_by = i
		refresh(revision == service.state_revision()))
	var filter := OptionButton.new()
	for name in filters: filter.add_item(name)
	filter.select(maxi(0, filters.find(filter_by)))
	filter.item_selected.connect(func(i):
		filter_by = filters[i]
		refresh(revision == service.state_revision()))
	for option in [order, filter]:
		Counter.selector(option)
		option.custom_minimum_size = Vector2(160, 42)
		bar.add_child(option)
	if read_only:
		_line("Look through your collection tonight. Move tickets after the run.")
	elif not clearing.is_empty():
		_line("Discard %d finished tickets with no prize left? Framed and filed tickets stay." % clearing.size())
		_button(bar, "Discard", _clear_finished.bind(true))
		_button(bar, "Cancel", _clear_finished.bind(false))
	else:
		var dead := service.dead_tickets()
		if not dead.is_empty():
			_button(bar, "Clear finished", func():
				clearing = dead
				refresh())
	if entries.is_empty(): _line("Bring a ticket home at the end of a night.")
	for row in entries:
		if filter_by in filters and filter_by != filters[0] and filter_by not in row.fields: continue
		var id: String = row.id
		var copy: Dictionary = shelf.copies[id]
		var key := [id, row.fields, read_only, reduced, retire_id == "ticket/" + id]
		if tickets.has(key):
			# Saving a move normalizes the entire shelf. Keep the actions only
			# for identical prints in the same place and follow the new record.
			var existing: PanelContainer = tickets[key]
			var print_mount: Mount = existing.get_meta(&"print_mount")
			if print_mount.ticket == copy:
				print_mount.ticket = copy
				rows.move_child(existing, rows.get_child_count() - 1)
				tickets.erase(key)
				continue
		var slip := Counter.panel(Counter.PAPER, 7)
		slip.set_meta(&"ticket_row", key)
		rows.add_child(slip)
		var line := HBoxContainer.new()
		slip.add_child(line)
		var mount := Mount.new()
		mount.custom_minimum_size = Vector2(76, 70)
		line.add_child(mount)
		mount.configure(copy, true, true, false, reduced)
		slip.set_meta(&"print_mount", mount)
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(body)
		body.add_child(Counter.label(Trade.label(copy) + "   ·   " + "  ·  ".join(row.fields), 15, Counter.INK, true))
		if read_only: continue
		if shelf.leases.has(id):
			body.add_child(Counter.label("Continue and finish the saved night to bring it back.", 14, Counter.INK))
		var actions := HFlowContainer.new()
		body.add_child(actions)
		if shelf.leases.has(id):
			_loan_row("ticket", id, actions)
			continue
		var targets := ["Box", "Binder"] if Collection.marked(copy) else ["Shelf", "Frame", "Packed", "Binder"]
		if not copy.get("settled", false) and not copy.get("paid", false): targets.append("Hand")
		for target in targets:
			if target != row.fields[3]:
				_button(actions, "Move to " + target if target != "Packed" else "Pack", _move_copy.bind(id, target))
	for obsolete in tickets.values():
		rows.remove_child(obsolete)
		obsolete.queue_free()


func _move_copy(id: String, target: String) -> void:
	if not host.meta_session_active or location() != "Ticket Shelf": return
	notice.text = host.meta_collection_service.move_ticket(id, target)
	play_paper(false)
	sync_entry()
	refresh(true)


func _clear_finished(confirm: bool) -> void:
	if confirm and host.meta_session_active and location() == "Ticket Shelf":
		notice.text = host.meta_collection_service.clear_dead_tickets(clearing)
	clearing = []
	sync_entry()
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
	rows.add_child(Counter.label("%d discoveries  ·  %d at home  ·  %d checked out" % [discovered, inventory.assets.size(), inventory.reservations.size()], 20, Counter.CREAM, true))
	_line("Current print sets · three editions, each with a foil")
	for series: String in Collection.Series.SETS:
		var page := Counter.panel(Counter.PAPER, 12)
		rows.add_child(page)
		var album := VBoxContainer.new()
		page.add_child(album)
		album.add_child(Counter.label(Collection.Series.name_of(series), 18, Counter.Ticket.WINE, true))
		for id: String in Collection.Series.titles(series):
			var title := Collection.Series.definition(id)
			var parts: Array[String] = []
			for edition: String in Trade.EDITIONS:
				var base := service.Collectibles.ticket_definition({"type_id": title.id, "edition": edition})
				var plain := seen.has(str(base))
				var foil := seen.has(str(base + 1))
				parts.append("%s %d/2" % [edition, int(plain) + int(foil)])
			album.add_child(Counter.label("%s    ·    %s" % [title.display_name, "    ·    ".join(parts)], 14, Counter.INK))
	_line("Discovered inventory")
	for definition: Dictionary in definitions:
		if seen.has(str(definition.itemdefid)):
			_line("%s · %d at home" % [definition.name, int(counts.get(definition.itemdefid, 0))])


func _loan_row(kind: String, id: String, actions: Control) -> void:
	var confirming := retire_id == kind + "/" + id
	_button(actions, "Remove for good" if confirming else "Find saved night", _resolve_loan.bind(kind, id))
	if confirming:
		_button(actions, "Leave it out", _cancel_retirement)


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
		notice.text = "Continue tonight’s run and finish it to bring this back."
	elif retire_id != kind + "/" + id:
		retire_id = kind + "/" + id
		notice.text = "The saved night is gone. Removing this copy is permanent."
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
		notice.text = "Discard this copy permanently? Its discovery will stay in your collection."
		refresh()
		return
	retire_id = ""
	_saved(host.meta_collection_service.release_shelf_copy(id))


func _file_shelf_copy(id: String) -> void:
	if location() != "Ticket Shelf": return
	var service: MetaCollectionService = host.meta_collection_service
	var shelf := service.ticket_shelf()
	var copy: Dictionary = shelf.copies.get(id,{})
	if copy.is_empty() or id in shelf.packed or id not in Collection.box_ids(shelf,Collection.marked(copy)): return
	var series := Collection.set_for_print(copy)
	var slot := Trade.variant_key(copy)
	binder_bookmark = {"series":series,"slot":slot}
	var message := ""
	var previous := str(shelf.binder_slots.get(slot,""))
	if previous.is_empty():
		message = service.change_binder_slot(series,copy.get("edition","Original"),copy.get("foil",false),copy.type_id,id,false)
	_select_home("Master binders")
	if not previous.is_empty() and Collection.marked(shelf.copies[previous]) and not Collection.marked(copy):
		rows.get_child(0)._confirm_discard(slot,previous,id)
	notice.text = message
	sync_entry()


func _take_in_hand(id: String, wrapper: bool) -> bool:
	if location() != "Ticket Shelf": return false
	if not host.meta_collection_service.set_home_hand(id,wrapper,true):
		notice.text = "Could not move that copy to your hand."
		return false
	shelf_selection = ""
	notice.text = "Moved to your hand."
	refresh()
	sync_entry()
	return true


func _resume_print(id: String) -> void:
	if not _take_in_hand(id,false): return
	open_inventory(false)
	if mat != null and mat.visible: mat.select_copy(id)


func _extract(id: String) -> void:
	if location() != "Take tickets home": return
	var service: MetaCollectionService = host.meta_collection_service
	var message := Collection.extract(service.ticket_shelf(), host.run_state, id, service.ticket_capacity())
	if _saved(message) and Collection.remove_returned_copies(service.ticket_shelf(), host.run_state):
		host._autosave_foundation_run("Ticket transfer saved.")
		refresh()


func _pack_container(id: int) -> void:
	if location() == "Ticket Shelf":
		_saved(host.meta_collection_service.pack_container(id))


func _buy(product: String, series: String) -> void:
	if location() == "Sealed stock":
		_saved(host.meta_collection_service.buy_ticket_product(product,series))


func _sell_product(id: int) -> void:
	if location() != "Sealed stock": return
	var service: MetaCollectionService = host.meta_collection_service
	var armed := service.arm_sale("bag", id)
	if armed.get("ok", false):
		_saved(str(service.confirm_sale(str(armed.token)).get("message", "Sold.")))


func _open_product(id: int) -> void:
	if location() == "Ticket Shelf":
		hide()
		host.meta_items.open_selected_meta_bag(id)


func open_pull_tabs(origin := "") -> void:
	var at_machine: bool = host.current_game != null and host.current_game.get_id() == "pull_tabs" and host.current_screen == host.SCREEN_GAME
	if not at_machine and origin.is_empty(): return
	if pull_tab_mat == null:
		# The mat depends on the playable cabinet. Room inspection only loads the stock model.
		pull_tab_mat = host.script_loader.consume_run_ui_script_prewarm_result(TAB_MAT_PATH).new()
		pull_tab_mat.install(host)
	if at_machine:
		pull_tab_mat.open_mat()
	else:
		pull_tab_mat.open_wallet(origin)


func open_inventory(merchant: bool) -> void:
	if table_open(): close_table()
	if host.run_state == null or host.run_state.is_terminal(): return
	if merchant:
		if host.meta_session_active or not host._shopkeeper_available(): return
		host.close_run_inventory()
		screen_mode = "Shop tickets"
		title = screen_mode
		notice.text = ""
		refresh()
		popup_centered_clamped(Vector2i(600,430),0.92)
		return
	hide()
	if mat == null:
		mat = host.script_loader.consume_run_ui_script_prewarm_result(MAT_PATH).new()
		mat.install(host)
	mat.open_mat()


func _shop_sale(id: String) -> void:
	notice.text = Stock.shop_sale(host.run_state,id,Collection.Series.catalog(),host._shopkeeper_available() and screen_mode=="Shop tickets")
	host._autosave_foundation_run("Counter sale saved.")
	host._refresh()
	refresh()


func _install_table() -> void:
	if table_view != null: return
	table_view = Display.new()
	table_view.hide()
	table_view.room = host.environment_canvas
	table_view.vendor_character = host.library.character("vince_ticket_scalper")
	host.room_focus_stage.install_table(table_view)
	host.room_focus_stage.price_screen.pressed.connect(_show_market_index)
	table_view.touch.connect(_table_touch)
	table_view.item_placed.connect(_placed)
	inspection = host.room_focus_stage.inspection
	inspection.put_back.connect(step_back)
	inspection.toggle_pile.connect(_toggle_inspected_pile)
	inspection.peeked.connect(_peeked)
	inspection.peek_closed.connect(_peek_closed)
	inspection.peek.sound.connect(func(cue: String): host._play_environment_audio_cue(cue, -6.0, "scratch_ticket_machine", {}))
	inspection.discuss.connect(_discuss_inspected.bind(false))
	inspection.other_buyers.connect(_discuss_inspected.bind(true))


func _show_market_index() -> void:
	if not table_open() or last_inspected_item.is_empty(): return
	last_inspected_item = {}
	_sync_price_screen()


func _sync_price_screen() -> void:
	if displayed_run == null or displayed_run != host.run_state: return
	if not last_inspected_item.is_empty():
		last_inspected_item = table_items.get(last_inspected_item.id, last_inspected_item)
	host.room_focus_stage.price_screen.show_market(displayed_run, last_inspected_item, resolver)


func receive_vendor_return(run: RunState, watching: bool) -> void:
	if Stock.receive_return(run,watching):
		if watching: _vendor_display(run)
		host._autosave_foundation_run("Vince returned from the machine.")


func _placed(id: String) -> void:
	var run: RunState = host.run_state
	if run != displayed_run or not run.narrative_flags.has(Stock.Layout.KEY): return
	var queue: Array = run.narrative_flags[Stock.Layout.KEY].placing
	if queue.is_empty() or queue.front() != id: return
	queue.pop_front()
	var layout: Dictionary = run.narrative_flags[Stock.Layout.KEY]
	if layout.get("moving_from_case",{}).get("id","") == id: layout.erase("moving_from_case")
	_vendor_display(run)
	if queue.is_empty(): host._autosave_foundation_run("Vince finished stocking the table.")


func sync_vendor_trip(run: RunState) -> void:
	if table_view == null: return
	var trip := Trade.Terms.trip(run)
	table_view.away = trip >= 0
	table_view.reduced_motion = host._reduce_motion_enabled()
	table_view.exit_fraction = clampf(float(run.game_clock_minutes - trip + Trade.Terms.LEAD) / 4.0, 0, 1) if trip >= 0 else 0.0
	table_view.queue_redraw()


func table_open() -> bool:
	return table_view != null and table_view.browsing


func step_back() -> void:
	if inspection != null and inspection.visible:
		inspection.clear()
		table_view.resume_browsing()
	elif wallet_open:
		wallet_open = false
		reviewing_pile = false
		wallet_page = 0
		if table_view.sal_table: sal_table.refresh()
		else: _vendor_display(host.run_state)
		table_view.grab_focus()
	else:
		close_table()


func _toggle_inspected_pile() -> void:
	if not table_open() or not inspection.visible: return
	_stage_trade_pile(str(inspection.item.id), true)


func _stage_trade_pile(id: String, from_inspection: bool) -> void:
	if not Pile.can_stage(table_items.get(id, {})): return
	var run: RunState = host.run_state
	var ids := Pile.selection(run)
	if ids.has(id):
		if not from_inspection: return
		ids.erase(id)
	else:
		ids.append(id)
	run.narrative_flags[Pile.KEY] = ids
	if from_inspection: step_back()
	_vendor_display(run)
	host._autosave_foundation_run("Trade pile saved.")


func _discuss_inspected(visitors: bool) -> void:
	if not table_open() or not inspection.visible: return
	if table_view.sal_table:
		sal_table.trade()
		return
	var item: Dictionary = table_items.get(inspection.item.id, {})
	if item.is_empty() or item.side != inspection.item.side: return
	if visitors:
		if item.side != "Vince": return
	elif Trade.Terms.trip(host.run_state) >= 0: return
	_start_table_talk(item.id,item.side,"visitors" if visitors else "item")
	if not host.run_state.pending_talk_event("vince_swap_offer").is_empty(): inspection.clear()


func close_table() -> void:
	if not table_open(): return
	inspection.clear()
	wallet_open = false
	reviewing_pile = false
	wallet_page = 0
	table_view.set_browsing(false)
	host.room_focus_stage.price_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_inspected_item = {}
	if table_view.sal_table: sal_table.reset()
	else: _sync_price_screen()
	host._apply_focus_layout()


func open_table() -> void:
	if location() != "Swap Table": return
	if host.current_screen == host.SCREEN_RESULT:
		host._set_current_screen(host.SCREEN_ENVIRONMENT)
	_install_table()
	screen_mode = "Swap Table"
	_stock_table(host.run_state)
	sync_vendor_trip(host.run_state)
	table_view.show()
	table_view.set_browsing(true)
	host.room_focus_stage.price_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	host._apply_focus_layout()
	table_view.grab_focus()


func _stock_table(run: RunState) -> void:
	inspection.market_run = run
	if displayed_run != run:
		inspection.clear()
		last_inspected_item = {}
		displayed_run = run
		reviewing_pile = false
		wallet_open = false
		page = 0
		wallet_page = 0
	if not run.narrative_flags.get("scratch_vendor_series",false):
		Stock.prepare(run, host.library.scratch_ticket_types)
		host._autosave_foundation_run("Vince’s stock saved.")
	if Stock.arrange_first_display(run): host._autosave_foundation_run("Vince’s display saved.")
	receive_vendor_return(run,true)
	_vendor_display(run)


func _vendor_display(run: RunState) -> void:
	if table_view==null:return
	Trade.set_for(run)
	quote_step=Trade.Market.elapsed_minutes(run)/Trade.Market.Exchange.INDICATION
	market_revision=int(run.narrative_flags.get("scratch_market_revision",0))
	away=Trade.Terms.trip(run)>=0
	var layout: Dictionary = run.narrative_flags.get(Stock.Layout.KEY,{})
	if layout.is_empty(): return
	var stock := _vendor_rows(run, layout, not away and Trade.Terms.at_table(run))
	var glass: Array = stock.glass
	var binder: Array = stock.binder
	var wallet: Array = stock.wallet
	var ids := Pile.selection(run)
	var pile := []
	for selected: String in ids.duplicate():
		var row: Dictionary = table_items.get(selected,{})
		if not Pile.can_stage(row):
			ids.erase(selected)
			continue
		row.in_pile = true
		pile.append(row)
	if pile.is_empty(): reviewing_pile = false
	wallet = pile if reviewing_pile else wallet.filter(func(row): return not row.get("in_pile",false))
	table_view.pile = pile
	table_view.pile_offer = int(Pile.quote(run,ids,resolver).get("price",0))
	table_view.set_restock(run,layout.placing,table_items)
	page=clampi(page,0,maxi(0,ceili(float(binder.size()) / Display.BINDER_CAPACITY)-1))
	wallet_page=clampi(wallet_page,0,maxi(0,ceili(wallet.size()/6.0)-1))
	table_view.glass=glass
	table_view.sleeves=binder
	table_view.wallet=wallet
	table_view.page=page
	table_view.wallet_open=wallet_open
	table_view.reviewing_pile=reviewing_pile
	table_view.wallet_page=wallet_page
	table_view.repaint()
	# A sold ticket stays in view until Vince has said his piece.
	if inspection.visible and not (inspection.peek.running() and not inspection.peek.verdict.is_empty()):
		var updated: Dictionary = table_items.get(inspection.item.id,{})
		if updated.is_empty() or updated.side != inspection.item.side: step_back()
		else: inspection.update_item(updated,away)
	_sync_price_screen()
	if host.crystal_ball_service != null and host.crystal_ball_service.current().get("objective") in ["sealed_scratch", "scratch_chase"]:
		host.inventory_ui.request_crystal_ball_refresh()


func _turn_page(delta: int) -> void:
	if wallet_open:wallet_page+=delta
	else:
		var new_page := clampi(page+delta,0,maxi(0,ceili(float(table_view.sleeves.size()) / Display.BINDER_CAPACITY)-1))
		if new_page != page: table_view.turn_sheet(delta)
		page=new_page
	_vendor_display(host.run_state)


func _table_touch(kind: String,id: String) -> void:
	if table_view.sal_table:
		if kind == "browse": host.activate_interactable_object(SalPrints.TABLE, true)
		elif table_open() and not inspection.visible: sal_table.touch(kind, id)
		return
	if kind == "browse":
		open_table()
		return
	if not table_open() or not host.run_state.pending_talk_event("vince_swap_offer").is_empty(): return
	if inspection.visible: return
	match kind:
		"leave": step_back()
		"page", "wallet_page": _turn_page(int(id))
		"add_to_pile":
			if wallet_open and not reviewing_pile: _stage_trade_pile(id, false)
		"offer_pile":
			if Pile.selection(host.run_state).size() >= 2 and Trade.Terms.trip(host.run_state)<0:
				_start_table_talk("","Bulk","bulk")
		"pile", "wallet":
			var opening_pile := kind == "pile"
			wallet_open = not wallet_open or reviewing_pile != opening_pile
			reviewing_pile = wallet_open and opening_pile
			wallet_page = 0
			_vendor_display(host.run_state)
		"select":
			var item: Dictionary = table_items.get(id, {})
			if item.is_empty(): return
			inspection.inspect(item,table_view.global_item_rect(id),Trade.Terms.trip(host.run_state) >= 0,host._reduce_motion_enabled())
			last_inspected_item = item
			_sync_price_screen()
			if item.side == "Ask" and host.run_state.meta_collection_enabled_for_run():
				host.meta_collection_service.note_print_seen(item)
		"talk", "chair": _start_table_talk("", "", "stand")


func _start_table_talk(id: String, side: String, page_name: String) -> void:
	var run: RunState = host.run_state
	if not Trade.Terms.at_table(run): return
	var minute := Trade.Market.elapsed_minutes(run)
	var context := {"type":"ticket_haggle", "source":"event_object", "id":id, "side":side, "page":page_name,
		"period":int(Trade.set_for(run).period), "minute":minute, "summary_tracks_live_conditions":true}
	if side == "Bulk": context["pile"] = Pile.selection(run).duplicate()
	if table_items.has(id):
		var item: Dictionary = table_items[id]
		context.print_info = {"label":item.label,"detail":item.detail,"info":item.get("info",""),"product":item.get("product",""),"condition":item.get("condition","")}
		context.print_info.purchase_cash = item.get("purchase_cash", -1)
	if side in ["Box", "Ask", "Vince", "Cargo"]:
		context.listed = _quote(id,side,true)
		context.market = _reference(id,side,minute)
	var speaker: Dictionary = host._resolve_character_speaker({"role":"vendor","name":"Vince","character_id":"vince_ticket_scalper","silhouette":"hoodie","presentation":"animated_character_model"},"vince_swap_offer")
	if not run.enqueue_triggered_event("vince_swap_offer","vendor",context,{"presentation":"talk","speaker":speaker}): return
	host._refresh_talk_dock()
	if table_open(): host.talk_dock.focus_vendor_response()
	host._autosave_foundation_run("Offer saved.")


func resolve_haggle(entry: Dictionary, choice: String) -> void:
	var c: Dictionary = entry.context
	var run: RunState = host.run_state
	var option := haggle_option(entry)
	if choice != option.get("background_choice",null) and not option.choices.any(func(row): return row.id == choice and row.enabled):
		host._refresh_talk_dock()
		return
	if choice in ["leave", "exit"]:
		run.complete_talk_event_resolution(entry.event_id)
		host._refresh_talk_dock()
		if choice == "exit": close_table()
		elif table_open() and not host.talk_dock.visible: table_view.resume_browsing()
		host._autosave_foundation_run("Conversation closed.")
		return
	if choice == "price_pile":
		_change_topic(run,"bulk")
		return
	if choice == "review_pile":
		run.complete_talk_event_resolution(entry.event_id)
		reviewing_pile = true
		wallet_open = true
		wallet_page = 0
		host._refresh_talk_dock()
		open_table()
		host._autosave_foundation_run("Reviewing trade pile.")
		return
	if choice.begins_with("bulk/"):
		var result := Pile.sell(run,c.get("pile",[]),int(choice.get_slice("/",2)),int(choice.get_slice("/",1)),resolver)
		_finish_trade(run,c,result)
		return
	if choice.begins_with("cash/"):
		_finish_trade(run,c,Trade.cash_with_vince(run,choice.get_slice("/",1)))
		return
	if choice.begins_with("all_cash/"):
		Trade.Terms.offer_all_cash(run, c.id, c.side, int(choice.get_slice("/",1)),
			int(choice.get_slice("/",2)), int(choice.get_slice("/",3)), int(choice.get_slice("/",4)))
		_change_topic(run, "haggle")
		return
	if choice in ["stand", "redeem", "buyers", "item", "details", "visitors", "haggle"]:
		_change_topic(run,choice)
		return
	if choice.begins_with("trade/"):
		var side := choice.get_slice("/",1)
		var period := int(choice.get_slice("/",2))
		var price := int(choice.get_slice("/",3))
		var result: String
		match side:
			"Box": result = Stock.buy_box(run, c.id, price, period, resolver)
			"Cargo": result = Stock.Cargo.sell(run,c.id,price,period,Collection.Series.catalog(),resolver)
			_: result = Trade.transact(run,c.id,side,price,period,Collection.Series.catalog())
		_finish_trade(run,c,result)
		return
	var live := _live_offer(c)
	var accepting := choice.begins_with("deal/")
	if not live.is_empty():
		var prior := Trade.Terms.receipt(run, c.id, c.side, live.period)
		var style := str(c.get("offer_style", ""))
		if style.is_empty() and not prior.is_empty(): style = "bold" if prior.get("bold", false) else "modest"
		if choice in ["bold", "modest"]: style = choice
		var deal := {}
		if not style.is_empty():
			deal = Trade.Terms.counter(run, c.id, c.side, live.period, live.listed, style == "bold", live.move, live.marked)
			Trade.Terms.save_counter(run, c.id, c.side, live.period, deal)
			if not accepting and wallet_open and table_open():
				_vendor_display(run)
		if accepting:
			var message: String
			match c.side:
				"Box": message = Stock.buy_box(run, c.id, deal.price, live.period, resolver)
				"Cargo": message = Stock.Cargo.sell(run,c.id,deal.price,live.period,Collection.Series.catalog(),resolver)
				_: message = Trade.transact(run,c.id,c.side,deal.price,live.period,Collection.Series.catalog())
			_finish_trade(run,c,message)
			return
		else:
			for pending: Dictionary in run.pending_triggered_events:
				if pending.get("event_id") == entry.event_id:
					pending.context["offer_style"] = style
					break
	host._autosave_foundation_run("Negotiation saved.")
	host._refresh_talk_dock()


func _change_topic(run: RunState, topic: String, result := "") -> void:
	for pending: Dictionary in run.pending_triggered_events:
		if pending.get("event_id") == "vince_swap_offer":
			pending.context.page = topic
			if topic == "bulk": pending.context["pile"] = Pile.selection(run).duplicate()
			if topic == "receipt": pending.context.result = result
			break
	host._autosave_foundation_run("Table conversation saved.")
	host._refresh_talk_dock()


func purchase_delivered(run: RunState, offer: Dictionary) -> bool:
	match offer.get("side", ""):
		"Ask": return run.narrative_flags.get(Trade.WALLET, {}).has(offer.id)
		"Box": return run.narrative_flags.get(Stock.Cargo.CARGO, {}).has(offer.id)
	return false


func _peeked(spots: Array, caught: bool) -> void:
	var run: RunState = host.run_state
	var id := str(inspection.item.id)
	var line := Trade.settle_peek(run, id, spots, caught, Collection.Series.catalog())
	if caught:
		_finish_trade(run, {"id": id, "side": "Ask"}, line)
	else:
		_vendor_display(run)
		inspection.item = table_items.get(id, inspection.item)
		host._autosave_foundation_run(line)


func _peek_closed(caught: bool) -> void:
	if caught:
		inspection.clear()
		_vendor_display(host.run_state)
		table_view.resume_browsing()


func _finish_trade(run: RunState, offer: Dictionary, result: String) -> void:
	var purchased := purchase_delivered(run, offer)
	if purchased: run.complete_talk_event_resolution("vince_swap_offer")
	var paid_prints := []
	if purchased and offer.side == "Ask":
		paid_prints.append(run.narrative_flags[Trade.WALLET][offer.id])
	announce_discoveries(host.meta_items.save_new_print_discoveries(paid_prints))
	_vendor_display(run)
	if purchased:
		host._refresh_talk_dock()
		host._autosave_foundation_run(result)
		host.script_loader.queue_ticket_mat("scratch_tickets", offer.side == "Box")
	else:
		_change_topic(run,"receipt",result)
	host._refresh()
	if purchased and table_open() and not host.talk_dock.visible:
		table_view.resume_browsing()
