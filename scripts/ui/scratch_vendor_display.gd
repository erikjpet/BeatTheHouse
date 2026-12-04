extends Control

signal touch(kind: String, id: String)
const Art := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const SIZE := Vector2(1000,640)
const PAPER := Color("#f3e0b6")
const INK := Color("#32251e")
var portraits := {}
var room: PixelSceneCanvas
var vendor_character: Dictionary
var browsing := false
var props: Texture2D
var glass: Array = []
var sleeves: Array = []
var wallet: Array = []
var selected := {}
var page := 0
var wallet_page := 0
var wallet_open := false
var away := false
var exit_fraction := 1.0
var clock_text := ""
var market_note := ""
var gambler_note := ""
var return_bid := false
var notice := ""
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
	props=load("res://assets/art/environments/swap_case_and_binder.png")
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


func _draw() -> void:
	_scale = minf(size.x / SIZE.x, size.y / SIZE.y)
	_origin = (size - SIZE * _scale) * 0.5
	draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	hits.clear()
	# One transparent fixture at either distance. The room paints behind it.
	draw_rect(Rect2(528,89,134,128), Color("#211821"))
	draw_rect(Rect2(534,95,122,93), Color("#704951"))
	draw_rect(Rect2(538,99,114,85), Color("#48343e"))
	if not away or exit_fraction < 1.0:
		var foot := Vector2(595, 203)
		if away: foot += Vector2(340, -19) * exit_fraction
		room._draw_character_actor_member({"id":"fixture:swap_table"}, {}, vendor_character, 0, false, foot, 2.47, self)
		if browsing and not away: _hit(Rect2(foot - Vector2(82,194),Vector2(164,170)), "talk", "")
	_tablecloth()
	_case()
	_book()
	if browsing:
		_draw_page_turn()
		_counter()
		var wanted := Rect2(691,119,277,63)
		draw_rect(Rect2(706,177,5,29), Color("#684e3d"))
		draw_rect(Rect2(951,177,5,29), Color("#684e3d"))
		draw_rect(wanted, Color("#d6c49e"))
		_label(gambler_note, wanted.position+Vector2(10,21), INK, 14)
		_label("Vince buys two prints per set.", wanted.position+Vector2(10,39), INK, 12)
		if return_bid: _label("From home: gambler pays 25% extra once.", wanted.position+Vector2(10,55), INK, 11)
		if away: _paper(Rect2(518,150,189,33),"BACK AFTER THE GAS RUN",11)
	else:
		_plaque(Rect2(127,480,746,107),"BACK SOON" if away else "VINCE’S SWAP TABLE",58)


func _tablecloth() -> void:
	var top := PackedVector2Array([Vector2(48,187),Vector2(951,187),Vector2(997,467),Vector2(3,467)])
	draw_colored_polygon(top, Color("#35303c"))
	draw_rect(Rect2(26,619,22,20), Color("#17171d"))
	draw_rect(Rect2(954,619,22,20), Color("#17171d"))
	draw_rect(Rect2(3,464,994,165), Color("#211e29"))
	draw_rect(Rect2(3,464,994,8), Color("#574654"))
	for x in [12,246,595,983]:
		draw_line(Vector2(x,474), Vector2(x-3,629), Color("#302a37"), 3)
	draw_line(Vector2(4,629), Vector2(996,629), Color("#4d3b49"), 3)


# Source coordinates are measured on the artist's 730 by 365 reference grid.
func _prop(source: Rect2, target: Rect2) -> void:
	var atlas_scale := props.get_size() / Vector2(730,365)
	draw_texture_rect_region(props,target,Rect2(source.position*atlas_scale,source.size*atlas_scale))

func _case() -> void:
	_prop(Rect2(0,34,336,127), Rect2(8,108,567,88))
	_prop(Rect2(0,161,336,181), Rect2(8,196,567,253))
	for index in mini(6,glass.size()):
		var row := floori(index/3.0)
		var rect := Rect2(87+(index%3)*144-row*10,206+row*78,116+row*7,70)
		_item(glass[index],rect)
	if browsing:
		_plaque(Rect2(217,401,151,24),"UNDER GLASS",12)

