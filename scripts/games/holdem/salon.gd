extends "res://scripts/games/salon_cards.gd"

const Cast := preload("res://scripts/games/table_game_visuals.gd")
const Deal := preload("res://scripts/games/holdem/deal.gd")
const Rail := preload("res://scripts/games/holdem/rail.gd")
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")
const LEATHER := Color("#49202a")
const THREAD := Color("#eabe786e")
const FADED := Color("#a5b8af")
const MOODS := {"confidence": "Confident", "worry": "Worried", "scared": "Scared", "neutral": "Calm", "pushy": "Pushy"}
const NIGHTS := {"friendly_teaching": "Friendly game", "hustle_test": "Hustle test", "raid_jitters": "Raid jitters",
	"debt_court": "Debt court", "after_job": "After the job"}

var deal := Deal.new()


func draw(s, state: Dictionary) -> void:
	deal.clock(s, state)
	var dealing := deal.card_time >= 0
	var settling := deal.settling(state)
	var settled: bool = state.phase == "idle" and not state.last_result.is_empty() and not settling
	var phase := [dealing, settling]
	s.surface_still("table", _table.bind(s, state))
	s.surface_still("dealer", _dealer.bind(s, state), dealing)
	for i in mini(state.seats.size(), state.seat_indices.size()):
		s.surface_still("guest %d" % i, _guest.bind(s, state, i, settled), phase)
	s.surface_still("board", _board.bind(s, state, settled), [dealing, settling, _shuffling(state)])
	s.surface_still("wagers", deal.wagers.bind(s, state), [deal.chip_time >= 0, deal.award_time >= 0])
	s.surface_still("player", _player.bind(s, state), dealing)
	deal.flights(s)
	if _shuffling(state):
		Shuffle.quick(s, Rect2(300, 166, 300, 62), (deal.card_time - state.shuffle_window[0]) / state.shuffle_window[1], state.marks.size(), int(state.hand_number), int(deal.card_time))
	if not state.mark_targets.is_empty() and deal.card_time < 0:
		s.live(func() -> void: Sight.draw(s, state.eyes, int(s.surface_simulation_time_msec())))
		s.surface_still("nails", _nails.bind(s, state))
	if state.mark_fx.get("took", false) or not state.trick_verdict.is_empty():
		s.surface_still("verdict", _verdict.bind(s, state))
	s.surface_still("rail", Rail.draw.bind(s, state, dealing, settling), phase)


func _shuffling(state: Dictionary) -> bool:
	return not state.shuffle_window.is_empty() and deal.card_time >= state.shuffle_window[0] and deal.card_time < state.shuffle_window[0] + state.shuffle_window[1]


func _nails(s, state: Dictionary) -> void:
	var now := int(s.surface_simulation_time_msec())
	var nick: Dictionary = state.nick
	if nick.is_empty():
		for target: Dictionary in state.mark_targets:
			Marks.draw_worth(s, target.rect, now, s.surface_region_hovered("poker_nick", target.index) or s.surface_has_button_focus("poker_nick", target.index))
			s.surface_add_focusable_hit(target.rect.grow(4), "poker_nick", target.index)
		return
	var box := Deal.hole_rect(-1, nick.slot)
	s.surface_add_focusable_hit(Rect2(384, 232, 280, 112), "poker_nick", nick.slot)
	Marks.draw_loupe(s, nick, box, Vector2(594, 276), now, state.nick_green, Sight.watching(state.eyes, now, box))


func _verdict(s, state: Dictionary) -> void:
	var now := int(s.surface_simulation_time_msec())
	if state.mark_fx.get("took", false):
		Marks.draw_taken(s, Deal.hole_rect(-1, int(state.mark_fx.slot)), now - int(state.mark_fx.at))
	if not state.trick_verdict.is_empty():
		Sight.stamp(s, state.trick_verdict, Vector2(450, 258), now - int(state.trick_verdict.at), 28)


