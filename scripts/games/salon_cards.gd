extends "res://scripts/games/salon_trim.gd"

const Card := preload("res://scripts/games/playing_card_renderer.gd")
const Shoe := preload("res://scripts/core/card_shoe.gd")
const PLUM := Color("#501c31")
const CARD := Vector2(42, 60)
const GLASS := Color("#b8e0f3")


# The back rail follows the seats. The armrest rises more gradually and
# the slope of both rails eases out toward the sides of the table.
static func rail_path(span: Rect2, y: float, depth: float, segments: int) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in range(segments + 1):
		var t := float(i) / segments
		var distance := absf(2.0 * t - 1.0)
		var bend := smoothstep(0.15, 1.0, distance) if depth > 0 else smoothstep(0.0, 1.13, distance)
		path.append(Vector2(span.position.x + span.size.x * t, y + depth * bend))
	return path


# The brass diamonds have fixed corners and phases. Only the light moves.
static func rail_glints(s, faces: Array[PackedVector2Array], phases: PackedFloat64Array,
		speed: float, power: float, base: float, strength: float) -> void:
	var offset: float = s.surface_flicker() * speed
	var colors := PackedColorArray()
	colors.resize(4)
	var uvs := PackedVector2Array()
	for i in faces.size():
		var glint := pow(maxf(0, cos(phases[i] - offset)), power)
		if glint > 0.001:
			colors.fill(BRASS.lerp(IVORY, base + glint * strength))
			s.draw_primitive(faces[i], colors, uvs)


# Close the exposed sides between the two rails, inside the felt's bounds.
static func rail_ends(s, far_y: float, near_y: float, leather: Color) -> void:
	var band: Rect2 = s.surface_table_band(far_y, near_y - far_y)
	for left in [true, false]:
		var x := band.position.x if left else band.end.x - 12.0
		var edge := Rect2(x, far_y, 12, near_y - far_y)
		wash(s, edge, leather.lightened(0.18), leather.darkened(0.28))
		var inside := edge.end.x if left else edge.position.x
		var offset := 1.0 if left else -1.0
		var top := Vector2(inside, far_y)
		var bottom := Vector2(inside, near_y)
		var corner := Vector2(8 * offset, 0)
		var trim := PackedVector2Array([top + corner, top + Vector2(0, 8), bottom - Vector2(0, 8), bottom + corner])
		s.draw_polyline(trim, INK, 4, true)
		s.draw_polyline(trim, GOLD, 1.5, true)
		for t in [0.25, 0.5, 0.75]:
			diamond(s, Vector2(x + 6, lerpf(far_y, near_y, t)), Vector2(2, 3), BRASS)


static func back(s, box: Rect2) -> void:
	s.draw_rect(box, IVORY)
	var inside := box.grow(-2.0)
	wash(s, inside, Color("#8b2442"), PLUM)
	s.draw_rect(inside.grow(-2), GOLD, false, 1)
	var c := box.get_center()
	diamond(s, c, box.size * Vector2(0.34, 0.39), GOLD)
	diamond(s, c, box.size * Vector2(0.29, 0.34), PLUM)
	diamond(s, c, box.size * Vector2(0.16, 0.20), GOLD)
	diamond(s, c, box.size * Vector2(0.09, 0.13), PLUM)


static func card(s, data: Dictionary, at: Vector2, scale: float, height: float = 0.0, turn: float = 1.0, angle: float = 0.0, light: Vector2 = Vector2.ZERO) -> void:
	var size := CARD * scale
	var shadow := Rect2(at + Vector2(1.5 + height * 0.23, 2 + height * 0.12), size)
	s.draw_rect(shadow.grow(height * 0.09), Color(0.015, 0.007, 0.025, 0.47 - minf(0.3, height * 0.011)))
	var center := at + size * 0.5 - Vector2(0, height)
	var width := maxf(0.038, absf(cos(PI * turn)))
	var transformed := not is_zero_approx(angle) or width < 0.999
	if transformed:
		var transform: Dictionary = s.debug_design_space_transform(s.surface_board_size())
		var factor: Vector2 = transform.scale
		s.draw_set_transform(Vector2(transform.position) + center * factor, angle, factor * Vector2(width, 1))
		center = Vector2.ZERO
	var box := Rect2(center - size * 0.5, size)
	s.draw_rect(box.grow(0.8), Color("#302029"))
	if turn < 0.5 or bool(data.get("hidden", false)):
		back(s, box)
		if light.y > light.x:
			# Paint inside the card transform, so the reflection lifts with it.
			var sheen := Rect2(box.position + Vector2(light.x, 0), Vector2(light.y - light.x, size.y))
			wash(s, sheen, Color(GLASS, 0.29), Color(GLASS, 0.07))
	else:
		var rank := int(data.get("rank", 2))
		var suit := int(data.get("suit", 0))
		var ink := Color("#bd1735") if suit in [1, 3] else Color("#161727")
		wash(s, box, Color("#fffef6"), Color("#f4e6ce"))
		s.draw_line(box.position, box.position + Vector2(size.x, 0), Color.WHITE)
		var label_size := maxi(8, roundi(17 * scale))
		s.surface_label_centered_plain(Shoe.rank_label(rank), Rect2(box.position + Vector2(1, 1), Vector2(21, 21) * scale), label_size, ink)
		Card.draw_suit(s, box.position + size * Vector2(0.57, 0.62), suit, ink, scale)
		if scale > 0.6:
			Card.draw_suit(s, box.position + size * Vector2(0.78, 0.17), suit, ink, scale * 0.50)
			Card.draw_suit(s, box.position + size * Vector2(0.20, 0.84), suit, ink, scale * 0.44)
	if transformed:
		s.surface_begin_design_space(s.surface_board_size())


static func panel(s, box: Rect2) -> void:
	wash(s, box, Color("#25222a"), Color("#100f19"))
	rim(s, box, BRASS)
