extends RefCounted
## Samples one mouse stroke in the close-up's design coordinates.
## The press fixes the shot line. Only a forward crossing makes contact.

const MIN_BACK := 5.0
const MAX_BACK := 60.0
const CONTACT := 1.0

var active := false
var origin := Vector2.ZERO
var axis := Vector2.RIGHT
var pullback := 0.0
var peak := 0.0
var pace := 0.0
var aim_error := 0.0
var _started := 0.0
var _previous_time := 0.0
var _previous_depth := 0.0
var _at_peak := 0.0
var _forward := false
var _forward_speed := 0.0
var _turn_quality := 1.0


func begin(at: Vector2, screen_direction: Vector2, seconds: float) -> void:
	origin = at
	axis = screen_direction.normalized()
	active = true
	_started = seconds
	_previous_time = seconds
	_previous_depth = 0.0
	_at_peak = seconds
	pullback = 0.0
	peak = 0.0
	pace = 0.0
	aim_error = 0.0
	_forward = false
	_forward_speed = 0.0


func sample(at: Vector2, seconds: float) -> bool:
	if not active:
		return false
	var travel := at - origin
	var depth := -travel.dot(axis)
	var time_step := maxf(seconds - _previous_time, 0.001)
	var forward_distance := _previous_depth - depth
	if depth > peak:
		peak = depth
		_at_peak = seconds
		_forward = false
		_forward_speed = 0.0
	if forward_distance > 0.0 and peak >= MIN_BACK and peak - depth >= 0.8:
		if not _forward:
			_forward = true
			# A controlled backswing or a brief pause at the top steadies the tip.
			var back_time := _at_peak - _started
			var turn_travel := minf(0.04, forward_distance / 180.0)
			var turnaround := maxf(_previous_time - _at_peak, seconds - _at_peak - turn_travel)
			_turn_quality = clampf((back_time + 2.0 * turnaround) / 0.16, 0.0, 1.0)
		var speed := minf(forward_distance / time_step, 1400.0)
		var weight := 1.0 - exp(-time_step / 0.035)
		_forward_speed = lerpf(_forward_speed, speed, weight) if _forward_speed > 0.0 else speed
	elif seconds - _previous_time > 0.06:
		_forward_speed = 0.0
	pullback = clampf(depth, 0.0, MAX_BACK)
	_previous_depth = depth
	_previous_time = seconds
	if not _forward or depth > CONTACT or forward_distance <= 0.0:
		return false
	var lateral := axis.cross(travel)
	aim_error = clampf(lateral / maxf(peak, 12.0), -0.6, 0.6) * lerpf(0.13, 0.055, _turn_quality)
	pace = clampf((27.0 + _forward_speed * 1.65) * lerpf(0.82, 1.0, _turn_quality), 26.0, 500.0)
	active = false
	return true


func steady_turn() -> bool:
	return _turn_quality >= 0.70


func cancel() -> void:
	active = false
	pullback = 0.0
