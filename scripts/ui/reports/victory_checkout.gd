extends "res://scripts/ui/reports/victory_cashout_art.gd"

signal claim_requested(kind: String, id: String)
signal report_requested
signal retry_requested
signal payout_sound(cue: String, gain_db: float, profile_id: String)

const Profile := preload("res://scripts/ui/scratch_opening_profile.gd")
enum Phase { OPEN, CHOOSE, SAVING, SEAL, RECEIPT, TEAR, DONE, PRIZE }
const OPEN_TIME := 2.85
const SEAL_TIME := 2.65
const TEAR_TIME := 0.56

var run_id := 0
var receipt_open := false
var reduced := false
var retry_needed := false
var prize_only := false
var route := ""
var prize := ""
var detail := ""
var selected: Dictionary = {}
var stock: Array[Dictionary] = []
var phase := Phase.OPEN
var elapsed := 0.0
var page := 0
var keyboard := false
var cursor := ""
var down := ""
var pointer := Vector2.ZERO
var origin := Vector2.ZERO
var dragging := false
var message := ""
var placed := 1.0
var deal := 1.0
var flight_from := Vector2.ZERO
# The game surface loads these samples with the run UI, after the title.
var Foley: Script = load("res://scripts/ui/audio/roadside_material_audio.gd")
var sound: Node
var row := Rect2()
var pocket := Rect2()
var bond := Rect2()
var receipt := Rect2()
var per_page := 4


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	accessibility_name = "Victory cashout table"
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	mouse_exited.connect(func():
		if not keyboard and down.is_empty():
			cursor = ""
			queue_redraw())
	_layout()


func _layout() -> void:
	if size.x <= 0 or size.y <= 0: return
	var ratio := size.aspect()
	var compact_width := mini(roundi(size.x),get_window().size.x)
	if ratio>=1.45 and compact_width<=660:
		field = Vector2(600,360)
		bond = Rect2(24,55,276,131)
		pocket = Rect2(337,47,235,140)
		row = Rect2(42,226,516,100)
		per_page = 3
	elif ratio >= 1.53:
		field = Vector2(1000,576)
		bond = Rect2(46,98,444,211)
		pocket = Rect2(566,94,374,203)
		row = Rect2(67,369,866,157)
		per_page = 4
	elif ratio >= 1.12:
		field = Vector2(740,516)
		bond = Rect2(29,91,339,164)
		pocket = Rect2(419,80,284,175)
		row = Rect2(48,314,644,153)
		per_page = 3
	else:
		field = Vector2(500,730)
		bond = Rect2(26,86,344,164)
		pocket = Rect2(168,247,298,159)
		row = Rect2(38,480,424,183)
		per_page = 2
	var unit := minf(size.x/field.x,size.y/field.y)
	board = Transform2D(0,Vector2.ONE*unit,0,(size-field*unit)*0.5)
	var w := minf(500,field.x-64)
	receipt = Rect2((field.x-w)*0.5,field.y*0.16,w,field.y*0.70)
	page = clampi(page,0,_pages()-1)
	if keyboard and cursor.begins_with("card/"):
		page = floori(float(int(cursor.get_slice("/",1))) / per_page)
	queue_redraw()


