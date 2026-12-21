extends "res://scripts/ui/rourke/side_game.gd"
## Follow the lucky seven. A replay uses the same starting spot and moves.


const Room := preload("res://scripts/games/blackjack/back_room.gd")
const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const LABELS := ["Left", "Middle", "Right"]
const PAIRS := [Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 2)]
const CLARET := Color("#731f36")
const FLUTING := [Room.GOLD, Room.IVORY, Room.BRASS]
const COVER_TIME := 0.52
const REVEAL_TIME := 0.48

enum Phase { READY, COVER, SWAP, PICK, REVEAL, DONE }

var _seed := 1
var _moves: Array[Vector2i] = []
var _opening := 0
var _chip := 0
var _step := 0
var _guess := -1
var _phase := Phase.READY
var _reduced := false
var _swap_time := 1.36
var _elapsed := 0.0


func _init() -> void:
	size = Vector2(720, 200)


func configure_seed(seed_value: int) -> void:
	_seed = seed_value


func start(high: bool, reduced: bool) -> void:
	_reduced = reduced
	_swap_time = 0.91 if high else 1.36
	var rng := RngStream.new()
	rng.configure(_seed)
	_opening = rng.randi_range(0, 2)
	_moves.clear()
	var pair := rng.randi_range(0, 2)
	for _i in range(4 if high else 2):
		_moves.append(PAIRS[pair])
		# Don't undo the previous swap. Every two moves involve all three cups.
		pair = (pair + rng.randi_range(1, 2)) % 3
	_replay()


func _replay() -> void:
	_chip = _opening
	_guess = -1
	_step = 0
	_enter(Phase.READY)


func _enter(next: Phase) -> void:
	_phase = next
	_elapsed = 0.0
	queue_redraw()
	changed.emit()


func prompt() -> String:
	match _phase:
		Phase.READY:
			return "Watch the chip. Follow the cup that covers it."
		Phase.COVER:
			return "Rourke covers the chip."
		Phase.SWAP:
			if _reduced:
				var pair := _moves[_step]
				return "%s and %s will trade places." % [LABELS[pair.x], LABELS[pair.y]]
			return "Follow the cup hiding the chip."
		Phase.PICK:
			return "Which cup is the chip under?"
		_:
			return "You found it!" if _chip == _guess else "The chip was under the %s cup." % LABELS[_chip].to_lower()


func hint() -> String:
	match _phase:
		Phase.READY, Phase.COVER:
			return "Rourke will make %d swaps." % _moves.size()
		Phase.SWAP:
			if _reduced:
				return "Picture where the chip will land."
			return "Swap %d of %d" % [_step + 1, _moves.size()]
		Phase.PICK:
			return "Pick a cup or watch the same shuffle again for free."
		_:
			return "You chose the %s cup." % LABELS[_guess].to_lower()


func choices() -> Array[String]:
	match _phase:
		Phase.READY:
			return ["Start shuffle"]
		Phase.SWAP:
			if _reduced:
				return ["Swap %d of %d" % [_step + 1, _moves.size()]]
		Phase.PICK:
			return ["Left cup", "Middle cup", "Right cup", "Watch again"]
	return []


func play(index: int) -> void:
	if index < 0 or index >= choices().size():
		return
	match _phase:
		Phase.READY:
			_enter(Phase.SWAP if _reduced else Phase.COVER)
		Phase.SWAP:
			_apply_swap()
		Phase.PICK:
			if index == 3:
				_replay()
			else:
				_guess = index
				_enter(Phase.REVEAL)


func _apply_swap() -> void:
	var pair := _moves[_step]
	if _chip == pair.x:
		_chip = pair.y
	elif _chip == pair.y:
		_chip = pair.x
	_step += 1
	_enter(Phase.PICK if _step == _moves.size() else Phase.SWAP)


func advance(delta: float) -> void:
	# Give a dropped frame a little slack without skipping a crossing.
	_elapsed += minf(delta, 0.08)
	if not _reduced:
		queue_redraw()
	match _phase:
		Phase.COVER:
			if _elapsed >= COVER_TIME:
				_enter(Phase.SWAP)
		Phase.SWAP:
			if not _reduced and _elapsed >= _swap_time:
				_apply_swap()
		Phase.REVEAL:
			if _elapsed >= REVEAL_TIME:
				_phase = Phase.DONE
				finished.emit(_guess == _chip)


func _seat(i: int) -> Vector2:
	return Vector2(148 + i * 212, 118)


