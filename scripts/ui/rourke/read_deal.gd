extends "res://scripts/ui/rourke/side_game.gd"
## A rehearsal only. No cards or randomness come from the playable shoe.


const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Wardrobe := preload("res://scripts/ui/character_wardrobe.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const PACK := Vector2(569, 87)
const UP := Vector2(278, 99)
const HOLE := Vector2(363, 99)
const REST := Vector2(468, 20)
const DRAW := Vector2(588, 34)
const DEAL_TIME := 3.45
const SCALE := 1.6

enum Tell { CLEAN, SHOE, HIDDEN }
enum Phase { READY, DEALING, CALL, REVIEW, DONE }

var _phase := Phase.READY
var _seed := 0
var _high := false
var _reduced := false
var _round := 0
var _correct := false
var _won := true
var _elapsed := 0.0
var _clock := 0.0


func _init() -> void:
	size = Vector2(720, 200)
	clip_contents = true


func configure_seed(seed_value: int) -> void:
	_seed = seed_value


func start(high: bool, reduced: bool) -> void:
	_high = high
	_reduced = reduced
	_round = 0
	_correct = false
	_won = true
	_clock = 0.0
	_elapsed = 0.0
	_set_phase(Phase.READY)


func _tell() -> int:
	# Six ordered pairs. Watching a replay never changes either deal.
	var pair := posmod(_seed, 6)
	return pair % 3 if _round == 0 else (pair + (1 if pair < 3 else 2)) % 3


func prompt() -> String:
	match _phase:
		Phase.READY:
			return "Two taps? Shoe. Thumb stays under? Hidden card."
		Phase.DEALING:
			return "Watch the shoe, then his thumb."
		Phase.CALL:
			if _reduced:
				return ["Both cards slid out. He let go right away.",
					"He tapped the stack into line twice.",
					"His thumb stayed under the face-down card."][_tell()]
			return "What did Rourke do?"
	var result := "Right. " if _correct else "Missed it. "
	return result + ["Clean deal. He let go of both cards.",
		"Shoe. He squared the stack twice.",
		"Hidden card. His thumb stayed underneath."][_tell()]


func hint() -> String:
	match _phase:
		Phase.READY:
			return "Neither? Clean deal. Get both reads right." if _high else "Neither? Clean deal. Replay any time."
		Phase.DEALING, Phase.CALL:
			return ("Deal %d of 2   ·   " % (_round + 1) if _high else "") + "Replay is free."
		Phase.REVIEW:
			return "Ready to read his second deal?"
	if _high and _correct and not _won:
		return "You caught the second deal but missed the first."
	return ["Play on when there’s no tell.", "Challenge the shoe to stop a stacked deck.",
		"Challenge the hidden card to stop a swap."][_tell()]


func choices() -> Array[String]:
	var options: Array[String] = []
	match _phase:
		Phase.READY:
			options.append("Watch deal")
		Phase.CALL:
			options.assign(["Clean deal", "Shoe", "Hidden card", "Replay"])
		Phase.REVIEW:
			options.append("Watch deal 2")
	return options


func play(index: int) -> void:
	if index < 0 or index >= choices().size():
		return
	if _phase != Phase.CALL or index == 3:
		if _phase == Phase.REVIEW:
			_round += 1
		_elapsed = 0.0
		_set_phase(Phase.CALL if _reduced else Phase.DEALING)
		return
	_correct = index == _tell()
	_won = _won and _correct
	if _high and _round == 0:
		_set_phase(Phase.REVIEW)
	else:
		_set_phase(Phase.DONE)
		finished.emit(_won)


func _set_phase(next: Phase) -> void:
	_phase = next
	queue_redraw()
	changed.emit()


func advance(delta: float) -> void:
	if not is_visible_in_tree() or _reduced:
		return
	_clock += delta
	if _phase == Phase.DEALING:
		_elapsed += delta
		if _elapsed >= DEAL_TIME:
			_set_phase(Phase.CALL)
	queue_redraw()


func _draw() -> void:
	var t := _elapsed if _phase == Phase.DEALING else DEAL_TIME
	var freeze := _phase in [Phase.REVIEW, Phase.DONE] or (_reduced and _phase == Phase.CALL)
	var tap := 0.0
	var hold := 0.0
	if _tell() == Tell.SHOE:
		var distance := minf(absf(t - 0.32), absf(t - 0.75))
		tap = 1.0 if freeze else 1.0 - smoothstep(0.04, 0.19, distance)
	elif _tell() == Tell.HIDDEN:
		hold = 1.0 if freeze else smoothstep(2.18, 2.49, t) * (1.0 - smoothstep(3.04, 3.41, t))
	var first := smoothstep(0.97, 1.53, t)
	var second := smoothstep(1.85, 2.35, t)
	var palm := REST.lerp(DRAW, smoothstep(0.0, 0.19, t))
	palm = palm.lerp(UP + Vector2(22, -55), first)
	palm = palm.lerp(DRAW, smoothstep(1.54, 1.84, t))
	palm = palm.lerp(HOLE + Vector2(22, -55), second)
	palm = palm.lerp(REST, smoothstep(2.36, 2.65, t))
	palm = palm.lerp(DRAW + Vector2(-12, 25), tap)
	palm = palm.lerp(HOLE + Vector2(68, 5), hold).round()
	_felt()
	_shoe(tap)
	var other := Vector2(180, 21 + roundf(sin(_clock * 2.1) * 1.5))
	_hand(other, -1)
	_thumb(other, -1, 0)
	if first > 0:
		_card(UP, first, true, 0.0)
	# At the swap the corner rides on the thumb. Otherwise the dealer
	# pushes the back of the card and withdraws his whole hand together.
	if hold > 0:
		_thumb(palm, 1, hold)
	if second > 0:
		_card(HOLE, second, false, hold)
	_hand(palm, 1)
	if hold <= 0:
		_thumb(palm, 1, 0)
	if tap > 0.4:
		_impact(tap, freeze or t > 0.55)
	if hold > 0.5:
		Art._glint(self, HOLE + Vector2(39, 36), 8, Table.GOLD)


func _felt() -> void:
	var field := Rect2(0, 0, 720, 200)
	Room.wash(self, field, Color("#381326"), Table.WINE)
	Room._pool(self, Vector2(356, 92), Vector2(398, 227), Color("#a43548b0"))
	for y in [16, 176]:
		draw_polyline(Table.rail_path(field, y, 13 if y == 16 else -14, 40), Table.ETCH, 1.5)
	Table._wood(self, field, 0, 10)
	Table._wood(self, field, 184, 16)
	Table._seal(self, Vector2(321, 99))
	for p in [UP, HOLE]:
		draw_rect(Rect2(p - Vector2(37, 52), Vector2(74, 104)), Table.ETCH, false, 1)
	surface_label_centered_plain("HIDDEN CARD", Rect2(297, 153, 132, 20), 13, Table.GOLD)
	for i in 16:
		var at := Vector2(22 + 45 * i, 192)
		var light := pow(maxf(0, cos(i * 0.45 - _clock)), 10)
		Table.diamond(self, at, Vector2(6, 3), Table.BRASS.lerp(Table.IVORY, light))
	var tray := Rect2(34, 74, 119, 65)
	Table.panel(self, tray)
	draw_rect(tray.grow(-5), Table.WALNUT, false, 2)
	for i in 3:
		draw_set_transform(Vector2(61 + i * 32, 116), 0, Vector2(1.32, 1.32))
		Table._pile(self, Vector2.ZERO, [6, 8, 5][i], [Table.ROSE, Table.GOLD, Table.MINT][i])
	draw_set_transform(Vector2.ZERO, 0.0)


func _shoe(tap: float) -> void:
	var body := Rect2(504, 25, 130, 134)
	draw_rect(Rect2(body.position + Vector2(7, 7), body.size), Table.SHADOW)
	Room.wash(self, body, Table.COPPER, Table.VELVET)
	Room.rim(self, body, Table.GOLD)
	draw_rect(body.grow(-6), Table.INK)
	for i in 7:
		var at := Vector2(520 + i * 2, 51 - i * 2)
		draw_rect(Rect2(at, Vector2(71, 95)), Table.BRASS if i % 2 else Table.IVORY)
	var packet := Rect2(PACK - Vector2(34, 48) + Vector2(-9, 5) * tap, Vector2(68, 96))
	Table.back(self, packet)
	var lip := Rect2(506, 126, 126, 31)
	Room.wash(self, lip, Table.WALNUT, Table.VELVET)
	draw_rect(Rect2(506, 126, 126, 2), Table.GOLD)
	surface_label_centered_plain("S H O E", lip, 16, Table.IVORY)
	for x in [518, 620]:
		Room.diamond(self, Vector2(x, 141), Vector2(4, 6), Table.GOLD)


func _card(target: Vector2, amount: float, face_up: bool, hold: float) -> void:
	var base := PACK.lerp(target, amount)
	var lift := sin(PI * amount)
	var turn := smoothstep(0.32, 0.83, amount) if face_up else 0.0
	var width := maxf(0.035, absf(cos(turn * PI)))
	var half := Table.CARD * SCALE * 0.5
	var center := base - Vector2(0, 18 * lift + 7 * hold)
	draw_rect(Rect2(base - half + Vector2(3, 5), half * 2.0), Table.SHADOW)
	draw_set_transform(center, -0.13 * lift - 0.09 * hold, Vector2(width, 1))
	if turn < 0.5:
		Table.back(self, Rect2(-half, half * 2.0))
	else:
		var face := {"rank": 9, "suit": 1} if _round == 0 else {"rank": 12, "suit": 0}
		Table.card(self, face, -half, SCALE)
	draw_set_transform(Vector2.ZERO, 0.0)


func _hand(p: Vector2, side: int) -> void:
	Room._pool(self, p + Vector2(3, 17), Vector2(48, 53), Table.SHADOW)
	Wardrobe.draw_sleeve(self, Vector2(360 + side * 84, -97), p - Vector2(0, 14), side, 5.4, Art.SUIT, Table.IVORY)
	Art._box(self, p, -21, -32, 42, 10, Table.IVORY)
	Art._box(self, p, -22, -32, 44, 3, Table.GOLD)
	Art._box(self, p, -24, -22, 48, 48, Art.INK)
	Art._box(self, p, -22, -22, 44, 46, Art.SKIN)
	Art._box(self, p, -20, -18, 36, 6, Art.BLUSH)
	for i in 4:
		var finger := p + Vector2((i * 11 - 16) * side, 10)
		var length: int = [28, 32, 29, 21][i]
		Art._box(self, finger, -6, 5, 12, length, Art.INK)
		Art._box(self, finger, -5, 0, 10, length + 2, Art.SKIN)
		Art._box(self, finger, -4, 0, 8, 4, Art.BLUSH)
		Art._box(self, finger, -3, length - 6, 6, 6, Art.BLUSH)
	if side == 1:
		Art._box(self, p, 0, 14, 12, 9, Table.GOLD)
		Room.diamond(self, p + Vector2(6, 18), Vector2(5, 6), Art.SILK)
		Art._box(self, p, 3, 15, 3, 3, Table.IVORY)


func _thumb(p: Vector2, side: int, hold: float) -> void:
	var joint := p + Vector2(-32 * side, 15 + 13 * hold)
	var tip := joint + Vector2(-side * (5 + 14 * hold), 12)
	var path := PackedVector2Array([p - Vector2(15 * side, 6), joint, tip])
	draw_polyline(path, Art.INK, 18)
	draw_polyline(path, Art.SKIN, 14)
	draw_line(joint + Vector2(-3 * side, -1), tip, Art.BLUSH, 6)
	draw_circle(tip, 7, Art.BLUSH)


func _impact(amount: float, twice: bool) -> void:
	var p := Vector2(522, 78)
	Art._glint(self, p, roundi(11 * amount), Table.IVORY)
	for i in (2 if twice else 1):
		var x := 649 + 21 * i
		draw_polyline([Vector2(x, 62), Vector2(x + 7, 71), Vector2(x + 14, 62)], Table.GOLD, 4)
		draw_line(Vector2(x + 7, 44), Vector2(x + 7, 70), Table.IVORY, 4)


# The shared salon card renderer asks its host to print the rank.
func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
