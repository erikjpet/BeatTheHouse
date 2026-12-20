class_name SlotRenderer
extends RefCounted
## All cabinet surfaces share the same 960 x 540 room camera. Reels and the
## playfield both consume the committed slot projection, never a second RNG.

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const Playfield := preload("res://scripts/games/slots/pinball/pinball_renderer.gd")
const BUFFALO_FEATURE_SPIN_SYMBOLS := ["BUFFALO", "EAGLE", "WOLF", "HORSE", "ELK", "SUNSET", "A", "K", "Q", "J", "10"]
var reels := Rect2(107,103,556,262)
const WHITE := Cabinet.WHITE
const DARK := Cabinet.DARK
const GOLD := Cabinet.GOLD
var cab := Cabinet.new()
var playfield := Playfield.new()


func draw(s, state: Dictionary, definition: Dictionary) -> bool:
	if state.get("surface_renderer","") != "slot_machine":
		return false
	var ms := roundi(s.surface_elapsed("slot_spin")*1000.0)
	if ms < 0:
		ms = int(state.get("slot_spin_elapsed_msec",0))
	var pin := _pinball_takeover_active(state)
	var sig := {} if pin else _draw_signature(state,ms)
	var lit := pin or (bool(sig.get("result_reveal_ready",false)) and int(state.get("slot_payout",0)) > 0)
	cab.prepare(state,lit)
	cab.art.configure(definition,cab.model)
	var left_paytable := cab.model in [2,3,4]
	reels = Rect2(297 if left_paytable else 107,103,556,262)
	if cab.edition==0:
		reels = reels.grow_individual(0,-44,0,-44)
	cab.shell(s,pin)
	if state.get("slot_bonus_recovery_required",false):
		s.surface_label_centered("SAVED BONUS",Rect2(135,168,690,48),24,GOLD)
		s.surface_label_centered(str(state.get("slot_bonus_recovery_message","")),Rect2(135,226,690,84),16,WHITE)
	elif pin:
		playfield.draw(s,cab,state.slot_active_bonus)
	else:
		var active: Dictionary = state.get("slot_active_bonus",{}) if state.get("slot_active_bonus_active",false) else {}
		var wheel: bool = active.get("mode","")=="wheel"
		if wheel:
			_trophies(s,active)
		else:
			_drums(s,state,definition,ms,sig)
		_lightbox(s,state,active,sig)
		_console(s,state,active,sig)
		_celebrate(s,ms,state,sig)
		var chain_ms := roundi(s.surface_elapsed("slot_nudge_chain")*1000.0)
		if chain_ms <= 0 or chain_ms > 900000:
			chain_ms = int(state.get("slot_nudge_chain_elapsed_msec",0))
		_draw_nudge_chain_overlay(s,state,{"reel_window":{"x":reels.position.x,"y":reels.position.y,"w":reels.size.x,"h":reels.size.y}},cab.main,cab.second,GOLD,chain_ms)
	return true


func _amount(value: int) -> String:
	return PlayerTextScript.format_currency_amount(cab.currency,value,true)


