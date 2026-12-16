extends SceneTree

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const BlackjackPolicy := preload("res://scripts/core/run_solver/blackjack_policy.gd")
const GoldRoute := preload("res://scripts/core/run_solver/gold_route_policy.gd")
const PokerRecovery := preload("res://scripts/core/run_solver/gold_video_poker_recovery.gd")
const RouteProgression := preload("res://scripts/core/run_solver/route_progression.gd")
const OpeningPolicy := preload("res://scripts/core/run_solver/opening_policy.gd")


func _initialize() -> void:
	for label in ["×  Close", "Close"]:
		var view := {"clickable": {"buttons": [
			{"id": "preview", "text": "Close Preview", "enabled": true, "fully_visible": true},
			{"id": "map_close", "text": label, "enabled": true, "fully_visible": true},
		]}}
		if OpeningPolicy.map_close(view) != "click_button map_close":
			push_error("The solver must recognize the rendered city map close control.")
			quit(1)
			return
	var drawdown := {"segment_net": -42, "net_remaining": 72, "hands_remaining": 0}
	if BlackjackPolicy._wager_target(5, 40, 160, drawdown, "reserve_recovery") != 10:
		push_error("Gold recovery should size to the tier goal without chasing the drawdown.")
		quit(1)
		return
	drawdown["marker_balance"] = 50
	if BlackjackPolicy._wager_target(5, 40, 90, drawdown, "reserve_recovery") != 5:
		push_error("Borrowed chips should not increase the Gold recovery stake.")
		quit(1)
		return
	drawdown = {"segment_net": -65, "net_remaining": 80, "hands_remaining": 0, "settled_hands": 16}
	if BlackjackPolicy._wager_target(5, 40, 150, drawdown, "reserve_recovery") != 15:
		push_error("A prolonged Gold drawdown should use a bounded share of available cash to recover.")
		quit(1)
		return
	if not _check_gold_switches_at_drawdown():
		push_error("The default Gold route must keep the reserve policy through a drawdown on every tier.")
		quit(1)
		return
	if not _check_ledger_progress():
		push_error("Read Linda's visible tier progress and marker without a regular expression.")
		quit(1)
		return
	if not _check_poker_recovery_wager():
		push_error("Video Poker recovery should size wagers to available chips and carried loss protection.")
		quit(1)
		return
	if not _check_poker_double_up():
		push_error("Double Up recovery should protect chips when the revealed dealer card is high.")
		quit(1)
		return
	if not _check_persisted_double_offer():
		push_error("Gold recovery should switch games if a declined Double Up remains pending after reentry.")
		quit(1)
		return
	if not _check_protected_slot_recovery():
		push_error("Gold recovery should use a protected slot stake and leave when the card is ready.")
		quit(1)
		return
	if not _check_dealer_settlement_recovery():
		push_error("Gold should continue from a dealer hand when Settle gets no response.")
		quit(1)
		return
	if not _check_opening_map_search():
		push_error("Opening scouts should check the full map and destination list when invitation routes are absent.")
		quit(1)
		return
	if not _check_main_floor_chip_refill():
		push_error("The opening must refill chips when they fall below the Main Floor's posted minimum.")
		quit(1)
		return
	if not _check_clean_payout():
		push_error("Take available clean earnings only when the Players Card heat ceiling allows it.")
		quit(1)
		return
	if not _check_panorama_exit():
		push_error("The opening must look across a panoramic room for its exit.")
		quit(1)
		return
	if not _check_river_queen_lock():
		push_error("The solver must finish the quoted River Queen action lock and reconsider travel.")
		quit(1)
		return
	if not _check_reachable_destinations():
		push_error("The runner must choose reachable map destinations and use offers only when it needs cash.")
		quit(1)
		return
	quit(0)


