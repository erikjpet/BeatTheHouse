extends RefCounted

# Dice that only ever land one way. Each one is good for a single swap, and
# every dice table uses the same hands to make it.
const Trim := preload("res://scripts/games/salon_trim.gd")
const Die := preload("res://scripts/games/table_die.gd")
const CUP := "false_bottom_cup"
const ITEMS := {4: "pocket_die_4", 5: "pocket_die_5", 6: "pocket_die_6"}
const SLIDE_MSEC := 280
const TAIL_MSEC := 240


static func owned(run: RunState) -> Array:
	var faces := []
	if run != null:
		for face: int in ITEMS:
			if run.inventory.has(ITEMS[face]):
				faces.append(face)
	return faces


# Dice gear speeds the hand. Drink slows it.
static func hands(game: GameModule, run: RunState) -> Dictionary:
	var drunk := tremble(game, run)
	return {
		"slide": clampi(SLIDE_MSEC - game._item_effect_total("bar_dice_controlled_roll_perfect_msec", run) + drunk * 4, 120, 480),
		"tail": clampi(TAIL_MSEC - game._item_effect_total("bar_dice_controlled_roll_close_msec", run), 40, 320),
	}


static func tremble(game: GameModule, run: RunState) -> int:
	return maxi(0, (int(run.drunk_level) if run != null else 0) / 4 - game._item_effect_total("skill_cheat_drunk_window_offset_msec", run))


# One swap uses the die up. A false-bottom cup hides a die that was seen.
static func spent(run: RunState, face: int, caught: bool) -> Array:
	return [] if caught and run.inventory.has(CUP) else [ITEMS[face]]


# The three pockets on the rail. An empty one still shows the number it holds.
static func draw_slots(s, action: String, owned: Array, held: int, at: Vector2, step: float) -> void:
	for i in 3:
		var face := 4 + i
		var base := at + Vector2(i * step, 0)
		var box := Rect2(base - Vector2(17, 35), Vector2(34, 45))
		var has: bool = face in owned
		if has:
			s.surface_add_focusable_hit(box, action, face)
		var hot: bool = has and (s.surface_region_hovered(action, face) or s.surface_has_button_focus(action, face))
		s.draw_rect(box, Color(Trim.ROSE, 0.30) if held == face else Color("#150f1c"))
		s.draw_rect(box, Trim.IVORY if hot else Trim.ROSE if held == face else Trim.BRASS if has else Color("#46343f"), false, 1.0)
		if held == face:
			s.surface_label_centered_plain("PALMED", Rect2(box.position + Vector2(-3, 15), Vector2(40, 15)), 8, Trim.IVORY)
		elif has:
			Die.draw(s, base - Vector2(0, 3 if hot else 1), face, 10.0, Vector3(-0.36, 0, 0.08), 0.0, false)
		else:
			s.surface_label_centered_plain(str(face), box, 15, Color("#5b4652"))
