extends RefCounted

const DecisionContext := preload("res://scripts/core/run_solver/decision_context.gd")

const RouteProfiles := preload("res://scripts/core/run_solver/route_profiles.gd")
const CHIP_RESERVE := 50
const RIVER_QUEEN_LOCK := "The River Queen is out on the river for "
const DECK_WALK_COST := 10
const DECK_WALK_ID := "service:riverboat_deck_walk"
const CASH_OFFER := "event:back_alley_offer"
const CASH_BUFFER := 45
const INVITATION_VENUES := ["delta_queen", "kitty_cat_lounge", "grand_casino"]
const PARKING_LOT_TIP := "event:parking_lot_tip"

var opening_profile := "standard"
var visits: Dictionary = {}
var last_node := ""
var map_rejections: Dictionary = {}
var map_overview_rejections := -1
var destinations_checked := false
var pending_map_marker := ""
var retried_map_marker := false
var funding_scanned: Dictionary = {}
var funded_by_lender: Dictionary = {}
var chips_prepared := false
var grand_blackjack_minimum := 5
var funding_target := 0
var funding_spins := 0
var accepted_grand_invitation := false
var followed_underground_tip := false
var river_queen_walks_remaining := 0
var room_scroll_direction := "down"
var room_scroll_reversed := false
var refocus_attempts: Dictionary = {}
var clearing_result := false
var result_normalized := false


func decide(view: Dictionary) -> Dictionary:
	return DecisionContext.from_command(view, _decide_command(view))


func _decide_command(view: Dictionary) -> String:
	var screen: Dictionary = view.get("screen", {})
	var environment: Dictionary = view.get("environment", {})
	var hud: Dictionary = view.get("status_hud", {})
	var archetype := str(environment.get("archetype_id", ""))
	var node := str(environment.get("world_node_id", ""))
	if not node.is_empty() and node != last_node:
		visits[node] = int(visits.get(node, 0)) + 1
		last_node = node
		map_rejections.clear()
		map_overview_rejections = -1
		destinations_checked = false
	if bool(hud.get("chips_rendered", false)) and int(hud.get("chips", 0)) >= CHIP_RESERVE:
		chips_prepared = true
	var cash := int(hud.get("bankroll", 0)) if bool(hud.get("bankroll_rendered", false)) else -1
	var modal_command := _modal(view, cash)
	if not modal_command.is_empty():
		return modal_command
	if bool(screen.get("travel_transition_active", false)) or bool(view.get("spatial", {}).get("loading", false)):
		return "wait 16"
	var screen_name := str(screen.get("screen", ""))
	if not bool(screen.get("world_map_overlay_visible", false)):
		pending_map_marker = ""
	if bool(screen.get("world_map_overlay_visible", false)):
		if clearing_result:
			var close := map_close(view)
			if not close.is_empty():
				clearing_result = false
				result_normalized = true
			return close
		return _map_command(view, cash, archetype)
	var walk := river_queen_walk(view)
	if not walk.is_empty():
		return walk
	if screen_name != "RESULT":
		result_normalized = false
	elif not result_normalized:
		var open_map := room_object(view, "travel:leave", ["Open Map"], ["Open Map", "Leave: Open Map"])
		if not open_map.is_empty():
			clearing_result = true
			return open_map
	if screen_name == "GAME":
		return _funding_game(view, cash)
	if screen_name not in ["ENVIRONMENT", "RESULT"]:
		return ""
	if archetype == "grand_casino_cage":
		if not chips_prepared or int(hud.get("chips", 0)) < grand_blackjack_minimum:
			if cash >= 0 and cash < 25:
				var marker := room_object(view, "casino_fixture:cage_atm", ["Borrow $50"], ["Casino ATM: Borrow $50"])
				if not marker.is_empty():
					return marker
			if view.get("spatial", {}).get("selected_object_id") == "casino_fixture:cage_atm":
				return "click_blank_room"
			return room_object(view, "casino_fixture:cage_counter", ["Talk", "Open", "Inspect"], ["Cashout Counter: Inspect"])
		return room_object(view, "travel:grand_casino", ["Enter Room", "Travel", "Enter"], ["Grand Casino Main Floor: Enter Room", "Main Floor: Enter Room"])
	if archetype == "grand_casino":
		var house_calls := room_object(view, "event:the_house_calls", ["Follow Rourke", "Open", "Answer"])
		if house_calls.is_empty():
			house_calls = button(view, ["The House Calls: Follow Rourke"])
		if not house_calls.is_empty():
			return house_calls
		if int(hud.get("heat_level", 0)) >= 85:
			var overflow := room_object(view, "event:the_house_calls", ["Follow Rourke"], ["The House Calls: Follow Rourke"])
			if not overflow.is_empty():
				return overflow
		if not chips_prepared or int(hud.get("chips", 0)) < grand_blackjack_minimum:
			return room_object(view, "travel:grand_casino_cage", ["Enter Room", "Travel", "Enter"], ["Grand Casino Cage: Enter Room", "Cage: Enter Room"])
		return room_object(view, "game:blackjack", ["Enter", "Play"], ["Blackjack: Play", "Blackjack: Enter"])
	if archetype == "grand_casino_high_limit":
		return room_object(view, "travel:grand_casino", ["Enter Room", "Travel", "Enter"], ["Grand Casino Main Floor: Enter Room", "Main Floor: Enter Room"])
	var invite := room_object(view, "event:grand_casino_invite", ["Take the invite", "Open", "Answer", "Respond", "Talk", "Inspect"])
	if invite.is_empty():
		invite = button(view, ["High Roller Invitation: Take the invite", "High Roller Invitation: Talk"])
	if not invite.is_empty():
		return invite
	if not accepted_grand_invitation and not followed_underground_tip and int(visits.get(node, 0)) >= 2:
		var tip := room_object(view, PARKING_LOT_TIP, ["Follow the tip", "Open", "Read", "Inspect"])
		if not tip.is_empty():
			return tip
	var cash_offer := recover_cash(view, maxi(CASH_BUFFER, funding_target))
	if not cash_offer.is_empty():
		return cash_offer
	if cash >= 0 and cash < funding_target and funding_spins < 6:
		var slots := room_object(view, "game:slot", ["Enter", "Play"])
		if not slots.is_empty():
			return slots
	return room_object(view, "travel:leave", ["Open Map"], ["Open Map", "Leave: Open Map"])


