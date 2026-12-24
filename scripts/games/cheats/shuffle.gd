extends RefCounted

# The dealer's shuffle, on the felt where everyone can follow it. The cards are
# gathered, spread, riffled and split into packs. The packs trade places and
# then the deck is cut. What the player sees is where the cards really went.
const Cards := preload("res://scripts/games/salon_cards.gd")
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const PACKS := 6
const GATHER_MSEC := 700
const SPREAD_MSEC := 1900
const RIFFLE_MSEC := 1500
const MOVE_MSEC := 760
const DEALER_CUT_MSEC := 700
const LOAD_MSEC := 760
const RIBBON := 44
const EDGE := Color("#ecdcc0")
const LEAF := Color("#b49e84")
const CUT_CARD := Color("#d62a48")


# `cards` is the finished order before the cut. `slug` is the pack that holds
# the last hands, or -1. A dealer who cuts for himself sets `auto`.
static func plan(id: String, at: int, cards: Array, marks: Array, rng: RngStream, moves: int, slug: int = -1, auto: bool = true) -> Dictionary:
	var order := range(PACKS)
	var steps := []
	for i in moves:
		var from := rng.randi_range(0, PACKS - 1)
		var to := posmod(from + rng.randi_range(2, PACKS - 2), PACKS)
		steps.append([from, to])
	# Walk the moves backwards to find where every pack has to start.
	for i in range(moves - 1, -1, -1):
		var pack: int = order.pop_at(steps[i][1])
		order.insert(steps[i][0], pack)
	var ticks := []
	var size := pack_size(cards.size())
	for pack in PACKS:
		var found := []
		for i in range(pack * size, mini((pack + 1) * size, cards.size())):
			if Marks.has(marks, cards[i]):
				found.append(snappedf(float(i - pack * size) / size, 0.01))
		ticks.append(found)
	var ribbon := []
	for i in cards.size():
		if Marks.has(marks, cards[i]):
			ribbon.append(clampi(int(float(i) * RIBBON / cards.size()), 0, RIBBON - 1))
	return {
		"id": id, "at": at, "start": order, "moves": steps, "ticks": ticks, "ribbon": ribbon,
		"slug": slug, "auto": auto, "cut": rng.randi_range(1, PACKS - 1) if auto else -1,
		"dealer_cut": rng.randi_range(1, PACKS - 1), "cut_at": 0, "count": cards.size(),
	}


static func pack_size(count: int) -> int:
	return maxi(1, ceili(float(count) / PACKS))


static func cut_cards(cards: Array, pack: int) -> Array:
	var from := clampi(pack, 0, PACKS - 1) * pack_size(cards.size())
	return cards.slice(from) + cards.slice(0, from)


static func strip_at() -> int:
	return GATHER_MSEC + SPREAD_MSEC + RIFFLE_MSEC


static func ready_at(show: Dictionary) -> int:
	return int(show.at) + strip_at() + MOVE_MSEC * show.moves.size()


# Which part of the shuffle is on the felt, and how far along it is.
static func stage(show: Dictionary, now: int) -> Dictionary:
	if show.is_empty() or now < int(show.at):
		return {"name": "", "t": 0.0, "move": 0}
	var age := now - int(show.at)
	if age < GATHER_MSEC:
		return {"name": "gather", "t": float(age) / GATHER_MSEC, "move": 0}
	age -= GATHER_MSEC
	if age < SPREAD_MSEC:
		return {"name": "spread", "t": float(age) / SPREAD_MSEC, "move": 0}
	age -= SPREAD_MSEC
	if age < RIFFLE_MSEC:
		return {"name": "riffle", "t": float(age) / RIFFLE_MSEC, "move": 0}
	age -= RIFFLE_MSEC
	var moves: int = show.moves.size()
	if age < MOVE_MSEC * moves:
		return {"name": "strip", "t": fmod(age, MOVE_MSEC) / MOVE_MSEC, "move": int(age / MOVE_MSEC)}
	var cut_at := ready_at(show) + DEALER_CUT_MSEC if show.auto else int(show.cut_at)
	if int(show.cut) < 0 or now < cut_at:
		return {"name": "cut", "t": clampf(float(now - ready_at(show)) / DEALER_CUT_MSEC, 0.0, 1.0), "move": moves}
	if now < cut_at + LOAD_MSEC:
		return {"name": "load", "t": float(now - cut_at) / LOAD_MSEC, "move": moves}
	return {"name": "", "t": 1.0, "move": moves}


