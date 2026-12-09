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
const Layout := preload("res://scripts/games/craps/craps_felt_layout.gd")
const Motion := preload("res://scripts/games/craps/craps_shooter_motion.gd")
const MARK := Color("#9da97a")
const LAND := Motion.LAND
const RETURN_END := 0.99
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
		"mode": clampi(int(ui.get("craps_practice_number_mode", 0)), 0, Layout.NUMBER_MODES.size() - 1),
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
	var shooter: Dictionary = roll.get("shooter", state.craps_last_shooter) if progress < 1.0 else state.shooter
	var path: Dictionary = roll.get("throw_trajectory", {})
	var lanes: Array = path.get("die_a", [])
	var lateral := float(lanes[2].x) - 426.0 if lanes.size() > 2 else 0.0
	var grip: Array = roll.get("release_point", [])
	var released_from := Vector2(float(grip[0]), float(grip[1])) if grip.size() == 2 else Vector2.INF
	var shot := Motion.build(shooter, practice.actors.size(), lateral, int(state.ritual_sequence), released_from)
	surface.draw_rect(Rect2(Vector2.ZERO, BOARD), Color("#111918"))
	_draw_room(surface, state, progress, shooter)
	_draw_cast(surface, state, shooter)
	surface.draw_texture_rect(TABLE, TABLE_RECT, false)
	_draw_seat_rail(surface, state, shooter)
	_draw_felt(surface, state, point, progress)
	_draw_player(surface, shooter, progress)
	_paint_shooter(surface, state, progress, shooter, shot)
	_draw_dice(surface, state, progress, shooter, shot)
	draw_panel(surface, state, point, progress)
	draw_controls(surface, state)
	_draw_chip_drag(surface, state)


static func _draw_room(surface, state: Dictionary, progress: float, shooter: Dictionary) -> void:
	surface.draw_rect(Rect2(0, 0, 900, 53), Color("#1a2421"))
	surface.draw_line(Vector2(24, 53), Vector2(876, 53), Color("#675c42"))
	surface.surface_label_plain("Craps", Vector2(25, 37), 30, INK)
	surface.surface_label_plain("Practice", Vector2(119, 33), 15, MUTED)
	var point := int(state.point) if progress >= LAND else int(state.last_roll.get("point_before", state.point))
	var live := int(state.at_risk_working_stake)
	if progress < LAND:
		live += int(state.last_returned_stake)
	surface.surface_label_plain("Shooter  " + str(shooter.get("name", state.shooter_name)), Vector2(265, 32), 15, INK)
	surface.surface_label_plain("Point  %s" % (str(point) if point > 0 else "Off"), Vector2(452, 32), 15, TURQUOISE)
	surface.surface_label_plain("Live  %d chips" % live, Vector2(575, 32), 15, GOLD)


