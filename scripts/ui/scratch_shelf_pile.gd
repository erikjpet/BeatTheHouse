extends RefCounted

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")

const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const HEIGHT := 126.0
const MARGIN := 4.0
const COLUMN_GAP := 2.0
const PACK_EDGE := 0.13
const BUNDLE_SPINE := 0.23
const BUNDLE_SIDE := 0.46
const BOX := preload("res://assets/art/scratch_tickets/ticket_file_box.webp")
const ENVELOPE := preload("res://assets/art/items/cashout_envelope.png")
const ALTERNATE_ENVELOPE := preload("res://assets/art/items/alternate/cashout_envelope.png")
const SECTION_NAMES := {"booster":"Boxes", "bundle":"Bundles", "pack":"Packs", "other":"Bags"}

var items: Array
# Buttons and room picks use the original inventory slot, including after regrouping.
var frames: Array[Rect2] = []
var sections := {}
var section_spans := {}
var exposed_end := PackedByteArray()
var width := 0.0


func _init(stock: Array = []) -> void:
	items = stock
	frames.resize(stock.size()+1)
	exposed_end.resize(frames.size())
	var file_size := BOX.get_size()*(101.0/BOX.get_width())
	frames[0] = Rect2(Vector2(MARGIN,HEIGHT-file_size.y),file_size)
	width = frames[0].end.x
	for i in stock.size():
		var kind := str(stock[i].get("product",""))
		if not SECTION_NAMES.has(kind): kind = "other"
		if not sections.has(kind): sections[kind] = []
		sections[kind].append(i+1)
	for kind: String in SECTION_NAMES:
		if not sections.has(kind): continue
		width += MARGIN
		var start := width
		var slots: Array = sections[kind]
		if kind == "other":
			_stack(slots,Vector2(59,14),3.0)
		else:
			var paper := Art.package_size(Art.Styles.resolve(kind))
			match kind:
				"booster":
					_stack(slots,Vector2(paper.x,paper.x*(Art.Carton.RIM+Art.Carton.PAPER)),paper.y*0.21)
				"bundle":
					_stand_bundles(slots,paper)
				"pack":
					_stack(slots,Vector2(paper.y,paper.y*PACK_EDGE),paper.x*0.54)
		section_spans[kind] = Vector2(start,width)
	width += MARGIN


func _stack(slots: Array, edge: Vector2, lid_height: float) -> void:
	# Only the top item exposes its lid or foil face. Every lower copy keeps
	# a selectable front edge. Fill the height before taking more shelf.
	var capacity := maxi(1,floori((HEIGHT-lid_height)/edge.y))
	for i in slots.size():
		var layer := i%capacity
		var slot: int = slots[i]
		var top := layer == capacity-1 or i == slots.size()-1
		var bottom := HEIGHT-layer*edge.y
		var height := edge.y+(lid_height if top else 0.0)
		frames[slot] = Rect2(width,bottom-height,edge.x,height)
		if top:
			exposed_end[slot] = 1
			width += edge.x
			if i < slots.size()-1: width += COLUMN_GAP


func _stand_bundles(slots: Array, paper: Vector2) -> void:
	# Stand the sleeves on the same shelf line, like records in a bin. Seen
	# from the side, only the end bundle shows the broad side of its band.
	var spine := paper.x*BUNDLE_SPINE
	for i in slots.size():
		var last := i == slots.size()-1
		var breadth := spine+(paper.x*BUNDLE_SIDE if last else 0.0)
		var slot: int = slots[i]
		frames[slot] = Rect2(width,HEIGHT-paper.y,breadth,paper.y)
		exposed_end[slot] = int(last)
		width += breadth


func frame(slot: int, area: Rect2, zoom: float) -> Rect2:
	var rect := frames[slot]
	return Rect2(Vector2(area.position.x,area.end.y-HEIGHT*zoom)+rect.position*zoom,rect.size*zoom)


