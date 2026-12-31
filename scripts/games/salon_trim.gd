extends RefCounted

const INK := Color("#100f19")
const BRASS := Color("#b17c48")
const GOLD := Color("#f2c378")
const IVORY := Color("#fff1cd")
const MINT := Color("#74ead0")
const RED := Color("#bc2940")
const ROSE := Color("#ff8494")
const FELT := Color("#075343")
const SHADOW := Color(0.012, 0.008, 0.025, 0.55)


static func wash(s, box: Rect2, top: Color, bottom: Color) -> void:
	s.draw_polygon([box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y)], [top, top, bottom, bottom])


static func diamond(s, center: Vector2, half: Vector2, color: Color) -> PackedVector2Array:
	var x := Vector2(half.x, 0)
	var y := Vector2(0, half.y)
	var points := PackedVector2Array([center - x, center - y, center + x, center + y])
	s.draw_polygon(points, [color])
	return points


static func rim(s, box: Rect2, color: Color) -> void:
	s.draw_rect(box, color, false, 1)
	for x in [box.position.x, box.end.x]:
		for y in [box.position.y, box.end.y]:
			diamond(s, Vector2(x, y), Vector2(2.5, 2.5), color)


static func chip(s, center: Vector2, value: int, radius: float, color: Color, selected: bool) -> void:
	var edge := radius + 2.0
	s.draw_circle(center + Vector2(1, 3), edge + 1, SHADOW)
	if selected:
		s.draw_circle(center, edge + 1, GOLD, false, 2)
	s.draw_circle(center + Vector2(0, 2), radius, color.darkened(0.58))
	s.draw_circle(center, radius, color)
	for i in range(8):
		var v := Vector2.from_angle(float(i) * PI / 4.0)
		s.draw_line(center + v * (radius * 0.73), center + v * (radius * 0.97), IVORY, radius * 0.23)
	s.draw_circle(center, radius * 0.67, INK)
	s.draw_circle(center, radius * 0.57, IVORY)
	s.surface_label_centered_plain(str(value), Rect2(center - Vector2(radius * 0.58, 6), Vector2(radius * 1.16, 12)), 9 if radius > 12 else 8, INK)


static func key(s, rect: Rect2, label: String, accent: Color, enabled: bool, selected: bool, hovered: bool) -> void:
	var hot := enabled and (selected or hovered)
	var paint := accent if enabled else Color("#9b8c86")
	s.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color("#0a0810"))
	var fill := paint if hot else Color("#191a24").lerp(paint, 0.14 if enabled else 0.02)
	wash(s, rect, fill.lightened(0.10), fill.darkened(0.20))
	s.draw_rect(rect, paint if hot else paint.darkened(0.32), false, 1)
	s.draw_line(rect.position + Vector2(2, 2), Vector2(rect.end.x - 2, rect.position.y + 2), Color(1, 1, 0.85, 0.23), 1)
	s.surface_label_centered_plain(label, rect.grow(-2), 12 if rect.size.y > 32 else 10 if rect.size.y >= 23 else 9, INK if hot else paint)


static func docket(s, rect: Rect2) -> void:
	s.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), SHADOW)
	wash(s, rect, Color("#f7e6bb"), Color("#dcc493"))
	s.draw_rect(rect.grow(-3), Color("#b59169"), false, 1)
	for i in range(4):
		for x in [rect.position.x, rect.end.x]:
			s.draw_circle(Vector2(x, rect.position.y + 9 + i * 14), 2.3, Color("#291520"))
