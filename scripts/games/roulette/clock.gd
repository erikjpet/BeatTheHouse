extends RefCounted

# Clock the Wheel. The croupier rolls a longer ball and the player taps as it
# passes the brass marker. Each good tap narrows the slice of wheel where the
# ball should fall, and late chips can go down until the croupier calls it.
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const RACE_MSEC := 8400
const LEAD_MSEC := RACE_MSEC - Dynamics.DROP_MSEC
const CLOSE_MSEC := 650
const MARKER := PI * 0.5
const GAIN := 0.30
const SHARP_MSEC := 55
const GOOD_MSEC := 125
const HALVES := [0, 7, 4, 2, 2]
const TAIL_MSEC := 160
const HEAT := 6
const CHIP_HEAT := 2
const INK := Color("#74ead0")
const BRIGHT := Color("#fff3cf")
const BAD := Color("#ff8f7a")


# Everything on the rim is measured back from the drop, so the longer race
# joins the sealed fall without a jump.
static func plan(now: int, drop: Dictionary, before: Dictionary, step: float, last: Dictionary, count: int) -> Dictionary:
	return {
		"from": now, "drop": now + RACE_MSEC, "count": count, "winner": int(last.winning_index),
		"ball": float(drop.ball_angle), "wheel": float(drop.wheel_angle),
		"ball_speed": maxf(4.0, angle_difference(float(before.ball_angle), float(drop.ball_angle)) / step),
		"wheel_speed": angle_difference(float(before.wheel_angle), float(drop.wheel_angle)) / step,
		"lean": posmod(JsonCoerce._stable_hash("clock:%s" % last.spin_id), 1000),
	}


static func racing(clock: Dictionary, now: int) -> bool:
	return not clock.is_empty() and now < int(clock.drop)


static func open(clock: Dictionary, now: int) -> bool:
	return not clock.is_empty() and now >= int(clock.from) and now < int(clock.drop) - CLOSE_MSEC


static func ball(clock: Dictionary, now: int) -> float:
	var left := maxf(0.0, (int(clock.drop) - now) * 0.001)
	return float(clock.ball) - float(clock.ball_speed) * left - 0.5 * GAIN * left * left


static func wheel(clock: Dictionary, now: int) -> float:
	return float(clock.wheel) - float(clock.wheel_speed) * maxf(0.0, (int(clock.drop) - now) * 0.001)


static func speed(clock: Dictionary, now: int) -> float:
	return float(clock.ball_speed) + GAIN * maxf(0.0, (int(clock.drop) - now) * 0.001)


static func lap(clock: Dictionary, now: int) -> int:
	return roundi((ball(clock, now) - MARKER) / TAU)


# Milliseconds from the nearest pass. Negative is early.
static func error(clock: Dictionary, now: int) -> int:
	return roundi((ball(clock, now) - MARKER - lap(clock, now) * TAU) / speed(clock, now) * 1000.0)


# A sharp run of taps keeps the ball inside the slice. A loose one leaves the
# right width in the wrong place.
static func read(clock: Dictionary, taps: Array, green: int) -> Dictionary:
	var step := 0
	var spread := 0.0
	var good := 0
	var seen := {}
	for at in taps:
		var now := int(at)
		if not open(clock, now) or seen.has(lap(clock, now)):
			continue
		seen[lap(clock, now)] = true
		var miss := absi(error(clock, now))
		if miss <= green:
			step = mini(step + 1, HALVES.size() - 1)
			spread += float(miss) / green
			good += 1
		else:
			step = maxi(0, step - 1)
	var half := int(HALVES[step])
	var drift := roundi(half * (0.25 + 1.05 * spread / maxi(1, good))) if step > 0 else 0
	if int(clock.lean) % 2:
		drift = -drift
	return {"step": step, "half": half, "center": posmod(int(clock.winner) + drift, int(clock.count)), "laps": seen.keys()}


static func numbers(reading: Dictionary, sequence: Array) -> Array:
	var found := []
	if int(reading.get("step", 0)) > 0:
		for offset in range(-int(reading.half), int(reading.half) + 1):
			found.append(str(sequence[posmod(int(reading.center) + offset, sequence.size())]))
	return found


static func judge(eyes: Array, at: int, rect: Rect2) -> Dictionary:
	return Sight.judge(eyes, at, at + 60, rect.grow(-3), TAIL_MSEC)


