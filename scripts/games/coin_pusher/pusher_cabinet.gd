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
const DOOR_DISPLAY_TICKS := 150
const RULES := Rect2(631, 8, 49, 30)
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


# The win chute runs behind the controls, even while a coin is still falling.
func control_shelf(s) -> void:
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


static func feeder_exit(side: int) -> Vector2:
	return Vector2(MID + side * 327, 110)


func dispenser(s, side: int) -> void:
	var p := feeder_exit(side)
	var frame := Rect2(p - Vector2(18, 12), Vector2(36, 24))
	s.draw_rect(frame.grow(2), DARK)
	panel(s, frame, CHROME, STEEL.darkened(0.35))
	s.draw_rect(frame.grow(-3), DARK)
	s.draw_rect(frame.grow(-6), rim)
	for k in 3:
		s.draw_rect(Rect2(p + Vector2(k * 7 - 9, -3), Vector2(4, 6)), main)
	_strip(s, p - Vector2(19, -10), p + Vector2(19, 10), 4)


func gutter(s, points: PackedVector2Array, side: int, age: int) -> void:
	var hot := age >= 0 and age < 42
	var color := RED if hot else Color("#e25c4a") if model == "QUARTER FALLS" else Color("#fa9659") if model == "JACKPOT RIDGE" else Color("#ed617e")
	s.draw_colored_polygon(points, Color("#460d19") if hot else Color("#080913"))
	s.draw_line(points[0], points[1], STEEL, 2)
	s.draw_line(points[3], points[2], color, 2)
	for i in 3:
		var p := points[0].lerp(points[3], 0.5).lerp(points[1].lerp(points[2], 0.5), 0.13 + i * 0.14)
		var d := Vector2(side, 0)
		var glow := Color(color, 1 if hot else 0.64)
		match model:
			"JACKPOT RIDGE":
				s.draw_line(p - d * 10 + Vector2.UP * 2, p + d * 8 + Vector2.DOWN * 2, glow, 3)
			"THE VAULT DROP":
				s.draw_rect(Rect2(p - Vector2(12, 2), Vector2(24, 4)), glow, false, 1)
			_:
				s.draw_polyline(PackedVector2Array([p - d * 4 + Vector2.UP * 3, p + d * 2, p - d * 4 + Vector2.DOWN * 3]), glow, 2)
	var center := points[1].lerp(points[2], 0.5) - Vector2(side * 7, 14)
	var badge := Rect2(center - Vector2(15, 7), Vector2(30, 14))
	s.draw_rect(badge, color if hot else DARK)
	s.surface_label_centered_plain("OUT", badge, 10, DARK if hot else color)


