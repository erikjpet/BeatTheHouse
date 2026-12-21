extends "res://scripts/ui/rourke/side_game.gd"
## One practice hand. The pulses use Hi-Lo without touching the live shoe.
signal sounded(index: int)

const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const SCALE := 2.15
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
	return "Count the card!"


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


func _spot(i: int) -> Vector2:
	return Vector2(276 + minf(135.0, 520.0 / cards.size()) * (i - (cards.size() - 1) * 0.5), 177)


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
	for i in cards.size():
		var p := _spot(i)
		var active := i == hits and not done and not expired
		var box := Rect2(p - Vector2(45, 140), Table.CARD * SCALE)
		var lift := 0.0
		if not _reduced:
			lift = 10 * (1.0 - smoothstep(0, 0.26, _clock - i * 0.045))
			if active:
				lift += 3 + 2 * sin(_clock * 5)
		if active:
			Room._pool(self, box.get_center(), Vector2(91, 120), Color(Table.GOLD, 0.55))
			draw_rect(Rect2(box.position - Vector2(0, lift), box.size).grow(5), Table.GOLD, false, 3)
		Table.card(self, cards[i], box.position, SCALE, lift)
		if active:
			_pulse(p, _values[i])
		elif i < hits:
			_locked(p, _values[i], i == hits - 1)
		elif i == hits:
			draw_circle(p, 27, Table.INK)
			for side in [-1, 1]:
				var v := Vector2(11, side * 11)
				draw_line(p - v, p + v, Table.ROSE, 5, true)
	_tally()


func _pulse(p: Vector2, value: int) -> void:
	var show_value := difficulty == 0 or not assist.is_empty()
	var color := Table.GOLD
	if show_value:
		color = Table.MINT if value > 0 else Table.ROSE if value < 0 else Table.IVORY
	var radius := 31.0 if _reduced else 31 + 1.6 * sin(_clock * 6)
	Room._pool(self, p, Vector2(63, 56), Color(color, 0.55))
	draw_circle(p + Vector2(2, 4), radius + 5, Table.SHADOW)
	draw_circle(p, radius + 5, Table.INK)
	draw_circle(p, radius - 5, Table.INK.lerp(color, 0.21))
	draw_arc(p, radius, -PI / 2, TAU - PI / 2, 72, color, 5, true)
	var label := "%+d" % value if value != 0 else "0"
	surface_label_centered_plain(label if show_value else "?", Rect2(p - Vector2(28, 22), Vector2(56, 44)), 30, Table.IVORY)


func _locked(p: Vector2, value: int, latest: bool) -> void:
	if latest and not _reduced and _elapsed < 0.38:
		var t := _elapsed / 0.38
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8)
			Table.diamond(self, p + ray * (33 + 13 * t), Vector2(4, 7) * (1 - 0.8 * t), Color(Table.IVORY, 1 - t))
	var seal := Rect2(p - Vector2(34, 16), Vector2(68, 32))
	Table.wash(self, seal, Color("#175b4f"), Table.INK)
	Table.rim(self, seal, Table.GOLD)
	draw_polyline([p + Vector2(-26, 0), p + Vector2(-20, 6), p + Vector2(-11, -6)], Table.MINT, 3, true)
	surface_label_centered_plain("%+d" % value if value != 0 else "0", Rect2(p - Vector2(7, 16), Vector2(37, 32)), 21, Table.IVORY)


func _tally() -> void:
	var box := Rect2(548, 37, 145, 166)
	draw_rect(Rect2(box.position + Vector2(3, 5), box.size), Table.SHADOW)
	Table.wash(self, box, Table.COPPER, Table.WALNUT)
	Table.rim(self, box, Table.GOLD)
	Table.panel(self, box.grow(-6))
	surface_label_centered_plain("COUNT", Rect2(548, 51, 145, 32), 19, Table.GOLD)
	var pop := 0.0
	if hits > 0 and not _reduced:
		pop = sin(PI * minf(1.0, _elapsed / 0.30))
	var ink := Table.MINT if count > 0 else Table.ROSE if count < 0 else Table.IVORY
	var label := "%+d" % count if count != 0 else "0"
	surface_label_centered_plain(label, Rect2(548, 77, 145, 79), roundi(54 + 7 * pop), ink)
	for i in cards.size():
		var p := Vector2(620 + (i - (cards.size() - 1) * 0.5) * 24, 172)
		Table.diamond(self, p, Vector2(11, 13), Table.GOLD if i < hits else Table.BRASS)
		Table.diamond(self, p, Vector2(8, 10), Table.MINT if i < hits else Table.INK)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