func _book() -> void:
	# Preserve the leather edges, spine and steel rings around six wide ticket sleeves.
	var pages := Rect2(0,112,0,222)
	var placed := Rect2(0,199,0,275)
	var strips := [[344,52,579,40],[396,44,619,143],[518,45,762,41],[563,42,803,142],[691,38,945,41]]
	for strip: Array in strips:
		pages.position.x=strip[0]
		pages.size.x=strip[1]
		placed.position.x=strip[2]
		placed.size.x=strip[3]
		_prop(pages,placed)
	for i in 6:
		var column := i%2
		var row := floori(i/2.0)
		var rect := Rect2(628+column*183,224+row*71,123,59)
		var index := page*6+i
		if index<sleeves.size(): _item(sleeves[index],rect)
	if not browsing: return
	_paper(Rect2(627,437,96,24),"‹  PREVIOUS",10)
	_hit(Rect2(593,430,150,42),"page", "-1")
	_paper(Rect2(853,437,84,24),"TURN  ›",11)
	_hit(Rect2(824,430,145,42),"page","1")
	_label("%d / %d" % [page+1,maxi(1,ceili(sleeves.size()/6.0))],Vector2(766,456),PAPER,12)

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
	var spine := 783.0
	var edge := spine + 166.0 * cos(t * PI) * turn_direction
	var lift := sin(t * PI)
	var fold := PackedVector2Array([Vector2(spine,218),Vector2(edge,221-30*lift),Vector2(edge+7,450-19*lift),Vector2(spine,449)])
	draw_colored_polygon(fold,Color(0.23,0.22,0.24,lift*0.88))
	draw_line(fold[1],fold[2],Color(0.85,0.82,0.75,lift),2)

func _item(item: Dictionary, rect: Rect2) -> void:
	var box:=bool(item.get("box",false))
	var type_id:=str(item.get("type_id","golden_vault" if item.get("product")=="booster" else "two_fer"))
	if not portraits.has(type_id) and Art.BACKGROUND_PATHS.has(type_id):
		portraits[type_id]=load(Art.BACKGROUND_PATHS[type_id])
	var paper:=Rect2(rect.position+Vector2(5,2),rect.size-Vector2(13,9))
	if box:
		var edge:=paper.position+Vector2(paper.size.x,0)
		draw_colored_polygon(PackedVector2Array([edge,edge+Vector2(8,5),edge+Vector2(8,paper.size.y+5),edge+Vector2(0,paper.size.y)]),Color("#725836"))
	draw_rect(paper.grow(2),Color("#aa9471") if box else Color("#8a9190"))
	var art: Texture2D=portraits.get(type_id)
	if art!=null:draw_texture_rect(art,paper,false)
	if box:
		draw_rect(Rect2(paper.position+Vector2(0,paper.size.y-15),Vector2(paper.size.x,15)),Color("#2d2820"))
		_label("BOOSTER BOX" if item.get("product")=="booster" else "PACK BUNDLE",paper.end-Vector2(paper.size.x-4,3),PAPER,10)
	if item.get("foil",false):draw_line(paper.position+Vector2(3,5),paper.position+Vector2(paper.size.x*0.66,paper.size.y-5),Color(0.67,0.96,0.86,0.58),2)
	if not browsing: return
	_paper(Rect2(rect.end-Vector2(35,16),Vector2(39,16)),"$%d"%item.price,11)
	if selected.get("id")==item.id:draw_rect(rect.grow(3),Color("#eab86f"),false,2)
	_hit(rect.grow(3),"select",item.id)