func _lightbox(s, state: Dictionary, active: Dictionary, sig: Dictionary) -> void:
	var x := 676 if reels.position.x<200 else 106
	var bet := int(state.get("slot_selected_bet",2))
	var ready := bool(sig.result_reveal_ready)
	var payout := int(state.get("slot_payout",0))
	var net := int(state.get("slot_net",0))
	var row := Rect2(x,99,178,267)
	cab.inset(s,row)
	var grand := int(state.get("slot_buffalo_grand_prize",0))
	var classic := cab.edition==0
	var badge := str(cab.MODELS[cab.model][5])
	var jackpot := cab.buffalo and not classic and grand>0
	var text := "GRAND JACKPOT" if jackpot else badge
	s.surface_label_centered_plain(text,Rect2(x+7,106,164,20),14,GOLD)
	for i in 12:
		cab.lamp(s,Vector2(x+12+i*14,132),2.1,GOLD,0.53+0.46*sin(cab.clock*6+i))
	var trigger := "GOLD_TOKEN" if cab.buffalo else "PINBALL"
	var bonus := "FREE SPINS" if cab.buffalo else "PINBALL"
	if jackpot:
		s.surface_label_centered_plain(_amount(grand),Rect2(x+6,135,166,36),26,GOLD)
	else:
		cab.art.draw(s,"BUFFALO" if cab.buffalo else ["BUMPER","BALL","SPINNER"][cab.edition],Rect2(x+57,137,64,55),row)
	if active.is_empty():
		var y := 173 if jackpot else 194
		_rule(s,x,y,trigger,3,bonus,cab.second)
		_rule(s,x,y+51,"10" if cab.buffalo else "CHERRY",int(state.slot_reel_count) if cab.buffalo else 3,"BET + 1",GOLD)
		var hint := "3 across" if classic else "Match from left"
		if cab.buffalo and not classic:
			hint = "8 gold = Coin Link"
		s.surface_label_centered_plain(hint,Rect2(x+4,303,170,24),14,WHITE)
		s.surface_label_centered_plain("Center line pays" if classic else "Fill for Grand" if cab.buffalo else "Wilds substitute",Rect2(x+4,328,170,23),13,cab.second)
	else:
		var link: bool = active.get("mode","")=="hold_and_spin"
		var wheel: bool = active.get("mode","")=="wheel"
		var title := "PICK ONE" if wheel else "COIN LINK" if link else "FREE SPINS"
		s.surface_label_centered_plain(title,Rect2(x+4,198,170,30),19,cab.second)
		if not wheel:
			var count := int(active.get("remaining_steps",0))
			s.surface_label_centered_plain("%d LEFT"%count,Rect2(x+4,235,170,35),26,GOLD)
			var goal := int(state.slot_row_count)*int(state.slot_reel_count) if link else maxi(1,int(active.get("retrigger_threshold",3)))
			var have := int(sig.buffalo_main_board_payload.get("visible_lock_count",0)) if link else int(active.get("coins_since_retrigger",0))
			var progress := float(have)/maxi(1,goal)
			var can_extend := int(active.get("total_steps",0))+int(active.get("retrigger_grant",8))<=int(active.get("max_total_steps",80))
			var objective := "%d / %d to Grand"%[have,goal] if link else "%d / %d gold"%[have,goal]
			var reward := "Coin resets to 3" if link else "+%d free spins"%int(active.get("retrigger_grant",8)) if can_extend else "Spin limit reached"
			s.surface_label_centered_plain(objective,Rect2(x+4,274,170,22),14,WHITE)
			s.draw_rect(Rect2(x+16,305,146,10),DARK)
			s.draw_rect(Rect2(x+16,305,146*clampf(progress,0,1),10),GOLD)
			s.surface_label_centered_plain(reward,Rect2(x+4,324,170,23),13,cab.second)
		else:
			cab.art.draw(s,"BUFFALO",Rect2(x+46,236,86,84),row)
	cab.meter(s,Rect2(106,378,138,48),"BANK",_amount(int(state.get("bankroll",0))),WHITE)
	cab.meter(s,Rect2(250,378,92,48),"BET",_amount(bet),cab.second)
	cab.meter(s,Rect2(690,378,164,48),"WON" if active.is_empty() else "BONUS",_amount(int(sig.visible_payout) if active.is_empty() else int(state.get("slot_bonus_total",0))),GOLD)
	var msg := "Pull or spin" if classic else "Choose a bet and spin"
	var color := WHITE
	if not active.is_empty():
		msg = "Pick a trophy" if active.mode=="wheel" else "No bet needed"
		color = GOLD
	elif not ready:
		msg = "Reels spinning"
	elif state.get("slot_nudge_available",false):
		msg = "Time a nudge for the gold"
		color = cab.main
	elif state.get("slot_bonus_trigger_reveal_pending",false):
		msg = bonus+"  BONUS"
		color = GOLD
	elif int(state.get("slot_free_spins",0))>0:
		msg = "%d free spins left"%int(state.slot_free_spins)
	elif payout>0:
		msg = "BET BACK  +1" if state.get("slot_outcome_id","")=="replay" and net==1 else "WIN  "+_amount(payout)
		if str(state.get("slot_celebration_tier","")).contains("jackpot"):
			msg = "JACKPOT  "+_amount(payout)
		elif net>0 and net!=1:
			msg += "   +%d"%net
		color = GOLD
	elif bet > int(state.get("bankroll",0)):
		msg = "Lower your bet"
	elif int(state.get("slot_spin_count",0))>0:
		msg = "No win this spin"
	s.surface_label_centered_plain(msg,Rect2(348,380,336,44),18,color)


func _rule(s, x: int, y: int, symbol: String, count: int, label: String, color: Color) -> void:
	var r := Rect2(x+6,y,166,47)
	s.draw_rect(r,Color(DARK,0.64))
	cab.art.draw(s,symbol,Rect2(x+8,y+4,40,39),r)
	s.surface_label_centered_plain("x%d"%count,Rect2(x+45,y+2,25,43),15,WHITE)
	s.surface_label_centered_plain(label,Rect2(x+71,y+2,99,43),13,color)


func _console(s, state: Dictionary, active: Dictionary, sig: Dictionary) -> void:
	if _handpay_acknowledgement_available(state):
		cab.key(s,Rect2(331,456,298,60),"CALL ATTENDANT","","slot_handpay_acknowledge",0,GOLD,true,true)
		return
	var ready: bool = bool(sig.result_reveal_ready) and not state.get("slot_bonus_trigger_reveal_pending",false)
	if not active.is_empty():
		if active.mode=="wheel":
			for i in 3:
				var option: Dictionary = active.choices[i]
				cab.key(s,Rect2(96+i*260,456,248,60),str(option.label).to_upper(),"",["slot_bonus_left","slot_bonus_launch","slot_bonus_right"][i],0,cab.second,true)
		else:
			s.surface_label_centered_plain("BONUS   /   %d REMAINING"%int(active.remaining_steps),Rect2(105,464,432,40),19,GOLD)
			cab.key(s,Rect2(545,456,302,60),"RESPIN" if active.mode=="hold_and_spin" else "FREE SPIN","","slot_bonus_launch",0,cab.second,ready,true)
		return
	var options: Array = state.get("slot_bet_options",[])
	var auto := bool(state.get("slot_autoplay_active",false))
	var nudge := bool(state.get("slot_nudge_available",false))
	var span := 411.0/maxi(1,options.size())
	for i in options.size():
		var item: Dictionary = options[i]
		var selected: bool = item.id==state.get("slot_selected_bet_id","")
		cab.key(s,Rect2(79+i*span,456,span-4,60),_amount(int(item.total_credits)),"BET" if selected else "","slot_bet",i,cab.second if selected else cab.rim,ready and not auto,selected)
	cab.key(s,Rect2(496,456,111,60),"STOP" if auto else "AUTO","","slot_auto_toggle",0,Cabinet.RED if auto else cab.main,ready or auto)
	if nudge:
		cab.key(s,Rect2(613,456,110,60),"NUDGE","CHEAT","slot_nudge",0,Cabinet.RED,true,true)
	var start := 729 if nudge else 614
	var free := int(state.get("slot_free_spins",0))>0
	var can_spin := ready and not auto and (free or int(state.bankroll)>=int(state.slot_selected_bet))
	cab.key(s,Rect2(start,456,881-start,60),"FREE SPIN" if free else "SPIN","","slot_spin",0,GOLD,can_spin,true)
	if cab.edition==0:
		cab.handle(s,float(state.get("slot_handle_distance",0)),can_spin)