func catcher(s, state: Dictionary, target: Dictionary, mouth: Vector2, radius: float) -> void:
	var ticks := int(state.get("coin_pusher_tick", 0))
	var hit: Dictionary = state.get("coin_pusher_cup_hits", {}).get(target.id, {})
	var age := ticks - int(hit.get("tick", -999))
	var cooldown := maxi(1, int(target.get("cooldown_ticks", 60)))
	var closed := age >= 0 and age < cooldown
	var spring := 0.0
	if closed and not state.get("reduce_motion", false):
		spring = 6 * sin(age * 0.42) * exp(-age * 0.12)
	var p := mouth + Vector2.DOWN * spring
	var tag := str(target.label)
	var accent := GOLD
	var lit := false
	if model == "THE VAULT DROP":
		accent = MINT if tag == "A" else Color("#dda4ff")
	elif model == "JACKPOT RIDGE":
		accent = Color("#ffbd70")
	else:
		tag = "+1"
	if model != "QUARTER FALLS":
		lit = (int(state.get("coin_pusher_catcher_lights", 0)) & int(target.reward.get("lamp", 0))) != 0
	var metal := STEEL if closed else WHITE if lit else accent
	var r := maxf(14, radius + 2)
	var bowl := PackedVector2Array([p + Vector2(-r, 0), p + Vector2(r, 0), p + Vector2(11, 18), p + Vector2(-11, 18)])
	s.draw_polygon(bowl, PackedColorArray([metal, metal, metal.darkened(0.6), metal.darkened(0.6)]))
	s.draw_polyline(bowl, metal, 2)
	s.draw_rect(Rect2(p + Vector2(-11, 2), Vector2(22, 15)), DARK)
	s.surface_label_centered_plain(tag, Rect2(p + Vector2(-11, 1), Vector2(22, 16)), 12, metal)
	s.draw_line(p - Vector2(r + 2, 0), p + Vector2(r + 2, 0), DARK, 7)
	for i: int in [-1, 1]:
		var edge := p + Vector2(i * (r + 2), 0)
		s.draw_line(edge - Vector2(i * 4, 0), edge + Vector2(i * 2, -6), metal, 3)
		s.draw_circle(edge + Vector2(i * 2, -6), 2.5, WHITE if lit else accent)
	if closed:
		var slide := (1.0 - float(age) / cooldown) * (r + 2)
		s.draw_line(p - Vector2(slide, 0), p + Vector2(slide, 0), STEEL, 5)
		s.draw_line(p - Vector2(slide, 1), p + Vector2(slide, -1), WHITE, 1)
	else:
		s.draw_line(p - Vector2(r, -2), p + Vector2(r, 2), accent, 2)
		s.draw_line(p - Vector2(r, 3), p + Vector2(r, -3), metal.lightened(0.3), 1)
		if lit:
			s.draw_rect(Rect2(p + Vector2(-8, 16), Vector2(16, 3)), MINT)
		var guide := p - Vector2(0, 10 if state.get("reduce_motion", false) else 11 + 1.8 * sin(ticks * 0.1))
		s.draw_polyline(PackedVector2Array([guide - Vector2(5, 3), guide, guide + Vector2(5, -3)]), accent, 2)


func capture_flash(s, state: Dictionary, hit: Dictionary, mouth: Vector2) -> void:
	var age := int(state.coin_pusher_tick) - int(hit.tick)
	if age < 0 or age >= 56:
		return
	var reduced := bool(state.get("reduce_motion", false))
	var t := clampf(age / 32.0, 0, 1)
	var fade := 1.0 - smoothstep(39.0, 56.0, age)
	var accent := MINT if int(hit.extra) else GOLD
	if not reduced and t < 1:
		var center := mouth + Vector2(0, 6)
		s.draw_arc(center, 10 + 25 * t, 0, TAU, 24, Color(accent, 1 - t), 2)
		for k in 10:
			var ray := Vector2.from_angle(TAU * k / 10)
			var pos := center + ray * (12 + 25 * t) + Vector2.DOWN * 12 * t * t
			s.draw_line(pos, pos + ray * 4, Color(WHITE if k % 2 else accent, 1 - t), 2)
		if age < 12:
			var p := mouth - Vector2(0, 12 - age * 1.7)
			s.draw_circle(p, 9.0 - age * 0.5, GOLD)
			s.draw_circle(p, 6.0 - age * 0.4, GOLD.darkened(0.3))
	var title := "REPLAY" if int(hit.count) == 1 else "+%d DROPS" % int(hit.count)
	if int(hit.count) == 0:
		title = "CHAIN END"
	elif int(hit.depth) > 0 and int(hit.count) == 1:
		title = "CHAIN %d" % (int(hit.depth) + 1)
	# Rise below the upper row so the selected chute cannot hide the award.
	var rise := 1.0 if reduced else 1.0 - pow(1 - t, 3)
	var offset := (-42.0 + 10 * rise) if mouth.y < 140 else (15.0 + 13 * rise)
	var badge := Rect2(mouth - Vector2(42, offset + 8), Vector2(84, 18))
	s.draw_rect(badge, Color(DARK, fade))
	s.draw_rect(badge, Color(accent, fade), false, 1.5)
	s.surface_label_centered_plain(title, badge, 12, Color(accent, fade))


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
		dispenser(s, side)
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


func key_tag(s, point: Vector2) -> void:
	var badge := Rect2(point - Vector2(12, 7), Vector2(24, 14))
	s.draw_rect(badge.grow(1), DARK)
	s.draw_rect(badge, MINT)
	s.draw_circle(point - Vector2(5, 0), 4.5, DARK)
	s.draw_circle(point - Vector2(5, 0), 2, MINT)
	s.draw_line(point - Vector2(1, 0), point + Vector2(9, 0), DARK, 3)
	for x in [3, 7]:
		s.draw_line(point + Vector2(x, 0), point + Vector2(x, 4), DARK, 2)


