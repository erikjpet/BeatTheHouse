extends RefCounted

const PlacementPanel := preload("res://scripts/ui/pixel_scene/placement_panel.gd")
const PlacementSlots := PlacementPanel.PlacementSlots
const UIArtScript := preload("res://scripts/ui/ui_art.gd")
const PANEL_CONTROL_HEIGHT := PlacementPanel.PANEL_CONTROL_HEIGHT
const PANEL_FILTER_MIN_WIDTH := 96.0
const PANEL_INFO_HEIGHT := 58.0


static func build(panel: PlacementPanel) -> void:
	var canvas := panel.canvas
	var slot_model := panel.slot_model
	var editor := panel.editor
	panel._container = PanelContainer.new()
	panel._container.name = "DeveloperPlacementPanel"
	panel._container.position = Vector2.ONE * PlacementPanel.PANEL_MARGIN
	panel._container.custom_minimum_size = Vector2.ZERO
	panel._container.mouse_filter = Control.MOUSE_FILTER_PASS
	panel._container.clip_contents = true
	panel._container.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#090b18f2")
	panel_style.border_color = Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.82)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel_style.set_content_margin(side, 8.0)
	panel._container.add_theme_stylebox_override("panel", panel_style)
	canvas.add_child(panel._container)

	panel._restore_button = Button.new()
	panel._restore_button.name = "RestoreDeveloperPlacementPanel"
	panel._restore_button.text = "Placement Menu"
	panel._restore_button.custom_minimum_size = Vector2(PlacementPanel.PANEL_RESTORE_MIN_WIDTH, PANEL_CONTROL_HEIGHT)
	panel._restore_button.tooltip_text = "Restore the placement menu. (F2)"
	panel._restore_button.visible = false
	panel._restore_button.pressed.connect(panel._restore)
	canvas.add_child(panel._restore_button)

	panel._panel_shell = VBoxContainer.new()
	panel._panel_shell.name = "DeveloperPlacementPanelShell"
	panel._panel_shell.mouse_filter = Control.MOUSE_FILTER_PASS
	panel._panel_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._panel_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel._panel_shell.add_theme_constant_override("separation", 4)
	panel._container.add_child(panel._panel_shell)

	panel._panel_header = HBoxContainer.new()
	panel._panel_header.name = "DeveloperPlacementPanelHeader"
	panel._panel_header.mouse_filter = Control.MOUSE_FILTER_PASS
	panel._panel_header.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	panel._panel_header.add_theme_constant_override("separation", 6)
	panel._panel_shell.add_child(panel._panel_header)
	var panel_title := Label.new()
	panel_title.name = "DeveloperPlacementPanelTitle"
	panel_title.text = "SLOT PLACEMENT (F1)"
	panel_title.tooltip_text = "Ctrl+Z undoes the latest placement change in this layout."
	panel_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_title.add_theme_color_override("font_color", VisualStyle.CYAN)
	panel._panel_header.add_child(panel_title)
	panel._minimize_button = Button.new()
	panel._minimize_button.name = "MinimizeDeveloperPlacementPanel"
	panel._minimize_button.text = "Hide (F2)"
	panel._minimize_button.custom_minimum_size = Vector2(112.0, PANEL_CONTROL_HEIGHT)
	panel._minimize_button.tooltip_text = "Hide this menu so objects underneath it can be selected. (F2 restores it.)"
	panel._minimize_button.pressed.connect(panel._minimize)
	panel._panel_header.add_child(panel._minimize_button)

	panel._content = MarginContainer.new()
	panel._content.name = "DeveloperPlacementContent"
	panel._content.mouse_filter = Control.MOUSE_FILTER_PASS
	panel._content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel._panel_shell.add_child(panel._content)

	panel._panel_stack = VBoxContainer.new()
	panel._panel_stack.name = "DeveloperPlacementStack"
	panel._panel_stack.mouse_filter = Control.MOUSE_FILTER_PASS
	panel._panel_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._panel_stack.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel._panel_stack.add_theme_constant_override("separation", 4)
	panel._content.add_child(panel._panel_stack)
	var stack := panel._panel_stack

	panel._slot_filter_row = HBoxContainer.new()
	panel._slot_filter_row.name = "SlotFamilyFilters"
	panel._slot_filter_row.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	panel._slot_filter_row.add_theme_constant_override("separation", 4)
	panel._slot_filter_row.visible = canvas.developer_slot_placement_mode
	stack.add_child(panel._slot_filter_row)
	panel._slot_family_button_group = ButtonGroup.new()
	panel._slot_family_button_group.allow_unpress = false
	for family_value in PlacementSlots.SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button := Button.new()
		button.name = "%sSlots" % family.capitalize()
		button.text = "All" if family == "all" else family.capitalize()
		button.toggle_mode = true
		button.button_group = panel._slot_family_button_group
		button.button_pressed = slot_model.family_visible(family)
		button.custom_minimum_size = Vector2(PANEL_FILTER_MIN_WIDTH, PANEL_CONTROL_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_stretch_ratio = 1.0
		button.tooltip_text = "Show every available slot family together." if family == "all" else "Show only %s.* authoring slots." % family
		button.add_theme_color_override("font_color", slot_model.slot_family_color(family))
		button.toggled.connect(panel._on_slot_family_filter_toggled.bind(family))
		panel._slot_filter_buttons[family] = button
		panel._slot_filter_row.add_child(button)

	panel._slot_visibility_row = HBoxContainer.new()
	panel._slot_visibility_row.name = "SlotVisibilityFilters"
	panel._slot_visibility_row.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	panel._slot_visibility_row.add_theme_constant_override("separation", 4)
	panel._slot_visibility_row.visible = canvas.developer_slot_placement_mode
	stack.add_child(panel._slot_visibility_row)
	panel._slot_show_empty_button = CheckBox.new()
	panel._slot_show_empty_button.name = "ShowEmptyCapacity"
	panel._slot_show_empty_button.text = "Empty slots"
	panel._slot_show_empty_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._slot_show_empty_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._slot_show_empty_button.size_flags_stretch_ratio = 1.0
	panel._slot_show_empty_button.button_pressed = slot_model.slot_show_empty_capacity
	panel._slot_show_empty_button.tooltip_text = "Show unused capacity in the active family. Required missing positions stay visible."
	panel._slot_show_empty_button.toggled.connect(canvas.set_developer_slot_show_empty_capacity)
	panel._slot_visibility_row.add_child(panel._slot_show_empty_button)
	panel._slot_show_reserves_button = CheckBox.new()
	panel._slot_show_reserves_button.name = "ShowRuntimeReserves"
	panel._slot_show_reserves_button.text = "Reserves"
	panel._slot_show_reserves_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._slot_show_reserves_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._slot_show_reserves_button.size_flags_stretch_ratio = 1.0
	panel._slot_show_reserves_button.button_pressed = slot_model.slot_show_runtime_reserves
	panel._slot_show_reserves_button.tooltip_text = "Show positions reserved for delivery and other runtime-injected content."
	panel._slot_show_reserves_button.toggled.connect(canvas.set_developer_slot_show_runtime_reserves)
	panel._slot_visibility_row.add_child(panel._slot_show_reserves_button)
	panel._slot_edit_shared_button = CheckBox.new()
	panel._slot_edit_shared_button.name = "EditSharedRoomSlots"
	panel._slot_edit_shared_button.text = "Shared room"
	panel._slot_edit_shared_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._slot_edit_shared_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._slot_edit_shared_button.size_flags_stretch_ratio = 1.0
	panel._slot_edit_shared_button.button_pressed = slot_model.slot_edit_shared_in_scenario
	panel._slot_edit_shared_button.tooltip_text = "Exact scenarios normally lock room-shared fixed, event, reserve, and exit positions. Enable only to deliberately change the base room; doing so resets completion for that room and all of its scenarios."
	panel._slot_edit_shared_button.toggled.connect(canvas.set_developer_slot_edit_shared_in_scenario)
	panel._slot_edit_shared_button.visible = canvas.developer_slot_placement_mode and slot_model.slot_has_active_scenario()
	panel._slot_visibility_row.add_child(panel._slot_edit_shared_button)

	panel._slot_context_label = Label.new()
	panel._slot_context_label.name = "SlotPreviewContext"
	panel._slot_context_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel._slot_context_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	panel._slot_context_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	panel._slot_context_label.custom_minimum_size.y = PANEL_INFO_HEIGHT
	panel._slot_context_label.max_lines_visible = 4
	panel._slot_context_label.visible = canvas.developer_slot_placement_mode
	stack.add_child(panel._slot_context_label)

	panel._label = Label.new()
	panel._label.name = "PlacementSelectionSummary"
	panel._label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel._label.autowrap_mode = TextServer.AUTOWRAP_OFF
	panel._label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	panel._label.custom_minimum_size.y = PANEL_INFO_HEIGHT
	panel._label.max_lines_visible = 4
	panel._label.text = "PLACEMENT\nNo marker selected\nDrag a marker to reposition it.\nLock saves the pending position."
	stack.add_child(panel._label)

	panel._slot_layer_row = HBoxContainer.new()
	panel._slot_layer_row.name = "SlotDrawLayers"
	panel._slot_layer_row.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	panel._slot_layer_row.add_theme_constant_override("separation", 4)
	panel._slot_layer_row.tooltip_text = "Choose whether occupants of this slot draw behind, within, or in front of normal room objects."
	panel._slot_layer_row.visible = canvas.developer_slot_placement_mode
	stack.add_child(panel._slot_layer_row)
	panel._slot_layer_button_group = ButtonGroup.new()
	panel._slot_layer_button_group.allow_unpress = false
	for layer_name_value in ["behind", "standard", "front"]:
		var layer_name := str(layer_name_value)
		var layer_button := Button.new()
		layer_button.name = "%sDrawLayer" % layer_name.capitalize()
		layer_button.text = layer_name.capitalize()
		layer_button.toggle_mode = true
		layer_button.button_group = panel._slot_layer_button_group
		layer_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
		layer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		layer_button.size_flags_stretch_ratio = 1.0
		layer_button.disabled = true
		layer_button.tooltip_text = "%s draw layer (%d). Higher layers appear above lower layers." % [layer_name.capitalize(), int(PlacementSlots.SLOT_DRAW_LAYERS.get(layer_name, 0))]
		layer_button.toggled.connect(panel._on_slot_layer_toggled.bind(layer_name))
		panel._slot_layer_buttons[layer_name] = layer_button
		panel._slot_layer_row.add_child(layer_button)
	var size_label := Label.new()
	size_label.name = "SlotObjectSizeLabel"
	size_label.text = "Size"
	size_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_label.custom_minimum_size = Vector2(34.0, PANEL_CONTROL_HEIGHT)
	size_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel._slot_layer_row.add_child(size_label)
	panel._slot_scale_decrease_button = Button.new()
	panel._slot_scale_decrease_button.name = "DecreaseSlotObjectSize"
	UIArtScript.apply_control_icon(panel._slot_scale_decrease_button, "decrease", "Decrease object size", 18, true)
	panel._slot_scale_decrease_button.custom_minimum_size = Vector2(38.0, PANEL_CONTROL_HEIGHT)
	panel._slot_scale_decrease_button.tooltip_text = "Make the selected slot's object 10% smaller."
	panel._slot_scale_decrease_button.disabled = true
	panel._slot_scale_decrease_button.pressed.connect(panel._adjust_slot_scale.bind(-PlacementSlots.SLOT_OBJECT_SCALE_STEP))
	panel._slot_layer_row.add_child(panel._slot_scale_decrease_button)
	panel._slot_scale_reset_button = Button.new()
	panel._slot_scale_reset_button.name = "ResetSlotObjectSize"
	panel._slot_scale_reset_button.text = "100%"
	panel._slot_scale_reset_button.custom_minimum_size = Vector2(58.0, PANEL_CONTROL_HEIGHT)
	panel._slot_scale_reset_button.tooltip_text = "Current object size. Press to restore 100%."
	panel._slot_scale_reset_button.disabled = true
	panel._slot_scale_reset_button.pressed.connect(panel._apply_slot_scale.bind(1.0))
	panel._slot_layer_row.add_child(panel._slot_scale_reset_button)
	panel._slot_scale_increase_button = Button.new()
	panel._slot_scale_increase_button.name = "IncreaseSlotObjectSize"
	UIArtScript.apply_control_icon(panel._slot_scale_increase_button, "increase", "Increase object size", 18, true)
	panel._slot_scale_increase_button.custom_minimum_size = Vector2(38.0, PANEL_CONTROL_HEIGHT)
	panel._slot_scale_increase_button.tooltip_text = "Make the selected slot's object 10% larger."
	panel._slot_scale_increase_button.disabled = true
	panel._slot_scale_increase_button.pressed.connect(panel._adjust_slot_scale.bind(PlacementSlots.SLOT_OBJECT_SCALE_STEP))
	panel._slot_layer_row.add_child(panel._slot_scale_increase_button)

	var layout_actions := HBoxContainer.new()
	layout_actions.name = "LayoutActions"
	layout_actions.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	layout_actions.add_theme_constant_override("separation", 4)
	stack.add_child(layout_actions)
	panel._layout_save_next_button = Button.new()
	panel._layout_save_next_button.name = "SaveAndLoadNextLayout"
	panel._layout_save_next_button.text = "Save & Load Next Missing"
	panel._layout_save_next_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._layout_save_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._layout_save_next_button.size_flags_stretch_ratio = 1.0
	panel._layout_save_next_button.tooltip_text = "Save this reviewed layout, then immediately generate the next missing environment/scenario layout."
	panel._layout_save_next_button.visible = canvas.developer_slot_placement_mode
	panel._layout_save_next_button.pressed.connect(editor.save_and_load_next_slot_layout)
	layout_actions.add_child(panel._layout_save_next_button)
	panel._layout_save_button = Button.new()
	panel._layout_save_button.name = "SaveCurrentLayout"
	panel._layout_save_button.text = "Save Current Layout"
	panel._layout_save_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._layout_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._layout_save_button.size_flags_stretch_ratio = 1.0
	panel._layout_save_button.tooltip_text = "Save every active slot position for this exact environment and scenario layout, then update completion coverage."
	panel._layout_save_button.visible = canvas.developer_slot_placement_mode
	panel._layout_save_button.pressed.connect(editor.save_current_slot_layout)
	layout_actions.add_child(panel._layout_save_button)

	var actions := HBoxContainer.new()
	actions.name = "PlacementActions"
	actions.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	actions.add_theme_constant_override("separation", 4)
	stack.add_child(actions)
	panel._lock_button = Button.new()
	panel._lock_button.text = "Lock"
	panel._lock_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._lock_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._lock_button.size_flags_stretch_ratio = 1.0
	panel._lock_button.tooltip_text = "Save the current object or four-family slot position."
	panel._lock_button.pressed.connect(editor.lock_active_placement)
	actions.add_child(panel._lock_button)
	var cancel_button := Button.new()
	cancel_button.name = "CancelPlacement"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.size_flags_stretch_ratio = 1.0
	cancel_button.pressed.connect(editor.cancel_active_placement_preview)
	actions.add_child(cancel_button)
	panel._reset_button = Button.new()
	panel._reset_button.text = "Reset"
	panel._reset_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._reset_button.size_flags_stretch_ratio = 1.0
	panel._reset_button.tooltip_text = "Remove the local override for this room/object pair."
	panel._reset_button.pressed.connect(editor.reset_active_placement)
	actions.add_child(panel._reset_button)
	var project_actions := HBoxContainer.new()
	project_actions.name = "ProjectActions"
	project_actions.mouse_filter = Control.MOUSE_FILTER_PASS
	project_actions.custom_minimum_size.y = PANEL_CONTROL_HEIGHT
	project_actions.add_theme_constant_override("separation", 4)
	stack.add_child(project_actions)
	panel._promote_button = Button.new()
	panel._promote_button.name = "SavePlacementToProject"
	panel._promote_button.text = "Save to Project"
	panel._promote_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._promote_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._promote_button.size_flags_stretch_ratio = 1.0
	panel._promote_button.tooltip_text = "Lock the pending position and promote all locked positions into a writable source checkout."
	panel._promote_button.pressed.connect(editor.save_active_placement_to_project)
	panel._promote_button.visible = not PlacementPanel.PersistencePathsScript.distribution_build()
	project_actions.add_child(panel._promote_button)
	panel._export_button = Button.new()
	panel._export_button.name = "ExportPlacementReport"
	panel._export_button.text = "Export Report"
	panel._export_button.custom_minimum_size = Vector2(0.0, PANEL_CONTROL_HEIGHT)
	panel._export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel._export_button.size_flags_stretch_ratio = 1.0
	panel._export_button.tooltip_text = "Lock the pending position and export the complete effective placement authority to a shareable JSON report. Works from an EXE build."
	panel._export_button.pressed.connect(editor.export_active_placement_report)
	project_actions.add_child(panel._export_button)
