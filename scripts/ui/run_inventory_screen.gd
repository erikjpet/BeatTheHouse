class_name RunInventoryScreen
extends Control

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")

# Responsive in-run inventory overlay that owns focus and item selection while
# FoundationMain authorizes and applies all item actions.

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

signal scratch_requested(merchant: bool)
var scratch_button: Button

signal close_requested
signal item_selected(item_id: String, source: String)
signal set_active_requested(item_id: String)
signal sell_requested(item_id: String)
signal repair_requested(item_id: String)
signal pawn_requested(lender_id: String, item_id: String)
signal redeem_pawn_requested(lender_id: String, debt_id: String)
signal place_container_requested(item_id: String)
signal store_item_requested(container_id: String, item_id: String)
signal take_item_requested(container_id: String, item_id: String)
signal transfer_item_requested(from_container_id: String, to_container_id: String, item_id: String)

const RUN_INVENTORY_POPUP_SIZE := Vector2(1180, 660)
const RUN_INVENTORY_POPUP_MARGIN := 12.0
const INVENTORY_FILTER_IDS := ["all", "active", "passive", "consumable", "game", "contraband", "storage", "ticket"]
const INVENTORY_FILTER_LABELS := ["All items", "Active", "Passive", "Consumables", "Game gear", "Contraband", "Storage", "Tickets"]
const INVENTORY_SORT_IDS := ["name", "type", "location"]
const INVENTORY_SORT_LABELS := ["Name", "Type", "Location"]
const RUN_INVENTORY_TICKET_PILE_IDS := {
	"pile_of_pull_tabs": true,
	"pile_of_scratch_tickets": true,
}
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const InventoryContainerSurfaceScript := preload("res://scripts/ui/inventory_container_surface.gd")
const InventoryContainerCatalogScript := preload("res://scripts/ui/inventory_container_catalog.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const ItemCardViewModelScript := preload("res://scripts/ui/item_card_view_model.gd")

var _texture_provider: Callable = Callable()
var _model: Dictionary = {}
var _selected_item_id: String = ""
var _selected_item_source: String = ""
var _selected_item_selection_key: String = ""

var _panel: PanelContainer
var _body: BoxContainer
var _inventory_panel: PanelContainer
var _inventory_header_label: Label
var _inventory_hint_label: Label
var _browse_toolbar: BoxContainer
var _search_input: LineEdit
var _filter_option: OptionButton
var _sort_option: OptionButton
var _filter_status_label: Label
var _items_scroll: Control
var _container_surface: InventoryContainerSurface
var _detail_panel: PanelContainer
var _detail_scroll: ScrollContainer
var _title_label: Label
var _summary_label: Label
var _detail_box: VBoxContainer
var _close_button: Button
var _empty_label: Label
var _small_screen_mode := false
var _reduced_motion := false
var _focus_return_target: Control
var modal_focus_scope: RefCounted
var _search_query := ""
var _filter_mode := "all"
var _sort_mode := "name"
var _display_model: Dictionary = {}
var _popup_layout_queued := false


func _init() -> void:
	_build()


func configure(texture_provider: Callable, focus_scope: RefCounted = null) -> void:
	_texture_provider = texture_provider
	modal_focus_scope = focus_scope
	if _container_surface != null:
		_container_surface.configure(texture_provider, InventoryContainerCatalogScript.load_catalog())


func set_small_screen_mode(enabled: bool) -> void:
	if _small_screen_mode == enabled:
		return
	_small_screen_mode = enabled
	if _close_button != null:
		_close_button.custom_minimum_size.y = SmallScreenPolicyScript.control_height(FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT, enabled)
	if _container_surface != null:
		_container_surface.set_small_screen_mode(enabled)
	_render()
	_position_popup()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	if _container_surface != null:
		_container_surface.set_reduced_motion(enabled)


func open(model: Dictionary) -> void:
	if modal_focus_scope == null and not visible and is_inside_tree():
		var focus_owner := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if focus_owner is Control and focus_owner != self and not is_ancestor_of(focus_owner):
			_focus_return_target = focus_owner as Control
	visible = true
	update_model(model)
	if is_inside_tree():
		move_to_front()
		if modal_focus_scope != null:
			modal_focus_scope.call("push_scope", self, _close_button)
		if _container_surface != null and not _container_surface.selected_key().is_empty():
			_container_surface.focus_selection(_container_surface.selected_key(), false)
		else:
			_close_button.grab_focus()
		if modal_focus_scope != null:
			modal_focus_scope.call("refresh_scope", self, _close_button)
	_position_popup()
	call_deferred("_position_popup")


func update_model(model: Dictionary) -> void:
	_model = model.duplicate(true)
	var selected: Dictionary = _model.get("selected", {}) if typeof(_model.get("selected", {})) == TYPE_DICTIONARY else {}
	_selected_item_id = str(selected.get("id", "")).strip_edges()
	_selected_item_source = str(selected.get("source", "carried")).strip_edges()
	_selected_item_selection_key = str(_model.get("selected_key", selected.get("selection_key", ""))).strip_edges()
	if _selected_item_source.is_empty():
		_selected_item_source = "carried"
	_render()
	_sync_selection_from_surface()
	_position_popup()
	if visible and modal_focus_scope != null:
		modal_focus_scope.call("refresh_scope", self, _close_button)


func close() -> void:
	var was_visible := visible
	if was_visible and modal_focus_scope != null:
		modal_focus_scope.call("pop_scope", self)
	visible = false
	if _container_surface != null and (was_visible or not _display_model.is_empty()):
		_container_surface.update_model({})
	if _panel != null:
		_panel.position = Vector2.ZERO
		_panel.custom_minimum_size = RUN_INVENTORY_POPUP_SIZE
		_panel.size = RUN_INVENTORY_POPUP_SIZE
	_selected_item_id = ""
	_selected_item_source = ""
	_selected_item_selection_key = ""
	_model = {}
	_display_model = {}
	_search_query = ""
	_filter_mode = "all"
	_sort_mode = "name"
	if _search_input != null:
		_search_input.set_block_signals(true)
		_search_input.text = ""
		_search_input.set_block_signals(false)
	if _filter_option != null:
		_filter_option.select(0)
	if _sort_option != null:
		_sort_option.select(0)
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


func selected_item_key() -> Dictionary:
	return {
		"id": _selected_item_id,
		"source": _selected_item_source,
		"selection_key": _selected_item_selection_key,
	}


func layout_rects() -> Dictionary:
	var spatial := _container_surface.layout_snapshot() if _container_surface != null else {}
	return {
		"popup_rect": _panel.get_global_rect() if _panel != null else Rect2(),
		"grid_rect": spatial.get("stage_rect", _items_scroll.get_global_rect() if _items_scroll != null else Rect2()),
		"detail_rect": _detail_panel.get_global_rect() if _detail_panel != null else Rect2(),
		"empty_text_rect": spatial.get("empty_text_rect", _empty_label.get_global_rect() if _empty_label != null else Rect2()),
		"screen_rect": get_global_rect(),
		"small_screen_mode": _small_screen_mode,
		"reduced_motion": _reduced_motion,
		"minimum_control_height": SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT if _small_screen_mode else FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT,
		"spatial": spatial,
	}


func rendered_item_child_count() -> int:
	return _container_surface.rendered_slot_count() if _container_surface != null else 0


func refresh_layout() -> void:
	_position_popup()


func select_item(item_id: String, source: String = "carried", emit_intent: bool = true) -> void:
	_selected_item_id = item_id.strip_edges()
	_selected_item_source = source.strip_edges()
	if _selected_item_source.is_empty():
		_selected_item_source = "carried"
	_model["selected"] = selected_item_key()
	var key := _selection_key_for_item(_selected_item_id, _selected_item_source)
	_selected_item_selection_key = key
	_model["selected_key"] = key
	if _container_surface != null and not key.is_empty():
		_container_surface.focus_selection(key, false)
	_render_selected_detail()
	_position_popup()
	call_deferred("_position_popup")
	if emit_intent:
		item_selected.emit(_selected_item_id, _selected_item_source)


func _build() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_panel = FoundationWidgets.panel_container(Color("#080817", 0.98), VisualStyle.AMBER)
	_panel.custom_minimum_size = RUN_INVENTORY_POPUP_SIZE
	_panel.clip_contents = true
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_panel.minimum_size_changed.connect(_queue_popup_layout)
	resized.connect(_queue_popup_layout)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(stack)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	stack.add_child(header)
	_title_label = FoundationWidgets.label("Inventory", 18)
	FoundationWidgets.set_control_font_color(_title_label, VisualStyle.YELLOW)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	scratch_button = FoundationWidgets.button("Scratch mat", func(): scratch_requested.emit(_mode()=="merchant_sale"))
	header.add_child(scratch_button)
	_close_button = FoundationWidgets.button("Close", Callable(self, "_emit_close_requested"))
	_close_button.custom_minimum_size = Vector2(88, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	header.add_child(_close_button)

	_summary_label = FoundationWidgets.label("", 12)
	FoundationWidgets.set_control_font_color(_summary_label, VisualStyle.CYAN)
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_summary_label)

	_body = BoxContainer.new()
	_body.vertical = false
	_body.clip_contents = true
	_body.add_theme_constant_override("separation", 10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_body)

	_inventory_panel = FoundationWidgets.panel_container(Color("#0b0b18", 0.96), VisualStyle.AMBER)
	_inventory_panel.custom_minimum_size = Vector2(420, 360)
	_inventory_panel.clip_contents = true
	_inventory_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inventory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inventory_panel.size_flags_stretch_ratio = 1.05
	_body.add_child(_inventory_panel)

	var inventory_stack := VBoxContainer.new()
	inventory_stack.add_theme_constant_override("separation", 6)
	inventory_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inventory_panel.add_child(inventory_stack)

	_inventory_header_label = FoundationWidgets.label("Bag Space", 15)
	FoundationWidgets.set_control_font_color(_inventory_header_label, VisualStyle.YELLOW)
	inventory_stack.add_child(_inventory_header_label)

	_inventory_hint_label = FoundationWidgets.muted_label("Click any item in any visible bag. Its actions appear on the right.", 12)
	_inventory_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_stack.add_child(_inventory_hint_label)

	_browse_toolbar = BoxContainer.new()
	_browse_toolbar.vertical = false
	_browse_toolbar.add_theme_constant_override("separation", 6)
	_browse_toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_stack.add_child(_browse_toolbar)

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Search names, effects, or game..."
	_search_input.tooltip_text = "Search item names, mechanics, game affinity, type, and location."
	_search_input.clear_button_enabled = true
	_search_input.custom_minimum_size = Vector2(180, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FoundationWidgets.set_control_font_color(_search_input, VisualStyle.WHITE)
	_search_input.add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color(VisualStyle.role("surface_raised"), 0.98), VisualStyle.TEAL, VisualStyle.BORDER_STANDARD))
	_search_input.add_theme_stylebox_override("focus", VisualStyle.pixel_box(Color(VisualStyle.role("surface_overlay"), 0.98), VisualStyle.CYAN, VisualStyle.BORDER_STANDARD))
	_search_input.text_changed.connect(_on_search_changed)
	_browse_toolbar.add_child(_search_input)

	_filter_option = OptionButton.new()
	_filter_option.tooltip_text = "Show only one kind of item."
	_filter_option.custom_minimum_size = Vector2(118, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	for label in INVENTORY_FILTER_LABELS:
		_filter_option.add_item(str(label))
	_filter_option.item_selected.connect(_on_filter_selected)
	_browse_toolbar.add_child(_filter_option)

	_sort_option = OptionButton.new()
	_sort_option.tooltip_text = "Sort the visible items."
	_sort_option.custom_minimum_size = Vector2(104, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	for label in INVENTORY_SORT_LABELS:
		_sort_option.add_item(str(label))
	_sort_option.item_selected.connect(_on_sort_selected)
	_browse_toolbar.add_child(_sort_option)

	_filter_status_label = FoundationWidgets.muted_label("", 11)
	_filter_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_filter_status_label.clip_text = true
	inventory_stack.add_child(_filter_status_label)

	_items_scroll = InventoryContainerSurfaceScript.new()
	_container_surface = _items_scroll as InventoryContainerSurface
	_container_surface.configure(_texture_provider, InventoryContainerCatalogScript.load_catalog())
	_container_surface.slot_selected.connect(_on_surface_slot_selected)
	_container_surface.slot_confirmed.connect(_on_surface_slot_confirmed)
	_items_scroll.custom_minimum_size = Vector2(520, 0)
	_items_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_scroll.size_flags_stretch_ratio = 1.45
	inventory_stack.add_child(_items_scroll)

	_detail_panel = FoundationWidgets.panel_container(VisualStyle.DARK_2, VisualStyle.CYAN_2)
	_detail_panel.custom_minimum_size = Vector2(590, 260)
	_detail_panel.clip_contents = true
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_stretch_ratio = 1.35
	_body.add_child(_detail_panel)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_detail_scroll.follow_focus = true
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_child(_detail_scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 6)
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(_detail_box)


func _render() -> void:
	if _container_surface == null:
		return
	_empty_label = null
	if _detail_box != null:
		FoundationWidgets.clear(_detail_box)
	var mode := _mode()
	scratch_button.visible = mode in ["inspect","merchant_sale"]
	scratch_button.text = "Sell untouched tickets" if mode == "merchant_sale" else "Scratch mat"
	scratch_button.tooltip_text = "Sell untouched tickets for face value." if mode == "merchant_sale" else "Open packs, bundles and boxes, or scratch a ticket."
	var merchant_mode := mode == "merchant_sale" or mode == "pawn_counter"
	if _title_label != null:
		_title_label.text = str(_model.get("title", "Inventory"))
	if _summary_label != null:
		_summary_label.text = str(_model.get("summary", ""))
	var all_items := _item_array(_model.get("items", []))
	_display_model = _filtered_display_model()
	var items := _item_array(_display_model.get("items", []))
	_container_surface.update_model(_display_model)
	_update_inventory_header(items, all_items.size())
	if items.is_empty():
		_render_detail({})
		return
	_sync_selection_from_surface()
	_render_detail(_selected_item(items), merchant_mode)
	_apply_small_screen_targets(self)


func _render_selected_detail() -> void:
	if _detail_box == null:
		return
	FoundationWidgets.clear(_detail_box)
	var items := _item_array(_display_model.get("items", _model.get("items", [])))
	var merchant_mode := _mode() == "merchant_sale" or _mode() == "pawn_counter"
	_render_detail(_selected_item(items), merchant_mode)


func _update_inventory_header(items: Array, total_count: int = -1) -> void:
	if _inventory_header_label == null or _inventory_hint_label == null:
		return
	var containers := JsonCoerceScript._copy_array(_model.get("containers", []))
	var occupied := items.size()
	if total_count < 0:
		total_count = occupied
	var capacity := 0
	for container_value in containers:
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = container_value
		capacity += maxi(0, int(container.get("capacity", 0)))
	var mode := _mode()
	if mode == "home_container":
		_inventory_header_label.text = "Bag Space  -  Carried inventory + all home containers"
		_inventory_hint_label.text = "Pick an item, then use the action panel to take it, store it, or move it directly to another visible container."
	elif mode == "place_container":
		_inventory_header_label.text = "Place Storage  -  carried containers"
		_inventory_hint_label.text = "Choose a bag, backpack, suitcase, or trunk to place at home."
	elif mode == "pawn_counter":
		_inventory_header_label.text = "Pawn Counter  -  inventory and tickets"
		_inventory_hint_label.text = "Choose an item or ticket, then use the action panel to pawn, cash, or redeem it."
	else:
		_inventory_header_label.text = "Full Inventory  -  %d item%s%s" % [total_count, "" if total_count == 1 else "s", " / %d slots" % capacity if capacity > 0 else ""]
		_inventory_hint_label.text = "Search or filter the list, then choose an item for its exact effect, usage instructions, and current actions."
	if _filter_status_label != null:
		var filtered := not _search_query.is_empty() or _filter_mode != "all"
		_filter_status_label.text = "Showing %d of %d items%s" % [occupied, total_count, " · sorted by %s" % _sort_mode.capitalize() if total_count > 1 else ""] if filtered or total_count > 1 else "All items shown"


func _filtered_display_model() -> Dictionary:
	var result := _model.duplicate(true)
	var filtered_items: Array = []
	var filtered_containers: Array = []
	var containers := JsonCoerceScript._dictionary_array(_model.get("containers", []))
	if containers.is_empty():
		for item_value in _item_array(_model.get("items", [])):
			var item: Dictionary = item_value
			if _item_matches_browser(item):
				filtered_items.append(item.duplicate(true))
		filtered_items.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
			return _item_sort_key(left_value as Dictionary) < _item_sort_key(right_value as Dictionary)
		)
		result["items"] = filtered_items
		return result
	for container_value in containers:
		var container: Dictionary = container_value
		var slots: Array = []
		for slot_value in JsonCoerceScript._dictionary_array(container.get("slots", [])):
			var slot: Dictionary = slot_value
			var item: Dictionary = slot.get("item", {}) if typeof(slot.get("item", {})) == TYPE_DICTIONARY else {}
			if item.is_empty() or not _item_matches_browser(item):
				continue
			slot["item"] = item.duplicate(true)
			slots.append(slot)
		slots.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
			var left_item: Dictionary = (left_value as Dictionary).get("item", {}) if typeof((left_value as Dictionary).get("item", {})) == TYPE_DICTIONARY else {}
			var right_item: Dictionary = (right_value as Dictionary).get("item", {}) if typeof((right_value as Dictionary).get("item", {})) == TYPE_DICTIONARY else {}
			return _item_sort_key(left_item) < _item_sort_key(right_item)
		)
		for slot_index in range(slots.size()):
			(slots[slot_index] as Dictionary)["slot_index"] = slot_index
			filtered_items.append(((slots[slot_index] as Dictionary).get("item", {}) as Dictionary).duplicate(true))
		container["slots"] = slots
		filtered_containers.append(container)
	result["containers"] = filtered_containers
	result["items"] = filtered_items
	return result


