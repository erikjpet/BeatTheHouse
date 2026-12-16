extends "res://tests/ending_solvers/ending_solver/player_run_solver.gd"

const Decision := preload("res://scripts/core/run_solver/decision.gd")


func _setup_command(view: Dictionary) -> String:
	var accept := OpeningPolicy.button(view, ["first_lesson_choice:ok"])
	if not accept.is_empty():
		return accept
	return OpeningPolicy.button(view, ["PLAY"])


func _coach_command(_view: Dictionary) -> String:
	return ""


func _record(command: String, view: Dictionary) -> void:
	if command == OpeningPolicy.button(view, ["first_lesson_choice:ok"]):
		seed_start_requested = true
	super._record(command, view)


func _ending_command(view: Dictionary) -> String:
	var modeled := RuntimeObserver.build(app)
	view["run"] = modeled.get("run", {})
	var result := Engine.decide_for_goal(view, solver_memory, "first_night")
	solver_memory = result["memory"]
	return Decision.command_of(result["decision"])


func _ending_stop_reason(_view: Dictionary) -> String:
	if started_seeded_run and str(app.run_state.demo_objective_status().get("players_card_tier", "")) == "bronze":
		print("BTH_FIRST_NIGHT_BRONZE ", requested_seed)
		return "Bronze claimed"
	return ""


func _target_ending() -> String:
	return "first_night"
