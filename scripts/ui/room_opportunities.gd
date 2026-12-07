extends RefCounted

# Compare the marginal value of public actions at this point in the run.
# Scores are for choosing captions only. They never execute or select a move.
const MIN_SUGGESTION := 10
const GEAR := 27
const INVITATION := 40
const CASH_IN := 40
const CLAIM := 76
const HANDOFF := 88

# Signed directions correspond to modifiers consumed by each table. The run's
# effect lookup includes carried items, family effects and active synergies.
const GAME_EFFECTS := {
	"blackjack": ["cards", {"blackjack_basic_strategy_card": 1, "blackjack_peek_loss_reduction": 1, "blackjack_count_edge_bonus": 1, "blackjack_side_bet_flat_bonus": 1}],
	"baccarat": ["cards", {"baccarat_edge_sort_cue_count": -1, "baccarat_edge_sort_memory_tolerance": 1}],
	"video_poker": ["cards", {"video_poker_strategy_hint": 1}],
	"bar_dice": ["dice", {"bar_dice_controlled_roll_perfect_msec": 1, "bar_dice_controlled_roll_good_msec": 1}],
	"roulette": ["wheel", {"roulette_past_post_perfect_msec": 1, "roulette_past_post_good_msec": 1}],
	"coin_pusher": ["coin_pusher", {"coin_pusher_gutter_recovery_uses": 1}],
}

static func for_run(run: RunState, objective: Dictionary, offers: Dictionary = {}) -> Dictionary:
	var scores := {"cash": run.bankroll, "chips": run.grand_casino_chips}
	var routes: Array = offers.get("travel_choices", [])
	var fare := -1
	for route: Dictionary in routes:
		if bool(route.get("enabled", true)):
			var cost := maxi(0, int(route.get("cost", 0)))
			fare = cost if fare < 0 else mini(fare, cost)
	var card_open := bool(objective.get("players_card_eligible", false)) and not str(objective.get("players_card_next_tier", "")).is_empty()
	var heat_limit := int(objective.get("players_card_next_max_heat", 100)) if card_open else 100
	var needs := {"cash": run.bankroll, "heat": run.suspicion_level(), "drunk": run.drunk_level, "fare": maxi(fare, 0), "heat_limit": heat_limit}
	var games: Array = run.current_environment.get("game_ids", [])
	var local_edges := {}
	for game: String in games:
		var minimum := maxi(1, GameModule.stake_floor_for_game(run.current_environment, game))
		if game == "pull_tabs":
			minimum = 1 # The physical rack also checks the cheapest in-stock row.
		if game == "blackjack":
			if bool(run.current_environment.get("game_states", {}).get(game, {}).get("barred", false)):
				scores["game:" + game] = -1
				continue
			if run.item_effect_total("blackjack_table_minimum_to_previous_max", "cards") > 0:
				minimum = maxi(minimum, GameModule.stake_ceiling_for_game(run.current_environment, game, run.wager_capacity_for_game(game)))
		var funding := run.preview_grand_casino_wager_funding(game, minimum, run.current_environment)
		if not bool(funding.get("ok", false)):
			scores["game:" + game] = -1
			continue
		var edge := _gear_score(run, game)
		local_edges[game] = edge
		# Gold runs stayed at an affordable clean table until a review was due.
		var progress := 0
		if card_open and not bool(objective.get("players_card_ready_to_claim", false)) and not bool(objective.get("showdown_pending", false)) and not bool(objective.get("showdown_active", false)):
			if game == "blackjack" and maxi(needs.heat, int(objective.get("players_card_segment_max_heat", 0))) <= heat_limit:
				progress = 18 if int(objective.get("players_card_next_remaining_games", 0)) > 0 or int(objective.get("players_card_next_remaining_net_winnings", 0)) > 0 else 0
		var cost := int(funding.get("cash_used", minimum))
		var value := edge + progress
		if run.bankroll - cost < needs.fare:
			value -= 20
		if value > 0:
			scores["game:" + game] = value

	for event: Dictionary in offers.get("event_options", []):
		var best := 0
		for choice: Dictionary in event.get("choices", []):
			if not bool(choice.get("enabled", true)) or bool(choice.get("dismissal", false)) or bool(choice.get("effects_hidden", false)):
				continue
			# A private or probabilistic outcome has no certain payoff to score.
			if not choice.get("check", {}).is_empty() or not choice.get("loan_terms", {}).is_empty():
				continue
			var changes: Dictionary = choice.get("consequences", {})
			var value := _value_of_changes(needs, changes)
			var recruit := str(changes.get("crew_recruit_member", ""))
			if not recruit.is_empty() and run.crew_recruitment_public_state(recruit).get("meeting_state", "") != "accepted":
				value += 20
			best = maxi(best, value)
		if best >= MIN_SUGGESTION:
			scores["event:" + str(event.id)] = best
	for service: Dictionary in offers.get("service_options", []):
		if bool(service.get("enabled", false)) and not bool(service.get("hidden", false)):
			var value := _value_of_changes(needs, service.get("deltas", {}))
			if value >= MIN_SUGGESTION:
				scores["service:" + str(service.id)] = value
	for item: Dictionary in offers.get("item_offers", []):
		if not bool(item.get("enabled", true)) or not bool(item.get("affordable", true)) or run.carries_item(str(item.id)):
			continue
		var value := 15 if bool(item.get("pickup", false)) else 0
		for game: String in local_edges:
			if _item_helps_game(item, game):
				value += GEAR
				break
		var price := maxi(0, int(item.get("price", 0)))
		if item.get("currency", "cash") == "chips":
			value -= roundi(24.0 * price / maxi(1, run.grand_casino_chips))
		else:
			value += _cash_value(needs, -price)
		if value >= MIN_SUGGESTION:
			scores[str(item.get("object_id", "item:" + str(item.id)))] = value

	for debt: Dictionary in run.debt:
		var lender := str(debt.get("lender_id", ""))
		var balance := int(debt.get("balance", 0))
		if lender.is_empty() or balance <= 0 or debt.get("status", "active") not in ["active", "overdue"] or debt.get("debt_kind", "cash") == "favor":
			continue
		if balance <= run.bankroll and run.bankroll - balance >= needs.fare:
			var due := int(debt.get("turns_remaining", debt.get("deadline_turns", 99)))
			var urgency := 38 if debt.get("status") == "overdue" else clampi(8 - due, 0, 8) * 4
			scores["repay:" + lender] = 20 + urgency
	if bool(objective.get("players_card_can_claim", false)):
		scores["casino_fixture:cage_counter"] = CLAIM
		scores["travel:grand_casino_cage"] = CLAIM
	elif bool(objective.get("players_card_ready_to_claim", false)) and not bool(objective.get("showdown_pending", false)) and not bool(objective.get("showdown_active", false)):
		var debt := int(objective.get("grand_casino_atm_debt", 0))
		if debt > 0 and run.bankroll >= debt:
			scores["casino_fixture:cage_atm"] = CLAIM
			scores["travel:grand_casino_cage"] = CLAIM
	_score_routes(scores, run, routes, local_edges, needs)
	return scores


