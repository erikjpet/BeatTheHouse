extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Background := preload("res://scripts/games/scratch_tickets/scratch_ticket_background_renderer.gd")
const Regions := Background.RegionModelScript
const Finish := preload("res://scripts/ui/scratch_foil_finish.gd")
const Styles := preload("res://scripts/ui/tickets/scratch_package_styles.gd")
const Carton := preload("res://scripts/ui/tickets/scratch_carton.gd")
static var sealed_regions := {}
static var _pull_tab_paper: Script

const PACKAGE_LENGTH := {"pack":64.0, "bundle":74.0, "booster":137.0}
const TICKET_LONG_EDGE := 73.0
const TABLE_SCALE := 0.64
static var STOCK: Styles.Profile.PackagingArt:
	get: return Styles.Profile.STOCK
const FRAMES := {"pack":Vector2(330,592),"bundle":Vector2(640,567),"booster":Vector2(712,550)}


# Adjacent latex spots share one draw. Keep all 32 points per ellipse in
# ticket coordinates so a moving print only transforms them once per frame.
class Ellipses:
	var points := PackedVector2Array()
	var indices := PackedInt32Array()

	func add(area: Rect2) -> void:
		var start := points.size()
		for i in 32:
			points.append(area.get_center() + area.size * 0.5 * Vector2.from_angle(TAU * i / 32.0))
			if i >= 2:
				indices.append(start)
				indices.append(start + i - 1)
				indices.append(start + i)

	func draw(surface, transform: Transform2D) -> void:
		var ink := Finish._painter(surface)
		var vertices := transform * points
		var colors := PackedColorArray([Color("#a1a4a2")])
		if ink != null:
			ink.draw_triangles(vertices, colors, indices)
		else:
			RenderingServer.canvas_item_add_triangle_array(surface.get_canvas_item(), indices, vertices, colors)


static func wrapper_texture(item: Dictionary, style: Styles.Profile) -> Texture2D:
	var plates := STOCK.print_for(item)
	return plates.inner_pack if style.seam=="pack" and STOCK.is_inner_pack(item) else style.face_for(plates)


static func package_size(style: Styles.Profile) -> Vector2:
	var frame: Vector2 = FRAMES[style.seam]
	return frame*float(PACKAGE_LENGTH[style.seam])/maxf(frame.x,frame.y)


static func shelf_package_frame(area: Rect2, style: Styles.Profile, approach := 0.0) -> Rect2:
	if area.size.x <= 0.0 or area.size.y <= 0.0: return Rect2(area.get_center(),Vector2.ZERO)
	var carton := package_size(Styles.resolve("booster"))
	var item := package_size(style)
	var shelf_distance := maxf(carton.x/area.size.x,carton.y/area.size.y)
	var near_distance := maxf(item.x/area.size.x,item.y/area.size.y)
	var extent := item/lerpf(shelf_distance,near_distance,clampf(approach,0.0,1.0))
	return Rect2(area.get_center()-extent*0.5,extent)


static func physical_size(item: Dictionary) -> Vector2:
	if item.get("pull_tab", false):
		return Vector2(48, 77)
	if item.get("box", false):
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		return package_size(style)
	var type_id := str(item.get("type_id", ""))
	var dimensions := Regions.art_size(type_id)
	var long_edge := 61.0 if Series.layout(type_id) == "two_fer" else TICKET_LONG_EDGE
	return dimensions * long_edge / maxf(dimensions.x, dimensions.y)


static func draw(surface, item: Dictionary, bounds: Rect2, on_table: bool, still: bool, cast_shadow := true) -> Rect2:
	if item.get("pull_tab", false):
		# Pull Tabs already loads the paper with its cabinet renderer.
		if _pull_tab_paper == null:
			_pull_tab_paper = load("res://scripts/games/pull_tab_paper.gd")
		_pull_tab_paper.hand_print(surface, bounds, item)
		return bounds
	var boxed := bool(item.get("box", false))
	var dimensions := physical_size(item)
	if not boxed and not on_table: dimensions = Regions.art_size(str(item.get("type_id", "")))
	var fitted := Regions.art_frame(bounds, dimensions)
	if on_table:
		var extent := fitted.size.min(dimensions)
		fitted = Rect2(bounds.get_center() - extent * 0.5, extent)
	if boxed:
		var plates := STOCK.print_for(item)
		var style := Styles.resolve(str(item.get("product","pack")),str(item.get("series","")))
		if style.seam=="booster":
			Carton.draw(surface,fitted,style,item,plates.ink,0.0,0.0,0,plates.inner_pack)
			return fitted
		if style.seam=="bundle":
			draw_bundle(surface,style,item,fitted,fitted,int(Styles.Paper.PRODUCTS.bundle.packs),plates.ink,still)
			return fitted
		var tex := wrapper_texture(item,style)
		if cast_shadow: contact_shadow(surface,fitted,tex,1.0)
		surface.draw_texture_rect(tex,fitted,false,plates.ink)
		STOCK.stamp(surface,style.seam,item,fitted)
		Finish.wrapper(surface,item,style,fitted,still,1.0,tex)
		return fitted
	var unit := fitted.size.x / 100.0
	surface.draw_rect(Rect2(fitted.position + Vector2(1,2) * unit, fitted.size), Color(0.03,0.02,0.03,0.42))
	var type_id := str(item.get("type_id", ""))
	surface.draw_rect(fitted.grow(maxf(0.65,unit*0.55)), Color("#dfceab"))
	Background.draw_print(surface, item, fitted, Color.WHITE, on_table)
	Finish.ticket(surface,item,fitted,still)
	if item.get("condition") == "Untouched":
		if not sealed_regions.has(type_id):
			var spots: Array = []
			for region: Dictionary in Regions.layout_template(type_id):
				var bounds_uv := Regions.rect_for(region, Rect2(0, 0, 1, 1))
				if region.mask_shape == "ellipse":
					if spots.is_empty() or not spots.back() is Ellipses:
						spots.append(Ellipses.new())
					spots.back().add(bounds_uv)
				else:
					spots.append(bounds_uv)
			sealed_regions[type_id] = spots
		var to_frame := Transform2D(0.0, fitted.size, 0.0, fitted.position)
		# A Bingo card has a hundred square spots. Resolve the table's
		# painter once for the whole card. Loose prints draw on a Control.
		var painter = Finish._painter(surface)
		if painter == null:
			painter = surface
		var shine := maxf(0.5, unit * 0.32)
		for spot: Variant in sealed_regions[type_id]:
			if spot is Ellipses:
				spot.draw(painter, to_frame)
				continue
			var coating: Rect2 = to_frame * (spot as Rect2)
			painter.draw_rect(coating, Color("#a1a4a2"))
			painter.draw_line(coating.position, Vector2(coating.end.x, coating.position.y), Color("#c9ccc5"), shine)
	return fitted


