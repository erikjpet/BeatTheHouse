class_name WorldMapOverlayController
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

signal node_pressed(node_id: String)

const WORLD_MAP_NODE_BUTTON_POOL_SIZE := 24
const WORLD_MAP_DETAIL_BADGE_CELL_POOL_SIZE := 6
const WORLD_MAP_POPUP_ICON_GAP := 12.0
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const AttributeBadgesScript := preload("res://scripts/core/attribute_badges.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")

var overlay: Control
var holder: Control
var nodes_layer: Control
var title_label: Label
var detail_popup: PanelContainer
var badge_slot: VBoxContainer
var confirm_button: Button
var close_button: Button
var badge_row: HFlowContainer
var badge_cells: Array = []
var button_ids: Array = []
var node_button_pool: Array[Button] = []
var button_layout_size := Vector2(-1.0, -1.0)
var detail_badges_key := "__unset__"
var detail_badges_snapshot: Array = []
var reserved_overlay_global_rect := Rect2()
var selected_node_id: String = ""
var selected_travel_target_id: String = ""
var selected_travel_label: String = ""
var snapshot_cache_key: String = ""
var canvas_snapshot_key: String = ""
var canvas_content_key: String = ""
var small_screen_mode := false
var node_activation_serial := 0
var pressed_node_id: String = ""
var pressed_node_activation_serial := 0
var confirm_button_press_active := false
var navigation_touches := {}
var navigation_pinched := false
var navigation_pin_id := ""


func clear_selection(keep_canvas_content := false) -> void:
	_clear_pressed_node()
	confirm_button_press_active = false
	selected_node_id = ""
	selected_travel_target_id = ""
	selected_travel_label = ""
	if not keep_canvas_content:
		snapshot_cache_key = ""
		canvas_snapshot_key = ""
		canvas_content_key = ""
	detail_badges_key = "__unset__"


func configure_nodes(overlay_node: Control, holder_node: Control, nodes_layer_node: Control, title_node: Label, detail_popup_node: PanelContainer, badge_slot_node: VBoxContainer, confirm_node: Button, close_node: Button = null) -> void:
	_clear_pressed_node()
	overlay = overlay_node
	holder = holder_node
	if nodes_layer != nodes_layer_node:
		if is_instance_valid(nodes_layer):
			nodes_layer.child_order_changed.disconnect(reset_button_layout)
		if nodes_layer_node != null:
			nodes_layer_node.child_order_changed.connect(reset_button_layout)
		reset_button_layout()
		node_button_pool.clear()
	nodes_layer = nodes_layer_node
	title_label = title_node
	detail_popup = detail_popup_node
	badge_slot = badge_slot_node
	confirm_button = confirm_node
	close_button = close_node
	if confirm_button != null:
		var down_callback := Callable(self, "_on_confirm_button_down")
		var up_callback := Callable(self, "_on_confirm_button_up")
		if not confirm_button.button_down.is_connected(down_callback):
			confirm_button.button_down.connect(down_callback)
		if not confirm_button.button_up.is_connected(up_callback):
			confirm_button.button_up.connect(up_callback)
	if holder != null:
		holder.mouse_default_cursor_shape = Control.CURSOR_ARROW
		holder.tooltip_text = "Scroll to zoom. Drag to move. Click empty space to reset."
	_apply_small_screen_button_sizes()
	_refresh_spatial_focus_neighbors()


func set_small_screen_mode(enabled: bool) -> void:
	if small_screen_mode == enabled:
		return
	small_screen_mode = enabled
	_apply_small_screen_button_sizes()
	reset_button_layout()


func reset_button_layout() -> void:
	button_layout_size = Vector2(-1.0, -1.0)


func apply_title(text: String) -> void:
	if title_label != null:
		title_label.text = text


func sync_canvas_snapshot(snapshot: Dictionary, snapshot_key: String) -> void:
	var content_key := snapshot_key
	snapshot_cache_key = content_key
	snapshot_key += "|selection:%s" % str(snapshot.get("selected_node_id", ""))
	if snapshot.has("city_seed"):
		snapshot_key += "|clock:%d|motion:%s" % [snapshot.clock_minute_of_day, snapshot.reduce_motion]
	if nodes_layer != null and nodes_layer.has_method("set_map_snapshot") and canvas_snapshot_key != snapshot_key:
		if (not snapshot.has("city_seed") or content_key != canvas_content_key
				or not nodes_layer.has_method("update_city_selection") or not nodes_layer.update_city_selection(snapshot)):
			nodes_layer.call("set_map_snapshot", snapshot)
		canvas_content_key = content_key
		canvas_snapshot_key = snapshot_key


