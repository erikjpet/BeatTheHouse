extends RefCounted
## A nudge changes the last stop of one paid spin. The sealed action id is
## retained for existing Heat modifiers, item effects and save receipts.

const ACTION := "counterfeit"
const MISS_HEAT := 10
const SNAP_SEC := 0.42
const HOLD_SEC := 0.77


static func offer(machine: Dictionary, entry: Dictionary, effects: Dictionary, stops: Array) -> Dictionary:
	if machine.get("slot_autoplay_active", false) or entry.get("forced_by_meter", false) or entry.get("forced_by_cumquat_sandwich", false):
		return {}
	var greased: bool = int(machine.get("slot_item_state", {}).get("lucky_reel_grease_spins", 0)) > 0 or entry.get("lucky_reel_grease_forced", false)
	var half := 58 + (42 if greased else 0)
	for key in ["slot_nudge_perfect_msec_bonus", "slot_split_reel_note_perfect_msec_bonus"]:
		half += int(effects.get(key, 0))
	# Vary the windup using the reel stops without drawing another outcome.
	var pull := 1280 + posmod(hash(stops), 6) * 60
	return {"pull": pull, "half": clampi(half, 45, 165), "greased": greased}


static func open_at(spec: Dictionary, ms: int) -> bool:
	return spec.has("start") and ms >= int(spec.start) and ms < int(spec.end)


static func can_press(machine: Dictionary, ui: Dictionary) -> bool:
	var plan: Dictionary = machine.get("slot_animation_plan", {})
	var spec: Dictionary = plan.get("spring", {})
	return not spec.is_empty() and not machine.get("slot_bonus_trigger_revealed", false) \
		and str(ui.get("nudge_spin", "")) == str(machine.get("slot_animation_id", "")) \
		and not str(machine.get("slot_animation_id", "")).is_empty() \
		and open_at(spec, int(ui.get("nudge_ms", -1)))


static func sample(spec: Dictionary, ms: int) -> Dictionary:
	# Height is measured in coin radii above the brass lip. Only a complete
	# coin clears it. Two short tugs precede one catchable rise and recoil.
	var elapsed := ms - int(spec.start)
	var delta := elapsed - int(spec.pull)
	var half := int(spec.half)
	var before := float(-delta - half)
	var height := -0.6
	if before > 270:
		var u := clampf(elapsed / float(int(spec.pull) - half - 270), 0.0, 1.0)
		height = -0.65 + 0.7 * u + (0.65 + 0.16*u) * pow(sin(u*TAU), 2)
	elif before > 0:
		height = lerpf(0.05, 1.0, 1.0 - before/270.0)
	elif delta <= half:
		height = 1.0 + 0.12 * (1.0 - pow(float(delta)/half, 2))
	else:
		height = 1.0 - 1.4 * clampf(float(delta-half)/230.0, 0.0, 1.0)
	return {"type": "counterfeit", "skill_outcome": "perfect" if height >= 1.0 else "miss",
		"height": height, "early": delta < 0, "margin_msec": half - absi(delta),
		"lucky_reel_grease_active": spec.greased}


static func feedback(hit: Dictionary) -> String:
	if hit.skill_outcome == "perfect":
		return "Coin caught! Bonus unlocked."
	var timing := "Too early" if hit.early else "Too late"
	return timing + ("! Bonus lost." if hit.get("busted", false) else "! Coin slipped away.")


static func set_symbols(grid: Array, entry: Dictionary, buffalo: bool, won: bool) -> void:
	# Every tease shows the same two locked symbols and the same empty
	# socket. Preserve the extra locks needed for Buffalo's larger features.
	var symbol := "GOLD_TOKEN" if buffalo else "PINBALL"
	var row := int(grid[0].size()) / 2
	var target := int(grid.size()) / 2 + 1
	var cells: Array = []
	for x in grid.size():
		for y in grid[x].size():
			if grid[x][y] == symbol:
				grid[x][y] = "J" if buffalo else "BLANK"
	for x in range(target - 2, target + 1):
		grid[x][row] = "BLANK"
		if x < target or won:
			cells.append({"reel": x, "row": row})
	var count := 3
	if won and entry.classification in ["monster_feature", "hold_and_spin"]:
		count = 6 if entry.classification == "monster_feature" else 8
		for y in range(grid[0].size()):
			for x in range(grid.size()):
				if y != row and cells.size() < count:
					cells.append({"reel": x, "row": y})
	for cell: Dictionary in cells:
		grid[cell.reel][cell.row] = symbol
	entry["forced_placement"] = {"symbol": symbol, "cells": cells, "line_index": -1, "kind": "feature" if won else "tease"}
