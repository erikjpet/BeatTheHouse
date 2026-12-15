extends SceneTree

const BlackjackPolicy := preload("res://tests/ending_solvers/gold_card_solver/gold_blackjack_policy.gd")
const OpeningPolicy := preload("res://tests/ending_solvers/rourke_solver/rourke_opening_policy.gd")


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
	if not _check_river_queen_lock():
		push_error("The solver must finish the quoted River Queen action lock and reconsider travel.")
		quit(1)
		return
	if not _check_reachable_destinations():
		push_error("The runner must choose reachable map destinations and use offers only when it needs cash.")
		quit(1)
		return
	quit(0)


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
