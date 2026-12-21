extends RefCounted
## One rotating mark, one drop. The display and sealed spin grade the same
## clock sample. No second throw of the dice decides a successful drop.

const ACTION := "counterfeit"
const JACKPOT := 25
const RELOAD := 8
const MISS_HEAT := 10


static func available(machine: Dictionary) -> bool:
	return int(machine.get("token_cooldown", 0)) == 0 \
		and not bool(machine.get("slot_autoplay_active", false)) \
		and int(machine.get("free_spins", 0)) == 0 \
		and not SlotMachineState.active_bonus_incomplete(machine)


static func dial(machine: Dictionary, effects: Dictionary) -> Dictionary:
	var items: Dictionary = machine.get("slot_item_state", {})
	var greased := int(items.get("lucky_reel_grease_spins", 0)) > 0
	var gold := 76 + int(effects.get("slot_nudge_perfect_msec_bonus", 0)) + int(effects.get("slot_split_reel_note_perfect_msec_bonus", 0))
	var blue := 83 + int(effects.get("slot_nudge_close_msec_bonus", 0)) + int(effects.get("slot_split_reel_note_close_msec_bonus", 0))
	var count := int(machine.get("spin_count", 0))
	var period := 1640 - 55 * posmod(count + int(machine.get("reel_count", 3)), 5)
	return {
		"period": period, "gold": clampi(gold + (42 if greased else 0), 56, 185),
		"blue": clampi(blue, 45, 160), "greased": greased,
		"offset": posmod(371 * count + 590, period),
	}


static func distance_msec(spec: Dictionary, clock_msec: int) -> int:
	var half := int(spec.period) / 2
	return posmod(clock_msec + int(spec.offset) + half, int(spec.period)) - half


static func grade(spec: Dictionary, clock_msec: int) -> Dictionary:
	var distance := absi(distance_msec(spec, clock_msec))
	var margin := int(spec.gold) - distance
	var outcome := "perfect" if margin >= 0 else "close" if margin >= -int(spec.blue) else "miss"
	return {"type": "counterfeit", "skill_outcome": outcome, "margin_msec": margin,
		"lucky_reel_grease_active": spec.greased}


static func stamp(machine: Dictionary, grid: Array) -> Dictionary:
	var symbol := "BUFFALO" if machine.type_id == "buffalo" else "DOUBLE_7"
	var row := int(machine.row_count) / 2
	var cells := []
	for col in grid.size():
		grid[col][row] = symbol
		cells.append({"reel": col, "row": row, "symbol": symbol})
	return {"kind": "jackpot", "symbol": symbol, "cells": cells}
