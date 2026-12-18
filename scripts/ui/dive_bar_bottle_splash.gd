extends RefCounted

# Match the five glass colors in the bottle atlas, then give each its own drink.
const DRINKS := [
	{"glass": Color("#e683a7"), "liquid": Color("#d84f75"), "foam": Color("#ffc2cd"), "fizz": 0.53},
	{"glass": Color("#6fd1c6"), "liquid": Color("#efa746"), "foam": Color("#ffdc98"), "fizz": 0.85},
	{"glass": Color("#f5ba74"), "liquid": Color("#b35e31"), "foam": Color("#ffc58c"), "fizz": 0.36},
	{"glass": Color("#baa1e4"), "liquid": Color("#9371e6"), "foam": Color("#e6caff"), "fizz": 0.68},
	{"glass": Color("#9acf91"), "liquid": Color("#a7d257"), "foam": Color("#e6f1af"), "fizz": 0.94},
]
const SHARD_DEPTH := 24.0
const LIQUID_DEPTH := 19.0


class Piece:
	var travel: Vector2
	var offset: float
	var starts: float
	var duration: float
	var size: float
	var angle: float
	var spin: float

	func _init(path: Vector2, initial_x: float, delay: float, life: float, width: float,
			rotation: float, angular_velocity: float) -> void:
		travel = path
		offset = initial_x
		starts = delay
		duration = life
		size = width
		angle = rotation
		spin = angular_velocity

	func position_at(progress: float, depth: float, motion: float) -> Vector2:
		return Vector2((offset + travel.x * progress) * motion,
			depth - 4.0 * progress * (1.0 - progress) * travel.y * motion)


var age := 0.0
var duration := 0.0
var _origin: Vector2
var _glass: Color
var _liquid: Color
var _foam: Color
var _droplets: Array[Piece] = []
var _shards: Array[Piece] = []
var _foam_count: int


func _init(point: Vector2, bottle_sprite: int, fall_energy: float, push: float, visual_seed: int,
		shelf_span: Vector2) -> void:
	_origin = point
	var drink: Dictionary = DRINKS[bottle_sprite % DRINKS.size()]
	_glass = drink.glass
	_liquid = drink.liquid
	_foam = drink.foam
	_foam_count = roundi(5.0 * float(drink.fizz))
	var rng := RandomNumberGenerator.new()
	rng.seed = visual_seed
	var pace := sqrt(fall_energy)
	var travel_bounds := shelf_span - Vector2.ONE * point.x
	for i in range(7 + _foam_count):
		var foam := i < _foam_count
		var spread := rng.randf_range(-57.0, 57.0) + push * 21.0
		var path := Vector2(clampf(spread * pace, travel_bounds.x, travel_bounds.y),
			rng.randf_range(35.0, 56.0) * fall_energy)
		var delay := rng.randf_range(0.035, 0.10) if foam else rng.randf_range(0.0, 0.032)
		var time := rng.randf_range(0.25, 0.41) * pace
		var radius := rng.randf_range(1.25, 2.45) if foam else rng.randf_range(2.0, 3.5)
		_droplets.append(Piece.new(path, 0.0, delay, time, radius, 0.0, 0.0))
		duration = maxf(duration, time + delay)
	for i in range(8):
		var travel_x := (rng.randf_range(-70.0, 70.0) + push * 27.0) * pace
		var height := rng.randf_range(41.0, 69.0) * fall_energy
		var delay := rng.randf_range(0.0, 0.055)
		var time := rng.randf_range(0.36, 0.52) * pace
		var width := rng.randf_range(0.66, 1.39)
		var rotation := rng.randf_range(0.0, TAU)
		var spin := rng.randf_range(-6.5, 6.5)
		var end_x := clampf(travel_x, travel_bounds.x, travel_bounds.y)
		_shards.append(Piece.new(Vector2(end_x, height), 0.0, delay, time, width, rotation, spin))
		duration = maxf(duration, delay + time)
		# A few pieces can glance off the inside of the bar and briefly reappear.
		if i < 2:
			var bounce_height := height * rng.randf_range(0.43, 0.57)
			var bounce_x := clampf(end_x * 1.47, travel_bounds.x, travel_bounds.y)
			var bounce_time := time * 0.68
			var bounce_at := delay + time + rng.randf_range(0.0, 0.035)
			_shards.append(Piece.new(Vector2(bounce_x - end_x, bounce_height), end_x, bounce_at,
				bounce_time, width * 0.86, rotation + time * spin, -spin * 0.7))
			duration = maxf(duration, bounce_at + bounce_time)


func draw(canvas: CanvasItem, motion: float) -> void:
	for i in range(_droplets.size()):
		var piece := _droplets[i]
		var progress := (age - piece.starts) / piece.duration
		if progress < 0.0 or progress >= 1.0:
			continue
		var tip := _origin + piece.position_at(progress, LIQUID_DEPTH, motion)
		var tail := _origin + piece.position_at(maxf(0.0, progress - 0.11), LIQUID_DEPTH, motion)
		var alpha := 1.0 - smoothstep(0.57, 1.0, progress)
		var color := _foam if i < _foam_count else _liquid
		canvas.draw_line(tail, tip, Color(color, alpha * 0.83), piece.size * motion, true)
		canvas.draw_circle(tip, piece.size * motion, Color(color.lightened(0.25), alpha), true, -1.0, true)
	for piece in _shards:
		var progress := (age - piece.starts) / piece.duration
		if progress < 0.0 or progress >= 1.0:
			continue
		var tip := _origin + piece.position_at(progress, SHARD_DEPTH, motion)
		var angle := piece.angle + (age - piece.starts) * piece.spin
		var size := piece.size * motion
		var a := tip + Vector2(-3.2, 1.0).rotated(angle) * size
		var b := tip + Vector2(6.0, -2.6).rotated(angle) * size
		var c := tip + Vector2(0.2, 4.9).rotated(angle) * size
		var alpha := 1.0 - smoothstep(0.63, 1.0, progress)
		canvas.draw_colored_polygon(PackedVector2Array([a, b, c]), Color(_glass.darkened(0.19), alpha))
		canvas.draw_line(a, b, Color(_glass.lightened(0.49), alpha), maxf(1.0, size), true)
