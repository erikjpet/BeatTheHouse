extends Control

var MAT: Texture2D:
	get:
		if MAT == null:
			MAT = load("res://assets/art/scratch_tickets/lottery_mat.webp")
		return MAT

const DISPLAY := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const INK := Color("#302831")
const PAPER := Color("#f3dfb5")
const CREAM := Color("#fff1ce")
const BRASS := Color("#d9a85e")
const WINE := Color("#883f50")
const GREEN := Color("#244e45")
const BLUE := Color("#28475c")
const SHADOW := Color(0.055, 0.045, 0.065, 0.62)

var board := Transform2D.IDENTITY
var field := Vector2(1000, 580)
var props: Dictionary = {}
var _rosettes: Dictionary = {}
var _wrapped_sizes: Dictionary = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_TRANSLATION_CHANGED:
		_wrapped_sizes.clear()


func prepare_plates(ending: String, ending_only: bool) -> void:
	const ART := "res://assets/art/victory/"
	props.clear()
	# The reveal, transfer and receipt all use the same prize art.
	match ending:
		RunState.CREW_HEIST_ROUTE:
			props.prize = load(ART + "bullion.webp")
			props.hatch = load(ART + "hatch.webp")
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
			props.prize = load(ART + "players_card.webp")
			props.card_case = load(ART + "card_case.webp")
		RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
			props.prize = load(ART + "chip_rack.webp")
		_:
			# Other endings show a stamp and bank bullion at checkout.
			if ending_only:
				props.stamp = load(ART + "stamp.webp")
			else:
				props.prize = load(ART + "bullion.webp")
	if not ending_only:
		props.stamp = load(ART + "stamp.webp")
		props.envelope_body = load(ART + "envelope_body.webp")
		props.envelope_flap = load(ART + "envelope_flap.webp")


func _space(rect: Rect2, plate: Vector2, angle := 0.0) -> void:
	var transform := Transform2D(angle, rect.size / plate, 0.0, rect.get_center())
	draw_set_transform_matrix(board * transform.translated_local(-plate * 0.5))


func _ink(text: String, baseline: Vector2, width: float, points: int, color: Color, centered := false, display := false) -> void:
	var font := DISPLAY if display else ThemeDB.fallback_font
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, width, points, color)


func _wrapped(text: String, rect: Rect2, points: int, ink: Color, lines := 2, centered := false, display := false) -> void:
	var font := DISPLAY if display else ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var key := [font, text, rect.size, points, align]
	var text_size: int = _wrapped_sizes.get(key, 0)
	if text_size == 0:
		text_size = points
		while text_size > 12 and font.get_multiline_string_size(text, align, rect.size.x, text_size).y > rect.size.y + 1:
			text_size -= 1
		# The score changes while counting up and the cards resize with the window.
		if _wrapped_sizes.size() >= 32:
			_wrapped_sizes.clear()
		_wrapped_sizes[key] = text_size
	draw_multiline_string(font, rect.position + Vector2(0, font.get_ascent(text_size)), text, align, rect.size.x, text_size, lines, ink)


func _image(texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	if texture == null: return
	var factor := minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
	var extent := texture.get_size() * factor
	draw_texture_rect(texture, Rect2(rect.get_center() - extent * 0.5, extent), false, tint)


func _poly(points: Array, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), ink)


func _rule(y: float, start: float, end: float, ink: Color, pitch := 7.0) -> void:
	var x := start
	while x < end:
		draw_line(Vector2(x,y), Vector2(minf(end,x+pitch*0.52),y), ink, 1.2)
		x += pitch


func _rosette_paths(at: Vector2, radius: float) -> Array[PackedVector2Array]:
	var key := [at, radius]
	if _rosettes.has(key):
		return _rosettes[key]
	# The prize has two concentric rosettes. Bound the cache across resizes.
	if _rosettes.size() >= 2:
		_rosettes.clear()
	var paths: Array[PackedVector2Array] = []
	for layer in 3:
		var points := PackedVector2Array()
		for i in 145:
			var a := TAU * i / 144.0
			var r := radius * (0.82 + 0.13 * cos(12*a + layer*1.9) - layer*0.047)
			points.append(at + Vector2.from_angle(a)*r)
		paths.append(points)
	_rosettes[key] = paths
	return paths


func _rosette(at: Vector2, radius: float, ink: Color) -> void:
	for points in _rosette_paths(at, radius):
		draw_polyline(points, ink, 1)
	draw_arc(at,radius,0,TAU,64,ink,1)


