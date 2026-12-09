extends RefCounted
## First-play casino presentation. The Craps host still owns bets and throws.

const INK := Color("#f4eada")
const MUTED := Color("#a8c1b5")
const GOLD := Color("#e8bc70")
const TURQUOISE := Color("#91debd")
const Cast := preload("res://scripts/games/table_game_visuals.gd")
const TABLE := preload("res://assets/art/games/craps_felt.webp")
const BOARD := Vector2(900, 474)
const TABLE_RECT := Rect2(12, 107, 668, 277)
const PANEL := Rect2(685, 118, 200, 253)
const PASS := Rect2(64, 280, 565, 47)
const CRADLE := Rect2(438, 231, 176, 47)
const MARK := Color("#9da97a")
const LAND := 0.78
const POINTS := [4, 5, 6, 8, 9, 10]
const JACKETS := [Color("#222b2a"), Color("#603d36"), Color("#344962"), Color("#695333"), Color("#445c4e")]
const PIPS := [
	[Vector2(0, 0)],
	[Vector2(-1, -1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
]


static func actors(table: Dictionary, shooter: Dictionary) -> Array[Dictionary]:
	var roster: Array[Dictionary] = [{"id": "dealer", "name": str(table.dealer_name), "role": "Stickperson"}]
	for person: Dictionary in table.get("patrons", []):
		var is_shooter: bool = person.id == shooter.get("id")
		roster.append({
			"id": str(person.id), "name": str(person.name), "role": "Shooter" if is_shooter else "Patron",
			"seat": int(person.seat), "bet": str(person.preferred_bet).replace("_", " ").capitalize(),
			"reaction": str(person.get("last_reaction", "")), "silhouette": str(person.get("silhouette", "")),
		})
	return roster


static func watched(table: Dictionary, ui: Dictionary) -> bool:
	# A predictable training pattern. Waiting for the call only applies to this throw.
	return int(table.get("roll_count", 0)) % 2 == 0 and not bool(ui.get("craps_practice_waited", false))


static func view(table: Dictionary, state: Dictionary, ui: Dictionary, heat: int) -> Dictionary:
	return {
		"actors": actors(table, state.shooter),
		"actor": str(ui.get("craps_practice_actor", "")),
		"quick": bool(ui.get("craps_practice_quick", false)),
		"gear": str(ui.get("craps_practice_gear", "")),
		"watched": watched(table, ui),
		"heat": heat,
		"can_prepare": bool(state.can_roll) and bool(state.player_is_shooter) and bool(state.craps_switching_available),
	}


static func draw(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var roll: Dictionary = state.last_roll
	var progress := 1.0
	if state.phase == "rolling" and surface.surface_animation_active("craps_roll") and not state.reduce_motion:
		progress = clampf(float(surface.surface_animation_progress("craps_roll")), 0.0, 1.0)
	var point: int = state.point if progress >= LAND else int(roll.get("point_before", state.point))
	surface.draw_rect(Rect2(Vector2.ZERO, BOARD), Color("#111918"))
	_draw_room(surface, state, progress)
	_draw_cast(surface, state, progress)
	surface.draw_texture_rect(TABLE, TABLE_RECT, false)
	_draw_seat_rail(surface, state)
	if practice.quick:
		_draw_advanced(surface, state)
	else:
		_draw_felt(surface, state, point, progress)
	_draw_dice(surface, state, progress)
	draw_panel(surface, state, point, progress)
	draw_controls(surface, state)
	_draw_chip_drag(surface, state)


static func _draw_room(surface, state: Dictionary, progress: float) -> void:
	surface.draw_rect(Rect2(0, 0, 900, 53), Color("#1a2421"))
	surface.draw_line(Vector2(24, 53), Vector2(876, 53), Color("#675c42"))
	surface.surface_label_plain("Craps", Vector2(25, 37), 30, INK)
	surface.surface_label_plain("Practice", Vector2(119, 33), 15, MUTED)
	var point := int(state.point) if progress >= LAND else int(state.last_roll.get("point_before", state.point))
	var live := int(state.at_risk_working_stake)
	if progress < LAND:
		live += int(state.last_returned_stake)
	surface.surface_label_plain("Shooter  " + str(state.shooter_name), Vector2(265, 32), 15, INK)
	surface.surface_label_plain("Point  %s" % (str(point) if point > 0 else "Off"), Vector2(452, 32), 15, TURQUOISE)
	surface.surface_label_plain("Live  %d chips" % live, Vector2(575, 32), 15, GOLD)


static func _seat_x(index: int, count: int) -> float:
	return 71.0 + 550.0 * float(index) / maxf(1.0, count - 1)


static func _draw_cast(surface, state: Dictionary, progress: float) -> void:
	var practice: Dictionary = state.craps_table_practice
	var cast: Array = practice.actors
	var clock: float = 0.0 if state.reduce_motion else float(surface.flicker)
	for i in cast.size():
		var actor: Dictionary = cast[i]
		var x := _seat_x(i, cast.size())
		var selected: bool = practice.actor == actor.id
		var hit := Rect2(x - 38, 57, 76, 82)
		if not state.interaction_locked:
			surface.surface_add_focusable_hit(hit, "craps_practice_talk", i)
		var hovered: bool = surface.surface_region_hovered("craps_practice_talk", i) or surface.surface_has_button_focus("craps_practice_talk", i)
		if selected or hovered:
			surface.draw_circle(Vector2(x, 92), 30, Color("#c49a5538"), true, -1.0, true)

		var pose := "idle"
		var shift := 0.0
		if i == 0:
			pose = "watching" if practice.watched else "lookaway"
			shift = 3.0 if practice.watched else -7.0
		elif actor.role == "Shooter":
			pose = "shoulder_roll" if progress < LAND else "watching"
			shift = sin(progress * PI) * 5.0
		elif selected:
			pose = "chin_touch"
		elif actor.get("reaction", "") == "cheer":
			pose = "counter_tap"
		elif actor.get("reaction", "") == "blame":
			pose = "arms_folded"

		var color: Color = JACKETS[i % JACKETS.size()]
		Cast._draw_table_character(surface, {
			"skin": Color("#c49371"), "hair": Color("#201923"),
			"jacket": Color("#4b2330") if i == 0 else Color("#25202b"),
			"accent": GOLD if actor.role == "Shooter" else color.lightened(0.4),
			"silhouette": actor.get("silhouette", ""), "pose": pose,
			"show_shadow": false, "sway_amount": 1.4, "idle_phase": i * 1.9,
			"eye_offset": 2.0 if selected or actor.role == "Shooter" else 0.0,
			"blink": fposmod(clock + i * 0.63, 3.1) > 2.94,
		}, Vector2(x + shift, 128), 0.91, clock)
		if i == 0:
			var hand := Vector2(x + shift + 25, 109)
			var tip := hand + (Vector2(42, 24) if practice.watched else Vector2(-39, 7))
			surface.draw_line(hand, tip, Color("#9d7f55"), 2.4, true)
			surface.draw_line(tip, tip + Vector2(0, 5), Color("#b89a68"), 1.8, true)


static func _draw_seat_rail(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var cast: Array = practice.actors
	for i in cast.size():
		var actor: Dictionary = cast[i]
		var x := _seat_x(i, cast.size())
		var selected: bool = practice.actor == actor.id
		var plate := Rect2(x - 41, 116, 82, 23)
		surface.draw_rect(plate, Color("#191811"))
		surface.draw_rect(plate, GOLD if selected else Color("#7d6444"), false)
		var has_role: bool = i == 0 or actor.role == "Shooter"
		var name_rect := Rect2(plate.position, Vector2(plate.size.x, 13)) if has_role else plate
		surface.surface_label_centered_plain(str(actor.name).left(14), name_rect, 11, GOLD if selected or has_role else INK)
		if has_role:
			surface.surface_label_centered_plain(actor.role, Rect2(plate.position + Vector2(0, 11), Vector2(plate.size.x, 11)), 8, MUTED)
		if i > 0:
			for wager: Dictionary in state.npc_bets:
				if wager.patron_id == actor.id:
					_chip_stack(surface, Vector2(x, 146), int(wager.amount), JACKETS[i % JACKETS.size()].lightened(0.46), 1.0, 8)
					break


static func _draw_felt(surface, state: Dictionary, point: int, progress: float) -> void:
	for i in POINTS.size():
		var x := 64.0 + i * 59.0
		var cell := Rect2(x, 151, 59, 39)
		surface.draw_rect(cell, MARK, false)
		surface.surface_label_centered_plain(str(POINTS[i]), cell, 22, INK)
		if POINTS[i] == point:
			var puck := cell.get_center() + Vector2(16, -16)
			surface.draw_circle(puck + Vector2(1, 2), 12, Color("#0b1b14"), true, -1.0, true)
			surface.draw_circle(puck, 11, GOLD, true, -1.0, true)
			surface.surface_label_centered_plain("ON", Rect2(puck - Vector2(12, 10), Vector2(24, 20)), 9, Color("#312511"))
	surface.draw_rect(Rect2(64, 190, 354, 42), MARK, false)
	surface.surface_label_centered_plain("FIELD", Rect2(64, 191, 354, 22), 15, INK)
	surface.surface_label_centered_plain("2     3     4     9     10     11     12", Rect2(64, 211, 354, 18), 12, MUTED)
	surface.draw_rect(Rect2(64, 232, 354, 48), MARK, false)
	surface.surface_label_centered_plain("COME", Rect2(64, 232, 354, 28), 15, INK)
	surface.surface_label_centered_plain("Additional bets", Rect2(64, 258, 354, 16), 11, MUTED)
	var pass_index: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "pass_line")
	var allowed: bool = pass_index >= 0 and bool(state.bet_targets[pass_index].enabled)
	var amount := int(state.craps_pending_bets.get("pass_line", 0))
	var working := int(state.working_bets.get("pass_line", 0))
	if progress < LAND:
		var returned := int(state.last_returned_stake)
		working = maxi(working, returned if returned > 0 else absi(mini(0, int(state.last_net))))
	var hover: bool = surface.surface_region_hovered("craps_bet", pass_index) or surface.surface_has_button_focus("craps_bet", pass_index)
	var drag: Vector2 = state.craps_chip_drag
	if hover or (drag.is_finite() and PASS.has_point(drag)):
		surface.draw_rect(PASS, Color("#9ed4ab25"))
	surface.draw_rect(PASS, GOLD if hover else MARK, false, 2)
	surface.surface_label_centered_plain("PASS LINE", Rect2(75, 283, 534, 24), 20, INK)
	var prompt := "Place a chip"
	if working > 0:
		prompt = "%d working  /  Hit %d before 7" % [working, point] if point != 0 else "%d chips in play" % working
	elif amount > 0:
		prompt = "%d staged  /  Throw to start" % amount
	surface.surface_label_centered_plain(prompt, Rect2(75, 307, 534, 17), 12, TURQUOISE)
	if working + amount > 0:
		_chip_stack(surface, Vector2(122, 308), working + amount, GOLD if working > 0 else TURQUOISE)
	if allowed:
		surface.surface_add_focusable_hit(PASS, "craps_bet", pass_index)
	if not state.reduce_motion and int(state.last_payout) > 0 and progress >= LAND and progress < 1.0:
		var flight := smoothstep(LAND, 0.99, progress)
		var from := Vector2(122, 308)
		var to := Vector2(202, 401)
		var at := from.lerp(to, flight) - Vector2(0, sin(flight * PI) * 27)
		_chip_stack(surface, at, int(state.last_payout), GOLD, 1.0 - smoothstep(0.92, 1.0, flight))
	var line_y := 195.0
	var attention := "Watching the dice" if state.craps_table_practice.watched else "Calling bets"
	surface.surface_label_centered_plain(attention, Rect2(430, line_y, 200, 18), 12, GOLD if state.craps_table_practice.watched else TURQUOISE)


static func _advanced_rect(slot: int) -> Rect2:
	return Rect2(63 + (slot % 5) * 73, 177 + floori(slot / 5.0) * 34, 70, 31)


static func bet_at(position: Vector2, targets: Array, page: String) -> int:
	if page.is_empty():
		return targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "pass_line") if PASS.has_point(position) else -1
	var slot := 0
	for i in targets.size():
		var target: Dictionary = targets[i]
		if target.page == page:
			if bool(target.enabled) and _advanced_rect(slot).has_point(position):
				return i
			slot += 1
	return -1


static func _draw_advanced(surface, state: Dictionary) -> void:
	var unlocked := not bool(state.interaction_locked)
	var page := str(state.bet_page)
	for i in state.bet_pages.size():
		var key: String = state.bet_pages[i]
		_button(surface, Rect2(63 + i * 93, 147, 89, 24), "craps_bet_page", key.capitalize(), unlocked, i, key == page)
	var slot := 0
	var hint := ""
	for i in state.bet_targets.size():
		var target: Dictionary = state.bet_targets[i]
		if target.page != page:
			continue
		var rect := _advanced_rect(slot)
		var pending := int(state.craps_pending_bets.get(target.id, 0))
		var drag: Vector2 = state.craps_chip_drag
		var over := drag.is_finite() and rect.has_point(drag) and bool(target.enabled)
		_button(surface, rect, "craps_bet", str(target.label) if pending == 0 else "%s  %d" % [target.label, pending], bool(target.enabled), i, pending > 0 or over)
		if surface.surface_region_hovered("craps_bet", i) or surface.surface_has_button_focus("craps_bet", i):
			hint = str(target.payout).replace("\u00b7", "/")
		slot += 1
	if not hint.is_empty():
		surface.surface_label_centered_plain(hint, Rect2(65, 315, 368, 17), 11, INK)
	elif slot == 0:
		surface.surface_label_centered_plain("Odds open after a point.", Rect2(65, 193, 368, 50), 14, INK)


static func _draw_dice(surface, state: Dictionary, progress: float) -> void:
	var roll: Dictionary = state.last_roll
	var dice: Array = roll.get("dice", [])
	var dragging: Vector2 = state.craps_dice_drag
	var armed: bool = state.craps_table_practice.gear == "ready"
	var ready: bool = state.can_roll and state.player_is_shooter
	var cradle_color := GOLD if ready else MARK
	var direct_action := "craps_practice_switch_dice" if armed else "craps_practice_toss"
	var hover: bool = surface.surface_region_hovered(direct_action)
	surface.draw_rect(CRADLE, Color("#102c24") if not hover else Color("#24564a"))
	surface.draw_rect(CRADLE, cradle_color, false)
	var instruction := "Pull dice toward the rail" if ready else "Dice return here"
	if armed:
		var watched: bool = state.craps_table_practice.watched
		instruction = "Watched / switch here" if watched else "Clear / switch here"
		cradle_color = Color("#d8896e") if watched else TURQUOISE
	surface.surface_label_centered_plain(instruction, Rect2(440, 264, 174, 13), 11, INK if ready else MUTED)
	if ready:
		if armed:
			surface.surface_add_exact_hit(CRADLE, direct_action)
		else:
			surface.surface_add_table_pointer_hit(CRADLE, direct_action)
	var hand := Vector2(526, 248)
	if dragging.is_finite():
		hand = dragging.clamp(Vector2(440, 168), Vector2(610, 260))
	if progress >= 1.0 or dice.size() != 2 or dragging.is_finite():
		for i in 2:
			var face: int = int(dice[i]) if dice.size() == 2 and not dragging.is_finite() else 3 + i * 2
			_die(surface, hand + Vector2(-13 + i * 26, 0), face, Vector2(0.9, 0.73), -0.1 + i * 0.23, 0.0, armed)
		return
	var trajectory: Dictionary = roll.get("throw_trajectory", {})
	var paths: Array = trajectory.get("die_a", [])
	var lateral := clampf(float(paths[2].x) - 426, -50, 50) if paths.size() > 2 else 0.0
	for i in 2:
		var sign_i := -1.0 if i == 0 else 1.0
		var start := hand + Vector2(sign_i * 13, 0)
		var wall := Vector2(523 + lateral + sign_i * 26, 158 + i * 7)
		var bounce := Vector2(535 + sign_i * 55, 204 + i * 7)
		var rest := hand + Vector2(sign_i * 13, 0)
		var ground := start.lerp(wall, smoothstep(0.04, 0.38, progress))
		var lift := 0.0
		if progress < 0.38:
			lift = sin(inverse_lerp(0.0, 0.38, progress) * PI) * 22.0
		elif progress < 0.57:
			var t := inverse_lerp(0.38, 0.57, progress)
			ground = wall.lerp(bounce, t)
			lift = sin(t * PI) * 11.0
		else:
			var t := smoothstep(0.57, LAND, progress)
			ground = bounce.lerp(rest, t)
			lift = sin(t * PI) * 4.0
		var tumble := 1.0 - smoothstep(0.57, LAND, progress)
		var face := int(dice[i])
		if progress < 0.71:
			face = 1 + posmod(int(state.ritual_sequence) + int(progress * 23.0) + i * 2, 6)
		var rotation := sign_i * (0.11 + progress * TAU * (1.5 + i * 0.35) * tumble)
		var height := lerpf(0.73, 0.46 + 0.31 * absf(cos(progress * TAU * 3.8 + i)), tumble)
		_die(surface, ground, face, Vector2(0.91 + lift * 0.009, height), rotation, lift, false)


static func _die(surface, ground: Vector2, face: int, scale_factor: Vector2, angle: float, lift: float, armed: bool) -> void:
	surface.draw_circle(ground + Vector2(3 + lift * 0.19, 5), 12.0 + lift * 0.11, Color(0.015, 0.047, 0.04, 0.45 - lift * 0.009), true, -1.0, true)
	var center := ground - Vector2(0, lift)
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)]:
		corners.append(center + (corner * scale_factor).rotated(angle))
	var depth := Vector2(0, 5.0)
	surface.draw_colored_polygon(PackedVector2Array([corners[3], corners[2], corners[2] + depth, corners[3] + depth]), Color("#a13a35") if armed else Color("#a49b81"))
	surface.draw_colored_polygon(PackedVector2Array([corners[1], corners[2], corners[2] + depth, corners[1] + depth]), Color("#74272b") if armed else Color("#776f5b"))
	surface.draw_colored_polygon(corners, Color("#e46a5f") if armed else Color("#fff0d0"))
	surface.draw_line(corners[0], corners[1], Color("#fce7bc"), 1.0, true)
	for pip: Vector2 in PIPS[clampi(face, 1, 6) - 1]:
		surface.draw_circle(center + (pip * 5.3 * scale_factor).rotated(angle), 1.55, Color("#44221e") if armed else Color("#3a3329"), true, -1.0, true)


