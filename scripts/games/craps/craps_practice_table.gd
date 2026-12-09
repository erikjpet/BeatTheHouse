extends RefCounted
## First-play casino presentation. The Craps host still owns bets and throws.

const INK := Color("#f4eada")
const MUTED := Color("#a8c1b5")
const GOLD := Color("#e8bc70")
const TURQUOISE := Color("#91debd")
const PANEL := Rect2(680, 141, 206, 226)
const PASS := Rect2(112, 214, 504, 90)

static func actors(table: Dictionary, shooter: Dictionary) -> Array[Dictionary]:
	var roster: Array[Dictionary] = [{"id": "dealer", "name": str(table.dealer_name), "role": "Stickperson"}]
	for person: Dictionary in table.get("patrons", []):
		var is_shooter: bool = person.id == shooter.get("id")
		roster.append({
			"id": str(person.id), "name": str(person.name), "role": "Shooter" if is_shooter else "Patron",
			"seat": int(person.seat), "bet": str(person.preferred_bet).replace("_", " ").capitalize(),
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


static func draw_rail(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var cast: Array = practice.actors
	var width := minf(138.0, 846.0 / maxf(1.0, float(cast.size())))
	var left := (900.0 - width * cast.size()) / 2.0
	for i in cast.size():
		var actor: Dictionary = cast[i]
		var selected: bool = practice.actor == actor.id
		var rect := Rect2(left + width * i + 2.0, 68.0, width - 4.0, 36.0)
		_button(surface, rect, "craps_practice_talk", "", not state.interaction_locked, i, selected)
		surface.draw_circle(Vector2(rect.position.x + 13.0, rect.get_center().y), 4.5, GOLD if actor.role == "Shooter" else TURQUOISE)
		surface.surface_label_plain(str(actor.name).left(14), rect.position + Vector2(23, 14), 12, INK)
		surface.surface_label_plain(actor.role, rect.position + Vector2(23, 29), 10, MUTED)


static func draw_first_hand(surface, state: Dictionary) -> void:
	var point := int(state.point)
	var pending := int(state.craps_pending_bets.get("pass_line", 0))
	var working := int(state.working_bets.get("pass_line", 0))
	var pass_index: int = state.bet_targets.find_custom(func(bet: Dictionary) -> bool: return bet.id == "pass_line")
	var allowed := pass_index >= 0 and bool(state.bet_targets[pass_index].enabled)
	surface.draw_rect(Rect2(112, 123, 504, 80), Color("#113e34"))
	var dice: Array = state.last_roll.get("dice", [])
	var rolling: bool = state.phase == "rolling" and not state.reduce_motion
	if dice.size() == 2:
		var progress := 1.0
		if rolling and surface.surface_animation_active("craps_roll"):
			progress = float(surface.surface_animation_progress("craps_roll"))
		for i in 2:
			var x := lerpf(182.0 + i * 52.0, 326.0 + i * 50.0, smoothstep(0.0, 0.85, progress))
			var rect := Rect2(x, 144.0 - sin(progress * PI) * (12.0 + i * 5.0), 33, 33)
			surface.draw_rect(rect, Color("#f4eee1"))
			surface.draw_rect(rect, GOLD, false, 2)
			if not rolling or progress >= 0.85:
				surface.surface_label_centered_plain(str(dice[i]), rect, 19, Color("#172a22"))
	else:
		surface.surface_label_centered_plain("Dice ready for " + str(state.shooter_name), Rect2(112, 135, 504, 54), 19, INK)
	_button(surface, PASS, "craps_bet", "", allowed, pass_index, working > 0 or pending > 0)
	surface.surface_label_centered_plain("PASS LINE", Rect2(112, 219, 504, 35), 25, INK)
	var prompt := "Place your chip"
	if working > 0:
		prompt = "%d chips working Ãƒâ€šÃ‚Â· Hit %d before 7" % [working, point]
	elif pending > 0:
		prompt = "%d chips staged Ãƒâ€šÃ‚Â· Throw to start" % pending
	surface.surface_label_centered_plain(prompt, Rect2(112, 259, 504, 34), 16, TURQUOISE)


static func draw_panel(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var gear: String = practice.gear
	var actor_id: String = practice.actor
	var point := int(state.point)
	surface.draw_rect(PANEL, Color("#101f1a"))
	surface.draw_rect(PANEL, Color("#53776a"), false, 1)
	var title := "Come-out roll" if point == 0 else "Point %d" % point
	var lines := PackedStringArray(["7 or 11 wins.", "2, 3 or 12 loses.", "Any other total is the point."] if point == 0 else ["Roll %d before 7 to win." % point, "Other numbers keep", "your Pass Line bet live."])
	var result: Dictionary = state.last_result
	if not result.is_empty() and not (state.phase == "rolling" and not state.reduce_motion):
		var credit := int(state.last_payout)
		lines.append("Last throw  %d" % int(state.last_roll.get("total", 0)))
		if credit > 0:
			lines.append("Returned  %d chips" % credit)
			lines.append("Stake %d Ãƒâ€šÃ‚Â· Profit %d" % [state.last_returned_stake, maxi(0, credit - int(state.last_returned_stake))])
		elif int(state.last_net) < 0 and int(state.at_risk_working_stake) == 0:
			lines.append("Lost %d chips" % absi(int(state.last_net)))
		elif int(state.at_risk_working_stake) > 0:
			lines.append("%d chips still working" % int(state.at_risk_working_stake))
	if not gear.is_empty():
		title = "Dice switch"
		if not state.craps_switching_available:
			lines = PackedStringArray(["The switch kit is gone.", "Start fresh in Games", "to try another switch."])
		elif gear == "ready" and practice.watched:
			lines = PackedStringArray(["WATCHED", "The dealer is watching.", "Wait for the call", "or risk a caught switch."])
		elif gear == "ready":
			lines = PackedStringArray(["CLEAR", "The dealer calls bets.", "Switch on this throw.", "The dice can still lose."])
		else:
			lines = PackedStringArray(["Calipers + False-Bottom Cup", "MagsÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ Dice boost the bias.", "Prepare on your throw.", "A caught switch costs gear."])
	elif not actor_id.is_empty():
		for person: Dictionary in practice.actors:
			if person.id != actor_id:
				continue
			title = person.name
			if person.role == "Shooter":
				lines = PackedStringArray(["IÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢m shooting this hand.", "Hit %d before 7." % point if point else "WeÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢re coming out.", "You can bet on my roll."])
			elif person.id != "dealer":
				lines = PackedStringArray(["I like " + str(person.bet) + ".", "The dealer is watching." if practice.watched else "The dealer is calling bets."])
				if not state.last_roll.is_empty():
					lines.append("Last roll was %d." % int(state.last_roll.total))
			break
	surface.surface_label_plain(title.left(16), PANEL.position + Vector2(13, 31), 20, GOLD)
	for i in lines.size():
		surface.surface_label_plain(lines[i], PANEL.position + Vector2(13, 59 + i * 20), 12, TURQUOISE if lines[i] == "CLEAR" else INK)
	var cheat := str(result.get("skill_outcome", ""))
	if not cheat.is_empty() and not (state.phase == "rolling" and not state.reduce_motion):
		var status := "Switch held" if cheat == "applied" else "Switch caught"
		surface.surface_label_plain("%s Ãƒâ€šÃ‚Â· +%d Heat" % [status, int(result.get("cheat_heat", 0))], PANEL.position + Vector2(13, 189), 12, GOLD)
	surface.surface_label_plain("Heat %d  Ãƒâ€šÃ‚Â·  %s shoots" % [practice.heat, str(state.shooter_name).left(12)], PANEL.position + Vector2(13, 212), 12, MUTED)


static func draw_controls(surface, state: Dictionary) -> void:
	var practice: Dictionary = state.craps_table_practice
	var unlocked := not bool(state.interaction_locked)
	var denominations: Array = state.chip_denominations
	for i in mini(denominations.size(), 6):
		_button(surface, Rect2(38 + i * 76, 385, 69, 32), "craps_chip", str(denominations[i]), unlocked, i, denominations[i] == state.selected_chip)
	_button(surface, Rect2(502, 385, 72, 32), "craps_undo", "Undo", state.can_undo)
	_button(surface, Rect2(582, 385, 96, 32), "craps_practice_bets", "Guide" if practice.quick else "More bets", unlocked)
	_button(surface, Rect2(687, 385, 92, 32), "craps_pass_dice", "Pass dice", state.can_pass_dice)
	_button(surface, Rect2(788, 385, 98, 32), "craps_practice_gear", "Gear", unlocked, -1, not str(practice.gear).is_empty())
	if not str(practice.gear).is_empty() or not str(practice.actor).is_empty():
		_button(surface, Rect2(38, 426, 96, 35), "craps_practice_close", "Back to felt", unlocked)
	if practice.gear == "ready":
		_button(surface, Rect2(145, 426, 110, 35), "craps_practice_wait", "Wait for call", unlocked and practice.watched)
		_button(surface, Rect2(266, 426, 136, 35), "craps_practice_commit", "Switch & throw", unlocked and practice.can_prepare, -1, not practice.watched)
	elif not str(practice.gear).is_empty():
		_button(surface, Rect2(145, 426, 122, 35), "craps_practice_prepare", "Prepare switch", unlocked and practice.can_prepare)
	elif practice.quick:
		_button(surface, Rect2(145, 426, 104, 35), "craps_clear", "Clear draft", state.can_clear)
		_button(surface, Rect2(257, 426, 104, 35), "craps_rebet", "Re-bet", state.can_rebet)
		_button(surface, Rect2(369, 426, 124, 35), "craps_working_toggle", "Working on" if state.working_on_come_out else "Working off", unlocked)
	surface.surface_set_button_focus_default("craps_bet")
	_button(surface, Rect2(682, 424, 204, 39), "craps_throw",
		"Throw clean" if practice.gear == "ready" else "Throw" if state.player_is_shooter else "Call roll", state.can_roll, -1, state.can_roll)


static func _button(surface, rect: Rect2, action: String, label: String, enabled: bool, index := -1, selected := false) -> void:
	var focus: bool = surface.surface_has_button_focus(action, index)
	surface.draw_rect(rect, Color("#634a25") if selected else Color("#203c33") if enabled else Color("#182c26"))
	surface.draw_rect(rect, GOLD if selected or focus else Color("#517c6d"), false, 2.0 if focus else 1.0)
	if not label.is_empty():
		surface.surface_label_centered_plain(label, rect, 14, INK if enabled else MUTED)
	if enabled:
		surface.surface_add_focusable_hit(rect, action, index)