static func _draw_cast(surface, state: Dictionary, shooter: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var cast: Array = practice.actors
	var clock: float = 0.0 if state.reduce_motion else float(surface.flicker)
	for i in cast.size():
		var actor: Dictionary = cast[i]
		var x := Motion.seat_x(i, cast.size())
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
		elif actor.id == shooter.get("id"):
			pose = "stock_right" if Motion.direction(shooter, cast.size()) > 0 else "stock_left"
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


static func _draw_seat_rail(surface, state: Dictionary, shooter: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var cast: Array = practice.actors
	for i in cast.size():
		var actor: Dictionary = cast[i]
		var x := Motion.seat_x(i, cast.size())
		var selected: bool = practice.actor == actor.id
		var plate := Rect2(x - 41, 116, 82, 23)
		surface.draw_rect(plate, Color("#191811"))
		surface.draw_rect(plate, GOLD if selected else Color("#7d6444"), false)
		var has_role: bool = i == 0 or actor.id == shooter.get("id")
		var name_rect := Rect2(plate.position, Vector2(plate.size.x, 13)) if has_role else plate
		surface.surface_label_centered_plain(str(actor.name).left(14), name_rect, 11, GOLD if selected or has_role else INK)
		if has_role:
			surface.surface_label_centered_plain("Stickperson" if i == 0 else "Shooter", Rect2(plate.position + Vector2(0, 11), Vector2(plate.size.x, 11)), 8, MUTED)
		if i > 0:
			for wager: Dictionary in state.npc_bets:
				if wager.patron_id == actor.id:
					_chip_stack(surface, Vector2(x, 146), int(wager.amount), JACKETS[i % JACKETS.size()].lightened(0.46), 1.0, 8)
					break


static func _draw_felt(surface, state: Dictionary, point: int, progress: float) -> void:
	var practice: Dictionary = state.craps_table_practice
	var mode: int = practice.mode
	var drag: Vector2 = state.craps_chip_drag
	var targets := {}
	for i in state.bet_targets.size():
		targets[state.bet_targets[i].id] = i
	var working := {}
	for row: Dictionary in state.working_bet_rows:
		working[row.id] = int(row.stake)
	if progress < LAND and not working.has("pass_line"):
		for result: Dictionary in state.last_result.get("bet_results", []):
			if result.label == "Pass Line":
				working["pass_line"] = int(result.stake)
				break
	var focused := {}
	var hint := ""
	_draw_end_rails(surface)
	surface.draw_rect(Rect2(262, 148, 162, 146), Color("#142f26"), false, 2.0)
	surface.surface_label_centered_plain("HARDWAYS", Rect2(263, 151, 160, 21), 12, INK)
	for cell: Dictionary in Layout.cells(mode):
		var id: String = cell.id
		var rect: Rect2 = cell.rect
		var index := int(targets.get(id, -1))
		var can_bet: bool = index >= 0 and state.bet_targets[index].enabled
		var keyboard_stop: bool = cell.end <= 0 and not str(cell.label).is_empty()
		var hover: bool = can_bet and (surface.surface_region_hovered("craps_bet", index) or surface.surface_has_button_focus("craps_bet", index))
		var highlighted: bool = can_bet and (rect.has_point(drag) or hover)
		var on: bool = point > 0 and point == cell.number
		var draft := int(state.craps_pending_bets.get(id, 0))
		var live := int(working.get(id, 0))
		var offer_pass: bool = id == "pass_line" and mode != 3 and not practice.quick and not state.interaction_locked and can_bet and state.craps_pending_bets.is_empty()
		if highlighted or offer_pass:
			surface.draw_rect(rect, Color("#8ecd9933") if highlighted else Color("#d1ce811e"))
		elif cell.end == -1:
			surface.draw_rect(rect, Color("#52745124"))
		surface.draw_rect(rect, GOLD if on or highlighted or offer_pass else MARK, false, 1.4 if highlighted or offer_pass else 1)
		_draw_print(surface, cell, mode, on)
		if mode != 3 and cell.end == 0 and cell.number > 0:
			var migrated := int(working.get("come_%d" % int(cell.number), 0))
			var against := int(working.get("dont_come_%d" % int(cell.number), 0))
			if migrated + against > 0:
				var slip := Rect2(rect.position + Vector2(1, 27), Vector2(rect.size.x - 2, 11))
				surface.draw_rect(slip, Color("#233b30"))
				var amounts := ("C%d" % migrated if migrated > 0 else "") + (" D%d" % against if against > 0 else "")
				surface.surface_label_centered_plain(amounts.strip_edges(), slip, 8, TURQUOISE)
		if cell.end <= 0 and not str(cell.label).is_empty() and draft + live > 0:
			var chip_center := rect.end - Vector2(12, rect.size.y * 0.5 + 1)
			_chip_stack(surface, chip_center, draft + live, GOLD if live > 0 else TURQUOISE, 1.0, 8)
		if can_bet:
			if keyboard_stop and not focused.has(id):
				surface.surface_add_focusable_hit(rect, "craps_bet", index)
				focused[id] = true
			else:
				surface.surface_add_exact_hit(rect, "craps_bet", index)
			if highlighted and not str(cell.label).is_empty():
				hint = str(state.bet_targets[index].payout).replace("\u00b7", "/")
	if not state.reduce_motion and int(state.last_payout) > 0 and progress >= LAND and progress < RETURN_END:
		var travel := smoothstep(LAND, RETURN_END, progress)
		var chip_at := Vector2(229, 307).lerp(Vector2(144, 402), travel) - Vector2(0, 22 * sin(travel * PI))
		_chip_stack(surface, chip_at, int(state.last_payout), GOLD, 1.0 - smoothstep(0.78, 1.0, travel))
	_draw_number_modes(surface, state, hint)


static func _draw_print(surface, cell: Dictionary, mode: int, on: bool) -> void:
	var rect: Rect2 = cell.rect
	var label: String = cell.label
	var id: String = cell.id
	if label.is_empty():
		return
	if id == "field":
		surface.surface_label_centered_plain("FIELD", Rect2(rect.position, Vector2(rect.size.x, 19)), 13, INK)
		var field := [2, 3, 4, 9, 10, 11, 12]
		for i in field.size():
			var center := rect.position + Vector2(20 + i * 26, 27)
			if i == 0 or i == field.size() - 1:
				surface.draw_circle(center, 8, Color("#c0cba5a0"), false, 1.0, true)
			surface.surface_label_centered_plain(str(field[i]), Rect2(center - Vector2(12, 9), Vector2(24, 18)), 11, MUTED)
		return
	if id == "dont_come":
		surface.surface_label_centered_plain("DON'T", Rect2(rect.position + Vector2(0, 5), Vector2(rect.size.x, 12)), 8, INK)
		surface.surface_label_centered_plain("COME", Rect2(rect.position + Vector2(0, 17), Vector2(rect.size.x, 13)), 9, INK)
		return
	var detail := str(cell.get("detail", ""))
	var title_rect := rect
	if not detail.is_empty():
		title_rect.size.y *= 0.62
		surface.surface_label_centered_plain(detail, Rect2(rect.position + Vector2(0, 15), Vector2(rect.size.x, 12)), 8, MUTED)
	var size := 17 if cell.number > 0 and mode != 3 else 12 if id == "come" or id == "pass_line" else 10
	surface.surface_label_centered_plain(label, title_rect, size, GOLD if on else INK)
	if on and mode != 3:
		var puck := rect.position + Vector2(rect.size.x - 5, 3)
		surface.draw_circle(puck + Vector2(1, 2), 9, Color("#0b1b14"), true, -1.0, true)
		surface.draw_circle(puck, 8, GOLD, true, -1.0, true)
		surface.surface_label_centered_plain("ON", Rect2(puck - Vector2(8, 8), Vector2(16, 16)), 7, Color("#312511"))


static func _draw_end_rails(surface) -> void:
	for x in [39.0, 647.0]:
		surface.draw_rect(Rect2(x - 4, 184, 9, 107), Color("#143c31"))
		for y in range(186, 286, 8):
			surface.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, y), Vector2(x + 3, y + 4), Vector2(x - 3, y + 8)]), Color("#42776b"))
	for x in [49.0, 638.0]:
		surface.draw_line(Vector2(x, 191), Vector2(x, 307), MARK, 1.0)
	surface.surface_label_centered_plain("PASS LINE", Rect2(264, 297, 160, 24), 11, MUTED)


