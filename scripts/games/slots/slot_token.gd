extends RefCounted
## The coin crosses the pin once per half swing. Keep the original token
## action and cooldown keys so saves and sealed wagers still agree.

const ACTION := "counterfeit"
const RELOAD := 8
const MISS_HEAT := 10
const CONTACT_SEC := 0.075
const RELEASE_SEC := 0.40


static func available(machine: Dictionary) -> bool:
	return int(machine.get("token_cooldown", 0)) == 0 \
		and not bool(machine.get("slot_autoplay_active", false)) \
		and int(machine.get("free_spins", 0)) == 0 \
		and not SlotMachineState.active_bonus_incomplete(machine)


static func timing(machine: Dictionary, effects: Dictionary) -> Dictionary:
	var items: Dictionary = machine.get("slot_item_state", {})
	var greased := int(items.get("lucky_reel_grease_spins", 0)) > 0
	var gold := 60 + int(effects.get("slot_nudge_perfect_msec_bonus", 0)) + int(effects.get("slot_split_reel_note_perfect_msec_bonus", 0))
	var blue := 70 + int(effects.get("slot_nudge_close_msec_bonus", 0)) + int(effects.get("slot_split_reel_note_close_msec_bonus", 0))
	var count := int(machine.get("spin_count", 0))
	var period := 1360 - 40 * posmod(count + int(machine.get("reel_count", 3)), 5)
	var started := int(machine.get("nudge_armed_msec", 0))
	return {
		"period": period, "gold": clampi(gold + (42 if greased else 0), 48, 170),
		"blue": clampi(blue, 45, 160), "greased": greased,
		"offset": period / 2 - started,
	}


static func distance_msec(spec: Dictionary, clock_msec: int) -> int:
	var half := int(spec.period) / 2
	return posmod(clock_msec + int(spec.offset) + half, int(spec.period)) - half


static func grade(spec: Dictionary, clock_msec: int) -> Dictionary:
	var delta := distance_msec(spec, clock_msec)
	var margin := int(spec.gold) - absi(delta)
	var outcome := "perfect" if margin >= 0 else "close" if margin >= -int(spec.blue) else "miss"
	var radians_per_ms := PI / float(spec.period)
	# Project the actual time windows onto the face of the coin, including gear.
	return {"type": "counterfeit", "skill_outcome": outcome, "margin_msec": margin,
		"early": delta < 0, "position": -sin((clock_msec + int(spec.offset)) * radians_per_ms),
		"center": sin(int(spec.gold) * radians_per_ms),
		"rim": sin((int(spec.gold) + int(spec.blue)) * radians_per_ms),
		"lucky_reel_grease_active": spec.greased}


static func disarm(machine: Dictionary) -> void:
	machine.erase("token_armed")
	machine.erase("nudge_armed_msec")


static func feedback(hit: Dictionary) -> String:
	var side := "Early" if hit.early else "Late"
	match hit.skill_outcome:
		"perfect": return "Bullseye! Bonus unlocked."
		"close": return "%s rim hit. Bet returned." % side
		_: return "Too %s. Extra heat." % side.to_lower()
