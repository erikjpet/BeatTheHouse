extends Control

# Each ticket has a two-ink illustration inside the cashout plate's rosette.
const LIGHT := Color("#fff1ce")
const GOLD := Color("#e2b565")
const BRASS := Color("#a7773c")
var dye: Color
var event_id: String
var t := 1.0
var answer := ""
var act := 0.0
var arrival := 1.0
var swing := 0.0
static var _rosette: Array[PackedVector2Array] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func set_event(id: String, color: Color) -> void:
	event_id = id
	dye = color
	animate(1, "")


func animate(progress: float, choice_id: String) -> void:
	t = progress
	answer = choice_id
	act = 0.0 if answer.is_empty() else smoothstep(0.02, 0.73, t)
	arrival = smoothstep(0.12, 0.88, t) if answer.is_empty() else 1.0
	swing = sin(PI * (arrival if answer.is_empty() else act))
	queue_redraw()


static func _build_rosette() -> void:
	for layer in 3:
		var points := PackedVector2Array()
		for i in 145:
			var angle := TAU * i / 144.0
			var radius := 58 * (0.86 + 0.105 * cos(12 * angle + layer * 1.9) - layer * 0.025)
			points.append(Vector2.from_angle(angle) * radius)
		_rosette.append(points)


func _draw() -> void:
	if event_id.is_empty() or size.x < 1:
		return
	_pose(Vector2.ZERO, 0.33 * (1.0 - arrival))
	_ring(0, 0, 58, BRASS, 1.2)
	if _rosette.is_empty():
		_build_rosette()
	for points in _rosette:
		draw_polyline(points, BRASS, 0.9, true)
	_disc(0, 0, 44, dye)
	_ring(0, 0, 41, GOLD, 1)
	_pose()
	match event_id:
		"settings": _dials()
		"home_door": _house_key()
		"meta_upgrade": _deed()
		"packing", "meta_container", "containers": _luggage()
		"gold_history": _book()
		"last_night": _moon()
		"meta_sale", "meta_sal_shelf", "meta_pawn_counter": _price_tag()
		"home_trophies": _cup()
		"meta_trade", "meta_trade_up": _exchange()
		"meta_bags": _parcel()
		"eye_in_the_sky": _camera()
		"eye_in_the_sky_destination": _cards()
		"health_inspector", "inspector_return": _clipboard()
		"lights_out", "lights_out_return": _bulb()
		"lights_out_move": _in_the_dark()
		"pit_boss_sweep": _suit()
		"the_house_calls": _cards()
		"door_bribe": _envelope()
		"heat_at_exit": _door()
		"machine_jam": _reels()
		"lay_low_booth": _booth()
		_: _chips()
	_pose()
	if swing > 0.01:
		var gleam := Vector2.from_angle(-2.8 + 2.4 * (arrival + act)) * 43
		var arm := 7 * swing
		_line(gleam.x - arm, gleam.y, gleam.x + arm, gleam.y, LIGHT, 1.5)
		_line(gleam.x, gleam.y - arm, gleam.x, gleam.y + arm, LIGHT, 1.5)


func _pose(offset := Vector2.ZERO, angle := 0.0, stretch := Vector2.ONE) -> void:
	draw_set_transform(size * 0.5 + offset * size / 120.0, angle, size * stretch / 120.0)


func _disc(x: float, y: float, r: float, ink: Color) -> void:
	draw_circle(Vector2(x, y), r, ink, true, -1, true)


func _ring(x: float, y: float, r: float, ink: Color, weight: float) -> void:
	draw_arc(Vector2(x, y), r, 0, TAU, 64, ink, weight, true)


func _box(x: float, y: float, w: float, h: float, ink: Color) -> void:
	draw_rect(Rect2(x, y, w, h), ink)


func _line(x: float, y: float, u: float, v: float, ink: Color, weight := 2.0) -> void:
	draw_line(Vector2(x, y), Vector2(u, v), ink, weight, true)


