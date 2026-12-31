extends "res://scripts/ui/reports/victory_cashout_art.gd"

const OXBLOOD := Color("#743844")
const MUTED := Color("#675846")
const RULE := Color("#baa078")
const NOTE_ART := ["items/inside_man.png","items/roadside_map.png","items/numbers_slips.svg","games/cards.png","items/suitcase.png"]
const NOTE_NAMES := ["Crew","World","Numbers","Games","Deliveries"]
const ROW_COUNTS := {"money":6,"debt":6,"items":8}

var report_model: Dictionary = {}
var expanded_map := false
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
var route_readout := Node2D.new()
var current_clock := ""
var place_line := ""
var stop_count := 0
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


func _fit_line(text: String, at: Vector2, width: float, points: int, ink: Color, canvas: CanvasItem = self) -> void:
	var font := ThemeDB.fallback_font
	while points>9 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>width:
		points-=1
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, points, ink)


func _panel(key: String, title: String, ink: Color) -> Vector2:
	var rect: Rect2 = areas[key]
	var dims := rect.size
	draw_set_transform_matrix(board.translated_local(rect.position+_docket_offset()))
	_ink(title,Vector2(10,22),dims.x-19,17,ink,false,true)
	draw_line(Vector2(10,29),Vector2(dims.x-10,29),RULE,1)
	return dims


func _docket_offset() -> Vector2:
	return Vector2(30,-6)*(1.0-smoothstep(0.04,0.54,issue))


func _docket() -> void:
	var r: Rect2 = areas.docket
	draw_set_transform_matrix(board.translated_local(r.position+_docket_offset()))
	_paper(Rect2(Vector2.ZERO,r.size),CREAM)
	draw_rect(Rect2(Vector2(4,4),r.size-Vector2(8,8)),RULE,false,1)
	for key in ["money","items"]:
		var y := (areas[key] as Rect2).position.y-r.position.y
		_rule(y,6,r.size.x-6,RULE,7)
		for x in [0.0,r.size.x]: draw_circle(Vector2(x,y),3.3,Color("#27372f"))
	var account: Rect2 = areas.debt
	var seam := account.position-r.position
	draw_line(seam+Vector2(0,6),seam+Vector2(0,account.size.y-6),RULE,1)


func _region(texture: Texture2D, rect: Rect2) -> void:
	if not texture: return
	var ext := texture.get_size()
	var factor := maxf(rect.size.x/ext.x,rect.size.y/ext.y)
	var region := rect.size/factor
	draw_texture_rect_region(texture,rect,Rect2((ext-region)/2,region))


func _header() -> void:
	var dims := _paper_area(areas.header,PAPER)
	var result: Dictionary = report_model.get("outcome",{})
	var kind := str(result.get("kind", "win" if result.get("won",false) else "closed"))
	var status := str({"win":"VICTORY", "loss":"LOSS", "walkaway":"WALKED AWAY"}.get(kind,"RUN CLOSED"))
	var color := OXBLOOD if kind == "loss" else GREEN
	var score: Dictionary = report_model.get("score",{})
	var total := int(score.get("final_score",0))
	var score_w := clampf(dims.x * 0.29, 98, 163)
	var divider := dims.x - score_w
	var title_w := divider - 22
	draw_rect(Rect2(9, 9, divider-15, 21), color)
	_ink("BEAT THE HOUSE   /   " + status, Vector2(14,24), title_w, 12, CREAM)
	_wrapped(str(result.get("title","Run complete")), Rect2(13,34,title_w,dims.y * 0.33), 25, INK, 2, false, true)
	var photo_h := minf(38, dims.y * 0.30)
	var photo := Rect2(13, dims.y-photo_h-10, 55, photo_h)
	draw_rect(photo, Color("#28383c"))
	_region(pictures.get("backdrop"), photo)
	_region(pictures.get("venue"), photo)
	if not pictures.get("venue"):
		_image(pictures.get("outcome"),photo)
	draw_rect(photo, RULE, false, 1)
	_wrapped(str(result.get("how","")), Rect2(photo.end.x + 6, photo.position.y, divider-photo.end.x-13, photo_h), 13, MUTED, 3)
	for y in range(8, int(dims.y-7), 8):
		draw_line(Vector2(divider, y), Vector2(divider, y+4), RULE, 1.3)
	var sx := divider + 7
	_ink("FINAL SCORE",Vector2(sx,25),score_w-14,12,color,true)
	_wrapped(str(roundi(total*smoothstep(0.03,0.80,issue))),Rect2(sx,31,score_w-14,36),31,color,1,true,true)
	var calc := "$%d put to work" % int(score.get("money_put_to_work",0))
	if score.get("show_winner_bonus",false): calc += " × %d" % int(score.get("winner_bonus",1))
	_fit_line(calc,Vector2(sx,84),score_w-14,12,MUTED)
	if dims.y > 114 and issue >= 0.74:
		var stamp := Rect2(sx+4,dims.y-29,score_w-22,19)
		draw_rect(stamp, color, false, 1.4)
		_ink("WON" if kind == "win" else ("LOSS" if kind == "loss" else "FILED"),stamp.position+Vector2(0,14),stamp.size.x,12,color,true,true)
	if dims.y > 114 and issue > 0.43 and issue < 0.98:
		var drop := smoothstep(0.43,0.74,issue)-smoothstep(0.77,0.98,issue)
		_image(pictures.get("stamp"),Rect2(sx + score_w*0.5-28,dims.y-97+14*drop,43,55),Color(1,1,1,minf(1,5*drop)))


