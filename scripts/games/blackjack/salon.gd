extends "res://scripts/games/salon_trim.gd"

const Sight := preload("res://scripts/games/blackjack/dealer_sight.gd")
const Peek := preload("res://scripts/games/blackjack/peek.gd")
const Card := preload("res://scripts/games/playing_card_renderer.gd")
const Shoe := preload("res://scripts/core/card_shoe.gd")
const PLUM := Color("#501c31")
const CLOTH := Color("#09493f")
const ETCH := Color(1, 0.89, 0.56, 0.34)
const CARD := Sight.CARD_SIZE
const WAGER := Sight.WAGER
const BANK := Vector2(350, 143)


static func room(s, clock: float) -> void:
	# The stage underneath is the live room. Keep its landmarks and moving
	# people visible all the way down to the back edge of the rail.
	wash(s, Rect2(0, 0, 900, 163), Color(INK, 0.0), Color(INK, 0.42))
	# Layers follow one continuous rail, with the front lip casting on the baize.
	var path := PackedVector2Array()
	for i in range(41):
		var x := float(i) * 22.5
		path.append(Vector2(x, 109 + 46 * pow(absf(x - 450) / 450, 2.4)))
	for i in range(1, 4):
		s.draw_polyline(path, Color(0.05, 0.02, 0.04, 0.085), 38 + 6 * i)
	for layer in [[38, Color("#1f0b12")], [32, BRASS], [27, Color("#4d1f1d")], [19, Color("#863f2b")], [12, Color("#60231d")]]:
		s.draw_polyline(path, layer[1], layer[0])
	var field := path.duplicate()
	field.append_array(PackedVector2Array([Vector2(900, 342), Vector2(0, 342)]))
	var colors := PackedColorArray()
	for point in field:
		colors.append(Color("#086354").lerp(Color("#062a2b"), clampf(absf(point.x - 450) / 690 + (point.y - 109) * 0.0016, 0, 1)))
	s.draw_polygon(field, colors)
	s.draw_polyline(path, Color("#23161b"), 8)
	s.draw_polyline(path, GOLD, 3)
	for i in range(1, 40):
		var glint := pow(maxf(0, cos(i * 0.37 - clock * 0.64)), 8)
		var pin := path[i] - Vector2(0, 9)
		diamond(s, pin, Vector2(3.5, 3), Color("#3f1a15"))
		diamond(s, pin, Vector2(2.5, 2), BRASS.lerp(IVORY, 0.24 + glint * 0.66))
		path[i] += Vector2(0, 26)
	s.draw_polyline(path, ETCH, 1)
	for side in [-1, 1]:
		for i in range(3):
			var p := Vector2(450 + side * (87 + 12 * i), 200)
			diamond(s, p, Vector2(4, 5), ETCH)
		s.draw_line(Vector2(450 + side * 119, 200), Vector2(450 + side * 139, 200), ETCH)
	s.surface_label_centered("B L A C K J A C K", Rect2(370, 190, 160, 19), 12, GOLD)
	wash(s, Rect2(0, 317, 900, 25), Color("#361b1e"), Color("#1a121a"))
	wash(s, Rect2(0, 342, 900, 88), Color("#5b2a22"), Color("#210e16"))
	for y in [317, 340, 343, 426]:
		s.draw_line(Vector2(0, y), Vector2(900, y), GOLD if y == 340 else BRASS)
	for box in [Rect2(10, 348, 279, 74), Rect2(296, 348, 271, 74), Rect2(574, 348, 316, 74)]:
		wash(s, box, Color("#231c26"), INK)
		rim(s, box, BRASS)


static func tray(s) -> void:
	var r := Rect2(305, 132, 84, 30)
	s.draw_rect(r.grow(2), BRASS)
	wash(s, r, INK, Color("#362130"))
	for i in range(7):
		var ink: Color = [ROSE, GOLD, MINT, Color("#8da2ea")][i % 4]
		var x := 308 + i * 11
		s.draw_rect(Rect2(x, 134, 11, 25), SHADOW)
		for j in range(5 + i % 3):
			var y := 156 - j * 3
			s.draw_rect(Rect2(x + 1, y, 9, 2), ink)
			s.draw_rect(Rect2(x + 4, y, 2, 2), IVORY)


