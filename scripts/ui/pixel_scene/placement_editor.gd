extends RefCounted
## Object and slot editing, preview validation and undo.

const PlacementSlots := preload("res://scripts/ui/pixel_scene/placement_slots.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/environment_placement.gd")
const PLACEMENT_UNDO_LIMIT := 64
const DRAG_REDRAW_INTERVAL_MSEC := 33

var canvas: PixelSceneCanvas
var slot_model: PlacementSlots
var placement_dragging := false
var drag_redraw_pending := false
var drag_last_redraw_msec := -100000
var placement_drag_offset := Vector2.ZERO
var placement_original_rect := Rect2()
var placement_pending_rect := Rect2()
var placement_valid := false
var placement_surface_id := ""
var placement_overlap_ids: Array[String] = []
var slot_dragging := false
var slot_drag_offset := Vector2.ZERO
var slot_original_rect := Rect2()
var slot_pending_position := Vector2.ZERO
var slot_valid := false
var slot_overlap_ids: Array[String] = []
var slot_scene_object_baseline: Array = []
var slot_scene_object_baseline_valid := false
var slot_context_change_locking := false
var slot_review_context_key := ""
var slot_reviewed_families: Dictionary = {}
var placement_undo_context_key := ""
var placement_undo_stack: Array[Dictionary] = []
var slot_overlay_cache_rebuild_count := 0
var placement_authority_dirty := false


func _init(target: PixelSceneCanvas, slot_model_ref: PlacementSlots) -> void:
	canvas = target
	slot_model = slot_model_ref


func configure_slot_context(reset_family: bool) -> void:
	var exact_scenario := slot_model.slot_has_active_scenario()
	if not exact_scenario and bool(slot_model.slot_family_filters.get("scenario", false)):
		reset_family = true
	if reset_family:
		slot_model.slot_show_empty_capacity = true
		slot_model.slot_show_runtime_reserves = true
		slot_model.slot_edit_shared_in_scenario = false
	elif not exact_scenario:
		slot_model.slot_edit_shared_in_scenario = false
	canvas._panel.sync_slot_visibility(exact_scenario)
	if not reset_family:
		return
	var preferred_family := "scenario" if exact_scenario else "fixed"
	for family_value in PlacementSlots.SLOT_FAMILIES:
		var family := str(family_value)
		slot_model.slot_family_filters[family] = family == preferred_family
	slot_model.slot_family_filters["all"] = false
	canvas._panel.sync_family_buttons()
	slot_model.slot_selected_id = ""
	slot_model.slot_hovered_id = ""
	slot_review_context_key = slot_snapshot_context_key(canvas.foundation_snapshot)
	slot_reviewed_families.clear()
	slot_reviewed_families[preferred_family] = true
	slot_model.invalidate_derived_caches()


func ensure_slot_review_context() -> void:
	var context_key := slot_snapshot_context_key(canvas.foundation_snapshot)
	if context_key == slot_review_context_key:
		return
	slot_review_context_key = context_key
	slot_reviewed_families.clear()


func slot_required_review_families() -> Array[String]:
	var required: Array[String] = []
	if slot_model.slot_has_active_scenario():
		required.append("scenario")
		return required
	for family_value in PlacementSlots.SLOT_FAMILIES:
		var family := str(family_value)
		if int(slot_model.slot_family_counts(family).get("total", 0)) > 0:
			required.append(family)
	return required


func slot_review_status() -> Dictionary:
	ensure_slot_review_context()
	var required := slot_required_review_families()
	var reviewed: Array[String] = []
	var missing: Array[String] = []
	for family in required:
		if bool(slot_reviewed_families.get(family, false)):
			reviewed.append(family)
		else:
			missing.append(family)
	return {
		"required": required,
		"reviewed": reviewed,
		"missing": missing,
		"ready": missing.is_empty(),
	}


func slot_hidden_detail_count() -> int:
	var result := 0
	for slot_value in slot_model.list_slots(true):
		if not slot_model.slot_visible_by_detail(slot_value as Dictionary):
			result += 1
	return result


func prune_hidden_slot_selection() -> void:
	var selected := slot_model.by_id(slot_model.slot_selected_id)
	if not selected.is_empty() and not slot_model.slot_visible_in_preview(selected):
		finish_slot_placement_edit()
		slot_model.slot_selected_id = ""
	var hovered := slot_model.by_id(slot_model.slot_hovered_id)
	if not hovered.is_empty() and not slot_model.slot_visible_in_preview(hovered):
		slot_model.slot_hovered_id = ""


func flush_deferred_placement_authority() -> void:
	if not placement_authority_dirty:
		return
	canvas.developer_placement_refresh_requested.emit()


func adjust_slot_scale(delta: float) -> void:
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if slot.is_empty():
		return
	set_slot_scale(slot_model.slot_object_scale(slot) + delta)


func set_slot_scale(scale: float) -> void:
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if slot.is_empty() or not slot_model.slot_is_editable(slot):
		canvas._panel.sync_slot_scale_buttons(slot, false)
		return
	var normalized_scale := snappedf(clampf(scale, PlacementSlots.SLOT_OBJECT_SCALE_MIN, PlacementSlots.SLOT_OBJECT_SCALE_MAX), PlacementSlots.SLOT_OBJECT_SCALE_STEP)
	if is_equal_approx(normalized_scale, slot_model.slot_object_scale(slot)):
		canvas._panel.sync_slot_scale_buttons(slot, true)
		return
	var request := {
		"environment": slot_model.slot_environment(),
		"slot_id": slot_model.slot_selected_id,
		"scale": normalized_scale,
		"_undo_context_key": slot_snapshot_context_key(canvas.foundation_snapshot),
		"_slot_scale_handled": false,
		"_slot_scale_persisted": false,
	}
	canvas.developer_slot_scale_requested.emit(request)
	if bool(request.get("_slot_scale_handled", false)) and not bool(request.get("_slot_scale_persisted", false)):
		canvas._panel.sync_slot_scale_buttons(slot, true)
		return
	_record_placement_undo(request)
	slot_model.invalidate_geometry()
	canvas._panel.refresh()
	canvas.queue_redraw()


