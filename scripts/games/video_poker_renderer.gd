class_name VideoPokerRenderer
extends RefCounted

const Cabinet := preload("res://scripts/games/video_poker_cabinet.gd")
const Cards := preload("res://scripts/games/playing_card_renderer.gd")
const Shoe := preload("res://scripts/core/card_shoe.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const DESIGN_SIZE := Vector2(936, 556)
const DARK := Cabinet.DARK
const WHITE := Cabinet.WHITE
const GOLD := Cabinet.GOLD
const RED := Cabinet.RED
const MINT := Color("#81ffca")
const DIM := Color("#bdcce1")
const PAY := Rect2(55,129,324,257)
const PLAY := Rect2(389,129,492,257)
const MASKED := {"hidden":true}
const GOALS := [
	"JACKS OR BETTER    /    A pair of Jacks, Queens, Kings or Aces pays your bet back.",
	"DEUCES WILD    /    Every 2 can stand for any card. Three of a kind or better pays.",
	"DOUBLE BONUS    /    High pairs pay. Four Aces pay extra with a 2, 3 or 4 beside them."
]
var cab := Cabinet.new()


func draw(s, state: Dictionary, _context: Dictionary = {}) -> bool:
	if state.get("surface_renderer") != "card_machine":
		return false
	var flipping: bool = s.surface_animation_active("video_poker_flip")
	cab.draw_shell(s, state, flipping)
	if state.guide_page:
		_guide(s, state)
	else:
		_banner(s, state, flipping)
		_pays(s, state, flipping)
		if state.phase in ["double_up", "double_result"]:
			_double(s, state, flipping)
		else:
			_hands(s, state, flipping)
		if state.holdout_ready and not state.holdout_meter.chain_complete:
			_sweep(s, state)
		else:
			_meters(s, state, flipping)
	_keys(s, state, flipping)
	return true


func _money(state: Dictionary, value: int) -> String:
	return Text.format_currency_amount(state.wager_currency, value, true)


func _banner(s, state: Dictionary, flipping: bool) -> void:
	var msg: String = GOALS[state.hand_count-1]
	var c := cab.main
	if state.holdout_ready:
		msg = "%s   /   On success, hand 1 keeps its other four cards." % state.cabinet_cheat_name.to_upper()
		if state.hand_count > 1:
			msg += " Other hands draw normally."
		if state.holdout_meter.chain_complete and not state.swap.get("applied",false):
			msg = "MISSED SWAP    /    All hands will draw from your original holds."
		elif not state.swap.get("fixed",true):
			msg = "Saved swap   /   The other unheld cards still draw."
		c = GOLD
	elif state.phase == "double_up" or state.phase == "double_result":
		msg = "DOUBLE UP    /    Higher doubles your pay. A tie keeps it. Lower loses it. Ace is high."
	elif state.phase == "settled" and not flipping:
		var net := int(state.result_bankroll_delta)
		var paid := int(state.win_credits)
		if not state.last_double.is_empty():
			net += paid - int(state.last_gross)
		var sign := "+" if net >= 0 else "-"
		msg = "BET %s     /     PAID %s     /     NET %s%s" % [_money(state,state.last_bet),_money(state,paid),sign,_money(state,absi(net))]
		if state.last_bonus and state.last_double.is_empty():
			msg += "  (includes %s bonus)" % _money(state,state.last_bonus)
		var extra := net - paid + int(state.last_bet)
		if extra:
			msg += "   /   MODIFIERS %s%s" % ["+" if extra>0 else "-",_money(state,absi(extra))]
		if state.result_suspicion_delta:
			msg += "     /     HEAT +%d" % state.result_suspicion_delta
		c = GOLD if paid else DIM
	elif state.phase == "idle" and state.bet_credits > state.bankroll:
		msg = "Minimum bet is %s. You need more funds to play." % state.bet_amount_text
		c = RED
	var r := Rect2(55,94,826,29)
	s.draw_rect(r, Color(DARK,0.67))
	if state.pit_boss_watched:
		s.draw_rect(Rect2(752,94,129,29),Color("#702033"))
		s.surface_label_centered("BOSS WATCHING",Rect2(753,95,127,27),13,WHITE)
		r.size.x -= 135
	s.surface_label_centered(msg, r.grow(-3),15,c)


func _pays(s, state: Dictionary, flipping: bool) -> void:
	var rows: Array = state.paytable_rows
	s.draw_rect(PAY, Color(DARK,0.73))
	s.draw_rect(PAY, Color(cab.main,0.42),false,1)
	s.surface_label("PAYS IN COINS",Vector2(63,146),12,cab.main)
	var cell := 37.0
	var step := 229.0/rows.size()
	var x := 192.0
	var active := int(state.bet_level)
	var column := Rect2(x+cell*active,131,cell,253)
	s.draw_rect(column, Color(cab.main,0.17))
	for i in 5:
		var header := Rect2(x+cell*i,131,cell,20)
		if active == i:
			s.draw_rect(header,cab.main)
		s.surface_label_centered_plain(str(i+1),header,14,DARK if active==i else DIM)
	var target_key := ""
	if not flipping and state.holdout_ready:
		if not state.holdout_meter.chain_complete or state.swap.get("applied",false):
			target_key = state.swap.get("key","")
	elif not flipping and state.phase=="hold":
		target_key = state.opening_pay.key
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 153.0+i*step
		var win: bool = state.phase=="settled" and not flipping and state.winning_pay_keys.has(row.key)
		var preview: bool = target_key == row.key
		var r := Rect2(57,y,320,step)
		if win or preview:
			s.draw_rect(r,Color(GOLD,0.25+0.11*sin(cab.clock*6)))
			s.draw_rect(r,GOLD,false,1)
		elif i%2 == 0:
			s.draw_rect(r,Color(WHITE,0.048))
		var c := GOLD if win or preview or i==0 else WHITE
		s.surface_label_centered(row.label, Rect2(59,y,131,step),14,c)
		for j in 5:
			var pay := int(row.get("max_mult",row.mult) if j==4 else row.mult)*(j+1)
			s.surface_label_centered(str(pay),Rect2(x+j*cell,y,cell,step),13,c if j==active or win or preview else DIM)
	s.draw_rect(column,cab.main,false,1.5)


func _swap_line(state: Dictionary) -> String:
	var swap: Dictionary = state.swap
	if swap.is_empty():
		return "Finish the saved swap."
	var from: String = _short(swap.before)
	var to: String = _short(swap.after)
	if state.phase == "settled":
		if not swap.applied:
			return "Missed swap. Hand 1 drew from your holds."
		return "Hand 1   /   %s replaced %s in slot %d" % [to,from,swap.slot+1]
	if not swap.fixed:
		return "Swap %s for %s in slot %d" % [from,to,swap.slot+1]
	if not swap.grade.is_empty() and not swap.applied:
		return "Missed. Draw will use your original holds."
	return "%s to %s    /    %s pays %s" % [from,to,swap.label,_money(state,swap.pay)]


func _short(card: Dictionary) -> String:
	return Shoe.rank_label(card.rank) + " " + ["Spades","Hearts","Clubs","Diamonds"][card.suit]


func _hands(s, state: Dictionary, flipping: bool) -> void:
	var count := int(state.hand_count)
	var phase: String = state.phase
	var swap: Dictionary = state.swap
	var top := "DEAL FIVE CARDS"
	var hint := "Tap cards to keep them. Draw replaces the rest once."
	var c := cab.main
	if count > 1:
		top = "ONE DEAL   /   %d HANDS" % count
		hint = "Hold once. Each hand draws and pays separately."
	if flipping:
		top = "DEALING" if phase=="hold" else "DRAWING"
		hint = ""
	elif state.holdout_ready:
		top = _swap_line(state)
		c = GOLD
		hint = "Press PALM on gold for least heat. Red misses."
		if state.holdout_meter.reduce_motion:
			hint = "Tap SWAP once to lock in the change."
		elif state.holdout_meter.beat_kind == "target":
			hint = "On gold, tap card %d in hand 1. Wrong card misses." % (state.holdout_meter.target_slot + 1)
		if state.holdout_meter.chain_complete:
			var heat := _heat(swap)
			hint = "%s    /    %s    /    Press DRAW to finish" % [str(state.holdout_grade).to_upper(),heat]
	elif phase == "hold":
		var made: Dictionary = state.opening_pay
		top = "%d HELD    /    DRAW REPLACES %d" % [state.holds.size(), 5-state.holds.size()]
		if made.mult > 0:
			top = "Showing %s   /   %d held" % [made.label,state.holds.size()]
		hint = "Tap a card to hold it. Tap again to release."
		if count > 1:
			hint = "Tap to hold in all %d hands. Draw replaces the rest." % count
		if not state.paying_cards.is_empty():
			hint = "Paying cards held. Draw replaces the rest."
			for i in state.paying_cards:
				if not state.holds.has(i):
					hint = "Tap the gold cards to keep this paying hand."
					break
		if state.poker_hat_strategy_active:
			hint = "Poker Hat   /   " + state.recommended_hold_text
		if not str(state.swap_notice).is_empty():
			hint = state.swap_notice
			c = GOLD
	elif phase == "settled":
		c = GOLD if state.win_credits > 0 else DIM
		top = "PAID AUTOMATICALLY" if state.win_credits > 0 else "NO PAY"
		hint = "Set your bet and press Deal for a new hand."
		if state.double_up_available:
			hint = "Deal keeps your pay. Double Up risks %s." % _money(state,state.pending_double_credits)
		if not state.last_double.is_empty():
			top = "DOUBLE UP   /   " + state.last_double.to_upper()
		if not swap.is_empty():
			hint = _swap_line(state)
	s.surface_label_centered(top, Rect2(390,129,490,26),18,c)
	s.surface_label_centered(hint, Rect2(389,359,492,27),15,WHITE)
	var progress := float(s.surface_animation_progress("video_poker_flip")) if flipping else 1.0
	for h in count:
		var lane := Rect2(390,161,490,191)
		if count == 2:
			lane = Rect2(389+h*250,172,242,165)
		if count == 3:
			lane = Rect2(514,258,242,99) if h==2 else Rect2(389+h*250,156,242,99)
		_lane(s,state,h,lane,flipping,progress)


func _lane(s, state: Dictionary, h: int, lane: Rect2, flipping: bool, progress: float) -> void:
	var cards: Array = state.display_hands[h] if h < state.display_hands.size() else state.hand
	var result: Dictionary = state.hand_results[h] if h < state.hand_results.size() else {}
	var count := int(state.hand_count)
	var paying := not flipping and int(result.get("total",0)) > 0
	var selected: bool = h == 0 and not state.swap.is_empty() and (state.holdout_ready or (not flipping and state.swap.applied))
	var line := GOLD if paying or selected else cab.main
	s.draw_rect(lane,Color(DARK,0.44))
	s.draw_rect(lane,Color(line,0.78 if paying or selected else 0.24),false,1)
	var title := "HAND %d" % (h+1)
	if state.phase == "settled" and not flipping:
		title += "   %s" % result.get("pay_label","No Pay")
		if paying:
			title += "   " + _money(state,result.total)
	elif state.holdout_ready:
		title += "   SWAP" if h==0 else "   NORMAL DRAW"
	elif count > 1:
		title += "   SHARED HOLDS"
	else:
		title = "JACKS OR BETTER" if state.phase=="idle" else "HOLD YOUR CARDS"
	var title_h := 19.0 if count == 3 else 27.0
	s.surface_label_centered(title,Rect2(lane.position,Vector2(lane.size.x,title_h)),14,line)
	var gap := 9.0 if count==1 else 5.0
	var w := 82.0 if count==1 else 41.0
	var height := 116.0 if count==1 else 58.0 if count==2 else 51.0
	var x := lane.get_center().x - 2.5*w - 2*gap
	var y := lane.position.y + title_h + (lane.size.y-title_h-height-20)*0.5
	for i in 5:
		var slot := Rect2(x+i*(w+gap),y,w,height)
		var held: bool = state.phase=="hold" and state.holds.has(i)
		var changing: bool = state.phase=="hold" or i in result.get("drawn_indices",[])
		var tap: bool = state.phase=="hold" and not flipping
		var action := "video_poker_hold"
		var target: bool = selected and state.swap.slot==i
		var advised: bool = not flipping and not state.holdout_ready and not held and i in state.paying_cards
		if state.poker_hat_strategy_active:
			advised = not flipping and not state.holdout_ready and not held and not state.strategy_hint_pending and i in state.recommended_holds
		if state.holdout_ready:
			tap = tap and h==0 and state.holdout_meter.beat_kind=="target" and not state.holdout_meter.chain_complete
			action = "video_poker_palm"
		var hovered: bool = tap and s.surface_region_hovered(action,i)
		if tap:
			s.surface_add_exact_hit(Rect2(slot.position-Vector2(1,3),Vector2(w+2,height+20)),action,i)
		var card: Dictionary = cards[i] if i < cards.size() else MASKED
		var badge := ""
		var color := DIM
		if not flipping and state.phase=="hold":
			badge = "HELD" if held else "TAP"
			color = MINT if held else DIM
			if advised:
				badge = "HOLD?" if state.poker_hat_strategy_active else "TAP"
				color = GOLD
			if state.holdout_ready:
				badge = "HELD" if held else ""
				if h==0 and (not state.holdout_meter.chain_complete or state.swap.get("applied",false)) and state.swap.get("fixed",false):
					badge = "KEEP"
		if target and not flipping:
			color = GOLD
			badge = "SWAP" if state.phase=="settled" else "#%d" % (i+1)
			if state.holdout_ready and state.holdout_meter.chain_complete:
				if state.swap.applied:
					card = state.swap.after
					badge = "IN"
				else:
					badge = "MISS"
					color = RED
		var scoring: bool = paying and i in result.scoring_indices
		var edge := color if target else GOLD if scoring or advised else MINT if held else WHITE if hovered else Color.TRANSPARENT
		if held or hovered:
			slot.position.y -= 3 if count==3 else 6
		var turn := 1.0
		if flipping and changing and not state.reduce_motion:
			var order := i if state.phase=="hold" else h*5+i
			var total := 5 if state.phase=="hold" else count*5
			turn = smoothstep(0.0,1.0,(progress - 0.64*order/(total-1))*2.8)
		if target and state.holdout_ready and state.swap.applied and not state.reduce_motion:
			var beat: Dictionary = state.holdout_meter.beat_results.back()
			var age := int(s.surface_simulation_time_msec()) - int(beat.get("input_msec",0))
			slot.position.y -= 8.0 * (1.0-smoothstep(0,250,age))
		_card(s,slot,card,turn,edge,state.cabinet_theme=="deuces")
		if not badge.is_empty():
			var tag := Rect2(slot.position.x, y+height+2,w,15)
			s.draw_rect(tag,color if held or target else Color(DARK,0.55))
			s.surface_label_centered_plain(badge,tag,12,DARK if held or target else color)


func _card(s, r: Rect2, data: Dictionary, turn: float, edge: Color, wild: bool) -> void:
	var width := maxf(0.035, absf(cos(PI * turn)))
	r.position.x += r.size.x * (1.0-width)*0.5
	r.position.y -= 4.0*sin(turn*PI)
	r.size.x *= width
	s.draw_rect(Rect2(r.position+Vector2(2,3),r.size),Color(DARK,0.85))
	if edge.a > 0:
		s.draw_rect(r.grow(3),Color(edge,0.37))
		s.draw_rect(r.grow(1.5),edge)
	s.draw_rect(r,Color("#fff5de"))
	if width < 0.46:
		return
	var p := r.get_center()
	var big := r.size.y > 86
	var scale := minf(r.size.x/40,r.size.y/55)
	if data.get("hidden",false) or turn < 0.5:
		var c := cab.second if cab.theme!="gold" else GOLD
		Cabinet.panel(s,r.grow(-2),cab.tint.lightened(0.14),DARK)
		s.draw_rect(r.grow(-4),c,false,1)
		for i in [0.34,0.25,0.17]:
			var a := r.size * float(i)
			s.draw_polyline([p-Vector2(0,a.y),p+Vector2(a.x,0),p+Vector2(0,a.y),p-Vector2(a.x,0),p-Vector2(0,a.y)],Color(c,0.52),1)
		s.draw_circle(p, scale*8,DARK)
		Cards.draw_suit(s,p,1 if cab.theme=="retro" else 3 if cab.theme=="gold" else 0,cab.main,scale*0.47)
		for d in [-1,1]:
			s.draw_circle(p+Vector2(0,d*r.size.y*0.38),1.5,c)
		return
	var suit := int(data.suit)
	var rank := Shoe.rank_label(int(data.rank))
	var ink := Color("#b61944") if suit==1 or suit==3 else Color("#172038")
	var is_wild: bool = wild and data.rank==2
	if is_wild:
		Cabinet.panel(s,r,Color("#caffe0"),Color("#68f0c2"))
	if big:
		s.surface_label_centered_plain(rank,Rect2(r.position+Vector2(2,1),Vector2(r.size.x*0.49,39)),32,ink)
		Cards.draw_suit(s,r.position+Vector2(r.size.x*0.79,19),suit,ink,0.77*width)
		_pip(s,p+Vector2(0,9),suit,ink,1.75*width)
		s.surface_label_centered_plain(rank,Rect2(r.end-Vector2(32,28),Vector2(30,26)),19,ink)
	else:
		s.surface_label_centered_plain(rank,Rect2(r.position, Vector2(r.size.x,24)),21,ink)
		_pip(s,p+Vector2(0,8 if not is_wild else 3),suit,ink,(0.77 if not is_wild else 0.49)*width)
	if is_wild:
		s.surface_label_centered_plain("WILD",Rect2(r.position.x,r.end.y-14,r.size.x,14),11,DARK)


func _pip(s, p: Vector2, suit: int, ink: Color, scale: float) -> void:
	Cards.draw_suit(s,p,suit,ink,scale)
	if suit == 0:
		for side in [-1,1]:
			s.draw_circle(p+Vector2(5*side,1)*scale,6.5*scale,ink)


func _double(s, state: Dictionary, flipping: bool) -> void:
	var view: Dictionary = state.double_up_view
	var resolved := bool(view.get("resolved",false))
	var paid := _money(state, view.at_risk)
	var msg := "Beat the dealer to turn %s into %s" % [paid,_money(state,view.at_risk*2)]
	if resolved and not flipping:
		msg = "DOUBLE UP   /   " + str(view.outcome).to_upper()
	s.surface_label_centered(msg,Rect2(390,150,490,34),19,GOLD)
	for i in 5:
		var selected: bool = i>0 and resolved and i-1 == view.selected_pick
		var r := Rect2(397 + i*94 + (11 if i>0 else 0),204,82,115)
		var face: Dictionary = view.dealer if i==0 else view.picked_card if selected else MASKED
		var edge := cab.main if i==0 else GOLD if selected else Color.TRANSPARENT
		if i>0 and not resolved and not flipping:
			s.surface_add_exact_hit(r,"video_poker_double_pick",i-1)
			if s.surface_region_hovered("video_poker_double_pick",i-1):
				r.position.y -= 6
				edge = WHITE
		var f := 1.0
		if flipping and not state.reduce_motion and (selected or (i==0 and not resolved)):
			f = smoothstep(0,0.9,s.surface_animation_progress("video_poker_flip"))
		_card(s,r,face,f,edge,false)
		var tag := "DEALER" if i==0 else "YOUR PICK" if selected else "PICK %d" % i if not resolved else ""
		s.surface_label_centered(tag, Rect2(r.position.x,325,r.size.x,24),13,WHITE)


func _heat(swap: Dictionary) -> String:
	if swap.is_empty():
		return "Heat"
	if swap.heat == swap.max_heat:
		return "Heat +%d" % swap.heat
	return "Heat +%d to +%d" % [swap.heat,swap.max_heat]


func _sweep(s, state: Dictionary) -> void:
	var meter: Dictionary = state.holdout_meter
	var bar := Rect2(240,398,433,22)
	var desc := "1   PALM"
	if meter.reduce_motion:
		desc = "ONE TAP"
	elif meter.beat_index > 0:
		desc = str(meter.beat_results[0].skill_grade).to_upper() + "   /   2   INSERT"
	s.draw_rect(Rect2(55,391,826,37), DARK)
	s.surface_label_centered(desc,Rect2(56,393,175,32),15,GOLD)
	s.surface_label_centered(_heat(state.swap),Rect2(681,393,193,32),16,RED)
	if meter.reduce_motion:
		s.surface_label_centered("Reduced motion   /   No timing required",bar,15,WHITE)
		return
	s.draw_rect(bar,Color("#622439"))
	for zone in [["close_window",Color("#9c6d29")],["good_window",Color("#10947a")],["perfect_window",GOLD]]:
		var left := maxf(0,meter.target - meter[zone[0]])
		var right := minf(1,meter.target + meter[zone[0]])
		s.draw_rect(Rect2(bar.position.x+left*bar.size.x,bar.position.y,(right-left)*bar.size.x,bar.size.y),zone[1])
	var x := bar.position.x + float(meter.progress)*bar.size.x
	s.draw_rect(Rect2(x-4,393,8,32),DARK)
	s.draw_rect(Rect2(x-2,392,4,34),WHITE)


func _meters(s, state: Dictionary, flipping: bool) -> void:
	var value := _money(state,state.coin_value)
	var cost := "%d coin%s x %s x %d hand%s" % [state.coin_count,"s" if state.coin_count>1 else "",value,state.hand_count,"s" if state.hand_count>1 else ""]
	var paid := "PAID   " + ("--" if flipping else str(state.win_amount_text))
	var bet := "BET   " + str(state.bet_amount_text)
	var bank := str(state.account_balance_text)
	for part in [[55,178,bank,WHITE],[237,294,cost,DIM],[535,165,bet,GOLD],[704,177,paid,MINT]]:
		var r := Rect2(part[0],392,part[1],35)
		s.draw_rect(r,DARK)
		s.draw_rect(r,Color(cab.rim,0.4),false,1)
		s.surface_label_centered(part[2],r.grow(-4),16,part[3])


func _keys(s, state: Dictionary, flipping: bool) -> void:
	var guide: bool = state.guide_page>0
	var betting: bool = not flipping and state.phase in ["idle","settled"] and not guide
	var holding: bool = not flipping and state.phase=="hold" and not guide
	var armed: bool = state.holdout_ready
	var meter: Dictionary = state.holdout_meter
	var can_draw: bool = holding and (not armed or meter.chain_complete)
	cab.key(s,Rect2(43,455,103,56),"BACK" if guide else "HOW TO","PLAY" if not guide else "TO GAME","video_poker_guide",0 if guide else 1,DIM,not flipping)
	cab.key(s,Rect2(153,455,97,56),_money(state,state.coin_value),"PER COIN","video_poker_denom",0,cab.main,betting and state.can_change_coin)
	cab.key(s,Rect2(256,455,73,56),"BET -","","video_poker_bet_down",0,cab.main,betting and state.coin_count>1)
	cab.key(s,Rect2(335,455,73,56),"BET +","","video_poker_bet_one",0,cab.main,betting and state.can_increase)
	cab.key(s,Rect2(414,455,97,56),"MAX BET","5 / HAND" if state.bankroll>=5*state.coin_value*state.hand_count else "AVAILABLE","video_poker_bet_max",0,GOLD,betting and state.can_increase)
	var aux := Rect2(532,455,156,56)
	var main := Rect2(703,452,188,62)
	if state.double_up_available:
		cab.key(s,aux,"DOUBLE UP","RISK "+_money(state,state.pending_double_credits),"video_poker_double",0,cab.second,betting)
	elif armed:
		var free := not bool(state.swap.get("committed",false))
		cab.key(s,aux,"BACK" if free else "COMMITTED","NO HEAT" if free else "ONE ATTEMPT","video_poker_unmark",0,DIM,holding and free)
	else:
		cab.key(s,aux,"CHEAT","PREVIEW SWAP","video_poker_mark",0,cab.second,holding and state.holds.size()<5)
	if armed and not meter.chain_complete:
		var target: bool = meter.beat_kind=="target"
		var title := "TAP CARD %d" % (meter.target_slot+1) if target else "SWAP" if meter.reduce_motion else "PALM"
		cab.key(s,main,title,"","video_poker_palm",meter.target_slot,GOLD,holding and not target,true)
	elif state.phase in ["double_up","double_result"]:
		cab.key(s,main,"PICK A CARD" if state.phase=="double_up" else "RESULT","","",0,DIM,false)
	elif state.phase == "hold":
		cab.key(s,main,"DRAW","","video_poker_draw",0,MINT,can_draw,true)
	else:
		cab.key(s,main,"DEAL","","video_poker_deal",0,GOLD,betting and state.bankroll>=state.bet_credits,true)


const EXAMPLES := {
	"royal_flush":"10 J Q K A, one suit", "natural_royal":"10 J Q K A, one suit, no 2",
	"straight_flush":"Five in order, one suit", "four_kind":"Four of one rank",
	"full_house":"Three of one rank plus a pair", "flush":"All five in the same suit",
	"straight":"Five in order, like 4 5 6 7 8", "three_kind":"Three equal ranks",
	"two_pair":"Two pairs, like 5 5 K K", "jacks_or_better":"J J, Q Q, K K or A A",
	"four_deuces":"All four 2s", "wild_royal":"Royal using at least one 2",
	"five_kind":"Five equal ranks using 2s", "four_aces_kicker":"A A A A and a 2, 3 or 4",
	"four_2_4_kicker":"Four 2s, 3s or 4s plus A, 2, 3 or 4",
	"four_aces":"A A A A", "four_2_4":"Four equal 2s, 3s or 4s", "four_5_k":"Four equal ranks from 5 to K",
}


func _guide(s, state: Dictionary) -> void:
	var page := int(state.guide_page)
	for i in 3:
		var r := Rect2(64+i*272,100,264,40)
		var selected: bool = page==i+1
		var hover: bool = s.surface_region_hovered("video_poker_guide",i+1)
		s.draw_rect(r,cab.main if selected else cab.tint if hover else DARK)
		s.draw_rect(r,cab.main,false,1)
		s.surface_label_centered_plain(["HOW TO PLAY","WINNING HANDS","CHEAT & HEAT"][i],r,17,DARK if selected else WHITE)
		s.surface_add_exact_hit(r,"video_poker_guide",i+1)
	if page == 2:
		var rows: Array = state.paytable_rows
		for i in rows.size():
			var row: Dictionary = rows[i]
			var line := i%7
			var x := 63+int(i/7)*410
			var y := 154+line*33
			s.draw_rect(Rect2(x,y,403,31),Color(DARK,0.72))
			s.surface_label_centered(row.label,Rect2(x+2,y,154,31),15,cab.main)
			s.surface_label_centered(EXAMPLES.get(row.key,row.label),Rect2(x+159,y,239,31),14,WHITE)
		s.surface_label_centered("Rank is the number or letter. Suit is the symbol. Ace can be low in A 2 3 4 5.",Rect2(60,390,816,30),15,GOLD)
		return
	var count := int(state.hand_count)
	var rule := [
		"Match two Jacks, Queens, Kings or Aces. A single lower pair pays nothing.",
		"Each 2 fills a missing card. A pair and a 2 make three of a kind.",
		"Four Aces pay more with a 2, 3 or 4. Four equal 2s to 4s get a bonus with A to 4."
	][count-1] as String
	var lines := [
		["1   Set bet","Bet + adds one coin per hand. Each coin costs %s. Total bet is %s." % [_money(state,state.coin_value),state.bet_amount_text]],
		["2   Deal","You get five cards. Tap a card to keep it. Tap again to release it."],
		["3   Draw","Replace the rest once. You may keep all five or none." if count==1 else "Holds copy to all %d hands. Each draws separately and can redraw discards." % count],
		["This machine",rule],
		["Pay","The lit column shows coins returned per hand. All wins pay automatically."],
		["5 coins","A royal without wilds adds the pot. In 10 J Q K A order, add %s more." % _money(state,state.sequential_bonus)],
		["Double Up","After a clean win, risk the pay. Higher doubles it, lower loses it, ties keep it."],
	]
	if page == 3:
		var w: Dictionary = state.holdout_windows
		var info := "Perfect within %d ms. Good within %d ms. Partial within %d ms." % [w.perfect,w.good,w.close]
		var modifiers: Array[String] = []
		for item in state.holdout_item_modifiers:
			modifiers.append(item.label)
		if state.hat_heat > 0:
			modifiers.append("Poker Hat adds %d heat on a payout" % state.hat_heat)
		lines = [
			["Preview","Tap Cheat after Deal. It finds a better hand by changing one unheld card."],
			["Your choice","Back is free before Palm. Change your holds to protect specific cards."],
			["On success","Only hand 1 gets the swap. Its other four cards stay. Other hands use your holds."],
			["Commit","Tap Swap once. No timing required." if state.reduce_motion else "Press Palm in the gold center. Then tap the lit card in hand 1 on the next pass."],
			["Heat","Gold adds least heat. Green or amber works. Red misses. The worse tap counts."],
			["Risk","A miss draws normally and adds heat. One try per deal. No Double Up after cheating."],
			["Your timing",info if not state.reduce_motion else "Reduced motion gives one untimed swap at perfect grade."],
		]
		if not modifiers.is_empty():
			lines.append(["Active items",", ".join(modifiers)])
	for i in lines.size():
		var y := 151 + i*34
		s.draw_rect(Rect2(63,y,810,32),Color(DARK,0.68 if i%2==0 else 0.32))
		s.surface_label_centered(lines[i][0],Rect2(65,y,142,32),16,cab.main)
		s.surface_label_centered(lines[i][1],Rect2(212,y,650,32),15,WHITE)