static func shoe(s, state: Dictionary, ready: bool) -> void:
	var base := Rect2(699, 108, 65, 64)
	s.draw_rect(Rect2(701, 116, 68, 62), SHADOW)
	wash(s, base, Color("#76382a"), Color("#2f1720"))
	rim(s, base, GOLD if ready else BRASS)
	for i in range(7):
		s.draw_rect(Rect2(710 + i, 128 - 3 * i, 39, 42), IVORY if i % 2 else BRASS)
	back(s, Rect2(716, 110, 39, 49))
	wash(s, Rect2(700, 151, 63, 20), Color("#41212a"), INK)
	s.surface_label_centered("CUT" if ready else "SHOE", Rect2(701, 151, 61, 20), 10, GOLD)
	s.surface_label_centered("%d LEFT" % int(state.get("shoe_remaining", 0)), Rect2(692, 174, 80, 16), 9, IVORY)


static func back(s, box: Rect2) -> void:
	s.draw_rect(box, IVORY)
	var inside := box.grow(-2.0)
	wash(s, inside, Color("#8b2442"), PLUM)
	s.draw_rect(inside.grow(-2), GOLD, false, 1)
	var c := box.get_center()
	diamond(s, c, box.size * Vector2(0.34, 0.39), GOLD)
	diamond(s, c, box.size * Vector2(0.29, 0.34), PLUM)
	diamond(s, c, box.size * Vector2(0.16, 0.20), GOLD)
	diamond(s, c, box.size * Vector2(0.09, 0.13), PLUM)


static func card(s, data: Dictionary, at: Vector2, scale: float, height: float = 0.0, turn: float = 1.0, angle: float = 0.0) -> void:
	var size := CARD * scale
	var shadow := Rect2(at + Vector2(1.5 + height * 0.23, 2 + height * 0.12), size)
	s.draw_rect(shadow.grow(height * 0.09), Color(0.015, 0.007, 0.025, 0.47 - minf(0.3, height * 0.011)))
	var center := at + size * 0.5 - Vector2(0, height)
	var width := maxf(0.038, absf(cos(PI * turn)))
	var transformed := not is_zero_approx(angle) or width < 0.999
	if transformed:
		var transform: Dictionary = s.debug_design_space_transform(s.surface_board_size())
		var factor: Vector2 = transform.scale
		s.draw_set_transform(Vector2(transform.position) + center * factor, angle, factor * Vector2(width, 1))
		center = Vector2.ZERO
	var box := Rect2(center - size * 0.5, size)
	s.draw_rect(box.grow(0.8), Color("#302029"))
	if turn < 0.5 or bool(data.get("hidden", false)):
		back(s, box)
	else:
		var rank := int(data.get("rank", 2))
		var suit := int(data.get("suit", 0))
		var ink := Color("#bd1735") if suit in [1, 3] else Color("#161727")
		wash(s, box, Color("#fffef6"), Color("#f4e6ce"))
		s.draw_line(box.position, box.position + Vector2(size.x, 0), Color.WHITE)
		var label_size := maxi(8, roundi(17 * scale))
		s.surface_label_centered_plain(Shoe.rank_label(rank), Rect2(box.position + Vector2(1, 1), Vector2(21, 21) * scale), label_size, ink)
		Card.draw_suit(s, box.position + size * Vector2(0.57, 0.62), suit, ink, scale)
		if scale > 0.6:
			Card.draw_suit(s, box.position + size * Vector2(0.78, 0.17), suit, ink, scale * 0.50)
			Card.draw_suit(s, box.position + size * Vector2(0.20, 0.84), suit, ink, scale * 0.44)
	if transformed:
		s.surface_begin_design_space(s.surface_board_size())


static func panel(s, box: Rect2) -> void:
	wash(s, box, Color("#25222a"), Color("#100f19"))
	rim(s, box, BRASS)


