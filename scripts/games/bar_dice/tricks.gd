extends RefCounted

# Bar Dice cheats. A pocket die replaces any die on the felt at any time. The
# hand shake is an optional way to throw, with room to pin dice inside the cup.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Pocket := preload("res://scripts/games/cheats/pocket_dice.gd")
const POCKET := Pocket.ITEMS
const SWAP := "palmed_swap"
const PIN := "loaded_toss"
const FACE_MSEC := 340
const GRIP_MSEC := 2700
const MAX_PINS := 2
const SECOND_PIN_HEAT := 8
const CUP := Rect2(340, 146, 176, 160)
const NORA_EYES := Vector2(102, 82)
const LENS := Vector2(706, 52)


static func die_rect(index: int) -> Rect2:
	return Rect2(249 + index * 91, 226, 58, 60)


# Tess barely looks, Milo looks twice and Nell counts every pip. A table that
# has already seen something, or a second swap this hand, looks harder.
static func eyes(state: Dictionary, cup: Dictionary, run: RunState, environment: Dictionary, rival: int) -> Array:
	var alert := rival + int(state.get("eyes_alert", 0)) + int(cup.get("swaps", 0)) * 2
	if run != null:
		alert += int(run.suspicion_level() / 25.0)
	var key := "%s:%d" % [state.get("table_key", ""), int(state.get("rounds_played", 0))]
	var watchers := [Sight.dealer(str(state.dealer_name), NORA_EYES, Vector2(250, 660), 284.0, key, alert)]
	if Sight.filmed(run, environment):
		watchers.append(Sight.camera(LENS, Vector2(270, 640), 292.0, key, alert))
	return Sight.resume(watchers, cup.get("sweep", {}))


# Dice gear steadies the grip. Drink spins the wall die faster.
static func hands(game: GameModule, run: RunState) -> Dictionary:
	var hand := Pocket.hands(game, run)
	hand.face = clampi(FACE_MSEC + game._item_effect_total("bar_dice_controlled_roll_good_msec", run) / 2 - Pocket.tremble(game, run) * 5, 210, 520)
	hand.grip = GRIP_MSEC + game._item_effect_total("bar_dice_controlled_roll_meter_period_msec", run) * 4
	return hand


static func begin_shake(state: Dictionary, moving: Array, throw_number: int, now: int, hand: Dictionary) -> Dictionary:
	return {
		"started": now, "slots": moving.duplicate(), "pins": [], "face_msec": int(hand.face), "grip_msec": int(hand.grip),
		"key": "%s:%d:%d" % [state.get("table_key", ""), int(state.get("rounds_played", 0)), throw_number],
	}


# Each loose die turns through all six faces in its own fixed order, so the
# next six can be read a beat ahead.
static func order(shake: Dictionary, nth: int) -> Array:
	var faces := [1, 2, 3, 4, 5, 6]
	var stream := RngStream.new()
	stream.configure(JsonCoerce._stable_hash("%s:wall:%d" % [shake.key, nth]))
	for i in range(5, 0, -1):
		var j := stream.randi_range(0, i)
		var kept: int = faces[i]
		faces[i] = faces[j]
		faces[j] = kept
	return faces


static func turn(shake: Dictionary, now: int) -> float:
	var pins: Array = shake.pins
	var since := int(shake.started) if pins.is_empty() else int(pins[-1].at)
	return maxf(0.0, float(now - since) / float(shake.face_msec))


static func wall_face(shake: Dictionary, now: int) -> int:
	return order(shake, shake.pins.size())[int(turn(shake, now)) % 6]


static func can_pin(shake: Dictionary) -> bool:
	return not shake.is_empty() and shake.pins.size() < mini(MAX_PINS, shake.slots.size())


static func pin(shake: Dictionary, now: int) -> void:
	if can_pin(shake):
		shake.pins.append({"slot": int(shake.slots[shake.pins.size()]), "face": wall_face(shake, now), "at": now})


# How far a pinned die has slid down the cup wall. At 1 it drops back in.
static func slip(shake: Dictionary, pinned: Dictionary, now: int) -> float:
	return clampf(float(now - int(pinned.at)) / float(shake.grip_msec), 0.0, 1.0)


static func held(shake: Dictionary, now: int) -> Array:
	var kept := []
	for pinned: Dictionary in shake.get("pins", []):
		if slip(shake, pinned, now) < 1.0:
			kept.append(pinned)
	return kept


# One quiet die only draws a look. With two, the cup has almost stopped
# rattling, and light on it finds the grip.
static func judge_shake(watchers: Array, pins: Array, thrown: int) -> Dictionary:
	var verdict := Sight.judge(watchers, thrown, thrown, CUP, 0)
	if verdict.grade == Sight.CAUGHT and pins.size() < MAX_PINS:
		verdict.grade = Sight.NOTICED
	return verdict


static func normalized_shake(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or (value as Dictionary).is_empty():
		return {}
	var source: Dictionary = value
	var slots := []
	for slot in source.get("slots", []):
		if int(slot) >= 0 and int(slot) < 5 and int(slot) not in slots:
			slots.append(int(slot))
	if slots.is_empty() or not source.has("started") or str(source.get("key", "")).is_empty():
		return {}
	var shake := {
		"started": maxi(0, int(source.started)), "slots": slots, "pins": [],
		"face_msec": clampi(int(source.get("face_msec", FACE_MSEC)), 210, 520),
		"grip_msec": clampi(int(source.get("grip_msec", GRIP_MSEC)), 1000, 9000), "key": str(source.key),
	}
	for pinned in source.get("pins", []):
		if can_pin(shake) and pinned is Dictionary:
			# Read the face from the clock again. A saved face is never trusted.
			pin(shake, int(pinned.get("at", 0)))
	if source.has("thrown"):
		shake.thrown = maxi(int(source.thrown), int(shake.started))
	return shake


static func normalized_palm(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or int((value as Dictionary).get("face", 0)) not in POCKET:
		return {}
	var palm := {"face": int(value.face), "lifted": maxi(0, int(value.get("lifted", 0)))}
	if value.has("target"):
		palm.target = clampi(int(value.target), 0, 4)
		palm.released = maxi(palm.lifted, int(value.get("released", 0)))
	return palm
