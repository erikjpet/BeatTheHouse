extends "res://scripts/games/salon_cards.gd"

# The animation events, resting cards and conversation anchors all use these seats.
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const CARDS := "crew_poker_cards"
const CHIPS := "crew_poker_chips"
const PAYOUT := "crew_poker_payout"
const SEATS := [Vector2(76, 143), Vector2(219, 102), Vector2(531, 80), Vector2(681, 102), Vector2(824, 143)]
const BETS := [Vector2(159, 211), Vector2(286, 166), Vector2(592, 132), Vector2(614, 181), Vector2(741, 211)]
const SEAT_ORDER := {1: [2], 2: [1, 3], 3: [1, 2, 3], 4: [0, 1, 3, 4], 5: [0, 1, 2, 3, 4]}
const PLAYER_BET := Vector2(347, 276)
const STACK := Vector2(209, 288)
const EYES := Vector2(369, 44)
const STATION := {
	"character_foot": Vector2(369, 80), "character_scale": 0.92,
	"deck_card_rect": Rect2(329, 103, 24, 35), "muck_rect": Rect2(385, 103, 24, 35),
	"pot_center": Vector2(231, 218), "station_bounds": Rect2(308, 3, 122, 137),
}
const STACK_COLORS := [Color("#ae3344"), Color("#3387a0"), Color("#cd872c"), Color("#735399")]

var card_time := -1.0
var chip_time := -1.0
var award_time := -1.0
var card_events: Array = []
var chip_events: Array = []
var award_events: Array = []


static func focus_rect(place: int) -> Rect2:
	return Rect2(SEATS[place] - Vector2(61, 70), Vector2(122, 142))


static func hole_rect(place: int, index: int) -> Rect2:
	if place < 0:
		return Rect2(Vector2(391 + index * 63, 239), CARD * 1.3)
	return Rect2(SEATS[place] + Vector2(-26 + index * 28, 20), CARD * 0.58)


static func board_rect(index: int) -> Rect2:
	return Rect2(Vector2(309 + index * 58, 162), CARD * 1.16)


func clock(s, state: Dictionary) -> void:
	card_time = _elapsed(s, CARDS, state.reduce_motion)
	chip_time = _elapsed(s, CHIPS, state.reduce_motion)
	award_time = _elapsed(s, PAYOUT, state.reduce_motion)
	card_events = state.card_animation_events if card_time >= 0 else []
	chip_events = state.chip_animation_events if chip_time >= 0 else []
	award_events = state.payout_animation_events if award_time >= 0 else []


func _elapsed(s, channel: String, reduced: bool) -> float:
	return float(s.surface_elapsed(channel)) * 1000.0 if not reduced and s.surface_animation_active(channel) else -1.0


func settling(state: Dictionary) -> bool:
	return state.poker_animation_showdown and (card_time >= 0 or chip_time >= 0 or award_time >= 0)


func resting_card(s, actor: String, index: int, data: Dictionary, rect: Rect2, best: bool = false) -> void:
	for event in card_events:
		if event.actor != actor or event.card_index != index or event.kind == "collect":
			continue
		if not s.surface_passed(CARDS, event.delay_msec + event.duration_msec):
			if event.kind == "showdown_flip" and not s.surface_passed(CARDS, event.delay_msec):
				back(s, rect)
			return
	if best:
		s.draw_rect(rect.grow(2.0), GOLD, false, 1.5)
	card(s, data, rect.position, rect.size.x / CARD.x)
	if data.has("nick"):
		_nick(s, data, rect)


# The player's own mark, read from across the table.
func _nick(s, data: Dictionary, rect: Rect2) -> void:
	s.live(func() -> void: Marks.draw_nick(s, rect, int(s.surface_simulation_time_msec())))
	var tag := Rect2(rect.get_center() - Vector2(9, 9), Vector2(18, 18))
	s.draw_circle(tag.get_center(), 9, INK)
	s.draw_circle(tag.get_center(), 9, Marks.NICK, false, 1.2, true)
	s.surface_label_centered(Shoe.rank_label(int(data.nick)), tag, 12, Marks.NICK)


