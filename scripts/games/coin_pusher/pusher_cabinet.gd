extends "res://scripts/games/machine_cabinet.gd"
## The steel surround stays put while the suspended playfield kicks.
const MINT := Color("#81ffca")
const SCREEN := Rect2(52,70,796,276)
const GOAL := Rect2(54,356,502,40)
const LEFT := Rect2(54,405,44,54)
const RIGHT := Rect2(102,405,44,54)
const BRAKE := Rect2(153,405,92,54)
const DROP := Rect2(252,405,149,54)
const CASH := Rect2(408,405,148,54)
const NUDGE := Rect2(580,459,261,45)
const EXIT := Rect2(752,25,88,36)

var model := ""
var sign_art: Texture2D


func setup(cabinet: Dictionary, colors: Dictionary) -> void:
	var title := str(cabinet.get("marquee","COIN PUSHER"))
	if model == title:
		return
	model = title
	main = colors.trim
	second = colors.light
	tint = colors.body
	rim = colors.side
	theme = "gold" if title=="QUARTER FALLS" else "deuces"
	sign_art = _logo(title)
	lamps = _build_lamps()


func shell(s, colors: Dictionary) -> void:
	var metal: Color = colors.trim
	var base: Color = colors.body
	var dark: Color = colors.side
	var case_rect := Rect2(29,23,842,492)
	s.draw_rect(Rect2(20,43,860,481),Color(DARK,0.6))
	panel(s,case_rect.grow(4),metal.lightened(0.3),metal.darkened(0.55))
	panel(s,case_rect,base.lightened(0.15),dark.darkened(0.33))
	s.draw_rect(case_rect.grow(-3),DARK,false,2)
	panel(s,Rect2(38,351,824,161),base,dark)
	for x in [40,860]:
		panel(s,Rect2(x-8,67,16,281),metal,dark)
		s.draw_rect(Rect2(x-6,68,12,278),DARK)
		for y in [40,367,494]:
			s.draw_circle(Vector2(x,y),4,DARK)
			s.draw_circle(Vector2(x,y-1),3,metal)
			s.draw_line(Vector2(x-2,y),Vector2(x+2,y-2),dark,1)
	s.draw_rect(SCREEN.grow(5),metal.darkened(0.36))
	s.draw_rect(SCREEN.grow(3),DARK)
	panel(s,SCREEN,colors.backglass.darkened(0.45),DARK)
	# Flared shoulders and a stepped, backlit header.
	for side in [-1,1]:
		var a := Vector2(450+side*219,7)
		s.draw_colored_polygon(PackedVector2Array([a,a+Vector2(side*82,16),a+Vector2(side*73,56),a+Vector2(0,56)]),metal)
		for k in 4:
			s.draw_line(a+Vector2(side*9,12+10*k),a+Vector2(side*(64-k*6),21+10*k),dark,5)
		var col := 93 if side==-1 else 807
		for k in 3:
			s.draw_line(Vector2(col-37,31+k*12),Vector2(col+37,31+k*12),dark,5)
	var crown := Rect2(220,7,460,56)
	panel(s,crown.grow(3),colors.light,metal.darkened(0.35))
	panel(s,crown,base,dark.darkened(0.48))
	s.draw_rect(crown.grow(-3),metal,false,1)
	s.draw_texture_rect(sign_art,Rect2(267,13,366,44),false)
	for x in [243,657]:
		var c := Vector2(x,35)
		s.draw_circle(c,16,DARK)
		s.draw_circle(c,14,metal)
		s.draw_circle(c,11,dark)
		for k in 8:
			var d := Vector2.from_angle(k*TAU/8)
			s.draw_line(c+d*5,c+d*10,metal,2)
		s.draw_circle(c,4,colors.light)
	# Recessed wells for the controls and the mechanical tilt meter.
	for r in [Rect2(50,352,510,157),Rect2(570,352,281,157)]:
		panel(s,r,metal.darkened(0.32),metal.darkened(0.69))
		panel(s,r.grow(-2),dark.darkened(0.31),DARK)
	s.draw_rect(Rect2(41,513,818,3),metal)


