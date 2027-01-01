extends RefCounted

const Abilities := preload("res://scripts/core/items/item_abilities.gd")
const Badges := preload("res://scripts/core/attribute_badges.gd")
const Deal := preload("res://scripts/core/casino/trick_deal.gd")
const Resolver := preload("res://scripts/core/collection/collection_item_resolver.gd")
const LABELS := {
	"slot": "Slots", "crew_draw_poker": "Back-Room Hold’em", "craps": "Craps",
	"bar_dice": "Bar Dice", "pull_tabs": "Pull Tabs", "video_poker": "Video Poker",
	"blackjack": "Blackjack", "baccarat": "Baccarat", "roulette": "Roulette",
	"scratch_tickets": "Scratch Tickets", "coin_pusher": "Coin Pushers", "claw_machine": "Claw Machine",
	"jazz_club": "Jazz Club", "home": "Home", "travel": "Travel", "run": "Night",
	"debt": "Debt", "numbers": "Numbers", "rourke": "Rourke",
}
static var _names: Dictionary = {}


static func _prepared(item: Dictionary, context: Dictionary) -> bool:
	return item.has("effect_lines") and not item.has("effect") and context.is_empty()


static func _item_kind(item: Dictionary) -> String:
	return str(item.get("meta_collection", {}).get("item_class", item.get("item_class", item.get("class", ""))))


static func display_name(item: Dictionary, context: Dictionary = {}) -> String:
	if not context.has("name") and not _prepared(item, context) and _item_kind(item) == Resolver.ITEM_CLASS_PLAYERS_CARD:
		var rank := str(item.get("meta_collection", {}).get("players_card_tier", ""))
		if rank in ["bronze", "silver", "gold"]:
			return "%s Players Card" % rank.capitalize()
	return str(context.get("name", item.get("display_name", item.get("id", "Item")))).strip_edges()


# The summary is the first sentence on the card. Details retain every other
# ability, including costs, scoped modifiers and conditional combinations.
static func describe(item: Dictionary, context: Dictionary = {}, build_badges := true) -> Dictionary:
	var words := {
		"name": display_name(item, context),
		"summary": "", "lines": [], "games": [], "synergies": [], "badges": [], "use": "",
	}
	# Prepared cards and non-item rewards (sealed packs, tickets) already have copy.
	if _prepared(item, context):
		words.lines = item.effect_lines
		words.summary = str(item.get("effect_summary", ""))
		words.badges = item.get("attribute_badges", [])
		words.games = item.get("games", [])
		words.affinity = item.get("game_affinity_label", affinity(words.games))
		words.synergies = item.get("synergy_lines", [])
		words.use = str(item.get("use_instructions", ""))
		if build_badges and words.badges.is_empty():
			words.badges = Badges.for_item(item)
		return words

	var effect: Dictionary = context.get("effect", item.get("effect", item.get("base_effect", {})))
	var id := str(item.get("id", ""))
	var kind := _item_kind(item)
	var rolled := kind == Resolver.ITEM_CLASS_COLLECTION or item.has("float_bindings")
	words["indirect"] = rolled
	var authored := item.has("effect_lines") and item.has("purpose_summary")
	if kind == Resolver.ITEM_CLASS_PLAYERS_CARD:
		var help := Resolver.new().players_card_help()
		words.lines = help.effect_lines
		words.use = help.use_instructions
	else:
		_append_group(words, effect, effect.get("families", {}), id, rolled)
		if item.get("container_capacity", 0) > 0:
			_append(words, "container_capacity", int(item.container_capacity))
		for key in item.get("abilities", []):
			_append(words, key, 1)
		for tools: Array in Deal.TOOLS.values():
			if id in tools:
				_append(words, "trick_tool", 1)
				break
		if not authored:
			for pair: Dictionary in effect.get("synergies", []):
				var combo := {"lines": [], "games": [], "indirect": true}
				_append_group(combo, pair.get("effects", {}), pair.get("families", {}), id, rolled)
				var requirements := _requirements(pair)
				for line: String in combo.lines:
					words.synergies.append("With %s, %s%s" % [requirements, line.left(1).to_lower(), line.substr(1)])
		words.use = _instructions(id, kind, effect, bool(context.get("home", false)), bool(item.get("loadout_eligible", true)))
	if words.lines.is_empty():
		words.lines = ["This roll gives no bonus at its current strength."] if rolled else context.get("lines", [])
	words.summary = str(words.lines[0]) if not words.lines.is_empty() else str(context.get("summary", item.get("effect_summary", "")))
	words.affinity = affinity(words.games)
	# Preserve authored cards, including their exact purchase and carry conditions.
	if authored:
		words.lines = item.effect_lines
		words.summary = item.purpose_summary
		words.affinity = item.get("game_affinity_label", words.affinity)
		words.use = item.get("use_instructions", words.use)
		words.synergies = item.get("synergy_lines", [])
	if build_badges:
		var source := item.duplicate(false)
		source["effect"] = effect
		if context.has("sale_price"):
			source["sale_price"] = context.sale_price
		source["game_affinity_label"] = words.affinity
		source["games"] = words.games
		words.badges = Badges.for_item(source)
	return words