static func active(show: Dictionary, now: int) -> bool:
	return stage(show, now).name != ""


# One sound for each thing the cards do.
static func beat(show: Dictionary, now: int) -> Dictionary:
	var at := stage(show, now)
	match str(at.name):
		"spread": return {"id": "%s:spread" % show.id, "cue": "cheat_riffle"}
		"riffle": return {"id": "%s:riffle:%d" % [show.id, 0 if at.t < 0.5 else 1], "cue": "cheat_riffle"}
		"strip": return {"id": "%s:strip:%d" % [show.id, at.move], "cue": "cheat_tick"}
		"load": return {"id": "%s:load" % show.id, "cue": "cheat_square"}
	return {}


static func order_at(show: Dictionary, moves: int) -> Array:
	# A saved shuffle comes back with whole numbers as floats.
	var order: Array = show.start.map(func(pack: Variant) -> int: return int(pack))
	for i in mini(moves, show.moves.size()):
		var pack: int = order.pop_at(int(show.moves[i][0]))
		order.insert(int(show.moves[i][1]), pack)
	return order


static func pack_rect(area: Rect2, slot: float) -> Rect2:
	var width := area.size.x / PACKS
	return Rect2(area.position.x + width * slot, area.position.y, width - 4, area.size.y)


# `from` holds the places the cards are gathered from and `into` is the shoe.
# When `action` is set each pack can be picked as the place to cut.
static func draw(s, show: Dictionary, now: int, area: Rect2, from: Array, into: Vector2, follow: bool, action: String = "") -> void:
	var at := stage(show, now)
	var t := float(at.t)
	match str(at.name):
		"gather": _gather(s, area, from, t)
		"spread": _spread(s, show, area, t, now)
		"riffle": _riffle(s, area, fmod(t * 2.0, 1.0))
		"strip", "cut": _packs(s, show, at, now, area, follow, action if at.name == "cut" else "")
		"load": _load(s, show, area, into, t, now)


# One deck between hands. The same spread and riffle, in a breath.
static func quick(s, area: Rect2, t: float, marks: int, hand: int, now: int) -> void:
	if t < 0.55:
		var places := []
		for i in marks:
			places.append(posmod(hand * 7 + i * 11, RIBBON - 4) + 2)
		_spread(s, {"ribbon": places}, area, t / 0.55, now)
	else:
		_riffle(s, area, (t - 0.55) / 0.45)


static func _leaf(s, box: Rect2) -> void:
	s.draw_rect(box, EDGE)
	s.draw_rect(box.grow(-2.0), Color("#7e2140"))
	s.draw_rect(box.grow(-4.5), Color("#d6aa62"), false, 1.0)


static func _pile(s, center: Vector2, height: int) -> void:
	for i in height:
		s.draw_rect(Rect2(center + Vector2(-21, 24 - i), Vector2(42, 2)), EDGE if i % 2 else LEAF)
	Cards.back(s, Rect2(center - Vector2(21, 30 + height * 0.5), Vector2(42, 56)))


static func _gather(s, area: Rect2, from: Array, t: float) -> void:
	var middle := area.get_center()
	_pile(s, middle, int(3 + 11 * t))
	for i in 14:
		var ride := clampf(t * 1.9 - i * 0.062, 0.0, 1.0)
		if ride <= 0.0 or ride >= 1.0:
			continue
		var start: Vector2 = from[i % from.size()]
		var place := start.lerp(middle, 1.0 - pow(1.0 - ride, 2.2)) - Vector2(0, 26 * sin(PI * ride))
		_leaf(s, Rect2(place - Vector2(17, 24), Vector2(34, 48)))


