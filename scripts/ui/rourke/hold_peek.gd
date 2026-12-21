extends "res://scripts/ui/rourke/side_game.gd"
## Rehearse the blackjack lift without touching the real shoe or adding Heat.
## Only releasing a fully raised corner settles the round.

const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Salon := preload("res://scripts/games/blackjack/salon.gd")
const Peek := preload("res://scripts/games/blackjack/peek.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const PERIOD := 3.6
const CLEAR := 0.9
const CARD := Vector2(360, 168)
const EYE := Vector2(539, 157)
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


func _init() -> void:
	size = Vector2(720, 240)
	clip_contents = true


func configure_seed(value: int) -> void:
	_card = {"rank": 10 + posmod(value, 5), "suit": posmod(value, 4)}


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_turn = 0.0
	done = false
	won = false
	_reset_hold(false)


func prompt() -> String:
	if done:
		return "You saw the card. Rourke missed it." if won else "Rourke caught you lifting the card."
	return "Hold the button. Let go when the eye closes."


func hint() -> String:
	if done:
		return "You released while he looked away." if won else "Wait for the blue light to leave the card."
	if _retry:
		return "Keep the button down until you see “Release now!”"
	if safe:
		return "He’s looking away. Let go now!"
	if holding:
		return "Keep holding while the blue light is on the card."
	return "Press and hold Peek to lift the card."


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
	queue_redraw()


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
	queue_redraw()
	finished.emit(won)


func cancel_peek() -> void:
	if holding:
		_reset_hold(false)


func _reset_hold(retry: bool) -> void:
	holding = false
	peek_ready = false
	safe = false
	_retry = retry
	_held = 0.0
	queue_redraw()
	changed.emit()


# The first sweep starts with the press. Further sweeps repeat until release.
func _sweep_time() -> float:
	return PERIOD * 0.5 - absf(fposmod(_held, PERIOD) - PERIOD * 0.5)


func advance(delta: float) -> void:
	if paused:
		cancel_peek()
		return
	if done:
		if _turn < 1.0:
			_turn = minf(1.0, _turn + delta * 1000.0 / Peek.TURN_MSEC)
			queue_redraw()
		return
	if not _still:
		_clock += delta
		queue_redraw()
	if holding:
		_held += delta
		var lifted := surface_simulation_time_msec() >= Peek.LIFT_MSEC
		var clear := lifted and _sweep_time() >= CLEAR
		if peek_ready != lifted or safe != clear:
			peek_ready = lifted
			safe = clear
			queue_redraw()
			changed.emit()


func _draw() -> void:
	var look := smoothstep(CLEAR - 0.34, CLEAR + 0.16, _sweep_time())
	var lift := smoothstep(0, Peek.LIFT_MSEC, surface_simulation_time_msec())
	if _still:
		look = 1.0 if safe else 0.0
		lift = 1.0 if peek_ready else 0.0
	var finish := smoothstep(0.0, 1.0, _turn)
	_office(look)
	_down_card(lift * (1.0 - finish), finish)
	_beam(look)
	_eye(look)


func _office(look: float) -> void:
	Art.Room.wash(self, Rect2(0, 0, 720, 240), Art.INK, Table.WINE)
	for x in [9, 186, 284, 436, 534, 711]:
		Art.Room._fluted_post(self, x)
	for x in [232, 488]:
		Art.Room._sconce(self, x, 61)
	Art._monitors(self, _clock)
	Art._lamp(self, _clock)
	Art.Room._pool(self, Vector2(360, 83), Vector2(134, 83), Color(Art.Room.AMBER, 0.44))
	Art._rourke(self, _clock if not holding or safe else 0.0, -1.55 * look)
	var rail := Table.rail_path(Rect2(0, 0, 720, 240), 104, 26, 36)
	draw_polyline(rail, Table.INK, 23)
	draw_polyline(rail, Table.WALNUT, 18)
	var field := rail.duplicate()
	field.append_array(PackedVector2Array([Vector2(720, 240), Vector2(0, 240)]))
	var colors := PackedColorArray()
	for point in field:
		colors.append(Color("#8b3042").lerp(Table.VELVET, (point.y - 100) / 140.0))
	draw_polygon(field, colors)
	draw_polyline(rail, Table.GOLD, 2)
	for point in rail:
		Table.diamond(self, point - Vector2(0, 6), Vector2(3, 2), Table.BRASS)
	draw_polyline(Table.rail_path(Rect2(0, 0, 720, 240), 222, -19, 36), Table.ETCH, 1)
	for side: int in [-1, 1]:
		var palm := Vector2(360 + 89 * side, 128)
		Art.Wardrobe.draw_sleeve(self, Vector2(360 + 50 * side, 88), palm, side, 2.4, Art.SUIT, Table.IVORY)
		Art._hand(self, palm)
	# The rack on Rourke's right draws his attention.
	draw_set_transform(Vector2(-491, -45), 0.0, Vector2(1.8, 1.5))
	Salon.tray(self)
	draw_set_transform(Vector2.ZERO, 0.0)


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
	# The right edge clears the raised corner as the eye closes.
	var eyes := Vector2(360 - 9 * look, 46)
	var aim := Vector2(360 - 252 * look, 211)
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
	Art.Room._pool(self, EYE + Vector2(0, 14), Vector2(100, 65), Color(tint, 0.24))
	var plate := Rect2(EYE - Vector2(71, 30), Vector2(142, 88))
	Salon.wash(self, plate, Table.VELVET, Table.INK)
	Table.rim(self, plate, tint)
	# Magnify the actual table indicator, including its moving pupil and lid.
	var hole := Salon.Sight.HOLE
	var eye := Vector2(hole.end.x + 36, hole.get_center().y - 6)
	var focus := {"spotlight": {}, "peek_window_open": safe, "eye_offset": -1.6 * look}
	draw_set_transform(EYE - eye * 2.6, 0.0, Vector2.ONE * 2.6)
	Salon.hole_sight(self, {"peek": {"started": 0}}, focus)
	draw_set_transform(Vector2.ZERO, 0.0)


func surface_simulation_time_msec() -> int:
	return floori(_held * 1000.0 + 0.0001)


func surface_label_centered(text: String, _box: Rect2, _points: int, color: Color) -> void:
	draw_set_transform(Vector2.ZERO, 0.0)
	var caption := text
	if done:
		caption = "UNSEEN" if won else "CAUGHT"
	draw_string(Display, EYE + Vector2(-70, 46), caption, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, color)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var pos := Vector2(box.position.x, box.get_center().y + 0.34 * points)
	draw_string(Display, pos, text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
