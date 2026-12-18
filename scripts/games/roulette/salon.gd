extends RefCounted

const Nudge := preload("res://scripts/games/roulette/nudge.gd")
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")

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


static func patron_foot(index: int) -> Vector2:
	return Vector2(622 + 108 * clampi(index, 0, 2), 100)


static func room(s, state: Dictionary, clock: float) -> void:
	wash(s, Rect2(0, 0, 900, 430), Color("#371827"), Color("#090a19"))
	# Fluted walnut, two warm sconces and a quilted banquette behind the dealer.
	for x in range(0, 576, 12):
		s.draw_rect(Rect2(x, 41, 5, 106), Color("#241622"))
		s.draw_rect(Rect2(x, 41, 1, 102), Color("#4a2530"))
	for x in [37, 362]:
		var power := 0.095 + 0.008 * cos(clock * 2.0 + x)
		for i in range(4):
			s.draw_circle(Vector2(x, 78), 26 - i * 5, Color(1.0, 0.54, 0.1, power))
		s.draw_rect(Rect2(x - 1, 42, 2, 65), BRASS)
		diamond(s, Vector2(x, 78), Vector2(9, 23), GOLD)
		diamond(s, Vector2(x, 78), Vector2(5, 17), IVORY)
		s.draw_rect(Rect2(x - 9, 77, 18, 2), BRASS)
	# Keep every seat and its chip stack above the playing field.
	for j in range(3):
		var x := patron_foot(j).x - 49
		wash(s, Rect2(x, 42, 108, 83), Color("#652b3f"), Color("#2e1625"))
		for k in range(6):
			s.draw_line(Vector2(x + k * 17, 44), Vector2(x + 20 + k * 17, 123), Color("#472033"), 2)
		if j >= state.get("patrons", []).size():
			var center := Vector2(x + 54, 83)
			diamond(s, center, Vector2(23, 32), Color("#281724"))
			diamond(s, center, Vector2(19, 28), Color("#77404a"))
			diamond(s, center, Vector2(17, 26), Color("#341c29"))
			diamond(s, center, Vector2(4, 7), BRASS)
		s.draw_rect(Rect2(x, 42, 3, 83), BRASS)
		s.draw_rect(Rect2(x + 1, 42, 1, 83), GOLD)
	# The fascia leaves the host's Leave control and the history strip clear.
	wash(s, Rect2(0, 0, 900, 41), Color("#211c2a"), Color("#0b0d17"))
	s.draw_rect(Rect2(0, 39, 900, 2), BRASS)
	s.draw_rect(Rect2(0, 41, 900, 1), GOLD)
	diamond(s, Vector2(22, 20), Vector2(11, 15), GOLD)
	diamond(s, Vector2(22, 20), Vector2(7, 11), INK)
	diamond(s, Vector2(22, 20), Vector2(3, 6), MINT)
	s.surface_label_centered(str(state.get("table_name", "Roulette")).to_upper(), Rect2(39, 3, 201, 32), 19, IVORY)


static func table(s) -> void:
	# The brass lip runs across the full width behind the fixed layout.
	s.draw_polygon([Vector2(0, 67), Vector2(240, 67), Vector2(388, 121), Vector2(900, 121),
		Vector2(900, 344), Vector2(0, 344)], [Color("#240e1d")])
	s.draw_polygon([Vector2(0, 71), Vector2(238, 71), Vector2(386, 124), Vector2(900, 124),
		Vector2(900, 344), Vector2(0, 344)], [Color("#7d3942")])
	s.draw_polygon([Vector2(0, 83), Vector2(236, 83), Vector2(380, 149), Vector2(900, 149),
		Vector2(900, 344), Vector2(0, 344)], [FELT])
	wash(s, Rect2(0, 150, 900, 190), FELT, Color("#07352f"))
	s.draw_line(Vector2(236, 82), Vector2(380, 149), GOLD, 1)
	s.draw_rect(Rect2(380, 149, 520, 1), GOLD)
	s.draw_rect(Rect2(386, 124, 514, 1), BRASS)
	for y in range(153, 340, 5):
		s.draw_line(Vector2(0, y), Vector2(900, y), Color(0.87, 1, 0.76, 0.021), 1)
	# Inlay between the wheel and zero. The close-up passes over it.
	for y in [166, 295]:
		s.draw_rect(Rect2(402, y, 1, 27), BRASS)
	diamond(s, Vector2(402, 244), Vector2(13, 40), Color("#07352f"))
	diamond(s, Vector2(402, 244), Vector2(10, 34), BRASS)
	diamond(s, Vector2(402, 244), Vector2(9, 30), FELT)
	diamond(s, Vector2(402, 244), Vector2(4, 10), GOLD)
	rail_finish(s, 900, 1.0)


