extends "res://scripts/ui/victory_cashout_art.gd"

const OXBLOOD := Color("#743844")
const MUTED := Color("#675846")
const RULE := Color("#baa078")
const NOTE_ART := ["items/inside_man.png","items/roadside_map.png","items/numbers_slips.svg","games/cards.png","items/suitcase.png"]
const NOTE_NAMES := ["Crew","World","Numbers","Games","Deliveries"]
const ROW_COUNTS := {"money":6,"debt":6,"items":8}

var report_model: Dictionary = {}
var areas: Dictionary = {}
var pictures: Dictionary = {}
var lists := {"money":[],"debt":[],"items":[]}
var pages := {"money":0,"debt":0,"items":0}
var money_max := {"cash":1,"chips":1}
var notes: Array = []
var note_details: Array = []
var issue := 1.0
var peak_heat := 0
var legs := 0
var current_clock := ""
var heat := 0
var kept_name := ""
var kept_detail := ""
var pending_choice := false


func _paper_area(rect: Rect2, tint: Color, offset := 0.0) -> Vector2:
	var arrival := (1.0-smoothstep(offset,offset+0.40,issue))*9.0
	draw_set_transform_matrix(board.translated_local(rect.position+Vector2(0,arrival)))
	_paper(Rect2(Vector2.ZERO,rect.size),tint)
	draw_rect(Rect2(Vector2(4,4),rect.size-Vector2(8,8)),Color("#b89b70"),false,1)
	return rect.size


func _right(label: String, at: Vector2, width: float, points: int, ink: Color, font: Font = DISPLAY) -> void:
	draw_string(font,at,label,HORIZONTAL_ALIGNMENT_RIGHT,width,points,ink)


func _fit_line(text: String, at: Vector2, width: float, points: int, ink: Color) -> void:
	var font := ThemeDB.fallback_font
	while points>9 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>width:
		points-=1
	_ink(text,at,width,points,ink)


func _panel(key: String, title: String, ink: Color, offset: float) -> Vector2:
	var dims := _paper_area(areas[key],CREAM,offset)
	_ink(title,Vector2(12,24),dims.x-20,19,ink,false,true)
	draw_line(Vector2(11,31),Vector2(dims.x-11,31),RULE,1)
	return dims


func _region(texture: Texture2D, rect: Rect2) -> void:
	if not texture: return
	var ext := texture.get_size()
	var factor := maxf(rect.size.x/ext.x,rect.size.y/ext.y)
	var region := rect.size/factor
	draw_texture_rect_region(texture,rect,Rect2((ext-region)/2,region))


func _header() -> void:
	var dims := _paper_area(areas.header,PAPER)
	var result: Dictionary = report_model.get("outcome",{})
	var won := bool(result.get("won",false))
	var color := GREEN if won else OXBLOOD
	var photo_width := clampf(dims.x*0.22,115,226)
	var photo := Rect2(10,10,photo_width,dims.y-20)
	draw_rect(photo,Color("#28383c"))
	if pictures.get("backdrop") or pictures.get("venue"):
		_region(pictures.get("backdrop"),photo)
		_region(pictures.get("venue"),photo)
	else:
		_image(pictures.get("outcome"),photo.grow(-14))
	draw_rect(photo,Color("#a68a60"),false,2)
	draw_rect(Rect2(photo.position.x,photo.end.y-21,photo.size.x,21),Color("#252c29",0.93))
	_ink(str(result.get("environment_name","Last stop")),Vector2(photo.position.x+5,photo.end.y-5),photo.size.x-10,13,CREAM)
	for x in [14,photo.end.x-9]:
		draw_line(Vector2(x,12),Vector2(x+5,17),BRASS,3)
	var score_width := clampf(dims.x*0.27,145,280)
	var divider := dims.x-score_width
	var left := photo.end.x+16
	var width := divider-left-10
	var status := "VICTORY" if won else ("WALKED AWAY" if result.get("key")=="abandoned" else "RUN CLOSED")
	_ink("BEAT THE HOUSE   /   "+status,Vector2(left,23),width,12,color)
	_wrapped(str(result.get("title","Run complete")),Rect2(left,29,width,48),32,INK,2,false,true)
	_wrapped(str(result.get("how","")),Rect2(left,82,width,dims.y-88),16,MUTED,4)
	for y in range(7,int(dims.y-5),9):
		draw_line(Vector2(divider,y),Vector2(divider,y+4),RULE,1.4)
	var sx := divider+13
	_ink("FINAL SCORE",Vector2(sx,23),score_width-18,12,color)
	var score: Dictionary = report_model.get("score",{})
	var total := int(score.get("final_score",0))
	var seal_size := 28.0 if score_width>208 else 0.0
	var number := str(roundi(total*smoothstep(0.03,0.80,issue)))
	_wrapped(number,Rect2(sx,28,score_width-23-seal_size*1.7,58),48,color,1,false,true)
	var calc := "$%d put to work" % int(score.get("money_put_to_work",0))
	if score.get("show_winner_bonus",false): calc += "  ×  %d" % int(score.get("winner_bonus",1))
	_wrapped(calc,Rect2(sx,90,score_width-24,33),15,MUTED,2)
	var center := Vector2(dims.x-42,55)
	if seal_size>0 and issue>=0.74:
		_rosette(center,seal_size,color)
		_ink("WON" if won else "FILED",center+Vector2(-24,5),48,12,color,true,true)
	if seal_size>0 and issue>0.43 and issue<0.98:
		var drop := smoothstep(0.43,0.74,issue)-smoothstep(0.77,0.98,issue)
		_image(pictures.get("stamp"),Rect2(center-Vector2(28,68-24*drop),Vector2(56,57)),Color(1,1,1,minf(1,5*drop)))


