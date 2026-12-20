extends "res://scripts/games/salon_trim.gd"

const TableVisuals := preload("res://scripts/games/table_game_visuals.gd")
const OUTRO := {
	"walk_out_clean": "Go on. The door's yours tonight.",
	"shown_the_door": "Half stays. Call it rent.",
	"taken_out_back": "Take the long way out.",
}


# The private office is opaque across the entire table, including the wings
# exposed beside the fixed betting coordinates on wider screens.
const WALNUT := Color("#693323")
const CARVING := Color("#391a1b")
const COPPER := Color("#9d5740")
const NIGHT := Color("#14111f")
const AMBER := Color("#ffa754")
static var light_falloff: GradientTexture2D


static func _pool(s, center: Vector2, radius: Vector2, tint: Color) -> void:
	if light_falloff == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.66, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.63), Color(1, 1, 1, 0.19), Color(1, 1, 1, 0)])
		light_falloff = GradientTexture2D.new()
		light_falloff.width = 96
		light_falloff.height = 96
		light_falloff.fill = GradientTexture2D.FILL_RADIAL
		light_falloff.fill_from = Vector2(0.5, 0.5)
		light_falloff.fill_to = Vector2(1, 0.5)
		light_falloff.gradient = gradient
	s.draw_texture_rect(light_falloff, Rect2(center - radius, radius * 2.0), false, tint)


static func _cornice(s, span: Rect2) -> void:
	if not span.has_area():
		return
	wash(s, span, NIGHT, Color("#48202a"))
	var mid := span.get_center()
	# The exposed wall grows taller as the window narrows.
	var spread := minf(22, span.size.y * 0.32)
	for i in range(floori(span.position.x / 45), ceili(span.end.x / 45) + 1):
		var at := Vector2(i * 45, mid.y)
		if absi(i - 10) <= 3:
			continue
		diamond(s, at, Vector2(21, spread), CARVING)
		diamond(s, at, Vector2(15, spread * 0.78), COPPER)
		diamond(s, at, Vector2(13, spread * 0.64), NIGHT)
		diamond(s, at, Vector2(3, spread * 0.5), GOLD)
	if span.size.y > 18:
		s.surface_label_centered("G R A N D    C A S I N O     ·     B A C K    R O O M", Rect2(mid - Vector2(160, 10), Vector2(320, 20)), 11, GOLD)
	for y in [mid.y - spread - 2, mid.y + spread + 2]:
		s.draw_rect(Rect2(span.position.x, y, span.size.x, 1), COPPER)


static func walls(s, console_y: float) -> void:
	var stage: Rect2 = s.surface_table_stage()
	_cornice(s, Rect2(stage.position, Vector2(stage.size.x, -stage.position.y)))
	office_wall(s, Rect2(stage.position.x, 0, stage.size.x, stage.end.y), console_y)
	# Tall lacquered side panels frame the fitted table without widening it.
	for side: int in [-1, 1]:
		var x := 450 + side * 472
		while absf(x - 450) < stage.size.x * 0.5 + 22:
			var section := Rect2(x - 21, 174, 42, 256)
			wash(s, section, CARVING, NIGHT)
			s.draw_rect(section.grow(-5), WALNUT, false, 2)
			s.draw_rect(section.grow(-9), CARVING, false, 1)
			for y in [207, 392]:
				diamond(s, Vector2(x, y), Vector2(10, 17), COPPER)
				diamond(s, Vector2(x, y), Vector2(8, 14), NIGHT)
				diamond(s, Vector2(x, y), Vector2(3, 5), GOLD)
			x += side * 44


