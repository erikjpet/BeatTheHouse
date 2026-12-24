extends RefCounted

# The Payday Plug. It charges up inside the machine's service port. Trip it in a
# paying band and the hopper believes it owes a jackpot. Wait too long and the
# breaker goes. The machine keeps the start time, so leaving the cabinet never
# saves a plug that is already in.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const ID := "payday_plug"
const SEAT_MSEC := 640
const BANDS := [0.40, 0.66, 0.87, 1.0]
const TIMES := [6, 14, 30]
const LEAST := [25, 60, 120]
const MOST := [90, 210, 450]
const HEAT := [12, 16, 22]
const FIZZLE_HEAT := 6
const BLOWN_HEAT := 14
const TIERS := ["big", "mega", "jackpot"]
const SHOW_MSEC := [2700, 3700, 4900]
const KEY := Rect2(700, 456, 94, 60)
const PAINT := [Color("#8fb8ff"), Color("#74ead0"), Color("#ffcf5c")]
const HOT := Color("#ff5f75")
const DARK := Color("#120a14")


static func live(machine: Dictionary) -> Dictionary:
	var items: Variant = machine.get("slot_item_state", {})
	var plug: Variant = items.get("plug", {}) if items is Dictionary else {}
	return plug if plug is Dictionary else {}


# Every plug climbs at its own pace, so the needle has to be watched.
static func level(plug: Dictionary, now: int) -> float:
	var t := float(now - int(plug.get("at", 0)) - SEAT_MSEC) / 1000.0
	if t < -1.0 * SEAT_MSEC / 1000.0:
		return 2.0
	if t <= 0.0:
		return 0.0
	t *= float(plug.get("pace", 1.0))
	return 0.15 * t + 0.088 * t * t + 0.012 * sin(t * 11.0) * minf(1.0, t)


static func pace(seed_value: int, spins: int, at: int) -> float:
	return 0.90 + 0.25 * float(posmod(JsonCoerce._stable_hash("plug:%d:%d:%d" % [seed_value, spins, at]), 1000)) / 1000.0


# -1 is not enough charge, 0 to 2 pay, 3 is a tripped breaker.
static func band(charge: float) -> int:
	for i in BANDS.size():
		if charge < BANDS[i]:
			return i - 1
	return 3


static func pays(bet: int) -> Array:
	var out := []
	for i in TIMES.size():
		out.append(clampi(bet * TIMES[i], LEAST[i], MOST[i]))
	return out


static func stage(plug: Dictionary, now: int) -> String:
	if plug.is_empty():
		return ""
	if band(level(plug, now)) == 3:
		return "blown"
	return "seat" if now - int(plug.at) < SEAT_MSEC else "charge"


static func cue(plug: Dictionary, now: int) -> Dictionary:
	var at := stage(plug, now)
	if at.is_empty():
		return {}
	var step := band(level(plug, now))
	return {"id": "plug:%d:%s:%d" % [int(plug.at), at, step],
		"cue": "cheat_plug" if at == "seat" else "cheat_breaker" if at == "blown" else "cheat_charge" if step < 0 else "cheat_tick"}


