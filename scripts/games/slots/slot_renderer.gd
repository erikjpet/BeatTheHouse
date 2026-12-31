class_name SlotRenderer
extends RefCounted
## All cabinet surfaces share the same 960 x 540 room camera. Reels and the
## playfield both consume the committed slot projection, never a second RNG.

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const Token := preload("res://scripts/games/slots/slot_token.gd")
const Nudge := preload("res://scripts/games/slots/slot_nudge_renderer.gd")
const Tray := preload("res://scripts/games/slots/slot_tray.gd")
const Plug := preload("res://scripts/games/slots/slot_plug.gd")
const Flood := preload("res://scripts/games/cheats/coin_flood.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Cabinet := preload("res://scripts/games/slots/slot_cabinet.gd")
const BUFFALO_FEATURE_SPIN_SYMBOLS := ["BUFFALO", "EAGLE", "WOLF", "HORSE", "ELK", "SUNSET", "A", "K", "Q", "J", "10"]
const REEL_GAP := 4.0
var reels := Rect2(107,103,556,262)
const WHITE := Cabinet.WHITE
const DARK := Cabinet.DARK
const GOLD := Cabinet.GOLD
var cab := Cabinet.new()
var playfield


func prepare_pinball() -> void:
	if playfield == null:
		playfield = (load(GameModuleRegistry.PINBALL_RENDERER_PATH) as Script).new()


func draw(s, state: Dictionary, definition: Dictionary) -> bool:
	if state.get("surface_renderer","") != "slot_machine":
		return false
	var ms := roundi(s.surface_elapsed("slot_spin")*1000.0)
	if ms < 0:
		ms = int(s.surface_moving_value("slot_spin_elapsed_msec"))
	var pin := _pinball_takeover_active(state)
	var sig := {} if pin else _draw_signature(state,ms)
	var lit := pin or (bool(sig.get("result_reveal_ready",false)) and int(state.get("slot_payout",0)) > 0)
	cab.prepare(state,lit)
	cab.art.configure(definition,cab.model)
	var left_paytable := cab.model in [2,3,4]
	reels = Rect2(297 if left_paytable else 107,103,556,262)
	if cab.edition==0:
		reels = reels.grow_individual(0,-44,0,-44)
	s.surface_still("shell",func() -> void: cab.shell(s,pin),pin)
	var can_pull := false
	if state.get("slot_bonus_recovery_required",false):
		s.surface_label_centered("SAVED BONUS",Rect2(135,168,690,48),24,GOLD)
		s.surface_label_centered(str(state.get("slot_bonus_recovery_message","")),Rect2(135,226,690,84),16,WHITE)
	elif pin:
		var pinball: Dictionary = state.slot_active_bonus
		prepare_pinball()
		playfield.draw(s,cab,pinball)
		if SlotPresentation.bonus_event(pinball) == "pinball":
			var balls := int(pinball.get("balls_remaining", 0))
			_marquee(s, "PINBALL BONUS", "%d %s" % [balls, "BALL" if balls == 1 else "BALLS"])
		elif pinball.get("visual_replay",false):
			_marquee(s, _win_title(state, "BONUS PAID"), _amount(int(state.slot_payout)))
	else:
		var plan: Dictionary = state.get("slot_animation_plan", {})
		Nudge.apply(sig,state,plan,ms)
		var now := int(s.surface_simulation_time_msec())
		var plug: Dictionary = state.get("slot_plug",{})
		var done: Dictionary = state.get("slot_plug_done",{})
		sig["plug"] = Plug.stage(plug,now)
		sig["band"] = Plug.band(Plug.level(plug,now)) if not plug.is_empty() else -1
		sig["tray"] = _tray(state,plan,done,ms,now) if sig.plug.is_empty() else {}
		if not s.reduce_motion:
			reels.position += Nudge.jolt(sig)
		var active: Dictionary = state.get("slot_active_bonus",{}) if state.get("slot_active_bonus_active",false) else {}
		var wheel: bool = active.get("mode","")=="wheel"
		# The reels and the nudge bell move. Everything around them waits.
		var feature: int = s.surface_state_stamp("slot_active_bonus")
		var ready: bool = sig.result_reveal_ready
		sig["free"] = not active.is_empty() or int(state.get("slot_free_spins", 0)) > 0
		sig["can_spin"] = ready and not state.get("slot_bonus_trigger_reveal_pending", false) \
			and not state.get("slot_autoplay_active", false) and (sig.free or int(state.bankroll) >= int(state.slot_selected_bet))
		can_pull = sig.can_spin and active.is_empty() and plug.is_empty() and not _handpay_acknowledgement_available(state)
		var hit: Dictionary = sig.get("nudge_result",{})
		if wheel:
			s.surface_still("trophies",func() -> void: _trophies(s,active),feature)
		else:
			_drums(s,state,sig,ms)
		s.surface_still("lightbox",func() -> void: _lightbox(s,state,active,sig),
			[feature,ready,state.get("slot_autoplay_active",false),sig.get("listen",false),sig.flash if sig.get("cue",false) else -1.0,hit.get("skill_outcome",""),sig.visible_payout,
			sig.buffalo_main_board_payload.get("visible_lock_count",0),s.surface_state_stamp("slot_bonus_total"),sig.plug,sig.tray.is_empty(),sig.get("encore",false)])
		s.surface_still("console",func() -> void: _console(s,state,active,sig),
			[feature,ready,sig.free,sig.can_spin,state.get("slot_autoplay_active",false),state.get("slot_bonus_trigger_reveal_pending",false),
		sig.get("nudge_live",false),sig.get("listen",false),sig.flash if sig.get("cue",false) else -1.0,hit.get("skill_outcome",""),
			sig.strike_sec if not hit.is_empty() else 0.0,sig.plug,sig.band,sig.tray.is_empty(),state.get("slot_plug_ready",false)])
		if ready or sig.tray.has("plug"):
			_celebrate(s, ms, state, active, sig)
		if not sig.tray.is_empty():
			var tray: Dictionary = sig.tray
			Tray.draw(s,cab,tray.id,tray.tier,tray.age,tray.length,_amount(roundi(int(tray.pay)*Flood.landed(tray.age,Tray.POURS[tray.tier][1]))),s.reduce_motion)
		if active.is_empty():
			var eyes: Array = state.get("slot_eyes",[])
			var busy: bool = sig.get("nudge_live",false) or sig.get("listen",false) or not plug.is_empty()
			if not plug.is_empty():
				Plug.draw(s,plug,state.slot_plug_pays,reels.get_center(),Vector2(reels.position.x+26,reels.end.y+4),now)
				if sig.plug == "charge" and Sight.watching(eyes,now,Plug.KEY):
					s.draw_rect(Plug.KEY.grow_individual(-2,-4,-2,-4),Sight.LASER,false,2)
			Nudge.impact(s,sig,eyes,now)
			Sight.draw(s,eyes,now,1.0 if busy else 0.26)
			if done.has("verdict") and int(done.band) in [0,1,2]:
				if int(done.get("pay", 0)) > 0:
					Sight.stamp(s, done.verdict, Vector2(515, 403), now - int(done.at), 19)
				else:
					Sight.stamp(s,done.verdict,Vector2(reels.get_center().x,reels.position.y+44),now-int(done.at),30)
	# The side lever stays on the cabinet when the console switches to nudge or bonus controls.
	if cab.edition == 0:
		var distance := float(state.get("slot_handle_distance", 0.0)) if can_pull else 0.0
		s.surface_still("handle", func() -> void: cab.handle(s, distance, can_pull), [can_pull, distance])
	return true


# The coin return opens for a large win, or for a machine that thinks it paid one.
func _tray(state: Dictionary, plan: Dictionary, done: Dictionary, ms: int, now: int) -> Dictionary:
	var fresh := now-int(done.get("at",0))
	if int(done.get("pay",0)) > 0 and Tray.open(Plug.TIERS[done.band],fresh,Plug.SHOW_MSEC[done.band]):
		return {"id":"plug:%d"%int(done.at),"tier":Plug.TIERS[done.band],"age":fresh,"length":Plug.SHOW_MSEC[done.band],"pay":done.pay,"plug":true}
	var tier := str(state.get("slot_celebration_tier",plan.get("celebration_tier","none")))
	var age := ms-int(plan.get("celebration_start_msec",0))
	var length := int(plan.get("celebration_duration_msec",0))
	if state.get("slot_active_bonus_active",false) or int(state.get("slot_payout",0)) <= 0 or not Tray.open(tier,age,length):
		return {}
	return {"id":str(state.get("slot_animation_id","")),"tier":tier,"age":age,"length":length,"pay":int(state.slot_payout)}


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
	s.live(func() -> void:
		for i in 12:
			cab.lamp(s,Vector2(x+12+i*14,132),2.1,GOLD,0.53+0.46*sin(cab.clock*6+i)))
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
		if cab.buffalo:
			var left := int(state.get("slot_bonus_limit",45))
			if ready or not state.get("slot_animation_plan",{}).has("spring"):
				hint = "BONUS NEXT SPIN" if left==1 else "Bonus within %d spins"%left
		if sig.get("listen",false):
			hint = "Nudge +%d Heat" % int(state.get("slot_nudge_heat",0))
		s.surface_label_centered_plain(hint,Rect2(x+4,303,170,24),13,WHITE)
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
	if sig.tray.has("plug"):
		return
	if not active.is_empty():
		msg = "Pick a trophy" if active.mode=="wheel" else "Auto   •   No bet needed" if state.get("slot_autoplay_active",false) else "No bet needed"
		match SlotPresentation.bonus_event(active):
			"hold_and_spin":
				msg = "Lock a coin to reset to 3 respins"
			"free_games":
				msg = "Collect %d gold to add %d spins" % [int(active.get("retrigger_threshold",3)), int(active.get("retrigger_grant",8))]
		color = GOLD
	elif sig.get("listen",false):
		if sig.cue:
			var center := Vector2(516,402)
			for side in [-1,1]:
				for i in 5:
					cab.lamp(s,center+Vector2(side*(61+i*19),0),6,GOLD,clampf(1.0-sig.flash+i*0.14,0.0,1.0))
			s.surface_label_centered_plain("NOW!",Rect2(348,380,336,44),27,GOLD)
			return
		msg = "A miss can bust a win"
	elif not sig.get("nudge_result",{}).is_empty():
		var hit: Dictionary = sig.nudge_result
		if hit.skill_outcome=="perfect":
			msg = "BONUS UNLOCKED" if cab.buffalo else "PINBALL UNLOCKED"
			if hit.get("again",false):
				msg = str(hit.get("extra",""))
			elif sig.get("encore",false):
				msg = "STILL ROCKING"
			color = Nudge.MINT
		else:
			msg = Token.feedback(hit)
			color = Cabinet.RED
		if hit.get("seen",false):
			msg += "   ON CAMERA"
	elif not str(sig.plug).is_empty():
		msg = "BREAKER TRIPPED" if sig.plug=="blown" else "Stay out of the laser"
		color = Cabinet.RED if sig.plug=="blown" else GOLD
	elif not sig.tray.is_empty():
		return
	elif not ready:
		msg = "Reels spinning"
	elif state.get("slot_bonus_trigger_reveal_pending",false):
		msg = bonus+"  BONUS"
		color = GOLD
	elif int(state.get("slot_free_spins",0))>0:
		msg = "%d free spins left"%int(state.slot_free_spins)
	elif state.get("slot_outcome_id","") == "nudge_miss":
		msg = Token.feedback(state.slot_animation_plan.nudge) if state.get("slot_animation_plan",{}).has("nudge") else "Nudge missed"
		color = Cabinet.RED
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
	var ready: bool = bool(sig.result_reveal_ready) and not state.get("slot_bonus_trigger_reveal_pending",false)
	var auto := bool(state.get("slot_autoplay_active",false))
	var replay := bool(active.get("visual_replay",false))
	var key := Cabinet.SPIN_KEY
	var auto_key := Rect2(496,456,111,60)
	if _handpay_acknowledgement_available(state) and ready and not replay:
		cab.key(s,key,"CALL ATTENDANT","","slot_handpay_acknowledge",0,GOLD,true,true)
		if auto:
			cab.key(s,auto_key,"STOP","","slot_auto_toggle",0,Cabinet.RED,true)
		return
	if replay:
		s.surface_label_centered_plain("BONUS WON   "+_amount(int(active.get("awarded",0))) if ready else "FINAL SPIN",Rect2(96,464,500,40),19,GOLD)
		cab.key(s,key,"FINISH" if ready else "FAST STOP","","slot_fast_stop",0,GOLD,true,true)
		return
	if active.get("mode","")=="wheel":
		for i in 3:
			var option: Dictionary = active.choices[i]
			cab.key(s,Rect2(96+i*260,456,248,60),str(option.label).to_upper(),"",["slot_bonus_left","slot_bonus_launch","slot_bonus_right"][i],0,cab.second,true)
		return
	if not str(sig.plug).is_empty():
		var charging: bool = sig.plug == "charge"
		cab.key(s,auto_key,"AUTO","","slot_auto_toggle",0,cab.main,false)
		var trip := "TRIP IT" if charging else "PULL IT OUT" if sig.plug == "blown" else "SEATING"
		cab.key(s,Cabinet.PLUG_PORT,"TRIP" if charging else "OUT" if sig.plug == "blown" else "WAIT","","slot_plug",0,GOLD,sig.plug != "seat")
		cab.key(s,key,trip,"","slot_plug",0,
			Cabinet.RED if sig.plug == "blown" else Plug.PAINT[sig.band] if charging and sig.band >= 0 else cab.rim,sig.plug != "seat",true)
		return
	# The same two physical keys work during a wager and throughout free play.
	cab.key(s,auto_key,"STOP" if auto else "AUTO","","slot_auto_toggle",0,Cabinet.RED if auto else cab.main,ready or auto)
	var bonus := not active.is_empty()
	if bonus:
		s.surface_label_centered_plain("BONUS   /   %d REMAINING"%int(active.remaining_steps),Rect2(79,464,410,40),19,GOLD)
	elif sig.get("listen",false) or not sig.get("nudge_result",{}).is_empty():
		# The timed action stays under the hand that started the spin.
		cab.key(s,Rect2(79,456,191,60),"FAST STOP","SKIP NUDGE" if sig.listen else "","slot_fast_stop",0,cab.rim,true)
		s.surface_label_centered_plain("NUDGE  +%d HEAT" % int(state.get("slot_nudge_heat",0)),Rect2(274,456,216,60),15,GOLD)
		Nudge.draw_key(s,cab,sig,key)
		if sig.nudge_live:
			var pitch := (reels.size.x-4.0)/int(state.slot_reel_count)
			s.surface_add_exact_hit(Rect2(reels.end.x-pitch,reels.position.y,pitch,reels.size.y),"slot_nudge",0)
		return
	elif sig.tray.is_empty():
		var options: Array = state.get("slot_bet_options",[])
		var plugged: bool = state.get("slot_plug_ready",false)
		if plugged:
			cab.key(s,Cabinet.PLUG_PORT,"PLUG IN","+%d HEAT"%int(state.slot_plug_heat),"slot_plug",0,Cabinet.RED,ready and not auto)
		var span := (328.0 if plugged else 411.0)/maxi(1,options.size())
		for i in options.size():
			var item: Dictionary = options[i]
			var selected: bool = item.id==state.get("slot_selected_bet_id","")
			cab.key(s,Rect2(79+i*span,456,span-4,60),_amount(int(item.total_credits)),"BET" if selected else "","slot_bet",i,cab.second if selected else cab.rim,ready and not auto,selected)
	var label := "RESPIN" if active.get("mode","")=="hold_and_spin" else "FREE SPIN" if sig.free else "SPIN"
	var action := "slot_bonus_launch" if bonus else "slot_spin"
	# Between rolls Auto owns the next wager. Leave the cap lit without a hit.
	if ready and auto:
		action = ""
		label = "AUTO " + label
	cab.key(s,key,label if ready else "FAST STOP","",action if ready else "slot_fast_stop",0,cab.second if bonus else GOLD,auto or sig.can_spin or not ready,true)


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
		s.live(func() -> void:
			cab.art.draw(s,icon,Rect2(r.position+Vector2(24,9+4*sin(cab.clock*4+i)),Vector2(115,110)),r))
		s.surface_label_centered_plain(str(choice.label),Rect2(r.position+Vector2(5,127),Vector2(153,30)),16,GOLD)
		s.surface_add_exact_hit(r,action,0)


func _drums(s, state: Dictionary, sig: Dictionary, ms: int) -> void:
	var cols := int(state.get("slot_reel_count",3))
	var rows := int(state.get("slot_row_count",1))
	var single := rows==1
	var gap := REEL_GAP
	var w := (reels.size.x-gap*(cols+1))/cols
	var h := (reels.size.y-gap*(rows+1))/rows
	var wins := _win_cell_lookup(state.get("slot_win_cells",[]))
	var show := not wins.is_empty() and bool(sig.result_reveal_ready)
	var board: Dictionary = sig.buffalo_main_board_payload
	s.surface_still("window",func() -> void:
		if single:
			_classic_trims(s)
		cab.inset(s,reels))
	var cell_size := Vector2(w,h)
	var reuse_settled: bool = not sig.get("listen",false) and sig.get("nudge_result",{}).is_empty()
	for col in cols:
		var motion: Dictionary = sig.reel_motion[col] if col<sig.reel_motion.size() else {}
		var phase: String = motion.get("phase","settled")
		if phase=="settled" and reuse_settled:
			var paint := func() -> void: _drum(s,state,sig,col,motion,cell_size,wins,show)
			s.surface_still(["drum",col],paint,[show,motion.get("scroll_cells",0.0),sig.get("peek",false),sig.get("hide_locks",false),board.is_empty()])
		else:
			_drum(s,state,sig,col,motion,cell_size,wins,show)
	if single and not sig.get("cue",false) and not sig.get("encore",false) and sig.get("nudge_result",{}).is_empty():
		for d in [-1,1]:
			var p := reels.get_center()+Vector2(d*277,0)
			s.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13),p+Vector2(-18*d,0),p+Vector2(0,13)]),Cabinet.RED)
	if not board.is_empty():
		_draw_buffalo_main_board_overlay(s,reels,Vector2i(cols,rows),Vector2(w,h),gap,cab.main,cab.second,WHITE,board)
	var landings: Dictionary = state.get("slot_token_landings", {})
	for at: int in landings:
		var age := (ms - at) * 0.001
		if age < 0.0 or (sig.result_reveal_ready and age >= 0.48):
			continue
		for cell: Vector2i in landings[at]:
			var face := _reel_cell_rect(reels, cell.x, cell.y, gap, w, h)
			Nudge.landing(s, cab, face, age, not sig.result_reveal_ready)


