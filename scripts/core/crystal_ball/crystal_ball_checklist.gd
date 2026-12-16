extends RefCounted

# Builds the Crystal Ball checklist rows from milestones.json.
# Pure and static so tests can drive it with plain dictionaries.
#
# context  = _coach_context_snapshot() plus {"ball": {"goal", "done"}} (see contract.md)
# goal     = "first_night" | "gold_card" | "rourke_duel" | "crew_heist"
# decision = the engine's Decision (its milestone wins the "now" row when set)
# latched  = memory["crystal_ball"]["done"]: {milestone_id: true}; done rows never un-tick
#
# Returns {"rows": [{"id","state","label","step"}], "latched": {...}, "now_id": String}
# state: "warn" (survival, on top), "done" (last 2), "now" (1), "next" (up to 2).

# Uses the coach predicate evaluator so lessons and the ball read state the same way.
# Add to coach_view_model.gd: static func predicate_matches(p: Dictionary, c: Dictionary) -> bool: return _predicate_matches(p, c)
const CoachViewModelScript := preload("res://scripts/ui/coach_view_model.gd")
const DONE_SHOWN := 2
const NEXT_SHOWN := 2


static func build(milestones: Dictionary, goal: String, context: Dictionary, decision: Dictionary, step_text: String, latched: Dictionary, survival_steps: Dictionary = {}) -> Dictionary:
	var new_latched := latched.duplicate()
	var rows_def: Array = milestones.get(goal, [])
	var done_ids: Array = []
	var open_ids: Array = []
	var labels := {}
	for row_value in rows_def:
		var row: Dictionary = row_value
		var id := str(row.get("id", ""))
		labels[id] = str(row.get("label", ""))
		if bool(new_latched.get(id, false)) or _all_match(row.get("done_when", []), context):
			new_latched[id] = true
			done_ids.append(id)
		elif not row.get("skip_when", []).is_empty() and _all_match(row.get("skip_when", []), context):
			continue
		else:
			open_ids.append(id)
	var now_id := ""
	var wanted := str(decision.get("milestone", ""))
	if not wanted.is_empty() and open_ids.has(wanted):
		now_id = wanted
	elif not open_ids.is_empty():
		now_id = str(open_ids[0])
	var rows: Array = []
	for survival_value in milestones.get("survival", []):
		var survival: Dictionary = survival_value
		if _all_match(survival.get("show_when", []), context):
			var sid := str(survival.get("id", ""))
			rows.append({"id": sid, "state": "warn", "label": str(survival.get("label", "")), "step": str(survival_steps.get(sid, ""))})
	for id in done_ids.slice(maxi(0, done_ids.size() - DONE_SHOWN)):
		rows.append({"id": id, "state": "done", "label": labels[id], "step": ""})
	if not now_id.is_empty():
		rows.append({"id": now_id, "state": "now", "label": labels[now_id], "step": step_text})
	var shown_next := 0
	for id in open_ids:
		if id == now_id or shown_next >= NEXT_SHOWN:
			continue
		rows.append({"id": id, "state": "next", "label": labels[id], "step": ""})
		shown_next += 1
	return {"rows": rows, "latched": new_latched, "now_id": now_id}


static func _all_match(predicates: Variant, context: Dictionary) -> bool:
	if typeof(predicates) != TYPE_ARRAY or (predicates as Array).is_empty():
		return false
	for predicate_value in predicates:
		if typeof(predicate_value) != TYPE_DICTIONARY:
			return false
		if not CoachViewModelScript.predicate_matches(predicate_value, context):
			return false
	return true