func _modal(view: Dictionary, cash: int) -> String:
	var popup: Dictionary = view.get("event_popup", {})
	var talk: Dictionary = view.get("talk", {})
	var choices: Array = []
	if bool(popup.get("visible", false)):
		choices = popup.get("choices", [])
	elif bool(talk.get("visible", false)):
		choices = view.get("clickable", {}).get("talk_choices", [])
	else:
		return ""
	var finance := funding_choice(view, cash, maxi(CASH_BUFFER, funding_target), funded_by_lender)
	if not finance.is_empty():
		return finance
	var ids := ["slip_out", "accept_invite", "follow_tip", "ignore", "leave_it", "walk_away", "decline", "continue"]
	if bool(talk.get("visible", false)):
		if cash < 25 or chips_prepared:
			ids = ["leave_counter", "back_main"] + ids
		else:
			ids = ["cage_buy_50", "cage_buy_25", "open_chips"] + ids
		if chips_prepared and cash >= 25 and int(view.get("status_hud", {}).get("chips", 0)) < grand_blackjack_minimum:
			ids = ["cage_buy_25", "open_chips"] + ids
	for id in ids:
		for choice in choices:
			if str(choice.get("id", "")) == id and bool(choice.get("enabled", false)):
				return "click_choice " + id
	var enabled_choices := choices.filter(func(choice: Dictionary) -> bool: return bool(choice.get("enabled", false)))
	if enabled_choices.size() == 1:
		var label := str(enabled_choices[0].get("label", "")).to_lower()
		if label in ["ok", "okay", "close", "got it", "continue", "enter the floor", "keep walking"]:
			return "click_choice " + str(enabled_choices[0].get("id", ""))
	return "wait 16"


