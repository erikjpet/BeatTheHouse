extends Control

signal closed
signal round_requested(key: String, phase: String)
signal bid_requested(key: String, action: String, quote: int)

const Pool := preload("res://scripts/ui/dive_bar/bar_pool.gd")
const BallArt := preload("res://scripts/ui/dive_bar/bar_pool_ball_art.gd")
const Art := preload("res://scripts/ui/dive_bar/bar_pool_table_art.gd")
const ShotPanel := preload("res://scripts/ui/dive_bar/bar_pool_shot_panel.gd")
const Night := preload("res://scripts/core/bar_pool_night.gd")
const Board := preload("res://scripts/ui/dive_bar/bar_pool_bracket_board.gd")
const Regular := preload("res://scripts/ui/dive_bar/bar_pool_opponent.gd")
const STROKE_TIME := 0.95
enum Pointer { NONE, MOUSE, TOUCH }
enum Gesture { NONE, LEAVE, BRACKET, BID, AIM, PULL, CONTACT, ELEVATION, LOCK, PLACE, REPOSITION }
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
var _cue_grab_offset := Vector2.ZERO
var _draw_axis := Vector2.RIGHT
var _draw_travel := FULL_DRAW
var _last_rack := -1
var _last_shots := -1
var _house_delay := 0.0
var _house_pull := Vector2.ZERO
var _house_cue := Vector2.ZERO
var _house_axis := Vector2.RIGHT
var _house_stance := Regular.PARKED
var _house_cue_length := 160.0
var _regular_foot := Regular.PARKED
var _rail_marks := PackedFloat32Array([0.0])
var _walk_distance := -1.0
var _follow := 0.0
var _bid_action := ""
var _bid_quote := 0
var _fade: Tween
var _opened_at := 0.0
var _feedback := ""
var _hover := Vector2(-1000,-1000)


func _ready() -> void:
	for i in range(Regular.RAIL.size()):
		var corner: Vector2 = Regular.RAIL[i]
		_rail_marks.append(_rail_marks[-1] + corner.distance_to(Regular.RAIL[(i + 1) % Regular.RAIL.size()]))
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
		_house_pull = Vector2.ZERO
		_follow = 0.0
		_feedback = ""
		_reset_shot()
	bracket = state
	refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or pool == null:
		return
	_follow = maxf(0.0, _follow - delta)
	var house_turn := Night.playing(str(bracket.get("phase", ""))) and not pool.moving and pool.match_state.winner < 0 and pool.match_state.side == Pool.Match.Side.HOUSE
	if not house_turn:
		_house_delay = 0.0
		_house_pull = Vector2.ZERO
		if _follow == 0.0 and not _regular_foot.is_equal_approx(Regular.PARKED):
			_walk_to_stance(Regular.PARKED, delta)
		return
	_house_delay += delta
	if pool.match_state.ball_in_hand:
		if _house_delay >= 0.65:
			pool.place_cpu_cue()
			_house_delay = 0.0
		return
	if not pool.can_shoot(Pool.Match.Side.HOUSE):
		return
	if _house_pull.is_zero_approx():
		var spread := 0.013 if bracket.phase == "final" else 0.036
		_house_pull = pool.cpu_pull(spread)
		_house_cue = Art.project(pool.balls[0])
		var axis := -_house_pull.normalized()
		var projected := Art.project(pool.balls[0] + axis) - _house_cue
		_house_axis = projected.normalized()
		_house_cue_length = clampf(projected.length() * 171.0, 130.0, 276.0)
		_house_stance = _stance_at_rail(_house_cue - _house_axis * _house_cue_length * 0.43)
	_walk_to_stance(_house_stance, delta)
	if _regular_foot.distance_squared_to(_house_stance) > 4.0:
		_house_delay = minf(_house_delay, 0.18)
		return
	if _house_delay >= STROKE_TIME:
		if pool.shoot(_house_pull, Pool.Match.Side.HOUSE):
			_feedback = "%s’s shot" % Night.opponent(bracket)
			_follow = 0.25
		_house_pull = Vector2.ZERO
		_house_delay = 0.0


