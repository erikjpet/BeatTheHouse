extends RefCounted

const Opening := preload("res://scripts/core/run_solver/opening_policy.gd")
const GoldRoute := preload("res://scripts/core/run_solver/gold_route_policy.gd")
const Context := preload("res://scripts/core/run_solver/decision_context.gd")
const DOUBLE_UP_MAX_DEALER_RANK := 6
const DOUBLE_UP_MIN_PAYOUT := 3
const MAX_UNRESOLVED_DEALS := 3
const MAX_RECOVERY_DRAWS := 16
const MAX_RECOVERY_SLOT_SPINS := 12
const MAX_SLOT_STALLED_POLLS := 16
const MIN_PARTIAL_SLOT_LOSS_LIMIT := 8
const MAX_PARTIAL_SLOT_LOSS_LIMIT := 24
const LOSS_CUSHION := {
	"lucky_keychain": 2,
	"ledger_pencil": 1,
	"cashout_envelope": 1,
	"lucky_bar_napkin": 1,
	"payment_calendar": 1,
	"instant_coffee": 1,
	"pawn_receipt_sleeve": 1,
}

var active_tier := -1
var unavailable_tier := -1
var loss_cushion := 0
var tried_denominations: Dictionary = {}
var recovery_draws := 0
var double_checked_after_draw := -1
var declined_double_after_draw := -1
var last_deal_state := ""
var unresolved_deals := 0
var prefer_slots := false
var slot_unavailable := false
var slot_start_cash := -1
var slot_recovery_spins := 0
var slot_stalled_polls := 0


func record_gear(item: String, label: String) -> void:
	var id := label.to_lower().replace(" ", "_") if item.begins_with("cage_gift_item:") else item
	loss_cushion += int(LOSS_CUSHION.get(id, 0))


static func observe(view: Dictionary, surface: Dictionary) -> void:
	var game: Dictionary = view["game"]
	if game.get("game_id") == "slot":
		game["selected_stake"] = int(surface.get("selected_bet_total_credits", 0))
		var options := []
		for bet: Dictionary in surface.get("slot_bet_options", []):
			options.append({"total_credits": int(bet.get("total_credits", 0))})
		game["slot_bet_options"] = options
		game["slot_bonus_active"] = bool(surface.get("slot_active_bonus_active", false))
		return
	for field in ["phase", "variant_id", "paytable_tier_id", "bet_level", "coin_value", "hand_count"]:
		if surface.has(field):
			game[field] = surface[field]
	game["win_credits"] = int(surface.get("win_credits", 0))
	if game.get("phase") == "double_up" and not Opening.surface_action(view, ["video_poker_double_pick"]).is_empty():
		var double_view: Dictionary = surface.get("double_up_view", {})
		game["dealer_rank"] = int(double_view.get("dealer_rank", 0))
		game["double_at_risk"] = int(double_view.get("at_risk", 0))
	if game.get("phase") != "hold" or Opening.surface_action(view, ["video_poker_draw"]).is_empty():
		return
	var cards: Array = []
	for card: Dictionary in surface.get("hand", []):
		cards.append({"rank": card["rank"], "suit": card["suit"]})
	game["face_up_cards"] = cards
	game["held_indices"] = surface.get("holds", [])


func decide(view: Dictionary, route: GoldRoute, fallback: String) -> Dictionary:
	return Context.from_command(view, _decide_command(view, route, fallback))


