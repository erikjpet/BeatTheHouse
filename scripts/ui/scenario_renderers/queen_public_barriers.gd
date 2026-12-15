extends RefCounted

const ROPE := "delta_queen_wedding_charter_ceremony_rope"
const CART_BLOCK := "grand_casino_convention_crowd_table_block"
const CART_PARKED_SLOT := "scenario.local_floor_fixture_3"

const INK := Color("#1c1324")
const GOLD := Color("#ffcf79")
const BRASS := Color("#ad713e")
const VELVET := Color("#df536c")
const CREAM := Color("#fff2cc")
const BLUE := Color("#57bac7")


static func draw(canvas: CanvasItem, rect: Rect2, object_data: Dictionary, high_contrast: bool) -> bool:
	match str(object_data.get("stable_object_id", "")):
		ROPE:
			_draw_rope(canvas, rect, high_contrast)
		CART_BLOCK:
			var parked := str(object_data.get("slot_id", "")) == CART_PARKED_SLOT
			_draw_carts(canvas, rect, parked, high_contrast)
		_:
			return false
	return true


static func _draw_rope(canvas: CanvasItem, rect: Rect2, high_contrast: bool) -> void:
	var left := rect.position + rect.size * Vector2(0.16, 0.31)
	var right := rect.position + rect.size * Vector2(0.84, 0.31)
	var center := (left + right) * 0.5 + Vector2(0, rect.size.y * 0.19)
	var rope := PackedVector2Array([
		left, left.lerp(center, 0.55) + Vector2(0, 2), center,
		right.lerp(center, 0.55) + Vector2(0, 2), right,
	])
	canvas.draw_polyline(rope, INK, 8)
	canvas.draw_polyline(rope, CREAM if high_contrast else VELVET, 4)
	for x in [left.x, right.x]:
		var top := Vector2(x, left.y)
		var base := Vector2(x, rect.position.y + rect.size.y * 0.80)
		canvas.draw_line(base - Vector2(7, 0), base + Vector2(7, 0), INK, 5)
		canvas.draw_line(top, base, INK, 8)
		canvas.draw_line(top, base - Vector2(0, 2), GOLD, 4)
		canvas.draw_line(base - Vector2(5, 0), base + Vector2(5, 0), BRASS, 3)
		canvas.draw_circle(top, 5, INK)
		canvas.draw_circle(top, 3, CREAM)
	var pennant := Rect2(center - Vector2(5, 1), Vector2(10, 12))
	canvas.draw_rect(pennant, INK)
	canvas.draw_line(pennant.position + Vector2(3, 3), pennant.end - Vector2(3, 3), CREAM, 1)
	canvas.draw_line(pennant.position + Vector2(7, 3), pennant.end - Vector2(7, 3), CREAM, 1)


static func _draw_carts(canvas: CanvasItem, rect: Rect2, parked: bool, high_contrast: bool) -> void:
	var cart_size := rect.size * Vector2(0.39 if parked else 0.45, 0.49)
	# Park the near cart below the neighboring table label within the same slot.
	var left := rect.position + rect.size * Vector2(0.03, 0.47 if parked else 0.23)
	var right := Vector2(rect.end.x - cart_size.x - rect.size.x * 0.03, rect.position.y + rect.size.y * (0.17 if parked else 0.23))
	_draw_cart(canvas, Rect2(left, cart_size), CREAM if high_contrast else BLUE, -1.0)
	_draw_cart(canvas, Rect2(right, cart_size), GOLD if high_contrast else VELVET, 1.0)
	if not parked:
		# Crossed sign at the meeting point leaves a shape cue even with labels off.
		var center := rect.position + rect.size * Vector2(0.50, 0.53)
		canvas.draw_rect(Rect2(center - Vector2(5, 6), Vector2(10, 12)), INK)
		canvas.draw_line(center - Vector2(3, 3), center + Vector2(3, 3), CREAM, 2)
		canvas.draw_line(center + Vector2(-3, 3), center + Vector2(3, -3), CREAM, 2)


static func _draw_cart(canvas: CanvasItem, rect: Rect2, cloth: Color, direction: float) -> void:
	var base := rect.end.y - 2
	var handle := Vector2(rect.get_center().x + direction * rect.size.x * 0.43, rect.position.y + 1)
	canvas.draw_line(handle, handle + Vector2(direction * 3, -4), INK, 5)
	canvas.draw_line(handle, handle + Vector2(direction * 3, -4), GOLD, 2)
	canvas.draw_rect(rect.grow(1), INK)
	canvas.draw_rect(rect.grow(-1), cloth)
	canvas.draw_line(Vector2(rect.position.x + 1, base), Vector2(rect.end.x - 1, base), BRASS, 3)
	var case := Rect2(rect.position + rect.size * Vector2(0.24, 0.17), rect.size * Vector2(0.52, 0.46))
	canvas.draw_rect(case, INK)
	canvas.draw_line(case.position + Vector2(1, 1), Vector2(case.end.x - 1, case.position.y + 1), GOLD, 1)
	for x_ratio in [0.23, 0.77]:
		var wheel := Vector2(rect.position.x + rect.size.x * float(x_ratio), base + 3)
		canvas.draw_circle(wheel, 3, INK)
		canvas.draw_circle(wheel, 1, CREAM)
