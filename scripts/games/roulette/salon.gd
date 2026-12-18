extends RefCounted

const INK := Color("#100f19")
const BRASS := Color("#b17c48")
const GOLD := Color("#f2c378")
const IVORY := Color("#fff1cd")
const MINT := Color("#74ead0")
const RED := Color("#bc2940")
const ROSE := Color("#ff8494")
const FELT := Color("#075343")
const SHADOW := Color(0.012, 0.008, 0.025, 0.55)


static func wash(s, box: Rect2, top: Color, bottom: Color) -> void:
	s.draw_polygon([box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y)], [top, top, bottom, bottom])


static func diamond(s, center: Vector2, half: Vector2, color: Color) -> void:
	var x := Vector2(half.x, 0)
	var y := Vector2(0, half.y)
	s.draw_polygon([center - x, center - y, center + x, center + y], [color])


static func rim(s, box: Rect2, color: Color) -> void:
	s.draw_rect(box, color, false, 1)
	for x in [box.position.x, box.end.x]:
		for y in [box.position.y, box.end.y]:
			diamond(s, Vector2(x, y), Vector2(2.5, 2.5), color)


static func room(s, state: Dictionary, clock: float) -> void:
	wash(s, Rect2(0, 0, 900, 430), Color("#371827"), Color("#090a19"))
	# Fluted walnut, two warm sconces and a quilted banquette behind the dealer.
	for x in range(0, 790, 12):
		s.draw_rect(Rect2(x, 41, 5, 106), Color("#241622"))
		s.draw_rect(Rect2(x, 41, 1, 102), Color("#4a2530"))
	for x in [293, 738]:
		var power := 0.095 + 0.008 * cos(clock * 2.0 + x)
		for i in range(4):
			s.draw_circle(Vector2(x, 78), 26 - i * 5, Color(1.0, 0.54, 0.1, power))
		s.draw_rect(Rect2(x - 1, 42, 2, 65), BRASS)
		diamond(s, Vector2(x, 78), Vector2(9, 23), GOLD)
		diamond(s, Vector2(x, 78), Vector2(5, 17), IVORY)
		s.draw_rect(Rect2(x - 9, 77, 18, 2), BRASS)
	for j in range(3):
		var y := 62 + j * 97
		wash(s, Rect2(785, y - 18, 115, 92), Color("#652b3f"), Color("#2e1625"))
		for k in range(6):
			s.draw_line(Vector2(785 + k * 17, y - 15), Vector2(803 + k * 17, y + 70), Color("#472033"), 2)
		if j >= state.get("patrons", []).size():
			diamond(s, Vector2(842, y + 26), Vector2(23, 32), Color("#281724"))
			diamond(s, Vector2(842, y + 26), Vector2(19, 28), Color("#77404a"))
			diamond(s, Vector2(842, y + 26), Vector2(17, 26), Color("#341c29"))
			diamond(s, Vector2(842, y + 26), Vector2(4, 7), BRASS)
		s.draw_rect(Rect2(785, y + 70, 115, 4), INK)
	s.draw_rect(Rect2(780, 40, 5, 304), BRASS)
	s.draw_rect(Rect2(781, 40, 1, 304), GOLD)
	# The fascia leaves the host's Leave control and the history strip clear.
	wash(s, Rect2(0, 0, 900, 41), Color("#211c2a"), Color("#0b0d17"))
	s.draw_rect(Rect2(0, 39, 900, 2), BRASS)
	s.draw_rect(Rect2(0, 41, 900, 1), GOLD)
	diamond(s, Vector2(22, 20), Vector2(11, 15), GOLD)
	diamond(s, Vector2(22, 20), Vector2(7, 11), INK)
	diamond(s, Vector2(22, 20), Vector2(3, 6), MINT)
	s.surface_label_centered(str(state.get("table_name", "Roulette")).to_upper(), Rect2(39, 3, 201, 32), 19, IVORY)


