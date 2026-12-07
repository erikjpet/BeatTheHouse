extends VBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
var desk
var service: MetaCollectionService
var series := "roadside"
var edition := "Blue"
var foil := false


func setup(owner_desk, collection: MetaCollectionService) -> void:
	desk = owner_desk
	service = collection
	add_theme_constant_override("separation", 8)
	_render()


func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var shelf := service.ticket_shelf()
	var nav := HFlowContainer.new()
	add_child(nav)
	desk._button(nav, "Back to shelf", desk._toggle_binders)
	var sets := OptionButton.new()
	nav.add_child(sets)
	for key: String in Paper.Series.SETS:
		sets.add_item(Paper.Series.name_of(key))
		sets.set_item_metadata(sets.item_count - 1, key)
		if key == series: sets.select(sets.item_count - 1)
	sets.item_selected.connect(func(index):
		series = sets.get_item_metadata(index)
		edition = "Blue"
		foil = false
		desk.notice.text = ""
		_render())
	var pages := OptionButton.new()
	nav.add_child(pages)
	for ink: String in Paper.Trade.EDITIONS + ["Original"]:
		for finish: bool in [false, true]:
			if ink == "Original" and not Paper.Series.titles(series).any(func(t): return shelf.discoveries.has(Paper.slot_key(t, ink, finish))):
				continue
			pages.add_item("%s · %s" % [ink, "Foil" if finish else "Standard"])
			pages.set_item_metadata(pages.item_count - 1, [ink, finish])
			if ink == edition and finish == foil: pages.select(pages.item_count - 1)
	pages.item_selected.connect(func(index):
		var page: Array = pages.get_item_metadata(index)
		edition = page[0]
		foil = page[1]
		desk.notice.text = ""
		_render())
	var titles := Paper.Series.titles(series)
	var filled := titles.filter(func(t): return shelf.binder_slots.has(Paper.slot_key(t, edition, foil))).size()
	var reward := Paper.page_bonus(foil)
	var claimed: bool = shelf.claimed_pages.has(Paper.page_key(series, edition, foil))
	var caption := Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.text = "%d / %d filed · %s" % [filled, titles.size(), "%d gold claimed" % reward if claimed else "Fill this page for %d gold" % reward]
	add_child(caption)
	var slots := GridContainer.new()
	slots.add_theme_constant_override("h_separation", 8)
	slots.add_theme_constant_override("v_separation", 8)
	add_child(slots)
	slots.resized.connect(func(): slots.columns = 2 if slots.size.x >= 370 else 1)
	slots.columns = 2 if size.x >= 370 else 1
	for title: String in titles:
		_slot(slots, shelf, title)


func _slot(slots: Control, shelf: Dictionary, title: String) -> void:
	var key := Paper.slot_key(title, edition, foil)
	var placed := str(shelf.binder_slots.get(key, ""))
	var known: bool = shelf.discoveries.has(key)
	var pocket := PanelContainer.new()
	pocket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sleeve := StyleBoxFlat.new()
	sleeve.bg_color = Color("#243238") if not placed.is_empty() else Color("#1c252b")
	sleeve.border_color = Color("#bc9c58") if not placed.is_empty() else Color("#465559")
	sleeve.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sleeve.set_content_margin(side, 6)
	pocket.add_theme_stylebox_override("panel", sleeve)
	slots.add_child(pocket)
	var column := VBoxContainer.new()
	pocket.add_child(column)
	var art := Control.new()
	art.custom_minimum_size.y = 76
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art)
	if known:
		var copy: Dictionary = shelf.copies.get(placed, {"type_id": title, "foil": foil})
		art.modulate.a = 0.35 if placed.is_empty() else 1.0
		art.draw.connect(func(): Art.draw(art, copy, Rect2(Vector2.ZERO, art.size).grow(-4), false, desk.host.user_settings.reduce_motion))
	else:
		art.draw.connect(func():
			var outline := Rect2(art.size * 0.5 - Vector2(25, 29), Vector2(50, 58))
			art.draw_rect(outline, Color("#424b50"), false, 1.0))
	var name_label := Label.new()
	name_label.text = str(Paper.Series.definition(title).display_name) if known else "Undiscovered print"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	if not placed.is_empty():
		desk._button(column, "Remove #%03d" % int(shelf.copies[placed].get("serial", 0)), _change.bind(title, placed, true))
		return
	var copies := OptionButton.new()
	for id: String in shelf.copies:
		var copy: Dictionary = shelf.copies[id]
		if Paper.Trade.variant_key(copy) != key or shelf.packed.has(id) or shelf.frames.has(id) or shelf.leases.has(id): continue
		var description := "#%03d · %s" % [int(copy.get("serial", 0)), Paper.Trade.condition(copy)]
		if copy.get("misprint", false): description += " · Double-struck"
		copies.add_item(description)
		copies.set_item_metadata(copies.item_count - 1, id)
	if copies.item_count == 0:
		copies.free()
		if known:
			var empty := Label.new()
			empty.text = "Seen · no loose copy"
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(empty)
		return
	column.add_child(copies)
	desk._button(column, "File copy", func(): _change(title, copies.get_selected_metadata(), false))


func _change(title: String, id: String, remove_copy: bool) -> void:
	if desk.location() != "Ticket Shelf": return
	desk.notice.text = service.change_binder_slot(series, edition, foil, title, id, remove_copy)
	_render()