func present(owner_id: int, ending: String, reward: Dictionary, offered: Array, carried: Array, reduce_motion: bool, ready_to_claim: bool, ending_only := false) -> void:
	if props.is_empty():
		prepare_plates()
	if sound == null:
		sound = Foley.new()
		add_child(sound)
	var fresh := run_id != owner_id
	run_id = owner_id
	route = ending
	reduced = reduce_motion
	prize_only = ending_only
	prize = str(reward.get("prize",""))
	detail = str(reward.get("detail",""))
	if not fresh and receipt_open: return
	stock.clear()
	if not prize_only:
		for offer: Dictionary in offered:
			var texture: Texture2D
			var product := str(offer.get("product",""))
			if product in ["booster","bundle","pack"]:
				var print_set := Profile.STOCK.print_for(offer)
				match product:
					"booster": texture = print_set.lid
					"bundle": texture = print_set.sleeve
					"pack": texture = print_set.single_pack
			stock.append(_stock_entry("offer",str(offer.marker_id),offer,texture))
		for item: Dictionary in carried:
			stock.append(_stock_entry("hand",str(item.id),item,null))
	if fresh:
		page = 0
		selected = {}
		message = ""
		receipt_open = false
		phase = _revealed_phase() if reduced else Phase.OPEN
		elapsed = 0.0
		placed = 1.0
		deal = 1.0
		down = ""
		dragging = false
		cursor = ""
		keyboard = false
		if not reduced: _cue(Foley.TAB_FREE)
		grab_focus.call_deferred()
	elif not selected.is_empty():
		if not stock.any(func(item): return _same_item(item,selected)):
			selected = {}
	retry_needed = not prize_only and (not ready_to_claim or stock.is_empty())
	if retry_needed:
		message = "Your payout is waiting to save."
	elif not fresh:
		message = ""
		if phase == Phase.SAVING: phase = Phase.CHOOSE
	_layout()
	_describe()


func _stock_entry(kind: String, id: String, data: Dictionary, texture: Texture2D) -> Dictionary:
	var path := str(data.get("icon_path",""))
	if texture == null and not path.is_empty() and ResourceLoader.exists(path):
		texture = load(path)
	return {"kind":kind,"id":id,"title":str(data.display_name),"texture":texture,
		"ribbon": ("HOUSE OFFER  /  "+str(data.tier_label).to_upper()) if not str(data.get("tier_label","")).is_empty() else "HOUSE OFFER",
		"detail": str(data.get("contents",data.get("detail","")))}


func _same_item(a: Dictionary, b: Dictionary) -> bool:
	return a.get("kind")==b.get("kind") and a.get("id")==b.get("id")


func _pages() -> int:
	return maxi(1,ceili(float(stock.size())/per_page))


func _turn_page(direction: int) -> void:
	var next := clampi(page+direction,0,_pages()-1)
	if next==page: return
	page = next
	deal = 1.0 if reduced else 0.0
	if keyboard: cursor = "card/%d" % (page*per_page)
	_cue(Foley.SLIP)
	_describe()
	queue_redraw()


func _choose(index: int, start: Vector2) -> void:
	if phase!=Phase.CHOOSE or index<0 or index>=stock.size(): return
	selected = stock[index]
	flight_from = start
	placed = 1.0 if reduced else 0.0
	message = ""
	_cue(Foley.SLEEVE_FREE)
	if keyboard: cursor = "seal"
	_describe()
	queue_redraw()


func _revealed_phase() -> Phase:
	return Phase.PRIZE if prize_only else Phase.CHOOSE


func _recap_button() -> Rect2:
	return Rect2(field.x * 0.5 - 110, field.y - 69, 220, 44)


func _activate(target: String) -> void:
	match phase:
		Phase.OPEN:
			phase = _revealed_phase()
			elapsed = 0.0
			cursor = "card/0" if keyboard and not stock.is_empty() else ""
		Phase.PRIZE:
			if target == "report":
				phase = Phase.DONE
				report_requested.emit()
				return
		Phase.CHOOSE:
			if target.begins_with("card/"):
				var index := int(target.get_slice("/",1))
				_choose(index,_card_rect(index).get_center())
			elif target == "back": _turn_page(-1)
			elif target == "next": _turn_page(1)
			elif target == "seal":
				if retry_needed:
					retry_requested.emit()
				elif not selected.is_empty():
					phase = Phase.SAVING
					claim_requested.emit(str(selected.kind),str(selected.id))
		Phase.SEAL:
			_finish_seal()
		Phase.RECEIPT:
			if target == "tear":
				phase = Phase.TEAR
				elapsed = 0.0
				_cue(Foley.RELEASE)
				if reduced: _finish_tear()
	_describe()
	queue_redraw()


func _finish_tear() -> void:
	phase = Phase.DONE
	report_requested.emit()