static func funding_choice(view: Dictionary, cash: int, reserve: int, requested_loans: Dictionary = {}) -> String:
	if cash < 0:
		return ""
	var popup: Dictionary = view.get("event_popup", {})
	var talk: Dictionary = view.get("talk", {})
	var in_popup := bool(popup.get("visible", false))
	var event := str(popup.get("event_id", "")) if in_popup else str(talk.get("event_id", ""))
	var response := ""
	match event:
		"back_alley_offer": response = "take_cash" if cash < reserve else "walk"
		"motel_knock": response = "borrow" if cash < reserve else "refuse"
		"family_loan": response = "accept" if cash < reserve else "deny"
		"lender_conversation:borrow:motel_friend", "lender_conversation:borrow:brother_in_law":
			var lender := "lender:" + event.get_slice(":", 2)
			response = "accept" if cash < reserve and not requested_loans.has(lender) else "decline"
	if response.is_empty():
		return ""
	var choices: Array = popup.get("choices", []) if in_popup else view.get("clickable", {}).get("talk_choices", [])
	for choice: Dictionary in choices:
		if choice.get("id") == response and bool(choice.get("enabled", false)):
			return "click_choice " + response
	return ""


func recover_cash(view: Dictionary, reserve: int) -> String:
	var hud: Dictionary = view.get("status_hud", {})
	if not bool(hud.get("bankroll_rendered", false)) or int(hud.get("bankroll", 0)) >= reserve:
		return ""
	var cash_offer := room_object(view, CASH_OFFER, ["Take the cash"])
	if not cash_offer.is_empty():
		return cash_offer
	for id: String in ["lender:motel_friend", "lender:brother_in_law"]:
		if funded_by_lender.has(id) or _rendered_object(view, id).is_empty():
			continue
		var loan := room_object(view, id, ["Talk", "Borrow", "Ask for help", "Use Motel Friend", "Use Brother-in-Law"])
		if not loan.is_empty():
			return loan
	return ""


func open_destinations(view: Dictionary) -> String:
	if destinations_checked:
		return ""
	var menu := button(view, ["Destinations ("], true)
	if not menu.is_empty():
		destinations_checked = true
	return menu


func _map_command(view: Dictionary, cash: int, archetype: String) -> String:
	var screen: Dictionary = view.get("screen", {})
	var map: Dictionary = screen.get("world_map", {})
	var selected := str(map.get("selected_node_id", ""))
	var menu_open := bool(map.get("destination_menu_visible", false))
	if not menu_open and selected.is_empty() and (accepted_grand_invitation or visits.size() >= 3):
		var route_visible: bool = map.get("nodes", []).any(func(node: Dictionary) -> bool:
			var destination := str(node.get("archetype_id", ""))
			return not bool(node.get("current", false)) and not map_rejections.has(str(node.get("id", ""))) \
					and (destination == "grand_casino" if accepted_grand_invitation else destination in INVITATION_VENUES)
		)
		if not route_visible:
			if not accepted_grand_invitation and map_overview_rejections != map_rejections.size():
				var overview := button(view, ["Routes", "All stops"])
				if not overview.is_empty():
					map_overview_rejections = map_rejections.size()
					return overview
			var menu := open_destinations(view)
			if not menu.is_empty():
				return menu
	var best := choose_destination(map.get("nodes", []), cash, menu_open)
	if best.is_empty():
		if menu_open:
			return "key Escape"
		# Refit once when rejected routes change.
		if map_overview_rejections != map_rejections.size():
			var overview := button(view, ["Routes", "All stops"])
			if not overview.is_empty():
				map_overview_rejections = map_rejections.size()
				return overview
		return open_destinations(view)
	var target := str(best.get("id", ""))
	if menu_open or (target != selected and bool(best.get("listed", false))):
		pending_map_marker = target
		retried_map_marker = true
		return "choose_destination " + target
	if target != selected:
		# Overlapping markers require destination confirmation.
		if pending_map_marker == target and retried_map_marker:
			var menu := open_destinations(view)
			if not menu.is_empty():
				return menu
			map_rejections[target] = true
			pending_map_marker = ""
			return "wait 8"
		retried_map_marker = pending_map_marker == target
		pending_map_marker = target
		return "click_map " + target
	pending_map_marker = ""
	if not best.has("travel_enabled") or cash < 0:
		return "wait 16"
	var cost := int(best.get("cost", 0))
	var enabled := bool(best.get("travel_enabled", false))
	var reason := str(best.get("travel_disabled_reason", ""))
	if archetype == "delta_queen" and not enabled and not map_close(view).is_empty() \
			and plan_river_queen_walks(reason, cash, cost + CHIP_RESERVE):
		return map_close(view)
	if str(best.get("archetype_id", "")) == "grand_casino":
		var chip_reserve := CHIP_RESERVE if cost > 0 and RouteProfiles.requires_chip_reserve(opening_profile) else 1
		if cash < cost + chip_reserve and (enabled or reason.begins_with("Not enough bankroll")):
			funding_target = cost + chip_reserve
			if funding_spins < 6 and not funding_scanned.has(last_node):
				var funding_close := map_close(view)
				if not funding_close.is_empty():
					funding_scanned[last_node] = true
				return funding_close
			enabled = false
	if enabled and cost < cash:
		var travel := button(view, ["Travel"])
		return travel if not travel.is_empty() else "wait 16"
	map_rejections[target] = true
	return "wait 8"


