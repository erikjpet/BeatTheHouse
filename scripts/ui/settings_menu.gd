class_name SettingsMenu
extends VBoxContainer

# Settings screen with apply/cancel draft semantics. It owns accessibility,
# display/audio/gameplay preferences and launches the game/environment libraries;
# persistent writes remain in UserSettings and the host.

signal back_requested
signal cancel_requested
signal settings_applied
signal reset_tips_requested
signal copy_diagnostics_requested
signal open_save_folder_requested
signal game_library_requested
signal environment_library_requested
signal booster_box_requested(series: String)

const TicketSeries := preload("res://scripts/core/scratch_pack_series.gd")
const SupportDiagnosticsScript := preload("res://scripts/ui/support_diagnostics.gd")
const UserSettingsScript := preload("res://scripts/core/user_settings.gd")
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")

const WINDOW_MODE_LABELS := ["Windowed", "Fullscreen", "Borderless"]
const TEXT_SIZE_LABELS := ["Small", "Normal", "Large"]
const DRUNK_EFFECT_LABELS := ["Wavy Distortion", "Classic Overlay"]
const ACCESSIBILITY_BASE_FONT_META := "accessibility_base_font_size"
const ACCESSIBILITY_BASE_MIN_SIZE_META := "accessibility_base_min_size"
const ACCESSIBILITY_BASE_COLOR_META := "accessibility_base_font_color"
const CHECK_LABEL_META := &"settings_check_label"
const DEFAULT_SETTINGS_FONT_SIZE := 13

var settings: UserSettings
var draft: UserSettings

var status: Label
var resolution: OptionButton
var mode: OptionButton
var vsync: CheckBox
var master: HSlider
var master_text: Label
var music: HSlider
var music_text: Label
var sfx: HSlider
var sfx_text: Label
var audio_calm: CheckBox
var ui: HSlider
var ui_text: Label
var text_size: OptionButton
var reduce_motion: CheckBox
var drunk_effect: OptionButton
var high_contrast: CheckBox
var play_on_small_screen: CheckBox
var coach_tips: CheckBox
var object_labels_and_borders: CheckBox
var reset_tips: Button
var copy_diagnostics: Button
var open_save_folder: Button
var haptics_note: Label
var game_library: Button
var environment_library: Button
var booster_collection: OptionButton
var add_booster_box: Button
var developer_placement_mode: CheckBox
var developer_slot_placement_mode: CheckBox
var body_scroll: ScrollContainer
var back_button: Button
var defaults_button: Button
var apply_button: Button
var focus_controls: Array[Control] = []
var previous_focus_owner: Control
var draft_committed := false
var recovery_banner_message := ""
var responsive_rows: Array[BoxContainer] = []
var responsive_labels: Array[Label] = []
var action_row: BoxContainer


# Stores the settings object and builds the view.
func setup(p_settings: UserSettings) -> void:
	settings = p_settings
	draft = UserSettingsScript.new()
	_build()


# Opens the menu with a fresh draft.
func open() -> void:
	var viewport := get_viewport()
	previous_focus_owner = viewport.gui_get_focus_owner() if viewport != null else null
	draft.from_dict(settings.to_dict())
	draft_committed = false
	status.text = recovery_banner_message
	_sync()
	visible = true
	call_deferred("_focus_first_setting")


