extends "res://scripts/games/salon_cards.gd"

const PLURAL := ["", "", "twos", "threes", "fours", "fives", "sixes", "sevens", "eights", "nines", "tens", "jacks", "queens", "kings", "aces"]
const FADED := Color("#d5bba6")
# Plain-language reads on public playing styles, independent of the current hand.
const READS := {
	"crew_rook": "Rook waits for strong cards. A big raise can force a fold on a close call.",
	"crew_velvet": "Velvet hides big hands. Watch for a raise after a check, or a bluff on the river.",
	"crew_knuckles": "Knuckles bets big even with a draw. Expect wilder bets after a loss.",
	"crew_switch": "Switch makes small bets to test you and picks up on repeated bluffs.",
	"crew_mags": "Mags plays good cards and rarely bluffs. Take a big bet seriously.",
	"crew_bishop": "Bishop plays few hands. A check can set up a big raise.",
	"crew_lucky": "Lucky calls most bets hoping to hit the next card. Bluffs rarely work here.",
}
const NEXT := {"preflop": "Three shared cards come next.", "flop": "One card comes on the turn.",
	"turn": "One last card comes on the river.", "river": "Last round before showdown."}


static func draw(s, state: Dictionary, dealing: bool, settling: bool) -> void:
	if state.table_talk_active:
		s.surface_set_button_focus_default("")
		s.surface_label_centered("Table talk", Rect2(60, 355, 340, 26), 17, GOLD)
		s.surface_label_centered("Answer the crew to continue.", Rect2(60, 384, 340, 23), 14, IVORY)
	elif not state.buy_in_open:
		_wait(s, "Chair reserved", "An associate at this table needs to vouch for you.")
	elif settling:
		_wait(s, "Showdown" if state.community_cards.size() == 5 else "Hand over", "Turning the cards" if dealing else "Paying the pot")
	elif dealing:
		_wait(s, "Dealing" if state.poker_animation_kind == "deal" else "Cards in motion", _observation(state))
	elif state.tell_panel_open:
		_tells(s, state)
	elif state.raise_panel_open:
		_raises(s, state)
	elif state.legal_actions.is_empty():
		var name: String = state.turn_owner_name
		var cue := _observation(state)
		if not state.active_tell.is_empty():
			cue = str(state.active_tell.cue).left(1).to_upper() + str(state.active_tell.cue).substr(1) + "."
		_wait(s, "%s is thinking" % name if not name.is_empty() else "Watching the table", cue)
	else:
		_moves(s, state)


static func _wait(s, title: String, detail: String) -> void:
	s.surface_set_button_focus_default("")
	s.surface_label_centered(title, Rect2(167, 355, 566, 26), 17, GOLD)
	s.surface_label_centered(detail, Rect2(95, 384, 710, 23), 14, IVORY)
	for side in [-1, 1]:
		var p := Vector2(450 + side * 177, 369)
		diamond(s, p, Vector2(4, 3), GOLD)
		s.draw_line(p + Vector2(8 * side, 0), p + Vector2(58 * side, 0), BRASS)


static func _observation(state: Dictionary) -> String:
	var clue: Dictionary = state.observation
	var detail := str(clue.get("quirk" if clue.get("channel") == "portrait" else "line", ""))
	return state.banter if detail.is_empty() else detail


static func _button(s, box: Rect2, action: String, label: String, ink: Color, enabled := true, primary := false, index := 0) -> void:
	var focus: bool = s.surface_has_button_focus(action, index)
	key(s, box, label, ink, enabled, primary, focus or s.surface_region_hovered(action, index))
	if enabled:
		s.surface_add_focusable_hit(box, action, index)
		if focus:
			s.draw_rect(box.grow(2), IVORY, false, 1.5)


