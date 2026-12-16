extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Context := preload("res://scripts/core/run_solver/decision_context.gd")
const CrewBrain := preload("res://scripts/core/run_solver/crew_brain.gd")
const Stage := CrewBrain.Working.Stage
const WINNING_REPORTS := CrewBrain.Working.WINNING_REPORTS


func _ending_command(view: Dictionary) -> String:
	var decision_view := view.duplicate(false)
	decision_view["room_recovery_available"] = result_recovery in [ResultRecovery.NONE, ResultRecovery.WATCH_RESULT] \
		and not result_recovery_requested
	var result := SolverEngine.decide_for_goal(decision_view, _brain_memory(), _target_ending())
	if bool(result["memory"].get("request_room_recovery", false)):
		_request_room_recovery()
		result["memory"].erase("request_room_recovery")
	_restore_brain(result["memory"])
	return Decision.command_of(result["decision"])


func _record_ending_input(command: String, view: Dictionary) -> void:
	_restore_brain(CrewBrain.record_input(view, _brain_memory(), command))


func observe() -> Dictionary:
	var view := super.observe()
	var hud := app.get("structured_hud") as Control
	var day := hud.get("time_day_label") as Label if hud != null else null
	if _label_text_is_fully_rendered(day):
		view["crew_day"] = day.text
	var header := app.get("environment_header") as Control
	var signage := header.get("situation_label") as Label if header != null else null
	if _label_text_is_fully_rendered(signage):
		view["crew_situation"] = signage.text
	view["map_navigation"] = _map_view()
	return view


func send(command: String) -> Dictionary:
	if command.begins_with("click_choice "):
		var label := str(Context.CREW_PLANNING_LABELS.get(command.trim_prefix("click_choice "), ""))
		if not label.is_empty():
			var button := OpeningPolicy.button(observe(), [label])
			if not button.is_empty():
				return await super.send(button)
	if command == "zoom_map_out":
		var holder := app.get("world_map_holder") as Control
		if holder == null or not holder.is_visible_in_tree():
			return {"ok": false, "reason": "world map is closed"}
		var bounds := _clipped_control_rect(holder)
		if not bounds.has_area():
			return {"ok": false, "reason": "world map has no visible hit area"}
		var before := float(_map_view().get("target_map_bounds", {}).get("width", 0.0))
		var position := bounds.position + bounds.size * Vector2(0.25, 0.75)
		await _push_mouse_wheel(position, MOUSE_BUTTON_WHEEL_DOWN)
		var after := float(_map_view().get("target_map_bounds", {}).get("width", 0.0))
		solver_memory["map_zoom_exhausted"] = after <= before
		return {"ok": not solver_memory["map_zoom_exhausted"], "reason": "world map did not zoom out" if solver_memory["map_zoom_exhausted"] else ""}
	var input := await super.send(command)
	if (command.begins_with("click_object delivery:") and not bool(input.get("ok", false))
			and str(input.get("reason", "")).contains("not hittable")):
		solver_memory["obscured_delivery_object"] = command.trim_prefix("click_object ").trim_suffix(" double")
	if command.begins_with("click_object event:recruitment_") and not bool(input.get("ok", false)) \
			and str(input.get("reason", "")).contains("not hittable"):
		var contact := command.trim_prefix("click_object ").trim_suffix(" double")
		solver_memory["rejected_recruitment"][contact] = 0
	if command.begins_with("choose_destination ") and not bool(input.get("ok", false)):
		solver_memory["destination_rejections"][command.trim_prefix("choose_destination ")] = input.get("reason", "")
	return input


func _visible_map(screen: Dictionary, buttons: Array) -> void:
	var targets := {}
	for node: Dictionary in screen.get("world_map", {}).get("nodes", []):
		if bool(node.get("delivery_target", false)) and node.get("delivery_target_status") != "delivered":
			targets[node.get("id")] = true
	super._visible_map(screen, buttons)
	for node: Dictionary in screen.get("world_map", {}).get("nodes", []):
		if targets.has(node.get("id")):
			node["delivery_target"] = true


func _map_view() -> Dictionary:
	var canvas := app.get("world_map_nodes_layer") as Control
	return canvas.current_view_snapshot() if canvas != null else {}


func _witness(view: Dictionary) -> Dictionary:
	var result := super._witness(view)
	var crew_state := CrewBrain.Working.new()
	PolicyMemory.restore(crew_state, solver_memory)
	result["crew_stage"] = Stage.keys()[crew_state.stage]
	result["crew_round"] = crew_state.live_round
	result["crew_day"] = view.get("crew_day", "")
	result["crew_situation"] = view.get("crew_situation", "")
	result["crew_camera_windows"] = crew_state.camera_windows
	result["crew_recruits"] = crew_state.recruited_members.duplicate()
	var message: Dictionary = view.get("message", {})
	if message.get("visible", false):
		result["crew_message"] = message.get("text", "")
	var feedback: Dictionary = view.get("feedback", {})
	if feedback.get("visible", false):
		result["crew_feedback"] = feedback.get("text", "")
	if bool(view.get("screen", {}).get("world_map_overlay_visible", false)):
		var map: Dictionary = view.get("screen", {}).get("world_map", {})
		result["crew_route_markers"] = []
		for node: Dictionary in map.get("nodes", []):
			if bool(node.get("delivery_target", false)):
				result["crew_route_markers"].append(str(node.get("id", "")))
			if node.get("id") == map.get("selected_node_id"):
				result["crew_map_travel_enabled"] = node.get("travel_enabled")
				result["crew_map_travel_disabled_reason"] = node.get("travel_disabled_reason", "")
	var game: Dictionary = view.get("game", {})
	if game.has("selected_stake"):
		result["crew_stake"] = game["selected_stake"]
	return result


func _ending_stop_reason(_view: Dictionary) -> String:
	return str(solver_memory.get("route_stop", ""))


func _matches_target_key(key: String) -> bool:
	return key in WINNING_REPORTS


func _target_ending() -> String:
	return "crew_heist"
