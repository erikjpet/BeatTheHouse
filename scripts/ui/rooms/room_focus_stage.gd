extends Container

const TABLE := "fixture:swap_table"
const VendorDisplay := preload("res://scripts/ui/tickets/scratch_vendor_display.gd")
var table: VendorDisplay
const Inspection := preload("res://scripts/ui/tickets/scratch_vendor_inspection.gd")
var inspection: Inspection
const PriceScreen := preload("res://scripts/ui/tickets/scratch_vendor_price_screen.gd")
var price_screen: PriceScreen
var room: PixelSceneCanvas
var sal_machine: GameSurfaceCanvas
var surface: GameSurfaceCanvas
var last_pose := ""
var soft_focus := ColorRect.new()
var blur_strength := 1.0
var _distortion_capture := Node2D.new()
var _focused_distortion := DrunkDistortionOverlay.new()
var _compositing_distortion := false
var table_back := preload("res://scripts/ui/table_click.gd").new()
var object_id := ""
var progress := 0.0
var motion: Tween
var _expanded_table := false


func _ready() -> void:
	var window := get_viewport() as Window
	if window != null:
		window.size_changed.connect(_fit_table_window, CONNECT_DEFERRED)
		visibility_changed.connect(_fit_table_window)


func _fit_table_window() -> void:
	# A fixed-aspect window would still letterbox the entire room outside the
	# canvas. Only expand a seated landscape table, never an embedded TV.
	var window := get_viewport() as Window
	if window == null:
		return
	var seated := is_visible_in_tree() and room != null and not room.table_focus_object.is_empty()
	if seated and window.size.x > window.size.y:
		if window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP:
			_expanded_table = true
			window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	elif _expanded_table:
		_expanded_table = false
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _exit_tree() -> void:
	if _expanded_table:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func install(room_canvas: PixelSceneCanvas, game_canvas: GameSurfaceCanvas) -> void:
	room = room_canvas
	surface = game_canvas
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	add_child(room)
	soft_focus.mouse_filter = Control.MOUSE_FILTER_STOP
	soft_focus.gui_input.connect(_outside_cabinet_input)
	var blur := ShaderMaterial.new()
	blur.shader = preload("res://scripts/ui/rooms/room_focus_blur.gdshader")
	soft_focus.material = blur
	soft_focus.hide()
	add_child(soft_focus)
	add_child(surface)
	add_child(_distortion_capture)
	_focused_distortion.name = "FocusedDrunkDistortionOverlay"
	_focused_distortion.protected_rect_limit = DrunkDistortionOverlay.SHADER_RECT_CAPACITY
	add_child(_focused_distortion)


func install_sal_machine(machine: GameSurfaceCanvas) -> void:
	sal_machine = machine
	sal_machine.hide()
	add_child(sal_machine)


func install_table(display: VendorDisplay) -> void:
	table = display
	add_child(table)
	inspection = Inspection.new()
	add_child(inspection)
	price_screen = PriceScreen.new()
	add_child(price_screen)
	table.visibility_changed.connect(_place_price_screen)
	_place_price_screen()
	room.view_geometry_changed.connect(_table_geometry_changed)
	room.draw.connect(_redraw_table)


func _table_geometry_changed() -> void:
	if table.visible: fit_child_in_rect(table, room._board_rect_to_local_rect(room._ticket_furniture_rect()))
	_place_price_screen()


func _place_price_screen() -> void:
	price_screen.visible = table.visible and not table.sal_table
	if not price_screen.visible:
		inspection.reserve_monitor(Rect2())
		return
	var bounds := table.get_transform() * table.price_screen_rect()
	price_screen.fit_in(bounds)
	inspection.reserve_monitor(inspection.get_transform().affine_inverse() * bounds)


func _redraw_table() -> void:
	if table.visible: table.queue_redraw()