func _route_record() -> void:
	var route: Rect2 = areas.route
	var graph: Rect2 = areas.heat
	var face := route.merge(graph)
	draw_set_transform_matrix(board)
	draw_rect(Rect2(face.position+Vector2(2,4),face.size),SHADOW)
	draw_rect(face,Color("#272e39"))
	draw_rect(face.grow(-2),Color("#9d9273"),false,1)
	draw_rect(face.grow(-5),Color("#101821"))
	for x in [face.position.x+5,face.end.x-5]:
		for y in [face.position.y+5,face.end.y-5]:
			draw_circle(Vector2(x,y),2,BRASS)
	draw_set_transform_matrix(board.translated_local(route.position))
	var mint := Color("#86e6ce")
	draw_circle(Vector2(17,17),3,mint)
	_ink("Route replay",Vector2(28,25),190,21,CREAM,false,true)
	var stops := "%d stop%s   /   %d leg%s" % [stop_count,"" if stop_count==1 else "s",legs,"" if legs==1 else "s"]
	_right(stops,Vector2(route.size.x-339,23),161,13,mint,ThemeDB.fallback_font)
	draw_rect(Rect2(8,route.size.y-36,route.size.x-16,32),Color("#1e3035"))
	draw_set_transform_matrix(board.translated_local(graph.position))
	draw_line(Vector2(8,1),Vector2(graph.size.x-8,1),Color("#607572"),1)
	_ink("Heat history",Vector2(14,26),174,20,CREAM,false,true)
	_ink("Capture at 100",Vector2(159,24),148,12,Color("#ef9ab2"))


# During replay only the stop, clock and Heat change on the counter.
func _draw_route_readout() -> void:
	if report_model.is_empty() or areas.is_empty(): return
	var route: Rect2 = areas.route
	var graph: Rect2 = areas.heat
	var font := ThemeDB.fallback_font
	var mint := Color("#86e6ce")
	route_readout.draw_set_transform_matrix(board.translated_local(route.position))
	_fit_line(place_line, Vector2(15, route.size.y-22), route.size.x-178, 16, CREAM, route_readout)
	route_readout.draw_string(font, Vector2(15, route.size.y-8), current_clock, HORIZONTAL_ALIGNMENT_LEFT, route.size.x-178, 11, mint)
	route_readout.draw_set_transform_matrix(board.translated_local(graph.position))
	var reading := "Heat  %d / 100" % heat if heat >= 0 else "Heat unrecorded"
	route_readout.draw_string(font, Vector2(graph.size.x-288, 24), reading, HORIZONTAL_ALIGNMENT_RIGHT, 173, 14, mint)


