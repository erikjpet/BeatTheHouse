extends RefCounted

const SHELL := preload("res://assets/art/games/claw_cabinet.png")
const CLEAR := preload("res://assets/art/games/claw_clear.png")
const WATCH := preload("res://assets/art/games/claw_watch.png")
const ITEMS := [preload("res://assets/art/items/roadside_map.png"), preload("res://assets/art/items/cheap_sunglasses.png"), preload("res://assets/art/items/thermos_black_coffee.png")]
const LABELS := ["Roadside Map","Cheap Sunglasses","Black Coffee"]
const INK := Color("#09101c")
const PAPER := Color("#f5e2b9")
const TEAL := Color("#49dfd4")
const AMBER := Color("#ffbc55")
const RED := Color("#ff6887")
const AREA := Rect2(0, 0, 900, 325)

static func bed(x: float, y: float) -> Vector2:
	return Vector2(280 + (x-1)*46, 163 + (y-1)*16)

static func _button(s, r: Rect2, label: String, action: String, tint: Color, index: int = -1, active: bool = true) -> void:
	var c := tint if active else Color("#717786")
	if s.surface_region_hovered(action,index) and active: c = c.lightened(0.25)
	if s.state.get("cabinet_focus","") == action and active: s.draw_rect(r.grow(2),PAPER,false,2)
	s.draw_rect(r, Color("#152438") if active else INK)
	s.draw_rect(r, c, false, 1.5)
	s.surface_label_centered_plain(label,r,15,c)
	if active: s.surface_add_exact_hit(r,action,index)

static func _item(s, item: int, at: Vector2, turned: bool) -> void:
	var dims := Vector2(55,39) if item != 2 else Vector2(38,53)
	var r := Rect2(at - Vector2(dims.x/2.0,dims.y),dims)
	s.draw_texture_rect(ITEMS[item], r, false)
	if item == 0:
		s.draw_arc(at + Vector2(14,-10 if turned else -20),8,0,TAU,14,Color("#fc7068"),3)
	if item == 1:
		s.draw_line(at+Vector2(-20,-3),at+Vector2(20,-3),Color("#fb6da6"),3)

static func _claw(s, at: Vector2, spread: float) -> void:
	s.draw_line(Vector2(at.x,71),at,Color("#131522"),5)
	s.draw_line(Vector2(at.x-1,71),at-Vector2(1,0),Color("#acc1c5"),2)
	s.draw_rect(Rect2(at.x-13,67,26,10),Color("#68838d"))
	s.draw_rect(Rect2(at.x-7,at.y-5,14,9),Color("#ccd9d3"))
	for side in [-1,1]:
		var joint := at+Vector2(side*(11+12*spread),13)
		var tip := at+Vector2(side*(4+16*spread),24)
		s.draw_polyline(PackedVector2Array([at,joint,tip]),Color("#202431"),6)
		s.draw_polyline(PackedVector2Array([at,joint,tip]),Color("#d4cbb2"),3)
	s.draw_line(at,at+Vector2(1,16),Color("#72838b"),3)

