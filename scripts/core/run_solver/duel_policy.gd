extends RefCounted

const DecisionContext := preload("res://scripts/core/run_solver/decision_context.gd")

const WAIT := "wait 12"
const CLASSIFIED_ITEMS := [
	"marked_cards", "foil_sleeve", "weighted_keyring", "xray_glasses", "tab_detector", "tarot_card",
]
const WARNING_CHOICES := {
	"eye_in_the_sky": "change_table",
	"pit_boss_sweep": "lay_low",
	"blackjack_counter_probe": "play_dumb",
	"floor_staff_heat_warning": "talk_back",
	"pit_boss_heat_warning": "walk_now",
}
# Incidental encounters can interrupt travel as well as play at the Grand.
const INCIDENTAL_CHOICES := {
	"shift_change": "ignore",
	"rival_counter": "play_through",
	"counter_payoff": "take_signal",
	"staff_shift_tip": "save_cash",
	"on_the_house": "refuse",
	"lights_out": "freeze",
	"lights_out_return": "stand_still",
	"whale_sighting": "fade",
	"comped_suite_offer": "decline",
	"lay_low_booth": "keep_moving",
	"door_bribe": "walk_past",
	"lucky_streak_temptation": "pocket",
	"machine_jam": "wait",
}
const VICTORY_MARGIN := -60
const DETECTION_PENALTY := 18
const CONSERVATIVE_DETECTION_CHANCE := 0.95
const MAX_FUTURE_TELL_CHANCE := 0.70
const CLOSE_STAND_SCORE := 0.035
const LATE_CLOSE_STAND_SCORE := 0.01
const LOOKAWAY_INPUT_MARGIN_MSEC := 120
const FLOOR_PAYOUT_HEAT_LIMIT := 20


static func observe_duel_ante(game: Dictionary, surface: Dictionary) -> void:
	# The double quote comes from the fixed Back Room bet, even when the ordinary stake still shows.
	var double_quote := int(surface.get("boss_double_stake", 0))
	game["duel_ante"] = floori(float(double_quote) / 2.0) if double_quote > 0 else int(surface.get("selected_stake", 0))


static func observe_floor_peek(game: Dictionary, blackjack: BlackjackGame, canvas: Control) -> void:
	if blackjack == null or canvas == null or not bool(game.get("peek_available", false)):
		return
	var focus := blackjack._dealer_focus_for_surface_state(canvas, canvas.realtime_surface_state())
	var still_looking_away := not bool(focus.get("lookaway_active", false)) \
		or int(focus.get("lookaway_remaining_msec", 0)) >= LOOKAWAY_INPUT_MARGIN_MSEC
	game["peek_window_open"] = bool(focus.get("peek_window_open", false)) and still_looking_away


static func decide(observation: Dictionary, policy: String = "balanced") -> Dictionary:
	return DecisionContext.from_command(observation, _decide_command(observation, policy))


