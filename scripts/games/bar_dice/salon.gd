extends "res://scripts/games/salon_trim.gd"

const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Die := preload("res://scripts/games/table_die.gd")
const Text := preload("res://scripts/ui/player_text.gd")
const REVEAL := 0.75
const REST_TILT := -0.36
const ETCH := Color("#c2c79865")
const WOOD := Color("#51212a")
const SEATS := [284, 447, 610]
const CHIPS := [Color("#b13f48"), Color("#258785"), Color("#424a81"), Color("#944570"), Color("#c27332")]


static func draw(s, state: Dictionary) -> void:
	var clock: float = s.surface_flicker()
	var progress: float = s.surface_animation_progress("bar_dice_tumble")
	var rolling := progress < REVEAL
	var result: bool = state.phase == "settled" and not rolling
	_room(s, state, clock, progress, result)
	_table(s)
	_rail(s, state, result)
	_score(s, state, progress, result)
	_hands(s, state, progress)
	_controls(s, state, rolling)
	if result and progress < 1.0 and state.outcome == "win":
		_celebrate(s, state, inverse_lerp(REVEAL, 1.0, progress))
	var collect: float = s.surface_animation_progress("bar_dice_collect")
	if state.cashed_out > 0 and collect < 1.0:
		_collect(s, collect)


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
		var playing: bool = i == state.seat
		var patron: Dictionary = state.patrons[i]
		var pose := "idle"
		if playing:
			var flare := sin(PI * inverse_lerp(REVEAL, 1.0, progress)) if result else 0.0
			s.draw_colored_polygon([Vector2(x - 30, 38), Vector2(x + 30, 38), Vector2(x + 66, 108), Vector2(x - 66, 108)], Color(GOLD, 0.10 + 0.08 * flare))
			s.draw_circle(Vector2(x, 92), 46, Color(GOLD, 0.12))
			pose = "counter_tap" if progress < REVEAL else "rub_hands"
			if result:
				pose = "head_scratch" if state.outcome == "win" else "stretch" if state.outcome == "lose" else "chin_touch"
		elif patron.get("tell_active", false) or not state.challenge.is_empty() and patron.watching:
			pose = "watching"
		elif result and state.offer and not state.complete and i == state.next_seat:
			pose = "rub_hands"
		elif posmod(i - int(state.opener), 3) < state.stage:
			pose = "arms_folded"
		elif fposmod(clock + i, 5.6) > 3.9:
			pose = "chin_touch"
		var hop := 0.0
		if result and state.outcome == "win":
			hop = (3.0 if playing else -4.0) * sin(PI * inverse_lerp(REVEAL, 1.0, progress))
		_person(s, patron, Vector2(x, 120 + hop), i, clock, pose, playing)
		if not playing:
			s.draw_rect(Rect2(x - 79, 38, 161, 71), Color(INK, 0.32))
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
	elif state.phase == "select" and progress >= REVEAL:
		line = int(state.shake_number)
	var note := Rect2(720, 54, 166, 43)
	docket(s, note)
	s.surface_label_centered_plain(state.opponent_name.to_upper(), Rect2(727, 57, 152, 14), 10, WOOD)
	s.surface_label_centered_plain(state.patrons[state.seat].lines[line], Rect2(727, 70, 152, 21), 12, INK)
	# Leave the right edge clear for the game's shared Leave control.
	wash(s, Rect2(0, 0, 900, 37), Color("#302033"), INK)
	s.draw_rect(Rect2(0, 36, 900, 2), BRASS)
	diamond(s, Vector2(25, 18), Vector2(12, 15), GOLD)
	diamond(s, Vector2(25, 18), Vector2(9, 11), INK)
	for pip in [Vector2.ZERO, Vector2(-3, -4), Vector2(3, -4), Vector2(-3, 4), Vector2(3, 4)]:
		s.draw_circle(Vector2(25, 18) + pip, 1.4, MINT)
	s.surface_label_centered("BAR DICE", Rect2(45, 0, 120, 36), 20, IVORY)
	s.surface_label_centered("H I G H   F I V E", Rect2(171, 0, 126, 36), 12, GOLD)
	s.surface_label_centered("Five dice   ·   Three rolls   ·   Highest total wins", Rect2(302, 0, 350, 36), 13, IVORY)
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
		var active: bool = i == state.seat
		var up_next: bool = result and not state.complete and i == state.next_seat and not active
		var paint := MINT if up_next else GOLD if active else BRASS
		var plate := Rect2(x - 69, 103, 138, 23)
		wash(s, plate, WOOD if active else Color("#20131b"), INK)
		rim(s, plate, paint)
		var name: String = state.patrons[i].name.to_upper()
		if up_next:
			name = "NEXT   " + name
		elif active:
			name = ("LAST   " if result and state.outcome == "lose" else "VS   ") + name
			diamond(s, Vector2(x - 56, 114), Vector2(5, 6), paint)
		s.surface_label_centered(name, plate, 13 if active else 11, paint if active or up_next else IVORY.darkened(0.28))
	var cue := "3 ROLLS EACH"
	if result:
		cue = "FINAL"
	elif state.phase != "bet":
		cue = "ROLL %d / 3" % state.shake_number
	s.surface_label_centered(cue, Rect2(737, 106, 148, 22), 12, IVORY)
	s.surface_label_centered(state.dealer_name.to_upper(), Rect2(27, 106, 150, 22), 11, GOLD)


