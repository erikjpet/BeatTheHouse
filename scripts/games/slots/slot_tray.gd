extends RefCounted

# The coin return. A large win drops the tray open under the glass and pours
# the money into it, while the reels keep their own celebration.
const Flood := preload("res://scripts/games/cheats/coin_flood.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const BOX := Rect2(70, 424, 534, 112)
const OPEN_MSEC := 260
const SHUT_MSEC := 340
const POURS := {"big": [110, 1500], "mega": [210, 2400], "jackpot": [360, 3500]}


static func pours(tier: String) -> bool:
	return POURS.has(tier)


static func open(tier: String, age: int, length: int) -> bool:
	return pours(tier) and age >= 0 and age < length


static func draw(s, cab: Cabinet, id: String, tier: String, age: int, length: int, money: String, still: bool) -> void:
	if not open(tier, age, length):
		return
	var count := int(POURS[tier][0])
	var spread := int(POURS[tier][1])
	var clock := int(cab.clock * 1000.0)
	if still:
		age = maxi(OPEN_MSEC, mini(age, length - SHUT_MSEC))
	var up := 1.0 - pow(1.0 - clampf(float(age) / OPEN_MSEC, 0, 1), 3.0)
	up *= 1.0 - pow(clampf(float(age - length + SHUT_MSEC) / SHUT_MSEC, 0, 1), 2.0)
	var pour := spread + 900 if still else age - OPEN_MSEC + 60
	# The steel rattles while the hopper runs.
	var busy := 0.0 if still else sin(PI * clampf(float(pour) / (spread + 200), 0, 1))
	var shift := Vector2(sin(age * 0.19) * 1.5 * busy, (1.0 - up) * 130.0 + sin(age * 0.23) * busy)
	var box := Rect2(BOX.position + shift, BOX.size)
	s.draw_rect(box.grow(5), Cabinet.DARK)
	cab.panel(s, box, Color("#5b4a59"), Color("#241b2b"))
	s.draw_rect(box, cab.rim, false, 3)
	var well := Rect2(box.position + Vector2(13, 15), box.size - Vector2(26, 30))
	cab.panel(s, well, Color("#0d0812"), Color("#33243a"))
	var chute := Rect2(box.get_center().x - 62, box.position.y - 13, 124, 31)
	s.draw_rect(chute.grow(3), Cabinet.DARK)
	cab.panel(s, chute, Color("#8d7a87"), Color("#4b3c4c"))
	s.draw_rect(chute.grow_individual(-9, -8, -9, -5), Cabinet.DARK)
	var mouth := Vector2(BOX.get_center().x, BOX.position.y + 9)
	var hold := Rect2(BOX.position + Vector2(20, 22), BOX.size - Vector2(40, 34))
	Flood.draw(s, id, count, mouth, hold, pour, spread, false, shift, clock)
	# The lip stands in front of the pile. Coins that clear it fall at the player.
	var lip := Rect2(box.position.x + 2, box.end.y - 24, box.size.x - 4, 24)
	cab.panel(s, lip, Color("#4a3b50"), Color("#20172a"))
	s.draw_rect(Rect2(lip.position, Vector2(lip.size.x, 2)), Color("#f0dce6"))
	s.surface_label_centered_plain("COIN RETURN", Rect2(lip.position + Vector2(0, 2), Vector2(lip.size.x * 0.5, 21)), 12, Color("#cbb6c6"))
	s.surface_label_centered_plain(money, Rect2(lip.position + Vector2(lip.size.x * 0.5, 1), Vector2(lip.size.x * 0.5, 22)), 18, Cabinet.GOLD)
	Flood.draw(s, id, count, mouth, hold, pour, spread, true, shift, clock)