func _item_matches_browser(item: Dictionary) -> bool:
	var item_class := str(item.get("item_class", item.get("item_type", "item"))).strip_edges().to_lower()
	var domain := str(item.get("domain", "global")).strip_edges().to_lower()
	var active := bool(item.get("active_item", false))
	match _filter_mode:
		"active":
			if not active:
				return false
		"passive":
			if active or item_class in ["container", "ticket pile"] or str(item.get("storage_source", "")) == "pawn_ticket":
				return false
		"consumable":
			if item_class != "consumable":
				return false
		"game":
			var affinity := str(ItemCardViewModelScript.build(item).get("affinity_label", "All")).strip_edges().to_lower()
			if domain != "games" and affinity in ["", "all", "general"]:
				return false
		"contraband":
			if item_class != "contraband":
				return false
		"storage":
			if item_class != "container" and str(item.get("storage_source", "carried")) not in ["container", "loadout"]:
				return false
		"ticket":
			if item_class != "ticket pile" and str(item.get("storage_source", "")) != "pawn_ticket":
				return false
	var query := _search_query.strip_edges().to_lower()
	if query.is_empty():
		return true
	var search_parts: Array[String] = [
		str(item.get("display_name", "")),
		str(item.get("description", "")),
		str(item.get("effect_summary", "")),
		str(item.get("use_instructions", item.get("behavior_summary", ""))),
		item_class,
		domain,
		_item_location_label(item),
		str(ItemCardViewModelScript.build(item).get("affinity_label", "")),
	]
	for effect_line in JsonCoerceScript._copy_array(item.get("effect_lines", [])):
		search_parts.append(str(effect_line))
	for synergy_line in JsonCoerceScript._copy_array(item.get("synergy_lines", [])):
		search_parts.append(str(synergy_line))
	return " ".join(search_parts).to_lower().contains(query)


