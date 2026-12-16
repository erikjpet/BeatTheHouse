extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const CREW_PLANNING_LABELS := {"lock_the_count": "Lock The Count", "count_schedule": "Watch the schedule"}


static func from_command(view: Dictionary, command: String) -> Dictionary:
	var clickable: Dictionary = view.get("clickable", {})
	var labels := {}
	var button_text := ""
	var parts := command.split(" ", false, 2)
	var target := parts[1] if parts.size() > 1 else ""
	for row: Dictionary in clickable.get("buttons", []):
		if row.get("id") == target:
			button_text = str(row.get("text", ""))
			break
	for row: Dictionary in clickable.get("canvas_objects", []):
		labels[str(row.get("semantic_id", ""))] = str(row.get("label", ""))
	for choices in [view.get("event_popup", {}).get("choices", []), clickable.get("talk_choices", []),
			view.get("game", {}).get("legal_actions", []), view.get("game", {}).get("cheat_actions", [])]:
		for row: Dictionary in choices:
			labels[str(row.get("id", row.get("action", "")))] = str(row.get("label", ""))
	var map: Dictionary = view.get("screen", {}).get("world_map", {})
	for node: Dictionary in map.get("nodes", []):
		labels[str(node.get("id", ""))] = place_name(node)
	if command.begins_with("click_map ") or command.begins_with("choose_destination ") or button_text == "Travel":
		if button_text == "Travel":
			target = str(map.get("selected_node_id", ""))
		return Decision.make(command, "travel_to", target, {"place": labels.get(target, "")})
	if target == "travel:leave":
		return Decision.make(command, "", target)
	if command.begins_with("click_action room ") and command.get_slice_count(" ") >= 6:
		target = Marshalls.base64_to_raw(command.get_slice(" ", 3)).get_string_from_utf8()
		var action := Marshalls.base64_to_raw(command.get_slice(" ", 5)).get_string_from_utf8()
		if action == "event_response:grand_casino_invite:accept_invite":
			return Decision.make(command, "take_invite", target)
		if target == "travel:leave":
			return Decision.make(command, "", target)
		if target.begins_with("item:"):
			return Decision.make(command, "buy_item", target, {"item": labels.get(target, "")})
		return Decision.infer("click_object " + target, labels).merged({"command": command}, true)
	if target.begins_with("cage_buy_") or target in ["open_chips", "casino_fixture:cage_counter"]:
		return Decision.make(command, "buy_chips", target)
	if target.begins_with("cage_cashout"):
		return Decision.make(command, "cash_chips", target)
	if target == "accept_invite" or button_text.ends_with("Take the invite"):
		return Decision.make(command, "take_invite", target)
	if command.begins_with("click_choice ") and CREW_PLANNING_LABELS.has(target):
		return Decision.make(command, "crew_plan", target, {"label": labels.get(target, CREW_PLANNING_LABELS[target])})
	if target == "event:the_house_calls":
		return Decision.make(command, "answer_rourke", target)
	if target.begins_with("game:"):
		return Decision.make(command, "play_game", target, {"game": labels.get(target, "")})
	match target:
		"blackjack_peek": return Decision.make(command, "peek", target)
		"blackjack_count", "blackjack_count_cards", "blackjack_count_toggle", "blackjack_count_icon": return Decision.make(command, "count_cards", target)
		"blackjack_lookaway", "blackjack_distraction": return Decision.make(command, "lookaway", target)
		"surface_back", "leave_game": return Decision.housekeeping(command)
	if not button_text.is_empty() and str(parts[0]) == "click_button":
		if button_text in ["Open Map", "Leave: Open Map"]:
			return Decision.make(command, "", "travel:leave")
		if button_text.begins_with("Take the invite"):
			return Decision.make(command, "take_invite", target)
		if button_text in ["Lock The Count", "Watch the schedule"]:
			return Decision.make(command, "crew_plan", target, {"label": button_text})
		if button_text.begins_with("The House Calls:"):
			return Decision.make(command, "answer_rourke", target)
		return Decision.housekeeping(command)
	return Decision.infer(command.trim_suffix(" double"), labels).merged({"command": command}, true)


static func place_name(location: Dictionary) -> String:
	return str(location.get("spoken_name", location.get("display_name", location.get("label", ""))))
