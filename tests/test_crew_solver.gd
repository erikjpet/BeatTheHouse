extends "res://tests/ending_solvers/crew_heist_solver/crew_heist_solver.gd"

var brain := CrewBrain.Working.new()


func _boot() -> void:
	if _decide({"screen": {"screen": "RESULT"}, "clickable": {"buttons": [
			{"id": "receipt", "text": "Continue to Roadside Bar", "enabled": true, "fully_visible": true},
	]}}) != "key Enter":
		push_error("The shared runner must confirm an arrival receipt over the destination room.")
		quit(1)
		return
	var inside := {
		"spatial": {"selected_object_id": "event:side_door"},
		"clickable": {"canvas_objects": [
			{"semantic_id": "event:side_door", "enabled": true, "rendered": true},
			{"semantic_id": "environment_layer:back_room", "enabled": true, "rendered": true},
		]},
	}
	if brain._plan_command(inside, "small_underground_casino") != "click_object environment_layer:back_room":
		push_error("The solver should take the open Crew door after using the password.")
		quit(1)
		return
	started_seeded_run = true
	if _decide({"screen": {"screen": "RESULT"}, "talk": {
			"visible": true, "render_valid": true, "body_complete": true, "event_id": "dave_bus_warning",
	}, "clickable": {"talk_choices": [{"id": "acknowledge", "enabled": true}]}}) != "click_choice acknowledge":
		push_error("The shared runner must acknowledge a completed travel warning.")
		quit(1)
		return
	started_seeded_run = false
	brain.stage = Stage.CAMERA_WINDOW
	var bar := {"id": "bar", "delivery_target": true, "travel_enabled": false,
		"travel_disabled_reason": "Not on the route list from here right now."}
	var map := {"selected_node_id": "bar", "nodes": [bar, {"id": "small_underground_casino"},
		{"id": "back_alley"}, {"id": "grand_casino", "current": true}]}
	var view := {
		"environment": {"world_node_id": "grand_casino"},
		"screen": {"world_map_overlay_visible": true, "world_map": map},
		"clickable": {"buttons": [{"text": "Close", "id": "map_close", "enabled": true, "fully_visible": true}]},
	}
	if brain._travel(view, "", true) != "click_button map_close":
		push_error("A blocked Camera Window destination should close its fare preview.")
		quit(1)
		return
	map["selected_node_id"] = ""
	if brain._travel(view, "", true) != "click_map back_alley":
		push_error("The Bar Camera Window should approach from the Alley when direct travel is blocked.")
		quit(1)
		return
	if not _check_observed_camera_route():
		push_error("A Camera Window detour should use a reachable stop with a known onward route.")
		quit(1)
		return
	var reserve_failure := _check_camera_reserve()
	if not reserve_failure.is_empty():
		push_error(reserve_failure)
		quit(1)
		return
	if brain._modal_command({"event_popup": {"event_id": "heat_at_exit", "visible": true,
			"choices": [{"id": "rush", "enabled": true}, {"id": "slip_out", "enabled": true}]}}) != "click_choice slip_out":
		push_error("The Crew solver must choose the cooling exit when both travel responses are available.")
		quit(1)
		return
	brain.stage = Stage.LIVE
	if brain._modal_command({"event_popup": {"event_id": "lay_low_booth", "visible": true,
			"choices": [{"id": "sit_out", "enabled": true}, {"id": "keep_moving", "enabled": true}]}}) != "click_choice keep_moving":
		push_error("The Lay-Low Booth must release the live table without resetting the hand.")
		quit(1)
		return
	brain.stage = Stage.CAMERA_WINDOW
	brain.camera_target = "delta_queen"
	if brain._camera_window({}, "delta_queen") != "wait 24" or brain.stage != Stage.CAMERA_WINDOW:
		push_error("Wait for the target's job controls after the marked arrival.")
		quit(1)
		return
	if not _check_return_recruitment():
		push_error("The return from a Camera Window should use only an available, unrecruited contact.")
		quit(1)
		return
	var fare_failure := _check_marked_fare()
	if not fare_failure.is_empty():
		push_error(fare_failure)
		quit(1)
		return
	if not _check_planning_reserve():
		push_error("Fund the visible Planning Table fare and preserve cash for the live rounds.")
		quit(1)
		return
	if not _check_return_with_funded_bankroll():
		push_error("A funded Crew return should open the map without reopening a loan it would decline.")
		quit(1)
		return
	if not _check_unresponsive_loan():
		push_error("The Crew solver should leave an unresponsive loan offer after asking once.")
		quit(1)
		return
	quit(0)


