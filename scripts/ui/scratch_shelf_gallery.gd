extends HBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const Wall := preload("res://scripts/ui/scratch_wall_display.gd")
const Mount := preload("res://scripts/ui/scratch_print_mount.gd")
var desk
var service: MetaCollectionService
var shelf: Dictionary
var tickets := {}
var bags := {}
var buttons := {}
var grid := Control.new()
var detail := VBoxContainer.new()
var sidebar := VBoxContainer.new()
var previous := ""
var selected_box := Style.plate(Color("#384a3d"), Style.BRASS, 0)
var plain_box := Style.plate(Color("#23372c"), Color("#52624e"), 0)


func setup(owner_desk, collection: MetaCollectionService) -> void:
	desk = owner_desk
	service = collection
	shelf = service.ticket_shelf()
	for id: String in shelf.copies:
		if id not in shelf.binder_slots.values(): tickets[id] = shelf.copies[id]
	for bag: Dictionary in service.unopened_bags():
		bags[str(bag.instance_id)] = bag
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 16)
	add_child(sidebar)
	sidebar.size_flags_horizontal = SIZE_EXPAND_FILL
	sidebar.size_flags_stretch_ratio = 0.37
	sidebar.add_theme_constant_override("separation", 8)
	var heading := HBoxContainer.new()
	sidebar.add_child(heading)
	Style.label(heading,"Wall frame",23,Style.CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	Style.label(heading,"%d / 3" % shelf.frames.size(),14,Style.BRASS)
	var wall := Wall.new()
	sidebar.add_child(wall)
	wall.setup(shelf, desk.host._reduce_motion_enabled())
	wall.custom_minimum_size.y = 150
	desk.wall = wall
	var rule := HSeparator.new()
	sidebar.add_child(rule)
	sidebar.add_child(detail)
	detail.size_flags_vertical = SIZE_EXPAND_FILL
	if not bags.is_empty():
		var menu := MenuButton.new()
		sidebar.add_child(menu)
		Style.menu(menu, "dark")
		menu.text = "Sealed stock  ·  %d  ▾" % bags.size()
		var ids := bags.keys()
		for id: String in ids:
			menu.get_popup().add_item("%s  #%s" % [service.Collectibles.container_label(bags[id], desk.resolver), id])
		menu.get_popup().id_pressed.connect(func(index: int): _select(ids[index], true))
	var display := VBoxContainer.new()
	display.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(display)
	var shelf_header := HBoxContainer.new()
	display.add_child(shelf_header)
	Style.label(shelf_header,"Ticket shelf",25,Style.CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	Style.label(shelf_header,"%d / %d tickets" % [tickets.size(),service.ticket_capacity()],14,Style.BRASS)
	display.add_child(grid)
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	grid.resized.connect(_layout)
	for id: String in tickets: _tile(id)
	if tickets.is_empty():
		Style.label(grid,"Bring a ticket home or open a sealed pack.",15,Style.CREAM)
	if desk.shelf_selection_is_bag and bags.has(desk.shelf_selection):
		_select(desk.shelf_selection, true)
	elif tickets.has(desk.shelf_selection):
		_select(desk.shelf_selection, false)
	elif not tickets.is_empty():
		_select(tickets.keys()[0], false)
	elif not bags.is_empty():
		_select(bags.keys()[0], true)
	_layout()


func _tile(id: String) -> void:
	var ticket: Dictionary = tickets[id]
	var button := Button.new()
	button.clip_contents = true
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", plain_box)
	button.add_theme_stylebox_override("hover", Style.plate(Color("#314335"), Color("#a89168"), 0))
	button.add_theme_stylebox_override("pressed", selected_box)
	button.tooltip_text = "%s\n%s · %s" % [Paper.Trade.label(ticket),Paper.Trade.condition(ticket),_custody(id)]
	button.accessibility_name = button.tooltip_text
	grid.add_child(button)
	var mount := Mount.new()
	button.add_child(mount)
	mount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mount.offset_bottom = -19
	mount.configure(ticket, true, true, true, desk.host._reduce_motion_enabled())
	var tag := Style.label(button, "#%03d" % int(ticket.get("serial",0)),12, Style.CREAM)
	tag.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	tag.offset_top = -20
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	button.pressed.connect(_select.bind(id, false))
	buttons[id] = button


func _layout() -> void:
	var count := buttons.size()
	if count == 0 or grid.size.x <= 0 or grid.size.y <= 0: return
	const GAP := 4.0
	var columns := 1
	var cell := Vector2.ZERO
	var best := -1.0
	for candidate in range(1, count + 1):
		var rows := ceili(float(count) / candidate)
		var space := (grid.size + Vector2.ONE * GAP) / Vector2(candidate,rows) - Vector2.ONE * GAP
		var fit := minf(space.x / 1.24,space.y)
		if fit > best:
			best = fit
			columns = candidate
			cell = space.min(Vector2(180,132)).floor()
	var i := 0
	for button: Button in buttons.values():
		button.position = Vector2(i % columns, floori(float(i)/columns)) * (cell + Vector2.ONE * GAP)
		button.size = cell
		i += 1


func _custody(id: String) -> String:
	if shelf.leases.has(id): return "On loan"
	if id in shelf.frames: return "On the wall"
	if id in shelf.packed: return "Packed for a run"
	return "On the shelf"


func _select(id: String, sealed: bool) -> void:
	if buttons.has(previous): buttons[previous].add_theme_stylebox_override("normal", plain_box)
	if desk.shelf_selection != id or desk.shelf_selection_is_bag != sealed: desk.retire_id = ""
	desk.shelf_selection = id
	desk.shelf_selection_is_bag = sealed
	previous = "" if sealed else id
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	if sealed:
		var bag: Dictionary = bags[id]
		_heading(service.Collectibles.container_label(bag,desk.resolver))
		_text(str(bag.get("contents","One rolled collection item")))
		var actions := HFlowContainer.new()
		detail.add_child(actions)
		if shelf.container_leases.has(id):
			_text("On loan")
			desk._loan_row("container",id,actions)
		else:
			var packed: bool = shelf.container_packed.has(id)
			desk._button(actions,"Unpack" if packed else "Pack for Punchline",desk._pack_container.bind(int(id)))
			desk._button(actions,"Open on Bag Shelf",desk._open_product.bind(int(id)),packed)
		return
	buttons[id].add_theme_stylebox_override("normal", selected_box)
	var copy: Dictionary = tickets[id]
	_heading(str(copy.get("display_name","Ticket")))
	var preview := Mount.new()
	preview.custom_minimum_size.y = 52
	preview.size_flags_vertical = SIZE_EXPAND_FILL
	detail.add_child(preview)
	preview.configure(copy,true,true,true,desk.host._reduce_motion_enabled())
	var info := "#%03d  ·  %s  ·  %s" % [int(copy.get("serial",0)),copy.get("edition","Original"),"Foil" if copy.get("foil",false) else "Standard"]
	if copy.get("misprint",false): info += "  ·  Double-struck"
	_text(info)
	_text("%s  ·  %s" % [Paper.Trade.condition(copy),_custody(id)])
	_text(str(copy.get("collection","Roadside Lottery"))).tooltip_text = str(copy.get("source",copy.get("origin_name","Vending machine")))
	var actions := HFlowContainer.new()
	detail.add_child(actions)
	if shelf.leases.has(id):
		desk._loan_row("ticket",id,actions)
		return
	desk._button(actions, "Take down" if id in shelf.frames else "Hang print",desk._toggle.bind(id,"frames"))
	desk._button(actions, "Unpack" if id in shelf.packed else "Pack for run",desk._toggle.bind(id,"packed"))
	if id not in shelf.frames and id not in shelf.packed:
		desk._button(actions, "Confirm retirement" if desk.retire_id == id else "Retire copy",desk._retire.bind(id))
		if desk.retire_id == id: desk._button(actions,"Keep copy",desk._cancel_retirement)


func _heading(caption: String) -> void:
	var label := Style.label(detail,caption,21,Style.CREAM,true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _text(caption: String) -> Label:
	var label := Style.label(detail,caption,14,Style.BRASS)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
