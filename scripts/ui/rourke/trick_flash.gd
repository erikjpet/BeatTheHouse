extends Control
## Effects stay on the rails so the first input and the final move remain visible.
const Trim := preload("res://scripts/games/salon_trim.gd")

var _score := 0
var _time := 1.0
var _still := false


func _init() -> void:
	size = Vector2(800, 267)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func play(score: int, reduced: bool) -> void:
	_score = score
	_still = reduced
	_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not _still and _time < 1.0 and is_visible_in_tree():
		_time = minf(1.0, _time + delta / (0.24 if _score == 0 else 0.48))
		queue_redraw()


func _draw() -> void:
	if _time >= 1.0:
		return
	if _score == 0:
		if not _still:
			_deal()
		return
	var tint := Trim.MINT if _score > 0 else Trim.ROSE
	var strength := 1.0 - smoothstep(0.34, 1.0, _time)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-3), Color(tint, strength), false, 5)
	if _still:
		return
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var corner := Vector2(0 if sx == 1 else size.x, 0 if sy == 1 else size.y)
			var direction := Vector2(sx, sy)
			if _score > 0:
				_sparks(corner, direction, strength)
			else:
				_slashes(corner, direction, strength)


func _deal() -> void:
	# Two opposing streaks skim past like cards sliding off the shoe.
	for side in [-1, 1]:
		var x := lerpf(-12, size.x + 202, _time)
		var tip := Vector2(x if side == 1 else size.x - x, 9 if side == 1 else size.y - 9)
		var tail := tip - Vector2(182 * side, 0)
		draw_polygon([tail, tip - Vector2(19 * side, 7), tip, tip - Vector2(19 * side, -7)],
			[Color(Trim.GOLD, 0), Trim.GOLD, Trim.IVORY, Trim.GOLD])
		draw_line(tail + Vector2(55 * side, 0), tip, Trim.IVORY, 2)
		Trim.diamond(self, tip, Vector2(13, 9), Trim.GOLD)
		Trim.diamond(self, tip, Vector2(7, 5), Trim.IVORY)


func _sparks(corner: Vector2, direction: Vector2, strength: float) -> void:
	var reach := 1.0 - pow(1.0 - _time, 3.0)
	for i in 4:
		var ray := Vector2.from_angle(0.13 + i * 0.42) * direction
		var extent := 80.0 if i == 0 or i == 3 else 48.0
		var tip := corner + ray * (10.0 + reach * extent)
		var tail := tip - ray * (22.0 * strength)
		var color := Trim.MINT if i % 2 == 0 else Trim.GOLD
		draw_line(tail, tip, Color(color, 0.75 * strength), 3)
		Trim.diamond(self, tip, Vector2(6, 9), Color(color, strength))
		Trim.diamond(self, tip, Vector2(3, 5), Color(Trim.IVORY, strength))


func _slashes(corner: Vector2, direction: Vector2, strength: float) -> void:
	for i in 3:
		var x := 12.0 + 15.0 * i
		var length := (46.0 - 9.0 * i) * (1.0 - _time)
		var start := corner + Vector2(x, 0) * direction
		var tip := start + direction * Vector2(-11, length)
		draw_line(start, tip, Color(Trim.RED, strength), 10)
		draw_line(start, tip, Color(Trim.ROSE, strength), 4)
