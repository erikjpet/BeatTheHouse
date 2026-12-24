extends RefCounted

# A camera watches the front of the pusher. The nudge itself never changes. The
# laser only decides what a nudge costs in Heat.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const LENS := Vector2(836, 64)
const SILL := 345.0
# Where the palm lands, just above the button.
const PALM := Rect2(775, 330, 70, 16)
const EVIDENCE_MSEC := 170
const SEEN_HEAT := 3


static func eyes(run: RunState, environment: Dictionary, machine: Dictionary) -> Array:
	if run == null or run.challenge_cheat_actions_disabled() or bool(machine.get("locked_down", false)):
		return []
	var alert := 3 if bool(machine.get("staff_watch_memory", false)) or bool(run.pit_boss_watch_status(environment).get("watched", false)) else 0
	return [Sight.camera(LENS, Vector2(330, 812), SILL, "coin_pusher:%s" % environment.get("id", ""), alert)]


static func judge(watchers: Array, now: int, alarmed: bool) -> Dictionary:
	if alarmed:
		return {"grade": Sight.CAUGHT, "by": "The whole room", "at": now}
	return Sight.judge(watchers, now, now, PALM, EVIDENCE_MSEC).merged({"at": now}, true)


# Heat on top of the usual nudge. A harder hit looks worse on film.
static func extra_heat(verdict: Dictionary, effort: int) -> int:
	return {Sight.CAUGHT: SEEN_HEAT * effort, Sight.NOTICED: ceili(SEEN_HEAT * effort * 0.5)}.get(verdict.grade, 0)


static func beat(fx: Dictionary) -> Dictionary:
	return {} if fx.is_empty() or fx.grade == Sight.CLEAN else Sleight.beat("nudge:%d" % int(fx.at), "cheat_" + str(fx.grade))


static func draw(s, state: Dictionary, now: int) -> void:
	var watchers: Array = state.get("eyes", [])
	if not watchers.is_empty():
		var seen := Sight.watching(watchers, now, PALM)
		var paint: Color = Sight.PAINT[Sight.CAUGHT if seen else Sight.CLEAN]
		s.draw_line(Vector2(PALM.position.x, SILL), Vector2(PALM.end.x, SILL), Color(paint, 0.35), 8.0)
		s.draw_line(Vector2(PALM.position.x, SILL), Vector2(PALM.end.x, SILL), paint, 3.0)
		for x: float in [PALM.position.x, PALM.end.x]:
			s.draw_line(Vector2(x, SILL), Vector2(x, SILL - 9), paint, 3.0)
		Sight.draw(s, watchers, now, 0.72)
	var fx: Dictionary = state.get("nudge_fx", {})
	if not fx.is_empty():
		Sight.stamp(s, fx, Vector2(450, 196), now - int(fx.at), 28)
