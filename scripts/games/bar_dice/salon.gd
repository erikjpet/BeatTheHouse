extends "res://scripts/games/salon_trim.gd"

const Duel := preload("res://scripts/games/bar_dice/duel.gd")
const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Die := preload("res://scripts/games/table_die.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const REST_TILT := -0.36
const ETCH := Color("#c2c79865")
const WOOD := Color("#51212a")
const SEATS := [284, 447, 610]
const CHIPS := [Color("#b13f48"), Color("#258785"), Color("#424a81"), Color("#944570"), Color("#c27332")]


static func draw(s, state: Dictionary) -> void:
	var clock: float = s.surface_flicker()
	var progress: float = s.surface_animation_progress("bar_dice_tumble")
	var rolling := progress < 0.77
	var result: bool = state.phase == "settled" and not rolling
	_room(s, state, clock, progress, result)
	_table(s)
	_rail(s, state, result)
	_score(s, state, rolling, result)
	_hands(s, state, progress)
	_controls(s, state, rolling, result)
	if result and progress < 1.0:
		_payout(s, state, inverse_lerp(0.77, 1.0, progress))


static func _amount(state: Dictionary, value: int) -> String:
	return Text.format_currency_amount(state.wager_currency, value)


static func _room(s, state: Dictionary, clock: float, progress: float, result: bool) -> void:
	wash(s, Rect2(0, 0, 900, 430), Color("#110e1c"), WOOD)
	# Backlit liquor shelves behind the banquette.
	for row in 2:
		var bottom := 78 + row * 35
		wash(s, Rect2(0, bottom - 35, 900, 35), Color("#211127"), Color("#7b3731"))
		for i in 50:
			var x := 5 + i * 18
			if x > 212 and x < 687:
				continue
			var h := 10 + posmod(i * 19 + row * 7, 12)
			var glass: Color = [Color("#287069"), Color("#904525"), Color("#514067"), Color("#54202c")][(i + row) % 4]
			s.draw_rect(Rect2(x + 3, bottom - h - 8, 5, 9), glass)
			s.draw_rect(Rect2(x + 3, bottom - h - 9, 5, 3), BRASS)
			s.draw_rect(Rect2(x, bottom - h, 11, h), glass)
			s.draw_rect(Rect2(x, bottom - h * 0.7, 11, 6), Color(GOLD, 0.40))
			s.draw_rect(Rect2(x + 1, bottom - h + 1, 1, h - 2), Color(IVORY, 0.42))
		s.draw_rect(Rect2(0, bottom, 900, 4), INK)
		s.draw_rect(Rect2(0, bottom, 900, 1), BRASS)
	for i in 3:
		var x := float(SEATS[i])
		wash(s, Rect2(x - 82, 37, 164, 81), Color("#241220"), Color("#771e35"))
		for k in range(-4, 5):
			diamond(s, Vector2(x + k * 18, 75), Vector2(9, 34), Color("#44182b"))
		s.draw_rect(Rect2(x - 82, 37, 3, 82), BRASS)
		var playing: bool = i == state.stage
		var patron: Dictionary = state.patrons[i]
		var pose := "idle"
		if playing:
			s.draw_circle(Vector2(x, 94), 48, Color(GOLD, 0.12))
			pose = "counter_tap" if progress < 0.77 else "rub_hands"
			if result:
				pose = "head_scratch" if state.outcome == "win" else "stretch" if state.outcome == "lose" else "chin_touch"
		elif patron.get("tell_active", false) or not state.challenge.is_empty() and patron.watching:
			pose = "watching"
		elif i < state.stage:
			pose = "arms_folded"
		elif fposmod(clock + i, 5.6) > 3.9:
			pose = "chin_touch"
		_person(s, patron, Vector2(x, 120), i, clock, pose, playing)
	_person(s, {"name": state.dealer_name}, Vector2(102, 123), 3, clock,
		"watching" if state.pit_boss_watched or not state.challenge.is_empty() else "adjust_cuff", false)
	for x in [190, 704]:
		var glow := 0.064 + 0.008 * sin(clock * 1.8 + x)
		for j in range(1, 5):
			s.draw_circle(Vector2(x, 62), j * 9, Color(1.0, 0.57, 0.14, glow))
		s.draw_line(Vector2(x, 37), Vector2(x, 60), BRASS, 2)
		s.draw_circle(Vector2(x, 62), 7, IVORY)
		s.draw_colored_polygon([Vector2(x - 6, 49), Vector2(x + 6, 49), Vector2(x + 18, 62), Vector2(x - 18, 62)], GOLD)
		s.draw_rect(Rect2(x - 18, 60, 36, 3), BRASS)
	var line := 0
	if result:
		line = 4 if state.outcome == "win" else 5 if state.outcome == "lose" else 3
	elif state.phase == "select" and progress >= 0.77:
		line = int(state.shake_number)
	var note := Rect2(720, 54, 166, 43)
	docket(s, note)
	s.surface_label_centered_plain(state.opponent_name.to_upper(), Rect2(727, 57, 152, 14), 10, WOOD)
	s.surface_label_centered_plain(state.patrons[state.stage].lines[line], Rect2(727, 70, 152, 21), 12, INK)
	# Leave the right edge clear for the game's shared Leave control.
	wash(s, Rect2(0, 0, 900, 37), Color("#302033"), INK)
	s.draw_rect(Rect2(0, 36, 900, 2), BRASS)
	diamond(s, Vector2(25, 18), Vector2(12, 15), GOLD)
	diamond(s, Vector2(25, 18), Vector2(9, 11), INK)
	for pip in [Vector2.ZERO, Vector2(-3, -4), Vector2(3, -4), Vector2(-3, 4), Vector2(3, 4)]:
		s.draw_circle(Vector2(25, 18) + pip, 1.4, MINT)
	s.surface_label_centered("BAR DICE", Rect2(45, 0, 120, 36), 20, IVORY)
	s.surface_label_centered("H I G H   F I V E", Rect2(171, 0, 126, 36), 12, GOLD)
	s.surface_label_centered("Highest total wins   ·   Ties return your bet", Rect2(302, 0, 350, 36), 13, IVORY)
	s.surface_label_centered("HEAT  %d" % state.suspicion_level, Rect2(673, 0, 119, 36), 13, ROSE if state.suspicion_level > 0 else GOLD)


static func _person(s, who: Dictionary, at: Vector2, i: int, clock: float, pose: String, active: bool) -> void:
	var anim := clock * (2.1 + 0.3 * i) + i * 1.7
	Cast._draw_table_character(s, {
		"identity": who.name, "role": "bartender" if i == 3 else "patron",
		"silhouette": who.get("silhouette", ""), "pose": pose,
		"skin": [Color("#db9f78"), Color("#9a5d46"), Color("#ffc6a3"), Color("#ba7852")][i],
		"jacket": [Color("#297676"), Color("#963248"), Color("#604285"), Color("#1b1b26")][i],
		"hair": [Color("#642a24"), Color("#161427"), Color("#dfba8f"), Color("#2e1720")][i],
		"accent": GOLD if active else MINT, "show_shadow": false, "idle_phase": float(i),
		"eye_offset": 1.7 * sin(anim * 0.42), "head_y": 1.3 * sin(anim),
		"blink": fposmod(clock + 0.83 * i, 3.4) > 3.22, "gesture_amount": 0.76 + 0.24 * sin(anim * 1.4),
	}, at, 1.0 if active else 0.88, clock)


static func _table(s) -> void:
	wash(s, Rect2(0, 111, 900, 232), Color("#74322b"), Color("#2b131c"))
	for y in range(118, 340, 8):
		s.draw_line(Vector2(0, y), Vector2(900, y), Color(INK, 0.20))
	var field := Rect2(143, 133, 570, 179)
	s.draw_rect(field.grow(6), INK)
	s.draw_rect(field.grow(4), BRASS)
	s.draw_rect(field.grow(3), Color("#0c302b"))
	wash(s, field, Color("#063837"), Color("#095e4b"))
	rim(s, field.grow(-4), ETCH)
	for y in [213, 216]:
		s.draw_line(Vector2(157, y), Vector2(699, y), ETCH)
	for x in [155, 701]:
		diamond(s, Vector2(x, 214.5), Vector2(4, 5), GOLD)


static func _rail(s, state: Dictionary, result: bool) -> void:
	wash(s, Rect2(0, 109, 900, 18), Color("#7c3432"), Color("#331620"))
	for y in [109, 126]:
		s.draw_rect(Rect2(0, y, 900, 1), GOLD)
	for i in 3:
		var x := float(SEATS[i])
		var active: bool = i == state.stage
		var cleared: bool = i < state.stage or active and result and state.outcome == "win"
		var paint := MINT if cleared else GOLD if active else BRASS
		var plate := Rect2(x - 60, 103, 120, 23)
		wash(s, plate, WOOD, INK)
		rim(s, plate, paint)
		diamond(s, Vector2(x - 45, 114), Vector2(5, 6), paint)
		s.surface_label_centered("%s%s" % [state.patrons[i].name.to_upper(), "  OUT" if cleared else ""], plate, 12, paint if active or cleared else IVORY)
	var cue := "3 ROLLS EACH"
	if result:
		cue = "FINAL"
	elif state.phase != "bet":
		cue = "ROLL %d / 3" % state.shake_number
	s.surface_label_centered(cue, Rect2(737, 106, 148, 22), 12, IVORY)
	s.surface_label_centered(state.dealer_name.to_upper(), Rect2(27, 106, 150, 22), 11, GOLD)


static func _score(s, state: Dictionary, rolling: bool, result: bool) -> void:
	var blank: bool = state.phase == "bet" or rolling
	var diff := int(state.player_total) - int(state.house_total)
	for i in 2:
		var box := Rect2(13, 134 + 92 * i, 117, 85)
		var color := GOLD if i == 0 else MINT
		var ahead := diff < 0 if i == 0 else diff > 0
		var points := int(state.house_total if i == 0 else state.player_total)
		wash(s, box, Color("#28232b"), INK)
		rim(s, box, color if ahead and not blank else BRASS)
		s.surface_label_centered(state.opponent_name.to_upper() if i == 0 else "YOU", Rect2(box.position + Vector2(3, 3), Vector2(111, 21)), 14, color)
		s.surface_label_centered("–" if blank else str(points), Rect2(box.position + Vector2(6, 21), Vector2(105, 48)), 38, IVORY)
		for j in 5:
			var bar := Rect2(23 + j * 20, box.position.y + 72, 17, 4)
			s.draw_rect(bar, Color("#42323c"))
			var length := clampf((points - j * 6.0) / 6.0, 0.0, 1.0)
			if not blank and length > 0:
				s.draw_rect(Rect2(bar.position, Vector2(17 * length, 4)), color)
	var scoreboard := Rect2(731, 134, 155, 178)
	wash(s, scoreboard, Color("#2b1c2b"), INK)
	rim(s, scoreboard, BRASS)
	var color := IVORY
	var headline := "VS  %s" % state.opponent_name.to_upper()
	var detail: String = state.patrons[state.stage].tell
	if rolling:
		headline = "LAST ROLL" if state.phase == "settled" else "ROLLING"
		detail = "Best of luck!"
	elif result:
		headline = "BAR SWEEP!" if state.result_bonus > 0 else "YOU WIN" if diff > 0 else "YOU LOSE" if diff < 0 else "TIE"
		color = MINT if diff > 0 else ROSE if diff < 0 else GOLD
		var net := int(state.result_bankroll_delta)
		detail = ("+" if net > 0 else "−") + _amount(state, absi(net)) if net != 0 else "Bet returned"
	elif not blank:
		headline = "UP %d" % diff if diff > 0 else "DOWN %d" % -diff if diff < 0 else "TIED"
		color = MINT if diff > 0 else ROSE if diff < 0 else GOLD
		detail = "Last roll next" if state.shake_number == 2 else "2 rolls left"
	s.surface_label_centered(headline, Rect2(736, 141, 145, 27), 17, color)
	s.surface_label_centered(detail, Rect2(736, 169, 145, 23), 18 if result else 12, IVORY)
	s.draw_rect(Rect2(741, 201, 135, 1), BRASS)
	s.surface_label_centered("WIN STREAK", Rect2(736, 206, 145, 19), 11, GOLD)
	var lit := int(state.stage) if rolling else 3 if state.result_bonus > 0 else int(state.streak)
	for i in 3:
		var center := Vector2(772 + i * 36, 242)
		diamond(s, center, Vector2(14, 15), MINT if i < lit else BRASS)
		diamond(s, center, Vector2(12, 13), MINT if i < lit else INK)
		s.surface_label_centered_plain(str(i + 1), Rect2(center - Vector2(10, 10), Vector2(20, 20)), 13, INK if i < lit else GOLD)
	var award := int(state.hand_bonus) if rolling else int(state.sweep_value)
	if result and state.result_bonus > 0:
		award = int(state.result_bonus)
	s.surface_label_centered(("BONUS  +" if lit == 3 else "3 WINS  +") + _amount(state, award), Rect2(736, 264, 145, 19), 13, MINT)
	s.surface_label_centered("Lowest bet in streak", Rect2(736, 284, 145, 18), 10, IVORY)


static func _hands(s, state: Dictionary, t: float) -> void:
	var waiting: bool = state.phase == "bet"
	var deciding: bool = state.phase == "select" and state.challenge.is_empty() and t >= 1.0
	if waiting:
		s.surface_label_centered("B E A T   T H E   B A R", Rect2(206, 145, 464, 31), 19, GOLD)
		s.surface_label_centered("Keep high dice. Reroll the rest.", Rect2(206, 174, 464, 25), 15, IVORY)
	for row in 2:
		var player := row == 1
		var y := 270.0 if player else 183.0
		var start := Vector2(191, y - 7)
		var accent := MINT if player else GOLD
		var values: Array = state.player if player else state.house
		var moving: Array = state.animated_dice_indices if player else state.rival_moving
		var marks: Array = state.reroll if player else state.rival_reroll
		var throwing := t < 0.77 and not moving.is_empty()
		if waiting and not player:
			_cup(s, start, accent, 1.0, row)
			continue
		for i in 5:
			var x := 278.0 + i * 91.0
			var hot := false
			var held: bool = state.phase == "select" and i not in marks and (i not in moving or t >= 0.77)
			var target := -1
			if player and not state.challenge.is_empty():
				target = int(state.challenge.get("desired_die_index", state.challenge.get("target_die_index", -1)))
			if player and deciding:
				var hit := Rect2(x - 39, 222, 78, 83)
				s.surface_add_focusable_hit(hit, "bar_dice_select", i)
				hot = _focused(s, "bar_dice_select", i)
			var tint := ROSE if target == i else accent if held else ETCH
			if hot:
				tint = IVORY
			var base := Vector2(x, y - (7.0 if held else 2.0))
			var radius := 33.0 if player else 26.0
			s.draw_circle(base - Vector2(0, 11), radius, Color(tint, 0.18) if held or hot else Color(INK, 0.18))
			s.draw_circle(base - Vector2(0, 11), radius, tint, false, 1.7 if held or hot else 1.0, true)
			if t >= 0.77 and state.phase == "select":
				var label := "HELD" if held else "ROLL"
				if target == i:
					label = "TO %d" % int(state.challenge.get("desired_face", state.challenge.get("target_face", 6)))
				var tag := Rect2(x - 24, 289 if player else 197, 48, 15 if player else 13)
				s.draw_rect(tag, tint if held or target == i else Color("#102c2c"))
				s.surface_label_centered_plain(label, tag, 11 if player else 9, INK if held or target == i else IVORY)
			var face := int([3, 5, 6, 4, 2][i] if waiting else values[i])
			var size := 20.0 if player else 14.5
			var angle := sin(i * 3.3 + 0.7) * 0.13
			if throwing and i in moving:
				_throw(s, start, base, i, row, face, size, angle, t, state.rounds_played)
			else:
				Die.draw(s, base, face, size, Vector3(REST_TILT, 0, angle), 0.0, i == target)
		_cup(s, start, accent, t if throwing else 1.0, row)


static func _throw(s, start: Vector2, rest: Vector2, i: int, row: int, face: int, size: float, angle: float, t: float, round_id: int) -> void:
	var delay := 0.105 + 0.022 * i + row * 0.032
	if t < delay:
		return
	var u := clampf((t - delay) / 0.53, 0.0, 1.0)
	# A long first bounce, a shorter skip and a skid. Independent spins end
	# square to the cloth with the authoritative face uppermost.
	var ground := (start + Vector2(28, 4)).lerp(rest, 1.0 - pow(1.0 - u, 1.6))
	var peak := 18.0 + 3.0 * posmod(i + round_id, 4)
	var air := u / 0.56
	if u >= 0.56:
		air = (u - 0.56) / 0.29
		peak *= 0.29
	var lift := maxf(0, 4.0 * peak * air * (1.0 - air))
	var spin := (1.0 - u) * (1.0 - u) * TAU * (1.45 + 0.39 * i)
	var side := 1 if (i + row) % 2 else -1
	ground.y += side * sin(u * PI) * 12.0
	var rotation := Vector3(REST_TILT + spin * side, spin * 0.7, angle + side * 0.23 * spin)
	Die.draw(s, ground, face, size * lerpf(0.46, 1.0, smoothstep(0, 0.62, u)), rotation, lift, false)


static func _cup(s, center: Vector2, accent: Color, t: float, row: int) -> void:
	var tilt := smoothstep(0, 0.15, t) * (1.0 - smoothstep(0.16, 0.52, t))
	var at := center + Vector2(tilt * 12 + sin(t * 51.0) * (1.0 - smoothstep(0, 0.21, t)) * 6.0, -tilt * 12)
	var axis := Vector2.DOWN.rotated(tilt * 1.42)
	var right := Vector2(axis.y, -axis.x)
	var width := 21.0 if row else 17.0
	var lip := at - axis * width * 1.45
	var foot := at + axis * width * 0.83
	s.draw_circle(center + Vector2(0, 12), width, SHADOW)
	for side in [-1.0, 1.0]:
		s.draw_colored_polygon([lip, lip + side * right * width, foot + side * right * width * 0.76, foot],
			Color("#813d30") if side < 0 else Color("#54242a"))
	for k: float in [0.0, 0.16, 0.84, 1.0]:
		var mid := lip.lerp(foot, k)
		var half := right * width * (1.0 - 0.24 * k)
		s.draw_line(mid - half, mid + half, GOLD if k == 0.0 or k == 1.0 else BRASS, 2.0)
	diamond(s, lip.lerp(foot, 0.5), Vector2(7, 10), accent)
	diamond(s, lip.lerp(foot, 0.5), Vector2(4, 6), WOOD)
	s.draw_line(lip - right * (width - 1), lip + right * (width - 1), INK, 4.0)


static func _focused(s, action: String, index: int) -> bool:
	return s.surface_region_hovered(action, index) or s.surface_has_button_focus(action, index)


static func _button(s, box: Rect2, action: String, label: String, color: Color, enabled: bool, primary := false) -> void:
	if enabled:
		s.surface_add_focusable_hit(box, action, 0)
	var hovered := _focused(s, action, 0)
	key(s, box, label, color, enabled, primary, hovered)
	if hovered and enabled:
		rim(s, box.grow(2), IVORY)


static func _controls(s, state: Dictionary, rolling: bool, result: bool) -> void:
	wash(s, Rect2(0, 318, 900, 112), Color("#391e25"), INK)
	s.draw_rect(Rect2(0, 318, 900, 1), BRASS)
	s.draw_rect(Rect2(0, 343, 900, 1), GOLD)
	var guide: String = state.info_text
	if rolling:
		guide = "Highest total wins. Ties return your bet."
	elif result and state.can_cover:
		guide = "Next up   ·   %s    /    %s" % [Duel.REGULARS[state.streak].name, Duel.REGULARS[state.streak].tell]
		if state.luck_lift:
			guide = "Luck turned the hand.   " + guide
		if not state.skill_grade.is_empty():
			guide = "%s    +%d heat    /    " % [state.skill_grade.capitalize(), state.result_suspicion_delta] + guide
	s.surface_label_centered(guide, Rect2(20, 319, 860, 23), 13, IVORY)
	for box in [Rect2(11, 350, 254, 70), Rect2(273, 350, 221, 70), Rect2(502, 350, 387, 70)]:
		wash(s, box, Color("#281d2a"), INK)
		rim(s, box, BRASS)
	var sweep_chance: bool = state.stage == 2 if rolling else state.sweep_chance
	var win_profit := int(state.hand_profit if rolling else state.win_profit)
	if sweep_chance:
		win_profit += int(state.hand_bonus if rolling else state.sweep_value)
	var choosing: bool = state.phase != "select" and not rolling
	var available: bool = not rolling and state.can_cover
	s.surface_set_button_focus_default(state.primary_action)
	if choosing:
		s.surface_label_centered("CHOOSE BET", Rect2(18, 352, 240, 15), 10, GOLD)
		var step := minf(48.0, 241.0 / state.stake_ladder.size())
		for i in state.stake_ladder.size():
			var center := Vector2(138 + step * (i - (state.stake_ladder.size() - 1) / 2.0), 392)
			var selected: bool = state.selected_stake_index == i
			s.surface_add_focusable_hit(Rect2(center - Vector2(step / 2, 23), Vector2(step, 46)), "bar_dice_stake", i)
			var hover := _focused(s, "bar_dice_stake", i)
			chip(s, center - Vector2(0, 2 if selected or hover else 0), state.stake_ladder[i], 18, CHIPS[i % CHIPS.size()], selected or hover)
	else:
		s.surface_label_centered("YOUR BET", Rect2(16, 357, 116, 22), 11, GOLD)
		s.surface_label_centered(_amount(state, state.active_stake), Rect2(16, 378, 116, 32), 18, IVORY)
		s.surface_label_centered("WIN + BONUS" if sweep_chance else "WIN PROFIT", Rect2(137, 357, 120, 22), 11, MINT)
		s.surface_label_centered("+" + _amount(state, win_profit), Rect2(137, 378, 120, 32), 18, MINT)
	var primary := Rect2(686, 362, 190, 44)
	if choosing:
		s.surface_label_centered("BET   " + _amount(state, state.active_stake), Rect2(281, 354, 205, 29), 15, IVORY)
		s.surface_label_centered(("WIN + BONUS   +" if sweep_chance else "WIN   +") + _amount(state, win_profit), Rect2(281, 383, 205, 29), 15, MINT)
		s.surface_label_centered("NEXT RIVAL" if result else "YOUR RIVAL", Rect2(508, 356, 170, 21), 10, GOLD)
		s.surface_label_centered(Duel.REGULARS[state.streak].name.to_upper(), Rect2(508, 377, 170, 33), 19, IVORY)
		_button(s, primary, "bar_dice_roll", "ROLL   " + _amount(state, state.active_stake), MINT, available, true)
	elif not state.challenge.is_empty():
		_meter(s, state)
		_button(s, Rect2(517, 362, 156, 44), "bar_dice_cancel", "CANCEL", IVORY, true)
		_button(s, primary, state.primary_action, "STOP  &  STAND", GOLD, true, true)
	elif rolling:
		s.surface_label_centered("HIGH FIVE", Rect2(275, 350, 215, 70), 16, GOLD)
		_button(s, primary, "", "DICE OUT", MINT, false)
	else:
		s.surface_label_centered("CHEATS   ·   ADD HEAT", Rect2(278, 353, 210, 18), 10, ROSE)
		_button(s, Rect2(282, 374, 97, 34), "bar_dice_load", "LOAD  5", ROSE, state.player.min() < 5)
		_button(s, Rect2(387, 374, 97, 34), "bar_dice_palm", "SWAP  6", ROSE, state.player.min() < 6)
		var stand: bool = state.primary_action == "bar_dice_resolve"
		if stand:
			s.surface_label_centered("All held", Rect2(512, 360, 165, 48), 15, MINT)
		else:
			_button(s, Rect2(517, 362, 156, 44), "bar_dice_resolve", "STAND  ·  %d" % state.player_total, IVORY, true)
		var label := "STAND  ·  %d" % state.player_total if stand else "ROLL  %d  DICE" % state.reroll.size() if state.reroll.size() > 1 else "ROLL  1  DIE"
		_button(s, primary, state.primary_action, label, MINT, available, true)


static func _meter(s, state: Dictionary) -> void:
	var trick: Dictionary = state.challenge
	var period := float(trick.meter_period_msec)
	var time := float(s.surface_simulation_time_msec() - int(trick.target_msec))
	var u := fposmod(time / period + 0.5, 1.0)
	var band := Rect2(286, 384, 195, 18)
	s.surface_label_centered("TO %d   ·   BASE HEAT +%d" % [5 if state.loaded_armed else 6, trick.base_heat], Rect2(280, 354, 205, 25), 12, ROSE)
	s.draw_rect(band, WOOD)
	for w in [trick.good_window_msec, trick.perfect_window_msec]:
		var half := band.size.x * float(w) / period
		s.draw_rect(Rect2(band.get_center().x - half, band.position.y, half * 2, band.size.y), GOLD if w == trick.perfect_window_msec else BRASS)
	s.draw_rect(Rect2(band.position.x + u * band.size.x - 2, 380, 4, 26), IVORY)


static func _payout(s, state: Dictionary, t: float) -> void:
	var a := Vector2(738, 175)
	var b := Vector2(128, 391)
	for i in 4:
		var u := clampf((t - i * 0.07) / 0.79, 0, 1)
		var to_player: bool = state.outcome != "lose"
		var pos := Cast.flight_position(a if to_player else b, b if to_player else a, u, 55.0)
		Cast._draw_mini_chip(s, pos, MINT if to_player else ROSE)
