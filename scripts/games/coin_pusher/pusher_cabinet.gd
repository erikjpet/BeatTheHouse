extends "res://scripts/games/machine_cabinet.gd"
## The steel surround stays put while the suspended playfield kicks.
const MINT := Color("#81ffca")
const SCREEN := Rect2(25, 46, 700, 393)
const LEFT := Rect2(21, 447, 40, 50)
const RIGHT := Rect2(62, 447, 40, 50)
const BRAKE := Rect2(105, 447, 91, 50)
const DROP := Rect2(199, 447, 128, 50)
const CASH := Rect2(330, 447, 126, 50)
const NUDGE := Rect2(651, 451, 79, 82)
const EXIT := Rect2(641, 9, 85, 34)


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
	var outer := Rect2(7, 8, 736, 535)
	s.draw_rect(outer.grow(5), Color(DARK, 0.8))
	panel(s, outer, metal.lightened(0.34), metal.darkened(0.55))
	panel(s, outer.grow(-3), base.lightened(0.14), dark.darkened(0.42))
	s.draw_rect(SCREEN.grow(5), metal.darkened(0.48))
	s.draw_rect(SCREEN.grow(3), DARK)
	for x in [16, 734]:
		s.draw_rect(Rect2(x - 6, 45, 12, 395), DARK)
		for y in [24, 453, 529]:
			s.draw_circle(Vector2(x, y), 4, DARK)
			s.draw_circle(Vector2(x, y - 1), 3, metal)
			s.draw_line(Vector2(x - 2, y), Vector2(x + 2, y - 2), dark, 1)
	var sign_rect := Rect2(207, 3, 336, 39)
	panel(s, sign_rect.grow(2), colors.light, metal.darkened(0.42))
	panel(s, sign_rect, base, dark.darkened(0.55))
	s.draw_rect(sign_rect.grow(-2), metal, false, 1)
	s.draw_texture_rect(sign_art, Rect2(240, 6, 270, 34), false)
	for x in [224, 526]:
		var p := Vector2(x, 23)
		s.draw_circle(p, 11, DARK)
		s.draw_circle(p, 9, metal)
		s.draw_circle(p, 7, dark)
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8)
			s.draw_line(p + d * 3, p + d * 7, metal, 2)
		s.draw_circle(p, 3, colors.light)
	for r in [Rect2(19, 445, 439, 94), Rect2(463, 445, 268, 94)]:
		panel(s, r, metal.darkened(0.24), metal.darkened(0.67))
		panel(s, r.grow(-2), dark.darkened(0.24), DARK)
	for k in 3:
		s.draw_rect(Rect2(554 + 5 * k, 15 + 8 * k, 76 - 10 * k, 4), DARK)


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
				var x := c.x + (i - 3) * field.size.x / 8.0
				var peak := Vector2(x,field.end.y-36-25*(i%2))
				var l := Vector2(x - field.size.x / 8.0, field.end.y)
				var r := Vector2(x + field.size.x / 8.0, field.end.y)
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
	for side: int in [-1, 1]:
		var x := c.x + side * (field.size.x * 0.5 + 42)
		for i in 4:
			var p := Vector2(x, field.position.y + 18 + i * 15)
			s.draw_polyline(PackedVector2Array([p - Vector2(11, 7), p, p + Vector2(11, -7)]), Color(accent, 0.35 + i * 0.16), 4)


func goal(s, data: Dictionary, colors: Dictionary) -> void:
	var target := maxi(1, int(data.get("target", 3)))
	var progress := int(data.get("progress", 0))
	s.draw_rect(Rect2(24, 12, 175, 29), DARK)
	s.surface_label_centered_plain(data.get("title", ""), Rect2(26, 12, 116, 28), 12, colors.light)
	for i in target:
		var p := Vector2(144 + (i + 0.5) * 51.0 / target, 26)
		s.draw_circle(p, 6, colors.trim)
		s.draw_circle(p, 4, MINT if i < progress or data.get("active", false) else rim)


