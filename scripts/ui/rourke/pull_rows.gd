extends "res://scripts/ui/rourke/side_game.gd"
## Memorize the biggest printed prize before the perforated strips seal.

const Trim := preload("res://scripts/games/salon_trim.gd")
const Paper := preload("res://scripts/games/pull_tab_paper.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const PRINT := Color("#b21c42")
const FOIL := Color("#ffda72")
const SHOW := [1.42, 1.08, 0.78]
const SEAL := 0.22
const PEEL := 0.38
const FINISH := 0.78

var correct := 0
var selected := -1
var selecting := false
var done := false
var prizes: Array[int] = []
var _marks: Array = []
var _rng := RngStream.new()
var _still := false
var _elapsed := 0.0
var _ticket: Node2D


func _init() -> void:
	size = FIELD.size
	clip_contents = true
	_ticket = _add_backdrop_layer(_draw_ticket)


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	_still = reduced
	_elapsed = 0.0
	_pressed_target = -1
	selected = -1
	done = false
	selecting = _guided()
	# Each row has a unique payout. On Wild the amounts are close enough
	# that the player has to read all four numbers before the seal closes.
	var offers := [[2, 5, 10, 100], [10, 15, 25, 40, 50, 75], [40, 45, 50, 55, 60, 65]]
	prizes.assign(_rng.pick_many(offers[difficulty], 4))
	_marks = _rng.shuffled(["CHERRY", "LEMON", "BELL", "7"])
	correct = prizes.find(prizes.max())
	_ticket.queue_redraw()
	queue_redraw()
	changed.emit()


func _guided() -> bool:
	return _still or not assist.is_empty()


func prompt() -> String:
	if done:
		return "Top prize!" if selected == correct else "Row %d was best!" % (correct + 1)
	if selected >= 0:
		return "Row %d!" % (selected + 1)
	return "Pull the biggest prize!" if selecting else "Spot the biggest prize!"


func instruction() -> String:
	return "Tap the row with the biggest prize." if selecting else "Remember where the biggest prize is."


func choices() -> Array[String]:
	var labels: Array[String] = []
	if selecting:
		for i in prizes.size():
			labels.append("Row %d" % (i + 1))
	return labels


func center(index: int) -> Vector2:
	return Vector2(360, 42 + index * 52)


func target_at(point: Vector2) -> int:
	if selecting:
		for i in 4:
			if Rect2(center(i) - Vector2(308, 26), Vector2(616, 52)).has_point(point):
				return i
	return -1


func play(index: int) -> void:
	if paused or not selecting or index < 0 or index >= prizes.size():
		return
	selecting = false
	selected = index
	sounded.emit(Sound.PULL)
	_elapsed = 0.0
	changed.emit()
	if _still:
		advance(FINISH)
	else:
		_ticket.queue_redraw()
		queue_redraw()


func advance(delta: float) -> void:
	if paused or done or (_still and selecting):
		return
	_elapsed += delta
	if not selecting and (selected >= 0 or _elapsed >= SHOW[difficulty]):
		_ticket.queue_redraw()
	queue_redraw()
	if selected >= 0:
		if _elapsed >= FINISH:
			done = true
			finished.emit(selected == correct)
	elif not selecting and _elapsed >= SHOW[difficulty] + SEAL:
		selecting = true
		_elapsed = 0.0
		sounded.emit(Sound.TABS_READY)
		changed.emit()


func _opening(index: int) -> float:
	if selected >= 0:
		# The other seals spring open in a wave from the player's pick.
		var delay := 0.0 if selected == index else 0.12 + center(selected).distance_to(center(index)) * 0.00032
		return clampf((_elapsed - delay) / PEEL, 0.0, 1.0)
	if selecting:
		return 0.0
	return clampf(1.0 - (_elapsed - SHOW[difficulty]) / SEAL, 0.0, 1.0)


func _visible_through_seal(i: int) -> bool:
	return (_guided() and i == correct) or assist == "xray_glasses" or _still


# Only the arrows move while the player chooses a sealed row.
func _draw() -> void:
	if not selecting:
		return
	var shift := 3.0 * sin(_elapsed * 9.0)
	for i in prizes.size():
		if not _visible_through_seal(i):
			_arrows(self, 0.0, center(i).y, shift)


func _arrows(surface: CanvasItem, start: float, y: float, shift: float) -> void:
	for x in [205, 223, 241, 471, 489, 507]:
		if x - 4 < start:
			continue
		var p := Vector2(x + shift, y)
		surface.draw_polyline([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9)], PRINT, 4)


