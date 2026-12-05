extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Background := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const Regions := Background.RegionModelScript
const PACKAGE_ART := {"pack":preload("res://assets/art/scratch_tickets/ticket_pack.webp"),
	"bundle":preload("res://assets/art/scratch_tickets/pack_bundle.webp"),
	"booster":preload("res://assets/art/scratch_tickets/booster_box.webp")}
const SEALS := {"roadside":preload("res://assets/art/scratch_tickets/roadside_seal.svg"),
	"neon":preload("res://assets/art/scratch_tickets/neon_seal.svg"),
	"sunday":preload("res://assets/art/scratch_tickets/sunday_seal.svg")}
static var textures := {}
static var sealed_regions := {}

static func physical_size(item: Dictionary) -> Vector2:
	if item.get("box", false):
		var product := str(item.get("product",""))
		if PACKAGE_ART.has(product):
			var texture: Texture2D = PACKAGE_ART[product]
			var long_edge := 64.0 if product == "pack" else 105.0 if product == "booster" else 85.0
			return texture.get_size() * long_edge / maxf(texture.get_width(),texture.get_height())
		return Vector2(64,49)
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
	if boxed and PACKAGE_ART.has(str(item.get("product",""))):
		surface.draw_texture_rect(PACKAGE_ART[item.product],fitted,false,Series.tint(item))
		stamp(surface,item.product,item.get("series",""),fitted)
		return fitted
	var unit := fitted.size.x / 100.0
	surface.draw_rect(Rect2(fitted.position + Vector2(1,2) * unit, fitted.size), Color(0.03,0.02,0.03,0.42))
	if boxed:
		_draw_wrapper(surface, fitted)
		return fitted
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


static func _draw_wrapper(surface: CanvasItem, rect: Rect2) -> void:
	var ink := Color("#572f46")
	var foil := Color("#d9a3a7")
	var depth := Vector2(0.095,0.12) * rect.size
	var lid := Rect2(rect.position, rect.size - depth)
	var right := Vector2(lid.end.x, lid.position.y)
	var bottom := Vector2(lid.position.x, lid.end.y)
	surface.draw_colored_polygon(PackedVector2Array([right,right+depth,lid.end+depth,lid.end]),ink.darkened(0.44))
	surface.draw_colored_polygon(PackedVector2Array([bottom,lid.end,lid.end+depth,bottom+depth]),ink.lightened(0.08))
	surface.draw_rect(lid, ink)
	var unit := lid.size.x/100.0
	surface.draw_rect(lid.grow(-2.0*unit),foil,false,1.15*unit)
	var seal := Rect2(lid.position+lid.size*Vector2(0.71,0),lid.size*Vector2(0.09,1))
	surface.draw_rect(seal, Color(0.90,0.86,0.69,0.72))
	surface.draw_colored_polygon(PackedVector2Array([Vector2(seal.position.x,lid.end.y),seal.end,seal.end+depth,Vector2(seal.position.x,lid.end.y)+depth]),foil.darkened(0.24))
	var font := ThemeDB.fallback_font
	var type_area := lid.size.x * 0.60
	surface.draw_string(font,lid.position+lid.size*Vector2(0.046,0.20),"COLLECTION",HORIZONTAL_ALIGNMENT_CENTER,type_area,maxi(3,roundi(5.0*unit)),foil)
	var center := lid.position + lid.size*Vector2(0.34,0.40)
	var radius := minf(lid.size.x,lid.size.y)*0.12
	surface.draw_colored_polygon(PackedVector2Array([center-Vector2(0,radius),center+Vector2(radius*1.25,0),center+Vector2(0,radius),center-Vector2(radius*1.25,0)]),foil)
	var stamp := Rect2(center - Vector2(1.5,4)*unit, Vector2(3,8)*unit)
	surface.draw_rect(stamp,ink)
	for side: float in [-1.0,1.0]:
		for i in 3:
			var line_start := center+Vector2(side*(12+i*1.5)*unit,(i-1)*2.1*unit)
			surface.draw_line(line_start,line_start+Vector2(side*(10-i*2)*unit,0),foil,unit*0.58)
	var font_size := maxi(6,roundi(11*unit))
	surface.draw_string(font,lid.position+lid.size*Vector2(0.045,0.77),"SEALED",HORIZONTAL_ALIGNMENT_CENTER,lid.size.x*0.59,font_size,foil)

	for i in 5:
		var top := right+depth*(0.24+0.10*i)+Vector2(0,lid.size.y*0.63)
		surface.draw_line(top,top+Vector2(0,lid.size.y*0.20),foil.darkened(0.4),unit*(0.65 if i%2 else 0.35))