func sync_node_buttons(snapshot: Dictionary, positions_only := false) -> bool:
	if nodes_layer == null:
		return false
	var layer_size := _layer_size()
	# Camera updates use the last full snapshot. A resize or a change to
	# the layer's children invalidates the binding even during a pan.
	if positions_only and layer_size == button_layout_size:
		return _position_node_buttons(snapshot, false)
	var node_ids := node_ids(snapshot)
	if node_ids != button_ids or layer_size != button_layout_size:
		_ensure_node_button_pool(node_ids.size())
		clear_node_buttons()
		_position_node_buttons(snapshot, true, true)
		button_ids = node_ids.duplicate()
		button_layout_size = layer_size
		return true
	return _position_node_buttons(snapshot, true)


func clear_node_buttons() -> void:
	if nodes_layer == null:
		return
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button == null:
			continue
		button.visible = false
		button.disabled = true
		button.tooltip_text = ""
		button.text = ""
		button.accessibility_name = ""
		button.set_meta("node_id", "")
		button.name = "WorldMapNodePool_%02d" % index
	button_ids = []
	button_layout_size = Vector2(-1.0, -1.0)


func node_ids(snapshot: Dictionary) -> Array:
	var ids: Array = []
	var nodes: Variant = snapshot.get("nodes", [])
	for node_value in (nodes as Array if nodes is Array else []):
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		var node_id := str(node.get("id", ""))
		if not node_id.is_empty():
			ids.append(node_id)
	return ids


func global_rect_for_node(node_id: String) -> Rect2:
	var clean_id := node_id.strip_edges()
	if clean_id.is_empty() or nodes_layer == null:
		return Rect2()
	if clean_id == selected_node_id and confirm_button != null and confirm_button.is_visible_in_tree() and not confirm_button.disabled:
		var confirm_rect := confirm_button.get_global_rect()
		if confirm_rect.has_area():
			return confirm_rect
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button == null or not button.is_visible_in_tree():
			continue
		if str(button.get_meta("node_id", "")).strip_edges() == clean_id:
			return button.get_global_rect()
	return Rect2()