func _table(s, state: Dictionary) -> void:
	var room: Rect2 = s.surface_table_band(0, 174)
	var far := rail_path(room, 78, 62, 50)
	var lip := rail_path(room, 345, -20, 50)
	wash(s, room, Color(INK, 0.11), Color(INK, 0.67))
	# The night changes the shade and the pool of light, never the seat positions.
	var lamp := str(state.night_scene.lamp)
	var light := Color("#ffc47d")
	var cloth := Color("#176554")
	match lamp:
		"knock_blackout":
			light = Color("#ff9982")
			cloth = Color("#224952")
		"hard_focus":
			light = Color("#d0e4ff")
			cloth = Color("#185163")
		"ledger_pool": cloth = Color("#465b41")
		"low_warm": cloth = Color("#105747")
	for layer in [[38, INK], [35, BRASS], [32, Color("#301322")], [28, LEATHER], [20, Color("#843f36")], [11, Color("#692c2c")]]:
		s.draw_polyline(far, layer[1], layer[0], true)
	var field := far.duplicate()
	var dye := PackedColorArray()
	for p in far:
		dye.append(cloth.lerp(Color("#082931"), clampf((p.y - 78) / 104, 0, 1)))
	field.append_array([Vector2(far[-1].x, 365), Vector2(far[0].x, 365)])
	dye.append_array([Color("#082c30"), Color("#082c30")])
	s.draw_polygon(field, dye)
	s.draw_polyline(far, INK, 6, true)
	s.draw_polyline(far, GOLD, 1.5, true)
	s.draw_polyline(Transform2D(0.0, Vector2(0, 29)) * far, THREAD, 1, true)
	for i in range(1, far.size(), 3):
		diamond(s, far[i] - Vector2(0, 9), Vector2(4, 2.5), BRASS)
	# Two nested contours follow the betting line around the board.
	for radius in [0, 5]:
		var loop := PackedVector2Array()
		for i in 65:
			loop.append(Vector2(450, 207) + Vector2.from_angle(i * TAU / 64) * Vector2(290 + radius, 80 + radius))
		s.draw_polyline(loop, Color(GOLD, 0.17 if radius else 0.31), 1, true)
	s.live(func() -> void:
		var level := 0.10 if state.reduce_motion else 0.105 + 0.006 * sin(Cast._surface_clock(s) * 1.8)
		s.draw_polygon([Vector2(410, 28), Vector2(490, 28), Vector2(688, 269), Vector2(212, 269)],
			[Color(light, level), Color(light, level), Color(light, 0), Color(light, 0)]))
	_lamp(s, light)
	# The player leans over a padded rail with a narrow brass seam.
	rail_ends(s, far[0].y, lip[0].y, LEATHER)
	for layer in [[39, INK], [36, BRASS], [32, LEATHER], [25, Color("#803835")], [15, Color("#9d4938")]]:
		s.draw_polyline(lip, layer[1], layer[0], true)
	var seam := Transform2D(0.0, Vector2(0, -11)) * lip
	for i in range(1, seam.size()):
		s.draw_line(seam[i - 1], seam[i - 1].lerp(seam[i], 0.8), THREAD, 1)
	var wood := Transform2D(0.0, Vector2(0, 4)) * lip
	var fascia := wood.duplicate()
	fascia.append_array([Vector2(wood[-1].x, 430), Vector2(wood[0].x, 430)])
	s.draw_polygon(fascia, [Color("#321b20")])
	s.draw_polyline(wood, BRASS, 1.5, true)
	wash(s, s.surface_table_band(349, 81), Color("#321b20"), Color("#1b111a"))
	s.draw_line(Vector2(room.position.x, 425), Vector2(room.end.x, 425), BRASS, 1)


