extends "res://scripts/ui/rourke/side_game.gd"
## One practice hand. The pulses use Hi-Lo without touching the live shoe.
signal sounded(index: int)

const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const SCALE := 2.35
const DECK := Vector2(251, 120)
const PILES := [Vector2(424, 67), Vector2(531, 164), Vector2(637, 67)]
const TINT := [Table.MINT, Table.IVORY, Table.ROSE]
var _drag := false
var _hand := DECK
var _hot := -1
const FIELD := Rect2(0, 0, 720, 240)

var cards: Array[Dictionary] = []
var count := 0
var hits := 0
var done := true
var _rng := RngStream.new()
var _values: Array[int] = []
var _reduced := false
var _clock := 0.0
var _elapsed := 0.0


func _init() -> void:
	size = FIELD.size


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	_reduced = reduced
	_clock = 0.0
	_elapsed = 0.0
	count = 0
	hits = 0
	done = false
	cards.clear()
	_values.clear()
	# Include all three Hi-Lo decisions, in a different order every deal.
	var wanted := [1, -1, 0]
	for extra in difficulty:
		wanted.append(_rng.pick([1, -1, 0]))
	for card: Dictionary in CardShoe.build_shoe(1, _rng):
		var value := int(CardShoe.remaining_composition([card]).hi_lo_remaining_bias)
		if value not in wanted:
			continue
		wanted.erase(value)
		cards.append(card)
		_values.append(value)
		if wanted.is_empty():
			break
	queue_redraw()
	changed.emit()


func prompt() -> String:
	return "Sort the card!"


func instruction() -> String:
	return "Drag to its count or tap the chip."


func target_at(point: Vector2) -> int:
	for i in PILES.size():
		if point.distance_to(PILES[i]) <= 62:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if done or paused:
		return
	if event is InputEventMouseMotion:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_drag = false
		_hot = target_at(event.position)
		_hand = event.position
		mouse_default_cursor_shape = CURSOR_DRAG if _drag else CURSOR_POINTING_HAND
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var slot := target_at(event.position)
		if event.pressed:
			_drag = Rect2(DECK - Vector2(65, 88), Vector2(130, 176)).has_point(event.position)
			_pressed_target = slot
			_hand = event.position
		else:
			var drop: bool = not event.canceled and slot >= 0 and (_drag or slot == _pressed_target)
			_drag = false
			_pressed_target = -1
			if drop:
				play(slot)
		queue_redraw()


func choices() -> Array[String]:
	if done:
		return []
	return ["+1\n2 to 6", "0\n7 to 9", "−1\n10 to Ace"]


func play(index: int) -> void:
	if paused or done or index not in [0, 1, 2]:
		return
	var correct := index == 1 - _values[hits]
	if correct:
		count += _values[hits]
		hits += 1
		sounded.emit(0)
	_elapsed = 0.0
	done = not correct or hits == cards.size()
	queue_redraw()
	changed.emit()
	if done:
		finished.emit(correct)


func advance(delta: float) -> void:
	if _reduced or paused:
		return
	_clock += delta
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	Table.wash(self, FIELD, Table.VELVET, Table.WINE)
	Room._pool(self, Vector2(278, 105), Vector2(428, 218), Color("#d64961ad"))
	for y: int in [0, 224]:
		Table._wood(self, FIELD, y, 16)
		for i in 16:
			var glint := pow(maxf(0, cos(i * 0.47 - _clock)), 12)
			Table.diamond(self, Vector2(22 + 45 * i, y + 8), Vector2(6, 3), Table.BRASS.lerp(Table.IVORY, glint))
	for y: int in [22, 217]:
		draw_polyline(Table.rail_path(FIELD, y, 11 if y == 22 else -11, 32), Table.ETCH, 1.5)
	_tally()
	for i in PILES.size():
		var p: Vector2 = PILES[i]
		var tint: Color = TINT[i]
		var lit := not done and (i == _hot or ((difficulty == 0 or not assist.is_empty()) and i == 1 - _values[hits]))
		draw_circle(p + Vector2(2, 6), 53, Table.SHADOW)
		draw_circle(p, 52, Table.INK)
		draw_circle(p, 49, tint if lit else tint.darkened(0.4))
		for j in 12:
			var d := Vector2.from_angle(j * PI / 6.0)
			draw_line(p + 42 * d, p + 49 * d, Table.IVORY, 7)
		draw_circle(p, 40, Table.INK)
		if lit:
			draw_circle(p, 53, Table.GOLD, false, 3)
		surface_label_centered_plain(["+1", "0", "−1"][i], Rect2(p - Vector2(38, 30), Vector2(76, 36)), 30, tint)
		surface_label_centered_plain(["2–6", "7–9", "10–A"][i], Rect2(p - Vector2(38, -4), Vector2(76, 25)), 18, Table.IVORY)
	var half := Table.CARD * SCALE * 0.5
	for i in 3:
		Table.back(self, Rect2(DECK - half + Vector2(i * 4, -i * 3), 2 * half))
	if hits < cards.size():
		var where := DECK + Vector2(0, 0 if _reduced else 3 * sin(_clock * 5))
		if _drag and not expired:
			where = _hand.clamp(half, FIELD.size - half) - Vector2(28, 0)
		Table.card(self, cards[hits], where - half, SCALE)
		if not _drag:
			draw_rect(Rect2(where - half, half * 2).grow(3), Table.GOLD, false, 2)
	if hits > 0 and not _reduced and _elapsed < 0.32:
		var t := smoothstep(0, 0.32, _elapsed)
		var to: Vector2 = PILES[1 - _values[hits - 1]]
		var scale_down := SCALE * (1.0 - t)
		Table.card(self, cards[hits - 1], DECK.lerp(to, t) - half * (1 - t), scale_down)


func _tally() -> void:
	var box := Rect2(22, 37, 145, 166)
	draw_rect(Rect2(box.position + Vector2(3, 5), box.size), Table.SHADOW)
	Table.wash(self, box, Table.COPPER, Table.WALNUT)
	Table.rim(self, box, Table.GOLD)
	Table.panel(self, box.grow(-6))
	surface_label_centered_plain("COUNT", Rect2(22, 51, 145, 32), 19, Table.GOLD)
	var pop := 0.0
	if hits > 0 and not _reduced:
		pop = sin(PI * minf(1.0, _elapsed / 0.30))
	var ink := Table.MINT if count > 0 else Table.ROSE if count < 0 else Table.IVORY
	var label := "%+d" % count if count != 0 else "0"
	surface_label_centered_plain(label, Rect2(22, 77, 145, 79), roundi(54 + 7 * pop), ink)
	for i in cards.size():
		var p := Vector2(94 + (i - (cards.size() - 1) * 0.5) * 24, 172)
		Table.diamond(self, p, Vector2(11, 13), Table.GOLD if i < hits else Table.BRASS)
		Table.diamond(self, p, Vector2(8, 10), Table.MINT if i < hits else Table.INK)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
