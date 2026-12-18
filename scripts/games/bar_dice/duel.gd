extends RefCounted

# A cup uses a private stream for each seat and throw. Changing a hold, inspecting
# the table or saving mid-hand must never move the other player's dice.
const DICE := 5
const ROLLS := 3
const ALL := [0, 1, 2, 3, 4]
const REGULARS := [
	{
		"id": "tess", "name": "Tess", "seat": 0, "silhouette": "glasses",
		"mood": "careful", "tell": "Steady hands.", "snitch_risk": 12,
		"watching": false,
		"lines": ["Care for a roll?", "Easy does it.", "Those'll do.", "One more try?", "You got me.", "My round!"],
	},
	{
		"id": "milo", "name": "Milo", "seat": 1, "silhouette": "cap",
		"mood": "reckless", "tell": "Loves a long shot.", "snitch_risk": 18,
		"watching": true,
		"lines": ["Feeling lucky?", "Come on, sixes!", "Hear that rattle?", "Run it back!", "Ouch. Your round.", "Knew it!"],
	},
	{
		"id": "knucklebones_nell", "name": "Nell", "seat": 2, "silhouette": "rings",
		"mood": "sharp", "tell": "Counts every pip.", "snitch_risk": 28,
		"watching": true,
		"lines": ["Ready to play?", "Count them twice.", "Show me your hand.", "Still here, kid.", "Well played!", "So close, kid."],
	},
]


static func total(dice: Array) -> int:
	var points := 0
	for face in dice:
		points += int(face)
	return points


static func roll(key: String, round_number: int, number: int, seat: String, prior: Array, moving: Array) -> Array:
	var stream := RngStream.new()
	# Keep the throw number inside the key so adjacent throws are mixed
	# through multiple steps of the seed derivation before the first draw.
	var cup_key := "high_five/%s/%d/cup" % [seat, number]
	stream.configure(RngStream.derive_seed(JsonCoerce._stable_hash(key), round_number + 1, cup_key))
	var dice := prior.duplicate()
	# Draw a value even for a held die so the other slots keep their own rolls.
	for i in DICE:
		var value := stream.randi_range(1, 6)
		if i >= dice.size():
			dice.append(value)
		elif i in moving:
			dice[i] = value
	return dice


static func below(dice: Array, threshold: int, candidates: Array = ALL) -> Array:
	var moving := []
	for i in candidates:
		if int(dice[i]) < threshold:
			moving.append(i)
	return moving


# The two seats follow the same suggested holds. Equal hands push and
# neither seat gets a tiebreaker, even when the player stands early.
static func suggested(dice: Array, number: int, candidates: Array = ALL) -> Array:
	if number >= ROLLS:
		return []
	return below(dice, 5 if number == 1 else 4, candidates)


static func seat(table: Dictionary) -> int:
	return (int(table.opener) + int(table.streak)) % REGULARS.size()


static func advance(table: Dictionary, cup: Dictionary, moving: Array) -> void:
	var number := int(cup.get("shake_number", 0)) + 1
	var rival: Array = cup.get("rival", [])
	var other := ALL if number == 1 else suggested(rival, number - 1)
	cup.dice = roll(table.table_key, table.rounds_played, number, "player", cup.get("dice", []), moving)
	cup.rival = roll(table.table_key, table.rounds_played, number, REGULARS[seat(table)].id, rival, other)
	cup.shake_number = number
	cup.last_rerolled = moving.duplicate()
	cup.rival_moving = other.duplicate()
	cup.reroll = suggested(cup.dice, number, moving)


# Each prize includes the stake. Winnings are credited at showdown, so
# leaving or cashing out never needs a second money transaction.
static func prize(table: Dictionary) -> int:
	if table.streak == 0:
		return 0
	return int(table.entry_stake) << int(table.streak)


static func reset_run(table: Dictionary) -> void:
	table.opener = (int(table.opener) + 1) % REGULARS.size()
	table.streak = 0
	table.entry_stake = 0


static func settle(table: Dictionary, stake: int, player: Array, rival: Array) -> Dictionary:
	var points := total(player)
	var target := total(rival)
	var stage := int(table.streak)
	var opponent := seat(table)
	var entry := stake if stage == 0 else int(table.entry_stake)
	var outcome := "win" if points > target else "push" if points == target else "lose"
	var payout := stake * 2 if points > target else stake if points == target else 0
	var hand := {
		"outcome": outcome, "stage": stage, "seat": opponent, "entry_stake": entry,
		"stake": stake, "gross_payout": payout, "pot": stake * 2,
		"player_dice": player, "house_dice": rival, "player_total": points, "house_total": target,
		"opponent_name": REGULARS[opponent].name,
	}
	if outcome == "win":
		table.entry_stake = entry
		table.streak = stage + 1
	elif outcome == "lose":
		reset_run(table)
	return hand
