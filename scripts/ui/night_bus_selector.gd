extends ColorRect

signal stop_selected(index: int)
signal boarding_requested
signal real_run_requested(preset: String)
signal terminal_cue(cue_id: String)

enum View { PLATFORM, TIMETABLE, BOOTH }
const CANVAS := Vector2(1280, 720)
const PER_PAGE := 6
const PAPER := Color("#f6e7bf")
const PRINT := Color("#283931")
const AMBER := Color("#ffcf79")
const INK := Color("#1a2829")
const METAL := Color("#586c66")

const PHOTO_SHEET_PATH := "res://assets/art/travel/night_bus_photos.webp"
const PunchlineRoom := preload("res://scripts/ui/pixel_scene/punchline_room.gd")
# Frame the stage, blackjack lamp and poker table in the 193 × 92 arrival window.
const PUNCHLINE_VIEWS := {
	"punchline_club": Rect2(385, 12, 1158, 552),
	"small_underground_casino": Rect2(472, 85, 1061.5, 506),
	"punchline_back_room": Rect2(192, 60, 1351, 644),
}
const EXTERIORS := [
	"corner_store", "back_alley", "motel", "bar", "gas_station_casino", "small_underground_casino",
	"jazz_club", "kitty_cat_lounge", "delta_queen", "beach", "pawn_shop", "grand_casino",
	"motel_room", "apartment", "house",
]
const INTERIORS := [
	"corner_store", "back_alley", "motel", "bar", "gas_station_casino", "small_underground_casino",
	"jazz_club", "kitty_cat_lounge", "delta_queen", "beach", "pawn_shop", "grand_casino",
	"grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage",
	"motel_room", "apartment", "house", "punchline_club", "punchline_back_room",
]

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
var exterior_photo: TextureRect
var room_photo: TextureRect
var arrival_key := ""
var arrival_layers: Array[Dictionary] = []
var platform_postcard: TextureRect
var platform_hint: Label
var board_title: Label
var room_caption: Label
var ticket_scenario: Label
var to_bus: Button
var rourke_real_run_button: Button
var gold_real_run_button: Button
var real_run_status: Label
var real_run_tab: Button
var real_run_panel: Control
var scenario_title: Label
var scenario_scroll: ScrollContainer
var scenario_list := VBoxContainer.new()
var no_specials: Label
var scenario_model: OptionButton
var photo_frames: Dictionary = {}
var photo_sheet: Texture2D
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
	exit_sign = _button(signs, Rect2(42, 375, 136, 29), "Back to title", 15)
	booth_hit = _fixture(signs, Rect2(226, 299, 227, 193), "Adjust trip at ticket window")
	_plaque(booth_hit, Rect2(23, 4, 179, 27), "Trip settings", 16)
	booth_hit.pressed.connect(inspect_ticket_window)
	timetable_hit = _fixture(signs, Rect2(551, 299, 254, 119), "Choose a destination and scenario on the departures board")
	_plaque(timetable_hit, Rect2(8, 3, 147, 26), "Plan a trip", 16)
	platform_postcard = _photo(timetable_hit, Rect2(184, 54, 63, 46))
	timetable_hit.pressed.connect(_set_view.bind(View.TIMETABLE))

	_style_fixture(boarding)
	boarding.pressed.connect(_board)
	destination = _plaque(coach, Rect2(22, 25, 324, 42), "", 15)
	destination.clip_text = true
	destination.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	platform_hint = _label(signs, Rect2(220, 634, 840, 40), "", 18, PAPER)
	platform_hint.add_theme_constant_override("outline_size", 5)
	platform_hint.add_theme_color_override("font_outline_color", INK)


