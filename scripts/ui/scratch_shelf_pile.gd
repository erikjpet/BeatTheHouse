extends RefCounted

const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const HEIGHT := 126.0
const MARGIN := 5.0
const BOX := preload("res://assets/art/scratch_tickets/ticket_file_box.webp")
const ENVELOPE := preload("res://assets/art/items/cashout_envelope.png")

var items: Array
# Slot zero is the ticket file. Other slots follow acquisition order.
var frames: Array[Rect2] = []
var width := 0.0


class Ledge:
	var space: Rect2
	var occupied := false

	func _init(rect: Rect2) -> void:
		space = rect


func _init(stock: Array = []) -> void:
	items = stock
	frames.resize(stock.size()+1)
	var file_size := BOX.get_size()*(101.0/BOX.get_width())
	frames[0] = Rect2(Vector2(MARGIN,HEIGHT-file_size.y),file_size)
	width = frames[0].end.x+10.0
	var ledges := {"booster":[], "bundle":[], "pack":[], "other":[]}
	var sizes := {}
	for kind: String in ledges: sizes[kind] = _spine_size(kind)
	for i in stock.size():
		var kind := str(stock[i].get("product",""))
		if not sizes.has(kind): kind = "other"
		var footprint: Vector2 = sizes[kind]
		var options: Array = ledges[kind]
		while not options.is_empty() and options.back().occupied: options.pop_back()
		var space := Rect2(width,0,footprint.x,HEIGHT)
		if options.is_empty():
			width += footprint.x+3.0
		else:
			var ledge: Ledge = options.pop_back()
			ledge.occupied = true
			space = ledge.space
		frames[i+1] = Rect2(space.position.x,HEIGHT-space.position.y-footprint.y,footprint.x,footprint.y)
		_offer_ledge(Rect2(space.position+Vector2(0,footprint.y),Vector2(footprint.x,space.size.y-footprint.y)),ledges,sizes)
		_offer_ledge(Rect2(space.position+Vector2(footprint.x,0),space.size-Vector2(footprint.x,0)),ledges,sizes)
	width += MARGIN


static func _offer_ledge(space: Rect2, ledges: Dictionary, sizes: Dictionary) -> void:
	# Only index supported space. A pair of packs can share a carton lid,
	# and a later purchase can fill a gap without moving the earlier stock.
	var ledge := Ledge.new(space)
	for kind: String in sizes:
		var item: Vector2 = sizes[kind]
		if space.size.x+0.001 >= item.x and space.size.y+0.001 >= item.y:
			ledges[kind].append(ledge)


static func _spine_size(kind: String) -> Vector2:
	if kind == "other": return Vector2(59,17)
	var flat := Art.package_size(Art.Styles.resolve(kind))
	var length := maxf(flat.x,flat.y)
	var depth := minf(flat.x,flat.y)
	# Lay each wrapper on its long edge in the same low-angle shelf view.
	var thickness := 0.055 if kind == "pack" else 0.12
	if kind == "booster": thickness = Art.Carton.RIM+Art.Carton.PAPER
	return Vector2(length,length*thickness+depth*0.22)


func frame(slot: int, area: Rect2, zoom: float) -> Rect2:
	var rect := frames[slot]
	return Rect2(Vector2(area.position.x,area.end.y-HEIGHT*zoom)+rect.position*zoom,rect.size*zoom)


func slot_at(point: Vector2, area: Rect2, zoom: float) -> int:
	for slot in frames.size():
		if frame(slot,area,zoom).has_point(point): return slot
	return -1


static func label(bag: Dictionary) -> String:
	var name := str(bag.get("display_name","Collection bag"))
	if bag.get("guaranteed_foil",false): name += " · guaranteed foil"
	return "%s  #%s" % [name,bag.instance_id]