static func _decide_command(observation: Dictionary, policy: String = "balanced") -> String:
	var public: Dictionary = observation.get("observable", observation)
	var clickable: Dictionary = observation.get("clickable", public.get("clickable", {}))
	var screen: Dictionary = public.get("screen", {})
	var game: Dictionary = public.get("game", {})
	var environment: Dictionary = public.get("environment", {})
	var duel := bool(game.get("boss_duel_active", false))
	var venue := str(environment.get("archetype_id", ""))
	var grand := venue.begins_with("grand_casino")
	var blackjack := str(screen.get("screen", "")) == "GAME" and str(game.get("game_id", "")) == "blackjack"
	var popup: Dictionary = public.get("event_popup", {})
	var talk: Dictionary = public.get("talk", {})
	var heat := int(public.get("status_hud", {}).get("heat_level", -1))
	var can_take_floor_payout := grand and not duel and venue != "grand_casino_back_room"
	if bool(popup.get("visible", false)):
		var overlay: Dictionary = screen.get("overlay_state", {})
		if grand and str(overlay.get("event_choice_popup_type", "")) == "wager_confirmation":
			return _confirm_wager(clickable)
		return _visible_choice(popup, popup.get("choices", []), grand or blackjack, heat,
			int(public.get("duel_edge_answers", 0)), can_take_floor_payout)
	if bool(talk.get("visible", false)) and bool(talk.get("expanded", false)):
		return _visible_choice(talk, clickable.get("talk_choices", []), grand or blackjack, heat,
			int(public.get("duel_edge_answers", 0)), can_take_floor_payout)
	if not blackjack or not (grand or duel):
		return ""
	var actions: Array = clickable.get("game_surface_actions", [])
	var priority := _first_action(actions, ["ending.ack", "showdown_exit", "blackjack_retry_pending"])
	if not priority.is_empty():
		return priority
	var phase := str(game.get("phase", ""))
	if phase == "barred":
		return _back(actions)
	if phase == "betting":
		if not duel:
			var launched := bool(observation.get("ordinary_round_in_progress", false))
			var minimum := int(game.get("stake_min", 0))
			var hud: Dictionary = public.get("status_hud", {})
			var short := bool(hud.get("chips_rendered", false)) and int(hud.get("chips", 0)) < minimum
			if launched or short:
				return _back(actions)
			if int(game.get("selected_stake", minimum)) > minimum:
				var clear := _action(actions, "blackjack_clear_bet")
				return clear if not clear.is_empty() else WAIT
		var deal := _action(actions, "blackjack_deal")
		return deal if bool(game.get("can_deal", false)) and not deal.is_empty() else WAIT
	if duel:
		var call := _rourke_call(game, actions)
		if not call.is_empty():
			return call
	if bool(game.get("settle_available", false)) or phase == "settling":
		if bool(game.get("settlement_wait", false)):
			return "wait 48"
		var settle := _action(actions, "blackjack_settle")
		return settle if bool(game.get("settle_available", false)) and not settle.is_empty() else WAIT
	if phase != "decision":
		return WAIT
	if not duel and bool(game.get("peek_available", false)) and not bool(game.get("dealer_hole_visible", false)):
		var peek := _action(actions, "blackjack_peek")
		if bool(game.get("peek_window_open", false)) and not peek.is_empty():
			return peek
		var distraction := _action(actions, "blackjack_distraction")
		if not distraction.is_empty() and int(game.get("floor_distractions", 0)) < 2:
			return distraction
	var hit := _action(actions, "blackjack_hit") if bool(game.get("can_hit", false)) else ""
	var stand := _action(actions, "blackjack_stand") if bool(game.get("can_stand", false)) else ""
	var double := ""
	if duel and policy == "risk_aware" and bool(game.get("can_double", false)):
		double = _action(actions, "blackjack_double")
	if hit.is_empty():
		return stand if not stand.is_empty() else WAIT
	if stand.is_empty():
		return hit
	var peek := _action(actions, "blackjack_peek") if duel and not bool(game.get("dealer_hole_visible", false)) else ""
	return _choose_hand(game, policy, hit, stand, double, peek)


static func _visible_choice(surface: Dictionary, choices: Array, route_context: bool, heat: int, edge_answers: int, can_take_floor_payout: bool = false) -> String:
	if not bool(surface.get("render_valid", false)):
		return WAIT if route_context else ""
	var event_id := str(surface.get("event_id", ""))
	if can_take_floor_payout and heat >= 0:
		if event_id == "whale_sighting" and heat + 8 <= FLOOR_PAYOUT_HEAT_LIMIT and _enabled_choice(choices, "tail"):
			return "click_choice tail"
		if event_id == "lucky_streak_temptation" and heat + 5 <= FLOOR_PAYOUT_HEAT_LIMIT and _enabled_choice(choices, "press"):
			return "click_choice press"
	var incidental := str(INCIDENTAL_CHOICES.get(event_id, ""))
	if not incidental.is_empty() and _enabled_choice(choices, incidental):
		return "click_choice " + incidental
	if surface.has("body_complete") and not bool(surface["body_complete"]):
		return WAIT if route_context else ""
	if event_id == "the_house_calls":
		# This policy conserves the stack and takes the disclosed one-chip
		# pass. It has no access to hidden answers on the skill boards.
		for choice in ["enter_back_room", "pass_challenge", "face_rourke"]:
			if _enabled_choice(choices, choice):
				return "click_choice %s" % choice
		if _enabled_choice(choices, "take_the_edge"):
			return "click_choice " + _interrogation_answer(choices, edge_answers, heat)
		if _enabled_choice(choices, "change_walk_choice"):
			for review: Dictionary in choices:
				var id := str(review.get("id", ""))
				if bool(review.get("enabled", false)) and (id.begins_with("hand_to_crew__") or id.begins_with("trash_item__")):
					return "click_choice " + id
		if _enabled_choice(choices, "keep_everything"):
			for item_id in CLASSIFIED_ITEMS:
				for prefix in ["hand_to_crew__", "trash_item__"]:
					var choice: String = prefix + item_id
					if _enabled_choice(choices, choice):
						return "click_choice %s" % choice
			return "click_choice keep_everything"
		# The escort keeps the scene visible while the previous answer plays out.
		return WAIT
	var warning := str(WARNING_CHOICES.get(event_id, ""))
	if heat >= 80 and event_id == "floor_staff_heat_warning" and _enabled_choice(choices, "play_cool"):
		warning = "play_cool"
	if heat >= 80 and event_id == "eye_in_the_sky" and _enabled_choice(choices, "change_table"):
		warning = "change_table"
	if route_context and not warning.is_empty() and _enabled_choice(choices, warning):
		return "click_choice %s" % warning
	return ""