func _build_timetable() -> void:
	timetable.mouse_filter = Control.MOUSE_FILTER_STOP
	timetable.add_theme_stylebox_override("panel", _frame(INK, Color("#927553"), 5))
	_paper(Rect2(8, 8, 237, 484))
	_paper(Rect2(685, 8, 307, 484))
	_label(timetable, Rect2(17, 12, 218, 38), "Destinations", 23, PRINT)
	stops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timetable.add_child(stops)
	previous_stops = _button(timetable, Rect2(18, 441, 52, 39), "‹", 22)
	next_stops = _button(timetable, Rect2(183, 441, 52, 39), "›", 22)
	previous_stops.accessibility_name = "Previous destinations"
	next_stops.accessibility_name = "More destinations"
	previous_stops.pressed.connect(_turn_page.bind(-1))
	next_stops.pressed.connect(_turn_page.bind(1))
	page_number = _label(timetable, Rect2(70, 441, 113, 39), "", 16, PRINT)

	board_title = _label(timetable, Rect2(255, 10, 420, 44), "", 23, PAPER)
	board_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_paper(Rect2(255, 59, 420, 204))
	exterior_photo = _photo(timetable, Rect2(260, 64, 410, 194))
	_paper(Rect2(255, 274, 420, 102))
	room_photo = _photo(timetable, Rect2(260, 279, 193, 92))
	room_photo.draw.connect(_draw_arrival_layers)
	_label(timetable, Rect2(458, 284, 210, 23), "Arrival area", 15, PRINT)
	room_caption = _label(timetable, Rect2(458, 305, 210, 63), "", 20, PRINT)
	room_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticket_scenario = _label(timetable, Rect2(255, 383, 420, 46), "", 18, PAPER)
	ticket_scenario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to_bus = _button(timetable, Rect2(311, 434, 306, 44), "Take ticket to the bus  ›", 19)
	to_bus.add_theme_stylebox_override("normal", _frame(Color("#d9aa64"), Color("#f2d59b"), 2))
	to_bus.add_theme_color_override("font_color", INK)
	to_bus.pressed.connect(_take_ticket)

	scenario_title = _label(timetable, Rect2(695, 12, 150, 38), "Scenarios", 22, PRINT)
	real_run_tab = _button(timetable, Rect2(847, 11, 134, 40), "Real Run Starts", 15)
	real_run_tab.pressed.connect(func() -> void: _show_real_run_starts(not real_run_panel.visible, true))
	scenario_scroll = ScrollContainer.new()
	scenario_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scenario_scroll.follow_focus = true
	timetable.add_child(scenario_scroll)
	_place(scenario_scroll, Rect2(696, 56, 285, 422))
	scenario_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scenario_list.add_theme_constant_override("separation", 3)
	scenario_scroll.add_child(scenario_list)
	no_specials = _label(scenario_list, Rect2(), "This stop has no named scenarios.", 16, PRINT)
	no_specials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	no_specials.custom_minimum_size.y = 52

	real_run_panel = Control.new()
	timetable.add_child(real_run_panel)
	_place(real_run_panel, Rect2(696, 56, 285, 422))
	rourke_real_run_button = _button(real_run_panel, Rect2(5, 12, 274, 53), "Rourke’s table · $100 cash", 19)
	gold_real_run_button = _button(real_run_panel, Rect2(5, 143, 274, 53), "Cage · Gold Card ready", 19)
	rourke_real_run_button.pressed.connect(func() -> void: real_run_requested.emit(RunGenerator.REAL_RUN_ROURKE))
	gold_real_run_button.pressed.connect(func() -> void: real_run_requested.emit(RunGenerator.REAL_RUN_GOLD))
	var rourke_hint := _label(real_run_panel, Rect2(10, 75, 265, 52), "Start at the first Deal in the Back Room.", 17, PRINT)
	rourke_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gold_hint := _label(real_run_panel, Rect2(10, 206, 265, 56), "Start at the Cage with Linda’s Gold Players Card review ready.", 17, PRINT)
	gold_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	real_run_status = _label(real_run_panel, Rect2(10, 282, 265, 85), "", 16, PRINT)
	real_run_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_real_run_status()
	_show_real_run_starts(false)


func _show_real_run_starts(show_starts: bool, take_focus: bool = false) -> void:
	real_run_panel.visible = show_starts
	scenario_scroll.visible = not show_starts
	scenario_title.text = "Real Run Starts" if show_starts else "Scenarios"
	real_run_tab.text = "Practice" if show_starts else "Real Run Starts"
	if take_focus and show_starts and not rourke_real_run_button.disabled:
		rourke_real_run_button.grab_focus()


func close_for_real_run(focus_scope: RefCounted) -> void:
	if visible:
		hide()
		if focus_scope != null:
			focus_scope.call("pop_scope", self)
	set_real_run_status()


func set_real_run_status(message: String = "Uses the regular Resume Slot.", preparing: bool = false) -> void:
	rourke_real_run_button.disabled = preparing
	gold_real_run_button.disabled = preparing
	real_run_status.text = message


