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
enum Gesture { NONE, LEAVE, BRACKET, AIM, POWER, CHARGE, CONTACT, ELEVATION, ACTION, TAB, PLACE }
const FULL_CHARGE_MSEC := 1150.0

var pool: Pool
var ball_art: BallArt
var bracket: Dictionary = {}
var fixture := Art.new()
var shot := ShotPanel.new()
var pointer := Pointer.NONE
var gesture := Gesture.NONE
var _touch_index := -1
var _charge_started_msec := 0
var _power_before_charge := 0.0
var _pressed_tab := -1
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
	if gesture == Gesture.CHARGE:
		shot.power = _charged_power()
		queue_redraw()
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
	if pool.can_shoot() and shot.phase != ShotPanel.Phase.AIM:
		shot.phase = (shot.phase - 1) as ShotPanel.Phase
		_cancel_gesture()
	else:
		close()


func refresh() -> void:
	if visible and pool != null:
		if _last_rack != pool.rack_id or _last_shots != pool.shots:
			_reset_shot()
		queue_redraw()


func _reset_shot() -> void:
	_cancel_gesture()
	if pool != null:
		_last_rack = pool.rack_id
		_last_shots = pool.shots
		shot.reset(pool.shots == 0)


func _cancel_gesture() -> void:
	if gesture == Gesture.CHARGE and shot.phase == ShotPanel.Phase.POWER:
		shot.power = _power_before_charge
	pointer = Pointer.NONE
	gesture = Gesture.NONE
	_pressed_tab = -1
	_touch_index = -1
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if pool == null:
		return
	# The project emulates mouse from touch and touch from mouse. One physical
	# gesture owns its whole press/drag/release, including the phase transition.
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
	for i in range(shot.phase):
		if ShotPanel.TABS[i].has_point(at):
			_pressed_tab = i
			gesture = Gesture.TAB
			return
	if ShotPanel.ACTION.has_point(at):
		gesture = Gesture.ACTION
		return
	match shot.phase:
		ShotPanel.Phase.AIM:
			if _on_felt(at):
				gesture = Gesture.AIM
		ShotPanel.Phase.POWER:
			if ShotPanel.METER.has_point(at):
				gesture = Gesture.POWER
			elif _on_felt(at):
				gesture = Gesture.CHARGE
				_power_before_charge = shot.power
				_charge_started_msec = Time.get_ticks_msec()
				shot.power = 0.0
		ShotPanel.Phase.SPIN:
			if ShotPanel.TIP_AREA.has_point(at):
				gesture = Gesture.CONTACT
			elif ShotPanel.LIFT_AREA.has_point(at):
				gesture = Gesture.ELEVATION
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
			match gesture:
				Gesture.AIM:
					if _on_felt(at) and shot.aim_at(Art.unproject(at) - pool.balls[0]):
						shot.phase = ShotPanel.Phase.POWER
				Gesture.POWER:
					shot.set_power(at)
					if shot.power > 0.0 and absf(at.y - ShotPanel.METER.get_center().y) <= ShotPanel.METER.size.y * 0.5:
						shot.phase = ShotPanel.Phase.SPIN
				Gesture.CHARGE:
					var power := _charged_power()
					if power >= 0.08 and _on_felt(at):
						shot.power = power
						shot.phase = ShotPanel.Phase.SPIN
				Gesture.CONTACT, Gesture.ELEVATION:
					_adjust(at)
				Gesture.TAB:
					if ShotPanel.TABS[_pressed_tab].has_point(at):
						shot.phase = _pressed_tab as ShotPanel.Phase
				Gesture.ACTION:
					if ShotPanel.ACTION.has_point(at):
						_confirm()


func _confirm() -> void:
	match shot.phase:
		ShotPanel.Phase.AIM:
			shot.phase = ShotPanel.Phase.POWER
		ShotPanel.Phase.POWER:
			if shot.power > 0.0:
				shot.phase = ShotPanel.Phase.SPIN
		ShotPanel.Phase.SPIN:
			var feedback := "%d%% power  ·  %s" % [roundi(shot.power * 100), shot.contact_text()]
			if pool.strike(shot.aim, shot.power * Pool.MAX_SPEED, shot.contact, shot.elevation):
				_feedback = feedback
				_reset_shot()