func _drum(s, state: Dictionary, sig: Dictionary, col: int, motion: Dictionary, face: Vector2, wins: Dictionary, show: bool) -> void:
	var cols := int(state.get("slot_reel_count",3))
	var rows := int(state.get("slot_row_count",1))
	var single := rows==1
	var grid: Array = state.get("slot_grid",[])
	var previous: Array = state.get("slot_previous_grid",[])
	var strips: Array = state.get("slot_reel_strips",[])
	var stops: Array = state.get("slot_reel_stops",[])
	var family: String = state.get("slot_type_id","")
	var board: Dictionary = sig.buffalo_main_board_payload
	var phase: String = motion.get("phase","settled")
	var offset := float(motion.get("scroll_cells",0.0))
	var first := floori(offset)
	var gap := REEL_GAP
	var w := face.x
	var h := face.y
	var x := reels.position.x+gap+col*(w+gap)
	var drum := Rect2(x,reels.position.y+gap,w,reels.size.y-2*gap)
	if single:
		s.draw_rect(drum.grow(2),cab.rim)
	cab.panel(s,drum,DARK,cab.tint.darkened(0.54))
	var start := drum.position.y
	var peek := bool(sig.get("peek",false))
	var token := "GOLD_TOKEN" if cab.buffalo else "PINBALL"
	var nudge_face := Rect2()
	var ink: PaintLayers = s.ink
	for row in range(rows+1):
		var src := row+first
		var r := Rect2(x,start+(row-(offset-first))*(h+gap),w,h)
		var clip := r.intersection(drum)
		if not clip.has_area():
			continue
		var prior_row := src + int(motion.get("travel",0))
		var old := src<0 and prior_row>=0 and prior_row<rows and not previous.is_empty()
		var source := previous if old else grid
		var index := prior_row if old else src
		var symbol := _visible_symbol(strips,stops,source,col,index,rows,family=="buffalo")
		var on_strip := peek and col==cols-1 and not old and index>=0
		var coin := on_strip and index==rows and (offset < float(rows-rows/2)-0.01 or phase!="settled")
		if on_strip:
			symbol = Token.reel_symbol(index,rows,cab.buffalo)
		elif sig.get("hide_locks",false) and not old and index!=rows/2 and symbol in ["PINBALL","GOLD_TOKEN"]:
			symbol = "J" if cab.buffalo else "BLANK"
		# The incoming token travels with the last strip. The other two
		# are already on the payline, below center on even-row cabinets.
		if peek and not old and symbol==token and (on_strip or index==rows/2):
			nudge_face = clip
		var hit := show and wins.has(_cell_key(col,row))
		# Roll the whole face around the lip. At rest each cell has
		# exactly its full height, with no adjacent row peeking in.
		var blur := float(motion.get("blur",0.0))
		if coin:
			cab.art.draw_tile(ink,"",clip,1.0,col*0.8)
			Nudge.draw_coin(s,cab,r,clip,symbol,sig.cue)
		else:
			cab.art.draw_tile(ink,symbol,clip,blur,col*0.8,r)
		if hit:
			s.draw_rect(clip.grow(-1),GOLD,false,3)
			s.live(func() -> void: s.draw_rect(clip.grow(-4),Color(WHITE,0.5+0.48*sin(cab.clock*6)),false,1))
		elif show and board.is_empty():
			s.draw_rect(clip,Color(DARK,0.32))
	for side in [-1,1]:
		var shade := Color(DARK,0.74)
		var depth := 9 if single else 4
		var film := Rect2(x,drum.position.y if side<0 else drum.end.y-depth,w,depth)
		cab.panel(s,film,shade if side<0 else Color(DARK,0.0),shade if side>0 else Color(DARK,0.0))
	if sig.get("listen",false) or not sig.get("nudge_result",{}).is_empty():
		Nudge.drum_lights(s,cab,sig,drum,nudge_face,cols-1-col)
	elif phase=="tease_slow_roll":
		s.draw_rect(drum,GOLD,false,3)
	s.draw_rect(Rect2(x+1,drum.position.y+2,2,drum.size.y-4),Color(WHITE,0.22))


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
	s.live(func() -> void:
		for side in [-1,1]:
			for i in 21:
				cab.lamp(s,center+Vector2((i-10)*26,112*side),4.0,GOLD if cab.buffalo or i%2 else cab.main,0.59+0.4*sin(cab.clock*5+side*i*0.81)))


