extends "res://scripts/ui/rourke/special.gd"
## The detector shows one unbroken streak on a real four-row ticket.
## Pick the strip first, then tear it open in a single pull.
const LEFT := 180
const STEP := 100
var strips := []
var best := 0
var length := 0
var opened := 0
var tearing := false
var work := 0.0
var wrong := -1


func deal() -> void:
	strips.clear()
	best = rng.randi_range(0, 3)
	length = 3 + difficulty
	for row in 4:
		var stars := length if row == best else rng.randi_range(1, length - 1)
		var start := rng.randi_range(0, 5 - stars)
		strips.append(range(start, start + stars))
	opened = 0
	wrong = -1
	work = 0
	tearing = false
	cue("Find %d stars!" % length, "Swipe the longest star row or hold its number.  1–4", ["Top", "Second", "Third", "Bottom"])


func target_at(p: Vector2) -> int:
	if not Rect2(53, 10, 610, 220).has_point(p):
		return -1
	return floori((p.y - 10) / 55.0)


func press(i: int) -> void:
	if i != best:
		wrong = i
		finish(false)
		return
	tearing = true
	work = 0
	if not touching:
		_rip(1)


func _rip(n: int) -> void:
	if n <= opened or done:
		return
	opened = mini(length, n)
	sounded.emit(0)
	if opened == length:
		finish(true)
	else:
		command = "Rip across!"
		tip = "Pull right across the stars or keep holding the row number."
		changed.emit()


func drag(p: Vector2) -> void:
	if tearing and target_at(p) == best:
		_rip(1 + floori((p.x - LEFT + 29) / STEP) - int(strips[best][0]))


func touch(p: Vector2) -> void:
	var row := target_at(p)
	if row < 0:
		return
	if p.x > LEFT + (int(strips[row][0]) + opened) * STEP + 48:
		return
	play(row)
	drag(p)


func lift(p: Vector2) -> void:
	drag(p)
	release_key()


func cancel_contact() -> void:
	super()
	tearing = false


func release_key() -> void:
	tearing = false


func update_round(delta: float) -> void:
	if tearing and not touching:
		work += delta
		_rip(1 + floori(work / 0.19))


func paint_board() -> void:
	cabinet(Color("#762a4e"), Color("#2e183a"))
	for row in 4:
		var y := 37 + 55 * row
		var strip := Rect2(57, y - 25, 600, 50)
		var rim := MINT if (helped or done or opened > 0) and row == best else PINK if wrong == row else GOLD if hot(row) else Art.BRASS
		draw_rect(strip, INK)
		draw_rect(strip, rim, false, 2)
		label(row + 1, Vector2(91, y), 23, rim)
		for i in 5:
			var p := Vector2(LEFT + i * STEP, y)
			var index: int = strips[row].find(i)
			var torn := row == best and index >= 0 and index < opened
			draw_rect(Rect2(p - Vector2(47, 20), Vector2(94, 40)), Color("#1b695f") if torn else Color("#592e45"))
			for j in 4:
				draw_line(p + Vector2(32, j * 10 - 18), p + Vector2(32, j * 10 - 12), PAPER, 2)
			if torn:
				texture_at(COIN, p, 37)
				draw_colored_polygon([p + Vector2(-46, -20), p + Vector2(-25, -20), p + Vector2(-46, 12)], PAPER)
			elif index >= 0:
				texture_at(STAR, p, 40)
				if row == best and index == opened and (opened > 0 or helped):
					arrow(p - Vector2(55, 0), p - Vector2(20, 0))
			else:
				Art.diamond(self, p, Vector2(9, 13), Color("#996c77"))
