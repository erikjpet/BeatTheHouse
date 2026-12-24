extends RefCounted

# Two ways to help the claw. The service relay holds the grip at full power
# until its breaker gives out. A lean on the cabinet slides every prize toward
# the chute until the tilt alarm goes. One camera films both spots.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const Motion := preload("res://scripts/games/claw_machine/claw_motion.gd")
const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const RELAY_HEAT := 16
const LEAN_HEAT := 6
const LENS := Vector2(431, 26)
const RELAY := Rect2(242, 401, 80, 32)
# Where a shoulder meets the cabinet.
const SHOULDER := Rect2(4, 366, 92, 68)
const FOOT := 436.0
const COOLING := 0.45
const HUM_MSEC := 620
const LEANS := 3
const BUMP_MSEC := 140
const RED_MSEC := 1050
const ALARM_MSEC := 1350
const EVIDENCE_MSEC := 140
const LOW := Vector2(0.65, 0.65)
const HIGH := Vector2(10.35, 5.35)


static func eyes(run: RunState, env: Dictionary, m: Dictionary) -> Array:
	var alert := 2 * int(m.get("watch", 0))
	if run != null and bool(run.pit_boss_watch_status(env).get("watched", false)):
		alert += 2
	return Sight.resume([Sight.camera(LENS, Vector2(34, 376), FOOT, "claw:%d" % int(m.seed), alert)], m.get("sight", {}))


# A caught hand keeps the camera on this cabinet for two plays.
static func set_watch(run: RunState, env: Dictionary, m: Dictionary, plays: int, now: int) -> void:
	var before := eyes(run, env, m)
	m.watch = plays
	m.sight = Sight.carry(before, eyes(run, env, m), now)


# --- Hold the relay ---

static func relay(m: Dictionary) -> Dictionary:
	return m.get("relay", {})


# Heavy prizes and long trips draw more power, so the breaker fills sooner.
static func capacity(m: Dictionary, weight: int) -> int:
	var prize: Dictionary = m.stock[int(m.held)]
	var trip := absf(float(prize.x) - Variants.home(m).x) + absf(5.0 - float(prize.y))
	return clampi(roundi(3150.0 - 62.0 * trip - 9.0 * (90 - weight)), 1700, 3150)


static func load_at(m: Dictionary, now: int) -> float:
	var held := relay(m)
	var level := 0.0
	var last := 0
	for hold: Array in held.get("path", []):
		if int(hold[0]) > now:
			break
		if last > 0:
			level = maxf(0.0, level - (int(hold[0]) - last) * COOLING / float(held.limit))
		last = now if int(hold[1]) < 0 else mini(now, int(hold[1]))
		level += (last - int(hold[0])) / float(held.limit)
	return maxf(0.0, level - maxi(0, now - last) * COOLING / float(held.limit)) if last > 0 else 0.0


static func trips_at(m: Dictionary) -> int:
	if not Motion.relay_on(m):
		return -1
	var start := int(relay(m).path.back()[0])
	return start + ceili((1.0 - load_at(m, start)) * int(relay(m).limit))


# The prize is in the fingers and has not started to fall.
static func gripped(m: Dictionary, now: int) -> bool:
	if int(m.get("held", -1)) < 0 or m.phase not in ["lift", "carry"]:
		return false
	var flight := Motion.phase_progress(m, now)
	if flight < Motion.CONTACT and m.phase == "lift":
		return false
	if Motion.relay_on(m):
		return true
	if Motion.slips(m) and flight >= Motion.weak_point(m):
		return false
	return m.phase == "lift" or flight < Motion.ARRIVED


static func over_chute(m: Dictionary, now: int) -> bool:
	return m.phase == "carry" and now >= Motion.moment(m, Motion.ARRIVED)


static func close(m: Dictionary, now: int, weight: int) -> void:
	var held := relay(m)
	if held.is_empty():
		held = {"path": [], "limit": capacity(m, weight), "heat": 0, "caught": false}
		m.relay = held
	held.path.append([now, -1])