func show_error(text: String) -> void:
	phase = Phase.CHOOSE
	message = text
	cursor = "seal"
	_describe()
	queue_redraw()


func show_receipt(kept: String) -> void:
	receipt_open = true
	if not selected.is_empty() and (kept==str(selected.title) or kept.begins_with(str(selected.title)+":")):
		kept = str(selected.title)
	else:
		selected = {}
		for item in stock:
			if kept == str(item.title) or kept.begins_with(str(item.title)+":"):
				selected = item.duplicate()
				kept = str(item.title)
				break
	selected["title"] = kept
	placed = 1
	phase = Phase.SEAL
	elapsed = 0.0
	down = ""
	dragging = false
	message = ""
	_cue(Foley.SLIP)
	if reduced: _finish_seal()
	_describe()
	queue_redraw()


func _finish_seal() -> void:
	phase = Phase.RECEIPT
	elapsed = 0.0
	cursor = "tear" if keyboard else ""
	_cue(Foley.FOIL_PRINT)
	_describe()


func reset() -> void:
	# The checkout stays in the tree between runs. Drop this payout's
	# artwork and offers once the recap takes over.
	props.clear()
	stock.clear()
	selected = {}
	run_id = 0
	receipt_open = false
	down = ""
	cursor = ""
	dragging = false
	if sound != null and sound.is_node_ready(): sound.silence()
	hide()


func _cue(clip: AudioStreamWAV) -> void:
	if sound != null and sound.is_node_ready() and is_visible_in_tree(): sound.tap(clip,-12.5)


func _prize_sound(banking: bool) -> void:
	match route:
		RunState.CREW_HEIST_ROUTE:
			payout_sound.emit("impact_stack" if banking else "impact_metal", -10.0, "coin_pusher")
		RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
			payout_sound.emit("roulette_chip_sweep" if banking else "roulette_chip_stack", -10.0, "roulette_table")
		_: _cue(Foley.FOIL_PRINT)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or run_id==0: return
	var previous := elapsed
	elapsed += delta
	match phase:
		Phase.OPEN:
			if previous<0.58 and elapsed>=0.58:
				_cue(Foley.LID_STOP if route==RunState.CREW_HEIST_ROUTE else Foley.SLEEVE_FREE)
			if previous<1.33 and elapsed>=1.33:
				_prize_sound(false)
			if elapsed>=OPEN_TIME:
				_activate("spread")
		Phase.SEAL:
			if previous<0.33 and elapsed>=0.33: _prize_sound(true)
			if previous<0.73 and elapsed>=0.73: _cue(Foley.TOOTH)
			if previous<1.47 and elapsed>=1.47: _cue(Foley.LID_STOP)
			if previous<1.95 and elapsed>=1.95: _cue(Foley.SLIP)
			if elapsed>=SEAL_TIME: _finish_seal()
		Phase.TEAR:
			if elapsed>=TEAR_TIME:
				_finish_tear()
				return
		Phase.CHOOSE:
			if placed>=1 and deal>=1: return
			var before := placed
			placed = minf(1,placed+delta/0.44)
			deal = minf(1,deal+delta/0.32)
			if before<1 and placed>=1: _cue(Foley.LAND)
		_:
			return
	queue_redraw()


func _heading() -> String:
	match route:
		RunState.CREW_HEIST_ROUTE: return "The crew made it out."
		RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID: return "Linda’s gold signature."
		RunState.GRAND_CASINO_SHOWDOWN_ROUTE: return "Rourke pays out."
		_: return "You beat the House."


func _card_rect(index: int) -> Rect2:
	var first := page*per_page
	var n := maxi(1,mini(per_page,stock.size()-first))
	var w := minf(206,(row.size.x-15*(per_page-1))/per_page)
	var left := row.get_center().x-(w*n+15*(n-1))*0.5
	return Rect2(left+(index-first)*(w+15),row.position.y,w,row.size.y)


