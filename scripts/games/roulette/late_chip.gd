extends RefCounted

# Past-Post. The ball has landed and the croupier is still reading the wheel.
# Colour is a short slide. The number is a long reach. A losing stack can come
# back the same way. The move is judged over the whole slide.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const WINDOW_MSEC := 2300
const SHORT_MSEC := 430
const LONG_MSEC := 1000
const TAIL_MSEC := 140
const HEAT := {"side": 9, "number": 18, "back": 8}
const HAND_Y := 338.0
const INK := Color("#74ead0")
const GOLD := Color("#ffe39a")
const DARK := Color("#14101c")


static func spot(kind: String, target: Dictionary, rect: Rect2, stake: int, quick: int) -> Dictionary:
	var span := LONG_MSEC if kind == "number" else SHORT_MSEC
	return {
		"kind": kind, "id": str(target.get("id", "")), "label": str(target.get("label", "")), "rect": rect, "stake": stake,
		"odds": int(target.get("payout", 1)), "msec": maxi(220, span - quick),
	}


static func pays(move: Dictionary) -> int:
	return int(move.stake) * (1 if move.kind == "back" else int(move.odds))


# The hand works in the column between the rail and the chip's box.
static func reach(move: Dictionary) -> Rect2:
	var box: Rect2 = move.rect
	return Rect2(box.get_center().x - 9, box.position.y, 18, HAND_Y - box.position.y)


static func judge(eyes: Array, at: int, move: Dictionary) -> Dictionary:
	return Sight.judge(eyes, at, at + int(move.msec), reach(move), TAIL_MSEC)


static func chip_at(move: Dictionary, age: int) -> Vector2:
	var box: Rect2 = move.rect
	var home := Vector2(box.get_center().x, HAND_Y)
	var u := smoothstep(0.0, 1.0, clampf(float(age) / int(move.msec), 0.0, 1.0))
	return box.get_center().lerp(home, u) if move.kind == "back" else home.lerp(box.get_center(), u)


static func draw(s, view: Dictionary, now: int, chip: Callable) -> void:
	var slide: Dictionary = view.slide
	if not slide.is_empty():
		var move: Dictionary = slide.move
		var at := chip_at(move, now - int(slide.at))
		var lane := reach(move)
		s.draw_rect(lane, Color(GOLD, 0.10))
		s.draw_rect(move.rect.grow(1), GOLD, false, 2.0)
		s.draw_circle(at + Vector2(2, 4), 11, Color(0, 0, 0, 0.4))
		chip.call(at, int(move.stake))
		return
	for i in view.spots.size():
		var move: Dictionary = view.spots[i]
		var fits := now + int(move.msec) <= int(view.until)
		var hover: bool = s.surface_region_hovered("roulette_past_post", i) or s.surface_has_button_focus("roulette_past_post", i)
		var ink := (GOLD if hover else INK) if fits else Color("#7c6470")
		var pulse := 0.55 + 0.35 * sin(now * 0.010 + i)
		s.draw_rect(move.rect.grow(1), Color(ink, 1.0 if hover else pulse), false, 2.0)
		var lane := reach(move)
		var x := lane.get_center().x
		if hover and fits:
			s.draw_rect(lane, Color(ink, 0.10))
		for y in range(int(move.rect.end.y) + 3, int(HAND_Y) - 4, 9):
			s.draw_line(Vector2(x, y), Vector2(x, y + 4), Color(ink, 0.5), 1.0)
		# Tags stand in the order of their boxes and never cover each other.
		var left := clampf(x - 34, 434, 800)
		for other: Dictionary in view.spots:
			var gap := x - reach(other).get_center().x
			if absf(gap) > 0.5 and absf(gap) < 72.0:
				left += signf(gap) * (72.0 - absf(gap)) * 0.5
		var tag := Rect2(left, HAND_Y - 9, 68, 26)
		s.draw_rect(tag, DARK)
		s.draw_rect(tag, ink, false, 1.0)
		var line := "TAKE BACK" if move.kind == "back" else "%d TO 1" % int(move.odds)
		s.surface_label_centered_plain(line, Rect2(tag.position + Vector2(0, 1), Vector2(68, 13)), 9, ink)
		s.surface_label_centered_plain("$%d   +%d" % [int(move.stake), int(move.heat)], Rect2(tag.position + Vector2(0, 12), Vector2(68, 13)), 9, Color("#e6c7ad"))
		if fits:
			s.surface_add_focusable_hit(tag.merge(Rect2(x - 12, move.rect.position.y, 24, tag.end.y - move.rect.position.y)), "roulette_past_post", i)
