extends Control

signal touch(kind: String, id: String)
signal item_placed(id: String)
const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const SIZE := Vector2(1000,600)
const TOP_MARGIN := 80.0
const BINDER_CAPACITY := 8
const CHAIR := Rect2(444,60,190,145)
const VENDOR_SCALE := 4.1
const VENDOR_FOOT := Vector2(539,273)
var room: PixelSceneCanvas
var vendor_character: Dictionary
var browsing := false
const Layout := preload("res://scripts/core/scratch_vendor_layout.gd")
const Series := preload("res://scripts/core/scratch_pack_series.gd")
var case_series := "roadside"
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
var restock_run: RunState
var placement_queue: Array = []
var stock_items := {}
var destinations := {}
var held_id := ""
var placing_time := 0.0
var reduced_motion := false
const PLACE_SECONDS := 1.12
const STOCK_PILE := Vector2(525,171)
var turn_direction := 0
var turn_elapsed := 0.0
const TURN_SECONDS := 0.24
var _origin := Vector2.ZERO
var _scale := 1.0

func _ready() -> void:
	set_browsing(false)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	_origin = (size - SIZE * _scale) * 0.5 + Vector2.DOWN * TOP_MARGIN * _scale
	draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	hits.clear()
	draw_rect(CHAIR,Color("#32232d"))
	draw_rect(CHAIR.grow(-7),Color("#744458"))
	var foot := VENDOR_FOOT
	if away: foot += Vector2(383,-13) * exit_fraction
	var stocking := not away and not placement_queue.is_empty()
	var pose := "idle"
	if stocking:
		pose = "stock_left" if _into_case(str(placement_queue.front())) else "stock_right"
		foot += _reach_offset()
	if not away or exit_fraction < 1.0:
		room._draw_character_actor_member({"id":"fixture:swap_table","pose":pose}, {}, vendor_character, 0, false, foot, VENDOR_SCALE, self)
	destinations.clear()
	if browsing: _hit(_seat_hit(), "chair" if away else "talk", "")
	_cloth()
	_case()
	_binder()
	_draw_page_turn()
	_wallet()
	_draw_placement()
	if not browsing and room.room_guides_visible():
		var side := (16.0 if room.small_screen_mode else 12.0) * SIZE.x / room._ticket_furniture_rect().size.x
		var rect := Rect2(Vector2(944, 433) - Vector2.ONE * side, Vector2.ONE * side)
		PixelSceneCanvas.RoomObjectGuide.draw(self, rect, true, false, PixelSceneCanvas.VisualStyleScript.high_contrast_enabled)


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

	if browsing:
		var x := 58.0
		for id: String in Series.SETS:
			var tab := Rect2(x,352,148,22)
			draw_rect(tab,Series.SETS[id].tint.darkened(0.08 if id == case_series else 0.58))
			draw_string(ThemeDB.fallback_font,tab.position+Vector2(0,16),Series.name_of(id),HORIZONTAL_ALIGNMENT_CENTER,tab.size.x,14,Color("#22212b") if id == case_series else Color("#fff2d6"))
			_hit(tab,"case_series",id)
			x += 152


func _binder() -> void:
	# Two stitched covers, layered page edges and three rings along a recessed spine.
	_shape([Vector2(572,171),Vector2(742,163),Vector2(761,166),Vector2(913,163),Vector2(951,347),Vector2(941,361),Vector2(770,362),Vector2(751,357),Vector2(566,370),Vector2(554,359)], Color("#562c3d"))
	_shape([Vector2(579,177),Vector2(741,169),Vector2(750,181),Vector2(750,348),Vector2(570,360)],Color("#b9aa92"))
	_shape([Vector2(762,175),Vector2(906,170),Vector2(938,344),Vector2(760,353)],Color("#b8ab99"))
	_shape([Vector2(581,174),Vector2(741,166),Vector2(748,175),Vector2(747,343),Vector2(571,353)],Color("#3f414d"))
	_shape([Vector2(765,173),Vector2(906,166),Vector2(935,340),Vector2(762,347)],Color("#4c4b58"))
	draw_line(Vector2(751,175),Vector2(754,346),Color("#211f29"),7)
	for i in BINDER_CAPACITY:
		var leaf := floori(i / 4.0)
		var row := floori((i % 4) / 2.0)
		var x := 582 - row*3 if leaf == 0 else 771 + row*3
		var pocket := Rect2(x + (i%2)*77,181+row*74,69,67)
		draw_rect(pocket.grow(2),Color("#697079"))
		draw_rect(pocket,Color("#363944"))
		var index := page*BINDER_CAPACITY + i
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
		_page_corners(page,sleeves.size(),"page",Rect2(569,326,359,29),BINDER_CAPACITY)


