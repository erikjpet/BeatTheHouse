extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Background := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const Regions := Background.RegionModelScript
const Finish := preload("res://scripts/ui/scratch_foil_finish.gd")
const Styles := preload("res://scripts/ui/scratch_package_styles.gd")
const SEALS := {"roadside":preload("res://assets/art/scratch_tickets/roadside_seal.svg"),
	"neon":preload("res://assets/art/scratch_tickets/neon_seal.svg"),
	"sunday":preload("res://assets/art/scratch_tickets/sunday_seal.svg")}
static var textures := {}
static var sealed_regions := {}

# Board-space measurements. The paper band wraps two flat packs of the same length.
const PACKAGE_LENGTH := {"pack":64.0, "bundle":74.0, "booster":137.0}
const INNER_PACK := preload("res://assets/art/scratch_tickets/ticket_pack_inner.webp")
const EDITIONS := {
	"Blue":preload("res://assets/art/scratch_tickets/edition_blue.svg"),
	"Copper":preload("res://assets/art/scratch_tickets/edition_copper.svg"),
	"Ivory":preload("res://assets/art/scratch_tickets/edition_ivory.svg"),
	"Original":preload("res://assets/art/scratch_tickets/edition_original.svg"),
}

static func is_inner_pack(item: Dictionary) -> bool:
	return item.get("inner_pack",false) or item.has("source_bag_instance_id") or "/pack/" in str(item.get("vendor_key",""))

static func wrapper_texture(item: Dictionary, style: Styles.Profile) -> Texture2D:
	return INNER_PACK if style.seam=="pack" and is_inner_pack(item) else style.artwork


static func package_size(style: Styles.Profile) -> Vector2:
	var tex := style.artwork
	return tex.get_size() * float(PACKAGE_LENGTH[style.seam]) / maxi(tex.get_width(),tex.get_height())

static func physical_size(item: Dictionary) -> Vector2:
	if item.get("box", false):
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		return package_size(style)
	var dimensions := Regions.art_size(str(item.get("type_id", "")))
	# Preserve the printed proportions at every viewing distance.
	var long_edge := 61.0 if item.get("type_id") == "two_fer" else 73.0
	return dimensions * long_edge / maxf(dimensions.x, dimensions.y)


static func draw(surface: CanvasItem, item: Dictionary, bounds: Rect2, on_table: bool, still: bool) -> Rect2:
	var boxed := bool(item.get("box", false))
	var dimensions := physical_size(item)
	if not boxed and not on_table: dimensions = Regions.art_size(str(item.get("type_id", "")))
	var fitted := Regions.art_frame(bounds, dimensions)
	if on_table:
		var extent := fitted.size.min(dimensions)
		fitted = Rect2(bounds.get_center() - extent * 0.5, extent)
	if boxed:
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		surface.draw_texture_rect(wrapper_texture(item,style),fitted,false,Series.tint(item))
		stamp(surface,style.seam,item,fitted)
		Finish.wrapper(surface,item,style,fitted,still)
		return fitted
	var unit := fitted.size.x / 100.0
	surface.draw_rect(Rect2(fitted.position + Vector2(1,2) * unit, fitted.size), Color(0.03,0.02,0.03,0.42))
	var type_id := str(item.get("type_id", ""))
	if not textures.has(type_id) and Background.BACKGROUND_PATHS.has(type_id):
		textures[type_id] = load(Background.BACKGROUND_PATHS[type_id])
	var texture: Texture2D = textures.get(type_id)
	surface.draw_rect(fitted.grow(maxf(0.65,unit*0.55)), Color("#dfceab"))
	if Series.PRINTS.has(type_id): Background.SeriesFace.draw(surface,type_id,fitted)
	elif texture: surface.draw_texture_rect(texture, fitted, false)
	Finish.ticket(surface,item,fitted,still)
	if item.get("condition") == "Untouched":
		if not sealed_regions.has(type_id):
			var spots: Array[Rect2] = []
			for region: Dictionary in Regions.layout_template(type_id):
				spots.append(Regions.rect_for(region,Rect2(0,0,1,1)))
			sealed_regions[type_id] = spots
		for spot: Rect2 in sealed_regions[type_id]:
			var coating := Rect2(fitted.position+fitted.size*spot.position,fitted.size*spot.size)
			surface.draw_rect(coating,Color("#a1a4a2"))
			surface.draw_line(coating.position,Vector2(coating.end.x,coating.position.y),Color("#c9ccc5"),maxf(0.5,unit*0.32))
	return fitted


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
