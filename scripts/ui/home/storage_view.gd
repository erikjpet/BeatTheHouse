extends VBoxContainer

const Counter := preload("res://scripts/ui/home/counter.gd")
var reduced := false

signal action_requested(id: String, args: Dictionary)
signal selected(key: String)

var data := {}
var texture_for: Callable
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
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	Counter.field(search)
	add_child(tools)
	search.placeholder_text = "Find an item"
	search.clear_button_enabled = true
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.text_changed.connect(func(_s): _render())
	for label in ["Name", "Tier", "Collection", "Newest"]: sort.add_item("Sort by " + label)
	sort.item_selected.connect(func(_i): _render())
	filter.item_selected.connect(func(_i): _render())
	bag.item_selected.connect(func(i): action_requested.emit("choose", {"id": data.bags[i].id}))
	for control in [search, sort, filter, bag]:
		control.custom_minimum_size.y = 42
		if control is OptionButton:
			control.fit_to_longest_item = false
			control.custom_minimum_size.x = 154
			control.size_flags_horizontal = SIZE_EXPAND_FILL
			Counter.selector(control)
		tools.add_child(control)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	add_child(body)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	for i in 3:
		var panel := Counter.panel(Counter.PAPER if i == 2 else Counter.FELT, 12)
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
		body.add_child(panel)
		var column := VBoxContainer.new()
		panel.add_child(column)
		var title := Counter.label("", 18, Counter.GOLD, true)
		column.add_child(title)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = SIZE_EXPAND_FILL
		scroll.follow_focus = true
		column.add_child(scroll)
		var box := detail if i == 2 else VBoxContainer.new()
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 6)
		scroll.add_child(box)
		sides.append({"box": box, "title": title})
		if i == 2: title.hide()


func refresh(model: Dictionary, art: Callable) -> void:
	data = model
	texture_for = art
	selection = model.selected_key
	sides[0].title.text = model.left
	sides[1].title.text = model.right
	bag.clear()
	bag.tooltip_text = "Choose one bag to carry next night. The others stay in storage."
	bag.visible = not data.bags.is_empty()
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
	for side in 2:
		if not populated[side]: sides[side].box.add_child(Counter.label("Nothing here", 14, Counter.CREAM))
	if not inspected:
		if not data.bags.is_empty():
			_copy("Your loadout", 18)
			_copy("Your chosen bag adds space to your pockets. Other bags stay at Home.", 14)
		_copy("Select an item to inspect it. Use Take or Store to move it.", 15)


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
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.y = 74
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.texture = texture_for.call(row.art)
	art.visible = art.texture != null
	detail.add_child(art)
	_copy(row.name, 18)
	var rarity := "" if row.tier.is_empty() else "%s rarity" % row.tier
	_copy(" · ".join([rarity, row.collection, row.place].filter(func(s): return s != "")), 13)
	_copy("   ".join([row.wear, row.price]), 14)
	if not row.actions.is_empty():
		match row.actions[0].id:
			"move":
				_copy("Store leaves this at Home next night." if row.packed else "Take packs this for your next night.", 13)
			"night", "legacy":
				_copy("Store leaves this at Home." if row.packed else "Take adds this to your inventory tonight.", 13)
	for action in row.actions:
		var button := Counter.tab(action.label, _send.bind(action), 1 if action.id == "display" else 0, 15, 44)
		detail.add_child(button)
	_copy(row.summary, 14)
	Counter.turn_page(detail, reduced)
