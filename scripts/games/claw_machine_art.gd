extends RefCounted

const Style := preload("res://scripts/ui/visual_style.gd")
const CLEAR := preload("res://assets/art/games/claw_clear.png")
const WATCH := preload("res://assets/art/games/claw_watch.png")
const ITEMS := [preload("res://assets/art/items/roadside_map.png"), preload("res://assets/art/items/cheap_sunglasses.png"), preload("res://assets/art/items/thermos_black_coffee.png")]
const LABELS := ["Roadside Map","Cheap Sunglasses","Black Coffee"]
const INK := Style.DARK
const PAPER := Style.SOFT
const TEAL := Style.CYAN
const AMBER := Style.AMBER
const RED := Style.PINK


# Controls are drawn in the same space as their hit regions.
const STICK := Rect2(142, 294, 112, 120)
const PLUNGER := Rect2(283, 303, 122, 102)
const COIN := Rect2(38, 305, 82, 91)
const METER := Rect2(433, 305, 159, 91)
const RELAY := Rect2(624, 303, 100, 101)
const TRAY := Rect2(41, 111, 81, 106)
const EXIT := Rect2(795, 10, 86, 44)
const MIRROR := Rect2(767, 69, 101, 132)
const STEEL := Color("#30404e")
const GLASS := Color("#0b1922")
const ENAMEL := Color("#173d46")
const BRASS := Color("#be9252")

static func _frame(s, r: Rect2, fill: Color, trim: Color, width: float = 2.0) -> void:
	s.draw_rect(r, fill)
	s.draw_rect(r, trim, false, width)

static func _hit(s, r: Rect2, action: String, index: int = -1) -> void:
	if action.is_empty(): return
	s.surface_add_exact_hit(r,action,index)
	if s.state.get("cabinet_focus","") == action or s.surface_region_hovered(action,index):
		s.draw_rect(r.grow(2),PAPER,false,2)

static func _chassis(s) -> void:
	# Stepped enamel housing and a recessed glass well like Quarter Falls.
	_frame(s, Rect2(10,9,880,412), ENAMEL, BRASS, 4)
	s.draw_rect(Rect2(16,15,9,398),Color("#29555b"))
	s.draw_rect(Rect2(875,15,8,398),Color("#0d242d"))
	_frame(s,Rect2(135,3,604,45),Color("#16323d"),BRASS,3)
	s.surface_label_centered_plain("LAST STOP CLAW",Rect2(150,6,574,38),24,Style.YELLOW)
	_frame(s,Rect2(29,58,843,186),GLASS,STEEL,4)
	_frame(s,Rect2(142,72,600,160),Color("#152332"),Color("#42616b"))
	s.draw_rect(Rect2(152,69,576,5),Color("#a4b3ac"))
	s.draw_rect(Rect2(153,75,575,3),INK)
	# The bed and chute are part of the cabinet, independent of its venue.
	s.draw_colored_polygon(PackedVector2Array([Vector2(193,151),Vector2(697,151),Vector2(740,229),Vector2(144,229)]),Color("#34404b"))
	for x in range(248,699,79):
		s.draw_line(Vector2(x,152),Vector2(x+(x-442)*0.13,228),Color("#2b3640"),1)
	for y in [164,181,202,224]:
		s.draw_line(Vector2(194-(y-151)*0.56,y),Vector2(697+(y-151)*0.54,y),Color("#414c53"),1)
	s.draw_colored_polygon(PackedVector2Array([Vector2(181,188),Vector2(235,188),Vector2(228,226),Vector2(158,226)]),BRASS)
	s.draw_colored_polygon(PackedVector2Array([Vector2(183,191),Vector2(231,191),Vector2(224,222),Vector2(164,222)]),INK)
	s.surface_label_centered_plain("CHUTE",Rect2(164,202,63,18),10,BRASS)
	_frame(s, Rect2(30,252,840,36), INK, STEEL)
	s.draw_rect(Rect2(24,291,851,5), Color("#568087"))
	_frame(s, Rect2(25,297,849,116),Color("#132b35"),STEEL)
	for x in [34,865]:
		for y in [20,402]: s.draw_rect(Rect2(x,y,4,4),BRASS)

