extends RefCounted

const Style := preload("res://scripts/ui/visual_style.gd")
const Observer := preload("res://scripts/core/room_observer.gd")
const ITEMS := [preload("res://assets/art/items/roadside_map.png"), preload("res://assets/art/items/cheap_sunglasses.png"), preload("res://assets/art/items/thermos_black_coffee.png")]
const LABELS := ["Roadside Map","Cheap Sunglasses","Black Coffee"]
const DESIGN := Vector2(450,440)
const STICK := Rect2(58,249,76,57)
const PLUNGER := Rect2(302,252,71,49)
const COIN := Rect2(46,345,87,55)
const METER := Rect2(137,258,157,39)
const RELAY := Rect2(298,345,83,45)
const TRAY := Rect2(15,120,29,91)
const EXIT := Rect2(314,394,66,20)
const INK := Color("#131521")
const SHADE := Color("#422635")
const ENAMEL := Color("#984451")
const RED := Color("#c75e60")
const CREAM := Color("#ffdfa4")
const BRASS := Color("#b68554")
const CHROME := Color("#b2c8c3")
const BLUE := Color("#3e626c")
const TEAL := Color("#76dfd1")

static func box(s, x: float, y: float, w: float, h: float, color: Color) -> void:
	s.draw_rect(Rect2(x,y,w,h),color)


static func poly(s, pts: Array, color: Color) -> void:
	s.draw_colored_polygon(PackedVector2Array(pts),color)


static func plate(s, r: Rect2, color: Color, lip: Color) -> void:
	s.draw_rect(r,INK)
	s.draw_rect(r.grow(-2),color)
	s.draw_line(r.position+Vector2(2,2),Vector2(r.end.x-3,r.position.y+2),lip,2)


static func label(s, words: String, r: Rect2, px: int, color: Color) -> void:
	s.surface_label_centered_plain(words,r,px,color)


static func hit(s, r: Rect2, action: String, index: int = -1) -> void:
	if action.is_empty(): return
	s.surface_add_exact_hit(r,action,index)
	if s.state.get("cabinet_focus","") == action or s.surface_region_hovered(action,index):
		s.draw_rect(r.grow(-1),CREAM,false,1)


static func rivet(s, x: int, y: int) -> void:
	box(s,x,y,4,4,INK)
	box(s,x,y,3,2,CHROME)
	box(s,x+1,y+1,2,1,BLUE)


static func body(s, t: float) -> void:
	# A freestanding enamel case with casters, a recessed side and a projecting deck.
	for x in [52,348]:
		box(s,x,412,16,17,INK)
		box(s,x+2,418,10,7,BLUE)
		box(s,x+4,425,10,4,INK)
	poly(s,[Vector2(384,25),Vector2(419,45),Vector2(417,397),Vector2(385,419)],SHADE)
	poly(s,[Vector2(392,81),Vector2(410,91),Vector2(409,236),Vector2(392,246)],BLUE.darkened(0.46))
	for k in range(4):
		s.draw_line(Vector2(398,123+k*27),Vector2(407,116+k*27),BLUE,1)
	for y in range(326,374,6):
		s.draw_line(Vector2(396,y),Vector2(410,y-6),INK,3)
	plate(s,Rect2(29,59,364,360),ENAMEL,BRASS)
	for x in [31,385]:
		box(s,x,70,5,336,SHADE)
		box(s,x+1,74,2,169,CHROME)
		for y in [84,237,316,407]: rivet(s,x,y)
	plate(s,Rect2(26,24,369,50),SHADE,CHROME)
	plate(s,Rect2(39,15,343,51),RED,BRASS)
	plate(s,Rect2(52,9,318,52),Color("#204850"),CREAM)
	for i in 13:
		var x := 61+i*24
		var lit := posmod(i-floori(t*3.2),5) in [0,1]
		box(s,x,14,6,4,CREAM if lit else BRASS)
		box(s,x,53,6,3,CREAM if lit else BRASS)
	label(s,"LAST STOP",Rect2(67,20,98,28),18,CREAM)
	label(s,"CLAW",Rect2(156,14,142,40),34,CREAM)
	for x in [62,302]:
		for i in 3:
			box(s,x+i*5,46-i*2,15,2,BRASS)
	# Old route stripes continue down the kick plate around the delivery hatch.
	for i in 3:
		poly(s,[Vector2(35,371+i*9),Vector2(124,389+i*6),Vector2(154,389+i*6),Vector2(149,394+i*6),Vector2(120,394+i*6),Vector2(35,376+i*9)], [BRASS,CREAM,RED][i])
	box(s,35,412,350,6,SHADE)
	box(s,43,413,328,1,BRASS)


