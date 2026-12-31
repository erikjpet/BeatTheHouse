extends RefCounted

signal tip_changed(lines: Dictionary)

const EngineScript := preload("res://scripts/core/run_solver/run_solver_engine.gd")
const GoalPickerScript := preload("res://scripts/core/run_solver/goal_picker.gd")
const RuntimeObserverScript := preload("res://scripts/core/run_solver/runtime_observer.gd")
const DecisionScript := preload("res://scripts/core/run_solver/decision.gd")
const ChecklistScript := preload("res://scripts/core/crystal_ball/crystal_ball_checklist.gd")
const WordingScript := preload("res://scripts/core/crystal_ball/crystal_ball_wording.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const TicketCollection := preload("res://scripts/core/scratch_ticket_collection.gd")
const AfterTheDraw := preload("res://scripts/core/run_solver/after_the_draw_objective.gd")
const DATA_PATH := "res://data/crystal_ball/"
const SETTLEMENT_RETRY_SECONDS := 0.15

static var _data: Dictionary = {}
static var _survival_steps: Dictionary = {}

var _host: WeakRef
var _run: RunState
var _lines: Dictionary = {}
var _route_lines: Dictionary = {}
var _queued := false
var _settlement_retry_queued := false
var _stamp: Array = []
var _observer_cache: Dictionary = {}
var last_compute_usec := 0


func _init(host, run: RunState) -> void:
	_host = weakref(host)
	_run = run
	data("tips")
	data("milestones")
	if _survival_steps.is_empty():
		for row in data("milestones").get("survival", []):
			_survival_steps[row.id] = WordingScript.lines_for(DecisionScript.make("", row.intent), data("tips")).get("hud", "")


static func data(file_name: String) -> Dictionary:
	if not _data.has(file_name):
		_data[file_name] = JsonCoerceScript._copy_dict(JSON.parse_string(
			FileAccess.get_file_as_string(DATA_PATH + file_name + ".json")
		))
	return _data[file_name]


static func clock_bucket(minutes: int) -> int:
	var width := maxi(1, int(data("config").get("service", {}).get("clock_bucket_minutes", 30)))
	return floori(float(minutes) / width)


func owns(run: RunState) -> bool:
	return run == _run


func request_refresh() -> void:
	if _queued:
		return
	_queued = true
	_refresh_deferred.call_deferred()


func current() -> Dictionary:
	return _lines


func cycle_completion_path() -> bool:
	var lines := refresh_now()
	if not bool(lines.get("can_cycle", false)):
		return false
	var paths := _completion_paths(_marked_chase(_host.get_ref()))
	var current_id := str(lines.get("completion_path", ""))
	var index := paths.find_custom(func(path: Dictionary) -> bool: return _path_id(path) == current_id)
	var next_id := _path_id(paths[(index + 1) % paths.size()])
	return str(refresh_now(next_id).get("completion_path", "")) != current_id


static func _path_id(path: Dictionary) -> String:
	return str(path.get("id", path.get("goal", "")))


func _completion_paths(chase: Dictionary) -> Array:
	var paths: Array = data("config").get("completion_paths", [])
	var can_collect := _run.meta_collection_enabled_for_run() or not str(_run.narrative_flags.get("environment_real_run_start", "")).is_empty()
	var can_play_after_draw := AfterTheDraw.available(_run)
	return paths.filter(func(path: Dictionary) -> bool:
		return (can_collect or not bool(path.get("requires_collection", false))) \
			and (not chase.is_empty() or not bool(path.get("requires_chase_print", false))) \
			and (_path_id(path) != AfterTheDraw.ID or can_play_after_draw))


static func _marked_chase(host: Variant) -> Dictionary:
	return host.meta_collection_service.chase_print() if host != null and host.meta_collection_service != null else {}


static func _ending_profile(paths: Array, goal: String) -> Dictionary:
	var index := paths.find_custom(func(path: Dictionary) -> bool: return not path.has("objective") and path.get("goal") == goal)
	return paths[index] if index >= 0 else {}


func checklist_context() -> Dictionary:
	var memory := _run.crystal_ball_memory
	var progress: Dictionary = memory.get("crystal_ball", {})
	var done := {"crew_meet": false, "crew_standing": false, "crew_audit": false, "crew_camera": false, "crew_cart": false}
	done.merge(progress.get("done", {}), true)
	return {"goal": str(memory.get("goal", "")), "done": done}


func _refresh_deferred() -> void:
	_queued = false
	var host = _host.get_ref()
	if host == null or not host._crystal_ball_session_active(_run):
		return
	refresh_now()
	host.inventory_ui.render_crystal_ball_chip()


func _retry_after_settlement(host: Node) -> void:
	if _settlement_retry_queued or not host.is_inside_tree():
		return
	_settlement_retry_queued = true
	host.get_tree().create_timer(SETTLEMENT_RETRY_SECONDS, false, false, true).timeout.connect(
		_on_settlement_retry, Object.CONNECT_ONE_SHOT)


func _on_settlement_retry() -> void:
	_settlement_retry_queued = false
	request_refresh()


func refresh_now(requested_path: String = "") -> Dictionary:
	var host = _host.get_ref()
	if host == null or not host._crystal_ball_session_active(_run):
		return {}
	var surface: Array = host.inventory_ui.crystal_ball_surface_stamp()
	var carried := _run.carries_item("crystal_ball")
	if bool(surface[1]):
		_lines["carried"] = carried
		if carried and surface[0] == "GAME":
			_retry_after_settlement(host)
		return _lines
	var chase := _marked_chase(host) if carried else {}
	var paths := _completion_paths(chase)
	var path := {}
	if carried and not paths.is_empty():
		var wanted := requested_path if not requested_path.is_empty() else str(_run.crystal_ball_memory.get("completion_path", ""))
		var index := paths.find_custom(func(entry: Dictionary) -> bool: return _path_id(entry) == wanted)
		path = paths[maxi(index, 0)]
	var path_objective := str(path.get("objective", ""))
	var objective_view := RuntimeObserverScript.observe_path_objective(host, path_objective, chase)
	var observed := objective_view.duplicate()
	observed.erase("minute")
	var crew_play: Dictionary = _run.crew_heist_state.get("play", {})
	var crew_setup: Dictionary = _run.crew_heist_state.get("setup", {})
	var in_room: bool = carried and surface[0] in ["ENVIRONMENT", "RESULT"] and not surface[3] \
		and not surface[4] and surface[5] == "" and surface[6].is_empty()
	var awaiting_layout: bool = in_room and not host.environment_canvas.get_rect().has_area()
	var room_tips: Dictionary = host.environment_canvas.room_free_tips if in_room and not awaiting_layout else {}
	var stamp := [
		_run.bankroll, _run.grand_casino_chips, hash(_run.debt), _run.suspicion_level(),
		floori(float(_run.drunk_level) / 10.0), _run.inventory_presentation_revision(),
		str(_run.current_environment.get("id", "")), _run.current_world_node_id(),
		clock_bucket(_run.game_clock_minutes), surface, awaiting_layout, room_tips,
		_run.narrative_flags.get("grand_casino_invite", false),
		hash(_run.narrative_flags.get("tutorial_lessons_completed", {})), _path_id(path),
		_run.narrative_flags.get("grand_casino_showdown_pending", false),
		_run.narrative_flags.get("grand_casino_showdown_active", false),
		_run.narrative_flags.get("grand_casino_players_card_ineligible", false),
		_run.narrative_flags.get("grand_casino_cheat_evidence", false),
		_run.narrative_flags.get("grand_casino_watched_cheat_evidence", false),
		hash(observed),
		_run.narrative_flags.get("grand_casino_showdown_step", ""),
		hash(_run.narrative_flags.get(RunState.GrandCasinoShowdownModelScript.TIMING_FLAG, {})),
		_run.narrative_flags.get("grand_casino_players_card_awarded_tier", ""),
		_run.narrative_flags.get("grand_casino_players_card_ready_to_claim", false),
		_run.crew_heist_state.get("status", ""),
		crew_play.get("round", 0), hash(crew_play.get("decisions", {})),
		crew_setup.get("schedule", false), crew_setup.get("swap_cart", false),
		_run.active_delivery_run.get("run_id", ""),
	]
	if stamp == _stamp:
		return _lines
	_stamp = stamp
	# The first synchronous read can precede layout, when no objects are clickable yet.
	if awaiting_layout:
		_retry_after_settlement(host)
	_lines["carried"] = carried
	var started := Time.get_ticks_usec() if OS.is_debug_build() else 0
	# Read the installed presentation and retain pieces with their own revisions.
	var view := RuntimeObserverScript.build(host, _observer_cache, true)
	if not objective_view.is_empty():
		view[path_objective] = objective_view
	var load_piece := func(piece: String) -> Dictionary:
		return RuntimeObserverScript.advice_piece(host, _observer_cache, piece)
	var preferred_goal := str(path.get("goal", ""))
	var locked_goal := GoalPickerScript.locked_goal(view.get("run", {}))
	var advice := EngineScript.advise_path(view, _run.crystal_ball_memory, path, load_piece)
	var decision: Dictionary = advice.get("decision", {})
	var memory: Dictionary = advice.get("memory", {})
	var goal := str(advice.get("goal", ""))
	var objective := str(advice.get("objective", ""))
	var acquired := bool(advice.get("objective_complete", false))
	var paused := bool(advice.get("objective_paused", false))
	var follows_path := objective == path_objective and (not objective.is_empty() or goal == preferred_goal)
	if follows_path and locked_goal.is_empty() and not requested_path.is_empty():
		memory["completion_path"] = _path_id(path)
	_run.crystal_ball_memory = memory
	var can_cycle := carried and locked_goal.is_empty() and paths.size() > 1
	if carried and not follows_path:
		path = _ending_profile(paths, goal)
	var path_id := _path_id(path)
	var prior_goal := str(_lines.get("goal", ""))
	var advice_changed := path_id != str(_lines.get("completion_path", "")) or goal != prior_goal
	var chase_slot := str(chase.get("slot", "")) if objective == "scratch_chase" else ""
	advice_changed = advice_changed or acquired != bool(_lines.get("objective_complete", false)) \
		or paused != bool(_lines.get("objective_paused", false)) or chase_slot != str(_lines.get("chase_slot", ""))
	if DecisionScript.is_housekeeping(decision) and _lines.has("step_hud") and not advice_changed:
		if _lines.has("room_tip") and not room_tips.values().has(_lines.room_tip):
			_lines = _route_lines
			# Returning from an optional tip is not a new step or a new road.
			_lines["just_done"] = []
			_lines["route_change"] = {}
			_lines["carried"] = carried
			_lines["can_cycle"] = can_cycle
			tip_changed.emit(_lines)
			return _lines
		_lines["can_cycle"] = can_cycle
		return _lines
	var context := {"run": view["checklist_run"], "ball": checklist_context()}
	var wording := WordingScript.lines_for(decision, data("tips"))
	var progress: Dictionary = memory.get("crystal_ball", {})
	var latched: Dictionary = progress.get("done", {})
	var milestones := data("milestones")
	var checklist_goal := goal
	var playstyle := str(path.get("playstyle", ""))
	if advice.has("objective_progress"):
		checklist_goal = objective
		for id: String in advice["objective_progress"]:
			if bool(advice["objective_progress"][id]):
				latched[id] = true
			else:
				latched.erase(id)
		if acquired:
			playstyle = str(path.get("finish_playstyle", playstyle))
	elif not objective.is_empty() and milestones.has(objective):
		checklist_goal = objective
		var rows: Array = milestones[objective]
		var acquisition_id := str(rows[0]["id"])
		if acquired:
			latched[acquisition_id] = true
		else:
			latched.erase(acquisition_id)
		if acquired or paused:
			var ending_rows: Array = milestones.get(goal, [])
			var route_rows := (rows.slice(0, 1) + ending_rows + rows.slice(1)) if acquired else ending_rows
			milestones = milestones.merged({objective: route_rows}, true)
			var style_key := "finish_playstyle" if acquired else "pause_playstyle"
			playstyle = str(path.get(style_key, playstyle)).replace("{ending}", str(_ending_profile(paths, goal).get("title", goal)))
	if not chase_slot.is_empty():
		var name := str(TicketCollection.Series.definition(chase["type_id"]).get("display_name", ""))
		var variant := "%s · %s %s" % [name, chase["edition"], "foil" if chase["foil"] else "standard"]
		playstyle = playstyle.replace("{target}", variant)
	var checklist := ChecklistScript.build(milestones, checklist_goal, context, decision, wording.hud, latched, _survival_steps)
	var just_done: Array[String] = []
	for row: Dictionary in milestones.get(checklist_goal, []):
		if row.id in checklist.newly_done:
			just_done.append(row.label)
	var path_title := str(path.get("title", ""))
	var route_change := {}
	if not prior_goal.is_empty() and prior_goal != goal:
		route_change = {"title": path_title, "reason": _route_change_reason(view)}
	progress["done"] = checklist.latched
	memory["crystal_ball"] = progress
	var prior := _lines
	_route_lines = {
		"goal": goal, "intent": wording.intent, "milestone": str(decision.get("milestone", "")),
		"step_hud": wording.hud, "ball": wording.ball, "teller": wording.teller, "cookie": wording.cookie,
		"rows": checklist.rows, "carried": _lines.carried,
		"scores": advice.get("scores", {}), "command": DecisionScript.command_of(decision),
		"completion_path": path_id, "path_title": path_title,
		"just_done": just_done, "route_change": route_change,
		"playstyle": playstyle, "can_cycle": can_cycle, "objective": objective, "objective_complete": acquired,
		"objective_paused": paused, "chase_slot": chase_slot,
	}
	_lines = _route_lines
	if wording.intent == "travel_to" and locked_goal.is_empty() and not room_tips.is_empty() \
			and not checklist.now_id.is_empty() and checklist.rows[0].state != "warn":
		_lines = _with_room_tip(_route_lines, room_tips, view.clickable.canvas_objects, goal)
	if started > 0:
		last_compute_usec = Time.get_ticks_usec() - started
	if advice_changed or _lines.rows != prior.get("rows", []) or _lines.step_hud != prior.get("step_hud", ""):
		tip_changed.emit(_lines)
	return _lines


func _route_change_reason(view: Dictionary) -> String:
	if bool(_run.narrative_flags.get("grand_casino_players_card_ineligible", false)):
		return "Linda closed your card after the cheat evidence."
	match GoalPickerScript.locked_goal(view.run):
		GoalPickerScript.ROURKE:
			return "Rourke has noticed you."
		GoalPickerScript.CREW:
			return "The Crew job is set."
	return ""


# Only the HUD gets the detour. Keep the destination in the orb, active row
# and solver memory so leaving immediately remains a valid way forward.
static func _with_room_tip(route: Dictionary, tips: Dictionary, objects: Array, goal: String) -> Dictionary:
	var best := {}
	for object: Dictionary in objects:
		var tip: Dictionary = tips.get(object.semantic_id, {})
		if tip.is_empty() or not object.enabled or not object.rendered:
			continue
		if goal == GoalPickerScript.ROURKE and tip.get("cools_heat", false):
			continue
		if int(tip.score) > int(best.get("score", 0)):
			best = tip
	if best.is_empty():
		return route
	var rows: Array = route.rows.duplicate()
	var active := rows.find_custom(func(row: Dictionary) -> bool: return row.state == "now")
	rows.insert(active + 1, {"id": best.id, "state": "optional", "label": "Optional · " + str(best.hud).trim_suffix("."), "step": best.reason})
	return route.merged({"step_hud": best.hud, "room_tip": best, "rows": rows}, true)