static func _cash_value(needs: Dictionary, change: int) -> int:
	if change == 0:
		return 0
	var after := maxi(0, int(needs.cash) + change)
	# The same gain buys more options near zero. Spending the fare also gives
	# up a known way out of the room.
	var value := roundi(62.0 * log((12.0 + after) / (12.0 + float(needs.cash))))
	if change < 0 and (after == 0 or (after < int(needs.fare) and int(needs.cash) >= int(needs.fare))):
		value -= 20
	return clampi(value, -65, 60)


static func _value_of_changes(needs: Dictionary, delta: Dictionary) -> int:
	if delta.is_empty() or delta.has("debt") or not delta.get("debt_changes", []).is_empty() or not delta.get("check", {}).is_empty():
		return 0
	var cash := int(delta.get("bankroll_delta", 0))
	if cash < -int(needs.cash):
		return 0
	var score := _cash_value(needs, cash)
	var heat_change := int(delta.get("suspicion_delta", 0))
	heat_change -= maxi(0, int(delta.get("heat_cooldown_actions", 0))) * maxi(0, int(delta.get("heat_cooldown_per_action", 0)))
	var heat_after := clampi(int(needs.heat) + heat_change, 0, 100)
	var pressure := clampf(float(needs.heat) / maxi(1, int(needs.heat_limit)), 0.0, 1.0)
	score += roundi((int(needs.heat) - heat_after) * lerpf(0.6, 5.0, pressure))
	if int(needs.heat) <= int(needs.heat_limit) and heat_after > int(needs.heat_limit):
		score -= 24
	var drunk_after := clampi(int(needs.drunk) + int(delta.get("drunk_delta", 0)) + int(delta.get("alcohol_intake", 0)), 0, 100)
	score += roundi((int(needs.drunk) - drunk_after) * 0.7)
	score += 12 * int(delta.get("baseline_luck_delta", 0))
	score += 12 * (delta.get("inventory_add", []).size() - delta.get("inventory_remove", []).size())
	if not delta.get("add_next_archetypes", []).is_empty() or not delta.get("travel_hooks_add", []).is_empty() or not str(delta.get("unlock_travel_route", "")).is_empty() or not delta.get("unlock_travel_routes", []).is_empty():
		score += 16
	return clampi(score, -80, 86)


static func _gear_score(run: RunState, game: String) -> int:
	if game == "pull_tabs" and (run.inventory.has("xray_glasses") or run.inventory.has("tab_detector")):
		return GEAR
	if not GAME_EFFECTS.has(game):
		return 0
	var rule: Array = GAME_EFFECTS[game]
	var matches := 0
	for key: String in rule[1]:
		if run.item_effect_total(key, rule[0]) * int(rule[1][key]) > 0:
			matches += 1
	return GEAR + mini(3, matches - 1) * 3 if matches > 0 else 0


