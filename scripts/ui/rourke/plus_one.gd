extends "res://scripts/ui/rourke/special.gd"
## Use Blackjack's count, letting the table handle negative cards.
var cards := []
var values := []
var called := {}
var running := 0
var index := 0
var gap := 0.0
var window := 0.0
var first := 0.0


func deal() -> void:
	var counter := BlackjackGame.new()
	var wanted := [1, -1, 1, 0]
	for j in difficulty:
		wanted.append(int(rng.pick([1, 0, -1])))
	cards.clear()
	values.clear()
	for card in CardShoe.build_shoe(1, rng):
		var value := counter._count_value_for_card(card)
		if value in wanted:
			cards.append(card)
			values.append(value)
			wanted.erase(value)
			if wanted.is_empty():
				break
	called.clear()
	index = 0
	running = 0
	first = 1.0
	gap = [0.93, 0.77, 0.61][difficulty] + (0.11 if helped else 0.0)
	window = gap * 0.41
	if still:
		cue("Count 2–6!", "Tap left for +1 on 2–6. Tap right to pass.  1 count   ·   2 pass", ["Count", "Pass"])
	else:
		cue("Tap 2–6!", "Tap or Space as low cards enter the box. 10–A subtract automatically.", ["Count"])


func target_at(p: Vector2) -> int:
	return int(still and p.x > 360)


func due(i: int) -> float:
	return first + gap * i


func press(i: int) -> void:
	if called.has(index):
		return
	if (not still and absf(clock - due(index)) > window) or (values[index] == 1) != (i == 0):
		finish(false)
		return
	if i == 0:
		running += 1
		called[index] = true
		sounded.emit(Sound.TOSS)
		sounded.emit(Sound.MARK[called.size() % Sound.MARK.size()])
	if still:
		_pass_card()


func _pass_card() -> void:
	if values[index] == 1 and not called.has(index):
		finish(false)
		return
	if values[index] == -1:
		running -= 1
	if index == cards.size() - 1:
		finish(true)
	else:
		index += 1


func update_round(_delta: float) -> void:
	if not still and clock >= due(index) + window:
		_pass_card()


func paint_board() -> void:
	felt()
	draw_rect(Rect2(298, 37, 124, 164), Color(GOLD, 0.13))
	draw_rect(Rect2(298, 37, 124, 164), GOLD, false, 4)
	for i in cards.size():
		var x: float = 360 + ((i - index) if still else (due(i) - clock) / gap) * 151
		if x < -56 or x > 776 or (still and i != index):
			continue
		var pos := Vector2(x, 119 - (23 if called.has(i) else 0))
		Art.card(self, cards[i], pos - Art.CARD * 1.12, 2.24)
		if called.has(i) or (values[i] < 0 and (i < index or won)):
			badge("+1" if called.has(i) else "−1", pos + Vector2(0, 51), MINT if called.has(i) else PINK, 55)
		elif values[i] > 0 and (helped or difficulty == 0):
			Art.diamond(self, pos + Vector2(0, 53), Vector2(9, 8), MINT)
	badge("COUNT  %+d" % running, Vector2(359, 218), GOLD, 148)
	if still:
		badge("1    +1", Vector2(138, 119), MINT)
		badge("2    Pass", Vector2(580, 119), PAPER)
	else:
		arrow(Vector2(360, 9), Vector2(360, 43), GOLD)