static func _draw_number_modes(surface, state: Dictionary, hint: String) -> void:
	var mode: int = state.craps_table_practice.mode
	for index in Layout.NUMBER_MODES.size():
		var rect := Rect2(211 + index * 67, 343, 62, 25)
		_button(surface, rect, "craps_practice_numbers", Layout.NUMBER_MODES[index], not state.interaction_locked, index, index == mode)
	var watch := "Watching" if state.craps_table_practice.watched else "Calling bets"
	surface.surface_label_centered_plain(watch, Rect2(491, 343, 169, 25), 11, GOLD if state.craps_table_practice.watched else TURQUOISE)
	if not hint.is_empty():
		surface.surface_label_centered_plain(hint, Rect2(214, 370, 446, 13), 10, MUTED)
	elif state.phase == "rolling":
		var prior: Dictionary = state.last_roll.get("shooter", state.craps_last_shooter)
		surface.surface_label_centered_plain(str(Motion.habit(prior)[0]), Rect2(214, 370, 446, 13), 10, MUTED)
	elif state.can_roll and state.player_is_shooter:
		var armed: bool = state.craps_table_practice.gear == "ready"
		surface.surface_label_centered_plain("Tap the red pair to switch" if armed else "Drag from your hand toward the felt", Rect2(214, 370, 446, 13), 10, MUTED)


static func _draw_player(surface, shooter: Dictionary, progress: float) -> void:
	var style := {
		"facing_away": true, "pose": "stock_right" if shooter.get("id") == "player" else "idle",
		"skin": Color("#c49371"), "hair": Color("#201923"), "jacket": Color("#25202b"),
		"accent": GOLD if shooter.get("id") == "player" else MUTED, "sway_amount": 0.0,
		"body_bob": -sin(progress * PI) * 2.0 if shooter.get("id") == "player" else 0.0,
		"show_shadow": false,
	}
	Cast._draw_table_character(surface, style, Motion.PLAYER_FOOT, 0.72, 0.0)
	surface.surface_label_centered_plain("You", Rect2(81, 365, 59, 15), 10, INK)


