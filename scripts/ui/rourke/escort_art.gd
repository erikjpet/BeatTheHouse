extends RefCounted
## Four shots in the same 720 × 200 aperture. The host owns the clock, framing
## and input. Nothing here advances the encounter or reads the run.

const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Wardrobe := preload("res://scripts/ui/character_wardrobe.gd")
const SUIT := Color("#171d2c")
const HAIR := Color("#1b1717")
const SKIN := Color("#8b5c49")
const SILK := Color("#ff466d")
const INK := Color("#09091a")
const STEEL := Color("#8799bf")
const GUARD := Color("#303956")
const BLUSH := Color("#c58b62")
const ICE := Color("#4adedc")
const WINE := Color("#571c35")
static var pocket_art: Dictionary = {}


static func draw(s: Control, phase: String, clock: float, progress: float, outcome: String, beat: int, item: String, method: String = "") -> void:
	var away := 1.0 - smoothstep(0.09, 0.29, absf(progress - 0.5))
	var result := 0.0
	if not outcome.is_empty():
		away = 1.0 if outcome == "hit" else 0.0
		result = smoothstep(0.0, 0.82, progress)
	match phase:
		"call":
			_call(s, clock)
		"walk":
			_walk(s, clock, away, result, item, method)
		"search":
			_search(s, clock, away, result, item)
		"ledger":
			_ledger(s, clock, away, result, beat)
	for side: int in [-1, 1]:
		var x := 360 + 360 * side
		s.draw_polygon([Vector2(x, 0), Vector2(x - side * 84, 0), Vector2(x - side * 84, 200), Vector2(x, 200)],
			[Room.SHADOW, Color(INK, 0), Color(INK, 0), Room.SHADOW])


static func _box(s: Control, p: Vector2, x: int, y: int, w: int, h: int, color: Color) -> void:
	s.draw_rect(Rect2(p + Vector2(x, y), Vector2(w, h)), color)


static func _glint(s: Control, p: Vector2, size: int, color: Color) -> void:
	_box(s, p, -size, -1, size * 2, 2, color)
	_box(s, p, -1, -size, 2, size * 2, color)


static func _item(s: Control, id: String, center: Vector2, width: float) -> void:
	if id.is_empty():
		return
	if not pocket_art.has(id):
		var path := "res://assets/art/items/%s.png" % id
		pocket_art[id] = load(path) if ResourceLoader.exists(path) else null
	var texture := pocket_art[id] as Texture2D
	if texture:
		var box := Rect2(center.round() - Vector2.ONE * width * 0.5, Vector2.ONE * width)
		s.draw_texture_rect(texture, Rect2(box.position + Vector2(2, 3), box.size), false, Room.SHADOW)
		s.draw_texture_rect(texture, box, false)
	else:
		_box(s, center, -11, -10, 22, 21, Room.WALNUT)
		_box(s, center, -11, -4, 22, 3, Room.BRASS)
		Room.diamond(s, center, Vector2(4, 5), Room.GOLD)


# Use the same face, scale ratios, collar and suit as the blackjack dealer.
# The sleeves are posed separately for the invitation and desk props.
static func _rourke(s: Control, clock: float, glance: float) -> void:
	Cast._draw_table_character(s, {
		"identity": "rourke_pit_boss", "skin": SKIN, "hair": HAIR, "jacket": SUIT, "accent": SILK,
		"cue_stance": true, "sway_amount": 0.0, "show_shadow": false, "head_x": glance,
		"eye_offset": glance * 1.5, "blink": fposmod(clock + 0.67, 3.6) < 0.12,
	}, Vector2(360, 200), 2.4, clock)


static func _hand(s: Control, p: Vector2) -> void:
	_box(s, p, -11, -9, 22, 21, INK)
	_box(s, p, -9, -8, 18, 18, SKIN)
	_box(s, p, -9, -8, 17, 3, BLUSH)
	_box(s, p, 2, -4, 5, 9, Room.GOLD)
	_box(s, p, 3, -2, 4, 4, SILK)


