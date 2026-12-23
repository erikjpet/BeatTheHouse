extends "res://scripts/games/machine_cabinet.gd"

const Cards := preload("res://scripts/games/playing_card_renderer.gd")
const GLASS := Rect2(46, 87, 844, 348)


func draw_shell(s, state: Dictionary, flipping: bool) -> void:
	var new_theme := str(state.cabinet_theme)
	if theme != new_theme:
		theme = new_theme
		main = Color(state.cabinet_primary)
		second = Color(state.cabinet_secondary)
		rim = Color("#deb566") if theme == "gold" else Color("#95abba")
		tint = Color("#311422") if theme == "gold" else Color("#063631") if theme == "deuces" else Color("#142750")
		marquee = _logo(str(state.machine_name).to_upper())
		lamps = _build_lamps()
	clock = 0.0 if state.reduce_motion else s.surface_presentation_time_msec() * 0.001
	winning = state.win_credits > 0 and not flipping
	alarm = state.pit_boss_watched
	s.surface_still("shell", func() -> void: _shell(s, state), winning)


func _shell(s, state: Dictionary) -> void:
	var body := Rect2(19, 40, 898, 479)
	s.draw_rect(body.grow(9), Color(DARK, 0.26))
	s.draw_rect(body.grow(4), DARK)
	panel(s, body, rim, rim.darkened(0.64))
	panel(s, body.grow(-3), tint.lightened(0.12), DARK)
	for side in 2:
		_rail(s, side)
	s.live(func() -> void:
		for side in 2:
			_rail_lamps(s, side))
	_header(s, state)
	s.draw_rect(GLASS.grow(10), DARK)
	panel(s, GLASS.grow(7), rim.darkened(0.7), rim)
	s.draw_rect(GLASS.grow(5), DARK)
	panel(s, GLASS, tint, tint.darkened(0.73))
	s.draw_rect(GLASS, Color(main, 0.53), false, 1)
	s.draw_colored_polygon([Vector2(46,87),Vector2(572,87),Vector2(196,435),Vector2(46,435)], Color(WHITE,0.021))
	_shelf(s)


func _rail(s, side: int) -> void:
	var x := 29.0 if side == 0 else 907.0
	var color := main if side == 0 else second
	var strip := Rect2(x-7, 69, 14, 370)
	panel(s, strip.grow(3), rim, rim.darkened(0.65))
	s.draw_rect(strip, DARK)
	s.draw_rect(Rect2(x - 12, 82, 2, 335), Color(color,0.82))


func _rail_lamps(s, side: int) -> void:
	var x := 29.0 if side == 0 else 907.0
	var color := main if side == 0 else second
	var tempo := 10.0 if winning else 4.0
	for i in 24:
		var beat := sin(clock * tempo + (i if side == 0 else -i) * 0.78)
		var bright := 0.15 + 0.85 * smoothstep(-0.45, 0.8, beat)
		var p := Vector2(x, 81 + i * 15)
		if alarm and i < 4:
			lamp(s,p,5,RED,bright)
		elif theme == "deuces":
			s.draw_rect(Rect2(p - Vector2(4,5),Vector2(8,11)), color.darkened(0.8 * (1.0-bright)))
			s.draw_rect(Rect2(p - Vector2(3,4),Vector2(2,9)), Color(WHITE,0.74*bright))
		else:
			lamp(s,p,4.4, GOLD if winning else (color if i % 2 == 0 else main),bright)