static func _interrogation_answer(choices: Array, edge_answers: int, heat: int) -> String:
	var scores := {}
	for choice: Dictionary in choices:
		if not bool(choice.get("enabled", false)):
			continue
		var text := str(choice.get("text", ""))
		if text.contains("no leverage"):
			scores[choice.get("id")] = 0
			continue
		var close := text.rfind(" leverage)")
		if close > 0:
			var start := text.rfind("(", close)
			var signed := text.substr(start + 1, close - start - 1)
			if signed.is_valid_int():
				scores[choice.get("id")] = int(signed)
	if not scores.has("take_the_edge"):
		return "take_the_edge"
	var edge := int(scores["take_the_edge"])
	var clean := int(scores.get("hold_steady", 0))
	var social := int(scores.get("talk_down", -99))
	var safer := "hold_steady" if clean >= social else "talk_down"
	var safer_score := maxi(clean, social)
	if not scores.has(safer):
		return "take_the_edge"
	# One edge answer already unlocks the extra tells. At low Heat, further
	# edge answers can grow Rourke's stack more than they add in leverage.
	if heat >= 0 and heat <= 30 and edge_answers > 0 and safer_score >= edge - 15:
		return safer
	# A weakened record at high Heat already gives Rourke harsher terms. Stronger leverage also draws more readable tricks.
	var compromised := scores.has("hold_steady") and (clean < 0 or (heat >= 60 and clean < 8))
	if compromised and edge > safer_score:
		return "take_the_edge"
	# Raise the threshold after a watched answer.
	if (edge_answers == 0 and safer_score >= edge - 9) \
			or (edge_answers > 0 and safer_score >= edge - 12):
		return safer
	return "take_the_edge"


static func _enabled_choice(choices: Array, expected_id: String) -> bool:
	for choice: Dictionary in choices:
		if choice.get("id") == expected_id and bool(choice.get("enabled", false)):
			return true
	return false


static func _confirm_wager(clickable: Dictionary) -> String:
	for button: Dictionary in clickable.get("buttons", []):
		if button.get("text") == "Confirm Bet" and bool(button.get("enabled", false)) \
				and bool(button.get("fully_visible", true)):
			return "click_button Confirm Bet"
	return WAIT


static func _rourke_call(game: Dictionary, actions: Array) -> String:
	if bool(game.get("boss_callout_used", false)) or bool(game.get("can_deal", false)):
		return ""
	var tell := str(game.get("boss_tell", ""))
	var wanted := ""
	if tell.begins_with("Rourke squares the cards twice") or tell.begins_with("Rourke squares one slug twice"):
		wanted = "deck_stack"
	elif tell.begins_with("Rourke's thumb stays under the card") or tell.begins_with("His thumb stays under the down card"):
		wanted = "hole_swap"
	if wanted.is_empty():
		return ""
	var callouts: Array = game.get("boss_callouts", [])
	for callout: Dictionary in callouts:
		var index := int(callout.get("index", -1))
		if callout.get("id") == wanted and index >= 0:
			var call := _action(actions, "blackjack_boss_callout", index)
			return call if not call.is_empty() else WAIT
	return WAIT


static func _back(actions: Array) -> String:
	var back := _first_action(actions, ["surface_back", "leave_game"])
	return back if not back.is_empty() else WAIT