func _counter() -> void:
	# The player's wallet unfolds over the front edge, leaving the display visible.
	var purse:=Rect2(768,481,202,55)
	draw_rect(purse,Color("#583d31"))
	draw_rect(purse.grow(-4),Color("#33261f"),false,2)
	_label("YOUR WALLET   %d" % wallet.size(),purse.position+Vector2(16,32),PAPER,15)
	_hit(purse,"wallet","")
	if wallet_open:
		_drawing_wallet=true
		draw_rect(Rect2(607,203,367,268),Color("#45322b"))
		draw_rect(Rect2(613,209,355,256),Color("#685045"),false,2)
		_label("Your tickets & boxes",Vector2(630,238),PAPER,17)
		for i in 6:
			var index:=wallet_page*6+i
			if index<wallet.size():_item(wallet[index],Rect2(628+(i%2)*159,249+floori(i/2.0)*56,138,50))
		_paper(Rect2(632,430,104,24),"‹ PREVIOUS",11)
		_hit(Rect2(628,425,118,37),"wallet_page","-1")
		_paper(Rect2(837,430,103,24),"NEXT ›",11)
		_hit(Rect2(825,425,127,37),"wallet_page","1")
	_drawing_wallet=false
	var slip:=Rect2(32,472,557,119)
	draw_rect(slip.grow(2),Color("#462f25"))
	draw_rect(slip,Color("#e2d2ad"))
	if selected.is_empty():
		_label("VINCE’S SWAP TABLE", Vector2(49,503), INK,15)
		_label("Choose a print under the glass or in a sleeve.",Vector2(49,531),INK,17)
	else:
		_label(str(selected.get("label",selected.name)),Vector2(49,499),INK,17)
		_label(str(selected.get("detail","")),Vector2(49,523),INK,13)
		_label(str(selected.get("info","")),Vector2(49,537),INK,11,520)
		var ask:=int(selected.price)
		if ask>0 and not away:
			var price_tag:=Rect2(47,542,180,32)
			_plaque(price_tag,("TAKE $" if selected.get("owned",false) else "PAY $")+str(ask),15)
			_hit(price_tag,"trade","")
			if not selected.get("cargo",false):
				_paper(Rect2(247,542,195,32),"Talk price with Vince",14)
				_hit(Rect2(247,542,195,32),"talk","")
		if away:_label("Vince took his tote to the gas station.",Vector2(49,566),INK,14)
		var offset:=0
		for buyer in ["Gambler","Collector"]:
			var offer:=int(selected.get(buyer,0))
			if offer<=0:continue
			var note:=Rect2(610+offset*174,552,164,32)
			_paper(note,"%s  $%d" % [buyer,offer],12)
			_hit(note,"visitor",buyer)
			offset+=1
	_label(clock_text,Vector2(38,588),INK,11,540)
	_label(market_note,Vector2(38,615),PAPER,12)
	if not notice.is_empty():_label(notice,Vector2(604,521),Color("#ffe4a5"),12,155)
	_plaque(Rect2(851,599,119,31),"STEP BACK",13)
	_hit(Rect2(839,589,146,50),"leave","")

func _paper(rect: Rect2,words: String,font: int) -> void:
	draw_rect(rect,Color("#ede0ba"))
	_label(words,rect.position+Vector2(5,rect.size.y*0.72),INK,font)

func _plaque(rect: Rect2,words: String,font: int) -> void:
	draw_rect(rect,Color("#242623"))
	draw_rect(rect.grow(-2),Color("#a9936d"),false,1)
	_label(words,rect.position+Vector2(8,rect.size.y*0.69),PAPER,font)

func _label(words: String,pos: Vector2,color: Color,font: int,width: int=-1) -> void:
	draw_string(ThemeDB.fallback_font,pos,words,HORIZONTAL_ALIGNMENT_LEFT,width,font,color)

func _hit(rect: Rect2,kind: String,id: String) -> void:
	# The wallet sits on top of the binder. Covered pockets cannot receive input.
	if wallet_open and kind in ["select","page"] and rect.position.x>580 and rect.position.y<467 and not _drawing_wallet: return
	hits.append({"rect":rect,"kind":kind,"id":id})
	if hits.size()-1==hover:draw_rect(rect.grow(1),Color("#efc78e"),false,2)

var _drawing_wallet := false

func _has_point(local: Vector2) -> bool:
	var point := (local - _origin) / maxf(0.001, _scale)
	if not Rect2(Vector2.ZERO, SIZE).has_point(point): return false
	# Keep the visible room around the upright glass, Vince and the signs clickable.
	if point.y >= 188: return true
	if Rect2(12,110,560,82).has_point(point) or Rect2(528,89,134,115).has_point(point): return true
	if browsing and Rect2(691,119,277,69).has_point(point): return true
	var foot := Vector2(595,203) + (Vector2(340,-19) * exit_fraction if away else Vector2.ZERO)
	return (not away or exit_fraction < 1.0) and Rect2(foot - Vector2(82,194),Vector2(164,190)).has_point(point)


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