# The whole deck face down in one ribbon. A sheen runs along it and every nick
# catches the light as it passes.
static func _spread(s, show: Dictionary, area: Rect2, t: float, now: int) -> void:
	var open := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.84, 1.0, t))
	var middle := area.get_center()
	var pitch := (area.size.x - 44.0) / (RIBBON - 1) * open
	var sweep := lerpf(-4.0, RIBBON + 4.0, clampf((t - 0.24) / 0.58, 0.0, 1.0))
	var marked: Array = show.ribbon.map(func(place: Variant) -> int: return int(place))
	for i in RIBBON:
		var x := middle.x + (i - (RIBBON - 1) * 0.5) * pitch
		var arch := 7.0 * open * cos(PI * (float(i) / (RIBBON - 1) - 0.5))
		var glow := clampf(1.0 - absf(i - sweep) / 3.0, 0.0, 1.0)
		var box := Rect2(Vector2(x - 20, middle.y - 27 - arch - 4 * glow), Vector2(40, 56))
		_leaf(s, box)
		if glow > 0.0:
			s.draw_rect(box, Color(1, 0.95, 0.8, 0.24 * glow))
		if i in marked:
			# Only a thin edge of each back shows, so lift the nick clear of the ribbon.
			Marks.star(s, box.position + Vector2(4, 5), 5.0 + 9.0 * glow, Color(Marks.SHINE, 0.85))
			s.draw_line(box.position + Vector2(0, 9), box.position + Vector2(9, 0), Marks.NICK, 2.4, true)
	if not marked.is_empty() and open > 0.8:
		s.surface_label_centered("%d OF YOUR MARKS" % marked.size(), Rect2(middle.x - 110, area.end.y + 1, 220, 16), 11, Marks.NICK)


static func _riffle(s, area: Rect2, t: float) -> void:
	var middle := area.get_center()
	if t < 0.62:
		var fall := t / 0.62
		var left := int(12 * (1.0 - fall))
		_pile(s, middle + Vector2(-54 + 18 * fall, 0), left + 1)
		_pile(s, middle + Vector2(54 - 18 * fall, 0), left + 1)
		for i in 9:
			var drop := fposmod(fall * 5.0 + i / 9.0, 1.0)
			var side := -1.0 if i % 2 else 1.0
			var tip := middle + Vector2(side * lerpf(34, 4, drop), lerpf(-26, 16, drop * drop))
			s.draw_line(tip + Vector2(side * 26, -7 * (1.0 - drop)), tip, EDGE, 2.4, true)
			s.draw_line(tip + Vector2(side * 26, -5 * (1.0 - drop)), tip + Vector2(0, 2), Color("#7e2140"), 1.4, true)
		for i in int(12 * fall):
			s.draw_line(middle + Vector2(-23, 24 - i * 1.6), middle + Vector2(23, 24 - i * 1.6), EDGE if i % 2 else LEAF, 1.6)
		return
	# The bridge falls flat.
	var bend := sin(PI * (t - 0.62) / 0.38)
	for i in 13:
		var lift := (6.0 + i * 1.9) * bend
		var y := 24.0 - i * 1.7
		s.draw_polyline([middle + Vector2(-34, y), middle + Vector2(-17, y - lift * 0.75), middle + Vector2(0, y - lift), middle + Vector2(17, y - lift * 0.75), middle + Vector2(34, y)], EDGE if i % 2 else LEAF, 1.7, true)


