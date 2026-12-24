extends RefCounted

# Weld one HOLD contact shut. The button never comes back up, so that card stays
# on the glass deal after deal. The machine still deals from a full deck and
# checks every hand it shows. The same card twice in one hand is a fault.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const LAP_MSEC := 1180
const SHARP_MSEC := 58
const GOOD_MSEC := 125
const TAIL_MSEC := 160
const SHARP_DEALS := 8
const GOOD_DEALS := 3
const HEAT := 9
const MISS_HEAT := 4
const DEAL_HEAT := 3
const FAULT_HEAT := 6
const HOT := Color("#8ff4ff")
const CORE := Color("#f4feff")
const COPPER := Color("#ffb05c")
const DARK := Color("#090b18")


static func normalized(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or not (value as Dictionary).has("slot"):
		return {}
	var weld: Dictionary = value
	return {"slot": clampi(int(weld.slot), -1, 4), "at": int(weld.get("at", 0))}


static func jam(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or typeof((value as Dictionary).get("card")) != TYPE_DICTIONARY:
		return {}
	var stuck: Dictionary = value
	if int(stuck.get("deals", 0)) <= 0:
		return {}
	return {
		"slot": clampi(int(stuck.get("slot", 0)), 0, 4), "from": int(stuck.get("from", 0)), "deals": int(stuck.deals),
		"card": {"rank": int(stuck.card.get("rank", 0)), "suit": int(stuck.card.get("suit", 0))},
	}


# Where each hand and card sits on the glass. The judge and the art share it.
static func lane(hand: int, count: int) -> Rect2:
	if count == 2:
		return Rect2(389 + hand * 250, 172, 242, 165)
	if count == 3:
		return Rect2(514, 258, 242, 99) if hand == 2 else Rect2(389 + hand * 250, 156, 242, 99)
	return Rect2(390, 161, 490, 191)


static func card_rect(at: Rect2, count: int, slot: int) -> Rect2:
	var gap := 9.0 if count == 1 else 5.0
	var size := Vector2(82, 116) if count == 1 else Vector2(41, 58) if count == 2 else Vector2(41, 51)
	var title := 19.0 if count == 3 else 27.0
	return Rect2(Vector2(at.get_center().x - 2.5 * size.x - 2 * gap + slot * (size.x + gap), at.position.y + title + (at.size.y - title - size.y - 20) * 0.5), size)


# Each slot has its contact in a different place around the lamp.
static func contact(slot: int) -> float:
	return [0.72, 0.31, 0.56, 0.84, 0.43][clampi(slot, 0, 4)]


static func spark(weld: Dictionary, now: int) -> float:
	return fposmod(float(now - int(weld.at)) / LAP_MSEC, 1.0)


# Milliseconds between the press and the nearest pass over the contact.
static func error(weld: Dictionary, now: int) -> int:
	return roundi((fposmod(spark(weld, now) - contact(int(weld.slot)) + 0.5, 1.0) - 0.5) * LAP_MSEC)


# How many deals the joint survives. A miss blows the fuse and holds nothing.
static func deals(weld: Dictionary, now: int, green: Vector2) -> int:
	var off := absi(error(weld, now))
	return SHARP_DEALS if off <= int(green.x) else GOOD_DEALS if off <= int(green.y) else 0


static func applies(stuck: Dictionary, hand_number: int) -> bool:
	return not stuck.is_empty() and hand_number > int(stuck.from)


static func shown(hand: Array, stuck: Dictionary, hand_number: int) -> Array:
	if not applies(stuck, hand_number) or hand.size() <= int(stuck.slot):
		return hand
	var cards := hand.duplicate(true)
	cards[int(stuck.slot)] = stuck.card.duplicate()
	return cards


# Slots that show the welded card a second time.
static func twins(hand: Array, stuck: Dictionary) -> Array:
	var found := []
	for i in hand.size():
		if i != int(stuck.slot) and int(hand[i].get("rank", 0)) == int(stuck.card.rank) and int(hand[i].get("suit", -1)) == int(stuck.card.suit):
			found.append(i)
	return found


# The HOLD lamp opened up: a ring of track, one contact and a spark running it.
static func draw(s, weld: Dictionary, box: Rect2, now: int, green: Vector2, lit: bool) -> void:
	var c := box.get_center()
	var r := minf(box.size.x, box.size.y) * 0.5 + 9.0
	s.draw_circle(c, r + 9, Color(DARK, 0.88))
	s.draw_arc(c, r, 0, TAU, 48, Color(COPPER, 0.42), 5.0, true)
	var home := contact(int(weld.slot)) * TAU - PI * 0.5
	for window: Array in [[green.y, Color(COPPER, 0.9), 7.0], [green.x, HOT, 7.0]]:
		var half := float(window[0]) / LAP_MSEC * TAU
		s.draw_arc(c, r, home - half, home + half, 14, window[1], window[2], true)
	var post := c + Vector2.from_angle(home) * r
	s.draw_circle(post, 6.0, DARK)
	s.draw_circle(post, 4.0, Color("#ff6577") if lit else HOT)
	var head := spark(weld, now) * TAU - PI * 0.5
	for i in 9:
		s.draw_circle(c + Vector2.from_angle(head - i * 0.075) * r, 5.0 - i * 0.45, Color(HOT, 0.9 - i * 0.1))
	var tip := c + Vector2.from_angle(head) * r
	s.draw_circle(tip, 9.0, Color(HOT, 0.25))
	s.draw_circle(tip, 3.4, CORE)
	for i in 5:
		var kick := Vector2.from_angle(head + PI * 0.5 + sin(now * 0.021 + i * 2.1) * 1.3)
		s.draw_line(tip, tip + kick * (6.0 + 5.0 * absf(sin(now * 0.033 + i))), Color(CORE, 0.7), 1.2, true)


# The joint after the press: a flash, then either a glowing bead or smoke.
static func draw_joint(s, box: Rect2, age: int, held: bool) -> void:
	if age < 0 or age > 900:
		return
	var t := age / 900.0
	var c := box.get_center()
	s.draw_circle(c, lerpf(12, 46, t), Color(HOT if held else Color("#ff6577"), 0.36 * (1.0 - t)))
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0 + 0.4 * sin(i * 5.0))
		var far := lerpf(8, 58 + 16 * sin(i * 3.7), 1.0 - pow(1.0 - t, 2.0))
		var at := c + way * far + Vector2(0, 46 * t * t)
		s.draw_line(at, at - way * 8 * (1.0 - t), Color(CORE if held else Color("#ff9a7a"), 1.0 - t), 2.0, true)
	if not held:
		for i in 4:
			s.draw_circle(c + Vector2(sin(i * 2.4 + t * 4.0) * 12, -12 - i * 11 - 26 * t), 7.0 + i * 2 + 9 * t, Color(0.6, 0.62, 0.7, 0.22 * (1.0 - t)))


# A welded button in play. The bead dulls as the joint wears.
static func draw_bead(s, tag: Rect2, left: int, now: int) -> void:
	var glow := clampf(float(left) / SHARP_DEALS, 0.25, 1.0)
	s.draw_rect(tag.grow(2), Color(HOT, 0.32 * glow))
	s.draw_rect(tag, Color("#123b4c"))
	s.draw_rect(tag, Color(HOT, 0.6 + 0.35 * sin(now / 240.0) * glow), false, 1.5)
	var bead := Vector2(tag.position.x + 7, tag.get_center().y)
	s.draw_circle(bead, 4.6, Color(COPPER, 0.5))
	s.draw_circle(bead, 3.0, CORE.lerp(COPPER, 1.0 - glow))