func slot_at(point: Vector2, area: Rect2, zoom: float) -> int:
	for slot in frames.size():
		if frame(slot,area,zoom).has_point(point): return slot
	return -1


static func label(bag: Dictionary) -> String:
	var name := Art.Styles.Paper.wrapper_name(bag)
	if bag.get("guaranteed_foil",false): name += " · guaranteed foil"
	return "%s  #%s" % [name,bag.instance_id]


func draw(canvas: CanvasItem, area: Rect2, zoom: float, selected := -1, hover := -1) -> void:
	canvas.draw_texture_rect(BOX,frame(0,area,zoom),false)
	for i in items.size():
		var rect := frame(i+1,area,zoom)
		var bag: Dictionary = items[i]
		var top := exposed_end[i+1] != 0
		match str(bag.get("product","")):
			"booster": _carton(canvas,rect,bag,zoom,top)
			"bundle": _bundle(canvas,rect,bag,zoom,top)
			"pack": _pack(canvas,rect,bag,zoom,top)
			_: _region(canvas,ALTERNATE_ENVELOPE if ItemIconArt.enabled else ENVELOPE,rect,Rect2(0.12,0.12,0.76,0.76))
	for slot: int in [selected,hover]:
		if slot >= 0 and slot < frames.size():
			var ink := Color("#f9d579") if slot == selected else Color("#fff0d1")
			canvas.draw_rect(frame(slot,area,zoom).grow(-0.5),ink,false,2)


func draw_labels(canvas: CanvasItem, fascia: Rect2, zoom: float) -> void:
	var font := Style.DISPLAY_FONT
	for kind: String in section_spans:
		var span: Vector2 = section_spans[kind]
		var room := (span.y-span.x)*zoom-2
		var caption := "%s · %d" % [SECTION_NAMES[kind],sections[kind].size()]
		if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+8 > room:
			caption = SECTION_NAMES[kind]
		var breadth := minf(room,font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+8)
		var tag := Rect2(fascia.position+Vector2(span.x*zoom+1,0),Vector2(breadth,fascia.size.y))
		canvas.draw_rect(tag,Color("#dbca9e"))
		var baseline := tag.get_center().y+(font.get_ascent(12)-font.get_descent(12))*0.5
		canvas.draw_string(font,Vector2(tag.position.x,baseline),caption,HORIZONTAL_ALIGNMENT_CENTER,breadth,12,Color("#322a22"))