static func _call(s: Control, clock: float) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), Color("#1c123c"), Color("#86315e"))
	Room._pool(s, Vector2(360, 96), Vector2(176, 96), Color(Room.AMBER, 0.66))
	for side: int in [-1, 1]:
		var tint := ICE if side == -1 else SILK
		for i in range(5):
			var x := 360 + side * (91 + 25 * i + 7 * i * i)
			var box := Rect2(x - 17 - 8 * i, 72 - 14 * i, 34 + i * 16, 76 + i * 26)
			var neon := tint.lerp(Room.GOLD, 0.25 * absf(sin(clock * 2.4 + i)))
			Room.wash(s, box, Color("#492951"), INK)
			s.draw_rect(box, INK, false, 4)
			var reels := Rect2(box.position + Vector2(5, 9), Vector2(box.size.x - 10, box.size.y * 0.40))
			s.draw_rect(reels, neon.darkened(0.7))
			s.draw_rect(reels, neon, false, 2)
			for j in range(3):
				var light := reels.position + Vector2((j + 0.5) * reels.size.x / 3.0, reels.size.y * 0.5)
				Room.diamond(s, light, Vector2(3 + i, 6 + i), Room.GOLD if j == 1 else neon)
			s.draw_rect(Rect2(box.position.x, reels.end.y + 10, box.size.x, 4), neon)
		for j in range(14):
			var bulb := Vector2(360 + side * (82 + 15 * j), 52 - 4 * j)
			s.draw_rect(Rect2(bulb, Vector2(6, 4)), Room.IVORY if j % 2 == 0 else Room.AMBER)
		for j in range(3):
			var head := Vector2(360 + side * (165 + j * 78), 149 - 18 * j)
			_box(s, head, -19, -21, 38, 42, INK)
			_box(s, head, -19, -21, 34, 3, tint)
			_box(s, head, -35, 19, 70, 181 - int(head.y), INK)
	_box(s, Vector2(360, 200), -48, -16, 96, 16, INK)
	_rourke(s, clock, 0.0)
	var rest := Vector2(299, 168)
	Wardrobe.draw_sleeve(s, Vector2(311, 89), rest, -1, 2.4, SUIT, Room.IVORY)
	_hand(s, rest)
	# A small curl of the index finger, with a long hold between invitations.
	var t := fposmod(clock, 3.8)
	var pull := smoothstep(0.3, 0.68, t) - smoothstep(1.02, 1.65, t)
	var palm := Vector2(442 - 6 * pull, 109 + 4 * pull).round()
	var elbow := Vector2(433, 153)
	for edge in [true, false]:
		var width := 28 if edge else 20
		var cloth := INK if edge else SUIT.lightened(0.09)
		s.draw_line(Vector2(407, 89), elbow, cloth, width)
		s.draw_circle(elbow, width * 0.5, cloth)
		s.draw_line(elbow, palm + Vector2(0, 12), cloth, width)
	_box(s, palm, -9, 8, 18, 8, Room.IVORY)
	var curl := roundi(7 * pull)
	_box(s, palm, -8, -22 + curl, 7, 18 - curl, SKIN)
	_box(s, palm, -8, -23 + curl, 7 + curl, 5, BLUSH)
	_box(s, palm, -14, -4, 7, 11, BLUSH)
	_hand(s, palm)


static func _hall(s: Control) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), INK, Color("#562139"))
	for x in range(0, 720, 120):
		s.draw_rect(Rect2(x + 6, 22, 108, 111), Room.CARVING, false, 3)
		s.draw_rect(Rect2(x + 12, 29, 96, 98), Room.WALNUT, false, 1)
		if x > 0:
			Room._fluted_post(s, x)
	for x in [66, 300, 420]:
		Room._sconce(s, x, 62)
	Room.wash(s, Rect2(0, 136, 720, 64), Color("#611b36"), INK)
	s.draw_rect(Rect2(0, 134, 720, 2), Room.BRASS)
	Room._pool(s, Vector2(609, 96), Vector2(108, 96), Color(Room.AMBER, 0.54))
	var door := Rect2(565, 12, 88, 128)
	s.draw_rect(door.grow(6), Room.CARVING)
	Room.wash(s, door, Room.COPPER, Room.CARVING)
	Room.rim(s, door, Room.GOLD)
	s.draw_rect(door.grow(-7), Room.BRASS, false, 2)
	Room.diamond(s, door.get_center(), Vector2(25, 39), Room.GOLD)
	Room.diamond(s, door.get_center(), Vector2(21, 34), Room.CARVING)
	Room.diamond(s, door.get_center(), Vector2(10, 21), Room.BRASS)
	s.draw_rect(Rect2(578, 80, 6, 19), Room.GOLD)
	s.draw_rect(Rect2(564, 141, 90, 3), Room.IVORY)
	s.draw_polygon([Vector2(565, 144), Vector2(653, 144), Vector2(710, 200), Vector2(445, 200)],
		[Color(Room.AMBER, 0.55), Color(Room.AMBER, 0.55), Color(Room.AMBER, 0), Color(Room.AMBER, 0)])