func _win_title(state: Dictionary, fallback: String) -> String:
	match state.get("slot_celebration_tier", ""):
		"jackpot", "grand": return "JACKPOT"
		"mega": return "MEGA WIN"
		"big": return "BIG WIN"
	return fallback


# The sign shows the full award immediately. Only the coin return counts up.
func _celebrate(s, ms: int, state: Dictionary, active: Dictionary, sig: Dictionary) -> void:
	var tray: Dictionary = sig.tray
	if not tray.is_empty():
		var title := "JACKPOT" if tray.has("plug") else _win_title(state, "BIG WIN")
		_marquee(s, title, _amount(int(tray.pay)))
		_rails(s, true)
		return
	var left := int(active.get("remaining_steps", 0))
	match SlotPresentation.bonus_event(active):
		"free_games":
			_marquee(s, "BUFFALO BONUS", "%d FREE SPINS" % left)
		"hold_and_spin":
			_marquee(s, "COIN LINK BONUS", "%d RESPINS" % left)
		"wheel":
			_marquee(s, "TROPHY BONUS", "PICK ONE")
		"retrigger":
			_marquee(s, "+%d FREE SPINS" % int(active.last_retrigger_grant), "%d LEFT" % left)
		"reset":
			if ms < int(active.last_lock_events.back().get("reveal_start_msec", 0)):
				return
			_marquee(s, "COIN LOCKED", "%d RESPINS" % left)
		_:
			var plan: Dictionary = state.get("slot_animation_plan", {})
			var age := ms - int(plan.get("celebration_start_msec", 0))
			if age < 0:
				return
			if not active.is_empty() and not active.get("visual_replay", false):
				return
			var large := Tray.pours(str(plan.get("celebration_tier", "")))
			# Reduced motion goes straight to the end of the spin, past the live tray.
			if str(state.get("slot_animation_id", "")).begins_with("bonus:") or (s.reduce_motion and large and int(sig.visible_payout) > 0):
				_marquee(s, _win_title(state, "BONUS PAID"), _amount(int(state.slot_payout)))
			if int(sig.visible_payout) > 0 and age < int(plan.get("celebration_duration_msec", 0)):
				_rails(s, large)
			return
	_rails(s, true)


