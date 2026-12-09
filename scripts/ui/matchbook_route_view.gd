extends Control
const Streets := preload("res://scripts/ui/matchbook_streets.gd")
const INK := Color("#0d2027")
const CYAN := Color("#73f6df")
const CREAM := Color("#f9edc9")
const GOLD := Color("#ffcf77")
const SECONDS := 5.0

var atlas := Streets.new()
var mode := ""
var preview := true
var reduced := false
var elapsed := 0.0
var fraction := 0.0
var curves: Array[Curve2D] = []
var lengths: Array[float] = []
var total := 0.0
var map_scale := 1.0
var map_offset := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	add_child(atlas)
	atlas.show_behind_parent = true
	atlas.size = Streets.SIZE
	resized.connect(_fit)
	_fit()

func show_trip(kind: String, is_preview: bool, reduce_motion: bool) -> void:
	if visible and mode == kind and preview == is_preview and reduced == reduce_motion:
		return
	visible = true
	mode = kind
	preview = is_preview
	reduced = reduce_motion
	elapsed = 0
	fraction = 0
	curves.clear()
	lengths.clear()
	total = 0
	for leg: PackedVector2Array in Streets.legs(mode):
		var curve := Curve2D.new()
		curve.bake_interval = 1.5
		curve.add_point(leg[0])
		for i in range(1,leg.size()-1):
			var p := leg[i]
			var incoming := p.direction_to(leg[i-1])
			var outgoing := p.direction_to(leg[i+1])
			var radius := minf(6,minf(p.distance_to(leg[i-1]),p.distance_to(leg[i+1]))*0.3)
			curve.add_point(p+incoming*radius,Vector2.ZERO,-incoming*radius*0.55)
			curve.add_point(p+outgoing*radius,-outgoing*radius*0.55)
		curve.add_point(leg[-1])
		curves.append(curve)
		lengths.append(curve.get_baked_length())
		total += lengths[-1]
	queue_redraw()

func _fit() -> void:
	map_scale = maxf(0.01,minf(size.x/Streets.SIZE.x,size.y/Streets.SIZE.y))
	map_offset = ((size-Streets.SIZE*map_scale)*0.5).round()
	atlas.position = map_offset
	atlas.scale = Vector2.ONE*map_scale
	queue_redraw()

func _process(delta: float) -> void:
	if preview and is_visible_in_tree() and not reduced and elapsed < SECONDS+0.5:
		elapsed += delta
		set_fraction((elapsed-0.5)/SECONDS)

func set_fraction(value: float) -> void:
	fraction = clampf(value,0,1)
	queue_redraw()

func _draw() -> void:
	if curves.is_empty():
		return
	draw_set_transform(map_offset,0,Vector2.ONE*map_scale)
	var remaining := total*fraction
	var marker := Streets.ALLEY
	var heading := 0.0
	var riding := false
	for i in curves.size():
		var curve := curves[i]
		var pts := curve.get_baked_points()
		var foot := mode=="walk" or i!=1
		draw_polyline(pts,Color("#062327"),6,true)
		if foot:
			for d in range(0,int(lengths[i]),6):
				draw_circle(curve.sample_baked(d),1.75,CREAM)
		else:
			draw_polyline(pts,Color("#56d7c8",0.26),8,true)
			draw_polyline(pts,CYAN,2.7,true)
			for d in range(46,int(lengths[i])-12,70):
				var tx := curve.sample_baked_with_rotation(d)
				var dir := tx.x.normalized()
				var normal := dir.orthogonal()
				draw_polyline(PackedVector2Array([tx.origin-dir*4+normal*3,tx.origin+dir*2,tx.origin-dir*4-normal*3]),CREAM,1.6,true)
		if remaining >= 0:
			var tx := curve.sample_baked_with_rotation(minf(remaining,lengths[i]))
			marker = tx.origin
			heading = tx.get_rotation()
			riding = not foot
		remaining -= lengths[i]
	if mode == "bus":
		_stop_flag(Vector2(170,291),"Board",Vector2(-21,-17))
		_stop_flag(Vector2(625,146),"Alight",Vector2(-5,14))
	_pin(Streets.ALLEY,"BACK ALLEY","18 Matchbook Lane",Vector2(-42,-49),false)
	_pin(Streets.CASINO,"GAS CASINO","240 Marquee Avenue",Vector2(-241,-57),true)
	if preview:
		draw_circle(Streets.ALLEY,6,INK)
		draw_circle(Streets.ALLEY,3.5,CREAM)
	if not reduced or not preview:
		draw_arc(marker,11,0,TAU,30,CYAN if not preview else Color(CYAN,0.66),1.5,true)
		draw_set_transform(map_offset+marker*map_scale,heading,Vector2.ONE*map_scale)
		if riding:
			_vehicle()
		else:
			draw_circle(Vector2(0,1),5,INK)
			draw_rect(Rect2(-3,-4,6,8),Color("#df8f6d"))
			draw_circle(Vector2(2,0),2.8,CREAM)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _pin(p: Vector2, title: String, address: String, offset: Vector2, destination: bool) -> void:
	var box := Rect2(p+offset,Vector2(126,37))
	var color := GOLD if destination else CYAN
	var leader := Vector2(clampf(p.x,box.position.x+4,box.end.x),box.end.y)
	draw_line(p,leader,color,1.4)
	draw_rect(box,Color("#12272b",0.97))
	draw_rect(Rect2(box.position,Vector2(2,box.size.y)),color)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(7,15),title,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(7,30),address,HORIZONTAL_ALIGNMENT_LEFT,-1,11,CREAM)
	draw_circle(p,5,INK)
	draw_arc(p,4,0,TAU,20,color,2,true)

func _stop_flag(p: Vector2, caption: String, offset: Vector2) -> void:
	var box := Rect2(p+offset-Vector2(0,9),Vector2(35,13))
	draw_line(p,box.get_center(),CREAM,1)
	draw_rect(box,INK)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(3,10),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,10,CREAM)

func travel_caption() -> String:
	var distance := fraction*total
	if mode == "walk":
		return "On foot to 240 Marquee Avenue"
	if lengths.size() < 3 or distance < lengths[0]:
		return "Walking to the Matchbook Lane stop" if mode == "bus" else "Walking to the pickup curb"
	if distance < lengths[0]+lengths[1]:
		return "On board  ·  Depot Street to Marquee Avenue" if mode == "bus" else "In the cab  ·  Signal Street to Marquee Avenue"
	return "On foot  ·  Gas Casino entrance"

func _vehicle() -> void:
	var bus := mode == "bus"
	var half := 12 if bus else 8
	var paint := Color("#72cabb") if bus else (Color("#a395be") if mode=="night_cab" else GOLD)
	draw_rect(Rect2(-half-1,-6,half*2+3,13),INK)
	draw_rect(Rect2(-half,-5,half*2,10),paint)
	draw_rect(Rect2(half-5,-4,3,8),Color("#314954"))
	draw_rect(Rect2(-half+2,-4,2,8),Color("#415760"))
	if bus:
		for i in [-5,0]:
			draw_rect(Rect2(i,-3,3,6),Color("#d3dfc4"))
	else:
		draw_rect(Rect2(-2,-3,4,6),CREAM)
	for y in [-4,3]:
		draw_rect(Rect2(half-1,y,2,2),CREAM)
