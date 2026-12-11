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
	quit(0)