func _decide_command(view: Dictionary, route: GoldRoute, fallback: String) -> String:
	if view.get("environment", {}).get("archetype_id") != "grand_casino" or unavailable_tier == route.tier_index:
		return ""
	var screen: Dictionary = view.get("screen", {})
	if bool(screen.get("travel_transition_active", false)) or bool(screen.get("world_map_overlay_visible", false)) \
			or bool(view.get("event_popup", {}).get("visible", false)) or bool(view.get("talk", {}).get("visible", false)):
		return ""
	var game: Dictionary = view.get("game", {})
	var progress: Dictionary = view.get("gold_progress", {})
	var deficit := -10 if loss_cushion > 0 else -20
	if active_tier != route.tier_index and int(progress.get("settled_hands", 0)) >= 7 \
			and int(progress.get("segment_net", 0)) <= deficit:
		active_tier = route.tier_index
		recovery_draws = 0
		double_checked_after_draw = -1
		declined_double_after_draw = -1
		unresolved_deals = 0
		prefer_slots = false
		slot_unavailable = false
		slot_start_cash = -1
		slot_recovery_spins = 0
		slot_stalled_polls = 0
		tried_denominations.clear()
	if active_tier != route.tier_index:
		return ""
	if game.get("game_id") == "slot":
		return _play_slot(view, game, progress) if fallback.is_empty() else fallback
	if game.get("game_id") == "video_poker":
		if not fallback.is_empty():
			return fallback
		var coin := int(game.get("coin_value", 0))
		var minimum := coin * int(game.get("hand_count", 0))
		if game.get("phase") in ["idle", "settled", "double_result"] and not slot_unavailable and loss_cushion > 0 \
				and minimum > loss_cushion and (coin == 1 or tried_denominations.has(str(coin))):
			prefer_slots = true
			return Opening.surface_action(view, ["surface_back", "leave_game"])
		var action := _play(view, game)
		var leaving := not action.is_empty() and action == Opening.surface_action(view, ["surface_back", "leave_game"])
		# Leaving can preserve the pending Double Up. Try the cabinet once more before switching games.
		var first_double_exit: bool = game.get("phase") == "double_up" and declined_double_after_draw != recovery_draws
		if leaving and not first_double_exit:
			if not slot_unavailable and loss_cushion > 0 and int(progress.get("net_remaining", 0)) > 0:
				prefer_slots = true
			else:
				unavailable_tier = route.tier_index
		return action
	if game.get("game_id") == "blackjack" and game.get("phase") == "betting" and fallback.is_empty() \
			and not bool(progress.get("awaiting_settlement", false)):
		return Opening.surface_action(view, ["surface_back", "leave_game"])
	var hud: Dictionary = view.get("status_hud", {})
	if screen.get("screen") != "ENVIRONMENT" or not route.ledger_checked \
			or int(hud.get("chips", 0)) < route.table_minimum or bool(progress.get("claim_ready", false)) \
			or (int(progress.get("net_remaining", 0)) == 0 and int(progress.get("hands_remaining", 0)) == 0) \
			or (route.tier_index == 2 and int(hud.get("heat_level", 0)) >= int(progress.get("heat_ceiling", 0)) - 4):
		return ""
	if prefer_slots and not slot_unavailable:
		var slot := route.room.room_object(view, "game:slot", ["Enter", "Play"], ["Slot: Enter", "Slot: Play"])
		if not slot.is_empty():
			return slot
		slot_unavailable = true
	var seat := route.room.room_object(view, "game:video_poker", ["Enter", "Play"], ["Video Poker: Enter", "Video Poker: Play"])
	if seat.is_empty():
		unavailable_tier = route.tier_index
	return seat


func _play_slot(view: Dictionary, game: Dictionary, progress: Dictionary) -> String:
	var collect := Opening.surface_action(view, ["slot_handpay_acknowledge"])
	if not collect.is_empty():
		return collect
	if bool(game.get("slot_bonus_active", false)):
		var launch := Opening.surface_action(view, ["slot_bonus_launch"])
		return launch if not launch.is_empty() else "wait 60"
	if bool(progress.get("claim_ready", false)) or (int(progress.get("net_remaining", 1)) == 0 \
			and int(progress.get("hands_remaining", 1)) == 0):
		return Opening.surface_action(view, ["surface_back", "leave_game"])
	if _slot_recovery_exhausted():
		# Leave a cabinet that stopped accepting input or used up its recovery spins.
		var back := Opening.surface_action(view, ["surface_back", "leave_game"])
		return back if not back.is_empty() else "wait 20"
	var options: Array = game.get("slot_bet_options", [])
	if options.is_empty():
		slot_stalled_polls += 1
		return "wait 20"
	var minimum := int(options[0].get("total_credits", 0))
	var cash := int(view.get("status_hud", {}).get("bankroll", 0))
	if slot_start_cash < 0:
		slot_start_cash = cash
	# A two-credit cabinet can still be a lower-risk recovery with one credit of loss protection.
	var loss_limit := clampi(floori(float(slot_start_cash) / 2.0), MIN_PARTIAL_SLOT_LOSS_LIMIT, MAX_PARTIAL_SLOT_LOSS_LIMIT)
	var affordable_partial := minimum == 2 and loss_cushion == 1 \
			and cash >= 2 * minimum and cash > slot_start_cash - loss_limit
	if minimum <= 0 or (minimum > loss_cushion and not affordable_partial):
		slot_unavailable = true
		return Opening.surface_action(view, ["surface_back", "leave_game"])
	var action_ids := ["slot_bet"] if int(game.get("selected_stake", 0)) != minimum else ["slot_retry_pending", "slot_spin"]
	var action := Opening.surface_action(view, action_ids)
	if action.is_empty():
		slot_stalled_polls += 1
		return "wait 20"
	slot_stalled_polls = 0
	return action


