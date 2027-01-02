extends "res://scripts/ui/rourke/side_game.gd"
## Catch a run of passing gold tokens from the Slots nudge chain.

const Symbols := preload("res://scripts/games/slots/slot_symbols.gd")
const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const RING := 54.0
const COIN := 36.0
const JADE := Color("#65ffd1")

var done := false
var won := false
var hits := 0
var required := 1
var _art := Symbols.new()
var _cabinet := Node2D.new()
var _rng := RngStream.new()
var _seed := 1
var _side := -1
var _phase := 0.0
var _delay := 1.0
var _window := 1.0
var _still := false


func _init() -> void:
	size = Vector2(720, 240)
	texture_filter = TEXTURE_FILTER_NEAREST
	_cabinet.show_behind_parent = true
	_cabinet.draw.connect(_draw_cabinet)
	add_child(_cabinet)
	resized.connect(_cabinet.queue_redraw)


func configure_seed(value: int) -> void:
	_seed = value


func start(reduced: bool) -> void:
	_art.configure({"slot_pinball_config": {"symbols": [
		{"id": "GOLD_TOKEN", "colors": ["#f5bd35", "#fff2a7", "#ffd16a"]},
	]}}, 0)
	_still = reduced
	_rng.configure(_seed)
	hits = 0
	required = 1 + difficulty
	_launch()
	done = false
	won = false
	_pressed_target = -1
	queue_redraw()
	changed.emit()


func _launch() -> void:
	_cabinet.queue_redraw()
	_phase = 0.0
	_side = _rng.pick([-1, 1])
	if hits == 0:
		_delay = _rng.randi_range([44, 48, 42][difficulty], [136, 100, 77][difficulty]) * 0.01
	else:
		_delay = _rng.randi_range(36, 79) * 0.01 if difficulty == 1 else _rng.randi_range(33, 60) * 0.01
	_window = _rng.randi_range([75, 45, 31][difficulty], [104, 62, 40][difficulty]) * 0.01
	if not assist.is_empty():
		_window *= 2.0


func prompt() -> String:
	if done:
		return "Caught!" if won else "Outside the ring!"
	return "Catch the coin!" if required == 1 else "Catch the coins!  %d/%d" % [hits, required]


func instruction() -> String:
	return "Tap the ring when the whole coin fits."


func choices() -> Array[String]:
	if done:
		return []
	return ["Nudge"]


func advance(delta: float) -> void:
	if not paused and not done and not _still:
		var was_lit := can_nudge()
		_phase += delta
		# An untouched token returns from the far side if time allows.
		var pass_time := 2.0 * _delay + _window
		if _phase >= pass_time:
			if floori(_phase / pass_time) % 2 == 1:
				_side *= -1
			_phase = fposmod(_phase, pass_time)
		# The coin moves every tick. The cabinet changes as it enters
		# and leaves the ring, and when a catch or miss is recorded.
		if was_lit != can_nudge():
			_cabinet.queue_redraw()
		queue_redraw()


func _center() -> Vector2:
	return Vector2(360, roundf(size.y * 0.5) - 20)


func _offset() -> float:
	if _still:
		return 0.0
	# The lit interval is the exact stretch where the whole token fits.
	var edge := RING - COIN
	var t := _phase - _delay
	if t < 0.0:
		return lerpf(edge, 136.0, -t / _delay)
	if t > _window:
		return lerpf(-edge, -136.0, (t - _window) / _delay)
	return lerpf(edge, -edge, t / _window)


func can_nudge() -> bool:
	return not done and absf(_offset()) + COIN <= RING


func target_at(point: Vector2) -> int:
	var ring := _center()
	var coin := ring + Vector2(_side * _offset(), 0)
	if not done and (point.distance_to(coin) <= COIN + 10 or point.distance_to(ring) <= RING + 5):
		return 0
	return -1


func play(index: int) -> void:
	if paused or done or index != 0:
		return
	if can_nudge():
		hits += 1
		sounded.emit(Sound.NUDGE)
		if hits < required:
			_launch()
			queue_redraw()
			changed.emit()
			return
	won = hits == required
	done = true
	_cabinet.queue_redraw()
	queue_redraw()
	finished.emit(won)


