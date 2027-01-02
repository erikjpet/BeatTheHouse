extends RefCounted
## Controls for the room placement editor.

const PlacementSlots := preload("res://scripts/ui/pixel_scene/placement_slots.gd")
const PlacementEditor := preload("res://scripts/ui/pixel_scene/placement_editor.gd")
const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")
const PANEL_MARGIN := 8.0
const PANEL_MIN_WIDTH := 320.0
const PANEL_PREFERRED_WIDTH := 552.0
const PANEL_FIXED_HEIGHT := 404.0
const PANEL_RESTORE_MIN_WIDTH := 156.0
const PANEL_FONT_SIZE := 11
const PANEL_CONTROL_HEIGHT := 30.0

var canvas: PixelSceneCanvas
var slot_model: PlacementSlots
var editor: PlacementEditor
var _container: PanelContainer
var _panel_shell: VBoxContainer
var _panel_header: HBoxContainer
var _content: MarginContainer
var _panel_stack: VBoxContainer
var _minimize_button: Button
var _restore_button: Button
var is_minimized := false
var _label: Label
var _lock_button: Button
var _reset_button: Button
var _export_button: Button
var _promote_button: Button
var _layout_save_button: Button
var _layout_save_next_button: Button
var _slot_filter_row: HBoxContainer
var _slot_filter_buttons: Dictionary = {}
var _slot_family_button_group: ButtonGroup
var _slot_visibility_row: HBoxContainer
var _slot_show_empty_button: CheckBox
var _slot_show_reserves_button: CheckBox
var _slot_edit_shared_button: CheckBox
var _slot_context_label: Label
var _slot_layer_row: HBoxContainer
var _slot_layer_buttons: Dictionary = {}
var _slot_layer_button_group: ButtonGroup
var _slot_scale_decrease_button: Button
var _slot_scale_reset_button: Button
var _slot_scale_increase_button: Button
var _panel_layout_queued := false
var panel_update_count := 0


func _init(target: PixelSceneCanvas, slot_model_ref: PlacementSlots, editor_ref: PlacementEditor) -> void:
	canvas = target
	slot_model = slot_model_ref
	editor = editor_ref
	editor.placement_changed.connect(refresh)


func show_slot_controls(enabled: bool) -> void:
	if _slot_filter_row != null:
		_slot_filter_row.visible = enabled
	if _slot_visibility_row != null:
		_slot_visibility_row.visible = enabled
	if _slot_context_label != null:
		_slot_context_label.visible = enabled
	if _slot_layer_row != null:
		_slot_layer_row.visible = enabled


func sync_family_buttons() -> void:
	for family_value in PlacementSlots.SLOT_FILTER_OPTIONS:
		var candidate_family := str(family_value)
		var button_value: Variant = _slot_filter_buttons.get(candidate_family)
		if button_value is BaseButton:
			(button_value as BaseButton).set_pressed_no_signal(slot_model.family_visible(candidate_family))


func sync_slot_filters() -> void:
	if _slot_show_empty_button != null:
		_slot_show_empty_button.set_pressed_no_signal(slot_model.slot_show_empty_capacity)
	if _slot_show_reserves_button != null:
		_slot_show_reserves_button.set_pressed_no_signal(slot_model.slot_show_runtime_reserves)
	if _slot_edit_shared_button != null:
		_slot_edit_shared_button.set_pressed_no_signal(slot_model.slot_edit_shared_in_scenario)


func sync_slot_visibility() -> void:
	sync_family_buttons()
	if _slot_edit_shared_button != null:
		_slot_edit_shared_button.visible = canvas.developer_slot_placement_mode and slot_model.slot_has_active_scenario()
	sync_slot_filters()
	for family_value in PlacementSlots.SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button_value: Variant = _slot_filter_buttons.get(family)
		if button_value is BaseButton:
			var available := family == "all" or slot_model.slot_family_available(family)
			(button_value as BaseButton).visible = available
			(button_value as BaseButton).disabled = not available


func ensure_controls() -> void:
	if _container != null or not BuildIdentity.developer_placement_tools_available():
		return
	load("res://scripts/ui/pixel_scene/placement_controls.gd").build(self)
	_apply_panel_fixed_metrics(_container)
	_apply_panel_fixed_metrics(_restore_button)
	sync_visibility()
	refresh()
	queue_layout()