static func _first_action(actions: Array, names: Array) -> String:
	for name: String in names:
		var command := _action(actions, name)
		if not command.is_empty():
			return command
	return ""


static func _action(actions: Array, name: String, index: int = -2) -> String:
	for action: Dictionary in actions:
		if action.get("action") != name or not bool(action.get("enabled", false)):
			continue
		var public_index := int(action.get("index", 0))
		if index == -2 or index == public_index:
			return "click_action %s %d" % [name, public_index]
	return ""


static func _choose_hand(game: Dictionary, policy: String, hit: String, stand: String, double: String, peek: String) -> String:
	var hands: Array = game.get("player_hands", [])
	var hand_index := int(game.get("active_hand_index", 0))
	var hand: Dictionary = hands[hand_index] if hand_index >= 0 and hand_index < hands.size() else {}
	var total := int(hand.get("total", game.get("blackjack_total", 0)))
	if total < 1:
		return WAIT
	var up := _card_value(game.get("dealer_up_card", {}))
	if policy == "baseline" or up == 0:
		return hit if total < 17 else stand
	var soft := bool(hand.get("soft", game.get("blackjack_soft", false)))
	var margin := int(game.get("boss_player_stack", 0)) - int(game.get("boss_rourke_stack", 0))
	# Avoid extra bust risk when ahead against a weak upcard.
	if policy == "risk_aware" and bool(game.get("boss_duel_active", false)) and margin >= 0 \
			and not bool(game.get("dealer_hole_visible", false)) and not soft \
			and ((total >= 13 and total <= 16 and up >= 2 and up <= 6) or (total == 12 and up >= 4 and up <= 6)):
		return stand
	var shown: Array = game.get("dealer_cards", []) if bool(game.get("dealer_hole_visible", false)) else []
	var hole := _card_value(shown[1]) if shown.size() > 1 else 0
	if up + hole == 11 and mini(up, hole) == 1:
		return stand
	var rules := str(game.get("table_rules_text", "")).to_lower()
	var hits_soft_17 := "hits soft 17" in rules or "h17" in rules
	var weights := _duel_rank_weights(hands, up, hole) if bool(game.get("boss_duel_active", false)) else _duel_rank_weights([], 0, 0)
	var distribution := _dealer_distribution(up, hole, hits_soft_17, weights)
	var rounds := int(game.get("boss_hand_limit", 5)) - int(game.get("boss_hand_number", 1))
	var ante := _duel_ante(game)
	var must_double := rounds == 0 and margin + 2 * ante < VICTORY_MARGIN
	var favorable_double := (not soft and total >= 9 and total <= 11) \
			or (soft and total >= 13 and total <= 18 and (up in [5, 6] or (total >= 17 and up in [3, 4])))
	# Keep the option to draw again if a regular win can clear the final hand.
	var can_double := not double.is_empty() and (must_double if rounds == 0 else favorable_double)
	var peeked := bool(game.get("duel_peeked", false))
	var utilities := _transfer_utilities(game, policy, CONSERVATIVE_DETECTION_CHANCE if peeked else 0.0)
	var scores := _hand_scores(total, soft, distribution, utilities, can_double, weights)
	var loss_keeps_survival := margin - 2 * ante >= VICTORY_MARGIN
	var weak_dealer := up >= 2 and up <= 6
	var close_hard_hand := total in [15, 16, 17] and margin >= 0 \
			or total >= 12 and total <= 17 and weak_dealer and loss_keeps_survival
	if bool(game.get("boss_duel_active", false)) and policy == "risk_aware" and rounds >= 2 \
			and not soft and close_hard_hand \
			and scores.x >= maxf(scores.y, scores.z) - CLOSE_STAND_SCORE:
		return stand
	if bool(game.get("boss_duel_active", false)) and policy == "risk_aware" and rounds == 1 \
			and not soft and total >= 13 and total <= 16 and weak_dealer \
			and scores.x >= maxf(scores.y, scores.z) - LATE_CLOSE_STAND_SCORE:
		return stand
	# On the last hand, preserve a winning regular bet against the Peek penalty.
	if not peek.is_empty() and not peeked and policy == "risk_aware" and (rounds <= 1 or margin < VICTORY_MARGIN) \
			and (rounds > 0 or must_double):
		var exposed := _peek_value(game, total, soft, up, hits_soft_17, can_double, weights)
		if exposed > maxf(maxf(scores.x, scores.y), scores.z) + 0.05:
			return peek
	if scores.z > maxf(scores.y, scores.x) + 0.000001:
		return double
	return hit if scores.y > scores.x + 0.000001 else stand


