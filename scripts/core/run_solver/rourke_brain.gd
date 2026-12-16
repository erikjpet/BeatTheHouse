extends RefCounted

const Memory := preload("res://scripts/core/run_solver/policy_memory.gd")
const Decision := preload("res://scripts/core/run_solver/decision.gd")
const DecisionContext := preload("res://scripts/core/run_solver/decision_context.gd")
const OpeningPolicy := preload("res://scripts/core/run_solver/opening_policy.gd")


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	var input := view.duplicate()
	input["game"] = view.get("game", {}).duplicate()
	var decision := DecisionContext.from_command(view, working._ending_command(input))
	return {"decision": decision, "memory": Memory.capture(working)}


static func choose_destination(view: Dictionary, memory: Dictionary) -> Dictionary:
	return OpeningPolicy.choose_for_run(view, memory.get("opening", {}))


static func record_input(view: Dictionary, memory: Dictionary, command: String) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	working._record_ending_input(command, view)
	return Memory.capture(working)


static func configure(memory: Dictionary, route: String) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	working._configure_progression(route)
	return Memory.capture(working)


static func stop(view: Dictionary, memory: Dictionary) -> Dictionary:
	var working := Working.new()
	Memory.restore(working, memory)
	var reason := working._ending_stop_reason(view)
	return {"reason": reason, "memory": Memory.capture(working)}


