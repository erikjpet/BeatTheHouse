extends RefCounted

# Both tables animate an already decided face. The three opposite pairs sum to seven.
const CUBE := [
	[Vector3.BACK, Vector3.RIGHT, Vector3.DOWN],
	[Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN],
	[Vector3.RIGHT, Vector3.DOWN, Vector3.BACK],
	[Vector3.LEFT, Vector3.DOWN, Vector3.BACK],
	[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK],
]
const DIE_CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
# Project the pip discs in the same plane as the face. A side seen edge
# on should have thin, recessed marks, never full circles over the top.
const DISC := [
	Vector2(1, 0), Vector2(0.866, 0.5), Vector2(0.5, 0.866), Vector2(0, 1),
	Vector2(-0.5, 0.866), Vector2(-0.866, 0.5), Vector2(-1, 0), Vector2(-0.866, -0.5),
	Vector2(-0.5, -0.866), Vector2(0, -1), Vector2(0.5, -0.866), Vector2(0.866, -0.5),
]
const PIPS := [
	[Vector2(0, 0)],
	[Vector2(-1, -1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
]


static func draw(surface, ground: Vector2, face: int, size: float, rotation: Vector3, lift: float, armed: bool) -> void:
	var center := draw_shadow(surface, ground, size, lift)
	draw_body(surface, center, face, size, rotation, armed)


# The shadow changes with height even when the die keeps the same pose.
static func draw_shadow(surface, ground: Vector2, size: float, lift: float) -> Vector2:
	var shadow := Color(0.009, 0.026, 0.020, lerpf(0.45, 0.11, clampf(lift / 46.0, 0.0, 1.0)))
	surface.draw_circle(ground + Vector2(2 + lift * 0.21, 3), size * 1.18 + lift * 0.10, shadow, true, -1.0, true)
	return ground - Vector2(0, lift + size * 0.52)


static func draw_body(surface, center: Vector2, face: int, size: float, rotation: Vector3, armed: bool) -> void:
	face = clampi(face, 1, 6)
	var basis := Basis.from_euler(rotation)
	var across: Array[int] = []
	for value in range(1, 7):
		if value != face and value != 7 - face:
			across.append(value)
	var disc := PackedVector2Array(DISC)
	var faces := [face, 7 - face, across[0], 7 - across[0], across[1], 7 - across[1]]
	for index in CUBE.size():
		var axes: Array = CUBE[index]
		var normal: Vector3 = basis * axes[0]
		var facing := normal.dot(Vector3(0, 0.55, 0.84))
		if facing < 0.01:
			continue
		var axis_u: Vector3 = basis * axes[1]
		var axis_v: Vector3 = basis * axes[2]
		var vertices := PackedVector2Array()
		for corner: Vector2 in DIE_CORNERS:
			vertices.append(center + _project_cube(normal + axis_u * corner.x + axis_v * corner.y) * size)
		var light := clampf(normal.dot(Vector3(-0.31, -0.18, 0.93)), -0.38, 0.99)
		var base := Color("#e16d62") if armed else Color("#f4e4c7")
		var color := base.darkened(0.13 - light * 0.11) if light < 0.75 else base.lightened(0.14)
		color = color.darkened(0.28 * (1.0 - facing))
		surface.draw_colored_polygon(vertices, color)
		surface.draw_line(vertices[0], vertices[1], color.lightened(0.20), 0.7, true)
		if facing < 0.09:
			continue
		var radius := maxf(0.75, size * 0.166)
		var ink := Color("#302027").lerp(color, (1.0 - facing) * 0.60)
		var stamp := Transform2D(_project_cube(axis_u) * radius, _project_cube(axis_v) * radius, Vector2.ZERO)
		for pip: Vector2 in PIPS[int(faces[index]) - 1]:
			var inset := normal + axis_u * pip.x * 0.54 + axis_v * pip.y * 0.54
			stamp.origin = center + _project_cube(inset) * size
			surface.draw_colored_polygon(stamp * disc, ink)


static func _project_cube(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y * 0.84 - point.z * 0.55)