func _draw() -> void:
	_counter()
	var clock := 0.0 if _reduced else _elapsed
	if _phase == Phase.SWAP:
		var pair := _moves[_step]
		if _reduced:
			_mark_exchange(pair)
		else:
			_slide(pair, _elapsed / _swap_time)
			return
	var lift := 0.0
	if _phase == Phase.READY:
		lift = 1.0 + 0.035 * sin(clock * 3.0)
	elif _phase == Phase.COVER:
		lift = 1.0 - smoothstep(0.0, 0.69, _elapsed / COVER_TIME)
	elif _phase in [Phase.REVEAL, Phase.DONE]:
		lift = 1.0 if _reduced else smoothstep(0.0, 0.35, _elapsed)
	for i in range(3):
		var p := _seat(i)
		var raised := lift if i == _chip or i == _guess else 0.0
		if raised > 0.0 and i == _chip:
			_seven(p, clock)
		var cup := p - Vector2(0, 46 * raised)
		_cup(cup)
		if raised > 0.0:
			_grip(cup, 1 if i == _chip else -1, smoothstep(0.0, 0.28, raised))


func _slide(pair: Vector2i, t: float) -> void:
	var p := _seat(pair.x)
	var q := _seat(pair.y)
	var cross := smoothstep(0.16, 0.81, t)
	var arc := Vector2(0, 38 * sin(PI * cross))
	var far := p.lerp(q, cross) - arc
	var near := q.lerp(p, cross) + arc
	var reach := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.82, 0.97, t))
	# Light both moving cups equally so the stationary cup stays legible
	# when the outside pair crosses over the middle.
	for base: Vector2 in [far, near]:
		Room._pool(self, base - Vector2(0, 19), Vector2(96, 52), Color(Room.GOLD, 0.44 * reach))
	_cup(far)
	_grip(far, -1, reach)
	_cup(_seat(3 - pair.x - pair.y))
	_cup(near)
	_grip(near, 1, reach)


func _mark_exchange(pair: Vector2i) -> void:
	var a := _seat(pair.x).x
	var b := _seat(pair.y).x
	draw_line(Vector2(a, 29), Vector2(b, 29), Room.GOLD, 3)
	for side: int in [-1, 1]:
		var tip := Vector2(a if side < 0 else b, 29)
		draw_colored_polygon([tip, tip + Vector2(-side * 13, -7), tip + Vector2(-side * 13, 7)], Room.IVORY)
		Room.diamond(self, tip + Vector2(0, 16), Vector2(6, 7), Room.GOLD)


func _oval(p: Vector2, radius: float, height: float, color: Color) -> void:
	draw_set_transform(p, 0, Vector2(1, height / radius))
	draw_circle(Vector2.ZERO, radius, color)
	draw_set_transform(Vector2.ZERO)


func _counter() -> void:
	Room.wash(self, Rect2(0, 0, 720, 200), Room.CARVING, Room.WALNUT)
	for y in [4, 13, 169, 195]:
		draw_rect(Rect2(0, y, 720, 2), Room.COPPER)
	var felt := Rect2(19, 11, 682, 155)
	Room.wash(self, felt, Color("#062522"), Room.FELT)
	Room._pool(self, Vector2(360, 100), Vector2(346, 90), Color("#a7dc8930"))
	Room.rim(self, felt, Room.GOLD)
	draw_rect(felt.grow(-5), Room.BRASS, false, 1)
	for x in [35, 685]:
		for y in [27, 150]:
			Room.diamond(self, Vector2(x, y), Vector2(6, 9), Room.GOLD)
		Room.diamond(self, Vector2(x, 89), Vector2(7, 30), Room.BRASS)
		Room.diamond(self, Vector2(x, 89), Vector2(5, 24), CLARET)
	for i in range(3):
		var p := _seat(i)
		_oval(p, 71, 27, Room.SHADOW)
		_oval(p, 67, 24, Room.BRASS)
		_oval(p, 65, 22, Color("#09392f"))
		var label := Rect2(p.x - 57, 171, 114, 25)
		var ink := Room.GOLD
		if _guess >= 0 and (i == _chip or i == _guess):
			ink = Room.MINT if i == _chip else Room.ROSE
		Room.wash(self, label, CLARET, Room.CARVING)
		Room.rim(self, label, ink)
		draw_string(DISPLAY, label.position + Vector2(0, 18), LABELS[i], HORIZONTAL_ALIGNMENT_CENTER, 114, 16, ink)


