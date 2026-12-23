extends RefCounted
## World units map one-to-one to a square backglass, including the contact
## radii and current arm angles from the live physics session.
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const DARK := Cabinet.DARK
const GOLD := Cabinet.GOLD
const WHITE := Cabinet.WHITE
const RED := Cabinet.RED
const BOARD := Rect2(298,76,364,364)
const SCALE := 364.0
const ICE := Color("#97d8ff")
## Bumpers near each other are kept as one picture until a ball hits one.
const PATCH := 6


func draw(s, cab: Cabinet, active: Dictionary) -> void:
	var view: Dictionary = active.get("pinball_view",{})
	var layout: Dictionary = view.get("layout",{})
	var meter: Dictionary = active.get("pinball_launch_meter",{})
	var balls: Array = view.get("balls",[])
	var live := not balls.is_empty()
	var events: Array = view.get("events",[])
	var hits := {}
	for event in events:
		var age := float(view.time)-float(event.time)
		if age>=0.0 and age<0.28:
			hits[event.element_id] = 1.0-age/0.28
	s.surface_still("field",func() -> void: _field(s,cab))
	var arms: Array = view.get("flipper_arms",[])
	var elements: Array = layout.get("elements",[])
	for first in range(0,elements.size(),PATCH):
		var patch := elements.slice(first,first+PATCH)
		var looks := [layout.get("id",""),elements.size()]
		for el in patch:
			var hit := float(hits.get(el.id,0.0))
			looks.append(arms[0 if int(el.side)<0 else 1] if el.type=="flipper" and arms.size()==2 else hit)
		s.surface_still(["patch",first],func() -> void: _elements(s,cab,patch,hits,arms),looks)
	if live:
		if not bool(view.get("tilted",false)):
			s.surface_add_exact_hit(Rect2(298,335,181,79),"slot_bonus_left",0)
			s.surface_add_exact_hit(Rect2(481,335,181,79),"slot_bonus_right",0)
		for b in balls:
			var p := _world(b.position)
			var v := _vec(b.get("velocity",{}))
			for k in range(5,0,-1):
				s.draw_circle(p-v*SCALE*k*0.005,6.0-k*0.67,Color(ICE,0.44-k*0.07))
			_ball(s,p,SCALE*float(layout.get("ball_radius",0.017)),float(b.get("spin",0.0)))
	elif not meter.is_empty() and not layout.is_empty():
		s.surface_still("guide",func() -> void: _guide(s,layout,meter),meter.values())
		s.surface_still("starts",func() -> void:
			for i in 25:
				var center := _world(Vector2(0.10+0.8*i/24.0,0.075))
				s.surface_add_exact_hit(Rect2(center-Vector2(6,17),Vector2(12,34)),"slot_bonus_start_%02d"%i,0))
	for event in events:
		var t := (float(view.time)-float(event.time))/0.6
		if t<0 or t>=1 or int(event.award)<=0:
			continue
		var p := _world(event.position)-Vector2(23,19+t*26)
		s.surface_label_centered("+%d"%int(event.award),Rect2(p,Vector2(46,18)),13,Color(GOLD,1-t*t))
	var seq: Dictionary = active.get("sequencer_state",{})
	s.surface_still("score",func() -> void: _score(s,cab,active,view,live),
		[live,active.get("feature_total",0),active.get("balls_remaining",0),active.get("active_ball_count",0),active.get("stake",1),
		view.get("points_per_bet",1),view.get("multiplier",1),seq.get("last_label",""),seq.get("bumper_streak",0),seq.get("locks",0),
		seq.get("target_bank",0),seq.get("multiball",false),seq.get("super_lit",false)])
	s.surface_still("controls",func() -> void: _controls(s,cab,active,meter,live,view),
		[live,view.get("tilted",false),active.get("launch_angle_degrees",0),active.get("launch_power",70),active.get("launch_start"),
		int(active.get("balls_remaining",0))>0] + ([] if live else meter.values()))


func _elements(s, cab: Cabinet, patch: Array, hits: Dictionary, arms: Array) -> void:
	for el in patch:
		var hit := float(hits.get(el.id,0.0))
		match el.type:
			"peg","bumper":
				_post(s,cab,el,hit)
			"flipper":
				if arms.size()==2:
					_bat(s,cab,el,arms[0 if int(el.side)<0 else 1])
			_:
				if el.has("rect"):
					_cup(s,cab,el,hit)
				else:
					_switch(s,cab,el,hit)


func _vec(p: Variant) -> Vector2:
	if p is Vector2:
		return p
	return Vector2(float(p.get("x",0)),float(p.get("y",0)))


