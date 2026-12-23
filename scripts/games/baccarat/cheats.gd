extends "res://scripts/games/salon_cards.gd"

const Tricks := preload("res://scripts/games/baccarat/tricks.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")

# The same shapes travel from the marked backs to the answer keys.
const PAINT := {"high": GOLD, "neutral": Color("#b9b4ff"), "low": MINT, "zero": ROSE}
const CENTER := 784.0
const PAPER := Color("#332231")


static func button(s, box: Rect2, text: String, action: String, i: int, ink: Color, enabled: bool, primary := false) -> void:
	var focus: bool = s.surface_has_button_focus(action, i)
	key(s, box, text, ink, enabled, primary, focus or s.surface_region_hovered(action, i))
	if enabled:
		s.surface_add_focusable_hit(box, action, i)
		if focus:
			s.draw_rect(box.grow(1), IVORY, false, 1.5)


static func line_text(s, y: int, text: String, color := IVORY, size := 11) -> void:
	s.surface_label_centered(text, Rect2(686, y, 196, 17), size, color)


static func mark(s, cue: String, p: Vector2, scale := 1.0) -> void:
	var ink: Color = PAINT.get(cue, IVORY)
	var x := Vector2(6 * scale, 0)
	var y := Vector2(0, 4 * scale)
	match cue:
		"zero":
			s.draw_circle(p, 5 * scale, ink, false, 2.5 * scale, true)
		"neutral":
			s.draw_line(p - x, p + x, ink, 3 * scale)
		_:
			if cue == "low":
				y = -y
			s.draw_polyline([p - x + y, p - y, p + x + y], ink, 2.6 * scale, true)


static func badge(s, cue: String, p: Vector2) -> void:
	s.draw_circle(p + Vector2(1, 2), 11, SHADOW)
	s.draw_circle(p, 11, INK)
	s.draw_circle(p, 10, PAINT[cue], false, 1.5)
	mark(s, cue, p)


static func draw(s, state: Dictionary, enabled: bool) -> void:
	if enabled and state.guest_seat >= 0 and state.guest_seat < state.patrons.size():
		guest(s, state)
	elif not state.next_marks.is_empty():
		next_out(s, state)
	if not state.calls.is_empty():
		called(s, state)


static func guest(s, state: Dictionary) -> void:
	var index := int(state.guest_seat)
	var patron: Dictionary = state.patrons[index]
	var bet: Dictionary = patron.visible_bet
	panel(s, Rect2(685, 134, 200, 168))
	line_text(s, 145, patron.name, GOLD, 15)
	line_text(s, 166, "%d on %s" % [bet.stake, bet.label], IVORY, 12)
	var alert: bool = patron.watching_player
	line_text(s, 185, "%s    Rapport %d" % ["Watching you" if alert else "Looking away", patron.rapport], ROSE if alert else MINT)
	for i in 2:
		var target: String = bet.id if i == 0 else bet.opposite
		var room := int(state.table_maximum) - int(state.baccarat_bets.get(target, 0))
		var amount := maxi(0, mini(bet.stake, mini(room, state.available_funds)))
		var label := "%s   %d on %s" % ["With" if i == 0 else "Against", amount, target.capitalize()]
		button(s, Rect2(695, 208 + 30 * i, 180, 26), label, "baccarat_patron_bet", index + i * 100, MINT if i == 0 else ROSE, amount > 0)
	button(s, Rect2(737, 270, 94, 23), "CLOSE", "baccarat_guest", -1, IVORY, true)


# The next four backs in the shoe, in dealing order. A nick shows through.
static func next_out(s, state: Dictionary) -> void:
	panel(s, Rect2(697, 266, 182, 72))
	s.surface_label_centered("NEXT OUT", Rect2(697, 268, 182, 15), 10, GOLD)
	for i in 4:
		var box := Rect2(717 + i * 38, 285, 26, 36)
		back(s, box)
		var marked: bool = state.next_marks[i]
		if marked:
			s.draw_rect(box.grow(2), Marks.NICK, false, 1.5)
			s.live(func() -> void: Marks.draw_nick(s, box, int(s.surface_simulation_time_msec())))
		s.surface_label_centered("PLAYER" if i % 2 == 0 else "BANKER", Rect2(box.position.x - 8, 322, 42, 13), 8, (MINT if i % 2 == 0 else ROSE) if marked else IVORY)


# The hands the player cut to the front, still to come.
static func called(s, state: Dictionary) -> void:
	docket(s, Rect2(22, 291, 136, 42))
	s.surface_label_centered_plain("YOUR CUT DEALS", Rect2(26, 293, 128, 14), 10, PLUM)
	var inks := {"player": Color("#1d507f"), "banker": Color("#ab243b"), "tie": Color("#186348")}
	for i in state.calls.size():
		var pos := Vector2(90 + (i - (state.calls.size() - 1) * 0.5) * 26, 319)
		s.draw_circle(pos, 9, inks[state.calls[i]])
		if i == 0:
			s.draw_circle(pos, 12, GOLD, false, 2, true)
		s.surface_label_centered_plain(str(state.calls[i]).left(1).to_upper(), Rect2(pos - Vector2(9, 9), Vector2(18, 18)), 12, IVORY)


# Cards that can be marked, and the nail at work on one of them.
static func nails(s, state: Dictionary, enabled: bool) -> void:
	var now := int(s.surface_simulation_time_msec())
	var nick: Dictionary = state.nick
	if nick.is_empty():
		for target: Dictionary in state.mark_targets:
			if enabled:
				var hot: bool = s.surface_region_hovered("baccarat_mark", target.index) or s.surface_has_button_focus("baccarat_mark", target.index)
				Marks.draw_worth(s, target.rect, now, hot)
				s.surface_add_focusable_hit(target.rect.grow(4), "baccarat_mark", target.index)
	else:
		var box := Rect2(Tricks.seat(nick.side, nick.slot), Tricks.SEAT_SIZE)
		s.surface_add_focusable_hit(Rect2(170, 118, 502, 186), "baccarat_mark", -1)
		s.draw_rect(box.grow(3), Marks.NICK, false, 2)
		Marks.draw_loupe(s, nick, box, Vector2(clampf(box.get_center().x, 270, 580), 246), now, state.nick_green, Sight.watching(state.eyes, now, box))
	var fx: Dictionary = state.mark_fx
	if fx.get("took", false):
		Marks.draw_taken(s, Rect2(Tricks.seat(fx.side, fx.slot), Tricks.SEAT_SIZE), now - int(fx.at))


static func shuffle(s, state: Dictionary, enabled: bool) -> void:
	var show: Dictionary = state.shuffle
	var now := int(s.surface_simulation_time_msec())
	var from := [Vector2(230, 176), Vector2(300, 176), Vector2(512, 176), Vector2(582, 176), Vector2(760, 170)]
	Shuffle.draw(s, show, now, Tricks.FELT, from, Vector2(740, 150), state.follow, "baccarat_cut" if enabled else "")
	if Shuffle.stage(show, now).name == "cut":
		var word := "CUT IN FRONT OF YOUR PACK   +%d HEAT" % state.slug_heat if state.follow else "CUT THE SHOE, OR DEAL"
		s.surface_label_centered(word, Rect2(206, 120, 440, 17), 12, Marks.NICK if state.follow else IVORY)


static func verdict(s, state: Dictionary) -> void:
	var shown: Dictionary = state.trick_verdict
	if not shown.is_empty():
		Sight.stamp(s, shown, shown.place + Vector2(0, 4), int(s.surface_simulation_time_msec()) - int(shown.at), 26)
