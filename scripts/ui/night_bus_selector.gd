extends ColorRect

signal stop_selected(index: int)
signal boarding_requested
signal terminal_cue(cue_id: String)

enum View { PLATFORM, TIMETABLE, BOOTH }
const CANVAS := Vector2(1280, 720)
const PER_PAGE := 8
const PAPER := Color("#f6e7bf")
const PRINT := Color("#283931")
const AMBER := Color("#ffcf79")
const INK := Color("#1a2829")
const METAL := Color("#586c66")

@onready var platform: Control = $Platform
@onready var timetable: Panel = $Platform/Timetable
@onready var booth: Control = $Platform/Booth
@onready var desk: Panel = $Platform/Booth/TicketPunch
@onready var logbook: Panel = $Platform/Booth/DispatchLog
@onready var coach: TextureRect = $Platform/Bus
@onready var boarding: Button = $Platform/Bus/Board
@onready var signs: Control = $Platform/PlatformSigns

var stops := Control.new()
var models := Control.new()
var exit_sign: Button
var timetable_hit: Button
var booth_hit: Button
var step_back: Button
var seed := LineEdit.new()
var event_checks := GridContainer.new()
var placement_button: Button
var placement_status: Label
var next_stops: Button
var previous_stops: Button
var destination: Label
var page_number: Label
var log_tabs: Array[Button] = []
var log_wheels: Array[Control] = []
var wheels: Dictionary = {}
var page := 0
var log_page := 0
var selected_stop := -1
var view := View.PLATFORM
var departing := false
var reduced_motion := false
var drive: Tween
var parked_x: float


func _ready() -> void:
	models.hide()
	add_child(models)
	parked_x = coach.position.x
	_build_timetable()
	_build_ticket_window()
	_build_platform()
	step_back = _button(platform, Rect2(0, 0, 174, 40), "Back to platform", 17)
	step_back.scale = Vector2.ONE * 0.32
	step_back.pressed.connect(leave_fixture)
	resized.connect(_fit_station)
	visibility_changed.connect(_visibility_changed)
	_set_view(View.PLATFORM, false)


func _build_platform() -> void:
	# Signs sit on the painted shutter, booth fascia, timetable and bus body.
	exit_sign = _button(signs, Rect2(42, 375, 136, 29), "Back to title", 15)
	booth_hit = _fixture(signs, Rect2(226, 299, 227, 193), "Adjust trip at ticket window")
	_plaque(booth_hit, Rect2(23, 4, 179, 27), "Ticket window", 16)
	booth_hit.pressed.connect(inspect_ticket_window)
	timetable_hit = _fixture(signs, Rect2(551, 299, 163, 119), "Choose a stop on the timetable")
	_plaque(timetable_hit, Rect2(8, 3, 147, 26), "Choose a stop", 16)
	timetable_hit.pressed.connect(_set_view.bind(View.TIMETABLE))

	_style_fixture(boarding)
	boarding.pressed.connect(_board)
	destination = _plaque(coach, Rect2(22, 30, 324, 28), "", 16)
	destination.clip_text = true
	destination.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var hint := _label(signs, Rect2(220, 634, 840, 40), "Choose a stop at the timetable, then board the bus.", 18, PAPER)
	hint.add_theme_constant_override("outline_size", 5)
	hint.add_theme_color_override("font_outline_color", INK)


func _build_timetable() -> void:
	timetable.add_theme_stylebox_override("panel", _frame(Color("#dec9a5"), Color("#785540"), 4))
	_label(timetable, Rect2(8, 4, 552, 31), "NIGHT BUS   /   Choose your destination", 19, PRINT)
	stops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timetable.add_child(stops)
	previous_stops = _button(timetable, Rect2(12, 240, 115, 38), "‹  Earlier", 16)
	next_stops = _button(timetable, Rect2(439, 240, 116, 38), "More stops  ›", 16)
	previous_stops.pressed.connect(_turn_page.bind(-1))
	next_stops.pressed.connect(_turn_page.bind(1))
	page_number = _label(timetable, Rect2(131, 238, 304, 41), "", 16, PRINT)


