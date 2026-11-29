extends RefCounted

# Coordinates describe the front elevation. Depth runs from the front glass
# at zero to the back wall at one, looking down and in from the player's right.
const DESIGN := Vector2(450,440)
const VANISHING_POINT := Vector2(562,-252)
const REAR_SCALE := 0.85
const FLOOR_Y := 303.0
const RAIL_Y := 158.0
const GLASS_LEFT := 25.0
const GLASS_RIGHT := 405.0
const SHELF_DEPTH := 0.21
const ROOF_LEFT := Vector2(12,48)
const ROOF_RIGHT := Vector2(418,48)
const SHELF_LEFT := Vector2(4,365)
const SHELF_RIGHT := Vector2(412,365)

static func project(point: Vector2, depth: float) -> Vector2:
	return point.lerp(VANISHING_POINT, depth * (1.0 - REAR_SCALE))

static func depth_scale(depth: float) -> float:
	return lerpf(1.0, REAR_SCALE, depth)

static func panel(a: Vector2, b: Vector2, near: float, far: float) -> PackedVector2Array:
	return PackedVector2Array([project(a,near),project(b,near),project(b,far),project(a,far)])

static func shelf_back(front: Vector2) -> Vector2:
	return project(Vector2(front.x,326),SHELF_DEPTH)