func _page_tab(forward: bool) -> Rect2:
	var w := maxf(34,row.position.x-15)
	return Rect2(field.x-w-8 if forward else 8.0, row.get_center().y-31,w,62)


func _target(at: Vector2) -> String:
	match phase:
		Phase.OPEN, Phase.SEAL: return "spread"
		Phase.PRIZE: return "report" if _recap_button().has_point(at) else ""
		Phase.RECEIPT: return "tear" if receipt.grow(8).has_point(at) else ""
		Phase.CHOOSE:
			if pocket.grow(5).has_point(at) and (retry_needed or not selected.is_empty()): return "seal"
			for index in range(page*per_page,mini(stock.size(),(page+1)*per_page)):
				if _card_rect(index).grow(4).has_point(at): return "card/%d" % index
			if page>0 and _page_tab(false).has_point(at): return "back"
			if page+1<_pages() and _page_tab(true).has_point(at): return "next"
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = board.affine_inverse()*event.position
		keyboard = false
		cursor = _target(pointer)
		if event is InputEventMouseMotion:
			if down.begins_with("card/") and pointer.distance_to(origin)>8: dragging = true
		elif event is InputEventMouseButton:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed and phase==Phase.CHOOSE:
				_turn_page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.canceled:
					down = ""
					dragging = false
				elif event.pressed:
					grab_focus()
					down = cursor
					origin = pointer
				else:
					var was := down
					down = ""
					if dragging:
						if pocket.grow(12).has_point(pointer): _choose(int(was.get_slice("/",1)),pointer)
						elif absf(pointer.x-origin.x)>70: _turn_page(1 if pointer.x<origin.x else -1)
					elif was=="tear" and pointer.y-origin.y>18: _activate("tear")
					elif not was.is_empty() and was==cursor: _activate(was)
					dragging = false
		mouse_default_cursor_shape = CURSOR_DRAG if dragging else (CURSOR_POINTING_HAND if not cursor.is_empty() else CURSOR_ARROW)
		queue_redraw()
		accept_event()
	elif event.is_pressed() and not event.is_echo():
		keyboard = true
		if event.is_action_pressed("ui_accept"):
			if cursor.is_empty() and phase==Phase.CHOOSE: _navigate(1)
			match phase:
				Phase.RECEIPT: _activate("tear")
				Phase.PRIZE: _activate("report")
				_: _activate(cursor)
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_prev"):
			_navigate(-1)
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next"):
			_navigate(1)
		else: return
		accept_event()


func _navigate(direction: int) -> void:
	if phase!=Phase.CHOOSE: return
	var count := stock.size()
	var total := count + int(not selected.is_empty() or retry_needed)
	if total==0: return
	var index := -1 if direction>0 else 0
	if cursor.begins_with("card/"): index = int(cursor.get_slice("/",1))
	elif cursor=="seal": index = count
	index = posmod(index+direction,total)
	cursor = "seal" if index==count else "card/%d" % index
	if index<count:
		var next := floori(float(index)/per_page)
		if next!=page: _turn_page(next-page)
		cursor = "card/%d" % index
	_describe()
	queue_redraw()


func _describe() -> void:
	var parts := PackedStringArray([_heading(),prize])
	if not message.is_empty(): parts.append(message)
	if phase == Phase.PRIZE: parts.append("Press Accept to view the run recap.")
	elif phase==Phase.RECEIPT: parts.append("Stored at home. Tear off the run report.")
	elif phase==Phase.CHOOSE:
		parts.append("Use the arrows to browse. Press accept to put one keepsake in the envelope, then press again to seal it.")
		if cursor.begins_with("card/"):
			var index := int(cursor.get_slice("/",1))
			if index>=0 and index<stock.size(): parts.append(str(stock[index].title))
		if not selected.is_empty(): parts.append("In the envelope: "+str(selected.title)+". Seal for home.")
	accessibility_description = " ".join(parts)