static func office_wall(s, room: Rect2, console_y: float) -> void:
	s.draw_rect(room, INK)
	wash(s, Rect2(room.position.x, 0, room.size.x, console_y), Color("#311b27"), NIGHT)
	# Recessed lacquer panels. The narrow center bay sits behind the chair.
	var posts := [0, 177, 397, 503, 745, 900]
	for i in range(posts.size() - 1):
		var x := int(posts[i])
		var inset := Rect2(x + 7, 48, int(posts[i + 1]) - x - 14, 112)
		wash(s, inset, NIGHT, Color("#4a2531"))
		s.draw_rect(inset.grow(-5), Color("#6a3931"), false, 2)
		s.draw_rect(inset.grow(-9), Color("#2a1722"), false, 2)
	for x: int in posts:
		_fluted_post(s, x)
	for side: int in [-1, 1]:
		var edge := 450 + side * 450
		var extra := maxf(0.0, -room.position.x)
		for i in range(ceili(extra / 144.0)):
			var start := edge + side * 144 * i
			_cabinet(s, start, side)
			_fluted_post(s, start + side * 144)
	# Picture rail and the shadow it casts into the panel recesses.
	wash(s, Rect2(room.position.x, 48, room.size.x, 15), WALNUT, CARVING)
	s.draw_rect(Rect2(room.position.x, 53, room.size.x, 2), COPPER)
	s.draw_rect(Rect2(room.position.x, 60, room.size.x, 2), BRASS)
	wash(s, Rect2(room.position.x, 63, room.size.x, 12), SHADOW, Color(INK, 0))
	_sconce(s, 535, 85)
	_sconce(s, 691, 85)
	wash(s, Rect2(room.position.x, 155, room.size.x, 24), CARVING, INK)
	s.draw_rect(Rect2(room.position.x, 157, room.size.x, 2), WALNUT)


static func _fluted_post(s, x: int) -> void:
	s.draw_rect(Rect2(x - 9, 44, 18, 120), INK)
	wash(s, Rect2(x - 7, 47, 14, 113), WALNUT, CARVING)
	for dx in [-4, 0, 4]:
		s.draw_rect(Rect2(x + dx, 68, 2, 86), CARVING)
		s.draw_rect(Rect2(x + dx - 1, 68, 1, 86), COPPER)
	s.draw_rect(Rect2(x - 9, 63, 18, 4), WALNUT)
	s.draw_rect(Rect2(x - 7, 66, 14, 1), BRASS)


static func _sconce(s, x: int, y: int) -> void:
	_pool(s, Vector2(x, y), Vector2(64, 60), Color(AMBER, 0.49))
	# Three stepped flutes of amber glass on a brass escutcheon.
	diamond(s, Vector2(x, y + 3), Vector2(16, 21), CARVING)
	diamond(s, Vector2(x, y + 4), Vector2(12, 17), BRASS)
	for dx: int in [-6, 0, 6]:
		var flute := Rect2(x + dx - 2, y - 14 + absi(dx), 5, 24 - absi(dx))
		s.draw_rect(flute.grow(1), WALNUT)
		wash(s, flute, IVORY if dx == 0 else GOLD, AMBER)
		s.draw_rect(Rect2(flute.position, Vector2(2, flute.size.y - 3)), IVORY)
	s.draw_rect(Rect2(x - 10, y + 9, 21, 3), CARVING)
	s.draw_rect(Rect2(x - 9, y + 9, 19, 1), GOLD)
	s.draw_rect(Rect2(x - 2, y + 13, 5, 4), GOLD)


static func _cabinet(s, start: int, side: int) -> void:
	var x := start + side * 53
	var bay := Rect2(x - 42, 64, 84, 95)
	s.draw_rect(bay.grow(3), WALNUT)
	wash(s, bay, NIGHT, Color("#392430"))
	# A row of leather ledgers and a cut-glass decanter on the shelf above.
	for i in range(8):
		var height := 20 + (i * 13) % 9
		var spine := Rect2(x - 36 + i * 9, 152 - height, 8, height)
		var leather := Color("#804032") if i % 3 == 0 else Color("#334046") if i % 3 == 1 else Color("#593143")
		s.draw_rect(spine, leather)
		s.draw_rect(Rect2(spine.position + Vector2(1, 3), Vector2(6, 2)), BRASS)
	var bottle := Vector2(x - side * 13, 98)
	s.draw_rect(Rect2(bottle - Vector2(4, 9), Vector2(8, 6)), BRASS)
	s.draw_rect(Rect2(bottle - Vector2(2, 4), Vector2(4, 8)), GOLD)
	wash(s, Rect2(bottle - Vector2(9, 0), Vector2(18, 19)), Color("#f7c983"), WALNUT)
	s.draw_rect(Rect2(bottle + Vector2(-7, 4), Vector2(14, 13)), Color("#914121"))
	s.draw_rect(Rect2(bottle + Vector2(-6, 2), Vector2(2, 12)), GOLD)
	for y in [117, 152]:
		s.draw_rect(Rect2(x - 43, y, 86, 6), CARVING)
		s.draw_rect(Rect2(x - 43, y, 86, 2), COPPER)
	_sconce(s, start + side * 115, 105)


