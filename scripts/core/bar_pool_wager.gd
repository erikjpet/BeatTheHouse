extends RefCounted
## A visiting regular offers heads-up racks. Both players put up the agreed stake.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const RECORD := "bar_pool_cash_match"
const STEP := 5
const REGULARS := ["Red", "Mae"]


static func view(run: RunState) -> Dictionary:
	if run == null or run.is_terminal():
		return {}
	var room := run.current_environment
	if room.get("archetype_id") != "bar" or room.get("scenario_id") == "bar_pool_night":
		return {}
	var venue := str(room.get("world_node_id", room.get("id", "bar")))
	var key := "%s/%s/%s/%d" % [run.seed_text, venue, room.get("environment_visit_id", ""), int(room.get("entered_game_clock_minutes", 0))]
	var saved: Dictionary = run.narrative_flags.get(RECORD, {})
	if saved.get("visit", saved.get("key")) == key:
		return saved
	if RunState.text_to_seed(key + "/visitor") % 100 >= 40:
		return {}
	var roll := RunState.text_to_seed(key + "/terms")
	var opening := STEP * (2 + roll % 3)
	return {"key": key + "/1", "visit": key, "rack": 1, "phase": "offer", "opponent": REGULARS[roll % REGULARS.size()],
		"quote": opening, "ceiling": opening + STEP * (1 + RunState.text_to_seed(key + "/limit") % 4),
		"reply": "One rack. How much a side?", "table": {}}


static func negotiate(run: RunState, key: String, action: String, quote: int) -> bool:
	var state := view(run).duplicate()
	if state.get("key") != key or state.quote != quote:
		return false
	if action == "rematch" and state.phase in ["cash_won", "cash_lost"]:
		state.rack = int(state.rack) + 1
		state.key = "%s/%d" % [state.visit, state.rack]
		state.merge({"phase": "offer", "table": {}, "reply": "Another rack? Name your stake."}, true)
		run.narrative_flags[RECORD] = state
		return true
	if state.phase != "offer":
		return false
	match action:
		"lower":
			state.quote = maxi(STEP, quote - STEP)
			state.reply = "Five is my floor." if quote == state.quote else "Sure. $%d a side." % state.quote
		"higher":
			state.quote = mini(state.ceiling, quote + STEP)
			state.reply = "$%d is my limit." % state.quote if quote == state.quote else "I'll match $%d." % state.quote
		"accept":
			if quote > run.bankroll:
				state.reply = "Need $5 to play. Practice is free." if run.bankroll < STEP else "You've got $%d. Ask for a lower stake." % run.bankroll
			else:
				state.phase = "cash_rack"
		_:
			return false
	run.narrative_flags[RECORD] = state
	if state.phase == "cash_rack":
		run.change_bankroll(-quote, true)
		run.log_story({"type": "game", "game_id": "bar_pool", "bankroll_delta": -quote,
			"message": "Staked $%d on a rack against %s." % [quote, state.opponent]})
	return true


static func record_table(run: RunState, key: String, table: Pool) -> bool:
	var state := view(run).duplicate()
	if state.get("key") != key or state.get("phase") != "cash_rack" or not table.match_state.enabled:
		return false
	if table.match_state.winner < 0:
		state.table = table.match_checkpoint()
		run.narrative_flags[RECORD] = state
		return true
	if table.moving or table.shots == 0:
		return false
	var won := table.match_state.winner == Pool.Match.Side.PLAYER
	var stake := int(state.quote)
	state.phase = "cash_won" if won else "cash_lost"
	state.table = table.match_checkpoint()
	run.narrative_flags[RECORD] = state
	if won:
		run.change_bankroll(2 * stake)
	else:
		run.record_score_spending(stake, "bar_pool")
		run.evaluate_immediate_terminal_state()
	run.log_story({"type": "game", "game_id": "bar_pool", "bankroll_delta": 2 * stake if won else 0,
		"message": "Won the $%d pool pot." % (2 * stake) if won else "Lost $%d to %s at pool." % [stake, state.opponent]})
	return true


static func depart(run: RunState) -> void:
	var state: Dictionary = run.narrative_flags.get(RECORD, {})
	if state.get("phase") == "cash_rack":
		run.record_score_spending(int(state.quote), "bar_pool")
		run.log_story({"type": "game", "game_id": "bar_pool", "message": "Left the pool game and forfeited $%d." % state.quote})
	run.narrative_flags.erase(RECORD)
