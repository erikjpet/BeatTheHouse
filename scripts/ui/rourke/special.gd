@abstract
extends "res://scripts/ui/rourke/side_game.gd"
## A short, seeded trick on the live Rush surface. Hosts own timeouts, scoring
## and items. Board state is local even when a game borrows the real table art.

const Art := preload("res://scripts/games/blackjack/duel_table.gd")
const Display := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const PIPS := preload("res://scripts/ui/rourke/loaded_die.gd").PIPS
const FIELD := Rect2(0, 0, 720, 240)
const GOLD := Art.GOLD
const MINT := Art.MINT
const PAPER := Art.IVORY
const INK := Art.INK
const PINK := Art.ROSE
const STAR := preload("res://assets/art/scratch_tickets/reveal_symbols/pro_star.png")
const COIN := preload("res://assets/art/scratch_tickets/reveal_symbols/multiplier_coin.png")

var rng := RngStream.new()
var still := false
var helped := false
var done := false
var won := false
var clock := 0.0
var aftermath := 0.0
var hover := -1
var touching := false
var command := ""
var tip := ""
var moves: Array[String] = []
var _backdrop: Node2D
var _has_lamps := false


@abstract func deal() -> void
@abstract func press(index: int) -> void
@abstract func paint_board() -> void


func configure_seed(value: int) -> void:
	rng.configure(value)


func start(reduced: bool) -> void:
	still = reduced
	helped = not assist.is_empty()
	done = false
	won = false
	expired = false
	clock = 0.0
	aftermath = 0.0
	hover = -1
	_key_target = -1
	touching = false
	_accept_down = false
	moves.clear()
	deal()
	queue_redraw()


func cue(title: String, detail: String, options: Array) -> void:
	command = title
	tip = detail
	moves.assign(options)
	_key_target = -1
	hover = -1
	changed.emit()
	queue_redraw()


func prompt() -> String:
	return command


func instruction() -> String:
	return tip


func guide() -> String:
	if moves.size() <= 1:
		return tip
	return super()


func choices() -> Array[String]:
	if done or expired:
		return []
	return moves


func play(index: int) -> void:
	if paused or expired or done or index < 0 or index >= moves.size():
		return
	press(index)
	queue_redraw()


func finish(success: bool) -> void:
	if done or expired or paused:
		return
	done = true
	won = success
	touching = false
	_accept_down = false
	changed.emit()
	queue_redraw()
	finished.emit(success)


func advance(delta: float) -> void:
	if paused or expired:
		return
	if done:
		aftermath += delta
	else:
		var phase := int(clock * 6)
		clock += delta
		if _has_lamps and not still and int(clock * 6) != phase:
			_backdrop.queue_redraw()
		update_round(delta)
	queue_redraw()


func update_round(_delta: float) -> void:
	pass


func target_at(point: Vector2) -> int:
	return 0 if moves.size() == 1 and FIELD.has_point(point) else -1


func touch(point: Vector2) -> void:
	play(target_at(point))


func drag(_point: Vector2) -> void:
	pass


func lift(_point: Vector2) -> void:
	release_key()


func cancel_contact() -> void:
	touching = false
	_accept_down = false


func _gui_input(event: InputEvent) -> void:
	if paused or expired or done or not _live:
		return
	if event is InputEventMouseMotion:
		hover = target_at(event.position)
		if touching:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				drag(event.position)
			else:
				cancel_contact()
		mouse_default_cursor_shape = CURSOR_DRAG if touching else CURSOR_POINTING_HAND if hover >= 0 else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.canceled:
			cancel_contact()
		elif event.pressed and not moves.is_empty():
			touching = true
			touch(event.position)
		elif not event.pressed and touching:
			touching = false
			lift(event.position)
	queue_redraw()


func hot(i: int) -> bool:
	return not done and (hover == i or _key_target == i)


func reaction() -> float:
	return 1.0 if still else smoothstep(0.0, 0.33, aftermath)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	var baseline := box.get_center().y + (Display.get_ascent(points) - Display.get_descent(points)) * 0.5
	draw_string(Display, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)


func label(value: Variant, p: Vector2, points := 20, ink := PAPER, width := 180.0) -> void:
	surface_label_centered_plain(str(value), Rect2(p - Vector2(width * 0.5, 18), Vector2(width, 36)), points, ink)