# The black box on the glass, its lead into the port and the charge it reads.
static func draw(s, plug: Dictionary, money: Array, center: Vector2, port: Vector2, now: int) -> void:
	var age := now - int(plug.at)
	var at := stage(plug, now)
	var charge := minf(1.06, level(plug, now))
	var seat := clampf(float(age) / SEAT_MSEC, 0.0, 1.0)
	var drop := 1.0 - pow(1.0 - seat, 3.0)
	var shake := 0.0 if at != "charge" or s.reduce_motion else 0.4 + 2.6 * charge * charge
	var box := Rect2(center - Vector2(168, 74) + Vector2(sin(now * 0.083) * shake, cos(now * 0.071) * shake - 90.0 * (1.0 - drop)), Vector2(336, 148))
	var fade := minf(1.0, seat * 3.0)
	_lead(s, box, port, seat, at, charge, now)
	s.draw_rect(box.grow(7), Color(DARK, 0.72 * fade))
	s.draw_rect(box, Color(Color("#2b2233"), fade))
	s.draw_rect(Rect2(box.position, Vector2(box.size.x, 26)), Color(Color("#43344d"), fade))
	s.draw_rect(box, Color(HOT if at == "blown" else Color("#b9a4c4"), fade), false, 2)
	for screw in [Vector2(10, 13), Vector2(326, 13)]:
		s.draw_circle(box.position + screw, 4, Color(Color("#8d7a98"), fade))
		s.draw_line(box.position + screw - Vector2(3, 0), box.position + screw + Vector2(3, 0), Color(DARK, fade), 1.5)
	var title := "BREAKER TRIPPED" if at == "blown" else "SEATING" if at == "seat" else "CHARGING"
	s.surface_label_centered_plain(title, Rect2(box.position, Vector2(box.size.x, 26)), 14, HOT if at == "blown" else Color("#f3e5d8"))
	var gauge := Rect2(box.position + Vector2(20, 60), Vector2(296, 40))
	s.draw_rect(gauge.grow(4), DARK)
	s.draw_rect(gauge, Color("#19121f"))
	var here := band(charge)
	for i in 3:
		var from := gauge.position.x + gauge.size.x * float(BANDS[i])
		var strip := Rect2(from, gauge.position.y, gauge.size.x * (float(BANDS[i + 1]) - float(BANDS[i])), gauge.size.y)
		var on := here == i and at == "charge"
		s.draw_rect(strip.grow_individual(-1, 0, -1, 0), Color(PAINT[i], 0.74 if on else 0.24))
		if on:
			s.draw_rect(strip.grow(2), PAINT[i], false, 2)
		s.surface_label_centered_plain("$%d" % int(money[i]), Rect2(strip.get_center().x - 45, gauge.position.y - 26, 90, 20), 17 if on else 14, PAINT[i] if on or at != "charge" else Color(PAINT[i], 0.75))
	for i in range(1, 20):
		var x := gauge.position.x + gauge.size.x * i / 20.0
		s.draw_line(Vector2(x, gauge.end.y - (9 if i % 5 == 0 else 5)), Vector2(x, gauge.end.y), Color(1, 1, 1, 0.26), 1)
	var x := gauge.position.x + gauge.size.x * minf(1.0, charge)
	s.draw_rect(Rect2(gauge.position, Vector2(x - gauge.position.x, gauge.size.y)), Color(1, 0.93, 0.8, 0.13))
	s.draw_line(Vector2(x, gauge.position.y - 5), Vector2(x, gauge.end.y + 5), DARK, 6)
	s.draw_line(Vector2(x, gauge.position.y - 5), Vector2(x, gauge.end.y + 5), HOT if at == "blown" else Color("#fff6de"), 3)
	var hint := "The box is dead. Pull it out." if at == "blown" else "Wait for the light." if at == "seat" or here < 0 else "Trip it, or wait for more."
	s.surface_label_centered_plain(hint, Rect2(box.position + Vector2(0, 114), Vector2(box.size.x, 24)), 14, Color("#f3e5d8"))
	if at == "blown" and not s.reduce_motion:
		for i in 7:
			var rise := fposmod(now * 0.00042 + i * 0.143, 1.0)
			var puff := box.position + Vector2(46 + i * 41 + 9 * sin(rise * 6 + i), 4 - rise * 84)
			s.draw_circle(puff, 6 + 15 * rise, Color(0.62, 0.55, 0.64, 0.30 * (1.0 - rise)))


# The lead swings in with the box, then the plug snaps home in the last stretch.
static func _lead(s, box: Rect2, port: Vector2, seat: float, at: String, charge: float, now: int) -> void:
	var home := smoothstep(0.62, 0.94, seat)
	var tip := port + Vector2(64, -44) * (1.0 - home)
	var from := Vector2(box.position.x + 40, box.end.y - 4)
	var sag := Vector2(lerpf(from.x, tip.x, 0.4), maxf(from.y, tip.y) + 30)
	var path := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		path.append(from.lerp(sag, u).lerp(sag.lerp(tip, u), u))
	s.draw_circle(port, 13, DARK)
	s.draw_arc(port, 13, 0, TAU, 24, Color("#b9a4c4"), 2.5)
	s.draw_polyline(path, DARK, 9)
	s.draw_polyline(path, Color("#6d5777"), 5)
	if at == "charge" and not s.reduce_motion:
		# Current runs down the lead faster as the box fills.
		for i in 4:
			var u := fposmod(now * (0.0008 + 0.0016 * charge) + i * 0.25, 1.0)
			s.draw_circle(from.lerp(sag, u).lerp(sag.lerp(tip, u), u), 3.4, PAINT[clampi(band(charge), 0, 2)])
	s.draw_circle(tip, 9, Color("#d9c8dd"))
	s.draw_circle(tip, 5, HOT if at == "blown" else Color("#ffcf5c") if home >= 1.0 else Color("#6d5777"))
	if seat > 0.9 and seat < 1.0:
		for i in 6:
			s.draw_line(port, port + Vector2.from_angle(i * TAU / 6 + 0.4) * 26 * sin(PI * (seat - 0.9) * 10), Color("#fff6de"), 2)
