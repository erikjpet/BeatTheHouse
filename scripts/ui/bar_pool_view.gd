extends Control
## The close-up presents the same live table that the player brushed in the Bar.

signal closed
signal round_requested(key: String, phase: String)

const Pool := preload("res://scripts/ui/bar_pool.gd")
const BallArt := preload("res://scripts/ui/bar_pool_ball_art.gd")
const Art := preload("res://scripts/ui/bar_pool_table_art.gd")
const Stroke := preload("res://scripts/ui/bar_pool_stroke.gd")
const Night := preload("res://scripts/core/bar_pool_night.gd")
const Board := preload("res://scripts/ui/bar_pool_bracket_board.gd")
enum Pointer { NONE, MOUSE, TOUCH }
enum Gesture { NONE, STROKE, CONTACT, ELEVATION, CONTROL, LEAVE, BRACKET }

var bracket: Dictionary = {}
var _house_delay := 0.0
var pool: Pool
var ball_art: BallArt
var fixture := Art.new()
var stroke := Stroke.new()
var aim := Vector2.RIGHT
var contact := Vector2.ZERO
var elevation := 0.0
var tip_open := false
var pointer := Pointer.NONE
var gesture := Gesture.NONE
var _opened_at := 0.0
var _last_visit_rack := -1
var _feedback := ""
var _hover := Vector2(-1000,-1000)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.045, 0.08, 0.57)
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
		_cancel_gesture()
	bracket = state
	refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or bracket.is_empty() or pool == null:
		return
	if not Night.playing(bracket.phase) or pool.moving or pool.match_state.side != Pool.Match.Side.HOUSE:
		_house_delay = 0.0
		return
	_house_delay += delta
	if _house_delay < 0.8:
		return
	if pool.match_state.ball_in_hand:
		pool.place_cpu_cue()
	elif pool.can_shoot(Pool.Match.Side.HOUSE):
		var spread := 0.036 if bracket.phase == "semifinal" else 0.013
		pool.shoot(pool.cpu_pull(spread), Pool.Match.Side.HOUSE)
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


func _board_action(at: Vector2) -> bool:
	return not bracket.is_empty() and Board.ACTION.has_point(at) and not Board.action_label(bracket, pool).is_empty()


func _player_placing() -> bool:
	return pool.match_state.enabled and pool.match_state.side == Pool.Match.Side.PLAYER and pool.match_state.ball_in_hand


func open(table: Pool, art: BallArt) -> void:
	pool = table
	ball_art = art
	ball_art.sync(pool)
	if _last_visit_rack != table.rack_id:
		contact = Vector2.ZERO
		elevation = 0.0
		aim = Vector2.RIGHT
		_feedback = ""
	_last_visit_rack = table.rack_id
	tip_open = false
	_hover = Vector2(-1000,-1000)
	_opened_at = _now()
	_cancel_gesture()
	show()
	grab_focus()
	refresh()


func close() -> void:
	_cancel_gesture()
	tip_open = false
	hide()
	closed.emit()


func back() -> void:
	if tip_open:
		tip_open = false
		_cancel_gesture()
	else:
		close()


func refresh() -> void:
	if visible and pool != null:
		_last_visit_rack = pool.rack_id
		queue_redraw()


func _cancel_gesture() -> void:
	stroke.cancel()
	pointer = Pointer.NONE
	gesture = Gesture.NONE
	queue_redraw()


static func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _gui_input(event: InputEvent) -> void:
	if pool == null:
		return
	if event.is_action_pressed("ui_cancel"):
		back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_S:
		tip_open = not tip_open
		_cancel_gesture()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_button(_design_point(event.position), event.pressed, Pointer.MOUSE)
	elif event is InputEventScreenTouch and event.index == 0:
		if event.canceled:
			_cancel_gesture()
		else:
			_button(_design_point(event.position), event.pressed, Pointer.TOUCH)
	elif event is InputEventMouseMotion:
		if pointer == Pointer.MOUSE and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_gesture()
		_motion(_design_point(event.position), Pointer.MOUSE)
	elif event is InputEventScreenDrag and event.index == 0:
		_motion(_design_point(event.position), Pointer.TOUCH)
	else:
		return
	accept_event()


func _design_point(local: Vector2) -> Vector2:
	return (local - fixture.position) / fixture.scale


