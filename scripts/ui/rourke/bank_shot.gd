extends "res://scripts/ui/rourke/side_game.gd"
## The preview, animated shot and reduced-motion shot use the same reflected ray.
signal sounded(index: int)

const Room := preload("res://scripts/games/blackjack/back_room.gd")
const RAIL := 36.0
const GOLD := Color("#f7c570")
const LIGHT := Color("#fff3cf")
const JADE := Color("#75ffcd")
const INK := Color("#100e19")
const RED := Color("#d2394e")
const AIM_STEP := 16.0

var rng := RngStream.new()
var origin := Vector2.ZERO
var pocket := Vector2.ZERO
var aim_x := 360.0
var sunk := 0
var shots_left := 0
var goal := 1
var flying := false
var done := false

var _reverse := false
var _still := false
var _dragging := false
var _clock := 0.0
var _distance := 0.0
var _bank := Vector2.ZERO
var _end := Vector2.ZERO
var _hit := false
var _message := ""


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(high: bool, reduced: bool) -> void:
	_still = reduced
	goal = 2 if high else 1
	shots_left = goal + 1
	sunk = 0
	done = false
	flying = false
	_dragging = false
	_reverse = rng.randi_range(0, 1) == 1
	_message = ""
	_set_table()


func _set_table() -> void:
	var left := rng.randi_range(72, 168)
	var right := rng.randi_range(492, 648)
	origin = Vector2(720 - left if _reverse else left, 152)
	pocket = Vector2(720 - right if _reverse else right, rng.randi_range(107, 148))
	# Start a few presses to either side of the ideal bounce. The closest
	# button position is at most 8 away on the rail, hence less than 16
	# away at pocket height, even for the smallest pocket.
	var fraction := (origin.y - RAIL) / (origin.y + pocket.y - 2 * RAIL)
	var center := lerpf(origin.x, pocket.x, fraction)
	var offset := rng.randi_range(56, 80)
	aim_x = roundf(center) + (offset if rng.randi_range(0, 1) == 1 else -offset)
	_end = Vector2.ZERO
	queue_redraw()


func prompt() -> String:
	if done:
		return "Both pockets filled." if sunk == 2 else "Chip sunk." if sunk == goal else "Out of shots."
	return "Point the green arrow at the pocket, then press Shoot."


func hint() -> String:
	if done:
		return "%d of %d sunk. %s" % [sunk, goal, _message]
	var cue := "Tap the top rail or use the aim buttons." if _message.is_empty() else _message
	return "%d of %d in   ·   %d %s left   ·   %s" % [sunk, goal, shots_left,
		"shot" if shots_left == 1 else "shots", cue]


func choices() -> Array[String]:
	var options: Array[String] = []
	if not flying and not done:
		options.assign(["Aim left", "Shoot", "Aim right"])
	return options


