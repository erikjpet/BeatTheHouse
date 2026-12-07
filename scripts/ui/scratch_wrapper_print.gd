extends RefCounted

const STOCK := preload("res://data/scratch_openings/after_hours_art.tres")

const COUNTER_MARK := preload("res://assets/art/scratch_tickets/counter_mark.svg")
const UV := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]

static func is_inner_pack(item: Dictionary) -> bool:
	return item.get("inner_pack",false) or item.has("source_bag_instance_id") or "/pack/" in str(item.get("vendor_key",""))

# Imprints follow the paper they are printed on, including the swinging lid.
static func stamp_corners(product: String, item: Dictionary) -> PackedVector2Array:
	match product:
		"booster": return PackedVector2Array([Vector2(0.23142,0.62450),Vector2(0.56946,0.55585),Vector2(0.56263,0.65814),Vector2(0.22699,0.72813)])
		"bundle": return PackedVector2Array([Vector2(0.19,0.728),Vector2(0.55,0.693),Vector2(0.546,0.756),Vector2(0.185,0.793)])
		_:
			var y := 0.77 if is_inner_pack(item) else 0.505
			return PackedVector2Array([Vector2(0.21,y),Vector2(0.86,y-0.052),Vector2(0.85,y+0.021),Vector2(0.20,y+0.074)])

static func stamp(canvas: CanvasItem, product: String, item: Dictionary, frame: Rect2, alpha := 1.0,
		corners := PackedVector2Array()) -> void:
	if corners.is_empty(): corners = stamp_corners(product,item)
	var points := PackedVector2Array()
	for corner in corners: points.append(frame.position+corner*frame.size)
	var paper: Texture2D = STOCK.editions.get(item.get("edition","Original"),STOCK.editions.Original)
	var tint := Color(1,1,1,alpha)
	# Print the same counter die at the tear-off end of every edition slip.
	var cut_top := points[0].lerp(points[1], 0.80)
	var cut_bottom := points[3].lerp(points[2], 0.80)
	var label := PackedVector2Array([points[0], cut_top, cut_bottom, points[3]])
	var stub := PackedVector2Array([cut_top, points[1], points[2], cut_bottom])
	canvas.draw_colored_polygon(label, tint, PackedVector2Array(UV), paper)
	canvas.draw_colored_polygon(stub, tint, PackedVector2Array(UV), COUNTER_MARK)
	var mark: Texture2D = STOCK.collections.get(item.get("series",""))
	if mark:
		# Keep the collection emblem alongside the edition, as on a record label.
		var run := (points[1]-points[0])*0.18
		var emblem := PackedVector2Array([points[0]-run,points[0],points[3],points[3]-run])
		canvas.draw_colored_polygon(emblem,tint,PackedVector2Array([Vector2(0.03,0.08),Vector2(0.23,0.08),Vector2(0.23,0.90),Vector2(0.03,0.90)]),mark)
