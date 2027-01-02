extends "res://scripts/games/salon_cards.gd"

const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Money := preload("res://scripts/ui/player_text.gd")
const Cheats := preload("res://scripts/games/baccarat/cheats.gd")
const BLUE := Color("#a8e3ff")
const LACQUER := Color("#511f32")
const GRAPE := Color("#201522")
const ETCH := Color("#efcf8f99")
const SHOE_POS := Vector2(736, 150)
const SCALE := 1.1
const SQUEEZE := Rect2(371, 146, 108, 62)
const SEATS := [Vector2(299, 88), Vector2(551, 88), Vector2(173, 94), Vector2(677, 94)]
const CHIPS := [Color("#3380a4"), Color("#be3c4a"), Color("#c08832"), Color("#17896b"), Color("#7856ab"), Color("#242333")]


static func draw(s, state: Dictionary) -> void:
	var open: bool = state.phase == "betting" and not state.get("table_game_host_retry_available", false)
	s.surface_set_button_focus_default(default_control(state))
	s.surface_still("stage", stage.bind(s))
	s.surface_still("company", company.bind(s, state, open))
	s.surface_still("history", history.bind(s, state))
	s.surface_still("shoe", shoe.bind(s, state))
	s.surface_still("wagers", wagers.bind(s, state, open))
	if state.shuffling:
		s.surface_still("shuffle", Cheats.shuffle.bind(s, state, open))
	else:
		s.surface_still("cards", cards.bind(s, state))
	if open:
		s.live(func() -> void: Cheats.Sight.draw(s, state.eyes, int(s.surface_simulation_time_msec())))
		if not state.mark_targets.is_empty() or not state.nick.is_empty() or state.mark_fx.get("took", false):
			s.surface_still("nails", Cheats.nails.bind(s, state, open))
	s.surface_still("cheats", Cheats.draw.bind(s, state, open))
	s.surface_still("rail", rail.bind(s, state, open))
	if not state.trick_verdict.is_empty():
		s.surface_still("verdict", Cheats.verdict.bind(s, state.trick_verdict))
	s.surface_still("guidance", guidance.bind(s, state))


static func default_control(state: Dictionary) -> String:
	if state.get("table_game_host_retry_available", false):
		return "table_game_retry_pending"
	if not state.nick.is_empty():
		return "baccarat_mark"
	return "baccarat_deal" if state.total_wager_cost > 0 and state.can_deal else "baccarat_chip"


static func tone(side: String) -> Color:
	return BLUE if side.begins_with("player") else ROSE if side.begins_with("banker") else GOLD


static func money(state: Dictionary, amount: int) -> String:
	return Money.format_currency_amount(state.wager_currency, amount)


static func seat(zone: String, slot: int) -> Vector2:
	return Vector2(206 if zone == "player" else 488, 142) + Vector2(55 * slot, 0)


static func stage(s) -> void:
	var room: Rect2 = s.surface_table_band(0, 138)
	var far := rail_path(room, 89, 24, 48)
	wash(s, room, Color(INK, 0.03), Color(INK, 0.54))
	for layer in [[38, INK], [34, BRASS], [31, GRAPE], [26, LACQUER], [19, Color("#93394b")], [11, LACQUER]]:
		s.draw_polyline(far, layer[1], layer[0], true)
	var field := far.duplicate()
	var dye := PackedColorArray()
	for p in far:
		dye.append(Color("#19715c").lerp(Color("#0b403d"), (p.y - 89) / 24))
	field.append_array([Vector2(far[-1].x, 370), Vector2(far[0].x, 370)])
	dye.append_array([Color("#073232"), Color("#052d30")])
	s.draw_polygon(field, dye)
	s.draw_polyline(far, GRAPE, 7)
	s.draw_polyline(far, GOLD, 2)
	s.draw_polyline(Transform2D(0.0, Vector2(0, 7)) * far, Color(INK, 0.3), 6)
	s.live(glint.bind(s, far))
	for i in range(3, far.size(), 3):
		diamond(s, far[i] - Vector2(0, 8), Vector2(4, 3), GOLD)
	# One continuous leather armrest, with a stitched inner edge and a wood fascia.
	var near := rail_path(room, 349, -15, 48)
	rail_ends(s, far[0].y, near[0].y, LACQUER)
	for layer in [[44, INK], [40, BRASS], [36, GRAPE], [31, LACQUER], [22, Color("#813141")], [13, Color("#983d48")]]:
		s.draw_polyline(near, layer[1], layer[0], true)
	var seam := Transform2D(0.0, Vector2(0, -12)) * near
	for i in range(1, seam.size()):
		s.draw_line(seam[i - 1], seam[i - 1].lerp(seam[i], 0.8), Color(GOLD, 0.6), 1)
	var wood := Transform2D(0.0, Vector2(0, 9)) * near
	var apron := wood.duplicate()
	apron.append_array([Vector2(wood[-1].x, 430), Vector2(wood[0].x, 430)])
	s.draw_polygon(apron, [Color("#321820")])
	s.draw_polyline(wood, BRASS, 2)
	wash(s, s.surface_table_band(358, 72), Color("#321820"), GRAPE)
	s.draw_line(Vector2(room.position.x, 426), Vector2(room.end.x, 426), BRASS, 1)