func _check_poker_recovery_wager() -> bool:
	var poker := PokerRecovery.new()
	poker.record_gear("lucky_keychain", "")
	var view := {
		"status_hud": {"chips": 2},
		"clickable": {"game_surface_actions": [
			{"action": "video_poker_bet_one", "index": 0, "enabled": true},
			{"action": "video_poker_deal", "index": 0, "enabled": true},
		]},
	}
	var game := {"coin_value": 1, "bet_level": 0, "hand_count": 1}
	if poker._play(view, game) != "click_action video_poker_bet_one 0":
		return false
	view["status_hud"]["chips"] = 1
	if poker._play(view, game) != "click_action video_poker_deal 0":
		return false
	view["status_hud"]["chips"] = 10
	view["clickable"]["game_surface_actions"].append({"action": "surface_back", "index": -1, "enabled": true})
	game["hand_count"] = 3
	if poker._play(view, game) != "click_action surface_back -1":
		return false
	game["hand_count"] = 1
	game["bet_level"] = 1
	view["game"] = game
	for attempt in PokerRecovery.MAX_UNRESOLVED_DEALS:
		poker.record_input("click_action video_poker_deal 0", view)
	return poker._play(view, game) == "click_action surface_back -1"


func _check_poker_double_up() -> bool:
	var poker := PokerRecovery.new()
	var view := {
		"status_hud": {"chips": 20},
		"clickable": {"game_surface_actions": [
			{"action": "video_poker_double_pick", "index": 0, "enabled": true},
			{"action": "surface_back", "index": -1, "enabled": true},
		]},
	}
	var game := {"phase": "double_up", "dealer_rank": 3, "double_at_risk": 4}
	if poker._play(view, game) != "click_action video_poker_double_pick 0":
		return false
	game["dealer_rank"] = 10
	if poker._play(view, game) != "click_action surface_back -1":
		return false
	game["phase"] = "double_result"
	view["clickable"]["game_surface_actions"] = [{"action": "surface_back", "index": -1, "enabled": true}]
	return poker._play(view, game) == "click_action surface_back -1"


func _check_persisted_double_offer() -> bool:
	var recovery := PokerRecovery.new()
	recovery.active_tier = 0
	recovery.record_gear("lucky_keychain", "")
	var route := GoldRoute.new()
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"game": {"game_id": "video_poker", "phase": "double_up", "dealer_rank": 12, "double_at_risk": 4},
		"gold_progress": {"net_remaining": 10},
		"status_hud": {"chips": 25},
		"clickable": {"game_surface_actions": [{"action": "surface_back", "index": -1, "enabled": true}]},
	}
	var leave := "click_action surface_back -1"
	if recovery._decide_command(view, route, "") != leave or recovery.prefer_slots:
		return false
	recovery.record_input(leave, view)
	return recovery._decide_command(view, route, "") == leave and recovery.prefer_slots


func _check_protected_slot_recovery() -> bool:
	var recovery := PokerRecovery.new()
	recovery.record_gear("lucky_keychain", "")
	var view := {"clickable": {"game_surface_actions": [
		{"action": "slot_bet", "index": 0, "enabled": true},
		{"action": "slot_spin", "index": 0, "enabled": true},
		{"action": "surface_back", "index": -1, "enabled": true},
	]}}
	var game := {"selected_stake": 5, "slot_bet_options": [{"total_credits": 2}, {"total_credits": 5}]}
	if recovery._play_slot(view, game, {}) != "click_action slot_bet 0":
		return false
	game["selected_stake"] = 2
	if recovery._play_slot(view, game, {}) != "click_action slot_spin 0":
		return false
	if recovery._play_slot(view, game, {"claim_ready": true}) != "click_action surface_back -1":
		return false
	var stalled := PokerRecovery.new()
	stalled.active_tier = 0
	stalled.record_gear("lucky_keychain", "")
	for spin in PokerRecovery.MAX_RECOVERY_SLOT_SPINS:
		if stalled._play_slot(view, game, {}) != "click_action slot_spin 0":
			return false
		stalled.record_input("click_action slot_spin 0", view)
	view["game"] = {"game_id": "slot"}
	var back := stalled._play_slot(view, game, {})
	stalled.record_input(back, view)
	if back != "click_action surface_back -1" or stalled.unavailable_tier != 0:
		return false
	var blocked := PokerRecovery.new()
	blocked.record_gear("lucky_keychain", "")
	var blocked_view := {"clickable": {"game_surface_actions": [{"action": "surface_back", "index": -1, "enabled": true}]}}
	for poll in PokerRecovery.MAX_SLOT_STALLED_POLLS:
		if blocked._play_slot(blocked_view, game, {}) != "wait 20":
			return false
	if blocked._play_slot(blocked_view, game, {}) != "click_action surface_back -1":
		return false
	var partial := PokerRecovery.new()
	partial.record_gear("payment_calendar", "")
	view["status_hud"] = {"bankroll": 12}
	if partial._play_slot(view, game, {}) != "click_action slot_spin 0":
		return false
	view["status_hud"]["bankroll"] = 4
	if partial._play_slot(view, game, {}) != "click_action surface_back -1":
		return false
	game["slot_bet_options"] = [{"total_credits": 3}]
	return recovery._play_slot(view, game, {}) == "click_action surface_back -1" and recovery.slot_unavailable