func _draw() -> void:
	if props.is_empty() or run_id==0: return
	_table()
	var open := clampf(elapsed/OPEN_TIME,0,1) if phase==Phase.OPEN else 1.0
	var spread := smoothstep(0.65,1.0,open)
	var sealed := clampf(elapsed/SEAL_TIME,0,1) if phase==Phase.SEAL else (1.0 if receipt_open else 0.0)
	var receipt_mix := smoothstep(0.64,1.0,sealed)
	if receipt_mix<1:
		var away := smoothstep(0.52,0.87,sealed)
		var top := Vector2(0,-field.y*away)
		var short_table := field.y<400
		var font_size := 25 if short_table else (38 if field.x>750 else 31)
		_ink("BEAT THE HOUSE   /   VICTORY CASHOUT",top+Vector2(31,21 if short_table else 33),field.x-62,11 if short_table else 12,BRASS)
		_ink(_heading(),top+Vector2(30,47 if short_table else 72),field.x-60,font_size,CREAM,false,true)
		var intro_width := minf(field.x-70,640)
		var intro_at := Vector2(field.x*0.5,field.y*0.53)
		if prize_only:
			var height_before_button := 2.0 * (_recap_button().position.y - intro_at.y - 12.0)
			intro_width = minf(intro_width, height_before_button * 450.0 / 214.0)
		var intro_size := Vector2(intro_width,intro_width*214/450)
		var intro := Rect2(intro_at-intro_size*0.5,intro_size)
		var stage := intro if prize_only else Rect2(intro.position.lerp(bond.position,spread)+top,intro.size.lerp(bond.size,spread))
		if spread>0 and not prize_only:
			_draw_stock(spread,sealed)
			var envelope := Rect2(pocket.position+Vector2(field.x*(1-spread),0.0)+top,pocket.size)
			_envelope(envelope,selected if placed>0.43 else {},smoothstep(0.29,0.48,sealed),
				cursor=="seal",phase==Phase.CHOOSE and not selected.is_empty(),retry_needed)
			if phase==Phase.CHOOSE and placed<1 and not selected.is_empty():
				_flying_choice()
			if dragging and down.begins_with("card/"):
				var index := int(down.get_slice("/",1))
				if index>=0 and index<stock.size():
					_stock_card(Rect2(pointer-Vector2(68,57),Vector2(136,114)),stock[index],false,true,0.07)
			if sealed>0:
				_press_stamp(envelope,sealed)
		_prize_plate(stage,route,prize,detail,smoothstep(0.03,0.62,open),smoothstep(0.22,0.45,sealed))
		if sealed>0 and sealed<0.45:
			_bank_prize(sealed)
		if phase == Phase.PRIZE:
			var button := _recap_button()
			_paper(button, BRASS if cursor == "report" else PAPER)
			_ink("View run recap", button.position + Vector2(5, 28), button.size.x - 10, 19, INK, true, true)
		if phase==Phase.OPEN and open<0.64:
			_ink("Tap to reveal the prize" if prize_only else "Tap to lay out the keepsakes", Vector2(0,field.y-33), field.x, 15, PAPER, true)
		if phase==Phase.CHOOSE and not message.is_empty():
			var line := Rect2(22,field.y-42,field.x-44,32)
			draw_rect(line,INK)
			_wrapped(message,line.grow(-4),15,CREAM,2,true)
	if receipt_mix>0:
		_draw_receipt(receipt_mix)