func _page_corners(current: int, count: int, kind: String, strip: Rect2, per_page := 6) -> void:
	if current > 0:
		var left := strip.position
		_shape([left+Vector2(0,strip.size.y),left+Vector2(22,strip.size.y-1),left+Vector2(1,4)],Color("#d0bfa5"))
		_hit(Rect2(left-Vector2(3,1),Vector2(69,36)),kind,"-1")
	if (current + 1)*per_page < count:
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
	var purse := Rect2(757,364,96,35)
	draw_rect(Rect2(765,360,39,13),Color("#d4bd88"))
	draw_rect(Rect2(775,357,31,14),Color("#839b93"))
	_shape([purse.position+Vector2(4,1),purse.position+Vector2(90,-2),purse.end+Vector2(2,-5),purse.end-Vector2(3,0),purse.end-Vector2(92,-2),purse.position+Vector2(-2,4)],Color("#785343"))
	draw_line(purse.position+Vector2(4,5),purse.position+Vector2(87,2),Color("#c59c79"),2)
	draw_rect(Rect2(830,374,18,9),Color("#4c322d"))
	draw_circle(Vector2(842,379),2.5,Color("#c8a268"))
	if browsing: _hit(purse.grow(5),"wallet","")


func _item(item: Dictionary, slot: Rect2) -> void:
	if item.is_empty(): return
	destinations[item.id] = slot
	if placement_queue.has(item.id): return
	var art_rect := ItemArt.draw(self,item,slot.grow(-2),true)
	if browsing:
		_hit(slot,"select",item.id)
		hits.back().art_rect = art_rect


func global_item_rect(id: String) -> Rect2:
	for hit: Dictionary in hits:
		if hit.kind == "select" and hit.id == id:
			var rect: Rect2 = hit.art_rect
			return get_global_transform() * Rect2(_origin+rect.position*_scale,rect.size*_scale)
	return Rect2()


func _seat_hit() -> Rect2:
	if away: return CHAIR
	return Rect2(VENDOR_FOOT + Vector2(-43,-79)*VENDOR_SCALE, Vector2(86*VENDOR_SCALE,153 - (VENDOR_FOOT.y-79*VENDOR_SCALE)))


func _hit(rect: Rect2, kind: String, id: String) -> void:
	hits.append({"rect":rect,"kind":kind,"id":id})
	if hits.size()-1 == hover:
		draw_line(rect.position+Vector2(1,1),rect.position+Vector2(minf(18,rect.size.x),1),Color("#f1d398"),2)


func _has_point(local: Vector2) -> bool:
	var point := (local - _origin) / maxf(0.001,_scale)
	if not Rect2(Vector2(0,-TOP_MARGIN), SIZE).has_point(point): return false
	if Rect2(20,153,967,283).has_point(point): return true
	return _seat_hit().has_point(point)


func turn_sheet(direction: int) -> void:
	turn_direction = signi(direction)
	turn_elapsed = 0.0
	queue_redraw()

func set_restock(run: RunState, queue: Array, items: Dictionary) -> void:
	if restock_run != run or not queue.has(held_id):
		held_id = ""
		placing_time = 0.0
	restock_run = run
	placement_queue = queue
	stock_items = items


func _process(delta: float) -> void:
	if turn_direction != 0:
		turn_elapsed += delta
		if turn_elapsed >= TURN_SECONDS: turn_direction = 0
		queue_redraw()
	if placement_queue.is_empty() or away: return
	var id := str(placement_queue.front())
	if held_id != id:
		held_id = id
		placing_time = 0.0
	placing_time += delta
	var duration := 0.18 if reduced_motion else PLACE_SECONDS
	if placing_time >= duration:
		held_id = ""
		placing_time = 0.0
		item_placed.emit(id)
	queue_redraw()


func _into_case(id: String) -> bool:
	return stock_items.get(id,{}).get("box",false) or (restock_run.narrative_flags[Layout.KEY].glass as Array).has(id)


func _stock_slot(id: String) -> Rect2:
	var edge := Vector2(438,164) if _into_case(id) else Vector2(729,173)
	return destinations.get(id,Rect2(edge,Vector2(50,40)))


