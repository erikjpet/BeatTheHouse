extends Control

signal touch(kind: String, id: String)
signal item_placed(id: String)
const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
# Warm the package textures with the run UI, before the first visit to the table.
const PACKAGE_ART := preload("res://data/scratch_openings/after_hours_art.tres")
const SIZE := Vector2(1000,600)
const TOP_MARGIN := 80.0
const BINDER_CAPACITY := 8
const CHAIR := Rect2(444,60,190,145)
const VENDOR_SCALE := 4.1
const VENDOR_FOOT := Vector2(539,273)
var room: PixelSceneCanvas
var vendor_character: Dictionary
var sal_table := false
var sal_note := ""
var browsing := false
const Layout := preload("res://scripts/core/scratch_ticket_trade.gd").Layout
const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Stock := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")
const TradePile := preload("res://scripts/core/tickets/scratch_trade_pile.gd")
var glass: Array = []
var sleeves: Array = []
var wallet: Array = []
var pile: Array = []
var pile_offer := 0
var page := 0
var wallet_page := 0
var wallet_open := false
var reviewing_pile := false
var away := false:
	set(value):
		if away != value: ink.invalidate()
		away = value
var exit_fraction := 1.0
var hits: Array = []
var hover := -1
var keyboard_browsing := false
var room_label_opacity := 0.0
var click := preload("res://scripts/ui/table_click.gd").new()
var last_prop := {}
var restock_run: RunState
var placement_queue: Array = []
var stock_items := {}
var destinations := {}
var held_id := ""
var placing_time := 0.0
var reduced_motion := false:
	set(value):
		if reduced_motion != value: ink.invalidate()
		reduced_motion = value
const PLACE_SECONDS := 1.12
const STOCK_PILE := Vector2(525,171)
var turn_direction := 0
var turn_elapsed := 0.0
const TURN_SECONDS := 0.24
var _origin := Vector2.ZERO
var _scale := 1.0
var ink := PaintLayers.new()


func _ready() -> void:
	set_browsing(false)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ink.set_texture_filter(RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR)
	theme_changed.connect(repaint)
	resized.connect(repaint)
	mouse_exited.connect(func():hover=-1;queue_redraw())


func set_browsing(value: bool) -> void:
	browsing = value
	keyboard_browsing = false
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if value else Control.CURSOR_POINTING_HAND
	hover = -1
	click.reset()
	last_prop = {}
	if not value: turn_direction = 0
	repaint()


## Call this after changing the stock, wallet, pile or page.
func repaint() -> void:
	ink.invalidate()
	queue_redraw()


func _draw() -> void:
	ink.begin(self, Rect2(Vector2.ZERO, size))
	_scale = minf(size.x / SIZE.x, size.y / SIZE.y)
	_origin = (size - SIZE * _scale) * 0.5 + Vector2.DOWN * TOP_MARGIN * _scale
	ink.still("table", null, _table)
	ink.draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	_prompts()
	ink.finish()
	if ink.clock_was_read: ItemArt.Finish.keep_shining(self)


func _request_table_prints() -> Array[String]:
	var requested: Array[String] = []
	# The headless renderer needs texture creation on the main thread.
	if OS.has_feature("web") or OS.has_feature("nothreads") or DisplayServer.get_name() == "headless":
		return requested
	var cards := glass.duplicate()
	if not (browsing and wallet_open):
		cards.append_array(sleeves.slice(page * BINDER_CAPACITY, (page + 1) * BINDER_CAPACITY))
	for item: Dictionary in cards:
		if not item.has("type_id") or placement_queue.has(item.id):
			continue
		var path := ItemArt.Background.plate_path(item.type_id, ItemArt.Background.Edition.of(item))
		if not path.is_empty() and not requested.has(path) and not ResourceLoader.has_cached(path) \
				and ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			requested.append(path)
	return requested


