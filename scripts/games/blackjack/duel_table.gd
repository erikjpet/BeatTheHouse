extends "res://scripts/games/salon_cards.gd"

# Rourke's table has its own lacquer, keyhole inlay and two private racks.
# The cards, sight line and control coordinates stay on the seated board.
const WINE := Color("#51172b")
const WALNUT := Color("#52221c")
const COPPER := Color("#ce8755")
const ETCH := Color("#eeac6778")
const VELVET := Color("#251320")
const YOU := Rect2(172, 7, 141, 46)
const HOUSE := Rect2(321, 7, 155, 46)
const NOTICE := Rect2(188, 316, 524, 24)


static func furniture(s) -> void:
	var band: Rect2 = s.surface_table_band(0, 430)
	var rail := rail_path(band, 147, 31, 36)
	var far_y := rail[0].y
	for layer in [[42, INK], [38, BRASS], [34, WALNUT], [30, Color("#8f4531")], [26, WALNUT]]:
		s.draw_polyline(rail, layer[1], layer[0])
	# Shade the felt in strips to keep the pool of light under his hands
	# in the same place as the room opens out on either side.
	var prev := rail[0]
	var dark := Color("#351122")
	var edge := Color("#1e0e1c")
	for point in rail:
		var depth := clampf(absf(point.x - 480) / 560, 0, 1)
		var top := Color("#84283e").lerp(Color("#351122"), depth)
		var bottom := Color("#5b162c").lerp(Color("#1e0e1c"), depth)
		if point != prev:
			s.draw_polygon([prev, point, Vector2(point.x, 318), Vector2(prev.x, 318)], [dark, top, bottom, edge])
		prev = point
		dark = top
		edge = bottom
	s.draw_polyline(rail, Color("#220f1a"), 10)
	s.draw_polyline(rail, COPPER, 4)
	s.draw_polyline(rail, GOLD, 1.5)
	var pins := Transform2D(0.0, Vector2(0, -11)) * rail
	var faces: Array[PackedVector2Array] = []
	for p in pins:
		diamond(s, p, Vector2(5, 4), INK)
		faces.append(diamond(s, p, Vector2(3, 2.5), BRASS.lerp(IVORY, 0.28)))
	s.live(_glints.bind(s, pins, faces))
	rail = Transform2D(0.0, Vector2(0, 12)) * rail
	s.draw_polyline(rail, ETCH, 1)
	var trim := rail_path(band, 306, -9, 36)
	s.draw_polyline(trim, ETCH, 1)
	for i in trim.size():
		trim[i].y += 5
	s.draw_polyline(trim, Color(ETCH, 0.25), 2)
	rail_ends(s, far_y, 313, WALNUT)
	for side in [-1, 1]:
		_fan(s, Vector2(450 + side * 332, 252))
	_seal(s, Vector2(450, 225))
	_wood(s, band, 0, 59)
	_wood(s, band, 313, 117)
	wash(s, s.surface_table_band(316, 24), Color("#371725"), INK)
	s.draw_rect(s.surface_table_band(340, 2), BRASS)


static func _glints(s, pins: PackedVector2Array, faces: Array[PackedVector2Array]) -> void:
	var clock: float = s.surface_flicker()
	for i in pins.size():
		var glint := pow(maxf(0, cos(pins[i].x * 0.015 - clock * 0.7)), 12)
		if glint > 0.001:
			s.draw_polygon(faces[i], [BRASS.lerp(IVORY, 0.28 + 0.72 * glint)])


static func _wood(s, band: Rect2, y: float, height: float) -> void:
	var wood := Rect2(band.position.x, y, band.size.x, height)
	wash(s, wood, Color("#703022"), Color("#2b1019"))
	for offset in [0, 2, height - 3, height - 1]:
		s.draw_rect(Rect2(wood.position.x, y + offset, wood.size.x, 1), INK if offset in [0, height - 1] else BRASS)