func on_slot_layer_toggled(pressed: bool, layer_name: String) -> void:
	if not pressed or not PlacementSlots.SLOT_DRAW_LAYERS.has(layer_name):
		return
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if slot.is_empty() or not slot_model.slot_is_editable(slot):
		canvas._panel.sync_slot_layer_buttons(slot, false)
		return
	var request := {
		"environment": slot_model.slot_environment(),
		"slot_id": slot_model.slot_selected_id,
		"layer": int(PlacementSlots.SLOT_DRAW_LAYERS.get(layer_name, 0)),
		"_undo_context_key": slot_snapshot_context_key(canvas.foundation_snapshot),
		"_slot_layer_handled": false,
		"_slot_layer_persisted": false,
	}
	canvas.developer_slot_layer_requested.emit(request)
	if bool(request.get("_slot_layer_handled", false)) and not bool(request.get("_slot_layer_persisted", false)):
		canvas._panel.sync_slot_layer_buttons(slot, true)
		return
	_record_placement_undo(request)
	slot_model.invalidate_geometry()
	canvas._panel.refresh()
	canvas.queue_redraw()


func lock_active_placement() -> void:
	if canvas.developer_slot_placement_mode:
		_lock_slot_placement()
	else:
		_lock_placement()


func cancel_active_placement_preview() -> void:
	if canvas.developer_slot_placement_mode:
		_cancel_slot_placement_preview()
	else:
		_cancel_placement_preview()


func reset_active_placement() -> void:
	if canvas.developer_slot_placement_mode:
		_reset_slot_placement()
	else:
		_reset_placement()


func save_active_placement_to_project() -> void:
	if canvas.developer_slot_placement_mode:
		_save_slot_placement_to_project()
	else:
		_save_placement_to_project()


func export_active_placement_report() -> void:
	var request: Dictionary = {}
	if canvas.developer_slot_placement_mode:
		if slot_model.slot_pending_rect.has_area():
			if not slot_valid:
				return
			request = slot_placement_request()
			request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
			canvas.clear_developer_slot_placement_preview()
	else:
		if placement_pending_rect.has_area():
			if not placement_valid:
				return
			request = placement_request()
			request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
			canvas.clear_developer_placement_preview()
	canvas.developer_placement_export_requested.emit(request)
	if not request.is_empty():
		_record_placement_undo(request)


func save_and_load_next_slot_layout() -> void:
	save_current_slot_layout(true)


func save_current_slot_layout(load_next_missing: bool = false) -> void:
	if not canvas.developer_slot_placement_mode:
		return
	var review_status := slot_review_status()
	if not bool(review_status.get("ready", false)):
		canvas._panel.refresh()
		return
	var pending_request: Dictionary = {}
	if slot_model.slot_pending_rect.has_area():
		if not slot_valid:
			return
		pending_request = slot_placement_request()
	var request := _full_slot_layout_request()
	if not pending_request.is_empty():
		var full_positions: Dictionary = request.get("full_positions", {})
		full_positions[str(pending_request.get("slot_id", ""))] = pending_request.get("position", Vector2.ZERO)
		request["full_positions"] = full_positions
		request["slot_count"] = full_positions.size()
	request["load_next_missing"] = load_next_missing
	request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
	request["reviewed_families"] = (review_status.get("reviewed", []) as Array).duplicate()
	var render_generation := canvas.environment_snapshot_render_generation
	slot_dragging = false
	canvas.developer_layout_save_requested.emit(request)
	if _layout_save_failed(request):
		canvas._panel.refresh()
		canvas.queue_redraw()
		return
	if not load_next_missing:
		_record_placement_undo(request)
	if canvas.environment_snapshot_render_generation == render_generation:
		canvas.clear_developer_slot_placement_preview(false, false)
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		if apply_slot_positions():
			capture_slot_scene_object_baseline()
		canvas._panel.refresh()
		canvas.queue_redraw()


func _layout_save_failed(request: Dictionary) -> bool:
	return bool(request.get("_developer_layout_save_handled", false)) \
		and not bool(request.get("_developer_layout_save_persisted", false))


func _full_slot_layout_request() -> Dictionary:
	var environment := slot_model.slot_environment()
	var full_positions: Dictionary = {}
	for slot_value in slot_model.authored_slots():
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", "")).strip_edges()
		if slot_id.is_empty():
			continue
		full_positions[slot_id] = slot_model.slot_position(slot)
	return {
		"environment": environment,
		"field": "slot_positions",
		"full_positions": full_positions,
		"slot_count": full_positions.size(),
		"preview_context": slot_model.slot_preview_context(),
	}


func placement_identity(object_data: Dictionary) -> Dictionary:
	var occupied_slot_id := str(object_data.get("slot_id", "")).strip_edges()
	var occupied_slot_family := str(object_data.get("slot_family", object_data.get("family", ""))).strip_edges()
	if occupied_slot_family.is_empty() and occupied_slot_id.contains("."):
		occupied_slot_family = occupied_slot_id.get_slice(".", 0)
	if occupied_slot_family in PlacementSlots.SLOT_FAMILIES and occupied_slot_id.begins_with("%s." % occupied_slot_family):
		return {
			"field": "slot_positions",
			"slot_id": occupied_slot_id,
			"owner_namespace": str(object_data.get("owner_namespace", "")).strip_edges(),
			"stable_object_id": str(object_data.get("stable_object_id", "")).strip_edges(),
		}
	return {}