func _table() -> void:
	ink.draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	hits.clear()
	ink.draw_rect(CHAIR,Color("#32232d"))
	ink.draw_rect(CHAIR.grow(-7),Color("#744458"))
	if away:
		var note := Rect2(CHAIR.position + Vector2(28, 12), Vector2(134, 58))
		ink.draw_rect(note, Color("#efe1ba"))
		ink.draw_rect(Rect2(note.position + Vector2(45, -3), Vector2(44, 7)), Color("#c6ad80"))
		ink.draw_string(ThemeDB.fallback_font, note.position + Vector2(0, 25), "GAS STATION", HORIZONTAL_ALIGNMENT_CENTER, note.size.x, 15, Color("#392f2e"))
		ink.draw_string(ThemeDB.fallback_font, note.position + Vector2(0, 46), "Ticket restock", HORIZONTAL_ALIGNMENT_CENTER, note.size.x, 16, Color("#392f2e"))
	ink.live(_vendor)
	destinations.clear()
	if browsing: _hit(_seat_hit(), "chair" if away else "talk", "")
	_cloth()
	# Decode ticket faces while drawing packages. Keep the resources alive
	# for the normal edition lookups in the case and the open binder.
	var requested := _request_table_prints()
	_case_and_boxes()
	var prints: Array[Resource] = []
	for path in requested:
		prints.append(ResourceLoader.load_threaded_get(path))
	_case_tickets_and_glass()
	_binder()
	prints.clear()
	ink.live(_draw_page_turn)
	_wallet()
	_trade_pile()
	ink.live(_draw_placement)
	if sal_table and browsing:
		ink.draw_string(ThemeDB.fallback_font, Vector2(42, 412), sal_note, HORIZONTAL_ALIGNMENT_CENTER, 904, 17, Color("#f1e2bb"))
		var leave := Rect2(40, 373, 112, 29)
		ink.draw_rect(leave, Color("#e7d8b9"))
		ink.draw_string(ThemeDB.fallback_font, leave.position + Vector2(0, 19), "Step back", HORIZONTAL_ALIGNMENT_CENTER, leave.size.x, 15, Color("#342f2c"))
		_hit(leave, "leave", "")


func _vendor() -> void:
	var foot := VENDOR_FOOT
	if away: foot += Vector2(383,-13) * exit_fraction
	var stocking := not away and not placement_queue.is_empty()
	var pose := "idle"
	if stocking:
		pose = "stock_left" if _uses_left_arm(str(placement_queue.front())) else "stock_right"
		foot += _reach_offset()
	if not away or exit_fraction < 1.0:
		room._draw_character_actor_member({"id":"fixture:swap_table","pose":pose}, {}, vendor_character, 0, false, foot, VENDOR_SCALE, ink)


func _prompts() -> void:
	if browsing and hover >= 0 and hover < hits.size():
		var hit: Dictionary = hits[hover]
		var bounds: Rect2 = hit.get("art_rect",hit.rect)
		VisualStyle.draw_object_focus(ink,bounds.grow(2))
		if keyboard_browsing and has_focus(): _draw_prop_label(hit,bounds)
	if not browsing and room.room_guides_visible():
		var side := (16.0 if room.small_screen_mode else 12.0) * SIZE.x / room._ticket_furniture_rect().size.x
		var rect := Rect2(Vector2(944, 433) - Vector2.ONE * side, Vector2.ONE * side)
		PixelSceneCanvas.RoomObjectGuide.draw(ink, rect, true, false, PixelSceneCanvas.VisualStyleScript.high_contrast_enabled)
		if room_label_opacity > 0.015:
			ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var font := get_theme_default_font()
			var text := "Sal’s table · Browse" if sal_table else "Swap Table · Browse"
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10
			var plate := Rect2(Vector2((size.x - width) * 0.5, 0), Vector2(width, 19))
			var accent := PixelSceneCanvas.RoomObjectGuide.tint(true, true, PixelSceneCanvas.VisualStyleScript.high_contrast_enabled)
			PixelSceneCanvas.RoomObjectGuide.draw_plate(ink, plate, accent, 0.65, room_label_opacity)
			ink.draw_string(font, plate.position + Vector2(5, 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Color.WHITE, room_label_opacity))


func _shape(points: Array, tint: Color) -> void:
	ink.draw_colored_polygon(PackedVector2Array(points), tint)