func _trophies(s, active: Dictionary) -> void:
	s.surface_label_centered_plain("CHOOSE YOUR BONUS",Rect2(114,114,536,44),24,GOLD)
	for i in 3:
		var choice: Dictionary = active.choices[i]
		var r := Rect2(119+i*180,174,163,164)
		var action: String = ["slot_bonus_left","slot_bonus_launch","slot_bonus_right"][i]
		var icon: String = {"free_games":"SUNSET","hold_and_spin":"GOLD_TOKEN","jackpot_boost":"BUFFALO"}[choice.route]
		cab.inset(s,r)
		if s.surface_region_hovered(action,0):
			s.draw_rect(r.grow(3),WHITE,false,3)
		cab.art.draw(s,icon,Rect2(r.position+Vector2(24,9+4*sin(cab.clock*4+i)),Vector2(115,110)),r)
		s.surface_label_centered_plain(str(choice.label),Rect2(r.position+Vector2(5,127),Vector2(153,30)),16,GOLD)
		s.surface_add_exact_hit(r,action,0)


func _drums(s, state: Dictionary, definition: Dictionary, ms: int, sig: Dictionary) -> void:
	var cols := int(state.get("slot_reel_count",3))
	var rows := int(state.get("slot_row_count",1))
	var single := rows==1
	var gap := 4.0
	var w := (reels.size.x-gap*(cols+1))/cols
	var h := (reels.size.y-gap*(rows+1))/rows
	var grid: Array = state.get("slot_grid",[])
	var previous: Array = state.get("slot_previous_grid",[])
	var strips: Array = state.get("slot_reel_strips",[])
	var stops: Array = state.get("slot_reel_stops",[])
	var family: String = state.get("slot_type_id","")
	var cells: Array = state.get("slot_win_cells",[])
	var wins := _win_cell_lookup(cells)
	var show := not wins.is_empty() and bool(sig.result_reveal_ready)
	var board: Dictionary = sig.buffalo_main_board_payload
	if single:
		_classic_trims(s)
	cab.inset(s,reels)
	for col in cols:
		var motion: Dictionary = sig.reel_motion[col] if col<sig.reel_motion.size() else {}
		var phase: String = motion.get("phase","settled")
		var offset := float(motion.get("scroll_cells",0.0))
		var first := floori(offset)
		var x := reels.position.x+gap+col*(w+gap)
		var drum := Rect2(x,reels.position.y+gap,w,reels.size.y-2*gap)
		if single:
			s.draw_rect(drum.grow(2),cab.rim)
		cab.panel(s,drum,DARK,cab.tint.darkened(0.54))
		var start := drum.position.y
		for row in range(-1,rows+2):
			var src := row+first
			var r := Rect2(x,start+(row-(offset-first))*(h+gap),w,h)
			var clip := r.intersection(drum)
			if not clip.has_area():
				continue
			var prior_row := src + int(motion.get("travel",0))
			var old := src<0 and prior_row>=0 and prior_row<rows and not previous.is_empty()
			var source := previous if old else grid
			var index := prior_row if old else src
			var symbol := _visible_symbol(strips,stops,source,col,index,rows,true)
			symbol = _buffalo_display_symbol(family,symbol,source,col,index,true,ms,phase!="settled")
			var hit := show and wins.has(_cell_key(col,row))
			# Roll the whole face around the lip. At rest each cell has
			# exactly its full height, with no adjacent row peeking in.
			var blur := float(motion.get("blur",0.0))
			var pulse := 0.5+0.48*sin(cab.clock*6+col*0.8)
			cab.art.draw_tile(s,symbol,clip,blur,pulse)
			if hit:
				s.draw_rect(clip.grow(-1),GOLD,false,3)
				s.draw_rect(clip.grow(-4),Color(WHITE,0.5+0.48*sin(cab.clock*6)),false,1)
			elif show and board.is_empty():
				s.draw_rect(clip,Color(DARK,0.32))
		for side in [-1,1]:
			var shade := Color(DARK,0.74)
			var depth := 9 if single else 4
			var film := Rect2(x,drum.position.y if side<0 else drum.end.y-depth,w,depth)
			cab.panel(s,film,shade if side<0 else Color(DARK,0.0),shade if side>0 else Color(DARK,0.0))
		if phase=="tease_slow_roll":
			s.draw_rect(drum,GOLD,false,4)
		s.draw_rect(Rect2(x+1,drum.position.y+2,2,drum.size.y-4),Color(WHITE,0.22))
	if single:
		for d in [-1,1]:
			var p := reels.get_center()+Vector2(d*277,0)
			s.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(-18*d,0),p+Vector2(0,13)]),Cabinet.RED)
	if not board.is_empty():
		_draw_buffalo_main_board_overlay(s,definition,reels,Vector2i(cols,rows),Vector2(w,h),gap,ms,cab.main,cab.second,WHITE,board)


func _classic_trims(s) -> void:
	var center := reels.get_center()
	for side in [-1,1]:
		var p := center+Vector2(0,112*side)
		var strip := Rect2(p-Vector2(275,15),Vector2(550,30))
		cab.panel(s,strip,Color("#75392a") if cab.buffalo else Color("#a43629"),DARK)
		s.draw_rect(strip,cab.rim,false,1)
		for i in 21:
			var q := p+Vector2((i-10)*26,0)
			if cab.buffalo:
				s.draw_colored_polygon(PackedVector2Array([q+Vector2.UP*10,q+Vector2.RIGHT*9,q+Vector2.DOWN*10,q+Vector2.LEFT*9]),cab.rim)
				s.draw_circle(q,5,DARK)
			else:
				s.draw_rect(Rect2(q-Vector2(10,8),Vector2(20,16)),DARK)
			cab.lamp(s,q,4.0,GOLD if cab.buffalo or i%2 else cab.main,0.59+0.4*sin(cab.clock*5+side*i*0.81))