static func _peek_value(game: Dictionary, total: int, soft: bool, up: int, h17: bool, can_double: bool, weights: PackedFloat64Array) -> float:
	var utilities := _transfer_utilities(game, "risk_aware", CONSERVATIVE_DETECTION_CHANCE)
	var value := 0.0
	var probability := 0.0
	for hole in range(1, 11):
		if mini(up, hole) == 1 and up + hole == 11:
			continue
		var weight := weights[hole]
		var scores := _hand_scores(total, soft, _dealer_distribution(up, hole, h17, weights), utilities, can_double, weights)
		value += weight * maxf(maxf(scores.x, scores.y), scores.z)
		probability += weight
	return value / probability


static func _hand_scores(total: int, soft: bool, distribution: PackedFloat64Array, utilities: Dictionary, can_double: bool, weights: PackedFloat64Array) -> Vector3:
	var memo := {}
	var stand_value := _stand_value(total, distribution, utilities, 1)
	var hit_value := 0.0
	var double_value := 0.0
	for value in range(1, 11):
		var next := _add_card(total, soft, value)
		var weight := weights[value]
		hit_value += weight * _hand_value(next.x, next.y == 1, distribution, utilities, weights, memo)
		if can_double:
			double_value += weight * _stand_value(next.x, distribution, utilities, 2)
	return Vector3(stand_value, hit_value, double_value if can_double else -INF)


static func _card_value(card: Dictionary) -> int:
	var rank := int(card.get("rank", 0))
	return 1 if rank == 14 else mini(rank, 10)


static func _duel_rank_weights(hands: Array, up: int, hole: int) -> PackedFloat64Array:
	# Rourke refreshes two decks each hand. Exclude cards the player has already seen.
	var counts := PackedFloat64Array([0.0, 8.0, 8.0, 8.0, 8.0, 8.0, 8.0, 8.0, 8.0, 8.0, 32.0])
	var visible: Array[int] = [up, hole]
	for hand: Dictionary in hands:
		for card: Dictionary in hand.get("cards", []):
			visible.append(_card_value(card))
	var remaining := 104.0
	for rank in visible:
		if rank >= 1 and rank <= 10 and counts[rank] > 0.0:
			counts[rank] -= 1.0
			remaining -= 1.0
	for rank in range(1, 11):
		counts[rank] /= remaining
	return counts


static func _add_card(total: int, soft: bool, value: int) -> Vector2i:
	var next_total := total + value
	if value == 1 and next_total + 10 <= 21 and not soft:
		return Vector2i(next_total + 10, 1)
	if soft and next_total > 21:
		return Vector2i(next_total - 10, 0)
	return Vector2i(next_total, int(soft))


static func _dealer_distribution(up: int, hole: int, hits_soft_17: bool, weights: PackedFloat64Array) -> PackedFloat64Array:
	# Approximate dealer totals 17 through 21 and bust using rank frequencies.
	var result := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var opening := _add_card(0, false, up)
	var memo := {}
	if hole > 0:
		var start := _add_card(opening.x, opening.y == 1, hole)
		return _dealer_tail(start.x, start.y == 1, hits_soft_17, weights, memo)
	var probability := 0.0
	for value in range(1, 11):
		var start := _add_card(opening.x, opening.y == 1, value)
		# A live decision proves the dealer's automatic blackjack check passed.
		if start.x == 21:
			continue
		var weight := weights[value]
		probability += weight
		var tail := _dealer_tail(start.x, start.y == 1, hits_soft_17, weights, memo)
		for index in result.size():
			result[index] += weight * tail[index]
	for index in result.size():
		result[index] /= probability
	return result