static func window(s, t: float) -> void:
	plate(s,Rect2(41,75,343,176),Color("#182d3f"),CHROME)
	# Printed roadside panorama behind the prize bed: lit motel, skyline and highway.
	box(s,48,85,329,91,Color("#24384a"))
	box(s,48,126,329,44,Color("#714953"))
	s.draw_circle(Vector2(301,127),23,Color("#e9a566"))
	for y in [131,137,143]: box(s,277,y,48,2,Color("#84535b"))
	poly(s,[Vector2(48,161),Vector2(87,141),Vector2(126,151),Vector2(171,126),Vector2(207,146),Vector2(244,133),Vector2(288,151),Vector2(338,132),Vector2(377,150),Vector2(377,185),Vector2(48,185)],Color("#444053"))
	poly(s,[Vector2(48,165),Vector2(112,148),Vector2(159,168),Vector2(224,149),Vector2(274,169),Vector2(326,153),Vector2(377,165),Vector2(377,186),Vector2(48,186)],Color("#363649"))
	box(s,61,147,3,33,INK)
	box(s,55,143,29,12,SHADE)
	box(s,58,146,22,2,CREAM)
	for i in 6:
		box(s,84+i*7,165,5,5,BRASS if i%2==0 else RED)
	for i in 4:
		box(s,184+i*39,100+(i%2)*11,2,2,Color("#a5a4a0"))
	poly(s,[Vector2(48,180),Vector2(373,180),Vector2(378,239),Vector2(46,239)],Color("#52525b"))
	# Shredded packing paper on the sloping bed. Short strips keep prize grips legible.
	for i in 82:
		var x := 49+posmod(i*89,324)
		var y := 183+posmod(i*31,53)
		box(s,x,y,3+i%6,2,[Color("#68636b"),Color("#424850"),Color("#777078")][i%3])
	plate(s,Rect2(51,205,46,31),INK,BRASS)
	label(s,"CHUTE",Rect2(51,214,46,14),9,BRASS)
	box(s,48,81,329,7,INK)
	box(s,52,82,321,2,CHROME)
	for x in range(53,377,10): box(s,x,89,5,2,BLUE)
	box(s,50,94,3,88,BLUE)
	box(s,374,93,2,128,BLUE)
	for x in [56,367]:
		box(s,x,98,2,64,Color(0.73,0.91,0.94,0.30))
	var lamp := 0.62+0.12*sin(t*2.0)
	box(s,56,94,307,2,Color(0.71,0.94,0.89,lamp))


static func bed(x: float, y: float) -> Vector2:
	return Vector2(110+(x-1)*26.5+(y-3)*(x-5.5)*0.35,178+(y-1)*13)


static func item(s, id: int, at: Vector2, turned: bool) -> void:
	var dims := Vector2(32,26) if id!=2 else Vector2(23,36)
	s.draw_texture_rect(ITEMS[id],Rect2((at-Vector2(dims.x*0.5,dims.y)).round(),dims),false)
	if id==0: s.draw_arc(at+Vector2(7,-9 if turned else -17),4,0,TAU,10,RED,2)


static func crane(s, head: Vector2, closed: bool) -> void:
	head = head.round()
	var x := int(head.x)
	plate(s,Rect2(x-13,80,26,13),BLUE,CHROME)
	for dx in [-9,7]:
		box(s,x+dx,89,5,5,INK)
		box(s,x+dx+1,89,2,2,BRASS)
	box(s,x-2,94,4,maxf(0,head.y-93),INK)
	for y in range(95,int(head.y)-3,4): box(s,x-2,y,3,2,CHROME)
	plate(s,Rect2(head-Vector2(8,5),Vector2(16,11)),BRASS,CREAM)
	var width := 9 if closed else 19
	for side in [-1,1]:
		var elbow := head+Vector2(side*width,12)
		var tip := elbow+Vector2(-side*(8 if closed else 4),9)
		var arm := PackedVector2Array([head+Vector2(side*4,3),elbow,tip,tip+Vector2(-side*3,-1)])
		s.draw_polyline(arm,INK,5)
		s.draw_polyline(arm,CHROME,2)
		s.draw_circle(elbow,2,BRASS)
	s.draw_line(head+Vector2(1,5),head+Vector2(2,17),BLUE,3)


