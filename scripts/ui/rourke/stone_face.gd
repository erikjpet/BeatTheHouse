extends "res://scripts/ui/rourke/special.gd"
## Bluff on seven-deuce. Showing restraint on a pair counts just as much.
const Portrait := preload("res://scripts/ui/rourke/escort_art.gd")
var hands := []
var round_index := 0
var played := false
var age := 0.0
var span := 0.0


func deal() -> void:
	hands = [0, rng.randi_range(8, 14)]
	for i in difficulty:
		hands.append(0 if rng.randi_range(0, 1) == 0 else rng.randi_range(8, 14))
	hands = rng.shuffled(hands)
	round_index = 0
	span = [1.65, 1.24, 0.97][difficulty] + (0.21 if helped else 0)
	_offer()


func _offer() -> void:
	played = false
	age = 0.0
	if still:
		cue("Bluff on 7–2!", "Choose 1 to bluff on 7–2 or 2 to stay quiet on a pair.", ["Bluff", "Stay quiet"])
	else:
		cue("Bluff on 7–2!", "Tap or Space on 7–2. Do nothing on pairs.", ["Bluff"])


func target_at(p: Vector2) -> int:
	return 1 if still and p.x > 360 else 0


func press(i: int) -> void:
	if played:
		return
	if (hands[round_index] == 0) != (i == 0):
		finish(false)
		return
	played = true
	sounded.emit(Sound.TOSS)
	if still:
		_next()
	else:
		cue("He folds!", "Wait for the next hand.", [])


func _next() -> void:
	if round_index == hands.size() - 1:
		finish(true)
		return
	round_index += 1
	sounded.emit(Sound.CLICK)
	_offer()


func update_round(delta: float) -> void:
	if still:
		return
	age += delta
	if age >= span or (played and age >= span - 0.22):
		if hands[round_index] == 0 and not played:
			finish(false)
		else:
			_next()


func paint_board() -> void:
	felt(Color("#642842"), Color("#291628"))
	Portrait._rourke(self, 0 if still else clock, -1.5 if played else 0.0)
	Art._wood(self, FIELD, 158, 82)
	var rank := int(hands[round_index])
	var entry := 0.0 if still else 1.0 - smoothstep(0, 0.16, age)
	for j in 2:
		var p := Vector2(134 + j * 452, 34 + 120 * entry)
		var value := rank if rank > 0 else (7 if j == 0 else 2)
		Art.card(self, {"rank": value, "suit": (j + round_index) % 4}, p, 2.38)
		if played:
			Art.back(self, Rect2(258 + j * 136, 135, 62, 86))
		if still:
			badge("1   Bluff" if j == 0 else "2   Quiet", Vector2(p.x + 50, 206), GOLD, 145)
	if not still and not played and not done:
		draw_rect(Rect2(244, 191, 232 * maxf(0, 1 - age / span), 7), GOLD)
	if played or helped or difficulty == 0:
		badge("FOLD" if played else "BLUFF" if rank == 0 else "QUIET", Vector2(360, 165), MINT if rank == 0 else GOLD)
	progress(round_index + int(won), hands.size())