func _cloth() -> void:
	_shape([Vector2(40,473),Vector2(832,462),Vector2(980,485),Vector2(939,508),Vector2(120,510)],Color(0.035,0.025,0.06,0.38))
	for x: int in [100,873]:
		ink.draw_line(Vector2(x,388),Vector2(x+22,490),Color("#302f3b"),9)
		ink.draw_line(Vector2(x+76,385),Vector2(x-3,486),Color("#55505c"),7)
	_shape([Vector2(52,153),Vector2(924,153),Vector2(989,397),Vector2(685,409),Vector2(19,401)],Color("#393448"))
	_shape([Vector2(19,397),Vector2(685,405),Vector2(989,391),Vector2(976,444),Vector2(897,460),Vector2(733,458),Vector2(688,473),Vector2(333,465),Vector2(239,475),Vector2(30,451)],Color("#292532"))
	_shape([Vector2(19,397),Vector2(44,406),Vector2(56,452),Vector2(30,451)],Color("#514152"))
	_shape([Vector2(239,404),Vector2(265,411),Vector2(249,469),Vector2(234,474)],Color("#322b3c"))
	_shape([Vector2(686,405),Vector2(707,406),Vector2(690,470),Vector2(674,471)],Color("#403546"))
	_shape([Vector2(945,398),Vector2(972,394),Vector2(947,452),Vector2(928,456)],Color("#211f2b"))


func _case_and_boxes() -> void:
	_shape([Vector2(61,169),Vector2(500,165),Vector2(537,350),Vector2(527,376),Vector2(42,383),Vector2(36,360)],Color("#332c36"))
	_shape([Vector2(36,346),Vector2(537,336),Vector2(530,369),Vector2(40,377)],Color("#52505a"))
	_shape([Vector2(65,155),Vector2(499,151),Vector2(534,341),Vector2(36,351)],Color("#92969a"))
	_shape([Vector2(72,163),Vector2(493,159),Vector2(524,335),Vector2(46,344)],Color("#243839"))
	_shape([Vector2(75,167),Vector2(490,164),Vector2(517,330),Vector2(51,339)],Color("#25332f"))
	ink.draw_line(Vector2(76,168),Vector2(488,164),Color("#182629"),3)
	ink.draw_line(Vector2(73,169),Vector2(53,335),Color("#19292b"),3)
	if sal_table:
		return
	var index := 0
	for series: String in Series.SETS:
		var x := 78.0 + index * 139.0
		var y := 170.0 - index
		var card := Rect2(x+9,y,111,16)
		ink.draw_rect(card.grow(1), Color("#37382f"))
		ink.draw_rect(card,Color("#e5d5ae"))
		ink.draw_rect(Rect2(card.position,Vector2(5,card.size.y)),Series.SETS[series].tint.darkened(0.28))
		ink.draw_string(ThemeDB.fallback_font,card.position+Vector2(5,12),Series.name_of(series),HORIZONTAL_ALIGNMENT_CENTER,card.size.x-5,12,Color("#342f2c"))
		if index > 0: ink.draw_line(Vector2(x-4,y+3),Vector2(x-6,266),Color("#46514a"),2)
		var slots := [Rect2(x+92,y+18,44,43), Rect2(x-2,y+18,94,82), Rect2(x+92,y+61,44,39)]
		for place in Stock.FORMATS.size():
			var item_index := index * Stock.FORMATS.size() + place
			if item_index < glass.size(): _item(glass[item_index],slots[place])
		index += 1


func _case_tickets_and_glass() -> void:
	if sal_table:
		for n in glass.size():
			_item(glass[n], Rect2(100 + n * 196, 180, 165, 133))
	ink.draw_line(Vector2(62,274),Vector2(507,269),Color("#48564c"),2)
	var singles_start := Series.SETS.size() * Stock.FORMATS.size()
	for i in glass.size()-singles_start:
		_item(glass[singles_start+i],_featured_slot(i))
	_shape([Vector2(76,166),Vector2(490,163),Vector2(517,330),Vector2(51,339)],Color(0.53,0.8,0.86,0.075))
	_shape([Vector2(101,166),Vector2(129,165),Vector2(59,255),Vector2(64,215)],Color(0.77,0.91,0.95,0.22))
	_shape([Vector2(411,163),Vector2(419,163),Vector2(288,334),Vector2(279,334)],Color(0.77,0.91,0.95,0.14))
	ink.draw_line(Vector2(67,156),Vector2(496,152),Color("#cee0dc"),2)
	ink.draw_line(Vector2(39,350),Vector2(531,340),Color("#bcc6c3"),3)
	ink.draw_line(Vector2(40,355),Vector2(529,345),Color("#777981"),2)
	ink.draw_line(Vector2(42,372),Vector2(528,365),Color("#353541"),3)
	for pin: Vector2 in [Vector2(68,159),Vector2(495,155),Vector2(42,347),Vector2(528,337)]:
		ink.draw_circle(pin,2.5,Color("#444951"))
		ink.draw_line(pin-Vector2(1,1),pin+Vector2(1,0),Color("#dfd5ba"),1)
	for x: int in [104,451]:
		var y := 353 if x == 104 else 347
		ink.draw_rect(Rect2(x,y,20,17),Color("#302e34"))
		ink.draw_rect(Rect2(x+3,y,14,11),Color("#bdaf93"))
		ink.draw_rect(Rect2(x+7,y+4,6,5),Color("#58515a"))