func plunger(s, state: Dictionary, colors: Dictionary, enabled: bool, hover: bool) -> void:
	var cost := int(state.get("coin_pusher_nudge_forces", {}).get(state.get("coin_pusher_nudge_force", "tap"), {}).get("tolerance_cost", 1))
	var margin := int(state.get("coin_pusher_margin", 0))
	var locked := bool(state.get("coin_pusher_locked", false))
	var alarm_next := margin <= cost
	var label := "LOCKED" if locked else "ALARM" if alarm_next else "TILT"
	s.surface_label_centered_plain(label, Rect2(469, 449, 57, 21), 12, RED if alarm_next else colors.light)
	for i in 10:
		var color := MINT if i < margin - cost else RED if alarm_next else GOLD
		s.draw_rect(Rect2(528 + i * 12, 455, 9, 10), color if i < margin else Color(STEEL, 0.33))
	var button: Color = (RED if alarm_next else colors.trim) if enabled else STEEL
	var p := NUDGE.get_center()
	s.draw_circle(p, 40, DARK)
	s.draw_circle(p, 38, button.lightened(0.4))
	s.draw_circle(p, 36, button.darkened(0.63))
	s.draw_circle(p, 33, DARK)
	p.y -= 1 if hover else 3
	s.draw_circle(p, 31, button.lightened(0.38 if hover else 0.12))
	s.draw_circle(p, 28, button)
	s.draw_arc(p, 29, PI + 0.4, TAU - 0.4, 22, Color(WHITE, 0.75), 2)
	var dir := str(state.get("coin_pusher_nudge_direction", "front"))
	var d := Vector2.DOWN if dir == "front" else Vector2.LEFT if dir == "left" else Vector2.RIGHT
	var tip := p - Vector2(0, 9) + d * 6
	s.draw_polyline(PackedVector2Array([tip - d * 9 + d.orthogonal() * 9, tip, tip - d * 9 - d.orthogonal() * 9]), DARK, 4)
	var title := "LOCKED" if locked else "OFF" if not enabled else "NUDGE"
	s.surface_label_centered_plain(title, Rect2(p - Vector2(30, 1), Vector2(60, 21)), 13, DARK)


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
		for i in 20:
			var pulse := 0.52+0.48*cos(i*0.89-ticks*0.10)
			lamp(s,Vector2(375 + side * 359, 55 + i * 19.7),4.4,RED if locked else GOLD if struck else main,1.0 if struck else pulse)
	if struck:
		var d := Vector2(hit.x,hit.y)
		var t := clampf(age/28.0,0,1)
		var color := RED if locked else GOLD
		for side in [-1,1]:
			var p := Vector2(375 + side * 301, 113)
			for i in 3:
				var travel := 45.0 if d.y != 0 else 31.0
				var tip := p + d * (travel * (1 - pow(1 - t, 3)) - 17 * i)
				var edge := tip-d*10
				var pts := PackedVector2Array([edge+d.orthogonal()*13,tip,edge-d.orthogonal()*13])
				s.draw_polyline(pts,Color(DARK,1.0-t),9)
				s.draw_polyline(pts,Color(color,1.0-t),5)
		# Keep the flash and recoil above the fixed readout on the tray.
		s.draw_rect(Rect2(27, 48, 696, 365),Color(color,1.0-t),false,4)
	var prize: Dictionary = state.get("coin_pusher_entry",{})
	var bonus: Dictionary = state.get("coin_pusher_feed",{})
	var goal_data: Dictionary = state.get("coin_pusher_goal", {})
	var target := int(goal_data.get("target", 3))
	var subject := "PRIZES"
	match goal_data.get("id", ""):
		"ridge_run": subject = "MULTIPLIERS"
		"vault_keys": subject = "KEYS"
	var report := "%d %s   =   %d FREE COINS" % [target, subject, int(goal_data.get("bonus_tokens", 0))]
	var ink := colors.light as Color
	if locked:
		report = "ALARM   •   LOCKED FOR TONIGHT"
		ink = RED
	elif age<80:
		var direction := "LEFT" if hit.x<0 else "RIGHT" if hit.x>0 else "FORWARD"
		report = "%s   %s" % [str(hit.get("force", "nudge")).to_upper(), direction]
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
	s.draw_rect(Rect2(28, 417, 694, 25), DARK)
	s.draw_rect(Rect2(29, 418, 692, 22), colors.deck.darkened(0.45))
	s.draw_rect(Rect2(29, 418, 692, 2), colors.trim)
	s.surface_label_centered_plain(report, Rect2(163, 420, 424, 20), 13, ink)
	for side in [-1,1]:
		for i in 5:
			lamp(s,Vector2(375 + side * (214 + i * 23), 429),3.2,RED if locked else GOLD,0.58+0.42*sin(ticks*0.12+i))
