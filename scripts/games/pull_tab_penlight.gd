extends RefCounted

# Peeking with a penlight. The beam climbs one stack at a time and the printing
# shows through the stubs. A winner glows steady gold and a scuff only flickers.
# Read the gold while it sits in the beam, and hop to another stack before the
# camera's laser finds the light.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const FIRST_X := 254.0
const STEP_X := 80.0
const TOP := 96.0
const SIZE := Vector2(40, 102)
const CLIMB_MSEC := 3000
const LIFE_MSEC := 9500
const BEAM := 16.0
const GOOD := 9.5
const GOLD := Color("#ffd261")
const SCUFF := Color("#cfe2ff")
const LAMP := Color("#fff1c4")
const DARK := Color("#070a14")


static func glass(column: int) -> Rect2:
	return Rect2(Vector2(FIRST_X + STEP_X * column, TOP), SIZE)


# The unsold tickets behind the glass. The next pull lies at the bottom.
static func stack(deal: Dictionary, column: int) -> Rect2:
	var box := glass(column)
	var height := maxf(10.0, box.size.y * float(deal.get("remaining", 0)) / maxi(1, int(deal.get("ticket_count", 1))))
	return Rect2(box.position.x, box.end.y - height, box.size.x, height)


static func normalized(value: Variant, columns: int) -> Dictionary:
	var path := []
	if value is Dictionary:
		for hop: Variant in value.get("path", []):
			if hop is Array and hop.size() == 2 and int(hop[0]) >= 0 and int(hop[0]) < columns:
				path.append([int(hop[0]), int(hop[1])])
	return {} if path.is_empty() else {"path": path}


static func lit(light: Dictionary) -> int:
	return int(light.path.back()[0])


static func spent(light: Dictionary, now: int) -> bool:
	return now < int(light.path[0][1]) or now - int(light.path[0][1]) >= LIFE_MSEC


static func beam(light: Dictionary, deal: Dictionary, now: int) -> float:
	var box := stack(deal, lit(light))
	var climb := 0.5 - 0.5 * cos(TAU * (now - int(light.path.back()[1])) / float(CLIMB_MSEC))
	return lerpf(box.end.y - 5.0, minf(box.end.y - 5.0, box.position.y + 5.0), climb)


# Where the winner's printing shows through. The counter gives its real place.
static func height_of(deal: Dictionary, column: int, offset: int) -> float:
	var box := stack(deal, column)
	var spot := JsonCoerce._stable_hash("gold:%s:%d:%d:%d" % [deal.get("id", ""), column, int(deal.get("remaining", 0)), offset])
	return lerpf(box.end.y - 5.0, box.position.y + 5.0, 0.24 + 0.70 * posmod(spot, 997) / 997.0)


# One steady winner at most, plus the scuffs every used machine collects.
static func glints(deal: Dictionary, column: int, winner: int) -> Array:
	var out := []
	var box := stack(deal, column)
	if winner >= 0:
		out.append({"y": height_of(deal, column, winner), "gold": true})
	for i in 5:
		var spot := JsonCoerce._stable_hash("scuff:%s:%d:%d:%d" % [deal.get("id", ""), column, int(deal.get("remaining", 0)), i])
		var y := box.position.y + 5.0 + posmod(spot, 997) / 997.0 * maxf(0.0, box.size.y - 10.0)
		if out.size() < 3 and out.all(func(other: Dictionary) -> bool: return absf(float(other.y) - y) >= 21.0):
			out.append({"y": y, "gold": false})
	return out


static func eyes(run: RunState, environment: Dictionary) -> Array:
	# Pal's lesson teaches the light on its own.
	if run != null and run.is_tutorial_run():
		return []
	var alert := 3 if run != null and bool(run.pit_boss_watch_status(environment).get("watched", false)) else 0
	return [Sight.camera(Vector2(741, 74), Vector2(232, 562), 210.0, "pull_tabs:%s" % environment.get("id", ""), alert)]