static func mechanism(s, state: Dictionary, m: Dictionary, now: int) -> void:
	var origin := bed(int(m.x),int(m.y))
	var head := Vector2(origin.x,119)
	var elapsed := clampf((now-int(m.get("started",now)))/950.0,0,1)
	var travel := 0.0
	var held := int(m.held)
	var lifted: bool = m.phase in ["choice","carry"] or (m.phase=="lift" and elapsed>=0.45)
	if m.phase=="lift":
		head.y = lerpf(119,origin.y-21,elapsed/0.45) if elapsed<0.45 else lerpf(origin.y-21,112,(elapsed-0.45)/0.55)
	elif m.phase in ["carry","choice"]:
		travel = clampf((now-int(m.started))/1350.0,0,1) if m.phase=="carry" else 0.0
		head = Vector2(lerpf(origin.x,75,smoothstep(0,1,travel)),112+sin(travel*PI)*5)
	elif not s.reduce_motion:
		head.x += sin(now/420.0)*(2.4 if now-int(m.get("moved",-1000))<250 else 1.2)
	if m.phase=="aim":
		s.draw_arc(origin,9,0,TAU,16,TEAL,2)
		s.draw_line(origin-Vector2(12,0),origin+Vector2(12,0),TEAL,1)
	for row in range(1,6):
		for i in m.stock.size():
			var p: Dictionary = m.stock[i]
			if int(p.y)!=row or (lifted and i==held): continue
			var pos := bed(int(p.x),row)
			box(s,pos.x-13,pos.y-1,24,3,INK)
			item(s,int(p.item),pos,bool(p.turned))
			if m.prompt=="claw_rock" and i==int(state.rock_target):
				var direction: Vector2i = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][int(m.dir)]
				var target := bed(clampi(int(p.x)+direction.x,1,10),clampi(row+direction.y,1,5))
				s.draw_arc(target,8,0,TAU,12,CREAM,2)
			if m.phase in ["idle","aim"] and m.prompt=="":
				hit(s,Rect2(pos-Vector2(17,29),Vector2(34,31)),"claw_prize",i)
	if lifted and held>=0:
		var at := head+Vector2(0,39)
		var landing: Vector2i = state.slip_cell
		var release := float(m.get("slip_roll",80))/100.0
		if landing!=Vector2i.ZERO and travel>=release:
			at = Vector2(lerpf(origin.x,75,smoothstep(0,1,release)),151).lerp(bed(landing.x,landing.y),clampf((travel-release)*5,0,1))
		elif landing==Vector2i.ZERO and travel>0.82: at.y += 74*(travel-0.82)/0.18
		item(s,int(m.stock[held].item),at,false)
	crane(s,head,lifted and held>=0)
	for x in [61,344]:
		s.draw_line(Vector2(x,108),Vector2(x-10,124),Color(0.73,0.90,0.94,0.25),2)
	box(s,44,240,336,5,BLUE)
	box(s,46,241,330,1,CHROME)


