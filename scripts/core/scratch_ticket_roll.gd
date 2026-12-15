extends RefCounted

# Builds the printed ticket from a caller-owned RNG stream and issuance key.
const Mask := preload("res://scripts/games/scratch_ticket_mask.gd")

const CROSSWORD_LAYOUT_SLOTS := [
	{"dir": "across", "x": 2, "y": 3, "length": 5},
	{"dir": "down", "x": 2, "y": 2, "length": 5},
	{"dir": "down", "x": 4, "y": 3, "length": 4},
	{"dir": "down", "x": 6, "y": 3, "length": 4},
	{"dir": "across", "x": 1, "y": 4, "length": 4},
	{"dir": "across", "x": 4, "y": 5, "length": 4},
	{"dir": "across", "x": 6, "y": 6, "length": 4},
]
const CROSSWORD_PUZZLE_FAMILIES := [
	{"base": ["CHIPS", "SCORE", "INTO", "SLOT", "COIN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["HOUSE", "CHIPS", "USED", "EVEN", "WINS", "EVER"], "finals": ["NEWS", "NAME", "NEXT", "NEED", "NOTE"]},
	{"base": ["LUCKY", "BLACK", "CASH", "YEAR", "DATA", "STAR"], "finals": ["REEL", "ROLL", "RACE", "READ", "ROAD"]},
	{"base": ["CARDS", "SCORE", "REEL", "SPIN", "MORE", "EDIT"], "finals": ["NEWS", "NAME", "NEXT", "NEED", "NOTE"]},
	{"base": ["POKER", "SPINS", "KNOW", "REEL", "SIGN", "OVER"], "finals": ["LOSS", "LUCK", "LIKE", "LIST", "LAST"]},
	{"base": ["MONEY", "EMAIL", "NEWS", "YEAR", "GAME", "WHAT"], "finals": ["REEL", "ROLL", "RACE", "READ", "ROAD"]},
	{"base": ["STAKE", "USING", "ANTE", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["COINS", "SCORE", "INTO", "SLOT", "COIN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["ROYAL", "PRICE", "YEAR", "LOSS", "DICE", "ALSO"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["VAULT", "EVERY", "USED", "THIS", "BETS", "EDIT"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["GAMES", "AGAIN", "MAKE", "SLOT", "DATA", "KNOW"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["TABLE", "STAKE", "BETS", "EACH", "GAME", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["HANDS", "CHIPS", "NEWS", "SLOT", "DICE", "WOOD"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["REELS", "PRICE", "ELSE", "SLOT", "WILL", "SHOW"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["SPINS", "USING", "INTO", "SLOT", "SIGN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["RAISE", "PRICE", "INTO", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["TOKEN", "STAKE", "KNOW", "NEED", "MAIN", "OVER"], "finals": ["DICE", "DEAL", "DATE", "DATA", "DOES"]},
	{"base": ["ABOUT", "CARDS", "ODDS", "THAT", "GRID", "DEAL"], "finals": ["TELL", "TILE", "THIS", "TIME", "THEY"]},
	{"base": ["THERE", "STAKE", "EACH", "EAST", "DATA", "CASH"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["CLICK", "SCORE", "INTO", "KNOW", "COIN", "TOOK"], "finals": ["WINS", "WILD", "WITH", "WILL", "WHAT"]},
	{"base": ["PRICE", "SPINS", "INTO", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["EMAIL", "DEALS", "ANTE", "LOSS", "MAIN", "TEST"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["WORLD", "AWARD", "REEL", "DICE", "GAME", "EACH"], "finals": ["EVEN", "EAST", "EASY", "EVER", "ELSE"]},
	{"base": ["AFTER", "CARDS", "TELL", "RACE", "FREE", "LUCK"], "finals": ["EACH", "EVEN", "EAST", "EASY", "EVER"]},
	{"base": ["BOOKS", "ABOUT", "ODDS", "SLOT", "GOLD", "DOOR"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["LINKS", "BLACK", "NEWS", "SLOT", "GAME", "WOOD"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["ORDER", "HOUSE", "DEAL", "REEL", "JUNE", "ACES"], "finals": ["LOSS", "LUCK", "LIKE", "LIST", "LAST"]},
	{"base": ["ITEMS", "FIRST", "EACH", "SLOT", "AREA", "COOL"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
]
const CROSSWORD_PUZZLE_CYCLE := 140
const CROSSWORD_LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


static func roll(ticket_type: Dictionary, rng: RngStream, luck_modifier: int, purchase_key: String, initialize_mask: bool = true) -> Dictionary:
	var prize := _weighted_prize(ticket_type, rng, luck_modifier)
	var mechanic := JsonCoerce._copy_dict(ticket_type.get("mechanic", {}))
	var content := _build_mechanic_content(str(mechanic.get("type", "")), mechanic, prize, rng, purchase_key)
	var ticket_id := "%s:%s:%s" % [str(ticket_type.get("id", "ticket")), purchase_key, str(rng.randi_range(100000, 999999))]
	var ticket := {
		"id": ticket_id,
		"type_id": str(ticket_type.get("id", "")),
		"display_name": str(ticket_type.get("display_name", "Scratch Ticket")),
		"price": maxi(1, int(ticket_type.get("price", 1))),
		"top_prize": _definition_top_prize(ticket_type),
		"size_id": str(ticket_type.get("size_id", "medium_square")),
		"face": JsonCoerce._copy_dict(ticket_type.get("face", {})),
		"mechanic": mechanic,
		"scratch": JsonCoerce._copy_dict(ticket_type.get("scratch", {})),
		"outcome_id": str(prize.get("id", "blank")),
		"payout": maxi(0, int(prize.get("payout", 0))),
		"outcome": prize.duplicate(true),
		"mechanic_result": content,
		"spots": JsonCoerce._dictionary_array(content.get("spots", [])),
		"outcome_fixed_at_purchase": true,
		"luck_modifier": luck_modifier,
		"settled": false,
	}
	var evaluated := _evaluate_mechanic(ticket)
	if evaluated != int(prize.get("payout", 0)):
		push_error("Scratch mechanic %s printed $%d but outcome row requires $%d." % [str(ticket.get("type_id", "")), evaluated, int(prize.get("payout", 0))])
		ticket["payout"] = maxi(0, int(prize.get("payout", 0)))
	else:
		ticket["payout"] = evaluated
	if initialize_mask:
		Mask.initialize(ticket, ticket_type)
	return ticket


static func _definition_top_prize(ticket_type: Dictionary) -> int:
	var top := 0
	for prize_value in JsonCoerce._dictionary_array(ticket_type.get("prize_table", [])):
		top = maxi(top, int((prize_value as Dictionary).get("payout", 0)))
	return top


static func _build_mechanic_content(mechanic_type: String, mechanic: Dictionary, prize: Dictionary, rng: RngStream, generation_key: String = "") -> Dictionary:
	match mechanic_type:
		"match_two_of_three":
			return _build_two_fer_content(mechanic, prize, rng)
		"key_number_match":
			return _build_lucky_sevens_content(prize, rng)
		"tic_tac_toe":
			return _build_tic_tac_gold_content(prize, rng)
		"crossword":
			return _build_crossword_content(mechanic, prize, rng, generation_key)
		"bingo":
			return _build_bingo_content(prize, rng)
		"beat_dealer_poker":
			return _build_holdem_content(mechanic, prize, rng)
		"multi_game_vault":
			return _build_vault_content(prize, rng)
	return {"spots": []}


static func _build_two_fer_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream) -> Dictionary:
	var match_symbol := str(prize.get("match_symbol", ""))
	var symbol_pool: Array = ["CLOVER", "BELL", "STAR", "2FER"]
	var symbols: Array = ["CLOVER", "BELL", "STAR"]
	if not match_symbol.is_empty():
		symbol_pool.erase(match_symbol)
		var other := str(symbol_pool[rng.randi_range(0, symbol_pool.size() - 1)])
		symbols = [match_symbol, match_symbol, other]
	else:
		_shuffle_array(symbol_pool, rng)
		symbols = [symbol_pool[0], symbol_pool[1], symbol_pool[2]]
	_shuffle_array(symbols, rng)
	var spots: Array = []
	for index in range(symbols.size()):
		spots.append({"index": index, "section_id": "play", "symbol": str(symbols[index]), "role": "pair_spot"})
	return {"spots": spots, "symbols": symbols, "legend": JsonCoerce._copy_dict(mechanic.get("legend", {}))}


static func _build_lucky_sevens_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var winning_seven := bool(prize.get("winning_seven", false))
	var bonus := bool(prize.get("bonus", false))
	var bonus_prize := 50 if bonus else 0
	var number_pool: Array = []
	for number in range(1, 41):
		if number != 7:
			number_pool.append(number)
	_shuffle_array(number_pool, rng)
	var winning_numbers: Array = [7, number_pool.pop_back()] if winning_seven else [number_pool.pop_back(), number_pool.pop_back()]
	var your_numbers: Array = []
	while your_numbers.size() < 6:
		var candidate := int(number_pool.pop_back())
		if not winning_numbers.has(candidate):
			your_numbers.append(candidate)
	var your_seven_count := clampi(int(prize.get("your_seven_count", 0)), 0, 6)
	var match_count := clampi(int(prize.get("match_count", 0)), 0, 6 - your_seven_count)
	for index in range(your_seven_count):
		your_numbers[index] = 7
	for index in range(match_count):
		your_numbers[your_seven_count + index] = int(winning_numbers[index % winning_numbers.size()])
	_shuffle_array(your_numbers, rng)
	var winner_count := 6 if winning_seven else your_seven_count + match_count
	var prizes := _split_amount(maxi(0, int(prize.get("payout", 0)) - bonus_prize), winner_count)
	var your_spots: Array = []
	var spots: Array = []
	for index in range(winning_numbers.size()):
		spots.append({"index": spots.size(), "section_id": "winning_numbers", "number": int(winning_numbers[index]), "role": "winning_number"})
	var prize_cursor := 0
	for index in range(your_numbers.size()):
		var number := int(your_numbers[index])
		var winner := winning_seven or number == 7 or winning_numbers.has(number)
		var amount := int(prizes[prize_cursor]) if winner and prize_cursor < prizes.size() else 0
		if winner:
			prize_cursor += 1
		var spot := {"index": spots.size(), "section_id": "your_numbers", "number": number, "prize": amount, "winner": winner, "auto_seven": number == 7, "role": "your_number"}
		your_spots.append(spot)
		spots.append(spot)
	var bonus_spot := {"index": spots.size(), "section_id": "bonus", "number": 7 if bonus else int(number_pool.pop_back()), "prize": bonus_prize, "winner": bonus, "role": "bonus_number"}
	spots.append(bonus_spot)
	return {"spots": spots, "winning_numbers": winning_numbers, "your_numbers": your_spots, "winning_seven": winning_seven, "bonus": bonus, "bonus_prize": bonus_prize, "bonus_number": int(bonus_spot.get("number", 0))}


static func _build_tic_tac_gold_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var requested_lines := clampi(int(prize.get("line_count", 0)), 0, 8)
	var marks := _tic_marks_for_line_count_with_rng(requested_lines, rng)
	var completed := _tic_completed_lines(marks)
	var bonus := bool(prize.get("bonus", false))
	var payout := maxi(0, int(prize.get("payout", 0)))
	var bonus_prize := payout if bonus else 0
	var line_amounts := _split_amount(payout - bonus_prize, completed.size())
	var line_prizes: Array = []
	line_prizes.resize(8)
	line_prizes.fill(0)
	for index in range(completed.size()):
		line_prizes[int(completed[index])] = int(line_amounts[index])
	var spots: Array = []
	for index in range(9):
		spots.append({"index": index, "section_id": "board", "mark": "WIN" if bool(marks[index]) else "MISS", "role": "board_mark", "variant": rng.randi_range(0, 7)})
	spots.append({"index": 9, "section_id": "bonus", "mark": "GOLD" if bonus else "DUST", "prize": bonus_prize, "role": "bonus", "variant": rng.randi_range(0, 7)})
	return {"spots": spots, "marks": marks, "completed_lines": completed, "line_prizes": line_prizes, "bonus": bonus, "bonus_prize": bonus_prize, "print_variant": rng.randi_range(1000, 9999)}


static func _build_crossword_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream, generation_key: String = "") -> Dictionary:
	var puzzle_index := _crossword_puzzle_index(generation_key, rng)
	var words := _crossword_layout_words(puzzle_index)
	var layout := _crossword_layout_entries(words)
	var requested_count := clampi(int(prize.get("word_count", 0)), 0, words.size())
	var valid_completed_sets := _crossword_valid_completed_sets(words, requested_count)
	if valid_completed_sets.is_empty():
		push_error("Crossword puzzle %d cannot represent exactly %d completed words." % [puzzle_index, requested_count])
		return {"spots": []}
	var selected_words: Array = valid_completed_sets[rng.randi_range(0, valid_completed_sets.size() - 1)]
	var bank := _crossword_letter_bank(words, selected_words, rng)
	var completed_words: Array = []
	for word_value in words:
		if _crossword_word_complete(str(word_value), bank):
			completed_words.append(str(word_value))
	var completed_count := completed_words.size()
	if completed_count != requested_count:
		push_error("Crossword puzzle %d printed %d completed words but prize requires %d." % [puzzle_index, completed_count, requested_count])
	var spots: Array = []
	for index in range(bank.size()):
		spots.append({"index": spots.size(), "section_id": "letter_bank", "letter": str(bank[index]), "bank_index": index, "role": "bank_letter"})
	var cell_map: Dictionary = {}
	for entry in layout:
		var word := str(entry.get("word", ""))
		var across := str(entry.get("dir", "")) == "across"
		for letter_index in range(word.length()):
			var column := int(entry.get("x", 0)) + (letter_index if across else 0)
			var row := int(entry.get("y", 0)) + (0 if across else letter_index)
			var key := "%d,%d" % [column, row]
			var letter := word.substr(letter_index, 1)
			var cell: Dictionary = cell_map.get(key, {"column": column, "row": row, "letter": letter, "words": [], "complete": false, "matched": bank.has(letter)})
			var cell_words: Array = cell.get("words", []) if typeof(cell.get("words", [])) == TYPE_ARRAY else []
			if not cell_words.has(word):
				cell_words.append(word)
			cell["words"] = cell_words
			cell["complete"] = bool(cell.get("complete", false)) or completed_words.has(word)
			cell["matched"] = bool(cell.get("matched", false)) or bank.has(letter)
			cell_map[key] = cell
	var keys := cell_map.keys()
	keys.sort()
	for key in keys:
		var cell: Dictionary = cell_map[key]
		cell["index"] = spots.size()
		cell["section_id"] = "crossword"
		cell["role"] = "crossword_cell"
		spots.append(cell)
	return {
		"spots": spots,
		"letter_bank": bank,
		"words": words,
		"completed_words": completed_words,
		"word_count": completed_count,
		"legend": JsonCoerce._copy_dict(mechanic.get("legend", {})),
		"crossword_layout": layout,
		"puzzle_id": "crossword-%05d" % puzzle_index,
		"puzzle_generation": "procedural_interlocking_v2",
	}


static func _crossword_puzzle_index(generation_key: String, rng: RngStream) -> int:
	if generation_key.is_empty():
		return rng.randi_range(0, CROSSWORD_PUZZLE_CYCLE - 1) if rng != null else 0
	var separator := generation_key.rfind(":")
	if separator >= 0:
		var suffix := generation_key.substr(separator + 1)
		if suffix.is_valid_int():
			var purchase_namespace := generation_key.left(separator)
			var namespace_offset := posmod(RunState.text_to_seed(purchase_namespace), CROSSWORD_PUZZLE_CYCLE)
			return posmod(namespace_offset + int(suffix), CROSSWORD_PUZZLE_CYCLE)
	return posmod(RunState.text_to_seed(generation_key), CROSSWORD_PUZZLE_CYCLE)


static func _crossword_layout_words(puzzle_index: int) -> Array:
	var cursor := posmod(puzzle_index, CROSSWORD_PUZZLE_CYCLE)
	var family_index := floori(float(cursor) / 5.0)
	var final_index := cursor % 5
	var family: Dictionary = CROSSWORD_PUZZLE_FAMILIES[family_index]
	var words: Array = (family.get("base", []) as Array).duplicate(false)
	words.append(str((family.get("finals", []) as Array)[final_index]))
	return words


static func _crossword_layout_entries(words: Array) -> Array:
	var result: Array = []
	for index in range(mini(words.size(), CROSSWORD_LAYOUT_SLOTS.size())):
		var entry: Dictionary = (CROSSWORD_LAYOUT_SLOTS[index] as Dictionary).duplicate(true)
		var word := str(words[index])
		if word.length() != int(entry.get("length", 0)):
			push_error("Crossword puzzle word %s does not fit layout slot %d." % [word, index])
		entry["word"] = word
		entry.erase("length")
		result.append(entry)
	return result


static func _crossword_valid_completed_sets(words: Array, completed_count: int) -> Array:
	var result: Array = []
	for selection_mask in range(1 << words.size()):
		var selected_words: Array = []
		for word_index in range(words.size()):
			if (selection_mask & (1 << word_index)) != 0:
				selected_words.append(str(words[word_index]))
		if selected_words.size() != completed_count:
			continue
		var required_letters := _crossword_letter_set(selected_words)
		if required_letters.size() > 18:
			continue
		var exact := true
		for word_value in words:
			var word := str(word_value)
			if selected_words.has(word):
				continue
			var has_blocker := false
			for letter_index in range(word.length()):
				if not required_letters.has(word.substr(letter_index, 1)):
					has_blocker = true
					break
			if not has_blocker:
				exact = false
				break
		if exact:
			result.append(selected_words)
	return result


static func _crossword_letter_bank(words: Array, completed_words: Array, rng: RngStream) -> Array:
	var required_letters := _crossword_letter_set(completed_words)
	var blocked_letters := {}
	for word_value in words:
		var word := str(word_value)
		if completed_words.has(word):
			continue
		var blocker_candidates: Array = []
		for letter_index in range(word.length()):
			var letter := word.substr(letter_index, 1)
			if not required_letters.has(letter) and not blocker_candidates.has(letter):
				blocker_candidates.append(letter)
		_shuffle_array(blocker_candidates, rng)
		if blocker_candidates.is_empty():
			push_error("Crossword word %s has no letter available to keep it incomplete." % word)
			continue
		blocked_letters[str(blocker_candidates[0])] = true
	var bank: Array = required_letters.keys()
	var fillers: Array = []
	for letter_index in range(CROSSWORD_LETTERS.length()):
		var letter := CROSSWORD_LETTERS.substr(letter_index, 1)
		if not required_letters.has(letter) and not blocked_letters.has(letter):
			fillers.append(letter)
	_shuffle_array(fillers, rng)
	for filler_value in fillers:
		if bank.size() >= 18:
			break
		bank.append(str(filler_value))
	if bank.size() != 18:
		push_error("Crossword letter bank contains %d letters instead of 18." % bank.size())
	_shuffle_array(bank, rng)
	return bank


static func _crossword_letter_set(words: Array) -> Dictionary:
	var letters := {}
	for word_value in words:
		var word := str(word_value)
		for letter_index in range(word.length()):
			letters[word.substr(letter_index, 1)] = true
	return letters


static func _crossword_word_complete(word: String, bank: Array) -> bool:
	for letter_index in range(word.length()):
		if not bank.has(word.substr(letter_index, 1)):
			return false
	return true


static func _build_bingo_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var caller_numbers := _bingo_called_numbers(rng)
	var total_lines := maxi(0, int(prize.get("line_count", 0)))
	var blackout_cards := clampi(int(prize.get("blackout_cards", 0)), 0, 4)
	var cards: Array = []
	var spots: Array = []
	for number in caller_numbers:
		spots.append({"index": spots.size(), "section_id": "callers", "number": int(number), "role": "caller"})
	var paying_card_count := blackout_cards if blackout_cards > 0 else mini(4, int(ceil(float(total_lines) / 2.0)))
	var card_payouts := _split_amount(maxi(0, int(prize.get("payout", 0))), maxi(1, paying_card_count))
	var payout_cursor := 0
	var remaining_lines := 0 if blackout_cards > 0 else total_lines
	for card_index in range(4):
		var blackout := card_index < blackout_cards
		var daubed: Array = []
		daubed.resize(25)
		daubed.fill(false)
		if blackout:
			daubed.fill(true)
		else:
			daubed[12] = true
			var requested_card_lines := mini(remaining_lines, 2)
			remaining_lines -= requested_card_lines
			for line_index in range(requested_card_lines):
				for column in range(5):
					daubed[line_index * 5 + column] = true
		var numbers := _bingo_card_numbers(card_index, daubed, caller_numbers)
		for cell_index in range(25):
			daubed[cell_index] = cell_index == 12 or caller_numbers.has(int(numbers[cell_index]))
		var card_lines := _bingo_completed_line_count(daubed)
		var pays := blackout or card_lines > 0
		var card_payout := int(card_payouts[payout_cursor]) if pays and payout_cursor < card_payouts.size() else 0
		if pays:
			payout_cursor += 1
		var card := {"index": card_index, "numbers": numbers, "daubed": daubed, "completed_lines": card_lines, "blackout": blackout, "payout": card_payout}
		cards.append(card)
		for cell_index in range(25):
			spots.append({"index": spots.size(), "section_id": "card_%d" % (card_index + 1), "number": int(numbers[cell_index]), "daubed": bool(daubed[cell_index]), "role": "bingo_cell"})
	return {"spots": spots, "caller_numbers": caller_numbers, "cards": cards, "line_count": total_lines, "blackout_cards": blackout_cards}


static func _bingo_called_numbers(rng: RngStream = null) -> Array:
	if rng == null:
		return [1, 4, 7, 10, 13, 16, 19, 22, 25, 28, 31, 35, 39, 43, 46, 49, 52, 55, 58, 61, 64, 67, 70, 73]
	var result: Array = []
	var counts := [5, 5, 4, 5, 5]
	for column in range(5):
		var pool: Array = []
		for number in range(column * 15 + 1, column * 15 + 16):
			pool.append(number)
		_shuffle_array(pool, rng)
		for index in range(int(counts[column])):
			result.append(pool[index])
	_shuffle_array(result, rng)
	return result


static func _bingo_card_numbers(card_index: int, daubed: Array, caller_numbers: Array) -> Array:
	var numbers: Array = []
	numbers.resize(25)
	var called_by_column: Array = [[], [], [], [], []]
	var uncalled_by_column: Array = [[], [], [], [], []]
	for column in range(5):
		for number in range(column * 15 + 1, column * 15 + 16):
			if caller_numbers.has(number):
				(called_by_column[column] as Array).append(number)
			else:
				(uncalled_by_column[column] as Array).append(number)
	var called_cursor := [0, 0, 0, 0, 0]
	var uncalled_cursor := [0, 0, 0, 0, 0]
	for cell_index in range(25):
		if cell_index == 12:
			numbers[cell_index] = 0
			continue
		var column := cell_index % 5
		var pool: Array = called_by_column[column] if bool(daubed[cell_index]) else uncalled_by_column[column]
		var cursor: Array = called_cursor if bool(daubed[cell_index]) else uncalled_cursor
		var pool_index := (int(cursor[column]) + card_index) % pool.size()
		numbers[cell_index] = int(pool[pool_index])
		cursor[column] = int(cursor[column]) + 1
	return numbers


static func _bingo_completed_line_count(daubed: Array) -> int:
	if daubed.size() < 25:
		return 0
	var lines := 0
	for row in range(5):
		var row_complete := true
		for column in range(5):
			row_complete = row_complete and bool(daubed[row * 5 + column])
		lines += 1 if row_complete else 0
	for column in range(5):
		var column_complete := true
		for row in range(5):
			column_complete = column_complete and bool(daubed[row * 5 + column])
		lines += 1 if column_complete else 0
	var diagonal_a := true
	var diagonal_b := true
	for index in range(5):
		diagonal_a = diagonal_a and bool(daubed[index * 5 + index])
		diagonal_b = diagonal_b and bool(daubed[index * 5 + (4 - index)])
	lines += 1 if diagonal_a else 0
	lines += 1 if diagonal_b else 0
	return lines


static func _build_holdem_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream) -> Dictionary:
	var your_rank := str(prize.get("your_rank", "HIGH CARD"))
	var dealer_rank := str(prize.get("dealer_rank", "PAIR"))
	var rank_order := JsonCoerce._string_array(mechanic.get("rank_order", []))
	var wild := bool(prize.get("wild", false))
	var base_your_rank := your_rank
	var final_rank_index := rank_order.find(your_rank)
	if wild and final_rank_index > 0:
		base_your_rank = str(rank_order[final_rank_index - 1])
	var your_hand := _poker_hand_for_rank(your_rank, bool(prize.get("pocket_aces", false)), rng)
	var dealer_hand := _poker_hand_for_rank(dealer_rank, false, rng)
	_shuffle_array(your_hand, rng)
	_shuffle_array(dealer_hand, rng)
	var spots: Array = []
	for card_value in your_hand:
		spots.append({"index": spots.size(), "section_id": "your_hand", "card": str(card_value), "role": "your_card"})
	for card_value in dealer_hand:
		spots.append({"index": spots.size(), "section_id": "dealer_hand", "card": str(card_value), "role": "dealer_card"})
	spots.append({"index": spots.size(), "section_id": "wild", "card": "WILD" if wild else "NO WILD", "role": "wild"})
	return {"spots": spots, "your_hand": your_hand, "dealer_hand": dealer_hand, "base_your_rank": base_your_rank, "your_rank": your_rank, "dealer_rank": dealer_rank, "wild": wild, "pocket_aces": bool(prize.get("pocket_aces", false)), "printed_prize": maxi(0, int(prize.get("payout", 0)))}


static func _build_vault_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var payout := maxi(0, int(prize.get("payout", 0)))
	var multiplier := clampi(int(prize.get("multiplier", 2)), 2, 20)
	var hit_count := clampi(int(prize.get("ladder_hits", 0)), 0, 5)
	var gold_bar := bool(prize.get("gold_bar", false))
	var vault_win := bool(prize.get("vault_win", false))
	var winning_rungs := 5 if gold_bar else hit_count
	var ladder_total := payout / 5 if vault_win else payout
	var vault_payout := payout - ladder_total
	var ladder_base_total := ladder_total / multiplier
	var ladder_remainder := ladder_total - ladder_base_total * multiplier
	var ladder_base_prizes := _random_split_amount(ladder_base_total, winning_rungs, rng)
	var rung_order := [0, 1, 2, 3, 4]
	_shuffle_array(rung_order, rng)
	var winning_indices: Array = rung_order.slice(0, winning_rungs)
	var ladder: Array = []
	var spots: Array = [{"index": 0, "section_id": "multiplier", "multiplier": multiplier, "role": "multiplier"}]
	var payout_cursor := 0
	for rung in range(5):
		var match_win := winning_indices.has(rung)
		var base_prize := int(ladder_base_prizes[payout_cursor]) if match_win and payout_cursor < ladder_base_prizes.size() else 0
		var multiplied_prize := base_prize * multiplier + (ladder_remainder if payout_cursor == 0 and match_win else 0)
		if match_win:
			payout_cursor += 1
		var entry := {"rung": rung + 1, "match": match_win, "base_prize": base_prize, "payout": multiplied_prize}
		ladder.append(entry)
		spots.append({"index": spots.size(), "section_id": "cash_ladder", "rung": rung + 1, "match": match_win, "base_prize": base_prize, "payout": multiplied_prize, "role": "ladder"})
	spots.append({"index": spots.size(), "section_id": "gold_bar", "symbol": "GOLD BAR" if gold_bar else "BRASS", "win_all": gold_bar, "role": "gold_bar"})
	spots.append({"index": spots.size(), "section_id": "final_vault", "symbol": "OPEN" if vault_win else "SEALED", "payout": vault_payout, "role": "vault"})
	return {"spots": spots, "multiplier": multiplier, "ladder": ladder, "gold_bar": gold_bar, "vault_win": vault_win, "vault_payout": vault_payout}


static func _evaluate_mechanic(ticket: Dictionary) -> int:
	var mechanic: Dictionary = ticket.get("mechanic", {}) if typeof(ticket.get("mechanic", {})) == TYPE_DICTIONARY else {}
	var result: Dictionary = ticket.get("mechanic_result", {}) if typeof(ticket.get("mechanic_result", {})) == TYPE_DICTIONARY else {}
	match str(mechanic.get("type", "")):
		"match_two_of_three":
			var symbols: Array = result.get("symbols", []) if typeof(result.get("symbols", [])) == TYPE_ARRAY else []
			var legend: Dictionary = result.get("legend", {}) if typeof(result.get("legend", {})) == TYPE_DICTIONARY else {}
			for symbol_value in symbols:
				if symbols.count(symbol_value) >= 2:
					return maxi(0, int(legend.get(str(symbol_value), 0)))
		"key_number_match":
			var winning: Array = result.get("winning_numbers", []) if typeof(result.get("winning_numbers", [])) == TYPE_ARRAY else []
			var win_all := winning.has(7)
			var total := 0
			for spot_value in JsonCoerce._dictionary_array(result.get("your_numbers", [])):
				var spot: Dictionary = spot_value
				var number := int(spot.get("number", -1))
				if win_all or number == 7 or winning.has(number):
					total += maxi(0, int(spot.get("prize", 0)))
			if bool(result.get("bonus", false)) and int(result.get("bonus_number", 0)) == 7:
				total += maxi(0, int(result.get("bonus_prize", 0)))
			return total
		"tic_tac_toe":
			var total := maxi(0, int(result.get("bonus_prize", 0))) if bool(result.get("bonus", false)) else 0
			var line_prizes: Array = result.get("line_prizes", []) if typeof(result.get("line_prizes", [])) == TYPE_ARRAY else []
			for line_index in _tic_completed_lines(result.get("marks", []) if typeof(result.get("marks", [])) == TYPE_ARRAY else []):
				if int(line_index) < line_prizes.size():
					total += maxi(0, int(line_prizes[int(line_index)]))
			return total
		"crossword":
			var legend: Dictionary = result.get("legend", {}) if typeof(result.get("legend", {})) == TYPE_DICTIONARY else {}
			return maxi(0, int(legend.get(str(int(result.get("word_count", 0))), 0)))
		"bingo":
			var total := 0
			for card_value in JsonCoerce._dictionary_array(result.get("cards", [])):
				total += maxi(0, int((card_value as Dictionary).get("payout", 0)))
			return total
		"beat_dealer_poker":
			var pocket_aces := bool(result.get("pocket_aces", false))
			var rank_order := JsonCoerce._string_array(mechanic.get("rank_order", []))
			var your_rank := rank_order.find(str(result.get("your_rank", "")))
			var dealer_rank := rank_order.find(str(result.get("dealer_rank", "")))
			return maxi(0, int(result.get("printed_prize", 0))) if pocket_aces or your_rank > dealer_rank else 0
		"multi_game_vault":
			var total := maxi(0, int(result.get("vault_payout", 0))) if bool(result.get("vault_win", false)) else 0
			var multiplier := clampi(int(result.get("multiplier", 2)), 2, 20)
			var gold_bar := bool(result.get("gold_bar", false))
			for rung_value in JsonCoerce._dictionary_array(result.get("ladder", [])):
				var rung: Dictionary = rung_value
				if bool(rung.get("match", false)) or gold_bar:
					total += maxi(0, int(rung.get("base_prize", 0)) * multiplier)
					if int(rung.get("base_prize", 0)) * multiplier != int(rung.get("payout", 0)):
						total += maxi(0, int(rung.get("payout", 0)) - int(rung.get("base_prize", 0)) * multiplier)
			return total
	return 0


static func _split_amount(total: int, count: int) -> Array:
	var result: Array = []
	if count <= 0:
		return result
	var base := floori(float(maxi(0, total)) / float(count))
	var remainder := maxi(0, total) % count
	for index in range(count):
		result.append(base + (1 if index < remainder else 0))
	return result


static func _shuffle_array(values: Array, rng: RngStream) -> void:
	for index in range(values.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var held: Variant = values[index]
		values[index] = values[swap_index]
		values[swap_index] = held


static func _tic_line_indices() -> Array:
	return [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]


static func _tic_completed_lines(marks: Array) -> Array:
	var result: Array = []
	if marks.size() < 9:
		return result
	var lines := _tic_line_indices()
	for line_index in range(lines.size()):
		var line: Array = lines[line_index]
		if bool(marks[int(line[0])]) and bool(marks[int(line[1])]) and bool(marks[int(line[2])]):
			result.append(line_index)
	return result


static func _tic_marks_for_line_count(line_count: int) -> Array:
	for bits in range(512):
		var marks: Array = []
		for index in range(9):
			marks.append((bits & (1 << index)) != 0)
		if _tic_completed_lines(marks).size() == line_count:
			return marks
	var full: Array = []
	full.resize(9)
	full.fill(line_count >= 8)
	return full


static func _tic_marks_for_line_count_with_rng(line_count: int, rng: RngStream) -> Array:
	var candidates: Array = []
	for bits in range(512):
		var marks: Array = []
		for index in range(9):
			marks.append((bits & (1 << index)) != 0)
		if _tic_completed_lines(marks).size() == line_count:
			candidates.append(marks)
	if candidates.is_empty():
		return _tic_marks_for_line_count(line_count)
	return candidates[rng.randi_range(0, candidates.size() - 1)]


static func _poker_hand_for_rank(rank_name: String, pocket_aces: bool, rng: RngStream = null) -> Array:
	var suit_offset := rng.randi_range(0, 3) if rng != null else 0
	var rank_offset := rng.randi_range(0, 7) if rng != null else 0
	if pocket_aces:
		return [_card_code(14, suit_offset), _card_code(14, suit_offset + 1), _card_code(9 + rank_offset % 4, suit_offset + 2), _card_code(5 + rank_offset % 3, suit_offset + 3), _card_code(2 + rank_offset % 2, suit_offset)]
	match rank_name:
		"PAIR":
			var pair_rank := 10 + rank_offset % 4
			return [_card_code(pair_rank, suit_offset), _card_code(pair_rank, suit_offset + 1), _card_code(8, suit_offset + 2), _card_code(5, suit_offset + 3), _card_code(2, suit_offset)]
		"TWO PAIR":
			var high_pair := 11 + rank_offset % 3
			var low_pair := 6 + rank_offset % 3
			return [_card_code(high_pair, suit_offset), _card_code(high_pair, suit_offset + 1), _card_code(low_pair, suit_offset + 2), _card_code(low_pair, suit_offset + 3), _card_code(2, suit_offset)]
		"STRAIGHT":
			var straight_high := 8 + rank_offset % 5
			var straight_hand: Array = []
			for index in range(5):
				straight_hand.append(_card_code(straight_high - index, suit_offset + index))
			return straight_hand
		"FLUSH":
			var flush_hand: Array = []
			for rank in [13, 11, 8, 5 + rank_offset % 2, 2]:
				flush_hand.append(_card_code(rank, suit_offset))
			return flush_hand
		"FULL HOUSE":
			var triple_rank := 10 + rank_offset % 4
			var pair_rank := 4 + rank_offset % 4
			return [_card_code(triple_rank, suit_offset), _card_code(triple_rank, suit_offset + 1), _card_code(triple_rank, suit_offset + 2), _card_code(pair_rank, suit_offset), _card_code(pair_rank, suit_offset + 1)]
		"FOUR KIND":
			var quad_rank := 7 + rank_offset % 7
			var quad_hand: Array = []
			for suit in range(4):
				quad_hand.append(_card_code(quad_rank, suit))
			quad_hand.append(_card_code(2 + rank_offset % 3, suit_offset))
			return quad_hand
		"STRAIGHT FLUSH":
			var flush_high := 8 + rank_offset % 5
			var straight_flush_hand: Array = []
			for index in range(5):
				straight_flush_hand.append(_card_code(flush_high - index, suit_offset))
			return straight_flush_hand
		"ROYAL FLUSH":
			var royal_hand: Array = []
			for rank in [14, 13, 12, 11, 10]:
				royal_hand.append(_card_code(rank, suit_offset))
			return royal_hand
	return [_card_code(14, suit_offset), _card_code(11, suit_offset + 3), _card_code(8, suit_offset + 2), _card_code(5, suit_offset + 1), _card_code(2 + rank_offset % 2, suit_offset)]


static func _card_code(rank: int, suit: int) -> String:
	var rank_label := "A" if rank == 14 else "K" if rank == 13 else "Q" if rank == 12 else "J" if rank == 11 else str(rank)
	return "%s%s" % [rank_label, ["S", "H", "C", "D"][posmod(suit, 4)]]


static func _random_split_amount(total: int, count: int, rng: RngStream) -> Array:
	if count <= 0:
		return []
	if rng == null or count == 1:
		return _split_amount(total, count)
	var weights: Array = []
	var weight_total := 0
	for _index in range(count):
		var weight := rng.randi_range(2, 11)
		weights.append(weight)
		weight_total += weight
	var result: Array = []
	var assigned := 0
	for index in range(count):
		var amount := maxi(0, int(floor(float(total) * float(weights[index]) / float(weight_total))))
		result.append(amount)
		assigned += amount
	var remainder_index := rng.randi_range(0, count - 1)
	result[remainder_index] = int(result[remainder_index]) + maxi(0, total - assigned)
	var result_total := 0
	for amount in result:
		result_total += int(amount)
	if result_total != total:
		result[0] = int(result[0]) + (total - result_total)
	return result


static func _weighted_prize(ticket_type: Dictionary, rng: RngStream, luck_modifier: int) -> Dictionary:
	var table := JsonCoerce._dictionary_array(ticket_type.get("prize_table", []))
	if table.is_empty():
		return {"id": "blank", "payout": 0}
	var total := 0
	for entry_value in table:
		total += maxi(0, int((entry_value as Dictionary).get("weight", 0)))
	var roll := clampi(rng.randi_range(1, maxi(1, total)) + luck_modifier * 18, 1, maxi(1, total))
	var cursor := 0
	for entry_value in table:
		var entry: Dictionary = entry_value
		cursor += maxi(0, int(entry.get("weight", 0)))
		if roll <= cursor:
			return entry.duplicate(true)
	return (table[table.size() - 1] as Dictionary).duplicate(true)