func _charged_power() -> float:
	return clampf((Time.get_ticks_msec() - _charge_started_msec) / FULL_CHARGE_MSEC, 0.0, 1.0)


func _adjust(at: Vector2) -> void:
	match gesture:
		Gesture.AIM:
			if _on_felt(at):
				shot.aim_at(Art.unproject(at) - pool.balls[0])
		Gesture.POWER:
			shot.set_power(at)
		Gesture.CONTACT:
			shot.set_contact(at)
		Gesture.ELEVATION:
			shot.set_elevation(at)


func _motion(at: Vector2, source: Pointer) -> void:
	if pointer != Pointer.NONE and pointer != source:
		return
	_hover = at
	if pointer == source:
		_adjust(at)
	elif shot.phase == ShotPanel.Phase.AIM and pool.can_shoot() and _on_felt(at):
		shot.aim_at(Art.unproject(at) - pool.balls[0])
	var clickable := Art.LEAVE_PLATE.has_point(at) or _board_action(at)
	if pool.can_shoot():
		clickable = clickable or ShotPanel.ACTION.has_point(at)
		for i in range(shot.phase):
			clickable = clickable or ShotPanel.TABS[i].has_point(at)
		if shot.phase == ShotPanel.Phase.POWER:
			clickable = clickable or ShotPanel.METER.has_point(at)
		elif shot.phase == ShotPanel.Phase.SPIN:
			clickable = clickable or ShotPanel.TIP_AREA.has_point(at) or ShotPanel.LIFT_AREA.has_point(at)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else (Control.CURSOR_CROSS if _on_felt(at) else Control.CURSOR_ARROW)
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
			detail = "Tap an open spot or drag the cue ball into place."
		elif pool.match_state.winner >= 0:
			title = "Rack complete"
			detail = pool.match_state.note
		elif pool.match_state.enabled and pool.match_state.side == Pool.Match.Side.HOUSE:
			title = "%s is lining up" % ("Dot" if bracket.get("phase") == "semifinal" else bracket.get("finalist", "House"))
			detail = pool.match_state.note
		else:
			title = "Clearing the pocket"
	shot.paint(self, available, _hover, title, detail, gesture == Gesture.CHARGE)
	if not bracket.is_empty():
		Board.paint(self, bracket, pool, _hover)


func _draw_cue() -> void:
	var middle := Art.project(pool.balls[0])
	var direction := middle.direction_to(Art.project(pool.balls[0] + shot.aim * 12.0))
	var distance := pool.aim_distance(shot.aim)
	if distance > 2.0:
		var end := Art.project(pool.balls[0] + shot.aim * distance)
		var line_start := middle + direction*7.0
		draw_dashed_line(line_start, end, Color("#b4d4b6b8"), 1.0, 3.4)
		var depth := clampf((end.y-80.0)/120.0, 0.0, 1.0)
		draw_arc(end, lerpf(6.2,7.8,depth), 0.0, TAU, 24, Color("#d1e2c8aa"), 1.0)
	var pullback := 0.0 if shot.phase == ShotPanel.Phase.AIM else shot.power * 26.0
	var tip := middle - direction * (8.5 + pullback)
	var butt := tip - direction * 114.0
	draw_line(tip+Vector2(1,2),butt+Vector2(1,2),Color("15232b8a"),4)
	draw_line(butt,tip-direction*66,Color("754b49"),4.8)
	draw_line(butt-direction,tip-direction*89,Color("a47462"),2.5)
	draw_line(tip-direction*68,tip,Color("dbb781"),2.6)
	draw_line(tip-direction*62,tip-direction*3,Color("f4d6a0"),1)
	draw_line(tip-direction*2,tip,Color("72aaa5"),2.8)