static func _score(s, state: Dictionary, progress: float, result: bool) -> void:
	var rolling := progress < REVEAL
	var diff := int(state.player_total) - int(state.house_total)
	for i in 2:
		var box := Rect2(13, 134 + 92 * i, 117, 85)
		var reveal := 0.64 if i == 0 else REVEAL
		var moving: Array = state.rival_moving if i == 0 else state.animated_dice_indices
		var blank: bool = state.phase == "bet" or (not moving.is_empty() and progress < reveal)
		var color := GOLD if i == 0 else MINT
		var ahead := diff < 0 if i == 0 else diff > 0
		var points := int(state.house_total if i == 0 else state.player_total)
		wash(s, box, Color("#28232b"), INK)
		rim(s, box, color if ahead and not rolling and not blank else BRASS)
		s.surface_label_centered(state.opponent_name.to_upper() if i == 0 else "YOU", Rect2(box.position + Vector2(3, 3), Vector2(111, 21)), 14, color)
		var pop := sin(PI * smoothstep(reveal, reveal + 0.19, progress)) if not moving.is_empty() else 0.0
		s.surface_label_centered("–" if blank else str(points), Rect2(box.position + Vector2(6, 21 - 2 * pop), Vector2(105, 48)), 38 + roundi(5 * pop), IVORY)
		for j in 5:
			var bar := Rect2(23 + j * 20, box.position.y + 72, 17, 4)
			s.draw_rect(bar, Color("#42323c"))
			var length := clampf((points - j * 6.0) / 6.0, 0.0, 1.0)
			if not blank and length > 0:
				s.draw_rect(Rect2(bar.position, Vector2(17 * length, 4)), color)
	var scoreboard := Rect2(731, 134, 155, 178)
	wash(s, scoreboard, Color("#2b1c2b"), INK)
	rim(s, scoreboard, BRASS)
	var color := GOLD
	var headline := "VS  %s" % state.opponent_name.to_upper()
	var detail := "First opponent"
	if rolling:
		headline = "LAST ROLL" if state.phase == "settled" else "ROLLING"
		detail = "High total wins"
	elif result:
		headline = "CLEAN SWEEP!" if state.complete else "YOU WIN" if diff > 0 else "YOU LOSE" if diff < 0 else "TIE"
		color = MINT if diff > 0 else ROSE if diff < 0 else GOLD
		var net := int(state.result_bankroll_delta)
		detail = ("+" if net > 0 else "−") + _amount(state, absi(net)) if net != 0 else "Bet returned"
	elif state.phase == "select":
		headline = "UP %d" % diff if diff > 0 else "DOWN %d" % -diff if diff < 0 else "TIED"
		color = MINT if diff > 0 else ROSE if diff < 0 else GOLD
		detail = "Last roll next" if state.shake_number == 2 else "2 rolls left"
	s.surface_label_centered(headline, Rect2(736, 140, 145, 24), 17, color)
	s.surface_label_centered(detail, Rect2(736, 163, 145, 22), 16 if result else 12, IVORY)
	s.draw_rect(Rect2(741, 189, 135, 1), BRASS)
	s.surface_label_centered("TOTAL PAYOUT", Rect2(736, 193, 145, 18), 11, GOLD)
	var wins := int(state.stage) if rolling else int(state.streak)
	var entry := int(state.hand_stake) >> int(state.stage) if rolling else int(state.entry_stake)
	for i in 3:
		var paid := i < wins
		var active := i == wins
		var row := Rect2(741, 214 + 30 * i, 135, 26)
		var ink := INK if paid else GOLD if active else IVORY.darkened(0.28)
		s.draw_rect(row, MINT if paid else Color("#4d342a") if active else Color("#2a1e2a"))
		if active:
			rim(s, row, GOLD)
		var mult := 2 << i
		s.surface_label_centered_plain("%dx" % mult, Rect2(row.position, Vector2(41, 26)), 13, ink)
		s.draw_rect(Rect2(row.position + Vector2(41, 4), Vector2(1, 18)), Color(ink, 0.40))
		s.surface_label_centered_plain(_amount(state, entry * mult), Rect2(row.position + Vector2(43, 0), Vector2(90, 26)), 15, ink)


