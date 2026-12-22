extends "res://scripts/games/machine_cabinet.gd"
## The glass, lamps and controls stay put while the inner mechanism kicks.
const MINT := Color("#81ffca")
const SCREEN := Rect2(49, 43, 802, 303)
const LEFT := Rect2(54, 354, 43, 38)
const RIGHT := Rect2(98, 354, 43, 38)
const BRAKE := Rect2(147, 354, 88, 38)
const DROP := Rect2(242, 354, 133, 38)
const CASH := Rect2(481, 355, 100, 61)
const NUDGE := Rect2(775, 352, 70, 69)
const EXIT := Rect2(770, 7, 80, 32)
const MID := 450.0
const CHROME := Color("#ced9e2")
const INK := Color("#131923")

var model := ""
var sign_art: Texture2D


func setup(cabinet: Dictionary, colors: Dictionary) -> void:
	var title := str(cabinet.get("marquee", "COIN PUSHER"))
	if model == title and main == colors.trim:
		return
	model = title
	main = colors.trim
	second = colors.light
	tint = colors.body
	rim = colors.side
	theme = "gold" if title == "QUARTER FALLS" else "deuces"
	sign_art = _logo(title)
	lamps = _build_lamps()


func _bolt(s, p: Vector2) -> void:
	s.draw_circle(p + Vector2.DOWN, 4, DARK)
	s.draw_circle(p, 3.5, STEEL)
	s.draw_circle(p - Vector2.DOWN, 2.5, CHROME)
	s.draw_line(p + Vector2(-2, 1), p + Vector2(2, -2), INK, 1.5)


func _strip(s, a: Vector2, b: Vector2, thickness: float) -> void:
	s.draw_line(a, b, DARK, thickness + 3)
	s.draw_line(a, b, STEEL.darkened(0.35), thickness)
	var normal := (b - a).normalized().orthogonal()
	s.draw_line(a + normal * thickness * 0.16, b + normal * thickness * 0.16, CHROME, thickness * 0.44)
	s.draw_line(a + normal * thickness * 0.29, b + normal * thickness * 0.29, WHITE, 1)


func shell(s, _colors: Dictionary) -> void:
	var body := Rect2(27, 8, 846, 405)
	s.draw_rect(body.grow(5), Color(DARK, 0.78))
	panel(s, body, tint.lightened(0.3), rim.darkened(0.55))
	panel(s, Rect2(30, 6, 840, 34), main.darkened(0.32), rim)
	panel(s, Rect2(32, 8, 836, 30), tint, rim.darkened(0.24))
	s.draw_rect(SCREEN.grow(5), DARK)
	for side: int in [-1, 1]:
		var x := MID + side * 412
		_strip(s, Vector2(x + side * 10, 9), Vector2(x + side * 10, 361), 8)
		s.draw_rect(Rect2(x - 8, 39, 16, 311), DARK)
		for y in [22, 350, 404]:
			_bolt(s, Vector2(x, y))
		var slot_x := 224 if side < 0 else 630
		for i in 7:
			s.draw_rect(Rect2(slot_x + i * 7, 14, 4, 18), Color(DARK, 0.8))
	_strip(s, Vector2(33, 40), Vector2(867, 40), 6)
	var sign_rect := Rect2(273, 3, 354, 36)
	panel(s, sign_rect.grow(2), second, main.darkened(0.42))
	panel(s, sign_rect, tint, rim.darkened(0.6))
	s.draw_rect(sign_rect.grow(-2), main, false, 1)
	s.draw_texture_rect(sign_art, Rect2(316, 6, 268, 31), false)
	for x in [294, 606]:
		var p := Vector2(x, 21)
		s.draw_circle(p, 12, DARK)
		s.draw_circle(p, 10, main)
		s.draw_circle(p, 8, rim)
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8)
			s.draw_line(p + d * 3, p + d * 8, main, 2)
		s.draw_circle(p, 4, second)
	# Flared control shelf and rolled leading edge.
	s.draw_polygon(PackedVector2Array([Vector2(30, 345), Vector2(870, 345), Vector2(889, 423), Vector2(11, 423)]),
		PackedColorArray([tint, tint, rim.darkened(0.45), rim.darkened(0.45)]))
	for side: int in [-1, 1]:
		_strip(s, Vector2(MID + side * 420, 346), Vector2(MID + side * 438, 423), 8)
	_strip(s, Vector2(12, 424), Vector2(888, 424), 7)
	_strip(s, Vector2(31, 347), Vector2(869, 347), 5)
	panel(s, Rect2(48, 351, 428, 69), rim.darkened(0.26), DARK)
	panel(s, Rect2(586, 351, 265, 69), rim.darkened(0.26), DARK)
	for y in [351, 419]:
		s.draw_line(Vector2(49, y), Vector2(475, y), main, 1)
		s.draw_line(Vector2(587, y), Vector2(851, y), main, 1)


