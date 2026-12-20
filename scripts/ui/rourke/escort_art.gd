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


# Same collar, silk, hairline and square jaw as at the table, with stronger
# reflected light and a readable glance for the two close shots.
static func _rourke(s: Control, clock: float, glance: float) -> void:
	var neck := Vector2(360, 87)
	Wardrobe.draw(s, {"identity": "rourke_pit_boss"}, neck + Vector2(0, 162), 3, SUIT, SILK, Wardrobe.Cut.DOUBLE_BREASTED)
	var p := neck + Vector2(roundf(6 * glance), roundf(1.5 * sin(clock * 2.2) + 2 * glance))
	_box(s, p, -40, -74, 80, 75, INK)
	_box(s, p, -44, -38, 88, 19, SKIN)
	_box(s, p, -36, -66, 72, 65, SKIN)
	_box(s, p, -36, -51, 6, 46, BLUSH)
	_box(s, p, 23, -51, 13, 49, Color("#623d38"))
	_box(s, p, 34, -63, 3, 58, SILK.darkened(0.22))
	_box(s, p, -38, -72, 76, 22, HAIR)
	_box(s, p, -33, -77, 60, 7, HAIR)
	_box(s, p, -33, -77, 41, 3, Room.BRASS)
	_box(s, p, -38, -72, 4, 28, Room.COPPER)
	_box(s, p, -25, -68, 19, 3, Color("#513234"))
	_box(s, p, 18, -54, 20, 13, HAIR)
	_box(s, p, -34, -50, 62, 5, Color("#71483a"))
	for side: int in [-1, 1]:
		var eye := p + Vector2(side * 17, -33 + 4 * glance)
		s.draw_line(eye - Vector2(10, -side * 2), eye + Vector2(10, -side * 2), HAIR, 4)
		if fposmod(clock + 0.67, 3.6) > 0.12:
			_box(s, eye, -7 + roundi(4 * glance), 2, 13, 7, INK)
			_box(s, eye, -4 + roundi(4 * glance), 2, 4, 3, Room.IVORY)
	_box(s, p, -3, -28, 6, 11, BLUSH)
	_box(s, p, -3, -18, 10, 3, Color("#603439"))
	_box(s, p, -11, -10, 22, 4, Color("#45182b"))
	_box(s, p, -8, -7, 11, 2, SILK)


static func _hand(s: Control, p: Vector2) -> void:
	_box(s, p, -16, -12, 32, 27, INK)
	_box(s, p, -14, -12, 28, 24, SKIN)
	_box(s, p, -14, -12, 26, 4, BLUSH)
	for i in range(3):
		_box(s, p, i * 8 - 9, 3, 2, 9, Color("#663837"))
	_box(s, p, 3, -5, 7, 12, Room.GOLD)
	_box(s, p, 4, -3, 5, 6, SILK)


static func _call(s: Control, clock: float) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), Color("#1c123c"), Color("#86315e"))
	Room._pool(s, Vector2(360, 58), Vector2(166, 168), Color(Room.AMBER, 0.66))
	for side: int in [-1, 1]:
		var tint := ICE if side == -1 else SILK
		for i in range(5):
			var x := 360 + side * (95 + 29 * i + 8 * i * i)
			var box := Rect2(x - 17 - 8 * i, 72 - 14 * i, 34 + i * 16, 76 + i * 30)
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
			var head := Vector2(360 + side * (165 + j * 81), 149 - 18 * j)
			_box(s, head, -19, -21, 38, 42, INK)
			_box(s, head, -19, -21, 34, 3, tint)
			_box(s, head, -35, 19, 70, 82, INK)
	_rourke(s, clock, 0.0)
	var pull := 0.5 + 0.5 * cos(clock * 3.6)
	var palm := Vector2(480 - 14 * pull, 112 + 8 * pull).round()
	Wardrobe.draw_sleeve(s, Vector2(296, 111), Vector2(250, 202), -1, 3, SUIT, Room.IVORY)
	s.draw_polyline([Vector2(425, 105), Vector2(465, 178), palm + Vector2(0, 14)], INK, 39)
	s.draw_polyline([Vector2(425, 105), Vector2(465, 171), palm + Vector2(0, 14)], GUARD, 28)
	_box(s, palm, -13, 10, 26, 10, Room.IVORY)
	var curl := roundi(15 * pull)
	_box(s, palm, -14, -36 + curl, 9, 30 - curl, SKIN)
	_box(s, palm, -14, -38 + curl, 10 + curl, 8, BLUSH)
	_box(s, palm, -21, -5, 9, 13, BLUSH)
	_hand(s, palm)