static func monitors(s, crowd: String, clock: float) -> void:
	var glow := Color("#62c7ba")
	if crowd == "hostile":
		glow = Color("#fa5361")
	elif crowd == "celebrating":
		glow = AMBER.lerp(IVORY, 0.38 + 0.34 * sin(clock * 5.5))
	var cabinet := Rect2(15, 77, 154, 62)
	_pool(s, cabinet.get_center(), Vector2(100, 54), Color(glow, 0.20))
	s.draw_rect(cabinet.grow(1), INK)
	wash(s, cabinet, COPPER, CARVING)
	s.draw_rect(Rect2(17, 78, 150, 2), BRASS)
	s.draw_rect(Rect2(17, 81, 150, 46), INK)
	s.draw_rect(Rect2(14, 138, 156, 5), CARVING)
	s.draw_rect(Rect2(15, 138, 154, 1), BRASS)
	for i in range(3):
		var p := Vector2(20 + i * 49, 86)
		var screen := Rect2(p, Vector2(46, 36))
		s.draw_rect(screen.grow(1), Color("#68534c"))
		wash(s, screen, glow.darkened(0.72), glow.darkened(0.23))
		if crowd == "empty":
			for j in range(14):
				var noise := int(clock * 13) + j * 17 + i * 5
				s.draw_rect(Rect2(p + Vector2((noise * 7) % 32, 2 * j + 4), Vector2(5 + noise % 9, 1)), Color(IVORY, 0.48))
		else:
			_floor_feed(s, p, i, glow, crowd == "thinning", clock)
		for j in range(5):
			var scan := floorf(fposmod(clock * 9 + j * 7.0 + i * 3, 35))
			s.draw_rect(Rect2(p + Vector2(0, scan), Vector2(46, 1)), Color(glow, 0.30))
		s.draw_polygon([p, p + Vector2(22, 0), p + Vector2(0, 14)], [Color(IVORY, 0.16)])
		# Vent grille, brass tuning knob and live lamp.
		for y in [44, 47]:
			s.draw_rect(Rect2(p + Vector2(1, y), Vector2(21, 2)), INK)
		s.draw_rect(Rect2(p + Vector2(26, 42), Vector2(7, 8)), INK)
		s.draw_rect(Rect2(p + Vector2(27, 43), Vector2(5, 5)), BRASS)
		s.draw_rect(Rect2(p + Vector2(39, 44), Vector2(6, 3)), glow)


static func _floor_feed(s, p: Vector2, camera: int, glow: Color, thinning: bool, clock: float) -> void:
	# Two rows of machines flank the camera looking down on the tables.
	if camera == 1:
		s.draw_rect(Rect2(p + Vector2(22, 0), Vector2(2, 10)), INK)
		s.draw_rect(Rect2(p + Vector2(15, 8), Vector2(16, 4)), glow)
		s.draw_rect(Rect2(p + Vector2(6, 19), Vector2(34, 10)), INK)
		s.draw_rect(Rect2(p + Vector2(9, 18), Vector2(28, 6)), glow.darkened(0.5))
	else:
		for j in range(3):
			var machine := p + Vector2(3 + j * 14, 4 + (j if camera == 0 else 2 - j) * 2)
			s.draw_rect(Rect2(machine, Vector2(11, 18)), INK)
			s.draw_rect(Rect2(machine + Vector2(2, 2), Vector2(7, 6)), glow)
			s.draw_rect(Rect2(machine + Vector2(2, 10), Vector2(7, 2)), glow.darkened(0.38))
	var count := 2 if thinning else 5
	for j in range(count):
		var phase := clock * 1.3 + camera * 2.1 + j
		var x := 5 + j * 9 if count == 5 else 13 + j * 19
		var head := p + Vector2(x + roundf(sin(phase)), 21 + (j + camera) % 3 * 3 + roundf(sin(phase * 2)))
		s.draw_rect(Rect2(head - Vector2(2, 3), Vector2(5, 6)), INK)
		s.draw_rect(Rect2(head.x - 4, head.y + 3, 8, p.y + 33 - head.y), INK)