static func _beam(s: Control, origin: Vector2, end: Vector2, tint: Color) -> void:
	var edge := Vector2(47, 0)
	s.draw_polygon([origin - Vector2(4, 0), origin + Vector2(4, 0), end + edge, end - edge],
		[Color(tint, 0.65), Color(tint, 0.65), Color(tint, 0.10), Color(tint, 0.10)])
	s.draw_line(end - edge, end + edge, tint, 2)
	Room._pool(s, end, Vector2(74, 18), Color(tint, 0.53))


static func _walk(s: Control, clock: float, away: float, result: float, item: String, method: String) -> void:
	_hall(s)
	var tint := SILK.lerp(ICE, away)
	for x in range(40, 720, 80):
		Room.diamond(s, Vector2(x, 163), Vector2(22, 5), Color("#812f43"))
		Room.diamond(s, Vector2(x, 163), Vector2(14, 3), Color("#521629"))
	for side: int in [-1, 1]:
		var lens := Vector2(334 + side * 171, 30)
		var sweep := sin(clock * 1.45 + side) * (1.0 - away)
		var focus := lerpf(311 + side * 34, 339 + side * 259, away) + 21 * sweep
		_beam(s, lens, Vector2(focus, 180), tint)
		_box(s, lens, -6, -30, 12, 14, STEEL)
		_box(s, lens, -24, -20, 48, 16, GUARD)
		_box(s, lens, -22, -20, 44, 5, STEEL)
		_box(s, lens, 11, -13, 6, 4, SILK)
		s.draw_circle(lens, 13, INK)
		s.draw_circle(lens, 9, STEEL)
		s.draw_circle(lens, 7, INK)
		s.draw_circle(lens + Vector2(side * lerpf(-3, 3, away) + sweep, 1), 4, tint)
		_box(s, lens, -3, -4, 3, 3, Room.IVORY)
	# The guard follows a beat behind. The camera holds as they stop at the door.
	var carrying := method in ["crew", "trash"]
	var advance := 52.0 * result if method == "keep" else 0.0
	_walker(s, Vector2(110, 172), _travel(clock - 0.24) + advance, Wardrobe.Cut.PATROL, GUARD, away, clock)
	_walker(s, Vector2(424, 176), _travel(clock) + advance, Wardrobe.Cut.DOUBLE_BREASTED, SUIT, 0.0, clock)
	var pocket := _walker(s, Vector2(240, 183), _travel(clock - 0.14) + advance,
		Wardrobe.Cut.HOODIE, Color("#28626c"), 0.0, clock, carrying)
	if method == "crew":
		# A cuff and glove rise from the foreground, then take the item left.
		var take := smoothstep(0.37, 1.0, result)
		var cargo := pocket.lerp(Vector2(99, 179), take).round()
		var palm := Vector2(242, 184).lerp(cargo + Vector2(-12, 9), smoothstep(0.0, 0.34, result)).round()
		s.draw_polygon([Vector2(palm.x - 66, 200), Vector2(palm.x - 22, 200),
			palm + Vector2(10, 6), palm + Vector2(-9, -4)], [WINE])
		_box(s, palm, -16, 4, 21, 6, Room.GOLD)
		_box(s, palm, -11, -9, 25, 19, INK)
		_box(s, palm, -9, -10, 22, 17, GUARD)
		_item(s, item, cargo, 32)
		_box(s, palm, -10, -12, 7, 14, STEEL)
		_box(s, palm, -6, -2, 16, 6, GUARD)
		return
	if method != "trash":
		return
	# The drop arcs behind the brass lip.
	var drop := pocket.lerp(Vector2(252, 180), result)
	drop.y -= 45 * sin(PI * result)
	_item(s, item, drop, 32)
	s.draw_rect(Rect2(223, 158, 60, 42), INK)
	s.draw_rect(Rect2(218, 158, 70, 6), Room.BRASS)
	s.draw_rect(Rect2(222, 158, 62, 2), Room.GOLD)
	Room.wash(s, Rect2(226, 164, 54, 36), Room.WALNUT, INK)
	for x in range(231, 280, 8):
		s.draw_rect(Rect2(x, 168, 3, 32), Room.CARVING)