static func _hall(s: Control) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), INK, Color("#562139"))
	for x in range(0, 720, 132):
		s.draw_rect(Rect2(x + 12, 22, 108, 111), Room.CARVING, false, 3)
		s.draw_rect(Rect2(x + 18, 29, 96, 98), Room.WALNUT, false, 1)
		Room._fluted_post(s, x)
	for x in [66, 330, 462]:
		Room._sconce(s, x, 62)
	Room.wash(s, Rect2(0, 136, 720, 64), Color("#611b36"), INK)
	s.draw_rect(Rect2(0, 134, 720, 2), Room.BRASS)
	Room._pool(s, Vector2(609, 83), Vector2(124, 135), Color(Room.AMBER, 0.54))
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
	for i in range(10):
		var x := i * 84 - fposmod(clock * 54, 84)
		Room.diamond(s, Vector2(x, 160), Vector2(22, 5), Color("#812f43"))
	for side: int in [-1, 1]:
		var lens := Vector2(334 + side * 171, 30)
		var focus := lerpf(311 + side * 34, 339 + side * 259, away)
		_beam(s, lens, Vector2(focus, 183), tint)
		_box(s, lens, -6, -30, 12, 14, STEEL)
		_box(s, lens, -24, -20, 48, 16, GUARD)
		_box(s, lens, -22, -20, 44, 5, STEEL)
		_box(s, lens, 11, -13, 6, 4, SILK)
		s.draw_circle(lens, 13, INK)
		s.draw_circle(lens, 9, STEEL)
		s.draw_circle(lens, 7, INK)
		s.draw_circle(lens + Vector2(side * lerpf(-3, 3, away), 1), 4, tint)
		_box(s, lens, -3, -4, 3, 3, Room.IVORY)
	var advance := roundi(144 * result) if method == "keep" else 0
	var pocket := Vector2(296, 111)
	var player := {"seat_style": "hoodie", "jacket": Color("#28626c"), "facing_away": true}
	if method in ["crew", "trash"]:
		player.merge({"gesture_side": -1, "gesture_target": pocket})
	_walker(s, 185 + advance, clock + 0.28, {"role": "bouncer", "jacket": GUARD, "accent": Room.GOLD,
		"eye_offset": 2.5 - 5 * away, "head_x": 4 - 8 * away, "facing_away": away > 0.72})
	_walker(s, 344 + advance, clock, player)
	_walker(s, 465 + advance, clock + 0.54, {"identity": "rourke_pit_boss", "jacket": SUIT,
		"skin": SKIN, "hair": HAIR, "accent": SILK, "eye_offset": 2})
	if method == "crew":
		# The item stays in the player's hand until the two hands meet.
		var take := smoothstep(0.37, 1.0, result)
		var cargo := pocket.lerp(Vector2(121, 222), take).round()
		var palm := Vector2(242, 185).lerp(cargo + Vector2(-12, 12), smoothstep(0.0, 0.34, result)).round()
		Wardrobe.draw_sleeve(s, Vector2(palm.x - 50, palm.y + 91), palm, 1, 2.3, WINE, Room.GOLD)
		_box(s, palm, -11, -9, 25, 19, INK)
		_box(s, palm, -9, -10, 22, 17, GUARD)
		_item(s, item, cargo, 32)
		_box(s, palm, -10, -12, 7, 14, STEEL)
		_box(s, palm, -6, -2, 16, 6, GUARD)
		return
	if method != "trash":
		return
	# The drop arcs behind the brass lip. A spotted object stays in the light.
	var drop := pocket.lerp(Vector2(252, 185), result)
	drop.y -= 45 * sin(PI * result)
	_item(s, item, drop, 32)
	s.draw_rect(Rect2(223, 158, 60, 42), INK)
	s.draw_rect(Rect2(218, 158, 70, 6), Room.BRASS)
	s.draw_rect(Rect2(222, 158, 62, 2), Room.GOLD)
	Room.wash(s, Rect2(226, 164, 54, 36), Room.WALNUT, INK)
	for x in range(231, 280, 8):
		s.draw_rect(Rect2(x, 168, 3, 32), Room.CARVING)