# Opening it over the chute lets the prize drop from there.
static func open(m: Dictionary, now: int) -> void:
	if m.phase == "carry":
		if Motion.weak_point(m) >= 0.0 and not Motion.slips(m) and now >= Motion.moment(m, Motion.weak_point(m)):
			m.carry_roll = 0
		if over_chute(m, now):
			var trip := int(m.due) - int(m.started)
			m.due = now + roundi((1.0 - Motion.ARRIVED) * trip)
			m.started = int(m.due) - trip
	relay(m).path.back()[1] = now


# A dead breaker drops the prize where it hangs, or down the chute.
static func trip(m: Dictionary, now: int) -> void:
	var flight := Motion.phase_progress(m, now)
	var delivered := over_chute(m, now)
	open(m, now)
	relay(m).dead = now
	if not delivered:
		m.drop_at = clampf(flight, Motion.CONTACT, 0.9) if m.phase == "lift" else minf(flight, 0.8)


# The first moment the laser crossed the relay with a hand on it, or -1.
static func relay_seen(m: Dictionary, watchers: Array, now: int) -> int:
	if not Motion.relay_on(m) or relay(m).caught:
		return -1
	for moment in range(int(relay(m).path.back()[0]) + 60, now + 1, 40):
		if Sight.watching(watchers, moment, RELAY):
			return moment
	return -1


# --- Rock the tray ---

static func leaning(m: Dictionary) -> bool:
	return m.has("lean_at")


# Prizes stick, then run. Heavy ones trail behind.
static func slide(msec: int) -> float:
	return 1.05 * pow(clampi(msec, 0, ALARM_MSEC) / 1000.0, 1.5)


static func tilt(msec: int) -> float:
	return smoothstep(0.0, 620.0, float(msec))


static func downhill(m: Dictionary) -> float:
	return -1.0 if Variants.home(m) == Variants.LEFT else 1.0


# The claw hangs plumb, so it drifts across the leaning tray.
static func hang(m: Dictionary, now: int) -> float:
	return 0.6 * downhill(m) * tilt(now - int(m.lean_at)) if leaning(m) else 0.0


# x and y on the bed after the cabinet has leaned for this long.
static func slid(m: Dictionary, prize: Dictionary, msec: int) -> Vector2:
	var grain := 0.84 + 0.05 * posmod(hash(str(prize.item)), 7)
	return (Variants.pose(m, prize, int(m.lean_at) + msec) + Vector2(0.92 * downhill(m), 0.42) * slide(msec) * grain).clamp(LOW, HIGH)


# Where the lean leaves a prize. Turntable prizes keep riding the wheel.
static func settle(m: Dictionary, prize: Dictionary, at: Vector2, now: int) -> void:
	prize.x = at.x
	prize.y = at.y
	prize.erase("orbit")
	prize.erase("radius")
	if m.get("variant", "") == Variants.ORBIT and m.has("orbit_layout"):
		var local := (at - Variants.CENTER) / Variants.RADIUS
		if local.length() <= 1.0:
			prize.orbit = local.angle() - Variants.angle(m, now)
			prize.radius = local.length()


# --- Sound ---

static func beat(m: Dictionary, now: int) -> Dictionary:
	var fx: Dictionary = m.get("cheat_fx", {})
	if Motion.relay_on(m):
		var on := int(relay(m).path.back()[0])
		if fx.is_empty() or int(fx.at) < on or now - int(fx.at) > 500:
			return Sleight.beat("relay:%d:%d" % [on, (now - on) / HUM_MSEC], "cheat_relay")
	if leaning(m):
		var held := now - int(m.lean_at)
		return Sleight.beat("lean:%d:%d" % [int(m.lean_at), held / 210], "cheat_glitch" if held >= RED_MSEC else "cheat_tick" if held >= 210 else "cheat_lift")
	return Sleight.beat("claw:%d" % int(fx.at), str(fx.cue)) if not fx.is_empty() else {}