func _check_unresponsive_loan() -> bool:
	var borrower := CrewBrain.Working.new()
	var view := {
		"status_hud": {"bankroll": 65, "bankroll_rendered": true},
		"talk": {"event_id": "lender_conversation:borrow:motel_friend", "visible": true},
		"clickable": {"talk_choices": [{"id": "accept", "enabled": true}, {"id": "decline", "enabled": true}]},
	}
	if borrower._modal_command(view) != "click_choice accept":
		return false
	borrower._record_ending_input("click_choice accept", view)
	return borrower._modal_command(view) == "click_choice decline"


func _check_observed_camera_route() -> bool:
	brain.previous_world_node = "grand_casino"
	brain.reachable_from = {"motel": {"gas_station_casino": true}, "back_alley": {"gas_station_casino": true}}
	var map := {"destination_menu_visible": true, "nodes": [
		{"id": "motel", "listed": true}, {"id": "back_alley"},
		{"id": "gas_station_casino", "delivery_target": true},
		{"id": "bar", "listed": true, "listed_label": "Roadside Bar · Walk"},
	]}
	var view := {"screen": {"world_map_overlay_visible": true, "world_map": map}}
	var action := brain._travel(view, "", true)
	if action != "choose_destination motel" or not brain.reachable_from["grand_casino"].has("bar") \
			or brain.reachable_from["grand_casino"].has("back_alley"):
		return false
	brain.destination_rejections["gas_station_casino"] = "Not on the route list from here right now."
	map["destination_menu_visible"] = false
	map["selected_node_id"] = "motel"
	map["nodes"][0]["travel_enabled"] = true
	view["clickable"] = {"buttons": [{"text": "Travel", "id": "travel", "enabled": true, "fully_visible": true}]}
	return brain._travel(view, "", true) == "click_button travel"


func _check_camera_reserve() -> String:
	brain.camera_windows = 3
	brain.camera_window_start_cash = 76
	brain.camera_window_reward_cash = 89
	brain.camera_travel_reserve = 133
	var hud := {"bankroll_rendered": true, "bankroll": 13}
	var view := {"status_hud": hud, "clickable": {"buttons": [
		{"text": "Casino ATM: Borrow $50", "id": "borrow", "enabled": true, "fully_visible": true},
	]}}
	if brain._camera_reserve_command(view, "grand_casino_cage") != "click_button borrow":
		return "A low balance must start with a single ATM draw."
	if not brain._camera_reserve_command(view, "grand_casino_cage").is_empty():
		return "A second ATM draw requires the first $50 to be visible in cash."
	hud["bankroll"] = 63
	if brain._camera_reserve_command(view, "grand_casino_cage") != "click_button borrow":
		return "One draw still leaves less than the last $76 return fare."
	for cash in [113, 163]:
		hud["bankroll"] = cash
		if brain._camera_reserve_command(view, "grand_casino_cage") != "click_button borrow":
			return "The runner should fund the reserve while cash and credit are available."
	hud["bankroll"] = 213
	if not brain._camera_reserve_command(view, "grand_casino_cage").is_empty():
		return "The runner should stop at the funded reserve."
	var capped := CrewBrain.Working.new()
	capped.camera_windows = 3
	var denied := {
		"status_hud": {"bankroll_rendered": true, "bankroll": 48},
		"spatial": {"selected_object_id": "casino_fixture:cage_atm"},
		"clickable": {"room_actions": [
			{"selected_object_id": "casino_fixture:cage_atm", "label": "Borrow $50", "enabled": false},
		]},
	}
	if not capped._camera_reserve_command(denied, "grand_casino_cage").is_empty() or capped.camera_cage_denied_window != 3:
		return "A declined marker should move the Crew on from the ATM."
	return ""