func _draw_stock(spread: float, sealed: float) -> void:
	var retire := smoothstep(0.03,0.5,sealed)
	var y := row.position.y-24
	var visible_spread := spread*(1-retire)
	if visible_spread<0.1: return
	_ink("Choose one keepsake",Vector2(row.position.x,y),row.size.x,25,Color(CREAM,visible_spread),false,true)
	if _pages()>1:
		var page_label := "%d / %d" % [page+1,_pages()]
		_ink(page_label,Vector2(row.end.x-66,y),66,15,BRASS,true)
	draw_line(Vector2(row.position.x,y+8),Vector2(row.end.x,y+8),Color(BRASS,visible_spread*0.6),1)
	var first := page*per_page
	for i in range(first,mini(stock.size(),first+per_page)):
		var item: Dictionary = stock[i]
		var rect := _card_rect(i)
		var index := i-first
		var t := smoothstep(index*0.055,0.78+index*0.055,minf(spread,deal))
		var dealt := Vector2(field.x*0.5-rect.size.x/2,field.y+rect.size.y)
		rect.position = dealt.lerp(rect.position,t)
		rect.position += Vector2((rect.get_center().x-field.x*0.5)*retire,field.y*0.65*retire)
		var key := "card/%d" % i
		var is_selected := _same_item(item,selected)
		var focus := key==cursor and not dragging
		rect.position.y -= 4 if is_selected or focus else 0
		_stock_card(rect,item,is_selected,focus,lerpf(-0.18,(-0.014 if index%2==0 else 0.012),t))
	if _pages()>1 and spread>0.9:
		for forward: bool in [false,true]:
			if (forward and page+1>=_pages()) or (not forward and page==0): continue
			var tab := _page_tab(forward)
			_paper(tab,BRASS if cursor==("next" if forward else "back") else PAPER)
			var dir := 1 if forward else -1
			var c := tab.get_center()
			draw_polyline(PackedVector2Array([c+Vector2(-4*dir,-7),c+Vector2(4*dir,0),c+Vector2(-4*dir,7)]),INK,2.5)
	if phase==Phase.CHOOSE and message.is_empty():
		var hint := "← →  Browse     Enter  Choose or seal" if keyboard else "Tap a keepsake or slide it into the envelope."
		if cursor.begins_with("card/"):
			var index := int(cursor.get_slice("/",1))
			if index>=0 and index<stock.size() and not str(stock[index].detail).is_empty():
				hint = str(stock[index].detail)
		_wrapped(hint,Rect2(23,row.end.y+8,field.x-46,field.y-row.end.y-18),14,PAPER,2,true)


func _flying_choice() -> void:
	var t := smoothstep(0,1,placed)
	var end := pocket.position+pocket.size*Vector2(0.5,0.35)
	var center := flight_from.lerp(end,t)-Vector2(0,sin(PI*t)*48)
	var extent := Vector2(112,84).lerp(Vector2(39,26),t)
	if placed<0.92:
		_space(Rect2(center-extent*0.5,extent),Vector2(112,84),-sin(PI*t)*0.16)
		_paper(Rect2(0,0,112,84),CREAM)
		draw_rect(Rect2(5,5,102,74),WINE,false,1.5)
		_image(selected.get("texture"),Rect2(12,9,88,66))
		draw_set_transform_matrix(board)


func _bank_prize(t: float) -> void:
	var start := bond.position+bond.size*Vector2(0.25,0.5)
	var end := pocket.position+pocket.size*Vector2(0.48,0.33)
	var is_card := route==RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID
	var is_duel := route==RunState.GRAND_CASINO_SHOWDOWN_ROUTE
	var texture: Texture2D = props.players_card if is_card else (props.chip_rack if is_duel else props.bullion)
	for i in (1 if is_card else 3):
		var fly := clampf((t-i*0.047)/0.29,0,1)
		if fly<=0 or fly>=1: continue
		var glide := smoothstep(0,1,fly)
		var at := start.lerp(end,glide)
		at.y -= sin(PI*fly)*(60 if is_card else 40+i*13)
		var extent := Vector2(97,70).lerp(Vector2(40,30),glide)
		if is_card: extent.x *= maxf(0.09,absf(cos(TAU*glide)))
		var rotation := sin(PI*glide)*(-0.18 if is_card else 0.38)
		_space(Rect2(at-extent*0.5,extent),Vector2(100,72),rotation)
		_image(texture,Rect2(0,0,100,72))
		draw_set_transform_matrix(board)


