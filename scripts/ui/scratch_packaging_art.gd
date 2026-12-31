extends "res://scripts/ui/scratch_packaging_print.gd"

const PrintSet := preload("res://scripts/ui/scratch_packaging_print.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const COUNTER_MARK := preload("res://assets/art/scratch_tickets/counter_mark.svg")
const UV := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]

@export var lid_wrap: Texture2D
@export var base_wrap: Texture2D
@export var seal: Texture2D
@export_file var lining_path: String:
	set(value):
		lining_path = value
		lining = null
@export_file var insert_path: String:
	set(value):
		insert_path = value
		insert = null
@export_file var counter_path: String:
	set(value):
		counter_path = value
		counter = null
@export var foil_band: Texture2D
@export var editions: Dictionary[String,Texture2D]
@export var collections: Dictionary[String,Texture2D]
@export var variants: Dictionary[String, String]
var _loaded: Dictionary[String, PrintSet]

var lining: Texture2D:
	get:
		if lining == null and not lining_path.is_empty():
			lining = load(lining_path)
		return lining

var insert: Texture2D:
	get:
		if insert == null and not insert_path.is_empty():
			insert = load(insert_path)
		return insert

var counter: Texture2D:
	get:
		if counter == null and not counter_path.is_empty():
			counter = load(counter_path)
		return counter


func edition_slip(item: Dictionary) -> Texture2D:
	return editions.get(Edition.of(item))


func variant_key(item: Dictionary) -> String:
	var series := str(item.get("series","roadside"))
	var edition := Edition.of(item)
	if edition == Edition.FIRST: edition = Edition.NORMAL
	if not collections.has(series): series = "roadside"
	if not Edition.CURRENT.has(edition): edition = Edition.ORIGINAL
	return series+"/"+edition


func print_for(item: Dictionary) -> PrintSet:
	var key := variant_key(item)
	if not variants.has(key): return self
	if not _loaded.has(key):
		_loaded[key] = load(variants[key]) as PrintSet
	return _loaded[key] if _loaded[key] else self


func is_inner_pack(item: Dictionary) -> bool:
	return item.get("inner_pack",false) or item.has("source_bag_instance_id") or "/pack/" in str(item.get("vendor_key",""))


func stamp_corners(product: String, item: Dictionary) -> PackedVector2Array:
	match product:
		"booster": return PackedVector2Array([Vector2(0.23142,0.62450),Vector2(0.56946,0.55585),Vector2(0.56263,0.65814),Vector2(0.22699,0.72813)])
		"bundle": return PackedVector2Array([Vector2(0.19,0.728),Vector2(0.55,0.693),Vector2(0.546,0.756),Vector2(0.185,0.793)])
		_:
			var y := 0.77 if is_inner_pack(item) else 0.505
			return PackedVector2Array([Vector2(0.21,y),Vector2(0.86,y-0.052),Vector2(0.85,y+0.021),Vector2(0.20,y+0.074)])


func stamp(canvas, product: String, item: Dictionary, frame: Rect2, alpha := 1.0,
		corners := PackedVector2Array()) -> void:
	var paper := edition_slip(item)
	if paper == null:
		return
	if corners.is_empty(): corners = stamp_corners(product,item)
	var points := PackedVector2Array()
	for corner in corners: points.append(frame.position+corner*frame.size)
	var tint := Color(1,1,1,alpha)
	var cut_top := points[0].lerp(points[1], 0.80)
	var cut_bottom := points[3].lerp(points[2], 0.80)
	var label := PackedVector2Array([points[0], cut_top, cut_bottom, points[3]])
	var stub := PackedVector2Array([cut_top, points[1], points[2], cut_bottom])
	canvas.draw_colored_polygon(label, tint, PackedVector2Array(UV), paper)
	canvas.draw_colored_polygon(stub, tint, PackedVector2Array(UV), COUNTER_MARK)
	var mark: Texture2D = collections.get(item.get("series",""))
	if mark:
		var run := (points[1]-points[0])*0.18
		var emblem := PackedVector2Array([points[0]-run,points[0],points[3],points[3]-run])
		canvas.draw_colored_polygon(emblem,tint,PackedVector2Array([Vector2(0.03,0.08),Vector2(0.23,0.08),Vector2(0.23,0.90),Vector2(0.03,0.90)]),mark)
