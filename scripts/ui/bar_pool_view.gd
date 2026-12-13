extends Control
## The close-up shares its balls, shot physics and match state with the room.

signal closed
signal round_requested(key: String, phase: String)

const Pool := preload("res://scripts/ui/bar_pool.gd")
const BallArt := preload("res://scripts/ui/bar_pool_ball_art.gd")
const Art := preload("res://scripts/ui/bar_pool_table_art.gd")
const ShotPanel := preload("res://scripts/ui/bar_pool_shot_panel.gd")
const Night := preload("res://scripts/core/bar_pool_night.gd")
const Board := preload("res://scripts/ui/bar_pool_bracket_board.gd")
enum Pointer { NONE, MOUSE, TOUCH }
enum Gesture { NONE, LEAVE, BRACKET, AIM, PULL, CONTACT, ELEVATION, LOCK, PLACE }
const FULL_DRAW := 52.0
const HANDLE_RADIUS := 12.0

var pool: Pool
var ball_art: BallArt
var bracket: Dictionary = {}
var fixture := Art.new()
var shot := ShotPanel.new()
var pointer := Pointer.NONE
var gesture := Gesture.NONE
var _touch_index := -1
var _press_at := Vector2.ZERO
var _aim_grab_offset := Vector2.ZERO
var _draw_axis := Vector2.RIGHT
var _draw_travel := FULL_DRAW
var _last_rack := -1
var _last_shots := -1
var _house_delay := 0.0
var _opened_at := 0.0
var _feedback := ""
var _hover := Vector2(-1000,-1000)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	var shade := ColorRect.new()
	shade.color = Color(0.055, 0.065, 0.09, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fixture.show_behind_parent = true
	add_child(fixture)
	resized.connect(_fit)
	get_window().focus_exited.connect(_cancel_gesture)
	_fit()


func _fit() -> void:
	var unit := maxf(0.01, minf(size.x / Art.DESIGN.x, size.y / Art.DESIGN.y))
	fixture.scale = Vector2.ONE * unit
	fixture.position = (size - Art.DESIGN * unit) * 0.5
	_cancel_gesture()


func set_bracket(state: Dictionary) -> void:
	if state.get("key") != bracket.get("key") or state.get("phase") != bracket.get("phase"):
		_house_delay = 0.0
		_feedback = ""
		_reset_shot()
	bracket = state
	refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or pool == null:
		return
	if bracket.is_empty() or not Night.playing(bracket.phase) or pool.moving or pool.match_state.side != Pool.Match.Side.HOUSE:
		_house_delay = 0.0
		return
	_house_delay += delta
	if _house_delay < 0.8:
		return
	if pool.match_state.ball_in_hand:
		pool.place_cpu_cue()
	elif pool.can_shoot(Pool.Match.Side.HOUSE):
		var spread := 0.036 if bracket.phase == "semifinal" else 0.013
		if pool.shoot(pool.cpu_pull(spread), Pool.Match.Side.HOUSE):
			_feedback = "%s’s shot" % ("Dot" if bracket.phase == "semifinal" else bracket.finalist)
	_house_delay = 0.0


func _use_board() -> void:
	if bracket.is_empty():
		return
	if bracket.phase in ["open", "final_call"]:
		round_requested.emit(bracket.key, bracket.phase)
	elif not Night.playing(bracket.phase) and pool.match_state.enabled:
		pool.rack()
		ball_art.sync(pool)
		_feedback = ""
		refresh()


func _board_action(at: Vector2) -> bool:
	return not bracket.is_empty() and Board.ACTION.has_point(at) and not Board.action_label(bracket, pool).is_empty()


func _player_placing() -> bool:
	return pool.match_state.enabled and pool.match_state.side == Pool.Match.Side.PLAYER and pool.match_state.ball_in_hand


func open(table: Pool, art: BallArt) -> void:
	pool = table
	ball_art = art
	ball_art.sync(pool)
	_feedback = ""
	_hover = Vector2(-1000,-1000)
	_opened_at = Time.get_ticks_usec() / 1000000.0
	_reset_shot()
	show()
	grab_focus()
	refresh()


func close() -> void:
	_cancel_gesture()
	hide()
	closed.emit()


func back() -> void:
	if gesture == Gesture.PULL:
		_cancel_gesture()
	elif pool.can_shoot() and shot.locked:
		shot.locked = false
		_cancel_gesture()
	else:
		close()


func refresh() -> void:
	if visible and pool != null:
		if _last_rack != pool.rack_id or (_last_shots != pool.shots and not pool.moving):
			_reset_shot()
		queue_redraw()


func _reset_shot() -> void:
	_cancel_gesture()
	if pool != null:
		_last_rack = pool.rack_id
		_last_shots = pool.shots
		shot.reset()


func _cancel_gesture() -> void:
	shot.power = 0.0
	pointer = Pointer.NONE
	gesture = Gesture.NONE
	_touch_index = -1
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if pool == null:
		return
	# The project emulates mouse from touch and touch from mouse. One physical
	# gesture owns its whole press/drag/release, including a release outside the felt.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	if event.is_action_pressed("ui_cancel"):
		back()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			if pointer == Pointer.MOUSE:
				_cancel_gesture()
		else:
			_button(_design_point(event.position), event.pressed, Pointer.MOUSE)
	elif event is InputEventMouseMotion:
		if pointer == Pointer.MOUSE and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_gesture()
		_motion(_design_point(event.position), Pointer.MOUSE)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if pointer == Pointer.TOUCH and _touch_index == event.index:
				_cancel_gesture()
		elif event.pressed and pointer == Pointer.NONE:
			_button(_design_point(event.position), true, Pointer.TOUCH)
			if pointer == Pointer.TOUCH:
				_touch_index = event.index
		elif not event.pressed and _touch_index == event.index:
			_button(_design_point(event.position), false, Pointer.TOUCH)
	elif event is InputEventScreenDrag and _touch_index == event.index:
		_motion(_design_point(event.position), Pointer.TOUCH)
	else:
		return
	accept_event()


func _design_point(local: Vector2) -> Vector2:
	return (local - fixture.position) / fixture.scale


func _on_felt(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Pool.TABLE_SIZE).has_point(Art.unproject(at))


func _button(at: Vector2, pressed: bool, source: Pointer) -> void:
	if pressed:
		if pointer != Pointer.NONE or Time.get_ticks_usec() / 1000000.0 - _opened_at < 0.08:
			return
		pointer = source
		_hover = at
		grab_focus()
		_press(at)
	elif pointer == source:
		_release(at)
		_cancel_gesture()
	queue_redraw()


func _press(at: Vector2) -> void:
	if Art.LEAVE_PLATE.has_point(at):
		gesture = Gesture.LEAVE
		return
	if _board_action(at):
		gesture = Gesture.BRACKET
		return
	if _player_placing() and _on_felt(at):
		gesture = Gesture.PLACE
		return
	if not pool.can_shoot():
		return
	if ShotPanel.ACTION.has_point(at):
		gesture = Gesture.LOCK
	elif ShotPanel.TIP_AREA.has_point(at):
		gesture = Gesture.CONTACT
	elif ShotPanel.LIFT_AREA.has_point(at):
		gesture = Gesture.ELEVATION
	else:
		var cue := Art.project(pool.balls[0])
		var axis := _cue_direction()
		if shot.locked:
			if _can_grab_cue(at, cue, axis):
				gesture = Gesture.PULL
				_press_at = at
				_draw_axis = axis
				_draw_travel = _available_draw(at, axis)
		else:
			var handle := _crosshair()
			var on_handle := at.distance_to(handle) <= HANDLE_RADIUS
			if on_handle or (_on_felt(at) and ((at - cue).dot(axis) >= 0.0 or at.distance_to(cue) <= 9.0)):
				gesture = Gesture.AIM
				_aim_grab_offset = handle - at if on_handle else Vector2.ZERO
	_adjust(at)


func _release(at: Vector2) -> void:
	match gesture:
		Gesture.LEAVE:
			if Art.LEAVE_PLATE.has_point(at):
				close()
		Gesture.BRACKET:
			if _board_action(at):
				_use_board()
		Gesture.PLACE:
			if _player_placing() and _on_felt(at):
				pool.place_cue(Art.unproject(at))
		_:
			if not pool.can_shoot():
				return
			_adjust(at)
			if gesture == Gesture.LOCK and ShotPanel.ACTION.has_point(at):
				shot.locked = not shot.locked
			elif gesture == Gesture.PULL and shot.power > 0.0:
				var feedback := "%d%% power  ·  %s" % [maxi(1, roundi(shot.power * 100)), shot.contact_text()]
				if pool.strike(shot.aim, Pool.shot_speed(shot.power), shot.contact, shot.elevation):
					_feedback = feedback
					shot.locked = false


func _adjust(at: Vector2) -> void:
	match gesture:
		Gesture.AIM:
			shot.aim_at(Art.unproject(at + _aim_grab_offset) - pool.balls[0])
		Gesture.PULL:
			var distance := (_press_at - at).dot(_draw_axis)
			shot.power = clampf(distance / _draw_travel, 0.0, 1.0) if distance > 0.0001 else 0.0
		Gesture.CONTACT:
			shot.set_contact(at)
		Gesture.ELEVATION:
			shot.set_elevation(at)


func _cue_direction() -> Vector2:
	return Art.project(pool.balls[0]).direction_to(Art.project(pool.balls[0] + shot.aim))


func _crosshair() -> Vector2:
	return Art.project(pool.balls[0] + shot.aim * minf(48.0, pool.aim_distance(shot.aim)))


func _can_grab_cue(at: Vector2, cue: Vector2, axis: Vector2) -> bool:
	var offset := at - cue
	if offset.length_squared() <= 9.0 * 9.0:
		return true
	if offset.dot(axis) > 0.0:
		return false
	# The shaft can extend past the cushion when the cue ball is on a rail.
	return _on_felt(at) or Geometry2D.get_closest_point_to_segment(at, cue, cue - axis * 125.0).distance_to(at) <= HANDLE_RADIUS


func _available_draw(at: Vector2, axis: Vector2) -> float:
	# A cue tucked against the screen edge still has a reachable full stroke.
	var start := _design_point(Vector2.ZERO)
	var end := _design_point(size)
	var travel := FULL_DRAW
	for i in range(2):
		if not is_zero_approx(axis[i]):
			var edge: float = start[i] if axis[i] > 0.0 else end[i]
			travel = minf(travel, (at[i] - edge) / axis[i] - 1.0)
	return maxf(1.0, travel)


func _motion(at: Vector2, source: Pointer) -> void:
	if pointer != Pointer.NONE and pointer != source:
		return
	_hover = at
	if pointer == source:
		_adjust(at)
	var cursor := Control.CURSOR_ARROW
	if Art.LEAVE_PLATE.has_point(at) or _board_action(at):
		cursor = Control.CURSOR_POINTING_HAND
	elif pool.can_shoot():
		if ShotPanel.ACTION.has_point(at) or ShotPanel.TIP_AREA.has_point(at) or ShotPanel.LIFT_AREA.has_point(at):
			cursor = Control.CURSOR_POINTING_HAND
		elif gesture == Gesture.PULL or (shot.locked and _can_grab_cue(at, Art.project(pool.balls[0]), _cue_direction())):
			cursor = Control.CURSOR_DRAG
		elif not shot.locked and (_on_felt(at) or at.distance_to(_crosshair()) <= HANDLE_RADIUS):
			cursor = Control.CURSOR_CROSS
	mouse_default_cursor_shape = cursor
	queue_redraw()


func _draw() -> void:
	if pool == null:
		return
	draw_set_transform(fixture.position, 0.0, fixture.scale)
	var lamp_light := 0.09 + 0.035 * sin(float(Time.get_ticks_msec() % 8000) * TAU / 8000.0)
	draw_line(Vector2(265,46), Vector2(374,46), Color(1.0,0.87,0.62,lamp_light),2.0)
	var available := pool.can_shoot()
	if available:
		_draw_cue()
	for index in ball_art.order:
		var visibility := pool.ball_scale(index)
		if visibility <= 0.0:
			continue
		var depth := pool.balls[index].y / Pool.TABLE_SIZE.y
		var radius := lerpf(6.2, 7.8, depth) * visibility
		ball_art.draw_ball(self, index, Art.project(pool.balls[index]), radius, true)
	if available:
		_draw_crosshair()
	if _player_placing() and _on_felt(_hover):
		var valid := pool.can_place_cue(Art.unproject(_hover))
		draw_circle(_hover, 6.5, Color("f0debb99") if valid else Color("d7787299"))
	if pool.sunk > 0:
		draw_circle(Vector2(550,216), 2.0, Color("d8af5d"))
	if Art.LEAVE_PLATE.has_point(_hover):
		draw_rect(Rect2(458,212,69,15), Color("ecd1a5"), false, 1.0)
	var title := ""
	var detail := ""
	if not available:
		if pool.moving:
			title = "Balls rolling"
			detail = _feedback
		elif _player_placing():
			title = "Ball in hand"
			detail = "Place the cue ball on open felt."
		elif pool.match_state.winner >= 0:
			title = "Rack complete"
			detail = pool.match_state.note
		elif pool.match_state.enabled and pool.match_state.side == Pool.Match.Side.HOUSE:
			title = "%s is lining up" % ("Dot" if bracket.get("phase") == "semifinal" else bracket.get("finalist", "House"))
			detail = pool.match_state.note
		else:
			title = "Clearing the pocket"
	shot.paint(self, available, _hover, title, detail, gesture == Gesture.PULL)
	if not bracket.is_empty():
		Board.paint(self, bracket, pool, _hover)


func _draw_cue() -> void:
	var middle := Art.project(pool.balls[0])
	var direction := _cue_direction()
	var distance := pool.aim_distance(shot.aim)
	if distance > 2.0:
		var end := Art.project(pool.balls[0] + shot.aim * distance)
		var line_start := middle + direction*7.0
		draw_dashed_line(line_start, end, Color("#b4d4b6b8"), 1.0, 3.4)
		var depth := clampf((end.y-80.0)/120.0, 0.0, 1.0)
		draw_arc(end, lerpf(6.2,7.8,depth), 0.0, TAU, 24, Color("#d1e2c8aa"), 1.0)
	var pullback := shot.power * FULL_DRAW
	var tip := middle - direction * (8.5 + pullback)
	var butt := tip - direction * 114.0
	draw_line(tip+Vector2(1,2),butt+Vector2(1,2),Color("15232b8a"),4)
	draw_line(butt,tip-direction*66,Color("754b49"),4.8)
	draw_line(butt-direction,tip-direction*89,Color("a47462"),2.5)
	draw_line(tip-direction*68,tip,Color("dbb781"),2.6)
	draw_line(tip-direction*62,tip-direction*3,Color("f4d6a0"),1)
	draw_line(tip-direction*2,tip,Color("72aaa5"),2.8)


func _draw_crosshair() -> void:
	var center := _crosshair()
	var color := ShotPanel.GOLD if shot.locked else ShotPanel.IVORY
	draw_arc(center, 5.5, 0.0, TAU, 20, Color("#183b34"), 2.8)
	draw_arc(center, 5.5, 0.0, TAU, 20, color, 1.2)
	for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + axis * 3.5, center + axis * 9.0, color, 1.4)