# Replace the lettering inside the crown, leaving the glass and Leave key clear.
func _marquee(s, title: String, award: String) -> void:
	var box := Rect2(180, 12, 570, 58)
	var clock := 0.0 if s.reduce_motion else cab.clock
	s.draw_rect(box.grow(3), DARK)
	cab.panel(s, box, Color("#fff3bc"), Color("#b27123"))
	cab.panel(s, box.grow(-3), cab.tint.lightened(0.14), DARK)
	var plaque := Rect2(213, 20, 238, 42)
	cab.panel(s, plaque, Color("#fff4ab"), GOLD.darkened(0.14))
	s.draw_rect(plaque.grow(-2), GOLD, false, 1)
	s.surface_label_centered_plain(title, plaque, 23, DARK)
	var amount := Rect2(455, 18, 259, 46)
	var size := 32 if award.length() <= 10 else 26
	s.surface_label_centered_plain(award, Rect2(amount.position + Vector2(0, 2), amount.size), size, cab.main.darkened(0.58))
	s.surface_label_centered_plain(award, amount, size, WHITE)
	for side in [-1, 1]:
		var anchor := box.get_center() + Vector2(side * 267, 0)
		for i in 3:
			var p := anchor + Vector2(0, (i - 1) * 15)
			var light := 1.0 if s.reduce_motion else 0.65 + 0.35 * sin(clock * 10 - i * 1.8 * side)
			cab.lamp(s, p, 5, GOLD if i == 1 else cab.second, light)
		var shine := fposmod(clock * 0.8, 1.0)
		var x: float = 465 + side * (shine * 498 - 249)
		s.draw_line(Vector2(x - 18, 41 + side * 28), Vector2(x + 18, 41 + side * 28), WHITE, 2)