# Creates all settings controls.
func _build() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var heading := Label.new()
	heading.text = "Settings"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)

	body_scroll = ScrollContainer.new()
	body_scroll.custom_minimum_size = Vector2.ZERO
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.follow_focus = true
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body_scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	body_scroll.add_child(box)

	_section(box, "Video")
	resolution = _option(box, "Resolution", _res_labels())
	resolution.item_selected.connect(_on_resolution)
	mode = _option(box, "Window Mode", WINDOW_MODE_LABELS)
	mode.item_selected.connect(_on_mode)
	vsync = _check(box, "VSync")
	vsync.toggled.connect(_on_vsync)

	_section(box, "Audio")
	var master_row := _slider(box, "Master Volume")
	master = master_row["slider"]
	master_text = master_row["text"]
	master.value_changed.connect(_on_master)
	var music_row := _slider(box, "Music Volume")
	music = music_row["slider"]
	music_text = music_row["text"]
	music.value_changed.connect(_on_music)
	var sfx_row := _slider(box, "SFX Volume")
	sfx = sfx_row["slider"]
	sfx_text = sfx_row["text"]
	sfx.value_changed.connect(_on_sfx)
	audio_calm = _check(box, "Calmer Music")
	audio_calm.toggled.connect(_on_audio_calm)

	_section(box, "Interface")
	play_on_small_screen = _check(box, "Play on small screen")
	play_on_small_screen.tooltip_text = "Larger controls and touch targets for phones and tablets."
	play_on_small_screen.toggled.connect(_on_play_on_small_screen)
	_note(box, "Enlarges controls and tap areas for phone or tablet play. Disabled by default.")
	coach_tips = _check(box, "Coach tips")
	coach_tips.tooltip_text = "Show one-time dealer advice during normal runs."
	coach_tips.toggled.connect(_on_coach_tips)
	reset_tips = _button("Reset tips")
	reset_tips.tooltip_text = "Show first-time coach tips again."
	reset_tips.pressed.connect(_on_reset_tips)
	box.add_child(reset_tips)
	object_labels_and_borders = _check(box, "Room object guides")
	object_labels_and_borders.tooltip_text = "A filled teal dot marks an available action. A silver ring marks an object you can inspect."
	object_labels_and_borders.toggled.connect(_on_object_labels_and_borders)
	var ui_row := _slider(box, "UI Scale", 85, 130, 5)
	ui = ui_row["slider"]
	ui_text = ui_row["text"]
	ui.value_changed.connect(_on_ui)
	text_size = _option(box, "Text Size", TEXT_SIZE_LABELS)
	text_size.item_selected.connect(_on_text_size)
	high_contrast = _check(box, "High Contrast")
	high_contrast.toggled.connect(_on_high_contrast)
	drunk_effect = _option(box, "Drunk Effect", DRUNK_EFFECT_LABELS)
	drunk_effect.item_selected.connect(_on_drunk_effect)
	reduce_motion = _check(box, "Reduce Motion")
	reduce_motion.toggled.connect(_on_reduce_motion)
	haptics_note = _note(box, "Haptics are not used by this demo's input stack.")

	_section(box, "Support")
	_note(box, "Build and save status for support.")
	copy_diagnostics = _button("Copy diagnostics")
	copy_diagnostics.pressed.connect(copy_diagnostics_requested.emit)
	box.add_child(copy_diagnostics)
	open_save_folder = _button("Open save folder")
	open_save_folder.visible = SupportDiagnosticsScript.desktop_platform(OS.get_name())
	open_save_folder.pressed.connect(open_save_folder_requested.emit)
	box.add_child(open_save_folder)

	_section(box, "Developer")
	developer_placement_mode = _check(box, "Environment placement mode")
	developer_placement_mode.tooltip_text = "Select and move particular spawned room objects."
	developer_placement_mode.toggled.connect(_on_developer_placement_mode)
	developer_slot_placement_mode = _check(box, "Environment slot placement mode")
	developer_slot_placement_mode.tooltip_text = "Show, filter, and move fixed, event, scenario, and exit slots, including empty slots."
	developer_slot_placement_mode.toggled.connect(_on_developer_slot_placement_mode)
	game_library = _button("Game Library (Debug)")
	game_library.tooltip_text = "Open the internal table-game practice library."
	game_library.pressed.connect(game_library_requested.emit)
	box.add_child(game_library)
	environment_library = _button("Environment Library (Debug)")
	environment_library.tooltip_text = "Spawn any environment, scenario, and town-condition combination."
	environment_library.pressed.connect(environment_library_requested.emit)
	box.add_child(environment_library)
	booster_collection = _option(box, "Booster collection", [])
	booster_collection.accessibility_name = "Booster collection"
	for series: String in TicketSeries.SETS:
		booster_collection.add_item(TicketSeries.name_of(series))
		booster_collection.set_item_metadata(booster_collection.item_count - 1, series)
	add_booster_box = _button("Add booster box")
	add_booster_box.tooltip_text = "Place one sealed booster box on your home ticket shelf."
	booster_collection.get_parent().add_child(add_booster_box)
	add_booster_box.pressed.connect(func():
		booster_box_requested.emit(str(booster_collection.get_selected_metadata())))
	var audition := _button("Audition pack and scratch sounds")
	audition.pressed.connect(_open_foley_audition)
	box.add_child(audition)

	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)

	action_row = BoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	add_child(action_row)

	back_button = _button("Back")
	back_button.pressed.connect(_request_cancel)
	action_row.add_child(back_button)

	defaults_button = _button("Restore Defaults")
	defaults_button.pressed.connect(_on_defaults)
	action_row.add_child(defaults_button)

	apply_button = _button("Apply")
	apply_button.pressed.connect(_on_apply)
	action_row.add_child(apply_button)
	_cache_focus_controls()
	for control in focus_controls:
		control.focus_entered.connect(Callable(self, "_ensure_focused_control_visible").bind(control))
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_on_layout_resized)
	_apply_accessibility_settings()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_request_cancel()
		get_viewport().set_input_as_handled()
		return
	if _trap_focus_navigation(event):
		get_viewport().set_input_as_handled()