func _settlement() -> void:
	var dims := _panel("payout","Cashier’s record",GREEN)
	if pending_choice: return
	var reward: Dictionary = report_model.get("meta_reward",{})
	var label := "CLOSING CASH"
	var title := "$%d" % int(report_model.get("closing_cash",0))
	if reward.get("visible",false):
		title = str(reward.get("prize",reward.get("title","")))
		label = "ENDING PRIZE" if report_model.get("outcome",{}).get("won",false) else "COLLECTION"
	var mid := floorf(dims.x*0.49)
	var diameter := minf(55,dims.y-47)
	var art := Rect2(10,39,diameter,diameter)
	_rosette(art.get_center(),diameter*0.48,Color("#b49057"))
	_image(pictures.get("reward"),art)
	_ink(label,Vector2(art.end.x+4,48),mid-art.end.x-7,11,OXBLOOD)
	_wrapped(title,Rect2(art.end.x+4,53,mid-art.end.x-7,dims.y-57),18,INK,3,false,true)
	draw_line(Vector2(mid,38),Vector2(mid,dims.y-8),RULE,1)
	var has_kept := not kept_name.is_empty()
	var icon := Rect2(mid+6,43,diameter*0.63,diameter*0.70)
	_image(pictures.get("keepsake") if has_kept else pictures.get("wallet"),icon)
	var start := icon.end.x+4
	_ink("TAKEN HOME" if has_kept else "LAST STOP",Vector2(start,48),dims.x-start-6,11,GREEN)
	var copy := kept_name if has_kept else str(report_model.get("outcome",{}).get("where",""))
	_wrapped(copy,Rect2(start,54,dims.x-start-8,dims.y-58),16,INK,3)


func _money() -> void:
	var dims := _panel("money","Money flow",GREEN)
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
	var dims := _panel("debt","Debts",OXBLOOD)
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
			_fit_line(label,Vector2(text_x,at+14),dims.x-text_x-51,15,INK)
			_right("$%d" % int(row.get("amount",0)),Vector2(dims.x-55,at+14),43,14,color)
			_ink(status,Vector2(text_x,at+29),dims.x-text_x-10,12,MUTED)


func _inventory() -> void:
	var dims := _panel("items","Item tray",GREEN)
	var rows := _visible_rows("items")
	if rows.is_empty():
		_empty_entry("bag","No items carried, pawned or sold.",dims)
		return
	if rows.size()>4 or dims.y<118:
		var width := (dims.x-18)*0.5
		var height := (dims.y-40)/ceili(float(rows.size())/2)
		for i in rows.size():
			var item: Dictionary = rows[i]
			var pos := Vector2(10+(i%2)*width,35+floori(float(i)/2)*height)
			var icon := minf(height-2,38)
			_image(item.get("texture"),Rect2(pos,Vector2(icon,icon)))
			_fit_line(str(item.label),pos+Vector2(icon+2,12),width-icon-5,13,INK)
			_ink(str(item.fate),pos+Vector2(icon+2,minf(24,height-1)),width-icon-5,10,OXBLOOD)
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
	var r: Rect2 = areas.notes
	var dims := r.size
	draw_set_transform_matrix(board.translated_local(r.position))
	draw_rect(Rect2(Vector2.ZERO,dims),Color("#203a37"))
	draw_line(Vector2(2,1),Vector2(dims.x-2,1),Color("#948b69"),1)
	var cell := (dims.x-12)/5
	for i in 5:
		var x := 6+i*cell
		var art := minf(cell*0.22,34)
		if i>0: draw_line(Vector2(x-1,6),Vector2(x-1,dims.y-6),Color("#5a7367"),1)
		_image(pictures.get(NOTE_NAMES[i]),Rect2(x+3,5,art,art))
		_ink(NOTE_NAMES[i],Vector2(x+art+7,17),cell-art-11,14,CREAM,false,true)
		if i<notes.size(): _fit_line(str(notes[i]),Vector2(x+art+7,33),cell-art-11,13,Color("#b6e6d1"))
		if i<note_details.size(): _fit_line(str(note_details[i]),Vector2(x+6,dims.y-7),cell-12,11,Color("#d9d1b7"))


func _draw() -> void:
	if report_model.is_empty() or areas.is_empty(): return
	_table()
	_route_record()
	if expanded_map: return
	_header()
	_docket()
	_money()
	_debt()
	_settlement()
	_inventory()
	_note_strip()
	draw_set_transform_matrix(board)
	if field.x>850:
		_right(str(report_model.get("seed","")),Vector2(field.x-339,field.y-22),207,13,PAPER,ThemeDB.fallback_font)