func _window(s, x: int, title: String, color: Color) -> void:
	var rect := Rect2(x - 30, 135, 60, 76)
	panel(s, rect.grow(2), CHROME, STEEL)
	panel(s, rect, INK, DARK)
	s.draw_rect(rect.grow(-2), color.darkened(0.5), false, 1)
	s.surface_label_centered_plain(title, Rect2(x - 28, 139, 56, 13), 11, color)


func vault_meters(s, state: Dictionary) -> void:
	var goal_data: Dictionary = state.get("coin_pusher_goal", {})
	var target := maxi(1, int(goal_data.get("target", 3)))
	var progress := int(goal_data.get("progress", 0))
	var keys := int(state.get("coin_pusher_vault_fragments", 0))
	var selected := int(state.get("coin_pusher_vault_selected_cell", 0))
	var cells: Array = state.get("coin_pusher_vault_cells", [])
	# The game advances the selected button immediately after opening. Keep the
	# winning door on the display for the duration of the payout message.
	var result: Dictionary = state.get("coin_pusher_door_result", {})
	var show_result := bool(result.get("opened", false)) and int(state.get("coin_pusher_tick", 0)) - int(result.get("tick", -999)) < DOOR_DISPLAY_TICKS
	if show_result:
		selected = int(result.door)
	var cell: Dictionary = cells[selected] if selected >= 0 and selected < cells.size() else {}
	var complete := bool(cell.get("opened", false))
	var ready := keys > 0
	# Keep the counters on the two metal returns, clear of the pegs and the pile.
	_window(s, 125, "PIECES", MINT)
	key_tag(s, Vector2(125, 162))
	s.surface_label_centered_plain("%d / %d" % [progress, target], Rect2(98, 170, 54, 22), 19, WHITE)
	s.surface_label_centered_plain("FOR 1 KEY", Rect2(98, 191, 54, 14), 11, MINT)
	if show_result:
		var reset := str(cell.get("kind", "")) == "reset"
		var accent := RED if reset else GOLD
		_window(s, 775, "DOOR %d" % (selected + 1), accent)
		var reward := str(cell.get("label", "")).trim_prefix("JACKPOT ").to_upper()
		var prize_type := str(cell.get("kind", "")).to_upper()
		if prize_type == "FRAGMENT_REFUND":
			prize_type = "REFUND"
			reward = "+1 KEY" if reward == "+1 KEYS" else reward
		elif prize_type == "ITEM":
			reward = "ITEM"
			prize_type = "BONUS"
		elif reset:
			prize_type = "METER"
		s.surface_label_centered_plain(prize_type, Rect2(747, 154, 56, 14), 11, CHROME)
		s.surface_label_centered_plain(reward, Rect2(747, 170, 56, 21), 16, accent)
		s.surface_label_centered_plain("OPENED", Rect2(748, 191, 54, 14), 10, CHROME)
		return
	var ink := GOLD if ready else CHROME
	_window(s, 775, "VAULT" if complete else "DOOR %d" % (selected + 1), ink)
	var center := Vector2(775, 171)
	var peeked := bool(cell.get("peeked", false))
	if peeked:
		s.surface_label_centered_plain("X-RAY", Rect2(748, 154, 54, 16), 11, MINT)
		var reward := str(cell.get("label", "")).trim_prefix("JACKPOT ").to_upper()
		s.surface_label_centered_plain(reward, Rect2(748, 170, 54, 17), 13, GOLD)
	else:
		var plate := Rect2(758, 155, 34, 32)
		panel(s, plate, STEEL, INK)
		s.draw_rect(plate.grow(-3), DARK)
		for dy in [-9, 8]:
			s.draw_rect(Rect2(756, center.y + dy, 5, 4), CHROME)
		s.draw_circle(center, 11, ink)
		s.draw_circle(center, 9, INK)
		for i in 6:
			var arm := Vector2.from_angle(i * TAU / 6)
			s.draw_line(center, center + arm * 8, ink, 2)
		s.draw_circle(center, 3.5, ink)
	var status := "NEW SET" if complete and ready else "READY" if ready else "NEED KEY"
	s.surface_label_centered_plain(status, Rect2(748, 191, 54, 14), 11, ink)