# Light runs along the brass edge. Most of it is too faint to see.
static func glint(s, path: PackedVector2Array) -> void:
	var clock := Cast._surface_clock(s)
	for i in range(1, path.size()):
		var v := pow(maxf(0, cos(i * 0.24 - clock * 0.6)), 9.0)
		if v > 0.001:
			s.draw_line(path[i - 1], path[i], Color(IVORY, v * 0.74), 2)


static func dealer(s, state: Dictionary) -> void:
	var clock := Cast._surface_clock(s)
	var dealing: bool = state.phase == "dealing"
	var reach := sin(PI * fposmod(float(state.hand_elapsed_msec) / 520, 1.0)) if dealing and not state.reduce_motion else 0.0
	Cast._draw_table_character(s, {
		"identity": state.dealer_name, "role": "dealer", "formal": true,
		"accent": GOLD, "jacket": GRAPE, "uniform_accent": state.dealer_profile.get("uniform_accent", "black vest"),
		"pose": "deal" if dealing else "watching", "blink": fposmod(clock, 3.4) > 3.25,
		"eye_offset": 2 * cos(clock * 2), "head_y": 2 * reach, "body_bob": 2 * reach,
	}, Vector2(425, 92), 1.09, clock)


static func guest(s, state: Dictionary, i: int) -> void:
	var p: Vector2 = SEATS[i]
	var patron: Dictionary = state.patrons[i]
	var t := Cast._surface_clock(s) + float(patron.animation_offset) / 1000
	var tell: bool = patron.watching_player and (patron.active_snitch_risk >= patron.snitch_threshold or fposmod(t, 2.2) > 1.7)
	var ink: Color = ROSE if tell else IVORY
	Cast._draw_table_character(s, {
		"role": "patron", "identity": patron.name, "formal": true, "accent": ink,
		"hair": Cast._patron_hair_color(patron), "jacket": Cast._patron_jacket_color(patron),
		"silhouette": patron.silhouette, "seat_style": patron.seat_style,
		"pose": "snitch" if tell else "idle", "blink": fposmod(t, 3.0) > 2.85,
		"eye_offset": -1.5 if p.x > 420 else 1.5, "body_bob": sin(t * 2),
	}, p, 0.88, t)


