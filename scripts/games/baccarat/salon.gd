extends "res://scripts/games/salon_cards.gd"

const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Money := preload("res://scripts/ui/player_text.gd")
const Cheats := preload("res://scripts/games/baccarat/cheats.gd")
const BLUE := Color("#85dafa")
const LACQUER := Color("#511f32")
const GRAPE := Color("#201522")
const ETCH := Color("#efc88973")
const SHOE_POS := Vector2(755, 53)
const SCALE := 1.1
const SQUEEZE := Rect2(365, 158, 108, 62)
const SEATS := [Vector2(303, 84), Vector2(542, 84), Vector2(184, 84), Vector2(661, 84)]
const CHIPS := [Color("#3380a4"), Color("#be3c4a"), Color("#c08832"), Color("#17896b"), Color("#7856ab"), Color("#242333")]


static func draw(s, state: Dictionary) -> void:
	var clock := Cast._surface_clock(s)
	var open: bool = state.phase == "betting" and not state.get("table_game_host_retry_available", false)
	s.surface_set_button_focus_default(default_control(state))
	stage(s, clock)
	company(s, state, clock, open)
	history(s, state)
	shoe(s, state)
	var marks := Cheats.live_marks(state)
	Cheats.draw(s, state, marks, open)
	rail(s, state, open)
	wagers(s, state, open, clock)
	cards(s, state, marks)
	guidance(s, state)


static func default_control(state: Dictionary) -> String:
	if state.get("table_game_host_retry_available", false):
		return "table_game_retry_pending"
	if state.shoe_read_active:
		return "baccarat_shoe_read_answer"
	if state.cheat_guide != "":
		return "baccarat_read_shoe" if state.cheat_guide == "shoe" else "baccarat_edge_sort"
	if state.edge_sort_ready and state.phase == "betting":
		return "baccarat_edge_sort_answer" if state.edge_sort_answers.size() < state.edge_sort_length else "baccarat_edge_sort"
	return "baccarat_deal" if state.total_wager_cost > 0 and state.can_deal else "baccarat_chip"


static func tone(side: String) -> Color:
	return BLUE if side.begins_with("player") else ROSE if side.begins_with("banker") else GOLD


static func money(state: Dictionary, amount: int) -> String:
	return Money.format_currency_amount(state.wager_currency, amount)


static func seat(zone: String, slot: int) -> Vector2:
	return Vector2(186 if zone == "player" else 495, 147) + Vector2(55 * slot, 0)


static func stage(s, clock: float) -> void:
	# Leave the actual room visible above the far rail. The brass inlay and
	# two-tone felt follow a single curve across both hands.
	wash(s, Rect2(0, 0, 900, 140), Color(INK, 0.04), Color(INK, 0.52))
	var path := PackedVector2Array()
	var dye := PackedColorArray()
	for i in range(41):
		var x := i * 22.5
		var bend := pow(absf(x - 450) / 450, 2.3)
		path.append(Vector2(x, 90 + 43 * bend))
		dye.append(Color("#17555f").lerp(Color("#0a2333"), bend))
	for layer in [[36, INK], [32, BRASS], [28, Color("#45182a")], [20, Color("#932f45")], [13, LACQUER]]:
		s.draw_polyline(path, layer[1], layer[0], true)
	var field := path.duplicate()
	field.append_array([Vector2(900, 350), Vector2(0, 350)])
	dye.append_array([Color("#071925"), Color("#071925")])
	s.draw_polygon(field, dye)
	s.draw_polyline(path, GRAPE, 7)
	s.draw_polyline(path, GOLD, 2)
	for i in range(1, 40):
		var v := pow(maxf(0, cos(i * 0.27 - clock * 0.6)), 9.0)
		s.draw_line(path[i - 1], path[i], Color(IVORY, v * 0.68), 2)
		if i % 3 == 0:
			diamond(s, path[i] - Vector2(0, 8), Vector2(4, 3), GOLD)
	for sign_x in [-1, 1]:
		var x: int = 419 + 253 * sign_x
		s.draw_line(Vector2(x, 134), Vector2(x, 306), ETCH)
		for y in [130, 219, 310]:
			diamond(s, Vector2(x, y), Vector2(3, 4), GOLD)
	wash(s, Rect2(0, 345, 900, 85), Color("#6c2a32"), Color("#25101b"))
	for y in [345, 348, 426]:
		s.draw_line(Vector2(0, y), Vector2(900, y), GOLD if y == 345 else BRASS, 1)


