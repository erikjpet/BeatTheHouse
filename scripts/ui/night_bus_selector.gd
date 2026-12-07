extends VBoxContainer

signal stop_selected(index: int)
signal boarding_requested
signal terminal_cue(cue_id: String)

const Platform := preload("res://scripts/ui/night_bus_platform.gd")
const INK := Color("#101c22")
const RAIL := Color("#587470")
const AMBER := Color("#ffd081")
const PAPER := Color("#f0dfba")
const PRINT := Color("#293b35")
const MUTED := Color("#bdc9bb")
enum Station { PLATFORM, BOARD, WINDOW, DEPARTING }

class TicketTray extends PanelContainer:
	var destination := ""

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if destination.is_empty():
			return null
		var pass_copy := PanelContainer.new()
		pass_copy.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#f0dfba"), Color("#897352"), 2))
		var label := Label.new()
		label.text = "BAY 01    /    SINGLE RIDE\n" + destination
		label.add_theme_color_override("font_color", Color("#293b35"))
		pass_copy.add_child(label)
		set_drag_preview(pass_copy)
		return self


class TicketStub extends Control:
	var stop_number := 1
	var punched := false

	func _draw() -> void:
		var ink := Color("#30413a")
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(1, y), Vector2(1, y + 3), ink)
			y += 7
		var x := 16.0
		for bar in 22:
			var width := 3 if ((stop_number + 37) >> (bar % 6)) & 1 else 1
			draw_rect(Rect2(x, 4, width, size.y - 8), ink)
			x += width + 1
		if punched:
			draw_circle(Vector2(size.x - 14, size.y / 2), 8, Color("#0a1720"))


var station := Station.PLATFORM
var platform := Platform.new()
var header := HBoxContainer.new()
var route := ScrollContainer.new()
var stops := VBoxContainer.new()
var compact := VBoxContainer.new()
var booking := BoxContainer.new()
var settings := VBoxContainer.new()
var ticket := VBoxContainer.new()
var settings_button := Button.new()
var stage := Control.new()
var shade := ColorRect.new()
var sheet := PanelContainer.new()
var sheet_body := VBoxContainer.new()
var sheet_title := Label.new()
var board := VBoxContainer.new()
var counter := ScrollContainer.new()
var backdrop := TextureRect.new()
var exterior := TextureRect.new()
var preview_title := Label.new()
var preview_code := Label.new()
var preview_description := Label.new()
var machine_destination := Label.new()
var tray := TicketTray.new()
var tray_code := Label.new()
var tray_title := Label.new()
var tray_detail := Label.new()
var stub := TicketStub.new()
var clock_face := Label.new()
var model: OptionButton
var descriptions: Dictionary = {}
var preview_art := ""
var active_index := -1
var issued := false
var reduced_motion := false
var window_from_board := false
var print_tween: Tween


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	_build_header()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size.y = 128
	stage.clip_contents = true
	add_child(stage)
	stage.add_child(platform)
	platform.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	platform.board_opened.connect(open_board)
	platform.window_opened.connect(open_window.bind(false))
	platform.board_bus.connect(_at_bus)
	platform.boarding.accepts_ticket = func(data: Variant) -> bool: return issued and station == Station.PLATFORM and is_same(data, tray)
	shade.color = Color("#071116c9")
	stage.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#223330"), Color("#afab86"), 3))
	stage.add_child(sheet)
	sheet.add_child(sheet_body)
	var bar := HBoxContainer.new()
	sheet_body.add_child(bar)
	_set_type(sheet_title, 21, AMBER)
	sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sheet_title)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(76, 38)
	back.pressed.connect(consume_back)
	bar.add_child(back)
	_build_board()
	_build_counter()
	_build_tray()
	stage.resized.connect(_fit)
	visibility_changed.connect(_on_visibility_changed)
	_set_station(Station.PLATFORM)
	_fit()


func _build_header() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#162825"), RAIL, 1))
	add_child(panel)
	header.add_theme_constant_override("separation", 18)
	panel.add_child(header)
	var emblem := Label.new()
	emblem.text = "N"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_stylebox_override("normal", VisualStyle.pixel_box(AMBER, AMBER, 0))
	_set_type(emblem, 25, PRINT)
	header.add_child(emblem)
	var title := Label.new()
	title.text = "Night Bus Terminal"
	_set_type(title, 25, AMBER)
	header.add_child(title)
	var bay := Label.new()
	bay.text = "BAY 01"
	bay.clip_text = true
	bay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_type(bay, 15, MUTED)
	header.add_child(bay)
	_set_type(clock_face, 18, AMBER)
	header.add_child(clock_face)
	var clock := Timer.new()
	clock.wait_time = 5
	clock.timeout.connect(_update_clock)
	add_child(clock)
	clock.start()
	_update_clock()