static func _chip_stack(surface, center: Vector2, amount: int, color: Color, opacity := 1.0, radius := 13.0) -> void:
	var shadow := Color(0.03, 0.06, 0.055, opacity * 0.7)
	surface.draw_circle(center + Vector2(2, 5), radius + 1, shadow, true, -1.0, true)
	for layer in range(3 if amount > 0 else 1, 0, -1):
		surface.draw_circle(center + Vector2(0, layer * 1.6), radius, Color(color.darkened(0.64), opacity), true, -1.0, true)
	surface.draw_circle(center, radius, Color(color.darkened(0.31), opacity), true, -1.0, true)
	surface.draw_arc(center, radius - 1.0, 0.0, TAU, 32, Color(color, opacity), 1.0, true)
	for i in 8:
		var dir := Vector2.from_angle(i * TAU / 8.0)
		surface.draw_line(center + dir * (radius - 4), center + dir * (radius - 1), Color(INK, opacity), 1.3, true)
	surface.draw_circle(center, radius - 6, Color(0.09, 0.13, 0.11, opacity), true, -1.0, true)
	surface.surface_label_centered_plain(str(amount), Rect2(center - Vector2(radius, 9), Vector2(radius * 2, 18)), 9 if radius < 10 else 11, Color(INK, opacity))


