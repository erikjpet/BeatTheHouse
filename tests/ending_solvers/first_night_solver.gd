extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const FirstNight := preload("res://scripts/core/run_solver/first_night_brain.gd")
const TUTORIAL_SEED := "FIRST-NIGHT-ACE-17"


func start_game() -> void:
	await super.start_game()
	seed_start_requested = app.start_tutorial_run()


func _coach_command(_view: Dictionary) -> String:
	return ""


func _ending_command(view: Dictionary) -> String:
	var run := RuntimeObserver._run(app, app.run_state.demo_objective_status())
	var completed: Dictionary = run.get("flags", {}).get("tutorial_lessons_completed", {})
	# The handoff can verify post-pickup routing before the new lesson ships.
	if not FirstNight.has_ball_intro() \
			and bool(completed.get("tutorial_inventory_xray", false)):
		completed["tutorial_crystal_ball_intro"] = true
	view["run"] = run
	view["crystal_ball_reveal_open"] = app.crystal_ball_reveal != null and bool(app.crystal_ball_reveal.current_snapshot().get("open", false))
	var result := SolverEngine.decide_for_goal(view, solver_memory, "first_night")
	solver_memory = result["memory"]
	return Decision.command_of(result["decision"])


func send(command: String) -> Dictionary:
	if not command.begins_with("click_action blackjack_count_icon "):
		return await super.send(command)
	var index := int(command.get_slice(" ", 2))
	var pointer_result := await super.send(command)
	if bool(pointer_result.get("ok", false)):
		return pointer_result
	var surface := app.get("game_surface_canvas") as Control
	var game: Dictionary = _public_observation().get("game", {})
	for action: Dictionary in _game_surface_actions(surface, game):
		if action.get("action") == "blackjack_count_icon" and int(action.get("index", -1)) == index \
				and bool(action.get("enabled", false)):
			# Address the published control directly as its hit region moves between frames.
			app._on_game_surface_action("blackjack_count_icon", index, false)
			await process_frame
			return {"ok": true, "action": "blackjack_count_icon", "index": index}
	return {"ok": false, "reason": "The visible count bubble is no longer available."}


func _witness(view: Dictionary) -> Dictionary:
	var witness := super._witness(view)
	witness["tutorial_lesson"] = view.get("coach", {}).get("lesson_id", "")
	var game: Dictionary = view.get("game", {})
	if game.has("blackjack_total"):
		witness["blackjack_total"] = game["blackjack_total"]
	var done: Dictionary = view.get("run", {}).get("flags", {}).get("tutorial_lessons_completed", {})
	witness["tutorial_count_steps"] = [
		bool(done.get("tutorial_blackjack_count_start", false)),
		bool(done.get("tutorial_blackjack_count_all", false)),
		bool(done.get("tutorial_blackjack_count_finish", false)),
	]
	return witness


func _ending_stop_reason(_view: Dictionary) -> String:
	if started_seeded_run and app.run_state != null and app.run_state.seed_text == TUTORIAL_SEED \
			and str(app.run_state.demo_objective_status().get("players_card_tier", "")) == "bronze":
		print("BTH_FIRST_NIGHT_BRONZE ", requested_seed)
		return "Bronze claimed"
	return ""


func _target_ending() -> String:
	return "first_night"