func focus(id: String, reduced_motion: bool, tabletop: bool = false) -> void:
	if id == object_id and tabletop == (not room.table_focus_object.is_empty()): return
	# Retain the seated blur strength for the glide back into the room.
	if not id.is_empty():
		blur_strength = 0.48 if tabletop else 1.0
	room.table_focus_object = id if tabletop else ""
	_fit_table_window()
	table_back.reset()
	object_id = id
	if room.ticket_table_focused != (id == TABLE):
		room.ticket_table_focused = id == TABLE
		room._invalidate_camera_target()
	if motion != null: motion.kill()
	var goal := 0.0 if id.is_empty() else 1.0
	if reduced_motion or not is_visible_in_tree():
		_set_progress(goal)
	else:
		motion = create_tween()
		motion.tween_method(_set_progress, progress, goal, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	_update_focused_distortion()
	if not is_visible_in_tree() or not is_instance_valid(room) or not room.visible or room.room_observer.is_empty() or not room.observer_clock.is_valid(): return
	var pose := preload("res://scripts/core/rooms/room_observer.gd").pose(room.room_observer, room.observer_clock.call())
	if pose == last_pose: return
	last_pose = pose
	room.queue_redraw()
	if surface.visible: surface.queue_redraw()


func _update_focused_distortion() -> void:
	if not is_instance_valid(room) or not is_instance_valid(surface):
		return
	var room_overlay := room.drunk_distortion_overlay
	var cabinet_overlay := surface.drunk_distortion_overlay
	if room_overlay == null or cabinet_overlay == null:
		return
	var use_combined := room.is_visible_in_tree() and surface.is_visible_in_tree() \
			and room_overlay.is_distortion_requested() and cabinet_overlay.is_distortion_requested()
	if use_combined != _compositing_distortion:
		_compositing_distortion = use_combined
		room_overlay.set_composited_by_stage(use_combined)
		cabinet_overlay.set_composited_by_stage(use_combined)
		RenderingServer.canvas_item_set_copy_to_backbuffer(_distortion_capture.get_canvas_item(), use_combined, Rect2())
		if not use_combined:
			_focused_distortion.set_drunk_level(0)
	if not use_combined:
		return
	_focused_distortion.set_drunk_level(cabinet_overlay.requested_drunk_level())
	var protected: Array = []
	var stage_inverse := _focused_distortion.get_global_transform().affine_inverse()
	cabinet_overlay.append_protected_rects_in_space(protected, stage_inverse * cabinet_overlay.get_global_transform())
	room_overlay.append_protected_rects_in_space(protected, stage_inverse * room_overlay.get_global_transform())
	_focused_distortion.set_ui_protected_rects(protected)


func _outside_cabinet_input(event: InputEvent) -> void:
	if object_id == "sal_ticket_machine" and sal_machine != null and sal_machine.visible:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			soft_focus.accept_event()
			sal_machine.close_counter()
		return
	if object_id.is_empty() or (object_id != TABLE and not surface.visible): return
	if object_id == TABLE and event is InputEventMouseMotion:
		table_back.completed(event)
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	if object_id == TABLE:
		soft_focus.accept_event()
		if table_back.completed(event,"back"): table.touch.emit("leave","")
	elif event.pressed:
		soft_focus.accept_event()
		surface.emit_signal("surface_action","surface_back",-1,false)


func _set_progress(value: float) -> void:
	progress = value
	soft_focus.visible = value > 0.01 and room.visible
	soft_focus.material.set_shader_parameter("strength", value * blur_strength)
	if not object_id.is_empty(): surface.modulate.a = smoothstep(0.0, 0.72, value)
	else: surface.modulate.a = 1.0
	queue_sort()


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN or not is_instance_valid(surface): return
	var full := Rect2(Vector2.ZERO, size)
	if inspection != null: fit_child_in_rect(inspection, full)
	fit_child_in_rect(room, full)
	fit_child_in_rect(soft_focus, full)
	fit_child_in_rect(_focused_distortion, full)
	if is_instance_valid(table) and table.visible:
		fit_child_in_rect(table, room._board_rect_to_local_rect(room._ticket_furniture_rect()))
		_place_price_screen()
	if object_id.is_empty() or object_id == TABLE:
		fit_child_in_rect(surface, full)
		return
	var cabinet := sal_machine if object_id == "sal_ticket_machine" else surface
	if cabinet == null: return
	var board := cabinet.surface_board_size()
	if not room.table_focus_object.is_empty():
		# Fit the playable layout uniformly, then give the scenery the full width.
		# The canvas centers the original board and maps input through that same fit.
		var height := minf(size.x / board.x * board.y, size.y * 0.94)
		var top := size.y - height + size.y * 0.045 * (1.0 - progress)
		fit_child_in_rect(surface, Rect2(0, top, size.x, height))
		return
	var wide_cabinet := object_id in ["game:scratch_tickets", "sal_ticket_machine"]
	var width_fraction := 0.98 if wide_cabinet else 0.85
	var scale_to_fit := minf(size.x * width_fraction / board.x, size.y * 0.995 / board.y)
	var extent := board * scale_to_fit
	var center := size * Vector2(0.50 if wide_cabinet else 0.44, 0.50)
	var target := Rect2(center - extent * 0.5, extent)
	var source := room.global_rect_for_object(object_id)
	if source.has_area():
		source.position = get_global_transform().affine_inverse() * source.position
	else:
		source = Rect2(center - extent * 0.1, extent * 0.2)
	fit_child_in_rect(cabinet, Rect2(source.position.lerp(target.position, progress), source.size.lerp(target.size, progress)))
