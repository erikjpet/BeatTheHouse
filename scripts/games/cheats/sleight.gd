extends RefCounted

# Settles one hands-on cheat for any table. The game decides what changed; this
# charges the Heat the player was shown and reports what the room saw.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Cabinet := preload("res://scripts/games/cabinet_room_source.gd")
const SCORES := Sight.GRADES
const SHARE := {Sight.CLEAN: 1.0, Sight.NOTICED: 1.5, Sight.CAUGHT: 2.0}


# Heat for one grade before alcohol. Buttons quote the clean price. The pit only
# adds its share when somebody saw the move.
static func raw_heat(game: GameModule, run: RunState, environment: Dictionary, base: int, grade: String = Sight.CLEAN) -> int:
	var heat := ceili(maxi(1, base) * float(SHARE.get(grade, 1.0)))
	if run == null:
		return heat
	heat += game._item_effect_total("cheat_suspicion_delta", run)
	if grade != Sight.CLEAN:
		var pit := run.pit_boss_watch_status(environment)
		heat += run.security_risk_bonus("cheat") + (int(pit.get("cheat_heat_bonus", 0)) if pit.get("active", false) else 0)
	return maxi(1, heat)


static func quote(game: GameModule, run: RunState, environment: Dictionary, base: int) -> int:
	var heat := raw_heat(game, run, environment, base)
	return run.alcohol_adjusted_suspicion_delta(heat) if run != null else heat


# Builds the result of a move made in the middle of a hand. It never settles the
# wager, so the hand carries on and no round is counted. `extra` may add
# inventory_remove, inventory_add, bankroll_delta, ended and story fields.
static func result(game: GameModule, run: RunState, environment: Dictionary, action_id: String, stake: int, base: int, verdict: Dictionary, message: String, extra: Dictionary = {}) -> Dictionary:
	var grade := str(verdict.get("grade", Sight.CLEAN))
	var raw := raw_heat(game, run, environment, base, grade) if base > 0 else 0
	var heat := run.alcohol_adjusted_suspicion_delta(raw) if raw > 0 else 0
	var pressure := run.security_action_pressure("cheat", maxi(1, stake), run.suspicion_level() + heat) if heat > 0 else {}
	var pit := run.pit_boss_watch_status(environment)
	var money := int(extra.get("bankroll_delta", 0)) + int(pressure.get("bankroll_delta", 0))
	var security := str(pressure.get("message", ""))
	var text := message
	if heat > 0:
		text += " Heat +%d." % heat
	if not security.is_empty():
		text += " " + security
	var currency := GameModule.presentation_currency_for_game(run, game.get_id(), environment)
	var facts := {
		"game_id": game.get_id(), "action_id": action_id, "action_kind": "cheat",
		"environment_id": environment.get("id", ""),
		"skill_outcome": "%s_%s" % [action_id, grade], "skill_grade": str(Sight.GRADES.get(grade, "perfect")),
		"skill_accuracy": {Sight.CLEAN: 100, Sight.NOTICED: 60, Sight.CAUGHT: 0}.get(grade, 100),
		"seen_by": str(verdict.get("by", "")), "bankroll_delta": money, "suspicion_delta": heat, "base_suspicion_delta": raw,
	}
	var story := {
		"type": "game_action", "won": false, "currency": currency, "currency_delta": money,
		"pit_boss_watched": bool(pit.get("watched", false)), "security_message": security,
		"skill_security_pressure_checked": true,
	}
	story.merge(facts)
	story.merge(extra.get("story", {}), true)
	var deltas := GameModule.empty_result_deltas()
	deltas.bankroll_delta = money
	deltas.suspicion_delta = heat
	deltas.inventory_remove = extra.get("inventory_remove", [])
	deltas.inventory_add = extra.get("inventory_add", [])
	deltas.story_log = [story]
	deltas.messages = [text]
	deltas.ended = bool(pressure.get("ended", false)) or bool(extra.get("ended", false))
	var payload := {
		"ok": true, "type": "game_action", "source_id": game.get_id(), "stake": stake,
		"deltas": deltas, "won": false, "environment_archetype_id": environment.get("archetype_id", ""),
		"message": text, "security_message": security, "pit_boss_watched": story.pit_boss_watched,
		"pit_boss_heat_bonus": int(pit.get("cheat_heat_bonus", 0)) if pit.get("active", false) else 0,
		"skill_security_pressure_checked": true, "skill_story_context": facts.duplicate(true),
	}
	payload.merge(facts)
	var settled := GameModule.build_action_result(payload)
	settled.continues_paid_attempt = true
	settled.cheat_grade = grade
	GameModule.normalize_skill_cheat_contract(settled, settled)
	# A room can hold several of one machine. The result belongs to this one.
	return game._cabinet_result(settled, environment) if game is Cabinet else settled


# What the table shows and the speakers play for a finished move.
static func show_verdict(verdict: Dictionary, result: Dictionary, cue: String = "") -> Dictionary:
	var shown := verdict.duplicate()
	shown.heat = int(result.get("suspicion_delta", 0))
	shown.cue = "cheat_" + str(verdict.get("grade", Sight.CLEAN)) if cue.is_empty() else cue
	return shown


# A one-shot sound for the surface. The player plays each id once.
static func beat(id: String, cue: String) -> Dictionary:
	return {"id": id, "cue": cue}