static func _walker(s: Control, x: int, clock: float, style: Dictionary) -> void:
	var stride := sin(clock * 5.7)
	var hip := Vector2(x, 132 - roundf(3 * absf(stride)))
	Room._pool(s, Vector2(x, 180), Vector2(53, 13), Color(INK, 0.91))
	for side: int in [-1, 1]:
		var lift := maxf(0, side * cos(clock * 5.7))
		var foot := Vector2(x + 21 * side * stride, 176 - 10 * lift).round()
		var knee := hip.lerp(foot, 0.5) + Vector2(11 * lift, 0)
		var leg := PackedVector2Array([hip + Vector2(side * 9, -11), knee, foot])
		s.draw_polyline(leg, INK, 17)
		s.draw_polyline(leg, GUARD if side == -1 else SUIT, 12)
		_box(s, foot, -9, -5, 25, 10, INK)
		_box(s, foot, 8, -4, 7, 2, STEEL)
	style.merge({"pose": "walk", "walk_stride": stride, "show_shadow": false})
	Cast._draw_table_character(s, style, hip, 1.19, clock)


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


static func _ledger(s: Control, clock: float, away: float, result: float, beat: int) -> void:
	Room.wash(s, Rect2(0, 0, 720, 200), INK, Color("#59243a"))
	for x in [6, 181, 288, 432, 540, 711]:
		Room._fluted_post(s, x)
	for x in [233, 487]:
		Room._sconce(s, x, 48)
	Room.monitors(s, "full", clock)
	Room._pool(s, Vector2(360, 81), Vector2(118, 119), Color(Room.AMBER, 0.36))
	_rourke(s, clock, away)
	Room.wash(s, Rect2(0, 123, 720, 77), Room.WALNUT, Room.CARVING)
	s.draw_rect(Rect2(0, 124, 720, 2), Room.BRASS)
	s.draw_rect(Rect2(113, 130, 480, 67), WINE)
	s.draw_rect(Rect2(117, 133, 472, 61), Room.BRASS, false, 1)
	s.draw_line(Vector2(606, 0), Vector2(606, 61), Room.BRASS, 3)
	Room.lamp(s, clock, 0, true)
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
	Wardrobe.draw_sleeve(s, Vector2(294, 101), hand, -1, 2.9, SUIT, Room.IVORY)
	_hand(s, hand)
	s.draw_line(tip - Vector2(48, 38), tip, INK, 5)
	s.draw_line(tip - Vector2(48, 39), tip - Vector2(4, 4), Room.GOLD, 4)
	for i in range(beat + 1):
		var seal := Vector2(450, 134 + i * 17)
		var ink := Color(Color("#ad2347"), result if i == beat else 0.76)
		s.draw_circle(seal, 8, ink, false, 2)
		Room.diamond(s, seal, Vector2(3, 5), ink)
	var stack := Vector2(507, 150).lerp(Vector2(536, 181) if away > 0.5 else Vector2(478, 129), result).round()
	var palm := stack - Vector2(21, 10)
	Wardrobe.draw_sleeve(s, Vector2(424, 108), palm, 1, 2.9, SUIT, Room.IVORY)
	_hand(s, palm)
	for i in range(beat + 3):
		var base := stack - Vector2(0, 4 * i)
		_box(s, base, -15, -3, 30, 5, INK)
		_box(s, base, -14, -3, 28, 3, ICE if away > 0.5 else SILK)
		_box(s, base, -8, -3, 6, 3, Room.IVORY)
	_glint(s, stack + Vector2(9, -14 - 4 * beat), 5 + roundi(2 * sin(clock * 4)), Room.IVORY)
