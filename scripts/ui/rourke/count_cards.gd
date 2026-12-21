extends "res://scripts/ui/rourke/side_game.gd"
## One practice hand. The pulses use Hi-Lo without touching the live shoe.
signal sounded(index: int)

const Table := preload("res://scripts/games/blackjack/duel_table.gd")
const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const WINDOW := BlackjackGame.COUNT_ICON_DURATION_MSEC / 1000.0
const SCALE := 2.15
const FIELD := Rect2(0, 0, 720, 240)

var cards: Array[Dictionary] = []
var count := 0
var hits := 0
var done := true
var _rng := RngStream.new()
var _markers: Array[int] = []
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
	_markers.clear()
	# Show both signs and one card with no pulse, in deal order.
	var wanted := [1, -1, 0, _rng.pick([1, -1])]
	for card: Dictionary in CardShoe.build_shoe(1, _rng):
		var value := int(CardShoe.remaining_composition([card]).hi_lo_remaining_bias)
		if value not in wanted:
			continue
		wanted.erase(value)
		if value != 0:
			_markers.append(cards.size())
		cards.append(card)
		_values.append(value)
		if wanted.is_empty():
			break
	queue_redraw()
	changed.emit()


func prompt() -> String:
	if done:
		if hits == _markers.size():
			return "All three counted. Your count is %+d." % count
		return "The %+d marker faded before you tapped it." % _values[_markers[hits]]
	return "Tap each +1 or -1 marker." if _reduced else "Tap each +1 or -1 before its ring runs out."


func hint() -> String:
	if done:
		return "%d of 3 markers counted." % hits
	if hits == 0 and not _reduced:
		return "The first marker waits for you."
	return "2 through 6 add one. 10 through Ace take one away."


func choices() -> Array[String]:
	if done:
		return []
	return ["Count %+d" % _values[_markers[hits]]]


func target_at(point: Vector2) -> int:
	if done:
		return -1
	var target := Rect2(_spot(_markers[hits]) - Vector2(57, 154), Vector2(114, 196))
	return 0 if target.has_point(point) else -1


func play(index: int) -> void:
	if paused or done or index != 0:
		return
	count += _values[_markers[hits]]
	hits += 1
	_elapsed = 0.0
	done = hits == _markers.size()
	sounded.emit(0)
	queue_redraw()
	changed.emit()
	if done:
		finished.emit(true)


func advance(delta: float) -> void:
	if _reduced or paused:
		return
	_clock += delta
	_elapsed += delta
	queue_redraw()
	if not done and hits > 0 and _elapsed > WINDOW:
		done = true
		changed.emit()
		finished.emit(false)


func _spot(i: int) -> Vector2:
	return Vector2(82 + 127 * i, 177)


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
		var step := _markers.find(i)
		var active := step == hits and not done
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
		elif step >= 0 and step < hits:
			_locked(p, _values[i], step == hits - 1)
		elif done and step == hits:
			draw_circle(p, 27, Table.INK)
			for side in [-1, 1]:
				var v := Vector2(11, side * 11)
				draw_line(p - v, p + v, Table.ROSE, 5, true)
	_tally()


func _pulse(p: Vector2, value: int) -> void:
	var color := Table.MINT if value > 0 else Table.ROSE
	var radius := 31.0 if _reduced else 31 + 1.6 * sin(_clock * 6)
	var remaining := 1.0 if hits == 0 or _reduced else clampf(1 - _elapsed / WINDOW, 0, 1)
	Room._pool(self, p, Vector2(63, 56), Color(color, 0.55))
	draw_circle(p + Vector2(2, 4), radius + 5, Table.SHADOW)
	draw_circle(p, radius + 5, Table.INK)
	draw_circle(p, radius - 5, Table.INK.lerp(color, 0.21))
	draw_arc(p, radius, -PI / 2, TAU * remaining - PI / 2, 72, color, 5, true)
	surface_label_centered_plain("%+d" % value, Rect2(p - Vector2(28, 22), Vector2(56, 44)), 30, Table.IVORY)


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
	surface_label_centered_plain("%+d" % value, Rect2(p - Vector2(7, 16), Vector2(37, 32)), 21, Table.IVORY)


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
	for i in 3:
		var p := Vector2(590 + i * 31, 172)
		Table.diamond(self, p, Vector2(11, 13), Table.GOLD if i < hits else Table.BRASS)
		Table.diamond(self, p, Vector2(8, 10), Table.MINT if i < hits else Table.INK)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
