extends RefCounted

const JADE := Color("#82cbb8")
const SILVER := Color("#b0bac2")
const INK := Color("#18232c")


static func tint(actionable: bool, emphasized: bool, high_contrast: bool) -> Color:
	var color := JADE if actionable else SILVER
	if high_contrast:
		return Color("#b1ffe3") if actionable else Color.WHITE
	return color.lerp(Color.WHITE, 0.2) if emphasized else color


# Room labels and their expanded cards share the same paper and keyline.
static func draw_plate(canvas: CanvasItem, rect: Rect2, accent: Color, emphasis: float, opacity: float = 1.0) -> void:
	canvas.draw_rect(rect, Color(INK, opacity))
	canvas.draw_rect(rect.grow(-0.5), Color(accent, lerpf(0.42, 0.90, emphasis) * opacity), false, 1.0)


static func draw(canvas: CanvasItem, rect: Rect2, actionable: bool, emphasized: bool, high_contrast: bool, opacity: float = 1.0, readiness: float = -1.0) -> void:
	var center := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) * (0.34 if emphasized or high_contrast else 0.30)
	if radius <= 0.0:
		return
	var fill := float(actionable) if readiness < 0.0 else readiness
	var color := tint(false, emphasized, high_contrast).lerp(tint(true, emphasized, high_contrast), fill)
	canvas.draw_circle(center, radius + 1.0, Color(INK, opacity), true, -1.0, true)
	canvas.draw_circle(center, radius, Color(color, opacity), true, -1.0, true)
	var opening := (radius - maxf(1.1, radius * (0.43 if high_contrast else 0.34))) * (1.0 - fill)
	if opening > 0.0:
		canvas.draw_circle(center, opening, Color(INK, opacity), true, -1.0, true)


# Keep each marker on its owner and clear of nearby artwork.
static func place(bounds: Rect2, obstacles: Array[Rect2], occupied: Array[Rect2], extent: float) -> Rect2:
	var inset := minf(2.0, minf(bounds.size.x, bounds.size.y) * 0.1)
	var area := bounds.grow(-inset)
	var side := minf(extent, minf(area.size.x, area.size.y))
	if side <= 0.0:
		return Rect2()
	var size := Vector2(side, side)
	var first := (area.end - size).floor()
	var last := area.position.ceil()
	var best := Rect2(first, size)
	var best_score := INF
	for point: Vector2 in [first, Vector2(last.x, first.y), Vector2(first.x, last.y), last,
			Vector2(roundf(area.get_center().x - side * 0.5), first.y),
			Vector2(roundf(area.get_center().x - side * 0.5), last.y)]:
		var candidate := Rect2(point, size)
		var score := 0.0
		for rect in occupied:
			score += candidate.intersection(rect.grow(1)).get_area() * 100.0
		for rect in obstacles:
			score += candidate.intersection(rect).get_area()
		if is_zero_approx(score):
			return candidate
		if score < best_score:
			best_score = score
			best = candidate
	return best