func _update_clock() -> void:
	if is_visible_in_tree():
		var now := Time.get_time_dict_from_system()
		clock_face.text = "%02d:%02d" % [now.hour, now.minute]


func _build_board() -> void:
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_body.add_child(board)
	board.add_child(compact)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 13)
	board.add_child(columns)
	route.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	route.follow_focus = true
	columns.add_child(route)
	stops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stops.add_theme_constant_override("separation", 2)
	route.add_child(stops)
	var poster := VBoxContainer.new()
	poster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(poster)
	var frame := Panel.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", VisualStyle.pixel_box(INK, RAIL, 1))
	poster.add_child(frame)
	for layer in [backdrop, exterior]:
		frame.add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_type(preview_code, 13, AMBER)
	poster.add_child(preview_code)
	_set_type(preview_title, 23, PAPER)
	preview_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	poster.add_child(preview_title)
	_set_type(preview_description, 15, MUTED)
	preview_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	poster.add_child(preview_description)


func _build_counter() -> void:
	counter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	counter.follow_focus = true
	counter.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_body.add_child(counter)
	var stock := PanelContainer.new()
	stock.add_theme_stylebox_override("panel", VisualStyle.pixel_box(PAPER, Color("#a49a7d"), 2))
	stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counter.add_child(stock)
	ticket.add_theme_constant_override("separation", 10)
	stock.add_child(ticket)
	_set_type(machine_destination, 23, PRINT)
	machine_destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticket.add_child(machine_destination)
	ticket.add_child(HSeparator.new())
	ticket.add_child(booking)
	booking.add_theme_constant_override("separation", 10)
	settings_button.text = "Trip settings"
	settings_button.toggle_mode = true
	settings_button.custom_minimum_size.y = 40
	settings_button.toggled.connect(settings.set_visible)
	ticket.add_child(settings_button)
	settings.visible = false
	ticket.add_child(settings)


func _build_tray() -> void:
	add_child(tray)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tray.add_child(row)
	tray_code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tray_code)
	row.add_child(VSeparator.new())
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 0)
	row.add_child(copy)
	tray_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tray_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(tray_title)
	copy.add_child(tray_detail)
	stub.custom_minimum_size = Vector2(108, 34)
	row.add_child(stub)
	for child in tray.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_tray()


func _paint_tray() -> void:
	tray.destination = _stop_name() if issued else ""
	tray.mouse_default_cursor_shape = Control.CURSOR_DRAG if issued else Control.CURSOR_ARROW
	stub.visible = issued
	stub.stop_number = active_index + 1
	stub.punched = station == Station.DEPARTING
	stub.queue_redraw()
	var ink := PRINT if issued else PAPER
	tray.add_theme_stylebox_override("panel", VisualStyle.pixel_box(PAPER if issued else INK, RAIL, 2))
	_set_type(tray_code, 16, ink if issued else AMBER)
	_set_type(tray_title, 20, ink)
	_set_type(tray_detail, 14, ink if issued else MUTED)
	tray_code.text = "TICKET   /   %02d" % (active_index + 1) if issued else "BAY   /   01"
	if not issued:
		tray_title.text = "Next bus    %s" % _stop_name()
		tray_detail.text = "Choose a stop at the departures board. Collect your ticket at the window."


func _set_type(label: Label, points: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)


func _fit() -> void:
	var narrow := stage.size.x < 760
	var sides := 10.0 if narrow else minf(145, stage.size.x * 0.1)
	var vertical := 6.0 if stage.size.y < 420 else 20.0
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = sides
	sheet.offset_right = -sides
	sheet.offset_top = vertical
	sheet.offset_bottom = -vertical
	route.visible = not narrow
	route.custom_minimum_size.x = clampf(stage.size.x * 0.29, 180, 335)
	compact.visible = narrow
	booking.vertical = narrow


func fill_route(options: OptionButton, venues: Array) -> void:
	model = options
	model.allow_reselect = true
	for venue in venues:
		descriptions[venue.id] = str(venue.get("visual_context", {}).get("description", ""))
	var group := ButtonGroup.new()
	for index in model.item_count:
		var stop := Button.new()
		stop.name = str(model.get_item_metadata(index))
		stop.text = "%02d   %s" % [index + 1, model.get_item_text(index)]
		stop.toggle_mode = true
		stop.button_group = group
		stop.clip_text = true
		stop.alignment = HORIZONTAL_ALIGNMENT_LEFT
		stop.custom_minimum_size.y = 42
		for state in ["normal", "pressed", "hover", "hover_pressed"]:
			stop.add_theme_stylebox_override(state, VisualStyle.pixel_box(INK if state == "normal" else Color("#39504a"), RAIL, 0))
		stop.add_theme_color_override("font_color", PAPER)
		stop.add_theme_color_override("font_pressed_color", AMBER)
		stop.mouse_entered.connect(_preview.bind(index))
		stop.focus_entered.connect(_preview.bind(index))
		stop.pressed.connect(choose_stop.bind(index))
		stops.add_child(stop)


