extends RefCounted

# The bet on the felt, close enough to touch. Before the deal its arrows set the
# wager. After the deal the same arrows slip chips on or off, and the dealer
# must not see it. Every table with a locked bet uses this one stack.
const Trim := preload("res://scripts/games/salon_trim.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const SLIDE_MSEC := 240
const TAIL_MSEC := 160
const FLY_MSEC := 460
const REACH := Vector2(44, 26)
const DISC := Vector2(15, 5.6)
const LIFT := 3.6
const COLUMN := 5


# A locked bet can be shaved to half or built to double, one move at a time.
static func steps(base: int) -> Array[int]:
	var found: Array[int] = []
	for share: float in [0.5, 1.0, 1.5, 2.0]:
		var amount := maxi(1, ceili(base * share))
		if amount not in found:
			found.append(amount)
	return found


# The amount after one move, or the same amount when the stack will not go there.
static func after(base: int, amount: int, direction: int) -> int:
	var ladder := steps(base)
	var at := ladder.find(amount)
	if at < 0:
		at = ladder.find(base)
	return ladder[clampi(at + signi(direction), 0, ladder.size() - 1)]


static func zone(at: Vector2) -> Rect2:
	return Rect2(at - REACH * 0.5, REACH)


static func age(s, fx: Dictionary) -> int:
	return s.surface_age_msec(int(fx.at), FLY_MSEC) if fx.has("at") else FLY_MSEC


# `view` holds amount, up and down (the amounts each arrow leads to), live (the
# bet is locked, so moving chips is a cheat), lit, heat, target and fx.
static func draw(s, view: Dictionary, at: Vector2, action: String, chips: Array, colors: Callable) -> void:
	var fx: Dictionary = view.get("fx", {})
	var since := age(s, fx)
	var amount := int(view.amount)
	if since < FLY_MSEC and not fx.get("caught", false) and int(fx.to) > int(fx.from):
		amount = int(fx.from)
	var discs := breakdown(amount, chips)
	var target := int(view.get("target", 0))
	for i in discs.size():
		_disc(s, _seat(at, i, discs.size()), colors.call(discs[i]), 1.0)
	if target > int(view.amount):
		# The count wants more than this. Chalk in the chips it is asking for.
		for i in range(discs.size(), breakdown(target, chips).size()):
			_ring(s, _seat(at, i, breakdown(target, chips).size()), Color(Trim.GOLD, 0.75))
	if since < FLY_MSEC:
		_fly(s, fx, at, since, discs.size(), colors)
	var paint: Color = Trim.MINT
	if view.get("live", false):
		paint = Sight.PAINT[Sight.CAUGHT if view.get("lit", false) else Sight.CLEAN]
	for direction: int in [-1, 1]:
		var goes := int(view.down if direction < 0 else view.up)
		var open := goes != int(view.amount) and goes > 0
		var box := Rect2(at + Vector2(48 if direction > 0 else -84, -14), Vector2(36, 24))
		var wanted := target > 0 and signi(target - int(view.amount)) == direction
		var hover: bool = s.surface_region_hovered(action, direction) or s.surface_has_button_focus(action, direction)
		Trim.key(s, box, "%s%d" % ["+" if direction > 0 else "-", absi(goes - int(view.amount))] if open else "·", Trim.GOLD if wanted and not view.get("lit", false) else paint, open, wanted, hover)
		if open:
			s.surface_add_focusable_hit(box, action, direction)


# Largest chips on the bottom, as a dealer would cut them.
static func breakdown(amount: int, chips: Array) -> Array[int]:
	var values := chips.duplicate()
	values.sort()
	values.reverse()
	var left := maxi(0, amount)
	var found: Array[int] = []
	for value: int in values:
		while left >= value and found.size() < COLUMN * 3:
			found.append(value)
			left -= value
	if found.is_empty() and amount > 0:
		found.append(int(chips.min()) if not chips.is_empty() else 1)
	return found


static func _seat(at: Vector2, i: int, count: int) -> Vector2:
	var columns := ceili(count / float(COLUMN))
	return at + Vector2((i / COLUMN - (columns - 1) * 0.5) * (DISC.x * 2.0 + 2.0), -(i % COLUMN) * LIFT)


static func _oval(center: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 20:
		points.append(center + Vector2.from_angle(TAU * i / 20.0) * half)
	return points


static func _disc(s, at: Vector2, color: Color, alpha: float) -> void:
	s.draw_colored_polygon(_oval(at + Vector2(0, LIFT), DISC), Color(color.darkened(0.62), alpha))
	s.draw_colored_polygon(_oval(at, DISC), Color(color, alpha))
	for i in 6:
		var spoke := Vector2.from_angle(TAU * i / 6.0 + 0.3) * DISC
		s.draw_line(at + spoke * 0.72, at + spoke * 0.96, Color(Trim.IVORY, alpha), 2.2, true)
	s.draw_colored_polygon(_oval(at, DISC * 0.58), Color(color.lightened(0.22), alpha))


static func _ring(s, at: Vector2, color: Color) -> void:
	var line := _oval(at, DISC)
	for i in range(0, line.size(), 2):
		s.draw_line(line[i], line[i + 1], color, 1.4, true)


# The moved chip leaves the hand low and quick. A caught one is flicked back.
static func _fly(s, fx: Dictionary, at: Vector2, age: int, height: int, colors: Callable) -> void:
	var adding := int(fx.to) > int(fx.from)
	var t := clampf(age / float(SLIDE_MSEC), 0.0, 1.0)
	var after_slide := clampf((age - SLIDE_MSEC) / float(FLY_MSEC - SLIDE_MSEC), 0.0, 1.0)
	var hand := at + Vector2(26, 62)
	var top := at - Vector2(0, mini(height, COLUMN) * LIFT)
	var ease := 1.0 - pow(1.0 - t, 2.4)
	var spot := hand.lerp(top, ease) if adding else top.lerp(hand, ease)
	if fx.get("caught", false):
		spot = hand.lerp(top, ease * 0.7).lerp(hand + Vector2(70, 10), after_slide)
	var color: Color = colors.call(absi(int(fx.to) - int(fx.from)))
	if t < 1.0 or fx.get("caught", false):
		for i in 3:
			s.draw_line(spot + Vector2(-6 + i * 6, 8), spot + Vector2(-6 + i * 6, 8) + (hand - top).normalized() * 16.0 * (1.0 - t) * (1 if adding else -1), Color(Trim.IVORY, 0.4 * (1.0 - t)), 1.4, true)
		_disc(s, spot - Vector2(0, 14.0 * sin(PI * t)), color, 1.0 - 0.8 * after_slide)
	elif after_slide < 1.0 and adding:
		_ring(s, top, Color(Trim.MINT, 1.0 - after_slide))
