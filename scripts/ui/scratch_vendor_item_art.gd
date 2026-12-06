extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Background := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const Regions := Background.RegionModelScript
const Styles := preload("res://scripts/ui/scratch_package_styles.gd")
const SEALS := {"roadside":preload("res://assets/art/scratch_tickets/roadside_seal.svg"),
	"neon":preload("res://assets/art/scratch_tickets/neon_seal.svg"),
	"sunday":preload("res://assets/art/scratch_tickets/sunday_seal.svg")}
static var textures := {}
static var sealed_regions := {}

static func physical_size(item: Dictionary) -> Vector2:
	if item.get("box", false):
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		var texture := style.artwork
		var long_edge := 64.0 if style.seam=="pack" else 105.0 if style.seam=="booster" else 85.0
		return texture.get_size() * long_edge / maxf(texture.get_width(),texture.get_height())
	var dimensions := Regions.art_size(str(item.get("type_id", "")))
	# Preserve the printed proportions at every viewing distance.
	var long_edge := 61.0 if item.get("type_id") == "two_fer" else 73.0
	return dimensions * long_edge / maxf(dimensions.x, dimensions.y)


static func draw(surface: CanvasItem, item: Dictionary, bounds: Rect2, on_table: bool) -> Rect2:
	var boxed := bool(item.get("box", false))
	var dimensions := physical_size(item)
	if not boxed and not on_table: dimensions = Regions.art_size(str(item.get("type_id", "")))
	var fitted := Regions.art_frame(bounds, dimensions)
	if on_table:
		var extent := fitted.size.min(dimensions)
		fitted = Rect2(bounds.get_center() - extent * 0.5, extent)
	if boxed:
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		surface.draw_texture_rect(style.artwork,fitted,false,Series.tint(item))
		stamp(surface,style.seam,item.get("series",""),fitted)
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
	if item.get("foil", false):
		var start := fitted.position + fitted.size*Vector2(0.015,0.018)
		surface.draw_line(start, start+Vector2(fitted.size.x*0.46,0), Color("#afeed5"),maxf(0.85,unit*0.65))
		surface.draw_line(start, start+Vector2(0,fitted.size.y*0.57), Color("#b8c9df"),maxf(0.85,unit*0.65))
	return fitted


# The seal is printed on the pack body, bundle sleeve or front of the carton.
static func stamp(canvas: CanvasItem, product: String, series: String, frame: Rect2, alpha := 1.0,
		shift := Vector2.ZERO, angle := 0.0, stretch := Vector2.ONE, pivot := Vector2(0.5,0.5)) -> void:
	if not SEALS.has(series): return
	var corners: PackedVector2Array
	match product:
		"pack": corners = PackedVector2Array([Vector2(0.10,0.186),Vector2(0.91,0.18),Vector2(0.91,0.315),Vector2(0.10,0.321)])
		"bundle": corners = PackedVector2Array([Vector2(0.31,0.38),Vector2(0.67,0.34),Vector2(0.68,0.55),Vector2(0.32,0.59)])
		"booster": corners = PackedVector2Array([Vector2(0.36,0.76),Vector2(0.90,0.704),Vector2(0.90,0.865),Vector2(0.36,0.922)])
		_: return
	var points := PackedVector2Array()
	var anchor := frame.position+(pivot+shift)*frame.size
	for corner in corners:
		points.append(anchor+((corner-pivot)*frame.size*stretch).rotated(angle))
	canvas.draw_colored_polygon(points,Color(1,1,1,alpha),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),SEALS[series])