func _item_sort_key(item: Dictionary) -> String:
	var display_name := str(item.get("display_name", item.get("id", ""))).strip_edges().to_lower()
	match _sort_mode:
		"type":
			return "%s|%s" % [str(item.get("item_class", item.get("item_type", "item"))).to_lower(), display_name]
		"location":
			return "%s|%s" % [_item_location_label(item).to_lower(), display_name]
		_:
			return display_name


func _on_search_changed(value: String) -> void:
	_search_query = value
	_render()


func _on_filter_selected(index: int) -> void:
	_filter_mode = str(INVENTORY_FILTER_IDS[clampi(index, 0, INVENTORY_FILTER_IDS.size() - 1)])
	_render()


func _on_sort_selected(index: int) -> void:
	_sort_mode = str(INVENTORY_SORT_IDS[clampi(index, 0, INVENTORY_SORT_IDS.size() - 1)])
	_render()


func visible_item_count() -> int:
	return _item_array(_display_model.get("items", [])).size()


func _sync_selection_from_surface() -> void:
	if _container_surface == null:
		return
	var item := _container_surface.item_for_selection(_container_surface.selected_key())
	if item.is_empty():
		return
	_selected_item_id = str(item.get("id", "")).strip_edges()
	_selected_item_source = str(item.get("storage_source", "carried")).strip_edges()
	if _selected_item_source.is_empty():
		_selected_item_source = "carried"
	_selected_item_selection_key = _container_surface.selected_key()
	_model["selected"] = selected_item_key()
	_model["selected_key"] = _container_surface.selected_key()


