extends Control
## Close-up of the Bar's live table. Pull back from the cue ball and release to shoot.

signal closed

const Pool := preload("res://scripts/ui/bar_pool.gd")
const Match := preload("res://scripts/ui/bar_pool_match.gd")
const FELT_PADDING := 18.0
const HOUSE_AIM_TIME := 0.95
const MIN_DRAG := 3.0

var pool: Pool
var status: Label
var close_button: Button
var mode_button: Button
var rack_button: Button
var help: Label
var felt_pointer := Vector2(-1, -1)
var cpu_time := 0.0
var cpu_aim := Vector2.ZERO
var wood := StyleBoxFlat.new()
var playmat := StyleBoxFlat.new()
var dragging := false
var pull := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	resized.connect(queue_redraw)
	mouse_exited.connect(func():
		felt_pointer = Vector2(-1, -1)
		queue_redraw()
	)
	wood.bg_color = Color("553438")
	wood.border_color = Color("967061")
	wood.set_border_width_all(2)
	wood.set_corner_radius_all(14)
	playmat.bg_color = Color("20584a")
	playmat.border_color = Color("163d35")
	playmat.set_border_width_all(6)
	playmat.set_corner_radius_all(3)

	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toolbar.offset_left = 18
	toolbar.offset_right = -18
	toolbar.offset_top = 16
	toolbar.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "POOL TABLE"
	title.add_theme_color_override("font_color", Color("f4ddbf"))
	toolbar.add_child(title)
	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	toolbar.add_child(status)
	mode_button = Button.new()
	mode_button.pressed.connect(_toggle_mode)
	toolbar.add_child(mode_button)
	rack_button = Button.new()
	rack_button.text = "Rack balls"
	rack_button.pressed.connect(_rerack)
	toolbar.add_child(rack_button)
	close_button = Button.new()
	close_button.text = "Back to Bar"
	close_button.pressed.connect(close)
	toolbar.add_child(close_button)

	help = Label.new()
	help.add_theme_color_override("font_color", Color("e8cfb3"))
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
	felt_pointer = Vector2(-1, -1)
	cpu_time = 0.0
	cpu_aim = Vector2.ZERO
	show()
	grab_focus()
	refresh()


func close() -> void:
	dragging = false
	hide()
	closed.emit()


func _rerack() -> void:
	pool.rack(pool.match_state.enabled)
	dragging = false
	cpu_time = 0.0
	cpu_aim = Vector2.ZERO
	refresh()


func _toggle_mode() -> void:
	if pool.match_state.enabled:
		pool.leave_match()
	else:
		pool.rack(true)
	dragging = false
	cpu_time = 0.0
	cpu_aim = Vector2.ZERO
	refresh()


func _process(delta: float) -> void:
	if pool == null or not is_visible_in_tree():
		return
	var match_state := pool.match_state
	if not match_state.enabled or match_state.side != Match.Side.HOUSE or match_state.winner >= 0 or pool.moving:
		cpu_time = 0.0
		cpu_aim = Vector2.ZERO
		return
	if cpu_time == 0.0:
		pool.place_cpu_cue()
		cpu_aim = pool.cpu_pull()
		refresh()
	cpu_time += delta
	if cpu_time >= HOUSE_AIM_TIME and pool.shoot(cpu_aim, Match.Side.HOUSE):
		cpu_time = 0.0
		cpu_aim = Vector2.ZERO
		refresh()
	queue_redraw()


func refresh() -> void:
	if pool == null or not visible:
		return
	var match_state := pool.match_state
	mode_button.text = "Free play" if match_state.enabled else "Play 8-ball"
	rack_button.text = "Rack balls"
	if match_state.enabled:
		rack_button.text = "Rematch" if match_state.winner >= 0 else "Restart match"
	var shot_count := "%d shot%s" % [pool.shots, "" if pool.shots == 1 else "s"]
	if match_state.enabled:
		var player := "You" if match_state.side == Match.Side.PLAYER else "House"
		var group := Match.group_name(match_state.target_group(pool.pocketed))
		if match_state.winner >= 0:
			status.text = "You win" if match_state.winner == Match.Side.PLAYER else "House wins"
			help.text = "%s · Choose Rematch to play again" % match_state.note
		else:
			status.text = "%s  ·  %s  ·  %d/7 solids   %d/7 stripes" % [
				player, group, Match.cleared(pool.pocketed, Match.Group.SOLIDS),
				Match.cleared(pool.pocketed, Match.Group.STRIPES)]
			if pool.moving:
				help.text = "Balls rolling"
			elif match_state.ball_in_hand and match_state.side == Match.Side.PLAYER:
				help.text = "%s · Click an open spot to place the cue ball." % match_state.note
			elif match_state.side == Match.Side.HOUSE:
				help.text = "%s · House is lining up a shot." % match_state.note
			elif match_state.on_break:
				help.text = "Pull back from the cue ball and release to break."
			else:
				help.text = "%s · Hit your group first. Clear it before sinking the 8-ball." % match_state.note
	else:
		status.text = "Free play  ·  %d / 15 pocketed  ·  %s" % [pool.sunk, shot_count]
		if pool.sunk == Pool.BALL_COUNT - 1:
			status.text = "Table cleared in %s" % shot_count
			help.text = "Rack the balls for another round."
		elif pool.scratched and not pool.moving:
			help.text = "Scratch · Cue ball returned."
		else:
			help.text = "Drag back from the cue ball, then release to shoot."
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
		felt_pointer = _to_table(event.position)
		if _player_can_place():
			queue_redraw()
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


