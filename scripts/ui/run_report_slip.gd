extends "res://scripts/ui/victory_cashout_art.gd"

const PAGE := Vector2(440,390)
const OXBLOOD := Color("#6d3340")
const RULE := Color("#bda580")
const MUTED := Color("#665a4a")
const SECTIONS := ["Closing entry","Settlement","Travel map","Heat record","Money in play","Debt register","Item register","Run ledger"]
const FOOT := ["Score ticket","Settlement","Route","Heat","Accounts","Credit","Inventory","Field notes"]
const ROWS := 4
var model: Dictionary = {}
var page_id := 0
var entries: Array = []
var sheet := 0
var progress := 1.0
var reward_art: Texture2D
var stamp_tool: Texture2D
var peak_heat := 0
var stops := 0
var clock_line := ""
var heat_line := ""
var award_choices := false


func bind(data: Dictionary, id: int, records: Array, index: int) -> void:
	model = data
	page_id = id
	entries = records
	sheet = index
	queue_redraw()


func _draw() -> void:
	if model.is_empty(): return
	var face := Rect2(Vector2.ZERO,PAGE)
	var paper := CREAM if page_id%2 else PAPER
	# Cut physical feed teeth into both edges. The felt shows through the holes.
	var trim := PackedVector2Array([Vector2(5,0), Vector2(435,0)])
	for y in range(0,390,13):
		trim.append(Vector2(440,y+3))
		trim.append(Vector2(436,y+6))
		trim.append(Vector2(440,y+9))
	trim.append(Vector2(435,390))
	trim.append(Vector2(5,390))
	for y in range(377,-1,-13):
		trim.append(Vector2(0,y+9))
		trim.append(Vector2(4,y+6))
		trim.append(Vector2(0,y+3))
	draw_colored_polygon(trim,paper)
	draw_rect(face.grow(-9),Color("#c4a477"),false,1)
	var accent := GREEN if page_id%2==0 else OXBLOOD
	if page_id==0:
		draw_rect(Rect2(10,10,420,25),GREEN)
		_ink("BEAT THE HOUSE",Vector2(22,27),214,11,CREAM)
		draw_string(ThemeDB.fallback_font,Vector2(233,27),"TERMINAL TICKET",HORIZONTAL_ALIGNMENT_RIGHT,181,11,CREAM)
	else:
		_ink(SECTIONS[page_id].to_upper(),Vector2(22,26),300,12,accent)
	if page_id!=0:
		for x in [398,405,412]: draw_circle(Vector2(x,21),1.5,accent)
	draw_line(Vector2(22,34),Vector2(418,34),accent,1.4)
	match page_id:
		0: _outcome()
		1: _score()
		2: _map_page()
		3: _heat_page()
		_: _register()
	_rule(360,22,418,RULE,6)
	if page_id==0:
		var seed := str(model.get("seed",""))
		for i in 29:
			var thick := 1+(absi(hash(seed+"-%d" % i))%3)
			draw_rect(Rect2(22+i*3,366,thick,11),Color("#685646"))
		_ink(seed,Vector2(118,377),217,11,MUTED)
	else:
		_ink(FOOT[page_id],Vector2(23,378),306,12,MUTED)
	draw_string(DISPLAY,Vector2(348,378),"%02d" % (page_id+1),HORIZONTAL_ALIGNMENT_RIGHT,68,14,accent)