static func company(s, state: Dictionary, clock: float, open: bool) -> void:
	panel(s, Rect2(12, 12, 110, 59))
	s.surface_label_centered("BACCARAT", Rect2(17, 19, 100, 22), 16, GOLD)
	s.surface_label_centered(state.table_name, Rect2(17, 41, 100, 20), 10, IVORY)
	var dealing: bool = state.phase == "dealing"
	var reach := sin(PI * fposmod(float(state.hand_elapsed_msec) / 520, 1.0)) if dealing and not state.reduce_motion else 0.0
	Cast._draw_table_character(s, {
		"identity": state.dealer_name, "role": "dealer", "formal": true,
		"accent": GOLD, "jacket": GRAPE, "uniform_accent": state.dealer_profile.get("uniform_accent", "black vest"),
		"pose": "deal" if dealing else "watching", "blink": fposmod(clock, 3.4) > 3.25,
		"eye_offset": 2 * cos(clock * 2), "head_y": 2 * reach, "body_bob": 2 * reach,
	}, Vector2(422, 92), 1.09, clock)
	panel(s, Rect2(370, 92, 104, 23))
	s.surface_label_centered(state.dealer_name.to_upper(), Rect2(373, 94, 98, 19), 11, GOLD)
	for i in range(mini(SEATS.size(), state.patrons.size())):
		var p: Vector2 = SEATS[i]
		var patron: Dictionary = state.patrons[i]
		var t := clock + float(patron.animation_offset) / 1000
		var tell: bool = patron.watching_player and (patron.active_snitch_risk >= patron.snitch_threshold or fposmod(t, 2.2) > 1.7)
		var ink: Color = ROSE if tell else IVORY
		Cast._draw_table_character(s, {
			"role": "patron", "identity": patron.name, "formal": true, "accent": ink,
			"hair": Cast._patron_hair_color(patron), "jacket": Cast._patron_jacket_color(patron),
			"silhouette": patron.silhouette, "seat_style": patron.seat_style,
			"pose": "snitch" if tell else "idle", "blink": fposmod(t, 3.0) > 2.85,
			"eye_offset": -1.5 if p.x > 420 else 1.5, "body_bob": sin(t * 2),
		}, p, 0.88, t)
		var stake: Dictionary = patron.visible_bet
		var r := Rect2(p - Vector2(55, 9), Vector2(110, 43))
		panel(s, r)
		var name := "Watching" if tell else str(patron.name)
		s.surface_label_centered("%s   %s  %d" % [name, stake.label, stake.stake], Rect2(r.position + Vector2(3, 0), Vector2(104, 17)), 10, ink)
		for j in range(2):
			var box := Rect2(r.position + Vector2(4 + 53 * j, 17), Vector2(49, 21))
			Cheats.button(s, box, "WITH" if j == 0 else "FADE", "baccarat_patron_bet", i + j * 100, MINT if j == 0 else ROSE, open)
		s.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + r.size.x * patron.rapport / 100.0, r.end.y), MINT, 2)


