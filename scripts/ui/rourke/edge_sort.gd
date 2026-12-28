extends "res://scripts/ui/rourke/side_game.gd"
## Remember where the Baccarat marks were before the cards turned over.

const Cards := preload("res://scripts/games/baccarat/cheats.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const SCALE := 2.5
const FACE := Cards.CARD * SCALE
const LANES := ["high", "neutral", "low"]
const FLIP := 0.26

var cards: Array[Dictionary] = []
var marks: Array[int] = []
var picked: Array[int] = []
var selecting := false
var done := false
var _rng := RngStream.new()
var _still := false
var _clock := 0.0
var _show := 0.0
var _beat := -1
var _hover := -1


func _init() -> void:
	size = FIELD.size


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	cards.clear()
	marks.clear()
	for card: Dictionary in CardShoe.build_shoe(1, _rng):
		# The lanes run from high (-1) to low (+1).
		var lane := 1 + CardShoe.hi_lo_value(card.rank)
		# Even a short hand should ask for at least two different marks.
		if cards.size() == difficulty + 1 and marks.count(lane) == cards.size():
			continue
		cards.append(card)
		marks.append(lane)
		if cards.size() == difficulty + 2:
			break
	picked.resize(cards.size())
	picked.fill(-1)
	_still = reduced
	selecting = reduced
	done = false
	_pressed_target = -1
	_hover = -1
	_clock = 0.0
	_beat = -1
	_show = 1.65 + 0.18 * difficulty
	queue_redraw()
	changed.emit()


func prompt() -> String:
	return "Tap the same marks!" if selecting else "Remember the marks!"


func instruction() -> String:
	if not selecting:
		return "Watch the lit symbol on each card."
	return "One per card.   1 high   ·   2 middle   ·   3 low"


func choices() -> Array[String]:
	if selecting:
		return ["High", "Middle", "Low"]
	return []


func _center(i: int) -> Vector2:
	var step := 220 if cards.size() == 2 else 170
	return Vector2(360 + (i - (cards.size() - 1) * 0.5) * step, 120)


func target_at(point: Vector2) -> int:
	if selecting:
		for i in cards.size():
			var local := point - _center(i)
			if picked[i] < 0 and Rect2(-76, -82, 152, 164).has_point(local):
				return i * 3 + clampi(floori((local.y + 75) / 50), 0, 2)
	return -1


func _gui_input(event: InputEvent) -> void:
	if not selecting or paused:
		return
	if event is InputEventMouseMotion:
		_hover = target_at(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _hover >= 0 else CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var target := target_at(event.position)
		if event.pressed:
			_pressed_target = target
		else:
			if not event.canceled and target >= 0 and target == _pressed_target:
				_mark(target / 3, target % 3)
			_pressed_target = -1


# The keyboard moves left to right. The pointer can tag cards in any order.
func play(index: int) -> void:
	if selecting and not paused and index >= 0 and index < 3:
		_mark(picked.find(-1), index)


func _mark(i: int, lane: int) -> void:
	picked[i] = lane
	sounded.emit(Sound.MARK[2 - lane])
	_hover = -1
	var right := marks[i] == lane
	done = not right or not picked.has(-1)
	selecting = not done
	queue_redraw()
	changed.emit()
	if done:
		finished.emit(right)


func advance(delta: float) -> void:
	if paused or _still or done:
		return
	_clock += delta
	if not selecting and _clock < _show:
		var beat := floori(_clock / _show * cards.size())
		if beat != _beat:
			_beat = beat
			sounded.emit(Sound.MARK[2 - marks[beat]])
	if not selecting and _clock >= _show + FLIP:
		selecting = true
		sounded.emit(Sound.CLICK)
		changed.emit()
	queue_redraw()


func _draw() -> void:
	Cards.wash(self, FIELD, Color("#19715c"), Color("#052d30"))
	for y: int in [14, 226]:
		var rail := Cards.rail_path(FIELD, y, 11 if y == 14 else -11, 44)
		draw_polyline(rail, Cards.INK, 32)
		draw_polyline(rail, Cards.BRASS, 29)
		draw_polyline(rail, Cards.PLUM, 26)
		draw_polyline(rail, Color("#88344c"), 17)
		for j in range(2, rail.size(), 2):
			var glint := pow(maxf(0, cos(j * 0.29 - _clock)), 10)
			Cards.diamond(self, rail[j], Vector2(5, 3), Cards.BRASS.lerp(Cards.IVORY, glint))
	var flip := 1.0 if _still else smoothstep(_show, _show + FLIP, _clock)
	for i in cards.size():
		var center := _center(i)
		var face := flip < 0.5 or picked[i] >= 0 or done
		if picked[i] >= 0:
			var correct_pick := picked[i] == marks[i]
			Cards.diamond(self, center + Vector2(0, 92), Vector2(10, 8), Cards.MINT if correct_pick else Cards.ROSE)
		var pos := center - Vector2(74, 75)
		var tray := Rect2(pos, Vector2(147, 150))
		draw_rect(Rect2(pos + Vector2(2, 5), tray.size).grow(4), Cards.SHADOW)
		draw_rect(tray.grow(3), Cards.INK)
		Cards.rim(self, tray.grow(3), Cards.BRASS)
		var focus := selecting and picked.find(-1) == i
		if focus or (not selecting and not done and i == _beat):
			draw_rect(tray.grow(5), Cards.GOLD, false, 3)
		# Flip only the paper. The inlaid edge stays in place under the pointer.
		draw_set_transform(pos + FACE * 0.5, 0, Vector2(maxf(0.03, absf(cos(PI * flip))), 1))
		if face:
			Cards.card(self, cards[i], -FACE * 0.5, SCALE)
		else:
			Cards.back(self, Rect2(-FACE * 0.5, FACE))
		draw_set_transform(Vector2.ZERO)
		var rail := Rect2(center + Vector2(31, -75), Vector2(42, 150))
		draw_rect(rail, Cards.INK)
		Cards.rim(self, rail.grow(-2), Cards.BRASS)
		for lane in 3:
			var at := center + Vector2(52, 50 * (lane - 1))
			var correct := lane == marks[i]
			var visible_mark := correct and (face or _still or not assist.is_empty())
			var hot := selecting and (i * 3 + lane == _hover or (focus and _key_target == lane))
			var light: Color = Cards.PAINT[LANES[lane]]
			if picked[i] == lane:
				light = Cards.MINT if correct else Cards.ROSE
			if hot or visible_mark or picked[i] == lane:
				draw_rect(Rect2(at - Vector2(18, 22), Vector2(36, 44)), Color(light, 0.28))
			if lane != 0:
				draw_line(at - Vector2(19, 25), at + Vector2(19, -25), Cards.BRASS)
			if visible_mark or picked[i] == lane:
				draw_circle(at, 17, Cards.INK)
				draw_circle(at, 17, light, false, 2)
				Cards.mark(self, LANES[lane], at, 1.65)
			elif selecting and picked[i] < 0:
				Cards.mark(self, LANES[lane], at, 1.5)
			else:
				draw_circle(at, 3, Cards.BRASS)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
