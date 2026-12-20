extends "res://scripts/games/salon_cards.gd"

# The same shapes travel from the marked backs to the answer keys.
const NAMES := {"high": "High", "neutral": "Mid", "low": "Low", "zero": "Zero"}
const SHAPES := {"low": "Arrow", "neutral": "Dash", "zero": "Ring"}
const PAINT := {"high": GOLD, "neutral": Color("#b9b4ff"), "low": MINT, "zero": ROSE}
const CENTER := 784.0
const PAPER := Color("#332231")


static func button(s, box: Rect2, text: String, action: String, i: int, ink: Color, enabled: bool, primary := false) -> void:
	var focus: bool = s.surface_has_button_focus(action, i)
	key(s, box, text, ink, enabled, primary, focus or s.surface_region_hovered(action, i))
	if enabled:
		s.surface_add_focusable_hit(box, action, i)
		if focus:
			s.draw_rect(box.grow(1), IVORY, false, 1.5)


static func line_text(s, y: int, text: String, color := IVORY, size := 11) -> void:
	s.surface_label_centered(text, Rect2(686, y, 196, 17), size, color)


static func mark(s, cue: String, p: Vector2, scale := 1.0) -> void:
	var ink: Color = PAINT.get(cue, IVORY)
	var x := Vector2(6 * scale, 0)
	var y := Vector2(0, 4 * scale)
	match cue:
		"zero":
			s.draw_circle(p, 5 * scale, ink, false, 2.5 * scale, true)
		"neutral":
			s.draw_line(p - x, p + x, ink, 3 * scale)
		_:
			if cue == "low":
				y = -y
			s.draw_polyline([p - x + y, p - y, p + x + y], ink, 2.6 * scale, true)


static func badge(s, cue: String, p: Vector2) -> void:
	s.draw_circle(p + Vector2(1, 2), 11, SHADOW)
	s.draw_circle(p, 11, INK)
	s.draw_circle(p, 10, PAINT[cue], false, 1.5)
	mark(s, cue, p)


# A hand is already settled in the model while cards are flying. Only show
# marks as their own cards arrive. Never use the answer key to render clues.
static func live_marks(state: Dictionary) -> Dictionary:
	var current := {}
	if state.phase == "betting":
		return current
	for cue in state.edge_sort_challenge.get("observed_cues", []):
		if int(cue.hand_index) != int(state.hands_played) or cue.zone != "player":
			continue
		for event in state.deal_animation_events:
			if event.type == "card" and event.zone == cue.zone and event.zone_card_slot == cue.slot:
				if state.hand_elapsed_msec >= event.delay_msec + event.duration_msec * 0.55:
					current[int(cue.slot)] = cue.cue
				break
	return current


static func has_note(state: Dictionary) -> bool:
	if state.edge_sort_status.active:
		return true
	return state.phase == "betting" and (state.guest_seat >= 0 or state.shoe_read_active or state.cheat_guide != "" or not state.edge_sort_edge.is_empty() or not state.shoe_advice.is_empty() or state.cheat_feedback.get("hand", -1) == state.hands_played)


static func draw(s, state: Dictionary, marks: Dictionary, enabled: bool) -> void:
	if not has_note(state):
		return
	if enabled and state.guest_seat >= 0 and state.guest_seat < state.patrons.size() and not state.shoe_read_active and not state.edge_sort_ready:
		guest(s, state)
		return
	var guide: String = state.cheat_guide
	if not state.shoe_read_active and guide == "" and not state.edge_sort_status.active:
		result(s, state)
		return
	panel(s, Rect2(685, 126, 200, 213))
	var watching := bool(state.cheat_risk.watched)
	var reading: bool = guide == "shoe" or state.shoe_read_active
	s.surface_label_centered("READ SHOE" if reading else "EDGE SORT", Rect2(689, 130, 111, 19), 12, GOLD)
	s.surface_label_centered("WATCHED" if watching else "HEAT %d" % state.suspicion_level,
		Rect2(800, 130, 79, 19), 10, ROSE if watching else IVORY)
	s.draw_line(Vector2(690, 151), Vector2(878, 151), BRASS)
	if state.shoe_read_active:
		shoe(s, state, enabled)
	elif guide != "":
		lesson(s, state, enabled, reading)
	else:
		sequence(s, state, marks, enabled)