func _button(at: Vector2, pressed: bool, source: Pointer) -> void:
	if not pressed:
		if pointer == source:
			var leaving := gesture == Gesture.LEAVE and Art.LEAVE_PLATE.has_point(at)
			var board_action := gesture == Gesture.BRACKET and _board_action(at)
			if gesture == Gesture.STROKE:
				_sample_stroke(at)
			_cancel_gesture()
			if leaving:
				close()
			elif board_action:
				_use_board()
		return
	# Platforms that synthesize a second pointer stream must not strike or toggle twice.
	if pointer != Pointer.NONE or _now() - _opened_at < 0.08:
		return
	pointer = source
	gesture = Gesture.CONTROL
	grab_focus()
	if Art.LEAVE_PLATE.has_point(at):
		# Both the physical press and its emulated twin must land on this surface.
		# Hiding on press would allow the twin to inspect the room object underneath.
		gesture = Gesture.LEAVE
		return
	if _board_action(at):
		gesture = Gesture.BRACKET
	elif Art.TIP_PLATE.has_point(at):
		tip_open = not tip_open
	elif tip_open and Art.TIP_PANEL.has_point(at):
		if at.distance_to(Art.TIP_CENTER) <= Art.TIP_RADIUS + 4.0:
			gesture = Gesture.CONTACT
		elif Art.ELEVATION_TRACK.grow(3).has_point(at):
			gesture = Gesture.ELEVATION
		_adjust_tip(at)
	elif _on_felt(at) and _player_placing():
		pool.place_cue(Art.unproject(at))
	elif _on_felt(at) and pool.can_shoot():
		tip_open = false
		_aim_at(at)
		var cue := Art.project(pool.balls[0])
		var screen_axis := cue.direction_to(Art.project(pool.balls[0] + aim * 12.0))
		stroke.begin(at, screen_axis, _now())
		gesture = Gesture.STROKE
		_feedback = ""
	queue_redraw()


func _motion(at: Vector2, source: Pointer) -> void:
	if pointer != Pointer.NONE and pointer != source:
		return
	_hover = at
	if gesture == Gesture.STROKE:
		_sample_stroke(at)
	elif gesture == Gesture.CONTACT or gesture == Gesture.ELEVATION:
		_adjust_tip(at)
	elif pointer == Pointer.NONE and _on_felt(at) and pool.can_shoot():
		_aim_at(at)
	var control := _board_action(at) or Art.LEAVE_PLATE.has_point(at) or Art.TIP_PLATE.has_point(at) or (tip_open and Art.TIP_PANEL.has_point(at))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if control else (Control.CURSOR_CROSS if _on_felt(at) else Control.CURSOR_ARROW)
	queue_redraw()


func _on_felt(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Pool.TABLE_SIZE).has_point(Art.unproject(at))


func _aim_at(at: Vector2) -> void:
	var offset := Art.unproject(at) - pool.balls[0]
	if offset.length_squared() > 1.0:
		aim = offset.normalized()


func _sample_stroke(at: Vector2) -> void:
	if stroke.sample(at, _now()):
		var line := aim.rotated(stroke.aim_error)
		if pool.strike(line, stroke.pace, contact, elevation):
			var strength := "Soft" if stroke.pace < 170.0 else ("Firm" if stroke.pace < 355.0 else "Hard")
			_feedback = "%s shot  /  %s" % [strength, "steady turn" if stroke.steady_turn() else "quick turn"]
		gesture = Gesture.CONTROL
	queue_redraw()


