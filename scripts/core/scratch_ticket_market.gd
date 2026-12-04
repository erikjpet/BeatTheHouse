extends RefCounted

# Quotes are set in whole dollars for each title. The run seed fixes ordinary
# demand. Only public redemptions add news, so inspecting a quote reveals
# nothing about the prize beneath an individual ticket.
const SET_MINUTES := 30
const PRINTS := "scratch_market_prints"
const NEWS_KEY := "scratch_market_public_wins"
const SUPPLY_KEY := "scratch_market_supply"
const TRADES := "scratch_market_trades"


static func elapsed_minutes(run: RunState) -> int:
	return maxi(0, run.game_clock_minutes - RunState.GAME_CLOCK_START_MINUTE)


static func record_public_win(run: RunState, title: String) -> void:
	_record(run, title, NEWS_KEY)


static func record_glut(run: RunState, title: String) -> void:
	_record(run, title, SUPPLY_KEY)


static func record_trade(run: RunState, ticket: Dictionary, price: int, buyer: String) -> void:
	var tape: Dictionary = run.narrative_flags.get(TRADES, {})
	var sales: Array = tape.get(ticket.type_id, [])
	sales.append({"minute": elapsed_minutes(run), "price": price, "copy_id": ticket.copy_id, "buyer": buyer})
	tape[ticket.type_id] = sales
	run.narrative_flags[TRADES] = tape
	run.narrative_flags["scratch_market_revision"] = int(run.narrative_flags.get("scratch_market_revision", 0)) + 1


static func traded_prices(run: RunState, title: String, copy_id: String = "") -> PackedVector2Array:
	var executions := PackedVector2Array()
	for sale: Dictionary in run.narrative_flags.get(TRADES, {}).get(title, []):
		if copy_id.is_empty() or sale.copy_id == copy_id:
			executions.append(Vector2(sale.minute, sale.price))
	return executions


static func _record(run: RunState, title: String, flag: String) -> void:
	if title.is_empty():
		return
	var news: Dictionary = run.narrative_flags.get(flag, {})
	var times: Array = news.get(title, [])
	var minute := elapsed_minutes(run)
	if not times.is_empty() and int(times.back()) / SET_MINUTES == minute / SET_MINUTES:
		return
	times.append(minute)
	news[title] = times
	run.narrative_flags[flag] = news
	run.narrative_flags["scratch_market_revision"] = int(run.narrative_flags.get("scratch_market_revision", 0)) + 1


static func payout_stats(definition: Dictionary) -> Dictionary:
	var weight := 0
	var blanks := 0
	var weighted_prizes := 0
	for entry: Dictionary in definition["prize_table"]:
		weight += int(entry["weight"])
		weighted_prizes += int(entry["weight"]) * int(entry["payout"])
		if int(entry.payout) == 0:
			blanks += int(entry.weight)
	return {"mean": float(weighted_prizes) / maxi(weight, 1), "blank_percent": 100.0 * blanks / maxi(weight, 1)}


static func _basis(definition: Dictionary) -> float:
	return 0.60 * float(payout_stats(definition).mean)


static func _direction(key: String, period: int) -> int:
	return RunState.text_to_seed("trend/%s/%d" % [key, period / 4]) % 3 - 1


static func outlook(run: RunState, title: String) -> String:
	var minute := elapsed_minutes(run)
	var period := minute / SET_MINUTES
	var signals: Array[String] = []
	if int(run.narrative_flags.get("scratch_market_version", 1)) >= 2:
		var direction := _direction("%s/%s" % [run.seed_text, title], period)
		signals.append(["Cooling demand", "Steady demand", "Building demand"][direction + 1])
	for flag: String in [NEWS_KEY, SUPPLY_KEY]:
		var times: Array = run.narrative_flags.get(flag, {}).get(title, [])
		if not times.is_empty() and int(times.back()) / SET_MINUTES == period:
			signals.append("Public winner" if flag == NEWS_KEY else "Vince listed a stack")
	return " · ".join(signals)


static func _quote(basis: float, key: String, minute: int, news: Array, supply: Array, version: int) -> int:
	var period := floori(float(minute) / SET_MINUTES)
	var run_demand := 85 + RunState.text_to_seed(key) % 31
	var set_demand := 80 + RunState.text_to_seed("%d/%s" % [period, key]) % 41
	if version >= 2:
		set_demand = 100 + _direction(key, period) * (period % 4) * 5 + RunState.text_to_seed("%d/%s" % [period, key]) % 9 - 4
	var last_news := news.bsearch(minute, false) - 1
	var last_supply := supply.bsearch(minute, false) - 1
	var news_time := int(news[last_news]) if last_news >= 0 else -1
	var supply_time := int(supply[last_supply]) if last_supply >= 0 else -1
	var factor := 1.0
	if maxi(news_time, supply_time) >= period * SET_MINUTES:
		factor = 1.25 if news_time > supply_time else 0.75
	return maxi(1, roundi(basis * run_demand * set_demand / 10000.0 * factor))


