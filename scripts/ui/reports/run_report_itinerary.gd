extends Control

signal seek_requested(progress: float)

const Model := preload("res://scripts/ui/reports/run_report_view_model.gd")
const MINT := Color("#85e8cd")
const GOLD := Color("#edc277")
const IVORY := Color("#fff0ce")
const CELL_WIDTH := 124.0
const SCROLL_MARGIN := 20.0

var frames: Array = []
var dwell_minutes := {}
var selected := -1
var first := 0
var exposure := 1.0
var touch_id := -1
var touch_start_x := 0.0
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


func _capacity() -> int:
	var count := maxi(1, floori(size.x / CELL_WIDTH))
	if frames.size() > count:
		count = maxi(1, floori((size.x - SCROLL_MARGIN * 2) / CELL_WIDTH))
	return count


func _margin() -> float:
	return SCROLL_MARGIN if frames.size() > _capacity() else 0.0


func _cell_width() -> float:
	return (size.x - _margin() * 2) / maxi(1, mini(frames.size(), _capacity()))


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


func _index_at(x: float) -> int:
	if x < _margin() or x >= size.x - _margin(): return -1
	var index := first + floori((x - _margin()) / maxf(1, _cell_width()))
	return index if index < frames.size() else -1


func _tap(x: float) -> void:
	if x < _margin():
		_scroll_to(first - 1)
	elif x >= size.x - _margin():
		_scroll_to(first + 1)
	else:
		_choose(_index_at(x))


func _choose(index: int) -> void:
	if index >= 0 and index < frames.size():
		seek_requested.emit(float(frames[index].get("progress", 0)))


func _get_tooltip(at: Vector2) -> String:
	var index := _index_at(at.x)
	if index < 0:
		return "Select an arrival to seek. Scroll for more stops."
	return "%02d  %s\n%s" % [index + 1, frames[index].get("label", "Stop"), _detail(index)]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			grab_focus()
			touch_id = event.index
			touch_start_x = event.position.x
			touch_first = first
			touch_scrolled = false
		elif event.index == touch_id and not event.pressed:
			if not event.canceled and not touch_scrolled:
				_tap(event.position.x)
			touch_id = -1
		else:
			return
	elif event is InputEventScreenDrag and event.index == touch_id:
		var distance: float = touch_start_x - event.position.x
		if absf(distance) > 8:
			touch_scrolled = true
		if touch_scrolled:
			_scroll_to(touch_first + roundi(distance / maxf(1, _cell_width())))
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				grab_focus()
				_tap(event.position.x)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
				_scroll_to(first - 1)
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
				_scroll_to(first + 1)
			_:
				return
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		if frames.is_empty():
			return
		var step := 1 if event.is_action_pressed("ui_right") else -1
		_choose(clampi(selected + step, 0, frames.size() - 1))
	else:
		return
	accept_event()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("#17252d"))
	var margin := _margin()
	var cell := _cell_width()
	for index in range(first, mini(frames.size(), first + _capacity())):
		var slot := index - first
		var x := margin + slot * cell
		var opacity := smoothstep(slot * 0.04, 0.35 + slot * 0.04, exposure)
		var color := MINT if index == selected else IVORY
		if index == selected:
			draw_rect(Rect2(x, 0, cell-1, size.y), Color("#23423e"))
			draw_rect(Rect2(x, 0, cell-1, 2), MINT)
		elif slot > 0:
			draw_line(Vector2(x, 5), Vector2(x, size.y-5), Color("#45605d"), 1)
		draw_string(font, Vector2(x+5, 16), "%02d" % (index+1), HORIZONTAL_ALIGNMENT_LEFT, 24, 12, Color(GOLD, opacity))
		draw_string(font, Vector2(x+28, 16), str(frames[index].get("label","Stop")), HORIZONTAL_ALIGNMENT_LEFT, cell-32, 14, Color(color, opacity))
		draw_string(font, Vector2(x+6, 32), _detail(index).replace("Day ","D"), HORIZONTAL_ALIGNMENT_LEFT, cell-10, 11, Color("#c1cbc0", opacity))
	if margin > 0:
		draw_string(font, Vector2(0, 26), "‹", HORIZONTAL_ALIGNMENT_CENTER, margin, 21, GOLD if first > 0 else Color("#536668"))
		draw_string(font, Vector2(size.x-margin, 26), "›", HORIZONTAL_ALIGNMENT_CENTER, margin, 21, GOLD if first + _capacity() < frames.size() else Color("#536668"))
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), GOLD, false, 1)