static func company(s, state: Dictionary, open: bool) -> void:
	s.live(dealer.bind(s, state))
	var tray := Rect2(368, 94, 114, 19)
	s.draw_rect(tray.grow(2), SHADOW)
	s.draw_rect(tray, GRAPE)
	rim(s, tray, BRASS)
	for i in 9:
		var paint: Color = CHIPS[i % CHIPS.size()]
		for j in 6:
			var x := 371 + i * 12
			s.draw_rect(Rect2(x, 97 + j * 2, 10, 2), paint.darkened(0.42 if j % 2 else 0))
			s.draw_rect(Rect2(x + 2 + j % 3, 97 + j * 2, 2, 1), IVORY)
	for i in range(mini(SEATS.size(), state.patrons.size())):
		var p: Vector2 = SEATS[i]
		var patron: Dictionary = state.patrons[i]
		s.live(guest.bind(s, state, i))
		var stake: Dictionary = patron.visible_bet
		var box := Rect2(p - Vector2(48, 66), Vector2(96, 96))
		var hot: bool = open and (state.guest_seat == i or s.surface_region_hovered("baccarat_guest", i) or s.surface_has_button_focus("baccarat_guest", i))
		var center := p + Vector2(0, 20)
		if i < 2:
			center = p + Vector2(-31 if p.x < 425 else 31, 13)
		var side: String = stake.id
		var paint := tone(side)
		s.draw_arc(center, 17, 0.14, PI - 0.14, 20, IVORY if hot else ETCH, 2 if hot else 1, true)
		var pos := center - Vector2(0, 4 if hot else 1)
		s.draw_circle(center + Vector2(0, 4), 13, SHADOW)
		for j in 3:
			s.draw_circle(pos + Vector2(0, 6 - j * 2), 11, paint.darkened(0.5 + 0.16 * (j % 2)))
		s.draw_circle(pos, 11, paint)
		s.draw_circle(pos, 9, INK, false, 1)
		var short := side.left(1).to_upper() + ("P" if side.ends_with("pair") else "")
		s.surface_label_centered_plain(short, Rect2(pos - Vector2(9, 8), Vector2(18, 16)), 10, INK)
		if hot:
			s.surface_label_centered(patron.name, Rect2(p - Vector2(44, 86), Vector2(88, 18)), 12, IVORY)
		if open and state.nick.is_empty():
			s.surface_add_focusable_hit(box, "baccarat_guest", i)


static func history(s, state: Dictionary) -> void:
	var road: Dictionary = state.baccarat_road
	var origin := Vector2(30, 203)
	var cell := 10.0
	var paper := Rect2(origin, Vector2(road.columns, road.rows) * cell)
	docket(s, Rect2(22, 179, 136, 108))
	s.surface_label_centered_plain(state.table_name.to_upper(), Rect2(30, 183, 120, 18), 11, LACQUER)
	var rule := Color("#bb9068")
	for i in range(road.columns + 1):
		s.draw_line(origin + Vector2(i * cell, 0), origin + Vector2(i * cell, paper.size.y), rule)
	for i in range(road.rows + 1):
		s.draw_line(origin + Vector2(0, i * cell), origin + Vector2(paper.size.x, i * cell), rule)
	var inks := {"player": Color("#1d507f"), "banker": Color("#ab243b"), "tie": Color("#186348")}
	for bead in road.beads:
		var pos := origin + (Vector2(bead.column, bead.row) + Vector2(0.5, 0.5)) * cell
		s.draw_circle(pos, 4.8, inks[bead.winner])
		s.surface_label_centered_plain(str(bead.winner).left(1).to_upper(), Rect2(pos - Vector2(5, 5), Vector2(10, 10)), 8, IVORY)
	for i in 3:
		var side: String = ["player", "banker", "tie"][i]
		s.surface_label_centered_plain("%s %d" % [side.left(1).to_upper(), road[side + "_count"]], Rect2(30 + i * 40, 264, 40, 18), 11, inks[side])
	# Pen resting above the bead road.
	var pen := Vector2(32, 167)
	s.draw_line(pen + Vector2(0, 3), pen + Vector2(104, -6), SHADOW, 7)
	s.draw_line(pen, pen + Vector2(104, -9), INK, 6)
	s.draw_line(pen, pen + Vector2(81, -7), Color("#51515b"), 2)
	s.draw_line(pen + Vector2(77, -8), pen + Vector2(101, -10), GOLD, 2)
	s.draw_polygon([pen - Vector2(10, 0), pen + Vector2(2, 3), pen + Vector2(2, -3)], [GOLD])