static func doorway(s, security: String, clock: float, turn: float, ending: String, progress: float) -> void:
	var open := smoothstep(0.15, 0.72, progress) if ending == "shown_the_door" else 0.0
	var aside := smoothstep(0.10, 0.65, progress) if ending == "walk_out_clean" else 0.0
	# A stepped architrave and its gilt edges pick out both guards in silhouette.
	_pool(s, Vector2(809, 110), Vector2(118, 70), Color(AMBER, 0.31))
	var frame := Rect2(782, 76, 54, 80)
	s.draw_rect(frame.grow(6), INK)
	s.draw_rect(Rect2(770, 71, 78, 5), COPPER)
	s.draw_rect(Rect2(774, 68, 70, 4), WALNUT)
	s.draw_rect(Rect2(777, 68, 64, 1), GOLD)
	diamond(s, Vector2(809, 72), Vector2(6, 5), BRASS)
	for x in [774, 836]:
		wash(s, Rect2(x, 76, 8, 80), BRASS, CARVING)
		s.draw_rect(Rect2(x + 2, 76, 4, 80), WALNUT)
		s.draw_rect(Rect2(x + 2, 76, 1, 64), GOLD)
	if open > 0.0:
		wash(s, frame, AMBER, IVORY)
		s.draw_rect(Rect2(786, 76, 3, 80), BRASS)
		s.draw_rect(Rect2(793, 76, 2, 80), AMBER)
		s.draw_polygon([Vector2(782, 156), Vector2(782 + 39 * open, 156), Vector2(824, 180), Vector2(730, 180)],
			[Color(IVORY, open * 0.6), Color(IVORY, open * 0.6), Color(AMBER, 0), Color(AMBER, 0)])
	var leaf := Rect2(782 + 39 * open, 76, 54 - 39 * open, 80)
	wash(s, leaf, Color("#86412c"), Color("#321624"))
	s.draw_rect(leaf.grow(-2), CARVING, false, 2)
	s.draw_rect(leaf.grow(-5), BRASS, false, 1)
	var emblem := leaf.get_center() - Vector2(0, 8)
	var spread := leaf.size.x * 0.25
	diamond(s, emblem, Vector2(spread, 21), BRASS)
	diamond(s, emblem, Vector2(spread * 0.83, 18), CARVING)
	diamond(s, emblem, Vector2(spread * 0.48, 12), GOLD)
	s.draw_rect(Rect2(emblem - Vector2(1, 6), Vector2(2, 12)), WALNUT)
	var handle := leaf.position + Vector2(8, 54)
	s.draw_rect(Rect2(handle - Vector2(3, 5), Vector2(6, 15)), CARVING)
	s.draw_circle(handle, 3.5, BRASS)
	s.draw_rect(Rect2(handle - Vector2(2, 2), Vector2(4, 2)), IVORY)
	s.draw_rect(Rect2(774, 156, 70, 4), INK)
	s.draw_rect(Rect2(779, 156, 60, 1), BRASS)
	var close := security == "high"
	for i in range(1 if security == "low" else 2):
		var side := -1 if i == 0 else 1
		var idle := clock * 0.68 + 2.3 * i
		var foot := Vector2(809 + side * (43 + 10 * aside), 167 if close else 157)
		var guard := {
			"role": "bouncer", "pose": "arms_folded", "jacket": Color("#2c344c"),
			"accent": GOLD, "skin": Color("#c98a60") if i == 0 else Color("#925942"),
			"hair": Color("#17111c"), "sway_amount": 1.3,
			"gesture_amount": 1.0 - turn, "body_bob": sin(idle * 2) * 1.2,
			"eye_offset": -2.5 * turn, "head_x": -4.0 * turn, "blink": fposmod(idle, 3.1) > 3.0,
		}
		if i == 0 and ending == "shown_the_door":
			guard["pose"] = "watching"
			guard["gesture_side"] = 1
			guard["gesture_target"] = handle
			guard["gesture_amount"] = smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.30, 0.56, progress))
		TableVisuals._draw_table_character(s, guard, foot, 0.79 if close else 0.69, idle)


