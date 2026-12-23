extends "res://scripts/ui/rourke/special.gd"
## Only the third reel moves. Each good nudge banks one bell on the line.
const REEL := [
	preload("res://assets/art/scratch_tickets/reveal_symbols/pro_bell.png"),
	preload("res://assets/art/scratch_tickets/reveal_symbols/lucky_seven.png"),
	preload("res://assets/art/scratch_tickets/reveal_symbols/pro_clover.png"),
	preload("res://assets/art/scratch_tickets/reveal_symbols/gold_bar.png")]
var times: Array[float] = []
var hits := 0
var window := 0.0
var flash := 0.0
var lit := false


func deal() -> void:
	times.clear()
	times.append(rng.randi_range(88, 115) * 0.01)
	for i in 1 + difficulty:
		times.append(times.back() + rng.randi_range(104, 135) * 0.01 - difficulty * 0.15)
	hits = 0
	window = [0.32, 0.25, 0.19][difficulty] + (0.075 if helped else 0.0)
	flash = 0.0
	lit = still
	_next_bell()


func _next_bell() -> void:
	cue("Nudge the bell!", "Tap or press Space when the last bell crosses the line.  %d / %d" % [hits, times.size()], ["Nudge"])


func press(_index: int) -> void:
	if not lit:
		finish(false)
		return
	hits += 1
	flash = 0.21
	sounded.emit(Sound.MARK[(hits - 1) % Sound.MARK.size()])
	sounded.emit(Sound.TOSS)
	if hits == times.size():
		finish(true)
	else:
		lit = still
		_next_bell()


func update_round(delta: float) -> void:
	flash = maxf(0, flash - delta)
	if still:
		return
	lit = absf(clock - times[hits]) <= window
	if clock > times[hits] + window:
		finish(false)


func paint_board() -> void:
	cabinet(Color("#a52347"), Color("#501631"))
	for i in 3:
		var center := Vector2(165 + i * 195, 110)
		var box := Rect2(center - Vector2(88, 96), Vector2(176, 192))
		draw_rect(box.grow(7), Art.BRASS)
		draw_rect(box.grow(4), INK)
		Art.wash(self, box, Color("#fff4dd"), Color("#e7bf94"))
		if i < 2 or won or still:
			texture_at(REEL[0], center, 83)
			texture_at(REEL[1+i], center - Vector2(0, 77), 42)
			texture_at(REEL[3-i], center + Vector2(0, 77), 42)
		else:
			var speed := 46.0 / window
			for j in range(-1, times.size()):
				var t: float = times[0] - 1.4 if j < 0 else times[j]
				var end: float = t + 1.35 if j == times.size() - 1 else times[j + 1]
				var steps := maxi(2, roundi((end - t) * speed / 83))
				for k in steps:
					var y := (clock - lerpf(t, end, float(k) / steps)) * speed
					if absf(y) < 125:
						var icon := 0 if j >= 0 and k == 0 else 1 + posmod(j + k, 3)
						texture_at(REEL[icon], center + Vector2(0, y), minf(79, (125 - absf(y)) * 1.55))
			for y in [0, 206]:
				draw_rect(Rect2(center.x - 83, y, 166, 34 if y == 206 else 14), Color("#531634"))
		draw_rect(Rect2(center - Vector2(88, 46), Vector2(176, 92)), MINT if i == 2 and lit else INK, false, 4)
	arrow(Vector2(705, 110), Vector2(650, 110), MINT if lit else GOLD)
	if flash > 0 or won:
		draw_circle(Vector2(555, 110), 48, MINT, false, 6)
	progress(hits, times.size(), 226)
