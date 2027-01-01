extends HBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Style := preload("res://scripts/ui/tickets/scratch_collection_style.gd")
const Wall := preload("res://scripts/ui/tickets/scratch_wall_display.gd")
const Surface := preload("res://scripts/ui/tickets/scratch_storage_shelf.gd")
const Mount := preload("res://scripts/ui/tickets/scratch_print_mount.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const TICKETS_PER_PAGE := 6
var desk
var service: MetaCollectionService
var shelf: Dictionary
var box_ids: Array
var to_file: Array
var stock: Array
var bags := {}
var wall: Wall
var display := VBoxContainer.new()
var inspector := VBoxContainer.new()
var shelf_section := VBoxContainer.new()
var surface: Surface
var tiles := {}


# The run UI loads the gallery before the room first draws the shelf.
static func _static_init() -> void:
	Style.shelf_wood()
	Style.file_box()


func setup(owner_desk, collection: MetaCollectionService) -> void:
	desk = owner_desk
	service = collection
	shelf = service.ticket_shelf()
	var contents := Paper.box_contents(shelf)
	box_ids = contents.untouched
	to_file = contents.to_file
	var all_bags := service.unopened_bags()
	stock = Surface.at_home(all_bags,shelf)
	for bag: Dictionary in all_bags: bags[str(bag.instance_id)] = bag
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",20)
	add_child(display)
	display.size_flags_horizontal = SIZE_EXPAND_FILL
	display.size_flags_stretch_ratio = 2.1
	display.add_theme_constant_override("separation",6)
	var head := _row(display)
	Style.label(head,"Wall frame",26,Style.CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	Style.label(head,"%d / %d mounted" % [shelf.frames.size(),Paper.FRAME_CAPACITY],14,Style.BRASS)
	wall = Wall.new()
	display.add_child(wall)
	wall.size_flags_vertical = SIZE_EXPAND_FILL
	wall.setup(shelf,desk.host._reduce_motion_enabled())
	wall.print_selected.connect(_select.bind(false))
	desk.wall = wall
	display.add_child(shelf_section)
	inspector.size_flags_horizontal = SIZE_EXPAND_FILL
	inspector.add_theme_constant_override("separation",8)
	add_child(inspector)
	_draw_shelf()
	var id: String = desk.shelf_selection
	if not to_file.is_empty():
		_select(id if id in to_file else str(to_file.front()),false)
	elif desk.shelf_selection_is_bag and bags.has(id) and not shelf.hand_wrappers.has(id):
		_select(id,true)
	elif not desk.shelf_selection_is_bag and (id in box_ids or id in shelf.frames or shelf.leases.has(id)):
		_select(id,false)
	elif box_ids.is_empty() and not shelf.frames.is_empty():
		_select(str(shelf.frames.front()),false)
	elif box_ids.is_empty() and not stock.is_empty():
		_select(str(stock.front().instance_id),true)
	else:
		_open_box()


func activate_fixture(storage: bool, slot: int) -> void:
	if not storage:
		if slot >= 0 and slot < wall.ids.size(): _select(wall.ids[slot],false)
		return
	if slot > 0 and slot <= stock.size():
		_select(str(stock[slot-1].instance_id),true)
	elif not to_file.is_empty():
		_select(str(to_file.front()),false)
	else:
		_open_box()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	parent.add_child(row)
	return row


func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _last(count: int, per_page: int) -> int:
	return maxi(0,ceili(float(count)/per_page)-1)


func _pages(row: Control, page: int, last: int, step: Callable) -> void:
	if last == 0: return
	var prev := Style.button(row,"‹",step.bind(-1))
	prev.disabled = page == 0
	prev.tooltip_text = "Previous page"
	Style.label(row,"%d / %d" % [page+1,last+1],13,Style.BRASS)
	var next := Style.button(row,"›",step.bind(1))
	next.disabled = page == last
	next.tooltip_text = "Next page"


func _draw_shelf() -> void:
	_clear(shelf_section)
	var head := _row(shelf_section)
	Style.label(head,"Storage shelf",19,Style.CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	if not to_file.is_empty():
		Style.button(head,"To file (%d)" % to_file.size(),_select.bind(str(to_file.front()),false),"paper")
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf_section.add_child(scroll)
	surface = Surface.new()
	scroll.add_child(surface)
	surface.setup(stock,box_ids.size())
	scroll.custom_minimum_size.y = surface.custom_minimum_size.y + 16
	surface.box_chosen.connect(_open_box)
	surface.product_chosen.connect(_select.bind(true))
	if not stock.is_empty():
		var find_stock := MenuButton.new()
		head.add_child(find_stock)
		Style.menu(find_stock,"dark")
		find_stock.text = "Find stock (%d)  ▾" % stock.size()
		var menu := find_stock.get_popup()
		menu.allow_search = true
		for kind: String in Surface.Pile.SECTION_NAMES:
			if not surface.pile.sections.has(kind): continue
			menu.add_separator(Surface.Pile.SECTION_NAMES[kind],0)
			for slot: int in surface.pile.sections[kind]:
				menu.add_item(Surface.Pile.label(stock[slot-1]),slot)
		menu.id_pressed.connect(func(slot: int): _select(str(stock[slot-1].instance_id),true))


func _page_box(delta: int) -> void:
	desk.ticket_box_page = clampi(desk.ticket_box_page+delta,0,_last(box_ids.size(),TICKETS_PER_PAGE))
	_open_box()


func _open_box() -> void:
	desk.ticket_box_page = clampi(desk.ticket_box_page,0,_last(box_ids.size(),TICKETS_PER_PAGE))
	var id := "" if box_ids.is_empty() else str(box_ids[desk.ticket_box_page*TICKETS_PER_PAGE])
	_select(id,false)


func _select(id: String, sealed: bool) -> void:
	if id != desk.shelf_selection or desk.shelf_selection_is_bag != sealed:
		desk.retire_id = ""
	desk.shelf_selection = id
	desk.shelf_selection_is_bag = sealed
	_clear(inspector)
	tiles.clear()
	var in_box := not sealed and (id.is_empty() or id in box_ids)
	var loaned: bool = shelf.container_leases.has(id) if sealed else shelf.leases.has(id)
	wall.select_print("" if sealed else id)
	var slot := 0 if in_box else -1
	if sealed:
		for i in stock.size():
			if str(stock[i].instance_id) == id:
				slot = i+1
				break
	surface.select(slot)
	var head := _row(inspector)
	var title := "To file (%d)" % to_file.size() if not sealed and id in to_file else "Ticket box" if in_box else "On loan" if loaned else "Sealed stock" if sealed else "Framed print"
	Style.label(head,title,23,Style.CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	_loan_menu(head)
	if not sealed and id in to_file and to_file.size() > 1:
		var index := to_file.find(id)
		_pages(head,index,to_file.size()-1,func(delta: int): _select(str(to_file[index+delta]),false))
	if in_box:
		if id.is_empty():
			Style.label(inspector,"Your ticket box is empty.",15,Style.BRASS)
			return
		desk.ticket_box_page = floori(float(box_ids.find(id))/TICKETS_PER_PAGE)
		var navigation := _row(inspector)
		Style.label(navigation,"%d %s" % [box_ids.size(),"ticket" if box_ids.size()==1 else "tickets"],14,Style.BRASS).size_flags_horizontal = SIZE_EXPAND_FILL
		_pages(navigation,desk.ticket_box_page,_last(box_ids.size(),TICKETS_PER_PAGE),_page_box)
		if box_ids.size() > 1: _box_grid(id)
	if sealed:
		_bag_detail(id,loaned)
	else:
		_ticket_detail(id,in_box,loaned)


func _loan_menu(head: Control) -> void:
	if shelf.leases.is_empty() and shelf.container_leases.is_empty(): return
	var menu := MenuButton.new()
	head.add_child(menu)
	Style.menu(menu,"dark")
	menu.text = "Loans  ▾"
	var entries := []
	for id: String in shelf.leases:
		if shelf.copies.has(id):
			menu.get_popup().add_item(Paper.Trade.label(shelf.copies[id]))
			entries.append([id,false])
	for id: String in shelf.container_leases:
		if bags.has(id):
			menu.get_popup().add_item(service.Collectibles.container_label(bags[id],desk.resolver))
			entries.append([id,true])
	menu.get_popup().id_pressed.connect(func(i: int): _select(entries[i][0],entries[i][1]))


func _box_grid(selected: String) -> void:
	var grid := GridContainer.new()
	grid.columns = mini(3,box_ids.size())
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	inspector.add_child(grid)
	var start: int = desk.ticket_box_page*TICKETS_PER_PAGE
	for id: String in box_ids.slice(start,start+TICKETS_PER_PAGE):
		var copy: Dictionary = shelf.copies[id]
		var pick := Button.new()
		grid.add_child(pick)
		pick.custom_minimum_size.y = 125 if box_ids.size() <= 3 else 92
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		pick.clip_contents = true
		pick.add_theme_stylebox_override("normal",Style.plate(Color("#273b31"),Style.BRASS if id==selected else Color("#52624e"),0))
		pick.tooltip_text = Paper.Trade.label(copy)
		pick.accessibility_name = pick.tooltip_text
		var mount := Mount.new()
		pick.add_child(mount)
		mount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mount.offset_bottom = -18
		mount.configure(copy,true,true,true,desk.host._reduce_motion_enabled())
		var tag := Style.label(pick,"#%03d" % int(copy.get("serial",0)),12,Style.CREAM)
		tag.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		tag.offset_top = -19
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		pick.pressed.connect(_pick_tile.bind(id))
		tiles[id] = pick


func _pick_tile(id: String) -> void:
	_select(id,false)
	tiles[id].grab_focus()


func _ticket_detail(id: String, in_box: bool, loaned: bool) -> void:
	var copy: Dictionary = shelf.copies[id]
	_heading(str(copy.get("display_name","Ticket")))
	if not in_box or box_ids.size() == 1:
		var mount := Mount.new()
		mount.size_flags_vertical = SIZE_EXPAND_FILL
		mount.custom_minimum_size.y = 90
		inspector.add_child(mount)
		mount.configure(copy,true,true,true,desk.host._reduce_motion_enabled())
	var info := "#%03d  ·  %s  ·  %s" % [int(copy.get("serial",0)),Paper.Edition.of(copy),"Foil" if copy.get("foil",false) else "Standard"]
	if copy.get("misprint",false): info += "  ·  Double-struck"
	_text(info)
	_text("%s  ·  %s" % [Paper.Trade.condition(copy),copy.get("collection","Roadside Lottery")]).tooltip_text = str(copy.get("source",copy.get("origin_name","Vending machine")))
	var offers := Paper.gold_claims(shelf)
	if offers.has(id): _text("Sal offers %d gold for this winner at the pawn shop." % int(offers[id]))
	if id in shelf.packed: _text("Packed for a run")
	var actions := HFlowContainer.new()
	inspector.add_child(actions)
	if loaned:
		desk._loan_row("ticket",id,actions)
		return
	if id in to_file:
		var slot := Paper.Trade.variant_key(copy)
		var series := Paper.set_for_print(copy)
		var occupied: bool = shelf.binder_slots.has(slot)
		if occupied: _text("This master-set pocket already holds a copy.")
		if not series.is_empty():
			desk._button(actions,"View master set" if occupied else "File in master set",desk._file_shelf_copy.bind(id))
		if Paper.Trade.condition(copy) == "Partly scratched":
			_text("Finish scratching to reveal the prize before filing this copy.")
			desk._button(actions,"Move to hand",desk._take_in_hand.bind(id,false))
			desk._button(actions,"Finish scratching",desk._resume_print.bind(id))
		if desk.retire_id == id and offers.has(id): _text("Discarding forfeits the unclaimed %d gold." % offers[id])
		desk._button(actions,"Confirm discard" if desk.retire_id == id else "Discard",desk._retire.bind(id))
		if desk.retire_id == id: desk._button(actions,"Keep copy",desk._cancel_retirement)
		return
	var framed: bool = id in shelf.frames
	desk._button(actions,"Take down" if framed else "Hang print",desk._toggle.bind(id,"frames"),not framed and shelf.frames.size()>=Paper.FRAME_CAPACITY)
	desk._button(actions,"Unpack" if id in shelf.packed else "Pack for run",desk._toggle.bind(id,"packed"))
	if not framed and id not in shelf.packed:
		desk._button(actions,"Move to hand",desk._take_in_hand.bind(id,false))
		var slot := Paper.Trade.variant_key(copy)
		var state := Paper.slot_state(shelf,slot)
		if state != "Unscratched" and not Paper.set_for_print(copy).is_empty():
			desk._button(actions,"Replace scratched copy" if state == "Scratched" else "File in master set",desk._file_shelf_copy.bind(id))
		desk._button(actions,"Discard for good" if desk.retire_id==id else "Discard copy",desk._retire.bind(id))
		if desk.retire_id==id: desk._button(actions,"Keep copy",desk._cancel_retirement)


func _bag_detail(id: String, loaned: bool) -> void:
	var bag: Dictionary = bags[id]
	_heading(service.Collectibles.container_label(bag,desk.resolver))
	var product := str(bag.get("product",""))
	var zoom := HSlider.new() if product == "pack" else null
	var preview := Control.new()
	preview.size_flags_vertical = SIZE_EXPAND_FILL
	preview.custom_minimum_size.y = 90
	inspector.add_child(preview)
	preview.draw.connect(func():
		var area := Rect2(Vector2.ZERO,preview.size).grow(-10)
		if Paper.PRODUCTS.has(product):
			var frame := Art.shelf_package_frame(area,Art.Styles.resolve(product,bag.get("series","")),zoom.value if zoom else 0.0)
			Art.draw(preview,bag.merged({"box":true},true),frame,false,desk.host._reduce_motion_enabled())
		else:
			preview.draw_texture_rect(Surface.ENVELOPE,Art.Regions.art_frame(area,Surface.ENVELOPE.get_size()),false))
	if zoom:
		var row := _row(inspector)
		Style.label(row,"Pack zoom",14,Style.BRASS)
		zoom.max_value = 1.0
		zoom.step = 0.05
		zoom.size_flags_horizontal = SIZE_EXPAND_FILL
		zoom.custom_minimum_size = Vector2(72,32)
		zoom.accessibility_name = "Pack zoom"
		zoom.tooltip_text = "Move the pack closer for a better look"
		row.add_child(zoom)
		zoom.value_changed.connect(func(_value: float): preview.queue_redraw())
	_text(str(bag.get("contents","One rolled collection item")))
	var packed: bool = id in shelf.container_packed
	if packed: _text("Packed for Punchline")
	var actions := HFlowContainer.new()
	inspector.add_child(actions)
	if loaned:
		desk._loan_row("container",id,actions)
		return
	desk._button(actions,"Unpack" if packed else "Pack for Punchline",desk._pack_container.bind(int(id)))
	if Paper.PRODUCTS.has(product) and not packed:
		desk.host.script_loader.queue_ticket_mat("scratch_tickets", true)
		desk._button(actions,"Move to hand",desk._take_in_hand.bind(id,true))
	desk._button(actions,"Open on scratch mat" if Paper.PRODUCTS.has(bag.get("product","")) else "Open on Bag Shelf",desk._open_product.bind(int(id)),packed)


func _heading(caption: String) -> void:
	var label := Style.label(inspector,caption,20,Style.CREAM,true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _text(caption: String) -> Label:
	var label := Style.label(inspector,caption,14,Style.BRASS)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