static func choose_for_run(view: Dictionary, opening_memory: Dictionary) -> Dictionary:
	var environment: Dictionary = view.get("environment", {})
	var run: Dictionary = view.get("run", {})
	var current := str(environment.get("world_node_id", ""))
	var nodes: Array = view.get("travel", {}).get("nodes", [])
	var cash := int(run.get("cash", view.get("status_hud", {}).get("bankroll", 0)))
	return _rank_destinations(nodes, cash, false, opening_memory, current, true)


func choose_destination(nodes: Array, cash: int, menu_open: bool = false) -> Dictionary:
	return _rank_destinations(nodes, cash, menu_open, {"visits": visits, "last_node": last_node,
		"map_rejections": map_rejections, "opening_profile": opening_profile, "followed_underground_tip": followed_underground_tip})


static func _rank_destinations(nodes: Array, cash: int, menu_open: bool, memory: Dictionary, current := "", filter_locked := false) -> Dictionary:
	var seen: Variant = memory.get("visits", {})
	var rejected: Variant = memory.get("map_rejections", {})
	var prior: Variant = memory.get("last_node", "")
	var profile: Variant = memory.get("opening_profile", "standard")
	var underground: Variant = memory.get("followed_underground_tip", false)
	var visit_counts: Dictionary = seen if seen is Dictionary else {}
	var rejected_nodes: Dictionary = rejected if rejected is Dictionary else {}
	var prior_id: String = prior if prior is String else ""
	var profile_id: String = profile if profile is String else "standard"
	var best: Dictionary = {}
	var best_score := -100000
	for node: Dictionary in nodes:
		var id := str(node.get("id", ""))
		var destination := str(node.get("archetype_id", ""))
		if menu_open and not bool(node.get("listed", false)):
			continue
		if bool(node.get("current", false)) or id == prior_id or rejected_nodes.has(id) \
				or (filter_locked and (node.get("id") == current or bool(node.get("locked", false)))):
			continue
		var score := -200 * int(visit_counts.get(id, 0))
		if str(node.get("kind", "")) == "casino":
			score += 40
		if profile_id == "standard":
			if destination in ["kitty_cat_lounge", "delta_queen"]:
				score += 50
			if destination == "kitty_cat_lounge":
				score += 10
		else:
			score += RouteProfiles.destination_bonus(profile_id, node)
		if destination == "grand_casino":
			score += 1000
		if destination == "small_underground_casino" and underground is bool and underground:
			score += 90
		if bool(node.get("listed", false)) and cash >= 0 and cash < CASH_BUFFER and str(node.get("listed_label", "")).contains("Walk"):
			score += 100
		if score > best_score:
			best = node
			best_score = score
	return best