func placement_request() -> Dictionary:
	var object_data := canvas._scene_object(canvas.selected_object_id)
	if object_data.is_empty():
		return {}
	var identity := placement_identity(object_data)
	if identity.is_empty():
		return {}
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, str(object_data.get("interaction_type", object_data.get("type", ""))), canvas.selected_object_id, str(object_data.get("prop", object_data.get("icon_key", ""))))
	var object_rect := placement_pending_rect if placement_pending_rect.has_area() else _edit_rect_for_object(object_data)
	var slot_position := object_rect.position
	var slot := slot_model.by_id(str(identity.get("slot_id", "")))
	if not slot.is_empty():
		var source_rect := placement_original_rect if placement_original_rect.has_area() else slot_model.rect_for_slot(slot)
		slot_position += slot_model.slot_position(slot) - source_rect.position
	return {
		"environment": {
			"archetype_id": str(canvas.foundation_snapshot.get("archetype_id", canvas.foundation_snapshot.get("id", canvas.environment_id))),
			"current_layer_id": str(canvas.foundation_snapshot.get("current_layer_id", canvas.foundation_snapshot.get("layer_id", ""))),
			"scenario_id": str(canvas.foundation_snapshot.get("scenario_id", "")),
		},
		"object_id": canvas.selected_object_id,
		"owner_namespace": str(identity.get("owner_namespace", "")),
		"stable_object_id": str(identity.get("stable_object_id", "")),
		"field": str(identity.get("field", "slot_positions")),
		"slot_id": str(identity.get("slot_id", canvas.selected_object_id)),
		"position": slot_position,
		"preview_top_left": object_rect.position,
		"size": object_rect.size,
		"placement_class": placement_class,
		"surface_id": placement_surface_id,
		"category": str(identity.get("category", "")),
		"category_index": int(identity.get("category_index", -1)),
	}


func preserve_slot_edit_before_context_change(next_snapshot: Dictionary) -> void:
	if not canvas.developer_slot_placement_mode or not slot_model.slot_pending_rect.has_area() \
			or slot_context_change_locking:
		return
	var current_context := slot_snapshot_context_key(canvas.foundation_snapshot)
	var next_context := slot_snapshot_context_key(next_snapshot)
	if current_context.is_empty() or current_context == next_context:
		return
	slot_context_change_locking = true
	finish_slot_placement_edit()
	slot_context_change_locking = false


func slot_snapshot_context_key(snapshot: Dictionary) -> String:
	if snapshot.is_empty():
		return ""
	var archetype_id := str(snapshot.get("archetype_id", snapshot.get("id", ""))).strip_edges()
	var layer_id := str(snapshot.get("current_layer_id", snapshot.get("layer_id", ""))).strip_edges()
	var map_id := "%s:%s" % [archetype_id, layer_id] if not layer_id.is_empty() else archetype_id
	var scenario_id := EnvironmentPlacementScript.active_scenario_id(snapshot)
	return "%s::%s" % [map_id, scenario_id if not scenario_id.is_empty() else "base"]


func clear_placement_undo_history(context_key: String = "") -> void:
	placement_undo_stack.clear()
	placement_undo_context_key = context_key


func placement_undo_count() -> int:
	var context_key := slot_snapshot_context_key(canvas.foundation_snapshot)
	return placement_undo_stack.size() \
		if context_key == placement_undo_context_key else 0


func _record_placement_undo(request: Dictionary) -> void:
	var record_value: Variant = request.get("_placement_undo_record", {})
	if typeof(record_value) != TYPE_DICTIONARY or (record_value as Dictionary).is_empty():
		return
	var context_key := str(request.get(
		"_undo_context_key",
		slot_snapshot_context_key(canvas.foundation_snapshot)
	)).strip_edges()
	if context_key.is_empty() \
			or context_key != slot_snapshot_context_key(canvas.foundation_snapshot):
		return
	if placement_undo_context_key != context_key:
		clear_placement_undo_history(context_key)
	var record := (record_value as Dictionary).duplicate(true)
	record["context_key"] = context_key
	while placement_undo_stack.size() >= PLACEMENT_UNDO_LIMIT:
		placement_undo_stack.pop_front()
	placement_undo_stack.append(record)


