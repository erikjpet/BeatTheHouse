extends RefCounted

# Marked cards for every card table. The player presses a thumbnail into the
# corner of a card worth finding again and lifts before it cuts too deep. The
# nick stays on the back of that card, through every deal and every shuffle.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Pocket := preload("res://scripts/games/cheats/pocket_dice.gd")
const PRESS_MSEC := 1500
const SWEET := Vector2(0.52, 0.76)
const FAINT := "faint"
const TORN := "torn"
const TAIL_MSEC := 120
const NICK := Color("#ffd978")
const SHINE := Color("#fff6d2")
const FELT := Color("#0d3b36")


static func key(card: Dictionary) -> String:
	return "%d:%d:%d" % [int(card.get("rank", 0)), int(card.get("suit", 0)), int(card.get("deck", 0))]


static func has(marks: Array, card: Dictionary) -> bool:
	return not marks.is_empty() and key(card) in marks


static func flags(marks: Array, cards: Array) -> Array:
	return cards.map(func(card: Dictionary) -> bool: return has(marks, card))


static func normalized(value: Variant) -> Array:
	var kept := []
	if value is Array:
		for entry in value:
			if entry is String and entry.count(":") == 2 and entry not in kept:
				kept.append(entry)
	return kept


# Steady hands and a good glass widen the green. Drink narrows it.
static func green(game: GameModule, run: RunState) -> Vector2:
	var steady := game._item_effect_total("baccarat_edge_sort_memory_tolerance", run) - game._item_effect_total("baccarat_edge_sort_cue_count", run)
	return sweet(steady, maxi(0, Pocket.tremble(game, run) - 6 * game._item_effect_total("skill_cheat_drunk_memory_offset", run)))


static func sweet(steady: int, drunk: int) -> Vector2:
	var give := clampf(0.025 * steady - 0.0035 * drunk, -0.08, 0.10)
	return Vector2(SWEET.x - give, SWEET.y + give)


static func depth(nick: Dictionary, now: int) -> float:
	return clampf(float(now - int(nick.at)) / PRESS_MSEC, 0.0, 1.0)


# Returns {grade, by, at, cut}. A faint nick is no crime and no mark.
static func judge(eyes: Array, nick: Dictionary, now: int, rect: Rect2, green: Vector2) -> Dictionary:
	var pressed := depth(nick, now)
	var verdict := Sight.judge(eyes, int(nick.at), now, rect, TAIL_MSEC)
	verdict.cut = FAINT if pressed < green.x else TORN if pressed > green.y else "nick"
	if verdict.cut == TORN and verdict.grade == Sight.CLEAN:
		verdict.grade = Sight.NOTICED
	return verdict


# The nick as it looks on the back of a card on the table.
static func draw_nick(s, box: Rect2, now: int, strength: float = 1.0) -> void:
	var size := clampf(box.size.x * 0.24, 5.0, 13.0)
	var corner := Vector2(box.end.x, box.position.y)
	s.draw_colored_polygon([corner + Vector2(0.8, -0.8), corner - Vector2(size, 0.8), corner + Vector2(0.8, size)], Color(FELT, strength))
	s.draw_line(corner - Vector2(size, 0), corner + Vector2(0, size), Color(NICK, strength), 2.0, true)
	var twinkle := 0.55 + 0.45 * sin(now / 210.0 + corner.x * 0.7)
	star(s, corner + Vector2(-size, size) * 0.42, size * (0.72 + 0.36 * twinkle), Color(SHINE, strength * (0.55 + 0.45 * twinkle)))


static func star(s, at: Vector2, reach: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(TAU * i / 8.0) * (reach if i % 2 == 0 else reach * 0.24))
	s.draw_colored_polygon(points, color)


# Corner brackets say a card is worth marking.
static func draw_worth(s, box: Rect2, now: int, hot: bool) -> void:
	var paint := Color(NICK, 1.0 if hot else 0.62 + 0.24 * sin(now / 260.0))
	var arm := 11.0 if hot else 8.0
	var frame := box.grow(3.5 if hot else 2.5)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := frame.position + frame.size * corner
		s.draw_line(at, at + Vector2(arm if corner.x == 0 else -arm, 0), paint, 2.0)
		s.draw_line(at, at + Vector2(0, arm if corner.y == 0 else -arm), paint, 2.0)


