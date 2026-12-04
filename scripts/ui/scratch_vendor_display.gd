extends Control

signal touch(kind: String, id: String)
const Art := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const SIZE := Vector2(1000,520)
var portraits := {}
var room: PixelSceneCanvas
var vendor_character: Dictionary
var browsing := false
var glass: Array = []
var sleeves: Array = []
var wallet: Array = []
var page := 0
var wallet_page := 0
var wallet_open := false
var away := false
var exit_fraction := 1.0
var hits: Array = []
var hover := -1
var turn_direction := 0
var turn_elapsed := 0.0
const TURN_SECONDS := 0.24
var _origin := Vector2.ZERO
var _scale := 1.0

func _ready() -> void:
	set_browsing(false)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	mouse_exited.connect(func():hover=-1;queue_redraw())

func set_browsing(value: bool) -> void:
	browsing = value
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if value else Control.CURSOR_POINTING_HAND
	hover = -1
	if not value: turn_direction = 0
	queue_redraw()


# All coordinates describe physical pieces of the one floor fixture.
func _draw() -> void:
	_scale = minf(size.x / SIZE.x, size.y / SIZE.y)
	_origin = (size - SIZE * _scale) * 0.5
	draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	hits.clear()
	draw_rect(Rect2(483,91,111,108), Color("#32232d"))
	draw_rect(Rect2(489,96,99,75), Color("#744458"))
	var foot := Vector2(538,182)
	if away: foot += Vector2(383,-13) * exit_fraction
	if not away or exit_fraction < 1.0:
		room._draw_character_actor_member({"id":"fixture:swap_table"}, {}, vendor_character, 0, false, foot, 2.15, self)
	if browsing:
		_hit(Rect2(478,17,122,151), "chair" if away else "talk", "")
	_cloth()
	_case()
	_binder()
	_draw_page_turn()
	_wallet()


func _shape(points: Array, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), tint)


func _cloth() -> void:
	# An uneven drop and visible folding legs break up the silhouette against the club floor.
	_shape([Vector2(40,473),Vector2(832,462),Vector2(980,485),Vector2(939,508),Vector2(120,510)],Color(0.035,0.025,0.06,0.38))
	for x: int in [100,873]:
		draw_line(Vector2(x,388),Vector2(x+22,490),Color("#302f3b"),9)
		draw_line(Vector2(x+76,385),Vector2(x-3,486),Color("#55505c"),7)
	_shape([Vector2(52,153),Vector2(924,153),Vector2(989,397),Vector2(685,409),Vector2(19,401)],Color("#393448"))
	_shape([Vector2(19,397),Vector2(685,405),Vector2(989,391),Vector2(976,444),Vector2(897,460),Vector2(733,458),Vector2(688,473),Vector2(333,465),Vector2(239,475),Vector2(30,451)],Color("#292532"))
	_shape([Vector2(19,397),Vector2(44,406),Vector2(56,452),Vector2(30,451)],Color("#514152"))
	_shape([Vector2(239,404),Vector2(265,411),Vector2(249,469),Vector2(234,474)],Color("#322b3c"))
	_shape([Vector2(686,405),Vector2(707,406),Vector2(690,470),Vector2(674,471)],Color("#403546"))
	_shape([Vector2(945,398),Vector2(972,394),Vector2(947,452),Vector2(928,456)],Color("#211f2b"))


func _case() -> void:
	# The tray, metal rim and glass share a perspective. Only glass reflections overlay the stock.
	_shape([Vector2(61,169),Vector2(500,165),Vector2(537,350),Vector2(527,376),Vector2(42,383),Vector2(36,360)],Color("#332c36"))
	_shape([Vector2(36,346),Vector2(537,336),Vector2(530,369),Vector2(40,377)],Color("#52505a"))
	_shape([Vector2(65,155),Vector2(499,151),Vector2(534,341),Vector2(36,351)],Color("#92969a"))
	_shape([Vector2(72,163),Vector2(493,159),Vector2(524,335),Vector2(46,344)],Color("#243839"))
	_shape([Vector2(75,167),Vector2(490,164),Vector2(517,330),Vector2(51,339)],Color("#25332f"))
	# Velvet has a recessed lip under the glass and a little shade beneath each row.
	draw_line(Vector2(76,168),Vector2(488,164),Color("#182629"),3)
	draw_line(Vector2(73,169),Vector2(53,335),Color("#19292b"),3)
	for i in mini(6,glass.size()):
		var row := floori(i/3.0)
		_item(glass[i], Rect2(87 + (i%3)*137 - row*9,177 + row*82,115 + row*5,63))
	_shape([Vector2(76,166),Vector2(490,163),Vector2(517,330),Vector2(51,339)],Color(0.53,0.8,0.86,0.075))
	_shape([Vector2(101,166),Vector2(129,165),Vector2(59,255),Vector2(64,215)],Color(0.77,0.91,0.95,0.22))
	_shape([Vector2(411,163),Vector2(419,163),Vector2(288,334),Vector2(279,334)],Color(0.77,0.91,0.95,0.14))
	draw_line(Vector2(67,156),Vector2(496,152),Color("#cee0dc"),2)
	draw_line(Vector2(39,350),Vector2(531,340),Color("#bcc6c3"),3)
	draw_line(Vector2(40,355),Vector2(529,345),Color("#777981"),2)
	draw_line(Vector2(42,372),Vector2(528,365),Color("#353541"),3)
	for pin: Vector2 in [Vector2(68,159),Vector2(495,155),Vector2(42,347),Vector2(528,337)]:
		draw_circle(pin,2.5,Color("#444951"))
		draw_line(pin-Vector2(1,1),pin+Vector2(1,0),Color("#dfd5ba"),1)
	for x: int in [104,451]:
		var y := 353 if x == 104 else 347
		draw_rect(Rect2(x,y,20,17),Color("#302e34"))
		draw_rect(Rect2(x+3,y,14,11),Color("#bdaf93"))
		draw_rect(Rect2(x+7,y+4,6,5),Color("#58515a"))