func _apply_small_screen_targets(node: Node) -> void:
	if _small_screen_mode:
		var control := node as BaseButton
		if control != null:
			control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	for child in node.get_children():
		_apply_small_screen_targets(child)


func _render_detail(item: Dictionary, merchant_mode: bool = false) -> void:
	if _detail_box == null:
		return
	FoundationWidgets.clear(_detail_box)
	if item.is_empty():
		_add_section_header("No Item Selected")
		var empty_message := "No items match the current search or filter." if not _search_query.is_empty() or _filter_mode != "all" else "Select an item to see exactly what it changes, when it works, and how to use it."
		_detail_box.add_child(FoundationWidgets.muted_label(empty_message, 13))
		return
	_add_selected_item_header(item)
	var card := ItemCardViewModelScript.build(item)
	_add_item_quick_facts(item, card)
	if _mode() == "place_container":
		_add_open_container_preview(item)
	_add_section_header("Effect", "The mechanic this item changes.")
	_add_item_effect_copy(item)
	_add_section_header("How to Use", "When the effect is active and what you need to do.")
	var use_copy := str(item.get("use_instructions", item.get("behavior_summary", ""))).strip_edges()
	var use_label := FoundationWidgets.label(use_copy if not use_copy.is_empty() else _action_summary_for_item(item), 13)
	use_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	FoundationWidgets.set_control_font_color(use_label, VisualStyle.YELLOW)
	_detail_box.add_child(use_label)
	if _item_is_portable_ticket_pile(item):
		_render_ticket_pile_summary(item)
		if _mode() == "pawn_counter":
			_render_pawn_actions(item)
		_add_item_reference_details(item)
		call_deferred("_reset_detail_scroll")
		return
	if _mode() == "pawn_counter":
		_render_pawn_actions(item)
	elif merchant_mode:
		_render_merchant_actions(item)
	else:
		match _mode():
			"place_container":
				_add_section_header("Action", "Place this carried container into your home.")
				FoundationWidgets.add_card_button(_detail_box, "Place at Home", Callable(self, "_emit_place_container_requested").bind(str(item.get("id", ""))), false, true)
			"home_container":
				_render_home_storage_actions(item)
			_:
				_render_inventory_actions(item)
	_add_item_reference_details(item)
	call_deferred("_reset_detail_scroll")


func _add_item_quick_facts(item: Dictionary, card: Dictionary) -> void:
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 12)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(facts)
	var type_text := str(item.get("item_class", item.get("item_type", "item"))).replace("_", " ").capitalize()
	var affinity := str(card.get("affinity_label", "All"))
	var stack_text := str(card.get("stack_text", "+1")).trim_prefix("+")
	for fact_text in [type_text, _item_location_label(item), "%s owned" % stack_text, affinity if affinity not in ["", "All", "General"] else "All games"]:
		var fact := FoundationWidgets.muted_label(str(fact_text), 11)
		fact.autowrap_mode = TextServer.AUTOWRAP_OFF
		fact.clip_text = true
		fact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		facts.add_child(fact)
	if item.has("capacity") and int(item.get("capacity", 0)) > 0:
		FoundationWidgets.add_detail_row(_detail_box, "Storage capacity", "%d items" % int(item.get("capacity", 0)))


func _add_item_effect_copy(item: Dictionary) -> void:
	var effect_lines := JsonCoerceScript._copy_array(item.get("effect_lines", []))
	if effect_lines.is_empty():
		var summary := str(item.get("effect_summary", "")).strip_edges()
		if not summary.is_empty():
			effect_lines.append(summary)
	if effect_lines.is_empty():
		effect_lines.append("This item carries state or enables an action; it has no automatic numeric modifier.")
	for line_value in effect_lines:
		var line := FoundationWidgets.label("• %s" % str(line_value), 13)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		FoundationWidgets.set_control_font_color(line, VisualStyle.WHITE)
		_detail_box.add_child(line)


