extends RefCounted

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const JADE := Marquee.MINT
const SILVER := Color("#b0bac2")
const INK := Marquee.NIGHT
const INFO_PADDING := 6.0
const INFO_TYPE_GAP := 8.0
const INFO_STATUS_SIZE := 12.0
const INFO_STATUS_GAP := 5.0


static func tint(actionable: bool, emphasized: bool, high_contrast: bool) -> Color:
	var color := JADE if actionable else SILVER
	if high_contrast:
		return Color("#b1ffe3") if actionable else Color.WHITE
	return color.lerp(Color.WHITE, 0.2) if emphasized else color


static func draw_plate(canvas, rect: Rect2, accent: Color, emphasis: float, opacity: float = 1.0) -> void:
	var light := lerpf(0.55, 0.95, emphasis) * opacity
	canvas.draw_rect(rect.grow(1.0), Color(accent, light * 0.13))
	canvas.draw_rect(rect, Color(INK, opacity))
	canvas.draw_rect(Rect2(rect.position, Vector2(1.5, rect.size.y)), Color(accent, light))
	canvas.draw_rect(Rect2(Vector2(rect.position.x, rect.end.y - 0.6), Vector2(rect.size.x, 0.6)), Color(accent, light * 0.65))


static func draw_info_header(canvas, rect: Rect2, title: String, type_name: String,
		type_width: float, actionable: bool, opacity: float = 1.0, fit_text := Callable()) -> Color:
	var accent := tint(actionable, true, VisualStyle.high_contrast_enabled)
	if actionable and not VisualStyle.high_contrast_enabled:
		if type_name == "Travel": accent = Marquee.ROSE
		elif type_name in ["Game", "Practice"]: accent = Marquee.GOLD
	var font: Font = canvas.get_theme_default_font()
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(Color.BLACK, 0.55 * opacity))
	draw_plate(canvas, rect, accent, 1.0, opacity)
	var band := Rect2(rect.position + Vector2(1.5, 0), Vector2(rect.size.x - 1.5, 19))
	canvas.draw_rect(band, Color(Marquee.FACE, opacity))
	canvas.draw_line(band.position, Vector2(band.end.x, band.position.y), Color(accent, opacity), 0.9)
	var status := Rect2(Vector2(rect.end.x - INFO_PADDING - type_width - INFO_TYPE_GAP - INFO_STATUS_SIZE, rect.position.y + 3.0),
		Vector2.ONE * INFO_STATUS_SIZE)
	var title_width := maxf(20.0, status.position.x - rect.position.x - INFO_PADDING - INFO_STATUS_GAP)
	var heading := type_name if title.is_empty() else title
	if fit_text.is_valid():
		heading = str(fit_text.call(heading, font, 11, title_width))
		type_name = str(fit_text.call(type_name, font, 8, type_width))
	canvas.draw_string(font, rect.position + Vector2(INFO_PADDING, 13.0), heading, HORIZONTAL_ALIGNMENT_LEFT, title_width, 11, Color(Color.WHITE, opacity))
	draw(canvas, status, actionable, true, VisualStyle.high_contrast_enabled, opacity)
	canvas.draw_string(font, Vector2(rect.end.x - INFO_PADDING - type_width, rect.position.y + 13.0), type_name,
		HORIZONTAL_ALIGNMENT_RIGHT, type_width, 8, Color(accent, opacity))
	return accent


static func draw_info_action(canvas, rect: Rect2, label: String, accent: Color,
		hovered: bool, selected: bool, is_inline: bool = false, opacity: float = 1.0) -> void:
	var hot := hovered or selected
	var fill := accent if hot else Marquee.FACE.lerp(accent, 0.075)
	var ink := INK if hot else accent
	canvas.draw_rect(rect, Color(fill, opacity))
	canvas.draw_rect(rect.grow(-0.5), Color(accent, opacity * (1.0 if hot else 0.62)), false, 1.0)
	var font_size := 11 if is_inline else 10
	var font: Font = canvas.get_theme_default_font()
	var baseline := roundf(rect.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	canvas.draw_string(font, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x, font_size, Color(ink, opacity))


static func draw(canvas, rect: Rect2, actionable: bool, emphasized: bool, high_contrast: bool, opacity: float = 1.0, readiness: float = -1.0) -> void:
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