func _player_can_place() -> bool:
	return pool.match_state.enabled and pool.match_state.side == Match.Side.PLAYER and pool.match_state.ball_in_hand


func _to_table(point: Vector2) -> Vector2:
	var felt := felt_rect()
	return (point - felt.position) / (felt.size.x / Pool.TABLE_SIZE.x)


func _handle_primary_pointer(point: Vector2, pressed: bool) -> void:
	if pressed and _player_can_place():
		if pool.place_cue(_to_table(point)):
			refresh()
	elif pressed and not dragging and pool.can_shoot() and _cue_hit(point):
		dragging = true
		pull = Vector2.ZERO
		grab_focus()
		queue_redraw()
	elif not pressed and dragging:
		_update_pull(point)
		dragging = false
		if pool.shoot(pull):
			refresh()


func _cue_hit(at: Vector2) -> bool:
	var felt := felt_rect()
	var unit := felt.size.x / Pool.TABLE_SIZE.x
	return at.distance_to(felt.position + pool.balls[0] * unit) <= maxf(13.0, Pool.BALL_RADIUS * unit * 1.4)


func _update_pull(at: Vector2) -> void:
	pull = (_to_table(at) - pool.balls[0]).limit_length(Pool.MAX_PULL)
	queue_redraw()


func _draw() -> void:
	if pool == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("12151f"))
	var felt := felt_rect()
	var unit := felt.size.x / Pool.TABLE_SIZE.x
	var shadow := felt.grow(FELT_PADDING + 4.0)
	shadow.position.y += 6.0
	draw_style_box(wood, shadow)
	draw_style_box(wood, felt.grow(FELT_PADDING))
	draw_style_box(playmat, felt.grow(6.0))
	draw_rect(Rect2(felt.position, Vector2(felt.size.x, felt.size.y * 0.48)), Color(0.30, 0.65, 0.48, 0.04))
	draw_line(felt.position + Vector2(0, 1), Vector2(felt.end.x, felt.position.y + 1), Color("428376"), 1.0)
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
		_draw_aim(felt, unit, pull, true)
	elif cpu_time > 0.0 and not cpu_aim.is_zero_approx():
		_draw_aim(felt, unit, cpu_aim * smoothstep(0.08, HOUSE_AIM_TIME, cpu_time), false)
	if _player_can_place() and Rect2(Vector2.ZERO, Pool.TABLE_SIZE).has_point(felt_pointer):
		var valid := pool.can_place_cue(felt_pointer)
		var center := felt.position + felt_pointer * unit
		draw_circle(center, Pool.BALL_RADIUS * unit, Color(0.92, 0.85, 0.67, 0.62) if valid else Color(0.91, 0.34, 0.30, 0.55))
	var font_size := maxi(0, mini(16, int(unit * 3.1))) if unit >= 2.1 else 0
	for ball in range(Pool.BALL_COUNT):
		var ball_scale := pool.ball_scale(ball)
		if ball_scale > 0.0:
			draw_ball(self, ball, felt.position + pool.balls[ball] * unit, Pool.BALL_RADIUS * unit * ball_scale,
				font_size if ball_scale > 0.75 else 0)
	if pool.can_shoot() and not dragging:
		draw_arc(felt.position + pool.balls[0] * unit, Pool.BALL_RADIUS * unit + 3.0, 0.0, TAU,
			32, Color("aaedce"), 1.3)


func _draw_aim(felt: Rect2, unit: float, amount: Vector2, player: bool) -> void:
	if amount.is_zero_approx():
		return
	var direction := -amount.normalized()
	var cue := felt.position + pool.balls[0] * unit
	if player:
		var end := cue + direction * pool.aim_distance(direction) * unit
		draw_dashed_line(cue, end, Color("b4e3c4"), 1.5, 6.0, false)
		draw_arc(end, Pool.BALL_RADIUS * unit, 0.0, TAU, 24, Color(0.67, 0.88, 0.74, 0.7), 1.0)
	var tip := cue - direction * (Pool.BALL_RADIUS * unit + 4.0 + amount.length() * unit * 0.28)
	draw_line(tip, tip - direction * minf(felt.size.x * 0.26, 140.0), Color("c19568"), 4.5)
	draw_line(tip, tip - direction * 7.0, Color("80c2b4"), 3.0)
	if player:
		var meter := Rect2(felt.position.x, size.y - 16.0, felt.size.x, 5.0)
		draw_rect(meter, Color("33232e"))
		var power := amount.length() / Pool.MAX_PULL
		draw_rect(Rect2(meter.position, Vector2(meter.size.x * power, meter.size.y)), Color("78af91").lerp(Color("dfad67"), power))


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