static func rail_finish(s, width: float, opacity: float) -> void:
	wash(s, Rect2(0, 340, width, 90), Color(Color("#47212b"), opacity), Color(Color("#170f1a"), opacity))
	for y in [340, 343, 426]:
		s.draw_rect(Rect2(0, y, width, 1), Color(GOLD if y == 340 else BRASS, opacity))


static func cell(s, rect: Rect2, label: String, ink: Color, straight: bool) -> void:
	var center := rect.get_center()
	if straight:
		var half := rect.size * 0.5 - Vector2(1, 2)
		diamond(s, center + Vector2(0, 1.3), half, SHADOW)
		diamond(s, center, half, ink)
		s.draw_line(center + Vector2(1 - half.x, -1), center - Vector2(0, half.y), Color(1, 0.9, 0.68, 0.26), 1)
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


static func _sight(s, center: Vector2, open: bool, ink: Color) -> void:
	var left := center - Vector2(8, 0)
	var right := center + Vector2(8, 0)
	s.draw_line(left, center + Vector2(0, 4), ink, 1.5)
	s.draw_line(center + Vector2(0, 4), right, ink, 1.5)
	if open:
		s.draw_line(left, center - Vector2(0, 4), ink, 1.5)
		s.draw_line(center - Vector2(0, 4), right, ink, 1.5)
		s.draw_circle(center, 2, ink)
	else:
		s.draw_line(center + Vector2(0, 4), center + Vector2(0, 7), ink, 1.5)