func chamber(s, rear: Vector2, feed_y: float, colors: Dictionary) -> void:
	# The top and each side are separate planes receding into the peg board.
	var top := SCREEN.position.y
	panel(s, Rect2(SCREEN.position, Vector2(SCREEN.size.x, feed_y - top)), DARK, STEEL.darkened(0.55))
	for x in [248, 450, 652]:
		s.draw_polygon(PackedVector2Array([Vector2(x - 24, top + 11), Vector2(x + 24, top + 11),
			Vector2(x + 72, feed_y), Vector2(x - 72, feed_y)]),
			PackedColorArray([Color(second, 0.27), Color(second, 0.27), Color(second, 0), Color(second, 0)]))
		s.draw_rect(Rect2(x - 34, top + 4, 68, 10), DARK)
		s.draw_rect(Rect2(x - 30, top + 6, 60, 6), main)
		s.draw_rect(Rect2(x - 28, top + 7, 56, 4), WHITE)
	for side: int in [-1, 1]:
		var outer := Vector2(MID + side * SCREEN.size.x / 2, top)
		var back := Vector2(MID + side * (MID - rear.x), rear.y)
		var corner := Vector2(back.x, feed_y)
		var front := Vector2(MID + side * 365, 326)
		var foot := Vector2(outer.x, 344)
		var mirror := STEEL.lerp(tint, 0.38)
		s.draw_polygon(PackedVector2Array([outer, corner, back, front, foot]),
			PackedColorArray([INK, mirror.darkened(0.62), mirror, INK, DARK]))
		_strip(s, outer, corner, 6)
		_strip(s, corner, back, 5)
		_strip(s, back, front, 9)
		var upright := outer.lerp(corner, 0.38)
		var end := front.lerp(back, 0.34)
		s.draw_line(upright, end, DARK, 18)
		s.draw_line(upright, end, main.darkened(0.3), 12)
		s.draw_line(upright, end, second, 6)
		s.draw_line(upright, end, WHITE, 2)
		# Reflections of the pin rows in the two angled glass returns.
		for i in 5:
			for k in 2:
				var pos := corner.lerp(back, (i + 1) / 6.0) + Vector2(side * (14 + k * 17 + (i % 2) * 6), 0)
				s.draw_circle(pos, 3, Color(colors.light, 0.32))
		for i in 4:
			var p := front.lerp(back, 0.17 + i * 0.085) + Vector2(side * 17, 0)
			s.draw_line(p - Vector2(6, 2), p + Vector2(6, 2), Color(CHROME, 0.33), 3)
		_strip(s, outer + Vector2(-side * 3, 0), foot + Vector2(-side * 3, 0), 5)
	_strip(s, Vector2(rear.x, feed_y - 3), Vector2(900 - rear.x, feed_y - 3), 7)


