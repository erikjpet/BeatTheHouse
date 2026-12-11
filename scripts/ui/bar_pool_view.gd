extends Control
## Close-up of the Bar's live table. Pull back from the cue ball and release to shoot.

signal closed

const Pool := preload("res://scripts/ui/bar_pool.gd")
const FELT_PADDING := 16.0
const MIN_DRAG := 3.0

var pool: Pool
var status: Label
var close_button: Button
var dragging := false
var pull := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	resized.connect(queue_redraw)

	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toolbar.offset_left = 18
	toolbar.offset_right = -18
	toolbar.offset_top = 16
	toolbar.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Pool"
	toolbar.add_child(title)
	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	toolbar.add_child(status)
	var rack_button := Button.new()
	rack_button.text = "Rack balls"
	rack_button.pressed.connect(_rerack)
	toolbar.add_child(rack_button)
	close_button = Button.new()
	close_button.text = "Back to Bar"
	close_button.pressed.connect(close)
	toolbar.add_child(close_button)

	var help := Label.new()
	help.text = "Drag back from the cue ball, then release to shoot."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_left = 18
	help.offset_right = -18
	help.offset_top = -52
	help.offset_bottom = -12


func open(table: Pool) -> void:
	pool = table
	dragging = false
	pull = Vector2.ZERO
	show()
	grab_focus()
	refresh()


func close() -> void:
	dragging = false
	hide()
	closed.emit()


func _rerack() -> void:
	pool.rack()
	dragging = false
	refresh()


func refresh() -> void:
	if pool == null or not visible:
		return
	var shot_count := "%d shot%s" % [pool.shots, "" if pool.shots == 1 else "s"]
	var label := "%d / 15 pocketed  ·  %s" % [pool.sunk, shot_count]
	if pool.sunk == Pool.BALL_COUNT - 1:
		label = "Table cleared in %s" % shot_count
	elif pool.scratched and not pool.moving:
		label = "Scratch · Cue ball returned"
	if status.text != label:
		status.text = label
	queue_redraw()


func felt_rect() -> Rect2:
	var available := (size - Vector2(54, 164)).max(Vector2.ONE)
	var unit := minf(available.x / Pool.TABLE_SIZE.x, available.y / Pool.TABLE_SIZE.y)
	var extent := Pool.TABLE_SIZE * unit
	return Rect2((size - extent) * 0.5, extent)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		close()
		return
	if event is InputEventMouseMotion:
		if dragging:
			_update_pull(event.position)
			accept_event()
		else:
			mouse_default_cursor_shape = Control.CURSOR_CROSS if pool.can_shoot() and _cue_hit(event.position) else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_primary_pointer(event.position, event.pressed)
		accept_event()
	elif event is InputEventScreenTouch and event.index == 0:
		_handle_primary_pointer(event.position, event.pressed)
		accept_event()
	elif event is InputEventScreenDrag and event.index == 0 and dragging:
		_update_pull(event.position)
		accept_event()


func _handle_primary_pointer(point: Vector2, pressed: bool) -> void:
	if pressed and not dragging and pool.can_shoot() and _cue_hit(point):
		dragging = true
		pull = Vector2.ZERO
		grab_focus()
		queue_redraw()
	elif not pressed and dragging:
		_update_pull(point)
		dragging = false
		pool.shoot(pull)
		refresh()


func _cue_hit(at: Vector2) -> bool:
	var felt := felt_rect()
	var unit := felt.size.x / Pool.TABLE_SIZE.x
	return at.distance_to(felt.position + pool.balls[0] * unit) <= maxf(13.0, Pool.BALL_RADIUS * unit * 1.4)


func _update_pull(at: Vector2) -> void:
	var felt := felt_rect()
	pull = ((at - felt.position) / (felt.size.x / Pool.TABLE_SIZE.x) - pool.balls[0]).limit_length(55)
	queue_redraw()


