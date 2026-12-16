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


func _ending_stop_reason(_view: Dictionary) -> String:
	if started_seeded_run and app.run_state != null and app.run_state.seed_text == TUTORIAL_SEED \
			and str(app.run_state.demo_objective_status().get("players_card_tier", "")) == "bronze":
		print("BTH_FIRST_NIGHT_BRONZE ", requested_seed)
		return "Bronze claimed"
	return ""


func _target_ending() -> String:
	return "first_night"
