extends RefCounted
## Brush each prop independently. Derive motion from the room clock
## so a second counter pass never advances the same object twice.

var kind: String
var pivot: Vector2
var angle := 0.0
var turn := 0.0
var inside := false
var impulse := 0.0
var touched := -10.0
var phase: float


func _init(response: String, bounds: Rect2) -> void:
	kind = response
	phase = bounds.position.x * 0.014
	pivot = Vector2(bounds.size.x * 0.5, bounds.size.y if kind == "rock" else 0.0)


func sample(seconds: float, bounds: Rect2, pointer: Vector2, previous: Vector2) -> void:
	if seconds <= 0.0:
		angle = 0.0
		turn = 0.0
		impulse = 0.0
		touched = -10.0
		inside = false
		return
	var target := bounds
	if kind == "spin":
		target = Rect2(bounds.get_center().x - 38, bounds.position.y + 2, 76, 34)
	elif kind == "swing" and bounds.size.y > 120:
		# A cone of light isn't solid. Brush the cord or shade only.
		target = Rect2(bounds.get_center().x - bounds.size.x * 0.25, bounds.position.y,
				bounds.size.x * 0.5, bounds.size.y * 0.55)
	var over := target.has_point(pointer)
	var dx := pointer.x - previous.x
	# A quick swipe can pass over an entire bottle between two draws.
	var swept := false
	var has_previous := previous != Vector2(-1000, -1000)
	if not over and not inside and absf(dx) > target.size.x and has_previous:
		var fraction := (target.get_center().x - previous.x) / dx
		swept = fraction > 0.0 and fraction < 1.0 and target.has_point(previous.lerp(pointer, fraction))
	if (over or swept) and not inside and has_previous:
		touched = seconds
		var direction := -1.0 if dx < 0.0 else 1.0
		impulse = direction * clampf(pointer.distance_to(previous) / 28.0, 0.35, 1.0)
	inside = over
	var age := maxf(0.0, seconds - touched)
	match kind:
		"swing":
			angle = sin(seconds * 1.1 + phase) * 0.008 - impulse * 0.105 * sin(age*6) * exp(-age*1.65)
		"rock":
			angle = impulse * 0.32 * sin(age*11) * exp(-age*3.0) if age < 2.5 else 0.0
		"spin":
			var rotations := signf(impulse) * ceilf(absf(impulse)*2.0)
			turn = rotations * TAU * (1.0 - pow(1.0-age/2.0, 3)) if age < 2.0 else 0.0