static func guest(s, state: Dictionary) -> void:
	var index := int(state.guest_seat)
	var patron: Dictionary = state.patrons[index]
	var bet: Dictionary = patron.visible_bet
	panel(s, Rect2(685, 134, 200, 168))
	line_text(s, 145, patron.name, GOLD, 15)
	line_text(s, 166, "%d on %s" % [bet.stake, bet.label], IVORY, 12)
	var alert: bool = patron.watching_player
	line_text(s, 185, "%s    Rapport %d" % ["Watching you" if alert else "Looking away", patron.rapport], ROSE if alert else MINT)
	for i in 2:
		var target: String = bet.id if i == 0 else bet.opposite
		var room := int(state.table_maximum) - int(state.baccarat_bets.get(target, 0))
		var amount := maxi(0, mini(bet.stake, mini(room, state.available_funds)))
		var label := "%s   %d on %s" % ["With" if i == 0 else "Against", amount, target.capitalize()]
		button(s, Rect2(695, 208 + 30 * i, 180, 26), label, "baccarat_patron_bet", index + i * 100, MINT if i == 0 else ROSE, amount > 0)
	button(s, Rect2(737, 270, 94, 23), "CLOSE", "baccarat_guest", -1, IVORY, true)


static func lesson(s, state: Dictionary, enabled: bool, is_shoe: bool) -> void:
	var n := int(state.edge_sort_length)
	var risk: Dictionary = state.cheat_risk
	if is_shoe:
		line_text(s, 156, "Which mark appears most?")
		line_text(s, 172, "Pick it after the flash.", MINT)
		# An example only, before starting the real, timed challenge.
		for i in range(5):
			badge(s, ["low", "zero", "low", "neutral", "low"][i], Vector2(CENTER + 30 * (i - 2), 205))
		line_text(s, 220, "Example    Arrow appears 3 times", MINT, 10)
		line_text(s, 239, "Compare Player and Banker")
		line_text(s, 254, "after the fee for this deal.")
	else:
		line_text(s, 156, "Track %d marks over %d hands." % [n, ceili(n / 2.0)])
		line_text(s, 173, "Bet or sit out to watch.", GOLD)
		for i in range(2):
			var p := Vector2(CENTER - 32 + i * 39, 195)
			back(s, Rect2(p, Vector2(25, 34)))
			badge(s, "high" if i == 0 else "low", p + Vector2(18, 23))
		line_text(s, 234, "Watch Player's first two cards.")
		line_text(s, 251, "Repeat the marks left to right.")
	var start: int = risk.shoe_hit if is_shoe else risk.edge_hit
	var finish: int = risk.shoe_miss if is_shoe else risk.edge_miss
	line_text(s, 274, "Heat    +%d perfect    up to +%d" % [start, finish], ROSE)
	button(s, Rect2(689, 298, 58, 31), "BACK", "baccarat_guide", 2, IVORY, enabled)
	button(s, Rect2(754, 298, 125, 31), "FLASH MARKS" if is_shoe else "START TRACKING",
		"baccarat_read_shoe" if is_shoe else "baccarat_edge_sort", 0, MINT if is_shoe else GOLD, enabled, true)


static func note(s, y: int, text: String, size := 11, ink := PAPER) -> void:
	s.surface_label_centered_plain(text, Rect2(694, y, 180, 19), size, ink)


static func net(value: float) -> String:
	return ("+" if value >= 0.005 else "") + "%.2f" % (0.0 if absf(value) < 0.005 else value)