func _lamp(s, light: Color) -> void:
	var c := Vector2(450, 0)
	s.draw_line(c, c + Vector2(0, 11), BRASS, 5)
	s.draw_rect(Rect2(439, 7, 22, 7), GOLD)
	var shade := PackedVector2Array([Vector2(404, 26), Vector2(419, 14), Vector2(436, 11), Vector2(464, 11), Vector2(481, 14), Vector2(496, 26)])
	s.draw_polygon(shade, [Color("#12362e"), Color("#1b6651"), MINT, Color("#2d866a"), Color("#1b6651"), Color("#12362e")])
	s.draw_polyline(shade, BRASS, 2.0, true)
	for i in 5:
		var x := (i - 2) * 12
		s.draw_line(Vector2(450 + x, 13), Vector2(450 + x * 1.45, 26), THREAD, 1)
	s.draw_rect(Rect2(402, 25, 96, 6), BRASS)
	s.draw_rect(Rect2(406, 27, 88, 3), IVORY)
	wash(s, Rect2(408, 30, 84, 12), Color(light, 0.42), Color(light, 0))


func _dealer(s, state: Dictionary) -> void:
	if state.dealer_member_id == "":
		return
	var working := deal.card_time >= 0
	var pos: Vector2 = Deal.STATION.character_foot
	s.live(func() -> void:
		var reach := 0.0 if state.reduce_motion or not working else sin(deal.card_time / 105.0) * 1.8
		var time := Cast._surface_clock(s)
		_character(s, state.dealer_member_id, state.dealer_character_model, pos, 0.92, time,
			"deal" if working else "watching", sin(time * 1.2) * 1.5, reach))
	var deck: Rect2 = Deal.STATION.deck_card_rect
	for i in range(3, -1, -1):
		s.draw_rect(Rect2(deck.position + Vector2(-i, i), deck.size), IVORY if i % 2 else PLUM)
	back(s, deck)
	if not state.community_cards.is_empty() or not state.player_active:
		back(s, Deal.STATION.muck_rect)
	s.surface_label_centered("%s   •   Dealer" % state.dealer_name, Rect2(309, 81, 120, 18), 11, GOLD)


func _character(s, id: String, model: Dictionary, foot: Vector2, scale: float, t: float, pose: String, eyes: float, lean: float) -> void:
	Cast._draw_table_character(s, {
		"role": "crew", "identity": id, "pose": pose, "silhouette": model.get("silhouette", "coat"),
		"hair": Color(model.get("hair_color", "#171022")), "skin": Color(model.get("skin_color", "#c49371")),
		"jacket": Color(model.get("jacket_color", "#211c30")), "accent": Color(model.get("accent_color", "#e4d2a7")),
		"eye_offset": eyes, "blink": fposmod(t, 3.1) > 2.96, "body_bob": sin(t * 1.7) + lean,
		"head_y": lean * 0.48, "sway_amount": 1.55,
	}, foot, scale, t)