func _funding_game(view: Dictionary, cash: int) -> String:
	if str(view.get("game", {}).get("game_id", "")) != "slot" or funding_target <= 0:
		return ""
	if cash >= funding_target or funding_spins >= 6 or cash <= 5:
		return surface_action(view, ["surface_back", "leave_game"])
	for action in view.get("clickable", {}).get("game_surface_actions", []):
		var id := str(action.get("action", ""))
		if bool(action.get("enabled", false)) and (id == "slot_handpay_acknowledge" or id.begins_with("slot_bonus_")):
			return "click_action %s %d" % [id, int(action.get("index", 0))]
	var spin := surface_action(view, ["slot_spin"])
	return spin if not spin.is_empty() else "wait 20"


func plan_river_queen_walks(reason: String, cash: int, reserve: int) -> bool:
	if not reason.begins_with(RIVER_QUEEN_LOCK):
		return false
	var count := reason.trim_prefix(RIVER_QUEEN_LOCK).get_slice(" ", 0)
	if not count.is_valid_int() or int(count) <= 0 or int(count) > (cash - reserve) / float(DECK_WALK_COST):
		return false
	river_queen_walks_remaining = int(count)
	return true


func river_queen_walk(view: Dictionary) -> String:
	if river_queen_walks_remaining <= 0 or view.get("environment", {}).get("archetype_id") != "delta_queen" \
			or bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		return ""
	return room_object(view, DECK_WALK_ID, ["Use"], ["Walk the Deck: Use"])


func record_input(command: String, view: Dictionary) -> void:
	var game: Dictionary = view.get("game", {})
	if view.get("environment", {}).get("archetype_id") == "grand_casino" and game.get("game_id") == "blackjack" \
			and not bool(game.get("boss_duel_active", false)) and int(game.get("stake_min", 0)) > 0:
		grand_blackjack_minimum = int(game["stake_min"])
	if command == "click_choice accept":
		var event := str(view.get("talk", {}).get("event_id", ""))
		if event.begins_with("lender_conversation:borrow:"):
			funded_by_lender["lender:" + event.get_slice(":", 2)] = true
	if command == "click_choice accept_invite":
		accepted_grand_invitation = true
	elif command.begins_with("click_action room ") and view.get("spatial", {}).get("selected_object_id") == "event:grand_casino_invite":
		var response := Marshalls.base64_to_raw(command.get_slice(" ", 5)).get_string_from_utf8()
		if response == "event_response:grand_casino_invite:accept_invite":
			accepted_grand_invitation = true
	if command == "click_choice follow_tip":
		followed_underground_tip = true
	elif command.begins_with("click_action room ") and view.get("spatial", {}).get("selected_object_id") == PARKING_LOT_TIP:
		var response := Marshalls.base64_to_raw(command.get_slice(" ", 5)).get_string_from_utf8()
		followed_underground_tip = response in ["event_response:parking_lot_tip:follow_tip", "Follow the tip"]
	if command.begins_with("click_action slot_spin"):
		funding_spins += 1
	if river_queen_walks_remaining <= 0:
		return
	var walk := command in [button(view, ["Walk the Deck: Use"]), "click_object " + DECK_WALK_ID + " double"]
	if command.begins_with("click_action room "):
		walk = view.get("spatial", {}).get("selected_object_id") == DECK_WALK_ID
	if walk:
		river_queen_walks_remaining -= 1
		if river_queen_walks_remaining == 0:
			map_rejections.clear()
			map_overview_rejections = -1
			destinations_checked = false