func _draw_symbol(s, _definition: Dictionary, _family: String, symbol: String, r: Rect2, moving: bool) -> void:
	s.draw_rect(r,cab.tint.darkened(0.5))
	cab.art.draw_tile(s,symbol,r,0.72 if moving else 0.0,0.0)


func _celebrate(s, ms: int, state: Dictionary, sig: Dictionary) -> void:
	var count := int(sig.particle_count)
	if count<=0 or not bool(sig.result_reveal_ready) or state.get("slot_active_bonus_active",false):
		return
	var t := float(ms-int(state.slot_animation_plan.get("celebration_start_msec",0)))*0.001
	for i in mini(48,count):
		var p := fposmod(t*0.78+float(i)*0.147,1.0)
		var x := reels.position.x+16+posmod(i*73,518)+sin(i+7*p)*8
		var y := reels.position.y+14+p*p*(reels.size.y-28)
		var size := Vector2(4+14*absf(sin(i+t*8)),18)
		if count>=28:
			cab.art.draw(s,"GOLD_TOKEN",Rect2(Vector2(x,y)-size*0.5,size),reels,0.91)
		else:
			cab.lamp(s,Vector2(x,y),2,GOLD,1.0-p)

	if count>=42 and int(state.get("slot_payout",0))>0:
		var title := "JACKPOT" if count>=96 else "MEGA WIN" if count>=64 else "BIG WIN"
		var center := reels.get_center()
		var plate := Rect2(center-Vector2(150,61),Vector2(300,122))
		cab.inset(s,plate)
		for side in [-1,1]:
			for i in 11:
				cab.lamp(s,center+Vector2((i-5)*26,side*52),3.2,GOLD,0.6+0.4*sin(t*10+i))
		s.surface_label_centered_plain(title,Rect2(center-Vector2(144,44),Vector2(288,36)),23,cab.second)
		s.surface_label_centered_plain(_amount(int(state.slot_payout)),Rect2(center-Vector2(144,7),Vector2(288,46)),32,GOLD)


# Integrate a ramp, cruise, and coast to zero. Each section has matching
# position and velocity at the join, including the longer tease coast.
func _reel_motion(entry: Dictionary, time_msec: int) -> Dictionary:
	var t := float(maxi(0, time_msec)) / 1000.0
	var reel_index := int(entry.get("reel", 0))
	var spin_up_end := maxf(0.01, float(entry.get("spin_up_end", 0.16)))
	var decel_start := maxf(spin_up_end, float(entry.get("decel_start", spin_up_end + 0.2)))
	var stop_time := maxf(decel_start + 0.01, float(entry.get("stop_time", decel_start + 0.3)))
	var settle_end := maxf(stop_time + 0.01, float(entry.get("settle_end", stop_time + 0.2)))
	var tease := bool(entry.get("tease", false))
	var power := 3.3 if tease else 2.0
	var coast := stop_time-decel_start
	var norm := decel_start-0.5*spin_up_end+coast/power
	var travel := maxf(6.0,roundf(norm*(13.0+float(reel_index%2))))
	var speed := travel/norm
	var phase := "settled"
	var scroll_cells := 0.0
	var blur := 0.0
	var bounce := 0.0
	if t < spin_up_end:
		phase = "spin_up"
		scroll_cells = t*t*speed/(2.0*spin_up_end)-travel
		blur = 0.73*t/spin_up_end
	elif t < decel_start:
		phase = "spin"
		scroll_cells = (t-0.5*spin_up_end)*speed-travel
		blur = 0.73
	elif t < stop_time:
		phase = "tease_slow_roll" if tease else "decel"
		var remaining := (stop_time-t)/coast
		scroll_cells = -speed*coast/power*pow(remaining,power)
		blur = 0.73*pow(remaining,power-1.0)
	elif t < settle_end:
		phase = "settle"
		var p := (t-stop_time)/(settle_end-stop_time)
		bounce = sin(PI*p)*(1.0-p)*0.16
		scroll_cells = bounce
	return {"reel":reel_index,"phase":phase,"travel":int(travel),"scroll_cells":scroll_cells,"blur":blur,"bounce":bounce,"tease":tease}


func _draw_signature(surface_state: Dictionary, time_msec: int) -> Dictionary:
	var active_bonus: Dictionary = _read_dict(surface_state.get("slot_active_bonus", {}))
	var plan: Dictionary = _read_dict(surface_state.get("slot_animation_plan", {}))
	var reel_motion: Array = []
	for entry_value in _read_array(surface_state.get("slot_reel_timeline", [])):
		reel_motion.append(_reel_motion(_read_dict(entry_value), time_msec))
	var tier := str(surface_state.get("slot_celebration_tier", plan.get("celebration_tier", "none")))
	var reveal_ready := _result_reveal_ready(surface_state, time_msec)
	var buffalo_board_payload: Dictionary = {}
	if str(active_bonus.get("family", surface_state.get("slot_type_id", ""))) == "buffalo" \
			and not active_bonus.is_empty() \
			and bool(surface_state.get("slot_active_bonus_active", false)):
		buffalo_board_payload = _buffalo_main_board_payload(surface_state, time_msec)
	return {
		"reel_motion": reel_motion,
		"result_reveal_ready": reveal_ready,
		"buffalo_main_board_payload": buffalo_board_payload,
		"particle_count": _particle_count_for_tier(tier, time_msec, plan),
		"visible_payout": int(surface_state.get("slot_payout" if reveal_ready else "slot_previous_payout",0)),
	}