static func shoe(s, state: Dictionary) -> void:
	var fraction := float(state.shoe_remaining) / float(state.shoe_penetration.total_cards)
	var base := SHOE_POS + Vector2(4, 3)
	var right := Vector2(65, -19)
	var size := Vector2(44, 60)
	var stack := Rect2(base, size)
	var corners := PackedVector2Array([base, base + right, base + right + Vector2(48, 0), base + right + size, stack.end, base + Vector2(0, 60)])
	s.draw_polyline(corners, SHADOW, 19, true)
	s.draw_polygon(corners, [GRAPE])
	s.draw_polyline(corners, BRASS, 3, true)
	var cut := roundi(40.0 * state.cut_card_remaining / float(state.shoe_penetration.total_cards))
	for i in range(roundi(40 * fraction), 0, -1):
		var p := SHOE_POS + right * (i / 40.0)
		var stock := IVORY if i % 2 else Color("#ddc9a5")
		s.draw_rect(Rect2(p, size), RED if i == cut or i == cut + 1 else stock)
	var lip := SHOE_POS + Vector2(size.x, 0)
	s.draw_polygon([lip, lip + right, lip + right + Vector2(0, 60), lip + Vector2(0, 60)], [Color(PLUM, 0.42)])
	s.draw_line(lip, lip + right, BRASS, 2)
	if state.shoe_remaining > 0:
		back(s, Rect2(SHOE_POS, size))
	if not state.next_marks.is_empty() and state.next_marks[0]:
		s.live(func() -> void: Cheats.Marks.draw_nick(s, Rect2(SHOE_POS, size), int(s.surface_simulation_time_msec())))
	s.draw_line(stack.end, stack.end + right, LACQUER, 15)
	s.draw_line(stack.end - Vector2(0, 6), stack.end + right - Vector2(0, 6), GOLD, 2)
	wash(s, Rect2(base.x - 9, stack.end.y - 11, 56, 15), LACQUER, GRAPE)
	s.surface_label_centered("Shuffling" if state.shuffling else "Shuffle next" if state.shuffle_next else "%d cards left" % state.shoe_remaining, Rect2(707, 224, 162, 22), 13, IVORY)
	s.surface_label_centered("Cut at %d" % state.cut_card_remaining, Rect2(707, 244, 162, 17), 10, GOLD)


static func rail(s, state: Dictionary, open: bool) -> void:
	wash(s, Rect2(10, 367, 236, 47), INK, LACQUER)
	s.draw_rect(Rect2(10, 367, 236, 47), BRASS, false, 1)
	var denoms: Array = state.chip_denominations
	var pitch := 232.0 / denoms.size()
	var selected := int(state.selected_chip)
	for i in range(denoms.size()):
		var p := Vector2(12 + pitch * (0.5 + i), 390)
		var hot: bool = open and (s.surface_region_hovered("baccarat_chip", i) or s.surface_has_button_focus("baccarat_chip", i))
		var active := selected == int(denoms[i])
		if hot:
			s.draw_circle(p, 19, IVORY, false, 1)
		chip(s, p, denoms[i], minf(16, pitch * 0.4), CHIPS[i % CHIPS.size()], active)
		if open:
			s.surface_add_focusable_hit(Rect2(p - Vector2(pitch * 0.46, 21), Vector2(pitch * 0.92, 42)), "baccarat_chip", i)
	var amount := int(state.total_wager_cost)
	if state.phase != "betting":
		amount = 0
		for stake in state.last_result.bets.values():
			amount += int(stake)
	s.surface_label_centered(money(state, amount), Rect2(250, 367, 108, 25), 16, IVORY)
	s.surface_label_centered("Min %d   Max %d" % [state.table_minimum, state.table_maximum], Rect2(250, 393, 108, 16), 10, GOLD)
	if state.get("table_game_host_retry_available", false):
		s.surface_label_centered("Hand pending", Rect2(477, 363, 142, 45), 14, IVORY)
		Cheats.button(s, Rect2(628, 363, 120, 45), "RETRY", "table_game_retry_pending", 0, GOLD, true, true)
		Cheats.button(s, Rect2(760, 363, 126, 45), "CANCEL", "table_game_cancel_pending", 0, IVORY, state.table_game_host_cancel_available)
		return
	for i in range(3):
		var id: String = ["undo", "clear", "rebet"][i]
		var box := Rect2(359 + 63 * i, 371, 61, 37)
		var action := "baccarat_" + id
		var enabled: bool = open and state["can_" + id]
		var hot: bool = enabled and (s.surface_region_hovered(action, 0) or s.surface_has_button_focus(action, 0))
		if hot:
			s.draw_rect(box, Color(GOLD, 0.14))
			s.draw_rect(box, GOLD, false, 1)
		s.surface_label_centered(id.capitalize(), box, 13, GOLD if hot else IVORY if enabled else Color("#ae9590"))
		if enabled:
			s.surface_add_focusable_hit(box, action, 0)
	s.draw_line(Vector2(551, 370), Vector2(551, 410), BRASS)
	var nailing: bool = not state.nick.is_empty()
	Cheats.button(s, Rect2(564, 371, 91, 36), "FOLLOWING" if state.follow else "FOLLOW", "baccarat_follow", 0, MINT, open and not nailing, state.follow)
	Cheats.button(s, Rect2(662, 371, 91, 36), "LIFT" if nailing else "MARK  +%d" % state.mark_heat, "baccarat_mark", -1, GOLD, open and (nailing or not state.mark_targets.is_empty()), nailing)
	var label: String = "SIT OUT" if amount == 0 else "DEAL"
	if state.phase != "betting":
		label = "DEALING" if state.phase == "dealing" else "SETTLING"
	elif not state.can_deal:
		label = "ADD %d" % maxi(0, state.table_minimum - amount)
	Cheats.button(s, Rect2(768, 366, 119, 46), label, "baccarat_deal", 0, GOLD, open and state.can_deal, amount > 0)