func _crest(s, p: Vector2, d: int) -> void:
	var c := main if d < 0 else second
	for j in 3:
		var line := p + Vector2(22*d, j*7 - 9)
		var wing := Vector2((15-j*4 if theme=="gold" else 35-j*8)*d,0)
		s.draw_line(line, line+wing, c, 3)
		s.draw_line(line, line+wing, WHITE, 1)
	if theme == "gold":
		var crown := PackedVector2Array()
		for v in [Vector2(-21,-12),Vector2(-9,-2),Vector2(0,-18),Vector2(9,-2),Vector2(21,-12),Vector2(16,10),Vector2(-16,10)]:
			crown.append(p+v)
		s.draw_colored_polygon(crown, GOLD)
		s.draw_rect(Rect2(p+Vector2(-16,12),Vector2(32,3)),rim)
		lamp(s,p,3,RED,1.0)
	elif theme == "deuces":
		for offset in [-1,1]:
			var bolt := p + Vector2(offset * 7,0)
			s.draw_colored_polygon([bolt+Vector2(0,-20),bolt+Vector2(11,-20),bolt+Vector2(2,-3),bolt+Vector2(9,-3),bolt+Vector2(-9,21),bolt+Vector2(-3,2),bolt+Vector2(-11,2)], c)
	else:
		Cards.draw_suit(s,p,0 if d < 0 else 1,Color(c,0.23),1.65)
		Cards.draw_suit(s,p,0 if d < 0 else 1,c,1.35)
		Cards.draw_suit(s,p,0 if d < 0 else 1,WHITE,0.92)


func _header(s, state: Dictionary) -> void:
	var head := Rect2(35,10,866,64)
	s.draw_rect(head.grow(6),DARK)
	panel(s,head.grow(4),rim.lightened(0.28),rim.darkened(0.52))
	s.draw_rect(head.grow(2),DARK)
	panel(s,head,tint.lightened(0.08),DARK)
	var span := marquee.get_width() / 2.0
	for d in [-1,1]:
		_crest(s,Vector2(468+d*(span+21),42),d)
	for y in [12,72]:
		s.draw_line(Vector2(176,y),Vector2(760,y), Color(main,0.5), 2)
	s.live(func() -> void:
		for y in [12,72]:
			for i in 21:
				lamp(s, Vector2(188 + i * 28,y), 2.6, GOLD if winning else (main if i%2==0 else second), 0.52+0.47*cos(i*0.95-clock*5)))
	s.draw_texture(marquee,Vector2(468-span,14))
	var pot := Rect2(51,19,119,46)
	s.draw_rect(pot.grow(2),rim.darkened(0.47))
	s.draw_rect(pot,DARK)
	s.surface_label_centered("ROYAL POT",Rect2(52,20,116,16),11,GOLD)
	var amount := "%d CH" % state.progressive_meter if state.wager_currency=="chips" else "$%d" % state.progressive_meter
	s.surface_label_centered(amount,Rect2(52,35,116,27),21,WHITE)
	s.live(func() -> void:
		for i in 3:
			lamp(s, Vector2(780,28+14*i),4, RED if alarm else main,0.52+0.47*sin(clock*4.0+i)))
	s.draw_rect(Rect2(793,26,92,40),DARK)


func _shelf(s) -> void:
	s.draw_colored_polygon([Vector2(19,443),Vector2(917,443),Vector2(935,523),Vector2(1,523)],rim)
	s.draw_colored_polygon([Vector2(21,445),Vector2(915,445),Vector2(931,520),Vector2(5,520)],DARK)
	s.draw_colored_polygon([Vector2(25,448),Vector2(911,448),Vector2(926,517),Vector2(10,517)],tint.lightened(0.08))
	panel(s,Rect2(2,522,932,28),rim.darkened(0.4),DARK)
	panel(s,Rect2(8,525,920,22),DARK,tint.darkened(0.7))
	s.draw_rect(Rect2(18,551,900,5),DARK)
	for side in 2:
		var x := 68 if side == 0 else 716
		for j in 22:
			s.draw_rect(Rect2(x+7*j,530,4,11),rim.darkened(0.6))
			s.draw_rect(Rect2(x+7*j,530,4,10),DARK)
		for y in [457,507]:
			var p := Vector2(30 if side == 0 else 906,y)
			s.draw_circle(p,3.7,rim)
			s.draw_line(p-Vector2(2,2),p+Vector2(2,2),DARK,1.5)
		s.draw_rect(Rect2(251+294*side,534,139,3), main if side == 0 else second)
	panel(s, Rect2(403,526,130,19),rim,rim.darkened(0.48))
	s.draw_rect(Rect2(410,530,116,9),DARK)
	s.draw_rect(Rect2(414,532,108,2),main if not alarm else RED)
