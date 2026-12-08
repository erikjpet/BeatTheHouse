extends RefCounted

const STOCK := preload("res://data/scratch_openings/after_hours_art.tres")
const SEAM := Color("#8c6446")
const KRAFT := Color("#d1a572")
const FLAP := Color("#eed2a0")
const LINER := Color("#794c3c")


static func packed(frame: Rect2) -> Rect2:
	return Rect2(frame.position + frame.size * Vector2(0.12, 0.21), frame.size * Vector2(0.76, 0.55))


# Draw the collectible between the lining and the opaque front pocket. Even
# halfway through the pull, only the part above the mouth can be seen.
static func draw(c: CanvasItem, rect: Rect2, series: String, lift: float, opacity: float, contents := Callable()) -> void:
	var left := rect.position
	var right := Vector2(rect.end.x, left.y)
	var lower_left := Vector2(left.x, rect.end.y)
	var bottom := rect.end
	var unit := rect.size.y
	var line := maxf(0.65, unit * 0.012)
	var center := rect.get_center()
	var tip := Vector2(center.x, left.y + unit * 0.60 * cos(PI * lift))
	var shadow := Color(0.09, 0.06, 0.045, opacity * 0.45)
	if opacity > 0.0:
		c.draw_rect(Rect2(left + Vector2(0.015, 0.035) * unit, rect.size), shadow)
		c.draw_rect(rect, Color(LINER, opacity))
		if tip.y < left.y - 0.1:
			c.draw_colored_polygon(PackedVector2Array([left, tip, right]), Color(KRAFT, opacity))
			c.draw_polyline(PackedVector2Array([left, tip, right]), Color(FLAP, opacity), line, true)
	if contents.is_valid(): contents.call()
	if opacity <= 0.0: return
	var notch := Vector2(center.x, left.y + unit * 0.17)
	c.draw_colored_polygon(PackedVector2Array([left, notch, right, bottom, lower_left]), Color(KRAFT, opacity))
	var fold := center + Vector2(0, unit * 0.035)
	c.draw_colored_polygon(PackedVector2Array([lower_left, fold, bottom]), Color("#dfb986", opacity))
	c.draw_polyline(PackedVector2Array([lower_left, fold, bottom]), Color(SEAM, opacity * 0.65), line, true)
	c.draw_polyline(PackedVector2Array([left, notch, right]), Color(FLAP, opacity), line, true)
	var imprint: Texture2D = STOCK.collections.get(series, STOCK.collections.roadside)
	var imprint_size := rect.size.x * Vector2(0.37, 0.37 * 64.0 / 240.0)
	c.draw_texture_rect(imprint, Rect2(Vector2(center.x - imprint_size.x * 0.5, rect.end.y - imprint_size.y - unit * 0.07), imprint_size), false, Color(1, 1, 1, opacity))
	if tip.y > left.y + 0.1:
		c.draw_colored_polygon(PackedVector2Array([left, right, tip]), Color(FLAP, opacity))
		c.draw_polyline(PackedVector2Array([left, tip, right]), Color(SEAM, opacity), line, true)
		var seal := Vector2(center.x, lerpf(left.y, tip.y, 0.83))
		var radius := unit * 0.078 * cos(PI * lift)
		c.draw_circle(seal, radius, Color("#9a4137", opacity))
		c.draw_arc(seal, radius * 0.68, 0, TAU, 16, Color("#f0c081", opacity), line, true)
