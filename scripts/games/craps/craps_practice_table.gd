extends RefCounted

const Rules := preload("res://scripts/games/craps/craps_rules.gd")
const Trim := preload("res://scripts/games/salon_trim.gd")
const INK := Trim.IVORY
const MUTED := Color("#c2b6ae")
const GOLD := Trim.GOLD
const TURQUOISE := Trim.MINT
const CORAL := Trim.ROSE
const CHIPS := [Color("#87887a"), Color("#b13f48"), Color("#258785"), Color("#424a81"), Color("#944570"), Color("#c27332")]


const Cast := preload("res://scripts/games/table_game_visuals.gd")
const TABLE := preload("res://assets/art/games/craps_felt.webp")
const BOARD := Vector2(900, 474)
const TABLE_RECT := Rect2(12, 107, 668, 277)
const PANEL := Rect2(685, 118, 200, 253)
const Layout := preload("res://scripts/games/craps/craps_felt_layout.gd")
const Motion := preload("res://scripts/games/craps/craps_shooter_motion.gd")
const Guide := preload("res://scripts/games/craps/craps_table_guide.gd")
const MARK := Color("#9da97a")
const LAND := Motion.LAND
const RETURN_END := 0.99
const JACKETS := [Color("#222b2a"), Color("#603d36"), Color("#344962"), Color("#695333"), Color("#445c4e")]
const Die := preload("res://scripts/games/table_die.gd")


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
	return int(table.get("roll_count", 0)) % 2 == 0 and not bool(ui.get("craps_practice_waited", false))