# Two full strides. Feet use distance, so slowing to a stop never slides a shoe.
static func _travel(seconds: float) -> float:
	return 104.0 * smoothstep(0.0, 2.45, seconds)


static func _walker(s: Control, start: Vector2, distance: float, cut: Wardrobe.Cut,
		jacket: Color, glance: float, clock: float, carrying: bool = false) -> Vector2:
	var boss := cut == Wardrobe.Cut.DOUBLE_BREASTED
	var guard := cut == Wardrobe.Cut.PATROL
	var skin := SKIN if boss else BLUSH
	var accent := SILK if boss else Room.GOLD if guard else ICE
	var floor_at := start + Vector2(roundf(distance), 0)
	var phase := distance / 52.0
	var rise := roundf(2.0 * absf(sin(phase * TAU)))
	var waist := floor_at - Vector2(0, 53 + rise)
	Room._pool(s, floor_at, Vector2(45, 9), Color(INK, 0.86))
	for near in [false, true]:
		# The supporting shoe is fixed in world space. Only the trailing foot
		# swings forward, clearing the carpet by four pixels at mid-stride.
		var step := phase + (0.5 if near else 0.0)
		var swing := clampf(2.0 * fposmod(step, 1.0) - 1.0, 0.0, 1.0)
		var plant := start.x + (floorf(step) + smoothstep(0.0, 1.0, swing)) * 52.0
		var lift := roundf(4 * sin(PI * swing))
		var foot := Vector2(roundf(plant) + (-17 if near else 17), start.y - (6 if near else 9) - lift)
		var hip := waist + Vector2(-6 if near else 5, -8)
		var knee := hip.lerp(foot, 0.5).round() + Vector2(2 + lift, 0)
		var leg := PackedVector2Array([hip, knee, foot])
		s.draw_polyline(leg, INK, 17)
		s.draw_polyline(leg, Color("#343449") if near else SUIT, 12)
		_box(s, foot, -8, -4, 22, 10, INK)
		_box(s, foot, 7, -3, 6, 2, STEEL)
	var swing_x := roundf(6 * cos(phase * TAU) * (1.0 - smoothstep(85, 104, distance)))
	var far_hand := waist + Vector2(26 - swing_x, -12)
	Wardrobe.draw_sleeve(s, waist + Vector2(17, -48), far_hand, 1, 1.12, jacket.darkened(0.2), jacket)
	_box(s, far_hand, -4, -3, 9, 10, skin)
	var style := {"identity": "rourke_pit_boss" if boss else ""}
	Wardrobe.draw(s, style, waist, 1.12, jacket, accent, cut)
	var hand := waist + Vector2(-19 + swing_x, -8)
	if carrying:
		hand = waist + Vector2(-48, -19)
	var cuff := Wardrobe.LINEN if boss else jacket.lightened(0.14)
	Wardrobe.draw_sleeve(s, waist + Vector2(-18, -49), hand, -1, 1.12, jacket, cuff)
	_box(s, hand, -5, -3, 10, 10, skin)
	var head := Rect2(waist + Vector2(-8 - roundf(4 * glance), -87), Vector2(27, 27))
	var hair := HAIR if boss else INK
	s.draw_rect(head, skin)
	_box(s, head.position, 0, 0, 27, 9, hair)
	_box(s, head.position, 0, 8, 6, 13, hair)
	var blink := fposmod(clock + start.x * 0.01, 4.7) < 0.11
	Cast._draw_character_face(s, head, 1.12, 2.0 - 3 * glance, blink, "watching")
	if guard:
		_box(s, head.position, -1, -3, 29, 9, GUARD)
		_box(s, head.position, 1, 4, 26, 2, Room.GOLD)
		_box(s, head.position, 13, 6, 20, 3, INK)
	return hand


