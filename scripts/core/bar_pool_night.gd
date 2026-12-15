extends RefCounted
## The Bar owns one single-elimination bracket per opening. The table alone
## reports match results; room visits and UI buttons cannot award a win.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const Wager := preload("res://scripts/core/bar_pool_wager.gd")
const SCENARIO := "bar_pool_night"
const TROPHY := "champ_trophy"
const BOOK := "pool_night_brackets"


static func playing(phase: String) -> bool:
	return phase in ["semifinal", "final", "cash_rack"]


static func table_view(run: RunState) -> Dictionary:
	var bracket := view(run)
	return Wager.view(run) if bracket.is_empty() else bracket


static func opponent(state: Dictionary) -> String:
	if state.has("opponent"):
		return str(state.opponent)
	match str(state.get("phase", "")):
		"open", "semifinal", "lost_semifinal": return "Dot"
		"final_call", "final", "champion", "lost_final": return str(state.finalist)
	return ""


static func view(run: RunState) -> Dictionary:
	if run == null or run.is_terminal():
		return {}
	var room := run.current_environment
	if room.get("archetype_id") != "bar" or room.get("scenario_id") != SCENARIO:
		return {}
	var venue := str(room.get("world_node_id", room.get("id", "bar")))
	var opening := str(room.get("environment_situation_cycle_id", ""))
	if opening.is_empty():
		opening = str(room.get("environment_visit_id", room.get("entered_game_clock_minutes", 0)))
	var key := "%s/%s/%s" % [run.seed_text, venue, opening]
	var book: Dictionary = run.narrative_flags.get(BOOK, {})
	var record: Dictionary = book.get(venue, {})
	if record.get("key") == key:
		return record
	# The other semifinal is drawn from this bracket's seed. Looking at the
	# board consumes no run RNG, and Continue always shows the same opponent.
	return {"key": key, "venue": venue, "phase": "open", "invited": false,
		"finalist": "Red" if RunState.text_to_seed(key + "/other-semifinal") % 2 == 0 else "Mae",
		"table": {}}


static func invite_event_id(key: String) -> String:
	return "pool_night_" + key.sha256_text().left(16)


static func mark_invited(run: RunState, key: String) -> void:
	var state := view(run)
	if state.get("key") == key and not state.invited:
		_store(run, state, {"invited": true})


static func enter_round(run: RunState, key: String, from_phase: String) -> bool:
	var state := view(run)
	if state.get("key") != key or state.phase != from_phase or from_phase not in ["open", "final_call"]:
		return false
	_store(run, state, {"phase": "semifinal" if from_phase == "open" else "final", "invited": true, "table": {}})
	return true


static func record_table(run: RunState, key: String, round_name: String, table: Pool) -> bool:
	var state := view(run)
	if state.get("key") != key or state.phase != round_name or not playing(round_name) or not table.match_state.enabled:
		return false
	var winner := table.match_state.winner
	if winner < 0:
		_store(run, state, {"table": table.match_checkpoint()})
		return true
	if table.moving or table.shots == 0:
		return false
	var next := "lost_" + round_name
	if winner == Pool.Match.Side.PLAYER:
		next = "final_call" if round_name == "semifinal" else "champion"
	_store(run, state, {"phase": next, "table": table.match_checkpoint()})
	if next == "champion" and not run.carries_item(TROPHY):
		run.narrative_flags["champ_trophy_earned_minute"] = run.game_clock_minutes
		run.add_item(TROPHY)
	return true


static func _store(run: RunState, state: Dictionary, changes: Dictionary) -> void:
	var record := state.duplicate()
	record.merge(changes, true)
	var book: Dictionary = run.narrative_flags.get(BOOK, {}).duplicate()
	book[record.venue] = record
	run.narrative_flags[BOOK] = book