static func lamp(s, clock: float, dip: float, lit: bool) -> void:
	var p := Vector2(606 + 2.5 * sin(clock * 0.86), 107 + 12 * dip)
	s.draw_line(Vector2(606, 60), p, CARVING, 5)
	s.draw_line(Vector2(605, 60), p - Vector2(1, 0), BRASS, 2)
	s.draw_rect(Rect2(597, 61, 18, 3), BRASS)
	s.draw_rect(Rect2(601, 64, 10, 3), WALNUT)
	if lit:
		_pool(s, p + Vector2(0, 26), Vector2(88, 77), Color(GOLD, 0.21))
		s.draw_polygon([p + Vector2(-24, 0), p + Vector2(24, 0), p + Vector2(75, 119), p + Vector2(-75, 119)],
			[Color(IVORY, 0.34), Color(IVORY, 0.34), Color(GOLD, 0), Color(GOLD, 0)])
	# Cast brass cap and curved opaline glass. Keep the glints off when the
	# lamp clicks out so the ending also reads in a single still frame.
	s.draw_rect(Rect2(p - Vector2(6, 24), Vector2(12, 7)), BRASS)
	s.draw_rect(Rect2(p - Vector2(4, 24), Vector2(3, 7)), GOLD if lit else COPPER)
	s.draw_rect(Rect2(p - Vector2(17, 19), Vector2(34, 4)), WALNUT)
	s.draw_rect(Rect2(p - Vector2(16, 19), Vector2(32, 2)), GOLD if lit else BRASS)
	var glass := Color("#0fa875") if lit else Color("#0d312f")
	s.draw_rect(Rect2(p - Vector2(23, 14), Vector2(46, 15)), INK)
	s.draw_rect(Rect2(p - Vector2(19, 17), Vector2(38, 5)), glass.darkened(0.48))
	wash(s, Rect2(p - Vector2(22, 14), Vector2(44, 14)), glass.darkened(0.31), glass)
	s.draw_rect(Rect2(p - Vector2(26, 9), Vector2(52, 9)), glass.darkened(0.13))
	s.draw_rect(Rect2(p - Vector2(23, 9), Vector2(44, 9)), glass)
	s.draw_rect(Rect2(p + Vector2(15, -13), Vector2(4, 13)), glass.darkened(0.22))
	if lit:
		s.draw_rect(Rect2(p - Vector2(17, 13), Vector2(13, 2)), Color("#82ecc0"))
		s.draw_rect(Rect2(p - Vector2(20, 10), Vector2(5, 6)), Color("#49d89c"))
		s.draw_rect(Rect2(p - Vector2(25, 2), Vector2(50, 2)), Color("#52ebb0"))
	s.draw_rect(Rect2(p - Vector2(27, 0), Vector2(54, 4)), BRASS if lit else CARVING)
	s.draw_rect(Rect2(p + Vector2(-23, 2), Vector2(46, 3)), IVORY if lit else INK)


static func ashtray(s, clock: float) -> void:
	# Faceted glass rim, reflected ember and a short banded cigar.
	s.draw_rect(Rect2(344, 179, 34, 8), SHADOW)
	wash(s, Rect2(346, 175, 28, 9), Color("#ceb493"), Color("#655569"))
	s.draw_rect(Rect2(344, 173, 32, 7), Color("#ba9485"))
	s.draw_rect(Rect2(346, 174, 28, 5), NIGHT)
	s.draw_rect(Rect2(352, 181, 3, 2), IVORY)
	s.draw_rect(Rect2(366, 181, 6, 1), BRASS)
	s.draw_rect(Rect2(368, 173, 7, 1), IVORY)
	s.draw_line(Vector2(349, 171), Vector2(366, 178), CARVING, 6)
	s.draw_line(Vector2(350, 170), Vector2(366, 177), COPPER, 3)
	s.draw_line(Vector2(361, 173), Vector2(359, 178), GOLD, 2)
	s.draw_rect(Rect2(347, 169, 4, 4), Color("#ed572e"))
	s.draw_rect(Rect2(347, 169, 2, 2), GOLD)
	var smoke := PackedVector2Array()
	for i in range(12):
		var curl := sin(i * 0.73 - clock * 1.8) * i * 0.42
		smoke.append(Vector2(349 + curl + i * 0.8, 169 - i * 2.4))
	s.draw_polyline(smoke, Color(IVORY, 0.12), 3.5, true)
	s.draw_polyline(smoke, Color(IVORY, 0.47), 1.2, true)