func _paper(rect: Rect2, color: Color) -> void:
	var p := rect.position
	var e := rect.end
	draw_rect(Rect2(p+Vector2(3,6),rect.size), SHADOW)
	var cut := minf(8.0, rect.size.x * 0.055)
	_poly([p+Vector2(cut,0),Vector2(e.x-cut,p.y),Vector2(e.x,p.y+cut),
		e-Vector2(0,cut),e-Vector2(cut,0),Vector2(p.x+cut,e.y),Vector2(p.x,e.y-cut),p+Vector2(0,cut)],color)


func _table() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(MAT, Rect2(Vector2.ZERO, size), false, Color("#c2d4c6"))
	draw_set_transform_matrix(board)
	var edge := Rect2(Vector2(7,7), field-Vector2(14,14))
	draw_rect(edge, Color("#85957b"), false, 1.3)
	draw_rect(edge.grow(-4), Color("#586c5e"), false, 1.0)
	for x: float in [edge.position.x+11,edge.end.x-11]:
		for y: float in [edge.position.y+11,edge.end.y-11]:
			draw_circle(Vector2(x,y),3,BRASS)


func _prize_plate(rect: Rect2, route: String, prize: String, detail: String, unfold: float, collect: float) -> void:
	_space(rect,Vector2(450,214), -0.016)
	var face := Rect2(0,0,450,214)
	_paper(face, PAPER)
	draw_rect(face.grow(-7), BRASS, false, 2)
	draw_rect(face.grow(-11), Color("#a68662"), false, 1)
	var accent := WINE
	var title := "Crew heist"
	if route == RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
		accent = GREEN
		title = "Gold Card"
	elif route == RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
		accent = BLUE
		title = "Rourke duel"
	elif route != RunState.CREW_HEIST_ROUTE:
		title = "House victory"
	var medallion := Vector2(110,108)
	draw_circle(medallion,78,accent)
	_rosette(medallion,85,Color("#ac8653"))
	_rosette(medallion,69,Color(BRASS,0.58))
	_ink(title.to_upper()+"   /   PRIZE", Vector2(205,49),226,14,accent)
	draw_line(Vector2(205,60),Vector2(416,60),accent,1.5)
	_wrapped(prize if not prize.is_empty() else "Victory",Rect2(204,68,222,82),32,INK,2,false,true)
	_rule(158,205,415,Color("#b59670"))
	_wrapped(detail,Rect2(205,164,218,37),13,accent,2)
	match route:
		RunState.CREW_HEIST_ROUTE:
			for i in 3:
				var t := smoothstep(0.23+i*0.12,0.68+i*0.12,unfold)
				var at := medallion+Vector2((i-1)*22,13-17*(i%2)-40*(1-t)-sin(PI*t)*10)
				_image(props.prize,Rect2(at-Vector2(36,36),Vector2(72,72)),Color(1,1,1,t))
			var open := smoothstep(0.17,0.76,unfold)
			var pivot := medallion + Vector2(-72*open,0)
			draw_set_transform_matrix(board * Transform2D(-0.016,rect.size/Vector2(450,214),0.0,rect.get_center()).translated_local(-Vector2(225,107))
				* Transform2D(-0.85*smoothstep(0,0.35,unfold), Vector2(maxf(0.08,1-open),1),0,pivot))
			_image(props.hatch,Rect2(-77,-77,154,154),Color(1,1,1,1-open))
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
			var lift := smoothstep(0.20,0.83,unfold)
			var case_tex: Texture2D = props.card_case
			var source := case_tex.get_size()
			var hinge := smoothstep(0.04,0.53,unfold)
			var case_rect := Rect2(30,72,160,86)
			var lid_height := case_rect.size.y*0.79
			var rim := case_rect.position.y+lid_height
			draw_rect(Rect2(32,76,156,lid_height),Color("#4e2839"))
			draw_rect(Rect2(36,80,148,lid_height-7),Color("#352232"))
			var lid_h := lerpf(lid_height,9.0,hinge)
			draw_texture_rect_region(case_tex,Rect2(30,case_rect.position.y-lid_height*0.44*hinge,160,lid_h),
				Rect2(0,0,source.x,source.y*0.79))
			draw_texture_rect_region(case_tex,Rect2(30,rim,160,case_rect.size.y-lid_height),
				Rect2(0,source.y*0.79,source.x,source.y*0.21))
			var flip := maxf(0.035,absf(cos(PI*lift)))
			var w := 161*flip
			_image(props.prize,Rect2(110-w/2,lerpf(82,49,lift)-sin(PI*lift)*21,w,104),Color(1,1,1,lift))
			var sign := smoothstep(0.65,1.0,unfold)
			var signature := PackedVector2Array()
			for i in 1+floori(sign*30):
				signature.append(Vector2(82+i*1.6,169+sin(i*0.7)*3.4-cos(i*0.21)*2))
			if signature.size()>1: draw_polyline(signature,WINE,1.7)
		RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
			for i in 3:
				var t := smoothstep(i*0.15,0.58+i*0.15,unfold)
				var x := 62 + 32*i + (1-t)*(74 if i%2==0 else -64)
				var y := 91+17*(i%2)-44*(1-t)-sin(PI*t)*15
				_image(props.prize,Rect2(x-27,y-21,73,71),Color(1,1,1,t))
		_:
			_image(props.stamp,Rect2(58,40,100,130))
	_space(rect,Vector2(450,214),-0.016)
	var gleam := smoothstep(0.66,0.99,unfold)
	if gleam>0 and gleam<1:
		var x := lerpf(61,155,gleam)
		var y := 84-sin(PI*gleam)*13
		var arm := sin(PI*gleam)*9
		draw_line(Vector2(x-arm,y),Vector2(x+arm,y),CREAM,1.6)
		draw_line(Vector2(x,y-arm),Vector2(x,y+arm),CREAM,1.6)
	if collect>0:
		var label := Rect2(231,140,143,38)
		draw_rect(label,Color(accent,collect))
		_ink("PAID OUT",label.position+Vector2(0,26),label.size.x,20,Color(CREAM,collect),true,true)
	draw_set_transform_matrix(board)