static func _search(s: Control, clock: float, away: float, result: float, item: String) -> void:
	_hall(s)
	var tint := SILK.lerp(ICE, away)
	var grip := Vector2(292 + 56 * away, 89 + 3 * sin(clock * 4)).round()
	Cast._draw_table_character(s, {"role": "bouncer", "jacket": GUARD, "accent": Room.GOLD, "skin": BLUSH,
		"gesture_side": 1, "gesture_target": grip, "eye_offset": 3 * away, "head_x": 5 * away},
		Vector2(203, 192), 2.22, clock)
	Room.wash(s, Rect2(0, 122, 720, 78), Room.WALNUT, INK)
	s.draw_rect(Rect2(0, 123, 720, 3), Room.BRASS)
	var tray := Rect2(229, 132, 288, 58)
	Room.wash(s, tray, STEEL, GUARD)
	s.draw_rect(tray.grow(-5), INK)
	s.draw_rect(tray.grow(-9), Color("#383851"))
	s.draw_rect(Rect2(252, 146, 54, 30), Room.CARVING)
	s.draw_rect(Rect2(252, 146, 54, 11), Room.COPPER)
	s.draw_rect(Rect2(278, 153, 6, 7), Room.GOLD)
	for i in range(4):
		var coin := Vector2(430 + i * 15, 151 + 12 * (i % 2))
		s.draw_circle(coin, 9, Room.BRASS)
		s.draw_circle(coin - Vector2(0, 2), 7, Room.GOLD)
	_item(s, item, Vector2(365 + result * 27, 161), 42)
	var detector := grip + Vector2(69 + away * 34, 0)
	_beam(s, detector, Vector2(365 + 147 * away, 178), tint)
	s.draw_line(grip, detector, INK, 14)
	_box(s, grip, -7, -8, 18, 17, BLUSH)
	_box(s, detector, -41, -16, 82, 27, INK)
	_box(s, detector, -38, -13, 76, 17, GUARD)
	_box(s, detector, -38, -13, 76, 4, STEEL)
	_box(s, detector, -33, 7, 66, 4, tint)
	for i in range(5):
		_box(s, detector, 7 * i, -6, 4, 6, tint)


# Compact versions of the office fixtures. Their light fades inside the frame.
static func _monitors(s: Control, clock: float) -> void:
	var glow := Color("#62c7ba")
	Room._pool(s, Vector2(95, 98), Vector2(94, 56), Color(glow, 0.23))
	Room.wash(s, Rect2(18, 70, 154, 59), Room.COPPER, Room.CARVING)
	s.draw_rect(Rect2(20, 72, 150, 2), Room.BRASS)
	s.draw_rect(Rect2(20, 75, 150, 45), INK)
	for i in range(3):
		var p := Vector2(23 + 49 * i, 80)
		Room.wash(s, Rect2(p, Vector2(46, 36)), glow.darkened(0.72), glow.darkened(0.23))
		Room._floor_feed(s, p, i, glow, false, clock)
		for j in range(5):
			var scan := floori(fposmod(clock * 9 + j * 7 + i * 3, 35))
			_box(s, p, 0, scan, 46, 1, Color(glow, 0.3))
		_box(s, p, 3, 42, 24, 2, Room.BRASS)
		_box(s, p, 39, 42, 5, 3, glow)


static func _lamp(s: Control, clock: float) -> void:
	var p := Vector2(606 + roundf(2 * sin(clock * 0.86)), 92)
	s.draw_rect(Rect2(p.x - 2, 0, 4, 70), Room.BRASS)
	Room._pool(s, p + Vector2(0, 21), Vector2(92, 84), Color(Room.GOLD, 0.22))
	s.draw_polygon([p + Vector2(-24, 0), p + Vector2(24, 0), p + Vector2(75, 108), p + Vector2(-75, 108)],
		[Color(Room.IVORY, 0.34), Color(Room.IVORY, 0.34), Color(Room.GOLD, 0), Color(Room.GOLD, 0)])
	_box(s, p, -6, -24, 12, 7, Room.BRASS)
	_box(s, p, -17, -19, 34, 4, Room.GOLD)
	_box(s, p, -21, -15, 42, 6, Color("#0c674f"))
	_box(s, p, -26, -10, 52, 10, Color("#0fa875"))
	_box(s, p, -17, -13, 13, 2, Color("#82ecc0"))
	_box(s, p, -20, -9, 5, 6, Color("#49d89c"))
	_box(s, p, -27, 0, 54, 4, Room.BRASS)
	_box(s, p, -23, 2, 46, 3, Room.IVORY)