func _check_return_recruitment() -> bool:
	brain.bishop_recruited = true
	var lucky := "event:recruitment_lucky"
	var view := {"clickable": {"canvas_objects": [{"semantic_id": lucky, "enabled": true, "rendered": true}]}}
	if brain._earn_access(view, "motel") != "click_object " + lucky:
		return false
	if brain._earn_access(view, "small_underground_casino") == "click_object " + lucky:
		return false
	var talk := "click_action room 0 %s label %s" % [Marshalls.utf8_to_base64(lucky), Marshalls.utf8_to_base64("Talk")]
	for _attempt in range(CrewBrain.Working.MAX_RECRUITMENT_TALKS):
		brain._record_ending_input(talk, view)
	if not brain._visible_recruitment(view).is_empty():
		return false
	brain.recruitment_talks.erase(lucky)
	brain.recruited_members.append("lucky")
	return brain._visible_recruitment(view).is_empty()


func _check_marked_fare() -> String:
	var hud := {"bankroll_rendered": true, "bankroll": 109}
	var view := {
		"environment": {"archetype_id": "grand_casino"},
		"status_hud": hud,
		"screen": {"world_map_overlay_visible": true, "world_map": {
			"selected_node_id": "delta_queen",
			"nodes": [{"id": "delta_queen", "delivery_target": true, "travel_enabled": false,
				"cost": 129, "travel_disabled_reason": "Not enough bankroll for this route."}],
		}},
		"clickable": {"buttons": [{"text": "Close", "id": "map_close", "enabled": true, "fully_visible": true}]},
	}
	if brain._travel(view, "", true) != "click_button map_close" or brain.camera_departure_fare != 129:
		return "Keep the visible marked fare for the next pre-contract reserve check."
	view["environment"]["archetype_id"] = "grand_casino_cage"
	brain.camera_cage_draws = 0
	brain.reserve_checked_window = -1
	view["clickable"]["buttons"].append(
		{"text": "Casino ATM: Borrow $50", "id": "borrow", "enabled": true, "fully_visible": true}
	)
	if brain._camera_reserve_command(view, "grand_casino_cage") != "click_button borrow" \
			or brain._camera_reserve_command(view, "grand_casino_cage") == "click_button borrow":
		return "The solver must see a cash increase before repeating an ATM draw."
	hud["bankroll"] = 159
	if brain._camera_reserve_command(view, "grand_casino_cage") != "click_button borrow":
		return "The reserve must include the observed return fare after allowing for the reward."
	hud["bankroll"] = 209
	if not brain._camera_reserve_command(view, "grand_casino_cage").is_empty():
		return "The solver must stop borrowing once the round trip is funded."
	return ""


func _check_planning_reserve() -> bool:
	brain.planning_fare = 115
	var hud := {"bankroll_rendered": true, "bankroll": 110}
	var view := {"status_hud": hud, "clickable": {"buttons": [
		{"text": "Casino ATM: Borrow $50", "id": "borrow", "enabled": true, "fully_visible": true},
	]}}
	if brain._fund_planning_trip(view, "grand_casino_cage") != "click_button borrow" \
			or not brain._fund_planning_trip(view, "grand_casino_cage").is_empty():
		return false
	hud["bankroll"] = 160
	return brain._fund_planning_trip(view, "grand_casino_cage").is_empty()


func _check_return_with_funded_bankroll() -> bool:
	brain.camera_return_cost = 125
	var view := {
		"status_hud": {"bankroll_rendered": true, "bankroll": 104},
		"clickable": {"canvas_objects": [
			{"semantic_id": "lender:motel_friend", "enabled": true, "rendered": true},
			{"semantic_id": "travel:leave", "enabled": true, "rendered": true},
		]},
	}
	return brain._earn_access(view, "motel") == "click_object travel:leave"