func _world(p: Variant) -> Vector2:
	return BOARD.position+_vec(p)*SCALE


func _field(s, cab: Cabinet) -> void:
	cab.inset(s,BOARD)
	var center := BOARD.get_center()
	var tone := cab.main
	if cab.edition==1:
		# A field of chase lamps behind the two lock lanes.
		s.live(func() -> void:
			for d in [-1,1]:
				for i in 6:
					var p := _world(Vector2(0.5+d*(0.025+i*0.043),0.41+i*0.03))
					var level := 0.38+0.36*sin(cab.clock*6-i)
					s.draw_rect(Rect2(p-Vector2(7,2),Vector2(14,4)),Color(tone,level))
					s.draw_rect(Rect2(p-Vector2(2,7),Vector2(4,14)),Color(tone,level)))
	elif cab.edition==2:
		for i in 13:
			var x := BOARD.position.x+10+i*28
			s.draw_line(Vector2(x,BOARD.position.y),Vector2(x,BOARD.end.y-18),Color(tone,0.13),1)
			var y := BOARD.position.y+8+i*27
			s.draw_line(Vector2(BOARD.position.x,y),Vector2(BOARD.end.x,y),Color(cab.second,0.14),1)
	if cab.edition==0:
		s.live(func() -> void:
			for i in 10:
				var a := Vector2.from_angle(i*TAU/10+cab.clock*0.1)
				s.draw_colored_polygon(PackedVector2Array([center,center+a*172,center+a.rotated(0.29)*172]),Color(tone,0.05)))
	for i in 3:
		s.draw_arc(center,105+8*i,0,TAU,48,Color(cab.second,0.14),2)
	for d in [-1,1]:
		var x: float = center.x+d*174
		s.live(func() -> void:
			for i in 16:
				cab.lamp(s,Vector2(x,89+i*20),2.6,tone,0.54+sin(i*0.53+cab.clock*5)*0.43))
		var rail := PackedVector2Array([Vector2(x,103),Vector2(x,259),Vector2(x-d*36,306),Vector2(x-d*36,351)])
		s.draw_polyline(rail,Color(tone,0.19),7,true)
		s.draw_polyline(rail,Color(cab.second,0.46),1.6,true)


func _post(s, cab: Cabinet, el: Dictionary, hit: float) -> void:
	var p := _world(el.position)
	var r := float(el.radius)*SCALE
	var pop: bool = el.type=="bumper"
	s.draw_circle(p+Vector2(1,3),r+2,DARK)
	if pop:
		s.draw_arc(p,r+4+hit*12,0,TAU,30,Color(cab.main,0.33+0.6*hit),2)
		s.draw_circle(p,r+2,cab.rim)
		s.draw_circle(p,r,cab.main.darkened(0.48))
		s.draw_circle(p+Vector2.UP*2,r-2,cab.main.lerp(WHITE,hit))
		s.draw_arc(p+Vector2.UP*2,r-5,0,TAU,26,WHITE,1.8)
		s.live(func() -> void: cab.lamp(s,p+Vector2.UP*2,5,cab.second,0.66+0.33*sin(cab.clock*6+p.x)))
	else:
		s.draw_circle(p,r+0.8,cab.rim.darkened(0.45))
		s.draw_circle(p+Vector2.UP,r-0.5,ICE.lerp(GOLD,hit))
		s.draw_circle(p+Vector2(-1.5,-2),1.5,WHITE)


func _switch(s, cab: Cabinet, el: Dictionary, hit: float) -> void:
	var p := _world(el.position)
	var r := float(el.radius)*SCALE
	var c := GOLD if el.type in ["skill","launcher","jackpot"] else cab.second
	if el.type=="slingshot":
		c=cab.main
	s.draw_circle(p,r+2,Color(DARK,0.86))
	s.draw_circle(p,r,c.darkened(0.71-0.53*hit))
	s.draw_arc(p,r,0,TAU,24,c,1.7,true)
	s.live(func() -> void:
		var angle := 2.0*cab.clock+p.x
		s.draw_arc(p,r-3,angle,angle+2.1,12,Color(WHITE,0.62),1.5,true))
	var label := str(el.label)
	if label=="SLING":
		label = ">>" if p.x<480 else "<<"
	s.surface_label_centered_plain(label,Rect2(p-Vector2(r,10),Vector2(r*2,20)),11 if label.length()<4 else 9,WHITE)


