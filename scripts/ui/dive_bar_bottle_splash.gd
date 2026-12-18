extends RefCounted

const DRINKS := [
	{"glass": Color("#e683a7"), "liquid": Color("#d84f75"), "foam": Color("#ffc2cd"), "fizz": 0.53},
	{"glass": Color("#6fd1c6"), "liquid": Color("#efa746"), "foam": Color("#ffdc98"), "fizz": 0.85},
	{"glass": Color("#f5ba74"), "liquid": Color("#b35e31"), "foam": Color("#ffc58c"), "fizz": 0.36},
	{"glass": Color("#baa1e4"), "liquid": Color("#9371e6"), "foam": Color("#e6caff"), "fizz": 0.68},
	{"glass": Color("#9acf91"), "liquid": Color("#a7d257"), "foam": Color("#e6f1af"), "fizz": 0.94},
]
enum Shape { DROP, FOAM, SHEET, SLIVER, CHIP }
enum Burst { FAN, JET, FOAM_CAP, RICOCHET, FORK }
# Count, spread, lift and timing change together to give each break a different silhouette.
const RECIPES := [
	{"sheets": 2, "drops": 4, "shards": 4, "foam": 1, "spread": 75.0, "height": 43.0, "life": 0.34},
	{"sheets": 1, "drops": 5, "shards": 3, "foam": 1, "spread": 37.0, "height": 73.0, "life": 0.40},
	{"sheets": 1, "drops": 2, "shards": 3, "foam": 5, "spread": 66.0, "height": 31.0, "life": 0.44},
	{"sheets": 0, "drops": 3, "shards": 7, "foam": 1, "spread": 93.0, "height": 53.0, "life": 0.42},
	{"sheets": 2, "drops": 4, "shards": 4, "foam": 2, "spread": 62.0, "height": 53.0, "life": 0.37},
]
const MAX_PIECES := 15


class Piece:
	var shape: Shape
	var color: Color
	var origin: Vector2
	var travel: Vector2
	var depth: float
	var starts: float
	var life: float
	var size: Vector2
	var angle: float
	var spin: float


var age := 0.0
var duration := 0.0
var family: Burst
var _origin: Vector2
var _bounds: Vector2
var _pieces: Array[Piece] = []


func _init(point: Vector2, bottle_sprite: int, fall_energy: float, push: float, visual_seed: int,
		shelf_span: Vector2) -> void:
	_origin = point
	_bounds = shelf_span - Vector2.ONE * point.x
	var rng := RandomNumberGenerator.new()
	rng.seed = visual_seed
	family = rng.randi_range(0, RECIPES.size() - 1) as Burst
	var recipe: Dictionary = RECIPES[family]
	var drink: Dictionary = DRINKS[posmod(bottle_sprite, DRINKS.size())]
	var pace := sqrt(fall_energy)
	var spread := float(recipe.spread) * rng.randf_range(0.75, 1.29) * pace
	var lift := float(recipe.height) * rng.randf_range(0.79, 1.22) * fall_energy
	var life := float(recipe.life) * rng.randf_range(0.82, 1.24) * pace
	var skew := push * 0.46 + rng.randf_range(-0.37, 0.37)
	for i in range(int(recipe.sheets)):
		var direction := _direction(rng, i)
		var flow := 0.54 + 0.46 * absf(direction)
		var sheet := _piece(rng, Shape.SHEET, drink.liquid, Vector2(spread * (direction + skew), lift * flow), life)
		sheet.origin.x = direction * 5.0
		sheet.starts = rng.randf_range(0.0, 0.04)
		sheet.size = Vector2(rng.randf_range(9.0, 15.5), rng.randf_range(3.5, 6.5))
		sheet.angle = sheet.travel.x * 0.016
		sheet.spin = direction * 1.1
		_add(sheet)
	for i in range(int(recipe.drops) + int(recipe.foam)):
		var foam := i >= int(recipe.drops)
		var direction := _direction(rng, i)
		var drop := _piece(rng, Shape.FOAM if foam else Shape.DROP, drink.foam if foam else drink.liquid,
			Vector2(spread * (direction + skew), lift * rng.randf_range(0.65, 1.19)), life)
		drop.starts = rng.randf_range(0.03, lerpf(0.075, 0.14, drink.fizz)) if foam else rng.randf_range(0.0, 0.07)
		drop.origin.x = direction * rng.randf_range(0.0, 7.0)
		var width := rng.randf_range(2.0, 5.1) if foam else rng.randf_range(1.8, 3.9)
		drop.size = Vector2(width, width * rng.randf_range(0.89, 1.2) if foam else width * rng.randf_range(1.25, 2.35))
		drop.angle = direction * 0.75
		_add(drop)
	for i in range(int(recipe.shards)):
		var direction := _direction(rng, i)
		var shard := _piece(rng, Shape.SLIVER if i % 3 != 1 else Shape.CHIP, drink.glass,
			Vector2(spread * (direction + skew) * 1.05, lift * rng.randf_range(0.75, 1.34) + 9.0), life * 1.16)
		shard.angle = rng.randf_range(-PI, PI)
		shard.spin = rng.randf_range(-10.0, 10.0)
		shard.size = Vector2(rng.randf_range(3.4, 7.3), rng.randf_range(2.1, 4.8))
		_add(shard)
		if family == Burst.RICOCHET and i < 3:
			var bounce := _piece(rng, shard.shape, shard.color,
				Vector2(shard.travel.x * rng.randf_range(-0.42, 0.54), shard.travel.y * rng.randf_range(0.48, 0.73)), shard.life * 0.66)
			bounce.starts = shard.starts + shard.life + rng.randf_range(0.015, 0.07)
			bounce.origin.x = shard.origin.x + shard.travel.x
			bounce.angle = shard.angle + shard.spin * shard.life
			bounce.spin = -shard.spin
			bounce.size = shard.size * 0.83
			_add(bounce)