static func draw(s, state: Dictionary) -> bool:
	var m: Dictionary = state.get("claw",{})
	if m.is_empty(): return false
	s.surface_begin_design_space(Vector2(900,430))
	s.draw_rect(Rect2(0,0,900,430),INK)
	s.draw_texture_rect(SHELL,AREA,false)
	var now := int(s.surface_simulation_time_msec())
	var watched := int(m.watch) > 0
	s.draw_texture_rect(WATCH if watched else CLEAR,Rect2(834,70,65,99),false)
	s.draw_rect(Rect2(809,170,90,24),INK)
	s.surface_label_centered_plain("WATCHING" if watched else "Turned away",Rect2(809,170,90,24),13,AMBER if watched else TEAL)
	if watched:
		s.draw_rect(Rect2(809,194,90,19),INK)
		s.surface_label_centered_plain("%d clean to clear" % int(m.watch),Rect2(809,194,90,19),11,PAPER)
	var origin := bed(int(m.x),int(m.y))
	var elapsed := clampf(float(now-int(m.get("started",now))) / 950.0,0.0,1.0)
	var head := Vector2(origin.x,109)
	var held_idx := int(m.get("held",-1))
	var rising: bool = m.phase == "lift"
	var carrying: bool = m.phase in ["choice","carry"]
	var held_up: bool = carrying or (rising and elapsed >= 0.45)
	if m.phase in ["idle","aim"]:
		head.x += sin(now / 480.0) * (1.4 if now-int(m.get("moved",-1000))>240 else 4.0)
		s.draw_arc(origin,11,0,TAU,24,TEAL,1.5)
		s.draw_line(origin-Vector2(15,0),origin+Vector2(15,0),TEAL,1)
	if rising:
		var reach := origin.y - 30.0
		head.y = lerpf(109,reach,elapsed/0.45) if elapsed < 0.45 else lerpf(reach,101,(elapsed-0.45)/0.55)
	var travel := 0.0
	if carrying:
		travel = clampf(float(now-int(m.started))/1350.0,0.0,1.0) if m.phase == "carry" else 0.0
		head = Vector2(lerpf(origin.x,198,smoothstep(0,1,travel)),102 + sin(travel*PI)*5)
	for row in range(1,6):
		for i in m.stock.size():
			var p: Dictionary = m.stock[i]
			if int(p.y)!=row or (i==held_idx and held_up): continue
			var pos := bed(int(p.x),row)
			s.draw_arc(pos, 8, 0, TAU, 14, Color("#b2c4bf"), 1)
			_item(s,int(p.item),pos,bool(p.turned))
			if m.prompt == "claw_rock" and int(state.rock_target) == i:
				var toward: Vector2i = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][int(m.dir)]
				var target := bed(clampi(int(p.x) + toward.x, 1, 10), clampi(row + toward.y, 1, 5))
				s.draw_rect(Rect2(pos-Vector2(28,45),Vector2(56,47)),AMBER,false,2)
				s.draw_arc(target,10,0,TAU,20,RED,2)
			if int(m.selection)==i and m.phase in ["aim","idle"]:
				s.surface_label_centered_plain(LABELS[int(p.item)],Rect2(pos.x-62,pos.y+2,124,16),12,PAPER)
	if held_up and held_idx >= 0 and held_idx < m.stock.size():
		var parcel := head + Vector2(0,52)
		var landing: Vector2i = state.slip_cell
		if landing != Vector2i.ZERO:
			var release := float(m.slip_roll) / 100.0
			if travel >= release:
				var edge := Vector2(lerpf(origin.x,198,smoothstep(0,1,release)),154)
				parcel = edge.lerp(bed(landing.x,landing.y), clampf((travel-release)*5,0,1))
		elif travel > 0.82:
			parcel.y += 70.0 * (travel-0.82)/0.18
		_item(s,int(m.stock[held_idx].item),parcel,false)
	_claw(s,head,0.1 if held_up and held_idx>=0 else 0.9)
	# Rectangles tile the full aiming plane. A tap chooses a cell, independent
	# of sprite overlap and of the order in which items are painted.
	if m.phase == "aim" and m.prompt == "":
		s.surface_add_drag_hit(s._design_rect_to_board(Rect2(314,241,96,77)), "claw_stick")
		for y in range(1,6):
			for x in range(1,11):
				s.surface_add_exact_hit(Rect2(bed(x,y)-Vector2(23,8),Vector2(46,16)),"claw_grid",(y-1)*10+x-1)
		# Prize sprites are taller than their bed cells. Hitting a visible handle
		# aims at that package; the grid still covers the clear floor.
		for row in range(1,6):
			for p: Dictionary in m.stock:
				if int(p.y) == row:
					var pos := bed(int(p.x),row)
					s.surface_add_exact_hit(Rect2(pos-Vector2(19,32),Vector2(38,30)), "claw_grid", (row-1)*10+int(p.x)-1)
	if m.phase == "idle":
		for i in m.stock.size():
			var prize: Dictionary = m.stock[i]
			var pos := bed(int(prize.x),int(prize.y))
			s.surface_add_exact_hit(Rect2(pos-Vector2(22,36),Vector2(44,39)), "claw_prize", i)
	if m.phase == "idle" and not s.reduce_motion and not m.stock.is_empty():
		var ghost := fmod(now / 1000.0, 7.0)
		if ghost > 2 and ghost < 4.2:
			var tip := Vector2(576 - (ghost-2)*36, 99+pow(maxf(0,ghost-3.2),2)*65)
			s.draw_arc(tip,7,0,TAU,16,Color(0.6,0.92,0.9,0.48),2)
	var text := str(m.message)
	if m.prompt in ["claw_rock","claw_hold"]:
		text = "Cashier %s. Heat %d → %d (+%d)%s" % ["watching" if watched else "turned away", int(state.shown_heat), int(state.risk), int(state.stage_heat), " · Police capture at 100" if int(state.risk)>=100 else ""]
	elif m.prompt == "claw_forfeit": text = "Leave this paid play? The $5 stays spent. The cashier’s attention stays the same."
	elif m.phase == "aim" and int(m.due)>0:
		text = "%ds  ·  %s" % [ceili(maxf(0.0,float(int(m.due)-now)/1000.0)),text]
	s.draw_rect(Rect2(0,321,900,32),INK)
	s.surface_label_centered_plain(text,Rect2(10,321,880,32),15,AMBER if m.prompt != "" or (m.phase == "aim" and int(m.due) > 0 and int(m.due)-now < 5000) else PAPER)
	if m.prompt in ["claw_hold","claw_rock"]:
		var phase := int(m.get("step",-1))
		if phase < 0: phase = floori(now/200.0)%8
		for i in 8:
			var cell := Rect2(15+i*23,370,21,18)
			s.draw_rect(cell, TEAL if i in [3,4] else Color("#36495b"))
			if phase == i: s.draw_rect(cell.grow(2),PAPER,false,3)
		_button(s,Rect2(213,355,92,49),"Step dial","claw_step",TEAL)
		if m.prompt=="claw_rock":
			for i in 4: _button(s,Rect2(312+i*46,355,43,49),["<",">","^","v"][i],"claw_dir",AMBER if int(m.dir)==i else TEAL,i)
		_button(s,Rect2(511,355,142,49),"Cancel","claw_cancel",TEAL)
		_button(s,Rect2(663,355,222,49),"Confirm rock" if m.prompt=="claw_rock" else "Hold the relay","claw_confirm",RED)
	elif m.prompt == "claw_forfeit":
		_button(s,Rect2(240,355,190,50),"Keep playing","claw_cancel",TEAL)
		_button(s,Rect2(450,355,190,50),"Forfeit & leave","claw_confirm",AMBER)
	elif m.phase == "idle":
		_button(s,Rect2(110,355,170,51),"Inspect prize","claw_inspect",TEAL,-1,not m.stock.is_empty())
		var available: bool = not m.stock.is_empty() and int(state.cash)>5
		var caption := "Empty cabinet" if m.stock.is_empty() else ("Play $5" if available else "Need over $5")
		_button(s,Rect2(315,355,245,51),caption,"claw_play",AMBER,-1,available)
		_button(s,Rect2(601,355,150,51),"Leave","surface_back",TEAL)
	elif m.phase == "aim":
		for i in 4: _button(s,Rect2(9+i*50,355,47,50),["<",">","^","v"][i],"claw_dir",TEAL,i)
		_button(s,Rect2(215,355,87,50),"Inspect","claw_inspect",TEAL)
		_button(s,Rect2(309,355,104,50),"Drop","claw_drop",AMBER)
		var cheats: bool = not state.disabled_cheats and not m.cheated
		_button(s,Rect2(420,355,147,50),"Rock tray","claw_rock",RED,-1,cheats)
		_button(s,Rect2(574,355,165,50),"Relay armed" if m.armed else "Arm relay","claw_arm",AMBER,-1,cheats)
		_button(s,Rect2(746,355,142,50),"Leave","surface_back",TEAL)
	elif m.phase=="choice":
		_button(s,Rect2(185,355,245,51),"Carry normally","claw_carry",TEAL)
		_button(s,Rect2(452,355,245,51),"Hold the relay","claw_hold",AMBER)
	else:
		s.surface_label_centered_plain("Lifting..." if rising else "Returning to chute...",Rect2(0,355,900,51),18,TEAL)
	return true