func _check_dealer_settlement_recovery() -> bool:
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"screen": {"screen": "GAME"},
		"game": {"game_id": "blackjack", "phase": "decision", "blackjack_presentation": "dealer_procedure",
			"settle_available": true, "settlement_inputs": 0},
		"clickable": {"game_surface_actions": [
			{"action": "blackjack_settle", "index": 0, "enabled": true},
			{"action": "blackjack_stand", "index": 0, "enabled": true},
			{"action": "surface_back", "index": -1, "enabled": true},
		]},
	}
	if Decision.command_of(BlackjackPolicy.decide(view, "risk_aware")) != "click_action blackjack_settle 0":
		return false
	view["game"]["settlement_wait"] = true
	if Decision.command_of(BlackjackPolicy.decide(view, "risk_aware")) != "wait 48":
		return false
	view["game"]["settlement_wait"] = false
	view["game"]["settlement_inputs"] = 2
	if Decision.command_of(BlackjackPolicy.decide(view, "risk_aware")) != "click_action blackjack_stand 0":
		return false
	view["game"]["settlement_inputs"] = 4
	view["game"]["phase"] = "settling"
	return Decision.command_of(BlackjackPolicy.decide(view, "risk_aware")) == "click_action surface_back -1"


func _check_opening_map_search() -> bool:
	var opening := OpeningPolicy.new()
	opening.visits = {"back_alley": 1, "motel": 1, "gas_station_casino": 1}
	var view := {
		"screen": {"world_map": {"nodes": [{"id": "motel", "archetype_id": "motel"}]}},
		"clickable": {"buttons": [
			{"id": "all_stops", "text": "All stops", "enabled": true, "fully_visible": true},
			{"id": "destinations", "text": "Destinations (2)", "enabled": true, "fully_visible": true},
		]},
	}
	if opening._map_command(view, 70, "gas_station_casino") != "click_button all_stops":
		return false
	return opening._map_command(view, 70, "gas_station_casino") == "click_button destinations"


func _check_main_floor_chip_refill() -> bool:
	var opening := OpeningPolicy.new()
	opening.chips_prepared = true
	opening.record_input("click_action surface_back -1", {
		"environment": {"archetype_id": "grand_casino"},
		"game": {"game_id": "blackjack", "stake_min": 6},
	})
	var view := {
		"screen": {"screen": "ENVIRONMENT"},
		"environment": {"archetype_id": "grand_casino"},
		"status_hud": {"bankroll_rendered": true, "bankroll": 27, "chips_rendered": true, "chips": 5},
		"clickable": {"canvas_objects": [
			{"semantic_id": "travel:grand_casino_cage", "enabled": true, "rendered": true},
		]},
	}
	return Decision.command_of(opening.decide(view)) == "click_object travel:grand_casino_cage"


func _check_gold_switches_at_drawdown() -> bool:
	for tier in ["bronze", "silver", "gold"]:
		var progression := RouteProgression.new()
		progression.configure("gold_card", "target_stakes")
		var progress := {"tier": tier, "segment_net": -4, "consecutive_losses": 1,
			"net_remaining": 34, "hands_remaining": 0}
		var view := {"game": {"game_id": "blackjack", "phase": "betting"}, "gold_progress": progress}
		progression.decide_gold(view, "")
		if progression.gold_recovery_active:
			return false
		progress["consecutive_losses"] = 2
		progression.decide_gold(view, "")
		if not progression.gold_recovery_active:
			return false
		progress["consecutive_losses"] = 0
		progression.decide_gold(view, "")
		if not progression.gold_recovery_active:
			return false
		progress["segment_net"] = 0
		progression.decide_gold(view, "")
		if progression.gold_recovery_active:
			return false
	return true


