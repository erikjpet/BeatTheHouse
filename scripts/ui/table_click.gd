extends RefCounted

# Primary touch is already mapped to mouse in project.godot. Match a single
# down/up pair to the same target even if the UI redraws during the gesture.
const SLOP := 12.0
var pressed_target := ""
var origin := Vector2.ZERO


func reset() -> void:
	pressed_target = ""


func completed(event: InputEventMouse, target := "") -> bool:
	if event is InputEventMouseMotion:
		if event.global_position.distance_to(origin)>SLOP: reset()
		return false
	var button := event as InputEventMouseButton
	if button == null or button.button_index!=MOUSE_BUTTON_LEFT: return false
	if button.canceled:
		reset()
	elif button.pressed:
		pressed_target = target
		origin = button.global_position
	else:
		var matched := not target.is_empty() and target==pressed_target and button.global_position.distance_to(origin)<=SLOP
		reset()
		return matched
	return false
