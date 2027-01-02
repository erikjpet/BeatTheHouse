extends VBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Style := preload("res://scripts/ui/tickets/scratch_collection_style.gd")
const Mount := preload("res://scripts/ui/tickets/scratch_print_mount.gd")
const Book := preload("res://scripts/ui/tickets/scratch_binder_book.gd")
var desk
var service: MetaCollectionService
var series := "roadside"
var selected := ""
var book: Book
var detail: HFlowContainer
var finishes: HBoxContainer
var finish_buttons: Array[Button] = []
var tabs: HFlowContainer
var _series_tab: Button
var moving_book := false
var compact_foil := false
var pockets := {}
var row_labels := {}
var available := {}


func setup(owner_desk, collection: MetaCollectionService) -> void:
	desk = owner_desk
	service = collection
	series = desk.binder_bookmark.get("series", series)
	selected = desk.binder_bookmark.get("slot", "")
	size_flags_vertical = SIZE_EXPAND_FILL
	_render()
	resized.connect(_layout_book)


func _index_available(shelf: Dictionary) -> void:
	available.clear()
	for id: String in Paper.shelf_ids(shelf):
		var key := Paper.Trade.variant_key(shelf.copies[id])
		if not available.has(key): available[key] = []
		available[key].append(id)


func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	detail = HFlowContainer.new()
	detail.add_theme_constant_override("h_separation", 12)
	detail.custom_minimum_size.y = 34
	pockets.clear()
	row_labels.clear()
	var shelf := service.ticket_shelf()
	_index_available(shelf)
	Style.label(self, "Pick a pocket and File a matching copy. It stays yours in the binder. Unpack or unframe tickets first.", 14, Style.CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tabs = HFlowContainer.new()
	add_child(tabs)
	for set_id: String in Paper.Series.SETS:
		var tab := Style.button(tabs, _series_caption(shelf, set_id), _choose_set.bind(set_id), "tab", set_id == series)
		if set_id == series: _series_tab = tab
		tab.disabled = not desk.filed_hand_copy.is_empty()
	finishes = HBoxContainer.new()
	add_child(finishes)
	finish_buttons.assign([
		Style.button(finishes,"Standard",_choose_finish.bind(false),"tab"),
		Style.button(finishes,"Foil",_choose_finish.bind(true),"tab"),
	])
	book = Book.new()
	book.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(book)
	var leaves: Array[Control] = []
	var titles := Paper.Series.titles(series)
	var max_rows := 3
	for finish: bool in [false, true]:
		var leaf := VBoxContainer.new()
		leaf.mouse_filter = MOUSE_FILTER_IGNORE
		leaves.append(leaf)
		var original := titles.any(func(t): return shelf.discoveries.has(Paper.slot_key(t,"Original",finish)))
		if original: max_rows = 4
		leaf.add_theme_constant_override("separation", 2)
		var heading := HBoxContainer.new()
		leaf.add_child(heading)
		Style.label(heading, "Foil" if finish else "Standard", 22, Style.INK, true).size_flags_horizontal = SIZE_EXPAND_FILL
		Style.label(heading, "%d gold per row" % Paper.page_bonus(finish), 13, Color("#715636"))
		for ink: String in Paper.Trade.EDITIONS + ["Original"]:
			if ink == "Original" and not original: continue
			var line := HBoxContainer.new()
			leaf.add_child(line)
			Style.label(line, ink, 15, Style.INK, true).size_flags_horizontal = SIZE_EXPAND_FILL
			var page := Paper.page_key(series, ink, finish)
			var counter := Style.label(line, "", 13, Color("#715636"))
			row_labels[page] = counter
			_count(shelf, ink, finish)
			var strip := HBoxContainer.new()
			strip.add_theme_constant_override("separation", 4)
			strip.size_flags_vertical = SIZE_EXPAND_FILL
			leaf.add_child(strip)
			for title: String in titles:
				_pocket(strip, shelf, title, ink, finish)
	book.set_pages(leaves[0],leaves[1])
	book.custom_minimum_size.y = 80+max_rows*91
	add_child(detail)
	if not pockets.has(selected):
		selected = pockets.keys()[0]
		for key: String in pockets:
			if available.has(key) and not shelf.binder_slots.has(key):
				selected = key
				break
	_select(selected)


func play(opening: bool, done: Callable = Callable()) -> void:
	moving_book = true
	_update_navigation()
	if opening: book._set_open(0.0)
	book.play(opening,desk.host._reduce_motion_enabled(),func():
		moving_book = false
		_update_navigation()
		if done.is_valid(): done.call())


func _update_navigation() -> void:
	var locked: bool = moving_book or not desk.filed_hand_copy.is_empty()
	for button: Button in tabs.get_children(): button.disabled = locked
	for button in finish_buttons: button.disabled = locked
	detail.process_mode = PROCESS_MODE_DISABLED if moving_book else PROCESS_MODE_INHERIT


func _choose_finish(foil: bool) -> void:
	if compact_foil == foil: return
	for key: String in pockets:
		if pockets[key].foil != foil: continue
		_select(key)
		break


func _layout_book() -> void:
	var narrow := size.x < 680.0
	finishes.visible = narrow
	book.set_single_page(narrow,compact_foil)
	Style.dress(finish_buttons[0],"tab",not compact_foil)
	Style.dress(finish_buttons[1],"tab",compact_foil)
	_update_navigation()


func _choose_set(set_id: String) -> void:
	if series == set_id: return
	series = set_id
	selected = ""
	desk.notice.text = ""
	_render()
	if not desk.host._reduce_motion_enabled():
		book.modulate = Color("#d2c6ac")
		book.create_tween().tween_property(book, "modulate", Color.WHITE, 0.22)
	desk.play_paper(false)


func _pocket(strip: Control, shelf: Dictionary, title: String, ink: String, finish: bool) -> void:
	var key := Paper.slot_key(title, ink, finish)
	var placed := str(shelf.binder_slots.get(key, ""))
	var known: bool = shelf.discoveries.has(key)
	var pick := Button.new()
	pick.size_flags_horizontal = SIZE_EXPAND_FILL
	pick.size_flags_vertical = SIZE_EXPAND_FILL
	pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var outline := Style.plate(Color("#96784c0c"), Color("#a18a6359"), 0)
	pick.add_theme_stylebox_override("normal", outline)
	pick.add_theme_stylebox_override("hover", Style.plate(Color("#fff4d635"), Color("#917448"), 0))
	pick.add_theme_stylebox_override("pressed", Style.plate(Color("#c4ac8440"), Color("#715839"), 0))
	var focus := Style.plate(Color.TRANSPARENT, Color("#7b5b29"), 0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	pick.add_theme_stylebox_override("focus", focus)
	strip.add_child(pick)
	var copy: Dictionary = shelf.copies.get(placed, {"type_id": title, "edition": ink, "foil": finish})
	var mount := Mount.new()
	pick.add_child(mount)
	mount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var condition := Paper.slot_state(shelf,key)
	mount.offset_bottom = -14
	mount.configure(copy, known, not placed.is_empty(), false, desk.host._reduce_motion_enabled())
	var chased: bool = shelf.get("chase_print", {}).get("slot") == key
	var tag := Style.label(pick, "Chase target" if chased else condition, 12, Style.INK)
	tag.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	tag.offset_top = -17
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	var title_text := str(Paper.Series.definition(title).display_name)
	var state := condition + (" · #%03d" % int(copy.get("serial",0)) if not placed.is_empty() else " · Ready to file" if available.has(key) else "")
	if chased: state += " · Chase target"
	pick.tooltip_text = "%s · %s %s\n%s" % [title_text,ink,"foil" if finish else "standard",state]
	pick.accessibility_name = pick.tooltip_text
	if desk.filed_hand_copy.is_empty(): pick.pressed.connect(_select.bind(key))
	pockets[key] = {"button":pick, "mount":mount, "normal":outline, "title":title, "ink":ink, "foil":finish}


static func _series_caption(shelf: Dictionary, set_id: String) -> String:
	var progress := Paper.progress(shelf, set_id)
	return "%s  %d/%d" % [Paper.Series.name_of(set_id), progress.x, progress.y]


func _count(shelf: Dictionary, ink: String, finish: bool) -> void:
	var page := Paper.page_key(series, ink, finish)
	var titles := Paper.Series.titles(series)
	var count := titles.filter(func(t): return shelf.binder_slots.has(Paper.slot_key(t, ink, finish))).size()
	row_labels[page].text = "%d/%d%s" % [count, titles.size(), "  ·  claimed" if shelf.claimed_pages.has(page) else ""]


func _select(key: String) -> void:
	if pockets.has(selected):
		var old: Dictionary = pockets[selected]
		old.button.add_theme_stylebox_override("normal", old.normal)
	selected = key
	compact_foil = pockets[key].foil
	_layout_book()
	desk.binder_bookmark = {"series": series, "slot": key}
	var slot: Dictionary = pockets[key]
	slot.button.add_theme_stylebox_override("normal", Style.plate(Color("#a88e4240"), Color("#78592c"), 0))
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var shelf := service.ticket_shelf()
	var known: bool = shelf.discoveries.has(key)
	var caption := str(Paper.Series.definition(slot.title).display_name)
	Style.label(detail, caption, 19, Style.CREAM, true)
	var placed := str(shelf.binder_slots.get(key, ""))
	var state := Paper.slot_state(shelf,key)
	if not known: state = "Undiscovered print"
	if not placed.is_empty(): state += " · #%03d" % int(shelf.copies[placed].get("serial",0))
	elif available.has(key): state += " · %d available" % available[key].size()
	var context := "%s · %s" % [slot.ink, "Foil" if slot.foil else "Standard"]
	Style.label(detail, context + ("  ·  " + state if not state.is_empty() else ""), 14, Style.BRASS).size_flags_horizontal = SIZE_EXPAND_FILL
	if not desk.filed_hand_copy.is_empty(): return
	var chased: bool = shelf.get("chase_print", {}).get("slot") == key
	Style.button(detail, "Clear chase target" if chased else "Chase this print", _toggle_chase.bind(slot), "paper")
	var ids: Array = available.get(key,[])
	var replace := not placed.is_empty()
	if replace:
		if not Paper.marked(shelf.copies[placed]):
			Style.button(detail,"Remove copy",_change.bind(key,placed,true),"paper")
			return
		Style.button(detail,"Discard copy",_confirm_discard.bind(key,placed,""),"paper")
		ids = ids.filter(func(id): return not Paper.marked(shelf.copies[id]))
	if not ids.is_empty():
		var choose := func(id: String):
			if replace: _confirm_discard(key,placed,id)
			else: _change(key,id,false)
		if ids.size() == 1:
			var verb := "Replace with unscratched" if replace else "File"
			Style.button(detail, "%s #%03d" % [verb,int(shelf.copies[ids[0]].get("serial",0))], choose.bind(ids[0]), "file")
		else:
			var menu := MenuButton.new()
			detail.add_child(menu)
			Style.menu(menu,"file")
			menu.text = "Replace with unscratched  ▾" if replace else "File a copy  ▾"
			for id: String in ids:
				var copy: Dictionary = shelf.copies[id]
				menu.get_popup().add_item("#%03d · %s%s" % [int(copy.get("serial",0)), Paper.Trade.condition(copy), " · Double-struck" if copy.get("misprint", false) else ""])
			menu.get_popup().id_pressed.connect(func(index: int): choose.call(ids[index]))


func _toggle_chase(slot: Dictionary) -> void:
	if desk.location() != "Ticket Shelf" or not desk.filed_hand_copy.is_empty():
		return
	var previous := service.chase_print()
	if not service.toggle_chase_print(series, slot.title, slot.ink, slot.foil):
		desk.notice.text = "Could not save the chase target. Try again."
		return
	var target := service.chase_print()
	desk.notice.text = "Chase target cleared." if target.is_empty() else "The Chaser is available in the Crystal Ball."
	# Saving replaces the shelf. Keep its copy order for the filing menu,
	# but only the old and new targets can change their pocket labels.
	var shelf := service.ticket_shelf()
	_index_available(shelf)
	for key: String in [previous.get("slot", ""), target.get("slot", "")]:
		if pockets.has(key):
			_replace_pocket(key, shelf)
	_select(selected)


func _confirm_discard(key: String, placed: String, replacement: String) -> void:
	var shelf := service.ticket_shelf()
	if shelf.binder_slots.get(key,"") != placed: return
	confirm_discard(self,shelf,placed,replacement,_change.bind(key,placed if replacement.is_empty() else replacement,replacement.is_empty(),placed))


static func confirm_discard(parent: Node, shelf: Dictionary, placed: String, replacement: String, on_confirm: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	parent.add_child(dialog)
	dialog.title = "Discard scratched copy" if replacement.is_empty() else "Replace scratched copy"
	dialog.dialog_text = "Permanently discard %s?" % Paper.Trade.label(shelf.copies[placed])
	if not replacement.is_empty(): dialog.dialog_text += "\nFile %s in this pocket." % Paper.Trade.label(shelf.copies[replacement])
	var gold := int(Paper.gold_claims(shelf).get(placed,0))
	if gold > 0: dialog.dialog_text += "\nDiscarding forfeits the unclaimed %d gold from Sal." % gold
	dialog.ok_button_text = "Discard" if replacement.is_empty() else "Discard and replace"
	dialog.confirmed.connect(func():
		on_confirm.call()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()


func _change(key: String, id: String, removing: bool, expected_replacement := "") -> void:
	if not desk.filed_hand_copy.is_empty() or desk.location() != "Ticket Shelf" or not pockets.has(key): return
	var slot: Dictionary = pockets[key]
	var before := service.ticket_shelf()
	var previous := str(before.binder_slots.get(key, ""))
	var copy: Dictionary = before.copies.get(id, {})
	var page := Paper.page_key(series, slot.ink, slot.foil)
	var claimed: bool = before.claimed_pages.has(page)
	desk.notice.text = service.change_binder_slot(series, slot.ink, slot.foil, slot.title, id, removing, expected_replacement)
	var after := service.ticket_shelf()
	if str(after.binder_slots.get(key,"")) == previous: return
	if removing:
		if after.copies.has(id):
			if not available.has(key): available[key] = []
			available[key].append(id)
	else:
		available[key].erase(id)
		if available[key].is_empty(): available.erase(key)
	_replace_pocket(key, after)
	_select(key)
	_count(after, slot.ink, slot.foil)
	_series_tab.text = _series_caption(after, series)
	_show_change(key,copy,removing,page if not claimed and after.claimed_pages.has(page) else "")


func _replace_pocket(key: String, shelf: Dictionary) -> void:
	var slot: Dictionary = pockets[key]
	var pick: Button = slot.button
	var strip := pick.get_parent() as Control
	var index := pick.get_index()
	strip.remove_child(pick)
	pick.queue_free()
	_pocket(strip, shelf, slot.title, slot.ink, slot.foil)
	strip.move_child(pockets[key].button, index)


func prepare_filed_copy(key: String) -> void:
	if pockets.has(key) and not desk.host._reduce_motion_enabled():
		pockets[key].mount.moving_print.hide()


func reveal_filed_copy(key: String, id: String, completed_page: String) -> Tween:
	var shelf := service.ticket_shelf()
	if not pockets.has(key) or shelf.binder_slots.get(key,"") != id: return null
	var pocket: Dictionary = pockets[key]
	desk.shelf_scroll.ensure_control_visible(pocket.button)
	pocket.mount.moving_print.show()
	_show_change(key,shelf.copies[id],false,completed_page)
	return pocket.mount.motion


func _show_change(key: String, copy: Dictionary, removing: bool, page: String) -> void:
	pockets[key].button.grab_focus()
	pockets[key].mount.animate(copy, removing)
	desk.play_paper(removing)
	if not page.is_empty() and not desk.host._reduce_motion_enabled():
		var stamp: Label = row_labels[page]
		stamp.scale = Vector2(1.12,1.12)
		stamp.create_tween().tween_property(stamp, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