static func result(s, state: Dictionary) -> void:
	var feedback: Dictionary = state.cheat_feedback
	var quote: Dictionary = state.shoe_advice
	var edge: Dictionary = state.edge_sort_edge
	var fresh: bool = feedback.get("hand", -1) == state.hands_played
	var heading := "NEXT DEAL"
	if fresh:
		heading = "%s   •   Heat +%d" % [str(feedback.grade).capitalize(), feedback.heat]
	docket(s, Rect2(687, 129, 194, 181))
	note(s, 136, heading, 11, PLUM)
	s.draw_line(Vector2(701, 157), Vector2(867, 157), BRASS)
	if not edge.is_empty():
		note(s, 163, "EDGE SORT", 11)
		note(s, 184, str(edge.predicted_bet).to_upper(), 18, PLUM)
		note(s, 208, "%d%% confidence   •   %d left" % [edge.confidence, edge.hands_remaining])
		var hint := str(edge.get("side_bet_hint", ""))
		if hint != "":
			note(s, 229, "Also watch %s" % hint.capitalize())
		if not quote.is_empty():
			note(s, 254, "Shoe average on %d" % quote.stake)
			note(s, 273, "Player %s    Banker %s" % [net(quote.player), net(quote.banker)])
		elif fresh and feedback.kind == "edge":
			note(s, 260, "%d of %d marks right" % [feedback.correct, feedback.count])
		elif fresh:
			note(s, 260, "Shoe read inconclusive")
	elif not quote.is_empty():
		comparison(s, state, quote)
	elif fresh:
		if feedback.kind == "shoe":
			note(s, 179, "%s was most common" % SHAPES[feedback.answer], 12)
			if feedback.grade == "partial":
				note(s, 204, "Your gear saved part of the read.")
		else:
			note(s, 179, "%d of %d marks right" % [feedback.correct, feedback.count], 12)
		note(s, 238, "No reliable pick", 14, PLUM)


static func comparison(s, state: Dictionary, quote: Dictionary) -> void:
	var pick := str(quote.pick)
	var loss := maxf(quote.player, quote.banker) < 0
	var title := "Too close to call"
	if not pick.is_empty():
		title = pick.capitalize() + (" loses less" if loss else " pays more")
	note(s, 162, title, 15, PLUM)
	var fee := "%d-chip fee" % quote.fee if state.wager_currency == "chips" else "$%d fee" % quote.fee
	if quote.banker_win > quote.player_win and quote.fee > 0:
		note(s, 186, "Banker wins more often.")
		if pick == "banker":
			note(s, 201, "Still better after its %s." % fee)
		else:
			note(s, 201, "Its %s eats up that lead." % fee)
	else:
		note(s, 186, "Player wins %.1f%% of deals." % (quote.player_win * 100))
		note(s, 201, "Banker wins %.1f%%." % (quote.banker_win * 100))
	var stake := "%d chips" % quote.stake if state.wager_currency == "chips" else "$%d" % quote.stake
	note(s, 224, "Average net on %s" % stake, 11)
	for i in 2:
		var side: String = ["player", "banker"][i]
		var x := 695 + 89 * i
		var area := Rect2(x, 244, 89, 35)
		if side == pick:
			s.draw_rect(area, Color("#adc59f"))
		s.surface_label_centered_plain(side.capitalize(), Rect2(x, 244, 89, 16), 11, PAPER)
		s.surface_label_centered_plain(net(quote[side]), Rect2(x, 259, 89, 19), 13, PAPER)
	note(s, 283, "Both lose on average. Sit Out costs 0." if loss else "One deal can go either way.", 10, PLUM)


static func shoe(s, state: Dictionary, enabled: bool) -> void:
	var status: Dictionary = state.shoe_read_status
	var cues: Array = state.shoe_read_challenge.cue_sequence
	line_text(s, 164, "Find the most common mark" if status.revealing else "Which did you see most?", MINT, 12)
	var pitch := minf(34, 194.0 / cues.size())
	for i in range(cues.size()):
		var center := Vector2(CENTER + (i - (cues.size() - 1) * 0.5) * pitch, 209)
		var box := Rect2(center - Vector2(pitch * 0.43, 20), Vector2(0.86 * pitch, 40))
		if status.revealing:
			s.draw_rect(box, INK)
			s.draw_rect(box, PAINT[cues[i]], false, 1.5)
			mark(s, cues[i], center, 1.24)
		else:
			back(s, box)
	if status.revealing:
		var f := float(status.remaining_msec) / float(state.shoe_read_challenge.reveal_msec)
		s.draw_line(Vector2(690, 236), Vector2(690 + 188 * f, 236), MINT, 2)
	answers(s, ["low", "neutral", "zero"], "baccarat_shoe_read_answer", enabled and status.answer_ready)
	line_text(s, 304, "Right +%d Heat    Wrong +%d" % [state.cheat_risk.shoe_hit, state.cheat_risk.shoe_miss], ROSE)