static func _moves(s, state: Dictionary) -> void:
	var choices: Array = state.legal_actions
	var width := minf(165, (778.0 - (choices.size() - 1) * 12) / choices.size())
	var start := 450 - (choices.size() * (width + 12) - 12) * 0.5
	var text := _hint(state)
	var reading := false
	for i in state.seats.size():
		if s.surface_region_hovered("poker_study", i) or s.surface_has_button_focus("poker_study", i) or state.studied_seat == i:
			reading = true
			text = READS.get(state.seats[i].member_id, state.seats[i].style_summary)
			if s.surface_region_hovered("poker_study", i):
				break
	var default_action := ""
	for i in choices.size():
		var item: Dictionary = choices[i]
		var id: String = item.id
		var action := "poker_" + id
		var label: String = item.label
		var accent := IVORY
		var primary: bool = id in ["deal", "new_session", "call", "draw", "hide_table", "answer_duty", "choose_company"]
		match id:
			"raise":
				if state.turn_engine == "ordered_v1":
					action = "poker_raise_open"
					label = "Bet…" if state.current_bet == 0 else "Raise…"
				accent = MINT
			"fake_tell":
				action = "poker_tell_open"
				label = "Fake Tell…"
				accent = Color("#d1b5ff")
			"all_in", "fold", "abort_night":
				accent = ROSE
			"deal":
				if state.turn_engine == "ordered_v1":
					label = "Deal   •   $%d blind" % state.next_blind if state.next_blind > 0 else "Deal hand"
		if primary or default_action.is_empty():
			default_action = action
		var hover: bool = s.surface_region_hovered(action, 0)
		var explain_focus: bool = not reading and not primary and s.surface_has_button_focus(action, 0)
		if (hover or explain_focus) and (state.phase != "idle" or state.last_result.is_empty()):
			text = _explain(state, item)
		var box := Rect2(start + i * (width + 12), 377, width, 37)
		_button(s, box, action, label, GOLD if primary else accent, true, primary)
	s.surface_set_button_focus_default(default_action)
	s.surface_label_centered(text, Rect2(69, 351, 762, 22), 13, IVORY)


static func hand_name(hand: Dictionary) -> String:
	if hand.is_empty():
		return ""
	var high := int(hand.high)
	match hand.category:
		0: return "High card   " + Shoe.rank_label(high)
		1: return "Pair of " + PLURAL[high]
		2: return "Two pair   %s / %s" % [Shoe.rank_label(high), Shoe.rank_label(int(hand.signature[2]))]
		3: return "Three " + PLURAL[high]
		7: return "Four " + PLURAL[high]
	return hand.label


static func _result(state: Dictionary) -> String:
	var last: Dictionary = state.last_result
	var net := int(last.get("payout", 0)) - int(state.player_contribution)
	var result := "Even" if net == 0 else "%s$%d" % ["+" if net > 0 else "−", absi(net)]
	var summary := str(last.message)
	if state.turn_engine == "ordered_v1" and last.has("awards"):
		var names := PackedStringArray()
		var rank := ""
		if "player" in last.winners:
			names.append("You")
			rank = hand_name(state.player_hand) if not state.highlighted_cards.is_empty() else ""
		for seat in state.seats:
			if seat.member_id in last.winners:
				names.append(seat.name)
				rank = hand_name(seat.get("showdown_hand", {}))
		if names.size() == 1:
			var verb := "win" if "player" in last.winners else "wins"
			summary = "%s %s $%d" % [names[0], verb, last.awards.get(last.winners[0], 0)]
			summary += "   •   " + rank if not rank.is_empty() else " by folds"
		elif names.size() > 1:
			summary = "Pots paid to " + ", ".join(names)
	return "%s    •    Your net    %s" % [summary, result]


static func _hint(state: Dictionary) -> String:
	if state.phase == "idle":
		if not state.last_result.is_empty():
			return _result(state)
		if state.legal_actions[0].id != "deal":
			return state.legal_actions[0].summary
		return "Select a player to learn their style. Watch their gestures for clues."
	if state.phase == "draw":
		return "Select the cards to keep. Draw replaces the others."
	if not state.nick.is_empty():
		return "Lift while the nail is in the green. Stay out of the light."
	var price := "Check for free" if state.amount_to_call == 0 else "Call $%d" % state.amount_to_call
	if state.amount_to_call > state.player_stack:
		price = "Short of the call"
	var shown := ""
	if not state.player_signal.is_empty():
		shown = "    •    Showing " + ("strength" if state.player_signal.style == "strong" else "weakness")
	var next: String = NEXT.get(state.phase, "Choose your move.")
	if not state.mark_targets.is_empty():
		next = "Press a bracketed card to mark it. +%d Heat" % state.mark_heat
	return "Your turn    •    %s    •    %s%s" % [price, next, shown]