func draw(canvas: CanvasItem, area: Rect2, zoom: float, selected := -1, hover := -1) -> void:
	canvas.draw_texture_rect(BOX,frame(0,area,zoom),false)
	for i in items.size():
		var rect := frame(i+1,area,zoom)
		var bag: Dictionary = items[i]
		var kind := str(bag.get("product",""))
		if Art.Styles.Paper.PRODUCTS.has(kind):
			_draw_wrapper(canvas,rect,bag,kind,zoom)
		else:
			canvas.draw_texture_rect_region(ENVELOPE,rect,Rect2(ENVELOPE.get_size()*0.12,ENVELOPE.get_size()*0.76))
	for slot: int in [selected,hover]:
		if slot >= 0 and slot < frames.size():
			var ink := Color("#f9d579") if slot == selected else Color("#fff0d1")
			canvas.draw_rect(frame(slot,area,zoom).grow(-0.5),ink,false,2)


static func _draw_wrapper(c: CanvasItem, rect: Rect2, bag: Dictionary, kind: String, unit: float) -> void:
	var style := Art.Styles.resolve(kind,bag.get("series",""))
	var plates := Art.STOCK.print_for(bag)
	var print_face := Art.wrapper_texture(bag,style)
	var carton := kind == "booster"
	var bundle := kind == "bundle"
	var lip := rect.size.y*(0.23 if carton else 0.33)
	var inset := unit*(4.0 if carton else 2.0)
	var face := Rect2(rect.position+Vector2(0,lip),rect.size-Vector2(inset,lip))
	var rise := Vector2(inset,-lip)
	var a := face.position
	var b := Vector2(face.end.x,face.position.y)
	var uv := PackedVector2Array([Vector2(0.02,0.48),Vector2(0.98,0.48),Vector2(0.98,0.66),Vector2(0.02,0.66)])
	c.draw_colored_polygon(PackedVector2Array([a+rise,b+rise,b,a]),plates.ink.lightened(0.16),uv,print_face)
	c.draw_colored_polygon(PackedVector2Array([b,b+rise,rect.end-Vector2(0,lip),face.end]),Art.Series.tint(bag).darkened(0.62))
	if carton:
		var wrap := Art.STOCK.base_wrap
		c.draw_texture_rect_region(wrap,face,Rect2(Vector2.ZERO,wrap.get_size()*Vector2(0.29,1)),plates.ink)
		var issue: Texture2D = Art.STOCK.collections.get(bag.get("series","roadside"),Art.STOCK.collections.roadside)
		var plate := Art.Regions.art_frame(Rect2(face.position+face.size*Vector2(0.05,0.12),face.size*Vector2(0.59,0.72)),issue.get_size())
		c.draw_texture_rect(issue,plate,false)
	else:
		var band := Rect2(0.015,0.38,0.965,0.37) if bundle else Rect2(0.04,0.10,0.92,0.16)
		c.draw_texture_rect_region(print_face,face,Rect2(band.position*print_face.get_size(),band.size*print_face.get_size()),plates.ink)
	var binding := face
	binding.size.y *= 0.19 if carton else 0.16
	binding.position.y = face.end.y-binding.size.y
	if carton:
		c.draw_texture_rect(Art.STOCK.lid_wrap,binding,false)
	elif bundle:
		c.draw_rect(binding,Color("#aa9971"))
		c.draw_line(binding.position,binding.position+Vector2(binding.size.x,0),Color("#423629"),maxf(0.5,unit))
	else:
		for edge: float in [face.position.x,face.end.x-3*unit]:
			c.draw_rect(Rect2(edge,face.position.y,3*unit,face.size.y),Color("#b9a37b"))
	var edition: Texture2D = Art.STOCK.editions.get(bag.get("edition","Original"),Art.STOCK.editions.Original)
	var tab := Art.Regions.art_frame(Rect2(face.position+face.size*Vector2(0.68,0.22),face.size*Vector2(0.26,0.56)),edition.get_size())
	c.draw_texture_rect(edition,tab,false)