static func history(s, state: Dictionary) -> void:
	var road: Dictionary = state.baccarat_road
	panel(s, Rect2(10, 137, 149, 204))
	s.surface_label_centered("HAND HISTORY", Rect2(15, 142, 139, 17), 11, GOLD)
	var origin := Vector2(18, 164)
	var cell := 11.0
	var paper := Rect2(origin, Vector2(road.columns, road.rows) * cell)
	docket(s, paper.grow(4))
	for i in range(1, road.columns):
		s.draw_line(origin + Vector2(i * cell, 0), origin + Vector2(i * cell, paper.size.y), Color(BRASS, 0.5))
	for i in range(1, road.rows):
		s.draw_line(origin + Vector2(0, i * cell), origin + Vector2(paper.size.x, i * cell), Color(BRASS, 0.5))
	for bead in road.beads:
		var pos := origin + (Vector2(bead.column, bead.row) + Vector2(0.5, 0.5)) * cell
		var ink := Color("#1d507f") if bead.winner == "player" else Color("#ab243b") if bead.winner == "banker" else Color("#186348")
		s.draw_circle(pos, 5.0, ink)
		s.surface_label_centered_plain(str(bead.winner).left(1).to_upper(), Rect2(pos - Vector2(5, 5), Vector2(10, 10)), 8, IVORY)
	for i in range(3):
		var side: String = ["player", "banker", "tie"][i]
		s.surface_label_centered("%s %d" % [side.left(1).to_upper(), road[side + "_count"]], Rect2(15 + i * 46, 238, 46, 18), 11, tone(side))
	s.draw_line(Vector2(21, 259), Vector2(148, 259), BRASS)
	s.surface_label_centered("CLOSEST TO 9", Rect2(14, 264, 141, 17), 11, GOLD)
	for i in range(3):
		var text: String = ["Use the last digit only.", "Ace = 1    10 / J / Q / K = 0", "A tie returns both sides."][i]
		s.surface_label_centered(text, Rect2(15, 282 + i * 16, 139, 17), 10, IVORY)


static func shoe(s, state: Dictionary) -> void:
	var r := Rect2(738, 53, 145, 65)
	wash(s, r, Color("#873d39"), Color("#2b1020"))
	rim(s, r, GOLD)
	for i in range(5):
		s.draw_rect(Rect2(747 + 2 * i, 63 - i * 2, 36, 49), BRASS if i % 2 == 0 else IVORY)
	back(s, Rect2(SHOE_POS, Vector2(36, 49)))
	wash(s, Rect2(741, 99, 55, 16), LACQUER, GRAPE)
	s.surface_label_centered("SHOE", Rect2(741, 99, 55, 16), 10, GOLD)
	s.surface_label_centered("%d left" % state.shoe_remaining, Rect2(797, 60, 80, 20), 13, IVORY)
	var size := float(state.shoe_penetration.total_cards)
	var cut := 802 + 70 * float(state.cut_card_remaining) / size
	s.draw_rect(Rect2(802, 84, 70, 6), INK)
	s.draw_rect(Rect2(802, 84, 70 * state.shoe_remaining / size, 6), IVORY)
	s.draw_line(Vector2(cut, 81), Vector2(cut, 93), ROSE, 3)
	s.surface_label_centered("Shuffling next" if state.reshuffle_pending else "Cut at %d" % state.cut_card_remaining, Rect2(797, 94, 80, 18), 10, GOLD)