func _envelope(rect: Rect2, item: Dictionary, close: float, active: bool, ready: bool, retry: bool) -> void:
	_space(rect,Vector2(360,184),0.018)
	var body := Rect2(2,48,354,136)
	var flap: Texture2D = props.envelope_flap
	var hinge := body.position.y+5
	var tilt := cos(PI*close)
	if tilt>0:
		draw_texture_rect(flap,Rect2(4,hinge-53*tilt,350,53*tilt),false)
	if not item.is_empty() and close<0.65:
		var preview := Rect2(135,9+close*60,89,71)
		_paper(preview,PAPER)
		_image(item.get("texture"),preview.grow(-6))
	draw_texture_rect(props.envelope_body,Rect2(5,53,354,136),false,SHADOW)
	draw_texture_rect(props.envelope_body,body,false)
	var title := str(item.get("title","Place one keepsake inside"))
	_ink("TAKE-HOME ENVELOPE",Vector2(48,118),231,11,WINE)
	_wrapped(title,Rect2(48,121,233,36),16,INK,2,false,true)
	if tilt<0:
		var folded_height := -tilt*95.0
		draw_set_transform_matrix(board * Transform2D(0.018,rect.size/Vector2(360,184),0,rect.get_center()).translated_local(-Vector2(180,92))
			* Transform2D(0,Vector2(1,-1),0,Vector2(4,hinge+folded_height)))
		draw_texture_rect(flap,Rect2(0,0,350,folded_height),false,Color("#f3d3ac"))
		_space(rect,Vector2(360,184),0.018)
	if close>0.57:
		var wax := Vector2(303,139)
		draw_circle(wax,17,WINE)
		draw_arc(wax,13,0,TAU,28,BRASS,1.5)
		_ink("H",wax+Vector2(-12,6),24,16,PAPER,true,true)
	elif ready or retry:
		var drop := -5 if active else 0
		_image(props.stamp,Rect2(282,77+drop,78,96))
		_poly([Vector2(138,164),Vector2(291,164),Vector2(283,182),Vector2(130,182)],BRASS if active else CREAM)
		_ink("Retry payout" if retry else "Press to seal",Vector2(139,178),140,12,INK,true)
	draw_set_transform_matrix(board)


func _stock_card(rect: Rect2, item: Dictionary, chosen: bool, pointed: bool, angle: float) -> void:
	_space(rect,rect.size,angle)
	var w := rect.size.x
	var h := rect.size.y
	var tint := WINE if item.kind=="offer" else GREEN
	_paper(Rect2(Vector2.ZERO,rect.size),CREAM if pointed or chosen else PAPER)
	draw_rect(Rect2(6,6,w-12,h-12),tint,false,1)
	draw_rect(Rect2(9,9,w-18,21),tint)
	_ink(str(item.get("ribbon","HOUSE OFFER")) if item.kind=="offer" else "IN YOUR HAND",Vector2(9,24),w-18,11,CREAM,true)
	var art := Rect2(12,35,w-24,h*0.48-10)
	_image(item.texture,art)
	_rule(art.end.y+3,6,w-6,Color("#aa8e69"))
	_wrapped(str(item.title),Rect2(12,art.end.y+8,w-24,h-art.end.y-15),17,INK,2,true,true)
	if chosen or pointed:
		draw_rect(Rect2(-1,-1,w+2,h+2),BRASS if chosen else CREAM,false,2)
	if chosen:
		draw_circle(Vector2(w-13,35),10,WINE)
		draw_polyline(PackedVector2Array([Vector2(w-18,35),Vector2(w-14,39),Vector2(w-7,31)]),CREAM,2)
	draw_set_transform_matrix(board)
