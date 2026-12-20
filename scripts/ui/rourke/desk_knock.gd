extends "res://scripts/ui/rourke/side_game.gd"
## Rourke taps out a combination on three brass call bells. Each bell has
## a name and a numeral so the pattern also works silently and without color.
signal sounded(index: int)

const Room := preload("res://scripts/games/blackjack/back_room.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const BELLS := ["Left", "Middle", "Right"]
const DYES := [Color("#20594c"), Color("#28475c"), Color("#743844")]
const GOLD := Color("#f8cb78")
const LIGHT := Color("#fff0cc")
const SHADOW := Color("#1d141b")

var rng := RngStream.new()
var pattern: Array[int] = []
var showing := false
var listening := false
var still := false
var done := false
var position_in_pattern := 0
var lit := -1
var pause := 0.0
var highlight := 0.0


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(high: bool, reduced: bool) -> void:
	still = reduced
	for i in (5 if high else 3):
		var bell := rng.randi_range(0, 2)
		if i > 0 and pattern.back() == bell:
			bell = (bell + rng.randi_range(1, 2)) % 3
		pattern.append(bell)
	queue_redraw()


func prompt() -> String:
	if showing:
		return "Watch which bells light up."
	if listening:
		return "Ring the bells in the same order."
	return "Remember Rourke’s %d rings, then play them back." % pattern.size()


func hint() -> String:
	if done:
		return "Sequence complete." if position_in_pattern == pattern.size() else "He rang %s next." % BELLS[pattern[position_in_pattern]]
	if showing:
		return "Ring %d of %d   ·   %s" % [position_in_pattern + 1, pattern.size(), BELLS[lit]]
	if not listening:
		return "Each ring lights up, even with sound off."
	return "Your turn   ·   %d of %d" % [position_in_pattern + 1, pattern.size()]


func choices() -> Array[String]:
	var options: Array[String] = []
	if done:
		return options
	if showing:
		if still:
			options.append("Next" if position_in_pattern + 1 < pattern.size() else "My turn")
	elif listening:
		options.assign(["1   Left", "2   Middle", "3   Right", "Replay"])
	else:
		options.append("Watch bells")
	return options


func _ring(index: int) -> void:
	lit = index
	highlight = 0.48
	sounded.emit(index)
	queue_redraw()


func _next() -> void:
	position_in_pattern += 1
	if position_in_pattern >= pattern.size():
		position_in_pattern = 0
		showing = false
		listening = true
		lit = -1
	else:
		pause = 0.83
		_ring(pattern[position_in_pattern])
	queue_redraw()
	changed.emit()


func play(index: int) -> void:
	if done or index < 0 or index >= choices().size():
		return
	if showing:
		_next()
	elif not listening or index == 3:
		showing = true
		listening = false
		position_in_pattern = -1
		_next()
	else:
		_ring(index)
		if pattern[position_in_pattern] == index:
			position_in_pattern += 1
		else:
			done = true
		if done or position_in_pattern == pattern.size():
			done = true
			finished.emit(position_in_pattern == pattern.size())
		else:
			changed.emit()


func advance(delta: float) -> void:
	if not still and showing:
		pause -= delta
		if pause <= 0:
			_next()
	if highlight > 0.0 and not still:
		highlight = maxf(0, highlight - delta)
		queue_redraw()


func _draw() -> void:
	Room.wash(self, Rect2(0, 0, 720, 200), Color("#3c2131"), SHADOW)
	Room.wash(self, Rect2(0, 120, 720, 80), Room.COPPER, Room.WALNUT)
	draw_rect(Rect2(6, 6, 708, 188), Room.BRASS, false, 1)
	for i in pattern.size():
		var dot := Vector2(360 + (i - (pattern.size() - 1) * 0.5) * 32, 27)
		Room.diamond(self, dot, Vector2(8, 9), Room.BRASS)
		var seen := i < position_in_pattern or (showing and i == position_in_pattern)
		Room.diamond(self, dot, Vector2(6, 7), LIGHT if seen else SHADOW)
	for i in 3:
		var x := 152 + i * 208
		var on := i == lit and (still or highlight > 0.0 or done)
		var p := Vector2(x, 119)
		if on:
			Room._pool(self, p - Vector2(0, 29), Vector2(109, 84), Color(GOLD, 0.74))
			for side: int in [-1, 1]:
				for ray in 3:
					var angle := side * (0.57 + ray * 0.29)
					var direction := Vector2(sin(angle), -cos(angle))
					draw_line(p + direction * 64, p + direction * 77, LIGHT, 3)
		draw_rect(Rect2(x - 74, 119, 148, 17), SHADOW)
		draw_rect(Rect2(x - 68, 115, 136, 10), GOLD if on else Room.BRASS)
		draw_rect(Rect2(x - 6, 55, 12, 24), Room.BRASS)
		var cap := 55 + (5 if on and not still else 0)
		draw_rect(Rect2(x - 14, cap, 28, 9), LIGHT if on else GOLD)
		for row in 10:
			var half := roundi(54.0 * sqrt(1.0 - pow(0.95 - row * 0.095, 2)))
			var tint := GOLD.lerp(Room.BRASS, row / 11.0)
			draw_rect(Rect2(x - half, 68 + row * 5, half * 2, 5), tint.lightened(0.30) if on else tint)
			draw_rect(Rect2(x - half + 9, 68 + row * 5, 7, 5), LIGHT)
		draw_circle(p - Vector2(0, 22), 16, DYES[i])
		draw_string(Display, Vector2(x - 22, 105), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 44, 20, LIGHT)
		draw_rect(Rect2(x - 68, 144, 136, 39), SHADOW)
		draw_rect(Rect2(x - 66, 146, 132, 35), DYES[i])
		draw_string(Display, Vector2(x - 68, 171), BELLS[i], HORIZONTAL_ALIGNMENT_CENTER, 136, 19, LIGHT if on else GOLD)


func target_at(point: Vector2) -> int:
	if listening and not done:
		for i in 3:
			if Rect2(76 + i * 208, 44, 152, 142).has_point(point):
				return i
	return -1
