@abstract
extends Control
## Play directly on the surface. The same moves remain available from the keyboard.
## No elapsed time or input from the parent scene changes a resolved score.
signal changed
signal finished(won: bool)
signal sounded(clip: AudioStream)

const Sound := preload("res://scripts/ui/rourke/rush_audio.gd")

var paused := false
var difficulty := 0
var assist := ""
var duration := 0.0
var remaining := 0.0
var expired := false
var _live := false
var _accepting := false
var _pressed_target := -1
var _key_target := -1
var _accept_down := false


@abstract func configure_seed(value: int) -> void
@abstract func start(reduced: bool) -> void
@abstract func prompt() -> String
@abstract func choices() -> Array[String]
@abstract func play(index: int) -> void
@abstract func advance(delta: float) -> void


func _add_backdrop_layer(paint: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.show_behind_parent = true
	layer.draw.connect(paint)
	add_child(layer)
	return layer


# Only spend time when a move is possible. A shuffle or a die in flight
# must never use up the player's next move.
func arm(seconds: float) -> void:
	duration = maxf(0.0, seconds)
	remaining = duration
	expired = false
	_live = true
	if not changed.is_connected(_check_moves):
		changed.connect(_check_moves)
		finished.connect(_settled)
	_check_moves()


func _check_moves() -> void:
	_accepting = not choices().is_empty()


func _settled(_won: bool) -> void:
	_live = false


func tick(delta: float) -> void:
	if paused or expired:
		return
	if _live and duration > 0 and _accepting:
		remaining = maxf(0.0, remaining - delta)
		if remaining <= 0:
			expired = true
			paused = true
			finished.emit(false)
			return
	advance(delta)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		tick(delta)


func instruction() -> String:
	return ""


func guide() -> String:
	var moves := choices()
	if _key_target >= 0 and _key_target < moves.size():
		return "‹   %s   ›     ·     Space" % moves[_key_target].replace("\n", "  ")
	return instruction()


func _input(event: InputEvent) -> void:
	if not _live or not is_visible_in_tree() or not has_focus() or paused or event.is_echo():
		return
	var moves := choices()
	if moves.is_empty():
		return
	if event is InputEventMouseButton and _key_target >= 0:
		_key_target = -1
		changed.emit()
		return
	if event is InputEventKey and event.keycode >= KEY_1 and event.keycode < KEY_1 + moves.size():
		_key_target = event.keycode - KEY_1
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		_key_target = moves.size() - 1 if _key_target < 0 else posmod(_key_target - 1, moves.size())
		changed.emit()
		get_viewport().set_input_as_handled()
		return
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		_key_target = posmod(_key_target + 1, moves.size())
		changed.emit()
		get_viewport().set_input_as_handled()
		return
	elif event.is_action("ui_accept"):
		_key_target = clampi(_key_target, 0, moves.size() - 1)
	else:
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed():
		_accept_down = true
		play(_key_target)
	elif _accept_down:
		_accept_down = false
		release_key()


func release_key() -> void:
	pass


func target_at(_point: Vector2) -> int:
	return -1


func _gui_input(event: InputEvent) -> void:
	if paused:
		return
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if target_at(event.position) >= 0 else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var index := target_at(event.position)
		if event.pressed:
			_pressed_target = index
		else:
			var clicked := index >= 0 and index == _pressed_target
			_pressed_target = -1
			if clicked:
				play(index)