static func _mirror(s, watched: bool, count: int) -> void:
	_frame(s,MIRROR,Color("#1b2c39"),Color("#8aa6ac"),3)
	s.draw_line(Vector2(773,78),Vector2(789,72),Color("#40545f"),3)
	s.draw_texture_rect(WATCH if watched else CLEAR,Rect2(783,78,70,94),false)
	s.draw_rect(Rect2(770,174,95,24),INK)
	s.surface_label_centered_plain("WATCHING" if watched else "Turned away",Rect2(770,174,95,24),12,AMBER if watched else TEAL)
	if watched:
		s.surface_label_centered_plain("%d clean to clear" % count,Rect2(753,206,127,23),12,PAPER)

static func _controls(s, state: Dictionary, m: Dictionary, now: int) -> void:
	var playing: bool = m.phase == "aim"
	var decision: bool = m.prompt in ["claw_rock","claw_hold"]
	var pending: bool = m.prompt != ""
	var amber := AMBER if playing or decision or m.phase == "choice" else BRASS
	var can_pay: bool = m.phase == "idle" and not m.stock.is_empty() and int(state.cash)>5
	_frame(s,COIN.grow(-4),INK,AMBER if can_pay else STEEL)
	s.draw_rect(Rect2(55,317,48,19),Color("#56616a"))
	s.draw_rect(Rect2(59,322,40,7),INK)
	s.surface_label_centered_plain("PLAY $5",Rect2(42,342,74,27),14,AMBER if can_pay else PAPER)
	_hit(s,COIN,"claw_play" if can_pay else "")
	# Spring-centered, four-way stick. Clicking a gate moves one cell.
	var centre := STICK.get_center()
	var lever: Vector2 = state.get("lever",Vector2.ZERO)
	s.draw_circle(centre,45,INK)
	s.draw_arc(centre,41,0,TAU,40,STEEL,3)
	for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var marked: bool = m.prompt=="claw_rock" and dir==[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][int(m.dir)]
		s.draw_line(centre+dir*28,centre+dir*39,AMBER if marked else BRASS,4 if marked else 3)
	var knob := centre+Vector2(0,-4)+lever*19
	s.draw_line(centre+Vector2(0,9),knob,Color("#99a9ae"),8)
	s.draw_circle(knob,14,INK)
	s.draw_circle(knob-Vector2(0,2),12,Style.PINK)
	s.draw_rect(Rect2(knob-Vector2(6,8),Vector2(7,3)),Style.PINK_2)
	if (playing and not pending) or m.prompt=="claw_rock":
		s.surface_add_drag_hit(s._design_rect_to_board(STICK),"claw_stick")
	var action := ""
	var label := "DROP"
	if pending:
		action = "claw_confirm"
		label = "FORFEIT" if m.prompt=="claw_forfeit" else ("ROCK" if m.prompt=="claw_rock" else "HOLD")
	elif playing: action = "claw_drop"
	elif m.phase=="choice":
		action = "claw_carry"
		label = "CARRY"
	var btn := PLUNGER.get_center()
	if m.phase=="lift" and now-int(m.started)<220: btn.y += 4.0
	s.draw_circle(btn+Vector2(0,3),43,INK)
	s.draw_circle(btn,38,BRASS if action=="" else amber)
	s.draw_circle(btn-Vector2(0,3),32,Color("#302b28") if action=="" else (Color("#943550") if decision else Color("#a36524")))
	s.surface_label_centered_plain(label,Rect2(btn-Vector2(40,17),Vector2(80,30)),17,PAPER)
	_hit(s,PLUNGER,action)
	var dial := METER.grow(-3)
	_frame(s,dial,INK,STEEL)
	if decision:
		var phase := int(m.step) if int(m.get("step",-1))>=0 else floori(now/200.0)%8
		for i in 8:
			var cell := Rect2(dial.position.x+7+i*17,dial.position.y+15,15,19)
			s.draw_rect(cell, TEAL if i in [3,4] else STEEL)
			if i==phase: s.draw_rect(cell.grow(2),PAPER,false,2)
		s.surface_label_centered_plain("STEP DIAL",Rect2(dial.position+Vector2(3,43),Vector2(dial.size.x-6,28)),13,TEAL)
		_hit(s,METER,"claw_step")
	else:
		s.surface_label_centered_plain("PRIZE TAG",Rect2(dial.position+Vector2(3,6),Vector2(dial.size.x-6,23)),12,TEAL)
		var tag: String = LABELS[int(m.stock[int(m.selection)].item)] if not m.stock.is_empty() else "Empty cabinet"
		s.surface_label_centered_plain(tag,Rect2(dial.position+Vector2(3,34),Vector2(dial.size.x-6,34)),13,PAPER)
		if m.phase in ["idle","aim"] and not pending and not m.stock.is_empty(): _hit(s,METER,"claw_inspect")
	var cheats: bool = not state.disabled_cheats and not m.cheated
	var live_relay: bool = cheats and ((playing and not pending) or m.phase=="choice" or m.prompt=="claw_hold")
	_frame(s,RELAY.grow(-4),Color("#162027"),STEEL)
	s.draw_rect(Rect2(645,317,56,33),INK)
	s.draw_line(Vector2(673,345),Vector2(682 if m.armed else 660,326),PAPER,5)
	s.draw_rect(Rect2(674 if m.armed else 652,317,17,12),AMBER if m.armed else BRASS)
	s.surface_label_centered_plain("RELAY",Rect2(627,359,94,20),14,AMBER if live_relay else PAPER)
	s.surface_label_centered_plain("ARMED" if m.armed else "OFF",Rect2(627,379,94,14),10,AMBER if m.armed else PAPER)
	if live_relay and m.prompt!="claw_forfeit":
		_hit(s,RELAY,"claw_cancel" if m.prompt=="claw_hold" else ("claw_hold" if m.phase=="choice" else "claw_arm"))
	# This handle is bolted to the actual prize tray, above the operator deck.
	_frame(s,TRAY.grow(-4),Color("#20303a"),STEEL)
	s.draw_rect(Rect2(57,127,10,33),INK)
	s.draw_rect(Rect2(96,127,10,33),INK)
	s.draw_rect(Rect2(59,135,45,12),BRASS)
	s.draw_rect(Rect2(60,135,43,3),AMBER)
	s.surface_label_centered_plain("ROCK",Rect2(42,168,79,24),14,AMBER if cheats and playing else PAPER)
	if cheats and playing and (not pending or m.prompt=="claw_rock"):
		_hit(s,TRAY,"claw_cancel" if m.prompt=="claw_rock" else "claw_rock")
	_frame(s,EXIT.grow(-4),INK,TEAL)
	s.surface_label_centered_plain("CANCEL" if pending else "LEAVE",EXIT,14,TEAL)
	_hit(s,EXIT,"claw_cancel" if pending else "surface_back")