func _adjust_tip(at: Vector2) -> void:
	if gesture == Gesture.CONTACT:
		contact = ((at - Art.TIP_CENTER) / Art.TIP_RADIUS).limit_length(1.0)
		if contact.length() < 0.10:
			contact = Vector2.ZERO
	elif gesture == Gesture.ELEVATION:
		elevation = clampf((at.x - Art.ELEVATION_TRACK.position.x) / Art.ELEVATION_TRACK.size.x, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if pool == null:
		return
	draw_set_transform(fixture.position, 0.0, fixture.scale)
	var lamp_light := 0.09 + 0.035 * sin(float(Time.get_ticks_msec() % 8000) * TAU / 8000.0)
	draw_line(Vector2(265,46), Vector2(374,46), Color(1.0,0.87,0.62,lamp_light),2.0)
	if pool.can_shoot():
		_draw_cue()
	for index in ball_art.order:
		var visibility := pool.ball_scale(index)
		if visibility <= 0.0:
			continue
		var depth := pool.balls[index].y / Pool.TABLE_SIZE.y
		var radius := lerpf(6.2, 7.8, depth) * visibility
		ball_art.draw_ball(self, index, Art.project(pool.balls[index]), radius, true)
	if _player_placing() and _on_felt(_hover):
		var valid := pool.can_place_cue(Art.unproject(_hover))
		draw_circle(_hover, 6.5, Color("f0debb99") if valid else Color("d7787299"))
	if pool.sunk > 0:
		draw_circle(Vector2(293,216), 2.5, Color("d8af5d"))
	if Art.LEAVE_PLATE.has_point(_hover):
		draw_rect(Rect2(458,212,69,15), Color("ecd1a5"), false, 1.0)
	if Art.TIP_PLATE.has_point(_hover) or tip_open:
		draw_line(Vector2(111,223),Vector2(128,223),Color("cfb48a"),1)
	var hint := "Aim  /  hold, pull back, push through"
	if stroke.active:
		hint = "Push through the start to strike" if stroke.peak >= Stroke.MIN_BACK else "Pull back along the cue"
	elif pool.moving:
		hint = _feedback if not _feedback.is_empty() else "Balls rolling"
	elif tip_open:
		var effect := "Draw" if contact.y > 0.2 else ("Follow" if contact.y < -0.2 else "Center")
		var english := " left" if contact.x < -0.2 else (" right" if contact.x > 0.2 else "")
		hint = "%s%s  /  %d deg" % [effect, english, roundi(elevation * 32.0)]
	elif _player_placing():
		hint = "Ball in hand  /  click to place"
	elif pool.match_state.enabled and pool.match_state.side == Pool.Match.Side.HOUSE:
		hint = "Opponent at the table"
	elif pool.scratched:
		hint = "Scratch  /  cue ball returned"
	draw_string(ThemeDB.fallback_font,Vector2(137,221),hint,HORIZONTAL_ALIGNMENT_CENTER,143,8,Color("edd3ae"))
	if tip_open:
		_draw_tip_plate()
	if not bracket.is_empty():
		Board.paint(self, bracket, pool, _hover)


func _draw_cue() -> void:
	var middle := Art.project(pool.balls[0])
	var direction := middle.direction_to(Art.project(pool.balls[0] + aim * 12.0))
	var distance := pool.aim_distance(aim)
	if distance > 4.0:
		var guide := Art.project(pool.balls[0] + aim * minf(27.0, distance))
		draw_dashed_line(middle, guide,Color("a3c1a6"),1.0,2.5)
	var tip := middle - direction * (8.5 + stroke.pullback * 0.56)
	var butt := tip - direction * 114.0
	draw_line(tip+Vector2(1,2),butt+Vector2(1,2),Color("15232b8a"),4)
	draw_line(butt,tip-direction*66,Color("754b49"),4.8)
	draw_line(butt-direction,tip-direction*89,Color("a47462"),2.5)
	draw_line(tip-direction*68,tip,Color("dbb781"),2.6)
	draw_line(tip-direction*62,tip-direction*3,Color("f4d6a0"),1)
	draw_line(tip-direction*2,tip,Color("72aaa5"),2.8)


func _draw_tip_plate() -> void:
	var plate := Art.TIP_PANEL
	draw_rect(plate.grow(1),Color("211e29"))
	draw_rect(plate,Color("9b7d60"))
	draw_rect(plate.grow(-2),Color("303b38"))
	for x in [90,193]:
		draw_rect(Rect2(x,224,11,5),Color("9b876b"))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(77,243),"CUE TIP",HORIZONTAL_ALIGNMENT_CENTER,51,10,Color("eadbb9"))
	draw_string(font,Vector2(135,243),"ELEVATION",HORIZONTAL_ALIGNMENT_CENTER,73,10,Color("eadbb9"))
	draw_line(Vector2(75,248),Vector2(211,248),Color("6d7870"))
	var center := Art.TIP_CENTER
	draw_circle(center, Art.TIP_RADIUS + 1, Color("1d292a"))
	draw_circle(center, Art.TIP_RADIUS, Color("e9dcba"))
	draw_line(center-Vector2(15,0),center+Vector2(15,0),Color("abae97"))
	draw_line(center-Vector2(0,15),center+Vector2(0,15),Color("abae97"))
	var marker := center + contact * (Art.TIP_RADIUS - 2.0)
	draw_circle(marker,3.2,Color("285b5d"))
	draw_circle(marker,1.3,Color("77c2b3"))
	var start := Vector2(Art.ELEVATION_TRACK.position.x,261)
	var length := Art.ELEVATION_TRACK.size.x
	draw_line(start,start+Vector2(length,0),Color("131d22"),2)
	for tick in range(5):
		var x := start.x + tick * length / 4.0
		draw_line(Vector2(x,258),Vector2(x,255),Color("a3997e"),1)
	draw_rect(Rect2(start+Vector2(elevation*length-2,-5),Vector2(4,8)),Color("dbb67f"))
	draw_string(font,Vector2(139,278),"Level",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("d7cdb2"))
	draw_string(font,Vector2(174,278),"Raised",HORIZONTAL_ALIGNMENT_RIGHT,32,9,Color("d7cdb2"))