func _cup(s, cab: Cabinet, el: Dictionary, hit: float) -> void:
	var r: Rect2 = el.rect
	r = Rect2(_world(r.position),r.size*SCALE).intersection(BOARD).grow(-1)
	var drain: bool = el.type=="drain"
	var c := RED if drain else GOLD if el.type.contains("jackpot") else cab.second
	cab.panel(s,r,c.darkened(0.44-0.38*hit),DARK)
	s.draw_rect(r,c,false,1.3)
	s.surface_label_centered_plain("X" if drain else str(el.label),r.grow(-1),12,WHITE)


func _bat(s, cab: Cabinet, el: Dictionary, arm: Vector2) -> void:
	var p := _world(el.pivot)
	var end := p+arm*SCALE
	var r := float(el.radius)*SCALE
	for i in 4:
		var dy: Vector2 = Vector2.DOWN*[4.0,0.0,-1.0,-2.0][i]
		var width: float = r+[1.5,1.2,0.0,-2.3][i]
		var c: Color = [DARK,cab.rim,DARK,cab.main][i]
		s.draw_line(p+dy,end+dy,c,width*2,true)
		s.draw_circle(p+dy,width,c)
		s.draw_circle(end+dy,width,c)
	s.draw_line(p+Vector2.UP*4,end+Vector2.UP*4,Color(WHITE,0.82),1.4,true)
	s.draw_circle(p+Vector2.UP,4,WHITE)
	s.draw_circle(p+Vector2.UP,2,DARK)


func _ball(s, p: Vector2, radius: float, spin: float) -> void:
	s.draw_circle(p+Vector2(1,3),radius+1,Color(DARK,0.65))
	s.draw_circle(p,radius+0.75,WHITE)
	s.draw_circle(p,radius,Color("#354770"))
	s.draw_circle(p-Vector2.ONE,radius*0.82,ICE)
	s.draw_circle(p+Vector2(0.6,1.8),radius*0.53,Color("#5077aa"))
	s.draw_circle(p+Vector2(-1.9,-2.3),radius*0.4,WHITE)
	s.draw_circle(p+Vector2.from_angle(spin)*radius*0.64,1.2,WHITE)


func _guide(s, layout: Dictionary, meter: Dictionary) -> void:
	var aim := float(meter.angle_degrees)/60.0
	if meter.rating=="sweet":
		aim *= 0.78
	elif meter.rating=="wild":
		aim = clampf(aim+clampf((float(meter.power)-float(meter.sweet_spot))/120.0,-0.22,0.22),-1.0,1.0)
	var speed := lerpf(layout.launch_speed_min,layout.launch_speed_max,float(meter.power)/100.0)
	var v := Vector2.DOWN.rotated(-aim*0.52)*speed
	var p := _world(meter.launch_start)
	s.draw_line(_world(Vector2(0.10,0.075)),_world(Vector2(0.90,0.075)),Color(WHITE,0.28),1.6)
	for i in range(1,9):
		var t := float(i)*0.014
		var to: Vector2 = p+(v*t+layout.gravity*t*t*0.5)*SCALE
		if not BOARD.has_point(to):
			break
		s.draw_circle(to,2.3,Color(GOLD,1.0-i*0.08))
	_ball(s,p,SCALE*float(layout.ball_radius),0.0)


func _score(s, cab: Cabinet, active: Dictionary, view: Dictionary, live: bool) -> void:
	var seq: Dictionary = active.get("sequencer_state",{})
	var title: String = ["SKILL SHOT","MULTIBALL","SUPER JACKPOT"][cab.edition]
	var goal: Array = [
		["Hit SKILL for 4x","your bet"],
		["Hit 2 locks","then sink a ball"],
		["Light 3 targets","then find a cup"],
	][cab.edition]
	s.surface_label_centered_plain(title,Rect2(104,89,176,27),17,GOLD)
	for i in 2:
		s.surface_label_centered_plain(goal[i],Rect2(104,122+i*19,176,20),14,WHITE)
	cab.meter(s,Rect2(109,180,168,58),"BONUS WON",Text.format_currency_amount(cab.currency,int(active.get("feature_total",0)),true),GOLD)
	var left := int(active.get("balls_remaining",0))
	var count := int(active.get("active_ball_count",0))
	var status := "%d IN PLAY"%count if live else "%d READY"%left
	cab.meter(s,Rect2(109,248,168,50),"BALLS",status,cab.second)
	var pts := int(view.get("points_per_bet",1))
	s.surface_label_centered_plain("%d pts = %s"%[pts,Text.format_currency_amount(cab.currency,int(active.get("stake",1)),true)],Rect2(105,308,176,24),14,WHITE)
	s.surface_label_centered_plain("POINTS  x%d"%int(view.get("multiplier",1)),Rect2(105,334,176,22),13,cab.second)
	var badge := str(seq.get("last_label",""))
	var goal_count: int = [4,2,3][cab.edition]
	var progress := int(seq.get(["bumper_streak","locks","target_bank"][cab.edition],0))
	var label: String = ["BUMPER STREAK","LOCKS","SUPER TARGETS"][cab.edition]
	var lit := (cab.edition==1 and bool(seq.get("multiball",false))) or (cab.edition==2 and bool(seq.get("super_lit",false)))
	for i in goal_count:
		var p := Vector2(192+(i-(goal_count-1)*0.5)*24,168)
		cab.lamp(s,p,4.1,GOLD,1.0 if (lit or progress>i) else 0.12)
	if lit:
		label = "MULTIBALL" if cab.edition==1 else "SUPER LIT"
		badge = "FIND A CUP"
	if badge.is_empty():
		badge = "%d / %d"%[progress,goal_count]
	cab.meter(s,Rect2(109,370,168,49),label,badge,GOLD)


