extends "res://scripts/ui/rourke/side_game.gd"
## Practice the insert from Video Poker's Holdout. The spare is already palmed.

const Poker := preload("res://scripts/games/video_poker_renderer.gd")
const Cabinet := preload("res://scripts/games/video_poker_cabinet.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const BLUE := Color("#19d6ff")
const PINK := Color("#ff4fd8")
const SPARE := Rect2(57, 60, 112, 144)
const SUITS := ["Spades", "Hearts", "Clubs", "Diamonds"]
const POSITIONS := ["Left", "Middle", "Right"]
const DURATION := 0.42

var rng := RngStream.new()
var poker := Poker.new()
var hand: Array[Dictionary] = []
var spare: Dictionary
var odd := -1
var run_low := 0
var selected := -1
var elapsed := 0.0
var motionless := false
var done := false
var _dragging := false
var _drag_box := SPARE
var _hover := -1
var _clock := 0.0
var _cabinet := Node2D.new()


func _init() -> void:
	_cabinet.show_behind_parent = true
	_cabinet.draw.connect(_draw_cabinet)
	add_child(_cabinet)


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(reduced: bool) -> void:
	motionless = reduced
	selected = -1
	elapsed = 0.0
	done = false
	_pressed_target = -1
	_dragging = false
	_drag_box = SPARE
	_hover = -1
	_clock = 0.0
	odd = rng.randi_range(0, 2)
	run_low = 0
	var ranks := rng.pick_many(range(2, 11), 4)
	var suits := rng.shuffled([0, 1, 2, 3])
	# Build the goal hand first, then displace one card into the sleeve.
	match difficulty:
		0:
			ranks[1] = ranks[0]
			ranks[2] = ranks[0]
		1:
			suits[1] = suits[0]
			suits[2] = suits[0]
		2:
			# Four consecutive ranks can make two runs. Only one matches the target.
			run_low = rng.randi_range(3, 7)
			ranks = rng.shuffled([run_low, run_low + 1, run_low + 2])
			ranks.append(run_low - 1 if rng.randi_range(0, 1) == 0 else run_low + 3)
	spare = {"rank": ranks[odd], "suit": suits[odd]}
	ranks[odd] = ranks[3]
	suits[odd] = suits[3]
	hand.clear()
	for i in 3:
		hand.append({"rank": ranks[i], "suit": suits[i]})
	_cabinet.queue_redraw()
	queue_redraw()


func prompt() -> String:
	if done:
		return "Nice swap!" if selected == odd else "Wrong card!"
	if difficulty == 2:
		return "Make %d-%d-%d!" % [run_low, run_low + 1, run_low + 2]
	if difficulty == 1:
		return "All %s!" % SUITS[spare.suit]
	return "Make three %ds!" % spare.rank


func instruction() -> String:
	return "Drag the spare or tap the card to replace."


func choices() -> Array[String]:
	var moves: Array[String] = []
	if selected < 0:
		for i in hand.size():
			var label: String = SUITS[hand[i].suit] if difficulty == 1 else str(hand[i].rank)
			moves.append("%s  ·  %s" % [POSITIONS[i], label])
	return moves


func _slot(index: int) -> Rect2:
	return Rect2(267 + index * 146, 60, 112, 144)


func target_at(point: Vector2) -> int:
	if selected < 0:
		for i in hand.size():
			if _slot(i).grow(10).has_point(point):
				return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if paused or selected >= 0:
		return
	if event is InputEventMouseMotion:
		if _dragging and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_dragging = false
			_drag_box = SPARE
		_hover = target_at(event.position)
		if _dragging:
			accept_event()
			_drag_box = _carry(event.position)
			mouse_default_cursor_shape = CURSOR_DRAG
		elif SPARE.grow(8).has_point(event.position) or _hover >= 0:
			mouse_default_cursor_shape = CURSOR_POINTING_HAND
		else:
			mouse_default_cursor_shape = CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var target := target_at(event.position)
		if event.pressed and not event.canceled:
			_pressed_target = target
			_dragging = SPARE.grow(8).has_point(event.position)
		else:
			var swap: bool = not event.canceled and target >= 0 and (_dragging or target == _pressed_target)
			_drag_box = _carry(event.position) if _dragging and swap else SPARE
			_dragging = false
			_pressed_target = -1
			mouse_default_cursor_shape = CURSOR_ARROW
			if swap:
				play(target)
		queue_redraw()


func _carry(point: Vector2) -> Rect2:
	var small := SPARE.size * 0.7
	var pos := point - small * Vector2(0.5, 0.75)
	return Rect2(pos.clamp(Vector2.ZERO, size - small).round(), small)


func play(index: int) -> void:
	if paused or selected >= 0 or index < 0 or index >= hand.size():
		return
	selected = index
	sounded.emit(Sound.SWAP)
	_dragging = false
	if motionless:
		advance(DURATION)
	else:
		changed.emit()


func advance(delta: float) -> void:
	if paused or done:
		return
	if selected < 0:
		if not motionless:
			_clock += delta
			queue_redraw()
		return
	elapsed += delta
	queue_redraw()
	if elapsed >= DURATION:
		done = true
		finished.emit(selected == odd)


func _draw_cabinet() -> void:
	if hand.is_empty():
		return
	var frame := Rect2(0, 0, 720, 240)
	Cabinet.panel(_cabinet, frame, Color("#95abba"), Cabinet.DARK)
	_cabinet.draw_rect(frame.grow(-4), Cabinet.DARK)
	Cabinet.panel(_cabinet, frame.grow(-10), Color("#142750"), Color("#050b19"))
	_cabinet.draw_rect(frame.grow(-10), Color(BLUE, 0.5), false, 1)
	for side in 2:
		var lamp := BLUE if side == 0 else PINK
		for i in 11:
			var p := Vector2(23 + side * 674, 30 + i * 18)
			_cabinet.draw_circle(p, 7, Color(lamp, 0.18))
			_cabinet.draw_circle(p, 4, lamp)
			_cabinet.draw_circle(p - Vector2.ONE, 2, Cabinet.WHITE)
	var gold := Cabinet.GOLD
	_cabinet.draw_rect(SPARE.grow(8), Cabinet.DARK)
	_cabinet.draw_rect(SPARE.grow(8), gold, false, 1)


func _draw() -> void:
	if hand.is_empty():
		return
	var gold := Cabinet.GOLD
	surface_label_centered_plain("OUT" if done else "SPARE", Rect2(38, 18, 150, 30), 19, gold)
	_draw_goal()
	for i in 3:
		var slot := _slot(i)
		draw_rect(slot.grow(6), Color(BLUE, 0.12))
		if i != selected:
			var hot := selected < 0 and _hover == i and not expired
			if hot:
				draw_rect(slot.grow(8), Color(PINK, 0.5))
			poker._card(self, slot, hand[i], 1.0, PINK if hot else BLUE, false)
	if selected < 0:
		if not assist.is_empty():
			var marked := _slot(odd)
			var x := marked.get_center().x
			draw_rect(marked.grow(4), gold, false, 4)
			draw_colored_polygon([Vector2(x, 211), Vector2(x + 13, 225), Vector2(x - 13, 225)], gold)
		for i in 2:
			var x := 199 + i * 19 + 4 * sin(_clock * 5 - i)
			draw_polyline([Vector2(x, 119), Vector2(x + 13, 132), Vector2(x, 145)], gold, 5)
		if _dragging and not expired:
			draw_rect(SPARE, Color(BLUE, 0.1))
			poker._card(self, _drag_box, spare, 1.0, gold, false)
		else:
			poker._card(self, SPARE, spare, 1.0, gold, false)
		return
	var t := smoothstep(0.0, DURATION, elapsed)
	var arc := Vector2(0, 27 * sin(PI * t))
	var dest := _slot(selected)
	var out := Rect2((dest.position.lerp(SPARE.position, t) + arc).round(), dest.size)
	var lift := arc if _drag_box == SPARE else Vector2.ZERO
	var incoming := Rect2((_drag_box.position.lerp(dest.position, t) - lift).round(), _drag_box.size.lerp(dest.size, t))
	var edge := Poker.MINT if selected == odd else Cabinet.RED
	poker._card(self, out, hand[selected], 1.0, Color.TRANSPARENT, false)
	poker._card(self, incoming, spare, 1.0, edge if done else gold, false)


func _draw_goal() -> void:
	surface_label_centered_plain("GOAL", Rect2(366, 18, 78, 30), 19, Cabinet.WHITE)
	for i in 3:
		var box := Rect2(452 + i * 40, 18, 34, 29)
		draw_rect(box, Cabinet.GOLD)
		if difficulty == 1:
			var ink := Color("#b61944") if spare.suit % 2 == 1 else Cabinet.DARK
			Cabinet.Cards.draw_suit(self, box.get_center(), spare.suit, ink, 0.82)
		else:
			var rank: int = run_low + i if difficulty == 2 else spare.rank
			surface_label_centered_plain(str(rank), box, 19, Cabinet.DARK)


# Video Poker prints both corner numbers through its drawing surface.
func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