func _paper(box: Rect2) -> void:
	var paper := Panel.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", _frame(Color("#e6d6ae"), Color("#ac8f62"), 2))
	timetable.add_child(paper)
	_place(paper, box)


func _photo(parent: Control, box: Rect2) -> TextureRect:
	var photo := TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(photo)
	_place(photo, box)
	return photo


func _print_for(id: String, interior: bool) -> AtlasTexture:
	var index := INTERIORS.find(id) if interior else EXTERIORS.find(id)
	if index < 0:
		return null
	if interior:
		index += EXTERIORS.size()
	if not photo_frames.has(index):
		var frame := AtlasTexture.new()
		if photo_sheet == null:
			photo_sheet = load(PHOTO_SHEET_PATH) as Texture2D
		frame.atlas = photo_sheet
		frame.region = Rect2((index % 5) * 384, (index / 5) * 184, 384, 184)
		frame.filter_clip = true
		photo_frames[index] = frame
	return photo_frames[index]


func _show_arrival(key: String) -> void:
	if key == arrival_key:
		return
	arrival_key = key
	arrival_layers.clear()
	if not PUNCHLINE_VIEWS.has(key):
		room_photo.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		room_photo.texture = _print_for(key, true)
		return

	# Use the first frame of the actual room art. Keep just the selected atlas
	# and clip each prop at the photo edge, without copying textures from the GPU.
	var room := PunchlineRoom.new(key)
	var view: Rect2 = PUNCHLINE_VIEWS[key]
	var ratio := room_photo.size / view.size
	var frame := AtlasTexture.new()
	frame.atlas = room.atlas
	frame.filter_clip = true
	var layers := room.scenery + room.counter
	for group: Array in room.fixtures.values():
		layers.append_array(group)
	layers.append_array(room.foreground)
	for sprite: Dictionary in layers:
		var bounds: Rect2 = sprite.bounds
		var visible_part := bounds.intersection(view)
		if not visible_part.has_area():
			continue
		var source := Rect2(sprite.source.position + visible_part.position - bounds.position, visible_part.size)
		if visible_part == view:
			frame.region = source
		else:
			var target := Rect2((visible_part.position - view.position) * ratio, visible_part.size * ratio)
			arrival_layers.append({"target": target, "source": source})
	room_photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	room_photo.texture = frame


func _draw_arrival_layers() -> void:
	for layer in arrival_layers:
		room_photo.draw_texture_rect_region((room_photo.texture as AtlasTexture).atlas, layer.target, layer.source)


func _take_ticket() -> void:
	platform_hint.text = "Your ticket is ready. Board the waiting bus."
	_set_view(View.PLATFORM, false)
	boarding.grab_focus()
	terminal_cue.emit("book_close")


func _build_ticket_window() -> void:
	desk.add_theme_stylebox_override("panel", _frame(Color("#294944"), METAL, 5))
	logbook.add_theme_stylebox_override("panel", _frame(Color("#decca2"), Color("#976e46"), 4))
	_label(desk, Rect2(10, 3, 303, 30), "Ticket punch", 21, AMBER)
	_label(logbook, Rect2(8, 2, 308, 31), "Dispatcher’s log", 20, PRINT)
	var ticket_link := _button(desk, Rect2(8, 117, 307, 58), "Choose scenario at board  ›", 16)
	ticket_link.pressed.connect(_set_view.bind(View.TIMETABLE))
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
	step_back.position = Vector2(563, 413) if timetable.visible else Vector2(369, 446)
	step_back.scale = Vector2.ONE * (0.145 if timetable.visible else 0.32)
	_fit_station()
	var target: Control
	match view:
		View.TIMETABLE:
			_show_real_run_starts(false)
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
		zoom = 7.65
		center = Vector2(632, 377)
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
	platform_hint.text = "Plan a practice trip or choose a real-run start at the departures board."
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
		var line := _button(stops, Rect2(17, 55 + slot * 63, 219, 60), "", 15)
		var id := str(options.get_item_metadata(index))
		line.name = id
		_printed_choice(line)
		for state in ["normal", "pressed", "hover", "hover_pressed"]:
			line.get_theme_stylebox(state).content_margin_left = 72
		line.text = title
		line.button_group = group
		line.accessibility_name = title
		var thumbnail := _photo(line, Rect2(4, 10, 63, 40))
		thumbnail.texture = _print_for(id, not EXTERIORS.has(id))
		line.focus_entered.connect(_focus_stop.bind(index))
		line.pressed.connect(choose_stop.bind(index))
	selected_stop = -1
	page = 0
	_display_page()