func _featured_slot(index: int) -> Rect2:
	return Rect2(73+index*144,277-index*2,126,56)


func _binder() -> void:
	_shape([Vector2(572,171),Vector2(742,163),Vector2(761,166),Vector2(913,163),Vector2(951,347),Vector2(941,361),Vector2(770,362),Vector2(751,357),Vector2(566,370),Vector2(554,359)], Color("#562c3d"))
	_shape([Vector2(579,177),Vector2(741,169),Vector2(750,181),Vector2(750,348),Vector2(570,360)],Color("#b9aa92"))
	_shape([Vector2(762,175),Vector2(906,170),Vector2(938,344),Vector2(760,353)],Color("#b8ab99"))
	_shape([Vector2(581,174),Vector2(741,166),Vector2(748,175),Vector2(747,343),Vector2(571,353)],Color("#3f414d"))
	_shape([Vector2(765,173),Vector2(906,166),Vector2(935,340),Vector2(762,347)],Color("#4c4b58"))
	ink.draw_line(Vector2(751,175),Vector2(754,346),Color("#211f29"),7)
	for i in BINDER_CAPACITY:
		var leaf := floori(i / 4.0)
		var row := floori((i % 4) / 2.0)
		var x := 582 - row*3 if leaf == 0 else 771 + row*3
		var pocket := Rect2(x + (i%2)*77,181+row*74,69,67)
		ink.draw_rect(pocket.grow(2),Color("#697079"))
		ink.draw_rect(pocket,Color("#363944"))
		var index := page*BINDER_CAPACITY + i
		if index < sleeves.size() and not (browsing and wallet_open): _item(sleeves[index], pocket.grow(-3))
		_shape([pocket.position+Vector2(3,1),pocket.position+Vector2(18,1),pocket.position+Vector2(3,17)],Color(0.84,0.88,0.91,0.22))
		ink.draw_line(pocket.position,pocket.position+Vector2(pocket.size.x,0),Color("#a2a3a8"),1.5)
	ink.draw_dashed_line(Vector2(562,355),Vector2(572,184),Color("#a57774"),1.3,5)
	ink.draw_dashed_line(Vector2(769,358),Vector2(935,353),Color("#a57774"),1.3,5)
	ink.draw_line(Vector2(570,356),Vector2(742,348),Color("#746c6c"),1)
	ink.draw_line(Vector2(765,350),Vector2(935,342),Color("#787074"),1)
	for y: int in [195,254,313]:
		ink.draw_circle(Vector2(744,y),3.7,Color("#25232b"))
		ink.draw_circle(Vector2(762,y),3.7,Color("#25232b"))
		ink.draw_arc(Vector2(753,y),9,PI*0.92,TAU*1.02,12,Color("#24222b"),5)
		ink.draw_arc(Vector2(753,y-1),9,PI,TAU,12,Color("#c2b9ac"),3)
	if browsing and not wallet_open:
		_page_corners(page,sleeves.size(),"page",Rect2(569,326,359,29),BINDER_CAPACITY)


