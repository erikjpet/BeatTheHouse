extends "res://scripts/ui/rourke/side_game.gd"
## Play the end of a real spin. Only the practice clock and the felt are
## scaled down. No stake, table session or payout touches the player's run.

const Trim := preload("res://scripts/games/salon_trim.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const FIELD := Rect2(0, 0, 720, 240)
const LAYOUT := Rect2(384, 24, 312, 192)
const HUB := Vector2(147, 120)
const STACK := Vector2(323, 120)
const ZOOM := 0.59
const SPIN := RouletteGame.SPIN_ANIMATION_DURATION_MSEC

var numbers: Array[String] = []
var correct := -1
var selecting := false
var done := false
var _roulette := RouletteGame.new()
var _rng := RngStream.new()
var _table := {}
var _spin := {}
var _still := false
var _columns := 0
var _clock := 0.0
var _settle := 0.0
var _drop := -1
var _hot := -1
var _drag := false
var _hand := STACK
var _from := STACK
var _slide := 0.0


func _init() -> void:
	size = FIELD.size


func configure_seed(value: int) -> void:
	_rng.configure(value)


func start(reduced: bool) -> void:
	_still = reduced
	_clock = 0.0
	_settle = 0.0 if reduced else _rng.randi_range(120, 175) * 0.01
	_drop = -1
	_hot = -1
	_drag = false
	_pressed_target = -1
	done = false
	selecting = reduced
	var profile := _roulette._standard_physics_profile(_rng)
	_table = {"wheel_sequence": RouletteGame.EUROPEAN_SEQUENCE, "physics_profile": profile,
		"red_numbers": RouletteGame.RED_NUMBERS, "reduce_motion": reduced}
	_spin = _roulette._simulate_spin(_table, profile, _rng)
	_spin.resolved_at_msec = 0
	_table.last_result = _spin
	_table.spin_trajectory = _spin.trajectory
	_columns = 2 if difficulty == 0 else 3
	var count := _columns * (3 if difficulty == 2 else 2)
	var pool := _rng.shuffled(_table.wheel_sequence)
	pool.erase(_spin.winning_number)
	numbers.assign(pool.slice(0, count - 1))
	correct = _rng.randi_range(0, count - 1)
	numbers.insert(correct, _spin.winning_number)
	queue_redraw()
	changed.emit()


func prompt() -> String:
	return "Bet on %s!" % _spin.winning_number if selecting else "Watch the wheel!"


func instruction() -> String:
	return "Slide the chip or tap the winning number." if selecting else "Wait for the number, then slip in a late bet."


func choices() -> Array[String]:
	if selecting:
		return numbers
	return []


func _cell(i: int) -> Rect2:
	var step := LAYOUT.size / Vector2(_columns, numbers.size() / _columns)
	return Rect2(LAYOUT.position + step * Vector2(i % _columns, i / _columns), step)


func target_at(point: Vector2) -> int:
	if selecting:
		for i in numbers.size():
			if _cell(i).has_point(point):
				return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if paused or not selecting:
		return
	if event is InputEventMouseMotion:
		_hand = event.position
		_hot = target_at(_hand)
		_drag = _drag and bool(event.button_mask & MOUSE_BUTTON_MASK_LEFT)
		mouse_default_cursor_shape = CURSOR_DRAG if _drag else CURSOR_POINTING_HAND if _hot >= 0 or STACK.distance_to(_hand) < 39 else CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_hand = event.position
		var slot := target_at(_hand)
		if event.pressed:
			_pressed_target = slot
			_drag = STACK.distance_to(_hand) < 39
		else:
			if not event.canceled and slot >= 0 and (_drag or slot == _pressed_target):
				play(slot)
			_pressed_target = -1
			_drag = false
		queue_redraw()


func play(index: int) -> void:
	if paused or not selecting or index < 0 or index >= numbers.size():
		return
	# Stretch the live late-bet window across the Rush clock. A reduced
	# motion round has no timer and stays on the first settled frame.
	var elapsed := 1.0 - remaining / duration if duration > 0 else 0.0
	var age := roundi(elapsed * RouletteGame.PAST_POST_WINDOW_MSEC)
	var window := _roulette._past_post_window_status(_table, {}, _spin, SPIN + age, null)
	_from = _hand if _drag else STACK
	_drop = index
	sounded.emit(Sound.BET)
	_slide = 1.0 if _still else 0.0
	selecting = false
	done = true
	queue_redraw()
	changed.emit()
	finished.emit(window.available and numbers[index] == window.winning_number)


func advance(delta: float) -> void:
	if paused or _still:
		return
	_clock += delta
	if done:
		_slide = minf(1.0, _slide + delta / 0.19)
	elif not selecting and _clock >= _settle:
		selecting = true
		sounded.emit(Sound.LAND)
		changed.emit()
	queue_redraw()


# Let the table sample its sealed trajectory from our local clock.
func surface_animation_active(_channel: String) -> bool:
	return false


func _draw() -> void:
	if numbers.is_empty():
		return
	Trim.wash(self, FIELD, Color("#115e4b"), Color("#06272b"))
	Trim.rim(self, FIELD.grow(-7), Trim.BRASS)
	var rolling := _clock < _settle
	_table.phase = "spinning" if rolling else "payout"
	_table.surface_time_msec = roundi(lerpf(0.48, 1.0, _clock / _settle) * SPIN) if rolling else SPIN + roundi(1000 * (_clock - _settle))
	var motion := _roulette._roulette_wheel_motion(self, _table)
	draw_set_transform(HUB - RouletteGame.SPIN_CENTER * ZOOM, 0, Vector2.ONE * ZOOM)
	_roulette._draw_roulette_wheel(self, _table, motion, 1.0)
	draw_set_transform(Vector2.ZERO)
	if not rolling:
		draw_circle(HUB + Vector2(0, 4), 45, Trim.SHADOW)
		draw_circle(HUB, 44, Trim.INK)
		draw_circle(HUB, 41, Trim.GOLD, false, 3)
		draw_circle(HUB, 37, _ink(correct))
		surface_label_centered_plain(numbers[correct], Rect2(HUB - Vector2(40, 28), Vector2(80, 56)), 44, Trim.IVORY)
	draw_rect(LAYOUT.grow(6), Trim.INK)
	Trim.rim(self, LAYOUT.grow(5), Trim.GOLD)
	for i in numbers.size():
		var box := _cell(i)
		var hint := (done or not assist.is_empty()) and i == correct and not rolling
		var hot := selecting and (_hot == i or _key_target == i)
		var color := _ink(i)
		Trim.wash(self, box.grow(-1), color.lightened(0.08), color.darkened(0.12))
		draw_rect(box, Trim.IVORY, false, 1)
		if hint or hot or _drop == i:
			var line := Trim.MINT if hint else Trim.ROSE if _drop == i else Trim.GOLD
			draw_rect(box.grow(-4), line, false, 4)
		if _drop == i:
			box.position.x -= 18 * smoothstep(0.0, 1.0, _slide)
		surface_label_centered_plain(numbers[i], box, 29 if difficulty == 2 else 37, Trim.IVORY)
	if selecting and duration > 0:
		# The rake tracks the same late-bet window used for settlement.
		var y := lerpf(227, 216, 1.0 - remaining / duration)
		draw_rect(Rect2(372, y, 336, 8), Trim.BRASS)
		draw_line(Vector2(372, y), Vector2(708, y), Trim.GOLD, 2)
		for tooth in 19:
			draw_rect(Rect2(376 + tooth * 18, y - 6, 4, 7), Trim.GOLD)
	if rolling:
		draw_rect(LAYOUT, Color(0.025, 0.03, 0.08, 0.52))
	for i in 4:
		Trim.chip(self, STACK + Vector2(0, 17 - i * 4), 5, 28, Trim.RED, false)
	var pos := STACK
	if _drop >= 0:
		var t := smoothstep(0.0, 1.0, _slide)
		pos = _from.lerp(_cell(_drop).get_center() + Vector2(25, 0), t) - Vector2(0, 28 * sin(t * PI))
	elif _drag and not expired:
		pos = _hand.clamp(Vector2(25, 25), FIELD.size - Vector2(25, 25))
	Trim.chip(self, pos, 5, 19 if _drop >= 0 else 24, Color("#327eb9"), not rolling)


func _ink(i: int) -> Color:
	if numbers[i] == "0":
		return Color("#087954")
	return Trim.RED if numbers[i] in RouletteGame.RED_NUMBERS else Color("#151626")


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