static func rail(s, state: Dictionary, open: bool) -> void:
	panel(s, Rect2(10, 354, 289, 65))
	var denoms: Array = state.chip_denominations
	var pitch := 280.0 / denoms.size()
	var selected := int(state.selected_chip)
	s.surface_label_centered("CHOOSE CHIPS     MIN %d     MAX %d" % [state.table_minimum, state.table_maximum], Rect2(14, 355, 281, 17), 10, GOLD)
	for i in range(denoms.size()):
		var p := Vector2(14 + pitch * (0.5 + i), 394)
		var hot: bool = open and (s.surface_region_hovered("baccarat_chip", i) or s.surface_has_button_focus("baccarat_chip", i))
		var active := selected == int(denoms[i])
		if hot:
			s.draw_circle(p, 21, IVORY, false, 1)
		chip(s, p, denoms[i], minf(16, pitch * 0.4), CHIPS[i % CHIPS.size()], active)
		if open:
			s.surface_add_focusable_hit(Rect2(p - Vector2(pitch * 0.46, 21), Vector2(pitch * 0.92, 42)), "baccarat_chip", i)
	panel(s, Rect2(308, 354, 157, 65))
	var amount := int(state.total_wager_cost)
	if state.phase != "betting":
		amount = 0
		for stake in state.last_result.bets.values():
			amount += int(stake)
	s.surface_label_centered("YOUR BET", Rect2(312, 356, 149, 16), 10, GOLD)
	s.surface_label_centered(money(state, amount), Rect2(312, 371, 149, 23), 17, IVORY)
	s.surface_label_centered("Fees paid   %s" % money(state, state.commission_owed), Rect2(312, 395, 149, 18), 10, ROSE)
	if state.get("table_game_host_retry_available", false):
		s.surface_label_centered("Hand pending", Rect2(477, 363, 142, 45), 14, IVORY)
		Cheats.button(s, Rect2(628, 363, 120, 45), "RETRY", "table_game_retry_pending", 0, GOLD, true, true)
		Cheats.button(s, Rect2(760, 363, 126, 45), "CANCEL", "table_game_cancel_pending", 0, IVORY, state.table_game_host_cancel_available)
		return
	for i in range(3):
		var id: String = ["undo", "clear", "rebet"][i]
		Cheats.button(s, Rect2(476 + i * 83, 364, 76, 44), id.to_upper(), "baccarat_" + id, 0, MINT if i == 2 else IVORY, open and state["can_" + id])
	var label: String = "SIT OUT" if amount == 0 else "DEAL"
	if state.phase != "betting":
		label = "DEALING" if state.phase == "dealing" else "SETTLING"
	elif not state.can_deal:
		label = "ADD %d" % maxi(0, state.table_minimum - amount)
	Cheats.button(s, Rect2(730, 358, 156, 55), label, "baccarat_deal", 0, GOLD, open and state.can_deal, amount > 0)


static func wagers(s, state: Dictionary, open: bool, clock: float) -> void:
	var bets: Dictionary = state.baccarat_bets if state.phase == "betting" else state.last_result.bets
	var edge: Dictionary = state.edge_sort_edge if open else {}
	var settled: bool = state.phase == "payout"
	for i in range(state.bet_targets.size()):
		var target: Dictionary = state.bet_targets[i]
		var r: Rect2 = target.rect
		var side: String = target.id
		var ink := tone(side)
		var stake := int(bets.get(side, 0))
		var hot: bool = open and (s.surface_region_hovered("baccarat_bet", i) or s.surface_has_button_focus("baccarat_bet", i))
		var suggested: bool = side == edge.get("predicted_bet", "") or side == edge.get("side_bet_hint", "")
		var lit := stake > 0 or hot
		var fill := Color("#0c4059") if side.begins_with("player") else LACQUER if side.begins_with("banker") else Color("#553822")
		wash(s, r, fill.lightened(0.22 if lit else 0.05), fill.darkened(0.38))
		rim(s, r, IVORY if hot else ink if lit else ink.darkened(0.26))
		if suggested:
			s.draw_rect(r.grow(-3), Color(GOLD, 0.8 + 0.18 * sin(clock * 4)), false, 2)
			diamond(s, Vector2(r.get_center().x, r.position.y), Vector2(6, 5), GOLD)
		var odds := "%d to 1" % target.payout
		if side == "banker":
			odds += "   −%d%% fee" % roundi(state.rules.banker_commission_rate * 100)
		var paid := false
		if settled and stake > 0:
			for outcome in state.last_result.bet_results:
				if outcome.id == side:
					odds = "PUSH" if outcome.push else "WIN +%d" % outcome.net if outcome.won else "LOST %d" % stake
					ink = IVORY if outcome.push else MINT if outcome.won else ROSE
					paid = bool(outcome.won)
					s.draw_rect(r.grow(-2), ink, false, 2)
					break
		var stack_w := (40 if side == "tie" else 51) if stake > 0 else 0
		var width := r.size.x - stack_w
		if target.type == "pair":
			s.surface_label_centered(target.label, Rect2(r.position + Vector2(3, 0), Vector2(width * 0.62, r.size.y)), 11, IVORY)
			s.surface_label_centered(odds, Rect2(r.position + Vector2(width * 0.63, 0), Vector2(width * 0.35, r.size.y)), 10, ink)
		else:
			s.surface_label_centered(target.label, Rect2(r.position + Vector2(6, 5), Vector2(width - 12, 25)), 17, IVORY)
			s.surface_label_centered(odds, Rect2(r.position + Vector2(6, 29), Vector2(width - 12, 19)), 11, ink)
		if stake > 0:
			var p := Vector2(r.end.x - stack_w * 0.54, r.get_center().y)
			var rad := 9.0 if target.type == "pair" else 13.0
			var nearest := Cast.closest_chip(stake, state.chip_denominations)
			var color: Color = CHIPS[clampi(state.chip_denominations.find(nearest), 0, CHIPS.size() - 1)]
			var height := mini(3, int(stake / 25))
			if paid:
				var t := 1.0 if state.reduce_motion else smoothstep(0.08, 0.66, s.surface_elapsed("baccarat_payout"))
				p.y -= 5.0 * sin(t * PI)
				color = color.lerp(MINT, t * 0.7)
				height += roundi(2 * t)
			for j in range(height):
				s.draw_circle(p + Vector2(0, height - j * 2), rad, color.darkened(0.35 + 0.2 * (j % 2)))
			chip(s, p - Vector2(0, height), stake, rad, color, true)
		if open:
			s.surface_add_focusable_hit(r, "baccarat_bet", i)