static func _ledger(s: Control, clock: float, away: float, result: float, beat: int) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), INK, Color("#59243a"))
	for x in [9, 181, 288, 432, 540, 711]:
		Room._fluted_post(s, x)
	for x in [233, 487]:
		Room._sconce(s, x, 61)
	_monitors(s, clock)
	Room._pool(s, Vector2(360, 98), Vector2(118, 98), Color(Room.AMBER, 0.36))
	_rourke(s, clock, away)
	Room.wash(s, Rect2(0, 123, 720, 77), Room.WALNUT, Room.CARVING)
	s.draw_rect(Rect2(0, 124, 720, 2), Room.BRASS)
	s.draw_rect(Rect2(113, 130, 480, 67), WINE)
	s.draw_rect(Rect2(117, 133, 472, 61), Room.BRASS, false, 1)
	_lamp(s, clock)
	# The stamp rests beside the page after each impression.
	var stamp := Vector2(174, 160)
	_box(s, stamp, -20, 7, 40, 8, INK)
	_box(s, stamp, -17, 2, 34, 8, Room.BRASS)
	_box(s, stamp, -6, -13, 12, 16, Room.WALNUT)
	_box(s, stamp, -12, -20, 24, 11, Room.CARVING)
	_box(s, stamp, -10, -20, 16, 3, Room.COPPER)
	# Leather boards, page block, ruled columns and ribbon bookmark.
	s.draw_rect(Rect2(239, 124, 238, 69), INK)
	for side: int in [-1, 1]:
		var page := Rect2(302 + 56 * side, 122, 112, 64)
		s.draw_rect(Rect2(page.position + Vector2(0, 4), page.size), Room.BRASS)
		Room.wash(s, page, Room.IVORY, Color("#d7ae79"))
		s.draw_rect(Rect2(page.position.x + 26, 124, 2, 60), Color("#b26a57"))
		for i in range(7):
			s.draw_rect(Rect2(page.position.x + 5, 130 + i * 8, 102, 1), Color("#aa8161"))
			s.draw_rect(Rect2(page.position.x + 32, 127 + i * 8, 18 + (i * 17) % 43, 2), Color("#71483a"))
	s.draw_rect(Rect2(356, 122, 5, 78), Room.CARVING)
	s.draw_rect(Rect2(358, 123, 2, 77), SILK)
	var tip := Vector2(293 + roundf(18 * sin(clock * 5)), 136 + beat * 16 - roundf(14 * away))
	var hand := tip - Vector2(28, 20)
	Wardrobe.draw_sleeve(s, Vector2(310, 90), hand, -1, 2.4, SUIT, Room.IVORY)
	_hand(s, hand)
	s.draw_line(tip - Vector2(48, 38), tip, INK, 5)
	s.draw_line(tip - Vector2(48, 39), tip - Vector2(4, 4), Room.GOLD, 4)
	for i in range(beat + 1):
		var seal := Vector2(450, 134 + i * 17)
		var ink := Color(Color("#ad2347"), result if i == beat else 0.76)
		s.draw_circle(seal, 8, ink, false, 2)
		Room.diamond(s, seal, Vector2(3, 5), ink)
	var stack := Vector2(507, 150).lerp(Vector2(536, 181) if away > 0.5 else Vector2(478, 129), result).round()
	var palm := stack - Vector2(17, 9)
	Wardrobe.draw_sleeve(s, Vector2(410, 90), palm, 1, 2.4, SUIT, Room.IVORY)
	_hand(s, palm)
	for i in range(beat + 3):
		var base := stack - Vector2(0, 4 * i)
		_box(s, base, -15, -3, 30, 5, INK)
		_box(s, base, -14, -3, 28, 3, ICE if away > 0.5 else SILK)
		_box(s, base, -8, -3, 6, 3, Room.IVORY)
	_glint(s, stack + Vector2(9, -14 - 4 * beat), 5 + roundi(2 * sin(clock * 4)), Room.IVORY)