func _controls(s, cab: Cabinet, active: Dictionary, meter: Dictionary, live: bool, view: Dictionary) -> void:
	var tilted := bool(view.get("tilted",false))
	var angle := int(active.get("launch_angle_degrees",0))
	var power := int(active.get("launch_power",70))
	var start := _vec(active.get("launch_start",{}))
	s.surface_label_centered_plain("FLIPPERS" if live else "PLUNGER",Rect2(680,89,176,29),18,cab.second)
	if live:
		s.surface_label_centered_plain("Flip as the ball",Rect2(678,129,178,24),14,WHITE)
		s.surface_label_centered_plain("touches the bat",Rect2(678,151,178,24),14,WHITE)
		cab.art.draw(s,"PINBALL",Rect2(715,196,104,94),Rect2(677,189,181,110))
		s.surface_label_centered_plain("BOTH FLIPPERS",Rect2(680,310,176,22),16,GOLD)
		s.surface_label_centered_plain("Use the centre key",Rect2(680,343,176,24),14,WHITE)
		s.surface_label_centered_plain("to flip both at once",Rect2(680,367,176,24),14,WHITE)
	else:
		_selector(s,cab,133,"START","start",(start.x-0.1)/0.8,25)
		_selector(s,cab,185,"AIM  %d°"%angle,"aim",(angle+60)/120.0,25)
		_selector(s,cab,237,"POWER  %d"%power,"power",(power-20)/80.0,21)
		s.surface_label_centered_plain("Launch on gold",Rect2(680,319,176,24),14,WHITE)
		var r := Rect2(693,358,148,22)
		_bar(s,cab,r,float(meter.get("meter",0.0)),cab.main)
		var target := r.position.x+r.size.x*float(meter.get("sweet_meter",0.8))
		s.draw_rect(Rect2(target-7,356,14,26),Color(GOLD,0.77))
		s.draw_rect(Rect2(r.position.x+r.size.x*float(meter.get("meter",0))-2,352,4,34),WHITE)
		s.surface_label_centered_plain(str(meter.get("rating","")).to_upper(),Rect2(680,391,176,22),13,GOLD)
	for side in 2:
		var title := "FLIP" if live else "AIM"
		var action := "slot_bonus_left" if side==0 else "slot_bonus_right"
		cab.key(s,Rect2(94+side*530,456,242,60),"<  "+title if side==0 else title+"  >","",action,0,cab.second,not tilted or not live,true)
	cab.key(s,Rect2(350,456,260,60),"FLIP BOTH" if live else "LAUNCH","","slot_bonus_both" if live else "slot_bonus_launch",0,RED if live else GOLD,not tilted if live else int(active.get("balls_remaining",0))>0,true)


func _bar(s, cab: Cabinet, rect: Rect2, ratio: float, color: Color) -> void:
	s.draw_rect(rect.grow(3),DARK)
	s.draw_rect(rect,cab.tint)
	s.draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(ratio,0,1),rect.size.y)),color)


func _selector(s, cab: Cabinet, y: int, label: String, kind: String, ratio: float, n: int) -> void:
	s.surface_label_centered_plain(label,Rect2(680,y,176,19),13,WHITE)
	var r := Rect2(694,y+28,146,9)
	_bar(s,cab,r,ratio,cab.main)
	for i in n:
		var x := r.position.x+r.size.x*i/(n-1)
		var a := "slot_bonus_%s_%02d"%[kind,i]
		s.surface_add_exact_hit(Rect2(x-3,y+17,r.size.x/(n-1),31),a,0)
		if s.surface_region_hovered(a,0):
			s.draw_rect(Rect2(x-1,y+22,2,21),WHITE)
	s.draw_circle(Vector2(r.position.x+ratio*r.size.x,y+32),6,GOLD)