static func cards(s, state: Dictionary, marks: Dictionary) -> void:
	var hand: Dictionary = state.last_hand
	var flying: bool = state.phase == "dealing"
	var totals := {"player": 0, "banker": 0}
	var seen := {"player": 0, "banker": 0}
	var winner := "" if flying else str(hand.get("winner", ""))
	for side in ["player", "banker"]:
		for i in range(3):
			var box := Rect2(seat(side, i), CARD * SCALE)
			s.draw_rect(box, Color(INK, 0.12))
			s.draw_rect(box, Color(tone(side), 0.20), false, 1)
			if hand.is_empty():
				diamond(s, box.get_center(), Vector2(8, 13), Color(tone(side), 0.15))
				diamond(s, box.get_center(), Vector2(5, 9), Color("#113641"))
	var elapsed := int(state.hand_elapsed_msec)
	if flying and not state.reduce_motion:
		elapsed = maxi(elapsed, int(s.surface_simulation_time_msec()) - int(state.last_result.resolved_at_msec))
	var squeeze: Dictionary = state.baccarat_squeeze_reveal
	for event in state.deal_animation_events:
		if event.type != "card" or (flying and elapsed < event.delay_msec):
			continue
		var side: String = event.zone
		var slot := int(event.zone_card_slot)
		var dest := seat(side, slot)
		var t := clampf(float(elapsed - event.delay_msec) / event.duration_msec, 0, 1) if flying else 1.0
		var pos := dest
		var lift := 0.0
		var angle := 0.0
		var turn := smoothstep(0.55, 0.96, t)
		if state.reduce_motion:
			turn = 1.0
		elif t < 1:
			var travel := 1 - pow(1 - t, 2.35)
			pos = SHOE_POS.lerp(dest, travel)
			lift = 13 * sin(t * PI)
			angle = -0.12 * (1.0 - t) - 0.08 * sin(PI * t)
		if flying and not squeeze.is_empty() and side == squeeze.target_zone and slot == squeeze.card_slot:
			var progress := maxf(float(state.baccarat_squeeze_progress), smoothstep(0.70, 1.0, float(elapsed - squeeze.delay_msec) / squeeze.duration_msec))
			turn = minf(turn, progress)
			lift += 4 * sin(PI * turn)
			angle -= 0.09 * sin(PI * turn)
		card(s, event.card, pos, SCALE, lift, turn, angle)
		if turn >= 0.5:
			var rank := int(event.card.rank)
			var value := 1 if rank == 14 else rank if rank < 10 else 0
			totals[side] = (totals[side] + value) % 10
			seen[side] += 1
		if side == "player" and marks.has(slot):
			Cheats.badge(s, marks[slot], pos + Vector2(41, 54 - lift))
	for side in ["player", "banker"]:
		var p := Vector2(172 if side == "player" else 481, 122)
		var ink := tone(side)
		var win: bool = winner == side
		var total := str(totals[side]) if seen[side] else "–"
		var name := str(side).to_upper() + ("   WINS" if win else "")
		s.surface_label_centered(name, Rect2(p, Vector2(139, 22)), 14, GOLD if win else ink)
		var medallion := p + Vector2(155, 10)
		s.draw_circle(medallion, 13, GOLD if win else ink)
		s.draw_circle(medallion, 11, INK)
		s.surface_label_centered(total, Rect2(medallion - Vector2(10, 11), Vector2(20, 22)), 16, IVORY)
	centerpiece(s, state, winner)