func _direction(rng: RandomNumberGenerator, branch: int) -> float:
	if family == Burst.FORK:
		return rng.randf_range(0.48, 1.0) * (1.0 if branch % 2 == 0 else -1.0)
	return rng.randf_range(-1.0, 1.0)


func _piece(rng: RandomNumberGenerator, shape: Shape, tint: Color, travel: Vector2, life: float) -> Piece:
	var piece := Piece.new()
	piece.shape = shape
	piece.color = tint.lerp(Color.WHITE, rng.randf_range(0.01, 0.28))
	piece.origin = Vector2.ZERO
	piece.travel = travel
	piece.life = life * rng.randf_range(0.77, 1.19)
	piece.starts = rng.randf_range(0.0, 0.047)
	piece.depth = rng.randf_range(12.0, 24.0)
	return piece


func _add(piece: Piece) -> void:
	piece.origin.x = clampf(piece.origin.x, _bounds.x, _bounds.y)
	piece.travel.x = clampf(piece.travel.x, _bounds.x - piece.origin.x, _bounds.y - piece.origin.x)
	_pieces.append(piece)
	duration = maxf(duration, piece.starts + piece.life)


func write_instances(batch: MultiMesh, next: int, motion: float) -> int:
	for piece in _pieces:
		var elapsed := age - piece.starts
		var progress := elapsed / piece.life
		if progress <= 0.0 or progress >= 1.0:
			continue
		var rise := 4.0 * progress * (1.0 - progress)
		var offset := Vector2(piece.origin.x + piece.travel.x * progress, -piece.travel.y * rise) * motion
		offset.y += piece.depth
		if offset.y > maxf(piece.size.x, piece.size.y):
			continue
		var fade := 1.0 - smoothstep(0.58, 1.0, progress)
		var stretch := 1.0 + 0.16 * rise
		var scale := piece.size * motion * Vector2(stretch, 0.74 + 0.26 * fade)
		var spin := piece.angle + elapsed * piece.spin
		batch.set_instance_transform_2d(next, Transform2D(spin, scale, 0.0, _origin + offset))
		batch.set_instance_color(next, Color(piece.color, fade))
		batch.set_instance_custom_data(next, Color(float(piece.shape) / 8.0, 0.0, 0.0, 0.0))
		next += 1
	return next
