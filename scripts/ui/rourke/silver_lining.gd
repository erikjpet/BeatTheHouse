extends "res://scripts/ui/rourke/special.gd"
## Scratch distinct foil cells. Moving back and forth over bare paper
## never counts twice. Number keys move the same coin across a panel.
const Foil := preload("res://scripts/games/scratch_tickets/scratch_ticket_foil_renderer.gd")
const DECOYS := [
	preload("res://assets/art/scratch_tickets/reveal_symbols/pro_clover.png"),
	preload("res://assets/art/scratch_tickets/reveal_symbols/lucky_seven.png"),
	preload("res://assets/art/scratch_tickets/reveal_symbols/pro_bell.png")]
var panels: Array[Rect2] = []
var revealed := {}
var winner := 0
var active := false
var previous := Vector2.ZERO
var work := 0.0
var need := 0
var _print: Node2D


func deal() -> void:
	cabinet(Color("#a62d56"), Color("#3e1833"))
	var count := 2 + difficulty
	var width := 640.0 / count
	panels.clear()
	var options := []
	for j in count:
		var center := 360 + width * (j - (count - 1) * 0.5)
		var w := minf(210, width - 16)
		panels.append(Rect2(center - w * 0.5, 37, w, 154))
		options.append("Panel %d" % (j + 1))
	winner = rng.randi_range(0, count - 1)
	need = [20, 28, 36][difficulty] - (6 if helped else 0)
	revealed.clear()
	if _print == null:
		_print = _add_backdrop_layer(_draw_panels)
	_print.queue_redraw()
	active = false
	work = 0
	cue("Scratch the star!", "Rub the foil over the star or hold its number.", options)


func target_at(p: Vector2) -> int:
	for i in panels.size():
		if panels[i].grow(5).has_point(p):
			return i
	return -1


func press(i: int) -> void:
	if i != winner:
		finish(false)
		return
	active = true
	sounded.emit(Sound.CLICK)


func _center(i: int) -> Vector2:
	var panel := panels[winner]
	return panel.position + panel.size * Vector2(i % 10 + 0.5, floori(i / 10.0) + 0.5) / 10.0


func touch(p: Vector2) -> void:
	previous = p
	super(p)
	drag(p)


func drag(p: Vector2) -> void:
	if not active or done:
		return
	var before := revealed.size()
	for i in 100:
		var v := _center(i)
		var near := previous if previous.is_equal_approx(p) else Geometry2D.get_closest_point_to_segment(v, previous, p)
		if near.distance_to(v) <= 33:
			revealed[i] = true
	previous = p
	_scratch(before)


func _scratch(before: int) -> void:
	if floori(revealed.size() / 6.0) > floori(before / 6.0):
		sounded.emit(Sound.SCRATCH)
	if revealed.size() >= need:
		finish(true)


func release_key() -> void:
	active = false


func cancel_contact() -> void:
	super()
	active = false


func update_round(delta: float) -> void:
	if active and not touching:
		var before := revealed.size()
		work += delta * 36
		for i in 100:
			if work < 1:
				break
			if not revealed.has(i):
				revealed[i] = true
				work -= 1
				previous = _center(i)
		_scratch(before)


# The printed symbols and the decoys' foil stay fixed for the whole deal.
func _draw_panels() -> void:
	for i in panels.size():
		var box := panels[i]
		_print.draw_rect(box.grow(6), INK)
		texture_at(STAR if i == winner else DECOYS[i % 3], box.get_center(), 121, Color.WHITE, _print)
		if i != winner:
			_draw_foil(_print, i)


func _draw_foil(surface: CanvasItem, i: int) -> void:
	var box := panels[i]
	var cell := box.size / 10.0
	for j in 100:
		if i == winner and revealed.has(j):
			continue
		var v := Vector2(j % 10, floori(j / 10.0))
		var color := Color("#c1cbd7") if int(v.x + v.y) % 6 < 3 else Color("#9daec4")
		color.a = 0.44 if helped and i == winner else 0.67
		surface.draw_rect(Rect2(box.position + cell * v, cell + Vector2(0.6, 0.6)), color)


func paint_board() -> void:
	for i in panels.size():
		var box := panels[i]
		if i == winner and not done:
			_draw_foil(self, i)
		draw_rect(box.grow(5), MINT if hot(i) or (done and i == winner) else GOLD, false, 3)
		badge(i + 1, Vector2(box.get_center().x, 216), GOLD, 40)
	if active and not done:
		Foil._coin(self, previous, 24)
	if not revealed.is_empty():
		draw_rect(Rect2(panels[winner].position - Vector2(0, 18), Vector2(panels[winner].size.x * minf(1.0, float(revealed.size()) / need), 7)), MINT)
