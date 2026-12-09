extends Control

const Style := preload("res://scripts/ui/scratch_collection_style.gd")
const STOCK := preload("res://assets/art/scratch_tickets/binder_stock.webp")
const CLOTH := preload("res://assets/art/scratch_tickets/binder_cloth.webp")
const EDGE := Color("#928165")
const THREAD := Color("#a19466")
const COVER := Color("#24362d")
const BRASS := Color("#b89552")
const POCKET_MARGIN := Vector2(22, 23)

var single_page := false
var openness := 1.0
var motion: Tween
var pages: Array[Control] = []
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
	resized.connect(_layout)


func set_pages(standard: Control, foil: Control) -> void:
	pages.assign([standard, foil])
	_layout()


func set_single_page(enabled: bool, foil: bool) -> void:
	single_page = enabled
	if pages.is_empty(): return
	pages[0].visible = not enabled or not foil
	pages[1].visible = not enabled or foil
	_layout()


func _page_extent() -> Vector2:
	var width := minf(size.x-18, 1100.0)
	return Vector2(maxf(0,(width-20.0)*0.5 if not single_page else minf(width,570.0)),maxf(0,size.y-39.0))


func _spine() -> Vector2:
	return Vector2(size.x*0.5-(_page_extent().x*0.5 if single_page else 0),23.0)


func _layout() -> void:
	var extent := _page_extent()
	var spine := _spine()
	for i in pages.size():
		var page := pages[i]
		page.position = spine + Vector2(-extent.x if not single_page and i==0 else 0,0) + POCKET_MARGIN
		page.size = (extent-POCKET_MARGIN*2).max(Vector2.ZERO)
	queue_redraw()


func play(opening: bool, still: bool, done: Callable = Callable()) -> void:
	if motion: motion.kill()
	var end := 1.0 if opening else 0.0
	if still:
		_set_open(end)
		if done.is_valid(): done.call()
		return
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_set_open,openness,end,0.56 if opening else 0.43)
	if done.is_valid(): motion.tween_callback(done)


func _set_open(value: float) -> void:
	openness = value
	var ink := smoothstep(0.63,0.97,value)
	for page in pages: page.modulate.a = ink
	# Input follows the paper spread, so hidden pockets can't be activated.
	if openness < 1.0:
		for page in pages: page.process_mode = PROCESS_MODE_DISABLED
	else:
		for page in pages: page.process_mode = PROCESS_MODE_INHERIT
	queue_redraw()


func _draw() -> void:
	var extent := _page_extent()
	if extent.x <= 0 or extent.y <= 0: return
	var spine := _spine()
	var theta := openness*PI
	var rise := sin(theta)
	spine.x -= (1.0-openness)*extent.x*0.5 if not single_page else 0.0
	spine.y += (1.0-openness)*6.0
	var reach := -cos(theta)*extent.x
	var right := Rect2(spine,extent)
	var back_width := maxf(0,reach)
	var shadow := Rect2(spine-Vector2(back_width,0),Vector2(back_width+extent.x,extent.y))
	for width in [12,7,3]:
		draw_rect(Rect2(shadow.position-Vector2.ONE*width+Vector2(4,9),shadow.size+Vector2.ONE*width*2),Color(0.02,0.035,0.029,0.11))
	_backing(right.grow(7))
	_paper(right)
	if not single_page and back_width > 2:
		var left := Rect2(spine-Vector2(back_width,0),Vector2(back_width,extent.y))
		_backing(left.grow(7))
		if openness > 0.75: _paper(left)
	_draw_spine(spine,extent.y)
	if openness < 1.0:
		if absf(reach)>1.5: _cover(spine,extent,reach,rise)
		if rise>0.01: _paper_turn(spine,extent,rise)


func _backing(rect: Rect2) -> void:
	draw_style_box(backing,rect)
	draw_texture_rect(CLOTH,rect.grow(-2),true,Color(1,1,1,0.64))


func _paper(rect: Rect2) -> void:
	draw_style_box(folio,rect)
	draw_texture_rect(STOCK,rect.grow(-5),true)
	var edge_y := rect.end.y-4
	for y in [edge_y,edge_y+2]:
		draw_line(Vector2(rect.position.x+9,y),Vector2(rect.end.x-9,y),EDGE,1)
	draw_rect(rect.grow(-13),Color("#a5916649"),false,1)
	var seam_x := rect.position.x if rect.position.x >= _spine().x-10 else rect.end.x-13
	var seam := Rect2(seam_x,rect.position.y+5,13,rect.size.y-10)
	_shade(seam,Color("#604d2b53"),Color("#7c663000"),seam_x==rect.position.x)