func placement_undo_shortcut_pressed(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	return key_event.pressed \
		and not key_event.echo \
		and key_event.ctrl_pressed \
		and (key_event.keycode == KEY_Z or key_event.physical_keycode == KEY_Z)


func undo_placement_change() -> void:
	if canvas.developer_slot_placement_mode and slot_model.slot_pending_rect.has_area():
		var slot_preview_changed := not slot_original_rect.has_area() \
				or not slot_model.slot_pending_rect.position.is_equal_approx(slot_original_rect.position)
		canvas.clear_developer_slot_placement_preview()
		if slot_preview_changed:
			return
	if canvas.developer_placement_mode and placement_pending_rect.has_area():
		var object_preview_changed := not placement_original_rect.has_area() \
				or not placement_pending_rect.position.is_equal_approx(placement_original_rect.position) \
				or not placement_pending_rect.size.is_equal_approx(placement_original_rect.size)
		canvas.clear_developer_placement_preview()
		if object_preview_changed:
			return
	var context_key := slot_snapshot_context_key(canvas.foundation_snapshot)
	if placement_undo_context_key != context_key:
		clear_placement_undo_history(context_key)
	if placement_undo_stack.is_empty():
		canvas._panel.refresh()
		return
	var record: Dictionary = placement_undo_stack.back().duplicate(true)
	var request := {
		"undo_record": record,
		"_placement_undo_handled": false,
		"_placement_undo_persisted": false,
	}
	var render_generation := canvas.environment_snapshot_render_generation
	canvas.developer_placement_undo_requested.emit(request)
	if not bool(request.get("_placement_undo_handled", false)) \
			or not bool(request.get("_placement_undo_persisted", false)):
		return
	placement_undo_stack.pop_back()
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		apply_slot_positions()
		canvas._panel.refresh()
		canvas.queue_redraw()


func handle_placement_safe_exit_input(event: InputEvent) -> bool:
	const SAFE_EXIT_OBJECT_ID := "travel:leave"
	var active_drag := slot_dragging or placement_dragging
	var pending_edit := slot_model.slot_pending_rect.has_area() or placement_pending_rect.has_area()
	if event.is_action_pressed("ui_accept") \
			and _safe_exit_is_selected() \
			and not active_drag \
			and not pending_edit:
		canvas.object_focused.emit(SAFE_EXIT_OBJECT_ID)
		canvas.object_activated.emit(SAFE_EXIT_OBJECT_ID)
		return true
	if active_drag:
		return false
	var local_position := Vector2.ZERO
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed or not mouse.double_click:
			return false
		local_position = mouse.position
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed or not touch.double_tap:
			return false
		local_position = touch.position
	else:
		return false
	if not _safe_exit_has_local_point(local_position):
		return false
	canvas.object_focused.emit(SAFE_EXIT_OBJECT_ID)
	canvas.object_activated.emit(SAFE_EXIT_OBJECT_ID)
	return true


func _safe_exit_has_local_point(local_position: Vector2) -> bool:
	var safe_exit := canvas._scene_object("travel:leave")
	return not safe_exit.is_empty() \
		and bool(safe_exit.get("interactive", true)) \
		and bool(safe_exit.get("visible", true)) \
		and canvas._interaction_rect_for_object(safe_exit).has_point(canvas._local_to_board_position(local_position))


func _safe_exit_is_selected() -> bool:
	if canvas.developer_slot_placement_mode:
		return slot_model.slot_contains_object(slot_model.slot_selected_id, "travel:leave")
	return canvas.developer_placement_mode and canvas.selected_object_id == "travel:leave"


func handle_placement_input(event: InputEvent) -> bool:
	if placement_undo_shortcut_pressed(event):
		undo_placement_change()
		return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F2:
		canvas._panel.toggle_minimized()
		return true
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if placement_dragging:
			_update_placement_preview(canvas._local_to_placement_position(motion.position) - placement_drag_offset)
		else:
			canvas._set_hovered_object(_object_id_at_local_position(motion.position))
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_begin_placement_drag(mouse_event.position)
			else:
				finish_placement_edit()
			return true
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			_cancel_placement_preview()
			return true
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_placement_drag(touch.position)
		else:
			finish_placement_edit()
		return true
	if event is InputEventScreenDrag:
		if placement_dragging:
			var drag := event as InputEventScreenDrag
			_update_placement_preview(canvas._local_to_placement_position(drag.position) - placement_drag_offset)
		return true
	if event.is_action_pressed("ui_cancel"):
		_cancel_placement_preview()
		return true
	if event.is_action_pressed("ui_accept") and placement_pending_rect.has_area():
		_lock_placement()
		return true
	var nudge := Vector2.ZERO
	if event.is_action_pressed("ui_left"):
		nudge.x = -1.0
	elif event.is_action_pressed("ui_right"):
		nudge.x = 1.0
	elif event.is_action_pressed("ui_up"):
		nudge.y = -1.0
	elif event.is_action_pressed("ui_down"):
		nudge.y = 1.0
	if not nudge.is_zero_approx() and not canvas.selected_object_id.is_empty():
		if event is InputEventKey and (event as InputEventKey).shift_pressed:
			nudge *= 10.0
		var object_data := canvas._scene_object(canvas.selected_object_id)
		if not object_data.is_empty():
			if not placement_original_rect.has_area():
				placement_original_rect = _edit_rect_for_object(object_data)
			var current_rect := placement_pending_rect if placement_pending_rect.has_area() else _edit_rect_for_object(object_data)
			_update_placement_preview(current_rect.position + nudge)
		return true
	return false


func _object_id_at_local_position(local_position: Vector2) -> String:
	var board_position := canvas._local_to_board_position(local_position)
	var objects := canvas._active_scene_objects()
	for index in range(objects.size() - 1, -1, -1):
		if typeof(objects[index]) != TYPE_DICTIONARY:
			continue
		var object_data := objects[index] as Dictionary
		if canvas._room_model_rect(_edit_rect_for_object(object_data)).has_point(board_position):
			return str(object_data.get("id", ""))
	return ""


func _begin_placement_drag(local_position: Vector2) -> void:
	var object_id := _object_id_at_local_position(local_position)
	if object_id.is_empty():
		finish_placement_edit()
		canvas.set_selected_object("")
		canvas._panel.refresh()
		return
	if object_id != canvas.selected_object_id:
		finish_placement_edit()
		canvas.set_selected_object(object_id, false)
	var object_data := canvas._scene_object(object_id)
	if object_data.is_empty():
		return
	var rect := placement_pending_rect if placement_pending_rect.has_area() else _edit_rect_for_object(object_data)
	if not placement_original_rect.has_area():
		placement_original_rect = rect
	placement_pending_rect = rect
	placement_drag_offset = canvas._local_to_placement_position(local_position) - rect.position
	placement_dragging = true
	_validate_placement_preview()


func _update_placement_preview(top_left: Vector2) -> void:
	var object_data := canvas._scene_object(canvas.selected_object_id)
	if object_data.is_empty():
		return
	var size_value := placement_pending_rect.size if placement_pending_rect.has_area() else _edit_rect_for_object(object_data).size
	var bounded := Vector2(
		clampf(top_left.x, 0.0, maxf(0.0, VisualStyle.ENVIRONMENT_BOARD_SIZE.x - size_value.x)),
		clampf(top_left.y, 0.0, maxf(0.0, VisualStyle.ENVIRONMENT_BOARD_SIZE.y - size_value.y))
	)
	var next_rect := Rect2(bounded.round(), size_value)
	if placement_pending_rect.has_area() and placement_pending_rect.is_equal_approx(next_rect):
		return
	placement_pending_rect = next_rect
	_validate_placement_preview(not placement_dragging)
	_queue_drag_redraw()


func _set_preview_object_rect(rect: Rect2) -> void:
	for index in range(canvas.foundation_scene_objects.size()):
		if typeof(canvas.foundation_scene_objects[index]) != TYPE_DICTIONARY:
			continue
		var current := canvas.foundation_scene_objects[index] as Dictionary
		if str(current.get("id", "")) != canvas.selected_object_id:
			continue
		var current_position_value: Variant = current.get("position", Vector2.ZERO)
		var current_position: Vector2 = current_position_value if typeof(current_position_value) == TYPE_VECTOR2 else Vector2.ZERO
		var current_size_value: Variant = current.get("size", Vector2.ZERO)
		var current_size: Vector2 = current_size_value if typeof(current_size_value) == TYPE_VECTOR2 else Vector2.ZERO
		var target_position := rect.get_center() / Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
		if current_position.is_equal_approx(target_position) and current_size.is_equal_approx(rect.size):
			return
		var object_data := current.duplicate(false)
		object_data["position"] = target_position
		object_data["size"] = rect.size
		canvas.foundation_scene_objects[index] = object_data
		break
	canvas._rebuild_scene_object_cache()
	canvas._invalidate_camera_target()
	canvas._update_camera_target_if_needed()


func _validate_placement_preview(refresh_panel: bool = true) -> void:
	placement_valid = false
	placement_surface_id = ""
	placement_overlap_ids.clear()
	var object_data := canvas._scene_object(canvas.selected_object_id)
	if object_data.is_empty() or not placement_pending_rect.has_area():
		if refresh_panel:
			canvas._panel.refresh()
		return
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, str(object_data.get("interaction_type", object_data.get("type", ""))), canvas.selected_object_id, str(object_data.get("prop", object_data.get("icon_key", ""))))
	var support := EnvironmentPlacementScript.support_for_rect_on_surfaces(slot_model.placement_surface_map(), placement_class, placement_pending_rect)
	placement_valid = Rect2(Vector2.ZERO, Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)).encloses(placement_pending_rect)
	placement_surface_id = str(support.get("surface_id", ""))
	for other_value in canvas._active_scene_objects():
		if typeof(other_value) != TYPE_DICTIONARY:
			continue
		var other := other_value as Dictionary
		var other_id := str(other.get("id", ""))
		if other_id.is_empty() or other_id == canvas.selected_object_id:
			continue
		if placement_pending_rect.intersects(_edit_rect_for_object(other)):
			placement_overlap_ids.append(other_id)
	if refresh_panel:
		canvas._panel.refresh()


