class_name RunReportTimelineCanvas
extends Control

# Draws and replays the run-report travel/action timeline from prepared entries,
# with presentation-only progress control.

signal seek_requested(progress: float)


const BAND_COLORS := [
	Color("#245b78"), Color("#70406f"), Color("#6b5524"),
	Color("#28614f"), Color("#573f7d"), Color("#75402e"),
]

var heat_samples: Array = []
var environment_bands: Array = []
var heat_points := PackedVector2Array()
var replay_progress := 0.0
var dragging := false


func set_timeline(timeline: Dictionary) -> void:
	heat_samples = timeline.get("heat_samples", [])
	environment_bands = timeline.get("environment_bands", [])
	replay_progress = 0.0
	_rebuild_heat_points()
	queue_redraw()


func set_replay_progress(progress: float) -> void:
	var next := clampf(progress, 0.0, 1.0)
	if is_equal_approx(next, replay_progress):
		return
	replay_progress = next
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		seek_requested.emit(clampf(replay_progress+(-0.05 if event.is_action_pressed("ui_left") else 0.05),0,1))
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: grab_focus()
		dragging = event.pressed
		_seek_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		_seek_from_x(event.position.x)
		accept_event()


func _seek_from_x(local_x: float) -> void:
	var graph := _graph_rect()
	seek_requested.emit(clampf((local_x - graph.position.x) / maxf(1.0, graph.size.x), 0.0, 1.0))


func _draw() -> void:
	var graph := _graph_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color("#ecdbb8"))
	draw_line(Vector2(graph.position.x, graph.position.y), Vector2(graph.end.x, graph.position.y), Color("#814857", 0.72), 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(graph.position.x + 3.0, graph.position.y + 11.0), "CAPTURE 100", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#704251"))
	for level in [0.25,0.5,0.75]:
		var y := graph.position.y+graph.size.y*float(level)
		draw_dashed_line(Vector2(graph.position.x,y),Vector2(graph.end.x,y),Color("#bda889"),1,4)
	if heat_points.size() >= 2:
		draw_polyline(heat_points, Color("#8d3f45"), 3.0, true)
	var band_rect := Rect2(graph.position.x, graph.end.y + 4.0, graph.size.x, maxf(12.0, size.y - graph.end.y - 7.0))
	for value in environment_bands:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var band: Dictionary = value
		var start := clampf(float(band.get("start_progress", 0.0)), 0.0, 1.0)
		var finish := clampf(float(band.get("end_progress", start)), start, 1.0)
		var rect := Rect2(band_rect.position + Vector2(start * band_rect.size.x, 0.0), Vector2(maxf(2.0, (finish - start) * band_rect.size.x), band_rect.size.y))
		var color: Color = BAND_COLORS[int(band.get("color_index", 0)) % BAND_COLORS.size()]
		draw_rect(rect, color)
		if rect.size.x >= 70.0:
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(3.0, rect.size.y - 3.0), str(band.get("label", "Venue")).left(16), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 6.0, 9, Color("#fff0cf"))
	var cursor_x := graph.position.x + replay_progress * graph.size.x
	draw_line(Vector2(cursor_x, graph.position.y), Vector2(cursor_x, band_rect.end.y), Color("#20594f"), 2.0)
	draw_circle(Vector2(cursor_x, graph.position.y + 4.0), 4.0, Color("#20594f"))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), Color("#857351", 0.28), false, 1.0)
	if has_focus(): draw_rect(Rect2(Vector2.ZERO,size).grow(-2),Color("#805b30"),false,2)


func _graph_rect() -> Rect2:
	return Rect2(Vector2(8.0, 5.0), Vector2(maxf(1.0, size.x - 16.0), maxf(24.0, size.y - 31.0)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_rebuild_heat_points()
		queue_redraw()


func _rebuild_heat_points() -> void:
	heat_points = PackedVector2Array()
	var graph := _graph_rect()
	var previous_point := Vector2.ZERO
	var has_previous := false
	for value in heat_samples:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var sample: Dictionary = value
		var point := Vector2(
			graph.position.x + clampf(float(sample.get("progress", 0.0)), 0.0, 1.0) * graph.size.x,
			graph.end.y - clampf(float(sample.get("heat_value", 0)) / 100.0, 0.0, 1.0) * graph.size.y
		)
		if has_previous:
			# Heat is state changed by discrete events. Hold the previous value until
			# the event timestamp, then move vertically; diagonal interpolation made
			# heat look as though it accumulated in the wrong location over hours.
			heat_points.append(Vector2(point.x, previous_point.y))
		heat_points.append(point)
		previous_point = point
		has_previous = true
	if heat_points.size() == 1:
		heat_points.append(Vector2(graph.end.x, heat_points[0].y))
	elif heat_points.size() >= 2 and heat_points[-1].x < graph.end.x:
		heat_points.append(Vector2(graph.end.x, heat_points[-1].y))
