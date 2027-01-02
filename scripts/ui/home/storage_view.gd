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
var _detail_row: Dictionary = {}
var _heading: ItemHeading
var _price: ItemPrice
var _effect_lines: Array[Label] = []
var _next_effect := 0


class ItemButton extends Button:
	var row: Dictionary


class ItemHeading extends HBoxContainer:
	var art := TextureRect.new()
	var title := Counter.label("", 19, Counter.INK, true)
	var tags := Counter.label("", 13, Counter.Ticket.GREEN)

	func _init() -> void:
		add_theme_constant_override("separation", 12)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(56, 56)
		art.texture_filter = TEXTURE_FILTER_NEAREST
		add_child(art)
		var titles := VBoxContainer.new()
		titles.alignment = BoxContainer.ALIGNMENT_CENTER
		titles.size_flags_horizontal = SIZE_EXPAND_FILL
		add_child(titles)
		titles.add_child(title)
		titles.add_child(tags)


class ItemPrice extends HBoxContainer:
	var wear := Counter.label("", 14, Counter.Ticket.GREEN)
	var quote := Counter.label("", 14, Counter.INK)

	func _init() -> void:
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(wear)
		add_child(quote)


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
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 9)
		column.add_child(heading)
		var accent := Marquee.MINT if i == 0 else Marquee.GOLD
		var mark := TextureRect.new()
		mark.texture = Marquee.icon("bag" if i == 0 else "door")
		mark.modulate = accent
		mark.size_flags_vertical = SIZE_SHRINK_CENTER
		heading.add_child(mark)
		var title := Counter.label("Carrying" if i == 0 else "At Home", 17, Marquee.TEXT, true)
		heading.add_child(title)
		var pips := Control.new()
		pips.custom_minimum_size = Vector2(76, 12)
		pips.size_flags_vertical = SIZE_SHRINK_CENTER
		pips.draw.connect(_draw_capacity.bind(pips, i, accent))
		heading.add_child(pips)
		var count := Counter.label("", 14, accent)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.size_flags_horizontal = SIZE_SHRINK_END
		heading.add_child(count)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		column.add_child(box)
		sides.append({"box": box, "title": title, "pips": pips, "count": count})
	var receipt := Counter.receipt()
	receipt.size_flags_horizontal = SIZE_EXPAND_FILL
	receipt.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(receipt)
	var scroll := ScrollContainer.new()
	receipt.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.size_flags_vertical = SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 7)
	scroll.add_child(detail)


func _draw_capacity(pips: Control, side: int, tint: Color) -> void:
	if data.is_empty(): return
	var slots: Vector2i = data.spaces[side]
	if slots.y <= 0: return
	var n := mini(12, slots.y)
	var step := floorf(pips.size.x / n)
	for i in n:
		var rect := Rect2(pips.size.x - step * (n - i), 2, step - 2, 8)
		pips.draw_rect(rect, Marquee.LINE)
		rect.size.x *= clampf(float(slots.x) * n / slots.y - i, 0, 1)
		if rect.size.x > 0: pips.draw_rect(rect, tint)


func refresh(model: Dictionary, art: Callable) -> void:
	_detail_row = {}
	data = model
	texture_for = art
	selection = model.selected_key
	for i in 2:
		var spaces: Vector2i = model.spaces[i]
		sides[i].count.text = "%d / %d" % [spaces.x, spaces.y]
		sides[i].pips.queue_redraw()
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


func clear_items() -> void:
	if data.is_empty(): return
	# Item buttons hold the rows and their actions until they leave the tree.
	data = {}
	search.clear()
	filter.clear()
	filters.clear()
	bag.clear()
	_clear_rows()
	_clear_detail()


func _clear_rows() -> void:
	for side in sides: _clear(side.box)


func _clear_detail() -> void:
	_detail_row = {}
	_heading = null
	_price = null
	_effect_lines.clear()
	_clear(detail)