# Two chases climb the outside rails. The spray falls down the rails, never across a symbol.
func _rails(s, coins: bool) -> void:
	var clock := 0.0 if s.reduce_motion else cab.clock
	for side in [-1, 1]:
		var x: float = 480.0 + side * 406.0
		for i in 16:
			var wave := fposmod(i - clock * 17, 8.0)
			var power := 1.0 if s.reduce_motion else 0.22 + 0.78 * pow(1.0 - wave / 8.0, 2)
			cab.lamp(s, Vector2(x, 407 - i * 21), 5, GOLD if i % 2 else cab.second, power)
		if not coins or s.reduce_motion:
			continue
		var rail := Rect2(x - 18, 76, 36, 358)
		for i in 9:
			var t := fposmod(clock * 1.15 + i * 0.113 + side * 0.07, 1.0)
			var p := Vector2(x + sin(t * 7 + i * 5) * 6, 68 + 388 * t * t)
			var size := Vector2.ONE * (17 + 6 * absf(sin(t * 10 + i)))
			cab.art.draw(s, "GOLD_TOKEN", Rect2(p - size * 0.5, size), rail)


# Integrate a ramp, cruise, and coast to zero. Each section has matching
# position and velocity at the join, including the longer tease coast.
func _reel_motion(entry: Dictionary, time_msec: int) -> Dictionary:
	var t := float(maxi(0, time_msec)) / 1000.0
	var reel_index := int(entry.get("reel", 0))
	if entry.get("seated",false):
		return {"reel":reel_index, "phase":"settled", "travel":0, "scroll_cells":0.0, "blur":0.0}
	var spin_up_end := maxf(0.01, float(entry.get("spin_up_end", 0.16)))
	var decel_start := maxf(spin_up_end, float(entry.get("decel_start", spin_up_end + 0.2)))
	var landing := float(entry.get("stop_time", decel_start + 0.3))
	var stop_time := maxf(decel_start + 0.01, float(entry.get("coast_end", landing)))
	var settle_end := maxf(stop_time + 0.01, float(entry.get("drum_settle_end", entry.get("settle_end", stop_time + 0.2))))
	var tease := bool(entry.get("tease", false))
	var power := 3.3 if tease else 2.0
	var coast := stop_time-decel_start
	var norm := decel_start-0.5*spin_up_end+coast/power
	var travel := maxf(6.0,roundf(norm*(10.0+float(reel_index%3))))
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
	elif t < landing:
		phase = "tease_slow_roll"
	elif t < settle_end:
		phase = "settle"
		var p := (t-stop_time)/(settle_end-stop_time)
		bounce = sin(PI*p)*(1.0-p)*0.16
		scroll_cells = bounce
	return {"reel":reel_index,"phase":phase,"travel":int(travel),"scroll_cells":scroll_cells,"blur":blur,"bounce":bounce,"tease":tease}


