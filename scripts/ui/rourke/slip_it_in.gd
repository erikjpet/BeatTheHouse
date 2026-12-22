extends "res://scripts/ui/rourke/special.gd"
## Build a legal five-card hand and displace precisely one card.
var hand := []
var spare := {}
var odd := 0
var picked := -1
var held := false
var carried := Vector2.ZERO
const PALM := Vector2(94, 128)


func deal() -> void:
	var ranks := rng.pick_many(range(2, 15), 5)
	var suit := rng.randi_range(0, 3)
	odd = rng.randi_range(0, 4)
	picked = -1
	held = false
	carried = PALM
	hand.clear()
	if difficulty == 2:
		for j in 4:
			hand.append({"rank": ranks[j % 2], "suit": j})
		spare = {"rank": ranks[0], "suit": int(rng.pick([1, 3]))}
		hand = rng.shuffled(hand)
		hand.insert(odd, {"rank": ranks[2], "suit": suit})
	else:
		for j in 5:
			hand.append({"rank": ranks[j], "suit": suit})
		spare = hand[odd].duplicate()
		hand[odd].suit = (suit + difficulty + 1) % 4
	var options := []
	for card in hand:
		options.append("%s of %s" % [CardShoe.rank_label(card.rank), ["spades", "hearts", "clubs", "diamonds"][card.suit]])
	cue("Swap the single!" if difficulty == 2 else "Swap the odd suit!",
		"Keep both pairs. Replace the single card.  1–5" if difficulty == 2 else "Tap the odd suit or slide in the spare.  1–5", options)


func center(i: int) -> Vector2:
	return Vector2(221 + 106 * i, 121)


func target_at(p: Vector2) -> int:
	for i in 5:
		if Rect2(center(i) - Vector2(52, 81), Vector2(104, 162)).has_point(p):
			return i
	return -1


func touch(p: Vector2) -> void:
	held = p.distance_to(PALM) < 81
	if not held:
		super(p)


func drag(p: Vector2) -> void:
	if held:
		carried = p


func lift(p: Vector2) -> void:
	if held:
		held = false
		play(target_at(p))
		if not done:
			carried = PALM


func cancel_contact() -> void:
	super()
	carried = PALM
	held = false


func press(i: int) -> void:
	picked = i
	if i == odd:
		sounded.emit(Sound.TOSS)
	finish(i == odd)


func paint_board() -> void:
	cabinet(Color("#173a69"), Color("#101632"))
	draw_rect(Rect2(162, 35, 532, 171), INK)
	for i in 5:
		var p := center(i)
		if not (won and picked == i):
			Art.card(self, hand[i], p - Art.CARD * 1.085, 2.17)
		if hot(i) or ((helped or done) and odd == i) or picked == i:
			draw_rect(Rect2(p - Vector2(49, 69), Vector2(98, 138)), MINT if i == odd and (done or helped) else PINK if done else GOLD, false, 4)
		label(i + 1, p + Vector2(0, 95), 17, PAPER)
	var pos := carried.lerp(center(odd), reaction()) if won else carried
	if not won and not held:
		label("SPARE", Vector2(94, 32), 18, GOLD)
	Art.card(self, spare, pos - Art.CARD * 1.085, 2.17)
	if won:
		badge("FULL HOUSE" if difficulty == 2 else "FLUSH", PALM, MINT, 124, 16)
