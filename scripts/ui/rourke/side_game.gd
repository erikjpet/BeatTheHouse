@abstract
extends Control
## The same move can come from the illustrated object or the matching ticket tab.
## No elapsed time or input from the parent scene changes a resolved score.
signal changed
signal finished(won: bool)

var paused := false
var _pressed_target := -1


@abstract func configure_seed(value: int) -> void
@abstract func start(high: bool, reduced: bool) -> void
@abstract func prompt() -> String
@abstract func hint() -> String
@abstract func choices() -> Array[String]
@abstract func play(index: int) -> void
@abstract func advance(delta: float) -> void


func _process(delta: float) -> void:
	if not paused and is_visible_in_tree():
		advance(delta)


# Flag only dangers already visible on the board.
func is_hazard(_index: int) -> bool:
	return false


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