func _draw_nudge_chain_overlay(surface, state: Dictionary, skin: Dictionary, accent: Color, light: Color, trim: Color, time_msec: int) -> void:
	if not bool(state.get("slot_nudge_chain_active", false)):
		return
	var chain: Dictionary = _read_dict(state.get("slot_nudge_chain", {}))
	if chain.is_empty():
		return
	var coins: Array = _read_array(chain.get("coins", state.get("slot_nudge_chain_coins", [])))
	if coins.is_empty():
		return
	var rect := _rect_from_dict(skin.get("reel_window", {}))
	var row_count := maxi(1, int(state.get("slot_row_count", 1)))
	var gap := maxf(4.0, minf(rect.size.x, rect.size.y) * 0.026)
	var cell_h := (rect.size.y - gap * float(row_count + 1)) / float(row_count)
	var active_index := clampi(int(chain.get("active_index", state.get("slot_nudge_chain_active_index", 0))), 0, maxi(0, coins.size() - 1))
	var collected_count := maxi(0, int(chain.get("collected_count", state.get("slot_nudge_chain_collected_count", 0))))
	var banked := maxi(0, int(chain.get("banked_payout", state.get("slot_nudge_chain_banked_payout", 0))))
	var window: Dictionary = _read_dict(chain.get("active_window_msec", state.get("slot_nudge_tease_window_msec", {})))
	for coin_value in coins:
		var coin: Dictionary = _read_dict(coin_value)
		var coin_index := int(coin.get("index", 0))
		var row := clampi(int(coin.get("row", coin_index)), 0, row_count - 1)
		var row_center_y := rect.position.y + gap + float(row) * (cell_h + gap) + cell_h * 0.5
		var radius := clampf(cell_h * 0.24, 7.0, 20.0)
		var phase: Dictionary = _nudge_chain_coin_phase(chain, coin, time_msec)
		var peek := float(phase.get("peek_amount", 0.0))
		var side := str(coin.get("side", "left"))
		var active := coin_index == active_index
		var collected := bool(coin.get("collected", false))
		var edge_x := rect.position.x if side == "left" else rect.end.x
		var x := edge_x - radius * 0.88 + peek * radius * 2.2 if side == "left" else edge_x + radius * 0.88 - peek * radius * 2.2
		var center := Vector2(x, row_center_y)
		var coin_color := trim if not collected else Color("#f8fafc")
		var coin_alpha := 0.30 if int(coin.get("ready_msec", -1)) < 0 and not collected else 0.78
		if active:
			var distance := absi(time_msec - int(window.get("perfect", time_msec)))
			var good_width := maxi(1, int(chain.get("skill_good_msec", chain.get("skill_close_msec", 210))))
			var zone_power := 1.0 - clampf(float(distance) / float(good_width), 0.0, 1.0)
			var zone_rect := Rect2(Vector2(rect.position.x - radius * 1.35, row_center_y - radius * 1.55), Vector2(radius * 3.2, radius * 3.1)) if side == "left" else Rect2(Vector2(rect.end.x - radius * 1.85, row_center_y - radius * 1.55), Vector2(radius * 3.2, radius * 3.1))
			surface.draw_rect(zone_rect, Color(trim.r, trim.g, trim.b, 0.14 + zone_power * 0.30), false, 3)
			surface.draw_rect(zone_rect.grow(5.0), Color(accent.r, accent.g, accent.b, 0.08 + zone_power * 0.18), false, 2)
			surface.draw_line(Vector2(edge_x, row_center_y), Vector2(center.x, center.y), Color(light.r, light.g, light.b, 0.30 + zone_power * 0.38), 3)
		surface.draw_circle(center + Vector2(2, 3), radius + 1.0, Color(0.0, 0.0, 0.0, 0.36))
		surface.draw_circle(center, radius, Color(coin_color.r, coin_color.g, coin_color.b, coin_alpha))
		surface.draw_circle(center + Vector2(-radius * 0.32, -radius * 0.30), radius * 0.34, Color(1.0, 1.0, 1.0, 0.50))
		surface.draw_circle(center, radius * 0.72, Color(accent.r, accent.g, accent.b, 0.26), false, 2)
		if active:
			surface.draw_circle(center, radius + 5.0 + peek * 3.0, Color(light.r, light.g, light.b, 0.26 + peek * 0.30), false, 2)
		if collected:
			surface.surface_label_centered("OK", Rect2(center - Vector2(radius, radius * 0.55), Vector2(radius * 2.0, radius * 1.1)), 8, Color("#091017"))
	var banner := Rect2(rect.position + Vector2(10, -34), Vector2(minf(rect.size.x - 20, 330), 26))
	surface.draw_rect(banner, Color(0.0, 0.0, 0.0, 0.58))
	surface.draw_rect(banner, Color(trim.r, trim.g, trim.b, 0.24), false, 1)
	var label := "CHAIN %d/%d  BANK %s" % [collected_count, coins.size(), _amount(banked)]
	var last_grade := str(chain.get("last_grade", state.get("slot_nudge_chain_last_grade", "")))
	if last_grade == "perfect":
		label = "PERFECT  " + label
	elif last_grade == "good":
		label = "GOOD  " + label
	surface.surface_label(label.left(34), banner.position + Vector2(10, 18), 12, trim if last_grade != "perfect" else light)
	if last_grade == "perfect" or last_grade == "good":
		var burst_count := 8 + collected_count * 3
		var burst_center := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.12)
		for i in range(burst_count):
			var angle := float(i) * TAU / float(maxi(1, burst_count)) + float(time_msec) * 0.004
			var dist := 20.0 + float(i % 4) * 8.0
			surface.draw_circle(burst_center + Vector2(cos(angle), sin(angle)) * dist, 2.0 + float(i % 3), Color(light.r, light.g, light.b, 0.18))


