extends Control

signal seek_requested(progress: float)

const Model := preload("res://scripts/ui/run_report_view_model.gd")
const MINT := Color("#85e8cd")
const GOLD := Color("#edc277")
const IVORY := Color("#fff0ce")
const HEADER_HEIGHT := 25

var frames: Array = []
var dwell_minutes := {}
var selected := -1
var first := 0
var exposure := 1.0
var touch_id := -1
var touch_start_y := 0.0
var touch_first := 0
var touch_scrolled := false


func _ready() -> void:
	focus_mode = FOCUS_ALL
	clip_contents = true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	accessibility_name = "Route itinerary. Select a stop to see its arrival and Heat."
	resized.connect(func(): set_visit(selected, true))


func install(timeline: Dictionary) -> void:
	frames = timeline.get("travel_keyframes", [])
	dwell_minutes.clear()
	for segment: Dictionary in timeline.get("replay_segments", []):
		if segment.get("kind") == "dwell":
			var arrival := int(segment.get("start_game_clock_minutes", 0))
			var departure := int(segment.get("end_game_clock_minutes", arrival))
			dwell_minutes[int(segment.get("leg_index", 0))] = maxi(0, departure - arrival)
	first = 0
	selected = -1
	touch_id = -1
	queue_redraw()


func _row_height() -> int:
	var visible_goal := clampi(frames.size(), 1, 6)
	return clampi(floori((size.y - HEADER_HEIGHT - 2) / visible_goal), 29, 36)


func _capacity() -> int:
	return maxi(1, floori((size.y - HEADER_HEIGHT - 2) / _row_height()))


func set_visit(index: int, force := false) -> void:
	if selected == index and not force:
		return
	selected = index
	if index < first:
		first = index
	elif index >= first + _capacity():
		first = index - _capacity() + 1
	_scroll_to(first)
	if selected >= 0 and selected < frames.size():
		accessibility_description = "%s, %s" % [frames[selected].get("label", "Stop"), _detail(selected)]


func _scroll_to(index: int) -> void:
	first = clampi(index, 0, maxi(0, frames.size() - _capacity()))
	queue_redraw()


func _detail(index: int) -> String:
	var frame: Dictionary = frames[index]
	var text := Model.format_game_clock(int(frame.get("game_clock_minutes", RunState.GAME_CLOCK_START_MINUTE)))
	if dwell_minutes.has(index):
		text += "  ·  %dm" % int(dwell_minutes[index])
	return text


func _row_at(y: float) -> int:
	var row := floori((y - HEADER_HEIGHT) / _row_height())
	var index := first + row
	return index if row >= 0 and row < _capacity() and index < frames.size() else -1


func _choose(index: int) -> void:
	if index >= 0 and index < frames.size():
		seek_requested.emit(float(frames[index].get("progress", 0)))


func _get_tooltip(at: Vector2) -> String:
	var index := _row_at(at.y)
	if index < 0:
		return "Select an arrival to seek. Scroll for more stops."
	return "%02d  %s\n%s" % [index + 1, frames[index].get("label", "Stop"), _detail(index)]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			grab_focus()
			touch_id = event.index
			touch_start_y = event.position.y
			touch_first = first
			touch_scrolled = false
		elif event.index == touch_id and not event.pressed:
			if not event.canceled and not touch_scrolled:
				_choose(_row_at(event.position.y))
			touch_id = -1
		else:
			return
	elif event is InputEventScreenDrag and event.index == touch_id:
		var distance: float = touch_start_y - event.position.y
		if absf(distance) > 8:
			touch_scrolled = true
		if touch_scrolled:
			_scroll_to(touch_first + roundi(distance / _row_height()))
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				grab_focus()
				_choose(_row_at(event.position.y))
			MOUSE_BUTTON_WHEEL_UP:
				_scroll_to(first - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_scroll_to(first + 1)
			_:
				return
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		if frames.is_empty():
			return
		var step := 1 if event.is_action_pressed("ui_down") else -1
		_choose(clampi(selected + step, 0, frames.size() - 1))
	else:
		return
	accept_event()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("#17252d"))
	draw_rect(Rect2(0, 0, 2, size.y), Color("#47635f"))
	draw_string(font, Vector2(9, 17), "ITINERARY", HORIZONTAL_ALIGNMENT_LEFT, size.x - 18, 12, GOLD)
	if frames.size() > _capacity():
		var window := "%d–%d / %d" % [first + 1, mini(first + _capacity(), frames.size()), frames.size()]
		draw_string(font, Vector2(size.x - 63, 17), window, HORIZONTAL_ALIGNMENT_RIGHT, 57, 10, MINT)
	for index in range(first, mini(frames.size(), first + _capacity())):
		var row := index - first
		var opacity := smoothstep(row * 0.05, 0.37 + row * 0.05, exposure)
		var y := HEADER_HEIGHT + row * _row_height() + (1 - opacity) * 6
		var tint := MINT if index == selected else IVORY
		if index == selected:
			draw_rect(Rect2(4, y, size.x - 8, _row_height() - 2), Color("#23423e"))
			draw_rect(Rect2(4, y, 2, _row_height() - 2), MINT)
		draw_string(font, Vector2(10, y + 14), "%02d" % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, 22, 12, Color(GOLD, opacity))
		draw_string(font, Vector2(35, y + 14), str(frames[index].get("label", "Stop")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 39, 14, Color(tint, opacity))
		var detail := _detail(index).replace("Day ", "D") if size.x < 170 else _detail(index)
		draw_string(font, Vector2(35, y + mini(29, _row_height() - 2)), detail, HORIZONTAL_ALIGNMENT_LEFT, size.x - 39, 11, Color("#c1cbc0", opacity))
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), GOLD, false, 1)