func _stop_name() -> String:
	return model.get_item_text(active_index) if model != null and active_index >= 0 else ""


func _preview(index: int) -> void:
	var id := str(model.get_item_metadata(index))
	preview_title.text = model.get_item_text(index)
	preview_code.text = "STOP %02d    /    %02d" % [index + 1, model.item_count]
	preview_description.text = str(descriptions.get(id, ""))
	var art := "grand_casino" if id.begins_with("grand_casino_") else id
	if preview_art == art:
		return
	preview_art = art
	for part in ["backdrops", "exteriors"]:
		var path := "res://assets/art/travel/%s/%s.png" % [part, art]
		var target := backdrop if part == "backdrops" else exterior
		target.texture = load(path) if ResourceLoader.exists(path) else null


func show_stop(options: OptionButton) -> void:
	if active_index != options.selected:
		issued = false
	active_index = options.selected
	if active_index < 0 or active_index >= stops.get_child_count():
		return
	var stop: Button = stops.get_child(active_index)
	stop.set_pressed_no_signal(true)
	machine_destination.text = "%02d    %s" % [active_index + 1, _stop_name()]
	if station == Station.BOARD:
		_preview(active_index)
	if not issued:
		_paint_tray()


func choose_stop(index: int) -> void:
	stop_selected.emit(index)
	terminal_cue.emit("book_close")
	open_window(true)


func _set_station(next: Station) -> void:
	station = next
	var at_sheet := station in [Station.BOARD, Station.WINDOW]
	shade.visible = at_sheet
	sheet.visible = at_sheet
	board.visible = station == Station.BOARD
	counter.visible = station == Station.WINDOW
	platform.set_controls(station == Station.PLATFORM)
	tray.visible = not at_sheet


func open_board() -> void:
	_set_station(Station.BOARD)
	sheet_title.text = "Departures   /   Select a stop"
	_preview(active_index)
	var entry: Control = model if compact.visible else stops.get_child(active_index)
	entry.grab_focus()
	if route.visible:
		route.ensure_control_visible.call_deferred(entry)


func open_window(from_board: bool) -> void:
	window_from_board = from_board
	_set_station(Station.WINDOW)
	sheet_title.text = "Ticket window"
	for group in booking.get_children():
		var option := group.get_child(-1) as OptionButton
		if option != null and not option.disabled:
			option.grab_focus()
			return
	settings_button.grab_focus()


func trip_edited(_value: Variant) -> void:
	if issued:
		issued = false
		_paint_tray()


func print_ticket(area: String, scenario: String) -> void:
	if station != Station.WINDOW:
		return
	issued = true
	_set_station(Station.PLATFORM)
	_paint_tray()
	tray_title.text = _stop_name()
	tray_detail.text = "%s   ·   %s     /     Drag ticket to the bus or select Board bus." % [area, scenario]
	terminal_cue.emit("slip_written")
	if not reduced_motion:
		tray.scale.y = 0.12
		print_tween = create_tween()
		print_tween.tween_property(tray, "scale:y", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	platform.boarding.grab_focus()


func _at_bus() -> void:
	if not issued:
		open_window(false)
		return
	if station != Station.PLATFORM:
		return
	_set_station(Station.DEPARTING)
	stub.punched = true
	stub.queue_redraw()
	tray_detail.text = "Departing Bay 01"
	terminal_cue.emit("door")
	platform.depart(reduced_motion, _finish_boarding)


func _finish_boarding() -> void:
	if station == Station.DEPARTING and is_visible_in_tree():
		boarding_requested.emit()


func consume_back() -> bool:
	if station == Station.DEPARTING:
		return true
	if station == Station.WINDOW and window_from_board:
		open_board()
		return true
	if station in [Station.WINDOW, Station.BOARD]:
		var origin := platform.window if station == Station.WINDOW else platform.departures
		_set_station(Station.PLATFORM)
		origin.grab_focus()
		return true
	return false


func _on_visibility_changed() -> void:
	if not is_node_ready():
		return
	platform.reset_bus()
	_update_clock()
	if print_tween != null:
		print_tween.kill()
	tray.scale = Vector2.ONE
	issued = false
	_set_station(Station.PLATFORM)
	_paint_tray()
