extends Control

# All measurements are in tabletop coordinates. The same print plates are
# used in the close-up, the spread and the saved receipt.
const MAT := preload("res://assets/art/scratch_tickets/lottery_mat.webp")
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


func prepare_plates() -> void:
	for id in ["bullion", "players_card", "chip_rack", "hatch", "card_case", "stamp"]:
		props[id] = load("res://assets/art/victory/" + id + ".webp")


func _space(rect: Rect2, plate: Vector2, angle := 0.0) -> void:
	var transform := Transform2D(angle, rect.size / plate, 0.0, rect.get_center())
	draw_set_transform_matrix(board * transform.translated_local(-plate * 0.5))


func _ink(text: String, baseline: Vector2, width: float, points: int, color: Color, centered := false, display := false) -> void:
	var font := DISPLAY if display else ThemeDB.fallback_font
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, width, points, color)


func _wrapped(text: String, rect: Rect2, points: int, ink: Color, lines := 2, centered := false, display := false) -> void:
	var font := DISPLAY if display else ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var text_size := points
	while text_size > 12 and font.get_multiline_string_size(text, align, rect.size.x, text_size).y > rect.size.y + 1:
		text_size -= 1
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


func _rosette(at: Vector2, radius: float, ink: Color) -> void:
	# Offset lobes engrave a banknote rosette around the actual collectible.
	for layer in 3:
		var points := PackedVector2Array()
		for i in 145:
			var a := TAU * i / 144.0
			var r := radius * (0.82 + 0.13 * cos(12*a + layer*1.9) - layer*0.047)
			points.append(at + Vector2.from_angle(a)*r)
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


func _prize_plate(rect: Rect2, route: String, prize: String, unfold: float, collect: float) -> void:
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
	_ink(title.to_upper(), Vector2(205,49),226,15,accent)
	draw_line(Vector2(205,60),Vector2(416,60),accent,1.5)
	_wrapped(prize if not prize.is_empty() else "Victory",Rect2(204,68,222,82),32,INK,2,false,true)
	_rule(158,205,415,Color("#b59670"))
	_ink("Ending prize",Vector2(205,184),215,16,accent)
	match route:
		RunState.CREW_HEIST_ROUTE:
			# The wheel turns, the door travels out of the way, the ingots drop
			# into the light one after the other.
			for i in 3:
				var t := smoothstep(0.23+i*0.12,0.68+i*0.12,unfold)
				var at := medallion+Vector2((i-1)*22,13-17*(i%2)-40*(1-t)-sin(PI*t)*10)
				_image(props.bullion,Rect2(at-Vector2(36,36),Vector2(72,72)),Color(1,1,1,t))
			var open := smoothstep(0.17,0.76,unfold)
			var pivot := medallion + Vector2(-72*open,0)
			draw_set_transform_matrix(board * Transform2D(-0.016,rect.size/Vector2(450,214),0.0,rect.get_center()).translated_local(-Vector2(225,107))
				* Transform2D(-0.85*smoothstep(0,0.35,unfold), Vector2(maxf(0.08,1-open),1),0,pivot))
			_image(props.hatch,Rect2(-77,-77,154,154),Color(1,1,1,1-open))
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID:
			var lift := smoothstep(0.20,0.83,unfold)
			_image(props.card_case,Rect2(34,56+24*lift,151,116),Color(1,1,1,1-lift))
			var flip := maxf(0.035,absf(cos(PI*lift)))
			var w := 161*flip
			_image(props.players_card,Rect2(110-w/2,56-sin(PI*lift)*28,w,104),Color(1,1,1,lift))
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
				_image(props.chip_rack,Rect2(x-27,y-21,73,71),Color(1,1,1,t))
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


func _envelope(rect: Rect2, chosen: String, close: float, active: bool, ready: bool) -> void:
	_space(rect,Vector2(360,184),0.022)
	var edge := Color("#9e724d")
	var kraft := Color("#d0a371")
	var top := Vector2(180,lerpf(0,126,close))
	draw_rect(Rect2(4,47,356,137),SHADOW)
	_poly([Vector2(0,49),Vector2(20,34),Vector2(340,34),Vector2(358,49),Vector2(358,177),Vector2(0,177)],edge)
	_poly([Vector2(3,50),Vector2(180,4),Vector2(355,50),Vector2(180,134)],Color("#765038"))
	_poly([Vector2(1,51),Vector2(178,125),Vector2(357,51),Vector2(357,178),Vector2(1,178)],kraft)
	_poly([Vector2(2,177),Vector2(173,88),Vector2(190,88),Vector2(357,177)],Color("#dcb381"))
	draw_line(Vector2(2,177),Vector2(157,97),edge,1.1)
	draw_line(Vector2(357,177),Vector2(201,97),edge,1.1)
	if close>0:
		_poly([Vector2(2,49),Vector2(357,49),top],Color("#c29667"))
		draw_polyline(PackedVector2Array([Vector2(2,49),top,Vector2(357,49)]),edge,1.2)
	var band := Rect2(20,80,315,78)
	_paper(band,CREAM)
	_ink("TAKE-HOME ENVELOPE",Vector2(32,99),286,12,WINE)
	_wrapped(chosen if not chosen.is_empty() else "Place one keepsake inside",Rect2(32,102,281,52),18,INK,2,false,true)
	if ready and close<0.55:
		draw_rect(Rect2(210,151,128,28),BRASS if active else WINE)
		_ink("Seal for home",Vector2(210,171),128,15,INK if active else CREAM,true)
	if close>0.6:
		var wax := Vector2(307,139)
		draw_circle(wax,18,WINE)
		draw_arc(wax,13,0,TAU,24,BRASS,1)
		_ink("H",wax+Vector2(-12,6),24,16,PAPER,true,true)
	draw_set_transform_matrix(board)


func _stock_card(rect: Rect2, item: Dictionary, chosen: bool, pointed: bool, angle: float) -> void:
	_space(rect,rect.size,angle)
	var w := rect.size.x
	var h := rect.size.y
	var tint := WINE if item.kind=="offer" else GREEN
	_paper(Rect2(Vector2.ZERO,rect.size),CREAM if pointed or chosen else PAPER)
	draw_rect(Rect2(6,6,w-12,h-12),tint,false,1)
	draw_rect(Rect2(9,9,w-18,21),tint)
	_ink("HOUSE OFFER" if item.kind=="offer" else "IN YOUR HAND",Vector2(9,24),w-18,11,CREAM,true)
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
