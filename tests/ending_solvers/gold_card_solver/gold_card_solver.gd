extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const GoldBrain := preload("res://scripts/core/run_solver/gold_brain.gd")
const PokerRecovery := preload("res://scripts/core/run_solver/gold_video_poker_recovery.gd")
const RESERVE_RECOVERY := "reserve_recovery"

var stake_before_rail_tap := -1
var wager_rail_tap_disabled := false


func observe() -> Dictionary:
	var view := super.observe()
	var game: Dictionary = view.get("game", {})
	if game.get("game_id") in ["video_poker", "slot"]:
		var poker_canvas := app.get("game_surface_canvas") as Control
		PokerRecovery.observe(view, poker_canvas.realtime_surface_state())
		return view
	if game.get("game_id") != "blackjack" or bool(game.get("boss_duel_active", false)):
		return view
	var canvas := app.get("game_surface_canvas") as Control
	var surface: Dictionary = canvas.realtime_surface_state()
	var projection: Dictionary = surface.get("ritual_projection", {})
	# The ordinary Blackjack HUD displays this phase in its Ritual label.
	if projection.has("phase_id"):
		game["blackjack_presentation"] = projection["phase_id"]
		game["settlement_frame"] = Engine.get_process_frames()
	if game.get("phase") == "betting" and game.has("selected_stake") and stake_before_rail_tap >= 0:
		wager_rail_tap_disabled = int(game["selected_stake"]) <= stake_before_rail_tap
		stake_before_rail_tap = -1
	if wager_rail_tap_disabled:
		game["wager_rail_tap_disabled"] = true
	return view


func _ending_command(view: Dictionary) -> String:
	var result := SolverEngine.decide_for_goal(view, _brain_memory(), _target_ending())
	_restore_brain(result["memory"])
	return Decision.command_of(result["decision"])


func _record_ending_input(command: String, view: Dictionary) -> void:
	if command.begins_with("click_action blackjack_wager_place_gesture "):
		stake_before_rail_tap = int(view.get("game", {}).get("selected_stake", -1))
	_restore_brain(GoldBrain.record_input(view, _brain_memory(), command))


func _configure_progression(id: String) -> void:
	_restore_brain(GoldBrain.configure(_brain_memory(), id))


func _ending_room_recovered() -> void:
	_restore_brain(GoldBrain.room_recovered(_brain_memory()))


func _witness(view: Dictionary) -> Dictionary:
	var witness := super._witness(view)
	if selected_route == RESERVE_RECOVERY:
		witness["gold_play_policy"] = GoldBrain.play_policy(view, _brain_memory())
	var game: Dictionary = view.get("game", {})
	for field in ["blackjack_presentation", "wager_rail_tap_disabled"]:
		if game.has(field):
			witness[field] = game[field]
	return witness


func _ending_stop_reason(view: Dictionary) -> String:
	if bool(view.get("game", {}).get("boss_duel_active", false)):
		return "the showdown superseded Gold Players Card eligibility"
	return str(solver_memory.get("route", {}).get("blocked_reason", ""))


func _max_actions() -> int:
	return 1750


func _max_iterations() -> int:
	return _max_actions() * 8


func _target_key() -> String:
	return "players_card"


func _target_ending() -> String:
	return "gold_card"
