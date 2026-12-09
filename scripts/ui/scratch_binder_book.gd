extends Control

const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const STOCK := preload("res://assets/art/scratch_tickets/binder_stock.webp")
const CLOTH := preload("res://assets/art/scratch_tickets/binder_cloth.webp")
const EDGE := Color("#928165")
const THREAD := Color("#a19466")
const COVER := Color("#24362d")
const BRASS := Color("#b89552")
const POCKET_MARGIN := Vector2(22,23)
const EDGE_ON := 1.0

var single_page := false
var compact_foil := false
var openness := 1.0
var motion: Tween
var pages: Array[Control] = []
var hinge := Vector2.ZERO
var extent := Vector2.ZERO
var sheet_width := 0.0
var cover_width := 0.0
var cover_raise := 0.0
var sheet := Node2D.new()
var fixed_page := Node2D.new()
var standard_page := Node2D.new()
var board := Node2D.new()
var hardware := Node2D.new()
var folio: StyleBoxFlat
var backing: StyleBoxFlat


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	folio = Style.plate(Color("#d9c69e"), EDGE, 0)
	folio.set_corner_radius_all(8)
	backing = Style.plate(COVER,Color("#70806b"),0)
	backing.set_corner_radius_all(9)
	add_child(fixed_page)
	add_child(board)
	add_child(sheet)
	add_child(standard_page)
	add_child(hardware)
	fixed_page.z_index = 1
	sheet.z_index = 4
	standard_page.z_index = 5
	hardware.z_index = 8
	board.draw.connect(_draw_cover)
	sheet.draw.connect(_draw_sheet)
	hardware.draw.connect(_draw_spine)
	resized.connect(_layout)


func set_pages(standard: Control, foil: Control) -> void:
	pages.assign([standard,foil])
	standard_page.add_child(standard)
	fixed_page.add_child(foil)
	_layout()


func set_single_page(enabled: bool, foil: bool) -> void:
	if single_page == enabled and compact_foil == foil: return
	single_page = enabled
	compact_foil = foil
	_layout()


func _layout() -> void:
	var width := minf(size.x-18,1100.0)
	extent = Vector2(maxf(0,minf(width,570.0) if single_page else (width-20.0)*0.5),maxf(0,size.y-39.0))
	for page in pages:
		page.position = POCKET_MARGIN
		page.size = (extent-POCKET_MARGIN*2).max(Vector2.ZERO)
	_set_open(openness)


func play(opening: bool, still: bool, done: Callable = Callable()) -> void:
	if motion: motion.kill()
	var end := 1.0 if opening else 0.0
	if still:
		_set_open(end)
		if done.is_valid(): done.call()
		return
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_set_open,openness,end,0.60 if opening else 0.48)
	if done.is_valid(): motion.tween_callback(done)


func _set_open(value: float) -> void:
	openness = value
	if extent.x <= 0 or extent.y <= 0: return
	var cover_angle := smoothstep(0.0,0.88,value)*PI
	var sheet_angle := smoothstep(0.12,1.0,value)*PI
	cover_width = cos(cover_angle)*(extent.x+6.0)
	sheet_width = cos(sheet_angle)*extent.x
	hinge = Vector2((size.x-extent.x)*0.5,23.0+(1.0-value)*6.0)
	if not single_page:
		# Centre the projected book as its silhouette grows instead of
		# sliding a fully swung cover off the desk.
		var left_extent := clampf(maxf(-cover_width,-sheet_width),0,extent.x)
		hinge.x += left_extent*0.5
	if single_page:
		# The facing leaf folds behind the spine in the compact view.
		cover_width = maxf(cover_width,-9.0)
		sheet_width = maxf(sheet_width,-6.0)
	cover_raise = sin(cover_angle)*minf(20.0,extent.y*0.065)
	var sheet_raise := sin(sheet_angle)*minf(18.0,extent.y*0.055)
	fixed_page.position = hinge
	board.position = hinge
	# The cover is above the sheets when facing up. Its liner goes behind
	# them once it crosses the spine. The silhouette is edge-on at the swap.
	board.z_index = 12 if cover_width >= 0 else 2
	var span := maxf(absf(sheet_width),EDGE_ON)
	var tilt := sheet_raise/extent.x if sheet_width < 0 else -sheet_raise/extent.x
	var origin := hinge+Vector2(sheet_width,-sheet_raise) if sheet_width < 0 else hinge
	sheet.transform = Transform2D(Vector2(span/extent.x,tilt),Vector2.DOWN,origin)
	standard_page.z_index = 1 if single_page else 5
	standard_page.transform = Transform2D(0,hinge) if single_page else sheet.transform
	hardware.position = hinge
	var stationary := openness >= 1.0
	if not pages.is_empty():
		pages[0].visible = not compact_foil if single_page else sheet_width < -EDGE_ON
		pages[1].visible = not single_page or compact_foil
		for page in pages:
			page.process_mode = PROCESS_MODE_INHERIT if stationary else PROCESS_MODE_DISABLED
	queue_redraw()
	for layer in [sheet,board,hardware]: layer.queue_redraw()


func _draw() -> void:
	if extent.x <= 0 or extent.y <= 0: return
	var reach := maxf(0,maxf(-cover_width,-sheet_width))
	var shadow := Rect2(hinge+Vector2(-reach+4,9),Vector2(reach+extent.x,extent.y))
	for blur in [12,7,3]:
		draw_rect(shadow.grow(blur),Color(0.02,0.035,0.029,0.11))
	var right := Rect2(hinge,extent)
	draw_style_box(backing,right.grow(7))
	draw_texture_rect(CLOTH,right.grow(5),true)
	_draw_paper(self,right,true)


