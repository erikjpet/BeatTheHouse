extends RefCounted

# Draw decisions and point values belong to both the live deal and the read.
static func points(rank: int) -> int:
	return 1 if rank == 14 else rank if rank >= 2 and rank <= 9 else 0


static func player_draws(total: int) -> bool:
	return total <= 5


static func banker_draws(total: int, third: int) -> bool:
	if third < 0:
		return total <= 5
	match total:
		0, 1, 2: return true
		3: return third != 8
		4: return third >= 2 and third <= 7
		5: return third >= 4 and third <= 7
		6: return third == 6 or third == 7
	return false


# Only counts are used. Two shoes with the same ranks in different orders
# must produce the same read, without drawing cards or advancing the RNG.
static func chances(shoe: Array) -> Dictionary:
	var counts := PackedInt32Array()
	counts.resize(10)
	for card in shoe:
		counts[points(int(card.rank))] += 1
	var n := shoe.size()
	if n < 6:
		return {}
	# Count ordered six-card deals. When a hand ends early, include all
	# possible unused fifth/sixth cards so every outcome has the same weight.
	var outcomes := PackedInt64Array([0, 0, 0]) # Banker, tie, Player
	for a in 10:
		for b in range(a, 10):
			var ways := _pair_ways(counts, a, b)
			if ways == 0:
				continue
			counts[a] -= 1
			counts[b] -= 1
			for c in 10:
				for d in range(c, 10):
					var deals := ways * _pair_ways(counts, c, d)
					if deals == 0:
						continue
					counts[c] -= 1
					counts[d] -= 1
					_finish(outcomes, counts, (a + b) % 10, (c + d) % 10, deals, n - 4)
					counts[c] += 1
					counts[d] += 1
			counts[a] += 1
			counts[b] += 1
	var total := float(outcomes[0] + outcomes[1] + outcomes[2])
	return {"player": outcomes[2] / total, "banker": outcomes[0] / total, "tie": outcomes[1] / total}


# Each hand's first two cards can be grouped without regard to order.
static func _pair_ways(counts: PackedInt32Array, a: int, b: int) -> int:
	return counts[a] * (counts[a] - 1) if a == b else 2 * counts[a] * counts[b]


static func _finish(outcomes: PackedInt64Array, counts: PackedInt32Array, p: int, b: int, ways: int, left: int) -> void:
	if p >= 8 or b >= 8:
		outcomes[1 + signi(p - b)] += ways * left * (left - 1)
	elif not player_draws(p):
		if banker_draws(b, -1):
			_draw_banker(outcomes, counts, p, b, ways * (left - 1))
		else:
			outcomes[1 + signi(p - b)] += ways * left * (left - 1)
	else:
		for third in 10:
			var draws := ways * counts[third]
			if draws == 0:
				continue
			var player := (p + third) % 10
			if banker_draws(b, third):
				counts[third] -= 1
				_draw_banker(outcomes, counts, player, b, draws)
				counts[third] += 1
			else:
				outcomes[1 + signi(player - b)] += draws * (left - 1)


static func _draw_banker(outcomes: PackedInt64Array, counts: PackedInt32Array, p: int, b: int, ways: int) -> void:
	for value in 10:
		outcomes[1 + signi(p - (b + value) % 10)] += ways * counts[value]


# The stake changes the return because the table rounds the fee up.
# A tie returns both main stakes, so contributes zero to each net.
static func compare(odds: Dictionary, stake: int, fee: int, rules: Dictionary) -> Dictionary:
	if odds.is_empty() or stake <= 0:
		return {}
	var player := float(odds.player) * stake * int(rules.get("player_payout", 1)) - float(odds.banker) * stake
	var banker := float(odds.banker) * maxi(0, stake * int(rules.get("banker_payout", 1)) - fee) - float(odds.player) * stake
	var pick := "player" if player > banker else "banker"
	if roundi(player * 100) == roundi(banker * 100):
		pick = ""
	return {"stake": stake, "fee": fee, "pick": pick, "player": player, "banker": banker,
		"player_win": odds.player, "banker_win": odds.banker}