func _walk_to_stance(foot: Vector2, delta: float) -> void:
	var perimeter := _rail_marks[-1]
	if _walk_distance < 0.0:
		_walk_distance = _rail_offset(_regular_foot)
	var arrival := _rail_offset(foot)
	var gap := wrapf(arrival - _walk_distance, -perimeter * 0.5, perimeter * 0.5)
	var step := 770.0 * delta
	if absf(gap) <= step:
		_walk_distance = arrival
		_regular_foot = foot
		return
	_walk_distance = fposmod(_walk_distance + signf(gap) * step, perimeter)
	var lean := foot - _rail_point(arrival)
	_regular_foot = _rail_point(_walk_distance) + lean * (1.0 - smoothstep(0.0, 32.0, absf(gap) - step))


func _rail_offset(point: Vector2) -> float:
	var offset := 0.0
	var nearest := INF
	for i in range(Regular.RAIL.size()):
		var a: Vector2 = Regular.RAIL[i]
		var b: Vector2 = Regular.RAIL[(i + 1) % Regular.RAIL.size()]
		var projected := Geometry2D.get_closest_point_to_segment(point, a, b)
		var distance := point.distance_squared_to(projected)
		if distance < nearest:
			nearest = distance
			offset = _rail_marks[i] + a.distance_to(projected)
	return offset


func _rail_point(offset: float) -> Vector2:
	for i in range(Regular.RAIL.size()):
		if offset <= _rail_marks[i + 1]:
			var corner: Vector2 = Regular.RAIL[i]
			var fraction := inverse_lerp(_rail_marks[i], _rail_marks[i + 1], offset)
			return corner.lerp(Regular.RAIL[(i + 1) % Regular.RAIL.size()], fraction)
	return Regular.RAIL[0]


func _stance_at_rail(reach: Vector2) -> Vector2:
	var foot := _rail_point(_rail_offset(reach)) + Vector2(0, 8)
	if foot.x < 275.0 or foot.x > 408.0:
		foot.y = maxf(109.0, foot.y)
	return foot.clamp(Vector2(29,78), Vector2(610,207))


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


func open(table: Pool, art: BallArt, reduced_motion := false) -> void:
	pool = table
	ball_art = art
	ball_art.sync(pool)
	_feedback = ""
	_hover = Vector2(-1000,-1000)
	_opened_at = Time.get_ticks_usec() / 1000000.0
	if _last_rack != pool.rack_id or _last_shots != pool.shots:
		_reset_shot()
	else:
		_cancel_gesture()
	show()
	if _fade != null:
		_fade.kill()
	modulate.a = 1.0 if reduced_motion else 0.0
	if not reduced_motion:
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grab_focus()
	refresh()


func close() -> void:
	_cancel_gesture()
	hide()
	closed.emit()


func back() -> void:
	if gesture == Gesture.PULL or gesture == Gesture.REPOSITION:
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
		var nearest := INF
		var target := pool.match_state.target_group(pool.pocketed)
		for ball in range(1, Pool.BALL_COUNT):
			if pool.pocketed[ball] or (pool.match_state.enabled and not pool.match_state.legal_target(ball, target)):
				continue
			var distance := pool.balls[0].distance_squared_to(pool.balls[ball])
			if distance < nearest:
				nearest = distance
				shot.aim_at(pool.balls[ball] - pool.balls[0])


