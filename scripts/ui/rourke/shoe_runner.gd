extends "res://scripts/ui/rourke/special.gd"
## Read Shoe uses the same arrow, dash and ring as Baccarat.
const Marks := preload("res://scripts/games/baccarat/cheats.gd")
const SYMBOLS := ["low", "neutral", "zero"]
var marks := []
var answer := 0
var dealing := true
var feeding := false
var cursor := 0.0
var interval := 0.0


func deal() -> void:
	answer = rng.randi_range(0, 2)
	marks.clear()
	for i in 3 + 2 * difficulty:
		marks.append(answer if i < difficulty + 2 else (answer + 1 + i % 2) % 3)
	marks = rng.shuffled(marks)
	interval = [0.48, 0.39, 0.31][difficulty] + (0.08 if helped else 0.0)
	cursor = 0
	dealing = true
	feeding = false
	if still:
		_answer()
	else:
		cue("Hold to deal!", "Hold anywhere or Space. Count which mark appears most.", ["Deal"])


func _answer() -> void:
	dealing = false
	feeding = false
	cue("Most marks?", "Pick the mark you saw most.  1 arrow   ·   2 dash   ·   3 ring", ["Arrow", "Dash", "Ring"])


func target_at(p: Vector2) -> int:
	if dealing:
		return 0
	if p.y < 104:
		return -1
	return clampi(roundi((p.x - 360) / 181.0) + 1, 0, 2)


func press(i: int) -> void:
	if dealing:
		if cursor == 0.0 and not feeding:
			sounded.emit(Sound.MARK[marks[0]])
		feeding = true
		cue("Count the marks!", "Release to pause the shoe.", ["Deal"])
	else:
		finish(i == answer)


func release_key() -> void:
	if dealing and feeding and not done:
		feeding = false
		cue("Hold to resume!", "Remember the most common mark.", ["Deal"])


func cancel_contact() -> void:
	super()
	release_key()


func update_round(delta: float) -> void:
	if feeding:
		var before := floori(cursor)
		cursor += delta / interval
		if cursor >= marks.size():
			_answer()
			sounded.emit(Sound.CLICK)
		elif floori(cursor) != before:
			sounded.emit(Sound.MARK[marks[floori(cursor)]])


func _symbol(p: Vector2, i: int, radius: float) -> void:
	var tint: Color = Marks.PAINT[SYMBOLS[i]]
	draw_circle(p, radius, INK)
	draw_circle(p, radius, tint, false, 3)
	Marks.mark(self, SYMBOLS[i], p, radius / 11)


func paint_board() -> void:
	felt(Color("#6c3446"), Color("#361b37"))
	if dealing:
		for j in 5:
			Art.back(self, Rect2(74+j*5, 50-j*3, 108, 147))
		var i := mini(marks.size() - 1, floori(cursor))
		var pos := Vector2(340 + 132 * (fposmod(cursor, 1.0) - 0.5), 110)
		Art.card(self, {"rank": [5, 8, 10][marks[i]], "suit": i%4}, pos - Art.CARD * 1.31, 2.62)
		_symbol(pos, marks[i], 37)
		badge("%d / %d" % [i + 1, marks.size()], Vector2(572, 108), GOLD)
		if not feeding:
			arrow(Vector2(215, 110), Vector2(253, 110))
	else:
		for j in marks.size():
			var p := Vector2(360 + (j - (marks.size() - 1) * 0.5) * 84, 60)
			Art.back(self, Rect2(p - Vector2(29, 38), Vector2(58, 76)))
			if still or helped or difficulty == 0 or done:
				_symbol(p, marks[j], 23)
		for j in 3:
			var p := Vector2(179 + 181 * j, 163)
			Art.chip(self, p, 5, 53, Marks.PAINT[SYMBOLS[j]], hot(j) or (done and j == answer))
			_symbol(p, j, 33)
			badge(j + 1, p + Vector2(69, 3), PAPER, 35, 16)