func _page_corners(current: int, count: int, kind: String, strip: Rect2, per_page := 6) -> void:
	var pages := maxi(1,ceili(float(count)/per_page))
	var caption := "Binder" if kind=="page" else ("Trade pile" if reviewing_pile else "Your wallet")
	if kind == "wallet_page" and count == 0 and not pile.is_empty():
		caption = "All items in trade pile"
	elif count==0: caption += " · empty"
	else: caption += " · %d / %d" % [current+1,pages]
	ink.draw_string(ThemeDB.fallback_font,strip.position+Vector2(74,22),caption,HORIZONTAL_ALIGNMENT_CENTER,strip.size.x-148,12,Color("#f4e6cd"))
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
		_shape([Vector2(563,114),Vector2(737,106),Vector2(753,114),Vector2(928,106),Vector2(951,348),Vector2(937,364),Vector2(749,361),Vector2(562,369),Vector2(552,353)],Color("#614333"))
		for i in 6:
			var index := wallet_page*6+i
			var pocket := Rect2(572+(i%2)*177,119+floori(i/2.0)*71,166,68)
			ink.draw_rect(pocket,Color("#422f2a"))
			if index < wallet.size():
				_item(wallet[index], pocket.grow(-4), not reviewing_pile)
			ink.draw_line(pocket.position,pocket.position+Vector2(pocket.size.x,0),Color("#b29373"),2)
		_page_corners(wallet_page,wallet.size(),"wallet_page",Rect2(569,328,359,30))
	var purse := Rect2(757,364,96,35)
	ink.draw_rect(Rect2(765,360,39,13),Color("#d4bd88"))
	ink.draw_rect(Rect2(775,357,31,14),Color("#839b93"))
	_shape([purse.position+Vector2(4,1),purse.position+Vector2(90,-2),purse.end+Vector2(2,-5),purse.end-Vector2(3,0),purse.end-Vector2(92,-2),purse.position+Vector2(-2,4)],Color("#785343"))
	ink.draw_line(purse.position+Vector2(4,5),purse.position+Vector2(87,2),Color("#c59c79"),2)
	ink.draw_rect(Rect2(830,374,18,9),Color("#4c322d"))
	ink.draw_circle(Vector2(842,379),2.5,Color("#c8a268"))
	if browsing:
		ink.draw_string(ThemeDB.fallback_font,purse.position+Vector2(5,23),"WALLET",HORIZONTAL_ALIGNMENT_CENTER,62,12,Color("#f2daaf"))
		_hit(purse.grow(5),"wallet","")


func _trade_pile() -> void:
	if pile.is_empty(): return
	var mat := Rect2(513,367,101,32)
	ink.draw_rect(mat.grow(1),Color("#242027"))
	ink.draw_rect(mat,Color("#53434a"))
	var shown := mini(pile.size(),5)
	var pile_bounds := mat
	for i in shown:
		var center := mat.get_center() + Vector2((i - (shown - 1) * 0.5) * 3, -i)
		var footprint := ItemArt.draw_on_table(ink,pile[pile.size()-shown+i],center,reduced_motion,Transform2D(0,Vector2.ONE*_scale,0,_origin))
		pile_bounds = pile_bounds.merge(footprint)
	if not browsing: return
	_hit(pile_bounds,"pile","")
	var slip := Rect2(621,365,128,36)
	var available := pile_offer > 0 and not away
	var heading := "Sell whole pile" if available else "Trade pile"
	var detail := "%d items · $%d" % [pile.size(), pile_offer]
	if away: detail = "Vince is away"
	elif pile.size() == 1: detail = "Add one more item"
	elif not available: detail = "No bulk bid this set"
	ink.draw_rect(Rect2(slip.position + Vector2(1,2),slip.size),Color("#342722"))
	ink.draw_rect(slip,Color("#efe1ba") if available else Color("#c8b99d"))
	ink.draw_string(ThemeDB.fallback_font,slip.position+Vector2(0,16),heading,HORIZONTAL_ALIGNMENT_CENTER,slip.size.x,15,Color("#392f2e"))
	ink.draw_string(ThemeDB.fallback_font,slip.position+Vector2(0,31),detail,HORIZONTAL_ALIGNMENT_CENTER,slip.size.x,12,Color("#4b4236"))
	if available: _hit(slip,"offer_pile","")


