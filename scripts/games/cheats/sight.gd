extends RefCounted

# One set of eyes for every table. A dealer throws a soft cone of light and a
# ceiling camera throws a neon laser. The art and the judge sample the same
# sweep, so the light on the felt is exactly what counts.
const DEALER := "dealer"
const CAMERA := "camera"
const CLEAN := "clean"
const NOTICED := "noticed"
const CAUGHT := "caught"
const STAMP_MSEC := 1150
const GRADES := {CLEAN: "perfect", NOTICED: "partial", CAUGHT: "blown"}
const PAINT := {CLEAN: Color("#74ead0"), NOTICED: Color("#f2c378"), CAUGHT: Color("#ff5f75")}
const LASER := Color("#ff3fa8")
const LASER_CORE := Color("#ffd6f0")
const LAMP := Color("#ffcf82")
const CAMERA_ROOMS := ["high", "boss"]


# `span` is the strip of table this eye sweeps and `floor_y` is where its light
# lands. Higher alert means a quicker, wider sweep that rests off the table less.
static func dealer(name: String, eyes: Vector2, span: Vector2, floor_y: float, key: String, alert: int = 0) -> Dictionary:
	return _eye(DEALER, name, eyes, span, floor_y, key, alert, 6200, 0.27, 46.0)


static func camera(lens: Vector2, span: Vector2, floor_y: float, key: String, alert: int = 0) -> Dictionary:
	return _eye(CAMERA, "The camera", lens, span, floor_y, key, alert, 5200, 0.20, 27.0)


static func _eye(kind: String, name: String, origin: Vector2, span: Vector2, floor_y: float, key: String, alert: int, period: int, away: float, half: float) -> Dictionary:
	alert = clampi(alert, 0, 8)
	return {
		"kind": kind, "name": name, "origin": origin, "left": span.x, "right": span.y, "floor": floor_y,
		"period": roundi(period * (1.0 - 0.055 * alert)), "away": away - 0.017 * alert,
		"half": half + 2.5 * alert, "alert": alert,
		"offset": posmod(JsonCoerce._stable_hash("sight:%s:%s:%s" % [kind, name, key]), 9973),
	}


# Heat changes how fast an eye sweeps. Keep the light where it was when the
# change happened, so it never jumps under the player's hand.
static func carry(before: Array, after: Array, at: int) -> Dictionary:
	var offsets := {}
	for i in mini(before.size(), after.size()):
		var old: Dictionary = before[i]
		var beat := float(posmod(at + int(old.offset), int(old.period))) / float(old.period)
		offsets[str(after[i].kind)] = posmod(roundi(beat * int(after[i].period)) - at, int(after[i].period))
	return offsets


static func resume(eyes: Array, offsets: Dictionary) -> Array:
	for eye: Dictionary in eyes:
		if offsets.has(eye.kind):
			eye.offset = int(offsets[eye.kind])
	return eyes


# House rules decide which rooms film the tables. A watched pit adds a camera
# anywhere, because someone upstairs has already picked this game.
static func filmed(run: RunState, environment: Dictionary) -> bool:
	var security: Variant = environment.get("security_profile", {})
	if security is Dictionary and str(security.get("strictness", "")) in CAMERA_ROOMS:
		return true
	return run != null and bool(run.pit_boss_watch_status(environment).get("watched", false))


# x is where the light rests on the table. y is how open the eye is, from 0
# (looking away) to 1.
static func look(eye: Dictionary, now: int) -> Vector2:
	var beat := float(posmod(now + int(eye.offset), int(eye.period))) / float(eye.period)
	var swing := (1.0 - float(eye.away)) * 0.5
	var along := 0.0
	var open := 0.0
	if beat < swing:
		along = smoothstep(swing * 0.10, swing * 0.88, beat)
		open = smoothstep(0.0, 0.045, beat)
	elif beat < swing * 2.0:
		along = 1.0 - smoothstep(swing * 1.12, swing * 1.90, beat)
		open = 1.0 - smoothstep(swing * 2.0 - 0.045, swing * 2.0, beat)
	return Vector2(lerpf(eye.left, eye.right, along), open)


static func covers(eye: Dictionary, now: int, target: Rect2) -> bool:
	var at := look(eye, now)
	return at.y > 0.5 and at.x + float(eye.half) > target.position.x and at.x - float(eye.half) < target.end.x


static func watching(eyes: Array, now: int, target: Rect2) -> bool:
	for eye: Dictionary in eyes:
		if covers(eye, now, target):
			return true
	return false


# A hand on the target between start and finish is caught in the light. Light
# that arrives just after finds the evidence, which is noticed.
static func judge(eyes: Array, start: int, finish: int, target: Rect2, tail: int) -> Dictionary:
	for moment in range(start, finish + maxi(0, tail) + 1, 20):
		for eye: Dictionary in eyes:
			if covers(eye, moment, target):
				return {"grade": CAUGHT if moment <= finish else NOTICED, "by": eye.name, "at": moment}
	return {"grade": CLEAN, "by": "", "at": finish}


# Milliseconds of clear table left at the target, up to a limit.
static func clear_for(eyes: Array, now: int, target: Rect2, limit: int = 1500) -> int:
	for step in range(0, limit, 40):
		if watching(eyes, now + step, target):
			return step
	return limit


static func draw(s, eyes: Array, now: int, strength: float = 1.0) -> void:
	for eye: Dictionary in eyes:
		if eye.kind == CAMERA:
			_draw_camera(s, eye, look(eye, now), strength)
		else:
			_draw_dealer(s, eye, look(eye, now), strength)


