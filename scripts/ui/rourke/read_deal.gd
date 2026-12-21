extends "res://scripts/ui/rourke/side_game.gd"
## A rehearsal only. No cards or randomness come from the playable shoe.


const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Art := preload("res://scripts/ui/rourke/escort_art.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const PACK := Vector2(569, 87)
const UP := Vector2(278, 99)
const HOLE := Vector2(363, 99)
const REST := Vector2(465, 21)
const DRAW := Vector2(617, 10)
const OUTLINE := Color("#271427")
const SHADE := Color("#623537")
const SKIN := Color("#a8664d")
const LIGHT := Color("#ce8961")
const NAIL := Color("#e4ae86")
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
			return "Look to the right. After he deals, pick what you saw."
		Phase.DEALING:
			return "Watch the stack on the right, then the card in the middle."
		Phase.CALL:
			if _reduced:
				return ["Both cards slid out. He let go right away.",
					"He tapped the stack twice.",
					"His thumb stayed under the face-down card."][_tell()]
			return "What did you see?"
	if _high and _correct and not _won:
		return "You got the second deal right but missed the first."
	var result := "Correct. " if _correct else "Missed it. "
	return result + ["He did neither.", "He tapped twice.",
		"His thumb stayed under the card."][_tell()]


func hint() -> String:
	match _phase:
		Phase.READY:
			return "Look for two taps or a thumb under a card. " + ("Get both deals right." if _high else "You can replay.")
		Phase.DEALING, Phase.CALL:
			return ("Deal %d of 2   ·   " % (_round + 1) if _high else "") + "Two taps on the stack, a thumb under a card, or neither?"
		Phase.REVIEW:
			return "Watch the second deal when you’re ready."
	return ["He dealt both cards and let go.", "Two taps can mean he picked which cards come next.",
		"He can swap a card while his thumb is under it."][_tell()]


func choices() -> Array[String]:
	var options: Array[String] = []
	match _phase:
		Phase.READY:
			options.append("Watch deal")
		Phase.CALL:
			options.assign(["Neither", "Two taps", "Thumb under card", "Watch again"])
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
	var t := _elapsed if _phase in [Phase.READY, Phase.DEALING] else DEAL_TIME
	var freeze := _phase in [Phase.REVIEW, Phase.DONE] or (_reduced and _phase == Phase.CALL)
	var tap := 0.0
	var reach := 0.0
	var hold := 0.0
	if _tell() == Tell.SHOE:
		var distance := minf(absf(t - 0.32), absf(t - 0.75))
		tap = 1.0 if freeze else 1.0 - smoothstep(0.04, 0.19, distance)
	elif _tell() == Tell.HIDDEN:
		# Clear the right edge before the thumb slides under the corner.
		reach = 1.0 if freeze else smoothstep(2.28, 2.47, t) * (1.0 - smoothstep(3.23, 3.44, t))
		hold = 1.0 if freeze else smoothstep(2.47, 2.67, t) * (1.0 - smoothstep(3.04, 3.23, t))
	var first := smoothstep(0.97, 1.53, t)
	var second := smoothstep(1.85, 2.35, t)
	var deal := smoothstep(0.0, 0.21, t) * (1.0 - smoothstep(2.35, 2.65, t))
	var wrist := DRAW
	var reset := smoothstep(1.48, 1.84, t)
	var pitch := first * (1.0 - reset)
	wrist = wrist.lerp(UP + Vector2(69, -84), pitch)
	wrist = wrist.lerp(HOLE + Vector2(63, -78), second)
	wrist.y -= 20 * sin(PI * reset) + 8 * sin(PI * first) + 5 * sin(PI * second)
	wrist = REST.lerp(wrist, deal)
	wrist = wrist.lerp(Vector2(598, 34), tap)
	wrist = wrist.lerp(Vector2(466, 52), reach).lerp(Vector2(448, 76), hold).round()
	var tilt := lerpf(0.17, 0.33 + 0.20 * pitch + 0.09 * second, deal) - 0.16 * tap
	tilt = lerpf(tilt, 0.07, reach)
	var grip := lerpf(0.12, 0.49, deal) + 0.34 * tap
	grip = lerpf(grip, 0.65, reach)
	_felt()
	_shoe(tap)
	var other := Vector2(173, 22 + roundf(sin(_clock * 2.1)))
	_hand(other, -1, -0.14, 0.24, 0)
	if first > 0:
		_card(UP, first, true, 0.0)
	# During the lift the packet covers the thumb, but never the fingers.
	if second > 0 and hold <= 0:
		_card(HOLE, second, false, hold)
	_hand(wrist, 1, tilt, grip, hold)
	if tap > 0.4:
		_impact(tap, freeze or t > 0.55)
	if hold > 0.5:
		Art._glint(self, HOLE + Vector2(37, 24), 7, Table.GOLD)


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
	var center := base - Vector2(0, (12 if face_up else 6) * lift + 9 * hold)
	var shadow_size := Vector2(half.x * width, half.y)
	draw_rect(Rect2(base - shadow_size + Vector2(3, 5), shadow_size * 2.0), Table.SHADOW)
	draw_set_transform(center, -0.13 * lift - 0.07 * hold, Vector2(width, 1))
	if turn < 0.5:
		Table.back(self, Rect2(-half, half * 2.0))
		if hold > 0:
			var corner := 19.0 * hold
			draw_colored_polygon([half, half - Vector2(corner, 0), half - Vector2(0, corner)], Table.IVORY)
			draw_line(half - Vector2(corner, 0), half - Vector2(0, corner), Table.GOLD, 2)
	else:
		var face := {"rank": 9, "suit": 1} if _round == 0 else {"rank": 12, "suit": 0}
		Table.card(self, face, -half, SCALE)
	draw_set_transform(Vector2.ZERO, 0.0)


func _facet(ink: Color, xy: Array) -> void:
	var path := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		path.append(Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(path, ink)


# Both hands share a wrist origin with their sleeves. Mirror the resting
# pose so the thumbs face one another across the two cards.
func _hand(wrist: Vector2, side: int, tilt: float, grip: float, hold: float) -> void:
	var mirror := Vector2(side, 1)
	var shadow := wrist + Vector2(3, 48).rotated(tilt)
	Room._pool(self, shadow, Vector2(53, 64), Table.SHADOW)
	draw_set_transform(wrist, tilt, mirror)
	_thumb(hold)
	if hold > 0:
		draw_set_transform(Vector2.ZERO, 0)
		_card(HOLE, 1.0, false, hold)
		draw_set_transform(wrist, tilt, mirror)
	_facet(OUTLINE, [-19,-3, 19,-3, 20,7, 28,24, 28,40, 23,47, -24,49, -29,41, -29,25, -20,7])
	_facet(SHADE, [-17,-1, 17,-1, 18,8, 26,24, 26,40, 23,44, -23,47, -27,40, -27,26, -18,8])
	_facet(SKIN, [-17,3, 14,3, 15,10, 23,25, 22,37, 15,43, -22,45, -26,38, -26,26, -18,11])
	_facet(LIGHT, [-17,8, -12,8, -15,21, -22,34, -25,33, -25,26])
	_facet(LIGHT, [-8,12, -4,9, -3,26, -8,35, -10,34])
	_facet(Color("#b37454"), [2,10, 5,10, 12,28, 11,34, 7,33])
	# The pinky and ring finger fold first. Index and middle stay on the stock.
	_digit(Vector2(21, 35), 30, 5, 6, grip, 14)
	_digit(Vector2(9, 39), 39, 6, 3, grip, 16)
	_digit(Vector2(-5, 41), 44, 7, -1, grip, 9)
	_digit(Vector2(-19, 40), 39, 7, -5, grip, 5)
	if side == 1:
		_signet()
	_cuff()
	draw_set_transform(Vector2.ZERO, 0)


func _digit(root: Vector2, length: int, width: int, splay: int, grip: float, curl: int) -> void:
	var h := length - roundi(grip * curl)
	var bend := roundi(splay * (1.0 - grip) - 3 * grip)
	var tip := root + Vector2(bend, h)
	var joint := root + Vector2(roundi(bend * 0.4), roundi(h * 0.55))
	var r := Vector2(width, 0)
	var narrow := Vector2(width - 1, 0)
	var pad := tip - Vector2(0, 4)
	var contour := PackedVector2Array([root - r, joint - r, pad - narrow,
		tip - Vector2(2, 0), tip + Vector2(2, 0), pad + narrow, joint + r, root + r])
	draw_colored_polygon(contour, SKIN)
	draw_colored_polygon([root + r, joint + r, pad + narrow, tip + Vector2(2, 0),
		tip - Vector2(2, 0), pad + narrow - Vector2(3, 1), joint + r - Vector2(3, 1)], SHADE)
	draw_polyline(contour, OUTLINE, 2)
	draw_rect(Rect2(root - Vector2(width - 2, 3), Vector2(width + 1, 5)), LIGHT)
	draw_line(root - r + Vector2(3, 4), joint - r + Vector2(3, -2), LIGHT, 2)
	draw_rect(Rect2(joint - Vector2(3, 1), Vector2(6, 2)), SHADE)
	if h >= 23:
		draw_rect(Rect2(tip - Vector2(3, 10), Vector2(6, 6)), LIGHT)
		draw_rect(Rect2(tip - Vector2(3, 9), Vector2(5, 3)), NAIL)


func _thumb(hold: float) -> void:
	var x := -39 - roundi(19 * hold)
	var y := 58 - roundi(11 * hold)
	_facet(OUTLINE, [-17,8, -30,19, -37,30, x-7,y-10, x-7,y-4, x-3,y, x+4,y,
		x+8,y-5, -24,39, -14,32])
	_facet(SKIN, [-17,10, -29,21, -35,31, x-5,y-9, x-5,y-5, x-2,y-2, x+3,y-2,
		x+6,y-6, -23,37, -14,32])
	_facet(LIGHT, [-20,16, -32,31, x-4,y-9, x-1,y-8, -28,32])
	draw_line(Vector2(-37, 35), Vector2(-32, 38), SHADE, 2)
	draw_rect(Rect2(x-3, y-11, 6, 6), NAIL)


func _signet() -> void:
	draw_rect(Rect2(2, 43, 14, 10), Table.INK)
	draw_rect(Rect2(2, 44, 14, 7), Table.BRASS)
	draw_rect(Rect2(2, 44, 11, 4), Table.GOLD)
	Room.diamond(self, Vector2(9, 47), Vector2(7, 7), Table.GOLD)
	Room.diamond(self, Vector2(9, 47), Vector2(5, 5), Table.WINE)
	Room.diamond(self, Vector2(9, 46), Vector2(4, 3), Art.SILK)
	draw_rect(Rect2(6, 44, 3, 2), Table.IVORY)


func _cuff() -> void:
	_facet(Art.INK, [-34,-110, 34,-110, 28,-10, 22,-8, 22,2, -23,2, -23,-8, -28,-8])
	_facet(Art.SUIT, [-31,-110, 31,-110, 25,-13, -26,-13])
	_facet(Color("#323550"), [-25,-105, -17,-105, -13,-25, -22,-15])
	_facet(Color("#252b42"), [22,-61, 25,-18, 5,-18])
	draw_rect(Rect2(-25, -17, 50, 3), Art.GUARD)
	draw_rect(Rect2(-21, -10, 41, 10), Color("#cfad90"))
	draw_rect(Rect2(-21, -10, 34, 7), Table.IVORY)
	draw_rect(Rect2(-20, -10, 4, 9), Color.WHITE)
	draw_rect(Rect2(10, -9, 8, 8), Table.BRASS)
	Room.diamond(self, Vector2(14, -6), Vector2(4, 4), Table.GOLD)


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