func _item(item: Dictionary, slot: Rect2, show_wallet_offer := false) -> void:
	if item.is_empty(): return
	destinations[item.id] = slot
	if placement_queue.has(item.id): return
	var art_slot := slot.grow(-2)
	var pile_button := Rect2()
	if show_wallet_offer and not sal_table:
		var can_add := TradePile.can_stage(item)
		var slip := Rect2(Vector2(slot.end.x - 68, slot.position.y if can_add else slot.get_center().y - 17), Vector2(68, 34))
		art_slot.size.x = slip.position.x - 3 - art_slot.position.x
		_draw_wallet_offer(slip, int(item.price), int(item.get("unpaid_prize", 0)))
		if can_add:
			pile_button = Rect2(Vector2(slip.position.x, slip.end.y + 2), Vector2(slip.size.x, 24))
	var art_rect := ItemArt.draw_on_table(ink,item,art_slot.get_center(),reduced_motion,Transform2D(0,Vector2.ONE*_scale,0,_origin))
	if browsing:
		_hit(slot,"select",item.id)
		hits.back().art_rect = art_rect
		if pile_button.has_area():
			ink.draw_rect(pile_button, Color("#2d453e"))
			ink.draw_rect(pile_button, Color("#accc9b"), false, 1.0)
			ink.draw_string(ThemeDB.fallback_font, pile_button.position + Vector2(0, 16), "Add to pile", HORIZONTAL_ALIGNMENT_CENTER, pile_button.size.x, 11, Color("#eff7e4"))
			_hit(pile_button, "add_to_pile", item.id)


func _draw_wallet_offer(slip: Rect2, price: int, unpaid_prize: int) -> void:
	var font := ThemeDB.fallback_font
	var writing := Color("#3b302a")
	ink.draw_rect(Rect2(slip.position + Vector2(1, 2), slip.size), Color("#342722"))
	ink.draw_rect(slip, Color("#efe1ba"))
	var heading := "Vince’s bid" if price > 0 else "Vince"
	var amount := "$%d" % price if price > 0 else ("Away" if away else "No bid")
	if unpaid_prize > 0:
		heading = "Unpaid win"
		amount = "$%d" % unpaid_prize
	var amount_size := 16 if font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= slip.size.x - 4 else 13
	ink.draw_string(font, slip.position + Vector2(0, 13), heading, HORIZONTAL_ALIGNMENT_CENTER, slip.size.x, 11, writing)
	ink.draw_string(font, slip.position + Vector2(0, 29), amount, HORIZONTAL_ALIGNMENT_CENTER, slip.size.x, amount_size, writing)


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


func _has_point(local: Vector2) -> bool:
	if price_screen_rect().has_point(local): return true
	var point := (local - _origin) / maxf(0.001,_scale)
	if not Rect2(Vector2(0,-TOP_MARGIN), SIZE).has_point(point): return false
	if browsing and wallet_open and _target_at(local) >= 0: return true
	if Rect2(20,153,967,283).has_point(point): return true
	return _seat_hit().has_point(point)


func price_screen_rect() -> Rect2:
	var factor := minf(size.x / SIZE.x, size.y / SIZE.y)
	var origin := (size - SIZE * factor) * 0.5 + Vector2.DOWN * TOP_MARGIN * factor
	return Rect2(origin + Vector2(70, -16) * factor, Vector2(288, 170) * factor)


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
	ink.invalidate()


func _process(delta: float) -> void:
	if not browsing and room != null and room.room_guides_visible():
		var visible_label := room.showing_room_names() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		var target := float(visible_label)
		var next := lerpf(room_label_opacity, target, 1.0 - exp(-14.0 * delta))
		if room.reduce_motion or absf(next - target) < 0.01:
			next = target
		if room_label_opacity != next:
			room_label_opacity = next
			queue_redraw()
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


func _pickup(id: String) -> Vector2:
	var move: Dictionary = restock_run.narrative_flags[Layout.KEY].get("moving_from_case",{})
	if move.get("id","") == id: return _featured_slot(move.slot).get_center()
	return STOCK_PILE


func _uses_left_arm(id: String) -> bool:
	return _into_case(id) or _pickup(id) != STOCK_PILE


func _reach_offset() -> Vector2:
	if placement_queue.is_empty() or reduced_motion: return Vector2.ZERO
	var t := clampf(placing_time/PLACE_SECONDS,0,1)
	var id := str(placement_queue.front())
	var hand_target := _pickup(id).lerp(_stock_slot(id).get_center(),smoothstep(0.20,0.75,t))
	var reach := smoothstep(0.0,0.20,t)*(1.0-smoothstep(0.75,1.0,t))
	var offset := hand_target - STOCK_PILE
	return Vector2(clampf(offset.x*0.57,-188,165),clampf(offset.y*0.22,0,32))*reach