func moving_shelf(s, back_l: Vector2, back_r: Vector2, lip_l: Vector2, lip_r: Vector2, deck_y: float) -> void:
	# Bright work surface, brushed steel fascia and a contact shadow on the bed.
	var metal := CHROME.lerp(main, 0.14)
	s.draw_polygon(PackedVector2Array([lip_l, lip_r, back_r, back_l]),
		PackedColorArray([metal, metal, STEEL.darkened(0.42), STEEL.darkened(0.42)]))
	for pos in [0.03, 0.32, 0.68, 0.97]:
		var a := back_l.lerp(back_r, pos)
		var b := lip_l.lerp(lip_r, pos)
		s.draw_line(a, b, Color(INK, 0.5), 2)
		s.draw_line(a + Vector2.RIGHT * 2, b + Vector2.RIGHT * 2, WHITE, 1)
	var plate := Rect2(lip_l, Vector2(lip_r.x - lip_l.x, deck_y - lip_l.y))
	var bottom := Vector2(plate.position.x, deck_y)
	panel(s, Rect2(bottom, Vector2(plate.size.x, 14)), Color(DARK, 0.9), Color(DARK, 0))
	panel(s, plate, WHITE, STEEL.darkened(0.68))
	panel(s, Rect2(lip_l + Vector2(0, 4), Vector2(plate.size.x, plate.size.y - 7)), STEEL.darkened(0.56), metal)
	var inset := plate.grow(-7)
	s.draw_rect(inset, DARK)
	panel(s, inset.grow(-2), rim.darkened(0.55), tint)
	for i in 24:
		var a := Vector2(inset.position.x + 15 + i * (inset.size.x - 30) / 23, inset.position.y + 3)
		s.draw_line(a, a + Vector2((inset.size.y - 6) * (0.55 if i < 12 else -0.55), inset.size.y - 6), main, 6)
	for pos in [0.04, 0.32, 0.68, 0.96]:
		var center := Vector2(lerpf(lip_l.x, lip_r.x, pos), plate.get_center().y)
		var brace := Rect2(center - Vector2(9, plate.size.y * 0.43), Vector2(18, plate.size.y * 0.86))
		panel(s, brace, CHROME, STEEL)
		_bolt(s, center)
	s.draw_line(lip_l, lip_r, WHITE, 2)
	s.draw_line(bottom, plate.end, DARK, 3)


func carriage(s, start: Vector2, end: Vector2, point: Vector2) -> void:
	var offset := Vector2(0, 13)
	_strip(s, start - offset, end - offset, 8)
	for i in 29:
		var mark := start.lerp(end, i / 28.0) - offset
		s.draw_line(mark - Vector2(0, 6), mark - Vector2(0, 13 if i % 4 == 0 else 9), second, 1.5)
	for stop in [start, end]:
		panel(s, Rect2(stop - Vector2(5, 23), Vector2(10, 20)), CHROME, STEEL)
		_bolt(s, stop - offset)
	var slot := Rect2(point - Vector2(23, 31), Vector2(46, 37))
	s.draw_rect(slot.grow(3), DARK)
	panel(s, slot, WHITE, STEEL)
	panel(s, slot.grow(-3), tint, rim)
	s.draw_circle(point - offset, 13, main)
	s.draw_circle(point - offset, 11, DARK)
	s.draw_rect(Rect2(point - Vector2(3, 22), Vector2(6, 18)), main)
	s.draw_rect(Rect2(point - Vector2(1, 22), Vector2(2, 18)), second)
	for side in [-1, 1]:
		_bolt(s, point - offset + Vector2(side * 17, 0))
	var mouth := Rect2(point - Vector2(14, 1), Vector2(28, 10))
	panel(s, mouth, CHROME, STEEL)
	s.draw_rect(mouth.grow(-2), DARK)
	s.draw_colored_polygon(PackedVector2Array([point + Vector2(-7, 10), point + Vector2(7, 10), point + Vector2(0, 17)]), second)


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