func _build_ticket_window() -> void:
	desk.add_theme_stylebox_override("panel", _frame(Color("#294944"), METAL, 5))
	logbook.add_theme_stylebox_override("panel", _frame(Color("#decca2"), Color("#976e46"), 4))
	_label(desk, Rect2(10, 3, 303, 30), "Ticket punch", 21, AMBER)
	_label(logbook, Rect2(8, 2, 308, 31), "Dispatcher’s log", 20, PRINT)
	var tab_names := ["Weather", "Calendar", "Events", "Seed"]
	for i in tab_names.size():
		var tab := _button(logbook, Rect2(7 + i * 78, 38, 77, 36), tab_names[i], 15)
		tab.toggle_mode = true
		tab.pressed.connect(_open_log.bind(i))
		log_tabs.append(tab)
	seed.accessibility_name = "Practice seed"
	seed.add_theme_font_size_override("font_size", 17)
	logbook.add_child(seed)
	_place(seed, Rect2(15, 111, 295, 43))
	event_checks.columns = 2
	logbook.add_child(event_checks)
	_place(event_checks, Rect2(9, 134, 304, 72))
	placement_button = _button(booth, Rect2(239, 446, 211, 39), "Load next missing", 16)
	placement_button.scale = Vector2.ONE * 0.29
	placement_status = _label(booth, Rect2(239, 461, 650, 65), "", 15, PAPER)
	placement_status.scale = Vector2.ONE * 0.29
	placement_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	placement_status.add_theme_constant_override("outline_size", 4)
	placement_status.add_theme_color_override("font_outline_color", INK)


func _fixture(parent: Control, box: Rect2, action: String) -> Button:
	var hit := Button.new()
	parent.add_child(hit)
	_place(hit, box)
	_style_fixture(hit)
	hit.accessibility_name = action
	hit.tooltip_text = action
	return hit


func _style_fixture(hit: Button) -> void:
	hit.flat = true
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for state in ["hover", "pressed", "focus"]:
		hit.add_theme_stylebox_override(state, _frame(Color("#ffcf7908"), Color("#ffc777b0"), 2))


func _plaque(parent: Control, box: Rect2, caption: String, points: int) -> Label:
	var plate := _label(parent, box, caption, points, PAPER)
	plate.add_theme_stylebox_override("normal", _frame(Color("#263934"), Color("#a58c66")))
	return plate


func _set_view(next: View, take_focus: bool = true) -> void:
	var previous := view
	view = next
	timetable.visible = view == View.TIMETABLE
	booth.visible = view == View.BOOTH
	signs.visible = view == View.PLATFORM
	boarding.visible = signs.visible
	step_back.visible = not signs.visible
	step_back.position = Vector2(634, 421) if timetable.visible else Vector2(369, 446)
	_fit_station()
	var target: Control
	match view:
		View.TIMETABLE:
			page = maxi(selected_stop, 0) / PER_PAGE
			_display_page()
			target = stops.get_child(selected_stop) if selected_stop >= 0 else step_back
		View.BOOTH:
			target = log_tabs[log_page]
		View.PLATFORM:
			target = booth_hit if previous == View.BOOTH else timetable_hit
	if take_focus and is_visible_in_tree():
		target.grab_focus()


func _fit_station() -> void:
	var zoom := 1.0
	var center := CANVAS * 0.5
	if view == View.TIMETABLE:
		zoom = 4.0
		center = Vector2(638, 382)
	elif view == View.BOOTH:
		zoom = 3.45
		center = Vector2(341, 407)
	platform.scale = Vector2.ONE * minf(size.x / CANVAS.x, size.y / CANVAS.y) * zoom
	platform.position = size * 0.5 - center * platform.scale


func inspect_ticket_window() -> void:
	_set_view(View.BOOTH)


func leave_fixture() -> bool:
	if view == View.PLATFORM:
		return false
	_set_view(View.PLATFORM)
	return true


func _gui_input(event: InputEvent) -> void:
	if view != View.PLATFORM and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		leave_fixture()
		accept_event()


func initial_focus() -> Control:
	_set_view(View.PLATFORM, false)
	return timetable_hit


func fill_route(options: OptionButton) -> void:
	for child in stops.get_children():
		stops.remove_child(child)
		child.queue_free()
	var group := ButtonGroup.new()
	for index in options.item_count:
		var slot := index % PER_PAGE
		var title := options.get_item_text(index)
		var line := _button(stops, Rect2(12 + slot % 2 * 275, 39 + floori(slot / 2.0) * 49, 268, 46), "", 16)
		line.name = str(options.get_item_metadata(index))
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.clip_text = true
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = "%02d   %s" % [index + 1, title]
		line.toggle_mode = true
		line.button_group = group
		line.accessibility_name = "Ride to " + title
		line.add_theme_stylebox_override("normal", _frame(Color("#f2dfb9"), Color("#bba47e")))
		for state in ["normal", "pressed", "hover", "hover_pressed"]:
			var style := line.get_theme_stylebox(state) as StyleBoxFlat
			style.content_margin_left = 8
			style.content_margin_right = 8
		line.add_theme_color_override("font_color", PRINT)
		line.pressed.connect(choose_stop.bind(index))
	selected_stop = -1
	page = 0
	_display_page()