func _route_record() -> void:
	var dims := _panel("route","Travel replay",GREEN,0.03)
	_right("%d leg%s" % [legs,"" if legs==1 else "s"],Vector2(dims.x*0.48,23),dims.x*0.52-12,13,MUTED,ThemeDB.fallback_font)
	_ink(current_clock,Vector2(12,dims.y-11),dims.x-127,14,GREEN)
	dims = _panel("heat","Heat",OXBLOOD,0.06)
	_right("%d now   /   %d peak" % [heat,peak_heat],Vector2(dims.x*0.34,23),dims.x*0.66-12,14,OXBLOOD,ThemeDB.fallback_font)


func _settlement() -> void:
	var dims := _panel("payout","Cashier’s record",GREEN,0.12)
	if pending_choice: return
	var reward: Dictionary = report_model.get("meta_reward",{})
	var x := minf(83,dims.x*0.30)
	var top := 39.0
	var art := Rect2(12,top+2,x-16,minf(73,dims.y*0.47))
	draw_circle(art.get_center(),minf(art.size.x,art.size.y)*0.48,Color("#dec391"))
	_rosette(art.get_center(),minf(art.size.x,art.size.y)*0.50,Color("#957444"))
	_image(pictures.get("reward"),art.grow(3))
	var reward_title := "$%d" % int(report_model.get("closing_cash",0))
	var label := "CLOSING BANKROLL"
	if reward.get("visible",false):
		reward_title = str(reward.get("prize",reward.get("title","")))
		label = "ENDING PRIZE" if report_model.get("outcome",{}).get("won",false) else "COLLECTION"
	_ink(label,Vector2(x,top+11),dims.x-x-10,11,OXBLOOD)
	_wrapped(reward_title,Rect2(x,top+15,dims.x-x-12,46),23,INK,2,false,true)
	var mid := dims.y-52
	_rule(mid,12,dims.x-12,RULE)
	if not kept_name.is_empty():
		_image(pictures.get("keepsake"),Rect2(13,mid+6,40,39))
		var tx := 59 if pictures.get("keepsake") else 13
		_ink("TAKEN HOME",Vector2(tx,mid+14),dims.x-tx-10,11,GREEN)
		_wrapped(kept_name,Rect2(tx,mid+16,dims.x-tx-12,33),16,INK,2,false,true)
	else:
		_wrapped(str(report_model.get("outcome",{}).get("where","")),Rect2(13,mid+6,dims.x-26,42),15,MUTED,3)


func _money() -> void:
	var dims := _panel("money","Money flow",GREEN,0.09)
	var data: Array = lists.money
	if data.is_empty():
		_empty_entry("wallet","No recorded money moved.",dims)
		return
	var top := 38.0
	var unknown := int(report_model.get("money_coverage",{}).get("unknown_entry_count",0))
	if unknown>0:
		_ink("%d older entries unrecorded" % unknown,Vector2(13,49),dims.x-24,11,OXBLOOD)
		top += 15
	var height := minf(36,(dims.y-top-8)/maxi(1,_visible_rows("money").size()))
	var index := 0
	for row: Dictionary in _visible_rows("money"):
		var y := top+height*index
		var net := int(row.net)
		var color := GREEN if net>=0 else OXBLOOD
		var money := "%+d chips" % net if row.get("currency")=="chips" else "%s$%d" % ["+" if net>=0 else "−",absi(net)]
		_ink(str(row.get("label","Source")),Vector2(13,y+14),dims.x*0.60,14,INK)
		_right(money,Vector2(dims.x*0.55,y+14),dims.x*0.45-13,15,color)
		var bw := dims.x-28
		var mid := 14+bw*0.5
		var length := bw*0.5*absf(float(net))/float(money_max.get(row.get("currency","cash"),1))*smoothstep(0,0.72,issue)
		draw_line(Vector2(14,y+height-4),Vector2(dims.x-14,y+height-4),Color("#dccaaa"),2)
		draw_line(Vector2(mid,y+height-8),Vector2(mid,y+height-1),MUTED,1)
		if length>0: draw_rect(Rect2(mid if net>=0 else mid-length,y+height-7,length,5),color)
		index += 1