func _display_page() -> void:
	var count := stops.get_child_count()
	var start := page * PER_PAGE
	page_number.text = "%d–%d of %d" % [start + 1, mini(start + PER_PAGE, count), count]
	previous_stops.disabled = page <= 0
	next_stops.disabled = start + PER_PAGE >= count
	for index in count:
		stops.get_child(index).visible = index >= start and index < start + PER_PAGE


func _turn_page(direction: int) -> void:
	page = clampi(page + direction, 0, maxi(0, (stops.get_child_count() - 1) / PER_PAGE))
	_display_page()
	if stops.get_child_count() > 0:
		(stops.get_child(page * PER_PAGE) as Button).grab_focus()
	terminal_cue.emit("book_close")


func _printed_choice(button: Button) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.toggle_mode = true
	button.add_theme_stylebox_override("normal", _frame(Color("#f4e6c8"), Color("#bba47e")))
	button.add_theme_color_override("font_color", PRINT)
	for state in ["normal", "pressed", "hover", "hover_pressed"]:
		var style := button.get_theme_stylebox(state) as StyleBoxFlat
		style.content_margin_left = 10
		style.content_margin_right = 6


func _focus_stop(index: int) -> void:
	if view == View.TIMETABLE and selected_stop != index:
		stop_selected.emit(index)


func choose_stop(index: int) -> void:
	if selected_stop != index:
		stop_selected.emit(index)
	terminal_cue.emit("book_close")


func show_stop(options: OptionButton, scenarios: OptionButton, room_key: String, area_name: String) -> void:
	var index := options.selected
	if index < 0 or index >= stops.get_child_count():
		return
	var new_venue := selected_stop != index
	selected_stop = index
	var line := stops.get_child(index) as Button
	line.set_pressed_no_signal(true)
	var id := str(options.get_item_metadata(index))
	var title := options.get_item_text(index)
	board_title.text = title
	exterior_photo.texture = _print_for("grand_casino" if id.begins_with("grand_casino_") else id, false)
	platform_postcard.texture = exterior_photo.texture
	_show_arrival(room_key)
	room_caption.text = area_name
	scenario_model = scenarios
	_refresh_scenario_slips(new_venue)
	var booked := scenarios.get_item_text(scenarios.selected) if scenarios.selected >= 0 else ""
	ticket_scenario.text = booked
	destination.text = "Ride to %s\n%s" % [title, booked]
	boarding.accessibility_name = "Ride to %s, %s" % [title, booked]
	boarding.tooltip_text = boarding.accessibility_name
	refresh_wheels()


func _refresh_scenario_slips(new_venue: bool) -> void:
	if new_venue or scenario_list.get_child_count() != scenario_model.item_count + 1:
		for slip in scenario_list.get_children():
			if slip != no_specials:
				scenario_list.remove_child(slip)
				slip.queue_free()
		var group := ButtonGroup.new()
		var special_count := 0
		for i in scenario_model.item_count:
			var slip := _button(scenario_list, Rect2(), "", 16)
			_printed_choice(slip)
			slip.name = str(scenario_model.get_item_metadata(i))
			slip.set_meta("option_index", i)
			slip.custom_minimum_size.y = 39
			slip.button_group = group
			slip.pressed.connect(_choose_scenario.bind(i))
			if not str(slip.name).begins_with("__"):
				scenario_list.move_child(slip, special_count)
				special_count += 1
		no_specials.visible = special_count == 0
		(scenario_list.get_parent() as ScrollContainer).scroll_vertical = 0
	for slip in scenario_list.get_children():
		if slip is Button:
			var i := int(slip.get_meta("option_index"))
			slip.text = scenario_model.get_item_text(i)
			slip.set_pressed_no_signal(i == scenario_model.selected)
			slip.focus_neighbor_left = slip.get_path_to(stops.get_child(selected_stop))
			if i == scenario_model.selected:
				for stop in stops.get_children():
					stop.focus_neighbor_right = stop.get_path_to(slip)


func _choose_scenario(index: int) -> void:
	scenario_model.select(index)
	scenario_model.item_selected.emit(index)
	terminal_cue.emit("book_close")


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
		wheel.get_node("Previous").disabled = option.disabled or choices <= 1
		wheel.get_node("Next").disabled = option.disabled or choices <= 1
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
