extends VBoxContainer

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const Counter := preload("res://scripts/ui/home/counter.gd")
var reduced := false

signal action_requested(id: String, args: Dictionary)
signal selected(key: String)

var data := {}
var texture_for: Callable
var tools := HFlowContainer.new()
var body := BoxContainer.new()
var lists := ScrollContainer.new()
var search := LineEdit.new()
var sort := OptionButton.new()
var filter := OptionButton.new()
var filters := {}
var bag := OptionButton.new()
var sides := []
var detail := VBoxContainer.new()
var selection := ""


func _init() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 9)
	tools.add_theme_constant_override("h_separation", 8)
	tools.add_theme_constant_override("v_separation", 6)
	Counter.field(search)
	add_child(tools)
	search.placeholder_text = "Find an item"
	search.custom_minimum_size.x = 158
	search.clear_button_enabled = true
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.text_changed.connect(func(_s): _render())
	for label in ["Name", "Tier", "Collection", "Newest"]: sort.add_item("Sort by " + label)
	sort.item_selected.connect(func(_i): _render())
	filter.item_selected.connect(func(_i): _render())
	bag.item_selected.connect(func(i): action_requested.emit("choose", {"id": data.bags[i].id}))
	for control in [search, sort, filter, bag]:
		control.custom_minimum_size.y = 44
		if control is OptionButton:
			control.fit_to_longest_item = false
			control.custom_minimum_size.x = 140
			control.size_flags_horizontal = SIZE_EXPAND_FILL
			Counter.selector(control)
		tools.add_child(control)
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(body)
	var manifest := Counter.panel(Marquee.NIGHT, 12)
	manifest.size_flags_horizontal = SIZE_EXPAND_FILL
	manifest.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(manifest)
	manifest.add_child(lists)
	lists.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lists.follow_focus = true
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	lists.add_child(column)
	for i in 2:
		var title := Counter.label("", 17, Marquee.MINT if i == 0 else Marquee.GOLD, true)
		column.add_child(title)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		column.add_child(box)
		sides.append({"box": box, "title": title})
	var receipt := Counter.panel(Counter.PAPER, 14)
	receipt.size_flags_horizontal = SIZE_EXPAND_FILL
	receipt.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(receipt)
	var scroll := ScrollContainer.new()
	receipt.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 9)
	scroll.add_child(detail)


func refresh(model: Dictionary, art: Callable) -> void:
	data = model
	texture_for = art
	selection = model.selected_key
	sides[0].title.text = model.left
	sides[1].title.text = model.right
	bag.clear()
	bag.tooltip_text = "Choose one bag to carry next night. The others stay in storage."
	bag.visible = data.bags.size() > 1
	sides[0].title.tooltip_text = data.bags[0].name if data.bags.size() == 1 else ""
	for row in data.bags: bag.add_item(row.name)
	var old := filter.text
	filters = {"All items": [], "Worn": ["worn", true]}
	for row in data.rows:
		for field in ["tier", "collection", "type"]:
			if not row[field].is_empty(): filters[field.capitalize() + " · " + row[field]] = [field, row[field]]
		for game in row.games:
			if game != "": filters["Helps · " + str(game).capitalize()] = ["games", game]
	filter.clear()
	for label in filters: filter.add_item(label)
	filter.select(maxi(0, filters.keys().find(old)))
	var browse: bool = data.rows.size() > 5 or not search.text.is_empty() or filter.selected > 0
	for field in [search, sort, filter]: field.visible = browse
	tools.visible = browse or bag.visible
	_render()


func _clear(box: Control) -> void:
	for node in box.get_children():
		# Keep the pressed control in the tree through the touch release.
		node.hide()
		node.queue_free()


func _render() -> void:
	if data.is_empty(): return
	var focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var restore := focus != null and is_ancestor_of(focus) and focus is Button and not focus is OptionButton
	for side in sides: _clear(side.box)
	_clear(detail)
	detail.get_parent().scroll_vertical = 0
	var field: String = ["name", "tier", "collection", "newest"][sort.selected]
	var rows: Array = data.rows.duplicate()
	rows.sort_custom(func(a, b):
		if a[field] == b[field]: return a.name < b.name
		if field == "tier": return ["Blue","Purple","Pink","Red","Gold"].find(a.tier) < ["Blue","Purple","Pink","Red","Gold"].find(b.tier)
		return a[field] > b[field] if field == "newest" else a[field] < b[field])
	var choices := ButtonGroup.new()
	var populated := [false, false]
	var inspected := false
	var rule: Array = filters.get(filter.text, [])
	for row in rows:
		if not rule.is_empty():
			if rule[0] == "games":
				if not row.games.has(rule[1]): continue
			elif row[rule[0]] != rule[1]: continue
		if not search.text.is_empty() and " ".join([row.name, row.summary, row.collection, row.place, row.tier, row.type]).findn(search.text) < 0: continue
		var line := str(row.name)
		if row.place not in ["Carrying", "At Home"]: line += "\n" + str(row.place)
		var button := Button.new()
		Counter.dress(button)
		button.pressed.connect(_select.bind(row))
		button.text = line
		button.tooltip_text = line
		button.accessibility_name = line + (", carrying" if row.packed else ", at Home")
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 49
		button.clip_text = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.texture_filter = TEXTURE_FILTER_NEAREST
		button.add_theme_constant_override("icon_max_width", 34)
		button.icon = texture_for.call(row.art)
		button.toggle_mode = true
		button.button_group = choices
		button.button_pressed = selection == row.key
		var side := 0 if row.packed else 1
		populated[side] = true
		sides[side].box.add_child(button)
		if selection == row.key:
			inspected = true
			_details(row)
			if restore: button.grab_focus()
			if is_inside_tree(): lists.call_deferred("ensure_control_visible", button)
	for side in 2:
		if not populated[side]:
			var empty := "Nothing packed" if side == 0 else "Nothing stored"
			if filter.selected > 0 or not search.text.is_empty(): empty = "No matches"
			sides[side].box.add_child(Counter.label(empty, 14, Marquee.QUIET))
	if not inspected:
		_copy("Your bag", 19)
		_copy("Select an item to inspect it. Take packs it. Store leaves it at Home.", 15)


func _select(row: Dictionary) -> void:
	detail.get_parent().scroll_vertical = 0
	if row.key == selection: return
	selection = row.key
	selected.emit(selection)
	_clear(detail)
	_details(row)


func _send(action: Dictionary) -> void:
	action_requested.emit(action.id, action.payload)


func _copy(line: String, font: int) -> void:
	if line.strip_edges().is_empty(): return
	var label := Counter.label(line.strip_edges(), font, Counter.INK, font >= 18)
	detail.add_child(label)


func _details(row: Dictionary) -> void:
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	detail.add_child(heading)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(56, 56)
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.texture = texture_for.call(row.art)
	art.visible = art.texture != null
	heading.add_child(art)
	heading.add_child(Counter.label(row.name, 20, Counter.INK, true))
	var rarity := "" if row.tier.is_empty() else "%s rarity" % row.tier
	var place := "" if row.place in ["Carrying", "At Home"] else str(row.place)
	_copy("  ·  ".join([rarity, row.collection, place].filter(func(s): return s != "")), 14)
	_copy(row.summary, 15)
	_copy("  ·  ".join([row.wear, row.price].filter(func(s): return s != "")), 14)
	for action in row.actions:
		var button := Counter.tab(action.label, _send.bind(action), 1 if action.id == "display" else 0, 16, 46)
		detail.add_child(button)
	Counter.turn_page(detail, reduced)