static func spotlight(s, focus: Dictionary) -> void:
	var beam: Dictionary = focus.get("spotlight", {})
	if beam.is_empty():
		return
	var origin := Sight.EYES
	var depth := float(beam.depth)
	var mid := depth * 0.52
	var danger := smoothstep(38, 82, float(focus.get("peek_danger", 0)))
	var tint := Color("#ffd27e").lerp(Color("#ff6b55"), danger)
	var left := Vector2(Sight.left_at(beam, depth), origin.y + depth)
	var right := Vector2(Sight.right_at(beam, depth), left.y)
	var end := (left + right) * 0.5
	# Soft pools across the baize, with a fine bright line on the two
	# actual edges used by the security check. No glow outside the cone.
	var eye_l := origin - Vector2(Sight.HALF_BRIDGE, 0)
	var eye_r := origin + Vector2(Sight.HALF_BRIDGE, 0)
	var ml := Vector2(Sight.left_at(beam, mid), origin.y + mid)
	var mr := Vector2(Sight.right_at(beam, mid), ml.y)
	var lens := Color(tint, 0.09)
	var light := Color(tint, 0.19 + 0.065 * danger)
	var fade := Color(tint, 0.055)
	s.draw_polygon([eye_l, eye_r, mr, ml], [lens, lens, light, light])
	s.draw_polygon([ml, mr, right, left], [light, light, fade, fade])
	for edge in [0, 1]:
		var root := eye_l if edge == 0 else eye_r
		var tip := left if edge == 0 else right
		var inner := tip.lerp(end, 0.16)
		s.draw_polygon([root, tip, inner], [Color(tint, 0.06), Color(tint, 0.32), Color(tint, 0)])
		s.draw_line(root, tip, Color(tint, 0.69), 1.0, true)
	# A foreshortened arc defines the far edge. The eye travels with the
	# dealer's head while the entire table stays in the same coordinate space.
	var rim_points := PackedVector2Array()
	for i in range(25):
		var f := i / 24.0
		rim_points.append(left.lerp(right, f) + Vector2(0, sin(PI * f) * 13))
	s.draw_polygon(rim_points, [fade])
	s.draw_polyline(rim_points, Color(tint, 0.50), 1.2, true)


static func hole_sight(s, state: Dictionary, focus: Dictionary) -> void:
	var lit := not bool(focus.get("peek_window_open", false))
	var ink := ROSE if lit else MINT
	var hole := Sight.HOLE
	var frame := hole.grow(3)
	var held := Peek.held(state, int(s.surface_simulation_time_msec()))
	if lit:
		s.draw_rect(frame.grow(2), Color(ROSE, 0.13), false, 3)
	# The eye is open while the card is watched, closed when in shadow.
	# Leave the face alone: a lift can never reveal a rank.
	var eye := Vector2(hole.end.x + 36, hole.get_center().y - 5)
	var lid := PackedVector2Array()
	for i in range(13):
		var f := i / 12.0
		lid.append(eye + Vector2(26 * f - 13, sin(PI * f) * (7 if lit else 3)))
	if lit:
		for i in range(11, -1, -1):
			var f := i / 12.0
			lid.append(eye + Vector2(26 * f - 13, -7 * sin(PI * f)))
		s.draw_polygon(lid, [INK])
		s.draw_circle(eye, 4, ink)
		s.draw_circle(eye + Vector2(-1, -1), 1.5, IVORY)
	else:
		for i in [3, 6, 9]:
			s.draw_line(lid[i], lid[i] + Vector2((i - 6) * 0.6, 4), ink, 1.5)
	s.draw_polyline(lid, ink, 1.7, true)
	var label := "WATCHED" if lit else "IN SHADE"
	if held >= Peek.LIFT_MSEC and not lit:
		label = "RELEASE"
	s.surface_label_centered(label, Rect2(eye + Vector2(-31, 9), Vector2(62, 15)), 9, ink)
	for corner in [frame.position, frame.end]:
		var direction := 1 if corner == frame.position else -1
		s.draw_line(corner, corner + Vector2(8 * direction, 0), ink, 2)
		s.draw_line(corner, corner + Vector2(0, 8 * direction), ink, 2)


static func peek_controls(s, state: Dictionary, ready: bool) -> void:
	var held := Peek.held(state, int(s.surface_simulation_time_msec()))
	var live := ready and bool(state.get("peek_available", false))
	var extra := Peek.extra_heat(held)
	var hint := "Pull the dealer's gaze away"
	if live:
		hint = "Release Peek in the shade"
	if held >= 0:
		hint = "Drag off to cancel"
		if extra > 0:
			hint += "   +%d Heat" % extra
	s.surface_label_centered("DISTRACTIONS", Rect2(686, 239, 199, 17), 10, GOLD)
	s.surface_label_centered(hint, Rect2(682, 256, 207, 20), 11, ROSE if extra > 0 else IVORY)
	if not live:
		return
	var label := "HOLD PEEK" if held < 0 else "LIFTING" if held < Peek.LIFT_MSEC else "LIFTED"
	key(s, Peek.BUTTON, label, ROSE if extra > 0 else GOLD, true, held >= Peek.LIFT_MSEC, s.surface_region_hovered("blackjack_peek", 0))
	s.surface_add_hold_hit(Peek.BUTTON, "blackjack_peek", 0)