func _clear(box: Control, keep_tabs: Array[Button] = []) -> void:
	if box == detail:
		_next_effect = 0
		# Recreate text if a settings change restyled the receipt.
		if _heading != null and _heading.title.has_meta(FoundationWidgets.ACCESSIBILITY_BASE_FONT_META):
			_heading = null
		if _price != null and _price.wear.has_meta(FoundationWidgets.ACCESSIBILITY_BASE_FONT_META):
			_price = null
		if not _effect_lines.is_empty() and _effect_lines[0].has_meta(FoundationWidgets.ACCESSIBILITY_BASE_FONT_META):
			_effect_lines.clear()
	for node in box.get_children():
		# Keep the pressed control in the tree through the touch release.
		node.hide()
		if node == _heading or node == _price or node is Label and node in _effect_lines: continue
		if node is Button and node in keep_tabs: continue
		node.queue_free()


func _render() -> void:
	if data.is_empty(): return
	var focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var restore := focus != null and is_ancestor_of(focus) and focus is Button and not focus is OptionButton
	# Keep controls for the same items on the same side. Night inventory
	# keys are indices, so also check the row before reusing a button.
	var previous := {}
	for side in sides:
		for node in side.box.get_children():
			if node.is_queued_for_deletion(): continue
			node.hide()
			if node is ItemButton and not previous.has(node.row.key):
				previous[node.row.key] = node
			else:
				node.queue_free()
	detail.get_parent().scroll_vertical = 0
	var field: String = ["name", "tier", "collection", "newest"][sort.selected]
	var rows: Array = data.rows.duplicate()
	rows.sort_custom(func(a, b):
		if a[field] == b[field]: return a.name < b.name
		if field == "tier": return ["Blue","Purple","Pink","Red","Gold"].find(a.tier) < ["Blue","Purple","Pink","Red","Gold"].find(b.tier)
		return a[field] > b[field] if field == "newest" else a[field] < b[field])
	var choices := ButtonGroup.new()
	var populated := [0, 0]
	var inspected := false
	var rule: Array = filters.get(filter.text, [])
	for row in rows:
		if not rule.is_empty():
			if rule[0] == "games":
				if not row.games.has(rule[1]): continue
			elif row[rule[0]] != rule[1]: continue
		if not search.text.is_empty() and " ".join([row.name, row.summary, row.collection, row.place, row.tier, row.type]).findn(search.text) < 0: continue
		var side := 0 if row.packed else 1
		var box: VBoxContainer = sides[side].box
		var button: ItemButton = previous.get(row.key)
		if button != null and button.get_parent() == box and button.row == row:
			previous.erase(row.key)
			button.row = row
		else:
			button = _item_button(row)
		button.icon = texture_for.call(row.art)
		button.button_group = choices
		button.button_pressed = selection == row.key
		if button.get_parent() == null: box.add_child(button)
		else: button.show()
		if button.get_index() != populated[side]: box.move_child(button, populated[side])
		populated[side] += 1
		if selection == row.key:
			if not inspected and is_same(_detail_row, row):
				# Sorting and filtering can leave the same page in view.
				Counter.turn_page(detail, reduced)
			else:
				if not inspected: _clear(detail)
				_details(row)
			# Legacy containers can have several items with the same key.
			_detail_row = {} if inspected else row
			inspected = true
			if restore: button.grab_focus()
			if is_inside_tree(): lists.call_deferred("ensure_control_visible", button)
	for old in previous.values(): old.queue_free()
	for side in 2:
		if populated[side] == 0:
			var empty := "Nothing packed" if side == 0 else "Nothing stored"
			if filter.selected > 0 or not search.text.is_empty(): empty = "No matches"
			sides[side].box.add_child(Counter.label(empty, 14, Marquee.QUIET))
	if not inspected:
		_clear_detail()
		_copy("Your bag", 19)
		_copy("Select an item to inspect it. Take packs it. Store leaves it at Home.", 15)