# A close look at the corner under the thumbnail, with the depth beside it.
static func draw_loupe(s, nick: Dictionary, target: Rect2, center: Vector2, now: int, green: Vector2, lit: bool) -> void:
	var pressed := depth(nick, now)
	var good := pressed >= green.x and pressed <= green.y
	var paint: Color = Sight.PAINT[Sight.CAUGHT] if lit or pressed > green.y else Sight.PAINT[Sight.CLEAN] if good else NICK
	var box := Rect2(center - Vector2(66, 42), Vector2(132, 84))
	s.draw_line(Vector2(target.end.x, target.position.y), Vector2(clampf(target.end.x, box.position.x, box.end.x), box.position.y), Color(paint, 0.7), 1.5, true)
	s.draw_rect(box.grow(3), Color(0.03, 0.02, 0.06, 0.92))
	s.draw_rect(box, FELT)
	s.draw_rect(box.grow(2), paint, false, 2.0)
	# The corner of the card, twelve times its size.
	var corner := box.position + Vector2(76, 15)
	var card := Rect2(box.position.x, corner.y, corner.x - box.position.x, box.end.y - corner.y)
	s.draw_rect(Rect2(card.position + Vector2(4, 5), card.size - Vector2(0, 5)), Color(0, 0, 0, 0.35))
	s.draw_rect(card, Color("#f7ecd6"))
	s.draw_rect(Rect2(card.position + Vector2(0, 9), card.size - Vector2(9, 9)), Color("#8b2442"))
	s.draw_line(Vector2(card.position.x, card.position.y + 16), Vector2(corner.x - 16, card.position.y + 16), Color("#d9ad66"), 2.0)
	s.draw_line(Vector2(corner.x - 16, card.position.y + 16), Vector2(corner.x - 16, box.end.y), Color("#d9ad66"), 2.0)
	var bite := 5.0 + 34.0 * pressed
	var from := corner - Vector2(bite, 0)
	var to := corner + Vector2(0, bite)
	s.draw_colored_polygon([corner + Vector2(1, -1), from - Vector2(0, 1), to + Vector2(1, 0)], FELT)
	s.draw_line(from, to, paint, 3.0, true)
	# Paper lifts along the cut as it deepens.
	for i in int(pressed * 7.0):
		var along := from.lerp(to, (i + 0.5) / 7.0)
		var curl := 3.0 + fmod(i * 2.7, 3.0) + 2.0 * pressed
		s.draw_line(along, along + Vector2(curl, -curl), Color("#fff8e6"), 1.4, true)
	if good:
		star(s, from.lerp(to, 0.5), 9.0 + 3.0 * sin(now / 60.0), SHINE)
	# How deep the nail is. Lift in the green.
	var bar := Rect2(box.end.x - 32, box.position.y + 10, 11, 64)
	s.draw_rect(bar.grow(1.5), Color(0.02, 0.02, 0.05, 0.9))
	s.draw_rect(Rect2(bar.position.x, bar.position.y + bar.size.y * green.y, bar.size.x, bar.size.y * (1.0 - green.y)), Color(Sight.PAINT[Sight.CAUGHT], 0.75))
	s.draw_rect(Rect2(bar.position.x, bar.position.y + bar.size.y * green.x, bar.size.x, bar.size.y * (green.y - green.x)), Sight.PAINT[Sight.CLEAN])
	var level := bar.position.y + bar.size.y * pressed
	s.draw_colored_polygon([Vector2(bar.position.x - 9, level - 6), Vector2(bar.position.x - 1, level), Vector2(bar.position.x - 9, level + 6)], SHINE)
	s.draw_line(Vector2(bar.position.x, level), Vector2(bar.end.x, level), SHINE, 2.0)
	var word := "LIGHT ON YOU" if lit else "LIFT" if good else "TOO DEEP" if pressed > green.y else "PRESS"
	s.surface_label_centered(word, Rect2(center + Vector2(-66, 45), Vector2(132, 18)), 14 if good else 11, paint)


# A burst on the corner when a mark takes.
static func draw_taken(s, box: Rect2, age: int) -> void:
	if age < 0 or age >= 620:
		return
	var t := age / 620.0
	var corner := Vector2(box.end.x, box.position.y)
	for i in 9:
		var ray := Vector2.from_angle(TAU * i / 9.0 + 0.3)
		s.draw_line(corner + ray * (5 + 22 * t), corner + ray * (9 + 31 * t), Color(NICK, 1.0 - t), 2.0, true)
	star(s, corner, 17.0 * (1.0 - t) + 2.0, Color(SHINE, 1.0 - t))