func _poly(ink: Color, coords: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	draw_colored_polygon(points, ink)


func _camera() -> void:
	var track := sin(TAU * arrival) * (1.0 - arrival) * 0.65
	var turn := -0.72 * act if answer == "change_table" else track
	_pose(Vector2(0, -21) + Vector2(0, 21).rotated(turn), turn)
	_box(-7, -30, 14, 10, GOLD)
	_poly(LIGHT, [-29,-11, -24,-21, 24,-21, 29,-11, 29,-5, -29,-5])
	_box(-27, -3, 54, 4, GOLD)
	_disc(21, -12, 3, dye)
	for x in [-22, -18, -14]:
		_box(x, -15, 2, 6, dye)
	_disc(0, 5, 21, GOLD)
	_disc(0, 5, 18, dye)
	_ring(0, 5, 13, LIGHT, 2)
	_disc(0, 5, 7 + 5 * swing, LIGHT if answer == "press_anyway" and swing > 0.4 else GOLD)
	_disc(-4, 1, 3, LIGHT)
	_line(-16, 23, -21, 29, LIGHT)
	_line(16, 23, 21, 29, LIGHT)
	if swing > 0:
		_poly(Color(GOLD, 0.34 * swing), [-4,13, 4,13, 23,30, -23,30])


func _cards() -> void:
	var spread := arrival * (1.0 - act)
	for i in [-1, 1, 0]:
		_pose(Vector2(i * 13 * spread, -3 if i == 0 else 4), i * spread * 0.40)
		_box(-13,-19,26,38,dye)
		_box(-11,-17,22,34,GOLD if i else LIGHT)
		_poly(dye, [0,-9, 6,0, 0,9, -6,0])
		_disc(-7, -12, 1.6, dye)
		_disc(7, 12, 1.6, dye)


func _clipboard() -> void:
	_pose(Vector2(0, -10 * (1 - arrival)), -0.22 * (1 - arrival))
	_box(-22, -24, 43, 51, GOLD)
	_box(-18, -20, 35, 43, LIGHT)
	_box(-11, -26, 21, 10, dye)
	_disc(-1, -28, 6, LIGHT)
	_disc(-1, -28, 3, dye)
	_box(-8, -26, 15, 7, GOLD)
	for y in [-11, -2, 7, 16]:
		_box(-14, y, 4, 4, dye)
		_box(-6, y + 1, 18, 2, BRASS)
	var paid := answer in ["slip_twenty", "pay_again"]
	var stamp := smoothstep(0.17, 0.69, arrival)
	var stamp_scale := maxf(0.04, stamp + 0.23 * sin(PI * stamp))
	_pose(Vector2(13, 13) * (1 - stamp_scale) + Vector2(0, -30 * act if paid else 0), 0, Vector2.ONE * stamp_scale)
	_disc(13, 13, 16, dye)
	_ring(13, 13, 13, GOLD, 2)
	if answer in ["finish_one", "refuse"]:
		_line(5, 13, 11, 19, LIGHT, 3)
		_line(11, 19, 11 + 11 * act, 19 - 14 * act, LIGHT, 3)
	elif event_id == "health_inspector" and not paid:
		_box(11, 5, 4, 11, LIGHT)
		_disc(13, 20, 2, LIGHT)
	else:
		_pose(Vector2(13, 13), 0, Vector2(maxf(0.07, absf(cos(TAU * (arrival + act)))), 1))
		_disc(0, 0, 9, GOLD)
		_poly(dye, [0,-7, 5,0, 0,7, -5,0])


func _bulb() -> void:
	var on := event_id == "lights_out_return"
	var light := arrival if on else 1 - arrival
	if answer == "freeze":
		light = act
	if light > 0:
		_disc(0, -6, 31, Color(GOLD, light * 0.48))
	_pose(Vector2.ZERO, 0, Vector2.ONE * (1 + 0.11 * swing))
	var ink := GOLD if on else LIGHT
	_disc(0, -6, 18, ink)
	_poly(ink, [-16,2, 16,2, 9,15, -9,15])
	if not on:
		_disc(0, -6, 15, dye)
		_poly(dye, [-12,3, 12,3, 7,12, -7,12])
		_line(-22, 22, 23, -23, dye, 8)
		_line(-22, 22, -22 + 45 * arrival, 22 - 45 * arrival, GOLD, 4)
	else:
		for i in 12:
			var ray := Vector2.from_angle(TAU * i / 12)
			if ray.y < 0.8:
				draw_line(Vector2(0,-6) + ray * 23, Vector2(0,-6) + ray * 30, LIGHT, 2.8, true)
		for side in [-1,1]:
			_line(2 * side, 15, 6 * side, -8, dye, 2)
			_disc(6 * side, -8, 2, dye)
	_box(-9, 18, 18, 4, LIGHT)
	_box(-8, 24, 16, 3, GOLD)
	_box(-4, 29, 8, 2, LIGHT)
	if answer == "buy_confusion":
		_banknote(-34 + 54 * act, 11)
	elif answer in ["stand_still", "give_back"]:
		_stack(19, 17 - act * 23, 3)


func _in_the_dark() -> void:
	# A sliver of moonlight catches the chips as a hand palms them.
	_disc(-10, -8, 22, LIGHT)
	_disc(-2, -15, 21, dye)
	_pose(Vector2(-27 * act if answer == "slip_away" else 0, 0))
	_stack(5, 21, 3)
	_stack(21, 16, 4)
	_pose()
	var x := -20 + 26 * arrival + (25 * act if answer == "pocket_chips" else -29 * act)
	_line(x - 10, 23, x + 18, 23, LIGHT, 4)
	_line(x - 10, 23, x - 20, 14, LIGHT, 4)


func _stack(x: float, y: float, count: int) -> void:
	for i in count:
		_box(x - 9, y - 5 * i, 18, 4, GOLD)
		_box(x - 3, y - 5 * i, 6, 4, LIGHT)


func _banknote(x: float, y: float) -> void:
	_box(x - 17, y - 9, 34, 18, dye)
	_box(x - 15, y - 7, 30, 14, LIGHT)
	draw_rect(Rect2(x - 12, y - 5, 24, 10), BRASS, false, 1)
	_disc(x, y, 4, dye)


func _suit() -> void:
	_pose(Vector2(-20 * (1 - arrival), 0), -0.10 * swing)
	_poly(LIGHT, [-20,-15, -9,-21, 9,-21, 20,-15, 0,27])
	_poly(dye, [-6,-17, 6,-17, 3,-10, 6,10, 0,24, -6,10, -3,-10])
	for s in [-1, 1]:
		_poly(GOLD, [s*13,-22, s*30,-12, s*18,-6, s*25,0, s*4,26])
		_line(s*12, -20, s*3, 24, dye, 2)
	_line(-10, -26, 10, -26, LIGHT, 3)
	_line(16, 10, 27, 10, LIGHT, 3)
	_stack(14 + (13 * act if answer == "act_natural" else -14 * act), 22 + 6 * (1 - arrival), 3)


func _door() -> void:
	_box(-20, -25, 39, 50, LIGHT)
	_box(-16, -21, 31, 46, dye)
	var edge := lerpf(14, 4, arrival) - act * 17
	_poly(GOLD, [-16,-21, edge,-15, edge,30, -16,24])
	_disc(edge - 4, 6, 2.3, dye)
	var dx := 6 * (arrival - 1) + 5 * act
	_line(9 + dx, 2, 31 + dx, 2, dye, 11)
	_line(9 + dx, 2, 31 + dx, 2, LIGHT, 4)
	_poly(LIGHT, [23+dx,-7, 34+dx,2, 23+dx,11])
	if answer == "rush":
		for i in 3:
			_line(-24 + 4 * i, i * 6 - 4, 7, i * 6 - 4, LIGHT)
	_line(-28, 25, 27, 25, LIGHT, 2)


func _envelope() -> void:
	_poly(GOLD, [-25,-5, 0,-24, 25,-5, 25,20, -25,20])
	_banknote(0, 4 - 12 * arrival + (19 * act if answer == "pay" else -16 * act))
	_box(-25, -4, 50, 23, dye)
	_poly(LIGHT, [-25,-3, -8,8, -25,19])
	_poly(LIGHT, [25,-3, 8,8, 25,19])
	_poly(GOLD, [-25,21, -3,6, 3,6, 25,21])
	if answer == "pay":
		_poly(GOLD, [-25,-4, 25,-4, 0,lerpf(-24, 11, act)])


func _reels() -> void:
	_pose(Vector2(3.2 * swing * sin(30 * t) if answer != "wait" else 0.0, 0))
	_disc(0, -11, 17, GOLD)
	_box(-24, -18, 48, 41, LIGHT)
	_box(-22, -15, 44, 26, dye)
	for x in [-14, 0, 14]:
		_box(x - 6, -12, 12, 20, GOLD if x == 0 else LIGHT)
		var y := 3 * sin(PI * arrival * (6 + x / 7))
		_poly(dye, [x,y-9, x+4,y-2, x,y+5, x-4,y-2])
	_box(-16, 15, 32, 4, dye)
	var lever := 16 * swing if answer != "wait" else 0.0
	_box(26, -12 + lever, 3, 21 - lever, GOLD)
	_disc(27, -13 + lever, 4, LIGHT)
	_poly(Color(dye, arrival * (1 - act)), [3,-26, -5,-2, 0,-2, -6,16, 9,-7, 4,-7, 9,-26])


func _booth() -> void:
	_poly(Color(GOLD, arrival * 0.26), [-12,-13, 12,-13, 20,11, -20,11])
	_poly(GOLD, [-14,-13, -9,-26, 9,-26, 14,-13])
	_box(-2, -12, 4, 10, LIGHT)
	for s in [-1, 1]:
		_box(21*s - 5, -6, 10, 25, GOLD)
		_disc(21*s, -6, 5, GOLD)
		_box(14*s - 6, 10, 12, 9, LIGHT)
		_box(16*s - 4, 21, 8, 5, GOLD)
	_box(-14, 0, 28, 5, LIGHT)
	_box(-2, 5, 4, 19, GOLD)
	_box(-8, 23, 16, 4, LIGHT)
	if answer == "keep_moving":
		_banknote(17 * act, -4)
	else:
		_box(-6, -7, 12, 7, LIGHT)
		_ring(7, -4, 2, LIGHT, 1.5)
		for i in 2:
			var x := i * 4 - 2
			_line(x,-8, x + 2 * swing,-12 - swing * 4, LIGHT, 1.4)


func _chips() -> void:
	_pose(Vector2(0, 14 * (1 - arrival) + (16 * act if answer == "pocket" else 0)))
	for i in 4:
		var y := 2 + i * 6
		_box(-25, y, 32, 5, GOLD)
		for x in [-21,-10,1]:
			_box(x, y, 5, 5, LIGHT)
	var flip := maxf(0.05, absf(cos(TAU * (arrival + act))))
	_pose(Vector2(9, -4) * (1 - flip) - Vector2(0, swing * 13), 0, Vector2.ONE * flip if answer == "pocket" else Vector2(flip, 1))
	_disc(9, -4, 23, dye)
	_disc(9, -4, 21, LIGHT)
	_disc(9, -4, 16, dye)
	for i in 8:
		var dir := Vector2.from_angle(TAU * i / 8)
		draw_line(Vector2(9,-4) + dir * 15, Vector2(9,-4) + dir * 22, dye, 5, true)
	_ring(9, -4, 13, GOLD, 1.5)
	_poly(GOLD, [9,-14, 16,-4, 9,6, 2,-4])


func _house_key() -> void:
	_pose(Vector2.ZERO, -0.68 + 0.8 * (1.0 - arrival) + 0.6 * act)
	_box(-14, -4, 45, 8, GOLD)
	_box(17, 1, 6, 10, GOLD)
	_box(26, 1, 5, 13, LIGHT)
	_line(-7, -2, 29, -2, LIGHT)
	_disc(-17, 0, 16, GOLD)
	_ring(-17, 0, 13, LIGHT, 2)
	_disc(-20, 0, 6, dye)
	_disc(-12, 0, 3, dye)


func _deed() -> void:
	_box(-21, -7, 42, 30, LIGHT)
	_box(12, -23, 6, 16, GOLD)
	_box(-15, 1, 10, 11, dye)
	_line(-10, 1, -10, 12, LIGHT)
	_line(-15, 6, -5, 6, LIGHT)
	_box(3, 1, 12, 22, dye)
	_disc(6, 12, 1.5, GOLD)
	_pose(Vector2(0, -8 * (1.0 - arrival) - 3 * swing))
	_poly(GOLD, [-30,-5, 0,-29, 30,-5, 24,-1, 0,-20, -24,-1])


func _luggage() -> void:
	_pose(Vector2(0, -10 * swing), 0.12 * swing)
	draw_rect(Rect2(-10, -23, 20, 14), LIGHT, false, 4)
	_box(-29, -15, 58, 36, GOLD)
	_box(-26, -12, 52, 30, dye)
	_box(-26, -3, 52, 2, GOLD)
	for x in [-18, 12]:
		_box(x, -15, 6, 36, LIGHT)
		_box(x - 2, -6, 10, 8, BRASS)
		_box(x, -4, 6, 4, LIGHT)
	_disc(0, 7, 3, GOLD)


func _book() -> void:
	_pose(Vector2(0, -5 * swing), -0.14)
	_box(-23, -26, 39, 52, GOLD)
	_box(-16, -23, 29, 43, dye)
	_box(-20, 20, 36, 4, LIGHT)
	for y in [-15, -9, -3]:
		_line(-11, y, 8, y, LIGHT, 1.5)
	_pose(Vector2(16, 12 - 29 * (1.0 - arrival)))
	_disc(0, 0, 15, dye)
	_disc(0, 0, 13, GOLD)
	_ring(0, 0, 10, LIGHT, 1.5)
	_poly(dye, [0,-7, 5,0, 0,7, -5,0])


func _moon() -> void:
	_pose(Vector2(0, 8 * (1.0 - arrival)))
	_disc(-5, -2, 23, LIGHT)
	_disc(4, -10, 21, dye)
	for point in [Vector2(3, -7), Vector2(20, 6), Vector2(15, -21)]:
		_pose(point, 0, Vector2.ONE * (0.4 + arrival * 0.55 + swing * 0.32))
		_poly(GOLD, [0,-8, 2,-2, 7,0, 2,2, 0,8, -2,2, -7,0, -2,-2])


func _price_tag() -> void:
	_pose(Vector2.ZERO, -0.64 + 0.52 * swing)
	_ring(-25, 0, 10, LIGHT, 2)
	_poly(GOLD, [-25,0, -11,-18, 28,-18, 28,18, -11,18])
	_disc(-16, 0, 4, dye)
	_line(-6, -14, -6, 14, dye, 1)
	_disc(10, 0, 12, dye)
	_poly(LIGHT, [10,-9, 16,0, 10,9, 4,0])


func _cup() -> void:
	_ring(-19, -11, 11, GOLD, 4)
	_ring(19, -11, 11, GOLD, 4)
	_box(-4, 0, 8, 23, LIGHT)
	_poly(GOLD, [-20,-24, 20,-24, 15,-1, 6,9, -6,9, -15,-1])
	_box(-22, -26, 44, 5, LIGHT)
	_box(-15, 21, 30, 5, GOLD)
	_pose(Vector2(0, -8), PI * arrival)
	_poly(dye, [0,-10, 7,0, 0,10, -7,0])


func _exchange() -> void:
	for i in 5:
		var angle := i * TAU / 5 - PI / 2 + (1.0 - arrival) * 0.74
		_pose(Vector2.from_angle(angle) * (25 - act * 16), angle + PI / 2)
		_box(-7, -9, 14, 18, LIGHT)
		_box(-5, -7, 10, 14, dye)
		_disc(0, 0, 3, GOLD)
	_pose(Vector2.ZERO, 0, Vector2.ONE * (1.0 + swing * 0.32))
	_poly(GOLD, [0,-12, 9,0, 0,12, -9,0])


func _parcel() -> void:
	_box(-24, -6, 48, 31, GOLD)
	_box(-5, -6, 10, 31, LIGHT)
	_pose(Vector2(0, -7 * swing), -0.12 * swing)
	for x in [-10, 10]:
		_ring(x, -20, 8, LIGHT, 4)
	_box(-28, -17, 56, 9, GOLD)
	_box(-5, -17, 10, 9, LIGHT)


func _dials() -> void:
	for i in 3:
		var y := i * 16 - 16
		_line(-26, y, 26, y, LIGHT, 3)
		var x := lerpf(-16, 16, arrival) * (-1 if i == 1 else 1)
		_disc(x, y, 8, dye)
		_disc(x, y, 6, GOLD)
		_disc(x - 1, y - 1, 3, LIGHT)