func _add_item_reference_details(item: Dictionary) -> void:
	var synergy_lines := JsonCoerceScript._copy_array(item.get("synergy_lines", []))
	var badges := ItemCardViewModelScript.detail_badges(item)
	if not badges.is_empty() or not synergy_lines.is_empty() or not _collection_float_rows_empty(item):
		_add_section_header("Mechanics", "Exact modifiers and combinations.")
		_add_attribute_badges(item)
		_add_collection_float_rows(item)
		for synergy_value in synergy_lines:
			var synergy := FoundationWidgets.label("• %s" % str(synergy_value), 12)
			synergy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_box.add_child(synergy)
	var description := str(item.get("description", "")).strip_edges()
	if not description.is_empty():
		_add_section_header("About")
		var flavor := FoundationWidgets.muted_label(description, 12)
		flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(flavor)


func _collection_float_rows_empty(item: Dictionary) -> bool:
	var meta_collection: Dictionary = item.get("meta_collection", {}) if typeof(item.get("meta_collection", {})) == TYPE_DICTIONARY else {}
	var floats: Dictionary = meta_collection.get("floats", {}) if typeof(meta_collection.get("floats", {})) == TYPE_DICTIONARY else {}
	return floats.is_empty()


func _reset_detail_scroll() -> void:
	if _detail_scroll != null:
		_detail_scroll.scroll_vertical = 0


func _add_open_container_preview(item: Dictionary) -> void:
	var container_type := str(item.get("id", "")).strip_edges().to_lower()
	var presentation := InventoryContainerCatalogScript.presentation(container_type)
	var art_path := str(presentation.get("background_path", "")).strip_edges()
	var texture: Texture2D = null
	if not art_path.is_empty() and _texture_provider.is_valid():
		texture = _texture_provider.call(art_path) as Texture2D
	if texture == null and not art_path.is_empty():
		texture = load(art_path) as Texture2D
	var preview := TextureRect.new()
	preview.texture = texture
	preview.custom_minimum_size = Vector2(180, 118)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.tooltip_text = "Open %s preview with %d storage spaces" % [str(item.get("display_name", container_type)), int(item.get("capacity", 0))]
	_detail_box.add_child(preview)
	var caption := FoundationWidgets.muted_label(
		"Open %s preview  -  %d selectable spaces after placement" % [str(item.get("display_name", container_type)), int(item.get("capacity", 0))],
		11
	)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_box.add_child(caption)


func _add_selected_item_header(item: Dictionary) -> void:
	var display_name := str(item.get("display_name", item.get("id", "Item")))
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(header)
	var icon_frame := PanelContainer.new()
	icon_frame.add_theme_stylebox_override("panel", VisualStyle.pixel_box(VisualStyle.DARK_3, VisualStyle.CYAN_2, 1))
	header.add_child(icon_frame)
	var icon := TextureRect.new()
	icon.texture = _texture_for_item(item)
	icon.custom_minimum_size = Vector2(62, 62)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_frame.add_child(icon)
	var title_stack := VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 2)
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_stack)
	var title := FoundationWidgets.label(display_name, 17)
	FoundationWidgets.set_control_font_color(title, VisualStyle.YELLOW)
	title_stack.add_child(title)
	var behavior := str(item.get("behavior_summary", "")).strip_edges()
	var subtitle := FoundationWidgets.muted_label(behavior if not behavior.is_empty() else _action_summary_for_item(item), 12)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_stack.add_child(subtitle)


func _add_section_header(title_text: String, help_text: String = "") -> void:
	var title := FoundationWidgets.label(title_text.to_upper(), 12)
	FoundationWidgets.set_control_font_color(title, VisualStyle.AMBER)
	_detail_box.add_child(title)
	if not help_text.strip_edges().is_empty():
		var help := FoundationWidgets.muted_label(help_text, 11)
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_box.add_child(help)


func _add_collection_float_rows(item: Dictionary) -> void:
	var meta_collection: Dictionary = item.get("meta_collection", {}) if typeof(item.get("meta_collection", {})) == TYPE_DICTIONARY else {}
	var floats: Dictionary = meta_collection.get("floats", {}) if typeof(meta_collection.get("floats", {})) == TYPE_DICTIONARY else {}
	if floats.is_empty():
		return
	FoundationWidgets.add_detail_row(_detail_box, "Floats", "P %.1f%%  C %.1f%%  R %.1f%%  U %.1f%%" % [float(floats.get("potency", 0.0)) * 100.0, float(floats.get("condition", 0.0)) * 100.0, float(floats.get("resonance", 0.0)) * 100.0, float(floats.get("usage", 0.0)) * 100.0])
	FoundationWidgets.add_detail_row(_detail_box, "Condition", str(meta_collection.get("condition_band", "unknown")).replace("_", " ").capitalize())


func _render_ticket_pile_summary(item: Dictionary) -> void:
	_add_section_header("Ticket State", "This inventory entry is a carried summary, not a playable ticket menu.")
	var ticket_count := maxi(0, int(item.get("ticket_count", 0)))
	var unplayed_count := maxi(0, int(item.get("ticket_unplayed_count", 0)))
	var winner_count := maxi(0, int(item.get("ticket_winner_count", 0)))
	FoundationWidgets.add_detail_row(_detail_box, "Held", "%d ticket%s" % [ticket_count, "" if ticket_count == 1 else "s"])
	FoundationWidgets.add_detail_row(_detail_box, "Unplayed", "%d still waiting at their original machine state" % unplayed_count)
	FoundationWidgets.add_detail_row(_detail_box, "Revealed winners", "%d worth $%d face value" % [winner_count, maxi(0, int(item.get("ticket_face_value", 0)))])
	var origins := JsonCoerceScript._copy_array(item.get("ticket_origin_names", []))
	var origin_text := "Unknown purchase location"
	if not origins.is_empty():
		var labels: Array = []
		for origin_value in origins:
			var origin := str(origin_value).strip_edges()
			if not origin.is_empty() and not labels.has(origin):
				labels.append(origin)
		if not labels.is_empty():
			origin_text = ", ".join(labels)
	FoundationWidgets.add_detail_row(_detail_box, "Return to", origin_text)
	FoundationWidgets.add_detail_row(_detail_box, "Action", "Go back to the purchase machine to continue opening these. Revealed winners can still be cashed at Sal's counter.", true)


