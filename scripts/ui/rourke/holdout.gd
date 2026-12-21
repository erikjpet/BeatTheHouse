extends "res://scripts/ui/rourke/side_game.gd"
## Practice the insert from Video Poker's Holdout. The spare is already palmed.

const Poker := preload("res://scripts/games/video_poker_renderer.gd")
const Cabinet := preload("res://scripts/games/video_poker_cabinet.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const BLUE := Color("#19d6ff")
const PINK := Color("#ff4fd8")
const SPARE := Rect2(57, 60, 112, 144)
const POSITIONS := ["Left", "Middle", "Right"]
const DURATION := 0.42

var rng := RngStream.new()
var poker := Poker.new()
var hand: Array[Dictionary] = []
var spare: Dictionary
var odd := -1
var selected := -1
var elapsed := 0.0
var motionless := false
var done := false


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(reduced: bool) -> void:
	motionless = reduced
	selected = -1
	elapsed = 0.0
	done = false
	# Number cards only. No need to know the names of the face cards.
	var ranks := rng.pick_many(range(2, 11), 2)
	var suits := rng.shuffled([0, 1, 2, 3])
	odd = rng.randi_range(0, 2)
	spare = {"rank": ranks[0], "suit": suits[3]}
	hand.clear()
	for i in 3:
		hand.append({"rank": ranks[1] if i == odd else ranks[0], "suit": suits[i]})
	queue_redraw()


func prompt() -> String:
	if done:
		if selected == odd:
			return "Three %ds! You swapped out the %d." % [spare.rank, hand[odd].rank]
		return "The %d needed to go. Only two %ds match." % [hand[odd].rank, spare.rank]
	return "Tap the card with a number other than %d." % spare.rank


func hint() -> String:
	if done:
		return prompt()
	if selected >= 0:
		return "Sliding in your spare %d…" % spare.rank
	return "Your spare %d takes its place. Make all three numbers match." % spare.rank


func choices() -> Array[String]:
	var moves: Array[String] = []
	if selected < 0:
		for i in hand.size():
			moves.append("%s  ·  %d" % [POSITIONS[i], hand[i].rank])
	return moves


func _slot(index: int) -> Rect2:
	return Rect2(267 + index * 146, 60, 112, 144)


func target_at(point: Vector2) -> int:
	if selected < 0:
		for i in hand.size():
			if _slot(i).grow(10).has_point(point):
				return i
	return -1


func play(index: int) -> void:
	if paused or selected >= 0 or index < 0 or index >= hand.size():
		return
	selected = index
	if motionless:
		advance(DURATION)
	else:
		changed.emit()


func advance(delta: float) -> void:
	if paused or selected < 0 or done:
		return
	elapsed += delta
	queue_redraw()
	if elapsed >= DURATION:
		done = true
		finished.emit(selected == odd)


func _draw() -> void:
	if hand.is_empty():
		return
	var frame := Rect2(0, 0, 720, 240)
	Cabinet.panel(self, frame, Color("#95abba"), Cabinet.DARK)
	draw_rect(frame.grow(-4), Cabinet.DARK)
	Cabinet.panel(self, frame.grow(-10), Color("#142750"), Color("#050b19"))
	draw_rect(frame.grow(-10), Color(BLUE, 0.5), false, 1)
	for side in 2:
		var lamp := BLUE if side == 0 else PINK
		for i in 11:
			var p := Vector2(23 + side * 674, 30 + i * 18)
			draw_circle(p, 7, Color(lamp, 0.18))
			draw_circle(p, 4, lamp)
			draw_circle(p - Vector2.ONE, 2, Cabinet.WHITE)
	var gold := Cabinet.GOLD
	draw_rect(SPARE.grow(8), Cabinet.DARK)
	draw_rect(SPARE.grow(8), gold, false, 1)
	surface_label_centered_plain("OUT" if done else "SPARE", Rect2(38, 18, 150, 30), 19, gold)
	surface_label_centered_plain("YOUR CARDS", Rect2(266, 18, 404, 30), 19, Cabinet.WHITE)
	for i in 3:
		var slot := _slot(i)
		draw_rect(slot.grow(6), Color(BLUE, 0.12))
		if i != selected:
			poker._card(self, slot, hand[i], 1.0, BLUE, false)
	if selected < 0:
		for x in [200, 219]:
			draw_polyline([Vector2(x, 119), Vector2(x + 13, 132), Vector2(x, 145)], gold, 5)
		poker._card(self, SPARE, spare, 1.0, gold, false)
		return
	var t := smoothstep(0.0, DURATION, elapsed)
	var arc := Vector2(0, 27 * sin(PI * t))
	var dest := _slot(selected)
	var out := Rect2((dest.position.lerp(SPARE.position, t) + arc).round(), dest.size)
	var incoming := Rect2((SPARE.position.lerp(dest.position, t) - arc).round(), dest.size)
	var edge := Poker.MINT if selected == odd else Cabinet.RED
	poker._card(self, out, hand[selected], 1.0, Color.TRANSPARENT, false)
	poker._card(self, incoming, spare, 1.0, edge if done else gold, false)


# Video Poker prints both corner numbers through its drawing surface.
func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