static func sequence(s, state: Dictionary, marks: Dictionary, enabled: bool) -> void:
	var status: Dictionary = state.edge_sort_status
	var n := int(status.required_cue_count)
	var calls: Array = state.edge_sort_answers
	var recall: bool = bool(status.ready) and state.phase == "betting"
	if recall:
		line_text(s, 157, "Repeat all %d marks in order" % n, GOLD, 12)
		var pitch := minf(38.0, 190.0 / n)
		for i in range(n):
			var p := Vector2(CENTER + (i - (n - 1) * 0.5) * pitch, 195)
			if i < calls.size():
				badge(s, calls[i], p)
			else:
				s.draw_circle(p, 11, GOLD if i == calls.size() else BRASS, false, 1)
				s.surface_label_centered(str(i + 1), Rect2(p - Vector2(9, 9), Vector2(18, 18)), 10, IVORY)
		line_text(s, 216, "Heat    +%d perfect    up to +%d" % [state.cheat_risk.edge_hit, state.cheat_risk.edge_miss], ROSE)
		answers(s, ["high", "low", "neutral"], "baccarat_edge_sort_answer", enabled and calls.size() < n)
		button(s, Rect2(689, 299, 62, 30), "UNDO", "baccarat_edge_undo", 0, IVORY, enabled and not calls.is_empty())
		button(s, Rect2(757, 299, 122, 30), "SUBMIT", "baccarat_edge_sort", 0, GOLD, enabled and calls.size() == n, true)
		return
	var played := int(status.observed_hands)
	var observing: bool = state.phase != "betting" and state.hands_played in state.edge_sort_challenge.observed_hand_indexes
	var turn := played if observing else mini(played + 1, status.required_hands)
	line_text(s, 161, "Hand %d of %d" % [turn, status.required_hands], GOLD, 14)
	line_text(s, 182, "Watch Player's first two cards" if turn * 2 <= n else "One last mark on Player")
	var count := mini(2, n - (turn - 1) * 2)
	for i in range(count):
		var p := Vector2(CENTER + 76 * (i - (count - 1) * 0.5), 232)
		var box := Rect2(p - Vector2(25, 26), Vector2(50, 52))
		s.draw_rect(box, INK)
		rim(s, box, BRASS)
		if marks.has(i):
			mark(s, marks[i], p - Vector2(0, 7), 1.55)
			s.surface_label_centered(NAMES[marks[i]], Rect2(p + Vector2(-24, 7), Vector2(48, 17)), 11, PAINT[marks[i]])
		else:
			s.surface_label_centered(str((turn - 1) * 2 + i + 1), box, 18, GOLD)
	line_text(s, 265, "Remember the order." if observing else "Bet or choose Sit Out to deal.", GOLD)
	line_text(s, 294, "After the last hand, enter")
	line_text(s, 311, "all %d marks in order." % n)


static func answers(s, choices: Array, action: String, enabled: bool) -> void:
	for i in range(3):
		var cue: String = choices[i]
		var box := Rect2(689 + 65 * i, 242, 60, 46)
		var hot: bool = enabled and (s.surface_has_button_focus(action, i) or s.surface_region_hovered(action, i))
		s.draw_rect(box, PAPER if hot else INK)
		s.draw_rect(box, IVORY if hot else PAINT[cue] if enabled else BRASS, false, 2 if hot else 1)
		mark(s, cue, box.get_center() - Vector2(0, 8))
		var labels := SHAPES if action == "baccarat_shoe_read_answer" else NAMES
		s.surface_label_centered(labels[cue], Rect2(box.position + Vector2(0, 23), Vector2(60, 19)), 12, PAINT[cue])
		if enabled:
			s.surface_add_focusable_hit(box, action, i)