static func _hands(s, state: Dictionary, t: float) -> void:
	var waiting: bool = state.phase == "bet"
	var deciding: bool = state.phase == "select" and state.challenge.is_empty() and t >= 1.0
	if waiting:
		var title := "YOU   vs   %s" % state.opponent_name.to_upper()
		var subtitle := "Keep high dice. Reroll the rest."
		if state.cashed_out > 0:
			title = "CASHED OUT   " + _amount(state, state.cashed_out)
			subtitle = "%s goes first this time." % state.opponent_name
		s.surface_label_centered(title, Rect2(206, 145, 464, 31), 21, MINT if state.cashed_out > 0 else GOLD)
		s.surface_label_centered(subtitle, Rect2(206, 174, 464, 25), 15, IVORY)
	for row in 2:
		var player := row == 1
		var y := 270.0 if player else 183.0
		var start := Vector2(191, y - 7)
		var accent := MINT if player else GOLD
		var values: Array = state.player if player else state.house
		var moving: Array = state.animated_dice_indices if player else state.rival_moving
		var marks: Array = state.reroll if player else state.rival_reroll
		var throwing := t < REVEAL and not moving.is_empty()
		if waiting and not player:
			_cup(s, start, accent, 1.0, row)
			continue
		for i in 5:
			var x := 278.0 + i * 91.0
			var hot := false
			var held: bool = state.phase == "select" and i not in marks and (i not in moving or t >= REVEAL)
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
			var base := Vector2(x, y - 5.0)
			var radius := 33.0 if player else 26.0
			s.draw_circle(base - Vector2(0, 11), radius, Color(tint, 0.18) if held or hot else Color(INK, 0.18))
			s.draw_circle(base - Vector2(0, 11), radius, tint, false, 1.7 if held or hot else 1.0, true)
			if t >= REVEAL and state.phase == "select":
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
	# Stagger the two cups, then let the opponent settle just ahead of you.
	var delay := 0.100 + 0.015 * i + row * 0.052
	if t < delay:
		return
	var u := clampf((t - delay) / (0.475 + 0.055 * row), 0.0, 1.0)
	var side := 1 if (i + row + round_id) % 2 else -1
	var ground := (start + Vector2(24, 7)).lerp(rest, 1.0 - pow(1.0 - u, 1.65))
	ground.y += side * sin(u * PI) * (6.0 + i * 1.4)
	var peak := 16.0 + 3.0 * posmod(i + round_id, 4)
	var air := u / 0.56
	if u >= 0.84:
		air = (u - 0.84) / 0.16
		peak *= 0.075
	elif u >= 0.56:
		air = (u - 0.56) / 0.28
		peak *= 0.26
	var lift := maxf(0, 4.0 * peak * air * (1.0 - air))
	var spin := (1.0 - u) * (1.0 - u) * TAU * (1.35 + 0.36 * i)
	var rock := sin(air * TAU) * (1.0 - u) * 0.32
	var rotation := Vector3(REST_TILT + spin * side, spin * 0.7 + rock, angle + side * 0.23 * spin)
	if u > 0.56 and u < 0.8:
		var impact := (u - 0.56) / 0.24
		s.draw_arc(ground, size * (0.85 + impact), 0.1, 3.04, 16, Color(IVORY, 0.34 * (1 - impact)), 1.4, true)
	Die.draw(s, ground, face, size * lerpf(0.48, 1.0, smoothstep(0, 0.62, u)), rotation, lift, false)


static func _cup(s, center: Vector2, accent: Color, t: float, row: int) -> void:
	t = maxf(0, t - row * 0.052)
	var tilt := smoothstep(0, 0.15, t) * (1.0 - smoothstep(0.16, 0.52, t))
	var at := center + Vector2(tilt * 12 + sin(t * 51.0) * (1.0 - smoothstep(0, 0.21, t)) * 6.0, -tilt * 12)
	var settle := 0.09 * sin((t - 0.52) * 28) * (1.0 - smoothstep(0.52, 0.74, t)) if t > 0.52 else 0.0
	var axis := Vector2.DOWN.rotated(tilt * 1.42 + settle)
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
	var logo := lip.lerp(foot, 0.5)
	for r in [7.0, 4.0]:
		s.draw_colored_polygon([logo - axis * (r + 2), logo + right * r, logo + axis * (r + 2), logo - right * r], accent if r == 7.0 else WOOD)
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