func badge(value: Variant, p: Vector2, ink := GOLD, width := 104.0, points := 19) -> void:
	var rect := Rect2(p - Vector2(width * 0.5, 16), Vector2(width, 32))
	draw_rect(rect, INK)
	Art.rim(self, rect, ink)
	label(value, p, points, ink, width)


# Each trick has one fixed set of colors. The felt and wood never
# change during a deal. Only cabinets follow the lamp clock.
func _backdrop_for(paint: Callable) -> void:
	if _backdrop == null:
		_backdrop = Node2D.new()
		_backdrop.show_behind_parent = true
		_backdrop.draw.connect(paint)
		add_child(_backdrop)
	_backdrop.queue_redraw()


func felt(top := Color("#19654e"), bottom := Color("#062630")) -> void:
	_backdrop_for(_draw_felt.bind(top, bottom))


func _draw_felt(top: Color, bottom: Color) -> void:
	Art.wash(_backdrop, FIELD, top, bottom)
	for y in [0, 223]:
		Art._wood(_backdrop, FIELD, y, 17)
		_backdrop.draw_line(Vector2(0, y + 8), Vector2(720, y + 8), Art.BRASS, 2)
		for j in 13:
			Art.diamond(_backdrop, Vector2(36 + j * 54, y + 8), Vector2(6, 4), GOLD)


func cabinet(top := Color("#5a325f"), bottom := Color("#17162d")) -> void:
	_has_lamps = true
	_backdrop_for(_draw_cabinet.bind(top, bottom))


func _draw_cabinet(top: Color, bottom: Color) -> void:
	var phase := 0 if still else int(clock * 6)
	Art.wash(_backdrop, FIELD, top, bottom)
	for x in [0, 697]:
		_backdrop.draw_rect(Rect2(x, 0, 23, 240), INK)
		Art.rim(_backdrop, Rect2(x + 2, 0, 19, 240), Art.BRASS)
		for j in 10:
			var p := Vector2(x + 11, j * 24 + 12)
			_backdrop.draw_circle(p, 7, Art.COPPER)
			_backdrop.draw_circle(p, 4, PAPER if (j + phase) % 4 == 0 else GOLD)


func texture_at(tex: Texture2D, p: Vector2, side: float, shade := Color.WHITE) -> void:
	var extent := tex.get_size()
	extent *= side / maxf(extent.x, extent.y)
	draw_texture_rect(tex, Rect2(p - extent * 0.5, extent), false, shade)


func die(p: Vector2, number: int, radius: float, tint := PAPER, angle := 0.0) -> void:
	draw_set_transform(p, angle)
	var box := Rect2(-radius, -radius, 2 * radius, 2 * radius)
	draw_rect(box.grow(3), INK)
	draw_rect(box, tint.darkened(0.36))
	draw_rect(box.grow_side(SIDE_BOTTOM, -radius * 0.16), tint)
	for dot: int in PIPS[number]:
		var offset := Vector2(dot % 3 - 1, floori(dot / 3.0) - 1)
		draw_circle(offset * radius * 0.55 - Vector2(0, radius * 0.06), radius * 0.165, INK)
	draw_set_transform(Vector2.ZERO)


func arrow(a: Vector2, b: Vector2, ink := MINT) -> void:
	var d := a.direction_to(b)
	var end := b - 15 * d
	draw_line(a, end, INK, 9)
	draw_line(a, end, ink, 5)
	draw_colored_polygon([end + 10 * d.orthogonal(), end - 10 * d.orthogonal(), b], ink)


func progress(n: int, total: int, y := 219.0) -> void:
	for i in total:
		var p := Vector2(360 + (i - (total - 1) * 0.5) * 27, y)
		Art.diamond(self, p, Vector2(11, 10), INK)
		Art.diamond(self, p, Vector2(8, 7), MINT if i < n else GOLD if i == n else Art.BRASS)


func _draw() -> void:
	paint_board()
	if won and not still and aftermath < 0.48:
		var t := aftermath / 0.48
		for j in 22:
			var p := Vector2(52 if j % 2 else 668, 176)
			p += Vector2((40 + j * 7) * (1 if j % 2 else -1), -350 - j % 5 * 65 + 470 * t) * t
			Art.diamond(self, p, Vector2(5, 9) * (1.0 - t), GOLD if j % 3 else MINT)