func _binder() -> void:
	# Two stitched covers, layered page edges and three rings along a recessed spine.
	_shape([Vector2(572,171),Vector2(742,163),Vector2(761,166),Vector2(913,163),Vector2(951,347),Vector2(941,361),Vector2(770,362),Vector2(751,357),Vector2(566,370),Vector2(554,359)], Color("#562c3d"))
	_shape([Vector2(579,177),Vector2(741,169),Vector2(750,181),Vector2(750,348),Vector2(570,360)],Color("#b9aa92"))
	_shape([Vector2(762,175),Vector2(906,170),Vector2(938,344),Vector2(760,353)],Color("#b8ab99"))
	_shape([Vector2(581,174),Vector2(741,166),Vector2(748,175),Vector2(747,343),Vector2(571,353)],Color("#3f414d"))
	_shape([Vector2(765,173),Vector2(906,166),Vector2(935,340),Vector2(762,347)],Color("#4c4b58"))
	draw_line(Vector2(751,175),Vector2(754,346),Color("#211f29"),7)
	for i in 6:
		var row := floori(i/2.0)
		var right := i%2 == 1
		var pocket := Rect2((776+row*4 if right else 589-row*3),180+row*51,126,45)
		draw_rect(pocket.grow(2),Color("#697079"))
		draw_rect(pocket,Color("#363944"))
		var index := page*6 + i
		if index < sleeves.size() and not (browsing and wallet_open): _item(sleeves[index], pocket.grow(-3))
		# The clear sleeve crosses the paper; the opening catches the overhead light.
		_shape([pocket.position+Vector2(3,1),pocket.position+Vector2(18,1),pocket.position+Vector2(3,17)],Color(0.84,0.88,0.91,0.22))
		draw_line(pocket.position,pocket.position+Vector2(pocket.size.x,0),Color("#a2a3a8"),1.5)
	draw_dashed_line(Vector2(562,355),Vector2(572,184),Color("#a57774"),1.3,5)
	draw_dashed_line(Vector2(769,358),Vector2(935,353),Color("#a57774"),1.3,5)
	draw_line(Vector2(570,356),Vector2(742,348),Color("#746c6c"),1)
	draw_line(Vector2(765,350),Vector2(935,342),Color("#787074"),1)
	for y: int in [195,254,313]:
		draw_circle(Vector2(744,y),3.7,Color("#25232b"))
		draw_circle(Vector2(762,y),3.7,Color("#25232b"))
		draw_arc(Vector2(753,y),9,PI*0.92,TAU*1.02,12,Color("#24222b"),5)
		draw_arc(Vector2(753,y-1),9,PI,TAU,12,Color("#c2b9ac"),3)
	if browsing and not wallet_open:
		_page_corners(page,sleeves.size(),"page",Rect2(569,326,359,29))


func _page_corners(current: int, count: int, kind: String, strip: Rect2) -> void:
	if current > 0:
		var left := strip.position
		_shape([left+Vector2(0,strip.size.y),left+Vector2(22,strip.size.y-1),left+Vector2(1,4)],Color("#d0bfa5"))
		_hit(Rect2(left-Vector2(3,1),Vector2(69,36)),kind,"-1")
	if (current + 1)*6 < count:
		var right := strip.end
		_shape([right,right-Vector2(26,-1),right-Vector2(3,22)],Color("#e7d8b9"))
		_hit(Rect2(right-Vector2(65,28),Vector2(70,36)),kind,"1")