static func controls(s, state: Dictionary, m: Dictionary, now: int) -> void:
	var aim: bool = m.phase=="aim"
	var pending: bool = m.prompt!=""
	var cheat: bool = not state.disabled_cheats and not m.cheated
	# Cantilevered control shelf, pull handle, coin return and roll-top prize door.
	poly(s,[Vector2(40,246),Vector2(383,246),Vector2(397,302),Vector2(25,302)],Color("#37545b"))
	plate(s,Rect2(25,299,373,11),SHADE,CHROME)
	for x in [39,378]: rivet(s,x,294)
	var stick := STICK.get_center()+Vector2(0,8)
	s.draw_circle(stick,18,INK)
	s.draw_arc(stick,15,0,TAU,24,BLUE,3)
	var lever: Vector2 = state.get("lever",Vector2.ZERO)
	var knob := stick+Vector2(-2,-16)+lever*12
	s.draw_line(stick,knob,CHROME,5)
	s.draw_circle(knob,11,INK)
	s.draw_circle(knob-Vector2(0,2),10,RED)
	box(s,knob.x-5,knob.y-8,5,3,CREAM)
	if (aim and not pending) or m.prompt=="claw_rock":
		s.surface_add_drag_hit(s._design_rect_to_board(STICK),"claw_stick")
	plate(s,METER,INK,BRASS)
	if m.prompt in ["claw_rock","claw_hold"]:
		var dial := int(m.step) if int(m.get("step",-1))>=0 else floori(now/200.0)%8
		for i in 8:
			var cell := Rect2(148+i*16,265,13,9)
			s.draw_rect(cell,TEAL if i in [3,4] else BLUE)
			if i==dial: s.draw_rect(cell.grow(1),CREAM,false,2)
		label(s,"STEP DIAL",Rect2(141,277,149,14),11,TEAL)
		hit(s,METER,"claw_step")
	else:
		label(s,"PRIZE TAG",Rect2(141,260,149,13),9,TEAL)
		var prize: String = LABELS[int(m.stock[int(m.selection)].item)] if not m.stock.is_empty() else "Empty"
		label(s,prize,Rect2(141,273,149,21),14,CREAM)
		if not pending and m.phase in ["idle","aim"] and not m.stock.is_empty(): hit(s,METER,"claw_inspect")
	var action := "claw_confirm" if pending else ("claw_drop" if aim else ("claw_carry" if m.phase=="choice" else ""))
	var cap := "DROP"
	if pending: cap = {"claw_forfeit":"FORFEIT","claw_rock":"ROCK","claw_hold":"HOLD"}.get(m.prompt,"DROP")
	elif m.phase=="choice": cap="CARRY"
	var center := PLUNGER.get_center()
	s.draw_circle(center+Vector2(0,3),23,INK)
	s.draw_circle(center,21,BRASS)
	s.draw_circle(center-Vector2(0,2),17,RED if action!="" else SHADE)
	label(s,cap,PLUNGER,12,CREAM)
	hit(s,PLUNGER,action)
	plate(s,Rect2(19,128,17,78),SHADE,BRASS)
	box(s,20,141,9,49,INK)
	box(s,18,144,7,40,CHROME)
	box(s,18,148,2,32,CREAM)
	label(s,"ROCK",Rect2(12,191,29,13),8,CREAM)
	if cheat and aim and m.prompt in ["","claw_rock"]: hit(s,TRAY,"claw_cancel" if pending else "claw_rock")
	plate(s,COIN,Color("#4d5155"),CHROME)
	plate(s,Rect2(56,352,19,35),INK,BRASS)
	box(s,63,355,5,22,CHROME)
	box(s,65,358,2,16,INK)
	box(s,58,381,14,3,RED)
	label(s,"$5",Rect2(76,347,34,30),17,CREAM)
	label(s,"PLAY",Rect2(74,374,37,18),10,CREAM)
	if m.phase=="idle" and not m.stock.is_empty() and int(state.cash)>5: hit(s,COIN,"claw_play")
	plate(s,Rect2(134,347,147,55),SHADE,BRASS)
	plate(s,Rect2(144,352,127,41),INK,CHROME)
	for i in 4: box(s,148,353+i*5,119,3,BLUE.darkened(i*0.13))
	label(s,"PRIZE RETURN",Rect2(144,375,127,16),11,CREAM)
	plate(s,RELAY,SHADE,BRASS)
	box(s,308,356,19,21,INK)
	s.draw_line(Vector2(318,372),Vector2(323 if m.armed else 312,356),CHROME,4)
	label(s,"RELAY",Rect2(328,347,50,21),11,CREAM)
	label(s,"ARMED" if m.armed else "OFF",Rect2(328,366,50,18),10,TEAL)
	if cheat and ((aim and not pending) or m.phase=="choice") and m.prompt!="claw_forfeit":
		hit(s,RELAY,"claw_cancel" if pending else ("claw_hold" if m.phase=="choice" else "claw_arm"))
	label(s,"CANCEL" if pending else "LEAVE",EXIT,12,CREAM)
	hit(s,EXIT,"claw_cancel" if pending else "surface_back")


static func readout(s, state: Dictionary, m: Dictionary, now: int) -> void:
	plate(s,Rect2(39,311,345,31),INK,BRASS)
	var text := str(m.message)
	if m.prompt in ["claw_rock","claw_hold"]:
		var gaze_time := int(s.observer_clock.call()) if s.observer_clock.is_valid() else now
		var seen := Observer.witnessed(state.room_observer,gaze_time)
		var risk := int(state.risk_watched if seen else state.risk_away)
		var direction: String = ["left","right","back","forward"][int(m.dir)]
		text = ("%s • Heat %d to %d. " % ["Watching" if seen else "Looking away",state.shown_heat,risk]) + ("Rock "+direction+"?" if m.prompt=="claw_rock" else "Hold the relay?")
		if risk==100: text += " Police at 100."
	elif m.prompt=="claw_forfeit": text="Leave this paid play? Press FORFEIT to spend the $5 or CANCEL to stay."
	elif m.phase=="aim" and int(m.due)>0: text = "%ds   %s" % [ceili(maxf(0,int(m.due)-now)/1000.0),text]
	elif m.phase=="idle" and m.stock.is_empty(): text="All eligible prizes collected."
	elif m.phase=="idle" and int(state.cash)<=5: text="A drop costs $5. You need more than $5 to play."
	var lines := PackedStringArray([""])
	for word in text.replace("•","·").split(" "):
		var last := lines.size()-1
		if lines[last].length()+word.length()>50 and last<2: lines.append(word)
		else: lines[last] += (" " if not lines[last].is_empty() else "")+word
	var h := 27.0/lines.size()
	for i in lines.size(): label(s,lines[i],Rect2(44,313+i*h,335,h),10 if lines.size()>2 else 11,CREAM if m.prompt!="" else TEAL)


static func draw(s, state: Dictionary) -> bool:
	var m: Dictionary = state.get("claw",{})
	if m.is_empty(): return false
	var now := int(s.surface_simulation_time_msec())
	s.surface_begin_design_space(DESIGN)
	var t := 0.0 if s.reduce_motion else now/1000.0
	body(s,t)
	window(s,t)
	mechanism(s,state,m,now)
	controls(s,state,m,now)
	readout(s,state,m,now)
	return true