func _check_ledger_progress() -> bool:
	var route := GoldRoute.new()
	route._read_progress("Cash $60. Casino marker $15. Bronze: 1/2 games, $-10/$5 segment net, Heat 18/30.", 80)
	if route.marker_balance != 15 or route.settled_hands != 1 or route.required_hands != 2 \
			or route.segment_baseline != 90 or route.required_net != 5 or route.peak_heat != 18 or route.heat_ceiling != 30:
		return false
	route._read_progress("Bronze ready. Settle the $25 Grand Casino ATM marker before Linda can issue Bronze.", 80)
	return route.claim_ready and route.marker_balance == 25


func _check_clean_payout() -> bool:
	var route := GoldRoute.new()
	var popup := {"visible": true, "render_valid": true, "event_id": "whale_sighting",
		"choices": [{"id": "tail", "enabled": true}, {"id": "fade", "enabled": true}]}
	var hud := {"heat_rendered": true, "heat_level": 16}
	var view := {"event_popup": popup, "status_hud": hud}
	if route._modal(view, 100, 25, false, false, false) != "click_choice tail":
		return false
	hud["heat_level"] = 17
	if not route._modal(view, 100, 25, false, false, false).is_empty():
		return false
	popup["event_id"] = "counter_payoff"
	popup["choices"] = [{"id": "take_signal", "enabled": true}]
	return route._modal(view, 100, 25, false, false, false) == "click_choice take_signal"


func _check_panorama_exit() -> bool:
	var opening := OpeningPolicy.new()
	var view := {"clickable": {"room_pan": {"value": 0.0}, "canvas_objects": []}}
	if opening.room_object(view, "travel:leave", ["Open Map"], ["Open Map"]) != "pan_room right":
		return false
	view["clickable"]["canvas_objects"] = [{"semantic_id": "travel:leave", "enabled": true, "rendered": true}]
	return opening.room_object(view, "travel:leave", ["Open Map"], ["Open Map"]) == "click_object travel:leave"


func _check_river_queen_lock() -> bool:
	var opening := OpeningPolicy.new()
	var quote := "The River Queen is out on the river for 2 more actions."
	if opening.plan_river_queen_walks(quote, 69, 50) or not opening.plan_river_queen_walks(quote, 70, 50):
		return false
	opening.map_rejections["grand_casino"] = true
	var view := {"environment": {"archetype_id": "delta_queen"},
		"screen": {"screen": "RESULT"}, "clickable": {"buttons": [
			{"id": "deck_walk", "text": "Walk the Deck: Use", "enabled": true, "fully_visible": true},
		]}}
	var first := opening.river_queen_walk(view)
	opening.record_input(first, view)
	var second := opening.river_queen_walk(view)
	opening.record_input(second, view)
	return first == "click_button deck_walk" and second == first \
		and opening.river_queen_walk(view).is_empty() and opening.map_rejections.is_empty()


func _check_reachable_destinations() -> bool:
	var opening := OpeningPolicy.new()
	var map := {"destination_menu_visible": true, "nodes": [
		{"id": "grand_casino", "archetype_id": "grand_casino"},
		{"id": "bar", "archetype_id": "bar", "listed": true},
	]}
	if opening._map_command({"screen": {"world_map": map}}, 42, "back_alley") != "choose_destination bar":
		return false
	var view := {"event_popup": {"visible": true, "event_id": "motel_knock", "choices": [
		{"id": "borrow", "enabled": true},
		{"id": "refuse", "enabled": true},
	]}}
	return OpeningPolicy.funding_choice(view, 20, 45) == "click_choice borrow" \
		and OpeningPolicy.funding_choice(view, 45, 45) == "click_choice refuse"