func _display_page() -> void:
	var count := stops.get_child_count()
	var start := page * PER_PAGE
	page_number.text = "Stops %02d–%02d of %02d" % [start + 1, mini(start + PER_PAGE, count), count]
	previous_stops.disabled = count <= PER_PAGE
	next_stops.disabled = count <= PER_PAGE
	for index in count:
		stops.get_child(index).visible = index >= start and index < start + PER_PAGE


func _turn_page(direction: int) -> void:
	page = wrapi(page + direction, 0, ceili(stops.get_child_count() / float(PER_PAGE)))
	_display_page()
	terminal_cue.emit("book_close")


func choose_stop(index: int) -> void:
	stop_selected.emit(index)
	if view == View.TIMETABLE:
		_set_view(View.PLATFORM, false)
		boarding.grab_focus()
	terminal_cue.emit("book_close")


func show_stop(options: OptionButton) -> void:
	var index := options.selected
	if index < 0 or index >= stops.get_child_count():
		return
	selected_stop = index
	(stops.get_child(index) as Button).set_pressed_no_signal(true)
	destination.text = "Ride to " + options.get_item_text(index)
	boarding.accessibility_name = destination.text
	boarding.tooltip_text = destination.text
	refresh_wheels()


func _place(control: Control, box: Rect2) -> void:
	control.position = box.position
	control.size = box.size


func _frame(fill: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	return style


func _label(parent: Control, box: Rect2, caption: String, points: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	_place(label, box)
	return label


func _button(parent: Control, box: Rect2, caption: String, points: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", points)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var fill := INK if state == "normal" else Color("#365a50")
		button.add_theme_stylebox_override(state, _frame(fill, METAL))
	button.add_theme_stylebox_override("focus", _frame(Color.TRANSPARENT, AMBER, 3))
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_pressed_color", AMBER)
	parent.add_child(button)
	_place(button, box)
	return button


func mount_wheel(parent: Control, y: int, title: String, model: OptionButton) -> void:
	var wheel := Control.new()
	wheel.name = title.replace(" ", "")
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wheel)
	_place(wheel, Rect2(8, y, 307, 65))
	var on_paper := parent == logbook
	_label(wheel, Rect2(0, 0, 307, 21), title, 15, PRINT if on_paper else PAPER)
	var value := _label(wheel, Rect2(39, 22, 229, 42), "", 16, PAPER)
	value.name = "Value"
	value.add_theme_stylebox_override("normal", _frame(INK, METAL))
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for direction in [-1, 1]:
		var key := _button(wheel, Rect2(0 if direction < 0 else 268, 22, 39, 42), "‹" if direction < 0 else "›", 23)
		key.name = "Previous" if direction < 0 else "Next"
		key.accessibility_name = ("Previous " if direction < 0 else "Next ") + title.to_lower()
		key.tooltip_text = key.accessibility_name
		key.pressed.connect(_adjust.bind(model, direction))
	wheels[model] = wheel
	if on_paper:
		log_wheels.append(wheel)
	model.item_selected.connect(func(_index: int) -> void: refresh_wheels())


func _adjust(model: OptionButton, direction: int) -> void:
	var index := model.selected
	for step in model.item_count:
		index = wrapi(index + direction, 0, model.item_count)
		if not model.is_item_disabled(index):
			model.select(index)
			model.item_selected.emit(index)
			terminal_cue.emit("book_close")
			return


func refresh_wheels() -> void:
	for option: OptionButton in wheels:
		var wheel: Control = wheels[option]
		var choices := 0
		for i in option.item_count:
			if not option.is_item_disabled(i):
				choices += 1
		wheel.get_node("Value").text = option.get_item_text(option.selected) if option.selected >= 0 else "—"
		wheel.get_node("Previous").disabled = choices <= 1
		wheel.get_node("Next").disabled = choices <= 1
	_open_log(log_page)


func _open_log(index: int) -> void:
	log_page = index
	for i in log_tabs.size():
		log_tabs[i].set_pressed_no_signal(i == index)
	for i in log_wheels.size():
		log_wheels[i].visible = i == index
	seed.visible = index == 3
	event_checks.visible = index == 2 and event_checks.get_child_count() > 0 and not event_checks.get_child(0).disabled


func _board() -> void:
	if departing or selected_stop < 0:
		return
	departing = true
	terminal_cue.emit("book_close")
	if reduced_motion:
		boarding_requested.emit()
		return
	drive = create_tween()
	drive.tween_property(coach, "position:x", CANVAS.x + 12, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drive.tween_callback(boarding_requested.emit)


func reset_bus() -> void:
	if drive != null:
		drive.kill()
		drive = null
	coach.position.x = parked_x
	departing = false


func _visibility_changed() -> void:
	if is_node_ready() and not visible:
		reset_bus()