func _draw_paper(canvas: CanvasItem, rect: Rect2, seam_left: bool) -> void:
	canvas.draw_style_box(folio,rect)
	canvas.draw_texture_rect(STOCK,rect.grow(-5),true)
	for y in [rect.end.y-4,rect.end.y-2]:
		canvas.draw_line(Vector2(rect.position.x+9,y),Vector2(rect.end.x-9,y),EDGE,1)
	canvas.draw_rect(rect.grow(-13),Color("#a5916649"),false,1)
	var seam_x := rect.position.x if seam_left else rect.end.x-13
	var seam_top := Vector2(seam_x,rect.position.y+5)
	var seam_bottom := Vector2(seam_x+13,rect.end.y-5)
	var dark := Color("#604d2b53")
	var light := Color(dark,0.0)
	var left := dark if seam_left else light
	var right := light if seam_left else dark
	canvas.draw_polygon(PackedVector2Array([seam_top,Vector2(seam_bottom.x,seam_top.y),seam_bottom,Vector2(seam_top.x,seam_bottom.y)]),PackedColorArray([left,right,right,left]))


func _draw_spine() -> void:
	if extent.y <= 0: return
	hardware.draw_rect(Rect2(-6,-6,12,extent.y+12),Color("#25342a"))
	hardware.draw_line(Vector2(0,-5),Vector2(0,extent.y+5),Color("#83907a"),1)
	for ratio in [0.19,0.50,0.81]:
		var center := Vector2(0,extent.y*ratio)
		for side in [-1,1]:
			hardware.draw_circle(center+Vector2(10*side,1),4,Color("#604d30"),true,-1,true)
		hardware.draw_line(center+Vector2(-10,1),center+Vector2(10,1),Color("#4d3825"),5,true)
		hardware.draw_line(center+Vector2(-10,-1),center+Vector2(10,-1),BRASS,3,true)
		hardware.draw_line(center+Vector2(-7,-2),center+Vector2(7,-2),Color("#e3c983"),1,true)


func _draw_cover() -> void:
	if extent.x <= 0 or extent.y <= 0: return
	if absf(cover_width) < EDGE_ON:
		board.draw_line(Vector2(0,-5),Vector2(0,extent.y+6),EDGE,3,true)
		return
	var front := cover_width > 0
	var edge := Vector2(cover_width,-cover_raise)
	var top := Vector2(0,-6)
	var hem := Vector2(0,extent.y+12)
	var turn := PackedVector2Array([top,top+edge,top+edge+hem,top+hem])
	var thickness := Vector2(0,4)
	board.draw_colored_polygon(PackedVector2Array([turn[2],turn[3],turn[3]+thickness,turn[2]+thickness]),Color("#13251e"))
	var tiles := (extent+Vector2(6,12))/CLOTH.get_size()
	var uv := PackedVector2Array([Vector2.ZERO,Vector2(tiles.x,0),tiles,Vector2(0,tiles.y)])
	var cloth_color := Color.WHITE if front else Color("#b8c5ad")
	board.draw_polygon(turn,PackedColorArray([cloth_color]),uv,CLOTH)
	board.draw_polyline(PackedVector2Array([turn[0],turn[1],turn[2],turn[3],turn[0]]),EDGE,2,true)
	if not front: return
	var center := (turn[0]+turn[2])*0.5
	var border := turn.duplicate()
	for i in border.size(): border[i] = border[i].lerp(center,0.10)
	border.append(border[0])
	board.draw_polyline(border,THREAD,1,true)
	for i in 4:
		var corner := turn[i]
		board.draw_colored_polygon(PackedVector2Array([corner,corner.lerp(turn[(i+1)%4],0.055),corner.lerp(turn[posmod(i-1,4)],0.055)]),BRASS)
	_draw_cover_label(center)


func _draw_cover_label(center: Vector2) -> void:
	# Keep the stamping on the same plane as the cloth as it turns.
	board.draw_set_transform_matrix(Transform2D(
		Vector2(cover_width/extent.x,-cover_raise/extent.x),Vector2.DOWN,center))
	var ink := Color("#e9cf91")
	var font := Style.DISPLAY_FONT
	var label_size := clampi(roundi(extent.x*0.077),13,34)
	var x := -extent.x*0.5
	board.draw_string(font,Vector2(x,-9),"Master Set",HORIZONTAL_ALIGNMENT_CENTER,extent.x,label_size,ink)
	board.draw_line(Vector2(-extent.x*0.24,2),Vector2(extent.x*0.24,2),ink,1,true)
	board.draw_string(font,Vector2(x,23),"LOTTERY TICKET COLLECTION",HORIZONTAL_ALIGNMENT_CENTER,extent.x,clampi(floori(label_size*0.5),9,15),ink)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_sheet() -> void:
	if extent.x <= 0 or extent.y <= 0: return
	if single_page and sheet_width < 0: return
	if absf(sheet_width) <= EDGE_ON:
		sheet.draw_line(Vector2.ZERO,Vector2(0,extent.y),EDGE,2,true)
		return
	_draw_paper(sheet,Rect2(Vector2.ZERO,extent),sheet_width > 0)