func _guest(s, state: Dictionary, i: int, settled: bool) -> void:
	var seat: Dictionary = state.seats[i]
	var place := int(state.seat_indices[i])
	var foot: Vector2 = Deal.SEATS[place]
	var actor: String = seat.member_id
	var active: bool = seat.active
	var turn: bool = state.turn_owner == actor and deal.card_time < 0
	var mood := str(seat.get("tell_emotion", ""))
	var variant := str(seat.get("portrait_variant", ""))
	var offset := float(absi(actor.hash()) % 2300) / 1000.0
	var winner: bool = settled and actor in state.last_result.get("winners", [])
	var study := false
	if not state.table_talk_active and not state.tell_panel_open and not state.raise_panel_open and state.buy_in_open \
			and not state.legal_actions.is_empty() and deal.card_time < 0 and not deal.settling(state):
		s.surface_add_focusable_hit(Deal.focus_rect(place), "poker_study", i)
		study = state.studied_seat == i or s.surface_region_hovered("poker_study", i) or s.surface_has_button_focus("poker_study", i)
	var lit: bool = turn or seat.conversation_active or winner or study
	var ink := GOLD if lit else IVORY if active else FADED
	if lit:
		s.live(func() -> void:
			var glow := 0.15 if state.reduce_motion else 0.16 + 0.03 * sin((Cast._surface_clock(s) + offset) * 2.4)
			s.draw_circle(foot - Vector2(0, 29), 44, Color(GOLD, glow * 0.42))
			s.draw_circle(foot - Vector2(0, 29), 36, Color(GOLD, glow)))
		s.draw_line(foot + Vector2(-45, 18), foot + Vector2(45, 18), GOLD, 2)
		diamond(s, foot + Vector2(-51, 9), Vector2(4, 5), GOLD)
	if not active:
		s.draw_circle(foot - Vector2(0, 25), 33, Color(INK, 0.15))
	var pose := "covered" if not active else "watching" if turn else "idle"
	var eyes := 1.5 if foot.x < 450 else -1.5
	var worried := false
	if seat.conversation_active or mood == "pushy" or seat.last_action in ["raise", "all_in"]:
		pose = "snitch"
	elif mood == "confidence" or variant.contains("still") or variant.contains("down"):
		pose = "covered"
	elif mood == "scared" or variant.contains("door"):
		eyes = -3
	elif mood == "worry":
		worried = true
	var scale := clampf(float(seat.character_model.get("scale", 1)) * 0.85, 0.77, 0.93)
	s.live(func() -> void:
		var t := Cast._surface_clock(s) + offset
		_character(s, actor, seat.character_model, foot, scale, t, pose, 2.5 * sin(t * 4) if worried else eyes, 2.5 if turn else 0.0))
	var tag := str(seat.name)
	if seat.has("stack"):
		tag += "   $%d" % int(seat.stack)
	s.surface_label_centered(tag, Rect2(foot + Vector2(-50, 0), Vector2(100, 18)), 12, ink)
	if active:
		for slot in mini(2, seat.cards.size()):
			deal.resting_card(s, actor, slot, seat.cards[slot], Deal.hole_rect(place, slot), _best(state, seat.cards[slot]))
	if actor == state.dealer_actor:
		_button(s, foot + Vector2(42 if foot.x > 450 else -42, 37))
	var action := str(seat.last_action).capitalize()
	if action in ["Ready", "Waiting"]:
		action = ""
	if not active:
		action = "Folded"
	elif winner:
		action = "Won $%d" % int(state.last_result.awards.get(actor, 0))
	elif state.phase == "idle":
		action = Rail.hand_name(seat.get("showdown_hand", {})) if settled else ""
	elif seat.all_in:
		action = "All in"
	elif turn:
		action = MOODS.get(mood, "Thinking") + "?"
	elif MOODS.has(mood) and state.phase != "idle" and deal.card_time < 0:
		action += (" · " if not action.is_empty() else "") + str(MOODS[mood]) + "?"
	if not action.is_empty():
		s.surface_label_centered(action, Rect2(foot + Vector2(-57, 56 if active else 21), Vector2(114, 17)), 11, MINT if winner else ink)


func _button(s, pos: Vector2) -> void:
	s.draw_circle(pos + Vector2(0, 2), 10, SHADOW)
	s.draw_circle(pos, 10, IVORY)
	s.draw_circle(pos, 8, BRASS, false, 1)
	s.surface_label_centered_plain("D", Rect2(pos - Vector2(8, 9), Vector2(16, 18)), 11, INK)


