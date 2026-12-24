extends RefCounted

# Two Baccarat cheats that feed each other. Nick the eights and nines so their
# backs can be read in the shoe, then follow the last hands through the shuffle
# and cut them to the front.
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Marks := preload("res://scripts/games/cheats/card_marks.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")
const Pocket := preload("res://scripts/games/cheats/pocket_dice.gd")
const MARK := "edge_sort"
const SLUG := "read_baccarat_shoe"
const WORTH := [9, 8]
const EYES := Vector2(425, 58)
const LENS := Vector2(738, 62)
const FLOOR := 213.0
const FELT := Rect2(206, 146, 440, 56)
const SEAT_SIZE := Vector2(46, 66)
const SESSION_KEYS := ["nick", "trick_verdict", "mark_fx", "bac_sweep"]


static func seat(side: String, slot: int) -> Vector2:
	return Vector2(206 if side == "player" else 488, 142) + Vector2(55 * slot, 0)


static func eyes(table: Dictionary, session: Dictionary, run: RunState, environment: Dictionary) -> Array:
	var alert := int(table.get("eyes_alert", 0))
	if run != null:
		alert += int(run.suspicion_level() / 25.0)
	var key := "%s:%d" % [table.get("table_name", "baccarat"), int(table.get("hands_played", 0))]
	var watchers := [Sight.dealer(str(table.get("dealer_name", "The croupier")), EYES, Vector2(196, 654), FLOOR, key, alert)]
	if Sight.filmed(run, environment):
		watchers.append(Sight.camera(LENS, Vector2(214, 640), FLOOR + 6, key, alert))
	return Sight.resume(watchers, session.get("bac_sweep", {}))


# Every eight and nine still lying face up, best first.
static func targets(table: Dictionary) -> Array:
	var found := []
	var hand: Dictionary = table.get("last_hand", {})
	var marks: Array = table.get("marks", [])
	for side in ["player", "banker"]:
		var cards: Array = hand.get(side + "_cards", [])
		for slot in cards.size():
			var card: Dictionary = cards[slot]
			if int(card.get("rank", 0)) in WORTH and not Marks.has(marks, card):
				found.append({"index": slot + (10 if side == "banker" else 0), "side": side, "slot": slot, "card": card, "rect": Rect2(seat(side, slot), SEAT_SIZE)})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.card.rank) > int(b.card.rank))
	return found


# A nervous croupier moves the packs more often. A good pad needs fewer looks.
static func moves(game: GameModule, run: RunState) -> int:
	var heat := run.suspicion_level() if run != null else 0
	return clampi(3 + int(heat / 40.0) + game._item_effect_total("baccarat_edge_sort_cue_count", run), 2, 5)


static func normalized_nick(value: Variant) -> Dictionary:
	if value is not Dictionary or not value.has("at") or value.get("card") is not Dictionary:
		return {}
	var nick := {"side": "banker" if value.get("side") == "banker" else "player", "slot": clampi(int(value.get("slot", 0)), 0, 2), "card": value.card, "at": int(value.at)}
	if value.has("lifted"):
		nick.lifted = maxi(int(value.lifted), nick.at)
	return nick


# The last whole hands that fit in one pack, in the order they were dealt.
static func slug(log: Array, room: int) -> Dictionary:
	var cards := []
	var calls := []
	for i in range(log.size() - 1, -1, -1):
		if cards.size() + log[i].cards.size() > room:
			break
		cards = log[i].cards + cards
		calls.push_front(str(log[i].winner))
	return {"cards": cards, "calls": calls}
