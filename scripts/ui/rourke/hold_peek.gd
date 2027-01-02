extends "res://scripts/ui/rourke/side_game.gd"
## Rehearse the blackjack lift without touching the real shoe or adding Heat.
## Only releasing a fully raised corner settles the round.

const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Salon := preload("res://scripts/games/blackjack/salon.gd")
const Peek := preload("res://scripts/games/blackjack/peek.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const CARD := Vector2(360, 168)
const LIFT_AREA := Rect2(CARD - Salon.CARD, Salon.CARD * 2)
const BLUE := Color("#88ddff")

var holding: bool = false
# Control already inherits Node's ready signal.
var peek_ready: bool = false
var safe: bool = false
var done := false
var won := false

var _still := false
var _retry := false
var _held := 0.0
var _clock := 0.0
var _turn := 0.0
var _card := {"rank": 14, "suit": 1}
var _side := -1
var _eye_pos := Vector2(539, 157)
var _delay := 0.9
var _window := 1.0
var _feint := false
var _wall := Node2D.new()
var _office := Node2D.new()
var _table := Node2D.new()


func _init() -> void:
	size = Vector2(720, 240)
	clip_contents = true
	# Keep the moving monitors, lamp and dealer between the fixed wall
	# and the table. The card and beam stay in front.
	_wall.draw.connect(_draw_wall)
	_office.draw.connect(_draw_office)
	_table.draw.connect(_draw_table)
	for layer in [_wall, _office, _table]:
		layer.show_behind_parent = true
		add_child(layer)


func _refresh_peek() -> void:
	_office.queue_redraw()
	queue_redraw()


func configure_seed(value: int) -> void:
	var rng := RngStream.new()
	rng.configure(value)
	_card = {"rank": rng.randi_range(10, 14), "suit": rng.randi_range(0, 3)}
	_side = rng.pick([-1, 1])
	_eye_pos.x = 360 - 179 * _side
	_table.queue_redraw()
	_delay = rng.randi_range(58, 148) * 0.01
	_window = rng.randi_range([85, 50, 31][difficulty], [108, 69, 42][difficulty]) * 0.01
	_feint = difficulty > 0 and _delay >= 0.95 and rng.randi_range(0, 2) < difficulty


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_turn = 0.0
	done = false
	won = false
	_reset_hold(false)


func prompt() -> String:
	if done:
		return "Peeked unseen!" if won else "Rourke caught you!"
	if holding:
		return "Let go!" if safe else "Keep holding…"
	return "Hold longer!" if _retry else "Hold the card!"


func instruction() -> String:
	return "Let go when Rourke looks away."


func target_at(point: Vector2) -> int:
	return 0 if not done and LIFT_AREA.grow(14).has_point(point) else -1


func _gui_input(event: InputEvent) -> void:
	if paused or done:
		return
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if holding or target_at(event.position) == 0 else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		# Capture the lift on the card. A thumb may drift while the card rises.
		if event.canceled:
			cancel_peek()
		elif event.pressed:
			if target_at(event.position) == 0:
				begin_peek()
		else:
			end_peek()


func choices() -> Array[String]:
	var labels: Array[String] = []
	if not done:
		labels.append("Release now!" if safe else "Keep holding" if holding else "Hold Peek")
	return labels


func play(index: int) -> void:
	if index == 0:
		if holding:
			end_peek()
		else:
			begin_peek()


func begin_peek() -> void:
	if paused or done or holding:
		return
	holding = true
	_retry = false
	changed.emit()
	_refresh_peek()


func end_peek() -> void:
	if done or not holding:
		return
	if paused or not peek_ready:
		_reset_hold(not paused)
		return
	holding = false
	done = true
	won = safe
	_turn = 1.0 if _still else 0.0
	_refresh_peek()
	finished.emit(won)


func release_key() -> void:
	end_peek()


func cancel_peek() -> void:
	if holding:
		_reset_hold(false)


func _reset_hold(retry: bool) -> void:
	holding = false
	peek_ready = false
	safe = false
	_retry = retry
	_held = 0.0
	_refresh_peek()
	changed.emit()


# The press starts the first glance. Missing one costs time on the shared clock.
func _sweep_time() -> float:
	return _held if _still else fposmod(_held, _delay + _window + 0.32)


func _glance() -> float:
	if _still:
		return 1.0 if safe else 0.0
	var t := _sweep_time() - _delay
	# A twitch never clears the card. The real turn crosses halfway exactly
	# when the eye closes and returns as the release window ends.
	if _feint and t < -0.2:
		return 0.21 * (1.0 - smoothstep(0.0, 0.19, absf(t + 0.44)))
	return smoothstep(-0.14, 0.14, minf(t, _window - t))


func advance(delta: float) -> void:
	if paused:
		cancel_peek()
		return
	if done:
		if _turn < 1.0:
			_turn = minf(1.0, _turn + delta * 1000.0 / Peek.TURN_MSEC)
			_refresh_peek()
		return
	if not _still:
		_clock += delta
		_refresh_peek()
	if holding:
		_held += delta
		var lifted := surface_simulation_time_msec() >= Peek.LIFT_MSEC
		var t := _sweep_time()
		var clear := lifted and t >= _delay and (_still or t <= _delay + _window)
		if peek_ready != lifted or safe != clear:
			peek_ready = lifted
			if clear and not safe:
				sounded.emit(Sound.LOOK)
			safe = clear
			_refresh_peek()
			changed.emit()


func _draw() -> void:
	var look := _glance()
	var lift := smoothstep(0, Peek.LIFT_MSEC, surface_simulation_time_msec())
	if _still:
		lift = 1.0 if peek_ready else 0.0
	var finish := smoothstep(0.0, 1.0, _turn)
	if look > 0.22:
		Art._glint(self, Vector2(360 + 226 * _side, 154), roundi(12 * look), Table.IVORY)
	_down_card(lift * (1.0 - finish), finish)
	_beam(look)
	_eye(look)
	if not done and not expired:
		_lift_cue(lift)


func _lift_cue(lift: float) -> void:
	var ink := Salon.MINT if safe else BLUE if holding else Table.GOLD
	var center := CARD - Vector2(0, 12 * lift)
	var breath := 0.0 if _still else 1.0 + sin(_clock * 6)
	for side in [-1, 1]:
		var tip := center + Vector2(side * (53 + 3 * breath), 0)
		var wing := Vector2(side * 12, 0)
		if safe:
			wing = -wing
		var arrow := PackedVector2Array([tip + wing - Vector2(0, 12), tip, tip + wing + Vector2(0, 12)])
		draw_polyline(arrow, Table.INK, 8)
		draw_polyline(arrow, ink, 4)
	if not holding:
		draw_rect(LIFT_AREA.grow(4), ink, false, 2 + breath)
	else:
		var angle := TAU if peek_ready else TAU * lift
		draw_arc(center, 24, -PI * 0.5, TAU - PI * 0.5, 44, Table.INK, 7)
		draw_arc(center, 24, -PI * 0.5, angle - PI * 0.5, 44, ink, 4)
		if safe:
			draw_polyline([center + Vector2(-12, 0), center + Vector2(-4, 8), center + Vector2(13, -10)], ink, 5)


func _draw_wall() -> void:
	Art.Room.wash(_wall, Rect2(0, 0, 720, 240), Art.INK, Table.WINE)
	for x in [9, 186, 284, 436, 534, 711]:
		Art.Room._fluted_post(_wall, x)
	for x in [232, 488]:
		Art.Room._sconce(_wall, x, 61)


func _draw_office() -> void:
	var look := _glance()
	Art._monitors(_office, _clock)
	Art._lamp(_office, _clock)
	Art.Room._pool(_office, Vector2(360, 83), Vector2(134, 83), Color(Art.Room.AMBER, 0.44))
	Art._rourke(_office, _clock if not holding or safe else 0.0, _side * 1.55 * look)


func _draw_table() -> void:
	var rail := Table.rail_path(Rect2(0, 0, 720, 240), 104, 26, 36)
	_table.draw_polyline(rail, Table.INK, 23)
	_table.draw_polyline(rail, Table.WALNUT, 18)
	var field := rail.duplicate()
	field.append_array(PackedVector2Array([Vector2(720, 240), Vector2(0, 240)]))
	var colors := PackedColorArray()
	for point in field:
		colors.append(Color("#8b3042").lerp(Table.VELVET, (point.y - 100) / 140.0))
	_table.draw_polygon(field, colors)
	_table.draw_polyline(rail, Table.GOLD, 2)
	for point in rail:
		Table.diamond(_table, point - Vector2(0, 6), Vector2(3, 2), Table.BRASS)
	_table.draw_polyline(Table.rail_path(Rect2(0, 0, 720, 240), 222, -19, 36), Table.ETCH, 1)
	for side: int in [-1, 1]:
		var palm := Vector2(360 + 89 * side, 128)
		Art.Wardrobe.draw_sleeve(_table, Vector2(360 + 50 * side, 88), palm, side, 2.4, Art.SUIT, Table.IVORY)
		Art._hand(_table, palm)
	# The gleam from the rack draws Rourke's attention.
	_table.draw_set_transform(Vector2(-265 + 226 * _side, -45), 0.0, Vector2(1.8, 1.5))
	Salon.tray(_table)
	_table.draw_set_transform(Vector2.ZERO, 0.0)


func _down_card(lift: float, finish: float) -> void:
	var turn := 0.19 * lift + (finish if won else 0.0)
	var center := CARD - Vector2(0, 12 * lift + 9 * sin(PI * finish))
	var width := maxf(0.035, absf(cos(PI * turn)))
	var angle := -0.08 * lift
	var half := Salon.CARD
	draw_rect(Rect2(CARD - half + Vector2(3, 5), half * 2), Table.SHADOW)
	draw_set_transform(center, angle, Vector2(width, 1))
	Salon.card(self, _card if turn >= 0.5 else {"hidden": true}, -half, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0)
	if finish >= 1.0:
		return
	# The thumb tracks the lower right corner, then slips below the table.
	var tip := center + Vector2(33 * width, 48).rotated(angle)
	tip = tip.lerp(Vector2(427, 250), finish).round()
	if tip.y < 240:
		var base := Vector2(tip.x + roundf((240 - tip.y) * 0.68), 240)
		for edge in [true, false]:
			var pad := Vector2(13 if edge else 10, 0)
			draw_polygon([tip - pad, tip + pad, base + pad, base - pad], [Art.INK if edge else Art.SKIN])
	_finger(tip, Rect2(-11, -9, 20, 22), Art.INK)
	_finger(tip, Rect2(-9, -8, 17, 20), Art.BLUSH)
	_finger(tip, Rect2(-7, -6, 11, 9), Color("#e9b485"))
	_finger(tip, Rect2(-6, -6, 8, 2), Table.IVORY)


func _finger(tip: Vector2, patch: Rect2, color: Color) -> void:
	patch.position += tip
	patch.size.y = minf(patch.size.y, 240 - patch.position.y)
	if patch.has_area():
		draw_rect(patch, color)


func _beam(look: float) -> void:
	var eyes := Vector2(360 + 9 * _side * look, 46)
	var aim := Vector2(360 + 226 * _side * look, 211)
	var left := aim - Vector2(66, 0)
	var right := aim + Vector2(66, 0)
	var start := Color(BLUE, 0.07)
	var end := Color(BLUE, 0.38)
	draw_polygon([eyes - Vector2(8, 0), eyes + Vector2(8, 0), right, left],
		[start, start, end, end])
	for side: int in [-1, 1]:
		draw_line(eyes + Vector2(side * 8, 1), aim + Vector2(side * 66, 0), Color(BLUE, 0.65), 1.5)
	Art.Room._pool(self, aim, Vector2(98, 26), Color(BLUE, 0.63))
	draw_line(left, right, BLUE, 3)


func _eye(look: float) -> void:
	var tint := Salon.MINT if safe else Salon.GLASS
	Art.Room._pool(self, _eye_pos + Vector2(0, 14), Vector2(100, 65), Color(tint, 0.24))
	var plate := Rect2(_eye_pos - Vector2(71, 30), Vector2(142, 88))
	Salon.wash(self, plate, Table.VELVET, Table.INK)
	Table.rim(self, plate, tint)
	# Magnify the actual table indicator, including its moving pupil and lid.
	var hole := Salon.Sight.HOLE
	var eye := Vector2(hole.end.x + 36, hole.get_center().y - 6)
	var focus := {"spotlight": {}, "peek_window_open": safe, "eye_offset": 1.6 * _side * look}
	draw_set_transform(_eye_pos - eye * 2.6, 0.0, Vector2.ONE * 2.6)
	Salon.hole_sight(self, {"peek": {"started": 0}}, focus)
	draw_set_transform(Vector2.ZERO, 0.0)


func surface_simulation_time_msec() -> int:
	return floori(_held * 1000.0 + 0.0001)


func surface_label_centered(text: String, _box: Rect2, _points: int, color: Color) -> void:
	draw_set_transform(Vector2.ZERO, 0.0)
	var caption := text
	if done:
		caption = "UNSEEN" if won else "CAUGHT"
	draw_string(Display, _eye_pos + Vector2(-70, 46), caption, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, color)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var pos := Vector2(box.position.x, box.get_center().y + 0.34 * points)
	draw_string(Display, pos, text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