func _cancel_placement_preview() -> void:
	canvas.clear_developer_placement_preview()


func finish_placement_edit() -> void:
	placement_dragging = false
	if not placement_pending_rect.has_area():
		canvas._panel.refresh()
		return
	var changed := not placement_original_rect.has_area() \
			or not placement_pending_rect.position.is_equal_approx(placement_original_rect.position) \
			or not placement_pending_rect.size.is_equal_approx(placement_original_rect.size)
	if changed and placement_valid:
		_lock_placement()
		return
	canvas.clear_developer_placement_preview()


func _edit_rect_for_object(object_data: Dictionary) -> Rect2:
	if canvas.developer_placement_mode and placement_pending_rect.has_area() \
			and str(object_data.get("id", "")) == canvas.selected_object_id:
		return placement_pending_rect
	return canvas._board_rect_for_object_at_position(object_data, object_data.get("position", Vector2(0.5, 0.5)))


func _lock_placement() -> void:
	if not placement_valid or not placement_pending_rect.has_area():
		return
	var request := placement_request()
	request["defer_refresh"] = true
	request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
	var render_generation := canvas.environment_snapshot_render_generation
	canvas.clear_developer_placement_preview(false, false)
	canvas.developer_placement_lock_requested.emit(request)
	if _placement_lock_failed(request):
		return
	_record_placement_undo(request)
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		canvas._panel.refresh()
	apply_saved_placement(request)


func _save_placement_to_project() -> void:
	var saved_request: Dictionary = {}
	var render_generation := canvas.environment_snapshot_render_generation
	if placement_pending_rect.has_area():
		if not placement_valid:
			return
		saved_request = placement_request()
		saved_request["defer_refresh"] = true
		canvas.clear_developer_placement_preview(false, false)
		canvas.developer_placement_lock_requested.emit(saved_request)
		if _placement_lock_failed(saved_request):
			return
	canvas.developer_placement_promote_requested.emit()
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		canvas._panel.refresh()
	if not saved_request.is_empty():
		apply_saved_placement(saved_request)


func _placement_lock_failed(request: Dictionary) -> bool:
	return bool(request.get("_placement_lock_handled", false)) \
		and not bool(request.get("_placement_lock_persisted", false))


func _placement_reset_failed(request: Dictionary) -> bool:
	return bool(request.get("_placement_reset_handled", false)) \
		and not bool(request.get("_placement_reset_persisted", false))


func apply_saved_placement(request: Dictionary) -> void:
	var object_id := str(request.get("object_id", "")).strip_edges()
	if object_id.is_empty() or object_id != canvas.selected_object_id:
		return
	var object_data := canvas._scene_object(object_id)
	if object_data.is_empty():
		return
	var position_value: Variant = request.get("preview_top_left", request.get("position", Vector2.ZERO))
	if typeof(position_value) != TYPE_VECTOR2:
		return
	var size_value: Variant = request.get("size", Vector2.ZERO)
	var size: Vector2 = size_value if typeof(size_value) == TYPE_VECTOR2 else Vector2.ZERO
	if size.x <= 0.0 or size.y <= 0.0:
		size = _edit_rect_for_object(object_data).size
	_set_preview_object_rect(Rect2(position_value as Vector2, size))
	canvas.queue_redraw()


func _reset_placement() -> void:
	var request := placement_request()
	if request.is_empty():
		return
	var render_generation := canvas.environment_snapshot_render_generation
	request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
	canvas.clear_developer_placement_preview(false, false)
	canvas.developer_placement_reset_requested.emit(request)
	if _placement_reset_failed(request):
		return
	_record_placement_undo(request)
	if canvas.environment_snapshot_render_generation == render_generation:
		slot_model.invalidate_geometry()
		canvas._panel.refresh()
		canvas.queue_redraw()