func _item_button(row: Dictionary) -> ItemButton:
	var line := str(row.name)
	if row.place not in ["Carrying", "At Home"]: line += "\n" + str(row.place)
	var button := ItemButton.new()
	button.row = row
	Counter.dress(button)
	button.pressed.connect(func(): _select(button.row))
	button.text = line
	button.tooltip_text = line
	button.accessibility_name = line + (", carrying" if row.packed else ", at Home")
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 54
	button.clip_text = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.texture_filter = TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("icon_max_width", 34)
	button.toggle_mode = true
	return button


func _select(row: Dictionary) -> void:
	detail.get_parent().scroll_vertical = 0
	if row.key == selection: return
	selection = row.key
	selected.emit(selection)
	var tabs := _matching_tabs(row)
	_clear(detail, tabs)
	_detail_row = row
	_details(row, tabs)


# Only reuse idle tabs while browsing. Transfers rebuild the receipt so
# a pressed control stays bound to its original item until release.
func _matching_tabs(row: Dictionary) -> Array[Button]:
	var tabs: Array[Button] = []
	if _detail_row.is_empty(): return tabs
	for node in detail.get_children():
		if not node is Counter.Tab or not node.visible: continue
		var i := tabs.size()
		if i >= row.actions.size() or i >= _detail_row.actions.size(): break
		var action: Dictionary = row.actions[i]
		var previous: Dictionary = _detail_row.actions[i]
		if action.id != previous.id or action.label != previous.label: break
		if node.button_pressed or node.has_focus() or node.is_hovered(): break
		if node.has_meta(FoundationWidgets.ACCESSIBILITY_BASE_FONT_META): break
		node.pressed.disconnect(_send.bind(previous))
		node.pressed.connect(_send.bind(action))
		tabs.append(node)
	return tabs


func _send(action: Dictionary) -> void:
	action_requested.emit(action.id, action.payload)


func _copy(line: String, font: int) -> void:
	if line.strip_edges().is_empty(): return
	var label := Counter.label(line.strip_edges(), font, Counter.INK, font >= 18)
	detail.add_child(label)


func _show_detail(control: Control) -> void:
	if control.get_parent() == null:
		detail.add_child(control)
	else:
		detail.move_child(control, -1)
		control.show()


func _details(row: Dictionary, tabs: Array[Button] = []) -> void:
	# A second row with the same legacy key needs its own heading.
	if _heading == null or _heading.visible:
		_heading = ItemHeading.new()
	_show_detail(_heading)
	_heading.art.texture = texture_for.call(row.art)
	_heading.art.visible = _heading.art.texture != null
	_heading.title.text = row.name
	var rarity := "" if row.tier.is_empty() or row.card else "%s rarity" % row.tier
	var place := "" if row.place in ["Carrying", "At Home"] else str(row.place)
	_heading.tags.text = "  ·  ".join([rarity, row.collection, place].filter(func(s): return s != ""))
	_heading.tags.visible = not _heading.tags.text.is_empty()
	var divider := Control.new()
	divider.custom_minimum_size.y = 8
	divider.draw.connect(_draw_divider.bind(divider))
	detail.add_child(divider)
	if row.effects.is_empty():
		_copy(row.summary, 15)
	else:
		for line: String in row.effects:
			_next_effect = Counter.receipt_line(detail, _effect_lines, _next_effect, line.strip_edges())
	var spring := Control.new()
	spring.size_flags_vertical = SIZE_EXPAND_FILL
	detail.add_child(spring)
	if row.card:
		detail.add_child(Counter.label("Fail or abandon a run with this card packed and you lose it.", 13, Counter.Ticket.WINE))
	else:
		if _price == null or _price.visible:
			_price = ItemPrice.new()
		_price.wear.text = row.wear
		_price.quote.text = row.price
		_show_detail(_price)
	for button in tabs:
		_show_detail(button)
	for i in range(tabs.size(), row.actions.size()):
		var action: Dictionary = row.actions[i]
		var button := Counter.tab(action.label, _send.bind(action), 1 if action.id == "display" else 0, 16, 46)
		detail.add_child(button)
	Counter.turn_page(detail, reduced)


func _draw_divider(divider: Control) -> void:
	Marquee.rule(divider, 4, 0, divider.size.x, Counter.Ticket.RULE)