func _shade(rect: Rect2, dark: Color, light: Color, from_left: bool) -> void:
	var left := dark if from_left else light
	var right := light if from_left else dark
	draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([left,right,right,left]))


func _draw_spine(spine: Vector2, height: float) -> void:
	draw_rect(Rect2(spine-Vector2(6,6),Vector2(12,height+12)),Color("#25342a"))
	draw_line(spine-Vector2(0,5),spine+Vector2(0,height+5),Color("#83907a"),1)
	for ratio in [0.19,0.50,0.81]:
		var center := spine+Vector2(0,height*ratio)
		for side in [-1,1]:
			draw_circle(center+Vector2(10*side,1),4,Color("#604d30"),true,-1,true)
		draw_line(center+Vector2(-10,1),center+Vector2(10,1),Color("#4d3825"),5,true)
		draw_line(center+Vector2(-10,-1),center+Vector2(10,-1),BRASS,3,true)
		draw_line(center+Vector2(-7,-2),center+Vector2(7,-2),Color("#e3c983"),1,true)


func _cover(spine: Vector2, extent: Vector2, reach: float, lift: float) -> void:
	var front := reach < 0
	var edge := Vector2(-reach*(0.20 if single_page and not front else 1.0),-lift*minf(25.0,extent.y*0.08))
	var origin := spine+Vector2(0,-5)
	var bottom := Vector2(0,extent.y+10)
	var turn := PackedVector2Array([origin,origin+edge,origin+edge+bottom*(1.0-lift*0.08),origin+bottom])
	var shade := Color(0.74,0.80,0.70).lerp(Color.WHITE,1.0-lift)
	draw_colored_polygon(turn, COVER)
	var uv := _tile_coordinates(extent,CLOTH)
	draw_polygon(turn,PackedColorArray([shade]),uv,CLOTH)
	draw_polyline(PackedVector2Array([turn[0],turn[1],turn[2],turn[3],turn[0]]),EDGE,2,true)
	var border := turn.duplicate()
	var center := (turn[0]+turn[2])*0.5
	for i in border.size(): border[i] = border[i].lerp(center,0.10)
	border.append(border[0])
	draw_polyline(border,THREAD,1,true)
	for i in 4:
		var corner := turn[i]
		var next := turn[(i+1)%4]
		var previous := turn[posmod(i-1,4)]
		draw_colored_polygon(PackedVector2Array([corner,corner.lerp(next,0.055),corner.lerp(previous,0.055)]),BRASS)
	if not front or openness>0.36: return
	var width := absf(reach)
	var ink := Color("#e9cf91")
	ink.a = 1.0-smoothstep(0.18,0.36,openness)
	var font := Style.DISPLAY_FONT
	var label_size := clampi(roundi(width*0.077),13,34)
	var text := "Master Set"
	var baseline := center.y-9
	draw_string(font,Vector2(center.x-width*0.5,baseline),text,HORIZONTAL_ALIGNMENT_CENTER,width,label_size,ink)
	draw_line(Vector2(center.x-width*0.24,baseline+11),Vector2(center.x+width*0.24,baseline+11),ink,1,true)
	draw_string(font,Vector2(center.x-width*0.5,baseline+32),"LOTTERY TICKET COLLECTION",HORIZONTAL_ALIGNMENT_CENTER,width,clampi(label_size/2,9,15),ink)


func _paper_turn(spine: Vector2, extent: Vector2, lift: float) -> void:
	if openness < 0.24 or openness > 0.88: return
	var turn := smoothstep(0.24,0.88,openness)
	var reach := cos(turn*PI)*extent.x*0.96
	if single_page: reach = absf(reach)
	if absf(reach)<1.5: return
	var edge := Vector2(reach,-lift*minf(23.0,extent.y*0.07))
	var page := PackedVector2Array([spine+Vector2(0,4),spine+edge+Vector2(0,4),spine+edge+Vector2(0,extent.y-10),spine+Vector2(0,extent.y-4)])
	var opacity := smoothstep(0.24,0.35,openness)*(1.0-smoothstep(0.78,0.88,openness))
	var tint := Color(0.94,0.91,0.83,opacity)
	draw_polygon(page,PackedColorArray([tint]),_tile_coordinates(extent,STOCK),STOCK)


func _tile_coordinates(extent: Vector2, texture: Texture2D) -> PackedVector2Array:
	var tiles := extent/texture.get_size()
	return PackedVector2Array([Vector2.ZERO,Vector2(tiles.x,0),tiles,Vector2(0,tiles.y)])