func _item_is_portable_ticket_pile(item: Dictionary) -> bool:
	var item_id := str(item.get("id", "")).strip_edges()
	return RUN_INVENTORY_TICKET_PILE_IDS.has(item_id) or bool(item.get("ticket_pile_item", false))


func _render_pawn_actions(item: Dictionary) -> void:
	_add_section_header("Counter Action", "Pawn, cash, or redeem the selected item.")
	var pawn_action := str(item.get("pawn_action", ""))
	if pawn_action == "pawn":
		FoundationWidgets.add_card_button(_detail_box, "Pawn for $%d" % int(item.get("loan_amount", 0)), Callable(self, "_emit_pawn_requested").bind(str(item.get("lender_id", "")), str(item.get("id", ""))), false, true)
	elif pawn_action == "cash_ticket_pile":
		FoundationWidgets.add_detail_row(_detail_box, "Winning value", "$%d" % int(item.get("ticket_face_value", 0)))
		FoundationWidgets.add_card_button(_detail_box, "Cash winners for $%d" % int(item.get("sal_cash_value", 0)), Callable(self, "_emit_pawn_requested").bind(str(item.get("lender_id", "")), str(item.get("id", ""))), false, true)
	elif pawn_action == "redeem":
		var turns := maxi(0, int(item.get("turns_remaining", 0)))
		FoundationWidgets.add_detail_row(_detail_box, "Due", "Now" if turns <= 0 else "%d turn%s" % [turns, "" if turns == 1 else "s"])
		if bool(item.get("pawn_action_enabled", false)):
			FoundationWidgets.add_card_button(_detail_box, "Redeem for $%d" % int(item.get("payoff_amount", 0)), Callable(self, "_emit_redeem_pawn_requested").bind(str(item.get("lender_id", "")), str(item.get("debt_id", ""))), false, true)
		else:
			FoundationWidgets.add_detail_row(_detail_box, "Redeem", str(item.get("disabled_reason", "Unavailable")), true)
	else:
		FoundationWidgets.add_detail_row(_detail_box, "Action", "No pawn action available.", true)


func _render_merchant_actions(item: Dictionary) -> void:
	_add_section_header("Offer Breakdown", "The exact quote used when the sale is confirmed.")
	_render_run_sale_breakdown(item)
	_add_section_header("Shop Action", "Repair or sell the selected carried item.")
	var any_action := false
	if bool(item.get("repairable", false)):
		FoundationWidgets.add_card_button(_detail_box, "Repair for %d" % int(item.get("repair_cost", 0)), Callable(self, "_emit_repair_requested").bind(str(item.get("id", ""))), false, true)
		any_action = true
	if bool(item.get("sellable", false)):
		FoundationWidgets.add_card_button(_detail_box, "Sell for %d" % int(item.get("sale_price", 0)), Callable(self, "_emit_sell_requested").bind(str(item.get("id", ""))), false, true)
		any_action = true
	if not any_action:
		FoundationWidgets.add_detail_row(_detail_box, "Shop", "This item cannot be repaired or sold here.", true)


func _render_run_sale_breakdown(item: Dictionary) -> void:
	var breakdown: Dictionary = item.get("sale_breakdown", {}) if typeof(item.get("sale_breakdown", {})) == TYPE_DICTIONARY else {}
	var final_price := int(item.get("sale_price", breakdown.get("final_price", 0)))
	if breakdown.is_empty():
		FoundationWidgets.add_detail_row(_detail_box, "Offer", "$%d" % final_price)
		return
	FoundationWidgets.add_detail_row(_detail_box, "Market midpoint", "$%d" % int(breakdown.get("market_midpoint", final_price)))
	FoundationWidgets.add_detail_row(_detail_box, "Condition / usage", "%+d" % (int(breakdown.get("condition_adjustment", 0)) + int(breakdown.get("usage_adjustment", 0))))
	FoundationWidgets.add_detail_row(_detail_box, "Merchant rate", "%d%%" % int(round(float(breakdown.get("merchant_rate", 1.0)) * 100.0)))
	FoundationWidgets.add_detail_row(_detail_box, "Merchant adjustment", "%+d" % int(breakdown.get("merchant_adjustment", 0)))
	FoundationWidgets.add_detail_row(_detail_box, "Your offer", "$%d" % final_price)


func _render_inventory_actions(item: Dictionary) -> void:
	_add_section_header("Actions", "What you can do with this inventory item right now.")
	if bool(item.get("active_item", false)):
		var selected := bool(item.get("active_selected", false))
		FoundationWidgets.add_card_button(_detail_box, "Currently active" if selected else "Set Active", Callable(self, "_emit_set_active_requested").bind(str(item.get("id", ""))), selected, selected)
	else:
		FoundationWidgets.add_detail_row(_detail_box, "Active item", "Passive, stored, or not usable as an active item.", true)
	if bool(item.get("repairable", false)):
		FoundationWidgets.add_detail_row(_detail_box, "Repair", "Visit a shopkeeper.", true)
	if bool(item.get("sellable", false)):
		FoundationWidgets.add_detail_row(_detail_box, "Sale", "Visit a merchant.", true)
	elif not bool(item.get("repairable", false)):
		FoundationWidgets.add_detail_row(_detail_box, "Sale", "Cannot sell.", true)


func _render_home_storage_actions(item: Dictionary) -> void:
	var source := str(item.get("storage_source", "carried"))
	if source == "carried" and bool(item.get("active_item", false)):
		_add_section_header("Use", "Carried active items can still be equipped before you store them.")
		var selected := bool(item.get("active_selected", false))
		FoundationWidgets.add_card_button(_detail_box, "Currently active" if selected else "Set Active", Callable(self, "_emit_set_active_requested").bind(str(item.get("id", ""))), selected, selected)
	_add_section_header("Move Item", _transfer_help_for_item(item))
	var container_id := str(item.get("container_id", _model.get("container_id", "")))
	if bool(item.get("container_read_only", false)) or source == "loadout":
		FoundationWidgets.add_detail_row(_detail_box, "Transfer", str(item.get("disabled_reason", "Packed meta-home items are read-only during this run.")), true)
	elif source == "container":
		FoundationWidgets.add_card_button(_detail_box, "Take into carried inventory", Callable(self, "_emit_take_item_requested").bind(container_id, str(item.get("id", ""))), false, true)
		_add_storage_destination_buttons(item, container_id)
	elif bool(item.get("container_full", false)):
		FoundationWidgets.add_detail_row(_detail_box, "Store", "Every available home container is full.", true)
	else:
		_add_storage_destination_buttons(item, "")


