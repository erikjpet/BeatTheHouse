extends RefCounted

# What the claw's two cheats look like: the service relay with its breaker
# gauge, the handle for leaning on the cabinet, live current in the claw and
# the camera that films both.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Cheats := preload("res://scripts/games/claw_machine/claw_cheats.gd")
const Motion := preload("res://scripts/games/claw_machine/claw_motion.gd")
const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const Cabinet := preload("res://scripts/games/claw_machine/claw_cabinet_geometry.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
const FALL_MSEC := 460
const TELL_MSEC := 430
const HANDLE := Rect2(4, 156, 16, 79)
const GAUGE := Rect2(145, 321, 108, 40)
const SAFE := Color("#76dfd1")
const WARM := Color("#f2c378")
const HOT := Color("#ff5f75")
const ARC := Color("#bff6ff")
const INK := Color("#131521")
const CREAM := Color("#ffdfa4")


static func art() -> GDScript:
	return load("res://scripts/games/claw_machine/claw_machine_art.gd")


static func heat_paint(level: float) -> Color:
	return SAFE.lerp(WARM, smoothstep(0.35, 0.65, level)) if level < 0.65 else WARM.lerp(HOT, smoothstep(0.65, 0.9, level))


# --- In the cabinet ---

# Leaning shakes the tray harder as the alarm comes closer.
static func rattle(s, msec: int, index: int) -> Vector2:
	if s.reduce_motion:
		return Vector2.ZERO
	var force := 0.5 + 1.3 * smoothstep(300.0, Cheats.ALARM_MSEC, float(msec))
	return Vector2(sin(msec * 0.031 + index * 2.1), 0.5 * sin(msec * 0.043 + index)) * force


static func fall(s, item: Variant, edge: Vector2, msec: int, home: Vector2i, markers: bool) -> void:
	if msec < 0 or msec >= FALL_MSEC:
		return
	var Art = art()
	var from: Vector2 = Art.bed(edge.x, edge.y)
	Art.fall_into_chute(s, item, from, Cabinet.depth_scale(Art.depth_at_floor(from)), float(msec) / FALL_MSEC, home, markers)


# Prizes already over the edge when the cabinet came down keep falling.
static func falls(s, m: Dictionary, now: int, markers: bool) -> void:
	for drop: Dictionary in m.get("cheat_fx", {}).get("falls", []):
		fall(s, drop.item, Vector2(drop.x, drop.y), now - int(drop.at), Variants.home(m), markers)


# A weak grip shivers before it goes, so a quick hand can close the relay.
static func shiver(s, m: Dictionary, now: int) -> Vector2:
	var weak := Motion.weak_point(m)
	if weak < 0.0 or m.has("drop_at"):
		return Vector2.ZERO
	var left := Motion.moment(m, weak) - now
	if left < 0 or left > TELL_MSEC:
		return Vector2.ZERO
	var near := 1.0 - float(left) / TELL_MSEC
	var sag := Vector2(0, 5.0 * near) if not Motion.relay_on(m) else Vector2.ZERO
	return sag if s.reduce_motion else sag + Vector2(sin(now * 0.075) * 2.6 * near, 0)


# Current runs down the cable and jumps between the fingers.
static func current(s, m: Dictionary, now: int, grip: Vector2, rail_x: float) -> void:
	var level := clampf(Cheats.load_at(m, now), 0.0, 1.0)
	var paint := ARC.lerp(heat_paint(level), 0.35 + 0.45 * level)
	var top := Vector2(rail_x, Cabinet.RAIL_FRONT_Y)
	var beat := 0 if s.reduce_motion else now / 45
	for strand in 2:
		var line := PackedVector2Array()
		for i in 9:
			var at := top.lerp(grip - Vector2(0, 26), i / 8.0)
			var kick := 0.0 if i == 0 or i == 8 else sin(i * 2.7 + beat * (1.9 + strand)) * (2.0 + 3.5 * level)
			line.append(at + Vector2(kick, 0))
		s.draw_polyline(line, Color(paint, 0.30), 4.0)
		s.draw_polyline(line, Color(ARC, 0.85), 1.2)
	for ring in [[20.0, 0.10], [13.0, 0.20], [7.0, 0.30]]:
		s.draw_circle(grip, float(ring[0]) * (1.0 + 0.25 * level), Color(paint, float(ring[1])))
	for i in 3 + int(4 * level):
		var way := Vector2.from_angle(i * 2.4 + beat * 0.9)
		s.draw_line(grip + way * 9, grip + way * (14 + 7 * level * absf(sin(beat * 1.3 + i))), Color(ARC, 0.9), 1.4)


# --- On the cabinet ---

static func _price(s, state: Dictionary, heat: int, at: Rect2) -> void:
	var deadly := int(state.shown_heat) + heat >= 100
	art().label(s, "+%d HEAT" % heat, at, 9, HOT if deadly else WARM)


static func relay_box(s, state: Dictionary, m: Dictionary, skin: Dictionary, ready: bool) -> void:
	var Art = art()
	var box: Rect2 = Cheats.RELAY
	var on := Motion.relay_on(m)
	var dead := Cheats.relay(m).has("dead")
	Art.plate(s, box, skin.enamel.darkened(0.15) if on or ready else skin.shadow, SAFE if on or ready else skin.metal)
	# A knife switch: up and open, or down across both contacts.
	Art.box(s, 246, 406, 18, 22, INK)
	for y: float in [408.0, 423.0]:
		Art.box(s, 253, y, 4, 3, skin.metal)
	s.draw_line(Vector2(255, 424), Vector2(255, 409) if on else Vector2(263, 412), HOT if dead else CREAM, 4)
	s.draw_circle(Vector2(255, 409) if on else Vector2(263, 412), 3, HOT)
	var words := "DEAD" if dead else "LET GO" if on else "HOLD" if ready else "RELAY"
	Art.label(s, words, Rect2(265, 402, 56, 14), 11 if words != "LET GO" else 10, HOT if dead else CREAM)
	if dead or on or not Cheats.relay(m).is_empty():
		return
	if state.disabled_cheats:
		Art.label(s, "LOCKED", Rect2(265, 416, 56, 13), 9, skin.metal)
	else:
		_price(s, state, state.relay_heat, Rect2(265, 416, 56, 13))
	if ready:
		s.draw_rect(box.grow(1), SAFE, false, 2)


# The breaker fills while the relay is closed and drains while it is open.
static func breaker(s, m: Dictionary, now: int) -> void:
	if Cheats.relay(m).is_empty():
		return
	var level := clampf(Cheats.load_at(m, now), 0.0, 1.0)
	for i in 8:
		var cell := Rect2(267 + i * 6.5, 419, 5, 9)
		s.draw_rect(cell, heat_paint((i + 1) / 8.0) if level * 8.0 > i else INK)
	if Motion.relay_on(m) and level > 0.72 and posmod(now / 90, 2) == 0:
		s.draw_rect(Cheats.RELAY.grow(1), HOT, false, 2)


static func lean_handle(s, state: Dictionary, m: Dictionary, skin: Dictionary, open: bool) -> void:
	var Art = art()
	var left := Cheats.LEANS - int(m.get("leans", 0))
	var leaning := Cheats.leaning(m)
	var ready := open and (left > 0 or leaning)
	Art.plate(s, HANDLE, skin.shadow, SAFE if ready else skin.metal)
	Art.box(s, 6, 168, 9, 49, INK)
	var push := 4 if leaning else 0
	Art.box(s, 4 + push, 171, 7, 40, Color("#b2c8c3"))
	Art.box(s, 4 + push, 175, 2, 32, CREAM)
	Art.label(s, "ROCK", Rect2(1, 221, 23, 12), 8, CREAM)
	if not ready:
		return
	if not leaning:
		_price(s, state, state.lean_heat, Rect2(0, 236, 50, 12))
	for i in Cheats.LEANS:
		s.draw_circle(Vector2(6 + i * 6, 162), 2, SAFE if i < left else INK)
	Art.hit(s, Art.TRAY, "claw_rock")


# A spirit level on the shelf. The needle has to stay out of the red.
static func lean_gauge(s, m: Dictionary, now: int) -> void:
	if not Cheats.leaning(m):
		return
	var Art = art()
	var msec := now - int(m.lean_at)
	var danger := msec >= Cheats.RED_MSEC
	Art.plate(s, GAUGE, INK, HOT if danger else Color("#b68554"))
	Art.label(s, "SET IT DOWN" if danger else "LEANING", Rect2(GAUGE.position + Vector2(3, 3), Vector2(102, 13)), 11, HOT if danger else SAFE)
	var track := Rect2(GAUGE.position + Vector2(7, 20), Vector2(94, 12))
	var red := track.size.x * Cheats.RED_MSEC / Cheats.ALARM_MSEC
	s.draw_rect(track, Color("#2c4650"))
	s.draw_rect(Rect2(track.position + Vector2(red, 0), Vector2(track.size.x - red, 12)), Color("#8c2f45"))
	var fill := track.size.x * clampf(float(msec) / Cheats.ALARM_MSEC, 0.0, 1.0)
	s.draw_rect(Rect2(track.position, Vector2(fill, 12)), Color(HOT if danger else SAFE, 0.75))
	s.draw_rect(Rect2(track.position + Vector2(fill - 1.5, -3), Vector2(3, 18)), CREAM)


# The part of the cabinet a hand is on. It turns red under the laser.
static func _spot(s, spot: Rect2, seen: bool, now: int) -> void:
	var paint := HOT if seen else SAFE
	var box := spot.grow(1.5 + (0.0 if s.reduce_motion else 1.5 * sin(now * 0.012)))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := box.position + box.size * corner
		var inward := Vector2(1 - 2 * corner.x, 1 - 2 * corner.y)
		s.draw_line(at, at + Vector2(12 * inward.x, 0), paint, 2.5)
		s.draw_line(at, at + Vector2(0, 12 * inward.y), paint, 2.5)


static func overlay(s, state: Dictionary, m: Dictionary, now: int) -> void:
	breaker(s, m, now)
	lean_gauge(s, m, now)
	var watchers: Array = state.get("eyes", [])
	if state.disabled_cheats or watchers.is_empty():
		return
	var working := Cheats.leaning(m) or Motion.relay_on(m)
	if working:
		var spot: Rect2 = Cheats.SHOULDER if Cheats.leaning(m) else Cheats.RELAY
		_spot(s, spot, Sight.watching(watchers, now, spot), now)
	# The beam stays faint until there is something for it to catch.
	Sight.draw(s, watchers, now, 1.0 if working else 0.42 if m.phase in ["aim", "lift", "carry"] else 0.22)
	var fx: Dictionary = m.get("cheat_fx", {})
	if fx.is_empty():
		return
	var age := now - int(fx.at)
	if str(fx.cue) in ["cheat_breaker", "cheat_crash"] and age >= 0 and age < 620:
		var out := 1.0 - smoothstep(0.0, 620.0, float(age))
		s.draw_rect(Rect2(25, Cabinet.GLASS_TOP, 380, 303 - Cabinet.GLASS_TOP), Color(0.02, 0.01, 0.05, 0.62 * out))
		if age < 130 and not s.reduce_motion:
			s.draw_rect(Rect2(25, Cabinet.GLASS_TOP, 380, 303 - Cabinet.GLASS_TOP), Color(1.0, 0.95, 0.75, 0.5 * (1.0 - age / 130.0)))
		var from: Vector2 = Cheats.RELAY.get_center() if fx.cue == "cheat_breaker" else Vector2(215, 300)
		for i in 12:
			var way := Vector2.from_angle(-PI * (i + 0.5) / 12.0)
			var reach := 70.0 * sqrt(age / 620.0) * (0.6 + 0.08 * posmod(i * 5, 7))
			var tip := from + way * reach + Vector2(0, 60.0 * pow(age / 620.0, 2))
			s.draw_line(tip - way * 6.0 * out, tip, Color(WARM, out), 2.0)
	Sight.stamp(s, fx, Vector2(215, 176), age, 26)