func _aim(x: float) -> void:
	aim_x = clampf(roundf(x), 42, 678)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if paused or flying or done:
		_dragging = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_aim(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_CROSS
		if _dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_aim(event.position.x)
			accept_event()


func play(index: int) -> void:
	if paused or flying or done or index < 0 or index > 2:
		return
	if index != 1:
		_aim(aim_x + (index - 1) * AIM_STEP)
		return
	_dragging = false
	_bank = Vector2(aim_x, RAIL)
	_end = _endpoint(_bank)
	var nearest := Geometry2D.get_closest_point_to_segment(pocket, _bank, _end)
	_hit = nearest.distance_to(pocket) <= _radius()
	if _hit:
		_end = nearest
	_distance = 0.0
	flying = true
	if _still:
		sounded.emit(1)
		_land()
	else:
		changed.emit()
		queue_redraw()


func _radius() -> float:
	return 16.0 if goal == 2 else 20.0


# Reflect against the horizontal rail, stopping at the first remaining cushion.
func _endpoint(bank: Vector2) -> Vector2:
	var ray := origin.direction_to(bank).bounce(Vector2.DOWN)
	var length := (164.0 - RAIL) / ray.y
	if absf(ray.x) > 0.0001:
		var edge := 687.0 if ray.x > 0.0 else 33.0
		length = minf(length, (edge - bank.x) / ray.x)
	return bank + ray * length


func advance(delta: float) -> void:
	if _still or done:
		return
	_clock += delta
	if flying:
		var first := origin.distance_to(_bank)
		var previous := _distance
		_distance += 740.0 * delta
		if previous < first and _distance >= first:
			sounded.emit(1)
		if _distance >= first + _bank.distance_to(_end):
			_land()
	queue_redraw()


func _land() -> void:
	flying = false
	shots_left -= 1
	if _hit:
		sunk += 1
		_message = "Clean bank." if sunk == goal else "One in! Aim the arrow at the next pocket."
	else:
		var left := (pocket - _bank).cross(_end - _bank) > 0
		_message = "Missed left." if left else "Missed right."
		if shots_left > 0:
			_message += " Aim farther right." if left else " Aim farther left."
	done = sunk == goal or shots_left == 0
	sounded.emit(0 if _hit else 2)
	if done:
		finished.emit(sunk == goal)
	else:
		if _hit:
			_reverse = not _reverse
			_set_table()
		changed.emit()
	queue_redraw()


func _draw() -> void:
	_table()
	_target()
	var bank := Vector2(aim_x, RAIL)
	var chip := origin
	var rotation := 0.0
	if flying:
		var after := _distance - origin.distance_to(_bank)
		chip = origin.move_toward(_bank, _distance) if after <= 0 else _bank.move_toward(_end, after)
		rotation = _distance / 39.0
		if absf(after) < 62:
			Room.diamond(self, _bank, Vector2(13, 15), LIGHT)
	elif done:
		chip = pocket if _hit else _end
		draw_dashed_line(origin, _bank, Color(LIGHT, 0.45), 2, 6)
		draw_dashed_line(_bank, _end, Color(LIGHT, 0.45), 2, 6)
	else:
		if _end != Vector2.ZERO:
			draw_dashed_line(_bank, _end, Color("#d58371"), 1, 5)
			draw_circle(_end, 7, Room.ROSE, false, 2)
		var guide := bank.move_toward(_endpoint(bank), 130.0)
		draw_dashed_line(origin, bank, LIGHT, 2, 7)
		draw_dashed_line(bank, guide, JADE, 2, 6)
		var direction := bank.direction_to(guide)
		var wing := direction.orthogonal() * 7
		draw_colored_polygon([guide, guide - direction * 14 + wing, guide - direction * 14 - wing], JADE)
		Room.diamond(self, bank, Vector2(7, 7), LIGHT)
		Room.diamond(self, bank, Vector2(4, 4), INK)
		Room.diamond(self, Vector2(aim_x, 13), Vector2(10, 10), INK)
		Room.diamond(self, Vector2(aim_x, 13), Vector2(7, 8), JADE)
	_chip(chip.round(), rotation)


func _table() -> void:
	Room.wash(self, Rect2(0, 0, 720, 200), Room.COPPER, Room.CARVING)
	Room.wash(self, Rect2(15, 17, 690, 166), Color("#216254"), Color("#0b3939"))
	Room._pool(self, Vector2(360, 100), Vector2(345, 82), Color("#329466", 0.34))
	draw_rect(Rect2(21, 26, 678, 148), Color("#588369"), false, 1)
	for side: int in [-1, 1]:
		var center := Vector2(360 + 339 * side, 100)
		for radius in [48, 53]:
			draw_arc(center, radius, PI * 0.5 * side, PI * 0.5 * side + PI, 28, Color("#4d816a"), 1)
		for y in [10, 189]:
			var x := 360 + 350 * side
			draw_circle(Vector2(x, y), 6, INK)
			draw_circle(Vector2(x, y - 1), 4, Room.BRASS)
			draw_rect(Rect2(x - 2, y - 2, 4, 1), INK)
	var crest := Vector2(360, 100)
	Room.diamond(self, crest, Vector2(77, 47), Color("#498169"))
	Room.diamond(self, crest, Vector2(74, 45), Color("#185244"))
	Room.diamond(self, crest, Vector2(54, 34), Color("#275f4e"))
	Room.diamond(self, crest, Vector2(51, 32), Color("#185244"))
	for i in range(-1, 2):
		Room.diamond(self, crest + Vector2(i * 18, 0), Vector2(6, 17 - 7 * absi(i)), Color("#39735c"))
	# One diamond per press of either aim button.
	draw_rect(Rect2(20, 4, 680, 20), INK)
	Room.wash(self, Rect2(22, 6, 676, 15), LIGHT, Room.BRASS)
	draw_rect(Rect2(23, 19, 674, 2), GOLD)
	for x in range(32, 696, int(AIM_STEP)):
		Room.diamond(self, Vector2(x, 13), Vector2(3, 4), Room.CARVING)
	draw_rect(Rect2(21, 181, 678, 2), Room.BRASS)
	for i in goal + 1:
		var x := 360 + (2 * i - goal) * 14
		Room.diamond(self, Vector2(x, 190), Vector2(9, 8), INK)
		Room.diamond(self, Vector2(x, 190), Vector2(6, 5), GOLD if i < shots_left else Room.WALNUT)


func _target() -> void:
	var radius := _radius()
	draw_circle(pocket + Vector2(0, 3), radius + 6, INK)
	draw_circle(pocket, radius + 5, Room.BRASS)
	draw_circle(pocket, radius + 4, GOLD)
	draw_circle(pocket, radius, INK)
	draw_arc(pocket, radius - 3, 0.12, PI - 0.12, 24, Room.COPPER, 2)
	var pulse := roundf(2 * sin(_clock * 3.2))
	for side: int in [-1, 1]:
		var d := Vector2(side * (radius + 14 + pulse), 0)
		Room.diamond(self, pocket + d, Vector2(5, 7), LIGHT)
	Room.diamond(self, pocket, Vector2(6, 9), GOLD)
	Room.diamond(self, pocket, Vector2(3, 5), Room.WALNUT)


func _chip(p: Vector2, rotation: float) -> void:
	draw_circle(p + Vector2(2, 4), 18, Color(INK, 0.54))
	draw_circle(p + Vector2(0, 2), 17, INK)
	draw_circle(p + Vector2(0, 2), 16, Room.RED.darkened(0.32))
	draw_circle(p, 16, RED)
	for i in 8:
		var v := Vector2.from_angle(i * PI / 4 + rotation)
		draw_line(p + v * 11, p + v * 16, LIGHT, 5)
	draw_circle(p, 11, INK)
	draw_circle(p, 10, GOLD)
	draw_circle(p, 8, Color("#931f38"))
	Room.diamond(self, p, Vector2(4, 6), LIGHT)
	draw_arc(p, 16, PI + 0.28, TAU - 1.34, 16, LIGHT, 1)