static func centerpiece(s, state: Dictionary, winner: String) -> void:
	var p := Vector2(419, 185)
	for i in [1, -1]:
		diamond(s, p + Vector2(0, 52 * i), Vector2(4, 7), GOLD)
		for j in [1, -1]:
			s.draw_line(p + Vector2(9 * j, 52 * i), p + Vector2(44 * j, 52 * i), ETCH)
	if state.baccarat_squeeze_available and not state.reduce_motion:
		panel(s, SQUEEZE)
		s.surface_label_centered("SQUEEZE", Rect2(368, 162, 102, 19), 13, GOLD)
		s.surface_label_centered("Drag to turn", Rect2(368, 183, 102, 17), 11, IVORY)
		var x: float = 380 + 78 * state.baccarat_squeeze_progress
		s.draw_line(Vector2(380, 207), Vector2(458, 207), BRASS, 2)
		diamond(s, Vector2(x, 207), Vector2(6, 6), GOLD)
		s.surface_add_hold_hit(SQUEEZE, "baccarat_squeeze", 0)
		return
	if winner != "":
		var net := int(state.last_result.bankroll_delta)
		var result := winner.to_upper()
		var delta := ("+" if net > 0 else "") + money(state, net)
		if state.last_result.bets.is_empty():
			delta = "Sat out"
		elif net == 0:
			delta = "Even"
		s.surface_label_centered("LAST HAND" if state.phase == "betting" else "RESULT", Rect2(367, 150, 104, 17), 10, IVORY)
		s.surface_label_centered(result, Rect2(363, 169, 112, 25), 17, tone(winner))
		s.surface_label_centered(delta, Rect2(366, 196, 106, 24), 14, MINT if net > 0 else ROSE if net < 0 else IVORY)
	else:
		s.draw_circle(p, 38, Color(INK, 0.35))
		s.draw_circle(p, 38, ETCH, false, 1.5)
		s.draw_circle(p, 33, ETCH, false, 1)
		s.surface_label_centered("CLOSEST", Rect2(379, 160, 80, 17), 10, GOLD)
		s.surface_label_centered("9", Rect2(390, 174, 58, 34), 30, GOLD)


