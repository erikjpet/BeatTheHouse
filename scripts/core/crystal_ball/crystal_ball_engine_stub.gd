extends RefCounted

# TEMPORARY. Worker B builds the ball against this until Worker A's
# scripts/core/run_solver/run_solver_engine.gd lands, then deletes this file
# and points CrystalBallService at the real engine (one preload line).
#
# Same signature and return shape as the real engine (contract.md):
#   advise(view, memory) -> {"decision": Decision, "memory": Dictionary, "goal": String, "scores": Dictionary}
# It does not play the game: it only names the first open milestone's usual
# intent so the HUD, reveal, Par and the cookie have something real to show.

const DecisionScript := preload("res://scripts/core/run_solver/decision.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const GOAL_FIRST_NIGHT := "first_night"
const GOAL_GOLD := "gold_card"


static func advise(view: Dictionary, memory: Dictionary) -> Dictionary:
	var next_memory := memory.duplicate(true)
	var run: Dictionary = view.get("run", {})
	var goal := GOAL_FIRST_NIGHT if bool(run.get("tutorial", false)) else GOAL_GOLD
	next_memory["goal"] = goal
	var decision := DecisionScript.make("", "steady")
	if int(run.get("heat", 0)) >= 70:
		decision = DecisionScript.make("", "cool_off")
	elif goal == GOAL_FIRST_NIGHT and not bool(JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(run.get("flags", {})).get("tutorial_lessons_completed", {})).get("tutorial_crystal_ball_intro", false)):
		decision = DecisionScript.make("", "check_ball", "", {}, "fn.check_ball")
	elif goal == GOAL_FIRST_NIGHT and str(view.get("environment_archetype", "")) == "apartment":
		decision = DecisionScript.make("", "travel_to", "", {"place": "the Corner Store"}, "fn.corner")
	elif int(run.get("grand_casino_chips", 0)) <= 0 and str(view.get("environment_archetype", "")) == "grand_casino_cage":
		decision = DecisionScript.make("", "buy_chips", "", {"label": "Cage"}, "gold.chips")
	else:
		decision = DecisionScript.make("", "travel_to", "", {"place": "the Grand"}, "gold.grand")
	return {"decision": decision, "memory": next_memory, "goal": goal, "scores": {}}