static func _item_helps_game(item: Dictionary, game: String) -> bool:
	if game == "pull_tabs":
		return str(item.id) in ["xray_glasses", "tab_detector"]
	if not GAME_EFFECTS.has(game):
		return false
	var rule: Array = GAME_EFFECTS[game]
	var effect: Dictionary = item.get("effect", {})
	var family: Dictionary = effect.get("families", {}).get(rule[0], {})
	for key: String in rule[1]:
		if (int(effect.get(key, 0)) + int(family.get(key, 0))) * int(rule[1][key]) > 0:
			return true
	return false


static func _score_routes(scores: Dictionary, run: RunState, routes: Array, local_edges: Dictionary, needs: Dictionary) -> void:
	if routes.is_empty():
		return
	var delivery := run.delivery_snapshot() if run.delivery_has_active_run() else {}
	var targets := {}
	if delivery.get("mode", "") in ["package", "multi_stop"] and bool(delivery.get("carrying_contraband", false)):
		for target: Dictionary in delivery.get("targets", []):
			if target.get("status", "") == "pending":
				targets[str(target.node_id)] = true
	for route: Dictionary in routes:
		var cost := maxi(0, int(route.get("cost", 0)))
		if not bool(route.get("enabled", true)) or cost > run.bankroll:
			continue
		var id := str(route.get("id", ""))
		var path: Dictionary = route.get("route", {})
		if id.is_empty() or bool(path.get("local_casino_room", false)):
			continue
		var value := 0
		if targets.has(str(path.get("target_node_id", id))) and not (delivery.get("deadline_kind") == "clock" and int(route.get("travel_minutes", 0)) > int(delivery.get("deadline_remaining", 0))):
			value = HANDOFF
		if id == RunState.GRAND_CASINO_ARCHETYPE_ID and bool(run.narrative_flags.get("grand_casino_invite", false)) and not run.is_grand_casino_environment():
			value = maxi(value, INVITATION)
		var preview: Dictionary = route.get("preview", {})
		if preview.get("level") == "full" and run.bankroll > cost:
			for game: String in preview.get("game_ids", []):
				if not local_edges.has(game):
					value = maxi(value, _gear_score(run, game) - 5)
		value += _cash_value(needs, -cost) - maxi(0, int(route.get("suspicion_delta", 0)))
		if value >= MIN_SUGGESTION and value > int(scores.get("travel:leave", 0)):
			scores["travel:leave"] = value
			scores["map_destination"] = str(route.get("label", id))


static func action_priority(record: Dictionary, action: Dictionary, scores: Dictionary) -> int:
	var id := str(record.get("object_id", record.get("id", "")))
	var verb := str(action.get("id", ""))
	if verb == "delivery_handoff_direct" or (id == "crew::package_handoff" and verb == "make_handoff"):
		return HANDOFF
	if verb in ["redeem_pull_tab_winners", "redeem_scratch_winners"] and bool(action.get("payout_ready", false)):
		var balance := int(scores.get("chips" if action.get("payout_currency", "cash") == "chips" else "cash", 0))
		return CASH_IN + clampi(_cash_value({"cash": balance, "fare": 0}, int(action.get("payout_amount", 0))), 0, 45)
	if verb == "repay_lender_debt":
		return int(scores.get("repay:" + str(record.get("source_id", "")), 0))
	if id in ["event:grand_casino_invite", "event:the_house_calls"] and verb == "inspect_event_choices":
		return maxi(INVITATION, int(scores.get(id, 0)))
	if verb == "enter_game":
		var state: Dictionary = record.get("runtime_state", {})
		if not bool(state.get("can_play", true)):
			return -1
		# Already paid or earned plays remain useful even at zero bankroll.
		var free_spins := int(state.get("slot_free_spins", 0))
		if free_spins > 0 or bool(state.get("slot_bonus_active", false)):
			return 45 + mini(12, free_spins)
		if int(state.get("unresolved_ticket_count", 0)) > 0:
			return 36 + mini(8, int(state.unresolved_ticket_count))
		var value := int(scores.get("game:" + str(record.get("source_id", "")), 0))
		if value < 0 or not bool(state.get("can_buy_pull_tab", true)):
			return -1
		# Only the player's recorded count survives this boundary. A fresh shoe
		# (or one about to be cut) has no observed advantage.
		var cards := int(state.get("shoe_remaining", 0))
		if cards > int(state.get("cut_card_remaining", 0)):
			var count_per_deck := float(state.get("recorded_running_count", 0)) / maxf(1.0, cards / 52.0)
			if count_per_deck >= 2.0:
				value += mini(32, roundi(8.0 * count_per_deck))
		return value
	if id.begins_with("event:") and verb != "inspect_event_choices":
		return 0
	if id == "travel:leave" and verb != "open_map":
		return 0
	return int(scores.get(id, 0)) if not id.begins_with("game:") else 0
