extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const RourkeBrain := preload("res://scripts/core/run_solver/rourke_brain.gd")
const DuelPolicy := preload("res://scripts/core/run_solver/duel_policy.gd")
const PULL_TAB_SCAN := RourkeBrain.Working.PULL_TAB_SCAN

var duel_deal_wait_started := -1


func observe() -> Dictionary:
	var view := super.observe()
	var duel: Dictionary = view.get("game", {})
	if duel.get("game_id") == "blackjack":
		duel["settlement_frame"] = Engine.get_process_frames()
	if bool(duel.get("boss_duel_active", false)):
		var table := app.get("game_surface_canvas") as Control
		# The duel HUD displays this amount as the fixed bet before each deal.
		duel["duel_ante"] = int(table.realtime_surface_state().get("selected_stake", 0))
	elif duel.get("game_id") == "blackjack":
		DuelPolicy.observe_floor_peek(duel, app.get("current_game") as BlackjackGame, app.get("game_surface_canvas") as Control)
	var waiting: bool = bool(duel.get("boss_duel_active", false)) and duel.get("phase") == "betting" \
		and OpeningPolicy.surface_action(view, ["blackjack_deal", "ending.ack", "showdown_exit"]).is_empty()
	if waiting:
		if duel_deal_wait_started < 0:
			duel_deal_wait_started = Time.get_ticks_msec()
		view["duel_deal_stalled"] = Time.get_ticks_msec() - duel_deal_wait_started >= 6000
	else:
		duel_deal_wait_started = -1
	if not RourkeBrain.Working._at_main_floor_pull_tabs(view) or OpeningPolicy.surface_action(view, [PULL_TAB_SCAN]).is_empty():
		return view
	var canvas := app.get("game_surface_canvas") as Control
	var surface: Dictionary = canvas.call("realtime_surface_state")
	var items: Dictionary = surface.get("pull_tab_item_state", {})
	# Mirror the label on this rendered cabinet control. Do not expose ticket contents.
	var game: Dictionary = view["game"]
	if bool(items.get("tab_detector_available", false)):
		game["pull_tab_scan_label"] = "SCAN"
	elif bool(canvas.call("surface_native_action_selected", PULL_TAB_SCAN)):
		game["pull_tab_scan_label"] = "CONFIRM"
	else:
		game["pull_tab_scan_label"] = "PEEK"
	return view


func _ending_command(view: Dictionary) -> String:
	var result := SolverEngine.decide_for_goal(view, _brain_memory(), _target_ending())
	_restore_brain(result["memory"])
	return Decision.command_of(result["decision"])


func _record_ending_input(command: String, view: Dictionary) -> void:
	_restore_brain(RourkeBrain.record_input(view, _brain_memory(), command))


func _configure_progression(id: String) -> void:
	_restore_brain(RourkeBrain.configure(_brain_memory(), id))


func _ending_stop_reason(view: Dictionary) -> String:
	var stop := RourkeBrain.stop(view, _brain_memory())
	_restore_brain(stop["memory"])
	return str(stop["reason"])


func _witness(view: Dictionary) -> Dictionary:
	var witness := super._witness(view)
	var game: Dictionary = view.get("game", {})
	if bool(game.get("boss_duel_active", false)):
		witness["duel_player_stack"] = int(game.get("boss_player_stack", 0))
		witness["duel_rourke_stack"] = int(game.get("boss_rourke_stack", 0))
		witness["duel_cards"] = {
			"total": game.get("blackjack_total", 0), "soft": game.get("blackjack_soft", false),
			"dealer": game.get("dealer_cards", []), "up": game.get("dealer_up_card", {}),
		}
	var label := str(view.get("game", {}).get("pull_tab_scan_label", ""))
	if not label.is_empty():
		witness["pull_tab_scan_label"] = label
	return witness


func _target_key() -> String:
	return "showdown_survived"


func _target_ending() -> String:
	return "rourke_duel"