func position_detail_popup(snapshot: Dictionary) -> void:
	if detail_popup == null or holder == null:
		return
	if confirm_button_press_active:
		return
	var node_id := selected_node_id.strip_edges()
	if node_id.is_empty() or not node_ids(snapshot).has(node_id):
		detail_popup.visible = false
		return
	var holder_size := holder.size
	if holder_size.x <= 0.0 or holder_size.y <= 0.0:
		holder_size = Vector2(800, 430)
	var popup_size: Vector2 = detail_popup.fit_to_map(holder_size)
	var center := holder_size * 0.5
	var margin := float(VisualStyleScript.SPACE_5)
	var bounds := Rect2(Vector2.ONE * margin, holder_size - Vector2.ONE * margin * 2)
	var limit := (bounds.end - popup_size).max(bounds.position)
	var preferred := Vector2.ZERO
	var reserved_rect := _reserved_overlay_holder_rect()
	var venue_callout: bool = nodes_layer.has_method("has_venue_callout") and nodes_layer.has_venue_callout()
	if venue_callout:
		nodes_layer.set_callout_height(popup_size.y)
	if nodes_layer.has_method("local_position_for_node") and nodes_layer.node_is_in_view(node_id):
		center = nodes_layer.local_position_for_node(node_id)
	elif venue_callout:
		detail_popup.hide()
		return
	# All candidates share the same origin marker and YOU tag for this camera pose.
	var check_route := nodes_layer.has_method("route_overlaps_card")
	var origin_rect: Rect2 = nodes_layer.route_origin_rect() if check_route else Rect2()
	if venue_callout:
		preferred = center - Vector2(popup_size.x * 0.5, popup_size.y + 33.0)
		var above := preferred.clamp(bounds.position, limit)
		var shift := popup_size.x * 0.5 - 16.0
		for offset: Vector2 in [Vector2.ZERO, Vector2(-shift,0), Vector2(shift,0), Vector2(0,bounds.position.y-above.y)]:
			var option := Rect2((above + offset).clamp(bounds.position, limit), popup_size)
			if option.end.y > center.y - 22.0 or option.intersects(reserved_rect) or nodes_layer.route_overlaps_card(option, origin_rect):
				continue
			detail_popup.position = option.position.round()
			detail_popup.point_to(center.x - detail_popup.position.x)
			detail_popup.show()
			return
	detail_popup.point_to(-1.0)
	var icon_rect := _node_visual_holder_rect(node_id)
	if not icon_rect.has_area():
		icon_rect = Rect2(center - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
	var icon_keepout := icon_rect.grow(WORLD_MAP_POPUP_ICON_GAP)
	var icon_center := icon_rect.get_center()
	var right := Vector2(icon_keepout.end.x, icon_center.y - popup_size.y * 0.5)
	if not venue_callout:
		preferred = right
	var candidates: Array[Vector2] = [
		preferred,
		right,
		Vector2(icon_keepout.position.x - popup_size.x, icon_center.y - popup_size.y * 0.5),
		Vector2(icon_center.x - popup_size.x * 0.5, icon_keepout.end.y),
		Vector2(icon_center.x - popup_size.x * 0.5, icon_keepout.position.y - popup_size.y),
	]
	if venue_callout:
		# A route can cross every pin-adjacent slot. Include the clear space
		# along the map edges before allowing the popup to cover a street.
		for x: float in [bounds.position.x, icon_keepout.position.x - popup_size.x - 12.0,
				icon_keepout.end.x + 12.0, bounds.end.x - popup_size.x]:
			for y: float in [bounds.position.y, (holder_size.y - popup_size.y) * 0.5, bounds.end.y - popup_size.y]:
				candidates.append(Vector2(x, y))
	var best_rect := Rect2(preferred.clamp(bounds.position, limit), popup_size)
	var best_score := INF
	var has_reserved := reserved_rect.has_area()
	for candidate_index in range(candidates.size()):
		var candidate := candidates[candidate_index]
		var clamped := Rect2(candidate.clamp(bounds.position, limit), popup_size)
		var movement_cost := clamped.position.distance_squared_to(preferred) * 0.01
		# All penalties are nonnegative. Distant candidates may already lose.
		if movement_cost + float(candidate_index) >= best_score:
			continue
		var icon := clamped.intersection(icon_keepout).size
		var reserved := clamped.intersection(reserved_rect).size if has_reserved else Vector2.ZERO
		var score := icon.x * icon.y * 1000000000.0 + reserved.x * reserved.y * 1000000.0 + movement_cost + float(candidate_index)
		if score >= best_score:
			continue
		if check_route and nodes_layer.route_overlaps_card(clamped, origin_rect):
			score += 1.0e15
		if score < best_score:
			best_score = score
			best_rect = clamped
	detail_popup.position = Vector2(roundf(best_rect.position.x), roundf(best_rect.position.y))
	detail_popup.show()


func _node_button_holder_rect(node_id: String) -> Rect2:
	if nodes_layer == null:
		return Rect2()
	var clean_id := node_id.strip_edges()
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button == null or not button.visible:
			continue
		if str(button.get_meta("node_id", "")).strip_edges() == clean_id:
			return Rect2(nodes_layer.position + button.position, button.size)
	return Rect2()


func _node_visual_holder_rect(node_id: String) -> Rect2:
	var result := _node_button_holder_rect(node_id)
	if nodes_layer == null or holder == null or not nodes_layer.has_method("local_visual_rect_for_node"):
		return result
	var local_rect: Rect2 = nodes_layer.call("local_visual_rect_for_node", node_id) as Rect2
	if not local_rect.has_area():
		return result
	var to_global := nodes_layer.get_global_transform()
	var to_holder := holder.get_global_transform().affine_inverse()
	var corners := [
		local_rect.position,
		Vector2(local_rect.end.x, local_rect.position.y),
		local_rect.end,
		Vector2(local_rect.position.x, local_rect.end.y),
	]
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for corner_value in corners:
		var holder_point := to_holder * (to_global * (corner_value as Vector2))
		minimum.x = minf(minimum.x, holder_point.x)
		minimum.y = minf(minimum.y, holder_point.y)
		maximum.x = maxf(maximum.x, holder_point.x)
		maximum.y = maxf(maximum.y, holder_point.y)
	var visual_rect := Rect2(minimum, maximum - minimum)
	return result.merge(visual_rect) if result.has_area() else visual_rect


func set_reserved_overlay_global_rect(rect: Rect2) -> void:
	reserved_overlay_global_rect = rect


func _reserved_overlay_holder_rect() -> Rect2:
	if holder == null or not reserved_overlay_global_rect.has_area() or not holder.get_global_rect().intersects(reserved_overlay_global_rect):
		return Rect2()
	var intersection := holder.get_global_rect().intersection(reserved_overlay_global_rect)
	var inverse := holder.get_global_transform().affine_inverse()
	var top_left := inverse * intersection.position
	var top_right := inverse * Vector2(intersection.end.x, intersection.position.y)
	var bottom_left := inverse * Vector2(intersection.position.x, intersection.end.y)
	var bottom_right := inverse * intersection.end
	var minimum := Vector2(minf(minf(top_left.x, top_right.x), minf(bottom_left.x, bottom_right.x)), minf(minf(top_left.y, top_right.y), minf(bottom_left.y, bottom_right.y)))
	var maximum := Vector2(maxf(maxf(top_left.x, top_right.x), maxf(bottom_left.x, bottom_right.x)), maxf(maxf(top_left.y, top_right.y), maxf(bottom_left.y, bottom_right.y)))
	return Rect2(minimum, maximum - minimum)


func set_detail_badges(badges_value: Variant) -> void:
	if badge_slot == null:
		return
	var badges := JsonCoerceScript._copy_array(badges_value)
	detail_badges_snapshot = badges.duplicate(true)
	var should_show := not badges.is_empty()
	var badges_key := JSON.stringify(badges)
	if badges_key == detail_badges_key and badge_slot.visible == should_show:
		if not should_show or badge_slot.get_child_count() > 0:
			return
	detail_badges_key = badges_key
	badge_slot.visible = should_show
	if badges.is_empty():
		_update_detail_badge_cells([])
		return
	_ensure_detail_badge_pool()
	_update_detail_badge_cells(badges)


func detail_badge_prewarm_sample() -> Array:
	return AttributeBadgesScript.for_world_map_detail("casino", {
		"risk_decay": 35,
		"risk_event": {
			"chance_percent": 75,
			"suspicion_delta": 2,
		},
	})


func detail_badges() -> Array:
	return detail_badges_snapshot.duplicate(true)


func handle_holder_gui_input(event: InputEvent) -> bool:
	# Both directions of mouse/touch emulation are enabled for the game.
	# Only the physical stream owns a city gesture, including its final release.
	if event.device == InputEvent.DEVICE_ID_EMULATION and _uses_city_navigation():
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN].has(mouse_event.button_index):
			var zoom_step := 1 if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if nodes_layer != null and nodes_layer.has_method("zoom_map"):
				return bool(nodes_layer.call("zoom_map", zoom_step, mouse_event.position))
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if not navigation_touches.is_empty():
				return true
			if mouse_event.pressed:
				return _begin_map_gesture(mouse_event.position)
			elif _navigation_drag_in_progress():
				_end_map_gesture(mouse_event.position)
				return true
			elif not pressed_node_id.is_empty():
				call_deferred("_finish_pressed_node")
				return true
	if event is InputEventMouseMotion and _navigation_drag_in_progress():
		if navigation_touches.is_empty():
			if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				_move_map_gesture(event.position)
			else:
				_end_map_gesture(event.position, true)
		return true
	if event is InputEventScreenTouch:
		if event.pressed:
			if not navigation_touches.is_empty():
				if navigation_touches.size() == 1 and _uses_city_navigation() and not navigation_touches.has(event.index):
					_end_map_gesture(event.position, true)
					navigation_pinched = true
					navigation_touches[event.index] = event.position
				return true
			if _navigation_drag_in_progress():
				return true
			if _begin_map_gesture(event.position):
				navigation_touches[event.index] = event.position
				return true
		elif navigation_touches.has(event.index):
			navigation_touches.erase(event.index)
			if navigation_touches.is_empty():
				_end_map_gesture(event.position, event.canceled or navigation_pinched)
				navigation_pinched = false
			else:
				# Continue as a fresh one-finger pan. Neither release can tap a pin.
				nodes_layer.finish_pinch()
				nodes_layer.begin_navigation_drag(navigation_touches.values()[0])
			return true
		elif not pressed_node_id.is_empty():
			call_deferred("_finish_pressed_node")
			return true
	if event is InputEventScreenDrag and navigation_touches.has(event.index):
		var previous: Vector2 = navigation_touches[event.index]
		navigation_touches[event.index] = event.position
		if navigation_touches.size() == 2:
			var keys := navigation_touches.keys()
			var other: Vector2 = navigation_touches[keys[1] if keys[0] == event.index else keys[0]]
			nodes_layer.pinch_map(previous, event.position, other)
		else:
			_move_map_gesture(event.position)
		return true
	if event is InputEventMagnifyGesture and navigation_touches.is_empty() and nodes_layer != null and nodes_layer.has_method("zoom_city"):
		return nodes_layer.zoom_city(1.0 / event.factor, event.position) if event.factor > 0.0 else false
	return false