func backdrop(s, field: Rect2, colors: Dictionary) -> void:
	var c := field.get_center()
	var base: Color = colors.backglass
	var accent: Color = colors.trim
	panel(s,field,base.darkened(0.37),base.lightened(0.06))
	match model:
		"JACKPOT RIDGE":
			for i in 16:
				var p := c+Vector2(0,i*3-24)
				var span := sqrt(maxf(0,24*24-pow(i*3-24,2)))
				s.draw_line(p-Vector2(span,0),p+Vector2(span,0),Color("#f89465",0.58),2)
			for i in 7:
				var x := c.x+(i-3)*73
				var peak := Vector2(x,field.end.y-36-25*(i%2))
				var l := Vector2(x-68,field.end.y)
				var r := Vector2(x+68,field.end.y)
				s.draw_colored_polygon(PackedVector2Array([l,peak,r]),Color("#341956"))
				s.draw_colored_polygon(PackedVector2Array([l,peak,Vector2(x-14,r.y)]),Color("#8134a1"))
				s.draw_line(l,peak,Color(accent,0.6),2)
		"THE VAULT DROP":
			for i in 4:
				s.draw_arc(c,27+i*7,0,TAU,52,Color(accent,0.2),3)
			for i in 12:
				var d := Vector2.from_angle(i*TAU/12)
				s.draw_line(c+d*8,c+d*42,Color(accent,0.22),4)
			for side in [-1,1]:
				for k in 6:
					var start := c+Vector2(side*59,(k-2.5)*11)
					s.draw_line(start,start+Vector2(side*(field.size.x/2-64),0),Color(accent,0.18),2)
					s.draw_circle(start,3,Color(accent,0.42))
		_:
			for i in 18:
				var x := field.position.x+field.size.x*i/18
				s.draw_colored_polygon(PackedVector2Array([Vector2(x,field.position.y),Vector2(x+17,field.position.y),Vector2(c.x,field.end.y)]),Color(accent,0.12))
			for i in 3:
				s.draw_arc(c,27+i*7,0,TAU,48,Color(accent,0.38),2)
			var star := PackedVector2Array()
			for i in 10:
				star.append(c+Vector2.from_angle(i*PI/5-PI/2)*(23 if i%2==0 else 11))
			s.draw_colored_polygon(star,Color(accent,0.43))
	for side in [-1,1]:
		var x: float = c.x + side*(field.size.x/2+29)
		for i in 5:
			var p := Vector2(x,field.position.y+26+i*14)
			s.draw_polyline(PackedVector2Array([p-Vector2(11,7),p,p+Vector2(11,-7)]),Color(accent,0.4+i*0.12),4)


func goal(s, data: Dictionary, colors: Dictionary) -> void:
	var target := maxi(1,int(data.get("target",3)))
	var progress := int(data.get("progress",0))
	var text := "Push prizes over the edge"
	match data.get("id",""):
		"ridge_run": text = "Collect multiplier pucks"
		"vault_keys": text = "Each key opens a cell"
	s.draw_rect(GOAL,DARK)
	s.surface_label_centered_plain(data.get("title",""),Rect2(58,359,148,33),14,colors.light)
	s.surface_label_centered_plain(text,Rect2(206,359,191,33),12,WHITE)
	for i in target:
		var p := Vector2(414+i*17,376)
		s.draw_circle(p,7,colors.trim)
		s.draw_circle(p,5,MINT if i<progress or data.get("active",false) else rim)
	s.surface_label_centered_plain("+%d free"%int(data.get("bonus_tokens",0)),Rect2(466,359,88,33),14,GOLD)


func cap(s, r: Rect2, title: String, sub: String, color: Color, enabled: bool, hover: bool) -> void:
	var c := (color.lightened(0.24) if hover else color) if enabled else STEEL.darkened(0.5)
	s.draw_rect(r,DARK)
	var face := r.grow(-3)
	s.draw_rect(face,c.darkened(0.65))
	face.size.y -= 4
	if hover: face.position.y += 2
	panel(s,face,c.lightened(0.28),c.darkened(0.12))
	s.draw_rect(face.grow(-2),Color(WHITE,0.27),false,1)
	var ink := DARK if enabled else WHITE.darkened(0.14)
	if sub.is_empty():
		s.surface_label_centered_plain(title,face,17,ink)
	else:
		s.surface_label_centered_plain(title,Rect2(face.position+Vector2(0,2),Vector2(face.size.x,23)),17,ink)
		s.surface_label_centered_plain(sub,Rect2(face.position+Vector2(0,24),Vector2(face.size.x,16)),11,ink)


