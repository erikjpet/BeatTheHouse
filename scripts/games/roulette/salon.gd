extends "res://scripts/games/salon_trim.gd"

const Nudge := preload("res://scripts/games/roulette/nudge.gd")
const Clock := preload("res://scripts/games/roulette/clock.gd")
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")

const SPIN_KEY := Rect2(305, 354, 83, 58)
const CLOCK_KEY := Rect2(395, 387, 91, 25)


static func patron_foot(index: int) -> Vector2:
	return Vector2(622 + 108 * clampi(index, 0, 2), 100)


static func room(s, state: Dictionary) -> void:
	# Keep the sconces and seating in front of the focused venue.
	wash(s, s.surface_table_band(41, 83), Color(INK, 0.12), Color(INK, 0.48))
	for x in [37, 362]:
		s.live(func() -> void:
			var power := 0.095 + 0.008 * cos(s.surface_flicker() * 2.0 + x)
			for i in range(4):
				s.draw_circle(Vector2(x, 78), 26 - i * 5, Color(1.0, 0.54, 0.1, power)))
		s.draw_rect(Rect2(x - 1, 42, 2, 65), BRASS)
		diamond(s, Vector2(x, 78), Vector2(9, 23), GOLD)
		diamond(s, Vector2(x, 78), Vector2(5, 17), IVORY)
		s.draw_rect(Rect2(x - 9, 77, 18, 2), BRASS)
	# Keep every seat and its chip stack above the playing field.
	for j in range(3):
		var x := patron_foot(j).x - 49
		wash(s, Rect2(x, 42, 108, 83), Color("#652b3f33"), Color("#2e1625eb"))
		for k in range(6):
			s.draw_line(Vector2(x + k * 17, 44), Vector2(x + 20 + k * 17, 123), Color("#47203377"), 2)
		if j >= state.get("patrons", []).size():
			var center := Vector2(x + 54, 83)
			diamond(s, center, Vector2(23, 32), Color("#281724"))
			diamond(s, center, Vector2(19, 28), Color("#77404a"))
			diamond(s, center, Vector2(17, 26), Color("#341c29"))
			diamond(s, center, Vector2(4, 7), BRASS)
		s.draw_rect(Rect2(x, 42, 3, 83), BRASS)
		s.draw_rect(Rect2(x + 1, 42, 1, 83), GOLD)
	# The fascia leaves the host's Leave control and the history strip clear.
	wash(s, s.surface_table_band(0, 41), Color("#211c2a"), Color("#0b0d17"))
	s.draw_rect(s.surface_table_band(39, 2), BRASS)
	s.draw_rect(s.surface_table_band(41, 1), GOLD)
	diamond(s, Vector2(22, 20), Vector2(11, 15), GOLD)
	diamond(s, Vector2(22, 20), Vector2(7, 11), INK)
	diamond(s, Vector2(22, 20), Vector2(3, 6), MINT)
	s.surface_label_centered(str(state.get("table_name", "Roulette")).to_upper(), Rect2(39, 3, 201, 32), 19, IVORY)


static func table(s) -> void:
	# The brass lip runs across the full width behind the fixed layout.
	var cloth: Rect2 = s.surface_table_band(150, 190)
	var left := cloth.position.x
	var right := cloth.end.x
	s.draw_polygon([Vector2(left, 67), Vector2(240, 67), Vector2(388, 121), Vector2(right, 121),
		Vector2(right, 344), Vector2(left, 344)], [Color("#240e1d")])
	s.draw_polygon([Vector2(left, 71), Vector2(238, 71), Vector2(386, 124), Vector2(right, 124),
		Vector2(right, 344), Vector2(left, 344)], [Color("#7d3942")])
	s.draw_polygon([Vector2(left, 83), Vector2(236, 83), Vector2(380, 149), Vector2(right, 149),
		Vector2(right, 344), Vector2(left, 344)], [FELT])
	wash(s, cloth, FELT, Color("#07352f"))
	s.draw_line(Vector2(236, 82), Vector2(380, 149), GOLD, 1)
	s.draw_rect(Rect2(380, 149, right - 380, 1), GOLD)
	s.draw_rect(Rect2(386, 124, right - 386, 1), BRASS)
	for y in range(153, 340, 5):
		s.draw_line(Vector2(left, y), Vector2(right, y), Color(0.87, 1, 0.76, 0.021), 1)
	# Inlay between the wheel and zero. The close-up passes over it.
	for y in [166, 295]:
		s.draw_rect(Rect2(402, y, 1, 27), BRASS)
	diamond(s, Vector2(402, 244), Vector2(13, 40), Color("#07352f"))
	diamond(s, Vector2(402, 244), Vector2(10, 34), BRASS)
	diamond(s, Vector2(402, 244), Vector2(9, 30), FELT)
	diamond(s, Vector2(402, 244), Vector2(4, 10), GOLD)
	rail_finish(s, s.surface_table_band(340, 90), 1.0)


static func rail_finish(s, span: Rect2, opacity: float) -> void:
	wash(s, span, Color(Color("#47212b"), opacity), Color(Color("#170f1a"), opacity))
	for y in [340, 343, 426]:
		s.draw_rect(Rect2(span.position.x, y, span.size.x, 1), Color(GOLD if y == 340 else BRASS, opacity))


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
		key(s, SPIN_KEY, "RELEASE" if held and live else "HOLD" if held else "HOLD NUDGE", color, true, true, false)
		s.surface_add_hold_hit(SPIN_KEY, "roulette_nudge", 0)
		s.surface_add_hold_hit(ticket, "roulette_nudge", 0)


static func spin_rail(s, progress: float, ticket: Rect2, amount: String, count: int, state: Dictionary) -> void:
	var label := "1 BET" if count == 1 else "%d BETS" % count
	var lock := float(state.get("spin_lock", Dynamics.LOCK_FRACTION))
	var duration := int(state.get("spin_duration_msec", Dynamics.SPIN_MSEC))
	var drop := float(Dynamics.DROP_MSEC) / duration
	var nudge: Dictionary = state.get("nudge", {})
	var stamp := "%s   %s" % [label, amount]
	var clock: Dictionary = state.get("clock", {})
	var now := int(s.surface_simulation_time_msec()) if s.has_method("surface_simulation_time_msec") else 0
	if not clock.is_empty() and now < int(clock.plan.drop) - 200:
		var tap := CLOCK_KEY.grow_individual(0, 33, 0, 0)
		var reading := bool(state.get("clock_open", false))
		key(s, tap, "TAP" if reading else "CLOSED", GOLD, reading, true, false)
		if reading:
			s.surface_add_exact_hit(tap, "roulette_read_wheel", 0)
		var bets := Rect2(494, 352, 140, 60)
		docket(s, bets)
		s.surface_label_centered_plain("NO CHIPS DOWN" if count == 0 else stamp, bets, 12, INK)
		Clock.draw_panel(s, clock.plan, clock, now, ticket, GOLD, BRASS)
		return
	docket(s, ticket)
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