static func register_copy(run: RunState, ticket: Dictionary, opened: bool = false) -> void:
	if ticket.is_empty() or not ticket.has("copy_id"):
		return
	var catalog: Dictionary = run.narrative_flags.get(PRINTS, {})
	var id := str(ticket.copy_id)
	var changed := false
	if not catalog.has(id):
		changed = true
		catalog[id] = {"copy_id": id, "type_id": ticket.type_id, "display_name": ticket.get("display_name", "Ticket"),
			"edition": ticket.get("edition", "Original"), "serial": int(ticket.get("serial", 0)),
			"foil": ticket.get("foil", false), "misprint": ticket.get("misprint",false), "first": elapsed_minutes(run)}
	if opened and not catalog[id].has("opened"):
		catalog[id]["opened"] = elapsed_minutes(run)
		changed = true
	if changed:
		run.narrative_flags[PRINTS] = catalog
		run.narrative_flags["scratch_market_revision"] = int(run.narrative_flags.get("scratch_market_revision", 0)) + 1


static func print_price(run: RunState, ticket: Dictionary, reference: int, minute: int) -> int:
	var period := minute / SET_MINUTES
	var edition_demand := RunState.text_to_seed("%s/%s/%d" % [run.seed_text, ticket.get("edition", "Original"), period]) % 19 - 9
	var serial_demand := RunState.text_to_seed("%s/%s/%d" % [run.seed_text, ticket.get("copy_id", ticket.get("id", "")), period]) % 13 - 6
	var multiplier := (100 + edition_demand + serial_demand) * 0.01
	return maxi(1, roundi(reference * multiplier * (1.25 if ticket.get("foil", false) else 1.0) * (2.4 if ticket.get("misprint", false) else 1.0)))


static func print_history(run: RunState, ticket: Dictionary, title_row: Dictionary) -> Dictionary:
	var first := int(ticket.get("first", 0))
	var end := elapsed_minutes(run)
	var ticks: Array = [first]
	for minute in range((first / SET_MINUTES + 1) * SET_MINUTES, end + 1, SET_MINUTES):
		ticks.append(minute)
	var reference: PackedVector2Array = title_row.samples
	for point in reference:
		if point.x >= first:
			ticks.append(int(point.x))
	var closed := int(ticket.get("opened", -1))
	if closed >= 0:
		ticks.append(closed)
	ticks.sort()
	var samples := PackedVector2Array()
	var cursor := 0
	for minute: int in ticks:
		while cursor + 1 < reference.size() and reference[cursor + 1].x <= minute:
			cursor += 1
		var price := 0 if closed >= 0 and minute >= closed else print_price(run, ticket, int(reference[cursor].y), minute)
		if samples.is_empty() or int(samples[-1].y) != price:
			samples.append(Vector2(minute, price))
	return {"id": ticket.copy_id, "name": title_row.name, "samples": samples, "trades": traded_prices(run, ticket.type_id, ticket.copy_id)}


static func current_quote(run: RunState, definition: Dictionary) -> int:
	var title: String = definition["id"]
	var news: Dictionary = run.narrative_flags.get(NEWS_KEY, {})
	return _quote(_basis(definition), "%s/%s" % [run.seed_text, title], elapsed_minutes(run), news.get(title, []), run.narrative_flags.get(SUPPLY_KEY, {}).get(title, []), int(run.narrative_flags.get("scratch_market_version", 1)))


static func histories(run: RunState, definitions: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var elapsed := elapsed_minutes(run)
	var all_news: Dictionary = run.narrative_flags.get(NEWS_KEY, {})
	for definition: Dictionary in definitions:
		var title: String = definition["id"]
		var key := "%s/%s" % [run.seed_text, title]
		var news: Array = all_news.get(title, [])
		var basis := _basis(definition)
		var samples := PackedVector2Array()
		var supply: Array = run.narrative_flags.get(SUPPLY_KEY, {}).get(title, [])
		var ticks := range(0, elapsed + 1, SET_MINUTES)
		ticks.append_array(news)
		ticks.append_array(supply)
		ticks.sort()
		for minute in ticks:
			if int(minute) > elapsed:
				break
			var price := _quote(basis, key, minute, news, supply, int(run.narrative_flags.get("scratch_market_version", 1)))
			if samples.is_empty() or int(samples[-1].y) != price:
				samples.append(Vector2(minute, price))
		rows.append({"id": title, "name": definition["display_name"], "samples": samples, "trades": traded_prices(run, title)})
	return rows