static func _fan(s, center: Vector2) -> void:
	for i in range(3):
		var line := PackedVector2Array()
		var radius := 74 + i * 9
		for j in range(33):
			var a := j * PI / 16.0
			line.append(center + Vector2(radius * cos(a), (34 + i * 4) * sin(a)))
		s.draw_polyline(line, ETCH if i != 1 else Color(ETCH, 0.22), 1)
	for sign_x in [-1, 1]:
		diamond(s, center + Vector2(83 * sign_x, 0), Vector2(9, 6), ETCH)
	for j in range(5):
		var x := center.x + (j - 2) * 13
		var tip := Vector2(x, center.y - 45 + absi(j - 2) * 3)
		diamond(s, tip, Vector2(3, 5), ETCH)


static func _seal(s, center: Vector2) -> void:
	for side in [-1, 1]:
		for i in range(3):
			var start := center + Vector2(side * (29 - 5 * i), i * 5 - 6)
			var end := start + Vector2(side * (95 - 16 * i), 0)
			s.draw_polyline([start + Vector2(-side * 9, 7), start, end, end + Vector2(side * 5, -5)], ETCH, 1.5)
		diamond(s, center + Vector2(135 * side, -11), Vector2(4, 6), ETCH)
	diamond(s, center, Vector2(24, 18), ETCH)
	diamond(s, center, Vector2(21, 16), WINE)
	s.draw_circle(center - Vector2(0, 3), 5, ETCH)
	s.draw_polygon([center - Vector2(1.5, 1), center + Vector2(1.5, -1),
		center + Vector2(4, 8), center + Vector2(-4, 8)], [ETCH])


static func chair(s) -> void:
	for i in range(3):
		var box := Rect2(405 + i * 9, 76 - 6 * i, 90 - 18 * i, 76 + 6 * i)
		s.draw_rect(box.grow(3), INK)
		s.draw_rect(box.grow(1), BRASS)
		wash(s, box, Color("#964234"), Color("#35131d"))
	wash(s, Rect2(413, 79, 74, 71), Color("#672632"), VELVET)
	for side in [-1, 1]:
		var x: int = 450 + side * 38
		for i in range(6):
			s.draw_circle(Vector2(x, 85 + i * 11), 1.5, GOLD)
		diamond(s, Vector2(x, 75), Vector2(5, 7), COPPER)
		diamond(s, Vector2(x, 74), Vector2(3, 5), IVORY)
		for y in [91, 111, 131]:
			var stud := Vector2(x - side * 11, y)
			diamond(s, stud, Vector2(8, 10), WINE)
			s.draw_circle(stud, 1.4, BRASS)


static func shoe(s, at: Vector2, remaining: int) -> void:
	var box := Rect2(at, Vector2(78, 46))
	s.draw_rect(Rect2(at + Vector2(4, 6), box.size), SHADOW)
	wash(s, box, WALNUT, INK)
	rim(s, box, COPPER)
	s.draw_rect(box.grow(-4), INK)
	for i in range(6):
		s.draw_rect(Rect2(at + Vector2(7 + 3 * i, 10 - i), Vector2(49, 26)), IVORY if i % 2 == 0 else BRASS)
	back(s, Rect2(at + Vector2(23, 4), Vector2(47, 25)))
	wash(s, Rect2(at + Vector2(1, 29), Vector2(76, 16)), Color("#5d2b22"), VELVET)
	s.draw_rect(Rect2(at + Vector2(1, 29), Vector2(76, 1)), BRASS)
	s.surface_label_centered("SHOE  %d" % remaining, Rect2(at + Vector2(0, 29), Vector2(78, 16)), 11, IVORY)