func _trap_focus_navigation(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo or (event as InputEventKey).keycode != KEY_TAB:
		return false
	var available: Array[Control] = []
	for control in focus_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE and (not control is BaseButton or not (control as BaseButton).disabled):
			available.append(control)
	if available.is_empty():
		return true
	var current := get_viewport().gui_get_focus_owner()
	var index := available.find(current)
	var direction := -1 if (event as InputEventKey).shift_pressed else 1
	available[posmod(index + direction, available.size())].grab_focus()
	return true


func _cache_focus_controls() -> void:
	focus_controls.clear()
	for node in find_children("*", "Control", true, false):
		if node is Control and (node as Control).focus_mode != Control.FOCUS_NONE:
			focus_controls.append(node as Control)


func _focus_first_setting() -> void:
	if visible and not focus_controls.is_empty() and is_instance_valid(focus_controls[0]):
		focus_controls[0].grab_focus()


func _ensure_focused_control_visible(control: Control) -> void:
	if body_scroll != null and is_instance_valid(control) and body_scroll.is_ancestor_of(control):
		body_scroll.ensure_control_visible(control)


func set_support_status(message: String) -> void:
	if status != null:
		status.text = message


func action_buttons() -> Array:
	return [back_button, defaults_button, apply_button]


func _on_visibility_changed() -> void:
	if not visible:
		call_deferred("_restore_previous_focus")


func _restore_previous_focus() -> void:
	if is_instance_valid(previous_focus_owner) and previous_focus_owner.is_visible_in_tree():
		previous_focus_owner.grab_focus()
	previous_focus_owner = null


func _request_cancel() -> void:
	discard_draft()
	cancel_requested.emit()
	back_requested.emit()


func discard_draft() -> void:
	if settings == null or draft == null:
		return
	draft.from_dict(settings.to_dict())
	draft_committed = false
	_apply_accessibility_settings()


# Adds a visual section heading.
func _section(parent: Control, text: String) -> void:
	parent.add_child(HSeparator.new())
	var label := Label.new()
	label.text = text
	parent.add_child(label)


# Adds a labeled option row.
func _option(parent: Control, label_text: String, items: Array) -> OptionButton:
	var row := _row(parent, label_text)
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		option.add_item(str(item))
	row.add_child(option)
	return option


# Adds a checkbox row.
func _check(parent: Control, text: String) -> CheckBox:
	var check := CheckBox.new()
	check.set_meta(CHECK_LABEL_META, text)
	check.text = "[ ] %s" % text
	check.custom_minimum_size = Vector2(0, 44)
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.toggled.connect(_on_check_visual_toggled.bind(check))
	parent.add_child(check)
	return check


# The locked Web theme does not provide visible CheckBox icons. Keep an
# explicit text indicator so every toggle has an obvious hit target and state.
func _on_check_visual_toggled(enabled: bool, check: CheckBox) -> void:
	_update_check_label(check, enabled)


func _update_check_label(check: CheckBox, enabled: bool) -> void:
	if check == null:
		return
	var label := str(check.get_meta(CHECK_LABEL_META, check.text))
	check.text = "%s %s" % ["[X]" if enabled else "[ ]", label]


# Adds a non-interactive release note for intentionally unsupported settings.
func _note(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", VisualStyleScript.color("cyan_2"))
	parent.add_child(label)
	return label


# Adds a slider row with a value label.
func _slider(parent: Control, label_text: String, min_value: float = 0, max_value: float = 100, step: float = 1) -> Dictionary:
	var row := _row(parent, label_text)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var text := Label.new()
	text.custom_minimum_size = Vector2(58, 0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)

	return {
		"slider": slider,
		"text": text,
	}


# Creates the label portion shared by option and slider rows.
func _row(parent: Control, label_text: String) -> BoxContainer:
	var row := BoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	responsive_rows.append(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	responsive_labels.append(label)
	return row


func _on_layout_resized() -> void:
	if is_inside_tree():
		apply_viewport_layout(get_viewport_rect().size)


# Stacked rows and a persistent stacked footer keep every setting and action
# reachable at large phone text sizes. Wide layouts retain their authored rows.
func apply_viewport_layout(viewport_size: Vector2) -> void:
	var narrow := viewport_size.x > 0.0 and viewport_size.x < 560.0
	for row in responsive_rows:
		row.vertical = narrow
	for label in responsive_labels:
		label.custom_minimum_size.x = 0.0 if narrow else 170.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
	for control in focus_controls:
		# Scroll offsets and container placements use whole pixels. Fractional
		# scaled minima can leave a control bottom outside ensure-visible.
		# Preserve the unscaled metadata used on the next accessibility pass.
		if control is BaseButton or control is HSlider:
			control.custom_minimum_size.y = ceilf(control.custom_minimum_size.y)
		if control is Button:
			control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
		if control is OptionButton:
			control.fit_to_longest_item = not narrow
	if action_row != null:
		action_row.vertical = narrow


func _open_foley_audition() -> void:
	var window := Window.new()
	window.title = "Roadside Lottery · Sound audition"
	window.transient = true
	window.exclusive = true
	window.visible = false
	add_child(window)
	var scene = load("res://scenes/roadside_foley.tscn").instantiate()
	scene.reduced = draft.reduce_motion
	window.add_child(scene)
	window.close_requested.connect(window.queue_free)
	window.popup_centered(Vector2i(get_viewport_rect().size*0.94).min(Vector2i(1050,655)))


# Creates a standard settings action button.
func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


# Copies draft values into the controls.
func _sync() -> void:
	resolution.select(draft.resolution_index())
	mode.select(draft.mode_index())
	vsync.button_pressed = draft.vsync_enabled
	master.value = roundi(draft.master_volume * 100.0)
	music.value = roundi(draft.music_volume * 100.0)
	sfx.value = roundi(draft.sfx_volume * 100.0)
	audio_calm.button_pressed = draft.audio_calm
	play_on_small_screen.button_pressed = draft.play_on_small_screen
	coach_tips.button_pressed = draft.coach_tips_enabled
	object_labels_and_borders.button_pressed = draft.object_labels_and_borders_enabled
	ui.value = roundi(draft.ui_scale * 100.0)
	text_size.select(draft.text_index())
	high_contrast.button_pressed = draft.high_contrast
	drunk_effect.select(draft.drunk_effect_index())
	reduce_motion.button_pressed = draft.reduce_motion
	developer_placement_mode.button_pressed = draft.developer_placement_mode
	developer_slot_placement_mode.button_pressed = draft.developer_slot_placement_mode
	for check in [vsync, audio_calm, play_on_small_screen, coach_tips, object_labels_and_borders, high_contrast, reduce_motion, developer_placement_mode, developer_slot_placement_mode]:
		_update_check_label(check, check.button_pressed)
	_labels()
	_apply_accessibility_settings()


# Reconciles a live F1 placement-mode change without discarding other draft
# settings that may currently be open and unsaved.
func sync_developer_slot_placement_mode(enabled: bool) -> void:
	if settings != null:
		settings.developer_slot_placement_mode = enabled
		if enabled:
			settings.developer_placement_mode = false
	if draft != null:
		draft.developer_slot_placement_mode = enabled
		if enabled:
			draft.developer_placement_mode = false
	if developer_slot_placement_mode != null:
		developer_slot_placement_mode.set_pressed_no_signal(enabled)
		_update_check_label(developer_slot_placement_mode, enabled)
	if enabled and developer_placement_mode != null:
		developer_placement_mode.set_pressed_no_signal(false)
		_update_check_label(developer_placement_mode, false)


# Updates percentage text beside sliders.
func _labels() -> void:
	master_text.text = "%d%%" % int(master.value)
	music_text.text = "%d%%" % int(music.value)
	sfx_text.text = "%d%%" % int(sfx.value)
	ui_text.text = "%d%%" % int(ui.value)


# Saves the draft and applies it live.
func _save(message: String) -> void:
	# Commit the draft to disk and the live engine.
	settings.from_dict(draft.to_dict())
	settings.apply()
	VisualStyleScript.set_high_contrast_enabled(settings.high_contrast)
	draft_committed = true
	var error: Error = settings.save()
	settings_applied.emit()
	recovery_banner_message = ""
	status.text = message if error == OK else "Settings applied, but could not be saved."
	_apply_accessibility_settings()


# Applies current draft settings.
func _on_apply() -> void:
	apply_draft()


# Debug-library launchers are part of this settings screen. Committing the
# draft before navigation prevents a just-enabled placement mode from being
# silently discarded when the overlay closes.
func apply_draft(message: String = "Settings saved.") -> void:
	_save(message)


# Restores defaults and applies them.
func _on_defaults() -> void:
	draft.reset()
	_sync()
	_save("Defaults restored.")


# Updates draft resolution from the selected option.
func _on_resolution(index: int) -> void:
	draft.set_resolution(index)


# Updates draft window mode from the selected option.
func _on_mode(index: int) -> void:
	draft.set_mode(index)


# Updates draft VSync state.
func _on_vsync(enabled: bool) -> void:
	draft.vsync_enabled = enabled


# Updates draft master volume.
func _on_master(value: float) -> void:
	_set_percent("master_volume", value)


# Updates draft music volume.
func _on_music(value: float) -> void:
	_set_percent("music_volume", value)


# Updates draft sound effect volume.
func _on_sfx(value: float) -> void:
	_set_percent("sfx_volume", value)


func _on_audio_calm(enabled: bool) -> void:
	draft.audio_calm = enabled


func _on_play_on_small_screen(enabled: bool) -> void:
	draft.play_on_small_screen = enabled
	_apply_accessibility_settings()


func _on_coach_tips(enabled: bool) -> void:
	draft.coach_tips_enabled = enabled


func _on_object_labels_and_borders(enabled: bool) -> void:
	draft.object_labels_and_borders_enabled = enabled


func _on_reset_tips() -> void:
	reset_tips_requested.emit()
	status.text = "Coach tips reset."


# Updates draft UI scale.
func _on_ui(value: float) -> void:
	_set_percent("ui_scale", value)


# Applies one percent-based slider to the draft and refreshes its label.
func _set_percent(property_name: String, value: float) -> void:
	draft.set(property_name, value / 100.0)
	_labels()


# Updates draft text size.
func _on_text_size(index: int) -> void:
	draft.set_text(index)
	_apply_accessibility_settings()


# Updates draft high-contrast palette state.
func _on_high_contrast(enabled: bool) -> void:
	draft.high_contrast = enabled


# Updates draft drunk visual style.
func _on_drunk_effect(index: int) -> void:
	draft.set_drunk_effect(index)


# Updates draft reduce-motion state.
func _on_reduce_motion(enabled: bool) -> void:
	draft.reduce_motion = enabled


func _on_developer_placement_mode(enabled: bool) -> void:
	draft.developer_placement_mode = enabled
	if enabled:
		draft.developer_slot_placement_mode = false
		if developer_slot_placement_mode != null:
			developer_slot_placement_mode.set_pressed_no_signal(false)
			_update_check_label(developer_slot_placement_mode, false)


func _on_developer_slot_placement_mode(enabled: bool) -> void:
	draft.developer_slot_placement_mode = enabled
	if enabled:
		draft.developer_placement_mode = false
		if developer_placement_mode != null:
			developer_placement_mode.set_pressed_no_signal(false)
			_update_check_label(developer_placement_mode, false)


func current_settings_snapshot() -> Dictionary:
	var active_settings: UserSettings = draft if visible and draft != null else settings
	if active_settings == null:
		return {}
	return {
		"visible": visible,
		"status": status.text if status != null else recovery_banner_message,
		"ui_scale": float(active_settings.ui_scale),
		"text_size": str(active_settings.text_size),
		"text_scale": float(active_settings.text_scale()),
		"reduce_motion": bool(active_settings.reduce_motion),
		"audio_calm": bool(active_settings.audio_calm),
		"drunk_effect_mode": str(active_settings.drunk_effect_mode),
		"high_contrast": bool(active_settings.high_contrast),
		"play_on_small_screen": bool(active_settings.play_on_small_screen),
		"coach_tips_enabled": bool(active_settings.coach_tips_enabled),
		"object_labels_and_borders_enabled": bool(active_settings.object_labels_and_borders_enabled),
		"developer_placement_mode": bool(active_settings.developer_placement_mode),
		"developer_slot_placement_mode": bool(active_settings.developer_slot_placement_mode),
		"reset_tips_available": reset_tips != null and not reset_tips.disabled,
		"haptics_supported": false,
		"haptics_cut_reason": UserSettingsScript.HAPTICS_CUT_REASON,
	}


func set_recovery_banner(outcome: Dictionary) -> void:
	var code := str(outcome.get("code", ""))
	if code == "recovered_defaults":
		recovery_banner_message = "Settings could not be read. Safe defaults were restored; the original file was preserved."
	elif code == "io_error":
		recovery_banner_message = "Settings could not be read. Safe defaults are active; check file access before saving."
	else:
		recovery_banner_message = ""
	if status != null:
		status.text = recovery_banner_message


# Builds human-readable resolution labels.
func _res_labels() -> Array:
	var labels: Array = []
	for size in UserSettings.RESOLUTIONS:
		labels.append("%d x %d" % [size.x, size.y])
	return labels


func _apply_accessibility_settings() -> void:
	var active_settings: UserSettings = draft if draft != null else settings
	var font_scale := 1.0
	var control_scale := 1.0
	var high_contrast_enabled := false
	if active_settings != null:
		font_scale = clampf(float(active_settings.text_scale()) * float(active_settings.ui_scale), 0.86, 1.35)
		control_scale = clampf(float(active_settings.ui_scale), 0.90, 1.18)
		if active_settings.play_on_small_screen:
			font_scale = minf(1.5, font_scale * SmallScreenPolicyScript.FONT_SCALE)
			control_scale = maxf(control_scale, SmallScreenPolicyScript.CONTROL_SCALE)
		high_contrast_enabled = bool(active_settings.high_contrast)
	_apply_accessibility_to_node(self, font_scale, control_scale, high_contrast_enabled)
	# setup builds the menu before the host attaches it. The host supplies its
	# viewport after attachment; detached controls have no viewport to query.
	if is_inside_tree():
		apply_viewport_layout(get_viewport_rect().size)


func _apply_accessibility_to_node(node: Node, font_scale: float, control_scale: float, high_contrast_enabled: bool) -> void:
	var control := node as Control
	if control != null:
		_apply_accessibility_font(control, font_scale)
		_apply_accessibility_minimum_size(control, control_scale)
		_apply_accessibility_colors(control, high_contrast_enabled)
	for child in node.get_children():
		_apply_accessibility_to_node(child, font_scale, control_scale, high_contrast_enabled)


func _apply_accessibility_font(control: Control, font_scale: float) -> void:
	if not _control_uses_text(control):
		return
	if not control.has_meta(ACCESSIBILITY_BASE_FONT_META):
		var base_size := DEFAULT_SETTINGS_FONT_SIZE
		if control.has_theme_font_size_override("font_size"):
			base_size = control.get_theme_font_size("font_size")
		control.set_meta(ACCESSIBILITY_BASE_FONT_META, base_size)
	var stored: Variant = control.get_meta(ACCESSIBILITY_BASE_FONT_META)
	var base_font_size := DEFAULT_SETTINGS_FONT_SIZE
	if typeof(stored) == TYPE_INT or typeof(stored) == TYPE_FLOAT:
		base_font_size = int(stored)
	control.add_theme_font_size_override("font_size", maxi(8, int(round(float(base_font_size) * font_scale))))


func _apply_accessibility_minimum_size(control: Control, control_scale: float) -> void:
	if not _control_uses_text(control) and not (control is HSlider):
		return
	if not control.has_meta(ACCESSIBILITY_BASE_MIN_SIZE_META):
		control.set_meta(ACCESSIBILITY_BASE_MIN_SIZE_META, control.custom_minimum_size)
	var stored: Variant = control.get_meta(ACCESSIBILITY_BASE_MIN_SIZE_META)
	if typeof(stored) != TYPE_VECTOR2:
		return
	var base_size: Vector2 = stored
	var next_size := Vector2(base_size.x, base_size.y * control_scale)
	var active_settings: UserSettings = draft if draft != null else settings
	if active_settings != null and active_settings.play_on_small_screen and (control is BaseButton or control is LineEdit or control is SpinBox or control is HSlider):
		next_size.y = maxf(next_size.y, SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	control.custom_minimum_size = next_size


func _apply_accessibility_colors(control: Control, high_contrast_enabled: bool) -> void:
	if not _control_uses_text(control):
		return
	if not control.has_meta(ACCESSIBILITY_BASE_COLOR_META):
		var base_color := VisualStyleScript.SOFT
		if control.has_theme_color_override("font_color"):
			base_color = control.get_theme_color("font_color")
		elif control is Button or control is LineEdit or control is OptionButton or control is CheckBox:
			base_color = VisualStyleScript.WHITE
		control.set_meta(ACCESSIBILITY_BASE_COLOR_META, base_color)
	var stored: Variant = control.get_meta(ACCESSIBILITY_BASE_COLOR_META)
	var color := VisualStyleScript.SOFT
	if typeof(stored) == TYPE_COLOR:
		color = stored
	control.add_theme_color_override("font_color", VisualStyleScript.accessible_color_for_mode(color, high_contrast_enabled))


func _control_uses_text(control: Control) -> bool:
	return control is Label or control is Button or control is LineEdit or control is OptionButton or control is CheckBox or control is SpinBox