static func _draw_chip_drag(surface, state: Dictionary) -> void:
	var position: Vector2 = state.craps_chip_drag
	var index: int = state.craps_chip_drag_index
	if position.is_finite() and index >= 0 and index < state.chip_denominations.size():
		_chip_stack(surface, position, int(state.chip_denominations[index]), TURQUOISE, 0.95, 16.0)


static func draw_panel(surface, state: Dictionary, point: int, progress: float) -> void:
	var practice: Dictionary = state.craps_table_practice
	var gear: String = practice.gear
	var actor_id: String = practice.actor
	surface.draw_rect(PANEL, Color("#182520"))
	surface.draw_rect(PANEL, Color("#5c715e"), false, 1)
	surface.draw_line(PANEL.position + Vector2(13, 43), PANEL.position + Vector2(187, 43), Color("#425a4e"), 1.0)
	var title := "Come-out roll" if point == 0 else "Point %d" % point
	var lines := PackedStringArray(["7 or 11 wins.", "2, 3 or 12 loses.", "Any other total is the point."] if point == 0 else ["Roll %d before 7 to win." % point, "Other numbers keep", "your Pass Line bet live."])
	var result: Dictionary = state.last_result
	if not result.is_empty() and progress >= LAND:
		var credit := int(state.last_payout)
		var total := int(state.last_roll.get("total", 0))
		var prior_point := int(state.last_roll.get("point_before", 0))
		var call := "Rolled %d" % total
		if prior_point > 0 and total == 7:
			call = "7 out. Dice pass."
		elif prior_point > 0 and prior_point == total:
			call = "%d made the point." % total
		elif prior_point == 0 and point > 0:
			call = "%d is now the point." % point
		lines.append(call)
		if credit > 0:
			lines.append("Paid back  %d chips" % credit)
			lines.append("Stake %d | Profit %d" % [state.last_returned_stake, maxi(0, credit - int(state.last_returned_stake))])
		elif int(state.last_net) < 0 and int(state.at_risk_working_stake) == 0:
			lines.append("Lost %d chips" % absi(int(state.last_net)))
		elif int(state.at_risk_working_stake) > 0:
			lines.append("%d chips still working" % int(state.at_risk_working_stake))
	if not gear.is_empty():
		title = "Dice switch"
		if not state.craps_switching_available:
			lines = PackedStringArray(["The switch kit is gone.", "Start fresh in Games", "to try another switch."])
		elif gear == "ready" and practice.watched:
			lines = PackedStringArray(["Dealer watching", "Wait for the bets call.", "Switch now and you risk", "Heat and losing the cup."])
		elif gear == "ready":
			lines = PackedStringArray(["Window open", "The dealer calls bets.", "Tap the red dice to switch.", "Loaded dice shift the odds."])
		else:
			lines = PackedStringArray(["False-Bottom Cup", "Fit the pair with Calipers.", "Mags' Dice tilt the roll.", "Prepare on your throw."])
	elif not actor_id.is_empty():
		for person: Dictionary in practice.actors:
			if person.id != actor_id:
				continue
			title = person.name
			if person.role == "Shooter":
				lines = PackedStringArray(["I have the dice.", "Hit %d before 7." % point if point else "This is the come-out roll.", "You can bet on my roll."])
			elif person.id != "dealer":
				lines = PackedStringArray(["I like " + str(person.bet) + ".", "The dealer is watching." if practice.watched else "The dealer is calling bets."])
				if person.get("reaction", "") == "cheer":
					lines.append("Keep this hand going.")
				elif person.get("reaction", "") == "blame":
					lines.append("That throw cost me.")
				elif not state.last_roll.is_empty():
					lines.append("Last roll was %d." % int(state.last_roll.total))
			break
	surface.surface_label_plain(title.left(16), PANEL.position + Vector2(13, 31), 20, GOLD)
	for i in lines.size():
		var line_color := INK
		if lines[i] == "Window open" or lines[i].begins_with("Paid back"):
			line_color = TURQUOISE
		elif lines[i] == "Dealer watching" or lines[i].begins_with("Lost"):
			line_color = Color("#ebac8e")
		surface.surface_label_plain(lines[i], PANEL.position + Vector2(13, 59 + i * 20), 12, line_color)
	var cheat := str(result.get("skill_outcome", ""))
	if not cheat.is_empty() and progress >= LAND:
		var status := "Switch held" if cheat == "applied" else "Switch caught"
		var status_color := TURQUOISE if cheat == "applied" else Color("#ebac8e")
		var banner := Rect2(PANEL.position + Vector2(9, 190), Vector2(182, 29))
		surface.draw_rect(banner, Color(status_color, 0.10))
		surface.draw_line(banner.position, banner.position + Vector2(0, 29), status_color, 2)
		surface.surface_label_plain("%s  /  +%d Heat" % [status, int(result.get("cheat_heat", 0))], PANEL.position + Vector2(17, 209), 12, status_color)
	surface.surface_label_plain("Heat %d | Shooter %s" % [practice.heat, str(state.shooter_name).left(12)], PANEL.position + Vector2(13, 234), 12, MUTED)