static func _offer(s, state: Dictionary) -> void:
	var prize := _amount(state, state.prize)
	var profit := _amount(state, state.prize - state.entry_stake)
	var box := Rect2(11, 350, 878, 70)
	wash(s, box, Color("#172e30"), INK)
	rim(s, box, MINT)
	s.surface_label_centered("YOUR PRIZE", Rect2(19, 355, 130, 19), 11, MINT)
	s.surface_label_centered(prize, Rect2(19, 373, 130, 38), 25, IVORY)
	s.draw_rect(Rect2(151, 362, 1, 46), BRASS)
	s.surface_label_centered("PROFIT", Rect2(153, 355, 126, 19), 11, GOLD)
	s.surface_label_centered("+" + profit, Rect2(153, 373, 126, 38), 19, GOLD)
	if state.complete:
		s.surface_label_centered("ALL THREE BEATEN", Rect2(287, 355, 290, 28), 17, GOLD)
		s.surface_label_centered("8x your starting bet", Rect2(287, 382, 290, 25), 14, IVORY)
	else:
		var goal := _amount(state, state.prize * 2)
		var action := "DOUBLE TO %s   vs   %s" % [goal, state.next_name.to_upper()]
		_button(s, Rect2(290, 360, 286, 47), "bar_dice_double", action, GOLD, state.can_double)
	# The safe choice occupies Roll's old position. A repeat click cannot
	# accidentally wager the prize on a new opponent.
	_button(s, Rect2(594, 360, 278, 47), "bar_dice_cash_out", "CASH OUT   " + prize, MINT, true, true)


static func _controls(s, state: Dictionary, rolling: bool) -> void:
	wash(s, Rect2(0, 318, 900, 112), Color("#391e25"), INK)
	s.draw_rect(Rect2(0, 318, 900, 1), BRASS)
	s.draw_rect(Rect2(0, 343, 900, 1), GOLD)
	var guide: String = "Highest total wins. Ties return your bet." if rolling else state.info_text
	s.surface_label_centered(guide, Rect2(20, 319, 860, 23), 13, IVORY)
	s.surface_set_button_focus_default(state.primary_action)
	if state.offer and not rolling:
		_offer(s, state)
		return
	for box in [Rect2(11, 350, 254, 70), Rect2(273, 350, 221, 70), Rect2(502, 350, 387, 70)]:
		wash(s, box, Color("#281d2a"), INK)
		rim(s, box, BRASS)
	var choosing: bool = state.phase != "select" and not rolling
	var available: bool = not rolling and state.can_cover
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
		s.surface_label_centered("AT RISK", Rect2(16, 357, 116, 22), 11, GOLD)
		s.surface_label_centered(_amount(state, state.hand_stake), Rect2(16, 378, 116, 32), 18, IVORY)
		s.surface_label_centered("PAYOUT", Rect2(137, 357, 120, 22), 11, MINT)
		s.surface_label_centered(_amount(state, state.hand_stake * 2), Rect2(137, 378, 120, 32), 18, MINT)
	var primary := Rect2(686, 362, 190, 44)
	if choosing:
		s.surface_label_centered("BET   " + _amount(state, state.active_stake), Rect2(281, 354, 205, 29), 15, IVORY)
		s.surface_label_centered("PAYOUT   " + _amount(state, state.active_stake * 2), Rect2(281, 383, 205, 29), 15, MINT)
		s.surface_label_centered("NEXT OPPONENT" if state.outcome == "lose" else "OPPONENT", Rect2(508, 356, 170, 21), 10, GOLD)
		s.surface_label_centered(state.next_name.to_upper(), Rect2(508, 377, 170, 33), 19, IVORY)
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


static func _celebrate(s, state: Dictionary, t: float) -> void:
	# Light the winning row, then fan brass sparks off its ends.
	var row := Rect2(741, 214 + 30 * state.stage, 135, 26)
	s.draw_rect(row.grow(t * 7), Color(IVORY, 1.0 - t), false, 2.0)
	for side in [-1, 1]:
		for i in 5:
			var origin := row.get_center() + Vector2(side * 60, 0)
			var v := Vector2(side * (8 + i * 3), -28 + i * 13)
			var at := origin + v * t + Vector2(0, 10 * t * t)
			diamond(s, at, Vector2(3, 5) * (1 - t), IVORY if i % 2 else GOLD)


static func _collect(s, t: float) -> void:
	for i in 5:
		var u := clampf((t - i * 0.06) / 0.76, 0, 1)
		if u <= 0.0 or u >= 1.0:
			continue
		var pos := Cast.flight_position(Vector2(762, 382), Vector2(44, 26), u, 96 + i * 9)
		Cast._draw_mini_chip(s, pos, GOLD if i % 2 else MINT)
