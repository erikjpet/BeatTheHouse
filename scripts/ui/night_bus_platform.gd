extends Control

var minute := -1
var hour := 0


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 5.0
	add_child(timer)
	timer.timeout.connect(_read_clock)
	visibility_changed.connect(_read_clock)
	timer.start()
	_read_clock()


func _read_clock() -> void:
	if not is_visible_in_tree():
		return
	var now := Time.get_time_dict_from_system()
	if minute != now.minute or hour != now.hour:
		minute = now.minute
		hour = now.hour
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var ink := Color("#412b22")
	draw_circle(center, 21, Color("#da9c56"))
	for mark in 12:
		var axis := Vector2.UP.rotated(TAU * mark / 12.0)
		draw_line(center + axis * 17, center + axis * 20, ink, 1.5)
	draw_line(center, center + Vector2.UP.rotated(TAU * (hour + minute / 60.0) / 12.0) * 11, ink, 2.5)
	draw_line(center, center + Vector2.UP.rotated(TAU * minute / 60.0) * 17, ink, 2.0)
	draw_circle(center, 2, ink)