func _draw_buffalo_main_board_overlay(surface, definition: Dictionary, reel_rect: Rect2,
		reel_layout: Vector2i, cell_size: Vector2, gap: float, time_msec: int,
		accent: Color, light: Color, glass: Color, payload: Dictionary) -> void:
	var reel_count := reel_layout.x
	var row_count := reel_layout.y
	var cell_w := cell_size.x
	var cell_h := cell_size.y
	var coins: Array = _read_array(payload.get("coins", []))
	var coin_lookup: Dictionary = {}
	for coin_value in coins:
		var coin: Dictionary = _read_dict(coin_value)
		coin_lookup[_cell_key(int(coin.get("reel", -1)), int(coin.get("row", -1)))] = true
	if bool(payload.get("unlocked_spin_active", false)):
		for reel_index in range(reel_count):
			for row_index in range(row_count):
				var key := _cell_key(reel_index, row_index)
				if bool(coin_lookup.get(key, false)):
					continue
				var cell_rect := _reel_cell_rect(reel_rect, reel_index, row_index, gap, cell_w, cell_h)
				var spin_symbol := _buffalo_feature_spin_symbol(reel_index, row_index, time_msec)
				_draw_symbol(surface, definition, "buffalo", spin_symbol, cell_rect.grow(-5), true)
				var shimmer := 0.10 + 0.06 * sin(float(time_msec + reel_index * 91 + row_index * 37) * 0.014)
				surface.draw_rect(cell_rect.grow(-3), Color(light.r, light.g, light.b, shimmer))
				var sweep_y := cell_rect.position.y + fposmod(float(time_msec) * 0.11 + float(reel_index * 17 + row_index * 9), maxf(1.0, cell_rect.size.y))
				surface.draw_line(Vector2(cell_rect.position.x + 6, sweep_y), Vector2(cell_rect.end.x - 6, sweep_y - 10), Color(glass.r, glass.g, glass.b, 0.28), 2)
	for coin_value in coins:
		var coin: Dictionary = _read_dict(coin_value)
		var reel := int(coin.get("reel", -1))
		var row := int(coin.get("row", -1))
		if reel < 0 or reel >= reel_count or row < 0 or row >= row_count:
			continue
		var cell_rect := _reel_cell_rect(reel_rect, reel, row, gap, cell_w, cell_h)
		surface.draw_rect(cell_rect.grow(1), Color("#130907"))
		surface.draw_rect(cell_rect.grow(1), Color(glass.r, glass.g, glass.b, 0.22), false, 1)
		var revealed := bool(coin.get("revealed", true))
		var slam := bool(coin.get("recent", false)) or bool(coin.get("just_revealed", false))
		_draw_buffalo_coin_cell(surface, cell_rect.grow(-2), coin, true, slam, accent, light, Color("#f5bd35"), revealed)


func _buffalo_display_symbol(family: String, symbol: String, grid: Array, reel_index: int, row_index: int, landing_slot: bool, time_msec: int, moving: bool = false) -> String:
	if family != "buffalo" or symbol != "GOLD_TOKEN":
		return symbol
	if _buffalo_gold_symbol_is_intentional(grid, reel_index, row_index, landing_slot):
		return symbol
	return _buffalo_feature_spin_symbol(reel_index, row_index, time_msec) if moving else _buffalo_static_open_symbol(reel_index, row_index)


func _visible_symbol(strips: Array, stops: Array, grid: Array, reel_index: int, row_index: int, row_count: int, landing_slot: bool) -> String:
	if landing_slot and row_index >= 0 and row_index < row_count:
		if reel_index >= 0 and reel_index < grid.size() and typeof(grid[reel_index]) == TYPE_ARRAY:
			var column: Array = grid[reel_index] as Array
			if row_index < column.size():
				return str(column[row_index])
	var strip: Array = _strip_for_reel(strips, reel_index)
	if strip.is_empty():
		return "BLANK"
	var stop := int(stops[reel_index]) if reel_index >= 0 and reel_index < stops.size() else 0
	return str(strip[posmod(stop + row_index, strip.size())])


func _win_cell_lookup(cells: Array) -> Dictionary:
	var result: Dictionary = {}
	for cell_value in cells:
		var cell: Dictionary = _read_dict(cell_value)
		result[_cell_key(int(cell.get("reel", 0)), int(cell.get("row", 0)))] = true
	return result


func _pinball_takeover_active(state: Dictionary) -> bool:
	if bool(state.get("slot_bonus_recovery_required", false)):
		return false
	var active: Dictionary = _read_dict(state.get("slot_active_bonus", {}))
	if active.is_empty() or not bool(active.get("active", false)):
		return false
	return str(active.get("family", state.get("slot_type_id", ""))) == "pinball"


func _handpay_acknowledgement_available(state: Dictionary) -> bool:
	var projection: Dictionary = state.get("ritual_projection", {}) if typeof(state.get("ritual_projection", {})) == TYPE_DICTIONARY else {}
	return bool(projection.get("acknowledgement_available", false))


