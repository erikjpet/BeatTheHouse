extends RefCounted

const SEALS := {"roadside":preload("res://assets/art/scratch_tickets/roadside_seal.svg"),
	"neon":preload("res://assets/art/scratch_tickets/neon_seal.svg"),
	"sunday":preload("res://assets/art/scratch_tickets/sunday_seal.svg")}
const EDITIONS := {
	"Blue":preload("res://assets/art/scratch_tickets/edition_blue.svg"),
	"Copper":preload("res://assets/art/scratch_tickets/edition_copper.svg"),
	"Ivory":preload("res://assets/art/scratch_tickets/edition_ivory.svg"),
	"Original":preload("res://assets/art/scratch_tickets/edition_original.svg"),
}

static func is_inner_pack(item: Dictionary) -> bool:
	return item.get("inner_pack",false) or item.has("source_bag_instance_id") or "/pack/" in str(item.get("vendor_key",""))

# Imprints follow the paper they are printed on, including the swinging lid.
static func stamp_corners(product: String, item: Dictionary) -> PackedVector2Array:
	match product:
		"booster": return PackedVector2Array([Vector2(0.245,0.472),Vector2(0.566,0.421),Vector2(0.560,0.497),Vector2(0.239,0.549)])
		"bundle": return PackedVector2Array([Vector2(0.19,0.728),Vector2(0.55,0.693),Vector2(0.546,0.756),Vector2(0.185,0.793)])
		_:
			var y := 0.77 if is_inner_pack(item) else 0.505
			return PackedVector2Array([Vector2(0.21,y),Vector2(0.86,y-0.052),Vector2(0.85,y+0.021),Vector2(0.20,y+0.074)])

static func stamp(canvas: CanvasItem, product: String, item: Dictionary, frame: Rect2, alpha := 1.0,
		corners := PackedVector2Array()) -> void:
	if corners.is_empty(): corners = stamp_corners(product,item)
	var points := PackedVector2Array()
	for corner in corners: points.append(frame.position+corner*frame.size)
	var paper: Texture2D = EDITIONS.get(item.get("edition","Original"),EDITIONS.Original)
	var tint := Color(1,1,1,alpha)
	canvas.draw_colored_polygon(points,tint,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),paper)
	var mark: Texture2D = SEALS.get(item.get("series",""))
	if mark:
		# Keep the collection emblem alongside the edition, as on a record label.
		var run := (points[1]-points[0])*0.18
		var emblem := PackedVector2Array([points[0]-run,points[0],points[3],points[3]-run])
		canvas.draw_colored_polygon(emblem,tint,PackedVector2Array([Vector2(0.03,0.08),Vector2(0.23,0.08),Vector2(0.23,0.90),Vector2(0.03,0.90)]),mark)
