extends VBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const Mount := preload("res://scripts/ui/scratch_print_mount.gd")
const BOOK := preload("res://assets/art/scratch_tickets/master_album.webp")
var desk
var service: MetaCollectionService
var series := "roadside"
var edition := "Blue"
var foil := false
var mounts := {}
var slot_rows := {}
var pages: Array = []
var book: TextureRect
var receipt: Label
var tally: Label
var page_controls: MenuButton


func setup(owner_desk, collection: MetaCollectionService) -> void:
	desk = owner_desk
	service = collection
	series = desk.binder_bookmark.get("series", "roadside")
	edition = desk.binder_bookmark.get("edition", "Blue")
	foil = desk.binder_bookmark.get("foil", false)
	add_theme_constant_override("separation", 3)
	_render()


func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	mounts.clear()
	slot_rows.clear()
	var shelf := service.ticket_shelf()
	var tabs := HFlowContainer.new()
	add_child(tabs)
	for key: String in Paper.Series.SETS:
		Style.button(tabs, Paper.Series.name_of(key), _select_set.bind(key), "tab", key == series)
	book = TextureRect.new()
	book.texture = BOOK
	book.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book.stretch_mode = TextureRect.STRETCH_SCALE
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(book)
	var left := _leaf(0.069, 0.454)
	var right := _leaf(0.546, 0.931)
	var narrow: bool = desk.size.x > 0 and desk.size.x < 730
	book.custom_minimum_size.y = 602 if narrow else 482
	var mark := TextureRect.new()
	mark.texture = Art.SEALS[series]
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(0, 26)
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(mark)
	var heading := Style.label(left, Paper.Series.name_of(series), 18 if narrow else 25, Style.INK, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_pages(shelf)
	if not pages.has([edition, foil]):
		edition = "Blue"
		foil = false
	desk.binder_bookmark = {"series": series, "edition": edition, "foil": foil}
	var imprint := Style.label(right, "Master set binder", 15, Color("#6f553b"), true)
	imprint.custom_minimum_size.y = 26
	imprint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var paging := HBoxContainer.new()
	paging.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(paging)
	var back := Style.button(paging, "‹", _turn.bind(-1), "paper")
	back.tooltip_text = "Previous page"
	page_controls = MenuButton.new()
	page_controls.text = "%s · %s  ▾" % [edition, "Foil" if foil else "Standard"]
	paging.add_child(page_controls)
	Style.menu(page_controls)
	for page: Array in pages:
		page_controls.get_popup().add_radio_check_item("%s · %s" % [page[0], "Foil" if page[1] else "Standard"])
	page_controls.get_popup().set_item_checked(pages.find([edition, foil]), true)
	page_controls.get_popup().id_pressed.connect(_select_page)
	var forward := Style.button(paging, "›", _turn.bind(1), "paper")
	forward.tooltip_text = "Next page"
	var titles := Paper.Series.titles(series)
	for i in titles.size():
		var leaf := left if i < 2 else right
		_rule(leaf)
		_slot(leaf, shelf, titles[i], narrow)
	_rule(left)
	_rule(right)
	tally = Style.label(left, "", 14, Style.INK, true)
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	receipt = Style.label(right, "", 14, Color("#805520"), true)
	receipt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_progress(shelf)


func _update_progress(shelf: Dictionary) -> void:
	var titles := Paper.Series.titles(series)
	var filled := titles.filter(func(t): return shelf.binder_slots.has(Paper.slot_key(t, edition, foil))).size()
	tally.text = "%d of %d prints filed" % [filled, titles.size()]
	var claimed: bool = shelf.claimed_pages.has(Paper.page_key(series, edition, foil))
	var reward := Paper.page_bonus(foil)
	receipt.text = "%d gold claimed" % reward if claimed else "Page reward  ·  %d gold" % reward


func _leaf(start: float, finish: float) -> VBoxContainer:
	var leaf := VBoxContainer.new()
	book.add_child(leaf)
	leaf.anchor_left = start
	leaf.anchor_right = finish
	leaf.anchor_top = 0.092
	leaf.anchor_bottom = 0.894
	leaf.add_theme_constant_override("separation", 4)
	return leaf


func _rule(leaf: Control) -> void:
	var rule := ColorRect.new()
	rule.color = Color("#ac9169")
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.add_child(rule)


func _build_pages(shelf: Dictionary) -> void:
	pages.clear()
	for ink: String in Paper.Trade.EDITIONS + ["Original"]:
		for finish: bool in [false, true]:
			if ink == "Original" and not Paper.Series.titles(series).any(func(t): return shelf.discoveries.has(Paper.slot_key(t, ink, finish))):
				continue
			pages.append([ink, finish])


func _select_set(key: String) -> void:
	if series == key: return
	series = key
	edition = "Blue"
	foil = false
	_reopen()


func _turn(delta: int) -> void:
	_select_page(posmod(pages.find([edition, foil]) + delta, pages.size()))


func _select_page(index: int) -> void:
	if pages[index] == [edition, foil]: return
	var direction := -1 if index < pages.find([edition, foil]) else 1
	edition = pages[index][0]
	foil = pages[index][1]
	_reopen(direction)
	page_controls.grab_focus()


func _reopen(direction := 1) -> void:
	desk.notice.text = ""
	_render()
	if desk.host._reduce_motion_enabled(): return
	book.modulate = Color("#c9baa2")
	var tween := book.create_tween()
	tween.tween_property(book, "modulate", Color.WHITE, 0.20)
	# A narrow curling edge sweeps out from the rings as the spread changes.
	var edge := Polygon2D.new()
	book.add_child(edge)
	var curl := edge.create_tween()
	curl.tween_method(_page_edge.bind(edge, direction), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	curl.tween_callback(edge.queue_free)
	desk.play_paper(false)


func _page_edge(t: float, edge: Polygon2D, direction: int) -> void:
	var span := book.size
	var x := (0.5 + 0.435 * direction * t) * span.x
	var bow := direction * sin(PI * t) * span.x * 0.035
	edge.visible = absf(bow) > 0.5
	if not edge.visible: return
	edge.polygon = PackedVector2Array([Vector2(x, 0.041 * span.y), Vector2(x + bow, 0.5 * span.y),
		Vector2(x, 0.944 * span.y), Vector2(x + bow * 1.66, 0.5 * span.y)])
	edge.color = Color(0.99, 0.90, 0.72, 0.7 * sin(PI * t))


func _slot(leaf: Control, shelf: Dictionary, title: String, narrow: bool) -> void:
	var key := Paper.slot_key(title, edition, foil)
	var placed := str(shelf.binder_slots.get(key, ""))
	var known: bool = shelf.discoveries.has(key)
	var row: BoxContainer = VBoxContainer.new() if narrow else HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	leaf.add_child(row)
	slot_rows[title] = row
	var art := Mount.new()
	art.custom_minimum_size = Vector2(62 if narrow else 82, 83)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(art)
	var copy: Dictionary = shelf.copies.get(placed, {"type_id": title, "foil": foil})
	art.configure(copy, known, not placed.is_empty(), false, desk.host._reduce_motion_enabled())
	mounts[title] = art
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 1.45
	row.add_child(info)
	var caption := str(Paper.Series.definition(title).display_name) if known else "Undiscovered"
	var label := Style.label(info, caption, 15 if narrow else 17, Style.INK if known else Color("#705e48"), true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not placed.is_empty():
		var remove := Style.button(info, "Remove  #%03d" % int(copy.get("serial", 0)), _change.bind(title, placed, true), "paper")
		remove.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		return
	var candidates := {}
	for id: String in shelf.copies:
		var candidate: Dictionary = shelf.copies[id]
		if Paper.Trade.variant_key(candidate) != key or shelf.packed.has(id) or shelf.frames.has(id) or shelf.leases.has(id): continue
		candidates[id] = candidate
	if candidates.is_empty():
		if known:
			var hint := Style.label(info, "Seen · pocket empty", 13, Color("#685641"))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif candidates.size() == 1:
		var id: String = candidates.keys()[0]
		var button := Style.button(info, "File  #%03d" % int(candidates[id].get("serial", 0)), _change.bind(title, id, false), "file")
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		var menu := MenuButton.new()
		menu.text = "File a copy  ▾"
		menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info.add_child(menu)
		Style.menu(menu, "file")
		for id: String in candidates:
			var candidate: Dictionary = candidates[id]
			var text := "#%03d · %s" % [int(candidate.get("serial", 0)), Paper.Trade.condition(candidate)]
			if candidate.get("misprint", false): text += " · Double-struck"
			menu.get_popup().add_item(text)
		menu.get_popup().id_pressed.connect(func(index: int): _change(title, candidates.keys()[index], false))


func _change(title: String, id: String, remove_copy: bool) -> void:
	if desk.location() != "Ticket Shelf": return
	var key := Paper.slot_key(title, edition, foil)
	var page_key := Paper.page_key(series, edition, foil)
	var before := service.ticket_shelf()
	var previous := str(before.binder_slots.get(key, ""))
	var claimed: bool = before.claimed_pages.has(page_key)
	var copy: Dictionary = before.copies.get(id, {})
	desk.notice.text = service.change_binder_slot(series, edition, foil, title, id, remove_copy)
	var after := service.ticket_shelf()
	if previous == str(after.binder_slots.get(key, "")): return
	var row: BoxContainer = slot_rows[title]
	var leaf := row.get_parent() as Control
	var index := row.get_index()
	var focused := get_viewport().gui_get_focus_owner()
	var restore_focus := focused != null and row.is_ancestor_of(focused)
	leaf.remove_child(row)
	row.queue_free()
	_slot(leaf, after, title, row is VBoxContainer)
	leaf.move_child(slot_rows[title], index)
	_update_progress(after)
	if restore_focus:
		var controls: Array[Node] = slot_rows[title].find_children("*", "BaseButton", true, false)
		if not controls.is_empty(): controls[0].grab_focus()
	mounts[title].animate(copy, remove_copy)
	desk.play_paper(remove_copy)
	if not claimed and after.claimed_pages.has(page_key) and not desk.host._reduce_motion_enabled():
		receipt.pivot_offset = receipt.size * 0.5
		receipt.scale = Vector2(1.14, 1.14)
		receipt.modulate = Color("#c78121")
		var stamp := receipt.create_tween().set_parallel(true)
		stamp.tween_property(receipt, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stamp.tween_property(receipt, "modulate", Color.WHITE, 0.48)