static func guidance(s, state: Dictionary) -> void:
	wash(s, Rect2(167, 317, 504, 24), Color("#221b29"), INK)
	var text := tip(s, state)
	var timer: Dictionary = state.table_round_timer
	var timed := bool(timer.get("active", false))
	s.surface_label_centered(text, Rect2(173, 319, 390 if timed else 492, 20), 12, IVORY)
	if timed:
		var remaining := maxi(0, int(timer.started_msec) + int(timer.duration_msec) - int(s.surface_simulation_time_msec()))
		var left := ceili(remaining / 1000.0)
		s.surface_label_centered("DEAL IN %ds" % left, Rect2(565, 319, 103, 20), 11, ROSE if left <= 5 else GOLD)
	var crew: Array = state.crew_play_status
	if not crew.is_empty():
		var names := PackedStringArray()
		for entry in crew:
			names.append("%s  %d" % [entry.display_name, entry.remaining_boundaries])
		s.draw_rect(Rect2(12, 80, 111, 37), INK)
		s.surface_label_centered("CREW", Rect2(14, 80, 107, 15), 10, GOLD)
		s.surface_label_centered("  ".join(names), Rect2(14, 96, 107, 18), 10, IVORY)


static func tip(s, state: Dictionary) -> String:
	var h: Dictionary = state.last_hand
	if state.get("table_game_host_retry_available", false):
		return "Retry the pending action or cancel to restore your bets."
	if state.phase == "dealing":
		if state.baccarat_squeeze_available and not state.reduce_motion:
			return "Drag across Squeeze to turn the card, or let the dealer do it."
		if state.ritual_phase in ["third_card_rule", "settlement"]:
			if h.natural:
				return "Natural %d. Both hands stand." % maxi(h.player_initial_total, h.banker_initial_total)
			if h.player_drew and state.hand_elapsed_msec < 3020:
				return "Player draws on %d. Banker waits for the third card." % h.player_initial_total
			var call := "draws" if h.banker_drew else "stands"
			if h.player_drew:
				return "Player drew %d. Banker %s on %d." % [h.player_third_value, call, h.banker_initial_total]
			return "Player stands on %d. Banker %s on %d." % [h.player_initial_total, call, h.banker_initial_total]
		return "Bets closed. Add the cards and keep only the last digit."
	if state.phase == "payout":
		if state.commission_this_hand > 0:
			return "Banker won. The payout includes a %s fee." % money(state, state.commission_this_hand)
		if h.winner == "tie":
			return "Tie on %d. Player and Banker bets come back." % h.player_total
		return "%s wins %d to %d." % [str(h.winner).capitalize(), maxi(h.player_total, h.banker_total), mini(h.player_total, h.banker_total)]
	for i in range(state.patrons.size()):
		for j in range(2):
			var index := i + j * 100
			if s.surface_region_hovered("baccarat_patron_bet", index) or s.surface_has_button_focus("baccarat_patron_bet", index):
				return "Bet %s %s %s." % [money(state, state.selected_chip), "with" if j == 0 else "against", state.patrons[i].name]
	for i in range(state.bet_targets.size()):
		if s.surface_region_hovered("baccarat_bet", i) or s.surface_has_button_focus("baccarat_bet", i):
			var target: Dictionary = state.bet_targets[i]
			match target.id:
				"player_pair", "banker_pair": return "Win if the first two %s cards have the same rank." % str(target.id).get_slice("_", 0).capitalize()
				"banker": return "Banker wins pay even money minus a fee rounded up."
				"tie": return "Win if both totals match. A tie pays %d to 1." % target.payout
				_: return "Player wins pay even money. A tie returns your bet."
	if state.shoe_read_active:
		return "Count the marks, then pick the most common one."
	if state.edge_sort_ready:
		return "Finish the sequence on the right to get your prediction."
	if state.reshuffle_pending:
		return "The dealer will shuffle before the next hand."
	if state.total_wager_cost == 0:
		return "Choose a chip, then a bet. Sit Out deals without a wager."
	if not state.can_deal:
		return "Add %s to reach the table minimum." % money(state, state.table_minimum - state.total_wager_cost)
	if state.table_round_timer.get("active", false):
		return "%s in play. Clear before the countdown ends to sit out." % money(state, state.total_wager_cost)
	return "Deal to play for %s. Undo takes back your last chip." % money(state, state.total_wager_cost)