static func _nudge_dial(s, nudge: Dictionary, ticket: Rect2, stamp: String) -> void:
	var active := bool(nudge.get("available", false))
	var held := bool(nudge.get("held", false))
	var age := int(nudge.age)
	var live := age >= Dynamics.DROP_MSEC
	var power := float(nudge.power)
	var witnesses: Array = nudge.witnesses
	var seen := not witnesses.is_empty()
	var ink := ROSE if seen else MINT
	var box := Rect2(434, 352, 200, 62)
	wash(s, box, Color("#29202a"), INK)
	rim(s, box, BRASS)
	_sight(s, box.position + Vector2(19, 13), seen, ink)
	var eyes := "ALL CLEAR" if active else "UNSEEN"
	if seen:
		var who := str(witnesses[0]).to_upper() if witnesses.size() == 1 else "%d WATCHING" % witnesses.size()
		eyes = (who + " WATCHING" if witnesses.size() == 1 else who) if active else "SEEN BY " + str(witnesses[0]).to_upper()
	s.surface_label_centered_plain(eyes, Rect2(468, 356, 153, 18), 11, ink)

	var track := Rect2(448, 380, 172, 6)
	var span := float(int(nudge.close) - Nudge.WINDUP_MSEC)
	var scale_x := track.size.x / span
	var center := track.position.x + (int(nudge.target) - Nudge.WINDUP_MSEC) * scale_x
	var drop_x := track.position.x + (Dynamics.DROP_MSEC - Nudge.WINDUP_MSEC) * scale_x
	var cursor := track.position.x + clampf((age - Nudge.WINDUP_MSEC) / span, 0.0, 1.0) * track.size.x
	s.draw_rect(track, Color("#453445"))
	s.draw_rect(Rect2(drop_x, 380, track.end.x - drop_x, 6), Color("#89534b"))
	s.draw_line(Vector2(drop_x, 377), Vector2(drop_x, 389), ROSE)
	for half in [Nudge.GOLD_MSEC, Nudge.PERFECT_MSEC]:
		var width := float(half) * scale_x
		s.draw_rect(Rect2(center - width, 379, width * 2, 8), GOLD if half == Nudge.GOLD_MSEC else IVORY)
	diamond(s, Vector2(cursor, 383), Vector2(6, 9), INK)
	diamond(s, Vector2(cursor, 383), Vector2(4, 7), MINT)
	var cue := "RELEASE ON GOLD"
	if not active:
		cue = "%s   %d%% POWER" % [str(nudge.grade).to_upper(), roundi(power * 100)]
	elif live:
		cue = "EARLY" if nudge.grade == "early" else "LATE" if nudge.grade == "late" else "RELEASE NOW"
	elif held:
		cue = "WAIT FOR THE DROP"
	s.surface_label_centered_plain(cue, Rect2(440, 392, 188, 16), 11, GOLD)
	var button := Rect2(ticket.position + Vector2(9, 19), Vector2(ticket.size.x - 18, 32))
	var heat := "+%d HEAT" % int(nudge.heat)
	s.surface_label_centered_plain(stamp, Rect2(ticket.position + Vector2(6, 3), Vector2(119, 15)), 9, INK)
	s.surface_label_centered_plain(heat, Rect2(ticket.position + Vector2(126, 3), Vector2(104, 15)), 10, Color("#842034"))
	var caption := "NUDGED" if not active else "HOLD TO NUDGE" if not held else "POWER  %d%%" % roundi(power * 100)
	var color := GOLD if held and live else MINT if held else ROSE
	key(s, button, caption, color, true, held and active, false)
	for i in range(20):
		var fill := MINT if i < 9 else GOLD if i < 15 else ROSE
		s.draw_rect(Rect2(button.position.x + 10 + i * 10, button.end.y - 4, 8, 3), fill if i < power * 20 else Color("#554449"))
	if active:
		s.surface_add_hold_hit(ticket, "roulette_nudge", 0)


static func spin_rail(s, progress: float, ticket: Rect2, amount: String, count: int, state: Dictionary) -> void:
	docket(s, ticket)
	var label := "1 BET" if count == 1 else "%d BETS" % count
	var lock := float(state.get("spin_lock", Dynamics.LOCK_FRACTION))
	var duration := int(state.get("spin_duration_msec", Dynamics.SPIN_MSEC))
	var drop := float(Dynamics.DROP_MSEC) / duration
	var nudge: Dictionary = state.get("nudge", {})
	var stamp := "%s   %s" % [label, amount]
	if count > 0 and nudge.has("target"):
		_nudge_dial(s, nudge, ticket, stamp)
		return
	s.surface_label_centered_plain("SITTING OUT" if count == 0 else stamp, ticket, 15, INK)

	var box := Rect2(434, 352, 200, 62)
	s.draw_rect(box, INK)
	rim(s, box, BRASS)
	var track := Rect2(448, 391, 172, 2)
	var captions := ["ON THE RIM", "BALL DROPS", "SETTLING"]
	var stage := 0 if progress < drop else 1 if progress < lock else 2
	s.surface_label_centered(captions[stage], Rect2(438, 359, 192, 22), 14, GOLD)
	s.draw_rect(track, Color("#654337"))
	s.draw_rect(Rect2(track.position, Vector2(track.size.x * progress, 2)), MINT)
	for f in [0.0, drop, lock, 1.0]:
		diamond(s, track.position + Vector2(track.size.x * f, 1), Vector2(3.5, 4), MINT if progress >= f else BRASS)
	diamond(s, track.position + Vector2(track.size.x * progress, 1), Vector2(5, 6), IVORY)