func rules_card(s, state: Dictionary) -> void:
	var data: Dictionary = state.get("coin_pusher_goal", {})
	var target := int(data.get("target", 3))
	var free := int(data.get("bonus_tokens", 0))
	var depth := int(state.get("coin_pusher_apparatus", {}).get("chain_depth_cap", 3))
	var rows: Array
	var aim := "Slide the chute, then press DROP. Hold to drop more coins."
	var cups := "A cup replays your coin. Any three catches add one free drop."
	match model:
		"THE VAULT DROP":
			rows = [
				["PIECES", "Aim behind the green key tags. Push them off the front.", "%d pieces give you 1 key and %d free drops." % [target, free]],
				["DOORS", "Pick a number for free. OPEN costs 1 key per door.", "X-Ray Glasses reveal your pick without spending a key."],
				["REWARDS", "COLLECT cash from the tray. Items and keys go straight to you.", "One door pays the jackpot (JP). One resets it (RST) and pays $0."],
			]
			cups = "Each cup replays a coin. Catch A and B in either order for +1 drop."
		"JACKPOT RIDGE":
			aim = "Pick chute 1, 2 or 3, then DROP. Hold to feed more coins."
			cups = "Cups replay through the next chute. Light all three for +1 drop."
			rows = [
				["PUCKS", "Push x2, x3 or x5 pucks over the front edge.", "The highest active multiplier boosts the next coin payouts."],
				["RIDGE RUN", "Bank %d multiplier pucks for %d free drops." % [target, free], "The shelf speeds up during the run."],
				["LOCK / DUD", "LOCK protects your active multiplier for a shelf cycle.", "A DUD can block a chute. Try another or nudge it loose."],
			]
		_:
			rows = [
				["PRIZES", "Aim behind the large prize discs to push them forward.", "Press COLLECT for the cash and items waiting in the tray."],
				["PRIZE RUSH", "Push %d prizes over the front edge for %d free drops." % [target, free], "The lights beside PRIZE RUSH track your progress."],
			]
	rows.push_front(["DROP", aim, "Front coins pay automatically. Coins in the OUT lanes are lost."])
	rows.append(["CUPS", cups, "A replay can hit another cup, up to %d replays in a chain." % depth])
	s.draw_rect(Rect2(27, 42, 846, 376), Color(DARK, 0.78))
	var height := 72 + 44 * rows.size()
	var y := 192 - int(height / 2)
	var card := Rect2(138, y, 624, height)
	panel(s, card.grow(3), second, main.darkened(0.66))
	s.draw_rect(card, DARK)
	panel(s, Rect2(140, y + 2, 620, 33), tint.lightened(0.12), rim)
	s.surface_label_plain(model + "   /   HOW TO PLAY", Vector2(156, y + 25), 18, WHITE)
	rocker(s, Rect2(678, y + 6, 75, 25), "CLOSE", true, true)
	y += 37
	for row: Array in rows:
		s.draw_rect(Rect2(142, y, 616, 42), INK)
		s.draw_rect(Rect2(142, y, 112, 42), main.darkened(0.79))
		if row[0] == "PIECES":
			key_tag(s, Vector2(162, y + 21))
		var x := 177 if row[0] == "PIECES" else 144
		s.surface_label_centered_plain(row[0], Rect2(x, y, 252 - x, 42), 14, second)
		s.surface_label_plain(row[1], Vector2(265, y + 17), 14, WHITE)
		s.surface_label_plain(row[2], Vector2(265, y + 34), 13, CHROME)
		y += 44
	s.surface_label_centered_plain("STOP holds the shelf. A hard nudge uses more tilt. The alarm locks the machine.", Rect2(144, y, 612, 31), 13, GOLD)