static func draw_controls(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var unlocked := not bool(state.interaction_locked)
	var denominations: Array = state.chip_denominations
	surface.surface_label_plain("Chip rack", Vector2(23, 377), 12, MUTED)
	surface.draw_rect(Rect2(22, 382, 330, 43), Color("#24251c"))
	surface.draw_rect(Rect2(22, 382, 330, 43), Color("#624d35"), false)
	for i in mini(denominations.size(), 6):
		var center := Vector2(48 + i * 53, 402)
		var selected: bool = denominations[i] == state.selected_chip
		var color: Color = [Color("#919e90"), Color("#b26053"), Color("#a37e45"), Color("#568c6e"), Color("#687d9a"), Color("#a383ab")][i]
		var hovered: bool = surface.surface_region_hovered("craps_practice_chip", i) or surface.surface_has_button_focus("craps_chip", i)
		if selected or hovered:
			surface.draw_circle(center, 19, Color("#ead08b"), false, 1.5, true)
		_chip_stack(surface, center, int(denominations[i]), color, 1.0 if unlocked else 0.55, 15)
		if unlocked:
			var hit := Rect2(center - Vector2(24, 20), Vector2(48, 40))
			surface.surface_add_focusable_hit(hit, "craps_chip", i)
			surface.surface_add_table_pointer_hit(hit, "craps_practice_chip", i)

	_button(surface, Rect2(365, 385, 61, 36), "craps_undo", "Undo", state.can_undo)
	_button(surface, Rect2(433, 385, 95, 36), "craps_practice_bets", "Guide" if practice.quick else "More bets", unlocked)
	_button(surface, Rect2(535, 385, 126, 36), "craps_pass_dice", "Pass the dice", state.can_pass_dice)
	if not str(practice.gear).is_empty() or not str(practice.actor).is_empty():
		_button(surface, Rect2(22, 435, 101, 29), "craps_practice_close", "Back to felt", unlocked)
	if practice.gear == "ready":
		_button(surface, Rect2(132, 435, 113, 29), "craps_practice_wait", "Wait for call", unlocked and practice.watched)
		_button(surface, Rect2(253, 435, 149, 29), "craps_practice_commit", "Switch & throw", unlocked and practice.can_prepare, -1, not practice.watched)
	elif not str(practice.gear).is_empty():
		_button(surface, Rect2(132, 435, 126, 29), "craps_practice_prepare", "Prepare switch", unlocked and practice.can_prepare)
	elif practice.quick:
		_button(surface, Rect2(22, 435, 96, 29), "craps_clear", "Clear draft", state.can_clear)
		_button(surface, Rect2(126, 435, 86, 29), "craps_rebet", "Re-bet", state.can_rebet)
		_button(surface, Rect2(220, 435, 112, 29), "craps_working_toggle", "Working on" if state.working_on_come_out else "Working off", unlocked)
	else:
		surface.surface_label_plain("Drag a chip to the Pass Line, or tap the felt.", Vector2(23, 452), 12, MUTED)
	_draw_kit(surface, Rect2(685, 385, 200, 30), unlocked, practice)
	surface.surface_set_button_focus_default("craps_bet")
	var throw_rect := Rect2(685, 423, 200, 40)
	var throw_label := "Throw clean" if practice.gear == "ready" else "Throw dice" if state.player_is_shooter else "Call roll"
	if state.phase == "rolling":
		throw_label = "Dice out"
	var ready := bool(state.can_roll)
	_button(surface, throw_rect, "craps_practice_hold", throw_label, ready, -1, ready, false)
	if ready:
		surface.surface_add_exact_hit(throw_rect, "craps_throw")
		surface.surface_add_table_pointer_hit(throw_rect, "craps_practice_hold", -1, true)
	surface.surface_label_plain("Hold to play out your live bet", Vector2(486, 453), 12, INK if ready else MUTED)


static func _draw_kit(surface, rect: Rect2, unlocked: bool, practice: Dictionary) -> void:
	_button(surface, rect, "craps_practice_gear", "Dice kit", unlocked, -1, not str(practice.gear).is_empty())
	var origin := rect.position + Vector2(23, 9)
	surface.draw_colored_polygon(PackedVector2Array([origin, origin + Vector2(16, 0), origin + Vector2(13, 13), origin + Vector2(3, 13)]), Color("#9b7150"))
	surface.draw_line(origin, origin + Vector2(16, 0), GOLD, 1.5, true)
	surface.draw_line(origin + Vector2(3, 11), origin + Vector2(13, 11), Color("#472e23"), 1.0, true)


static func _button(surface, rect: Rect2, action: String, label: String, enabled: bool, index := -1, selected := false, register_hit := true) -> void:
	var focus: bool = surface.surface_has_button_focus(action, index)
	var hover: bool = surface.surface_region_hovered(action, index) and enabled
	var background := Color("#5e472a") if selected else Color("#22372f") if enabled else Color("#192621")
	var frame := GOLD if selected or hover or focus else Color("#4b6357") if enabled else Color("#48554c")
	surface.draw_rect(rect, background.lightened(0.15) if hover else background)
	surface.draw_rect(rect, frame, false, 2.0 if focus else 1.0)
	if not label.is_empty():
		var label_size := 11 if rect.size.y < 32 else 14
		surface.surface_label_centered_plain(label, rect, label_size, INK if enabled else MUTED)
	if enabled and register_hit:
		surface.surface_add_focusable_hit(rect, action, index)