func _add_attribute_badges(item: Dictionary) -> void:
	var badges := ItemCardViewModelScript.detail_badges(item)
	if badges.is_empty():
		return
	AttributeBadgeRowScript.warm_cache(badges, 16)
	_detail_box.add_child(AttributeBadgeRowScript.control_row(badges, 16))


func _queue_popup_layout() -> void:
	if not visible or not is_inside_tree() or _popup_layout_queued:
		return
	_popup_layout_queued = true
	call_deferred("_settle_popup_layout")


func _settle_popup_layout() -> void:
	_popup_layout_queued = false
	if visible and is_inside_tree():
		_position_popup()


func _position_popup() -> void:
	if _panel == null:
		return
	var overlay_rect := get_global_rect()
	if overlay_rect.size.x <= 0.0 or overlay_rect.size.y <= 0.0:
		return
	var layout: Dictionary = _model.get("layout", {}) if typeof(_model.get("layout", {})) == TYPE_DICTIONARY else {}
	var preferred_size := RUN_INVENTORY_POPUP_SIZE
	var popup_size_value: Variant = layout.get("popup_size", preferred_size)
	if typeof(popup_size_value) == TYPE_VECTOR2:
		preferred_size = popup_size_value
	var available_size := Vector2(
		maxf(1.0, overlay_rect.size.x - RUN_INVENTORY_POPUP_MARGIN * 2.0),
		maxf(1.0, overlay_rect.size.y - RUN_INVENTORY_POPUP_MARGIN * 2.0)
	)
	var popup_size := Vector2(
		minf(preferred_size.x, available_size.x),
		minf(preferred_size.y, available_size.y)
	)
	var stacked_layout := popup_size.x < 820.0
	var portrait := overlay_rect.size.y > overlay_rect.size.x
	# The existing stacked panes still inherited a414px horizontal toolbar.
	# Reflow the same controls before measuring; retain the desktop toolbar.
	if _browse_toolbar != null:
		_browse_toolbar.vertical = portrait
	if _title_label != null:
		_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	if _inventory_header_label != null:
		_inventory_header_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	# On short phone-sized viewports the title and browser controls already convey
	# this context. Hiding the two explanatory lines keeps the modal inside the
	# viewport while leaving the item list and full detail pane scrollable.
	if _summary_label != null:
		_summary_label.visible = not stacked_layout
	if _inventory_hint_label != null:
		_inventory_hint_label.visible = not stacked_layout
	var estimated_chrome_height := 120.0 if not stacked_layout else 152.0
	var body_budget := maxf(120.0, popup_size.y - estimated_chrome_height)
	if _items_scroll != null:
		var inventory_surface_minimum := Vector2(0.0, minf(maxf(56.0, body_budget * 0.30), body_budget * 0.40)) if stacked_layout else Vector2(minf(420.0, maxf(260.0, popup_size.x * 0.34)), minf(360.0, maxf(150.0, body_budget)))
		_items_scroll.custom_minimum_size = inventory_surface_minimum
		if _container_surface != null:
			_container_surface.set_stage_minimum_size(inventory_surface_minimum if stacked_layout else Vector2(inventory_surface_minimum.x, minf(360.0, maxf(180.0, body_budget))))
	if _body != null:
		_body.vertical = stacked_layout
	if _inventory_panel != null:
		_inventory_panel.custom_minimum_size = Vector2(maxf(220.0, popup_size.x - 16.0), minf(maxf(64.0, body_budget * 0.30), body_budget * 0.40)) if stacked_layout else Vector2(minf(420.0, maxf(260.0, popup_size.x * 0.36)), minf(360.0, maxf(140.0, body_budget)))
	if _detail_panel != null:
		_detail_panel.custom_minimum_size = Vector2(maxf(220.0, popup_size.x - 16.0), minf(maxf(52.0, body_budget * 0.24), body_budget * 0.34)) if stacked_layout else Vector2(minf(520.0, maxf(300.0, popup_size.x * 0.46)), minf(250.0, maxf(120.0, body_budget)))
	if _detail_scroll != null:
		_detail_scroll.custom_minimum_size = Vector2(0.0, 0.0)
	var final_popup_size := popup_size
	var centered_position := Vector2(
		floorf((overlay_rect.size.x - final_popup_size.x) * 0.5),
		floorf((overlay_rect.size.y - final_popup_size.y) * 0.5)
	)
	centered_position.x = clampf(centered_position.x, 0.0, maxf(0.0, overlay_rect.size.x - final_popup_size.x))
	centered_position.y = clampf(centered_position.y, 0.0, maxf(0.0, overlay_rect.size.y - final_popup_size.y))
	_panel.custom_minimum_size = final_popup_size
	_panel.set_size(final_popup_size)
	_panel.position = centered_position
	_panel.size = final_popup_size


func _on_surface_slot_selected(selection_key: String) -> void:
	if _container_surface == null:
		return
	var item := _container_surface.item_for_selection(selection_key)
	if item.is_empty():
		return
	_selected_item_id = str(item.get("id", "")).strip_edges()
	_selected_item_source = str(item.get("storage_source", "carried")).strip_edges()
	if _selected_item_source.is_empty():
		_selected_item_source = "carried"
	_selected_item_selection_key = selection_key
	_model["selected"] = selected_item_key()
	_model["selected_key"] = selection_key
	_render_selected_detail()
	item_selected.emit(_selected_item_id, _selected_item_source)


func _on_surface_slot_confirmed(selection_key: String) -> void:
	# A second confirm keeps permanent actions behind their explicit detail button.
	_on_surface_slot_selected(selection_key)


func _emit_close_requested() -> void:
	close_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close_requested.emit()
	get_viewport().set_input_as_handled()


func _emit_set_active_requested(item_id: String) -> void:
	set_active_requested.emit(item_id)


