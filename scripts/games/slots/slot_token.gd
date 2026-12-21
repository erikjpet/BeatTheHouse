extends RefCounted
## A nudge changes the last stop of one paid spin. The sealed action id is
## retained for existing Heat modifiers, item effects and save receipts.

const ACTION := "counterfeit"
const MISS_HEAT := 10
const SNAP_SEC := 0.25
const SETTLE_SEC := 0.16
const RESULT_HOLD_SEC := 0.31
const EARLY_MSEC := 35
const REACTION_MSEC := 245
const SLIP_MSEC := 90


static func offer(machine: Dictionary, entry: Dictionary, effects: Dictionary, stops: Array) -> Dictionary:
	if machine.get("slot_autoplay_active", false) or entry.get("forced_by_meter", false) or entry.get("forced_by_cumquat_sandwich", false):
		return {}
	var greased: bool = int(machine.get("slot_item_state", {}).get("lucky_reel_grease_spins", 0)) > 0 or entry.get("lucky_reel_grease_forced", false)
	var extra := 42 if greased else 0
	for key in ["slot_nudge_perfect_msec_bonus", "slot_split_reel_note_perfect_msec_bonus"]:
		extra += int(effects.get(key, 0))
	# Time the bell off this spin's stops without drawing another outcome.
	return {"pull": 400 + posmod(hash(stops), 5)*55, "grace": clampi(extra,0,110), "greased": greased}


static func schedule(spec: Dictionary, start_sec: float) -> void:
	spec["start"] = roundi(start_sec*1000)
	spec["bell"] = int(spec.start) + int(spec.pull)
	spec["end"] = int(spec.bell) + REACTION_MSEC + int(spec.grace) + SLIP_MSEC


static func open_at(spec: Dictionary, ms: int) -> bool:
	# Pre-bell saves can finish their original spin, but cannot be nudged.
	return spec.has("bell") and ms >= int(spec.start) and ms < int(spec.end)


static func can_press(machine: Dictionary, ui: Dictionary) -> bool:
	var plan: Dictionary = machine.get("slot_animation_plan", {})
	var spec: Dictionary = plan.get("spring", {})
	return not spec.is_empty() and not machine.get("slot_bonus_trigger_revealed", false) \
		and str(ui.get("nudge_spin", "")) == str(machine.get("slot_animation_id", "")) \
		and not str(machine.get("slot_animation_id", "")).is_empty() \
		and open_at(spec, int(ui.get("nudge_ms", -1)))


static func sample(spec: Dictionary, ms: int) -> Dictionary:
	var delta := ms - int(spec.bell)
	var tail := REACTION_MSEC + int(spec.grace)
	var margin := mini(delta + EARLY_MSEC, tail - delta)
	# Fraction of one cell rolled up into the glass. The coin creeps in
	# as the drum slows, rocks at the bell, then starts slipping away.
	var rise := smoothstep(float(spec.start)-85.0,float(spec.bell)+55.0,float(ms))
	var lift := 0.89*rise + 0.045*sin(clampf(float(delta)/tail,0.0,1.0)*PI)
	lift -= 0.18*smoothstep(float(tail-25),float(tail+110),float(delta))
	return {"type": "counterfeit", "skill_outcome": "perfect" if margin >= 0 else "miss",
		"height": lift, "early": delta < 0, "margin_msec": margin,
		"lucky_reel_grease_active": spec.greased}


static func feedback(hit: Dictionary) -> String:
	if hit.skill_outcome == "perfect":
		return "Coin caught! Bonus unlocked."
	var timing := "Too early" if hit.early else "Too late"
	return timing + ("! Bonus lost." if hit.get("busted", false) else "! Coin slipped away.")


static func set_symbols(grid: Array, entry: Dictionary, buffalo: bool, won: bool) -> void:
	# Continue the last reel up to the payline for a win or ease it
	# back down to the preceding stop for a miss.
	var symbol := "GOLD_TOKEN" if buffalo else "PINBALL"
	var row := int(grid[0].size()) / 2
	var target := grid.size() - 1
	var cells: Array = []
	for x in grid.size():
		for y in grid[x].size():
			if grid[x][y] == symbol:
				grid[x][y] = "J" if buffalo else "BLANK"
	for x in range(target - 2, target + 1):
		grid[x][row] = "BLANK"
		if x < target or won:
			cells.append({"reel": x, "row": row})
	for y in grid[target].size():
		var index: int = y + (int(grid[target].size())-row if won else 0)
		grid[target][y] = reel_symbol(index, grid[target].size(), buffalo)
	var count := 3
	if won and entry.classification in ["monster_feature", "hold_and_spin"]:
		count = 6 if entry.classification == "monster_feature" else 8
		for y in range(grid[0].size()):
			for x in range(target):
				if y != row and cells.size() < count:
					cells.append({"reel": x, "row": y})
	for cell: Dictionary in cells:
		grid[cell.reel][cell.row] = symbol
	entry["forced_placement"] = {"symbol": symbol, "cells": cells, "line_index": -1, "kind": "feature" if won else "tease"}


static func reel_symbol(index: int, rows: int, buffalo: bool) -> String:
	if index == rows:
		return "GOLD_TOKEN" if buffalo else "PINBALL"
	var faces := ["EAGLE","WOLF","K","HORSE","J"] if buffalo else ["BUMPER","BAR","SPINNER","BALL","CHERRY"]
	return faces[posmod(index,faces.size())]