static func view(table: Dictionary, state: Dictionary, ui: Dictionary, heat: int, practice := true) -> Dictionary:
	return {
		"actors": actors(table, state.shooter),
		"practice": practice,
		"actor": str(ui.get("craps_practice_actor", "")),
		"quick": bool(ui.get("craps_practice_quick", false)),
		"receipt_open": bool(ui.get("craps_practice_receipt_open", false)),
		"receipt_page": int(ui.get("craps_practice_receipt_page", 0)),
		"payout_page": int(ui.get("craps_practice_payout_page", 0)),
		"mode": clampi(int(ui.get("craps_practice_number_mode", 0)), 0, Layout.NUMBER_MODES.size() - 1),
		"gear": str(ui.get("craps_practice_gear", "")) if practice else "",
		"watched": practice and watched(table, ui),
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
	var receipt := Guide.visible_result(state, progress >= LAND)
	if progress < LAND and state.last_result.has("wagers_at_release"):
		# Settlement already ran. Display only the information the shooter had.
		state = state.duplicate()
		state.point = point
		state.working_bets = state.last_result.wagers_at_release
		state.at_risk_working_stake = Rules.pending_wager_total(state.working_bets)
		state.craps_pending_bets = {}
		state.total_wager_cost = 0
	var shooter: Dictionary = roll.get("shooter", state.craps_last_shooter) if progress < 1.0 else state.shooter
	var path: Dictionary = roll.get("throw_trajectory", {})
	var lanes: Array = path.get("die_a", [])
	var lateral := float(lanes[2].x) - 426.0 if lanes.size() > 2 else 0.0
	var grip: Array = roll.get("release_point", [])
	var released_from := Vector2(float(grip[0]), float(grip[1])) if grip.size() == 2 else Vector2.INF
	var shot := Motion.build(shooter, practice.actors.size(), lateral, int(state.ritual_sequence), released_from)
	_draw_room(surface, state, progress, shooter)
	if practice.practice:
		_draw_patron_control(surface, state)
	_draw_cast(surface, state, shooter)
	surface.draw_texture_rect(TABLE, TABLE_RECT, false, Color("#e7c18a") if state.get("craps_variant", "") == "street_craps" else Color.WHITE)
	_draw_seat_rail(surface, state, shooter)
	_draw_felt(surface, state, point, progress, receipt)
	_draw_player(surface, shooter, progress)
	_paint_shooter(surface, state, progress, shooter, shot)
	_draw_dice(surface, state, progress, shooter, shot)
	var lesson := Guide.pass_line(state, point, progress < LAND)
	draw_panel(surface, state, point, progress, receipt, lesson)
	draw_controls(surface, state, lesson)
	_draw_chip_drag(surface, state)
	if state.craps_payout_open and not receipt.is_empty():
		_draw_payout_popup(surface, receipt, int(practice.payout_page))


static func _draw_patron_control(surface, state: Dictionary) -> void:
	var count: int = state.craps_patron_count
	var can_change: bool = state.craps_can_change_patrons
	var rect := Rect2(685, 72, 200, 34)
	surface.draw_rect(rect, Color("#182520"))
	surface.draw_rect(rect, Color("#425a4e"), false)
	surface.surface_label_plain("Patrons", Vector2(696, 94), 12, INK)
	_button(surface, Rect2(762, 77, 27, 24), "craps_practice_patrons", "-", can_change and count > 0, count - 1)
	surface.surface_label_centered_plain(str(count), Rect2(791, 78, 34, 23), 14, GOLD)
	_button(surface, Rect2(830, 77, 27, 24), "craps_practice_patrons", "+", can_change and count < int(state.craps_max_patrons), count + 1)


static func _draw_payout_popup(surface, result: Dictionary, page: int) -> void:
	surface.hit_regions.clear()
	surface.draw_rect(Rect2(Vector2.ZERO, BOARD), Color("#080f0cc9"))
	var rect := Rect2(226, 96, 448, 290)
	surface.draw_rect(rect, Color("#15241e"))
	surface.draw_rect(rect, Color("#a6905a"), false, 2)
	surface.draw_rect(Rect2(228, 98, 444, 4), Color("#a6905a"))
	var summary := Guide.outcome(result)
	surface.surface_label_plain("ROLL RESULT", Vector2(246, 125), 11, MUTED)
	surface.surface_label_centered_plain(summary.text, Rect2(243, 132, 260, 35), 25, _result_color(summary.kind))
	surface.surface_label_plain(_dice_equation(result), Vector2(520, 155), 18, GOLD)
	surface.surface_label_plain("%d stake back + %d won" % [result.returned, result.won], Vector2(246, 185), 13, INK)
	var rows: Array = result.rows.filter(func(row: Dictionary) -> bool:
		return row.outcome in ["win", "win_working", "push", "refund"])
	var pages := maxi(1, ceili(float(rows.size()) / 2.0))
	page = clampi(page, 0, pages - 1)
	for index in range(page * 2, mini(rows.size(), page * 2 + 2)):
		var row: Dictionary = rows[index]
		var y := 212 + (index % 2) * 51
		surface.draw_line(Vector2(246, y - 11), Vector2(653, y - 11), Color("#425a4e"))
		surface.surface_label_plain(row.label, Vector2(246, y + 3), 13, GOLD)
		surface.surface_label_plain(row.text, Vector2(462, y + 3), 11, TURQUOISE)
		var reason := str(row.get("reason", ""))
		if not reason.is_empty():
			surface.surface_label_plain(reason, Vector2(246, y + 22), 11, INK)
	var other := PackedStringArray()
	if int(result.lost) > 0:
		other.append("%d lost" % int(result.lost))
	if int(result.working) > 0:
		other.append("%d still on the felt" % int(result.working))
	if int(result.adjustment) != 0:
		other.append("Cheat adjustment %d" % int(result.adjustment))
	if not other.is_empty():
		surface.surface_label_plain("   /   ".join(other), Vector2(246, 320), 11, INK)
	if pages > 1:
		_button(surface, Rect2(246, 340, 55, 29), "craps_practice_payout_page", "Prev", page > 0, page - 1)
		surface.surface_label_centered_plain("%d / %d" % [page + 1, pages], Rect2(303, 340, 45, 29), 11, MUTED)
		_button(surface, Rect2(351, 340, 55, 29), "craps_practice_payout_page", "Next", page + 1 < pages, page + 1)
	_button(surface, Rect2(541, 337, 113, 34), "craps_practice_payout_continue", "Continue", true, -1, true)


static func _draw_room(surface, state: Dictionary, progress: float, shooter: Dictionary) -> void:
	# Leave the room visible between the header and the back rail.
	Trim.wash(surface, surface.surface_table_band(0, 53), Color("#362235"), Trim.INK)
	Trim.wash(surface, surface.surface_table_band(53, 63), Color(Trim.INK, 0.1), Color(Trim.INK, 0.58))
	Trim.wash(surface, surface.surface_table_band(116, BOARD.y - 116), Color("#633029"), Trim.INK)
	for y in range(120, 378, 9):
		surface.draw_rect(surface.surface_table_band(y, 1), Color(Trim.INK, 0.14))
	surface.draw_rect(surface.surface_table_band(52, 1), Trim.BRASS)
	Trim.diamond(surface, Vector2(23, 26), Vector2(13, 16), GOLD)
	Trim.diamond(surface, Vector2(23, 26), Vector2(10, 12), Trim.INK)
	for pip in [Vector2(-3, -4), Vector2(3, 4)]:
		surface.draw_circle(Vector2(23, 26) + pip, 2, TURQUOISE)
	var venue := "PRACTICE" if state.craps_table_practice.practice else "STREET" if state.currency == "cash" else str(state.table_name).to_upper()
	surface.surface_label_centered_plain("CRAPS", Rect2(44, 6, 84, 40), 21, INK)
	surface.surface_label_centered_plain(venue, Rect2(135, 6, 110, 40), 12, GOLD)
	var point := int(state.point) if progress >= LAND else int(state.last_roll.get("point_before", state.point))
	_header_value(surface, 255, "SHOOTER", shooter.get("name", state.shooter_name), INK)
	_header_value(surface, 384, "POINT", str(point) if point > 0 else "Off", GOLD)
	if progress < LAND:
		surface.surface_label_centered_plain("DICE IN MOTION", Rect2(514, 9, 234, 34), 14, GOLD)
	else:
		_header_value(surface, 510, "IN PLAY", Guide.amount(state.at_risk_working_stake, state.currency), TURQUOISE if state.at_risk_working_stake else INK)
		_header_value(surface, 638, "NEW BETS", Guide.amount(state.total_wager_cost, state.currency), GOLD if state.total_wager_cost else INK)
	for x in [21, 668]:
		for ring in range(1, 5):
			surface.draw_circle(Vector2(x, 82), ring * 7, Color(1.0, 0.57, 0.14, 0.065))
		surface.draw_line(Vector2(x, 53), Vector2(x, 82), Trim.BRASS, 2)
		surface.draw_circle(Vector2(x, 81), 6, INK)
		surface.draw_colored_polygon([Vector2(x - 6, 70), Vector2(x + 6, 70), Vector2(x + 15, 81), Vector2(x - 15, 81)], GOLD)
		surface.draw_rect(Rect2(x - 15, 79, 30, 3), Trim.BRASS)
	if not state.craps_table_practice.practice:
		var box := Rect2(695, 67, 181, 37)
		Trim.docket(surface, box)
		var text := Guide.amount(state.available_cash, "cash") + " available"
		if progress < LAND:
			text = Guide.amount(state.at_risk_working_stake, state.currency) + " on the felt"
		elif state.currency == "chips":
			var stake := int(state.selected_chip) if Guide.quick_open(state) else int(state.total_wager_cost)
			var needed := maxi(0, stake - int(state.available_chips))
			text = Guide.amount(state.available_chips, "chips") + "   ·   $%d cash" % state.available_cash
			if needed > 0 and needed * int(state.chip_rate) <= int(state.available_cash):
				text = "Uses $%d for %s" % [needed * int(state.chip_rate), Guide.amount(needed, "chips")]
		surface.surface_label_centered_plain(text, box.grow(-6), 14, Trim.INK)


static func _header_value(surface, x: int, label: String, value: String, color: Color) -> void:
	surface.draw_rect(Rect2(x, 11, 1, 31), Color(Trim.BRASS, 0.6))
	surface.surface_label_centered_plain(label, Rect2(x + 4, 4, 116, 18), 11, GOLD)
	surface.surface_label_centered_plain(value, Rect2(x + 4, 20, 116, 26), 17, color)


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
		elif state.phase == "rolling":
			pose = "watching"
		elif actor.get("reaction", "") == "cheer":
			pose = "counter_tap"
		elif actor.get("reaction", "") in ["blame", "groan"]:
			pose = "arms_folded"
		elif fposmod(clock + i, 6.8) > 5.2:
			pose = "chin_touch"

		var t := clock * (1.5 + 0.11 * i) + i * 1.9
		var color: Color = JACKETS[i % JACKETS.size()]
		Cast._draw_table_character(surface, {
			"identity": actor.name, "role": "stickperson" if i == 0 else "patron",
			"skin": [Color("#c49371"), Color("#995135"), Color("#fbbe90"), Color("#b67852")][i % 4],
			"hair": [Color("#251827"), Color("#552820"), Color("#eab976")][i % 3],
			"jacket": Color("#4b2330") if i == 0 else color.lightened(0.05),
			"head_y": 1.2 * sin(t), "gesture_amount": 0.74 + 0.25 * sin(t),
			"accent": GOLD if actor.role == "Shooter" else color.lightened(0.4),
			"silhouette": actor.get("silhouette", ""), "pose": pose,
			"show_shadow": false, "sway_amount": 1.4, "idle_phase": i * 1.9,
			"eye_offset": 2.0 if selected or actor.role == "Shooter" else 1.4 * sin(t * 0.5),
			"blink": fposmod(clock + i * 0.63, 3.1) > 2.94,
		}, Vector2(x + shift, 128), 0.91, clock)
		if i == 0 and state.phase != "rolling":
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
		var width := 76.0 if cast.size() >= 7 else 82.0
		var plate := Rect2(x - width * 0.5, 116, width, 23)
		var has_role: bool = i == 0 or actor.id == shooter.get("id")
		Trim.wash(surface, plate, Color("#64332b") if has_role or selected else Color("#2f1a21"), Trim.INK)
		Trim.rim(surface, plate, GOLD if selected or has_role else Trim.BRASS)
		var name_rect := Rect2(plate.position, Vector2(plate.size.x, 13)) if has_role else plate
		surface.surface_label_centered_plain(str(actor.name).left(14), name_rect, 11, GOLD if selected or has_role else INK)
		if has_role:
			surface.surface_label_centered_plain("Stickperson" if i == 0 else "Shooter", Rect2(plate.position + Vector2(0, 11), Vector2(plate.size.x, 11)), 8, MUTED)
		if i > 0:
			for wager: Dictionary in state.npc_bets:
				if wager.patron_id == actor.id:
					_chip_stack(surface, Vector2(x, 146), int(wager.amount), JACKETS[i % JACKETS.size()].lightened(0.46), 1.0, 8)
					break


static func _draw_felt(surface, state: Dictionary, point: int, progress: float, receipt: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var mode: int = practice.mode
	var drag: Vector2 = state.craps_chip_drag
	var targets := {}
	for i in state.bet_targets.size():
		targets[state.bet_targets[i].id] = i
	var working := {}
	if progress < LAND and state.last_result.has("wagers_at_release"):
		working = state.last_result.wagers_at_release
	else:
		for row: Dictionary in state.working_bet_rows:
			working[row.id] = int(row.stake)
	var focused := {}
	var hint := ""
	_draw_end_rails(surface)
	var preview := ""
	for i in state.craps_quick_bets.size():
		if surface.surface_region_hovered("craps_quick_bet", i) or surface.surface_has_button_focus("craps_quick_bet", i):
			preview = str(state.craps_quick_bets[i].id)
			break
	surface.draw_rect(Rect2(262, 148, 162, 146), Color("#142f26"), false, 2.0)
	surface.surface_label_centered_plain("HARDWAYS", Rect2(263, 151, 160, 21), 12, INK)
	for cell: Dictionary in Layout.cells(mode):
		var id: String = cell.id
		var rect: Rect2 = cell.rect
		var index := int(targets.get(id, -1))
		var can_bet: bool = index >= 0 and state.bet_targets[index].enabled
		var keyboard_stop: bool = cell.end <= 0 and not str(cell.label).is_empty()
		var hover: bool = can_bet and (surface.surface_region_hovered("craps_bet", index) or surface.surface_has_button_focus("craps_bet", index))
		var highlighted: bool = can_bet and (rect.has_point(drag) or hover or id == preview)
		var on: bool = point > 0 and point == cell.number
		if on:
			surface.draw_rect(rect, Color(GOLD, 0.21))
		var draft := int(state.craps_pending_bets.get(id, 0))
		var live := int(working.get(id, 0))
		var offer_pass: bool = id == "pass_line" and mode != 3 and not practice.quick and can_bet and Guide.offer_pass(state)
		var active_line: bool = id in ["pass_line", "dont_pass"] and draft + live > 0
		if active_line:
			surface.draw_rect(rect, Color(TURQUOISE, 0.24))
		if highlighted or offer_pass:
			surface.draw_rect(rect, Color("#8ecd9933") if highlighted else Color("#e8bc7047"))
		elif cell.end == -1:
			surface.draw_rect(rect, Color("#52745124"))
		surface.draw_rect(rect, TURQUOISE if active_line else GOLD if on or highlighted or offer_pass else MARK, false, 2 if active_line or highlighted or offer_pass else 1)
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
	_draw_number_modes(surface, state, hint, receipt)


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
		var puck := rect.position + Vector2(rect.size.x - 5, 9)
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


static func _draw_number_modes(surface, state: Dictionary, hint: String, receipt: Dictionary) -> void:
	var mode: int = state.craps_table_practice.mode
	for index in Layout.NUMBER_MODES.size():
		var rect := Rect2(211 + index * 67, 343, 62, 25)
		_button(surface, rect, "craps_practice_numbers", Layout.NUMBER_MODES[index], not state.interaction_locked, index, index == mode)
	var attention := Rect2(491, 343, 169, 25)
	if bool(state.craps_table_practice.practice):
		var watching: bool = state.craps_table_practice.watched
		var watch := "Dealer watching" if watching else "Dealer calling bets"
		if not str(state.craps_table_practice.gear).is_empty():
			surface.draw_rect(attention, Color("#5e392e") if watching else Color("#23493c"))
			surface.draw_rect(attention, Color("#c58b67") if watching else Color("#729e82"), false)
		surface.surface_label_centered_plain(watch, attention, 11, GOLD if watching else TURQUOISE)
	else:
		var label := "Number bets   /   " + str(Layout.NUMBER_MODES[mode])
		surface.surface_label_centered_plain(label, attention, 11, INK)
	var gear := str(state.craps_table_practice.gear)
	if not receipt.is_empty() and (not gear.is_empty() or state.craps_table_practice.quick):
		surface.surface_label_centered_plain(_roll_strip(receipt), Rect2(214, 370, 446, 13), 11, INK)
	elif not hint.is_empty():
		surface.surface_label_centered_plain(hint, Rect2(214, 370, 446, 13), 10, MUTED)
	elif state.phase == "rolling":
		var prior: Dictionary = state.last_roll.get("shooter", state.craps_last_shooter)
		surface.surface_label_centered_plain(str(Motion.habit(prior)[0]), Rect2(214, 370, 446, 13), 10, MUTED)
	elif state.can_roll and state.player_is_shooter:
		var armed: bool = state.craps_table_practice.gear == "ready"
		surface.surface_label_centered_plain("Tap the red pair to switch" if armed else "Or drag your dice onto the felt", Rect2(214, 370, 446, 13), 10, MUTED)


static func _draw_player(surface, shooter: Dictionary, progress: float) -> void:
	var style := {
		"role": "player", "facing_away": true, "pose": "stock_right" if shooter.get("id") == "player" else "idle",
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
	var reach := rolling and progress < float(shot.style[1]) + 0.31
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
	var practice: Dictionary = state.craps_table_practice
	var armed: bool = practice.gear == "ready"
	var ready: bool = state.can_roll and state.player_is_shooter
	var hand := Motion.ready_hand(shooter, practice.actors.size())
	if ready:
		var rect := Rect2(hand - Vector2(24, 15), Vector2(48, 31))
		var rim := (Color("#e6a381") if practice.watched else TURQUOISE) if armed else Color("#c7aa75a0")
		surface.draw_arc(hand, 24, 0, TAU, 28, rim, 1.4, true)
		if armed:
			surface.surface_add_exact_hit(rect, "craps_practice_switch_dice")
		else:
			surface.surface_add_table_pointer_hit(rect, "craps_practice_toss")
	if drag.is_finite():
		hand = Motion.grip(drag)
	if progress >= 1.0 or dice.size() != 2:
		for i in 2:
			var face: int = int(dice[i]) if dice.size() == 2 and not armed else 3 + i * 2
			Die.draw(surface, hand + Vector2(-8 + i * 16, 0), face, 5.6, Vector3(0, 0, -0.22 + i * 0.44), 0.0, armed)
		return
	var style: Array = shot.style
	var next_hand := Motion.ready_hand(state.shooter, practice.actors.size())
	if progress >= Motion.RETURN - 0.04:
		var rest: Vector2 = shot.rest
		var target := Motion.collected(rest, next_hand, progress)
		_draw_pickup_stick(surface, target, progress, practice.actors.size())
	for i in 2:
		var pose := Motion.die_pose(shot, progress, i)
		var ground: Vector2 = pose.ground
		var tip: Vector2 = pose.tip
		var scale_factor := lerpf(5.6, 11.5, smoothstep(float(style[1]), float(style[1]) + 0.07, progress))
		if progress >= Motion.RETURN:
			ground = Motion.collected(ground, next_hand + Vector2(-8 + i * 16, 0), progress)
			scale_factor = lerpf(scale_factor, 5.6, smoothstep(Motion.RETURN, 1.0, progress))
		var switched: bool = str(roll.get("shot_action", "")) == "dice_switching" and (progress < LAND or roll.get("switch_outcome") == "applied")
		var tilt := -0.36 * smoothstep(float(style[2]), LAND, progress) * (1.0 - smoothstep(Motion.RETURN, 1.0, progress))
		var prior: Array = state.craps_prior_receipt.get("dice", [])
		var face := int(dice[i])
		if progress < float(style[1]):
			face = int(prior[i]) if prior.size() == 2 else 3 + i * 2
		Die.draw(surface, ground, face, scale_factor, Vector3(tip.x + tilt, tip.y, float(pose.angle)), float(pose.lift), switched)


static func _draw_pickup_stick(surface, target: Vector2, progress: float, seats: int) -> void:
	var origin := Vector2(Motion.seat_x(0, seats) + 28, 106)
	var reach := smoothstep(Motion.RETURN - 0.04, Motion.RETURN + 0.01, progress)
	var opacity := reach * (1.0 - smoothstep(0.94, 1.0, progress))
	var tip := origin.lerp(target + Vector2(0, 10), reach)
	var hook := tip + Vector2(-9, -2)
	var shaft := PackedVector2Array([origin, tip, hook])
	surface.draw_polyline(shaft, Color(0.05, 0.10, 0.08, 0.5 * opacity), 4, true)
	surface.draw_polyline(shaft, Color(0.72, 0.56, 0.33, opacity), 2, true)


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


static func draw_panel(surface, state: Dictionary, point: int, progress: float, receipt: Dictionary, lesson: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	Trim.wash(surface, PANEL, Color("#2d202d"), Trim.INK)
	Trim.rim(surface, PANEL, Trim.BRASS)
	if not str(practice.gear).is_empty():
		_draw_switch_panel(surface, state)
		return
	if practice.receipt_open and not receipt.is_empty():
		_draw_receipt_details(surface, receipt, int(practice.receipt_page))
		return
	if practice.quick:
		_draw_table_help(surface, state)
		return
	var landed := progress >= LAND
	if landed and not receipt.is_empty():
		_draw_roll_card(surface, receipt, progress)
	else:
		var title := "Rolling the dice" if not landed else "Choose a bet"
		var detail := "Results appear when they land" if not landed else "Tap a preset or the felt, then Roll"
		var box := Rect2(693, 125, 184, 51)
		Trim.wash(surface, box, Color("#173631"), Color("#142320"))
		surface.surface_label_centered_plain(title, Rect2(699, 127, 172, 26), 17, GOLD)
		surface.surface_label_centered_plain(detail, Rect2(698, 151, 174, 20), 11, INK)
	if not str(practice.actor).is_empty():
		var talk := _conversation(practice, state, point, lesson)
		surface.surface_label_centered_plain(talk.tag, Rect2(693, 212, 184, 18), 11, MUTED)
		surface.surface_label_centered_plain(talk.title, Rect2(692, 230, 186, 26), 19, GOLD)
		for i in talk.lines.size():
			surface.surface_label_centered_plain(talk.lines[i], Rect2(693, 266 + i * 20, 184, 20), 13, INK)
		return
	surface.surface_label_plain("QUICK BETS", Vector2(694, 187), 11, GOLD)
	surface.surface_label_plain("ADD TO FELT", Vector2(811, 187), 10, MUTED)
	var reveal := 1.0 - smoothstep(LAND, RETURN_END, progress) if landed else 0.0
	for i in state.craps_quick_bets.size():
		_draw_quick_bet(surface, state, i, receipt if landed else {}, landed, reveal)


static func _draw_quick_bet(surface, state: Dictionary, index: int, receipt: Dictionary, landed: bool, reveal: float) -> void:
	var offer: Dictionary = state.craps_quick_bets[index]
	var rect := Rect2(693, 193 + index * 58, 184, 54)
	var reason: String = offer.reason
	var enabled := reason.is_empty() and not bool(state.interaction_locked) and not bool(state.craps_payout_open)
	var hover: bool = enabled and (surface.surface_region_hovered("craps_quick_bet", index) or surface.surface_has_button_focus("craps_quick_bet", index))
	var rank: Color = [TURQUOISE, GOLD, CORAL][index]
	var result := Guide.quick_bet_result(offer, receipt, state.craps_quick_bet_outcomes, state.currency)
	var outcome_color := _result_color(str(result.get("kind", "")))
	var pending := int(state.craps_pending_bets.get(offer.id, 0))
	var live := int(state.working_bets.get(offer.id, 0))
	var edge := rank if hover or pending > 0 else Trim.BRASS
	var fill := Trim.INK.lerp(outcome_color, 0.12 if not result.is_empty() else 0.03)
	Trim.wash(surface, rect, fill.lerp(rank, 0.18 if hover else 0.06), fill)
	surface.draw_rect(rect, Color(edge, 0.95 if hover or pending > 0 else 0.64), false)
	Trim.diamond(surface, rect.position + Vector2(7, 9), Vector2(2, 3), rank)
	var title := "%s · %s" % [offer.risk, "Any 7" if index == 2 else str(offer.label)]
	surface.surface_label_plain(title, rect.position + Vector2(13, 13), 12, INK)
	var unit := str(state.currency)
	var cost := Guide.amount(int(offer.amount) + int(offer.pass_amount), unit)
	var chip_box := Rect2(rect.end.x - 62, rect.position.y + 1, 60, 16)
	surface.draw_rect(chip_box, Color(rank, 0.13 if enabled else 0.05))
	if landed:
		surface.surface_label_centered_plain(cost, chip_box, 11, rank if enabled else MUTED)
	var point := int(state.point)
	var goal: String = offer.goal
	if index == 0:
		goal = "Win on %d before 7" % point if point > 0 else "7, 11 win  ·  2, 3, 12 lose"
	surface.surface_label_plain(goal, rect.position + Vector2(7, 26), 11, INK)
	var detail := "Other totals set the point" if index == 0 else "Settles on this roll"
	if int(offer.pass_amount) > 0 and landed:
		detail = "%d %s + %d Pass Line" % [offer.amount, "Field" if index == 1 else "Any 7", offer.pass_amount]
	if live > 0:
		detail = Guide.amount(live, unit) + " in play"
	elif not reason.is_empty() and landed:
		detail = "Pass Line opens next hand" if reason == "Next hand" else reason.replace("That wager exceeds the posted table maximum.", "Table maximum reached")
	if pending > 0:
		detail = "%s · %s staged" % [detail, Guide.amount(pending, unit)] if int(offer.pass_amount) > 0 else Guide.amount(pending, unit) + " staged"
	surface.surface_label_centered_plain(detail, Rect2(rect.position + Vector2(5, 28), Vector2(174, 12)), 10, GOLD if pending > 0 else MUTED)
	var band := Rect2(rect.position + Vector2(1, 40), Vector2(182, 13))
	if not result.is_empty():
		surface.draw_rect(band, Color(outcome_color, 0.16 + 0.35 * reveal))
	var status := str(result.get("text", " " if landed else "Dice rolling…"))
	surface.surface_label_centered_plain(status, band, 10, outcome_color)
	if enabled:
		surface.surface_add_focusable_hit(rect, "craps_quick_bet", index)


static func _conversation(practice: Dictionary, state: Dictionary, point: int, lesson: Dictionary) -> Dictionary:
	for person: Dictionary in practice.actors:
		if person.id != practice.actor:
			continue
		var lines: Array = lesson.lines
		if person.role == "Shooter":
			lines = ["I've got the dice.", "I need %d before 7." % point if point > 0 else "This throw opens the hand.", "You can bet on my roll."]
		elif person.id != "dealer":
			lines = ["I like " + str(person.bet) + ".", ("The dealer's watching." if practice.watched else "The dealer's calling bets.") if practice.practice else "I wait for a clean roll."]
			if person.get("reaction", "") == "cheer":
				lines.append("Keep this hand going.")
			elif person.get("reaction", "") == "blame":
				lines.append("That throw cost me.")
			elif not state.last_roll.is_empty():
				lines.append("The last throw was %d." % int(state.last_roll.total))
		return {"tag": str(person.role).to_upper(), "title": str(person.name).left(16), "lines": lines, "next": lesson.next}
	return lesson


static func _draw_table_help(surface, state: Dictionary) -> void:
	surface.surface_label_plain("Betting beyond Pass", Vector2(698, 149), 17, GOLD)
	var labels := [
		["Come", "Starts its own point."],
		["Don't Pass / Don't Come", "Wager against the shooter."],
		["Field and props", "Check the bet's payout on felt."],
		["Place, Buy, Lay and Odds", "Change the numbered boxes."],
	]
	for i in labels.size():
		var y := 181.0 + i * 43.0
		surface.draw_line(Vector2(698, y - 16), Vector2(872, y - 16), Color("#425a4e"))
		surface.surface_label_plain(labels[i][0], Vector2(698, y), 12, TURQUOISE)
		surface.surface_label_plain(labels[i][1], Vector2(698, y + 16), 11, INK)
	surface.surface_label_plain("Working stakes  %d" % int(state.at_risk_working_stake), Vector2(698, 356), 11, MUTED)


static func _result_color(kind: String) -> Color:
	match kind:
		"win":
			return TURQUOISE
		"loss":
			return CORAL
		"working":
			return GOLD
	return INK


static func _draw_roll_card(surface, result: Dictionary, progress: float) -> void:
	var summary := Guide.outcome(result)
	var tint := _result_color(summary.kind)
	var rect := Rect2(693, 125, 184, 51)
	var flash := 0.0 if progress < LAND else 1.0 - smoothstep(LAND, RETURN_END, progress)
	surface.draw_rect(rect, Color(tint, 0.08 + flash * 0.18))
	surface.draw_rect(rect, Color(tint, 0.62), false)
	var dice: Array = result.dice
	if dice.size() == 2:
		for i in 2:
			Die.draw(surface, Vector2(713 + i * 25, 137), int(dice[i]), 8, Vector3(-0.36, 0, -0.1 + i * 0.2), flash * 2, false)
	surface.surface_label_centered_plain("= %d" % result.total, Rect2(751, 126, 48, 23), 16, INK)
	_button(surface, Rect2(811, 127, 59, 20), "craps_practice_receipt", "Details", true)
	surface.surface_label_centered_plain(str(summary.text).to_upper(), Rect2(699, 147, 172, 17), 14 + roundi(1.5 * flash), tint)
	surface.surface_label_centered_plain(result.call, Rect2(696, 163, 178, 12), 10, INK)


static func _draw_receipt_details(surface, result: Dictionary, page: int) -> void:
	surface.surface_label_plain("Wager results", Vector2(698, 143), 17, GOLD)
	_button(surface, Rect2(818, 127, 55, 23), "craps_practice_receipt", "Back", true)
	surface.surface_label_plain(_dice_equation(result), Vector2(698, 169), 17, INK)
	surface.surface_label_plain(result.call, Vector2(698, 188), 11, MUTED)
	var rows: Array = result.rows
	var pages := maxi(1, ceili(float(rows.size()) / 4.0))
	page = clampi(page, 0, pages - 1)
	for index in range(page * 4, mini(rows.size(), page * 4 + 4)):
		var row: Dictionary = rows[index]
		var y := 212 + (index % 4) * 34
		var tint := Color("#ecaa89") if row.outcome == "loss" else TURQUOISE if row.outcome in ["win", "win_working", "push", "refund"] else GOLD
		surface.draw_line(Vector2(698, y - 14), Vector2(872, y - 14), Color("#425a4e"))
		surface.surface_label_plain(row.label, Vector2(698, y), 11, tint)
		surface.surface_label_plain(row.text, Vector2(698, y + 14), 10, INK)
	if rows.is_empty():
		var empty := "You had no wager on this roll." if bool(result.get("known_wagers", true)) else "Wager details unavailable."
		surface.surface_label_plain(empty, Vector2(698, 220), 11, MUTED)
	if pages > 1:
		_button(surface, Rect2(698, 343, 48, 21), "craps_practice_receipt_page", "Prev", page > 0, page - 1)
		surface.surface_label_centered_plain("%d / %d" % [page + 1, pages], Rect2(750, 343, 69, 21), 10, MUTED)
		_button(surface, Rect2(824, 343, 48, 21), "craps_practice_receipt_page", "Next", page + 1 < pages, page + 1)


static func _dice_equation(result: Dictionary) -> String:
	var dice: Array = result.dice
	return "%d + %d = %d" % [dice[0], dice[1], result.total] if dice.size() == 2 else "Rolled %d" % int(result.total)


static func _roll_strip(result: Dictionary) -> String:
	var labels := PackedStringArray([_dice_equation(result), Guide.outcome(result).text])
	if int(result.working) > 0:
		labels.append(Guide.amount(result.working, result.currency) + " in play")
	return "   /   ".join(labels)


static func _draw_switch_panel(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var armed: bool = practice.gear == "ready"
	var watched: bool = practice.watched
	var unlocked := not bool(state.interaction_locked)
	var accent := Color("#ecaa89") if watched else TURQUOISE
	surface.surface_label_plain("Switch the dice", Vector2(698, 149), 18, GOLD)
	for i in 3:
		var rect := Rect2(697 + i * 60, 160, 55, 22)
		var active: bool = i == 0 if not armed else (i == 1 if watched else i == 2)
		surface.draw_rect(rect, Color("#324338") if active else Color("#1f2e27"))
		surface.draw_rect(rect, GOLD if active else Color("#43594d"), false)
		surface.surface_label_centered_plain(["Prep", "Read", "Switch"][i], rect, 10, INK if active else MUTED)
	if not state.craps_switching_available:
		_status_band(surface, "Kit unavailable", "The cup was confiscated.", Color("#ecaa89"))
		surface.surface_label_plain("Start a new practice session", Vector2(698, 249), 11, INK)
		surface.surface_label_plain("to try the switch again.", Vector2(698, 266), 11, INK)
	elif armed:
		_status_band(surface, "Dealer watching" if watched else "Switch window open", "Wait for the bets call" if watched else "The dealer is calling bets", accent)
		surface.surface_label_plain("Caught? Lose the cup and gain Heat." if watched else "Tap the red pair or use the button.", Vector2(698, 249), 10, INK)
		surface.surface_label_plain("The loaded pair tilts your odds.", Vector2(698, 266), 10, INK)
		if watched:
			_button(surface, Rect2(697, 279, 176, 30), "craps_practice_wait", "Wait for the call", unlocked, -1, true)
		_button(surface, Rect2(697, 314, 176, 30), "craps_practice_commit", "Risk the switch" if watched else "Switch & throw", unlocked and practice.can_prepare, -1, not watched)
	else:
		var detail := "Swap in the loaded pair." if practice.can_prepare else "Set a line bet on your throw." if state.player_is_shooter else "The shooter must have the kit."
		_status_band(surface, "False-Bottom Cup", detail, GOLD)
		surface.surface_label_plain("Fit the dice with your Calipers.", Vector2(698, 249), 11, INK)
		surface.surface_label_plain("Mags' dice add more bias.", Vector2(698, 266), 11, INK)
		_button(surface, Rect2(697, 279, 176, 33), "craps_practice_prepare", "Prepare the cup", unlocked and practice.can_prepare, -1, practice.can_prepare)
	surface.surface_label_plain("HEAT   %d" % int(practice.heat), Vector2(698, 359), 10, MUTED)


static func _status_band(surface, title: String, detail: String, accent: Color) -> void:
	var rect := Rect2(696, 192, 178, 40)
	surface.draw_rect(rect, Color(accent, 0.12))
	surface.draw_rect(rect, Color(accent, 0.48), false)
	surface.surface_label_plain(title, Vector2(705, 208), 13, accent)
	surface.surface_label_plain(detail, Vector2(705, 224), 10, INK)


static func draw_controls(surface, state: Dictionary, lesson: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var unlocked := not bool(state.interaction_locked)
	var denominations: Array = state.chip_denominations
	Trim.wash(surface, surface.surface_table_band(383, 91), Color("#30202a"), Trim.INK)
	var rack := Rect2(22, 383, 330, 43)
	Trim.wash(surface, rack, Trim.INK, Color("#38222b"))
	Trim.rim(surface, rack, Trim.BRASS)
	for i in mini(denominations.size(), 6):
		var center := Vector2(48 + i * 53, 403)
		var selected: bool = denominations[i] == state.selected_chip
		var hovered: bool = surface.surface_region_hovered("craps_practice_chip", i) or surface.surface_has_button_focus("craps_chip", i)
		var color: Color = CHIPS[i] if unlocked else CHIPS[i].darkened(0.4)
		Trim.chip(surface, center, int(denominations[i]), 16, color, selected or hovered)
		if unlocked:
			var hit := Rect2(center - Vector2(24, 20), Vector2(48, 40))
			surface.surface_add_focusable_hit(hit, "craps_chip", i)
			surface.surface_add_table_pointer_hit(hit, "craps_practice_chip", i)

	_button(surface, Rect2(365, 385, 61, 36), "craps_undo", "Undo", state.can_undo)
	_button(surface, Rect2(433, 385, 95, 36), "craps_practice_bets", "Back" if practice.quick else "Bet guide", unlocked)
	var offer := unlocked and Guide.offer_pass(state)
	if offer and not state.player_is_shooter:
		_button(surface, Rect2(535, 385, 126, 36), "craps_throw", "Watch roll", state.can_roll)
	elif state.player_is_shooter:
		_button(surface, Rect2(535, 385, 126, 36), "craps_pass_dice", "Give up dice", state.can_pass_dice)
	else:
		surface.surface_label_centered_plain("Their throw", Rect2(535, 385, 126, 36), 12, MUTED)
	if not str(practice.gear).is_empty() or not str(practice.actor).is_empty():
		_button(surface, Rect2(22, 435, 101, 29), "craps_practice_close", "Back to felt", unlocked)
	elif practice.quick:
		_button(surface, Rect2(22, 435, 96, 29), "craps_clear", "Clear draft", state.can_clear)
		_button(surface, Rect2(126, 435, 86, 29), "craps_rebet", "Re-bet", state.can_rebet)
		_button(surface, Rect2(220, 435, 112, 29), "craps_working_toggle", "Working on" if state.working_on_come_out else "Working off", unlocked)
	else:
		var hint := "Add the two dice to get your total." if state.phase == "rolling" else str(lesson.next)
		var receipt := Guide.visible_result(state, state.phase != "rolling")
		var switch_outcome := str(receipt.get("switch_outcome", ""))
		if not switch_outcome.is_empty() and state.phase != "rolling":
			var notice := "Caught · Cup confiscated" if switch_outcome == "caught" else "Switch held · Cup kept"
			hint = "%s   ·   +%d Heat" % [notice, int(receipt.cheat_heat)]
		surface.surface_label_centered_plain(hint, Rect2(22, 433, 639, 30), 14, INK)
	_draw_primary(surface, state, offer)
	var secondary := Rect2(685, 434, 200, 30)
	if not bool(practice.practice):
		draw_live_view_button(surface, state, secondary, "All controls")
		return
	_draw_kit(surface, Rect2(685, 434, 89, 30), unlocked, practice)
	var enabled := bool(state.craps_practice_auto_enabled)
	_button(surface, Rect2(780, 434, 105, 30), "craps_practice_auto_throw", "Stop auto" if enabled else "Auto throw", enabled or state.can_roll, -1, enabled)


static func _draw_primary(surface, state: Dictionary, offer: bool) -> void:
	var rect := Rect2(685, 380, 200, 46)
	var direct := offer and Guide.quick_open(state)
	var action := "craps_line_roll" if direct else "craps_pass_line" if offer else "craps_throw"
	var enabled := Guide.stake_warning(state).is_empty() if offer else bool(state.can_roll)
	var label := "ROLL DICE" if int(state.point) == 0 else "ROLL AGAIN"
	var detail := ""
	if state.interaction_locked:
		label = "ROLLING..." if state.phase == "rolling" else "TABLE PAUSED"
	elif offer:
		label = "BET & ROLL" if direct else "ADD PASS LINE"
		detail = Guide.amount(state.selected_chip, state.currency) + " on Pass Line" if enabled else Guide.stake_warning(state)
	elif not state.player_is_shooter and int(state.at_risk_working_stake) + int(state.total_wager_cost) == 0:
		label = "WATCH ROLL"
	elif int(state.total_wager_cost) > 0:
		detail = Guide.amount(state.total_wager_cost, state.currency) + " ready"
	elif int(state.at_risk_working_stake) > 0:
		detail = "No new bet"
	if state.craps_payout_open:
		surface.surface_set_button_focus_default("craps_practice_payout_continue", -1)
	elif enabled:
		surface.surface_set_button_focus_default(action, -1)
	var hover: bool = enabled and surface.surface_region_hovered(action, -1)
	var focus: bool = enabled and surface.surface_has_button_focus(action, -1)
	var tint := TURQUOISE.lightened(0.16) if hover else TURQUOISE
	Trim.key(surface, rect, "", tint, enabled, true, hover)
	if focus:
		surface.draw_rect(rect.grow(-3), Trim.INK, false, 1)
	var ink := Trim.INK if enabled else MUTED
	var title_box := rect if detail.is_empty() else Rect2(691, 381, 188, 25)
	surface.surface_label_centered_plain(label, title_box, 18, ink)
	if not detail.is_empty():
		surface.surface_label_centered_plain(detail, Rect2(691, 404, 188, 18), 13, ink)
	if enabled:
		surface.surface_add_focusable_hit(rect, action, -1)


static func draw_live_view_button(surface, state: Dictionary, rect: Rect2, label: String) -> void:
	_button(surface, rect, "craps_tabletop_controls", label, not bool(state.get("interaction_locked", false)))


static func _draw_kit(surface, rect: Rect2, unlocked: bool, practice: Dictionary) -> void:
	_button(surface, rect, "craps_practice_gear", "     Dice kit", unlocked, -1, not str(practice.gear).is_empty())
	var origin := rect.position + Vector2(6, 9)
	surface.draw_colored_polygon(PackedVector2Array([origin, origin + Vector2(16, 0), origin + Vector2(13, 13), origin + Vector2(3, 13)]), Color("#9b7150"))
	surface.draw_line(origin, origin + Vector2(16, 0), GOLD, 1.5, true)
	surface.draw_line(origin + Vector2(3, 11), origin + Vector2(13, 11), Color("#472e23"), 1.0, true)


static func _button(surface, rect: Rect2, action: String, label: String, enabled: bool, index := -1, selected := false) -> void:
	var focus: bool = surface.surface_has_button_focus(action, index)
	var hover: bool = surface.surface_region_hovered(action, index) and enabled
	Trim.key(surface, rect, label.to_upper(), GOLD if selected or focus or hover else INK, enabled, selected, hover or focus)
	if enabled:
		surface.surface_add_focusable_hit(rect, action, index)