func _draw_signature(surface_state: Dictionary, time_msec: int) -> Dictionary:
	var active_bonus: Dictionary = _read_dict(surface_state.get("slot_active_bonus", {}))
	var reel_motion: Array = []
	for entry_value in _read_array(surface_state.get("slot_reel_timeline", [])):
		reel_motion.append(_reel_motion(_read_dict(entry_value), time_msec))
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
		"visible_payout": int(surface_state.get("slot_payout" if reveal_ready else "slot_previous_payout",0)),
	}


func _draw_buffalo_main_board_overlay(surface, reel_rect: Rect2,
		reel_layout: Vector2i, cell_size: Vector2, gap: float,
		accent: Color, light: Color, glass: Color, payload: Dictionary) -> void:
	var reel_count := reel_layout.x
	var row_count := reel_layout.y
	var cell_w := cell_size.x
	var cell_h := cell_size.y
	var coins: Array = _read_array(payload.get("coins", []))
	# The drums already paint open spaces. Only held coins stay fixed.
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
		_draw_buffalo_coin_cell(surface, cell_rect.grow(-2), coin, slam, accent, light, Color("#f5bd35"), revealed)


func _visible_symbol(strips: Array, stops: Array, grid: Array, reel: int, row: int, rows: int, buffalo: bool) -> String:
	# Previous and landing faces come from the settled grids. Each face in
	# between keeps its identity as it travels through the reel window.
	if row >= 0 and row < rows and reel < grid.size() and grid[reel] is Array:
		var column: Array = grid[reel]
		if row < column.size():
			return str(column[row])
	var strip: Array = _strip_for_reel(strips, reel)
	var stop := int(stops[reel]) if reel < stops.size() else 0
	var symbol := str(strip[posmod(stop + row, strip.size())]) if not strip.is_empty() else "BLANK"
	if buffalo and symbol in ["GOLD_TOKEN","BLANK"]:
		return BUFFALO_FEATURE_SPIN_SYMBOLS[posmod(stop + reel * 3 + row, BUFFALO_FEATURE_SPIN_SYMBOLS.size())]
	return symbol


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
	return time_msec >= int(state.get("slot_bonus_trigger_reveal_msec", 0))