func _debt() -> void:
	var dims := _panel("debt","Debt ledger",OXBLOOD,0.13)
	if lists.debt.is_empty():
		_empty_entry("debt","No loans this run.",dims)
		return
	var rows := _visible_rows("debt")
	var height := minf(44,(dims.y-40)/rows.size())
	for i in rows.size():
		var row: Dictionary = rows[i]
		var at := 36+i*height
		var color := GREEN if row.get("tone")=="settled" else OXBLOOD
		var icon_size := minf(25,height-1)
		_image(pictures.get("debt"),Rect2(11,at,icon_size,icon_size))
		var text_x := 16+icon_size
		var label := str(row.get("lender","Lender"))
		var status := str(row.get("outcome","Outstanding")).capitalize()
		if height<31:
			_ink(label,Vector2(text_x,at+12),dims.x*0.40,12,INK)
			_ink(status,Vector2(dims.x*0.53,at+12),dims.x*0.26,11,color)
			_right("$%d" % int(row.get("amount",0)),Vector2(dims.x*0.74,at+12),dims.x*0.26-10,12,color)
		else:
			_ink(label,Vector2(text_x,at+14),dims.x-text_x-68,15,INK,false,true)
			_right("$%d" % int(row.get("amount",0)),Vector2(dims.x-86,at+14),73,15,color)
			_ink(status,Vector2(text_x,at+29),dims.x-text_x-10,12,MUTED)


func _inventory() -> void:
	var dims := _panel("items","Item tray",GREEN,0.18)
	var rows := _visible_rows("items")
	if rows.is_empty():
		_empty_entry("bag","No items carried, pawned or sold.",dims)
		return
	if rows.size()>4:
		var width := (dims.x-18)*0.5
		var height := (dims.y-40)/ceili(float(rows.size())/2)
		for i in rows.size():
			var item: Dictionary = rows[i]
			var pos := Vector2(10+(i%2)*width,35+floori(float(i)/2)*height)
			var icon := minf(height-2,38)
			_image(item.get("texture"),Rect2(pos,Vector2(icon,icon)))
			_fit_line(str(item.label),pos+Vector2(icon+2,12),width-icon-5,13,INK)
			_ink(str(item.fate),pos+Vector2(icon+2,24),width-icon-5,10,OXBLOOD)
		return
	var cell := (dims.x-19)/rows.size()
	for i in rows.size():
		var row: Dictionary = rows[i]
		var x := 10+i*cell
		var width := cell-3
		var foot := dims.y-10
		var name_height := 34.0
		var icon_size := minf(minf(width-4,foot-38-name_height-21),64)
		var yy := 38+(1-smoothstep(0.08+i*0.06,0.64+i*0.06,issue))*7
		draw_rect(Rect2(x,yy,width,foot-yy),Color("#e4cc9f"))
		draw_rect(Rect2(x+2,yy+2,width-4,foot-yy-4),RULE,false,1)
		_image(row.get("texture"),Rect2(x+(width-icon_size)*0.5,yy+2,icon_size,icon_size))
		_wrapped(str(row.label),Rect2(x+2,foot-16-name_height,width-4,name_height),14,INK,3,true)
		_ink(str(row.fate),Vector2(x+1,foot-5),width-2,11,OXBLOOD,true)


func _empty_entry(icon: String, message: String, dims: Vector2) -> void:
	var h := minf(52,dims.y-46)
	var y := (dims.y+32-h)*0.5
	_image(pictures.get(icon),Rect2(13,y,h,h),Color(1,1,1,0.82))
	_wrapped(message,Rect2(22+h,y+3,dims.x-h-34,h),16,MUTED,3)


func _visible_rows(key: String) -> Array:
	var start := int(pages[key])*int(ROW_COUNTS[key])
	return (lists[key] as Array).slice(start,start+int(ROW_COUNTS[key]))


func _note_strip() -> void:
	var dims := _paper_area(areas.notes,Color("#e9d3a9"),0.21)
	var cell := (dims.x-16)/5
	for i in 5:
		var x := 9+i*cell
		var art_size := clampf(cell*0.25,24,48)
		if i>0: draw_line(Vector2(x-2,9),Vector2(x-2,dims.y-9),RULE,1)
		_image(pictures.get(NOTE_NAMES[i]),Rect2(x+2,9,art_size,art_size))
		_ink(NOTE_NAMES[i],Vector2(x+art_size+6,23),cell-art_size-8,16,GREEN,false,true)
		_wrapped(str(notes[i]) if i<notes.size() else "—",Rect2(x+art_size+6,27,cell-art_size-12,28),14,INK,2)
		if i<note_details.size(): _fit_line(str(note_details[i]),Vector2(x+5,dims.y-12),cell-12,13,MUTED)


func _draw() -> void:
	if report_model.is_empty() or areas.is_empty(): return
	_table()
	_header()
	_route_record()
	_money()
	_debt()
	_settlement()
	_inventory()
	_note_strip()
	draw_set_transform_matrix(board)
	if field.x>850:
		_right(str(report_model.get("seed","")),Vector2(field.x-339,field.y-22),207,13,PAPER,ThemeDB.fallback_font)