static func _pile(s, base: Vector2, height: int, paint: Color) -> void:
	if height <= 0:
		return
	s.draw_circle(base + Vector2(2, 3), 12, SHADOW)
	for i in height:
		var p := base + Vector2(-11, -3 * i)
		s.draw_rect(Rect2(p, Vector2(22, 4)), paint.darkened(0.6))
		s.draw_rect(Rect2(p, Vector2(22, 2)), paint.darkened(0.2))
		for dx in [2, 10, 18]:
			s.draw_rect(Rect2(p + Vector2(dx, 0), Vector2(3, 2)), IVORY)
	var top := base - Vector2(0, 3 * (height - 1))
	var edge := PackedVector2Array()
	for i in range(17):
		var angle := i * PI / 8.0
		edge.append(top + Vector2(11 * cos(angle), 5 * sin(angle)))
	s.draw_polygon(edge, [paint])
	s.draw_polyline(edge, IVORY, 1.2)
	diamond(s, top, Vector2(5, 3), paint.darkened(0.65))


static func rack(s, amount: int, player: bool) -> void:
	var at := Vector2(118 if player else 782, 255)
	var paint := MINT if player else ROSE
	var tray := Rect2(at - Vector2(49, 9), Vector2(98, 27))
	s.draw_rect(Rect2(tray.position + Vector2(2, 4), tray.size), SHADOW)
	wash(s, tray, INK, WALNUT)
	rim(s, tray, BRASS)
	# Ten chips per visible layer. The exact stack stays in the header.
	var layers := ceili(amount / 10.0)
	for i in range(3):
		var p := at + Vector2((i - 1) * 29, 3)
		s.draw_rect(Rect2(p - Vector2(13, 10), Vector2(26, 16)), INK)
		_pile(s, p, clampi(ceili((layers - (i + 2) % 3) / 3.0), 0, 9), paint)
	s.draw_rect(Rect2(at + Vector2(-49, 9), Vector2(98, 2)), COPPER)
	var label := Rect2(at + Vector2(-45, 12), Vector2(90, 15))
	s.draw_rect(label, INK)
	s.surface_label_centered("YOUR STACK" if player else "ROURKE", label, 10, paint)


static func header(s, state: Dictionary, revealing: bool, terms_action: String) -> void:
	wash(s, Rect2(12, 5, 874, 50), Color("#321827"), INK)
	rim(s, Rect2(12, 5, 874, 50), BRASS)
	s.surface_label_centered("ROURKE'S TABLE", Rect2(17, 9, 149, 22), 15, GOLD)
	var hand := int(state.boss_hand_number)
	var limit := int(state.boss_hand_limit)
	s.surface_label_centered("HAND %d / %d" % [hand, limit], Rect2(21, 31, 76, 18), 11, IVORY)
	for i in limit:
		var p := Vector2(104 + i * 12, 40)
		diamond(s, p, Vector2(5, 6), GOLD if i < hand else BRASS)
		if i + 1 >= hand:
			diamond(s, p, Vector2(3, 4), IVORY if i + 1 == hand else INK)
	stack(s, YOU, "YOU", int(state.boss_player_stack), 0, MINT, terms_action, state.boss_table_detail == "terms")
	stack(s, HOUSE, "ROURKE", int(state.boss_rourke_stack), 1, ROSE, terms_action, state.boss_table_detail == "terms")
	var stake := int(state.boss_at_stake)
	var bet := "IN PLAY  %d CHIPS" % stake if stake > 0 else "FIXED BET  %d CHIPS" % int(state.boss_ante)
	s.surface_label_centered(bet, Rect2(486, 9, 155, 22), 14, GOLD)
	s.surface_label_centered("MARGIN  %+d" % int(state.boss_margin), Rect2(648, 9, 112, 22), 13, IVORY)
	var payouts: Dictionary = state.boss_bet_payouts
	var line := "Win +%d    ·    Lose −%d    ·    Tie 0" % [payouts.win, payouts.loss]
	s.surface_label_centered("Rourke reveals his hand." if revealing else line, Rect2(488, 31, 270, 18), 12, IVORY)
	s.draw_rect(Rect2(765, 11, 1, 38), BRASS)