static func table(s) -> void:
	# Recessed race well, padded oxblood rail, woven emerald field.
	s.draw_polygon([Vector2(0, 67), Vector2(212, 67), Vector2(350, 125), Vector2(780, 125),
		Vector2(780, 348), Vector2(0, 348)], [Color("#240e1d")])
	s.draw_polygon([Vector2(0, 71), Vector2(210, 71), Vector2(348, 130), Vector2(780, 130),
		Vector2(780, 344), Vector2(0, 344)], [Color("#7d3942")])
	s.draw_polygon([Vector2(0, 83), Vector2(208, 83), Vector2(343, 141), Vector2(780, 141),
		Vector2(780, 344), Vector2(0, 344)], [FELT])
	wash(s, Rect2(0, 143, 780, 201), FELT, Color("#07352f"))
	s.draw_line(Vector2(208, 82), Vector2(343, 140), GOLD, 1)
	s.draw_rect(Rect2(343, 139, 437, 2), GOLD)
	s.draw_rect(Rect2(343, 141, 437, 2), Color("#072924"))
	for i in range(15):
		s.draw_rect(Rect2(355 + 29 * i, 133, 13, 1), BRASS)
	for y in range(150, 340, 5):
		s.draw_line(Vector2(0, y), Vector2(777, y), Color(0.87, 1, 0.76, 0.021), 1)
	wash(s, Rect2(0, 340, 900, 90), Color("#47212b"), Color("#170f1a"))
	for y in [340, 343, 426]:
		s.draw_rect(Rect2(0, y, 900, 1), GOLD if y == 340 else BRASS)


static func cell(s, rect: Rect2, label: String, ink: Color, straight: bool) -> void:
	var center := rect.get_center()
	if straight:
		diamond(s, center + Vector2(0, 1.3), Vector2(14, 16), SHADOW)
		diamond(s, center, Vector2(14, 16), ink)
		s.draw_line(center + Vector2(-13, -1), center + Vector2(0, -16), Color(1, 0.9, 0.68, 0.26), 1)
	else:
		wash(s, rect.grow(-1), ink.lightened(0.05), ink.darkened(0.17))
	s.draw_rect(rect, Color("#c4b889"), false, 1)
	s.surface_label_centered(label, rect.grow(-1), 13 if straight else 16 if label in ["0", "00"] else 10, IVORY)


static func chip(s, center: Vector2, value: int, radius: float, color: Color, selected: bool) -> void:
	var edge := radius + 2.0
	s.draw_circle(center + Vector2(1, 3), edge + 1, SHADOW)
	if selected:
		s.draw_circle(center, edge + 1, GOLD, false, 2)
	s.draw_circle(center + Vector2(0, 2), radius, color.darkened(0.58))
	s.draw_circle(center, radius, color)
	for i in range(8):
		var v := Vector2.from_angle(float(i) * PI / 4.0)
		s.draw_line(center + v * (radius * 0.73), center + v * (radius * 0.97), IVORY, radius * 0.23)
	s.draw_circle(center, radius * 0.67, INK)
	s.draw_circle(center, radius * 0.57, IVORY)
	s.surface_label_centered_plain(str(value), Rect2(center - Vector2(radius * 0.58, 6), Vector2(radius * 1.16, 12)), 9 if radius > 12 else 8, INK)


static func key(s, rect: Rect2, label: String, accent: Color, enabled: bool, selected: bool, hovered: bool) -> void:
	var hot := enabled and (selected or hovered)
	var paint := accent if enabled else Color("#9b8c86")
	s.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color("#0a0810"))
	var fill := paint if hot else Color("#191a24").lerp(paint, 0.14 if enabled else 0.02)
	wash(s, rect, fill.lightened(0.10), fill.darkened(0.20))
	s.draw_rect(rect, paint if hot else paint.darkened(0.32), false, 1)
	s.draw_line(rect.position + Vector2(2, 2), Vector2(rect.end.x - 2, rect.position.y + 2), Color(1, 1, 0.85, 0.23), 1)
	s.surface_label_centered_plain(label, rect.grow(-2), 12 if rect.size.y > 32 else 10 if rect.size.y >= 23 else 9, INK if hot else paint)