func _draw_placement() -> void:
	if away or placement_queue.is_empty(): return
	var id := str(placement_queue.front())
	var item: Dictionary = stock_items.get(id,{})
	if item.is_empty(): return
	var shoulder := VENDOR_FOOT + _reach_offset() + Vector2(-24 if _uses_left_arm(id) else 24,-45)*VENDOR_SCALE
	var home := shoulder + Vector2(6,68)
	var pile := _pickup(id)
	var slot := _stock_slot(id)
	var end := slot.get_center()
	var t := clampf(placing_time / (0.18 if reduced_motion else PLACE_SECONDS),0,1)
	var travel := smoothstep(0.20,0.75,t)
	var pos := pile.lerp(end,travel)
	if not reduced_motion: pos.y -= sin(travel*PI)*38
	for layer in mini(3,placement_queue.size()):
		ink.draw_rect(Rect2(STOCK_PILE+Vector2(-17+layer,2-layer*2),Vector2(33,9)),Color("#eadabe").darkened(layer*0.10))
	var wrist := home.lerp(pile,smoothstep(0.0,0.20,t)) if t<0.20 else pos if t<0.75 else end.lerp(home,smoothstep(0.75,1.0,t))
	var elbow := shoulder.lerp(wrist,0.52)+Vector2(8,18)
	var model: Dictionary = vendor_character.get("model",{})
	var jacket := Color(str(model.get("jacket_color","#25223d")))
	var skin := Color(str(model.get("skin_color","#9b684f")))
	var seam := Color(str(model.get("accent_color","#ef476f"))).darkened(0.55)
	var arm := PackedVector2Array([shoulder,elbow,wrist])
	ink.draw_polyline(arm,VisualStyle.DARK,20,true)
	ink.draw_polyline(arm,jacket,15,true)
	ink.draw_polyline(arm,seam,4,true)
	ItemArt.draw_on_table(ink,item,pos,reduced_motion,Transform2D(0,Vector2.ONE*_scale,0,_origin))
	ink.draw_rect(Rect2(wrist-Vector2(8,5),Vector2(16,11)),skin)
	ink.draw_rect(Rect2(wrist+Vector2(-8,2),Vector2(6,8)),skin.lightened(0.1))


func _draw_page_turn() -> void:
	if turn_direction == 0 or wallet_open: return
	var t := clampf(turn_elapsed / TURN_SECONDS, 0, 1)
	var spine := 752.0
	var edge := spine + 169.0 * cos(t * PI) * turn_direction
	var lift := sin(t * PI)
	if absf(edge-spine) < 0.5: return
	var outer_bottom := spine + (edge-spine)*1.04
	var fold := PackedVector2Array([Vector2(spine,174),Vector2(edge,181-30*lift),Vector2(outer_bottom,357-19*lift),Vector2(spine,350)])
	ink.draw_colored_polygon(fold,Color(0.23,0.22,0.24,lift*0.88))
	ink.draw_line(fold[1],fold[2],Color(0.85,0.82,0.75,lift),2)


func _target_at(local: Vector2) -> int:
	var point := (local-_origin)/maxf(0.001,_scale)
	for i in range(hits.size()-1,-1,-1):
		if hits[i].rect.has_point(point): return i
	return -1


func _prop_at(local: Vector2) -> Dictionary:
	if not _has_point(local): return {}
	if not browsing: return {"kind":"browse","id":""}
	var i := _target_at(local)
	if i>=0: return hits[i]
	return {}


