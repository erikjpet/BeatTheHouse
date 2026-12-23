extends RefCounted

# Point values and drawing rules.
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