static func _region(c: CanvasItem, texture: Texture2D, rect: Rect2, uv: Rect2, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(texture,rect,Rect2(uv.position*texture.get_size(),uv.size*texture.get_size()),tint)


static func _lid(c: CanvasItem, rect: Rect2, inset: float, texture: Texture2D, uv: PackedVector2Array, tint: Color) -> void:
	var points := PackedVector2Array([rect.position+Vector2(inset,0),Vector2(rect.end.x,rect.position.y),
		rect.end-Vector2(inset,0),Vector2(rect.position.x,rect.end.y)])
	c.draw_colored_polygon(points,tint,uv,texture)


static func _carton(c: CanvasItem, rect: Rect2, bag: Dictionary, unit: float, top: bool) -> void:
	var plates := Art.STOCK.print_for(bag)
	var face := rect
	if top:
		var depth := rect.size.y-rect.size.x*(Art.Carton.RIM+Art.Carton.PAPER)
		var deck := Rect2(rect.position,Vector2(rect.size.x,depth))
		_lid(c,deck,4*unit,plates.lid,PackedVector2Array([Vector2(0.01,0.06),Vector2(0.99,0.06),Vector2(0.99,0.69),Vector2(0.01,0.69)]),plates.ink)
		face.position.y += depth
		face.size.y -= depth
	face.size.x -= 4*unit
	_region(c,Art.STOCK.base_wrap,face,Rect2(0,0,0.29,1),plates.ink)
	var side := Rect2(face.end.x,face.position.y,4*unit,face.size.y)
	c.draw_rect(side,Color("#282936"))
	var rim := Rect2(face.position,Vector2(face.size.x,face.size.y*0.18))
	_region(c,Art.STOCK.lid_wrap,rim,Rect2(0,0,0.29,1))
	var issue: Texture2D = Art.STOCK.collections.get(bag.get("series","roadside"),Art.STOCK.collections.roadside)
	c.draw_texture_rect(issue,Art.Regions.art_frame(Rect2(face.position+face.size*Vector2(0.04,0.28),face.size*Vector2(0.57,0.58)),issue.get_size()),false)
	var edition: Texture2D = Art.STOCK.edition_slip(bag)
	if edition != null:
		c.draw_texture_rect(edition,Art.Regions.art_frame(Rect2(face.position+face.size*Vector2(0.67,0.28),face.size*Vector2(0.27,0.56)),edition.get_size()),false)


static func _bundle(c: CanvasItem, rect: Rect2, bag: Dictionary, unit: float, end: bool) -> void:
	var plates := Art.STOCK.print_for(bag)
	var trim := rect.size.y*0.13
	var side_width := rect.size.x*BUNDLE_SPINE/(BUNDLE_SPINE+BUNDLE_SIDE) if end else rect.size.x
	var spine := Rect2(rect.position+Vector2(unit,0),Vector2(side_width-2*unit,rect.size.y))
	# Two crimped foil ends peek out of each paper sleeve.
	for n in 2:
		var foil := Rect2(spine.position+Vector2(n*spine.size.x*0.5,n*unit),Vector2(spine.size.x*0.48,trim*1.4))
		_region(c,plates.inner_pack,foil,Rect2(0.08,0.0,0.84,0.11),plates.ink)
	var sleeve := Rect2(spine.position+Vector2(0,trim),spine.size-Vector2(0,trim))
	_region(c,plates.sleeve,sleeve,Rect2(0.64,0.36,0.21,0.61),plates.ink.darkened(0.13))
	var issue: Texture2D = Art.STOCK.collections.get(bag.get("series","roadside"),Art.STOCK.collections.roadside)
	var badge := Rect2(sleeve.position+Vector2(0,sleeve.size.y*0.19),Vector2(sleeve.size.x,sleeve.size.x))
	_region(c,issue,badge,Rect2(0.015,0.04,0.22,0.91))
	if end:
		var front := Rect2(rect.position+Vector2(side_width,trim*0.46),Vector2(rect.size.x-side_width,rect.size.y-trim*0.46))
		_region(c,plates.inner_pack,front,Rect2(0.04,0,0.92,0.64),plates.ink)
		var band := Rect2(front.position+Vector2(0,trim),front.size-Vector2(0,trim))
		_region(c,plates.sleeve,band,Rect2(0.02,0.34,0.94,0.65),plates.ink)


static func _pack(c: CanvasItem, rect: Rect2, bag: Dictionary, unit: float, top: bool) -> void:
	var style := Art.Styles.resolve("pack",bag.get("series",""))
	var texture := Art.wrapper_texture(bag,style)
	var ink := Art.STOCK.print_for(bag).ink
	var edge := rect
	if top:
		var depth := rect.size.y-rect.size.x*PACK_EDGE
		_lid(c,Rect2(rect.position,Vector2(rect.size.x,depth)),2*unit,texture,
			PackedVector2Array([Vector2(0.08,0.99),Vector2(0.08,0.01),Vector2(0.82,0.01),Vector2(0.82,0.99)]),ink)
		edge.position.y += depth
		edge.size.y -= depth
	_region(c,texture,edge,Rect2(0.01,0.09,0.98,0.21),ink)
	var metal := Color("#f5c965") if bag.get("guaranteed_foil",false) else Color("#c5bba2")
	for x: float in [edge.position.x,edge.end.x-3*unit]:
		c.draw_rect(Rect2(x,edge.position.y,3*unit,edge.size.y),metal)
	c.draw_line(Vector2(edge.position.x,edge.end.y),edge.end,Color("#39312d"),maxf(0.4,unit))
