extends Control

const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
var ticket := {}
var discovered := false
var filed := false
var wall := false
var still := false
var moving_print := Control.new()
var impression := Control.new()
var shade := Control.new()
var clips := Control.new()
var motion: Tween
var elevation := 0.0


func configure(copy: Dictionary, known: bool, occupied: bool, on_wall: bool, reduced: bool) -> void:
	ticket = copy
	discovered = known
	filed = occupied
	wall = on_wall
	still = reduced
	mouse_filter = MOUSE_FILTER_IGNORE
	for layer in [impression, shade, moving_print, clips]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	impression.draw.connect(_imprint)
	shade.draw.connect(_cast_shadow)
	moving_print.draw.connect(_print_face)
	clips.draw.connect(_corners)
	impression.self_modulate.a = 0.24
	moving_print.visible = filed


func _area() -> Rect2:
	var pad := minf(10, size.y * 0.10)
	return Rect2(Vector2.ZERO, size).grow(-pad)


func _print_bounds() -> Rect2:
	if discovered:
		return Art.Regions.art_frame(_area(), Art.Regions.art_size(str(ticket.type_id)))
	return Art.Regions.art_frame(_area(), Vector2(75, 94))


func _draw() -> void:
	var area := _print_bounds().grow(3)
	draw_rect(area, Color("#0c201c40") if wall else Color("#7c5a3010"))
	draw_rect(area, Color("#ad97699e") if wall else Color("#8d734b98"), false, 1, true)
	draw_rect(area.grow(-2), Color("#d3be8139"), false, 1, true)
	if not discovered:
		var center := area.get_center()
		var color := Color("#ad9975")
		draw_polyline(PackedVector2Array([center + Vector2(0,-5), center + Vector2(4,0),
			center + Vector2(0,5), center + Vector2(-4,0), center + Vector2(0,-5)]), color, 1.0, true)


func _imprint() -> void:
	if discovered and not filed:
		Art.draw(impression, ticket, _area(), false, true)


func _print_face() -> void:
	if not ticket.is_empty():
		Art.draw(moving_print, ticket, _area(), false, still)


func _cast_shadow() -> void:
	if elevation <= 0.01: return
	var cast := _print_bounds().grow(2 * elevation)
	cast.position += Vector2(9, 7) * elevation
	var opacity := 0.23 * sin(PI * elevation)
	shade.draw_rect(cast.grow(2), Color(0.12, 0.08, 0.04, opacity * 0.35))
	shade.draw_rect(cast, Color(0.12, 0.08, 0.04, opacity))


func _corners() -> void:
	var area := _print_bounds().grow(3)
	var tab := clampf(area.size.y * 0.11, 3, 12)
	for direction in [Vector2.ONE, Vector2(-1,1), Vector2(1,-1), Vector2(-1,-1)]:
		var corner: Vector2 = area.get_center() - direction * area.size * 0.5
		var a := corner + Vector2(direction.x * tab, 0)
		var b := corner + Vector2(0, direction.y * tab)
		clips.draw_colored_polygon(PackedVector2Array([corner, a, b]), Color("#ad9363") if wall else Color("#796249"))
		clips.draw_line(a, b, Color("#e8d7a8"), 1, true)


func animate(copy: Dictionary, removing: bool) -> void:
	if still: return
	if motion: motion.kill()
	ticket = copy
	moving_print.show()
	var start := 0.0 if removing else 1.0
	_pose(start)
	motion = create_tween()
	motion.tween_method(_pose, start, 1.0 - start, 0.42 if removing else 0.56).set_trans(
		Tween.TRANS_CUBIC if removing else Tween.TRANS_BACK).set_ease(Tween.EASE_IN if removing else Tween.EASE_OUT)
	motion.tween_callback(func():
		moving_print.visible = filed
		_pose(0))


func _pose(lift: float) -> void:
	elevation = clampf(lift, 0, 1)
	shade.queue_redraw()
	moving_print.pivot_offset = size * 0.5
	moving_print.position = Vector2(17, -33) * lift
	moving_print.rotation = -0.105 * lift
	moving_print.scale = Vector2.ONE * (1.0 + 0.12 * lift)
	moving_print.self_modulate.a = clampf(1.0 - pow(maxf(lift, 0), 2.5), 0, 1)
	moving_print.z_index = 2 if lift > 0.16 else 0
