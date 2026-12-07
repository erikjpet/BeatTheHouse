extends Control

signal board_opened
signal window_opened
signal board_bus

const TERMINAL := preload("res://assets/art/travel/night_bus_terminal.png")
const BUS := preload("res://assets/art/travel/back_alley_bar/bus_arrival.png")

class StationHotspot extends Button:
	var accepts_ticket: Callable

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return accepts_ticket.is_valid() and accepts_ticket.call(data)

	func _drop_data(at_position: Vector2, data: Variant) -> void:
		if _can_drop_data(at_position, data):
			pressed.emit()

	var caption: String:
		set(value):
			caption = value
			accessibility_name = value
			queue_redraw()

	func _draw() -> void:
		var font := get_theme_font("font")
		var point_size := 13 if size.x < 145 else 16
		var measured := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size)
		var plate := Rect2(Vector2((size.x - measured.x - 34) / 2.0, size.y - 35), Vector2(measured.x + 34, 33))
		var lit := is_hovered() or has_focus()
		draw_rect(plate.grow(2), Color("#0e171e"))
		draw_rect(plate, Color("#ffce80") if lit else Color("#193738"))
		draw_rect(plate, Color("#ffce80"), false, 1)
		var ink := Color("#192223") if lit else Color("#ffebbe")
		draw_circle(plate.position + Vector2(11, 16), 3, ink)
		draw_string(font, plate.position + Vector2(21, 22), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size, ink)


var departures := StationHotspot.new()
var window := StationHotspot.new()
var boarding := StationHotspot.new()
var coach := TextureRect.new()
var departure_tween: Tween


func _ready() -> void:
	clip_contents = true
	var scene := TextureRect.new()
	scene.texture = TERMINAL
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_SCALE
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var atlas := AtlasTexture.new()
	atlas.atlas = BUS
	atlas.region = Rect2(16, 196, 1743, 555)
	coach.texture = atlas
	coach.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coach.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coach)
	_add_hotspot(departures, "Departures board", board_opened.emit)
	_add_hotspot(window, "Ticket window", window_opened.emit)
	_add_hotspot(boarding, "Board bus", board_bus.emit)
	resized.connect(_place)
	_place()


func _add_hotspot(button: StationHotspot, caption: String, action: Callable) -> void:
	button.caption = caption
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(action)
	add_child(button)


func _place() -> void:
	var width := size.x * 0.405
	var height := minf(size.y * 0.39, width * 555.0 / 1743.0)
	coach.size = Vector2(width, height)
	if departure_tween == null or not departure_tween.is_running():
		coach.position = Vector2(size.x * 0.59, size.y * 0.84 - height)
	# The painted ticket booth, timetable and bus occupy distinct hit areas.
	_set_area(window, Rect2(0.13, 0.42, 0.26, 0.34))
	_set_area(departures, Rect2(0.405, 0.39, 0.19, 0.25))
	_set_area(boarding, Rect2(0.595, 0.48, 0.405, 0.44))
	if size.x < 720:
		for index in 3:
			_set_area([window, departures, boarding][index], Rect2(index / 3.0, 0.58, 1.0 / 3.0, 0.37))


func _set_area(button: Button, box: Rect2) -> void:
	button.position = size * box.position
	button.size = size * box.size


func set_controls(enabled: bool) -> void:
	for button in [departures, window, boarding]:
		button.visible = enabled


func reset_bus() -> void:
	if departure_tween != null:
		departure_tween.kill()
	departure_tween = null
	_place()


func depart(reduced_motion: bool, arrived: Callable) -> void:
	if reduced_motion:
		arrived.call()
		return
	departure_tween = create_tween()
	departure_tween.tween_property(coach, "position:x", size.x + 12, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	departure_tween.tween_callback(arrived)