static func _draw_dealer(s, eye: Dictionary, at: Vector2, strength: float) -> void:
	if at.y <= 0.02:
		return
	var origin: Vector2 = eye.origin
	var half := float(eye.half)
	var level := at.y * strength
	var tint := LAMP.lerp(PAINT[CAUGHT], clampf(int(eye.alert) / 8.0, 0.0, 0.62))
	var foot := Vector2(at.x, eye.floor)
	for layer in 3:
		var reach := 1.0 - 0.24 * layer
		s.draw_polygon([origin + Vector2(-4, 0), origin + Vector2(4, 0), foot + Vector2(half * reach, 0), foot - Vector2(half * reach, 0)],
			[Color(tint, 0.13 * level), Color(tint, 0.13 * level), Color(tint, 0.055 * level), Color(tint, 0.055 * level)])
	_pool(s, foot, Vector2(half, half * 0.32), Color(tint, 0.20 * level))
	_pool(s, foot, Vector2(half * 0.62, half * 0.19), Color(tint, 0.18 * level))
	var ring := _ellipse(foot, Vector2(half, half * 0.32))
	ring.append(ring[0])
	s.draw_polyline(ring, Color(tint, 0.62 * level), 1.4, true)


static func _draw_camera(s, eye: Dictionary, at: Vector2, strength: float) -> void:
	var origin: Vector2 = eye.origin
	var foot := Vector2(at.x, eye.floor)
	var half := float(eye.half)
	var level := at.y * strength
	if level > 0.02:
		var left := foot - Vector2(half, 0)
		var right := foot + Vector2(half, 0)
		s.draw_colored_polygon([origin, right, left], Color(LASER, 0.055 * level))
		for ray: Vector2 in [left, right]:
			s.draw_line(origin, ray, Color(LASER, 0.16 * level), 5.0, true)
			s.draw_line(origin, ray, Color(LASER, 0.72 * level), 1.6, true)
		for width: float in [9.0, 4.5, 1.6]:
			s.draw_line(left, right, Color(LASER if width > 2.0 else LASER_CORE, (0.16 if width > 5.0 else 0.42 if width > 2.0 else 0.95) * level), width, true)
		for end: Vector2 in [left, right]:
			s.draw_circle(end, 2.6, Color(LASER_CORE, 0.9 * level))
	# The housing turns with the beam and keeps a tally light when it looks away.
	var aim := (foot - origin).normalized()
	var side := Vector2(-aim.y, aim.x)
	s.draw_line(origin - Vector2(0, 12), origin - Vector2(0, 4), Color("#302b3a"), 4.0)
	s.draw_colored_polygon([origin - aim * 11 - side * 6, origin - aim * 11 + side * 6, origin + aim * 6 + side * 5, origin + aim * 6 - side * 5], Color("#4b4559"))
	s.draw_colored_polygon([origin - aim * 10 - side * 4, origin - aim * 10 + side * 1, origin + aim * 5 + side * 1, origin + aim * 5 - side * 4], Color("#6e6680"))
	s.draw_circle(origin + aim * 6, 4.0, Color("#17131f"))
	s.draw_circle(origin + aim * 6, 2.4, LASER.lerp(LASER_CORE, at.y))


static func _ellipse(center: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * half)
	return points


static func _pool(s, center: Vector2, half: Vector2, color: Color) -> void:
	s.draw_colored_polygon(_ellipse(center, half), color)


# The table answers in one word. `age` runs from the moment it was decided.
static func stamp(s, verdict: Dictionary, center: Vector2, age: int, size: int = 30) -> void:
	if verdict.is_empty() or age < 0 or age >= STAMP_MSEC:
		return
	var t := float(age) / STAMP_MSEC
	var fade := 1.0 - smoothstep(0.72, 1.0, t)
	var pop := 1.0 + 0.42 * (1.0 - smoothstep(0.0, 0.11, t))
	var grade := str(verdict.get("grade", CLEAN))
	var paint: Color = PAINT.get(grade, PAINT[CLEAN])
	var word := grade.to_upper()
	var box := Rect2(center - Vector2(150, 20), Vector2(300, 40))
	for shift: Vector2 in [Vector2(0, 3), Vector2(2, 2), Vector2(-2, 2)]:
		s.surface_label_centered_plain(word, Rect2(box.position + shift, box.size), roundi(size * pop), Color(0.03, 0.02, 0.06, 0.8 * fade))
	s.surface_label_centered_plain(word, box, roundi(size * pop), Color(paint, fade))
	var note := ""
	var heat := int(verdict.get("heat", 0))
	if grade != CLEAN and not str(verdict.get("by", "")).is_empty():
		note = "%s saw that" % verdict.by
	if heat > 0:
		note += ("   +%d Heat" if not note.is_empty() else "+%d Heat") % heat
	if not note.is_empty():
		var tag := Rect2(center + Vector2(-110, 19), Vector2(220, 19))
		s.draw_rect(tag, Color(0.04, 0.03, 0.08, 0.78 * fade))
		s.surface_label_centered_plain(note, tag, 12, Color(paint, fade))
	if grade == CLEAN:
		for i in 10:
			var spoke := Vector2.from_angle(TAU * i / 10.0 + 0.3)
			var from := center + spoke * Vector2(74, 24) * (0.7 + t)
			s.draw_line(from, from + spoke * 10.0 * (1.0 - t), Color(paint, 0.8 * fade), 2.0, true)
