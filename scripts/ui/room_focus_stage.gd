extends Container

# These are the same canvases used for ordinary room and game play.
# The room's actual projected fixture supplies the start of the close-up.
var room: PixelSceneCanvas
var surface: GameSurfaceCanvas
var last_pose := ""
var soft_focus := ColorRect.new()
var object_id := ""
var progress := 0.0
var motion: Tween

func install(room_canvas: PixelSceneCanvas, game_canvas: GameSurfaceCanvas) -> void:
	room = room_canvas
	surface = game_canvas
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	add_child(room)
	soft_focus.mouse_filter = Control.MOUSE_FILTER_STOP
	soft_focus.gui_input.connect(_outside_cabinet_input)
	var blur := ShaderMaterial.new()
	blur.shader = preload("res://scripts/ui/room_focus_blur.gdshader")
	soft_focus.material = blur
	soft_focus.hide()
	add_child(soft_focus)
	add_child(surface)


func focus(id: String, reduced_motion: bool) -> void:
	if id == object_id: return
	object_id = id
	if motion != null: motion.kill()
	var goal := 0.0 if id.is_empty() else 1.0
	if reduced_motion or not is_visible_in_tree():
		_set_progress(goal)
	else:
		motion = create_tween()
		motion.tween_method(_set_progress, progress, goal, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(room) or not room.visible or room.room_observer.is_empty() or not room.observer_clock.is_valid(): return
	var pose := preload("res://scripts/core/room_observer.gd").pose(room.room_observer, room.observer_clock.call())
	if pose == last_pose: return
	last_pose = pose
	# Gaze is gameplay information. Refresh its discrete changes even with reduced motion.
	room.queue_redraw()
	if surface.visible: surface.queue_redraw()


func _outside_cabinet_input(event: InputEvent) -> void:
	if object_id.is_empty() or not surface.visible: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		soft_focus.accept_event()
		surface.emit_signal("surface_action", "surface_back", -1, false)


func _set_progress(value: float) -> void:
	progress = value
	soft_focus.visible = value > 0.01 and room.visible
	soft_focus.material.set_shader_parameter("strength", value)
	if not object_id.is_empty(): surface.modulate.a = smoothstep(0.0, 0.72, value)
	else: surface.modulate.a = 1.0
	queue_sort()


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN or not is_instance_valid(surface): return
	var full := Rect2(Vector2.ZERO, size)
	fit_child_in_rect(room, full)
	fit_child_in_rect(soft_focus, full)
	if object_id.is_empty():
		fit_child_in_rect(surface, full)
		return
	var board := surface.surface_board_size()
	var scale_to_fit := minf(size.x * 0.85 / board.x, size.y * 0.995 / board.y)
	var extent := board * scale_to_fit
	var center := size * Vector2(0.44, 0.50)
	var target := Rect2(center - extent * 0.5, extent)
	var source := room.global_rect_for_object(object_id)
	if source.has_area():
		source.position = get_global_transform().affine_inverse() * source.position
	else:
		source = Rect2(center - extent * 0.1, extent * 0.2)
	fit_child_in_rect(surface, Rect2(source.position.lerp(target.position, progress), source.size.lerp(target.size, progress)))