static func stack(s, box: Rect2, title: String, chips: int, index: int, paint: Color, action: String, opened: bool) -> void:
	var hot: bool = s.surface_has_button_focus(action, index) or s.surface_region_hovered(action, index)
	wash(s, box, INK.lerp(paint, 0.34 if hot else 0.2), INK)
	s.draw_rect(box, paint if hot else paint.darkened(0.54), false, 1)
	var at := box.position
	_pile(s, at + Vector2(19, 31), 5, paint)
	s.surface_label_centered("%s  %d" % [title, chips], Rect2(at + Vector2(34, 1), box.size - Vector2(38, 20)), 16, paint)
	s.surface_label_centered("Close terms" if opened else "Table terms", Rect2(at + Vector2(34, 25), box.size - Vector2(38, 27)), 11, IVORY)
	s.surface_add_focusable_hit(box, action, index)


static func voice(s, line: String) -> void:
	if line.is_empty():
		return
	var box := Rect2(184, 68, 212, 59)
	s.draw_rect(Rect2(187, 72, 212, 59), SHADOW)
	wash(s, box, Color("#331a28"), INK)
	rim(s, box, COPPER)
	s.draw_polygon([Vector2(396, 83), Vector2(414, 91), Vector2(396, 99)], [COPPER])
	s.draw_polygon([Vector2(394, 84), Vector2(411, 91), Vector2(394, 98)], [VELVET])
	s.surface_label_centered("R O U R K E", Rect2(195, 70, 190, 16), 10, GOLD)
	for x in [200, 336]:
		s.draw_rect(Rect2(x, 78, 44, 1), BRASS)
	var split := line.rfind(" ", line.length() >> 1)
	if line.length() <= 29 or split <= 0:
		s.surface_label_centered(line, Rect2(190, 85, 200, 35), 13, IVORY)
	else:
		s.surface_label_centered(line.left(split), Rect2(190, 86, 200, 17), 13, IVORY)
		s.surface_label_centered(line.substr(split + 1), Rect2(190, 103, 200, 17), 13, IVORY)


static func tell(s, caption: String, origin: Vector2, shoe_tell: bool) -> void:
	# Leave the count lane between the hands clear. Both cues have a
	# permanent pointer to the object even when the animation is at rest.
	var box := Rect2(575, 187, 274, 26)
	var elbow := Vector2(555, 200) if shoe_tell else Vector2(477, 210)
	s.draw_polyline([origin, elbow, Vector2(560, elbow.y), Vector2(575, 200)], GOLD, 1.5)
	diamond(s, origin, Vector2(4, 4), IVORY)
	wash(s, box, Color("#3e1d25"), INK)
	rim(s, box, GOLD)
	s.surface_label_centered(caption, box.grow(-3), 13, IVORY)


static func hand_score(s, title: String, value: String, ink: Color) -> void:
	var box := Rect2(480, 248, 145, 50)
	wash(s, box, Color("#351728"), INK)
	rim(s, box, BRASS)
	s.surface_label_centered(title, Rect2(484, 250, 137, 17), 11, IVORY)
	s.surface_label_centered(value, Rect2(484, 267, 137, 27), 18, ink)


static func finish(s, ending: String, margin: int) -> void:
	var plaque := Rect2(232, 352, 436, 64)
	wash(s, plaque, WINE, INK)
	rim(s, plaque, GOLD)
	s.draw_rect(plaque.grow(-4), BRASS, false, 1)
	for x in [265, 635]:
		diamond(s, Vector2(x, 384), Vector2(13, 20), COPPER)
		diamond(s, Vector2(x, 384), Vector2(10, 16), INK)
		diamond(s, Vector2(x, 384), Vector2(5, 10), GOLD)
	s.surface_label_centered(ending.capitalize().to_upper(), Rect2(285, 360, 330, 26), 20, IVORY)
	s.surface_label_centered("FINAL MARGIN  %+d" % margin, Rect2(285, 387, 330, 19), 12, GOLD)


static func action(s, box: Rect2, label: String, name: String, color: Color, enabled: bool = true, index: int = 0) -> void:
	var hot: bool = s.surface_has_button_focus(name, index) or s.surface_region_hovered(name, index)
	key(s, box, label, color, enabled, false, hot)
	if enabled:
		s.surface_add_focusable_hit(box, name, index)