func _cancel_gesture() -> void:
	shot.power = 0.0
	pointer = Pointer.NONE
	gesture = Gesture.NONE
	_touch_index = -1
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if pool == null:
		return
	# Consume each emulated gesture once.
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
	_bid_action = Board.bid_at(bracket, at)
	if not _bid_action.is_empty():
		_bid_quote = int(bracket.quote)
		gesture = Gesture.BID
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
		if pool.can_reposition_cue() and at.distance_squared_to(cue) <= 100.0:
			gesture = Gesture.REPOSITION
			_cue_grab_offset = pool.balls[0] - Art.unproject(at)
			return
		var axis := _cue_direction()
		var handle := _crosshair()
		var on_handle := at.distance_to(handle) <= HANDLE_RADIUS and at.distance_squared_to(handle) < at.distance_squared_to(cue)
		if not shot.locked and (on_handle or (_on_felt(at) and (at - cue).dot(axis) > 0.0 and at.distance_squared_to(cue) > 25.0)):
			gesture = Gesture.AIM
			_aim_grab_offset = handle - at if on_handle else Vector2.ZERO
		elif _can_grab_cue(at, cue, axis):
			gesture = Gesture.PULL
			_press_at = at
			_draw_axis = axis
			_draw_travel = _available_draw(at, axis)
	_adjust(at)


func _release(at: Vector2) -> void:
	match gesture:
		Gesture.LEAVE:
			if Art.LEAVE_PLATE.has_point(at):
				close()
		Gesture.BID:
			if _bid_action == Board.bid_at(bracket, at):
				bid_requested.emit(bracket.key, _bid_action, _bid_quote)
		Gesture.BRACKET:
			if _board_action(at):
				_use_board()
		Gesture.PLACE:
			if _player_placing() and _on_felt(at):
				pool.place_cue(Art.unproject(at))
		Gesture.REPOSITION:
			if pool.reposition_cue(Art.unproject(at) + _cue_grab_offset):
				shot.locked = false
				ball_art.sync(pool)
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


func _crosshair(distance: float = pool.aim_distance(shot.aim)) -> Vector2:
	return Art.project(pool.balls[0] + shot.aim * minf(48.0, distance))


func _can_grab_cue(at: Vector2, cue: Vector2, axis: Vector2) -> bool:
	var offset := at - cue
	if offset.length_squared() <= 9.0 * 9.0:
		return true
	if offset.dot(axis) > 0.0:
		return false
	return _on_felt(at) or Geometry2D.get_closest_point_to_segment(at, cue, cue - axis * 125.0).distance_to(at) <= HANDLE_RADIUS