func handle_slot_placement_input(event: InputEvent) -> bool:
	if placement_undo_shortcut_pressed(event):
		undo_placement_change()
		return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F2:
		canvas._panel.toggle_minimized()
		return true
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if slot_dragging:
			_update_slot_placement_preview(canvas._local_to_placement_position(motion.position) - slot_drag_offset)
		else:
			var hovered_slot_id := slot_model.slot_id_at_local_position(motion.position)
			if hovered_slot_id != slot_model.slot_hovered_id:
				slot_model.slot_hovered_id = hovered_slot_id
				var hovered_slot := slot_model.by_id(hovered_slot_id)
				if hovered_slot.is_empty():
					tooltip_text = ""
				else:
					var hover_scope := "SCENARIO-LOCAL" if slot_model.slot_scope(hovered_slot) == "scenario_local" else "ROOM-SHARED"
					if not slot_model.slot_is_editable(hovered_slot):
						hover_scope += " / LOCKED"
					tooltip_text = "%s\n%s\n%s" % [slot_model.slot_primary_label(hovered_slot), hovered_slot_id, hover_scope]
					var known_claimants := slot_model.slot_claimant_labels(hovered_slot)
					if not known_claimants.is_empty():
						var shown_claimants := known_claimants.slice(0, mini(5, known_claimants.size()))
						tooltip_text += "\nKnown roles: %s" % ", ".join(shown_claimants)
						if known_claimants.size() > shown_claimants.size():
							tooltip_text += " +%d" % (known_claimants.size() - shown_claimants.size())
				canvas._panel.refresh()
				canvas.queue_redraw()
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_begin_slot_placement_drag(mouse_event.position)
			else:
				finish_slot_placement_edit()
			return true
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			_cancel_slot_placement_preview()
			return true
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_slot_placement_drag(touch.position)
		else:
			finish_slot_placement_edit()
		return true
	if event is InputEventScreenDrag:
		if slot_dragging:
			var drag := event as InputEventScreenDrag
			_update_slot_placement_preview(canvas._local_to_placement_position(drag.position) - slot_drag_offset)
		return true
	if event.is_action_pressed("ui_cancel"):
		_cancel_slot_placement_preview()
		return true
	if event.is_action_pressed("ui_accept") and slot_model.slot_pending_rect.has_area():
		_lock_slot_placement()
		return true
	var nudge := Vector2.ZERO
	if event.is_action_pressed("ui_left"):
		nudge.x = -1.0
	elif event.is_action_pressed("ui_right"):
		nudge.x = 1.0
	elif event.is_action_pressed("ui_up"):
		nudge.y = -1.0
	elif event.is_action_pressed("ui_down"):
		nudge.y = 1.0
	if not nudge.is_zero_approx() and not slot_model.slot_selected_id.is_empty():
		if event is InputEventKey and (event as InputEventKey).shift_pressed:
			nudge *= 10.0
		var slot := slot_model.by_id(slot_model.slot_selected_id)
		if not slot.is_empty() and slot_model.slot_is_editable(slot):
			if not slot_original_rect.has_area():
				slot_original_rect = slot_model.rect_for_slot(slot)
			var current_rect := slot_model.slot_pending_rect if slot_model.slot_pending_rect.has_area() else slot_original_rect
			_update_slot_placement_preview(current_rect.position + nudge)
		return true
	return false


func _begin_slot_placement_drag(local_position: Vector2) -> void:
	var slot_id := slot_model.slot_id_at_local_position(local_position)
	if slot_id.is_empty():
		finish_slot_placement_edit()
		slot_model.slot_selected_id = ""
		slot_model.slot_hovered_id = ""
		canvas._panel.refresh()
		canvas.queue_redraw()
		return
	if slot_id != slot_model.slot_selected_id:
		finish_slot_placement_edit()
		slot_model.slot_selected_id = slot_id
	slot_model.slot_hovered_id = slot_id
	var slot := slot_model.by_id(slot_id)
	if slot.is_empty():
		return
	if not slot_model.slot_is_editable(slot):
		canvas.clear_developer_slot_placement_preview()
		slot_model.slot_selected_id = slot_id
		slot_model.slot_hovered_id = slot_id
		canvas._panel.refresh()
		canvas.queue_redraw()
		return
	slot_original_rect = slot_model.rect_for_slot(slot)
	slot_model.slot_pending_rect = slot_original_rect
	slot_pending_position = slot_model.slot_position(slot)
	slot_drag_offset = canvas._local_to_placement_position(local_position) - slot_original_rect.position
	slot_dragging = true
	_validate_slot_placement_preview()
	canvas.queue_redraw()


func _update_slot_placement_preview(top_left: Vector2) -> void:
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if slot.is_empty() or not slot_model.slot_is_editable(slot):
		return
	if not slot_original_rect.has_area():
		slot_original_rect = slot_model.rect_for_slot(slot)
	var size_value := slot_original_rect.size
	var bounded := Vector2(
		clampf(top_left.x, 0.0, maxf(0.0, VisualStyle.ENVIRONMENT_BOARD_SIZE.x - size_value.x)),
		clampf(top_left.y, 0.0, maxf(0.0, VisualStyle.ENVIRONMENT_BOARD_SIZE.y - size_value.y))
	).round()
	var next_rect := Rect2(bounded, size_value)
	if slot_model.slot_pending_rect.has_area() and slot_model.slot_pending_rect.is_equal_approx(next_rect):
		return
	slot_model.slot_pending_rect = next_rect
	slot_pending_position = slot_model.slot_position(slot) + bounded - slot_original_rect.position
	_validate_slot_placement_preview(not slot_dragging)
	_queue_drag_redraw()


func _queue_drag_redraw() -> void:
	drag_redraw_pending = true
	flush_drag_redraw()


func flush_drag_redraw() -> void:
	if not drag_redraw_pending:
		return
	var now_msec := Time.get_ticks_msec()
	if now_msec - drag_last_redraw_msec < DRAG_REDRAW_INTERVAL_MSEC:
		return
	drag_redraw_pending = false
	drag_last_redraw_msec = now_msec
	canvas.queue_redraw()


func _validate_slot_placement_preview(refresh_panel: bool = true) -> void:
	var selected_slot := slot_model.by_id(slot_model.slot_selected_id)
	var selected_visual_rect := slot_model.slot_visual_rect(selected_slot, slot_model.slot_pending_rect) if not selected_slot.is_empty() else Rect2()
	slot_valid = selected_visual_rect.has_area() and Rect2(Vector2.ZERO, Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)).encloses(selected_visual_rect)
	slot_overlap_ids.clear()
	if not slot_valid:
		if refresh_panel:
			canvas._panel.refresh()
		return
	for slot_value in slot_model.list_slots(true):
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		if slot_id == slot_model.slot_selected_id:
			continue
		var other_rect := slot_model.slot_visual_rect(slot)
		if selected_visual_rect.intersects(other_rect):
			slot_overlap_ids.append(slot_id)
		var route_sensitive := slot_model.slot_is_route_endpoint(slot_model.slot_selected_id) \
				or slot_model.slot_is_route_endpoint(slot_id)
		if not slot_model.slot_overlap_is_allowed(selected_slot, slot) \
				and route_sensitive \
				and (slot_model.slot_is_context_active(slot) or slot_model.slot_is_route_endpoint(slot_id)) \
				and slot_model.slot_rects_meaningfully_intersect(
					slot_model.slot_expanded_rect(selected_visual_rect),
					slot_model.slot_expanded_rect(other_rect)
				):
			if not slot_overlap_ids.has(slot_id):
				slot_overlap_ids.append(slot_id)
			slot_valid = false
	if refresh_panel:
		canvas._panel.refresh()