func goal(s, data: Dictionary, colors: Dictionary) -> void:
	var target := maxi(1, int(data.get("target", 3)))
	var progress := int(data.get("progress", 0))
	panel(s, Rect2(50, 10, 164, 26), DARK, rim.darkened(0.56))
	if model == "THE VAULT DROP":
		s.surface_label_centered_plain(data.get("title", ""), Rect2(51, 9, 162, 27), 15, GOLD)
		return
	s.surface_label_centered_plain(data.get("title", ""), Rect2(51, 9, 107, 27), 12, colors.light)
	for i in target:
		var p := Vector2(158 + (i + 0.5) * 51.0 / target, 23)
		var on := i < progress or bool(data.get("active", false))
		s.draw_circle(p, 6, colors.trim)
		s.draw_circle(p, 4, MINT if on else rim)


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


func hardware_feedback(s, state: Dictionary, layout: Dictionary) -> void:
	if state.get("reduce_motion", false):
		return
	var tick := int(state.get("coin_pusher_tick", 0))
	var hit: Dictionary = state.get("coin_pusher_last_catch", {})
	var relay := int(hit.get("relay", 0))
	var age := tick - int(hit.get("tick", -999))
	if relay > 0 and relay <= layout.get("targets", []).size() and age >= 0 and age < 48 and int(hit.count) > 0:
		var center: Vector2 = layout.targets[relay - 1].center
		var pulse := fmod(age / 24.0, 1.0)
		s.draw_arc(center, 22 + 7 * pulse, 0, TAU, 32, Color(MINT, 1 - pulse), 3)
	var door: Dictionary = state.get("coin_pusher_door_result", {})
	age = tick - int(door.get("tick", -999))
	if not door.has("door") or age < 0 or age > 44:
		return
	for panel_data: Dictionary in state.get("coin_pusher_feature_hardware", {}).get("panels", []):
		for c: Dictionary in panel_data.controls:
			if c.get("index", -1) != door.door:
				continue
			var rect: Rect2 = c.rect
			var t := clampf(age / 19.0, 0, 1)
			var cover := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * (1 - t * t)))
			if t < 1:
				panel(s, cover, CHROME, STEEL)
			s.draw_rect(rect, Color(MINT, 1 - age / 44.0), false, 2)
			break


func front_drop(s, lip: Vector2, age: int, reduced: bool) -> void:
	var t := float(age) / CoinPusherGame.EDGE_GLOW_TICKS
	var fade := 1.0 if reduced else 1.0 - smoothstep(0.45, 1.0, t)
	var center := Vector2(lip.x, minf(lip.y, 323))
	var width := 18.0 if reduced else 12.0 + 23.0 * sqrt(t)
	for side in [-1, 1]:
		var end := center + Vector2(side * width, 0)
		s.draw_line(center, end, Color(MINT, 0.32 * fade), 10)
		s.draw_line(center, end, Color(MINT, fade), 4)
		s.draw_line(center, center.lerp(end, 0.55), Color(WHITE, fade), 2)
	# The arrow follows the coin down behind the lip. Sparks stay above the readout.
	var tip := center + Vector2(0, 6 if reduced else lerpf(-13, 6, minf(1, t * 3)))
	for side in [-1, 1]:
		var end := tip + Vector2(side * 11, -8)
		s.draw_line(tip, end, Color(DARK, fade), 8)
		s.draw_line(tip, end, Color(GOLD, fade), 4)
	if reduced:
		return
	for i in 7:
		var v := Vector2((i - 3) * 15, -72 - (i * 23) % 46)
		var p := center + v * t + Vector2(0, 72 * t * t)
		var tail := (v + Vector2(0, 144 * t)).normalized() * 6 * (1 - t)
		s.draw_line(p - tail, p, Color(GOLD if i % 2 else MINT, fade), 3)
		s.draw_rect(Rect2(p.round(), Vector2(3, 3)), Color(WHITE, fade))