func _apply_panel_fixed_metrics(node: Node) -> void:
	var control := node as Control
	if control != null and (control is Label or control is BaseButton):
		control.add_theme_font_size_override("font_size", PANEL_FONT_SIZE)
	if control is BaseButton:
		control.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	for child in node.get_children():
		_apply_panel_fixed_metrics(child)


func sync_visibility() -> void:
	var active := canvas._developer_placement_mode_active()
	if not active:
		is_minimized = false
	if _container != null:
		_container.visible = active and not is_minimized
	if _restore_button != null:
		_restore_button.visible = active and is_minimized
	queue_layout()


func _set_panel_minimized(minimized: bool) -> void:
	is_minimized = minimized and canvas._developer_placement_mode_active()
	sync_visibility()


func _minimize() -> void:
	_set_panel_minimized(true)
	if _restore_button != null:
		_restore_button.grab_focus()


func _restore() -> void:
	_set_panel_minimized(false)
	if _minimize_button != null:
		_minimize_button.grab_focus()


func toggle_minimized() -> void:
	if is_minimized:
		_restore()
	else:
		_minimize()


func queue_layout() -> void:
	if _panel_layout_queued or not canvas.is_inside_tree() or not canvas._developer_placement_mode_active():
		return
	_panel_layout_queued = true
	_layout.call_deferred()


func _layout() -> void:
	_panel_layout_queued = false
	if not is_instance_valid(canvas) or not canvas._developer_placement_mode_active() or _container == null \
			or _content == null or _panel_stack == null:
		return
	_apply_panel_fixed_metrics(_container)
	_apply_panel_fixed_metrics(_restore_button)
	var available_size := Vector2(
		maxf(0.0, canvas.size.x - PANEL_MARGIN * 2.0),
		maxf(0.0, canvas.size.y - PANEL_MARGIN * 2.0)
	)
	if available_size.x <= 0.0 or available_size.y <= 0.0:
		return
	if _restore_button != null:
		var restore_size := Vector2(
			minf(PANEL_RESTORE_MIN_WIDTH, available_size.x),
			minf(PANEL_CONTROL_HEIGHT, available_size.y)
		)
		_restore_button.size = restore_size
		_restore_button.position = Vector2(
			maxf(PANEL_MARGIN, canvas.size.x - PANEL_MARGIN - restore_size.x),
			PANEL_MARGIN
		)
	var panel_width := minf(maxf(PANEL_MIN_WIDTH, PANEL_PREFERRED_WIDTH), available_size.x)
	var panel_height := minf(PANEL_FIXED_HEIGHT, available_size.y)
	_container.position = Vector2.ONE * PANEL_MARGIN
	_container.custom_minimum_size = Vector2.ZERO
	_container.size = Vector2(maxf(1.0, panel_width), maxf(1.0, panel_height))


func _on_slot_family_filter_toggled(pressed: bool, family: String) -> void:
	if pressed:
		canvas.set_developer_slot_family_visible(family, true)


func refresh() -> void:
	if _container == null or _label == null:
		return
	panel_update_count += 1
	sync_visibility()
	queue_layout()
	if _layout_save_button != null:
		_layout_save_button.visible = canvas.developer_slot_placement_mode
	var progress := JsonCoerce._copy_dict(canvas.foundation_snapshot.get("developer_placement_progress", {}))
	if _layout_save_next_button != null:
		_layout_save_next_button.visible = canvas.developer_slot_placement_mode and bool(progress.get("practice_session", false))
	if _promote_button != null:
		_promote_button.visible = not PersistencePathsScript.distribution_build()
	show_slot_controls(canvas.developer_slot_placement_mode)
	if canvas.developer_slot_placement_mode:
		_update_slot_panel(progress)
		return
	var object_data := canvas._scene_object(canvas.selected_object_id)
	if object_data.is_empty():
		_label.text = "Placement mode: drag an object; release to keep it. Right-click or Escape cancels. F2 hides this panel."
		_lock_button.disabled = true
		_reset_button.disabled = true
		return
	var identity := editor.placement_identity(object_data)
	var status_text := "unchanged"
	if editor.placement_pending_rect.has_area():
		status_text = "on %s" % editor.placement_surface_id if not editor.placement_surface_id.is_empty() else "free placement"
		if not editor.placement_overlap_ids.is_empty():
			var shown_overlaps := editor.placement_overlap_ids.slice(0, mini(3, editor.placement_overlap_ids.size()))
			status_text += "; overlaps %s" % ", ".join(shown_overlaps)
			if editor.placement_overlap_ids.size() > shown_overlaps.size():
				status_text += " +%d" % (editor.placement_overlap_ids.size() - shown_overlaps.size())
	var target_label := str(identity.get("slot_id", canvas.selected_object_id))
	if not str(identity.get("category", "")).is_empty():
		target_label = "%s category slot %d" % [str(identity.get("category", "")).capitalize(), int(identity.get("category_index", 0)) + 1]
	_label.text = "%s | %s\n%s | %s" % [
		str(canvas.foundation_snapshot.get("archetype_id", canvas.environment_id)),
		str(canvas.foundation_snapshot.get("current_layer_id", canvas.foundation_snapshot.get("layer_id", "main"))),
		target_label,
		status_text,
	]
	_lock_button.disabled = not editor.placement_pending_rect.has_area() or not editor.placement_valid
	_reset_button.disabled = false