# Pair and tie circles flank two curved fields printed directly on the cloth.
static func outline(box: Rect2, main: bool, flip: bool) -> PackedVector2Array:
	var path := PackedVector2Array()
	var center := box.get_center()
	if main:
		for i in 34:
			var t := (i if i <= 16 else 33 - i) / 16.0
			var bend := pow(t if flip else 1 - t, 2.0)
			var y := box.position.y + 6 - bend * 6 if i <= 16 else box.end.y - bend * 9
			path.append(Vector2(box.position.x + t * box.size.x, y))
	else:
		for i in 48:
			path.append(center + Vector2.from_angle(i * TAU / 48.0) * box.size * 0.49)
	path.append(path[0])
	return path


static func wagers(s, state: Dictionary, open: bool) -> void:
	var bets: Dictionary = state.baccarat_bets if state.phase == "betting" else state.last_result.bets
	# The side the player's own work points at.
	var pick := ""
	if open and not state.calls.is_empty():
		pick = str(state.calls[0])
	elif open and true in state.next_marks:
		pick = "player" if state.next_marks.find(true) % 2 == 0 else "banker"
	var settled: bool = state.phase == "payout"
	for i in range(state.bet_targets.size()):
		var target: Dictionary = state.bet_targets[i]
		var r: Rect2 = target.rect
		var side: String = target.id
		var ink := tone(side)
		var stake := int(bets.get(side, 0))
		var hot: bool = open and (s.surface_region_hovered("baccarat_bet", i) or s.surface_has_button_focus("baccarat_bet", i))
		var suggested: bool = side == pick
		var main := side in ["player", "banker"]
		var path := outline(r, main, side == "banker")
		if hot or suggested or stake > 0:
			s.draw_polygon(path.slice(0, path.size() - 1), [Color(GOLD if suggested else ink, 0.19 if hot else 0.09)])
		s.draw_polyline(path, IVORY if hot else GOLD if suggested else Color(IVORY, 0.72), 2 if hot or suggested else 1.4, true)
		if suggested or side == "tie":
			s.draw_polyline(outline(r.grow(-4), main, side == "banker"), GOLD if suggested else ETCH, 1, true)
		if suggested:
			s.live(func() -> void:
				var glow := 1.0 if state.reduce_motion else 0.86 + 0.14 * sin(Cast._surface_clock(s) * 4)
				diamond(s, Vector2(r.get_center().x, r.position.y + (5 if main else 1)), Vector2(7, 6), Color(GOLD, glow)))
		var odds := "%d to 1" % target.payout
		if side == "banker" and state.rules.banker_commission_rate > 0:
			odds += "   −%d%%" % roundi(state.rules.banker_commission_rate * 100)
		var paid := false
		if settled and stake > 0:
			for outcome in state.last_result.bet_results:
				if outcome.id == side:
					odds = "PUSH" if outcome.push else "WIN +%d" % outcome.net if outcome.won else "LOST %d" % stake
					ink = IVORY if outcome.push else MINT if outcome.won else ROSE
					paid = bool(outcome.won)
					s.draw_polyline(path, ink, 2, true)
					break
		var c := r.get_center()
		if target.type == "pair":
			s.surface_label_centered(side.get_slice("_", 0).to_upper(), Rect2(c - Vector2(26, 24), Vector2(52, 17)), 10, ink)
			s.surface_label_centered("PAIR", Rect2(c - Vector2(28, 9), Vector2(56, 17)), 12, ink)
			if stake == 0 or settled:
				s.surface_label_centered(odds, Rect2(c + Vector2(-24, 8), Vector2(48, 16)), 10, IVORY)
		else:
			var width := r.size.x - (33 if stake > 0 else 10)
			s.surface_label_centered(target.label, Rect2(r.position.x + 5, c.y - 20, width, 25), 19, ink)
			s.surface_label_centered(odds, Rect2(r.position.x + 5, c.y + 4, width, 17), 11, IVORY)
		if stake > 0:
			var p := Vector2(r.end.x - 19, c.y + 2)
			var rad := 14.0
			if target.type == "pair":
				p = c + Vector2(0, 27 if not settled else 39)
				rad = 12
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