class Working extends RefCounted:
	const DuelPolicy := preload("res://scripts/core/run_solver/duel_policy.gd")
	const RouteProgression := preload("res://scripts/core/run_solver/route_progression.gd")
	const PULL_TAB_SCAN := "pull_tab_detector_scan"
	const PULL_TAB_MAX_PEEKS := 4
	const PULL_TAB_MAX_DECISIONS := 40
	const PULL_TAB_MAX_WAITS := 8
	const NUDGE_FEEDBACK_POLLS := 3
	const NUDGE_HEAT_CEILING := 95
	const NUDGE_MAX_INPUTS := 24
	const NUDGE_MAX_UNCHANGED := 4
	const FLOOR_DEAL_WAIT_POLLS := 12
	const FLOOR_DEAL_RESEATS := 2

	enum BarredTableCheck { NONE, BACK_SENT, FLOOR_SEEN }

	var progression := RouteProgression.new()
	var barred_table_check := BarredTableCheck.NONE
	var pull_tab_decisions := 0
	var pull_tab_waits := 0
	var pull_tab_peeks := 0
	var pull_tab_pending_heat := -1
	var pull_tab_back_sent := false
	var pull_tab_checked_floor := false
	var pull_tab_recovery_done := false
	var recovery_nudges := 0
	var coin_pusher_done := false
	var nudge_heat_before_input := -1
	var nudge_waits := 0
	var nudge_unchanged_inputs := 0
	var played_showdown := false
	var duel_hands_seen: Dictionary = {}
	var duel_double_attempted := 0
	var duel_peeked := 0
	var duel_edge_answers := 0
	var duel_reopened_for_hand := 0
	var duel_exit_waits := 0
	var ordinary_round_in_progress := false
	var floor_deal_polls := 0
	var floor_deal_reseats := 0
	var floor_distractions := 0
	var next_settlement_frame := 0

	var opening := OpeningPolicy.new()
	var active_policy := "balanced"
	var requested_route := ""
	var route_signature: Array[String] = []


	func _configure_progression(id: String) -> void:
		progression.configure(_target_ending(), id)


	func _ending_command(view: Dictionary) -> String:
		var game: Dictionary = view.get("game", {})
		game["floor_distractions"] = floor_distractions
		game["settlement_wait"] = int(game.get("settlement_frame", next_settlement_frame)) < next_settlement_frame
		var screen: Dictionary = view.get("screen", {})
		if screen.get("screen") in ["ENVIRONMENT", "RESULT", "TRAVEL"] and game.is_empty():
			ordinary_round_in_progress = false
		elif game.get("game_id") == "blackjack" and not bool(game.get("boss_duel_active", false)) \
				and game.get("phase") in ["decision", "settling"]:
			ordinary_round_in_progress = true
		view["ordinary_round_in_progress"] = bool(view.get("ordinary_round_in_progress", ordinary_round_in_progress))
		if bool(game.get("boss_duel_active", false)):
			played_showdown = true
			duel_exit_waits = 0
			game["duel_peeked"] = int(game.get("boss_hand_number", 0)) == duel_peeked
			game["duel_seen_hands"] = duel_hands_seen.size()
			game["duel_seen_tells"] = duel_hands_seen.values().count(true)
			if int(game.get("boss_hand_number", 0)) == duel_double_attempted:
				game["can_double"] = false
			var recovery := _wait_for_duel_deal(view, game)
			if not recovery.is_empty():
				return recovery
		elif played_showdown and view.get("screen", {}).get("screen") == "GAME" \
				and view.get("environment", {}).get("archetype_id") == "grand_casino_back_room" \
				and not bool(view.get("event_popup", {}).get("visible", false)) \
				and not bool(view.get("talk", {}).get("visible", false)):
			# The cabinet stays visible while the final hand and payout finish.
			var exit_action := OpeningPolicy.surface_action(view, ["ending.ack", "showdown_exit"])
			if exit_action.is_empty() and duel_exit_waits % 4 == 3:
				exit_action = OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
			duel_exit_waits += 1
			return exit_action if not exit_action.is_empty() else "wait 32"
		elif played_showdown and duel_reopened_for_hand > 0 \
				and view.get("environment", {}).get("archetype_id") == "grand_casino_back_room" \
				and view.get("screen", {}).get("screen") in ["ENVIRONMENT", "RESULT"]:
			var entry := opening.room_object(view, "game:blackjack", ["Enter", "Play"], ["Blackjack: Enter", "Blackjack: Play"])
			if not entry.is_empty():
				return entry
		var floor_recovery := _wait_for_floor_deal(view)
		if not floor_recovery.is_empty():
			return floor_recovery
		var alternate := Decision.command_of(progression.decide_rourke(view))
		if not alternate.is_empty():
			return alternate
		view["duel_edge_answers"] = duel_edge_answers
		var duel := Decision.command_of(DuelPolicy.decide(view, active_policy))
		if not duel.is_empty():
			return duel
		var recovery := _coin_pusher_recovery_command(view)
		if recovery.is_empty():
			recovery = _pull_tab_recovery_command(view)
		return recovery if not recovery.is_empty() else Decision.command_of(opening.decide(view))


	func _wait_for_floor_deal(view: Dictionary) -> String:
		if not _at_main_floor_blackjack(view) or _bar_recovery_view_blocked(view):
			return ""
		var game: Dictionary = view.get("game", {})
		if game.get("phase") != "betting" or not OpeningPolicy.surface_action(view, ["blackjack_deal"]).is_empty():
			floor_deal_polls = 0
			floor_deal_reseats = 0
			return ""
		var hud: Dictionary = view.get("status_hud", {})
		if bool(hud.get("chips_rendered", false)) and int(hud.get("chips", 0)) < int(game.get("stake_min", 0)):
			return ""
		if not OpeningPolicy.surface_action(view, ["blackjack_retry_pending"]).is_empty():
			return ""
		if floor_deal_polls >= FLOOR_DEAL_WAIT_POLLS and floor_deal_reseats < FLOOR_DEAL_RESEATS:
			var back := OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
			if not back.is_empty():
				floor_deal_polls = 0
				floor_deal_reseats += 1
				return back
		floor_deal_polls += 1
		return "wait 48"


	func _wait_for_duel_deal(view: Dictionary, game: Dictionary) -> String:
		if game.get("phase") != "betting" or not OpeningPolicy.surface_action(view, ["blackjack_deal", "ending.ack", "showdown_exit"]).is_empty():
			return ""
		if not bool(view.get("duel_deal_stalled", false)):
			return "wait 24"
		var hand := int(game.get("boss_hand_number", 0))
		if hand != duel_reopened_for_hand:
			var back := OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
			if not back.is_empty():
				duel_reopened_for_hand = hand
				return back
		return "wait 24"


	func _record_ending_input(command: String, view: Dictionary) -> void:
		progression.record_input(command, view)
		if _at_main_floor_blackjack(view) and command.begins_with("click_action blackjack_deal "):
			ordinary_round_in_progress = true
		if command == "click_choice take_the_edge":
			duel_edge_answers += 1
		var game: Dictionary = view.get("game", {})
		if command.begins_with("click_action blackjack_settle "):
			next_settlement_frame = int(game.get("settlement_frame", 0)) + 48
		if bool(game.get("boss_duel_active", false)):
			var hand := int(game.get("boss_hand_number", 0))
			var hand_key := str(hand)
			if command.begins_with("click_action blackjack_double "):
				duel_double_attempted = hand
			if command.begins_with("click_action blackjack_peek "):
				duel_peeked = hand
			if command.begins_with("click_action blackjack_boss_callout "):
				duel_hands_seen[hand_key] = true
			elif game.get("phase") == "decision" and not duel_hands_seen.has(hand_key):
				duel_hands_seen[hand_key] = not str(game.get("boss_tell", "")).is_empty()
		elif command.begins_with("click_action blackjack_deal "):
			floor_distractions = 0
		elif command.begins_with("click_action blackjack_distraction "):
			floor_distractions += 1
		if _at_main_floor_blackjack(view) and view.get("game", {}).get("phase") == "barred" \
				and command == OpeningPolicy.surface_action(view, ["surface_back", "leave_game"]):
			barred_table_check = BarredTableCheck.BACK_SENT
		if barred_table_check != BarredTableCheck.FLOOR_SEEN:
			return
		pull_tab_waits = 0
		if _at_recovery_coin_pusher(view) and command == OpeningPolicy.surface_action(view, ["coin_pusher_nudge", "surface_cheat"]):
			recovery_nudges += 1
			var heat := _visible_heat(view)
			nudge_unchanged_inputs = nudge_unchanged_inputs + 1 if heat == nudge_heat_before_input else 0
			nudge_heat_before_input = heat
			nudge_waits = 0
		if not _at_main_floor_pull_tabs(view):
			return
		if command == OpeningPolicy.surface_action(view, ["surface_back", "leave_game"]):
			pull_tab_back_sent = true
		elif command == OpeningPolicy.surface_action(view, [PULL_TAB_SCAN]) \
				and view.get("game", {}).get("pull_tab_scan_label") == "CONFIRM":
			pull_tab_pending_heat = _visible_heat(view)
			pull_tab_peeks += 1
			if not requested_route.is_empty():
				route_signature.append("pull_tabs:peek")


	func _ending_stop_reason(view: Dictionary) -> String:
		if barred_table_check == BarredTableCheck.NONE:
			return ""
		var screen: Dictionary = view.get("screen", {})
		if _bar_recovery_view_blocked(view):
			return ""
		# Inspect the floor before retrying the seat.
		if screen.get("screen") in ["ENVIRONMENT", "RESULT"] \
				and view.get("environment", {}).get("archetype_id") == "grand_casino":
			barred_table_check = BarredTableCheck.FLOOR_SEEN
			if pull_tab_back_sent:
				pull_tab_checked_floor = true
				pull_tab_back_sent = false
				pull_tab_pending_heat = -1
			return ""
		if _at_main_floor_pull_tabs(view) and (pull_tab_waits >= PULL_TAB_MAX_WAITS * 2 \
				or pull_tab_decisions >= PULL_TAB_MAX_DECISIONS + PULL_TAB_MAX_WAITS):
			return "Grand Casino Blackjack was barred and the cabinet recovery could not return to the floor."
		if barred_table_check != BarredTableCheck.FLOOR_SEEN or not _at_main_floor_blackjack(view):
			return ""
		if OpeningPolicy.surface_action(view, ["surface_back", "leave_game"]).is_empty():
			return ""
		if view.get("game", {}).get("phase") != "barred":
			barred_table_check = BarredTableCheck.NONE
			return ""
		if not OpeningPolicy.surface_action(view, ["ending.ack", "showdown_exit", "blackjack_retry_pending"]).is_empty():
			return ""
		return "Grand Casino Main Floor Blackjack stayed barred after leaving and returning."


	func _coin_pusher_recovery_command(view: Dictionary) -> String:
		if barred_table_check != BarredTableCheck.FLOOR_SEEN or _bar_recovery_view_blocked(view) \
				or view.get("environment", {}).get("archetype_id") != "grand_casino":
			return ""
		var heat := _visible_heat(view)
		if _at_recovery_coin_pusher(view):
			var nudge := OpeningPolicy.surface_action(view, ["coin_pusher_nudge", "surface_cheat"])
			if heat >= NUDGE_HEAT_CEILING or recovery_nudges >= NUDGE_MAX_INPUTS \
					or (heat == nudge_heat_before_input and nudge_unchanged_inputs >= NUDGE_MAX_UNCHANGED) \
					or (nudge.is_empty() and nudge_waits >= NUDGE_FEEDBACK_POLLS):
				coin_pusher_done = true
				var back := OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
				return back if not back.is_empty() else "wait 16"
			# The first tap can select Nudge. Give the cabinet time to publish any
			# Heat change, then confirm it if the original Heat is still showing.
			if heat < 0 or nudge.is_empty() or (heat == nudge_heat_before_input and nudge_waits < NUDGE_FEEDBACK_POLLS):
				nudge_waits += 1
				return "wait 16"
			return nudge
		if heat < 0 or heat >= NUDGE_HEAT_CEILING or coin_pusher_done \
				or view.get("screen", {}).get("screen") not in ["ENVIRONMENT", "RESULT"]:
			return ""
		if not OpeningPolicy._rendered_object(view, "event:the_house_calls").is_empty() \
				or not OpeningPolicy._rendered_object(view, "game:pull_tabs").is_empty() \
				or OpeningPolicy._rendered_object(view, "game:coin_pusher").is_empty():
			return ""
		return opening.room_object(view, "game:coin_pusher", ["Enter", "Play"], ["Quarter Falls: Enter", "Quarter Falls: Play"])


	static func _at_recovery_coin_pusher(view: Dictionary) -> bool:
		return view.get("screen", {}).get("screen") == "GAME" and view.get("game", {}).get("game_id") == "coin_pusher"


	func _pull_tab_recovery_command(view: Dictionary) -> String:
		if barred_table_check != BarredTableCheck.FLOOR_SEEN or _bar_recovery_view_blocked(view) \
				or view.get("environment", {}).get("archetype_id") != "grand_casino":
			return ""
		var at_cabinet := _at_main_floor_pull_tabs(view)
		var screen_id := str(view.get("screen", {}).get("screen", ""))
		if not at_cabinet and (screen_id not in ["ENVIRONMENT", "RESULT"] \
				or (screen_id == "RESULT" and not opening.result_normalized)):
			return ""
		var heat := _visible_heat(view)
		if pull_tab_decisions >= PULL_TAB_MAX_DECISIONS or pull_tab_waits >= PULL_TAB_MAX_WAITS \
				or heat >= 95:
			pull_tab_recovery_done = true
		if at_cabinet:
			var back := OpeningPolicy.surface_action(view, ["surface_back", "leave_game"])
			if pull_tab_recovery_done or pull_tab_back_sent or (heat >= 85 and not pull_tab_checked_floor):
				return _pull_tab_step(back)
			if heat < 0 or (pull_tab_pending_heat >= 0 and heat == pull_tab_pending_heat):
				return _pull_tab_step("")
			pull_tab_pending_heat = -1
			var label := str(view.get("game", {}).get("pull_tab_scan_label", ""))
			if label == "SCAN" or pull_tab_peeks >= PULL_TAB_MAX_PEEKS:
				pull_tab_recovery_done = true
				return _pull_tab_step(back)
			return _pull_tab_step(OpeningPolicy.surface_action(view, [PULL_TAB_SCAN]) if label in ["PEEK", "CONFIRM"] else "")
		if pull_tab_recovery_done:
			return ""
		var house_calls := opening.room_object(view, "event:the_house_calls", ["Follow Rourke", "Open", "Answer"])
		if house_calls.is_empty():
			house_calls = OpeningPolicy.button(view, ["The House Calls: Follow Rourke"])
		if not house_calls.is_empty():
			return house_calls
		if heat >= 85:
			pull_tab_checked_floor = true
		var entry := opening.room_object(view, "game:pull_tabs", ["Enter", "Play"], ["Pull Tabs: Enter", "Pull Tabs: Play"])
		return _pull_tab_step(entry if heat >= 0 else "")


	func _pull_tab_step(command: String) -> String:
		pull_tab_decisions += 1
		if command.is_empty() or command.begins_with("wait "):
			pull_tab_waits += 1
			return command if not command.is_empty() else "wait 16"
		return command


	static func _visible_heat(view: Dictionary) -> int:
		var hud: Dictionary = view.get("status_hud", {})
		return int(hud.get("heat_level", 0)) if bool(hud.get("heat_rendered", false)) else -1


	static func _bar_recovery_view_blocked(view: Dictionary) -> bool:
		var screen: Dictionary = view.get("screen", {})
		return (bool(screen.get("travel_transition_active", false)) or bool(screen.get("world_map_overlay_visible", false))
			or bool(view.get("spatial", {}).get("loading", false)) or bool(view.get("coach", {}).get("visible", false))
			or bool(view.get("event_popup", {}).get("visible", false)) or bool(view.get("talk", {}).get("visible", false)))


	static func _at_main_floor_pull_tabs(view: Dictionary) -> bool:
		return (view.get("screen", {}).get("screen") == "GAME"
			and view.get("environment", {}).get("archetype_id") == "grand_casino"
			and view.get("game", {}).get("game_id") == "pull_tabs")


	static func _at_main_floor_blackjack(view: Dictionary) -> bool:
		var game: Dictionary = view.get("game", {})
		return (view.get("screen", {}).get("screen") == "GAME"
			and view.get("environment", {}).get("archetype_id") == "grand_casino"
			and view.get("spatial", {}).get("selected_object_id") == "game:blackjack"
			and game.get("game_id") == "blackjack"
			and not bool(game.get("boss_duel_active", false)))


	func _target_ending() -> String:
		return "rourke_duel"