func _update_slot_panel(progress: Dictionary) -> void:
	var counts := slot_model.family_counts()
	var review_status := slot_model.review_status(counts)
	_update_slot_filter_labels(counts, review_status)
	var review_ready := bool(review_status.get("ready", false))
	if _layout_save_button != null:
		_layout_save_button.disabled = not review_ready
	if _layout_save_next_button != null:
		_layout_save_next_button.disabled = not review_ready
	var preview_context := slot_model.slot_preview_context()
	if _slot_context_label != null:
		var context_name := str(preview_context.get("label", "No active scenario")).trim_prefix("Active preview: ")
		var layout_id := str(progress.get("layout_id", "")).strip_edges()
		if not layout_id.is_empty():
			context_name = layout_id
		var context_lines: Array[String] = ["CONTEXT | %s" % context_name]
		if slot_model.slot_has_active_scenario():
			if slot_model.slot_edit_shared_in_scenario:
				context_lines.append("SCOPE | Scenario + shared room (room progress resets)")
			else:
				context_lines.append("SCOPE | Scenario slots; shared room is locked")
		else:
			context_lines.append("SCOPE | Shared room; applies to every scenario")
		var reviewed_families: Array = review_status.get("reviewed", [])
		var missing_review_families: Array = review_status.get("missing", [])
		var review_line := "REVIEW | READY | %s" % ", ".join(reviewed_families)
		if not missing_review_families.is_empty():
			review_line = "REVIEW | TODO | %s" % ", ".join(missing_review_families)
		var overlap_summary := slot_model.slot_overlap_summary()
		var issue_parts: Array[String] = []
		var active_overlap_count := int(overlap_summary.get("active_count", 0))
		if active_overlap_count > 0:
			issue_parts.append("%d active overlap(s)" % active_overlap_count)
		var alternative_overlap_count := int(overlap_summary.get("alternative_count", 0))
		if alternative_overlap_count > 0:
			issue_parts.append("%d allowed alternative(s)" % alternative_overlap_count)
		var hidden_detail_count := int(counts["all"]["total"]) - int(counts["all"]["visible"])
		if hidden_detail_count > 0:
			issue_parts.append("%d hidden marker(s)" % hidden_detail_count)
		if not issue_parts.is_empty():
			review_line += " | %s" % ", ".join(issue_parts)
		context_lines.append(review_line)
		var progress_line := "PROGRESS | Local draft"
		if not progress.is_empty():
			var saved_label := "SAVED" if bool(progress.get("saved", false)) else "NOT SAVED"
			progress_line = "PROGRESS | %s | %d/%d saved | %d left" % [
				saved_label,
				int(progress.get("saved_layout_count", 0)),
				int(progress.get("expected_layout_count", 0)),
				int(progress.get("missing_layout_count", 0)),
			]
			var next_missing := str(progress.get("next_missing_layout_id", "")).strip_edges()
			if not next_missing.is_empty() and not bool(progress.get("complete", false)):
				progress_line += " | Next: %s" % next_missing
		context_lines.append(progress_line)
		_slot_context_label.text = "\n".join(context_lines)
		_slot_context_label.tooltip_text = "\n".join(context_lines)
	var family := slot_model.slot_active_family()
	var family_counts: Dictionary = counts[family]
	var count_summary := "%s %d/%d shown" % [
		family.capitalize(),
		int(family_counts.get("visible", 0)),
		int(family_counts.get("total", 0)),
	]
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	var showing_hover := false
	if slot.is_empty():
		slot = slot_model.by_id(slot_model.slot_hovered_id)
		showing_hover = not slot.is_empty()
	if slot.is_empty():
		_sync_slot_layer_buttons({}, false)
		_sync_slot_scale_buttons({}, false)
		var visibility_summary := "Occupied slots"
		if slot_model.slot_show_empty_capacity:
			visibility_summary = "Empty slots shown"
		if slot_model.slot_show_runtime_reserves:
			visibility_summary += " | Reserves shown"
		_label.text = "SELECTION | %s\nNo slot selected\n%s\nHover or drag a marker to inspect it." % [count_summary, visibility_summary]
		_label.tooltip_text = "Select or drag a visible slot marker to inspect and reposition it."
		_lock_button.disabled = true
		_reset_button.disabled = true
		return
	var slot_id := str(slot.get("id", slot_model.slot_selected_id))
	family = slot_model.slot_family(slot)
	var scope_label := "SCENARIO-LOCAL" if slot_model.slot_scope(slot) == "scenario_local" else "ROOM-SHARED"
	var editable := slot_model.slot_is_editable(slot)
	_sync_slot_layer_buttons(slot, not showing_hover and editable)
	_sync_slot_scale_buttons(slot, not showing_hover and editable)
	var kind := str(slot.get("kind", family))
	var placement_class := str(slot.get("footprint_class", "unknown"))
	var support := str(slot.get("support_id", "free"))
	var occupants := slot_model.slot_occupants(slot_id)
	var primary_label := slot_model.slot_primary_label(slot)
	var occupancy := "Empty capacity" if occupants.is_empty() else "Occupant: %s" % ", ".join(occupants)
	var known_claimants := slot_model.slot_claimant_labels(slot)
	var slot_state := slot_model.slot_state(slot)
	var requirement := "required" if bool(slot_state.get("required", false)) else "optional capacity"
	if slot_model.slot_is_runtime_reserve(slot):
		var reserve_reason := slot_model.slot_reserve_reason(slot)
		requirement = "runtime reserve" if reserve_reason.is_empty() else "runtime reserve: %s" % reserve_reason
	var warnings: Array = slot_state.get("warnings", [])
	var status_text := "hover preview" if showing_hover else "unchanged"
	var draw_layer_label := slot_model.slot_draw_layer_label(slot_model.slot_draw_layer(slot))
	var object_scale_percent := int(round(slot_model.slot_object_scale(slot) * 100.0))
	if slot_model.slot_pending_rect.has_area():
		status_text = "position %.0f, %.0f" % [editor.slot_pending_position.x, editor.slot_pending_position.y]
		if not editor.slot_overlap_ids.is_empty():
			status_text += "; %s overlap: %s" % [
				"blocked route" if not editor.slot_valid else "advisory",
				", ".join(editor.slot_overlap_ids.slice(0, mini(3, editor.slot_overlap_ids.size()))),
			]
	if not warnings.is_empty():
		status_text += "; WARNING: %s" % "; ".join(warnings)
	if slot_model.slot_contains_object(slot_id, "travel:leave"):
		status_text += "; drag to move / double-click or Enter to use"
	_label.text = "%s | %s | %s\n%s\n%s | %s | %s\n%s | %s | Size: %d%% | %s | %s" % [
		str(canvas.foundation_snapshot.get("archetype_id", canvas.environment_id)),
		str(canvas.foundation_snapshot.get("current_layer_id", canvas.foundation_snapshot.get("layer_id", "main"))),
		count_summary,
		primary_label,
		slot_id,
		"%s%s" % [scope_label, " / LOCKED" if not editable else ""],
		"%s / %s" % [family if kind == family else "%s:%s" % [family, kind], placement_class],
		occupancy,
		"Layer: %s" % draw_layer_label,
		object_scale_percent,
		requirement,
		status_text,
	]
	var tooltip_lines: Array[String] = [
		primary_label,
		"Slot: %s" % slot_id,
		"Scope: %s" % scope_label,
		"Class: %s | Support: %s" % [placement_class, support],
		"Draw layer: %s" % draw_layer_label,
		"Object size: %d%%" % object_scale_percent,
		occupancy,
		"Status: %s" % status_text,
	]
	if not known_claimants.is_empty():
		tooltip_lines.append("Known roles: %s" % ", ".join(known_claimants))
	_label.tooltip_text = "\n".join(tooltip_lines)
	_lock_button.disabled = showing_hover or not editable or not slot_model.slot_pending_rect.has_area() or not editor.slot_valid
	_reset_button.disabled = showing_hover or not editable