func _read_array(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return value


func _read_dict(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value


func _result_reveal_ready(state: Dictionary, time_msec: int) -> bool:
	if str(state.get("slot_animation_id", "")).is_empty():
		return true
	var timeline: Array = _read_array(state.get("slot_reel_timeline", []))
	if timeline.is_empty():
		return true
	var last_settle_sec := 0.0
	for entry_value in timeline:
		var entry: Dictionary = _read_dict(entry_value)
		last_settle_sec = maxf(last_settle_sec, float(entry.get("settle_end", entry.get("stop_time", 0.0))))
	var reveal_msec := int(ceil(last_settle_sec * 1000.0)) + 180
	return time_msec >= reveal_msec


func _buffalo_main_board_payload(state: Dictionary, time_msec: int) -> Dictionary:
	var active: Dictionary = _read_dict(state.get("slot_active_bonus", {}))
	var mode := str(active.get("mode", ""))
	var reel_count := maxi(1, int(active.get("reel_count", state.get("slot_reel_count", 3))))
	var row_count := maxi(1, int(active.get("row_count", state.get("slot_row_count", 1))))
	var coins: Array = []
	var recent_lookup: Dictionary = {}
	var pending_lock_count := 0
	var recent_lock_count := 0
	if mode == "hold_and_spin":
		for lock_value in _read_array(active.get("last_lock_events", [])):
			var lock_recent: Dictionary = _read_dict(lock_value)
			var recent_cell: Dictionary = _buffalo_lock_cell(lock_recent, row_count)
			recent_lookup[_cell_key(int(recent_cell.get("reel", -1)), int(recent_cell.get("row", -1)))] = true
		for lock_value in _read_array(active.get("locks", [])):
			var lock: Dictionary = _read_dict(lock_value)
			var lock_cell: Dictionary = _buffalo_lock_cell(lock, row_count)
			var reel := int(lock_cell.get("reel", -1))
			var row := int(lock_cell.get("row", -1))
			if reel < 0 or reel >= reel_count or row < 0 or row >= row_count:
				continue
			if not _buffalo_lock_revealed(lock, time_msec):
				pending_lock_count += 1
				continue
			var lock_payload := lock.duplicate(false)
			lock_payload["reel"] = reel
			lock_payload["row"] = row
			lock_payload["symbol"] = str(lock_payload.get("symbol", "GOLD_TOKEN"))
			lock_payload["revealed"] = true
			lock_payload["just_revealed"] = _buffalo_lock_just_revealed(lock, time_msec)
			lock_payload["recent"] = bool(recent_lookup.get(_cell_key(reel, row), false))
			if bool(lock_payload.get("recent", false)) or bool(lock_payload.get("just_revealed", false)):
				recent_lock_count += 1
			coins.append(lock_payload)
	else:
		for coin_value in _read_array(active.get("last_collected_coins", [])):
			var recent_coin: Dictionary = _read_dict(coin_value)
			recent_lookup[_cell_key(int(recent_coin.get("reel", -1)), int(recent_coin.get("row", -1)))] = true
		var reveal_lookup: Dictionary = _buffalo_coin_reveal_lookup(active, time_msec)
		var coin_source: Array = _read_array(active.get("collected_coins", []))
		if coin_source.is_empty() and not reveal_lookup.is_empty():
			coin_source = reveal_lookup.values()
		for coin_value in coin_source:
			var coin: Dictionary = _read_dict(coin_value)
			var reel := int(coin.get("reel", -1))
			var row := int(coin.get("row", -1))
			if reel < 0 or reel >= reel_count or row < 0 or row >= row_count:
				continue
			var key := _cell_key(reel, row)
			var reveal: Dictionary = _read_dict(reveal_lookup.get(key, {}))
			# Write presentation fields only into owned projections.
			coin = reveal if not reveal.is_empty() else coin.duplicate(false)
			coin["symbol"] = "GOLD_TOKEN"
			coin["recent"] = bool(recent_lookup.get(key, false))
			coins.append(coin)
	var value_count := 0
	var bump_active := false
	for coin_value in coins:
		var coin: Dictionary = _read_dict(coin_value)
		if int(coin.get("value", 0)) > 0 and bool(coin.get("revealed", true)):
			value_count += 1
		if bool(coin.get("recent", false)) or bool(coin.get("just_revealed", false)):
			bump_active = true
	var mode_has_respin := mode == "hold_and_spin" or mode == "free_games"
	var cell_capacity := reel_count * row_count
	var unlocked_cell_count := maxi(0, cell_capacity - coins.size())
	var reels_spinning := _slot_reels_spinning(state, time_msec)
	var unlocked_spin_active := mode_has_respin and reels_spinning and _buffalo_stampede_phase(time_msec, active) != "celebration" and unlocked_cell_count > 0
	return {
		"coins": coins,
		"value_count": value_count,
		"cell_capacity": cell_capacity,
		"unlocked_cell_count": unlocked_cell_count,
		"visible_lock_count": coins.size(),
		"pending_lock_count": pending_lock_count,
		"recent_lock_count": recent_lock_count,
		"bump_active": bump_active,
		"unlocked_spin_active": unlocked_spin_active,
		"reels_spinning": reels_spinning,
	}


func _particle_count_for_tier(tier: String, time_msec: int, plan: Dictionary) -> int:
	if tier == "none" or tier == "tease":
		return 0
	var start_msec := int(plan.get("celebration_start_msec", 0))
	var duration_msec := maxi(1, int(plan.get("celebration_duration_msec", 0)))
	if time_msec < start_msec or time_msec > start_msec + duration_msec:
		return 0
	match tier:
		"jackpot":
			return 96
		"mega":
			return 64
		"big":
			return 42
		"feature":
			return 28
		"line":
			return 18
		_:
			return 0


func _rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var dict: Dictionary = value
	return Rect2(Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0))), Vector2(float(dict.get("w", 0.0)), float(dict.get("h", 0.0))))


func _nudge_chain_coin_phase(chain: Dictionary, coin: Dictionary, time_msec: int) -> Dictionary:
	var ready_msec := int(coin.get("ready_msec", -1))
	if ready_msec < 0:
		return {"peek_amount": 0.08, "cycle_elapsed_msec": 0, "apex_msec": -1}
	var cycle := maxi(1, int(chain.get("peek_cycle_msec", 1200)))
	var phase_offset := int(coin.get("phase_offset_msec", 0))
	var local := maxi(0, time_msec - ready_msec + phase_offset)
	var cycle_elapsed := posmod(local, cycle)
	var progress := float(cycle_elapsed) / float(cycle)
	var peek := sin(progress * PI)
	return {
		"peek_amount": clampf(peek, 0.0, 1.0),
		"cycle_elapsed_msec": cycle_elapsed,
		"apex_msec": time_msec - cycle_elapsed + cycle / 2,
	}


func _cell_key(reel_index: int, row_index: int) -> String:
	return "%d:%d" % [reel_index, row_index]