func _begin_map_gesture(at: Vector2) -> bool:
	if _detail_popup_contains_local_position(at) or nodes_layer == null or not nodes_layer.has_method("begin_navigation_drag"):
		return false
	if _navigation_drag_in_progress():
		return true
	var pin := _node_id_at_holder_position(at)
	if not pin.is_empty() and not _uses_city_navigation():
		return false
	navigation_pin_id = pin
	nodes_layer.begin_navigation_drag(at)
	return true


func _move_map_gesture(to: Vector2) -> void:
	if not nodes_layer.update_navigation_drag(to):
		return
	if holder != null:
		holder.mouse_default_cursor_shape = Control.CURSOR_DRAG
	if not selected_node_id.is_empty() and not _uses_city_navigation():
		clear_selection()


func _end_map_gesture(at: Vector2, canceled := false) -> void:
	var pin := navigation_pin_id
	navigation_pin_id = ""
	if not canceled:
		_move_map_gesture(at)
	var dragged := bool(nodes_layer.end_navigation_drag())
	if holder != null:
		holder.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if dragged or canceled:
		return
	if _uses_city_navigation():
		if not pin.is_empty():
			_emit_node_pressed(pin)
			return
		var route: String = nodes_layer.route_at(at)
		if not route.is_empty():
			_emit_node_pressed(route)
			return
		if not selected_node_id.is_empty():
			clear_selection(true)
		return
	clear_selection()
	_reset_to_authored_map_view()