func _board(s, state: Dictionary, settled: bool) -> void:
	var idle: bool = state.phase == "idle"
	var pot := int(state.pot)
	if idle:
		for award in state.last_result.get("awards", {}).values():
			pot += int(award)
	if pot > 0:
		s.surface_label_centered("POT   $%d" % pot, Rect2(174, 228, 114, 22), 15, GOLD)
	var empty: bool = state.community_cards.is_empty()
	if empty and not _shuffling(state):
		for direction in [-1, 1]:
			var edge := Vector2(450 + 108 * direction, 191)
			s.draw_line(edge, edge + Vector2(23 * direction, 0), THREAD, 1)
			diamond(s, edge + Vector2(29 * direction, 0), Vector2(4, 3), GOLD)
		s.surface_label_centered("B A C K   R O O M", Rect2(344, 170, 212, 31), 21, GOLD)
		s.surface_label_centered("No-limit Hold’em    •    $%d / $%d" % state.blinds, Rect2(340, 201, 220, 19), 12, IVORY)
	for i in state.community_cards.size():
		var data: Dictionary = state.community_cards[i]
		deal.resting_card(s, "board", i, data, Deal.board_rect(i), _best(state, data))
	var title := str(state.phase).to_upper()
	if settled:
		title = "SHOWDOWN" if state.seats.any(func(seat): return seat.has("showdown_hand")) else "RESULT"
	elif deal.settling(state):
		title = "PAYOUT"
	elif deal.card_time >= 0:
		title = "DEALING"
	if idle and not settled and not deal.settling(state):
		title = str(NIGHTS.get(state.night_id, "Hold’em"))
	var hand := mini(int(state.hand_cap), int(state.hand_number) + (0 if settled or deal.settling(state) else 1))
	s.surface_label_centered(title, Rect2(613, 218, 130, 22), 14, GOLD)
	s.surface_label_centered("Hand %d of %d" % [hand, state.hand_cap], Rect2(613, 240, 130, 17), 11, IVORY)


func _best(state: Dictionary, data: Dictionary) -> bool:
	return deal.card_time < 0 and state.community_cards.size() >= 4 and data in state.highlighted_cards


func _player(s, state: Dictionary) -> void:
	if state.turn_engine != "ordered_v1":
		for i in state.player_cards.size():
			var box := Rect2(Vector2(298 + i * 62, 238), CARD * 1.15)
			card(s, state.player_cards[i], box.position, 1.15)
			if state.phase == "draw":
				s.surface_add_focusable_hit(box.grow(5), "poker_card", i)
				s.surface_label_centered("Keep" if i in state.held else "Draw", Rect2(box.position + Vector2(0, 70), Vector2(box.size.x, 17)), 10, GOLD)
		return
	var acting: bool = state.turn_owner == "player" and deal.card_time < 0
	if acting:
		s.draw_arc(Vector2(450, 253), 72, 0.23, PI - 0.23, 36, GOLD, 2, true)
	if state.dealer_actor == "player":
		_button(s, Vector2(373, 303))
	for i in mini(2, state.player_cards.size()):
		var data: Dictionary = state.player_cards[i]
		deal.resting_card(s, "player", i, data, Deal.hole_rect(-1, i), _best(state, data))
	Deal.pile(s, state.player_stack, Deal.STACK, 3)
	s.surface_label_centered("Stack   $%d" % state.player_stack, Rect2(239, 267, 92, 22), 13, IVORY)
	var swing := int(state.session_swing)
	s.surface_label_centered("Tonight   %s$%d" % ["+" if swing > 0 else "−" if swing < 0 else "", absi(swing)], Rect2(236, 290, 98, 17), 11, MINT if swing > 0 else ROSE if swing < 0 else FADED)
	if deal.card_time >= 0:
		return
	var hand: Dictionary = state.player_hand
	if not hand.is_empty():
		s.surface_label_centered("ALL IN" if state.player_all_in else "YOUR HAND", Rect2(529, 256, 136, 18), 11, GOLD)
		var label := Rail.hand_name(hand)
		s.surface_label_centered(label, Rect2(520, 274, 154, 25), 16, IVORY)
	elif not state.player_active:
		s.surface_label_centered("Folded", Rect2(392, 267, 116, 21), 14, FADED)
	else:
		s.surface_label_centered("Best five cards win", Rect2(332, 255, 236, 24), 16, IVORY)
		s.surface_label_centered("Use your cards and the board.", Rect2(324, 281, 252, 18), 11, FADED)
