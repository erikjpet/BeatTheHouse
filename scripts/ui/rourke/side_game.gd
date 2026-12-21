@abstract
extends Control
## The same move can come from the illustrated object or the matching ticket tab.
## No elapsed time or input from the parent scene changes a resolved score.
signal changed
signal finished(won: bool)

var paused := false
var difficulty := 0
var assist := ""
var duration := 0.0
var remaining := 0.0
var expired := false
var _live := false
var _accepting := false
var _pressed_target := -1


@abstract func configure_seed(value: int) -> void
@abstract func start(reduced: bool) -> void
@abstract func prompt() -> String
@abstract func choices() -> Array[String]
@abstract func play(index: int) -> void
@abstract func advance(delta: float) -> void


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