func _press_stamp(envelope: Rect2, t: float) -> void:
	if t<0.39 or t>0.72: return
	var crush := smoothstep(0.39,0.56,t)
	var lift := smoothstep(0.60,0.72,t)
	var at := envelope.position+envelope.size*Vector2(0.85,0.73)
	var height := envelope.size.y*0.66
	at.y -= (1-crush+lift)*height*0.85
	_image(props.stamp,Rect2(at.x-height*0.39,at.y-height,height*0.78,height),Color(1,1,1,crush*(1-lift)))


func _draw_receipt(amount: float) -> void:
	var tear := smoothstep(0,TEAR_TIME,elapsed) if phase==Phase.TEAR else 0.0
	var tug := clampf((pointer.y-origin.y)/90,0,1) if down=="tear" else 0.0
	var r := receipt
	var sheet := Rect2(r.position-Vector2(0,r.size.y*(1-amount)),r.size)
	var w := sheet.size.x
	var h := sheet.size.y
	var seam := h*0.79
	_space(sheet,sheet.size)
	_paper(Rect2(0,0,w,seam),PAPER)
	draw_rect(Rect2(9,8,w-18,seam-16),Color("#b4966b"),false,1)
	_ink("HOUSE CASHIER",Vector2(18,h*0.095),w-36,13,WINE,true)
	_ink("Paid in full",Vector2(18,h*0.215),w-36,36,INK,true,true)
	_rule(h*0.275,18,w-18,WINE)
	var reward_art: Texture2D = props.bullion
	if route==RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID: reward_art = props.players_card
	elif route==RunState.GRAND_CASINO_SHOWDOWN_ROUTE: reward_art = props.chip_rack
	var entries := [[0.315,"ENDING PRIZE",prize,reward_art],[0.55,"STORED KEEPSAKE",selected.get("title",""),selected.get("texture")]]
	for entry: Array in entries:
		var y := h*float(entry[0])
		var label_x := 102.0
		_image(entry[3],Rect2(23,y+2,62,h*0.145))
		_ink(str(entry[1]),Vector2(label_x,y+14),w-label_x-22,12,WINE)
		_wrapped(str(entry[2]),Rect2(label_x,y+20,w-label_x-23,h*0.156),22,INK,2,false,true)
	_rule(seam,5,w-5,WINE,7)

	var stub := Rect2(sheet.position+Vector2(0,seam+tear*tear*field.y*0.65+tug*8),Vector2(w,h-seam))
	_space(stub,stub.size,0.10*tear+0.025*tug)
	var teeth := PackedVector2Array([Vector2(0,stub.size.y),Vector2.ZERO])
	var cuts := ceili(w/12.0)
	for i in cuts:
		var x := w*i/cuts
		teeth.append(Vector2(x+w/cuts*0.5,3.5))
		teeth.append(Vector2(w*(i+1)/cuts,0))
	teeth.append(stub.size)
	draw_colored_polygon(teeth,BRASS if cursor=="tear" else CREAM)
	_ink("Tear off run report   ↓",Vector2(11,stub.size.y*0.57),w-22,21,INK,true,true)
	for i in 7:
		draw_line(Vector2(14+i*3.5,12),Vector2(14+i*3.5,stub.size.y-12),Color("#95785d"),1+i%2)
	draw_set_transform_matrix(board)
	if amount<1.0:
		var start_y := maxf(sheet.position.y-2,(board.affine_inverse()*Vector2.ZERO).y)
		var mask := Rect2(r.position.x-16,start_y,r.size.x+32,r.position.y-start_y)
		var mask_pixels := board*mask
		var uv := Rect2(mask_pixels.position/size*MAT.get_size(),mask_pixels.size/size*MAT.get_size())
		draw_texture_rect_region(MAT,mask,uv,Color("#c2d4c6"))
	var port := Rect2(r.position-Vector2(13,13),Vector2(w+26,19))
	draw_rect(Rect2(port.position+Vector2(0,4),port.size),SHADOW)
	draw_rect(port,BRASS)
	draw_rect(port.grow(-4),INK)
	for x: float in [port.position.x+7,port.end.x-7]:
		draw_circle(Vector2(x,port.get_center().y),2.0,CREAM)