func _draw_cabinet() -> void:
	var lit := won or can_nudge()
	var ink := JADE if lit else Trim.ROSE if done else Trim.GOLD
	var box := Rect2(0, 0, 720, size.y)
	Trim.wash(_cabinet, box, Color("#8a283e"), Color("#370f29"))
	Trim.rim(_cabinet, box.grow(-4), Trim.GOLD)
	for y in [15.0, size.y - 15.0]:
		for x in range(24, 704, 28):
			var bulb := Vector2(x, y)
			_cabinet.draw_circle(bulb, 6, Trim.INK)
			_cabinet.draw_circle(bulb, 4, ink if lit or x % 56 == 24 else Trim.BRASS)
			_cabinet.draw_circle(bulb - Vector2.ONE, 1.5, Trim.IVORY)
	var window := box.grow_individual(-34, -27, -34, -27)
	_cabinet.draw_rect(window.grow(3), Trim.BRASS)
	_cabinet.draw_rect(window, Trim.INK)
	for side in [-1, 1]:
		_drum(Rect2(274 + side * 222, 31, 172, size.y - 62))
	var p := _center()
	Trim.rim(_cabinet, Rect2(249, 34, 222, size.y - 68), Trim.BRASS)
	_cabinet.draw_circle(p, RING + 6, Color(ink, 0.26 if lit else 0.10))
	_cabinet.draw_circle(p, RING + 6, ink, false, 1)
	_cabinet.draw_circle(p, RING, ink, false, 3)
	for side in [-1, 1]:
		Trim.diamond(_cabinet, p + Vector2(82 * side, 0), Vector2(8, 14), ink)
	var label := Rect2(p.x - 66, p.y + 56, 132, 26)
	var cue := ("CAUGHT" if won else "MISS") if done else ("NOW" if lit else "WAIT")
	_cabinet.draw_rect(label, ink)
	_cabinet.draw_string(Display, label.position + Vector2(0, 20), cue, HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 19, Trim.INK)
	for i in required:
		var pip := p + Vector2(26 * (i - (required - 1) * 0.5), 96)
		_cabinet.draw_circle(pip, 8, JADE if i < hits else Trim.BRASS, false, 2)
		if i < hits:
			_cabinet.draw_circle(pip, 5, JADE)


func _draw() -> void:
	var lit := won or can_nudge()
	var p := _center()
	var box := Rect2(0, 0, 720, size.y)
	var coin := p + Vector2(0.0 if won else _side * _offset(), 0)
	if not lit and not _still and not done:
		for row in [-1, 0, 1]:
			var trail := coin + Vector2(42 * _side, 11 * row)
			draw_line(trail, trail + Vector2((32 - 10 * absi(row)) * _side, 0), Trim.GOLD, 3)
	draw_circle(coin + Vector2(2, 4), COIN + 1, Trim.SHADOW)
	_art.draw(self, "GOLD_TOKEN", Rect2(coin - Vector2(40, 39), Vector2(80, 80)), box)


func _drum(cell: Rect2) -> void:
	_cabinet.draw_rect(cell, Trim.IVORY)
	var center := cell.get_center()
	for side in [-1, 1]:
		var seam := center + Vector2(0, side * 62)
		_cabinet.draw_rect(Rect2(seam - Vector2(81, 1), Vector2(162, 2)), Trim.BRASS)
		_art.draw(_cabinet, "CHERRY", Rect2(center + Vector2(-54, side * 119 - 54), Vector2(108, 108)), cell)
		Trim.diamond(_cabinet, center + Vector2(side * 81, 0), Vector2(9, 12), Trim.RED)
	_art.draw(_cabinet, "7", Rect2(center - Vector2(59, 59), Vector2(118, 118)), cell)
	var shade := Rect2(cell.position, Vector2(cell.size.x, 40))
	Trim.wash(_cabinet, shade, Trim.SHADOW, Color(Trim.SHADOW, 0))
	shade.position.y = cell.end.y - 40
	Trim.wash(_cabinet, shade, Color(Trim.SHADOW, 0), Trim.SHADOW)