func slot_placement_request() -> Dictionary:
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if slot.is_empty() or not slot_model.slot_is_editable(slot):
		return {}
	return {
		"environment": slot_model.slot_environment(),
		"field": "slot_positions",
		"slot_id": slot_model.slot_selected_id,
		"position": slot_pending_position if slot_model.slot_pending_rect.has_area() else slot_model.slot_position(slot),
		"size": slot_model.rect_for_slot(slot).size,
		"slot_kind": str(slot.get("kind", "")),
		"placement_class": str(slot.get("footprint_class", "")),
		"support_id": str(slot.get("support_id", "")),
	}


func _cancel_slot_placement_preview() -> void:
	canvas.clear_developer_slot_placement_preview()


func finish_slot_placement_edit() -> void:
	slot_dragging = false
	if not slot_model.slot_pending_rect.has_area():
		canvas._panel.refresh()
		return
	var changed := not slot_model.slot_pending_rect.position.is_equal_approx(slot_original_rect.position)
	if changed and slot_valid:
		_lock_slot_placement()
		return
	canvas.clear_developer_slot_placement_preview()


func _lock_slot_placement() -> void:
	if not slot_valid or not slot_model.slot_pending_rect.has_area():
		return
	var request := slot_placement_request()
	request["defer_refresh"] = true
	request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
	var render_generation := canvas.environment_snapshot_render_generation
	canvas.clear_developer_slot_placement_preview(false, false)
	canvas.developer_placement_lock_requested.emit(request)
	if _placement_lock_failed(request):
		return
	_record_placement_undo(request)
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		if apply_slot_positions():
			capture_slot_scene_object_baseline()
		canvas._panel.refresh()
		canvas.queue_redraw()


func _save_slot_placement_to_project() -> void:
	var render_generation := canvas.environment_snapshot_render_generation
	if slot_model.slot_pending_rect.has_area():
		if not slot_valid:
			return
		var request := slot_placement_request()
		request["defer_refresh"] = true
		canvas.clear_developer_slot_placement_preview(false, false)
		canvas.developer_placement_lock_requested.emit(request)
		if _placement_lock_failed(request):
			return
	canvas.developer_placement_promote_requested.emit()
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		if apply_slot_positions():
			capture_slot_scene_object_baseline()
		canvas._panel.refresh()
		canvas.queue_redraw()


func _reset_slot_placement() -> void:
	var request := slot_placement_request()
	if request.is_empty():
		return
	var render_generation := canvas.environment_snapshot_render_generation
	request["_undo_context_key"] = slot_snapshot_context_key(canvas.foundation_snapshot)
	canvas.clear_developer_slot_placement_preview(false, false)
	canvas.developer_placement_reset_requested.emit(request)
	if _placement_reset_failed(request):
		return
	_record_placement_undo(request)
	if canvas.environment_snapshot_render_generation == render_generation:
		placement_authority_dirty = true
		slot_model.invalidate_geometry()
		if apply_slot_positions():
			capture_slot_scene_object_baseline()
		canvas._panel.refresh()
		canvas.queue_redraw()


func capture_slot_scene_object_baseline() -> void:
	slot_scene_object_baseline = []
	for object_value in canvas.foundation_scene_objects:
		slot_scene_object_baseline.append(
			(object_value as Dictionary).duplicate(false) if typeof(object_value) == TYPE_DICTIONARY else object_value
		)
	slot_scene_object_baseline_valid = true


func restore_slot_scene_objects() -> void:
	if not slot_scene_object_baseline_valid:
		return
	canvas.foundation_scene_objects = []
	for object_value in slot_scene_object_baseline:
		canvas.foundation_scene_objects.append(
			(object_value as Dictionary).duplicate(false) if typeof(object_value) == TYPE_DICTIONARY else object_value
		)
	slot_scene_object_baseline.clear()
	slot_scene_object_baseline_valid = false
	canvas._rebuild_scene_object_cache()
	canvas._invalidate_camera_target()
	canvas._update_camera_target_if_needed()


func apply_slot_positions(refresh_caches: bool = true) -> bool:
	if not canvas.developer_slot_placement_mode or canvas.foundation_scene_objects.is_empty():
		return false
	slot_model.ensure_slot_cache()
	var changed := false
	for index in range(canvas.foundation_scene_objects.size()):
		if typeof(canvas.foundation_scene_objects[index]) != TYPE_DICTIONARY:
			continue
		var current := canvas.foundation_scene_objects[index] as Dictionary
		var slot_id := str(current.get("slot_id", ""))
		if not slot_model.slots_by_id_cache.has(slot_id):
			continue
		var rect := slot_model.rect_for_slot(slot_model.slots_by_id_cache.get(slot_id, {}) as Dictionary)
		var target_position := rect.get_center() / Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
		var current_position_value: Variant = current.get("position", Vector2.ZERO)
		var current_position: Vector2 = current_position_value if typeof(current_position_value) == TYPE_VECTOR2 else Vector2.ZERO
		var current_size_value: Variant = current.get("size", Vector2.ZERO)
		var current_size: Vector2 = current_size_value if typeof(current_size_value) == TYPE_VECTOR2 else Vector2.ZERO
		if current_position.is_equal_approx(target_position) and current_size.is_equal_approx(rect.size) \
				and not current.has("actor_route_stage"):
			continue
		var object_data := current.duplicate(false)
		object_data["position"] = target_position
		object_data["size"] = rect.size
		object_data.erase("actor_route_stage")
		canvas.foundation_scene_objects[index] = object_data
		changed = true
	if changed and refresh_caches:
		canvas._rebuild_scene_object_cache()
		canvas._invalidate_camera_target()
		canvas._update_camera_target_if_needed()
	return changed