func goal(s, data: Dictionary, colors: Dictionary) -> void:
	var target := maxi(1, int(data.get("target", 3)))
	var progress := int(data.get("progress", 0))
	panel(s, Rect2(50, 10, 164, 26), DARK, rim.darkened(0.56))
	s.surface_label_centered_plain(data.get("title", ""), Rect2(51, 9, 107, 27), 12, colors.light)
	for i in target:
		var p := Vector2(158 + (i + 0.5) * 51.0 / target, 23)
		s.draw_circle(p, 6, colors.trim)
		s.draw_circle(p, 4, MINT if i < progress or data.get("active", false) else rim)


func tray(s, state: Dictionary, hover: bool) -> void:
	# Dropped coins pay automatically. Prizes wait for the collect button.
	var meter := Rect2(381, 354, 90, 37)
	panel(s, meter, STEEL, CHROME)
	panel(s, meter.grow(-2), DARK, INK)
	s.surface_label_centered_plain("COINS PAID", Rect2(382, 355, 88, 15), 10, CHROME)
	s.surface_label_centered_plain("$%d" % int(state.get("coin_pusher_coins_paid", 0)), Rect2(382, 368, 88, 21), 16, MINT)
	var n := int(state.get("coin_pusher_tray_count", 0))
	var well := Rect2(481, 356, 100, 35)
	panel(s, well.grow(2), INK, CHROME)
	panel(s, well, DARK, STEEL.darkened(0.64))
	s.draw_rect(well.grow(-3), DARK)
	var label := "TRAY EMPTY"
	if n > 0:
		var cash := int(state.get("coin_pusher_tray_value", 0))
		label = "%d IN TRAY" % n
		if cash > 0:
			label += "  $%d" % cash
	s.surface_label_centered_plain(label, Rect2(482, 355, 98, 33), 12, MINT if n else CHROME)
	_strip(s, Vector2(483, 389), Vector2(579, 389), 5)
	rocker(s, Rect2(481, 394, 100, 24), "COLLECT", n > 0, n > 0)
	if n > 0 and hover:
		s.draw_rect(CASH.grow(1), WHITE, false, 2)


func rocker(s, rect: Rect2, title: String, selected: bool, enabled: bool) -> void:
	s.draw_rect(rect, DARK)
	var face := rect.grow(-2)
	face.size.y -= 2
	if selected:
		face.position.y += 2
	panel(s, face, main if selected else STEEL.darkened(0.52), second if selected else INK)
	s.draw_line(face.position, face.position + Vector2(face.size.x, 0), CHROME, 1)
	s.surface_label_centered_plain(title, face, 12, DARK if selected else WHITE if enabled else STEEL)


func plunger(s, state: Dictionary, colors: Dictionary, enabled: bool, hover: bool) -> void:
	var cost := int(state.get("coin_pusher_nudge_forces", {}).get(state.get("coin_pusher_nudge_force", "tap"), {}).get("tolerance_cost", 1))
	var margin := int(state.get("coin_pusher_margin", 0))
	var locked := bool(state.get("coin_pusher_locked", false))
	var alarm_next := margin <= cost
	var label := "LOCKED" if locked else "ALARM" if alarm_next else "TILT"
	panel(s, Rect2(681, 10, 83, 26), DARK, INK)
	s.surface_label_centered_plain(label, Rect2(681, 10, 83, 15), 11, RED if alarm_next else colors.light)
	for i in 10:
		var color := MINT if i < margin - cost else RED if alarm_next else GOLD
		s.draw_rect(Rect2(688 + i * 7, 26, 5, 6), color if i < margin else Color(STEEL, 0.33))
	var button: Color = (RED if alarm_next else colors.trim) if enabled else STEEL
	var p := NUDGE.get_center()
	s.draw_circle(p, 35, DARK)
	s.draw_circle(p, 33, CHROME)
	s.draw_circle(p, 31, STEEL.darkened(0.63))
	s.draw_circle(p, 29, DARK)
	p.y -= 1 if hover else 3
	s.draw_circle(p, 27, button.lightened(0.38 if hover else 0.12))
	s.draw_circle(p, 24, button)
	s.draw_arc(p, 25, PI + 0.4, TAU - 0.4, 22, Color(WHITE, 0.75), 2)
	var dir := str(state.get("coin_pusher_nudge_direction", "front"))
	var d := Vector2.DOWN if dir == "front" else Vector2.LEFT if dir == "left" else Vector2.RIGHT
	var tip := p - Vector2(0, 9) + d * 5
	s.draw_polyline(PackedVector2Array([tip - d * 8 + d.orthogonal() * 8, tip, tip - d * 8 - d.orthogonal() * 8]), DARK, 4)
	var title := "LOCKED" if locked else "OFF" if not enabled else "NUDGE"
	s.surface_label_centered_plain(title, Rect2(p - Vector2(30, 1), Vector2(60, 19)), 12, DARK)


