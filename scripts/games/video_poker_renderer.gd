class_name VideoPokerRenderer
extends RefCounted

const Cabinet := preload("res://scripts/games/video_poker_cabinet.gd")
const Cards := preload("res://scripts/games/playing_card_renderer.gd")
const Shoe := preload("res://scripts/core/card_shoe.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const StuckHold := preload("res://scripts/games/video_poker/stuck_hold.gd")
const Glitch := preload("res://scripts/games/video_poker/payout_glitch.gd")
const CoinFlood := preload("res://scripts/games/cheats/coin_flood.gd")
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
var cab := Cabinet.new()
var pay_font: Font
var pay_rows: Array
var pay_lines: Array[TextLine] = []
var pay_positions := PackedVector2Array()


func draw(s, state: Dictionary, _context: Dictionary = {}) -> bool:
	if state.get("surface_renderer") != "card_machine":
		return false
	var flipping: bool = s.surface_animation_active("video_poker_flip")
	cab.draw_shell(s, state, flipping)
	s.surface_still("glass", func() -> void:
		_banner(s, state, flipping)
		if state.easy_mode:
			_guide(s, state, flipping)
		else:
			_pays(s, state, flipping), flipping)
	s.surface_still("cards", func() -> void:
		if state.phase in ["double_up", "double_result"]:
			_double(s, state, flipping)
		else:
			_hands(s, state, flipping), flipping)
	s.surface_still("panel", func() -> void:
		_meters(s, state, flipping)
		_keys(s, state, flipping), [flipping, state.glitch.get("next", -1)])
	_cheats(s, state, flipping)
	return true


# The laser, the open HOLD and the tearing screen sit on top of the machine.
func _cheats(s, state: Dictionary, flipping: bool) -> void:
	var now := int(s.surface_simulation_time_msec())
	var weld: Dictionary = state.weld
	var glitch: Dictionary = state.glitch
	var busy: bool = not weld.is_empty() or glitch.active
	var count := int(state.hand_count)
	if glitch.dead and not flipping:
		Glitch.draw_dead(s, Rect2(55,94,826,292), now)
	elif glitch.active:
		Glitch.draw_glass(s, glitch, Rect2(55,94,826,292), _money(state,int(glitch.win)*int(glitch.times)), now, s.reduce_motion)
		Glitch.draw_keys(s, glitch, now)
	if int(weld.get("slot",-1)) >= 0:
		var box := StuckHold.card_rect(StuckHold.lane(0,count),count,weld.slot)
		StuckHold.draw(s, weld, box, now, state.weld_green, Sight.watching(state.eyes,now,box))
	var fx: Dictionary = state.weld_fx
	if not fx.is_empty():
		StuckHold.draw_joint(s, StuckHold.card_rect(StuckHold.lane(0,count),count,int(fx.slot)), now-int(fx.at), bool(fx.held))
	Sight.draw(s, state.eyes, now, 1.0 if busy else 0.32)
	var cash: Dictionary = state.cash_fx
	if not cash.is_empty():
		CoinFlood.burst(s, Vector2(792,410), 20+10*int(cash.times), now-int(cash.at), s.reduce_motion)
	var verdict: Dictionary = state.trick_verdict
	if not verdict.is_empty():
		Sight.stamp(s, verdict, Vector2(635,258), now-int(verdict.at), 34)


func _money(state: Dictionary, value: int) -> String:
	return Text.format_currency_amount(state.wager_currency, value, true)


func _banner(s, state: Dictionary, flipping: bool) -> void:
	var msg := ""
	var c := cab.main
	if not state.weld.is_empty():
		msg = "PICK THE CARD TO KEEP   /   It comes back on every deal." if int(state.weld.slot)<0 else "PRESS AS THE SPARK CROSSES THE CONTACT   /   Stay out of the laser."
		c = GOLD
	elif state.jam_live:
		msg = "WELDED IN SLOT %d   /   %d DEALS LEFT   /   HEAT +%d A DEAL" % [int(state.jam.slot)+1,int(state.jam.deals),int(state.jam_heat)]
		c = GOLD
		if not state.jam_twins.is_empty():
			msg = "SAME CARD TWICE   /   Draw over it or the machine faults."
			c = RED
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
	if msg.is_empty():
		_rule_strip(s,state,r,flipping)
	else:
		s.surface_label_centered(msg, r.grow(-3),15,c)


# Recessed glass strip above the screen. Show the actual ranks, not a rules paragraph.
func _rank_tile(s, x: float, y: float, rank: String, suit: int, lit: bool = false) -> void:
	var r := Rect2(x,y,27,21)
	var ink := Color("#ae1438") if suit%2 == 1 else Color("#132039")
	if lit:
		s.draw_rect(r.grow(2),GOLD)
	s.draw_rect(r,Color("#fff6e5"))
	s.surface_label_centered_plain(rank,Rect2(x,y,16,21),15,ink)
	Cards.draw_suit(s,Vector2(x+20,y+10),suit,ink,0.37)


func _rule_strip(s, state: Dictionary, r: Rect2, flipping: bool) -> void:
	var mid := r.get_center()
	Cabinet.panel(s,r,cab.rim.darkened(0.23),cab.rim.darkened(0.65))
	s.draw_rect(r.grow(-2),DARK)
	for side in [-1,1]:
		var x: float = mid.x + side*(r.size.x*0.5-13)
		cab.lamp(s,Vector2(x,mid.y),3.5,cab.main,0.8)
		for dy in [-2,2]:
			s.draw_rect(Rect2(minf(x,mid.x+side*238)+9,mid.y+dy,absf(x-mid.x)-256,1), Color(cab.main,0.55))
	var left := "HIGH PAIRS"
	var right := "BET BACK"
	var y := mid.y-10.5
	if cab.theme == "deuces":
		left = "TWOS WILD"
		right = "THREE OF A KIND"
		for i in 3:
			_rank_tile(s,mid.x-122+31*i,y,"2" if i==2 else "K",i,i==2)
			_rank_tile(s,mid.x+10+31*i,y,"K",i)
		s.surface_label_centered_plain("=",Rect2(mid.x-31,y,41,21),19,cab.main)
	elif cab.theme == "gold":
		left = "ACE BONUS"
		for row in state.paytable_rows:
			if row.key=="four_aces_kicker":
				right = "%dx / HAND" % row.mult
				break
		for i in 4:
			_rank_tile(s,mid.x-121+30*i,y,"A",i)
		s.surface_label_centered_plain("+",Rect2(mid.x,y,25,21),20,cab.main)
		s.surface_label_centered_plain("2 / 3 / 4",Rect2(mid.x+25,y,88,21),17,GOLD)
	else:
		var pair := 0
		if not flipping and state.phase=="hold" and state.opening_pay.key=="jacks_or_better" and not state.paying_cards.is_empty():
			pair = state.hand[state.paying_cards[0]].rank
		for i in 4:
			var x := mid.x-130+68*i
			var rank := Shoe.rank_label(11+i)
			_rank_tile(s,x,y,rank,0,pair==11+i)
			_rank_tile(s,x+29,y,rank,1,pair==11+i)
	s.surface_label_centered_plain(left,Rect2(mid.x-241,y,110,21),16,cab.main)
	s.surface_label_centered_plain(right,Rect2(mid.x+132,y,110,21),16,GOLD)


# Shape the fixed pay glass once. The column and winning colors stay live.
func _pay_line(label: String, rect: Rect2, size: int) -> void:
	var line := TextLine.new()
	line.add_string(label,pay_font,size)
	while size>6 and (line.get_size().x>rect.size.x or line.get_size().y>rect.size.y):
		size -= 1
		line.clear()
		line.add_string(label,pay_font,size)
	pay_lines.append(line)
	pay_positions.append((rect.get_center()-line.get_size()*0.5).round())


func _pays(s, state: Dictionary, flipping: bool) -> void:
	var rows: Array = state.paytable_rows
	s.draw_rect(PAY, Color(DARK,0.73))
	s.draw_rect(PAY, Color(cab.main,0.42),false,1)
	s.surface_label("PAYS IN COINS",Vector2(63,146),12,cab.main)
	var cell := 37.0
	var step := 229.0/rows.size()
	var x := 192.0
	if rows != pay_rows or pay_font != s.surface_label_font:
		pay_rows = rows
		pay_font = s.surface_label_font
		pay_lines.clear()
		pay_positions.clear()
		for i in rows.size():
			var row: Dictionary = rows[i]
			var y := 153.0+i*step
			_pay_line("High Pair" if row.key=="jacks_or_better" else row.label,Rect2(59,y,131,step),14)
			for j in 5:
				var pay := int(row.get("max_mult",row.mult) if j==4 else row.mult)*(j+1)
				_pay_line(str(pay),Rect2(x+j*cell,y,cell,step),13)
	s.surface_register_text_protected_rect(PAY)
	var active := int(state.bet_level)
	var column := Rect2(x+cell*active,131,cell,253)
	s.draw_rect(column, Color(cab.main,0.17))
	for i in 5:
		var header := Rect2(x+cell*i,131,cell,20)
		if active == i:
			s.draw_rect(header,cab.main)
		s.surface_label_centered_plain(str(i+1),header,14,DARK if active==i else DIM)
	var target_key := ""
	if not flipping and state.phase=="hold":
		target_key = state.opening_pay.key
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 153.0+i*step
		var win: bool = state.phase=="settled" and not flipping and state.winning_pay_keys.has(row.key)
		var preview: bool = target_key == row.key
		var r := Rect2(57,y,320,step)
		if win or preview:
			s.live(func() -> void:
				s.draw_rect(r,Color(GOLD,0.25+0.11*sin(cab.clock*6))))
			s.draw_rect(r,GOLD,false,1)
		elif i%2 == 0:
			s.draw_rect(r,Color(WHITE,0.048))
		var c := GOLD if win or preview or i==0 else WHITE
		for j in 6:
			var k := 6*i+j
			s.ink.draw_text_line(pay_lines[k],pay_positions[k],c if j==0 or j==active+1 or win or preview else DIM)
	s.draw_rect(column,cab.main,false,1.5)


func _hands(s, state: Dictionary, flipping: bool) -> void:
	var count := int(state.hand_count)
	var phase: String = state.phase
	var top := "DEAL FIVE CARDS"
	var hint := "Tap cards to keep them. Draw replaces the rest once."
	var c := cab.main
	if count > 1:
		top = "ONE DEAL   /   %d HANDS" % count
		hint = "Hold once. Each hand draws and pays separately."
	if state.easy_mode and phase=="idle":
		hint = "Gold marks suggested holds."
	if flipping:
		top = "DEALING" if phase=="hold" else "DRAWING"
		hint = ""
	elif not state.weld.is_empty():
		c = GOLD
		top = "OPEN HOLD   /   +%d HEAT" % int(state.weld_heat)
		hint = "The machine still deals a full deck. The same card twice is a fault."
	elif phase == "hold":
		var made: Dictionary = state.opening_pay
		top = "%d HELD    /    DRAW REPLACES %d" % [state.holds.size(), 5-state.holds.size()]
		if made.mult > 0:
			top = "Showing %s   /   %d held" % ["High Pair" if made.key=="jacks_or_better" else made.label,state.holds.size()]
		hint = "Tap a card to hold it. Tap again to release."
		if count > 1:
			hint = "Tap to hold in all %d hands. Draw replaces the rest." % count
		if not state.paying_cards.is_empty():
			hint = "Paying cards held. Draw replaces the rest."
			for i in state.paying_cards:
				if not state.holds.has(i):
					hint = "Tap the gold cards to keep this paying hand."
					break
		if state.easy_mode:
			if state.holds == state.suggested_holds:
				hint = "Tap any card to change your picks."
			elif state.suggested_holds.is_empty():
				hint = "Release All lets you draw five new cards."
			elif state.holds.any(func(i): return not i in state.suggested_holds):
				hint = "Tap extra holds to release them or press Hold Picks."
			else:
				hint = "Tap gold or press Hold Picks."
		elif state.poker_hat_strategy_active:
			hint = "Poker Hat   /   " + state.recommended_hold_text
		if not state.jam_twins.is_empty():
			hint = "Leave the second copy out of your holds."
			c = RED
	elif phase == "settled":
		c = GOLD if state.win_credits > 0 else DIM
		top = "PAID AUTOMATICALLY" if state.win_credits > 0 else "NO PAY"
		hint = "Set your bet and press Deal for a new hand."
		if state.double_up_available:
			hint = "Deal keeps your pay. Double Up risks %s." % _money(state,state.pending_double_credits)
		if not state.last_double.is_empty():
			top = "DOUBLE UP   /   " + state.last_double.to_upper()
		if state.stuck_fault:
			top = "MACHINE FAULT"
			hint = "It showed the same card twice. The weld let go."
			c = RED
	s.surface_label_centered(top, Rect2(390,129,490,26),18,c)
	s.surface_label_centered(hint, Rect2(389,359,492,27),15,WHITE)
	var progress := float(s.surface_animation_progress("video_poker_flip")) if flipping else 1.0
	for h in count:
		var lane := StuckHold.lane(h,count)
		_lane(s,state,h,lane,flipping,progress)


func _lane(s, state: Dictionary, h: int, lane: Rect2, flipping: bool, progress: float) -> void:
	var cards: Array = state.display_hands[h] if h < state.display_hands.size() else state.hand
	var result: Dictionary = state.hand_results[h] if h < state.hand_results.size() else {}
	var count := int(state.hand_count)
	var paying := not flipping and int(result.get("total",0)) > 0
	var fault: bool = not flipping and state.stuck_fault and result.get("pay_label","") == "Fault"
	var line := RED if fault else GOLD if paying else cab.main
	s.draw_rect(lane,Color(DARK,0.44))
	s.draw_rect(lane,Color(line,0.78 if paying or fault else 0.24),false,1)
	var title := "HAND %d" % (h+1)
	if state.phase == "settled" and not flipping:
		title += "   %s" % ("High Pair" if result.get("pay_key")=="jacks_or_better" else result.get("pay_label","No Pay"))
		if paying:
			title += "   " + _money(state,result.total)
	elif count > 1:
		title += "   SHARED HOLDS"
	else:
		title = ""
	var title_h := 19.0 if count == 3 else 27.0
	if not title.is_empty():
		s.surface_label_centered(title,Rect2(lane.position,Vector2(lane.size.x,title_h)),14,line)
	elif state.phase=="idle":
		for i in 4:
			Cards.draw_suit(s,Vector2(lane.get_center().x-39+i*26,lane.position.y+15),i,cab.main if i%2==0 else cab.second,0.5)
	var w := StuckHold.card_rect(lane,count,0).size.x
	var height := StuckHold.card_rect(lane,count,0).size.y
	var y := StuckHold.card_rect(lane,count,0).position.y
	var opening: bool = not state.weld.is_empty()
	var picking: bool = opening and int(state.weld.slot) < 0
	for i in 5:
		var slot := StuckHold.card_rect(lane,count,i)
		var held: bool = state.phase=="hold" and state.holds.has(i)
		var changing: bool = state.phase=="hold" or i in result.get("drawn_indices",[])
		var tap: bool = state.phase=="hold" and not flipping
		var action := "video_poker_hold"
		var welded: bool = not flipping and (int(state.jam.get("slot",-1))==i if state.phase=="hold" else int(state.stuck_slot)==i)
		var twin: bool = not flipping and i in state.jam_twins
		var advised: bool = not flipping and not opening and not held and i in state.paying_cards
		if state.easy_mode:
			advised = not flipping and not held and i in state.suggested_holds
		elif state.poker_hat_strategy_active:
			advised = not flipping and not opening and not held and not state.strategy_hint_pending and i in state.recommended_holds
		if opening:
			tap = tap and h==0 and (picking or int(state.weld.slot)==i)
			action = "video_poker_weld"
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
				badge = "HOLD" if state.easy_mode else "HOLD?" if state.poker_hat_strategy_active else "TAP"
				color = GOLD
			if opening:
				badge = "PICK" if picking and h==0 else ""
				color = GOLD if picking and h==0 else DIM
			if twin:
				badge = "TWICE"
				color = RED
		if welded:
			badge = "WELDED"
			color = MINT
		var scoring: bool = paying and i in result.scoring_indices
		var edge := StuckHold.HOT if welded else RED if twin else GOLD if scoring or advised or (picking and h==0 and tap) else MINT if held else WHITE if hovered else Color.TRANSPARENT
		if held or hovered:
			slot.position.y -= 3 if count==3 else 6
		var turn := 1.0
		if flipping and changing and not state.reduce_motion:
			var order := i if state.phase=="hold" else h*5+i
			var total := 5 if state.phase=="hold" else count*5
			turn = smoothstep(0.0,1.0,(progress - 0.64*order/(total-1))*2.8)
		_card(s,slot,card,turn,edge,state.cabinet_theme=="deuces")
		if not badge.is_empty():
			var tag := Rect2(slot.position.x, y+height+2,w,15)
			if welded:
				var bead := tag
				var left := int(state.jam.get("deals",1))
				s.live(func() -> void: StuckHold.draw_bead(s,bead,left,int(s.surface_simulation_time_msec())))
				s.live(func() -> void: s.surface_label_centered_plain("WELDED" if count==1 else "WELD",Rect2(bead.position+Vector2(8,0),bead.size-Vector2(8,0)),12 if count==1 else 10,WHITE))
				continue
			s.draw_rect(tag,color if held or twin else Color(DARK,0.55))
			s.surface_label_centered_plain(badge,tag,12,DARK if held or twin else color)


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
	var guide: bool = state.easy_mode
	var betting: bool = not flipping and state.phase in ["idle","settled"]
	var holding: bool = not flipping and state.phase=="hold"
	var weld: Dictionary = state.weld
	var glitch: Dictionary = state.glitch
	if glitch.active:
		_glitch_keys(s, state)
		return
	if not weld.is_empty():
		holding = false
	cab.key(s,Rect2(43,455,103,56),"EASY ON" if guide else "HOW TO","TAP TO EXIT" if guide else "PLAY","video_poker_guide",0 if guide else 1,MINT if guide else DIM,not flipping and weld.is_empty())
	cab.key(s,Rect2(153,455,97,56),_money(state,state.coin_value),"PER COIN","video_poker_denom",0,cab.main,betting and state.can_change_coin)
	cab.key(s,Rect2(256,455,73,56),"BET -","","video_poker_bet_down",0,cab.main,betting and state.coin_count>1)
	cab.key(s,Rect2(335,455,73,56),"BET +","","video_poker_bet_one",0,cab.main,betting and state.can_increase)
	cab.key(s,Rect2(414,455,97,56),"MAX BET","5 / HAND" if state.bankroll>=5*state.coin_value*state.hand_count else "AVAILABLE","video_poker_bet_max",0,GOLD,betting and state.can_increase)
	var aux := Rect2(532,455,156,56)
	var main := Rect2(703,452,188,62)
	if state.double_up_available and (glitch.available or glitch.hand_pay):
		cab.key(s,Rect2(526,455,81,56),"DOUBLE","RISK "+_money(state,state.pending_double_credits),"video_poker_double",0,cab.second,betting)
		cab.key(s,Rect2(613,455,81,56),"GLITCH" if glitch.available else "GLITCH","+%d HEAT" % int(glitch.heat) if glitch.available else "HAND PAY","video_poker_glitch",0,RED,betting and glitch.available)
	elif state.double_up_available:
		cab.key(s,aux,"DOUBLE UP","RISK "+_money(state,state.pending_double_credits),"video_poker_double",0,cab.second,betting)
	elif glitch.available:
		cab.key(s,aux,"GLITCH","+%d HEAT" % int(glitch.heat),"video_poker_glitch",0,RED,betting)
	elif guide:
		var matched: bool = state.holds == state.suggested_holds
		var picks := "RELEASE ALL" if state.suggested_holds.is_empty() else "HOLD PICKS"
		cab.key(s,aux,picks if holding and not matched else "PICKS SET" if holding else "HOLD PICKS","EASY MODE","video_poker_suggest",0,GOLD,holding and not matched)
	elif state.assisted_hand:
		cab.key(s,aux,"CHEAT OFF","GUIDED HAND","",0,DIM,false)
	elif not weld.is_empty():
		cab.key(s,aux,"BACK","NO HEAT","video_poker_unmark",0,DIM,true)
	elif not state.jam.is_empty():
		var left := "%d DEAL%s LEFT" % [int(state.jam.deals),"" if int(state.jam.deals)==1 else "S"]
		cab.key(s,aux,"KNOCK LOOSE" if betting else "WELDED",left,"video_poker_unjam",0,StuckHold.HOT,betting)
	else:
		cab.key(s,aux,"STICK A HOLD","+%d HEAT" % int(state.weld_heat),"video_poker_mark",0,cab.second,holding)
	if not weld.is_empty():
		var picked := int(weld.slot)
		cab.key(s,main,"PICK A CARD" if picked<0 else "WELD","","video_poker_weld" if picked>=0 else "",maxi(0,picked),GOLD,picked>=0,true)
	elif state.phase in ["double_up","double_result"]:
		cab.key(s,main,"PICK A CARD" if state.phase=="double_up" else "RESULT","","",0,DIM,false)
	elif state.phase == "hold":
		cab.key(s,main,"DRAW","","video_poker_draw",0,MINT,holding,true)
	else:
		cab.key(s,main,"DEAL","","video_poker_deal",0,GOLD,betting and state.bankroll>=state.bet_credits,true)


# The Glitch key follows the same loose key as the beat shortcut.
func _glitch_keys(s, state: Dictionary) -> void:
	for i in 2:
		var key: Rect2 = Glitch.KEYS[i]
		cab.key(s,key,"PER COIN" if i==0 else "BET +","","video_poker_glitch_tap",i,Glitch.CYAN if i==0 else Glitch.PINK,true)
	var beat := int(state.glitch.next) % 2
	cab.key(s,Glitch.BEAT_KEY,"TAP ON BEAT","PER COIN" if beat==0 else "BET +","video_poker_glitch_tap",beat,Glitch.CYAN if beat==0 else Glitch.PINK,true,true)
	cab.key(s,Rect2(703,452,188,62),"CASH OUT",_money(state,int(state.glitch.win)*int(state.glitch.times)),"video_poker_glitch_cash",0,GOLD,true,true)


func _reason(state: Dictionary) -> String:
	var picks: Array = state.suggested_holds
	if picks.is_empty():
		return "Try five fresh cards."
	if state.opening_pay.mult > 0:
		return "These cards already pay."
	if cab.theme == "deuces" and picks.any(func(i): return state.hand[i].rank == 2):
		return "A 2 can be any missing card."
	if picks.size() == 2 and state.hand[picks[0]].rank == state.hand[picks[1]].rank:
		return "Try for three of a kind."
	if picks.size() == 4:
		var suit: int = state.hand[picks[0]].suit
		if picks.all(func(i): return state.hand[i].suit == suit):
			return "One more of that suit makes a flush."
		return "Five in a row make a straight."
	return "Try to pair a high card."


func _guide(s, state: Dictionary, flipping: bool) -> void:
	# Use just the pay glass. All wager controls and live cards stay in place.
	s.draw_rect(PAY,DARK)
	s.draw_rect(PAY,cab.main,false,1)
	s.draw_rect(Rect2(56,130,322,38),Color(cab.main,0.15))
	cab.lamp(s,Vector2(73,149),4,MINT,1.0)
	s.surface_label("EASY MODE",Vector2(86,155),17,MINT)
	s.surface_label_centered_plain("CHEATS OFF",Rect2(207,131,116,36),13,DIM)
	var close := Rect2(339,130,38,38)
	if not flipping:
		s.surface_add_exact_hit(close,"video_poker_guide",0)
		if s.surface_region_hovered("video_poker_guide",0):
			s.draw_rect(close,Color(cab.main,0.35))
	for dy in [-7,7]:
		s.draw_line(close.get_center()+Vector2(-7,dy),close.get_center()+Vector2(7,-dy),WHITE,2)
	var step := 0
	var prompt := "Choose your bet"
	var detail := "Press Deal for five cards."
	var foot := "Keep any cards and draw once."
	var middle: String = state.bet_amount_text + " TOTAL"
	if flipping:
		step = 1 if state.phase=="hold" else 2
		prompt = "Dealing..." if step==1 else "Drawing..."
		detail = ""
		foot = ""
		middle = ""
	elif state.phase=="hold":
		var ready: bool = state.holds == state.suggested_holds
		step = 2 if ready else 1
		prompt = "Keep this card" if state.suggested_holds.size()==1 else "Keep these cards"
		if ready:
			prompt = "Press Draw"
		elif state.suggested_holds.is_empty():
			prompt = "Release all cards"
		middle = ""
		detail = _reason(state)
		foot = "One draw per hand." if state.hand_count==1 else "Picks apply to all %d hands." % state.hand_count
	elif state.phase in ["double_up","double_result"]:
		step = 2
		prompt = "Pick one card" if state.phase=="double_up" else "Double Up"
		middle = "ACE HIGH"
		detail = "Higher wins. A tie keeps your pay."
		foot = "Lower loses the amount at risk."
	elif state.phase=="settled":
		prompt = "Next hand"
		detail = "Press Deal to play again."
		foot = "Double Up risks your pay." if state.double_up_available else "Close Easy Mode to see payouts."
	elif state.bet_credits > state.bankroll:
		prompt = "Not enough funds"
		detail = "Check the minimum bet."
		foot = ""
	elif state.coin_count==5:
		foot = "A natural royal also wins the pot."
	elif state.hand_count>1:
		foot = "Each hand draws and pays separately."
	for i in 3:
		var cell := Rect2(65+i*102,178,99,25)
		s.draw_rect(cell,cab.main if step==i else Color(cab.main,0.1))
		s.surface_label_centered_plain(["1  DEAL","2  HOLD","3  DRAW"][i],cell,14,DARK if step==i else DIM)
	s.surface_label_centered(prompt,Rect2(62,214,310,36),22,WHITE)
	if state.phase=="hold" and not flipping:
		for i in 5:
			var card: Dictionary = state.hand[i]
			var x := 109+i*47
			var kept: bool = i in state.suggested_holds
			if kept:
				_rank_tile(s,x,269,Shoe.rank_label(card.rank),card.suit,true)
			else:
				s.draw_rect(Rect2(x,269,27,21),Color(DIM,0.15))
				s.draw_rect(Rect2(x+8,279,11,2),DIM)
	else:
		s.surface_label_centered(middle,Rect2(63,256,308,43),21,GOLD)
	s.surface_label_centered(detail,Rect2(62,305,310,30),16,WHITE)
	s.draw_rect(Rect2(78,344,278,1),Color(cab.main,0.4))
	s.surface_label_centered_plain(foot,Rect2(62,349,310,31),15,DIM)
