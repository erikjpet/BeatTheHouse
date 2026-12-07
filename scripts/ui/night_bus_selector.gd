extends ColorRect

signal stop_selected(index: int)
signal boarding_requested
signal terminal_cue(cue_id: String)

const CANVAS := Vector2(1280, 720)
const PER_RACK := 4
const PAPER := Color("#f6e7bf")
const PRINT := Color("#283931")
const AMBER := Color("#ffcf79")
const INK := Color("#1a2829")
const METAL := Color("#586c66")

@onready var platform: Control = $Platform
@onready var rack: Control = $Platform/PostcardRack
@onready var desk: Control = $Platform/TripWheels
@onready var logbook: Control = $Platform/DispatchLog
@onready var coach: TextureRect = $Platform/Bus
@onready var boarding: Button = $Platform/Bus/Board

var stops := Control.new()
var models := Control.new()
var exit_sign: Button
var seed := LineEdit.new()
var event_checks := GridContainer.new()
var placement_button: Button
var placement_status: Label
var next_stops: Button
var previous_stops: Button
var board_sign: Button
var destination: Label
var bay_clock: Label
var sign_tween: Tween
var page_number: Label
var log_tabs: Array[Button] = []
var log_wheels: Array[Control] = []
var wheels: Dictionary = {}
var art_ids: Array[String] = []
var page := 0
var log_page := 0
var selected_stop := -1
var departing := false
var reduced_motion := false
var drive: Tween


func _ready() -> void:
	models.hide()
	add_child(models)
	_label(platform, Rect2(255, 155, 780, 40), "NIGHT BUS     /     Pick a destination card, then board the bus.", 22, PAPER)
	exit_sign = _button(platform, Rect2(22, 153, 182, 43), "Leave station", 17)
	_label(rack, Rect2(12, 0, 388, 30), "Destination postcards", 22, PAPER)
	stops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rack.add_child(stops)
	previous_stops = _button(rack, Rect2(9, 314, 124, 40), "‹  Previous", 16)
	next_stops = _button(rack, Rect2(279, 314, 124, 40), "More stops  ›", 16)
	previous_stops.pressed.connect(_turn_rack.bind(-1))
	next_stops.pressed.connect(_turn_rack.bind(1))
	page_number = _label(rack, Rect2(134, 314, 144, 40), "", 16, PAPER)
	_label(desk, Rect2(10, 3, 303, 30), "Trip settings", 21, AMBER)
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
	_label(platform, Rect2(865, 286, 255, 25), "BAY 1    /    NOW BOARDING", 17, AMBER)
	bay_clock = _label(platform, Rect2(1138, 286, 96, 25), "", 17, AMBER)
	var clock := Timer.new()
	clock.wait_time = 5.0
	clock.timeout.connect(_update_clock)
	add_child(clock)
	clock.start()
	_update_clock()
	destination = _label(platform, Rect2(858, 310, 387, 52), "", 23, PAPER)
	destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_sign = _button(platform, Rect2(897, 545, 294, 40), "Board this bus", 20)
	board_sign.pressed.connect(_board)
	boarding.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	boarding.add_theme_stylebox_override("hover", _frame(Color("#ffcf7910"), AMBER, 2))
	boarding.add_theme_stylebox_override("focus", _frame(Color.TRANSPARENT, AMBER, 2))
	boarding.pressed.connect(_board)
	placement_button = _button(platform, Rect2(31, 624, 201, 42), "Load next missing", 16)
	placement_status = _label(platform, Rect2(28, 658, 426, 60), "", 14, PAPER)
	placement_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	placement_status.add_theme_constant_override("outline_size", 4)
	placement_status.add_theme_color_override("font_outline_color", INK)
	resized.connect(_fit_station)
	visibility_changed.connect(_visibility_changed)
	_fit_station()


func _update_clock() -> void:
	if is_visible_in_tree():
		var now := Time.get_time_dict_from_system()
		bay_clock.text = "%02d:%02d" % [now.hour, now.minute]


func _fit_station() -> void:
	var factor := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	platform.scale = Vector2.ONE * factor
	platform.position = (size - CANVAS * factor) * 0.5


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


