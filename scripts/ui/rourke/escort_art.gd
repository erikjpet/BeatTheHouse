extends RefCounted
## The summons and inventory tray. The host owns the clock, framing
## and input. Nothing here advances the encounter or reads the run.

const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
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


static func draw(s: Control, clock: float, search: bool, item: String) -> void:
	if search:
		_search(s, clock, 0.5 + 0.45 * cos(clock * 1.3), item)
	else:
		_call(s, clock)
	for side: int in [-1, 1]:
		var x := 360 + 360 * side
		s.draw_polygon([Vector2(x, 0), Vector2(x - side * 84, 0), Vector2(x - side * 84, 200), Vector2(x, 200)],
			[Room.SHADOW, Color(INK, 0), Color(INK, 0), Room.SHADOW])


static func gear(s: Control, clock: float, labels: Dictionary) -> void:
	_hall(s)
	Room.wash(s, Rect2(0, 0, 720, 200), Color("#28162bc9"), INK)
	var spacing := minf(194.0, 698.0 / labels.size())
	var i := 0
	for id: String in labels:
		var x := roundf(360.0 + (i - (labels.size() - 1) * 0.5) * spacing)
		var card := Rect2(x - spacing * 0.5 + 4, 13, spacing - 8, 174)
		Room.wash(s, card, Room.BRASS, Room.WALNUT)
		Room.wash(s, card.grow(-3), GUARD, INK)
		s.draw_rect(card.grow(-7), Room.BRASS, false)
		var p := Vector2(x, 76)
		s.draw_circle(p, 47, Color("#131226"))
		s.draw_arc(p, 47, 0, TAU, 60, Room.BRASS, 2, true)
		_item(s, id, p + Vector2(0, 2 * sin(clock * 3 + i)), 78, labels[id][2])
		_glint(s, p + Vector2(34, -33), 4 + roundi(2 * sin(clock * 4 + i)), Room.GOLD)
		for line in 2:
			var text: String = labels[id][line]
			var width := card.size.x - 18
			var length := Display.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 19).x
			var points := mini(19, floori(19 * width / maxf(1.0, length)))
			s.draw_string(Display, Vector2(x - width / 2, 144 + 24 * line), text,
				HORIZONTAL_ALIGNMENT_CENTER, width, points, Room.GOLD if line == 0 else ICE)
		i += 1


static func _box(s: Control, p: Vector2, x: int, y: int, w: int, h: int, color: Color) -> void:
	s.draw_rect(Rect2(p + Vector2(x, y), Vector2(w, h)), color)


static func _glint(s: Control, p: Vector2, size: int, color: Color) -> void:
	_box(s, p, -size, -1, size * 2, 2, color)
	_box(s, p, -1, -size, 2, size * 2, color)


static func _item(s: Control, id: String, center: Vector2, width: float, asset: String = "") -> void:
	if id.is_empty():
		return
	if not pocket_art.has(id):
		var path := asset if not asset.is_empty() else "res://assets/art/items/%s.png" % id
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


static func _search(s: Control, clock: float, away: float, item: String) -> void:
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
	_item(s, item, Vector2(365, 161), 42)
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