func cap(s, r: Rect2, title: String, sub: String, color: Color, enabled: bool, hover: bool) -> void:
	var c := (color.lightened(0.24) if hover else color) if enabled else STEEL.darkened(0.5)
	s.draw_rect(r, DARK)
	var face := r.grow(-3)
	s.draw_rect(face, c.darkened(0.65))
	face.size.y -= 3
	if hover:
		face.position.y += 2
	panel(s, face, c.lightened(0.33), c.darkened(0.12))
	s.draw_rect(face.grow(-2), Color(WHITE, 0.36), false, 1)
	var ink := DARK if enabled else CHROME
	if sub.is_empty():
		s.surface_label_centered_plain(title, face, 15, ink)
	else:
		s.surface_label_centered_plain(title, Rect2(face.position, Vector2(face.size.x, 17)), 15, ink)
		s.surface_label_centered_plain(sub, Rect2(face.position + Vector2(0, 16), Vector2(face.size.x, 12)), 10, ink)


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
			lamp(s,Vector2(MID + side * 412, 48 + i * 15.3),4.4,RED if locked else GOLD if struck else main,1.0 if struck else pulse)
	if struck:
		var d := Vector2(hit.x,hit.y)
		var t := clampf(age/28.0,0,1)
		var color := RED if locked else GOLD
		for side in [-1,1]:
			var p := Vector2(MID + side * 337, 127)
			for i in 3:
				var travel := 45.0 if d.y != 0 else 31.0
				var tip := p + d * (travel * (1 - pow(1 - t, 3)) - 17 * i)
				var edge := tip-d*10
				var pts := PackedVector2Array([edge+d.orthogonal()*13,tip,edge-d.orthogonal()*13])
				s.draw_polyline(pts,Color(DARK,1.0-t),9)
				s.draw_polyline(pts,Color(color,1.0-t),5)
		# Keep the flash and recoil above the fixed readout on the tray.
		s.draw_rect(SCREEN.grow(-2),Color(color,1.0-t),false,4)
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
		var count := int(prize.body_ids.size())
		report = "%d NEW %s%s" % [count, str(prize.label).to_upper(), "S" if count != 1 else ""]
		ink = GOLD
	elif int(state.get("coin_pusher_drop_queue_count",0))>0:
		report = "FEEDING   %d LEFT"%int(state.coin_pusher_drop_queue_count)
	var slot := Rect2(89, 331, 722, 15)
	s.draw_rect(slot, DARK)
	s.draw_line(slot.position, Vector2(slot.end.x, slot.position.y), STEEL, 2)
	panel(s, slot.grow(-2), INK, DARK)
	s.surface_label_centered_plain(report, slot, 12, ink)
	for side in [-1, 1]:
		for i in 5:
			lamp(s, Vector2(MID + side * (237 + i * 23), 338), 3.2, RED if locked else GOLD, 0.58 + 0.42 * sin(ticks * 0.12 + i))
