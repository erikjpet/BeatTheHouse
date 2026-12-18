extends RefCounted

const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
const FULL_CHARGE_MSEC := 950
const WINDUP_MSEC := Dynamics.DROP_MSEC - 1450
const GOLD_MSEC := 165
const PERFECT_MSEC := 70
const CLOSE_MSEC := GOLD_MSEC + 160


# The first approach to the pocket lip sets the target. The table's eyes
# follow the moving ball at different times. Neither uses the chosen number.
static func plan(flight: Dictionary, table: Dictionary, run: RunState, environment: Dictionary) -> Dictionary:
	var launch: Dictionary = flight.physics.launch
	var latest := int(flight.nudge_until_msec)
	var target := clampi(int(flight.physics.get("lip_msec", Dynamics.DROP_MSEC + 520)),
		Dynamics.DROP_MSEC + GOLD_MSEC, latest - GOLD_MSEC)
	var pit := run.pit_boss_watch_status(environment) if run != null else {}
	var attention := int(table.get("dealer_catch_base", 12)) + int(table.get("dealer_profile", {}).get("late_bet_scrutiny", 10))
	var pressure := run.security_risk_bonus("cheat") if run != null else 0
	var turn := roundi(float(launch.micro) * 255.0)
	var opening := clampi(target + turn, Dynamics.DROP_MSEC + 175, latest - 175)
	var glances := []
	var dealer_away := clampi(365 - 3 * attention - 5 * pressure, 180, 340)
	glances.append({"name": "Dealer", "off": opening - dealer_away, "back": opening + dealer_away,
		"penalty": 12 + attention / 4, "period": 1510, "blind": pit.get("temporary_modifier") == "lights_out"})
	for patron in flight.presentation_patrons:
		var risk := clampi(int(patron.snitch_risk) + (50 - int(patron.rapport)) / 5, 0, 60)
		var offset := int(patron.animation_offset)
		var delay := posmod(offset, 390)
		var linger := posmod(offset * 7, 420)
		var curious := bool(patron.watching) or risk >= int(patron.snitch_threshold)
		glances.append({"name": str(patron.name), "off": opening - 170 - delay, "back": opening + 175 + linger,
			"penalty": 6 + risk / 5, "period": 1260 + posmod(offset, 310), "blind": not curious})
	return {
		"target": target, "close": latest, "glances": glances,
		"base": 3 + pressure, "pit": bool(pit.get("watched", false)),
		"pit_heat": int(pit.get("cheat_heat_bonus", 0)),
		"multiplier": run.alcohol_heat_multiplier() if run != null else 1.0,
	}


# The live quote, the release and the independent settlement replay all
# sample the same table clock. Holding longer never weakens the strike.
static func sample(schedule: Dictionary, age: int, held_msec: int) -> Dictionary:
	var power := clampf(float(held_msec) / FULL_CHARGE_MSEC, 0.0, 1.0)
	var error := age - int(schedule.target)
	var gap := absi(error)
	var grade := "early" if error < 0 else "late"
	if gap <= GOLD_MSEC:
		grade = "perfect" if gap <= PERFECT_MSEC else "good"
	var accuracy := 1.0 - smoothstep(PERFECT_MSEC, CLOSE_MSEC, float(gap))
	var eyes := []
	var witnesses := []
	var watch_heat := int(schedule.pit_heat)
	for person in schedule.glances:
		var phase := posmod(age - int(person.off), int(person.period))
		var looking := not bool(person.blind) and phase >= int(person.back) - int(person.off)
		eyes.append(looking)
		if looking:
			witnesses.append(str(person.name))
			watch_heat += int(person.penalty)
	if schedule.pit:
		witnesses.append("Pit boss")
	var raw_heat := int(schedule.base) + roundi(24.0 * power) + watch_heat + roundi(6.0 * (1.0 - accuracy))
	return {
		"power": power, "strength": lerpf(0.30, 1.62, power) * lerpf(0.43, 1.12, accuracy),
		"grade": grade, "error_msec": error, "eyes": eyes, "witnesses": witnesses,
		"heat": ceili(raw_heat * float(schedule.multiplier)), "watch_heat": watch_heat,
		"target": schedule.target, "close": schedule.close, "age": age, "held": held_msec >= 0,
	}