func _buffalo_main_board_payload(state: Dictionary, time_msec: int) -> Dictionary:
	var active: Dictionary = _read_dict(state.get("slot_active_bonus", {}))
	var mode := str(active.get("mode", ""))
	var reel_count := maxi(1, int(active.get("reel_count", state.get("slot_reel_count", 3))))
	var row_count := maxi(1, int(active.get("row_count", state.get("slot_row_count", 1))))
	var coins: Array = []
	var recent_lookup: Dictionary = {}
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
			var recent := recent_lookup.has(_cell_key(reel,row))
			if recent and not _buffalo_lock_revealed(lock, time_msec):
				continue
			var lock_payload := lock.duplicate(false)
			lock_payload["reel"] = reel
			lock_payload["row"] = row
			lock_payload["symbol"] = str(lock_payload.get("symbol", "GOLD_TOKEN"))
			lock_payload["revealed"] = true
			lock_payload["just_revealed"] = recent and _buffalo_lock_just_revealed(lock, time_msec)
			lock_payload["recent"] = recent
			coins.append(lock_payload)
	else:
		for coin_value in _read_array(active.get("last_collected_coins", [])):
			var recent_coin: Dictionary = _read_dict(coin_value)
			recent_lookup[_cell_key(int(recent_coin.get("reel", -1)), int(recent_coin.get("row", -1)))] = true
		var plan: Dictionary = state.get("slot_animation_plan", {})
		var reveal_lookup: Dictionary = _buffalo_coin_reveal_lookup(active, time_msec - int(plan.get("coin_collect_start_msec",0)))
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
			if recent_lookup.has(key) and not _result_reveal_ready(state, time_msec):
				continue
			var reveal: Dictionary = _read_dict(reveal_lookup.get(key, {}))
			# Write presentation fields only into owned projections.
			coin = reveal if not reveal.is_empty() else coin.duplicate(false)
			coin["symbol"] = "GOLD_TOKEN"
			coin["recent"] = bool(recent_lookup.get(key, false))
			coins.append(coin)
	return {"coins": coins, "visible_lock_count": coins.size()}


func _cell_key(reel_index: int, row_index: int) -> Vector2i:
	return Vector2i(reel_index, row_index)


func _reel_cell_rect(rect: Rect2, reel: int, row: int, gap: float, cell_w: float, cell_h: float) -> Rect2:
	var x := rect.position.x + gap + float(reel) * (cell_w + gap)
	var y := rect.position.y + gap + float(row) * (cell_h + gap)
	return Rect2(Vector2(x, y), Vector2(cell_w, cell_h))


func _draw_buffalo_coin_cell(surface, cell_rect: Rect2, coin: Dictionary, slam: bool, accent: Color, light: Color, trim: Color, revealed: bool = true) -> void:
	surface.draw_rect(cell_rect, Color(trim.r, trim.g, trim.b, 0.44 + (0.18 if slam else 0.0)))
	surface.draw_rect(cell_rect, Color(light.r, light.g, light.b, 0.32), false, 1)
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