static func cards(s, state: Dictionary) -> void:
	var hand: Dictionary = state.last_hand
	var flying: bool = state.phase == "dealing"
	var totals := {"player": 0, "banker": 0}
	var seen := {"player": 0, "banker": 0}
	var winner := "" if flying else str(hand.get("winner", ""))
	if hand.is_empty():
		for sign_x in [-1, 1]:
			var origin := Vector2(425 + sign_x * 103, 162)
			var dir := Vector2(sign_x, 0)
			s.draw_line(origin, origin + dir * 96, ETCH, 1)
			s.draw_line(origin + Vector2(0, 5), origin + dir * 65 + Vector2(0, 5), ETCH, 1)
			diamond(s, origin + dir * 104, Vector2(6, 4), GOLD)
		s.surface_label_centered("B A C C A R A T", Rect2(325, 142, 200, 36), 24, GOLD)
		s.surface_label_centered("Closest to 9 wins   •   Count only the last digit", Rect2(234, 180, 382, 21), 13, IVORY)
		return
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
		if Cheats.Marks.has(state.marks, event.card):
			Cheats.Marks.draw_nick(s, Rect2(pos - Vector2(0, lift), CARD * SCALE), elapsed)
	for side in ["player", "banker"]:
		var p := Vector2(204 if side == "player" else 486, 118)
		var ink := tone(side)
		var win: bool = winner == side
		var total := str(totals[side]) if seen[side] else "–"
		var name := str(side).to_upper() + ("   WINS" if win else "")
		s.surface_label_centered(name, Rect2(p, Vector2(139, 22)), 14, GOLD if win else ink)
		var medallion := p + Vector2(155, 10)
		s.draw_circle(medallion, 12, GOLD if win else ink)
		s.draw_circle(medallion, 10, INK)
		s.surface_label_centered(total, Rect2(medallion - Vector2(10, 11), Vector2(20, 22)), 16, IVORY)
	centerpiece(s, state, winner)


