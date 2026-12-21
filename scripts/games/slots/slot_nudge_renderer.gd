extends RefCounted
## The last coin is tethered behind the bottom of the reel glass.

const Token := preload("res://scripts/games/slots/slot_token.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const DARK := Cabinet.DARK
const WHITE := Cabinet.WHITE
const GOLD := Cabinet.GOLD
const RED := Cabinet.RED
const BRASS := Color("#ac5922")
const MINT := Color("#8fffd6")


static func draw(s, cab: Cabinet, state: Dictionary, reels: Rect2, spring: Dictionary, hit: Dictionary, ms: int) -> void:
	var pressed := not hit.is_empty()
	var age := ms - int(spring.get("end", 0))
	var live := age < 0 and not pressed
	var point := hit if pressed else Token.sample(spring, mini(ms, int(spring.end)))
	var win: bool = point.skill_outcome == "perfect" if pressed or live else state.slot_win_kind == "feature"
	var cols := int(state.slot_reel_count)
	var pitch := (reels.size.x-4.0)/cols
	# Use the drum cell center even on the six-reel and four-row boards.
	var rows := int(state.slot_row_count)
	var center := reels.position + Vector2(2,2) + Vector2(
		pitch*(cols/2+1.5), (reels.size.y-4.0)/rows*(rows/2+0.5))
	var radius := minf(43.0,pitch*0.34)
	var lip := 351.0
	var t := maxf(age*0.001,0.0)
	var coin := Vector2(center.x, lip - float(point.height)*radius)
	var glow := GOLD if win else cab.main if live else RED
	if t < Token.SNAP_SEC:
		var track := Rect2(center.x-pitch/2+3,104,pitch-6,260)
		cab.inset(s,track)
		Cabinet.panel(s,track.grow(-4),cab.tint.darkened(0.18),DARK)
		for side: int in [-1,1]:
			var x := center.x+side*(pitch/2-9)
			s.draw_line(Vector2(x,110),Vector2(x,350),cab.rim,3)
			for j in 11:
				cab.lamp(s,Vector2(x,122+j*21),2.5,glow,1.0 if win else 0.5+0.45*sin(j+cab.clock*10))
		var dest := Rect2(center-Vector2.ONE*radius*0.87, Vector2.ONE*radius*1.74)
		cab.art.draw(s,"GOLD_TOKEN" if cab.buffalo else "PINBALL",dest,track,0.58)
		s.draw_arc(center,radius+2,0,TAU,40,glow,3)
		s.surface_label_centered_plain("NUDGE!" if live and win else "JACKPOT",Rect2(center.x-52,126,104,22),15,GOLD)
		for j in 2:
			var p := center+Vector2(0,-59-14*j)
			s.draw_polyline(PackedVector2Array([p+Vector2(-11,6),p+Vector2(0,-2),p+Vector2(11,6)]),Color(glow,0.9),3)
		var jump := clampf(t/Token.SNAP_SEC,0,1)
		var start := coin
		if win and not live:
			coin.y = lerpf(start.y, center.y, 1.0-pow(1.0-jump,3)) - 16.0*sin(PI*jump)
		elif not live:
			coin.y += 120*jump*jump
		var anchor := Vector2(center.x+minf(pitch*0.39,radius*1.39),lip)
		var latch := anchor + Vector2.DOWN*5
		var hook := start+Vector2(radius*0.9,-radius*0.45)
		var recoil := clampf(t/0.21,0,1)
		hook = hook.lerp(latch,1.0-pow(1.0-recoil,3))
		if t < 0.21:
			_spring(s,anchor,hook,lip)
		var scale := 1.0-0.35*jump*jump if win and not live else 1.0
		_coin(s,coin,radius*scale,lip,win)
		if win and not live:
			for j in 14:
				var ray := Vector2.RIGHT.rotated(TAU*j/14)
				s.draw_line(coin+ray*(radius+2),coin+ray*(radius+5+15*sin(PI*jump)),Color(GOLD,1-jump),3)
		Cabinet.panel(s,Rect2(track.position.x,lip,track.size.x,13),cab.rim,DARK)
		s.draw_line(Vector2(track.position.x,lip),Vector2(track.end.x,lip),GOLD if win else WHITE,2)
	else:
		s.draw_arc(center,radius+6+80*(t-Token.SNAP_SEC),0,TAU,44,Color(glow,1.0-smoothstep(Token.SNAP_SEC,Token.HOLD_SEC,t)),4)
	_panel(s,cab,state,676 if reels.position.x<200 else 106,live,win,hit)
	if live:
		s.surface_add_exact_hit(Rect2(center.x-pitch/2,104,pitch,260),"slot_nudge",0)


static func _panel(s, cab: Cabinet, state: Dictionary, x: int, live: bool, win: bool, hit: Dictionary) -> void:
	cab.inset(s,Rect2(x,99,178,267))
	s.surface_label_centered_plain("SPRING COIN",Rect2(x,105,178,26),16,GOLD)
	for i in 3:
		var ink: Color = [WHITE,MINT,RED][i]
		var y := 139+i*56
		s.draw_rect(Rect2(x+7,y,164,51),Color(ink,0.075))
		s.surface_label_centered_plain(["WAIT","CATCH","MISS"][i],Rect2(x+8,y+2,162,20),14,ink)
		s.surface_label_centered_plain(["Keep the roll","Lock in bonus","Even a win busts"][i],Rect2(x+6,y+21,166,26),14,WHITE)
	if live:
		s.surface_label_centered_plain("Nudge +%d Heat"%int(state.get("slot_nudge_heat",0)),Rect2(x,307,178,23),14,GOLD)
		s.surface_label_centered_plain("Miss +%d Heat"%int(state.get("slot_nudge_miss_heat",0)),Rect2(x,331,178,23),14,RED)
	else:
		var heat := int(hit.get("heat",0))
		var fee := -int(hit.get("security_cost",0))
		var note := "No nudge" if hit.is_empty() else "Coin caught" if win else "Too early" if hit.early else "Too late"
		s.surface_label_centered_plain(note,Rect2(x,307,178,23),14,GOLD if win else RED)
		var cost := "Security " + Text.format_currency_amount(cab.currency,fee,true) + "  " if fee > 0 else ""
		s.surface_label_centered_plain(cost+"+%d Heat"%heat,Rect2(x,331,178,23),14,WHITE)
	# Visitors can occupy the left side. Keep the cue above the key.
	cab.meter(s,Rect2(107,378,184,46),"BANK",Text.format_currency_amount(cab.currency,int(state.bankroll),true),WHITE)
	cab.meter(s,Rect2(296,378,153,46),"BET",Text.format_currency_amount(cab.currency,int(state.slot_selected_bet),true),WHITE)
	cab.inset(s,Rect2(472,378,381,46))
	var text := "Nudge when the whole coin is visible"
	if live and win:
		text = "NOW!   Nudge!"
	elif not live:
		text = Token.feedback(hit) if not hit.is_empty() else "It landed! Natural bonus." if win else "The spring pulled it back."
	s.surface_label_centered_plain(text,Rect2(475,378,375,46),20 if win else 16,GOLD if win else WHITE if live else RED)
	if live:
		s.surface_label_centered_plain("Let it ride to keep your spin",Rect2(106,456,346,60),17,WHITE)
		cab.key(s,Rect2(505,456,356,60),"NUDGE NOW" if win else "NUDGE","","slot_nudge",0,GOLD if win else Cabinet.STEEL.lightened(0.25),true,true)
	else:
		var prize := "BUFFALO BONUS" if cab.buffalo else "PINBALL BONUS"
		var loss := "NATURAL WIN LOST" if hit.get("busted",false) else "BUST"
		s.surface_label_centered_plain("LET IT RIDE" if hit.is_empty() else "NUDGE",Rect2(106,456,346,60),17,WHITE)
		s.surface_label_centered_plain(prize if win else loss,Rect2(505,456,356,60),22,GOLD if win else RED)


static func _spring(s, anchor: Vector2, hook: Vector2, lip: float) -> void:
	var line := PackedVector2Array()
	for i in 49:
		var f := i/48.0
		var p := anchor.lerp(hook,f)+Vector2(sin(f*TAU*5)*6,0)
		p.y = minf(lip,p.y)
		line.append(p)
	s.draw_polyline(line,DARK,7)
	s.draw_polyline(line,Cabinet.STEEL,5)
	s.draw_polyline(line,WHITE,2)
	if hook.y < lip-4:
		s.draw_circle(hook,5,DARK)
		s.draw_circle(hook,4,WHITE)
		s.draw_circle(hook,2,Cabinet.STEEL)


# Cut the actual stamped coin at the lip, including the raised rim and star.
static func _coin(s, p: Vector2, r: float, lip: float, lit: bool) -> void:
	for i in 5:
		var radius := r*float([1.0,0.93,0.83,0.77,0.68][i])
		if p.y-radius >= lip:
			return
		var limit := acos(clampf((p.y-lip)/radius,-1.0,1.0))
		var vertices := PackedVector2Array()
		for k in 49:
			vertices.append(p+Vector2.UP.rotated(lerpf(-limit,limit,k/48.0))*radius)
		var ink: Color = [WHITE if lit else BRASS,GOLD,BRASS,Color("#ffe994"),Color("#ec932d")][i]
		s.draw_colored_polygon(vertices,ink)
	var star := PackedVector2Array()
	for k in 10:
		var q := p+Vector2.UP.rotated(k*TAU/10.0)*r*(0.55 if k%2==0 else 0.26)
		q.y = minf(q.y,lip)
		star.append(q)
	if p.y+r*0.25 < lip:
		s.draw_colored_polygon(star,WHITE if lit else Color("#fff8bd"))