func _adjust_slot_scale(delta: float) -> void:
	var slot := slot_model.by_id(slot_model.slot_selected_id)
	if not slot.is_empty():
		_apply_slot_scale(slot_model.slot_object_scale(slot) + delta)


func _apply_slot_scale(scale: float) -> void:
	if not editor.set_slot_scale(scale):
		var slot := slot_model.by_id(slot_model.slot_selected_id)
		_sync_slot_scale_buttons(slot, slot_model.slot_is_editable(slot))


func _on_slot_layer_toggled(pressed: bool, layer_name: String) -> void:
	if not pressed or not PlacementSlots.SLOT_DRAW_LAYERS.has(layer_name):
		return
	if not editor.set_slot_layer(int(PlacementSlots.SLOT_DRAW_LAYERS[layer_name])):
		var slot := slot_model.by_id(slot_model.slot_selected_id)
		_sync_slot_layer_buttons(slot, slot_model.slot_is_editable(slot))


func _sync_slot_layer_buttons(slot: Dictionary, editable: bool) -> void:
	var active_layer := slot_model.slot_draw_layer(slot) if not slot.is_empty() else 99
	for layer_name_value in PlacementSlots.SLOT_DRAW_LAYERS.keys():
		var layer_name := str(layer_name_value)
		var button_value: Variant = _slot_layer_buttons.get(layer_name)
		if not (button_value is BaseButton):
			continue
		var button := button_value as BaseButton
		button.disabled = slot.is_empty() or not editable
		button.set_pressed_no_signal(active_layer == int(PlacementSlots.SLOT_DRAW_LAYERS.get(layer_name, 0)))