static func _block(s, box: Rect2, ticks: Array, glow: float, now: int) -> void:
	s.draw_rect(Rect2(box.position + Vector2(3, 5), box.size), Color(0.01, 0.02, 0.05, 0.42))
	s.draw_rect(box, EDGE)
	for x in range(3, int(box.size.x) - 1, 3):
		s.draw_line(box.position + Vector2(x, 9), box.position + Vector2(x, box.size.y - 1), Color(LEAF, 0.9 if x % 2 else 0.5), 1.0)
	s.draw_rect(Rect2(box.position, Vector2(box.size.x, 9)), Color("#8b2442"))
	s.draw_line(box.position + Vector2(0, 5), box.position + Vector2(box.size.x, 5), Color("#d9ad66"), 1.0)
	if glow > 0.0:
		s.draw_rect(box, Color(Marks.NICK, 0.46 * glow))
		s.draw_rect(box.grow(2), Color(Marks.NICK, glow), false, 2.0)
	for tick in ticks:
		var x := box.position.x + 2 + (box.size.x - 4) * float(tick)
		s.draw_line(Vector2(x, box.position.y + 8), Vector2(x, box.position.y + 21), Marks.NICK, 2.6)
		Marks.star(s, Vector2(x, box.position.y + 9), 4.5 + 1.5 * sin(now / 190.0 + x), Marks.SHINE)


static func _packs(s, show: Dictionary, at: Dictionary, now: int, area: Rect2, follow: bool, action: String) -> void:
	var order := order_at(show, at.move)
	var next := order_at(show, at.move + 1)
	var travel := smoothstep(0.08, 0.86, float(at.t)) if at.name == "strip" else 0.0
	var mover: int = order[int(show.moves[at.move][0])] if at.name == "strip" else -1
	# The last hands glow until the first pack leaves the table.
	var glow := 0.0
	if follow and int(show.slug) >= 0 and at.name == "strip" and at.move == 0:
		glow = (1.0 - smoothstep(0.45, 0.95, float(at.t))) * (0.75 + 0.25 * sin(now / 70.0))
	var last := []
	for slot in PACKS:
		var pack: int = order[slot]
		var box := pack_rect(area, lerpf(slot, next.find(pack), travel))
		if pack == mover:
			last = [pack, Rect2(box.position - Vector2(0, 40 * sin(PI * travel)), box.size)]
			continue
		_choice(s, show, pack, box, now, glow if pack == int(show.slug) else 0.0, action)
	if not last.is_empty():
		_block(s, last[1], show.ticks[last[0]], glow if last[0] == int(show.slug) else 0.0, now)
	if at.name == "cut" and show.auto:
		var home := pack_rect(area, int(show.cut))
		_cut_card(s, home, 1.0 - smoothstep(0.1, 0.8, float(at.t)))


static func _choice(s, show: Dictionary, pack: int, box: Rect2, now: int, glow: float, action: String) -> void:
	var hot: bool = not action.is_empty() and (s.surface_region_hovered(action, pack) or s.surface_has_button_focus(action, pack))
	var lifted := Rect2(box.position - Vector2(0, 7 if hot else 0), box.size)
	_block(s, lifted, show.ticks[pack], glow, now)
	if hot:
		_cut_card(s, lifted, 0.0)
	if not action.is_empty():
		s.surface_add_focusable_hit(box.grow(3), action, pack)


# The red card goes in at the front of a pack. That pack is dealt first.
static func _cut_card(s, box: Rect2, away: float) -> void:
	var card := Rect2(box.position.x - 5, box.position.y - 12 - 46 * away, 5, box.size.y + 18)
	s.draw_rect(Rect2(card.position + Vector2(2, 3), card.size), Color(0, 0, 0, 0.35))
	s.draw_rect(card, CUT_CARD)
	s.draw_rect(card, Color("#ffb4bd"), false, 1.0)


static func _load(s, show: Dictionary, area: Rect2, into: Vector2, t: float, now: int) -> void:
	var cut := int(show.cut)
	var swap := smoothstep(0.0, 0.42, t)
	var go := smoothstep(0.48, 1.0, t)
	for i in PACKS:
		var pack := posmod(cut + i, PACKS)
		var box := pack_rect(area, lerpf(pack, i, swap))
		if pack < cut:
			box.position.y -= 26 * sin(PI * swap)
		var home := into + Vector2(i * 7, -i * 2)
		box = Rect2(box.position.lerp(home, go), box.size * Vector2(lerpf(1.0, 0.16, go), 1.0))
		_block(s, box, show.ticks[pack] if go < 0.5 else [], 0.0, now)