func flights(s) -> void:
	for event in card_events:
		var t := (card_time - float(event.delay_msec)) / float(event.duration_msec)
		if t < 0 or t >= 1:
			# Leave the second folded card on its spot until it slides away.
			if t < 0 and event.kind == "fold":
				back(s, Rect2(_point(event.from), _point(event.from_size)))
			continue
		var u := smoothstep(0.0, 1.0, t)
		var pos := _point(event.from).lerp(_point(event.to), u)
		var scale := lerpf(float(event.from_size[0]), float(event.to_size[0]), u) / CARD.x
		var flipping: bool = event.kind == "showdown_flip"
		var arc := sin(PI * t)
		var turn := 1.0
		if event.reveal_on_land:
			turn = u if flipping else smoothstep(0.53, 0.98, t)
		elif event.kind == "collect" and not event.card.get("hidden", false):
			turn = 1.0 - smoothstep(0.0, 0.65, t)
		var angle := arc * (0.10 if event.card_index % 2 else -0.10)
		card(s, event.card, pos, scale, arc * (4 if flipping else 13), turn, angle)
		if event.card.has("nick"):
			Marks.draw_nick(s, Rect2(pos - Vector2(0, arc * 13), CARD * scale), int(card_time))
	for event in chip_events:
		_slide(s, event, chip_time)
	for event in award_events:
		_slide(s, event, award_time)


func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _slide(s, event: Dictionary, elapsed: float) -> void:
	var t := (elapsed - float(event.delay_msec)) / float(event.duration_msec)
	if t < 0 or t >= 1:
		return
	var center := _point(event.from).lerp(_point(event.to), smoothstep(0.0, 1.0, t))
	center.y -= sin(PI * t) * 5.0
	pile(s, event.amount, center, 2)


func wagers(s, state: Dictionary) -> void:
	var sweeping := 0
	for event in chip_events:
		if event.kind == "sweep" and not s.surface_passed(CHIPS, event.delay_msec + event.duration_msec):
			sweeping += int(event.amount)
	for entry in state.chip_layout:
		var amount := int(entry.amount)
		if entry.owner_id == "pot":
			amount -= sweeping
		else:
			for event in chip_events:
				if event.kind == "place" and event.actor == entry.owner_id and not s.surface_passed(CHIPS, event.delay_msec + event.duration_msec):
					amount -= int(event.amount)
		pile(s, amount, entry.center, entry.max_stacks)
		if amount > 0 and entry.owner_id != "pot":
			s.surface_label_centered("$%d" % amount, Rect2(Vector2(entry.center) + Vector2(-25, 7), Vector2(50, 15)), 11, IVORY)
	var unclaimed := 0
	for event in award_events:
		if not s.surface_passed(PAYOUT, event.delay_msec):
			unclaimed += int(event.amount)
	pile(s, unclaimed - sweeping, STATION.pot_center, 6)


static func pile(s, amount: int, center: Vector2, limit: int) -> void:
	if amount <= 0:
		return
	var columns := mini(limit, ceili(mini(amount, 42) / 8.0))
	for i in columns:
		var pos := center + Vector2((i - (columns - 1) * 0.5) * 17, 0)
		var color: Color = STACK_COLORS[(i + (1 if amount >= 5 else 0)) % STACK_COLORS.size()]
		s.draw_circle(pos + Vector2(1, 2), 8, SHADOW)
		for j in mini(8, amount - i * 8):
			pos.y = center.y - 2.5 * j
			s.draw_circle(pos, 7.5, color.darkened(0.60 if j % 2 else 0.25))
			s.draw_line(pos + Vector2(0, 5), pos + Vector2(0, 7), IVORY, 2)
		s.draw_circle(pos, 7, color)
		s.draw_circle(pos, 4, IVORY, false, 1.0)
		for j in 6:
			var v := Vector2.from_angle(j * TAU / 6)
			s.draw_line(pos + v * 5, pos + v * 7, IVORY, 2)