func coin_win(s, win: Dictionary, age: int, reduced: bool, token: Texture2D) -> void:
	var duration := CoinPusherGame.PAYOUT_DISPLAY_TICKS
	var fade := 1.0 if reduced else 1.0 - smoothstep(duration - 16, duration, age)
	var hit := 0.0 if reduced else 1.0 - smoothstep(0, 18, age)
	var center := Vector2(MID, 243 + roundf(hit * 12 * cos(age * 0.34)))
	var amount := "+$%d" % int(win.cash)
	var half := maxf(91, 55 + amount.length() * 8)
	var plate := Rect2(center - Vector2(half, 19), Vector2(half * 2, 38))
	for side in [-1, 1]:
		for i in 3:
			var p := center + Vector2(side * (half + 7 + i * 8 + hit * 8), 0)
			var d := Vector2(side * 3, 10 - i * 2)
			s.draw_line(p - d, p + d, Color(GOLD if i == 0 else MINT, fade * (1 - 0.24 * i)), 5)
	s.draw_rect(plate.grow(3), Color(DARK, 0.88 * fade))
	s.draw_rect(plate, Color(GOLD.lerp(WHITE, hit), fade))
	s.draw_rect(plate.grow(-2), Color(MINT.darkened(0.72), fade))
	s.draw_rect(plate.grow(-5), Color(DARK, fade))
	var coin := Vector2(plate.position.x + 22, center.y)
	var radius := 16.0 if reduced else 3.0 + 13.0 * absf(cos(mini(age, 24) * PI / 12))
	s.draw_texture_rect(token, Rect2(coin - Vector2(radius, 15), Vector2(2 * radius, 30)), false, Color(GOLD, fade))
	var count := Rect2(plate.position + Vector2(37, 0), Vector2(59, 38))
	var label := "%d COIN%s" % [win.count, "" if win.count == 1 else "S"]
	s.surface_label_centered_plain(label, count, 14, Color(GOLD, fade))
	var value := Rect2(plate.position + Vector2(96, 0), Vector2(plate.size.x - 101, 38))
	s.surface_label_centered_plain(amount, value, 27, Color(MINT.lerp(WHITE, hit), fade))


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
			var p := Vector2(MID + side * 337, 152)
			for i in 3:
				var travel := 45.0 if d.y != 0 else 31.0
				var tip := p + d * (travel * (1 - pow(1 - t, 3)) - 17 * i)
				var edge := tip-d*10
				var pts := PackedVector2Array([edge+d.orthogonal()*13,tip,edge-d.orthogonal()*13])
				s.draw_polyline(pts,Color(DARK,1.0-t),9)
				s.draw_polyline(pts,Color(color,1.0-t),5)
		# Keep the flash and recoil above the fixed readout on the tray.
		s.draw_rect(SCREEN.grow(-2),Color(color,1.0-t),false,4)
	var prize: Dictionary = state.get("coin_pusher_entry", {})
	var bonus: Dictionary = state.get("coin_pusher_feed", {})
	var goal_data: Dictionary = state.get("coin_pusher_goal", {})
	var report := _next_step(state, goal_data)
	var earned: Dictionary = state.get("coin_pusher_door_result", {})
	var ink := colors.light as Color
	if locked:
		report = "ALARM    LOCKED FOR TONIGHT"
		ink = RED
	elif ticks - int(earned.get("tick", -999)) < DOOR_DISPLAY_TICKS:
		report = str(earned.caption)
		ink = MINT
	elif model == "THE VAULT DROP" and (int(state.get("coin_pusher_vault_fragments", 0)) > 0 or int(state.get("coin_pusher_tray_value", 0)) > 0):
		ink = GOLD
	elif age < 62:
		var direction := "LEFT" if hit.x < 0 else "RIGHT" if hit.x > 0 else "FORWARD"
		report = "%s   %s" % [str(hit.get("force", "nudge")).to_upper(), direction]
		ink = Color("#ff9882")
	elif ticks - int(bonus.get("tick", -999)) < 100:
		report = "BONUS FEED   +%d COINS" % int(bonus.count)
		ink = MINT
	elif ticks - int(prize.get("tick", -999)) < 65 and model != "THE VAULT DROP":
		var count := int(prize.body_ids.size())
		report = "%d NEW %s%s" % [count, str(prize.label).to_upper(), "S" if count != 1 else ""]
		ink = GOLD
	var slot := Rect2(89, 331, 722, 15)
	s.draw_rect(slot, DARK)
	s.draw_line(slot.position, Vector2(slot.end.x, slot.position.y), STEEL, 2)
	panel(s, slot.grow(-2), INK, DARK)
	_cup_strip(s, state, ticks)
	s.draw_rect(Rect2(374, 332, 2, 13), STEEL)
	s.surface_label_centered_plain(report, Rect2(379, 331, 425, 15), 13, ink)


