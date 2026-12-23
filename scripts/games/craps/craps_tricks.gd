extends RefCounted

# Craps cheats. A pocket die replaces one of the pair before the throw. A slide
# shot keeps one die flat on the felt while the other tumbles.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Pocket := preload("res://scripts/games/cheats/pocket_dice.gd")
const Motion := preload("res://scripts/games/craps/craps_shooter_motion.gd")
const SWAP := "dice_switching"
const SLIDE := "dice_setting"
const ROCK_MSEC := 1500
const FLAT := 0.32
const LOOSE := 0.66
const REACH_MSEC := 300
const HAND := Rect2(Motion.PLAYER_HAND - Vector2(38, 26), Vector2(76, 52))
const STICK_EYES := Vector2(343, 84)
const LENS := Vector2(655, 64)
const SESSION_KEYS := ["craps_palm", "craps_slide", "craps_verdict", "craps_swap_fx", "craps_sweep", "cheat_beat"]


static func eyes(table: Dictionary, ui: Dictionary, run: RunState, environment: Dictionary) -> Array:
	var alert := int(table.get("eyes_alert", 0)) + (2 if not gaff(table).is_empty() else 0)
	if run != null:
		alert += int(run.suspicion_level() / 25.0)
	var key := "%s:%d" % [table.get("table_name", "craps"), int(table.get("roll_count", 0))]
	var watchers := [Sight.dealer(str(table.get("dealer_name", "The stick")), STICK_EYES, Vector2(66, 560), 352.0, key, alert)]
	if Sight.filmed(run, environment):
		watchers.append(Sight.camera(LENS, Vector2(82, 470), 360.0, key, alert))
	return Sight.resume(watchers, ui.get("craps_sweep", {}))


static func gaff(table: Dictionary) -> Dictionary:
	var held: Variant = table.get("gaff", {})
	if held is not Dictionary or int(held.get("face", 0)) not in Pocket.ITEMS:
		return {}
	return {"face": int(held.face), "throws": clampi(int(held.get("throws", 1)), 1, 2)}


# The die rocks in the fingers. Zero is flat.
static func rock(slide: Dictionary, now: int) -> float:
	return sin(TAU * float(now - int(slide.started)) / float(slide.period))


# Let go flat and out of the light and the die keeps its face. A wobble rattles
# and draws a look. A bad angle flips it.
static func judge_slide(watchers: Array, slide: Dictionary, now: int) -> Dictionary:
	var tilt := absf(rock(slide, now))
	var verdict := Sight.judge(watchers, now, now + REACH_MSEC, HAND, 0)
	var flat := float(slide.flat)
	verdict.held = verdict.grade != Sight.CAUGHT and tilt <= flat + LOOSE - FLAT
	if verdict.grade == Sight.CLEAN and tilt > flat:
		verdict.grade = Sight.NOTICED
		verdict.by = "The stick" if verdict.held else "Everyone"
	return verdict


static func begin_slide(game: GameModule, run: RunState, face: int, now: int) -> Dictionary:
	var drunk := Pocket.tremble(game, run)
	# The street circle and the Crew's practice rig both teach a steadier hand.
	var taught := 0.08 if run != null and bool(run.narrative_flags.get("craps_setting_trained", false)) else 0.0
	return {
		"face": clampi(face, 1, 6), "started": now, "period": clampi(ROCK_MSEC - drunk * 14 + game._item_effect_total("bar_dice_controlled_roll_meter_period_msec", run) * 2, 700, 2200),
		"flat": clampf(FLAT + taught + game._item_effect_total("bar_dice_controlled_roll_good_msec", run) * 0.0016 - drunk * 0.004, 0.16, 0.6),
	}


static func normalized_slide(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or not (value as Dictionary).has("started"):
		return {}
	var slide := {
		"face": clampi(int(value.get("face", 6)), 1, 6), "started": maxi(0, int(value.started)),
		"period": clampi(int(value.get("period", ROCK_MSEC)), 700, 2200), "flat": clampf(float(value.get("flat", FLAT)), 0.16, 0.6),
	}
	if value.has("released"):
		slide.released = maxi(slide.started, int(value.released))
	return slide


static func normalized_palm(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or int((value as Dictionary).get("face", 0)) not in Pocket.ITEMS:
		return {}
	var palm := {"face": int(value.face)}
	if value.has("released"):
		palm.released = maxi(0, int(value.released))
	return palm


# Faces this throw cannot miss. Zero leaves the die to chance.
