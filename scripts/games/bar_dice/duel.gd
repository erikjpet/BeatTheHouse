extends RefCounted

# A cup uses a private stream for each seat and throw. Changing a hold, inspecting
# the table or saving mid-hand must never move the other player's dice.
const DICE := 5
const ROLLS := 3
const ALL := [0, 1, 2, 3, 4]
const REGULARS := [
	{
		"id": "tess", "name": "Tess", "seat": 0, "silhouette": "glasses",
		"mood": "careful", "tell": "Keeps fours and up.", "snitch_risk": 12,
		"watching": false, "thresholds": [4, 4],
		"lines": ["I like a sure four.", "Easy does it.", "Those'll do.", "One more try?", "You got me.", "Back to me."],
	},
	{
		"id": "milo", "name": "Milo", "seat": 1, "silhouette": "cap",
		"mood": "reckless", "tell": "Only keeps fives and sixes.", "snitch_risk": 18,
		"watching": true, "thresholds": [5, 5],
		"lines": ["Fours go back in.", "Come on, sixes!", "Hear that rattle?", "Run it back!", "Ouch. Your round.", "Knew it!"],
	},
	{
		"id": "knucklebones_nell", "name": "Nell", "seat": 2, "silhouette": "rings",
		"mood": "sharp", "tell": "Keeps fours on the last roll.", "snitch_risk": 28,
		"watching": true, "thresholds": [5, 4],
		"lines": ["Last seat. Ready?", "Count them twice.", "Show me your hand.", "Still here, kid.", "You swept the bar!", "So close, kid."],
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


static func rival_moves(dice: Array, stage: int, number: int) -> Array:
	if number >= ROLLS:
		return []
	return below(dice, REGULARS[stage].thresholds[number - 1])


static func advance(table: Dictionary, cup: Dictionary, moving: Array) -> void:
	var number := int(cup.get("shake_number", 0)) + 1
	var stage := int(table.streak)
	var rival: Array = cup.get("rival", [])
	var other := ALL if number == 1 else rival_moves(rival, stage, number - 1)
	cup.dice = roll(table.table_key, table.rounds_played, number, "player", cup.get("dice", []), moving)
	cup.rival = roll(table.table_key, table.rounds_played, number, REGULARS[stage].id, rival, other)
	cup.shake_number = number
	cup.last_rerolled = moving.duplicate()
	cup.rival_moving = other.duplicate()
	# Keep the player's explicit holds, including low dice. Suggest only on new faces.
	cup.reroll = below(cup.dice, 5 if number == 1 else 4, moving) if number < ROLLS else []


static func win_profit(table: Dictionary, stake: int) -> int:
	var cut := roundi(float(stake * 2) * int(table.rake_percent) / 100.0)
	return maxi(1, stake - cut) + int(table.get("carryover_pot", 0))


static func sweep_value(table: Dictionary, stake: int) -> int:
	if int(table.streak) == 0:
		return stake
	return mini(stake, int(table.sweep_minimum))


static func settle(table: Dictionary, stake: int, player: Array, rival: Array) -> Dictionary:
	var points := total(player)
	var target := total(rival)
	var stage := int(table.streak)
	var outcome := "lose"
	var minimum := 0
	var next := 0
	var payout := 0
	var bonus := 0
	var carry := int(table.get("carryover_pot", 0))
	var pot := stake * 2 + carry
	if points > target:
		outcome = "win"
		next = (stage + 1) % REGULARS.size()
		minimum = sweep_value(table, stake)
		if next == 0:
			bonus = minimum
			minimum = 0
		payout = stake + win_profit(table, stake) + bonus
	elif points == target:
		outcome = "push"
		next = stage
		minimum = int(table.sweep_minimum)
		payout = stake
	return {
		"outcome": outcome, "stage": stage, "streak": next,
		"sweep_minimum": minimum, "sweep_bonus": bonus, "gross_payout": payout,
		"pot": pot, "rake": pot + bonus - payout if outcome == "win" else 0,
		"carryover_pot": carry if outcome == "push" else 0,
		"player_dice": player, "house_dice": rival, "player_total": points, "house_total": target,
		"opponent_name": REGULARS[stage].name,
	}