static func bed(x: float, y: float) -> Vector2:
	return Vector2(280 + (x-1)*46, 163 + (y-1)*16)

static func _item(s, item: int, at: Vector2, turned: bool) -> void:
	var dims := Vector2(55,39) if item != 2 else Vector2(38,53)
	var r := Rect2(at - Vector2(dims.x/2.0,dims.y),dims)
	s.draw_texture_rect(ITEMS[item], r, false)
	if item == 0:
		s.draw_arc(at + Vector2(14,-10 if turned else -20),8,0,TAU,14,Color("#fc7068"),3)
	if item == 1:
		s.draw_line(at+Vector2(-20,-3),at+Vector2(20,-3),Color("#fb6da6"),3)

static func _claw(s, at: Vector2, spread: float) -> void:
	at = at.round()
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
	_chassis(s)
	var now := int(s.surface_simulation_time_msec())
	var watched := int(m.watch) > 0
	_mirror(s,watched,int(m.watch))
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
		text = "Cashier %s. Heat %d â†’ %d (+%d)%s" % ["watching" if watched else "turned away", int(state.shown_heat), int(state.risk), int(state.stage_heat), " Â· Police capture at 100" if int(state.risk)>=100 else ""]
	elif m.prompt == "claw_forfeit": text = "Leave this paid play? The $5 stays spent. The cashierâ€™s attention stays the same."
	elif m.phase == "aim" and int(m.due)>0:
		text = "%ds  Â·  %s" % [ceili(maxf(0.0,float(int(m.due)-now)/1000.0)),text]
	if m.phase=="idle" and m.stock.is_empty(): text = "Empty cabinet. All eligible prizes have been collected."
	elif m.phase=="idle" and int(state.cash)<=5: text = "A play costs $5. You need more than $5 to play."
	elif m.prompt=="claw_rock": text += "  ·  Rock %s? Press ROCK to commit." % ["left","right","back","forward"][int(m.dir)]
	elif m.prompt=="claw_hold": text += "  ·  Press HOLD to commit."
	s.surface_label_centered_plain(text,Rect2(35,252,830,36),15,AMBER if m.prompt != "" or (m.phase=="aim" and int(m.due)>0 and int(m.due)-now<5000) else PAPER)
	_controls(s,state,m,now)
	return true