func fill_route(options: OptionButton, venues: Array) -> void:
	var descriptions := {}
	for venue in venues:
		descriptions[venue.id] = str(venue.get("visual_context", {}).get("description", ""))
	for child in stops.get_children():
		stops.remove_child(child)
		child.queue_free()
	art_ids.clear()
	var group := ButtonGroup.new()
	for index in options.item_count:
		var slot := index % PER_RACK
		var id := str(options.get_item_metadata(index))
		var title := options.get_item_text(index)
		var card := _button(stops, Rect2(10 + slot % 2 * 199, 34 + floori(slot / 2.0) * 139, 193, 129), "", 15)
		card.name = id
		card.toggle_mode = true
		card.button_group = group
		card.accessibility_name = "Choose " + title
		card.tooltip_text = str(descriptions.get(id, ""))
		card.add_theme_stylebox_override("normal", _frame(Color("#ddcda6"), Color("#9e8b6c"), 2))
		for state in ["hover", "pressed", "hover_pressed"]:
			card.add_theme_stylebox_override(state, _frame(PAPER, AMBER, 4))
		card.add_theme_stylebox_override("focus", _frame(Color.TRANSPARENT, Color.WHITE, 3))
		var art := TextureRect.new()
		art.name = "Picture"
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(art)
		_place(art, Rect2(6, 6, 181, 72))
		var building := art.duplicate() as TextureRect
		building.name = "Building"
		building.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.add_child(building)
		building.position = Vector2.ZERO
		var caption := _label(card, Rect2(5, 79, 183, 45), title, 17, PRINT)
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var stamp := _label(card, Rect2(8, 8, 41, 23), "%02d" % (index + 1), 14, PAPER)
		stamp.name = "Stamp"
		stamp.add_theme_stylebox_override("normal", _frame(INK, METAL))
		card.pressed.connect(choose_stop.bind(index))
		art_ids.append("grand_casino" if id.begins_with("grand_casino_") else id)
	selected_stop = -1
	page = 0
	_display_rack()


func _display_rack() -> void:
	var pages := ceili(stops.get_child_count() / float(PER_RACK))
	page_number.text = "Rack %d / %d" % [page + 1, pages]
	previous_stops.disabled = pages < 2
	next_stops.disabled = pages < 2
	for i in stops.get_child_count():
		var card: Button = stops.get_child(i)
		card.visible = floori(i / float(PER_RACK)) == page
		if not card.visible and card.has_meta("illustrated"):
			(card.get_node("Picture") as TextureRect).texture = null
			(card.get_node("Picture/Building") as TextureRect).texture = null
			card.remove_meta("illustrated")
		if card.visible and not card.has_meta("illustrated"):
			var id := art_ids[i]
			for pair in [["Picture", "backdrops"], ["Picture/Building", "exteriors"]]:
				var path := "res://assets/art/travel/%s/%s.png" % [pair[1], id]
				if ResourceLoader.exists(path):
					(card.get_node(pair[0]) as TextureRect).texture = load(path)
			card.set_meta("illustrated", true)


func _turn_rack(direction: int) -> void:
	page = wrapi(page + direction, 0, ceili(stops.get_child_count() / float(PER_RACK)))
	_display_rack()
	terminal_cue.emit("book_close")


func choose_stop(index: int) -> void:
	stop_selected.emit(index)
	if not reduced_motion:
		if sign_tween != null:
			sign_tween.kill()
		# The destination blind settles into its window when a card is picked.
		destination.position.y = 302
		sign_tween = create_tween()
		sign_tween.tween_property(destination, "position:y", 310.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	terminal_cue.emit("book_close")


func show_stop(options: OptionButton) -> void:
	var index := options.selected
	if index < 0 or index >= stops.get_child_count():
		return
	if selected_stop != index:
		if selected_stop >= 0:
			var old_stamp: Label = stops.get_child(selected_stop).get_node("Stamp")
			old_stamp.text = "%02d" % (selected_stop + 1)
			old_stamp.size.x = 41
		selected_stop = index
		page = floori(index / float(PER_RACK))
		_display_rack()
	var card := stops.get_child(index) as Button
	card.set_pressed_no_signal(true)
	var stamp: Label = card.get_node("Stamp")
	stamp.text = "%02d  /  Selected" % (index + 1)
	stamp.size.x = 106
	destination.text = options.get_item_text(index)
	board_sign.accessibility_name = "Board the bus to " + destination.text
	boarding.accessibility_name = board_sign.accessibility_name
	boarding.tooltip_text = board_sign.accessibility_name
	refresh_wheels()


func initial_focus() -> Control:
	if selected_stop >= 0:
		page = floori(selected_stop / float(PER_RACK))
		_display_rack()
		return stops.get_child(selected_stop)
	return exit_sign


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
	drive.tween_property(coach, "position:x", CANVAS.x + 12, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drive.tween_callback(boarding_requested.emit)


func reset_bus() -> void:
	if drive != null:
		drive.kill()
		drive = null
	coach.position.x = 815
	departing = false


func _visibility_changed() -> void:
	if not is_node_ready():
		return
	if visible:
		_update_clock()
	else:
		reset_bus()