func _draw_ticket() -> void:
	if prizes.is_empty():
		return
	Trim.wash(_ticket, FIELD, Color("#196251"), Color("#07262e"))
	Trim.rim(_ticket, FIELD.grow(-5), Trim.BRASS)
	var stock := Rect2(42, 8, 636, 224)
	_ticket.draw_rect(Rect2(stock.position + Vector2(3, 5), stock.size), Trim.SHADOW)
	Trim.wash(_ticket, stock, Paper.PAPER, Color("#e4bd89"))
	_ticket.draw_rect(stock.grow(-5), PRINT, false, 2)
	for x: int in [42, 678]:
		for i in 15:
			_ticket.draw_circle(Vector2(x, 15 + i * 15), 3, Paper.FELT)
		for i in 3:
			_ticket.draw_circle(Vector2(x, 68 + 52 * i), 9, Paper.FELT)
	for i in 4:
		_row(i)


func _row(i: int) -> void:
	var y := center(i).y
	var slot := Rect2(126, y - 21, 468, 42)
	var open := _opening(i)
	var seen := open >= 1 or _visible_through_seal(i)
	var best := i == correct and seen and (_guided() or difficulty == 0 or selected >= 0)
	var picked := i == selected
	var stamp := Trim.MINT if best else Trim.ROSE if picked else Paper.PAPER
	var seal := Vector2(86, y)
	_ticket.draw_circle(seal, 21, Paper.INK)
	_ticket.draw_circle(seal, 19, Paper.FELT if best else PRINT)
	_ticket.draw_circle(seal, 16, stamp, false, 1)
	_text(seal, str(i + 1), 24, stamp)
	_ticket.draw_rect(slot.grow(2), Paper.INK)
	Trim.wash(_ticket, slot, Paper.FELT if best else Paper.INK, Trim.INK)
	if open > 0.0 or seen:
		for j in 3:
			Paper.symbol(_ticket, _marks[i], Vector2(188 + j * 95, y), 15)
		_ticket.draw_line(Vector2(434, y - 15), Vector2(434, y + 15), Trim.BRASS, 2)
		_text(Vector2(514, y), "$%d" % prizes[i], 29, FOIL if best else Paper.PAPER)
	if open < 1.0:
		_strip(slot, i, open, seen)
	var badge := Vector2(634, y)
	if best:
		_ticket.draw_rect(slot.grow(1), FOIL, false, 3)
		_ticket.draw_circle(badge, 20, Paper.FELT)
		Paper.symbol(_ticket, "CROWN", badge, 14)
	elif picked and open >= 1:
		for side in [-1, 1]:
			var arm := Vector2(12 * side, 12)
			_ticket.draw_line(badge - arm, badge + arm, PRINT, 6)
	else:
		Trim.diamond(_ticket, badge, Vector2(12, 17), PRINT)
		Trim.diamond(_ticket, badge, Vector2(7, 11), Paper.PAPER)


func _strip(slot: Rect2, i: int, open: float, transparent: bool) -> void:
	var start := slot.position.x + slot.size.x * smoothstep(0.0, 1.0, open)
	var width := slot.end.x - start
	if width < 0.5:
		return
	var cover := Rect2(start, slot.position.y, width, slot.size.y)
	var y := slot.get_center().y
	if transparent:
		_ticket.draw_rect(cover, Color(Trim.MINT, 0.12))
		_ticket.draw_rect(cover, Trim.MINT, false, 2)
	else:
		Trim.wash(_ticket, cover, Color("#fff8da"), Color("#f3baa2"))
		if start < 305:
			_text(Vector2(360, y), "PULL", 24, PRINT)
		if not selecting:
			_arrows(_ticket, start, y, 0.0)
		if open <= 0.0:
			_ticket.draw_arc(Vector2(start, y), 7, -PI * 0.5, PI * 0.5, 12, Paper.INK, 12)
			for x in [151, 157, 163]:
				_ticket.draw_line(Vector2(x, y - 10), Vector2(x, y + 10), PRINT, 2)
	for side in [-1, 1]:
		var edge: float = y + side * 18
		_ticket.draw_dashed_line(Vector2(start, edge), Vector2(slot.end.x, edge), Trim.MINT if transparent else PRINT, 1.5, 6)
	if open > 0.0:
		Paper._fold(_ticket, cover, open, Paper.PAPER, PRINT, i)


func _text(at: Vector2, label: String, point: int, tint: Color) -> void:
	_ticket.draw_string(Display, at + Vector2(-67, point * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, 134, point, tint)