func _reel_cell_rect(rect: Rect2, reel: int, row: int, gap: float, cell_w: float, cell_h: float) -> Rect2:
	var x := rect.position.x + gap + float(reel) * (cell_w + gap)
	var y := rect.position.y + gap + float(row) * (cell_h + gap)
	return Rect2(Vector2(x, y), Vector2(cell_w, cell_h))


func _buffalo_feature_spin_symbol(reel_index: int, row_index: int, time_msec: int) -> String:
	var cycle: Array = BUFFALO_FEATURE_SPIN_SYMBOLS
	var strip_offset := reel_index * 3 + row_index
	var step := posmod((time_msec / 72) + strip_offset, cycle.size())
	return str(cycle[step])


func _draw_buffalo_coin_cell(surface, cell_rect: Rect2, coin: Dictionary, has_coin: bool, slam: bool, accent: Color, light: Color, trim: Color, revealed: bool = true) -> void:
	surface.draw_rect(cell_rect, Color(trim.r, trim.g, trim.b, 0.12 if not has_coin else 0.44 + (0.18 if slam else 0.0)))
	surface.draw_rect(cell_rect, Color(light.r, light.g, light.b, 0.32 if has_coin else 0.12), false, 1)
	if not has_coin:
		return
	var center := cell_rect.position + cell_rect.size * 0.5
	var radius := minf(cell_rect.size.x, cell_rect.size.y) * (0.30 if not slam else 0.38)
	if slam:
		surface.draw_rect(cell_rect.grow(5), Color(accent.r, accent.g, accent.b, 0.34), false, 3)
		surface.draw_rect(cell_rect.grow(9), Color(light.r, light.g, light.b, 0.20), false, 2)
	surface.draw_circle(center, radius, trim)
	surface.draw_circle(center + Vector2(-radius * 0.30, -radius * 0.30), radius * 0.36, Color(1.0, 1.0, 1.0, 0.48))
	surface.draw_circle(center, radius * 0.74, Color("#f8c94a"), false, 2)
	var label := _amount(int(coin.get("value",0))) if revealed else "?"
	var label_size := int(clampf(cell_rect.size.y * 0.22, 8.0, 18.0))
	surface.surface_label_centered(label, cell_rect.grow(-2), label_size, Color("#130907"))
	if slam:
		surface.draw_circle(center, minf(cell_rect.size.x, cell_rect.size.y) * 0.58, Color(accent.r, accent.g, accent.b, 0.28), false, 2)


func _buffalo_gold_symbol_is_intentional(grid: Array, reel_index: int, row_index: int, landing_slot: bool) -> bool:
	if not landing_slot:
		return false
	if reel_index < 0 or reel_index >= grid.size() or typeof(grid[reel_index]) != TYPE_ARRAY:
		return false
	var column: Array = grid[reel_index] as Array
	if row_index < 0 or row_index >= column.size():
		return false
	return str(column[row_index]) == "GOLD_TOKEN"


func _buffalo_static_open_symbol(reel_index: int, row_index: int) -> String:
	var cycle: Array = BUFFALO_FEATURE_SPIN_SYMBOLS
	return str(cycle[posmod(reel_index * 3 + row_index, cycle.size())])


func _strip_for_reel(strips: Array, reel_index: int) -> Array:
	if reel_index >= 0 and reel_index < strips.size() and typeof(strips[reel_index]) == TYPE_ARRAY:
		return strips[reel_index] as Array
	return ["BLANK"]


func _buffalo_lock_cell(lock: Dictionary, row_count: int) -> Dictionary:
	if lock.has("reel") and lock.has("row"):
		return {"reel": int(lock.get("reel", -1)), "row": int(lock.get("row", -1))}
	var cell := maxi(0, int(lock.get("cell", 0)))
	var safe_rows := maxi(1, row_count)
	return {"reel": int(cell / safe_rows), "row": cell % safe_rows}


func _buffalo_lock_revealed(lock: Dictionary, time_msec: int) -> bool:
	return time_msec >= int(lock.get("reveal_start_msec", 0))


func _buffalo_lock_just_revealed(lock: Dictionary, time_msec: int) -> bool:
	var start_msec := int(lock.get("reveal_start_msec", 0))
	if start_msec <= 0:
		return false
	var duration_msec := maxi(1, int(lock.get("reveal_duration_msec", 360)))
	return time_msec >= start_msec and time_msec <= start_msec + duration_msec


func _buffalo_coin_reveal_lookup(active: Dictionary, feature_msec: int) -> Dictionary:
	var result: Dictionary = {}
	for reveal_value in _read_array(active.get("coin_reveals", [])):
		var reveal: Dictionary = _read_dict(reveal_value).duplicate(false)
		var key := _cell_key(int(reveal.get("reel", 0)), int(reveal.get("row", 0)))
		var start_msec := int(reveal.get("reveal_start_msec", 0))
		var duration_msec := maxi(1, int(reveal.get("reveal_duration_msec", 320)))
		reveal["revealed"] = feature_msec >= start_msec
		reveal["just_revealed"] = feature_msec >= start_msec and feature_msec <= start_msec + duration_msec
		result[key] = reveal
	return result


func _slot_reels_spinning(state: Dictionary, time_msec: int) -> bool:
	if str(state.get("slot_animation_id", "")).is_empty():
		return false
	var timeline: Array = _read_array(state.get("slot_reel_timeline", []))
	if timeline.is_empty():
		return false
	for entry_value in timeline:
		var motion: Dictionary = _reel_motion(_read_dict(entry_value), time_msec)
		var phase := str(motion.get("phase", "settled"))
		if phase != "settle" and phase != "settled":
			return true
	return false


func _buffalo_stampede_phase(time_msec: int, active: Dictionary) -> String:
	if bool(active.get("complete", false)) or str(active.get("feature_phase", "")) == "celebration":
		return "celebration"
	if time_msec < 900:
		return "transition"
	return "play"