func kick(state: Dictionary) -> Vector2:
	var hit: Dictionary = state.get("coin_pusher_impact",{})
	if hit.is_empty() or state.get("reduce_motion",false): return Vector2.ZERO
	var t := (int(state.coin_pusher_tick)-int(hit.tick))/60.0
	if t < 0 or t > 0.46: return Vector2.ZERO
	return -Vector2(hit.x,hit.y)*(4.0+float(hit.power)*2.0)*sin(36*t)*exp(-8*t)


func lights(s, state: Dictionary, colors: Dictionary) -> void:
	var ticks := int(state.get("coin_pusher_tick",0))
	var hit: Dictionary = state.get("coin_pusher_impact",{})
	var age := ticks-int(hit.get("tick",-999))
	var struck := age>=0 and age<38
	var locked := bool(state.get("coin_pusher_locked",false))
	for side in [-1,1]:
		for i in 16:
			var pulse := 0.52+0.48*cos(i*0.89-ticks*0.10)
			lamp(s,Vector2(450+side*410,77+i*17.3),4.4,RED if locked else GOLD if struck else main,1.0 if struck else pulse)
		for i in 6:
			lamp(s,Vector2(450+side*(312+i*12),43),4,RED if locked else second,0.62+0.38*sin(i+ticks*0.13))
	if struck:
		var d := Vector2(hit.x,hit.y)
		var t := clampf(age/28.0,0,1)
		var color := RED if locked else GOLD
		for side in [-1,1]:
			var p := Vector2(450+side*344,142)
			for i in 3:
				var tip := p+d*(45*(1-pow(1-t,3))-17*i)
				var edge := tip-d*10
				var pts := PackedVector2Array([edge+d.orthogonal()*13,tip,edge-d.orthogonal()*13])
				s.draw_polyline(pts,Color(DARK,1.0-t),9)
				s.draw_polyline(pts,Color(color,1.0-t),5)
		# Keep the flash and recoil above the fixed readout on the tray.
		s.draw_rect(Rect2(54,72,792,255),Color(color,1.0-t),false,4)
	var prize: Dictionary = state.get("coin_pusher_entry",{})
	var bonus: Dictionary = state.get("coin_pusher_feed",{})
	var report := "WIN TRAY"
	var ink := colors.light as Color
	if locked:
		report = "ALARM   •   LOCKED FOR TONIGHT"
		ink = RED
	elif age<80:
		var direction := "LEFT" if hit.x<0 else "RIGHT" if hit.x>0 else "FORWARD"
		report = "%s   +%d HEAT"%[direction,hit.heat]
		ink = Color("#ff9882")
		if ticks-int(bonus.get("tick",-999)) < 108:
			report += "    •    +%d FREE COINS"%int(bonus.count)
	elif ticks-int(bonus.get("tick",-999)) < 108:
		report = "BONUS FEED   +%d COINS"%int(bonus.count)
		ink = MINT
	elif ticks-int(prize.get("tick",-999)) < 84:
		report = "%s INCOMING"%str(prize.label).to_upper()
		ink = GOLD
	elif int(state.get("coin_pusher_drop_queue_count",0))>0:
		report = "FEEDING   %d LEFT"%int(state.coin_pusher_drop_queue_count)
	s.draw_rect(Rect2(92,329,716,24),DARK)
	s.draw_rect(Rect2(93,330,714,21),colors.deck.darkened(0.42))
	s.draw_rect(Rect2(93,330,714,2),colors.trim)
	s.surface_label_centered_plain(report,Rect2(205,332,490,19),13,ink)
	for side in [-1,1]:
		for i in 5:
			lamp(s,Vector2(450+side*(170+i*22),341),3.2,RED if locked else GOLD,0.58+0.42*sin(ticks*0.12+i))