static func docket(s, rect: Rect2) -> void:
	s.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), SHADOW)
	wash(s, rect, Color("#f7e6bb"), Color("#dcc493"))
	s.draw_rect(rect.grow(-3), Color("#b59169"), false, 1)
	for i in range(4):
		for x in [rect.position.x, rect.end.x]:
			s.draw_circle(Vector2(x, rect.position.y + 9 + i * 14), 2.3, Color("#291520"))


static func spin_stage(s, state: Dictionary, progress: float, zoom: float, amount: String) -> void:
	# Cover the entire rail, including its right-hand ticket. Keep the seated
	# patrons visible so the player can still follow their tells.
	var shade := Color(0.036, 0.047, 0.086, zoom)
	s.draw_rect(Rect2(0, 42, 780, 388), shade)
	s.draw_rect(Rect2(780, 340, 120, 90), shade)
	for i in range(5):
		s.draw_circle(Vector2(249, 237), 191 - 5 * i, Color(0.06, 0.41, 0.37, 0.08 * zoom))
	s.draw_rect(Rect2(0, 426, 900, 1), Color(BRASS, zoom))
	s.draw_rect(Rect2(780, 340, 120, 1), Color(GOLD, zoom))
	diamond(s, Vector2(840, 382), Vector2(10, 17), Color(BRASS, zoom))
	diamond(s, Vector2(840, 382), Vector2(7, 13), shade)
	diamond(s, Vector2(840, 382), Vector2(3, 6), Color(MINT, zoom))
	if zoom < 0.55:
		return
	var rows: Array = state.last_result.get("bet_results", [])
	var count := mini(rows.size(), 5)
	var height := 130.0 + count * 18.0 + (17 if rows.size() > count else 0)
	var rect := Rect2(494, 201 - height * 0.5, 245, height)
	docket(s, rect)
	var top := rect.position.y
	var stamp := Color("#863547")
	s.surface_label_centered_plain("WAGERS CLOSED", Rect2(500, top + 9, 233, 18), 11, stamp)
	s.surface_label_centered_plain(amount if not rows.is_empty() else "SITTING OUT", Rect2(503, top + 28, 227, 36), 24, INK)
	for i in range(23):
		s.draw_rect(Rect2(505 + i * 10, top + 70, 5, 1), BRASS)
	if count > 0:
		for col in range(3):
			s.surface_label_centered_plain(["BET", "PAYS", "STAKE"][col], Rect2([509, 608, 675][col], top + 75, [99, 62, 54][col], 14), 9, stamp)
	for i in range(count):
		var bet: Dictionary = rows[i]
		var y := top + 92 + i * 18
		s.surface_label_centered_plain(str(bet.get("label", bet.get("type", "Bet"))).to_upper(), Rect2(509, y, 99, 17), 11, INK)
		s.surface_label_centered_plain("%d to 1" % int(bet.get("payout", 0)), Rect2(608, y, 62, 17), 10, INK)
		s.surface_label_centered_plain(str(bet.get("stake", 0)), Rect2(675, y, 54, 17), 11, INK)
	if rows.size() > count:
		s.surface_label_centered_plain("+ %d MORE" % (rows.size() - count), Rect2(504, rect.end.y - 54, 226, 17), 9, INK)
	s.draw_rect(Rect2(506, rect.end.y - 31, 221, 1), BRASS)
	s.surface_label_centered_plain("%d BETS" % rows.size() if rows.size() != 1 else "1 BET", Rect2(504, rect.end.y - 25, 226, 15), 9, stamp)
	var caption := "ON THE RIM" if progress < 0.60 else "BALL DROPS" if progress < 0.80 else "SETTLING"
	var track_y := rect.end.y + 44
	s.surface_label_centered(caption, Rect2(490, track_y - 30, 253, 20), 13, GOLD)
	s.draw_rect(Rect2(499, track_y, 235, 2), Color("#553736"))
	s.draw_rect(Rect2(499, track_y, 235 * progress, 2), MINT)
	diamond(s, Vector2(499 + 235 * progress, track_y + 1), Vector2(5, 5), IVORY)
