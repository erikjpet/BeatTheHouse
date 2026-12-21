extends RefCounted
## A spring pin on the cabinet payline. The target moves with the middle
## drum. On a press, the sealed contact replaces the live sample in place.

const Token := preload("res://scripts/games/slots/slot_token.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const DARK := Cabinet.DARK
const WHITE := Cabinet.WHITE
const GOLD := Cabinet.GOLD
const BLUE := Color("#69dfff")
const RED := Cabinet.RED
const TRAVEL := 82.0


static func draw(s, cab: Cabinet, state: Dictionary, reels: Rect2, strike: Dictionary, ms: int) -> void:
	var ready := strike.is_empty()
	var spec: Dictionary = state.get("slot_token", {})
	var hit := Token.grade(spec, int(state.slot_visual_time_msec)) if ready else strike
	var t := -1.0 if ready else ms * 0.001
	var gold: bool = hit.skill_outcome == "perfect"
	var color := GOLD if gold else BLUE if hit.skill_outcome == "close" else RED
	var stake := int(state.slot_selected_bet)
	var cost := Text.format_currency_amount(cab.currency, stake, true)
	var prize := "PINBALL" if not cab.buffalo else "FREE SPINS" if cab.edition == 0 else "BUFFALO BONUS"
	var x := 676 if reels.position.x < 200 else 106
	_paytable(s, cab, x, prize, spec if ready else {}, color)
	if t < Token.RELEASE_SEC:
		_mechanism(s, cab, reels, hit, t, color)
	var prompt := "Press when the pin lines up with the gold center"
	if ready and gold:
		prompt = "NOW!   Hit the center"
	elif not ready:
		prompt = "BULLSEYE   /   " + prize if gold else Token.feedback(hit)
	cab.inset(s, Rect2(107,378,746,46))
	s.surface_label_centered_plain(prompt,Rect2(112,378,736,46),20,WHITE if ready and not gold else color)
	if ready:
		var funded := int(state.bankroll) >= stake
		cab.key(s,Rect2(96,456,205,60),"BACK","","slot_token_cancel",0,cab.rim,true)
		cab.key(s,Rect2(313,456,551,60),("NUDGE NOW  " if gold else "NUDGE  ") + cost,
			"Tap here or on the reels" if funded else "Lower your bet","slot_token_drop",0,GOLD if gold else Cabinet.STEEL.lightened(0.22),funded,gold)
		if funded:
			# The coin also crosses the trim above and below a single-row drum.
			s.surface_add_exact_hit(Rect2(reels.position.x,103,reels.size.x,262),"slot_token_drop",0)
	else:
		cab.meter(s,Rect2(104,461,154,50),"BET",cost,WHITE)
		cab.meter(s,Rect2(702,461,153,50),"NUDGE",str(Token.RELOAD)+" spins",WHITE)
		s.surface_label_centered_plain("CENTER HIT" if gold else "RIM HIT" if color == BLUE else "MISSED", Rect2(267,456,426,60),23,color)


static func _paytable(s, cab: Cabinet, x: int, prize: String, spec: Dictionary, color: Color) -> void:
	var box := Rect2(x,99,178,267)
	cab.inset(s,box)
	s.surface_label_centered_plain("REEL NUDGE",Rect2(x,106,178,25),17,GOLD)
	for i in 3:
		var ink: Color = [GOLD,BLUE,RED][i]
		var y := 137+i*54
		s.draw_rect(Rect2(x+6,y,166,50),Color(ink,0.2 if ink==color else 0.065))
		s.draw_rect(Rect2(x+6,y,4,50),ink)
		s.surface_label_centered_plain(["CENTER","RIM","MISS"][i],Rect2(x+10,y+2,156,21),13,ink)
		s.surface_label_centered_plain([prize,"Bet back","Lose bet"][i],Rect2(x+10,y+21,156,26),15,WHITE)
	if not spec.is_empty():
		s.surface_label_centered_plain("+%d HEAT"%int(spec.heat),Rect2(x,301,178,26),16,WHITE)
		s.surface_label_centered_plain("Miss  +%d HEAT"%int(spec.miss_heat),Rect2(x,328,178,24),14,RED)
	else:
		cab.art.draw(s,"BUFFALO" if cab.buffalo else "PINBALL",Rect2(x+62,302,54,54),box)


static func _mechanism(s, cab: Cabinet, reels: Rect2, hit: Dictionary, t: float, color: Color) -> void:
	var origin := reels.get_center()
	var shrink := 1.0-smoothstep(Token.RELEASE_SEC-0.12,Token.RELEASE_SEC,t)
	var contact := smoothstep(0.0,Token.CONTACT_SEC,t)*(1.0-smoothstep(0.18,0.32,t))
	var pos := float(hit.position)*TRAVEL
	var coin := origin+Vector2(0,pos)
	var aligned: bool = hit.skill_outcome == "perfect"
	s.draw_rect(reels,Color(DARK,0.56*shrink))
	# Brass guide rails and a moving, perforated strip between the reels.
	var track := Rect2(origin-Vector2(58*shrink,130),Vector2(116*shrink,260))
	s.draw_rect(track.grow(4),DARK)
	Cabinet.panel(s,track,cab.tint.lightened(0.08),DARK)
	for side: int in [-1,1]:
		var rail := origin.x+side*54*shrink
		s.draw_rect(Rect2(rail-3,105,6,258),cab.rim)
		s.draw_rect(Rect2(rail-2,105,2,258),GOLD)
		for i in 15:
			var y := 112+fposmod(i*16.0+pos,240.0)
			s.draw_rect(Rect2(rail-side*10-3,y,6,8),DARK)
	var half := float(hit.center)*TRAVEL
	s.draw_rect(Rect2(origin.x-54*shrink,origin.y-half,108*shrink,2*half),Color(GOLD,0.38 if aligned else 0.13))
	for side: int in [-1,1]:
		var line := origin+Vector2(0,side*half)
		s.draw_line(line-Vector2(55,0)*shrink,line+Vector2(55,0)*shrink,GOLD,2)
	# Keep the scored contact point fixed until the pin pulls away.
	_coin(s,coin,hit,shrink)
	# Fixed white sights stay visible even when the coin covers both lines.
	for side: int in [-1,1]:
		var tip := origin+Vector2(side*35*shrink,0)
		var back := tip+Vector2(side*19*shrink,0)
		s.draw_colored_polygon(PackedVector2Array([tip,back+Vector2.UP*11,back+Vector2.DOWN*11]),GOLD if aligned else WHITE)
	_pin(s,cab,origin,shrink,contact,color)
	if t >= Token.CONTACT_SEC and t < 0.32:
		var p := (t-Token.CONTACT_SEC)/(0.32-Token.CONTACT_SEC)
		for i in 10:
			var ray := Vector2.RIGHT.rotated(i*TAU/10.0)
			s.draw_line(origin+ray*(6+50*p),origin+ray*(23+33*p),Color(color,1-p),3)


static func _coin(s, p: Vector2, hit: Dictionary, scale: float) -> void:
	var rim := float(hit.rim)*TRAVEL
	var core := float(hit.center)*TRAVEL
	var edge := maxf(36,rim+7)
	s.draw_circle(p+Vector2(1,4),scale*(edge+2),DARK)
	s.draw_circle(p,scale*edge,Color("#c47828"))
	s.draw_arc(p,scale*(edge-2),-PI,0,24,Color("#fff5ae"),3)
	s.draw_circle(p,scale*(rim+2),DARK)
	s.draw_circle(p,scale*rim,BLUE)
	s.draw_circle(p,scale*maxf(core+2,rim-3),Color("#20689b"))
	s.draw_circle(p,scale*(core+2),DARK)
	s.draw_circle(p,scale*core,GOLD)
	s.draw_circle(p,scale*core*0.64,Color("#ffa62d"))
	s.draw_circle(p,scale*4,WHITE)


static func _pin(s, cab: Cabinet, p: Vector2, scale: float, contact: float, color: Color) -> void:
	var socket := p-Vector2(232,0)
	var tip := p-Vector2(57*(1.0-contact)+115*(1.0-scale),0)
	var shaft := Rect2(socket+Vector2(18,-8),Vector2(tip.x-socket.x-39,16))
	s.draw_rect(shaft.grow(3),DARK)
	Cabinet.panel(s,shaft,WHITE,Cabinet.STEEL)
	s.draw_rect(Rect2(shaft.position+Vector2(0,3),Vector2(shaft.size.x,3)),WHITE)
	var collar := tip-Vector2(24,0)
	for i in 7:
		var q := lerpf(socket.x+30,collar.x-9,float(i)/7.0)
		var a := Vector2(q-4,p.y+14)
		var b := Vector2(q+4,p.y-14)
		s.draw_line(a,b,DARK,8)
		s.draw_line(a,b,cab.rim,5)
		s.draw_line(a,b,GOLD,2)
	Cabinet.panel(s,Rect2(collar-Vector2(6,16),Vector2(12,32)),WHITE,Cabinet.STEEL)
	s.draw_colored_polygon(PackedVector2Array([tip,collar+Vector2.UP*11,collar+Vector2.DOWN*11]),WHITE)
	s.draw_colored_polygon(PackedVector2Array([tip,collar,collar+Vector2.DOWN*11]),Cabinet.STEEL)
	cab.inset(s,Rect2(socket-Vector2(12,24),Vector2(42,48)))
	s.draw_circle(socket+Vector2(9,0),13,DARK)
	s.draw_circle(socket+Vector2(9,0),10,color)
	s.draw_circle(socket+Vector2(7,-3),4,Color(WHITE,0.72))