func _outcome() -> void:
	var result: Dictionary = model.get("outcome",{})
	var won := bool(result.get("won",false))
	var color := GREEN if won else OXBLOOD
	# A pale offset-print pattern ties the detachable score stub to the ticket stock.
	for k in 7:
		var line := PackedVector2Array()
		for j in 76:
			var x := 23+j*5.2
			line.append(Vector2(x,343+k*1.5+sin(j*0.42+k*0.58)*2.2))
		draw_polyline(line,Color(color,0.21),0.8)
	var label := "VICTORY" if won else ("WALKED AWAY" if result.get("key")=="abandoned" else "RUN CLOSED")
	draw_rect(Rect2(22,46,123,23),color)
	_ink(label,Vector2(22,62),123,12,CREAM,true)
	_wrapped(str(result.get("title","Run complete")), Rect2(21,77,396,58),35,INK,2,false,true)
	_wrapped(str(result.get("how","")),Rect2(23,140,394,65),17,INK,4)
	_rule(214,14,426,RULE)
	_ink("FINAL SCORE",Vector2(23,237),279,13,color)
	var score: Dictionary = model.get("score",{})
	var total := int(score.get("final_score",0))
	var count := roundi(total*smoothstep(0.04,0.82,progress))
	_wrapped(str(count),Rect2(20,236,296,70),58,color,1,false,true)
	var calc := "$%d put to work" % int(score.get("money_put_to_work",0))
	if score.get("show_winner_bonus",false):
		calc += "   ×   %d winner’s bonus" % int(score.get("winner_bonus",1))
	_ink(calc,Vector2(23,324),394,15,MUTED)
	var seal := Vector2(355,268)
	if progress>=0.74:
		draw_set_transform_matrix(Transform2D(-0.12,seal))
		_rosette(Vector2.ZERO,43,Color(color,0.75))
		draw_arc(Vector2.ZERO,32,0,TAU,72,Color(color,0.82),1.2,true)
		_ink("HOUSE",Vector2(-33,-8),66,10,color,true)
		_ink("WON" if won else "FILED",Vector2(-36,11),72,16,color,true,true)
		_ink("•   ◆   •",Vector2(-30,23),60,9,color,true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if progress>0.48 and progress<0.98 and stamp_tool:
		var drop := smoothstep(0.48,0.74,progress)-smoothstep(0.77,0.98,progress)
		_image(stamp_tool,Rect2(seal-Vector2(45,110-38*drop),Vector2(90,92)),Color(1,1,1,clampf(drop*6,0,1)))


func _score() -> void:
	var reward: Dictionary = model.get("meta_reward",{})
	var win := bool(model.get("outcome",{}).get("won",false))
	_ink("Cashier’s record",Vector2(22,76),396,30,INK,false,true)
	if award_choices:
		_ink("Choose a keepsake",Vector2(23,123),394,22,OXBLOOD,false,true)
		return
	var y := 100.0
	var name_width := 295 if reward_art else 394
	if reward_art:
		draw_circle(Vector2(370,142),42,Color("#dec79b"))
		_rosette(Vector2(370,142),44,Color("#b18d5e"))
		_image(reward_art,Rect2(328,101,84,81))
	if reward.get("visible",false):
		_ink("ENDING PRIZE" if win else "COLLECTION",Vector2(23,y+7),395,12,OXBLOOD)
		_wrapped(str(reward.get("prize",reward.get("title",""))),Rect2(23,y+16,name_width,48),25,INK,2,false,true)
		_wrapped(str(reward.get("detail","")),Rect2(23,y+68,394,40),15,MUTED,3)
		y += 117
	else:
		_ink("CLOSING BANKROLL",Vector2(23,y+7),395,12,OXBLOOD)
		_ink("$%d" % int(model.get("closing_cash",0)),Vector2(23,y+58),394,43,INK,false,true)
		y += 91
	var item := str(model.get("take_home_item_reward",{}).get("summary_line",""))
	var bag: Dictionary = model.get("bag_reward",{})
	var bags: Array = bag.get("stored_lines",bag.get("summary_lines",[]))
	var keep := item if not item.is_empty() else " · ".join(bags)
	_rule(y,23,417,RULE)
	if not keep.is_empty():
		_ink("TAKEN HOME",Vector2(23,y+22),395,12,GREEN)
		var name := keep.get_slice(":",0)
		_wrapped(name,Rect2(23,y+30,394,48),23,INK,2,false,true)
		if name.length()<keep.length():
			_wrapped(keep.substr(name.length()+1).strip_edges(),Rect2(23,y+76,394,25),14,MUTED,2)
	else:
		_ink("Travel legs",Vector2(24,y+32),180,17,MUTED)
		draw_string(DISPLAY,Vector2(270,y+32),str(stops),HORIZONTAL_ALIGNMENT_RIGHT,142,20,GREEN)
		_ink("Peak Heat",Vector2(24,y+66),180,17,MUTED)
		draw_string(DISPLAY,Vector2(270,y+66),str(peak_heat),HORIZONTAL_ALIGNMENT_RIGHT,142,20,OXBLOOD)
	_wrapped(str(model.get("outcome",{}).get("where","")),Rect2(23,319,392,36),15,MUTED,2)


func _map_page() -> void:
	_ink("The route",Vector2(22,74),397,30,INK,false,true)
	draw_rect(Rect2(21,91,398,243),Color("#6a5846"))
	_ink("Drag to pan   ·   Scroll to zoom",Vector2(23,351),396,13,MUTED)


func _heat_page() -> void:
	_ink("Heat over time",Vector2(22,74),397,30,INK,false,true)
	_wrapped(clock_line,Rect2(24,95,390,35),18,INK,2,false,true)
	draw_rect(Rect2(22,145,396,126),RULE)
	_ink(heat_line,Vector2(24,298),390,16,OXBLOOD)
	_ink("Drag the graph to seek",Vector2(24,337),248,14,MUTED)


func _register() -> void:
	var headings := {4:"Cash & chips",5:"Loans & markers",6:"What you carried",7:"Notes from the run"}
	_ink(headings[page_id],Vector2(22,75),399,28,INK,false,true)
	var top := 92.0
	if page_id==4:
		var unknown := int(model.get("money_coverage",{}).get("unknown_entry_count",0))
		if unknown>0: _ink("Recorded totals · %d older entries unknown" % unknown,Vector2(23,100),398,13,OXBLOOD)
		top = 109
	var records := entries.slice(sheet*ROWS,(sheet+1)*ROWS)
	if records.is_empty():
		var messages := {4:"No money moved.",5:"No loans this run.",6:"No items carried, pawned or sold.",7:"No further entries."}
		var line := "No further entries." if sheet>0 else str(messages[page_id])
		_wrapped(line,Rect2(23,148,390,70),20,MUTED,3,false,true)
	for i in records.size():
		var entry: Dictionary = records[i]
		var yy := top+i*59.0
		var x := 24.0
		var icon: Texture2D = entry.get("texture")
		if icon:
			_image(icon,Rect2(23,yy+5,38,38))
			x = 69.0
		var amount := str(entry.get("amount",""))
		var width := 413-x
		if not amount.is_empty():
			var right_width := clampf(DISPLAY.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+10,82,177)
			width -= right_width
			draw_string(DISPLAY,Vector2(412-right_width,yy+23),amount,HORIZONTAL_ALIGNMENT_RIGHT,right_width,17,entry.get("ink",GREEN))
		_wrapped(str(entry.get("label","")),Rect2(x,yy+2,width,29),19,INK,2,false,true)
		_wrapped(str(entry.get("detail","")),Rect2(x,yy+32,413-x,25),14,MUTED,2)
		_rule(yy+56,24,416,RULE)
