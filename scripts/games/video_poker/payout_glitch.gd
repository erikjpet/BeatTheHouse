extends RefCounted

# Two keys pressed on the beat while the machine is still counting out a win.
# Each clean pair makes it count the same money again. The picture tears a little
# more every time, and past a point nobody can see it dies and keeps the win.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const LEAD_MSEC := 900
const BEATS := 24
const HIT_MSEC := 170
const SHARP_MSEC := 75
const TIMES := [1, 1, 2, 2, 3, 3, 5, 5, 8]
const BEAT_KEY := Rect2(526, 455, 168, 56)
const KEYS := [Rect2(153, 455, 97, 56), Rect2(335, 455, 73, 56)]
# The attendant counts out anything bigger by hand.
const MOST := 25
const HEAT := 6
const HIT_HEAT := 2
const CRASH_HEAT := 8
const TEAL := Color("#6ff3d2")
const PINK := Color("#ff4fae")
const CYAN := Color("#56e0ff")
const CREAM := Color("#fff4dc")
const DARK := Color("#080a16")


static func normalized(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or not (value as Dictionary).has("start"):
		return {}
	var run: Dictionary = value
	var taps := []
	for tap: Variant in run.get("taps", []):
		if tap is Array and tap.size() >= 2:
			taps.append([clampi(int(tap[0]), 0, 1), int(tap[1])])
	return {"start": int(run.start), "taps": taps}


static func beat_at(run: Dictionary, n: int) -> int:
	var at := int(run.start) + LEAD_MSEC
	for i in n:
		at += gap(i)
	return at


static func gap(n: int) -> int:
	return maxi(330, 540 - 24 * n)


# Where the picture gives out. It is fixed when the hand is paid.
static func limit(seed_value: int, hand: int) -> float:
	return 3.7 + 6.0 * float(posmod(JsonCoerce._stable_hash("payout glitch:%d:%d" % [seed_value, hand]), 1000)) / 1000.0


# Replay every press against the beat. Letting a beat go strains the picture but
# never kills it. A press off the beat strains it most.
static func play(run: Dictionary, breaks: float, now: int) -> Dictionary:
	var next := 0
	var hits := 0
	var strain := 0.0
	var last := ""
	for tap: Array in run.taps:
		var at := int(tap[1])
		while next < BEATS and at > beat_at(run, next) + HIT_MSEC:
			strain = maxf(strain, minf(strain + 0.6, breaks - 0.05))
			next += 1
		var off := absi(at - beat_at(run, next))
		if int(tap[0]) == next % 2 and off <= HIT_MSEC:
			hits += 1
			next += 1
			last = "sharp" if off <= SHARP_MSEC else "good"
			strain += 1.0 if last == "sharp" else 1.3
		else:
			last = "miss"
			strain += 1.6
		if strain >= breaks:
			return {"hits": hits, "times": times(hits), "next": next, "last": last, "tear": 3, "dead": true}
	while next < BEATS and now > beat_at(run, next) + HIT_MSEC:
		strain = maxf(strain, minf(strain + 0.6, breaks - 0.05))
		next += 1
	var share := strain / breaks
	return {"hits": hits, "times": times(hits), "next": next, "last": last, "tear": 0 if hits == 0 else 1 if share < 0.5 else 2 if share < 0.8 else 3, "dead": false}


static func times(hits: int) -> int:
	return TIMES[mini(hits, TIMES.size() - 1)]


static func heat(hits: int, dead: bool) -> int:
	return HEAT + HIT_HEAT * hits + (CRASH_HEAT if dead else 0)


# One press in the laser is noticed. A second is caught.
static func seen(eyes: Array, taps: Array) -> Dictionary:
	var verdict := {"grade": Sight.CLEAN, "by": ""}
	for tap: Array in taps:
		for eye: Dictionary in eyes:
			if Sight.covers(eye, int(tap[1]), KEYS[int(tap[0])]):
				verdict = {"grade": Sight.CAUGHT if verdict.grade == Sight.NOTICED else Sight.NOTICED, "by": eye.name}
				if verdict.grade == Sight.CAUGHT:
					return verdict
				break
	return verdict


# Rings close on the key that has the next beat.
static func draw_keys(s, view: Dictionary, now: int) -> void:
	for ahead in 2:
		var n := int(view.next) + ahead
		if n >= BEATS:
			continue
		var key: Rect2 = KEYS[n % 2]
		var left := beat_at(view.run, n) - now
		var span := 620.0 if ahead == 0 else 900.0
		if left > span:
			continue
		var reach := maxf(0.0, left / span)
		var ink := CREAM if absi(left) <= SHARP_MSEC else TEAL
		var fade := (1.0 - reach) if ahead == 0 else 0.35 * (1.0 - reach)
		s.draw_rect(key.grow(3 + 30 * reach), Color(ink, fade), false, 3.0 if ahead == 0 else 1.5)
		if ahead == 0:
			s.draw_rect(BEAT_KEY.grow(3 + 12 * reach), Color(ink, fade), false, 3)
			if absi(left) <= HIT_MSEC:
				s.draw_rect(key.grow(2), Color(ink, 0.26))
				s.draw_rect(BEAT_KEY.grow(2), Color(ink, 0.26))
	if not view.run.taps.is_empty():
		var tap: Array = view.run.taps.back()
		var age := now - int(tap[1])
		if age >= 0 and age < 260:
			var good: bool = view.last != "miss"
			s.draw_rect(KEYS[int(tap[0])].grow(3 + age * 0.09), Color(CREAM if view.last == "sharp" else TEAL if good else PINK, 1.0 - age / 260.0), false, 4.0)


# The glass coming apart. The amount climbs in the middle of it.
static func draw_glass(s, view: Dictionary, glass: Rect2, amount: String, now: int, still: bool) -> void:
	var tear := int(view.tear)
	var frame := 0 if still else int(now / 70.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = frame * 131 + int(view.hits) * 977
	s.draw_rect(glass, Color(DARK, 0.30 + 0.10 * tear))
	for i in 3 + tear * 7:
		var y := rng.randf_range(glass.position.y, glass.end.y - 14)
		var tall := rng.randf_range(2, 5 + tear * 4)
		var shift := rng.randf_range(-1, 1) * tear * 22.0
		var ink: Color = [CYAN, PINK, CREAM, DARK][rng.randi_range(0, 3)]
		var left := clampf(glass.position.x + shift, glass.position.x, glass.end.x)
		s.draw_rect(Rect2(left, y, minf(glass.size.x * rng.randf_range(0.3, 1.0), glass.end.x - left), tall), Color(ink, 0.10 + 0.07 * tear))
	var c := glass.get_center()
	var pop := 0.0
	if not view.run.taps.is_empty():
		pop = maxf(0.0, 1.0 - (now - int(view.run.taps.back()[1])) / 200.0)
	var split := 0.0 if still else tear * 2.0 + pop * 5.0
	var plate := Rect2(c - Vector2(190, 46), Vector2(380, 92))
	s.draw_rect(plate, Color(DARK, 0.86))
	s.draw_rect(plate, Color([TEAL, TEAL, CREAM, PINK][tear], 0.8), false, 2.0)
	var box := Rect2(plate.position + Vector2(0, 4), Vector2(270, 60))
	var size := 38 + int(8 * pop)
	s.surface_label_centered(amount, Rect2(box.position - Vector2(split, 0), box.size), size, Color(CYAN, 0.6))
	s.surface_label_centered(amount, Rect2(box.position + Vector2(split, 0), box.size), size, Color(PINK, 0.6))
	s.surface_label_centered(amount, box, size, CREAM)
	s.surface_label_centered("x%d" % int(view.times), Rect2(plate.end.x - 116, plate.position.y + 4, 110, 60), 40 + int(10 * pop), [TEAL, TEAL, CREAM, PINK][tear])
	var word: String = ["TAP GLITCH ON THE BEAT", "HOLDING STEADY", "TEARING", "ABOUT TO GO"][tear]
	s.surface_label_centered_plain(word, Rect2(plate.position + Vector2(0, 64), Vector2(380, 22)), 14, [CREAM, TEAL, CREAM, PINK][tear])


# What a dead machine shows until the next deal.
static func draw_dead(s, glass: Rect2, now: int) -> void:
	s.draw_rect(glass, Color("#0b1240"))
	for i in 9:
		s.draw_rect(Rect2(glass.position + Vector2(0, posmod(int(now * 0.05) + i * 31, int(glass.size.y) - 3)), Vector2(glass.size.x, 2)), Color(CYAN, 0.10))
	var c := glass.get_center()
	s.surface_label_centered("PAYOUT ERROR", Rect2(c - Vector2(230, 46), Vector2(460, 54)), 42, CREAM)
	s.surface_label_centered("CALL ATTENDANT", Rect2(c + Vector2(-230, 12), Vector2(460, 30)), 20, PINK if int(now / 360.0) % 2 else CYAN)