func _emit_sell_requested(item_id: String) -> void:
	sell_requested.emit(item_id)


func _emit_repair_requested(item_id: String) -> void:
	repair_requested.emit(item_id)


func _emit_pawn_requested(lender_id: String, item_id: String) -> void:
	pawn_requested.emit(lender_id, item_id)


func _emit_redeem_pawn_requested(lender_id: String, debt_id: String) -> void:
	redeem_pawn_requested.emit(lender_id, debt_id)


func _emit_place_container_requested(item_id: String) -> void:
	place_container_requested.emit(item_id)


func _emit_store_item_requested(container_id: String, item_id: String) -> void:
	store_item_requested.emit(container_id, item_id)


func _emit_take_item_requested(container_id: String, item_id: String) -> void:
	take_item_requested.emit(container_id, item_id)


func _emit_transfer_item_requested(from_container_id: String, to_container_id: String, item_id: String) -> void:
	transfer_item_requested.emit(from_container_id, to_container_id, item_id)


func _item_location_label(item: Dictionary) -> String:
	var source := str(item.get("storage_source", "carried"))
	match source:
		"pawn_ticket":
			return "Pawn ticket"
		"loadout":
			return "Packed loadout"
		"container":
			var container_name := str(item.get("container_display_name", "")).strip_edges()
			return "Stored in %s" % (container_name if not container_name.is_empty() else "home storage")
		_:
			return "Carried inventory"


func _action_summary_for_item(item: Dictionary) -> String:
	var source := str(item.get("storage_source", "carried"))
	if _mode() == "home_container":
		if source == "container":
			return "Stored item: take it with you or move it to another container."
		if source == "loadout":
			return "Packed by your meta-home loadout; visible here but read-only."
		return "Carried item: use it now or store it in a visible container."
	if _mode() == "place_container":
		return "Container item: place it at home to create storage."
	if _mode() == "pawn_counter":
		return "Counter item: review value, due time, and pawn actions."
	if bool(item.get("active_item", false)):
		return "Active-capable item."
	return "Inventory item."


func _transfer_help_for_item(item: Dictionary) -> String:
	var source := str(item.get("storage_source", "carried"))
	if source == "container":
		return "Choose carried inventory, or send it straight to another home container."
	if source == "loadout":
		return "Meta-home loadout items are shown for clarity but cannot be rearranged during this run."
	return "Choose exactly which home container receives this carried item."


func _destination_button_label(prefix: String, destination: Dictionary) -> String:
	var destination_name := str(destination.get("display_name", "Storage"))
	var capacity := int(destination.get("capacity", 0))
	if capacity > 0:
		return "%s %s  (%d/%d)" % [prefix, destination_name, int(destination.get("used", 0)), capacity]
	return "%s %s" % [prefix, destination_name]


func _add_storage_destination_buttons(item: Dictionary, from_container_id: String = "") -> void:
	var destinations := JsonCoerceScript._copy_array(item.get("storage_destinations", []))
	if destinations.is_empty():
		if from_container_id.is_empty():
			var fallback_container_id := str(_model.get("container_id", ""))
			if not fallback_container_id.is_empty():
				FoundationWidgets.add_card_button(_detail_box, "Move to Storage", Callable(self, "_emit_store_item_requested").bind(fallback_container_id, str(item.get("id", ""))), false, true)
		else:
			FoundationWidgets.add_detail_row(_detail_box, "Move", "No other home containers are available.", true)
		return
	var item_id := str(item.get("id", ""))
	var added := 0
	for destination_value in destinations:
		if typeof(destination_value) != TYPE_DICTIONARY:
			continue
		var destination: Dictionary = destination_value
		var destination_id := str(destination.get("container_id", ""))
		if destination_id.is_empty():
			continue
		var destination_name := str(destination.get("display_name", "Storage"))
		if bool(destination.get("read_only", false)):
			FoundationWidgets.add_detail_row(_detail_box, destination_name, "Read-only.", true)
			continue
		if bool(destination.get("full", false)):
			FoundationWidgets.add_detail_row(_detail_box, destination_name, "Full.", true)
			continue
		if from_container_id.is_empty():
			FoundationWidgets.add_card_button(_detail_box, _destination_button_label("Store in", destination), Callable(self, "_emit_store_item_requested").bind(destination_id, item_id), false, true)
		else:
			FoundationWidgets.add_card_button(_detail_box, _destination_button_label("Move to", destination), Callable(self, "_emit_transfer_item_requested").bind(from_container_id, destination_id, item_id), false, true)
		added += 1
	if added == 0 and from_container_id.is_empty():
		FoundationWidgets.add_detail_row(_detail_box, "Store", "No open container space.", true)
	elif added == 0:
		FoundationWidgets.add_detail_row(_detail_box, "Move", "No open destination container.", true)


func _texture_for_item(item: Dictionary) -> Texture2D:
	if not _texture_provider.is_valid():
		return null
	return _texture_provider.call(ItemIconArt.path(str(item.get("asset_path", "")), str(item.get("id", "")))) as Texture2D


func _selection_key_for_item(item_id: String, source: String) -> String:
	for container_value in _model.get("containers", []):
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		for slot_value in (container_value as Dictionary).get("slots", []):
			if typeof(slot_value) != TYPE_DICTIONARY:
				continue
			var slot: Dictionary = slot_value
			var item: Dictionary = slot.get("item", {}) if typeof(slot.get("item", {})) == TYPE_DICTIONARY else {}
			if str(item.get("id", "")) == item_id and str(item.get("storage_source", "carried")) == source:
				return str(slot.get("selection_key", ""))
	return "run:%s:%s" % [source, item_id]


func _selected_item(items: Array) -> Dictionary:
	if not _selected_item_selection_key.is_empty():
		for item_value in items:
			var keyed_item: Dictionary = item_value
			if str(keyed_item.get("selection_key", "")) == _selected_item_selection_key:
				return keyed_item.duplicate(true)
	for item_value in items:
		var item: Dictionary = item_value
		if str(item.get("id", "")) == _selected_item_id and str(item.get("storage_source", "carried")) == _selected_item_source:
			return item.duplicate(true)
	return {}


func _item_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item_value in value:
		if typeof(item_value) == TYPE_DICTIONARY:
			result.append((item_value as Dictionary).duplicate(true))
	return result


func _mode() -> String:
	return str(_model.get("mode", "inspect"))
