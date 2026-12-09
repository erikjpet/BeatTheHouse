extends RefCounted

const STOCK := preload("res://data/scratch_openings/after_hours_art.tres")
const SEAM := Color("#8c6446")
const KRAFT := Color("#d1a572")
const FLAP := Color("#eed2a0")
const LINER := Color("#794c3c")
const FLAP_START := 0.36


static func pocket_on(sleeve: Rect2) -> Rect2:
	return Rect2(sleeve.position + sleeve.size * Vector2(0.075, 0.395), sleeve.size * Vector2(0.85, 0.54))


static func draw_back(c: CanvasItem, sleeve: Rect2, cover: Texture2D, opacity: float) -> void:
	# All edition plates share the metal clip and rim. Let that hardware
	# follow the turn, with the kraft lining tucked just inside the rim.
	c.draw_texture_rect(cover, sleeve, false, Color(0.42, 0.37, 0.32, opacity))
	var lining := Rect2(sleeve.position + sleeve.size * Vector2(0.015, 0.345), sleeve.size * Vector2(0.97, 0.635))
	c.draw_texture_rect(STOCK.lining, lining, false, Color(0.70, 0.58, 0.46, opacity))
	var inset := lining.grow(-sleeve.size.x * 0.018)
	c.draw_rect(inset, Color(KRAFT, opacity * 0.75), false, maxf(1, sleeve.size.x * 0.004))
	var clip_uv := Rect2(0.432, 0.215, 0.138, 0.18)
	c.draw_texture_rect_region(cover, Rect2(sleeve.position + sleeve.size * clip_uv.position, sleeve.size * clip_uv.size),
		Rect2(cover.get_size() * clip_uv.position, cover.get_size() * clip_uv.size), Color(1, 1, 1, opacity))


static func _paper(c: CanvasItem, rect: Rect2, points: PackedVector2Array, ink: Color) -> void:
	var uv := PackedVector2Array()
	for point in points:
		var on_sheet := (point - rect.position) / rect.size
		uv.append(Vector2(on_sheet.x, absf(on_sheet.y)))
	c.draw_colored_polygon(points, ink, uv, STOCK.lining)


# Draw the collectible between the lining and the opaque front pocket. Even
# halfway through the pull, only the part above the mouth can be seen.
static func draw(c: CanvasItem, rect: Rect2, series: String, lift: float, opacity: float, contents := Callable()) -> void:
	if not rect.has_area(): return
	var left := rect.position
	var right := Vector2(rect.end.x, left.y)
	var lower_left := Vector2(left.x, rect.end.y)
	var bottom := rect.end
	var unit := rect.size.y
	var line := maxf(0.65, unit * 0.012)
	var center := rect.get_center()
	var tip := Vector2(center.x, left.y + unit * 0.60 * cos(PI * lift))
	var bevel := Vector2(rect.size.x * 0.026, 0)
	var flap := PackedVector2Array([left, tip - bevel, tip + bevel, right])
	var shadow := Color(0.09, 0.06, 0.045, opacity * 0.45)
	if opacity > 0.0:
		c.draw_rect(Rect2(left + Vector2(0.015, 0.035) * unit, rect.size), shadow)
		c.draw_rect(rect, Color(LINER, opacity))
		if tip.y < left.y - 0.1:
			_paper(c, rect, flap, Color("#d6b79a", opacity))
			c.draw_polyline(flap, Color(KRAFT, opacity), line, true)
	if contents.is_valid(): contents.call()
	if opacity <= 0.0: return
	var notch := Vector2(center.x, left.y + unit * 0.17)
	_paper(c, rect, PackedVector2Array([left, notch, right, bottom, lower_left]), Color("#f2dabc", opacity))
	var fold := center + Vector2(0, unit * 0.035)
	_paper(c, rect, PackedVector2Array([lower_left, fold, bottom]), Color("#fff0d2", opacity))
	c.draw_polyline(PackedVector2Array([lower_left, fold, bottom]), Color(SEAM, opacity * 0.65), line, true)
	c.draw_polyline(PackedVector2Array([left, notch, right]), Color(FLAP, opacity), line, true)
	var imprint: Texture2D = STOCK.collections.get(series, STOCK.collections.roadside)
	var imprint_size := rect.size.x * Vector2(0.37, 0.37 * 64.0 / 240.0)
	var stamp := Rect2(Vector2(center.x - imprint_size.x * 0.5, rect.end.y - imprint_size.y - unit * 0.07), imprint_size)
	c.draw_texture_rect(imprint, stamp, false, Color(1, 1, 1, opacity))
	var y := stamp.get_center().y
	var margin := rect.size.x * 0.08
	c.draw_line(Vector2(left.x + margin, y), Vector2(stamp.position.x - margin * 0.4, y), Color(SEAM, opacity * 0.6), line)
	c.draw_line(Vector2(stamp.end.x + margin * 0.4, y), Vector2(right.x - margin, y), Color(SEAM, opacity * 0.6), line)
	if tip.y > left.y + 0.1:
		c.draw_polyline(flap, shadow, line * (2.0 + 2.0 * sin(PI * lift)), true)
		_paper(c, rect, flap, Color("#fff6de", opacity))
		c.draw_polyline(flap, Color(SEAM, opacity), line, true)
		var seal := Vector2(center.x, lerpf(left.y, tip.y, 0.83))
		var radius := unit * 0.078 * cos(PI * lift)
		c.draw_circle(seal, radius, Color("#9a4137", opacity))
		c.draw_arc(seal, radius * 0.68, 0, TAU, 16, Color("#f0c081", opacity), line, true)
		var die := radius * 0.45
		if die >= 0.5:
			c.draw_colored_polygon(PackedVector2Array([seal + Vector2.UP * die, seal + Vector2.RIGHT * die * 0.68,
				seal + Vector2.DOWN * die, seal + Vector2.LEFT * die * 0.68]), Color("#f0c081", opacity))