static func door_card(s, amount: float) -> void:
	var rect := Rect2(321, 210, 258, 34)
	var foil := Color(GOLD, amount)
	wash(s, rect, Color(Color("#422531"), amount), Color(NIGHT, amount))
	s.draw_rect(rect.grow(-1), Color(BRASS, amount), false, 2)
	s.draw_rect(rect.grow(-4), Color(BRASS, amount * 0.65), false, 1)
	for x in [330, 570]:
		diamond(s, Vector2(x, 227), Vector2(5, 9), foil)
		diamond(s, Vector2(x, 227), Vector2(3, 5), Color(CARVING, amount))
	for y in [211, 243]:
		s.draw_rect(Rect2(393, y - 1, 114, 2), foil)
	s.surface_label_centered_plain("LAST HAND · THE DOOR DECIDES", Rect2(337, 215, 226, 24), 14, Color(IVORY, amount))


static func habit_pose(style: Dictionary, motion: Dictionary, foot: Vector2, scale_value: float) -> void:
	var amount := smoothstep(0.16, 0.96, float(motion.gesture_amount))
	var rest := foot + Vector2(-42, -22) * scale_value
	var target := foot + Vector2(-5, -57) * scale_value
	match int(motion.gesture_index):
		0:
			style["head_x"] -= amount * 2.0
		1:
			target = foot + Vector2(-13, -36) * scale_value
		2:
			target = foot + Vector2(-25, -46) * scale_value
			style["head_y"] = 3.0 * amount
	style["habit"] = motion.gesture_index
	style["habit_amount"] = amount
	style["gesture_side"] = -1
	style["gesture_amount"] = 1.0
	style["gesture_target"] = rest.lerp(target, amount)


static func habit_prop(s, style: Dictionary) -> void:
	if not style.has("habit"):
		return
	var hand: Vector2 = style.gesture_target
	var amount := float(style.habit_amount)
	match int(style.habit):
		0:
			var rim_pos := hand + Vector2(4 * amount, -11)
			var tint := Color(IVORY, 0.6)
			s.draw_line(hand, rim_pos, Color("#6c321a"), 10)
			s.draw_line(hand, hand.lerp(rim_pos, 0.6), GOLD, 8)
			s.draw_line(rim_pos - Vector2(7, 0), rim_pos + Vector2(7, 0), tint, 2)
			s.draw_rect(Rect2(hand - Vector2(5, 1), Vector2(11, 2)), IVORY)
		1:
			s.draw_circle(hand, 4.0, BRASS)
			s.draw_rect(Rect2(hand + Vector2(4 * amount - 4, -2), Vector2(4, 4)), ROSE)
			s.draw_line(hand + Vector2(0, -5), hand + Vector2(0, -2), IVORY, 1)
		2:
			if amount <= 0.02:
				return
			var watch := hand + Vector2(0, -3)
			s.draw_line(watch, Vector2(436, 137), Color(BRASS, amount), 1)
			s.draw_circle(watch, 8 * amount, BRASS)
			s.draw_circle(watch, 6 * amount, IVORY)
			s.draw_line(watch, watch + Vector2(0, -5 * amount), INK, 1)
			s.draw_line(watch, watch + Vector2(3 * amount, 1), INK, 1)


static func closing_pose(style: Dictionary, ending: String, progress: float) -> void:
	if ending == "walk_out_clean":
		style["gesture_target"] = Vector2(372, 159)
		style["gesture_amount"] = smoothstep(0.15, 0.60, progress) * (1.0 - smoothstep(0.60, 0.90, progress))
	elif ending == "shown_the_door":
		var pull := smoothstep(0.18, 0.78, progress)
		style["gesture_target"] = Vector2(350, 201).lerp(Vector2(375, 155), pull)
		style["gesture_amount"] = smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.78, 1.0, progress))
	else:
		return
	style["gesture_side"] = -1


static func brass_key(s, progress: float) -> void:
	var key := Vector2(410, 135).lerp(Vector2(372, 159), smoothstep(0.15, 0.60, progress))
	key = key.lerp(Vector2(337, 201), smoothstep(0.55, 0.82, progress))
	s.draw_circle(key, 8, GOLD)
	s.draw_circle(key, 4, INK)
	s.draw_line(key + Vector2(6, 0), key + Vector2(31, 0), GOLD, 5)
	for x in [22, 29]:
		s.draw_rect(Rect2(key + Vector2(x, 2), Vector2(4, 6)), BRASS)