func _draw() -> void:
	if pool == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("12151f"))
	var felt := felt_rect()
	var unit := felt.size.x / Pool.TABLE_SIZE.x
	draw_rect(felt.grow(FELT_PADDING + 3.0), Color("211522"))
	draw_rect(felt.grow(FELT_PADDING), Color("79505a"))
	draw_rect(felt.grow(8.0), Color("173d3b"))
	draw_rect(felt, Color("205c52"))
	for pocket: Vector2 in Pool.POCKETS:
		var center := felt.position + pocket * unit
		draw_circle(center, Pool.POCKET_RADIUS * unit + 2.0, Color("50343f"))
		draw_circle(center, Pool.POCKET_RADIUS * unit, Color("101a24"))
	for rail_side in [-1, 1]:
		for i in range(1, 8):
			if i == 4:
				continue
			var marker := Vector2(felt.position.x + felt.size.x * i / 8.0,
				felt.get_center().y + rail_side * (felt.size.y * 0.5 + 11.0))
			draw_circle(marker, 2.0, Color("be8b7c"))
	for spot in [Pool.CUE_SPOT, Pool.RACK_TIP]:
		draw_circle(felt.position + spot * unit, 1.4, Color("8db69a"))

	if dragging and pull.length() >= MIN_DRAG:
		_draw_aim(felt, unit)
	var font_size := maxi(0, mini(16, int(unit * 3.1))) if unit >= 2.1 else 0
	for ball in range(Pool.BALL_COUNT):
		if not pool.pocketed[ball]:
			draw_ball(self, ball, felt.position + pool.balls[ball] * unit, Pool.BALL_RADIUS * unit, font_size)
	if pool.can_shoot() and not dragging:
		draw_arc(felt.position + pool.balls[0] * unit, Pool.BALL_RADIUS * unit + 3.0, 0.0, TAU,
			32, Color("aaedce"), 1.3)


func _draw_aim(felt: Rect2, unit: float) -> void:
	var direction := -pull.normalized()
	var cue := felt.position + pool.balls[0] * unit
	var distance := pool.aim_distance(direction) * unit
	var end := cue + direction * distance
	draw_dashed_line(cue, end, Color("b4e3c4"), 1.5, 6.0, false)
	draw_arc(end, Pool.BALL_RADIUS * unit, 0.0, TAU, 24, Color(0.67, 0.88, 0.74, 0.7), 1.0)
	var tip := cue - direction * (Pool.BALL_RADIUS * unit + 4.0 + pull.length() * unit * 0.28)
	draw_line(tip, tip - direction * minf(felt.size.x * 0.26, 140.0), Color("c19568"), 4.5)
	draw_line(tip, tip - direction * 7.0, Color("80c2b4"), 3.0)
	var meter := Rect2(felt.position.x, size.y - 17.0, felt.size.x, 4.0)
	draw_rect(meter, Color("33232e"))
	draw_rect(Rect2(meter.position, Vector2(meter.size.x * pull.length() / 55.0, meter.size.y)), Color("dcab75"))


static func draw_ball(on: CanvasItem, number: int, at: Vector2, radius: float, font_size := 0) -> void:
	var color := Pool.ball_color(number)
	on.draw_circle(at + Vector2(1.2, 1.7), radius, Color(0.02, 0.09, 0.08, 0.6))
	on.draw_circle(at, radius, color if number < 9 else Color("eee1c8"))
	if number > 8:
		var band := Vector2(radius * 0.91, radius * 0.39)
		on.draw_rect(Rect2(at - band, band * 2.0), color)
	if font_size > 0 and number > 0:
		var font := ThemeDB.fallback_font
		var label := str(number)
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		on.draw_circle(at, radius * 0.57, Color("fff2d5"))
		on.draw_string(font, at + Vector2(-width * 0.5, font_size * 0.27), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("271c27"))
	else:
		on.draw_circle(at - Vector2.ONE * radius * 0.3, radius * 0.21, Color(1.0, 0.97, 0.8, 0.88))