static func contact_shadow(canvas, frame: Rect2, texture: Texture2D, alpha: float) -> void:
	var long_edge := maxf(frame.size.x,frame.size.y)
	for offset in [0.017,0.007]:
		var shadow := frame
		shadow.position += Vector2(0.68,1.0)*long_edge*float(offset)
		canvas.draw_texture_rect(texture,shadow,false,Color(0.035,0.045,0.05,0.20*alpha))


static func draw_on_table(canvas, item: Dictionary, at: Vector2, still: bool, board: Transform2D) -> Rect2:
	var dimensions := physical_size(item)
	if not item.get("box",false) or item.get("product","")=="booster":
		var extent := dimensions * TABLE_SCALE
		return draw(canvas,item,Rect2(at - extent * 0.5, extent),true,still)
	var world := dimensions/float(PACKAGE_LENGTH.booster)
	var center := Vector2(0.5,Carton.DEPTH*0.5)
	var x := Carton.project(center.x+world.x*0.5,center.y,0)-Carton.project(center.x-world.x*0.5,center.y,0)
	var y := Carton.project(center.x,center.y+world.y*0.5,0)-Carton.project(center.x,center.y-world.y*0.5,0)
	var screen_units := Vector2(1.0,550.0/712.0) * float(PACKAGE_LENGTH.booster) * TABLE_SCALE
	var pose := Transform2D(x*screen_units/dimensions.x,y*screen_units/dimensions.y,at)
	var local := Rect2(-dimensions*0.5,dimensions)
	canvas.draw_set_transform_matrix(board*pose)
	draw(canvas,item,local,false,still)
	canvas.draw_set_transform_matrix(board)
	return pose*local


static func bundle_slot(index: int, open := 0.0, side := 0) -> Rect2:
	var slot := Rect2((17.0+307.0*index)/640.0,3.0/567.0,300.0/640.0,554.0/567.0)
	var spread := smoothstep(0.45,0.96,open)*(2*index-1)
	slot.position += Vector2(0.052,-side*0.048)*spread
	return slot


static func draw_bundle(c, style: Styles.Profile, item: Dictionary, frame: Rect2, sleeve: Rect2, remaining: int, ink: Color, still: bool, open := 0.0, side := 0) -> void:
	var plates := STOCK.print_for(item)
	var capacity := int(Styles.Paper.PRODUCTS.bundle.packs)
	var printed := item.merged({"inner_pack":true},true)
	for i in range(maxi(0,capacity-remaining),capacity):
		var region := bundle_slot(i,open,side)
		var packet := Rect2(frame.position+frame.size*region.position,frame.size*region.size)
		contact_shadow(c,packet,plates.inner_pack,ink.a)
		c.draw_texture_rect(plates.inner_pack,packet,false,ink)
		STOCK.stamp(c,"pack",printed,packet,ink.a)
	var flex := 0.0 if still else sin(PI*open)
	if flex>0.0001:
		var pivot := sleeve.position+sleeve.size*Vector2(0.50,0.62)
		var pinch := Transform2D(-side*0.065*flex,Vector2(1.0-0.035*flex,1.0+0.025*flex),0,pivot)
		c.draw_set_transform_matrix(pinch.translated_local(-pivot))
	draw_sleeve_front(c, style, item, sleeve, ink, still)
	if flex>0.0001: c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_sleeve_front(c, style: Styles.Profile, item: Dictionary, sleeve: Rect2, ink: Color, still: bool) -> void:
	var cover := style.face_for(STOCK.print_for(item))
	contact_shadow(c,sleeve,cover,ink.a)
	c.draw_texture_rect(cover,sleeve,false,ink)
	STOCK.stamp(c,"bundle",item,sleeve,ink.a)
	Finish.wrapper(c,item,style,sleeve,still,ink.a,cover)