static func _explain(state: Dictionary, item: Dictionary) -> String:
	match item.id:
		"fake_tell": return "Act strong to discourage calls or weak to invite them. You still get to bet."
		"all_in": return "Risk your remaining $%d. You can only win pots you contributed to." % state.player_stack
		"call":
			if state.amount_to_call <= 0:
				return "Check passes the action without adding money."
			return "Match the bet for $%d. You’ll have $%d left." % [state.amount_to_call, state.player_stack - state.amount_to_call]
		"fold": return "Give up this pot. The $%d you put in stays on the table." % state.player_contribution
		"raise": return "Choose your total for this betting round. You’ll see the extra cost before confirming."
		"new_session": return "Start a fresh session with the crew."
		"cash_out": return "Finish this session and leave the poker table."
		"deal": return "Each player gets two cards. The next two seats after the dealer button post $%d and $%d." % state.blinds
	return item.summary


static func _raises(s, state: Dictionary) -> void:
	s.surface_set_button_focus_default("poker_raise_confirm")
	var total := int(state.selected_raise_to)
	var low := int(state.minimum_raise_to)
	var high := int(state.maximum_raise_to)
	var cost := int(state.raise_cost)
	var details := "Already in $%d    •    Add $%d    •    $%d left in your stack" % [total - cost, cost, state.player_stack - cost]
	s.surface_label_centered(details, Rect2(84, 351, 732, 22), 13, IVORY)
	var x := 42
	for item in [["min", "Min $%d" % low, 85, total > low], ["minus_five", "−5", 45, total > low],
			["minus_one", "−1", 45, total > low], ["", "$%d" % total, 76, false],
			["plus_one", "+1", 45, total < high], ["plus_five", "+5", 45, total < high], ["max", "Max $%d" % high, 91, total < high]]:
		var box := Rect2(x, 377, item[2], 37)
		if item[0] == "":
			s.surface_label_centered(item[1], box, 18, GOLD)
		else:
			_button(s, box, "poker_raise_" + item[0], item[1], IVORY, item[3])
		x += int(item[2]) + 8
	_button(s, Rect2(556, 377, 100, 37), "poker_raise_cancel", "Cancel", FADED)
	var verb := "Bet" if state.current_bet == 0 else "Raise to"
	if cost == int(state.player_stack):
		verb = "All in to"
	_button(s, Rect2(666, 377, 191, 37), "poker_raise_confirm", "%s $%d" % [verb, total], GOLD, true, true)


static func _tells(s, state: Dictionary) -> void:
	s.surface_set_button_focus_default("poker_tell_style")
	var strong: bool = state.tell_style == "strong"
	var intent := "A close hand may fold." if strong else "A close hand may call."
	s.surface_label_centered("%s   You still get to bet. A bluff exposed at showdown hurts credibility." % intent, Rect2(65, 351, 770, 22), 13, IVORY)
	s.surface_label_centered("Credibility   %d" % state.tell_reputation, Rect2(38, 377, 143, 18), 13, GOLD)
	s.surface_label_centered("Once per round", Rect2(38, 395, 143, 16), 11, FADED)
	_button(s, Rect2(190, 377, 133, 37), "poker_tell_style", "Act strong", MINT, true, strong, 0)
	_button(s, Rect2(334, 377, 133, 37), "poker_tell_style", "Act weak", MINT, true, not strong, 1)
	_button(s, Rect2(497, 377, 109, 37), "poker_tell_cancel", "Cancel", FADED)
	_button(s, Rect2(617, 377, 216, 37), "poker_fake_tell", "Show strength" if strong else "Show weakness", GOLD, true, true)