func cancel_navigation_gesture() -> void:
	if _navigation_drag_in_progress():
		_end_map_gesture(Vector2.ZERO, true)
	if navigation_touches.size() == 2:
		nodes_layer.finish_pinch()
	if nodes_layer != null and nodes_layer.has_method("finish_orbit"):
		nodes_layer.finish_orbit()
	navigation_touches.clear()
	navigation_pinched = false
	navigation_pin_id = ""


func _uses_city_navigation() -> bool:
	return nodes_layer != null and nodes_layer.has_method("preserves_route_on_pan") and nodes_layer.preserves_route_on_pan()


func _navigation_drag_in_progress() -> bool:
	return nodes_layer != null and nodes_layer.has_method("navigation_drag_in_progress") and bool(nodes_layer.call("navigation_drag_in_progress"))


func _reset_to_authored_map_view() -> void:
	if nodes_layer != null and nodes_layer.has_method("reset_navigation_view"):
		nodes_layer.call("reset_navigation_view")
	reset_button_layout()


func select_run_node(node_id: String, current_node_id: String, visible_node_ids: Array, choice: Dictionary) -> Dictionary:
	var clean_id := node_id.strip_edges()
	if clean_id.is_empty():
		return _result(false, "", true)
	if not visible_node_ids.has(clean_id):
		return _result(false, "That stop is not on your map from here.", true)
	selected_node_id = clean_id
	if clean_id == current_node_id:
		selected_travel_target_id = ""
		selected_travel_label = ""
		return _result(true, "You are here.", true)
	if choice.is_empty():
		selected_travel_target_id = ""
		selected_travel_label = ""
		return _result(true, "That stop is not available from here right now.", true)
	var enabled := bool(choice.get("enabled", true))
	selected_travel_target_id = clean_id if enabled else ""
	selected_travel_label = str(choice.get("label", clean_id)) if enabled else ""
	var message := "Route marked: %s." % str(choice.get("label", clean_id))
	if not enabled:
		message = str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop."))
	return _result(enabled, message, true)


func select_meta_node(node_id: String, location_id: String, node_ids: Array, choice: Dictionary) -> Dictionary:
	if not node_ids.has(node_id):
		return _result(false, "That meta stop is not available.", true)
	selected_node_id = node_id
	if node_id == location_id:
		selected_travel_target_id = ""
		selected_travel_label = ""
		return _result(true, "You are here.", true)
	selected_travel_target_id = node_id
	selected_travel_label = str(choice.get("label", node_id))
	return _result(true, "Route marked: %s." % selected_travel_label, true)