# The status strip explains the next action, while the lights count only cup catches.
func _next_step(state: Dictionary, goal_data: Dictionary) -> String:
	var target := maxi(1, int(goal_data.get("target", 3)))
	var progress := int(goal_data.get("progress", 0))
	var free := int(goal_data.get("bonus_tokens", 0))
	if model == "THE VAULT DROP":
		var keys := int(state.get("coin_pusher_vault_fragments", 0))
		var index := int(state.get("coin_pusher_vault_selected_cell", 0))
		var cells: Array = state.get("coin_pusher_vault_cells", [])
		var cash := int(state.get("coin_pusher_tray_value", 0))
		if index >= 0 and index < cells.size():
			var cell: Dictionary = cells[index]
			if cell.get("opened", false) and keys > 0:
				return "All doors open. Press NEW SET for fresh doors."
			if cell.get("peeked", false):
				var action := "OPEN costs 1 key" if keys > 0 else "Earn a key to open"
				return "Door %d holds %s. %s." % [index + 1, cell.label, action]
		if keys > 0:
			return "Pick a door below. Open door %d for 1 key." % (index + 1)
		if cash > 0:
			return "Press COLLECT to bank $%d from the tray." % cash
		var left := target - progress
		return "Push %d%s key %s off the front for 1 key + %d free drops." % [
			left, " more" if progress else " green", "tag" if left == 1 else "tags", free]
	if model == "JACKPOT RIDGE":
		if goal_data.get("active", false):
			return "RIDGE RUN   Faster shelf! Push coins over the front."
		return "Push multiplier pucks off the front. %d / %d for %d free drops." % [progress, target, free]
	return "Push prizes off the front. %d / %d for %d free drops." % [progress, target, free]


func _cup_strip(s, state: Dictionary, ticks: int) -> void:
	var vault := model == "THE VAULT DROP"
	var ridge := model == "JACKPOT RIDGE"
	var bits := int(state.get("coin_pusher_catcher_lights", 0))
	var caught: Dictionary = state.get("coin_pusher_last_catch", {})
	var flash := ticks - int(caught.get("tick", -999)) < 82
	var complete := flash and int(caught.get("extra", 0)) > 0
	var message := "Cups replay. Any 3 catches = +1 drop"
	if vault:
		message = "Cups replay. A + B = +1 drop"
		if bits != 0:
			message = "Catch %s next for an extra drop" % ("B" if bits == 1 else "A")
	elif ridge:
		message = "Cups relay. Light all 3 for +1 drop"
	if flash:
		if not caught.count:
			message = "Replay chain complete"
		elif complete:
			message = "Set complete! Replay + 1 extra drop"
		elif ridge:
			message = "Cup caught! Replay from chute %d" % int(caught.relay)
		elif vault:
			message = "%s caught! Replay. Get %s for +1" % ["A" if int(caught.get("lamp", 0)) == 1 else "B", "B" if bits == 1 else "A"]
		else:
			message = "Replay! %d of 3 catches" % (2 if bits == 3 else 1)
	elif int(state.get("coin_pusher_drop_queue_count", 0)) > 0:
		message = "Feeding coins    %d left" % int(state.coin_pusher_drop_queue_count)
	for i in (2 if vault else 3):
		var lit := (bits & (1 << i)) != 0 or complete
		var pos := Vector2(109 + i * 19 if vault else 102 + i * 16, 338)
		var color := Color("#dda4ff") if vault and i == 1 else MINT if vault else main
		s.draw_circle(pos, 7, color if lit else STEEL)
		s.draw_circle(pos, 6, color if lit else DARK)
		if vault or ridge:
			var tag := ("A" if i == 0 else "B") if vault else str(i + 1)
			s.surface_label_centered_plain(tag, Rect2(pos - Vector2(7, 7), Vector2(14, 14)), 10, DARK if lit else WHITE)
	s.surface_label_centered_plain(message, Rect2(144, 331, 226, 15), 12, MINT if flash else GOLD)