static func _paint_shooter(surface, state: Dictionary, progress: float, shooter: Dictionary, shot: Dictionary) -> void:
	var cast: Array = state.craps_table_practice.actors
	var seat := int(shooter.get("seat", -1))
	var player := seat < 0
	var side := Motion.direction(shooter, cast.size())
	var hand := Motion.ready_hand(shooter, cast.size())
	var dragging: Vector2 = state.craps_dice_drag
	var rolling: bool = progress < 1.0
	var reach := rolling and progress < float(shot.style[1]) + 0.27
	if reach:
		hand = Motion.hand(shot, progress)
	elif player and dragging.is_finite():
		hand = Motion.grip(dragging)
	var shoulder := Motion.PLAYER_FOOT + Vector2(17, -44) if player else Vector2(Motion.seat_x(seat + 1, cast.size()) + 18 * side, 90)
	var elbow := shoulder.lerp(hand, 0.52) + Vector2(-8 * side, 8 if player else 4)
	var sleeve := Color("#25202b")
	for width in [10.0, 6.0]:
		var tint := Color("#080f0d") if width > 6 else sleeve
		surface.draw_polyline(PackedVector2Array([shoulder, elbow, hand]), tint, width, true)
	surface.draw_rect(Rect2(hand - Vector2(5, 3), Vector2(10, 7)), Color("#c49371"))


static func _draw_dice(surface, state: Dictionary, progress: float, shooter: Dictionary, shot: Dictionary) -> void:
	var roll: Dictionary = state.last_roll
	var dice: Array = roll.get("dice", [])
	var drag: Vector2 = state.craps_dice_drag
	var armed: bool = state.craps_table_practice.gear == "ready"
	var ready: bool = state.can_roll and state.player_is_shooter
	var hand := Motion.ready_hand(shooter, state.craps_table_practice.actors.size())
	if ready:
		var rect := Rect2(hand - Vector2(24, 15), Vector2(48, 31))
		surface.draw_arc(hand, 24, 0, TAU, 28, TURQUOISE if armed else Color("#c7aa75a0"), 1, true)
		if armed:
			surface.surface_add_exact_hit(rect, "craps_practice_switch_dice")
		else:
			surface.surface_add_table_pointer_hit(rect, "craps_practice_toss")
	if drag.is_finite():
		hand = Motion.grip(drag)
	if progress >= 1.0 or dice.size() != 2:
		for i in 2:
			var face: int = int(dice[i]) if dice.size() == 2 and not armed else 3 + i * 2
			_die(surface, hand + Vector2(-8 + i * 16, 0), face, Vector2(0.67, 0.55), -0.14 + i * 0.28, 0.0, armed)
		return
	var style: Array = shot.style
	var holding := progress < float(style[1])
	var next_hand := Motion.ready_hand(state.shooter, state.craps_table_practice.actors.size())
	for i in 2:
		var pose := Motion.die_pose(shot, progress, i)
		var face := int(dice[i])
		if holding:
			face = [3, 5][i]
		elif progress < LAND - 0.05:
			face = 1 + posmod(int(state.ritual_sequence) + floori(progress * (14.0 + float(style[6]) * 4)) + i * 2, 6)
		var ground: Vector2 = pose.ground
		var scale_x := 0.89 + float(pose.lift) * 0.007
		var height := float(pose.height)
		if progress > Motion.RETURN:
			var handoff := smoothstep(Motion.RETURN, 1.0, progress)
			ground = ground.lerp(next_hand + Vector2(-8 + i * 16, 0), handoff)
			scale_x = lerpf(scale_x, 0.67, handoff)
			height = lerpf(height, 0.55, handoff)
		_die(surface, ground, face, Vector2(scale_x, height), float(pose.angle), float(pose.lift), holding and str(roll.get("shot_action", "")) == "dice_switching")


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
	if practice.quick:
		title = "Playing the felt"
		lines = PackedStringArray(["Point boxes take Place bets.", "Buy or Lay changes the boxes.", "Odds work behind live bets.", "Hardways and props are central.", "Hover a bet for its payout."])
	var result: Dictionary = state.last_result
	if not practice.quick and not result.is_empty() and progress >= LAND:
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
	_button(surface, Rect2(433, 385, 95, 36), "craps_practice_bets", "First hand" if practice.quick else "Table help", unlocked)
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