func _slot_recovery_exhausted() -> bool:
	return slot_recovery_spins >= MAX_RECOVERY_SLOT_SPINS or slot_stalled_polls >= MAX_SLOT_STALLED_POLLS


func _play(view: Dictionary, game: Dictionary) -> String:
	var phase := str(game.get("phase", ""))
	var chips := int(view.get("status_hud", {}).get("chips", 0))
	if phase == "double_up":
		var rank := int(game.get("dealer_rank", 0))
		var at_risk := int(game.get("double_at_risk", 0))
		if rank <= 0 or at_risk <= 0:
			return "wait 12"
		if rank <= DOUBLE_UP_MAX_DEALER_RANK and at_risk <= maxi(2, floori(float(chips) / 3.0)) and chips - at_risk >= 2:
			return Opening.surface_action(view, ["video_poker_double_pick"])
		return Opening.surface_action(view, ["surface_back", "leave_game"])
	if phase == "double_result":
		return Opening.surface_action(view, ["video_poker_retry_pending", "video_poker_deal", "surface_back", "leave_game"])
	if phase == "settled" and double_checked_after_draw != recovery_draws \
			and int(game.get("win_credits", 0)) >= DOUBLE_UP_MIN_PAYOUT:
		var double_action := Opening.surface_action(view, ["video_poker_double"])
		if not double_action.is_empty():
			return double_action
	if phase == "hold":
		var cards: Array = game.get("face_up_cards", [])
		if cards.size() != 5:
			return "wait 16"
		var game_rules := VideoPokerGame.new()
		var variant := game_rules._variant(game)
		var desired: Array = game_rules._suggested_holds(cards, variant)
		var held: Array = game.get("held_indices", [])
		for action: Dictionary in view.get("clickable", {}).get("game_surface_actions", []):
			var index := int(action.get("index", -1))
			if action.get("action") == "video_poker_hold" and bool(action.get("enabled", false)) \
					and held.has(index) != desired.has(index):
				return "click_action video_poker_hold %d" % index
		return Opening.surface_action(view, ["video_poker_draw"])
	var coin := maxi(1, int(game.get("coin_value", 1)))
	var denomination := str(coin)
	if coin > 1 and not tried_denominations.has(denomination):
		var denom := Opening.surface_action(view, ["video_poker_denom"])
		if not denom.is_empty():
			tried_denominations[denomination] = true
			return denom
	var unit := coin * maxi(1, int(game.get("hand_count", 1)))
	var wager := mini(loss_cushion, chips)
	if chips < unit or (loss_cushion > 0 and wager < unit) or recovery_draws >= MAX_RECOVERY_DRAWS \
			or (last_deal_state == _deal_state(view, game) and unresolved_deals >= MAX_UNRESOLVED_DEALS):
		return Opening.surface_action(view, ["surface_back", "leave_game"])
	var protected_level := clampi(floori(float(wager) / float(unit)) - 1, 0, 4)
	var bet_level := int(game.get("bet_level", 0))
	if bet_level > protected_level:
		return Opening.surface_action(view, ["video_poker_bet_down"])
	if bet_level < protected_level:
		return Opening.surface_action(view, ["video_poker_bet_one"])
	return Opening.surface_action(view, ["video_poker_retry_pending", "video_poker_deal"])


func record_input(command: String, view: Dictionary) -> void:
	if command.begins_with("click_action slot_spin "):
		slot_recovery_spins += 1
	elif _slot_recovery_exhausted() and view.get("game", {}).get("game_id") == "slot" \
			and command == Opening.surface_action(view, ["surface_back", "leave_game"]):
		unavailable_tier = active_tier
	elif command.begins_with("click_action video_poker_deal "):
		var state := _deal_state(view, view.get("game", {}))
		unresolved_deals = unresolved_deals + 1 if state == last_deal_state else 1
		last_deal_state = state
	elif command.begins_with("click_action video_poker_draw "):
		recovery_draws += 1
		unresolved_deals = 0
	elif command.begins_with("click_action video_poker_double "):
		double_checked_after_draw = recovery_draws
	elif view.get("game", {}).get("phase") == "double_up" \
			and command == Opening.surface_action(view, ["surface_back", "leave_game"]):
		declined_double_after_draw = recovery_draws


static func _deal_state(view: Dictionary, game: Dictionary) -> String:
	return "%s/%d/%d/%d" % [game.get("phase", ""), int(game.get("coin_value", 1)),
		int(game.get("bet_level", 0)), int(view.get("status_hud", {}).get("chips", 0))]
