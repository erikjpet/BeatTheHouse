extends "res://scripts/games/salon_trim.gd"

const TableVisuals := preload("res://scripts/games/table_game_visuals.gd")


static func walls(s, console_y: float) -> void:
	# The salon's transparent wash lets the room outside the duel show through.
	var size: Vector2 = s.surface_board_size()
	wash(s, Rect2(Vector2.ZERO, size), Color("#180f1e"), Color("#482127"))
	for side: int in [-1, 1]:
		for i in range(4):
			var x := 450.0 + side * (344 + i * 30)
			s.draw_rect(Rect2(x - 10, 85, 20, 244), Color("#281420"))
			s.draw_rect(Rect2(x - 12, 85, 2, 244), Color("#633332"))
	s.draw_rect(Rect2(0, 75, size.x, 2), BRASS)
	s.draw_rect(Rect2(0, console_y, size.x, size.y - console_y), INK)
	s.draw_rect(Rect2(0, console_y, size.x, 2), BRASS)


static func monitors(s, crowd: String, clock: float) -> void:
	var glow := MINT
	if crowd == "hostile":
		glow = Color("#ff5361")
	elif crowd == "celebrating":
		glow = GOLD.lerp(IVORY, 0.42 + 0.36 * sin(clock * 5.5))
	var console := Rect2(14, 84, 162, 49)
	s.draw_rect(console.grow(3), SHADOW)
	wash(s, console, Color("#513237"), INK)
	rim(s, console, BRASS)
	for i in range(3):
		var p := Vector2(20 + i * 52, 89)
		var screen := Rect2(p, Vector2(46, 33))
		s.draw_rect(screen.grow(2), INK)
		wash(s, screen, glow.darkened(0.73), glow.darkened(0.28))
		s.draw_rect(Rect2(p + Vector2(37, 37), Vector2(6, 2)), glow)
		if crowd == "empty":
			for j in range(14):
				var noise := int(clock * 13) + j * 17 + i * 5
				s.draw_rect(Rect2(p + Vector2((noise * 7) % 32, 2 * j + 3), Vector2(5 + noise % 9, 1)), Color(IVORY, 0.46))
		else:
			# Rows of cabinets and heads are visible only inside the video feed.
			for j in range(3):
				var cabinet := Rect2(p + Vector2(3 + j * 14, 5), Vector2(11, 18))
				s.draw_rect(cabinet, INK)
				s.draw_rect(Rect2(cabinet.position + Vector2(2, 2), Vector2(7, 6)), glow)
			var count := 2 if crowd == "thinning" else 5
			for j in range(count):
				var phase := clock * 1.3 + i * 2.1 + j
				var x := 5 + j * 9 if count == 5 else 13 + j * 19
				var head := p + Vector2(x + sin(phase), 20 + (j + i) % 3 * 2 + sin(phase * 2))
				s.draw_rect(Rect2(head - Vector2(2, 3), Vector2(5, 6)), INK)
				s.draw_rect(Rect2(head.x - 4, head.y + 3, 8, screen.end.y - head.y - 3), INK)
		for j in range(5):
			var scan := fposmod(clock * 9 + j * 6.6 + i * 3, 32)
			s.draw_rect(Rect2(p + Vector2(0, scan), Vector2(46, 1)), Color(glow, 0.30))


static func doorway(s, security: String, clock: float, turn: float, ending: String, progress: float) -> void:
	var open := smoothstep(0.15, 0.72, progress) if ending == "shown_the_door" else 0.0
	var aside := smoothstep(0.10, 0.65, progress) if ending == "walk_out_clean" else 0.0
	var frame := Rect2(783, 84, 54, 78)
	s.draw_rect(frame.grow(5), INK)
	rim(s, frame.grow(3), BRASS)
	wash(s, frame, Color("#713533"), GOLD)
	var leaf := Rect2(783 + 39 * open, 84, 54 - 39 * open, 78)
	wash(s, leaf, Color("#6a3227"), Color("#261523"))
	s.draw_rect(leaf.grow(-4), BRASS, false, 1)
	diamond(s, leaf.get_center(), Vector2(leaf.size.x * 0.18, 13), BRASS)
	var handle := leaf.position + Vector2(8, 55)
	s.draw_circle(handle, 3, GOLD)
	var close := security == "high"
	for i in range(1 if security == "low" else 2):
		var side := -1 if i == 0 else 1
		var idle := clock * 0.68 + 2.3 * i
		var foot := Vector2(810 + side * (41 + 11 * aside), 167 if close else 157)
		var guard := {
			"role": "bouncer", "pose": "arms_folded", "jacket": Color("#243146"),
			"accent": GOLD, "skin": Color("#b97a52") if i == 0 else Color("#855748"),
			"gesture_amount": 1.0 - turn, "body_bob": sin(idle * 2) * 1.2,
			"eye_offset": -2.5 * turn, "head_x": -4.0 * turn, "blink": fposmod(idle, 3.1) > 3.0,
		}
		if i == 0 and ending == "shown_the_door":
			guard["pose"] = "watching"
			guard["gesture_side"] = 1
			guard["gesture_target"] = handle
			guard["gesture_amount"] = smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.30, 0.56, progress))
		TableVisuals._draw_table_character(s, guard, foot, 0.75 if close else 0.64, idle)


static func lamp(s, clock: float, dip: float, lit: bool) -> void:
	var p := Vector2(613 + 3.0 * sin(clock * 0.86), 118 + 12 * dip)
	s.draw_line(Vector2(613, 76), p, BRASS, 2)
	s.draw_rect(Rect2(p - Vector2(6, 18), Vector2(12, 9)), BRASS)
	if lit:
		s.draw_polygon([p + Vector2(-25, 0), p + Vector2(25, 0), p + Vector2(77, 130), p + Vector2(-77, 130)],
			[Color(IVORY, 0.25), Color(IVORY, 0.25), Color(IVORY, 0), Color(IVORY, 0)])
	var glass := Color("#16956f") if lit else Color("#0b342d")
	s.draw_polygon([p + Vector2(-14, -13), p + Vector2(14, -13), p + Vector2(29, 0), p + Vector2(-29, 0)],
		[glass, glass.darkened(0.2), glass, glass.lightened(0.2)])
	s.draw_rect(Rect2(p - Vector2(30, 1), Vector2(60, 4)), BRASS)
	if lit:
		s.draw_rect(Rect2(p + Vector2(-26, 1), Vector2(52, 3)), IVORY)


static func ashtray(s, clock: float) -> void:
	var tray := Rect2(345, 174, 29, 9)
	s.draw_rect(tray.grow(2), SHADOW)
	wash(s, tray, GOLD, BRASS)
	s.draw_rect(tray.grow(-2), INK)
	s.draw_line(Vector2(349, 171), Vector2(365, 178), Color("#9b6041"), 5)
	s.draw_circle(Vector2(349, 171), 2.5, ROSE)
	var smoke := PackedVector2Array()
	for i in range(12):
		var curl := sin(i * 0.73 - clock * 1.8) * i * 0.42
		smoke.append(Vector2(349 + curl + i * 0.8, 169 - i * 2.4))
	s.draw_polyline(smoke, Color(IVORY, 0.42), 1.5, true)