func _seven(p: Vector2, clock: float) -> void:
	Room._pool(self, p, Vector2(63, 32), Color(Room.MINT, 0.40))
	draw_circle(p, 20, Room.INK)
	draw_circle(p - Vector2(0, 2), 19, Room.MINT)
	var face := p - Vector2(0, 3)
	for i in range(8):
		var ray := Vector2.from_angle(i * TAU / 8)
		draw_line(face + 13 * ray, face + 18 * ray, Room.IVORY, 5)
	draw_circle(face, 13, Room.INK)
	draw_circle(face, 11, CLARET)
	draw_string(DISPLAY, face + Vector2(-10, 7), "7", HORIZONTAL_ALIGNMENT_CENTER, 20, 19, Room.IVORY)
	for side: int in [-1, 1]:
		var gleam := face + Vector2(side * 34, side * 6)
		var length := 6 + 3 * sin(clock * 5 + side)
		Room.diamond(self, gleam, Vector2(2, length), Room.IVORY)
		Room.diamond(self, gleam, Vector2(length, 2), Room.MINT)


func _cup(p: Vector2) -> void:
	# Tapered brass, with a rolled rim, ivory reflections and a claret seal.
	var crown := p - Vector2(0, 49)
	_oval(p + Vector2(4, 4), 56, 13, Room.SHADOW)
	_oval(p, 54, 12, Room.INK)
	_oval(p, 52, 10, Room.BRASS)
	_oval(p - Vector2(0, 3), 52, 10, Room.GOLD)
	var corners := [crown + Vector2(-38, 0), crown + Vector2(38, 0), p + Vector2(49, -3), p + Vector2(-49, -3)]
	draw_polygon(corners, [Room.BRASS, Room.GOLD, Room.COPPER, Room.WALNUT])
	for side: int in [-1, 1]:
		draw_line(crown + Vector2(38 * side, 0), p + Vector2(49 * side, -3), Room.INK, 2)
		for j in range(3):
			draw_line(crown + Vector2((21 + j * 5) * side, 1), p + Vector2((28 + j * 6) * side, -2), FLUTING[j], 4 if j == 0 else 2)
	_oval(crown, 40, 9, Room.CARVING)
	_oval(crown - Vector2(0, 2), 39, 8, Room.IVORY)
	_oval(crown - Vector2(0, 2), 33, 6, Room.BRASS)
	var seal := p - Vector2(0, 21)
	draw_circle(seal, 18, Room.CARVING)
	draw_circle(seal, 16, Room.GOLD)
	draw_circle(seal, 14, CLARET)
	draw_string(DISPLAY, seal + Vector2(-16, 7), "G", HORIZONTAL_ALIGNMENT_CENTER, 32, 19, Room.IVORY)
	draw_rect(Rect2(crown - Vector2(6, 12), Vector2(12, 11)), Room.WALNUT)
	_oval(crown - Vector2(0, 11), 12, 5, Room.GOLD)
	_oval(crown - Vector2(2, 13), 8, 2, Room.IVORY)


func _grip(cup: Vector2, side: int, reach: float) -> void:
	var palm := Vector2(cup.x + side * 7, lerpf(-24, cup.y - 70, reach))
	var cuff := palm - Vector2(0, 11)
	var sleeve := Vector2(cup.x + side * 34, -32)
	draw_line(sleeve, cuff, Room.INK, 39)
	draw_line(sleeve, cuff, Color("#232438"), 33)
	draw_rect(Rect2(cuff - Vector2(16, 8), Vector2(32, 10)), Room.IVORY)
	draw_rect(Rect2(palm - Vector2(17, 11), Vector2(34, 27)), Room.INK)
	draw_rect(Rect2(palm - Vector2(15, 10), Vector2(30, 23)), Color("#8b5c49"))
	for i in range(3):
		draw_rect(Rect2(palm + Vector2(i * 8 - 9, 3), Vector2(2, 10)), Color("#542e2e"))
	draw_rect(Rect2(palm - Vector2(14, 10), Vector2(25, 4)), Color("#c58b62"))
	if side > 0:
		draw_rect(Rect2(palm + Vector2(2, 1), Vector2(7, 12)), Room.GOLD)
		Room.diamond(self, palm + Vector2(5, 6), Vector2(4, 5), Color("#ff466d"))


func target_at(point: Vector2) -> int:
	if _phase == Phase.PICK:
		for i in 3:
			if Rect2(_seat(i) - Vector2(75, 84), Vector2(150, 150)).has_point(point):
				return i
	return -1