func _same_prop(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and a.kind==b.get("kind","") and a.id==b.get("id","")


func _draw_prop_label(prop: Dictionary, bounds: Rect2) -> void:
	var caption := _prop_label(prop)
	if caption.is_empty(): return
	var font := ThemeDB.fallback_font
	var width := minf(SIZE.x-16,font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+16)
	var x := clampf(bounds.get_center().x-width*0.5,8,SIZE.x-width-8)
	var label_rect := Rect2(x,bounds.position.y-30,width,25)
	PixelSceneCanvas.RoomObjectGuide.draw_plate(ink, label_rect, PixelSceneCanvas.RoomObjectGuide.tint(true, true, VisualStyle.high_contrast_enabled), 1.0)
	ink.draw_string(font,label_rect.position+Vector2(8,18),caption,HORIZONTAL_ALIGNMENT_LEFT,width-12,16,VisualStyle.WHITE)


func _get_tooltip(at_position: Vector2) -> String:
	return _prop_label(_prop_at(at_position))


func _prop_label(prop: Dictionary) -> String:
	match prop.get("kind",""):
		"browse": return "Vince is at the gas station for the ticket restock" if away else "Browse the swap table"
		"select":
			var row: Dictionary = stock_items.get(prop.id,{})
			var label := str(row.get("name","Item"))
			if int(row.get("price",0))>0:
				label += " · %s $%d" % ["Bid" if row.get("owned",false) else "Ask",row.price]
			return "Inspect " + label
		"leave": return "Step back from the table"
		"talk": return "Talk to Sal" if sal_table else "Talk to Vince"
		"chair": return "Read Vince’s restock note"
		"page", "wallet_page": return "Previous page" if prop.id=="-1" else "Next page"
		"wallet":
			if sal_table: return "Close wallet" if wallet_open else "Open your ticket wallet"
			if reviewing_pile: return "Open your wallet"
			return "Back to the binder" if wallet_open else "Open your wallet to sell or build a trade pile"
		"add_to_pile": return "Add %s to trade pile" % stock_items.get(prop.id, {}).get("name", "item")
		"pile": return "Review trade pile"
		"offer_pile": return "Review Vince’s offer of $%d for all %d items" % [pile_offer,pile.size()]
	return ""


func resume_browsing() -> void:
	grab_focus()
	hover = -1
	if not hits.is_empty(): hover = _keyboard_start()
	queue_redraw()


func _keyboard_start() -> int:
	if hover>=0 and hover<hits.size(): return hover
	var first := -1
	for i in hits.size():
		if _same_prop(last_prop,hits[i]): return i
		if first<0 and hits[i].kind=="select": first=i
	return maxi(0,first)


func _neighbor(start: int, direction: Vector2) -> int:
	var origin: Vector2 = hits[start].rect.get_center()
	var best := start
	var best_score := INF
	for i in hits.size():
		var offset: Vector2 = hits[i].rect.get_center()-origin
		var forward := offset.dot(direction)
		if forward<=1: continue
		var score := forward + 3.0*absf(offset.cross(direction))
		if score<best_score:
			best_score = score
			best = i
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		keyboard_browsing = false
		click.completed(event)
		hover = _target_at(event.position) if browsing else -1
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if not browsing or hover>=0 else CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		keyboard_browsing = false
		var prop := _prop_at(event.position)
		var key := "%s/%s" % [prop.kind,prop.id] if not prop.is_empty() else ""
		if click.completed(event,key):
			last_prop = prop
			touch.emit(prop.kind,prop.id)
	elif not browsing:
		if event.is_action_pressed("ui_accept"):
			accept_event()
			touch.emit("browse","")
	elif event.is_action_pressed("ui_cancel"):
		accept_event()
		touch.emit("leave","")
	elif not hits.is_empty():
		var start := _keyboard_start()
		if event.is_action_pressed("ui_accept"):
			accept_event()
			last_prop = hits[start]
			touch.emit(last_prop.kind,last_prop.id)
			return
		if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
			var delta := -1 if event.is_action_pressed("ui_focus_prev") else 1
			hover = posmod(start+delta,hits.size()) if hover>=0 or not last_prop.is_empty() else start
		else:
			var direction := Vector2.ZERO
			if event.is_action_pressed("ui_left"): direction=Vector2.LEFT
			elif event.is_action_pressed("ui_right"): direction=Vector2.RIGHT
			elif event.is_action_pressed("ui_up"): direction=Vector2.UP
			elif event.is_action_pressed("ui_down"): direction=Vector2.DOWN
			else: return
			hover = _neighbor(start,direction) if hover>=0 or not last_prop.is_empty() else start
		last_prop = hits[hover]
		keyboard_browsing = true
		accessibility_description = _prop_label(last_prop)
		accept_event()
		queue_redraw()