static func wager(s, selected: bool) -> void:
	for i in range(2):
		var line := PackedVector2Array()
		for j in range(33):
			var a := TAU * j / 32.0
			line.append(WAGER + Vector2(cos(a) * (32 + 4 * i), sin(a) * (10 + i * 2)))
		s.draw_polyline(line, GOLD if selected else ETCH, 1.2)
	for sign_x in [-1, 1]:
		diamond(s, WAGER + Vector2(45 * sign_x, 0), Vector2(4, 5), GOLD)


static func guest(s, state: Dictionary, patron: Dictionary, i: int, p: Vector2, accent: Color, tell: bool) -> void:
	var wager_data: Dictionary = patron.get("visible_bet", patron.get("wager", {}))
	var name := str(patron.get("name", "Guest")).to_upper().left(12)
	var label := str(patron.get("tell", "Watching")) if tell else "Covered" if patron.get("covered", false) else "Cover"
	var plaque := Rect2(p.x - 49, p.y + 2, 98, 27)
	panel(s, plaque)
	s.surface_label_centered(name, Rect2(plaque.position, Vector2(98, 14)), 9, IVORY)
	s.surface_label_centered(label.to_upper().left(17), Rect2(plaque.position + Vector2(0, 12), Vector2(98, 13)), 8, accent)
	s.surface_add_invisible_hit(Rect2(p.x - 39, p.y - 54, 78, 84), "blackjack_patron_cover", i)
	var risk := clampf(float(patron.get("active_snitch_risk", 0)) / 60.0, 0, 1)
	s.draw_rect(Rect2(p.x - 47, p.y + 27, 94 * risk, 2), ROSE)
	if wager_data.is_empty():
		return
	var base := p + Vector2(-49, 81)
	s.draw_rect(Rect2(base, Vector2(98, 18)), Color(INK, 0.8))
	var stake := int(wager_data.get("stake", 0))
	var rapport := int(patron.get("rapport", 50))
	s.surface_label_centered("%s  $%d" % [str(wager_data.get("label", "Bet")).to_upper().left(9), stake], Rect2(base, Vector2(98, 16)), 8, GOLD)
	s.draw_rect(Rect2(base + Vector2(0, 16), Vector2(0.98 * rapport, 2)), MINT if rapport >= 50 else ROSE)
	var action := str(state.get("patron_wager_action", ""))
	if not action.is_empty() and bool(state.get("can_deal", false)):
		for j in range(2):
			var rect := Rect2(base + Vector2(50 * j, 20), Vector2(48, 16))
			var index := i + 100 * j
			key(s, rect, "WITH" if j == 0 else "FADE", MINT if j == 0 else ROSE, true, false, s.surface_region_hovered(action, index))
			s.surface_add_exact_hit(rect, action, index)


# Both the last frame in flight and the card resting on the cloth use
# these anchors. Re-space the old cards during a hit or a split.
static func position(zone: String, hand: int, index: int, count: int, hands: int, seat: Vector2 = Vector2.ZERO) -> Vector2:
	var gaps := maxi(1, count - 1)
	if zone == "patron":
		return seat + Vector2(-44 + index * minf(22, 60.0 / gaps), 32)
	if zone == "dealer":
		return Sight.HOLE.position + Vector2(index * minf(43, 116.0 / gaps) - 43.0, 0)
	var lane := minf(182, 452.0 / maxi(1, hands))
	var center := 450 + (hand - (hands - 1) * 0.5) * lane
	var gap := minf(44, (lane - 48) / gaps)
	return Vector2(center - 19 + (index - gaps * 0.5) * gap, 233)