static func _dealer_tail(total: int, soft: bool, hits_soft_17: bool, weights: PackedFloat64Array, memo: Dictionary) -> PackedFloat64Array:
	var key := Vector2i(total, int(soft))
	if memo.has(key):
		return memo[key]
	var result := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	if total > 21:
		result[5] = 1.0
	elif total >= 17 and not (total == 17 and soft and hits_soft_17):
		result[total - 17] = 1.0
	else:
		for value in range(1, 11):
			var next := _add_card(total, soft, value)
			var tail := _dealer_tail(next.x, next.y == 1, hits_soft_17, weights, memo)
			var weight := weights[value]
			for index in result.size():
				result[index] += weight * tail[index]
	memo[key] = result
	return result


static func _stand_value(total: int, distribution: PackedFloat64Array, utilities: Dictionary, units: int) -> float:
	if total > 21:
		return float(utilities[-units])
	var value := distribution[5] * float(utilities[units])
	for index in range(5):
		var dealer := index + 17
		var transfer := units if total > dealer else -units if total < dealer else 0
		value += distribution[index] * float(utilities[transfer])
	return value


static func _hand_value(total: int, soft: bool, distribution: PackedFloat64Array, utilities: Dictionary, weights: PackedFloat64Array, memo: Dictionary) -> float:
	var key := Vector2i(total, int(soft))
	if memo.has(key):
		return float(memo[key])
	var result := _stand_value(total, distribution, utilities, 1)
	if total < 21:
		var hit_value := 0.0
		for value in range(1, 11):
			var next := _add_card(total, soft, value)
			hit_value += weights[value] * _hand_value(next.x, next.y == 1, distribution, utilities, weights, memo)
		result = maxf(result, hit_value)
	memo[key] = result
	return result


static func _duel_ante(game: Dictionary) -> int:
	var ante := int(game.get("duel_ante", 0))
	if ante <= 0:
		ante = maxi(int(game.get("main_wager_cost", 0)), int(game.get("selected_stake", 0)))
	return ante if ante > 0 else 20


static func _transfer_utilities(game: Dictionary, policy: String, detection_chance: float = 0.0) -> Dictionary:
	if policy != "risk_aware" or not bool(game.get("boss_duel_active", false)):
		return {-2: -2.0, -1: -1.0, 0: 0.0, 1: 1.0, 2: 2.0}
	var player := int(game.get("boss_player_stack", 0))
	var rourke := int(game.get("boss_rourke_stack", 0))
	var ante := _duel_ante(game)
	var rounds := clampi(int(game.get("boss_hand_limit", 5)) - int(game.get("boss_hand_number", 1)), 0, 4)
	var memo := {}
	var result := {}
	var tell_chance := minf(MAX_FUTURE_TELL_CHANCE,
		(1.4 + float(game.get("duel_seen_tells", 0))) / (2.0 + float(game.get("duel_seen_hands", 0))))
	for units in range(-2, 3):
		var transfer := clampi(units * ante, -player, rourke)
		var victory := _future_victory(player + transfer, rourke - transfer, rounds, ante, tell_chance, memo)
		if detection_chance > 0.0:
			var caught := clampi(units * ante - DETECTION_PENALTY, -player, rourke)
			var caught_victory := _future_victory(player + caught, rourke - caught, rounds, ante, tell_chance, memo)
			victory = lerpf(victory, caught_victory, detection_chance)
		# Prefer the better chip result by a small amount when survival is tied.
		result[units] = victory + 0.0001 * transfer
	return result


static func _future_victory(player: int, rourke: int, rounds: int, ante: int, tell_chance: float, memo: Dictionary) -> float:
	if player <= 0:
		return 0.0
	if rourke <= 0:
		return 1.0
	if rounds == 0:
		return float(player - rourke >= VICTORY_MARGIN)
	var key := Vector2i(player, rounds)
	if memo.has(key):
		return float(memo[key])
	# Estimate future callouts from aggregate frequencies.
	var result := 0.0
	for call_index in range(2):
		var call := 0 if call_index == 0 else mini(18, rourke)
		var call_weight := 1.0 - tell_chance if call_index == 0 else tell_chance
		if call == rourke:
			result += call_weight
			continue
		for outcome in [[-ante, 0.47], [0, 0.085], [ante, 0.40], [floori(1.5 * ante), 0.045]]:
			var transfer := clampi(int(outcome[0]), -player - call, rourke - call)
			result += call_weight * float(outcome[1]) * _future_victory(
				player + call + transfer, rourke - call - transfer, rounds - 1, ante, tell_chance, memo
			)
	memo[key] = result
	return result