static func heat(chips: int) -> int:
	return HEAT + CHIP_HEAT * chips if chips > 0 else 0


# ---- drawing -----------------------------------------------------------------
static func _at(center: Vector2, angle: float, reach: float, radius: float, tilt: float, lift: float = 0.0) -> Vector2:
	return center + Vector2(cos(angle) * reach, sin(angle) * reach * tilt - lift * sqrt(1.0 - tilt * tilt)) * radius


static func draw(s, clock: Dictionary, view: Dictionary, now: int, center: Vector2, radius: float, tilt: float, race: float, lift: float) -> void:
	var reading: Dictionary = view.reading
	var turn := wheel(clock, now)
	var pitch := TAU / int(clock.count)
	if int(reading.step) > 0:
		var from := turn + pitch * (int(reading.center) - int(reading.half))
		var span := pitch * (int(reading.half) * 2 + 1)
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for i in 25:
			var a := from + span * i / 24.0
			inner.append(_at(center, a, 0.57, radius, tilt))
			outer.append(_at(center, a, 1.0, radius, tilt, 0.03))
		var rim := outer.duplicate()
		inner.reverse()
		outer.append_array(inner)
		var pulse := 0.20 + 0.07 * sin(now * 0.009)
		s.draw_colored_polygon(outer, Color(INK, pulse))
		s.draw_polyline(rim, Color(BRIGHT, 0.9), 2.0, true)
	if not open(clock, now):
		return
	var spot := _at(center, MARKER, race, radius, tilt, lift)
	var away := error(clock, now)
	var near := clampf(1.0 - absf(away) / 420.0, 0.0, 1.0)
	var hot := absi(away) <= int(view.green)
	s.draw_circle(spot, 7.0, Color("#14101c"))
	s.draw_circle(spot, 5.0, BRIGHT if hot else INK)
	s.draw_circle(spot, 9.0 + 20.0 * (1.0 - near), Color(BRIGHT if hot else INK, 0.25 + 0.6 * near), false, 2.0, true)
	for i in view.taps.size():
		var age: int = now - int(view.taps[i])
		if age < 0 or age > 700:
			continue
		var miss := error(clock, int(view.taps[i]))
		var fade := 1.0 - age / 700.0
		var good := absi(miss) <= int(view.green)
		var word := "SHARP" if absi(miss) <= SHARP_MSEC else "GOOD" if good else "EARLY" if miss < 0 else "LATE"
		var ink := Color(INK if good else BAD, fade)
		s.draw_circle(spot, 9.0 + 30.0 * age / 700.0, ink, false, 2.0, true)
		s.surface_label_centered(word, Rect2(spot + Vector2(-50, -42 - age * 0.02), Vector2(100, 20)), 14, ink)


# The rail panel: laps heard so far, the slice and the seconds left to bet.
static func draw_panel(s, clock: Dictionary, view: Dictionary, now: int, box: Rect2, ink: Color, brass: Color) -> void:
	s.draw_rect(box, Color("#14101c"))
	s.draw_rect(box, brass, false, 1.0)
	var reading: Dictionary = view.reading
	var closed := not open(clock, now)
	var step := int(reading.step)
	var title := "TAP AS THE BALL PASSES" if step == 0 else "BET THE SLICE" if step >= 2 else "KEEP TAPPING"
	if closed:
		title = "NO MORE BETS"
	if view.caught:
		title = "CHIPS REFUSED"
	s.surface_label_centered_plain(title, Rect2(box.position + Vector2(4, 4), Vector2(box.size.x - 8, 17)), 12, BAD if closed or view.caught else ink)
	for i in 4:
		var pip := box.position + Vector2(20 + i * 17, 32)
		s.draw_circle(pip, 5.0, INK if i < step else Color("#453445"))
	var width := "%d NUMBERS" % (int(reading.half) * 2 + 1) if step > 0 else "NO READ"
	s.surface_label_centered_plain(width, Rect2(box.position + Vector2(84, 23), Vector2(box.size.x - 92, 17)), 11, INK if step > 0 else ink)
	var left := clampf(float(int(clock.drop) - CLOSE_MSEC - now) / (RACE_MSEC - CLOSE_MSEC), 0.0, 1.0)
	var bar := Rect2(box.position + Vector2(12, box.size.y - 14), Vector2(box.size.x - 24, 5))
	s.draw_rect(bar, Color("#453445"))
	s.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, 5)), BAD if left < 0.25 else INK)