func _wallet() -> void:
	if wallet_open and browsing:
		_shape([Vector2(563,167),Vector2(737,158),Vector2(753,166),Vector2(915,159),Vector2(951,348),Vector2(937,364),Vector2(749,361),Vector2(562,369),Vector2(552,353)],Color("#614333"))
		for i in 6:
			var index := wallet_page*6+i
			var pocket := Rect2(581+(i%2)*177,176+floori(i/2.0)*52,143,48)
			draw_rect(pocket,Color("#422f2a"))
			if index<wallet.size(): _item(wallet[index],pocket.grow(-4))
			draw_line(pocket.position,pocket.position+Vector2(pocket.size.x,0),Color("#b29373"),2)
		_page_corners(wallet_page,wallet.size(),"wallet_page",Rect2(569,328,359,30))
	var purse := Rect2(730,366,133,40)
	draw_rect(Rect2(741,359,47,18),Color("#d4bd88"))
	draw_rect(Rect2(750,357,42,15),Color("#839b93"))
	_shape([purse.position+Vector2(6,0),purse.position+Vector2(123,-3),purse.end+Vector2(3,-4),purse.end-Vector2(4,0),purse.end-Vector2(129,-3),purse.position+Vector2(-2,4)],Color("#785343"))
	draw_line(purse.position+Vector2(6,6),purse.position+Vector2(119,3),Color("#c59c79"),2)
	draw_rect(Rect2(830,376,26,12),Color("#4c322d"))
	draw_circle(Vector2(847,382),3,Color("#c8a268"))
	if browsing: _hit(purse.grow(5),"wallet","")


func _item(item: Dictionary, rect: Rect2) -> void:
	var type_id := str(item.get("type_id","golden_vault" if item.get("product")=="booster" else "two_fer"))
	if not portraits.has(type_id) and Art.BACKGROUND_PATHS.has(type_id):
		portraits[type_id] = load(Art.BACKGROUND_PATHS[type_id])
	var paper := rect.grow(-2)
	var boxed := bool(item.get("box",false))
	if boxed:
		paper.size -= Vector2(6,6)
		_shape([paper.position+Vector2(paper.size.x,0),paper.position+Vector2(paper.size.x+7,5),paper.end+Vector2(7,6),paper.end],Color("#826b49"))
		_shape([paper.position+Vector2(0,paper.size.y),paper.end,paper.end+Vector2(7,6),paper.end-Vector2(paper.size.x-6,-6)],Color("#a98e64"))
	draw_rect(paper.grow(1.3),Color("#ab9b7b"))
	var art: Texture2D = portraits.get(type_id)
	if art: draw_texture_rect(art,paper,false)
	if boxed:
		var band_x := paper.position.x + paper.size.x * 0.81
		draw_rect(Rect2(band_x,paper.position.y,6,paper.size.y),Color(0.82,0.86,0.84,0.34))
		draw_line(paper.end-Vector2(paper.size.x-2,0),paper.end-Vector2(1,0),Color("#e4d3a4"),1.6)
		draw_line(paper.position+Vector2(1,1),paper.position+Vector2(16,6),Color("#d7c7a1"),1.4)
	if item.get("foil",false): draw_line(paper.position+Vector2(3,5),paper.position+Vector2(paper.size.x*0.62,paper.size.y-4),Color(0.67,0.96,0.86,0.58),2)
	if browsing: _hit(rect,"select",item.id)


func _hit(rect: Rect2, kind: String, id: String) -> void:
	hits.append({"rect":rect,"kind":kind,"id":id})
	if hits.size()-1 == hover:
		draw_line(rect.position+Vector2(1,1),rect.position+Vector2(minf(18,rect.size.x),1),Color("#f1d398"),2)


func _has_point(local: Vector2) -> bool:
	var point := (local - _origin) / maxf(0.001,_scale)
	if not Rect2(Vector2.ZERO, SIZE).has_point(point): return false
	if Rect2(20,153,967,283).has_point(point): return true
	return Rect2(478,17 if not away else 91,122,150 if not away else 71).has_point(point)


func turn_sheet(direction: int) -> void:
	turn_direction = signi(direction)
	turn_elapsed = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if turn_direction == 0: return
	turn_elapsed += delta
	if turn_elapsed >= TURN_SECONDS: turn_direction = 0
	queue_redraw()

func _draw_page_turn() -> void:
	if turn_direction == 0 or wallet_open: return
	var t := clampf(turn_elapsed / TURN_SECONDS, 0, 1)
	var spine := 752.0
	var edge := spine + 169.0 * cos(t * PI) * turn_direction
	var lift := sin(t * PI)
	var fold := PackedVector2Array([Vector2(spine,174),Vector2(edge,181-30*lift),Vector2(edge+7,357-19*lift),Vector2(spine,350)])
	draw_colored_polygon(fold,Color(0.23,0.22,0.24,lift*0.88))
	draw_line(fold[1],fold[2],Color(0.85,0.82,0.75,lift),2)


func _gui_input(event: InputEvent) -> void:
	if not browsing:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			accept_event()
			touch.emit("browse","")
		return
	if event is InputEventMouse:
		var point: Vector2=(event.position-_origin)/maxf(0.001,_scale)
		hover=-1
		for index in range(hits.size()-1,-1,-1):
			if hits[index].rect.has_point(point):
				hover=index
				break
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover>=0 else Control.CURSOR_ARROW
		queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and hover>=0: _activate()
	elif event.is_action_pressed("ui_cancel"):
		touch.emit("leave","")
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next"):
		hover=posmod(hover+(-1 if event.is_action_pressed("ui_left") else 1),maxi(1,hits.size()))
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept") and hover>=0 and hover<hits.size():_activate()

func _activate() -> void:
	var target: Dictionary=hits[hover]
	accept_event()
	touch.emit(target.kind,target.id)