# The first moment the laser crossed the lit stack, or -1.
static func seen_at(light: Dictionary, watchers: Array, now: int) -> int:
	for i in light.path.size():
		var from := int(light.path[i][1])
		var to: int = now if i == light.path.size() - 1 else int(light.path[i + 1][1])
		var box := glass(int(light.path[i][0]))
		for moment in range(from + 60, mini(to, from + LIFE_MSEC) + 1, 50):
			if Sight.watching(watchers, moment, box.grow(-6)):
				return moment
	return -1


static func draw(s, view: Dictionary, deals: Array, now: int) -> void:
	var light: Dictionary = view.light
	var column := lit(light)
	var y := beam(light, deals[column], now)
	var box := glass(column)
	var center := Vector2(box.get_center().x, y)
	for i in deals.size():
		if i != column:
			s.draw_rect(Rect2(FIRST_X - 18 + STEP_X * i, 86, 76, 154), Color(DARK, 0.70))
	# Everything in this stack is dark except the pool of light.
	s.draw_rect(box, Color(DARK, 0.50))
	for ring in [[1.5, 0.10], [1.15, 0.16], [0.8, 0.22]]:
		_pool(s, center, Vector2(31, BEAM + 3) * float(ring[0]), box, Color(LAMP, float(ring[1])))
	for spot: Dictionary in view.glints[column]:
		var near := 1.0 - smoothstep(BEAM * 0.55, BEAM * 1.35, absf(float(spot.y) - y))
		if near <= 0.0:
			continue
		var at := Vector2(center.x + (0.0 if spot.gold else 9.0 * sin(float(spot.y) * 3.1)), spot.y)
		if spot.gold:
			var glow := 0.86 + 0.14 * sin(now * 0.004)
			s.draw_rect(Rect2(at - Vector2(19, 5), Vector2(38, 10)), Color(GOLD, 0.30 * near))
			s.draw_rect(Rect2(at - Vector2(17, 2.5), Vector2(34, 5)), Color(GOLD, near * glow))
			s.draw_rect(Rect2(at - Vector2(15, 1.5), Vector2(30, 1.5)), Color(1, 1, 0.92, near))
		else:
			var flick := 1.0 if posmod(int(now / 90.0) + int(spot.y), 5) in [0, 2, 3] else 0.18
			s.draw_line(at - Vector2(9, -2), at + Vector2(9, -2), Color(SCUFF, near * flick), 2.5)
	# The barrel stays below the glass and throws the cone up it.
	var hand := Vector2(box.get_center().x + 11, 252)
	s.draw_polygon([hand + Vector2(-4, -10), hand + Vector2(4, -10), center + Vector2(19, 0), center + Vector2(-19, 0)],
		[Color(LAMP, 0.34), Color(LAMP, 0.34), Color(LAMP, 0.05), Color(LAMP, 0.05)])
	s.draw_rect(Rect2(hand + Vector2(-7, -13), Vector2(14, 9)), Color("#9aa3b8"))
	s.draw_rect(Rect2(hand + Vector2(-5, -5), Vector2(10, 40)), Color("#4a5268"))
	s.draw_rect(Rect2(hand + Vector2(-5, -5), Vector2(3, 40)), Color("#7d879f"))
	s.draw_rect(Rect2(hand + Vector2(-6, -14), Vector2(12, 3)), Color("#fffbe6"))
	s.draw_rect(box.grow(4), Color(LAMP, 0.85), false, 2)
	Sight.draw(s, view.eyes, now)


static func _pool(s, at: Vector2, radii: Vector2, clip: Rect2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var p := at + Vector2.from_angle(i * TAU / 20.0) * radii
		points.append(Vector2(clampf(p.x, clip.position.x, clip.end.x), clampf(p.y, clip.position.y, clip.end.y)))
	if Geometry2D.triangulate_polygon(points).is_empty():
		return
	s.draw_colored_polygon(points, color)