func _sync_slot_scale_buttons(slot: Dictionary, editable: bool) -> void:
	var has_slot := not slot.is_empty()
	var scale := slot_model.slot_object_scale(slot) if has_slot else 1.0
	if _slot_scale_decrease_button != null:
		_slot_scale_decrease_button.disabled = not has_slot or not editable or scale <= PlacementSlots.SLOT_OBJECT_SCALE_MIN + 0.001
	if _slot_scale_increase_button != null:
		_slot_scale_increase_button.disabled = not has_slot or not editable or scale >= PlacementSlots.SLOT_OBJECT_SCALE_MAX - 0.001
	if _slot_scale_reset_button != null:
		_slot_scale_reset_button.text = "%d%%" % int(round(scale * 100.0))
		_slot_scale_reset_button.disabled = not has_slot or not editable or is_equal_approx(scale, 1.0)


func _update_slot_filter_labels(family_counts: Dictionary, review: Dictionary) -> void:
	var required_review_families: Array = review["required"]
	var reviewed: Array = review["reviewed"]
	var family_labels := {
		"fixed": "Fixed",
		"event": "Events",
		"scenario": "Scenario",
		"exit": "Exits",
		"all": "All",
	}
	for family_value in PlacementSlots.SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button_value: Variant = _slot_filter_buttons.get(family)
		if not (button_value is BaseButton):
			continue
		var available := family == "all" or slot_model.slot_family_available(family)
		(button_value as BaseButton).visible = available
		(button_value as BaseButton).disabled = not available
		var counts: Dictionary = family_counts[family]
		var review_status := "All available families" if family == "all" else "Optional"
		if family != "all" and required_review_families.has(family):
			review_status = "Reviewed" if reviewed.has(family) else "TODO"
		(button_value as BaseButton).text = str(family_labels.get(family, family.capitalize()))
		(button_value as BaseButton).tooltip_text = "%s slots: %d/%d shown. Review: %s." % [
			family.capitalize(),
			int(counts.get("visible", 0)),
			int(counts.get("total", 0)),
			review_status,
		]
