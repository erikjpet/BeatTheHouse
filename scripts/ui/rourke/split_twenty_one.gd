extends "res://scripts/ui/rourke/side_game.gd"
## Split a face-up run of cards between two hands. Guaranteed solvable by
## construction. These practice cards never touch the actual blackjack shoe.

const Deck := preload("res://scripts/games/playing_card_renderer.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FELT := Color("#143e37")
const IVORY := Color("#fff1cf")
const GOLD := Color("#eac076")
const INK := Color("#12191c")

var rng := RngStream.new()
var hands := [[], []]
var totals := [0, 0]
var row: Array
var playing := -1
var time := 0.0
var motionless := false
var done := false


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(high: bool, reduced: bool) -> void:
	motionless = reduced
	# The remaining totals can be made with small groups of real ranks.
	var piles: Array = rng.pick([
		[[2, 7], [3, 4, 5]], [[4, 8], [2, 3, 6]], [[3, 6], [2, 4, 7]],
		[[5, 6], [2, 3, 8]], [[3, 9], [2, 4, 5]],
	] if high else [
		[[8], [4, 6]], [[9], [3, 7]], [[7], [2, 6]], [[6], [3, 5]],
	])
	var cards := []
	for side in 2:
		var need := 0
		for rank: int in piles[side]:
			need += rank
			cards.append({"rank": rank, "suit": rng.randi_range(0, 3)})
		totals[side] = 21 - need
		var a := rng.randi_range(maxi(2, totals[side] - 9), mini(9, totals[side] - 2))
		hands[side] = [{"rank": a, "suit": side}, {"rank": totals[side] - a, "suit": side + 2}]
	row = rng.shuffled(cards)
	queue_redraw()


func prompt() -> String:
	return "Use the cards in order. Either hand over 21 loses the game."


func hint() -> String:
	if done:
		return "Two perfect hands." if row.is_empty() and totals == [21, 21] else "Over 21. That hand busts."
	return "Moving the %d…" % row[0].rank if playing >= 0 else "Which hand should get the highlighted %d?" % row[0].rank


func choices() -> Array[String]:
	var list: Array[String] = []
	if playing < 0 and not done:
		for side in 2:
			var total := int(totals[side]) + int(row[0].rank)
			var outcome := "Over 21" if total > 21 else "Exactly 21" if total == 21 else "New total %d" % total
			list.append("%s\n%s" % ["Add to left" if side == 0 else "Add to right", outcome])
	return list


func is_hazard(index: int) -> bool:
	return int(totals[index]) + int(row[0].rank) > 21


func play(index: int) -> void:
	if done or playing >= 0 or index not in [0, 1]:
		return
	playing = index
	time = 0.0
	if motionless:
		_place()
	else:
		changed.emit()


func advance(delta: float) -> void:
	if playing < 0:
		return
	time += delta
	if time >= 0.32:
		_place()
	queue_redraw()


func _place() -> void:
	var card: Dictionary = row.pop_front()
	totals[playing] += int(card.rank)
	hands[playing].append(card)
	playing = -1
	queue_redraw()
	if totals.max() > 21 or row.is_empty():
		done = true
		finished.emit(totals == [21, 21])
	else:
		changed.emit()


func surface_label(text: String, pos: Vector2, points: int, color: Color) -> void:
	draw_string(Display, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


func _card(card: Dictionary, p: Vector2, active := false) -> void:
	var rect := Rect2(p.round(), Vector2(49, 69))
	draw_rect(Rect2(rect.position + Vector2(2, 5), rect.size), Color(INK, 0.72))
	if active:
		draw_rect(rect.grow(5), GOLD)
	Deck.draw_card(self, card, rect)


func _draw() -> void:
	Room.wash(self, Rect2(0, 0, 720, 200), Color("#275347"), FELT)
	draw_rect(Rect2(5, 5, 710, 190), Room.BRASS, false, 1)
	for side in 2:
		var x := 17 + side * 526
		var total := int(totals[side])
		draw_rect(Rect2(x, 15, 160, 170), Color("#102f2a"))
		draw_rect(Rect2(x, 15, 160, 170), GOLD if total == 21 else Room.BRASS, false, 2)
		var heading := ("Left" if side == 0 else "Right") + "   %d" % total
		draw_string(Display, Vector2(x, 49), heading, HORIZONTAL_ALIGNMENT_CENTER, 160, 22, IVORY)
		var offset := 0
		for card: Dictionary in hands[side]:
			_card(card, Vector2(x + 13 + offset, 66))
			offset += 21
		var tag := "BUST" if total > 21 else "21!" if total == 21 else "Needs %d" % (21 - total)
		draw_string(Display, Vector2(x, 167), tag, HORIZONTAL_ALIGNMENT_CENTER, 160, 17, GOLD)
	draw_string(Display, Vector2(180, 42), "Cards to place", HORIZONTAL_ALIGNMENT_CENTER, 360, 21, GOLD)
	var first := Vector2(336 - 32 * (row.size() - 1), 65)
	for i in row.size():
		if i > 0 or playing < 0:
			_card(row[i], first + Vector2(i * 64, 0), i == 0)
	if playing >= 0:
		var t := smoothstep(0.0, 0.32, time)
		var target := Vector2(30 + playing * 526 + 21 * hands[playing].size(), 66)
		_card(row[0], first.lerp(target, t) - Vector2(0, 36 * sin(PI * t)), true)
	var footer := "Both hands complete" if row.is_empty() else "%d cards left" % row.size() if row.size() > 1 else "Last card"
	draw_string(Display, Vector2(180, 171), footer, HORIZONTAL_ALIGNMENT_CENTER, 360, 16, IVORY)


func target_at(point: Vector2) -> int:
	if playing < 0 and not done:
		for side in 2:
			if Rect2(17 + side * 526, 15, 160, 170).has_point(point):
				return side
	return -1