func draw_placement_outline() -> void:
	if not canvas.developer_placement_mode or canvas.selected_object_id.is_empty():
		return
	var object_data := canvas._scene_object(canvas.selected_object_id)
	if object_data.is_empty():
		return
	var rect := placement_pending_rect if placement_pending_rect.has_area() else _edit_rect_for_object(object_data)
	rect = canvas._room_model_rect(rect)
	var color := VisualStyle.CYAN
	if placement_pending_rect.has_area():
		color = VisualStyle.TEAL if placement_valid else VisualStyle.HOT
	canvas.draw_rect(rect.grow(3.0), color, false, 3.0)
	canvas.draw_circle(rect.position, 4.0, color)


func draw_slot_overlay() -> void:
	if not canvas.developer_slot_placement_mode:
		return
	var font := ThemeDB.fallback_font
	for row_value in _slot_overlay_rows():
		var row := row_value as Dictionary
		var slot := row.get("slot", {}) as Dictionary
		var slot_id := str(slot.get("id", ""))
		var base_rect := slot_model.rect_for_slot(slot)
		if slot_id == slot_model.slot_selected_id and slot_model.slot_pending_rect.has_area():
			base_rect = slot_model.slot_pending_rect
		var rect := canvas._room_model_rect(slot_model.slot_visual_rect(slot, base_rect))
		var family := slot_model.slot_family(slot)
		var color := slot_model.slot_family_color(family)
		var selected := slot_id == slot_model.slot_selected_id
		var hovered := slot_id == slot_model.slot_hovered_id
		var editable := bool(row.get("editable", false))
		if not editable:
			color = VisualStyle.SOFT
		elif selected:
			color = VisualStyle.TEAL if slot_valid or not slot_model.slot_pending_rect.has_area() else VisualStyle.HOT
		var occupied := bool(row.get("occupied", false))
		var has_warnings := bool(row.get("has_warnings", false))
		if has_warnings and not selected:
			color = VisualStyle.HOT
		var fill_alpha := 0.08 if not editable else (0.19 if occupied else 0.10)
		if selected:
			fill_alpha = 0.30
		canvas.draw_rect(rect, Color(color.r, color.g, color.b, fill_alpha), true)
		canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.96), false, 3.0 if selected else 1.5)
		var center := rect.get_center()
		canvas.draw_line(center - Vector2(5.0, 0.0), center + Vector2(5.0, 0.0), color, 1.0)
		canvas.draw_line(center - Vector2(0.0, 5.0), center + Vector2(0.0, 5.0), color, 1.0)
		if occupied:
			canvas.draw_circle(center, 3.0, color)
		if not selected and not hovered:
			continue
		var label_width := maxf(112.0, minf(200.0, maxf(rect.size.x, 160.0)))
		var primary_lines := _wrap_slot_label(str(row.get("primary_label", "")), font, 8, label_width - 6.0)
		var label_lines: Array[String] = []
		label_lines.append_array(primary_lines)
		label_lines.append_array(_wrap_slot_label(slot_id, font, 7, label_width - 6.0))
		var label_line_height := 9.0
		var label_height := maxf(11.0, float(label_lines.size()) * label_line_height + 3.0)
		var label_y := rect.position.y - label_height
		if label_y < 1.0:
			label_y = minf(VisualStyle.ENVIRONMENT_BOARD_SIZE.y - label_height - 1.0, rect.end.y + 1.0)
		var label_rect := Rect2(
			Vector2(clampf(rect.position.x, 0.0, canvas.room_board_size.x - label_width), label_y),
			Vector2(label_width, label_height)
		)
		canvas.draw_rect(label_rect, Color(VisualStyle.DARK.r, VisualStyle.DARK.g, VisualStyle.DARK.b, 0.88), true)
		for line_index in range(label_lines.size()):
			var line_color := color if line_index < primary_lines.size() else VisualStyle.SOFT
			var line_font_size := 8 if line_index < primary_lines.size() else 7
			canvas.draw_string(
				font,
				label_rect.position + Vector2(3.0, 9.0 + float(line_index) * label_line_height),
				label_lines[line_index],
				HORIZONTAL_ALIGNMENT_LEFT,
				label_rect.size.x - 6.0,
				line_font_size,
				line_color
			)


func _slot_overlay_rows() -> Array:
	if slot_model.slot_overlay_cache_valid:
		return slot_model.slot_overlay_rows_cache
	slot_overlay_cache_rebuild_count += 1
	var comparison_slots := slot_model.list_slots(true)
	var rows: Array = []
	for slot_value in slot_model.list_slots():
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		var slot_state := slot_model.slot_state(slot, comparison_slots)
		rows.append({
			"slot": slot,
			"editable": slot_model.slot_is_editable(slot),
			"occupied": not slot_model.slot_occupant_records(slot_id).is_empty(),
			"has_warnings": not (slot_state.get("warnings", []) as Array).is_empty(),
			"primary_label": slot_model.slot_primary_label(slot),
		})
	slot_model.slot_overlay_rows_cache = rows
	slot_model.slot_overlay_cache_valid = true
	return slot_model.slot_overlay_rows_cache


func _wrap_slot_label(text: String, font: Font, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var remaining := text
	var safe_width := maxf(8.0, max_width)
	while not remaining.is_empty():
		if font == null or canvas._draw_text_width(remaining, font, font_size) <= safe_width:
			lines.append(remaining)
			break
		var fit_chars := 0
		for length in range(1, remaining.length() + 1):
			if canvas._draw_text_width(remaining.left(length), font, font_size) > safe_width:
				break
			fit_chars = length
		fit_chars = maxi(1, fit_chars)
		var break_chars := fit_chars
		for index in range(fit_chars - 1, 0, -1):
			if "._:-/".contains(remaining.substr(index, 1)):
				break_chars = index + 1
				break
		lines.append(remaining.left(break_chars))
		remaining = remaining.substr(break_chars)
	return lines