func confirm_run_selection(choice: Dictionary) -> Dictionary:
	var confirmed_target_id := selected_node_id
	if confirmed_target_id.is_empty() and not selected_travel_target_id.is_empty():
		confirmed_target_id = selected_travel_target_id
	if confirmed_target_id.is_empty():
		return _confirm_result("message", "", "", {}, "Select a map stop first.", true)
	if choice.is_empty():
		return _confirm_result("message", confirmed_target_id, "", {}, "That stop is not available from here right now.", true)
	if not bool(choice.get("enabled", true)):
		return _confirm_result("message", confirmed_target_id, "", {}, str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")), true)
	selected_travel_target_id = str(choice.get("id", ""))
	selected_travel_label = str(choice.get("label", selected_travel_target_id))
	return _confirm_result("travel", selected_travel_target_id, selected_travel_label, choice, "", false)


func confirm_meta_selection(location_id: String, choice: Dictionary) -> Dictionary:
	if selected_node_id == location_id:
		return _confirm_result("message", selected_node_id, "", {}, "You are here.", true)
	if choice.is_empty():
		return _confirm_result("message", selected_node_id, "", {}, "That meta stop is not available.", true)
	return _confirm_result("meta_travel", str(choice.get("id", "home")), str(choice.get("label", choice.get("id", ""))), choice, "", false)


func sync_from_host(node_id: String, target_id: String, target_label: String, cache_key: String, canvas_key: String) -> void:
	selected_node_id = node_id
	selected_travel_target_id = target_id
	selected_travel_label = target_label
	snapshot_cache_key = cache_key
	canvas_snapshot_key = canvas_key


func export_state() -> Dictionary:
	return {
		"selected_node_id": selected_node_id,
		"selected_travel_target_id": selected_travel_target_id,
		"selected_travel_label": selected_travel_label,
		"snapshot_cache_key": snapshot_cache_key,
		"canvas_snapshot_key": canvas_snapshot_key,
		"small_screen_mode": small_screen_mode,
		"node_touch_target_size": SmallScreenPolicyScript.map_node_size(small_screen_mode),
	}


func _layer_size() -> Vector2:
	if nodes_layer == null:
		return Vector2(540, 390)
	var layer_size := nodes_layer.size
	if layer_size.x <= 0.0 or layer_size.y <= 0.0:
		return Vector2(540, 390)
	return layer_size


func _position_node_buttons(snapshot: Dictionary, refresh_labels: bool, bind_nodes := false) -> bool:
	# The city surface owns pointer gestures even over a pin. Buttons retain
	# their keyboard focus and activation.
	var pointer_filter := Control.MOUSE_FILTER_IGNORE if _uses_city_navigation() else Control.MOUSE_FILTER_PASS
	var use_positions := nodes_layer.size.x > 0.0 and nodes_layer.size.y > 0.0 and nodes_layer.has_method("position_node_button")
	var check_view := not use_positions and nodes_layer.has_method("node_is_in_view")
	var focus_changed := false
	var index := 0
	var nodes: Variant = snapshot.get("nodes", [])
	for node_value in (nodes as Array if nodes is Array else []):
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		var node_id := str(node.get("id", ""))
		if node_id.is_empty():
			continue
		if index >= node_button_pool.size():
			break
		var button := _pool_button(index)
		if button == null:
			continue
		if bind_nodes:
			var target_size := SmallScreenPolicyScript.map_node_size(small_screen_mode)
			button.custom_minimum_size = target_size
			button.size = target_size
		if bind_nodes or button.mouse_filter != pointer_filter:
			button.mouse_filter = pointer_filter
		var in_view: bool
		if use_positions:
			in_view = nodes_layer.position_node_button(node_id, button)
		else:
			button.position = _fallback_node_position(node) - button.size * 0.5
			in_view = not check_view or bool(nodes_layer.node_is_in_view(node_id))
		if bind_nodes or button.visible != in_view or button.disabled == in_view:
			focus_changed = true
			button.visible = in_view
			button.disabled = not in_view
		if refresh_labels:
			var label := _node_label(node, node_id)
			button.tooltip_text = label if not snapshot.has("city_seed") else ""
			if bind_nodes:
				button.text = ""
			button.accessibility_name = label
		if bind_nodes:
			button.set_meta("node_id", node_id)
			button.name = "WorldMapNode_%s" % node_id
		index += 1
	return focus_changed


func _fallback_node_position(node: Dictionary) -> Vector2:
	var layer_size := _layer_size()
	var inset := Vector2(32.0, 28.0)
	var drawable := Vector2(maxf(1.0, layer_size.x - inset.x * 2.0), maxf(1.0, layer_size.y - inset.y * 2.0))
	var position: Dictionary = node.get("position", {}) if typeof(node.get("position", {})) == TYPE_DICTIONARY else {}
	return inset + Vector2(clampf(float(position.get("x", 0.5)), 0.0, 1.0), clampf(float(position.get("y", 0.5)), 0.0, 1.0)) * drawable


func _node_label(node: Dictionary, node_id: String) -> String:
	return str(node.get("label", node.get("display_name", node_id.replace("_", " ").capitalize()))).strip_edges()


func _ensure_detail_badge_pool() -> void:
	if badge_slot == null:
		return
	if badge_row == null:
		badge_row = HFlowContainer.new()
		badge_row.add_theme_constant_override("h_separation", 4)
		badge_row.add_theme_constant_override("v_separation", 4)
		badge_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge_slot.add_child(badge_row)
	while badge_cells.size() < WORLD_MAP_DETAIL_BADGE_CELL_POOL_SIZE:
		var cell := PanelContainer.new()
		cell.visible = false
		cell.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.mouse_default_cursor_shape = Control.CURSOR_ARROW
		cell.custom_minimum_size = Vector2(24.0, 22.0)
		cell.add_theme_stylebox_override("panel", AttributeBadgeRowScript.cell_style(VisualStyleScript.CYAN_2))
		var cell_box := HBoxContainer.new()
		cell_box.add_theme_constant_override("separation", 3)
		cell.add_child(cell_box)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(16, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell_box.add_child(icon)
		var label := Label.new()
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.add_theme_font_size_override("font_size", 10)
		label.custom_minimum_size = Vector2(112.0, 0.0)
		label.visible = false
		cell_box.add_child(label)
		cell.mouse_entered.connect(func() -> void:
			cell.custom_minimum_size = Vector2(142.0, 22.0)
			label.visible = not label.text.strip_edges().is_empty()
		)
		cell.mouse_exited.connect(func() -> void:
			label.visible = false
			cell.custom_minimum_size = Vector2(24.0, 22.0)
		)
		badge_row.add_child(cell)
		badge_cells.append({
			"cell": cell,
			"icon": icon,
			"label": label,
		})


func _update_detail_badge_cells(badges: Array) -> void:
	var max_count := badge_cells.size()
	for index in range(max_count):
		var cell_data: Dictionary = badge_cells[index]
		var cell := cell_data.get("cell", null) as PanelContainer
		var icon := cell_data.get("icon", null) as TextureRect
		var label := cell_data.get("label", null) as Label
		if cell == null or icon == null or label == null:
			continue
		if index >= badges.size() or typeof(badges[index]) != TYPE_DICTIONARY:
			cell.visible = false
			icon.texture = null
			label.text = ""
			label.visible = false
			continue
		var badge: Dictionary = badges[index]
		var glyph_id := str(badge.get("glyph_id", "")).strip_edges()
		if glyph_id.is_empty():
			cell.visible = false
			icon.texture = null
			label.text = ""
			label.visible = false
			continue
		var accent := VisualStyleScript.color(AttributeBadgesScript.palette_token_for_badge(badge), VisualStyleScript.CYAN_2)
		var detail_text := AttributeBadgeRowScript.tooltip_text(badge)
		cell.visible = true
		cell.tooltip_text = detail_text
		cell.custom_minimum_size = Vector2(24.0, 22.0)
		cell.add_theme_stylebox_override("panel", AttributeBadgeRowScript.cell_style(accent))
		icon.texture = AttributeBadgeRowScript.texture_for_badge(badge, 16, false)
		label.text = detail_text
		label.visible = false
		label.add_theme_color_override("font_color", VisualStyleScript.accessible_color(accent))


func _hit_button(callback: Callable) -> Button:
	var button := Button.new()
	button.text = ""
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", 8)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.pressed.connect(callback)
	return button


func _apply_small_screen_button_sizes() -> void:
	var target_size := SmallScreenPolicyScript.map_node_size(small_screen_mode)
	if nodes_layer != null:
		for index in range(node_button_pool.size()):
			var button := _pool_button(index)
			if button == null:
				continue
			button.custom_minimum_size = target_size
			button.size = target_size
	if confirm_button != null:
		confirm_button.custom_minimum_size.y = SmallScreenPolicyScript.control_height(40.0, small_screen_mode)


func _ensure_node_button_pool(node_count: int) -> void:
	if nodes_layer == null:
		return
	# Keep buttons for reuse as the player discovers more destinations.
	var needed := mini(node_count, WORLD_MAP_NODE_BUTTON_POOL_SIZE)
	if needed > node_button_pool.size():
		node_button_pool.resize(needed)
	for index in range(node_button_pool.size()):
		if _pool_button(index) != null:
			continue
		var button := _hit_button(Callable(self, "_on_pool_button_pressed").bind(index))
		button.name = "WorldMapNodePool_%02d" % index
		var target_size := SmallScreenPolicyScript.map_node_size(small_screen_mode)
		button.custom_minimum_size = target_size
		button.size = target_size
		button.visible = false
		button.disabled = true
		button.set_meta("pool_index", index)
		button.set_meta("node_id", "")
		button.button_down.connect(Callable(self, "_on_pool_button_down").bind(index))
		button.button_up.connect(Callable(self, "_on_pool_button_up").bind(index))
		nodes_layer.add_child(button)
		node_button_pool[index] = button


func focus_first_available(fallback: Control = null) -> bool:
	var preferred: Button = null
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button == null or not button.is_visible_in_tree() or button.disabled:
			continue
		if preferred == null:
			preferred = button
		if str(button.get_meta("node_id", "")) == selected_node_id:
			preferred = button
			break
	if preferred != null:
		preferred.grab_focus()
		return true
	if fallback != null and fallback.is_visible_in_tree() and fallback.focus_mode != Control.FOCUS_NONE:
		fallback.grab_focus()
		return true
	return false


func focus_controls() -> Array[Control]:
	var controls: Array[Control] = []
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button != null and button.is_visible_in_tree() and not button.disabled:
			controls.append(button)
	if confirm_button != null and confirm_button.is_visible_in_tree() and not confirm_button.disabled:
		controls.append(confirm_button)
	if close_button != null and close_button.is_visible_in_tree() and not close_button.disabled:
		controls.append(close_button)
	return controls


func refresh_focus_neighbors() -> void:
	_refresh_spatial_focus_neighbors()


func _refresh_spatial_focus_neighbors() -> void:
	var buttons: Array[Button] = []
	for index in range(node_button_pool.size()):
		var button := _pool_button(index)
		if button != null and button.visible and not button.disabled:
			buttons.append(button)
	for button in buttons:
		_set_spatial_focus_neighbors(button, buttons)
	var ring := focus_controls()
	for index in range(ring.size()):
		var control := ring[index]
		var next: Control = ring[posmod(index + 1, ring.size())]
		var previous: Control = ring[posmod(index - 1, ring.size())]
		control.focus_next = control.get_path_to(next)
		control.focus_previous = control.get_path_to(previous)


func _set_spatial_focus_neighbors(source: Button, candidates: Array[Button]) -> void:
	var source_center := source.position + source.size * 0.5
	var scores := Vector4(INF, INF, INF, INF)
	var left: Button
	var right: Button
	var above: Button
	var below: Button
	for candidate in candidates:
		var delta := candidate.position + candidate.size * 0.5 - source_center
		var distance := delta.abs()
		var horizontal := distance.x + distance.y * 2.0
		var vertical := distance.y + distance.x * 2.0
		if delta.x < -0.5 and horizontal < scores.x:
			left = candidate
			scores.x = horizontal
		elif delta.x > 0.5 and horizontal < scores.y:
			right = candidate
			scores.y = horizontal
		if delta.y < -0.5 and vertical < scores.z:
			above = candidate
			scores.z = vertical
		elif delta.y > 0.5 and vertical < scores.w:
			below = candidate
			scores.w = vertical
	source.focus_neighbor_left = source.get_path_to(left) if left != null else NodePath()
	source.focus_neighbor_right = source.get_path_to(right) if right != null else NodePath()
	source.focus_neighbor_top = source.get_path_to(above) if above != null else NodePath()
	source.focus_neighbor_bottom = source.get_path_to(below) if below != null else NodePath()


func _pool_button(index: int) -> Button:
	if nodes_layer == null or index < 0 or index >= node_button_pool.size():
		return null
	var button := node_button_pool[index]
	if is_instance_valid(button) and button.get_parent() == nodes_layer:
		return button
	for child in nodes_layer.get_children():
		if child is Button and int(child.get_meta("pool_index", -1)) == index:
			node_button_pool[index] = child
			return child as Button
	return null


func _on_pool_button_pressed(index: int) -> void:
	var button := _pool_button(index)
	if button == null:
		return
	var node_id := str(button.get_meta("node_id", "")).strip_edges()
	if node_id.is_empty():
		return
	_emit_node_pressed(node_id)


func _on_pool_button_down(index: int) -> void:
	var button := _pool_button(index)
	if button == null:
		return
	var node_id := str(button.get_meta("node_id", "")).strip_edges()
	if not node_id.is_empty():
		_capture_pressed_node(node_id)


func _on_pool_button_up(_index: int) -> void:
	if pressed_node_id.is_empty():
		return
	# Wait for pressed after button_up.
	call_deferred("_finish_pressed_node")


func _emit_node_pressed(node_id: String) -> void:
	var city_navigation := _uses_city_navigation()
	node_activation_serial += 1
	if city_navigation and node_id == selected_node_id:
		if nodes_layer.snapshot.get("selected_node_id", "") == node_id:
			nodes_layer.fit_selection()
		return
	node_pressed.emit(node_id)
	if not city_navigation:
		_reset_to_authored_map_view()


func _capture_pressed_node(node_id: String) -> void:
	pressed_node_id = node_id
	pressed_node_activation_serial = node_activation_serial


func _finish_pressed_node() -> bool:
	if pressed_node_id.is_empty():
		return false
	var node_id := pressed_node_id
	var activation_serial := pressed_node_activation_serial
	_clear_pressed_node()
	if node_activation_serial != activation_serial:
		return false
	if not button_ids.has(node_id):
		return false
	_emit_node_pressed(node_id)
	return true


func _clear_pressed_node() -> void:
	pressed_node_id = ""
	pressed_node_activation_serial = node_activation_serial


func _on_confirm_button_down() -> void:
	confirm_button_press_active = true


func _on_confirm_button_up() -> void:
	confirm_button_press_active = false


func _detail_popup_contains_local_position(local_position: Vector2) -> bool:
	if detail_popup == null or not detail_popup.visible:
		return false
	return Rect2(detail_popup.position, detail_popup.size).has_point(local_position)


func _node_button_contains_holder_position(local_position: Vector2) -> bool:
	return not _node_id_at_holder_position(local_position).is_empty()


func _node_id_at_holder_position(local_position: Vector2) -> String:
	if nodes_layer == null:
		return ""
	var nodes_layer_offset := nodes_layer.position
	for index in range(node_button_pool.size() - 1, -1, -1):
		var button := _pool_button(index)
		if button == null or not button.visible or button.disabled:
			continue
		var rect := Rect2(nodes_layer_offset + button.position, button.size)
		if rect.has_point(local_position):
			return str(button.get_meta("node_id", ""))
	return ""


func _result(ok: bool, message: String, refresh: bool) -> Dictionary:
	return {
		"ok": ok,
		"message": message,
		"refresh": refresh,
		"selected_node_id": selected_node_id,
		"selected_travel_target_id": selected_travel_target_id,
		"selected_travel_label": selected_travel_label,
	}


func _confirm_result(action: String, target_id: String, label: String, choice: Dictionary, message: String, refresh: bool) -> Dictionary:
	return {
		"action": action,
		"target_id": target_id,
		"label": label,
		"choice": choice.duplicate(true),
		"message": message,
		"refresh": refresh,
		"selected_node_id": selected_node_id,
		"selected_travel_target_id": selected_travel_target_id,
		"selected_travel_label": selected_travel_label,
	}