func _available_draw(at: Vector2, axis: Vector2) -> float:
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
	if Art.LEAVE_PLATE.has_point(at) or _board_action(at) or not Board.bid_at(bracket, at).is_empty():
		cursor = Control.CURSOR_POINTING_HAND
	elif pool.can_shoot():
		if ShotPanel.ACTION.has_point(at) or ShotPanel.TIP_AREA.has_point(at) or ShotPanel.LIFT_AREA.has_point(at):
			cursor = Control.CURSOR_POINTING_HAND
		elif gesture in [Gesture.PULL, Gesture.REPOSITION] or _can_grab_cue(at, Art.project(pool.balls[0]), _cue_direction()):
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
	var regular := Night.opponent(bracket)
	if not regular.is_empty():
		var stroking := (not _house_pull.is_zero_approx() and _regular_foot.distance_squared_to(_house_stance) <= 4.0) or _follow > 0.0
		Regular.draw_person(self, regular, _regular_foot, 0.58, Time.get_ticks_msec() * 0.001, stroking, _house_axis)
		if stroking:
			var t := clampf(_house_delay / STROKE_TIME, 0.0, 1.0)
			var draw := smoothstep(0.34, 0.82, t) * (1.0 - smoothstep(0.82, 1.0, t))
			var gap := lerpf(8.0, 29.0, draw) if _follow <= 0.0 else -3.0 + 4.0 * (1.0 - _follow / 0.25)
			Regular.draw_stroke(self, regular, _regular_foot, _house_cue, _house_axis, _house_cue_length, gap)
	var available := pool.can_shoot()
	var repositioning := gesture == Gesture.REPOSITION and pool.can_reposition_cue()
	var crosshair: Vector2
	if available and not repositioning:
		var contact := pool.aim_contact(shot.aim)
		_draw_cue(contact)
		crosshair = _crosshair(contact.distance)
	for index in ball_art.order:
		if index == 0 and repositioning:
			continue
		var visibility := pool.ball_scale(index)
		if visibility <= 0.0:
			continue
		var depth := pool.balls[index].y / Pool.TABLE_SIZE.y
		var radius := lerpf(6.2, 7.8, depth) * visibility
		ball_art.draw_ball(self, index, Art.project(pool.balls[index]), radius, true)
	if repositioning:
		var target := Art.unproject(_hover) + _cue_grab_offset
		var preview := Art.project(target)
		var radius := lerpf(6.2, 7.8, clampf(target.y / Pool.TABLE_SIZE.y, 0.0, 1.0))
		var rim := Color("#a7dcba") if pool.can_reposition_cue_at(target) else Color("#ed9187")
		ball_art.draw_ball(self, 0, preview - Vector2(0.0, 3.0), radius, true)
		draw_arc(preview, radius + 2.0, 0.0, TAU, 20, rim, 1.0, true)
	elif available:
		_draw_crosshair(crosshair)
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
			title = "%s is lining up" % regular
			detail = pool.match_state.note
		else:
			title = "Clearing the pocket"
	shot.paint(self, available, _hover, title, detail, gesture == Gesture.PULL, pool.can_reposition_cue())
	if not bracket.is_empty():
		Board.paint(self, bracket, pool, _hover)
	Board.paint_score(self, pool, "Dot" if bracket.get("phase") == "final_call" else regular)


func _draw_cue(contact: Dictionary) -> void:
	var middle := Art.project(pool.balls[0])
	var direction := _cue_direction()
	var distance := float(contact.distance)
	if distance > 2.0:
		var end := Art.project(pool.balls[0] + shot.aim * distance)
		var line_start := middle + direction*7.0
		draw_dashed_line(line_start, end, Color("#b4d4b6b8"), 1.0, 3.4)
		var depth := clampf((end.y-80.0)/120.0, 0.0, 1.0)
		draw_arc(end, lerpf(6.2,7.8,depth), 0.0, TAU, 24, Color("#d1e2c8aa"), 1.0)
	if contact.ball >= 0:
		var center := pool.balls[int(contact.ball)]
		var normal: Vector2 = contact.normal
		var length := 24.0
		for i in range(2):
			if not is_zero_approx(normal[i]):
				var rail: float = Pool.TABLE_SIZE[i] - Pool.BALL_RADIUS if normal[i] > 0 else Pool.BALL_RADIUS
				length = minf(length, (rail - center[i]) / normal[i])
		if length > Pool.BALL_RADIUS + 2.0:
			var tail := Art.project(center + normal * Pool.BALL_RADIUS)
			var end := Art.project(center + normal * length)
			var axis := tail.direction_to(end)
			var ink := Color("#f1dfa880")
			draw_line(tail, end, ink, 1.3)
			for side in [-1, 1]:
				draw_line(end, end - axis * 3.5 + axis.orthogonal() * (2.0 * side), ink, 1)
	var pullback := shot.power * FULL_DRAW
	var tip := middle - direction * (8.5 + pullback)
	var butt := tip - direction * 114.0
	Regular.cue(self, tip, butt)


func _draw_crosshair(center: Vector2) -> void:
	var color := ShotPanel.GOLD if shot.locked else ShotPanel.IVORY
	draw_arc(center, 5.5, 0.0, TAU, 20, Color("#183b34"), 2.8)
	draw_arc(center, 5.5, 0.0, TAU, 20, color, 1.2)
	for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + axis * 3.5, center + axis * 9.0, color, 1.4)
