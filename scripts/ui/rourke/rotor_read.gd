extends "res://scripts/ui/rourke/special.gd"
## A signed arc reveals a real roulette bias. Cash in the read on the felt.
const HUB := Vector2(180, 120)
var bias: Dictionary
var bets: Array = []
var direction := 0
var distance := 0.0
var need := 0.0
var reading := true
var turning := false
var last := Vector2.ZERO
var picked := -1


func deal() -> void:
	direction = int(rng.pick([-1, 1]))
	bias = rng.pick(RouletteGame.WHEEL_BIAS_PAIRS.slice(0, 2 + 2 * difficulty))
	bets = rng.shuffled([bias.favored_label, bias.opposed_label])
	distance = 0
	need = [1.88, 3.26, 4.75][difficulty] * (0.66 if helped else 1.0)
	reading = true
	turning = false
	picked = -1
	cue("Read the wheel!", "Trace the arrows or hold Space. Bet on the revealed side.", ["Trace"])


func target_at(p: Vector2) -> int:
	if reading:
		return 0 if p.distance_to(HUB) < 153 else -1
	if Rect2(335, 116, 344, 88).has_point(p):
		return int(p.x >= 507)
	return -1


func press(i: int) -> void:
	if reading:
		turning = true
	else:
		picked = i
		finish(bets[i] == bias.favored_label)


func touch(p: Vector2) -> void:
	last = p - HUB
	super(p)


func drag(p: Vector2) -> void:
	var next := p - HUB
	if turning and reading and next.length() > 31 and last.length() > 31:
		var arc := last.angle_to(next) * direction
		if absf(arc) < PI * 0.65:
			_turn(arc)
	last = next


func _turn(amount: float) -> void:
	distance = clampf(distance + amount, 0.0, need)
	if distance >= need:
		turning = false
		reading = false
		sounded.emit(Sound.MARK[3])
		cue("Bet " + bias.favored_label + "!", "Pick the favored bet.  1 left   ·   2 right", bets)


func release_key() -> void:
	turning = false


func cancel_contact() -> void:
	super()
	turning = false


func update_round(delta: float) -> void:
	if reading and turning and not touching:
		_turn(delta * 3.2)


func paint_board() -> void:
	felt(Color("#19435c"), Color("#092c31"))
	var seq := RouletteGame.EUROPEAN_SEQUENCE
	draw_circle(HUB, 115, INK)
	for i in seq.size():
		var number: String = seq[i]
		var color := Art.FELT if number == "0" else Art.RED if number in RouletteGame.RED_NUMBERS else INK
		var v := Vector2.from_angle(TAU * i / seq.size() + (0 if still else distance * direction))
		draw_line(HUB + 56 * v, HUB + 97 * v, color, 14)
		draw_line(HUB + 74 * v, HUB + 95 * v, Art.BRASS, 1)
	draw_circle(HUB, 98, GOLD, false, 3)
	draw_circle(HUB, 56, Art.WALNUT)
	draw_circle(HUB, 49, GOLD, false, 3)
	label("%d%%" % roundi(distance * 100 / need), HUB, 23, MINT)
	if distance > 0:
		draw_arc(HUB, 107, -PI / 2, -PI / 2 + TAU * distance / need * direction, 64, MINT, 7)
	if reading:
		for j in 4:
			var u := Vector2.from_angle(j * PI / 2 + (0.0 if still else clock * direction))
			var p := HUB + 75 * u
			arrow(p - u.orthogonal() * 20 * direction, p + u.orthogonal() * 20 * direction, GOLD)
	badge("?" if reading else bias.favored_label, Vector2(507, 67), GOLD if reading else MINT, 201, 23)
	for i in 2:
		var box := Rect2(337 + i * 172, 116, 168, 84)
		draw_rect(box, Art.RED if bets[i] == "RED" else INK)
		draw_rect(box, MINT if hot(i) or (done and bets[i] == bias.favored_label) else GOLD, false, 3)
		label(bets[i], box.get_center(), 24, Art.BRASS if reading else PAPER)
		if picked == i:
			Art.chip(self, box.get_center() + Vector2(53, 21), 5, 19, MINT if won else PINK, true)
