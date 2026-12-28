extends SceneTree

const Path := preload("res://tests/ending_solvers/seeded/path.gd")
const Crew := preload("res://scripts/core/run_solver/crew_brain.gd")
const Profiles := preload("res://scripts/core/run_solver/route_profiles.gd")
const TARGETS := {
	"crew": Crew.Working.WINNING_REPORTS, "gold": ["players_card"], "rourke": ["showdown_survived"],
}
const OPENINGS := [Profiles.RIVERBOAT_FIRST, Profiles.LOUNGE_FIRST, Profiles.RESERVE_FIRST]
const VERSION := "0.7.2"

var library := ContentLibrary.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] not in TARGETS:
		printerr("Expected ending (gold, rourke or crew) followed by seed(s)")
		quit(2)
		return
	if ProjectSettings.get_setting("application/config/version") != VERSION:
		printerr("The seeded benchmark requires Beat the House " + VERSION)
		quit(2)
		return
	var ending := args[0]
	var solver := load("res://tests/ending_solvers/seeded/%s.gd" % ending) as Script
	if not solver or not solver.can_instantiate():
		quit(2)
		return
	library.load(false)
	var failures := 0
	for seed_text in args.slice(1):
		if seed_text.is_empty() or seed_text.strip_edges() != seed_text:
			printerr("Invalid seed")
			quit(2)
			return
		var result := solve(solver, ending, seed_text)
		if not result.victory:
			failures += 1
		print("BTH_SEEDED_RESULT ", JSON.stringify(result))
	quit(1 if failures else 0)


func solve(solver: Script, ending: String, seed_text: String) -> Dictionary:
	# An unsuccessful branch must never change the next starting state.
	var rejected := []
	var result := {}
	for profile in OPENINGS:
		var path := Path.new(library, seed_text)
		var route: RefCounted = solver.new()
		var reason := path.opening(profile, route)
		if reason.is_empty():
			reason = route.solve(path)
		result = _result(path, ending, seed_text, reason)
		path.host.free()
		if result.victory:
			break
		rejected.append({"profile": profile, "reason": result.reason, "error": result.error})
	if not rejected.is_empty():
		result["rejected_openings"] = rejected
	return result


func _result(path: Path, ending: String, seed_text: String, reason: String) -> Dictionary:
	var run := path.run
	var report := RunReportViewModel.build(RunReportViewModel.snapshot_run(run)) if run.is_terminal() else {}
	var outcome: Dictionary = report.get("outcome", {})
	var key := str(outcome.get("key", ""))
	var won: bool = reason.is_empty() and path.error.is_empty() and run.run_status == RunState.RUN_STATUS_ENDED \
		and outcome.get("won", false) and report.get("seed") == seed_text and key in TARGETS[ending]
	if not won and reason.is_empty():
		reason = "Unexpected outcome" if run.is_terminal() else "No terminal report"
	var grade := str(run.narrative_flags.get("grand_casino_duel_outcome", key)) if ending == "rourke" else key
	return {
		"seed": seed_text, "ending_target": ending, "ending": key, "victory": won,
		"reason": "terminal" if won else reason, "error": path.error,
		"report_seed": report.get("seed", ""), "actions": path.steps.size(), "steps": path.steps,
		"grade": grade if won else "",
		"version": VERSION,
	}
