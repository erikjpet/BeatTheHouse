class_name MetaItemInteractionScreen
extends Control

const Counter := preload("res://scripts/ui/home/counter.gd")
const StorageView := preload("res://scripts/ui/home/storage_view.gd")
var storage := StorageView.new()

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")


const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

signal close_requested
signal selection_changed(selection_key: String)
signal action_requested(action_id: String, payload: Dictionary)

const SurfaceScript := preload("res://scripts/ui/collection/inventory_container_surface.gd")
const CatalogScript := preload("res://scripts/ui/collection/inventory_container_catalog.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const ItemCardViewModelScript := preload("res://scripts/ui/collection/item_card_view_model.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const POPUP_SIZE := Vector2(1060, 630)
const POPUP_MARGIN := 12.0

var _texture_provider: Callable = Callable()
var _model: Dictionary = {}
var _small_screen_mode := false
var _reduced_motion := false

var _panel: Counter
var _body: BoxContainer
var _title_label: Label
var _summary_label: Label
var _search_input: LineEdit
var _search_status_label: Label
var _surface: InventoryContainerSurface
var _detail_panel: PanelContainer
var _detail_box: VBoxContainer
var _detail_lines: Array[Label] = []
var _next_line := 0
var _close_button: Button
var _focus_return_target: Control
var modal_focus_scope: RefCounted
var _search_query := ""
var _search_matches: Array = []
var _search_terms := PackedStringArray()


func _init() -> void:
	_build()


func configure(texture_provider: Callable, focus_scope: RefCounted = null) -> void:
	_texture_provider = texture_provider
	modal_focus_scope = focus_scope
	_surface.configure(texture_provider, CatalogScript.load_catalog())


func open(model: Dictionary) -> void:
	if modal_focus_scope == null and not visible:
		var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if focus_owner is Control and focus_owner != self and not is_ancestor_of(focus_owner):
			_focus_return_target = focus_owner as Control
	visible = true
	update_model(model)
	move_to_front()
	if modal_focus_scope != null:
		modal_focus_scope.call("push_scope", self, _close_button)
	if _surface.visible and not storage.visible and not selected_key().is_empty():
		_surface.focus_selection(selected_key(), false)
	else:
		_close_button.grab_focus()
	if modal_focus_scope != null:
		modal_focus_scope.call("refresh_scope", self, _close_button)
	_position_popup()
	_panel.deal(str(model.get("mode", "meta_container")), _reduced_motion)
	call_deferred("_position_popup")


# Collection cards list the same item in search order and in its slot.
# Keep one detached item for both readers. Other inventory models can
# supply independent lists or several containers.
static func _panel_snapshot(model: Dictionary) -> Dictionary:
	var items: Variant = model.get("items")
	var containers: Variant = model.get("containers")
	if not items is Array or items.is_empty() or not containers is Array or containers.size() != 1 or not containers[0] is Dictionary:
		return model.duplicate(true)
	var slots: Variant = containers[0].get("slots")
	if not slots is Array or slots.size() != items.size():
		return model.duplicate(true)
	for i in items.size():
		if not items[i] is Dictionary or not slots[i] is Dictionary or not is_same(slots[i].get("item"), items[i]):
			return model.duplicate(true)
	var snapshot := model.duplicate(false)
	snapshot.erase("items")
	snapshot = snapshot.duplicate(true)
	snapshot["items"] = snapshot.containers[0].slots.map(func(slot): return slot.item)
	return snapshot


func update_model(model: Dictionary) -> void:
	_search_matches.clear()
	_search_terms.clear()
	_model = _panel_snapshot(model)
	_title_label.text = str(_model.get("title", "Inventory"))
	_summary_label.text = str(_model.get("summary", ""))
	storage.visible = _model.get("storage", false)
	_body.visible = not storage.visible
	var count: int = _model.get("items", []).size()
	_surface.visible = not (_model.get("mode") == "meta_bags" and count <= 1)
	_search_input.get_parent().visible = not storage.visible and (count > 5 or not _search_input.text.is_empty())
	if not _surface.visible:
		_title_label.text = "Sealed bag" if count == 1 else "Sealed bags"
		_summary_label.text = ""
	_summary_label.visible = not _summary_label.text.is_empty()
	if storage.visible:
		storage.refresh(_model, _texture)
	else:
		_apply_search()
		_render_detail()
	_position_popup()
	if visible and modal_focus_scope != null:
		modal_focus_scope.call("refresh_scope", self, _close_button)


func close() -> void:
	var was_visible := visible
	var had_model := not _model.is_empty()
	if was_visible and modal_focus_scope != null:
		modal_focus_scope.call("pop_scope", self)
	visible = false
	_model = {}
	storage.clear_items()
	_search_query = ""
	_search_matches.clear()
	_search_terms.clear()
	if _search_input != null:
		_search_input.set_block_signals(true)
		_search_input.text = ""
		_search_input.set_block_signals(false)
	if was_visible or had_model:
		_surface.update_model({})
		_detail_lines.clear()
		FoundationWidgets.clear(_detail_box)
	if was_visible and modal_focus_scope == null:
		call_deferred("_restore_previous_focus")


func _restore_previous_focus() -> void:
	if visible:
		return
	if is_instance_valid(_focus_return_target) and _focus_return_target.visible and _focus_return_target.focus_mode != Control.FOCUS_NONE:
		_focus_return_target.grab_focus()
	_focus_return_target = null


func is_open() -> bool:
	return visible


func selected_key() -> String:
	return storage.selection if storage.visible else _surface.selected_key()


func set_small_screen_mode(enabled: bool) -> void:
	_small_screen_mode = enabled
	_close_button.custom_minimum_size.y = SmallScreenPolicyScript.control_height(FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT, enabled)
	_surface.set_small_screen_mode(enabled)
	_position_popup()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	storage.reduced = enabled
	_surface.set_reduced_motion(enabled)


func layout_snapshot() -> Dictionary:
	return {
		"visible": visible,
		"mode": str(_model.get("mode", "")),
		"popup_rect": _panel.get_global_rect() if _panel != null else Rect2(),
		"screen_rect": get_global_rect(),
		"detail_rect": _detail_panel.get_global_rect() if _detail_panel != null else Rect2(),
		"surface": _surface.layout_snapshot() if _surface != null else {},
		"selected_key": selected_key(),
		"item_count": JsonCoerceScript._dictionary_array(_model.get("items", [])).size(),
		"small_screen_mode": _small_screen_mode,
		"reduced_motion": _reduced_motion,
	}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#100e12", 0.7))


func _build() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = Counter.new()
	_panel.custom_minimum_size = POPUP_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	resized.connect(_position_popup)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(stack)
	_title_label = Counter.label("Inventory", 23, Counter.INK, true)
	_summary_label = Counter.label("", 14, Counter.INK)
	_close_button = Counter.tab("Close", _emit_close, 1)
	_close_button.size_flags_horizontal = SIZE_SHRINK_END
	_close_button.size_flags_vertical = SIZE_SHRINK_CENTER
	_close_button.custom_minimum_size.x = 104
	stack.add_child(_panel.heading(_title_label, _summary_label, _close_button))
	stack.add_child(storage)
	storage.action_requested.connect(_emit_action)
	storage.selected.connect(func(key):
		_model.selected_key = key
		selection_changed.emit(key))
	var browser_row := HBoxContainer.new()
	browser_row.add_theme_constant_override("separation", 8)
	stack.add_child(browser_row)
	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Find an item"
	_search_input.tooltip_text = "Search every item currently available in this inventory view."
	_search_input.clear_button_enabled = true
	_search_input.custom_minimum_size = Vector2(280, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Counter.field(_search_input)
	_search_input.text_changed.connect(_on_search_changed)
	browser_row.add_child(_search_input)
	_search_status_label = Counter.label("", 14, Counter.CREAM)
	_search_status_label.custom_minimum_size.x = 90
	_search_status_label.size_flags_horizontal = SIZE_SHRINK_END
	_search_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	browser_row.add_child(_search_status_label)
	_body = BoxContainer.new()
	_body.vertical = false
	_body.add_theme_constant_override("separation", 10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_body)
	_surface = SurfaceScript.new()
	_surface.use_counter_style()
	_surface.custom_minimum_size = Vector2(480, 0)
	_surface.size_flags_stretch_ratio = 1.22
	_surface.slot_selected.connect(_on_slot_selected)
	_surface.slot_confirmed.connect(_on_slot_confirmed)
	_body.add_child(_surface)
	_detail_panel = Counter.receipt()
	_detail_panel.custom_minimum_size = Vector2(360, 280)
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_stretch_ratio = 0.90
	_body.add_child(_detail_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_child(scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 6)
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_detail_box)


func _render_detail() -> void:
	# Reuse the receipt's plain text until the panel closes. Buttons and
	# the animated header still belong to the current selection only.
	_next_line = 0
	for child in _detail_box.get_children():
		if child is Label and child in _detail_lines:
			child.hide()
		else:
			child.queue_free()
	var item := _surface.item_for_selection(_surface.selected_key())
	if item.is_empty():
		_detail_box.add_child(Counter.label(str(_model.get("empty_text", "Select an item.")), 15, Counter.INK))
		_add_global_actions()
		return
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	_detail_box.add_child(header)
	var icon := TextureRect.new()
	icon.texture = _texture(ItemIconArt.path(str(item.get("asset_path", "")), str(item.get("id", item.get("icon_key", "")))))
	icon.custom_minimum_size = Vector2(58, 58)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(icon)
	var title := Counter.label(str(item.get("display_name", "Item")), 19, Counter.INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	Counter.turn_page(header, _reduced_motion)
	if _model.get("mode") == "meta_sale":
		_render_sale_breakdown(item)
		for action in item.get("actions", []): _add_action(action)
		_add_global_actions()
		_add_detail_copy(str(item.get("description", "")))
		return
	if _model.get("mode") == "meta_bags":
		_add_detail_copy(str(item.get("effect_summary", "")))
		_add_detail_copy(str(item.get("use_instructions", "")))
		for action in item.get("actions", []): _add_action(action)
		_add_global_actions()
		return
	for action_value in JsonCoerceScript._dictionary_array(item.get("actions", [])):
		_add_action(action_value)
	_add_global_actions()
	var effect_lines := JsonCoerceScript._copy_array(item.get("effect_lines", []))
	var effect_summary := str(item.get("effect_summary", "")).strip_edges()
	if not effect_lines.is_empty() or not effect_summary.is_empty():
		_add_detail_heading("Effect")
		if effect_lines.is_empty():
			_add_detail_copy(effect_summary)
		else:
			for effect_line_value in effect_lines:
				var effect_line := str(effect_line_value).strip_edges()
				if not effect_line.is_empty():
					_add_detail_copy("• %s" % effect_line)
	var use_instructions := str(item.get("use_instructions", "")).strip_edges()
	if not use_instructions.is_empty():
		_add_detail_heading("How to use")
		_add_detail_copy(use_instructions)
	var card := ItemCardViewModelScript.build(item)
	var info := PackedStringArray()
	var location := str(item.get("storage_source", "")).replace("_", " ")
	if not location.is_empty(): info.append(location.capitalize())
	if int(card.stack_count) > 1: info.append(str(card.stack_text))
	if str(card.affinity_label) not in ["", "General"]: info.append(str(card.affinity_label))
	for field in ["collection_display_name", "tier"]:
		var value := str(item.get(field, "")).strip_edges()
		if not value.is_empty(): info.append(value.capitalize())
	var floats: Dictionary = item.get("floats", {})
	if not floats.is_empty():
		info.append("%d%% worn" % roundi(100 * (1.0 - float(floats.get("usage", 1.0)))))
	if not info.is_empty():
		_add_detail_heading("Item details")
		_add_detail_copy("  ·  ".join(info))
	AttributeBadgeRowScript.add_to(_detail_box, card.badges)
	_add_detail_copy(str(item.get("description", "")))
	_add_detail_copy(str(item.get("disabled_reason", "")))


func _apply_search(query_changed := false) -> void:
	# The surface snapshots the result. Only the filtered lists and the
	# first container change while we build it.
	var all_items := _surface._rows(_model.get("items", []))
	var visible_items: Array = []
	var visible_keys := {}
	var query := _search_query.strip_edges().to_lower()
	if not query.is_empty() and _search_terms.is_empty():
		for item: Dictionary in all_items:
			_search_terms.append(_item_search_text(item))
	for index in all_items.size():
		var item: Dictionary = all_items[index]
		if query.is_empty() or _search_terms[index].contains(query):
			visible_items.append(item)
			visible_keys[str(item.get("selection_key", ""))] = true
	if _search_status_label != null:
		_search_status_label.visible = not query.is_empty()
		_search_status_label.text = "%d of %d" % [visible_items.size(), all_items.size()]
	var key := str(_model.get("selected_key", ""))
	if not visible_keys.has(key):
		key = str(visible_items[0].get("selection_key", "")) if not visible_items.is_empty() else ""
	# Only edits to the query reuse the grid. A new model can change prices or actions.
	if query_changed and key == _surface.selected_key() and visible_items == _search_matches:
		return
	_search_matches = visible_items
	var filtered := _model.duplicate(false)
	filtered["items"] = visible_items
	filtered["selected_key"] = key
	var containers := _surface._rows(_model.get("containers", []))
	if not containers.is_empty():
		var container: Dictionary = containers[0].duplicate(false)
		var slots: Array = []
		for slot: Dictionary in _surface._rows(container.get("slots", [])):
			if visible_keys.has(str(slot.get("selection_key", ""))):
				slots.append(slot)
		container["slots"] = slots
		containers[0] = container
		filtered["containers"] = containers
	_surface.update_model(filtered)


func _item_search_text(item: Dictionary) -> String:
	return " ".join([
		str(item.get("display_name", "")),
		str(item.get("description", "")),
		str(item.get("effect_summary", "")),
		str(item.get("use_instructions", "")),
		str(item.get("collection_display_name", "")),
		str(item.get("tier", "")),
		str(item.get("storage_source", "")),
		str(item.get("group_label", "")),
	]).to_lower()


func _on_search_changed(value: String) -> void:
	_search_query = value
	_apply_search(true)
	_render_detail()


func _add_detail_heading(text: String) -> void:
	_detail_box.add_child(Counter.label(text, 16, Counter.Ticket.WINE, true))


func _add_detail_copy(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	if _next_line == _detail_lines.size():
		var line := Counter.label(text, 14, Counter.INK)
		_detail_lines.append(line)
		_detail_box.add_child(line)
	else:
		var line := _detail_lines[_next_line]
		line.text = text
		_detail_box.move_child(line, -1)
		line.show()
	_next_line += 1


func _render_sale_breakdown(item: Dictionary) -> void:
	var quote: Dictionary = item.get("sale_breakdown", {}) if typeof(item.get("sale_breakdown", {})) == TYPE_DICTIONARY else {}
	var final_price := int(item.get("sale_price", quote.get("price", 0)))
	_add_detail_heading("Sal offers %d gold" % final_price)
	_add_detail_copy(str(quote.get("reason", "")))


func _add_global_actions() -> void:
	var trade_summary := JsonCoerceScript._dictionary_array(_model.get("trade_summary", []))
	if _model.get("mode") == "meta_trade":
		var slots := HBoxContainer.new()
		slots.add_theme_constant_override("separation", 5)
		_detail_box.add_child(slots)
		for i in 5:
			var filled := i < trade_summary.size()
			var stamp := Counter.panel(Counter.Ticket.WINE if filled else Color("#dfc69c"), 3)
			stamp.size_flags_horizontal = SIZE_EXPAND_FILL
			stamp.custom_minimum_size.y = 32
			var number := Counter.label(str(i + 1), 15, Counter.CREAM if filled else Counter.INK, true)
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stamp.add_child(number)
			slots.add_child(stamp)
		for row in trade_summary:
			_add_detail_copy("%d.  %s  ·  %s" % [row.position, row.display_name, str(row.tier).capitalize()])
	for action_value in JsonCoerceScript._dictionary_array(_model.get("global_actions", [])):
		_add_action(action_value)


func _add_action(action: Dictionary) -> void:
	var enabled := bool(action.get("enabled", true))
	var label := str(action.get("label", action.get("id", "Action")))
	var id := str(action.get("id", ""))
	var dye := 2 if id == "arm_sale" else 1 if id in ["history", "luggage"] else 0
	var button := Counter.tab(label, _emit_action.bind(id, JsonCoerceScript._copy_dict(action.get("payload", {}))), dye)
	button.disabled = not enabled
	_detail_box.add_child(button)
	if not enabled:
		_add_detail_copy(str(action.get("disabled_reason", "Unavailable")))


func _on_slot_selected(selection_key: String) -> void:
	_model["selected_key"] = selection_key
	_detail_box.get_parent().scroll_vertical = 0
	_render_detail()
	selection_changed.emit(selection_key)


func _on_slot_confirmed(selection_key: String) -> void:
	_on_slot_selected(selection_key)


func _emit_action(action_id: String, payload: Dictionary) -> void:
	action_requested.emit(action_id, payload.duplicate(true))


func _emit_close() -> void:
	close_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close_requested.emit()
	get_viewport().set_input_as_handled()


func _position_popup() -> void:
	if _panel == null:
		return
	var overlay_rect := get_global_rect()
	if overlay_rect.size.x <= 0.0 or overlay_rect.size.y <= 0.0:
		return
	var available := Vector2(maxf(1.0, overlay_rect.size.x - POPUP_MARGIN * 2.0), maxf(1.0, overlay_rect.size.y - POPUP_MARGIN * 2.0))
	var preferred := POPUP_SIZE
	if storage.visible:
		var count: int = _model.get("rows", []).size()
		preferred = Vector2(940, 416 if count <= 3 and not storage.tools.visible else 594)
	elif not _surface.visible:
		preferred = Vector2(536, 316)
	var popup_size := preferred.min(available)
	storage.body.vertical = popup_size.x < 610.0
	_body.vertical = popup_size.x < 760.0
	_surface.custom_minimum_size = Vector2(minf(480.0, maxf(240.0, popup_size.x * 0.50)), 0.0)
	_detail_panel.custom_minimum_size = Vector2(minf(360.0, maxf(240.0, popup_size.x * 0.38)), minf(280.0, maxf(100.0, popup_size.y * 0.35)))
	_panel.custom_minimum_size = popup_size
	_panel.size = popup_size
	_panel.position = Vector2(floorf((overlay_rect.size.x - popup_size.x) * 0.5), floorf((overlay_rect.size.y - popup_size.y) * 0.5))


func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_provider.is_valid():
		var provided: Variant = _texture_provider.call(path)
		if provided is Texture2D:
			return provided as Texture2D
	var loaded: Variant = load(path)
	return loaded as Texture2D if loaded is Texture2D else null