static func _append_group(words: Dictionary, values: Dictionary, families: Dictionary, id: String, rolled: bool) -> void:
	# A machine, table or travel effect leads the card ahead of incidental cash
	# and Heat. Neither ordering nor formatting mutates the gameplay dictionary.
	for family: String in families:
		_append_values(words, families[family], family, id, rolled)
	_append_values(words, values, "", id, rolled)


static func _append_values(words: Dictionary, values: Dictionary, family: String, id: String, rolled: bool) -> void:
	for key: String in values:
		var value: Variant = values[key]
		if not (value is int or value is float) or int(value) == 0:
			continue
		var ability := Abilities.scoped_key(key, family)
		if key == "baseline_luck_delta":
			if rolled:
				ability = "carried_luck"
			elif values.get("active_item", false):
				ability = "use_luck"
		elif key == "blackjack_failed_peek_heat_absorb" and id == "coolers_cufflinks":
			ability = "break_on_peek"
		elif key == "slot_cold_quarter_heat_reduction" and rolled:
			ability = "cold_charges"
		_append(words, ability, int(value), values, family)


static func _append(words: Dictionary, key: String, amount: int, values: Dictionary = {}, family: String = "") -> void:
	var row := Abilities.definition(key)
	if row.is_empty():
		return # A parameter of a compound effect, or an old save field.
	var games := Abilities.games_for(row, family).duplicate()
	# Blackjack looks up the run definition by id, bypassing rolled entries and
	# synergies. Luck and the explicit failed-peek absorption use RunState.
	if words.indirect and key not in ["carried_luck", "blackjack_failed_peek_heat_absorb"]:
		games.erase("blackjack")
		if games.is_empty():
			return
	var names: Array[String] = []
	for game: String in games:
		names.append(LABELS.get(game, game.capitalize()))
		if game not in words.games and (key != "cheat_suspicion_delta" or amount < 0):
			words.games.append(game)
	var args := {
		"direction": "more" if amount > 0 else "less",
		"n": amount, "abs": absi(amount), "signed": "%+d" % amount, "s": "" if absi(amount) == 1 else "s",
		"games": _list(names, "and"), "clear": maxi(75, 80 - amount), "speed": roundi(0.33 * amount),
	}
	if values.has("repair_to_item"):
		args["replacement"] = _name(values.repair_to_item)
	var index := 1
	for param in row.get("params", []):
		args[str(index)] = int(values.get(param, 0))
		index += 1
	var line := str(row.text).format(args)
	if line not in words.lines:
		if row.get("lead", false):
			words.lines.push_front(line)
		else:
			words.lines.append(line)


static func _requirements(pair: Dictionary) -> String:
	var parts: Array[String] = []
	for group in ["requires_all", "requires_any"]:
		var names: Array[String] = []
		for id in pair.get(group, []):
			names.append(_name(id))
		if not names.is_empty():
			parts.append(_list(names, "or" if group == "requires_any" else "and"))
	return " and ".join(parts)


static func _list(names: Array[String], conjunction: String) -> String:
	if names.size() < 2:
		return "".join(names)
	var last: String = names.pop_back()
	var separator := ", " if names.size() > 1 else " "
	return ", ".join(names) + separator + conjunction + " " + last


static func _name(id: String) -> String:
	if _names.is_empty():
		var items: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items/items.json"))
		if items is Array:
			for item: Dictionary in items:
				_names[item.id] = item.display_name
	return _names.get(id, id.capitalize())


static func affinity(games: Array) -> String:
	var targets := games.duplicate()
	targets.erase("rourke")
	if targets.size() > 1:
		return "Several games"
	return str(LABELS.get(targets[0], "Night")) if not targets.is_empty() else "Night"


static func _instructions(id: String, kind: String, effect: Dictionary, home: bool, packable: bool) -> String:
	if not packable:
		return "This stays at Home."
	if home:
		return "Pack it before starting the night."
	if id == "crystal_ball":
		return "Tap the ball in the top bar or choose Gaze in Inventory."
	if kind == "container":
		return "Choose Place at Home in Home Storage."
	if kind == "ticket pile":
		return "Open your tickets on the mat or take revealed winners to Sal."
	if effect.get("active_item", false):
		var use := "Choose Set Active, then press Use Item."
		if effect.get("active_mode") == "consumable":
			use += " One use."
		for replacement in effect.get("inventory_add", []):
			use += " Leaves you with %s." % _name(replacement)
		return use
	if effect.has("pocket_die"):
		return "Choose this die at the table to make a swap."
	if effect.size() == 1 and effect.has("baseline_luck_delta"):
		return "You get the Luck when you receive it."
	return "Carry it to use it automatically."