func _reach_offset() -> Vector2:
	if placement_queue.is_empty() or reduced_motion: return Vector2.ZERO
	var t := clampf(placing_time/PLACE_SECONDS,0,1)
	var reach := smoothstep(0.20,0.75,t)*(1.0-smoothstep(0.75,1.0,t))
	var to := _stock_slot(str(placement_queue.front())).get_center()-STOCK_PILE
	return Vector2(clampf(to.x*0.57,-188,165),clampf(to.y*0.22,0,32))*reach


func _draw_placement() -> void:
	if away or placement_queue.is_empty(): return
	var id := str(placement_queue.front())
	var item: Dictionary = stock_items.get(id,{})
	if item.is_empty(): return
	var shoulder := VENDOR_FOOT + _reach_offset() + Vector2(-24 if _into_case(id) else 24,-45)*VENDOR_SCALE
	var home := shoulder + Vector2(6,68)
	var pile := STOCK_PILE
	# Off-page sheets and the other case drawers receive their paper at the opening.
	var slot := _stock_slot(id)
	var end := slot.get_center()
	var t := clampf(placing_time / (0.18 if reduced_motion else PLACE_SECONDS),0,1)
	var travel := smoothstep(0.20,0.75,t)
	var pos := pile.lerp(end,travel)
	if not reduced_motion: pos.y -= sin(travel*PI)*38
	for layer in mini(3,placement_queue.size()):
		draw_rect(Rect2(pile+Vector2(-17+layer,2-layer*2),Vector2(33,9)),Color("#eadabe").darkened(layer*0.10))
	var wrist := home.lerp(pile,smoothstep(0.0,0.20,t)) if t<0.20 else pos if t<0.75 else end.lerp(home,smoothstep(0.75,1.0,t))
	var elbow := shoulder.lerp(wrist,0.52)+Vector2(8,18)
	var model: Dictionary = vendor_character.get("model",{})
	var jacket := Color(str(model.get("jacket_color","#25223d")))
	var skin := Color(str(model.get("skin_color","#9b684f")))
	var seam := Color(str(model.get("accent_color","#ef476f"))).darkened(0.55)
	var arm := PackedVector2Array([shoulder,elbow,wrist])
	draw_polyline(arm,VisualStyle.DARK,20,true)
	draw_polyline(arm,jacket,15,true)
	draw_polyline(arm,seam,4,true)
	var physical := ItemArt.physical_size(item)
	var fitted := ItemArt.Regions.art_frame(slot.grow(-2),physical)
	var draw_size := (physical*0.62).lerp(fitted.size.min(physical),travel)
	ItemArt.draw(self,item,Rect2(pos-draw_size*0.5,draw_size),false)
	draw_rect(Rect2(wrist-Vector2(8,5),Vector2(16,11)),skin)
	draw_rect(Rect2(wrist+Vector2(-8,2),Vector2(6,8)),skin.lightened(0.1))


func _draw_page_turn() -> void:
	if turn_direction == 0 or wallet_open: return
	var t := clampf(turn_elapsed / TURN_SECONDS, 0, 1)
	var spine := 752.0
	var edge := spine + 169.0 * cos(t * PI) * turn_direction
	var lift := sin(t * PI)
	# At its midpoint the sheet is edge-on. Keep both corners on the same side of the rings.
	if absf(edge-spine) < 0.5: return
	var outer_bottom := spine + (edge-spine)*1.04
	var fold := PackedVector2Array([Vector2(spine,174),Vector2(edge,181-30*lift),Vector2(outer_bottom,357-19*lift),Vector2(spine,350)])
	draw_colored_polygon(fold,Color(0.23,0.22,0.24,lift*0.88))
	draw_line(fold[1],fold[2],Color(0.85,0.82,0.75,lift),2)


func _gui_input(event: InputEvent) -> void:
	if not browsing:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			accept_event()
			touch.emit("browse","")
		return
	if event is InputEventMouse:
		var point: Vector2 = (event.position-_origin)/maxf(0.001,_scale)
		var target := -1
		for index in range(hits.size()-1,-1,-1):
			if hits[index].rect.has_point(point):
				target = index
				break
		# Cursor changes may synchronously update hover. Dispatch the pressed prop first.
		hover = target
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and target>=0:
			_activate(target)
			return
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if target>=0 else Control.CURSOR_ARROW
		queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		touch.emit("leave","")
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next"):
		hover=posmod(hover+(-1 if event.is_action_pressed("ui_left") else 1),maxi(1,hits.size()))
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept") and hover>=0 and hover<hits.size():_activate(hover)

func _activate(index: int) -> void:
	var target: Dictionary=hits[index]
	accept_event()
	touch.emit(target.kind,target.id)