static func centerpiece(s, state: Dictionary, winner: String) -> void:
	var p := Vector2(425, 171)
	if state.baccarat_squeeze_available and not state.reduce_motion:
		panel(s, SQUEEZE)
		s.surface_label_centered("SQUEEZE", Rect2(374, 150, 102, 19), 13, GOLD)
		s.surface_label_centered("Drag to turn", Rect2(374, 171, 102, 17), 11, IVORY)
		var x: float = 386 + 78 * state.baccarat_squeeze_progress
		s.draw_line(Vector2(386, 195), Vector2(464, 195), BRASS, 2)
		diamond(s, Vector2(x, 195), Vector2(6, 6), GOLD)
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
		s.surface_label_centered("LAST HAND" if state.phase == "betting" else "RESULT", Rect2(373, 140, 104, 17), 10, IVORY)
		s.surface_label_centered(result, Rect2(369, 159, 112, 25), 17, tone(winner))
		s.surface_label_centered(delta, Rect2(372, 186, 106, 24), 14, MINT if net > 0 else ROSE if net < 0 else IVORY)
	else:
		s.draw_circle(p, 38, Color(INK, 0.35))
		s.draw_circle(p, 38, ETCH, false, 1.5)
		s.draw_circle(p, 33, ETCH, false, 1)
		s.surface_label_centered("CLOSEST", Rect2(385, 146, 80, 17), 10, GOLD)
		s.surface_label_centered("9", Rect2(396, 160, 58, 34), 30, GOLD)


static func guidance(s, state: Dictionary) -> void:
	var text := tip(s, state)
	var timer: Dictionary = state.table_round_timer
	var timed := bool(timer.get("active", false))
	s.surface_label_centered(text, Rect2(174, 306, 407 if timed else 502, 20), 12, IVORY)
	if timed:
		s.live(func() -> void:
			var remaining := maxi(0, int(timer.started_msec) + int(timer.duration_msec) - int(s.surface_simulation_time_msec()))
			var left := ceili(remaining / 1000.0)
			s.surface_label_centered("DEAL IN %ds" % left, Rect2(579, 306, 97, 20), 11, ROSE if left <= 5 else GOLD))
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
	if not state.nick.is_empty():
		return "Lift while the nail is in the green. Stay out of the light."
	if state.shuffling:
		return "Follow the glowing pack. Your last hands are in it." if state.follow else "The croupier shuffles. Press Follow to track your last hands."
	for i in range(state.patrons.size()):
		if s.surface_region_hovered("baccarat_guest", i) or s.surface_has_button_focus("baccarat_guest", i):
			var patron: Dictionary = state.patrons[i]
			return "%s has %s on %s. Select to bet with or against." % [patron.name, money(state, patron.visible_bet.stake), patron.visible_bet.label]
	if s.surface_region_hovered("baccarat_follow", 0):
		return "Track your last hands through the shuffle and cut them to the front."
	if s.surface_region_hovered("baccarat_mark", -1) or state.mark_targets.any(func(target: Dictionary) -> bool: return s.surface_region_hovered("baccarat_mark", target.index)):
		return "Nick an eight or a nine and you will know it from the back."
	for i in range(state.bet_targets.size()):
		if s.surface_region_hovered("baccarat_bet", i) or s.surface_has_button_focus("baccarat_bet", i):
			var target: Dictionary = state.bet_targets[i]
			match target.id:
				"player_pair", "banker_pair": return "Win if the first two %s cards have the same rank." % str(target.id).get_slice("_", 0).capitalize()
				"banker": return "Banker wins pay even money minus a fee rounded up."
				"tie": return "Win if both totals match. A tie pays %d to 1." % target.payout
				_: return "Player wins pay even money. A tie returns your bet."
	if state.shuffle_next:
		return "The dealer will shuffle before the next hand."
	if not state.calls.is_empty():
		return "Your cut deals %s next." % str(state.calls[0]).capitalize()
	if true in state.next_marks:
		return "A marked card goes to %s. Eights and nines win hands." % ("Player" if state.next_marks.find(true) % 2 == 0 else "Banker")
	if state.total_wager_cost == 0:
		return "Place a chip on the felt or select a guest to follow their bet."
	if not state.can_deal:
		return "Add %s to reach the table minimum." % money(state, state.table_minimum - state.total_wager_cost)
	if state.table_round_timer.get("active", false):
		return "%s in play. Clear before the countdown ends to sit out." % money(state, state.total_wager_cost)
	return "Deal to play for %s. Undo takes back your last chip." % money(state, state.total_wager_cost)