static func flight(s, event: Dictionary, target: Vector2, start: Vector2, t: float, scale: float) -> void:
	var flip := str(event.label) == "hole reveal"
	var slide := str(event.label) == "split slide"
	var hidden := bool(event.card.get("hidden", false))
	var turn: float = smoothstep(0.06, 0.91, t) if flip else 1.0 if slide or hidden else smoothstep(0.14, 0.78, t)
	var arc := sin(PI * t)
	var distance := start.distance_to(target)
	var eased := 1.0 - pow(1.0 - t, 3.0) * (1.0 + 3.0 * t)
	var pos := target if flip else start.lerp(target, eased)
	var side := -1.0 if int(event.card_index) % 2 == 0 else 1.0
	var height := (10.0 if flip else 2.0 if slide else clampf(distance * 0.067, 5, 20)) * arc * arc
	if not flip and not slide:
		pos.x += side * minf(10.0, distance * 0.06) * arc * arc
		scale = lerpf(0.73, scale, eased)
	var roll := (0.09 if flip else 0.15 if slide else 0.32) * side * arc * arc
	card(s, event.card, pos, scale, height, turn, roll)


static func payout_chip(s, t: float, i: int, delta: int, value: int, paint: Color) -> void:
	if t <= 0 or t >= 1:
		return
	var a := BANK if delta > 0 else WAGER
	var b := BANK if delta < 0 else Vector2(108, 380)
	var lane := float(i % 3 - 1)
	var progress := smoothstep(0, 0.94, t)
	var p := a.lerp(b, progress) + Vector2(lane * 22, (i % 2) * 4) * sin(t * PI)
	if delta > 0:
		p.x += 108 * sin(progress * PI)
	var bounce := 0.0
	if t < 0.63:
		bounce = 24 * sin(PI * t / 0.63)
	elif t < 0.85:
		bounce = 6 * sin(PI * (t - 0.63) / 0.22)
	else:
		bounce = 1.8 * sin(PI * (t - 0.85) / 0.15)
	var radius := 11 * minf(smoothstep(0, 0.1, t), 1 - smoothstep(0.90, 1, t))
	s.draw_circle(p + Vector2(0, 3), radius, SHADOW)
	if radius > 5:
		chip(s, p - Vector2(0, bounce), value, radius, paint, false)


static func control_hint(s, state: Dictionary) -> String:
	var action := str(s.hovered_surface_action)
	var index := int(s.hovered_surface_index)
	if action.is_empty() and s.has_focus() and s.surface_button_action != s.surface_button_default:
		action = str(s.surface_button_action)
		index = int(s.surface_button_index)
	if Peek.held(state, int(s.surface_simulation_time_msec())) >= 0:
		return "Release when the card is out of the light. Drag off the button to cancel. Lingering adds Heat."
	match action:
		"blackjack_peek": return "Hold to lift the card. If the light touches it when you release, the dealer catches you."
		"blackjack_distraction":
			var choices: Array = state.get("distractions", [])
			if index >= 0 and index < choices.size():
				var choice: Dictionary = choices[index]
				return "%s draws the dealer away for %.1f seconds. Patrons can still see you." % [choice.label, int(choice.duration_msec) / 1000.0]
		"blackjack_count_toggle": return "Track the cards as they appear. Missing the count can attract attention."
		"blackjack_patron_cover": return "Distract this guest to reduce the chance they report you."
		"blackjack_patron_bet": return "Set up a contrasting bet. Review the amount before Deal." if index >= 100 else "Match this guest's bet. Review the amount before Deal."
		"blackjack_hit", "blackjack_tap_gesture": return "Hit draws a card. A total over 21 loses the hand."
		"blackjack_stand", "blackjack_wave_gesture": return "Stand keeps your total and ends your turn on this hand."
		"blackjack_double": return "Double the bet on this hand and take exactly one more card."
		"blackjack_split": return "Match the bet to play each card as a separate hand."
		"blackjack_surrender": return "Give up this hand and recover half your bet."
		"blackjack_settle": return "Reveal the dealer's cards and settle the bets."
		"blackjack_cut_gesture": return "Hold the shoe and release here to deal for the displayed bet."
		"blackjack_deal": return "Deal starts the hand. The amount includes your optional bets."
		"blackjack_wager_place_gesture", "blackjack_chip": return "Tap to add this chip or drag it into the gold ring."
		"blackjack_remove_chip": return "Remove this amount from your bet, down to the table minimum."
		"blackjack_clear_bet": return "Reset to the table minimum and remove optional bets."
		"blackjack_max_bet": return "Set the largest bet you can make at this table."
		"blackjack_undo_bet": return "Undo your last change to the wager."
		"blackjack_repeat_bet", "blackjack_rebet": return "Restore your last wager. Press Deal when you're ready."
	return ""