func room_object(view: Dictionary, id: String, labels: Array, overflow_labels: Array = []) -> String:
	var refocus_key := str(view.get("environment", {}).get("id", "")) + "/" + id
	var actions: Array = view.get("clickable", {}).get("room_actions", [])
	var matching: Array[Dictionary] = []
	for row in actions:
		if not bool(row.get("enabled", false)) or not bool(row.get("rendered", false)):
			continue
		if str(row.get("selected_object_id", "")) != id:
			continue
		matching.append(row)
		if str(row.get("label", "")) in labels:
			refocus_attempts.erase(refocus_key)
			return _room_action(row, id)
	if matching.size() == 1:
		refocus_attempts.erase(refocus_key)
		return _room_action(matching[0], id)
	var overflow := button(view, overflow_labels)
	if not overflow.is_empty():
		room_scroll_reversed = false
		room_scroll_direction = "down"
		return overflow
	if not _rendered_object(view, id).is_empty():
		var selected := str(view.get("spatial", {}).get("selected_object_id", ""))
		return "click_object " + id + (" double" if selected == id and matching.is_empty() else "")
	if id == "home_sleep:bed":
		var bedroom := button(view, ["Bedroom"])
		if not bedroom.is_empty():
			return bedroom
	if id == "travel:leave":
		var room_pan: Dictionary = view.get("clickable", {}).get("room_pan", {})
		if room_pan.has("value"):
			var tried_pan: Dictionary = refocus_attempts.get(refocus_key, {})
			var position := float(room_pan["value"])
			for edge in ["right", "left", "center"]:
				if edge in tried_pan or (edge == "right" and position > 0.9) or (edge == "left" and position < 0.1):
					continue
				tried_pan[edge] = true
				refocus_attempts[refocus_key] = tried_pan
				return "pan_room " + edge
	if overflow_labels.is_empty():
		return ""
	for surface in view.get("clickable", {}).get("scroll_surfaces", []):
		if str(surface.get("id", "")) != "room_actions":
			continue
		if bool(surface.get("can_scroll_" + room_scroll_direction, false)):
			return "scroll_surface room_actions " + room_scroll_direction
		if not room_scroll_reversed and bool(surface.get("can_scroll_up", false)):
			room_scroll_reversed = true
			room_scroll_direction = "up"
			return "scroll_surface room_actions up"
		return ""
	var more := button(view, ["More room actions"], true)
	if not more.is_empty():
		return more
	var tried: Dictionary = refocus_attempts.get(refocus_key, {})
	if tried.is_empty():
		refocus_attempts[refocus_key] = {"waited": true}
		return "wait 30"
	var selected := str(view.get("spatial", {}).get("selected_object_id", ""))
	if not tried.has("") and not selected.is_empty():
		tried[""] = true
		refocus_attempts[refocus_key] = tried
		return "click_blank_room"
	var keyboard_steps := int(tried.get("keyboard_steps", 0))
	if keyboard_steps > 0 and keyboard_steps < 30:
		tried["keyboard_steps"] = keyboard_steps + 1
		return "key Right"
	for row in view.get("clickable", {}).get("canvas_objects", []):
		var other := str(row.get("semantic_id", ""))
		if other != selected and not tried.has(other) and bool(row.get("enabled", false)):
			tried[other] = true
			if keyboard_steps == 0:
				tried["keyboard_steps"] = 1
			refocus_attempts[refocus_key] = tried
			return "click_object " + other
	return ""


static func _room_action(row: Dictionary, id: String) -> String:
	for key in ["id", "action", "action_id", "emit_object_id", "label"]:
		var identity := str(row.get(key, ""))
		if not identity.is_empty():
			return "click_action room %d %s %s %s" % [
				int(row.get("index", 0)), Marshalls.utf8_to_base64(id), key, Marshalls.utf8_to_base64(identity),
			]
	return ""


static func _rendered_object(view: Dictionary, id: String) -> Dictionary:
	for row in view.get("clickable", {}).get("canvas_objects", []):
		if str(row.get("semantic_id", "")) == id and bool(row.get("enabled", false)) and bool(row.get("rendered", false)):
			return row
	return {}


static func map_close(view: Dictionary) -> String:
	return button(view, ["×  Close", "Close"])


static func button(view: Dictionary, labels: Array, contains_text: bool = false) -> String:
	for label in labels:
		for row in view.get("clickable", {}).get("buttons", []):
			if not bool(row.get("enabled", false)) or not bool(row.get("fully_visible", false)):
				continue
			var visible_text := str(row.get("text", ""))
			var id := str(row.get("id", ""))
			if id == label or visible_text == label or row.get("accessibility_name") == label \
					or (contains_text and visible_text.contains(label)):
				return "click_button " + id
	return ""


static func surface_action(view: Dictionary, ids: Array) -> String:
	for id in ids:
		for row in view.get("clickable", {}).get("game_surface_actions", []):
			if str(row.get("action", "")) == id and bool(row.get("enabled", false)):
				return "click_action %s %d" % [id, int(row.get("index", 0))]
	return ""
