extends RefCounted

const Edition := preload("res://scripts/core/scratch_print_edition.gd")

# Quotes are set in whole dollars for each title. The run seed fixes ordinary
# demand. Only public redemptions add news, so inspecting a quote reveals
# nothing about the prize beneath an individual ticket.
const Exchange := preload("res://scripts/core/ticket_exchange.gd")
const Factors := preload("res://scripts/core/ticket_market_factors.gd")
const Series := preload("res://scripts/core/scratch_pack_series.gd")
const BAR_MINUTES := Exchange.BAR
const SET_MINUTES := 30
const FOIL_MULTIPLIER := 2.0
const FOIL_PRIZE_MULTIPLIER := 2

# Printed symbols retain their issue-time result. Apply the finish bonus once,
# before filing a winning receipt. Previously filed or paid receipts are final.
static func apply_foil_prize(ticket: Dictionary) -> void:
	if not ticket.get("foil", false) or not ticket.has("payout") or ticket.has("foil_base_prize"):
		return
	if ticket.get("paid", false) or ticket.get("settled", false) or ticket.get("mask_compacted", false):
		return
	ticket.foil_base_prize = int(ticket.payout)
	ticket.payout = int(ticket.foil_base_prize) * FOIL_PRIZE_MULTIPLIER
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
	Exchange.record(run, ticket.type_id, elapsed_minutes(run), buyer)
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
	Exchange.record(run, title, minute, "win" if flag == NEWS_KEY else "supply")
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
	if Exchange.start(run) >= 0 and minute >= Exchange.start(run):
		var direction := int(Exchange.board(run, minute / BAR_MINUTES).direction)
		signals.append(Exchange.REGIMES[direction + 1])
	elif int(run.narrative_flags.get("scratch_market_version", 1)) >= 2:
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
	var start := Exchange.start(run)
	# Preserve the original issue premiums and apply the live collector markets on top.
	var premium_minute := maxi(0, start - 1) if start >= 0 and minute >= start else minute
	var period := premium_minute / SET_MINUTES
	var edition_demand := RunState.text_to_seed("%s/%s/%d" % [run.seed_text, Edition.saved_name(Edition.of(ticket)), period]) % 19 - 9
	var serial_demand := RunState.text_to_seed("%s/%s/%d" % [run.seed_text, ticket.get("copy_id", ticket.get("id", "")), period]) % 13 - 6
	var multiplier := (100 + edition_demand + serial_demand) * 0.01
	multiplier *= Factors.level(run, Factors.ink_key(ticket), minute) * Factors.level(run, Factors.copy_key(ticket), minute)
	if ticket.get("foil",false): multiplier *= 1.0 + (FOIL_MULTIPLIER-1.0)*Factors.level(run,"foil",minute)
	if ticket.get("misprint",false): multiplier *= 1.0 + 1.4*Factors.level(run,"misprint",minute)
	return maxi(1, roundi(reference * multiplier))


static func _legacy(run: RunState, definition: Dictionary, minute: int) -> int:
	var title: String = definition.id
	return _quote(_basis(definition), "%s/%s" % [run.seed_text, title], minute,
		run.narrative_flags.get(NEWS_KEY, {}).get(title, []), run.narrative_flags.get(SUPPLY_KEY, {}).get(title, []),
		int(run.narrative_flags.get("scratch_market_version", 1)))


static func _book(run: RunState, definition: Dictionary, minute: int) -> Dictionary:
	var start := Exchange.start(run)
	var title: String = definition.id
	var cache: Dictionary = run.ticket_exchange_cache.get("titles", {})
	if cache.has(title):
		return Exchange.series(run, title, minute, cache[title].fair, 0)
	var fair := maxf(1.0, _basis(definition))
	var opening := fair * (0.85 + (RunState.text_to_seed(run.seed_text + "/" + title) % 31) / 100.0)
	if start > 0:
		opening = _legacy(run, definition, start - 1)
	return Exchange.series(run, title, minute, fair, opening)


static func quote_at(run: RunState, definition: Dictionary, minute: int, include_run_premium := true) -> int:
	minute = clampi(minute, 0, elapsed_minutes(run))
	var start := Exchange.start(run)
	if start < 0 or minute < start:
		return _legacy(run, definition, minute)
	var book := _book(run, definition, minute)
	var index := (book.times as PackedInt32Array).bsearch(minute, false) - 1
	return Factors.title_mark(run, definition.id, book.marks[index], minute, include_run_premium)


static func current_quote(run: RunState, definition: Dictionary) -> int:
	return quote_at(run, definition, elapsed_minutes(run))


static func index_level(run: RunState, minute: int) -> float:
	return index_levels(run, minute).market


static func index_times(run: RunState, first: int, end: int) -> Array:
	var times := {first: true}
	times[end] = true
	for minute in range((first / Exchange.INDICATION + 1) * Exchange.INDICATION, end, Exchange.INDICATION):
		times[minute] = true
	# Orders and public news can set a high or low between two regular quotes.
	for orders: Array in run.narrative_flags.get(Exchange.TAPE, {}).values():
		for i in range(orders.size()-1, -1, -1):
			var minute := int(orders[i].minute)
			if minute < first: break
			if minute <= end: times[minute] = true
	if Exchange.start(run) < 0 or first < Exchange.start(run):
		for key in [NEWS_KEY, SUPPLY_KEY]:
			for events: Array in run.narrative_flags.get(key, {}).values():
				for i in range(events.bsearch(first), events.bsearch(end, false)):
					times[events[i]] = true
	var ticks := times.keys()
	ticks.sort()
	return ticks


static func index_names() -> Dictionary:
	var names := {"market":"Ticket market"}
	for series: String in Series.SETS: names["set/"+series] = Series.name_of(series)
	names.merge(Factors.PREMIUMS)
	return names


static func index_levels(run: RunState, minute: int) -> Dictionary:
	minute = clampi(minute, 0, elapsed_minutes(run))
	var revision := int(run.narrative_flags.get("scratch_market_revision",0))
	var cache: Dictionary = run.ticket_exchange_cache.get_or_add("index_levels",{})
	if cache.get("revision",-1) != revision or cache.size() > 400:
		cache.clear()
		cache.revision = revision
	if cache.has(minute): return cache[minute]
	var levels := {"market":0.0}
	var counts := {}
	var definitions := Series.catalog()
	for definition: Dictionary in definitions:
		var value := 100.0 * quote_at(run,definition,minute) / quote_at(run,definition,0)
		levels.market += value
		var set_id := Factors.set_of(definition.id)
		if not set_id.is_empty():
			var key := "set/"+set_id
			levels[key] = float(levels.get(key,0.0)) + value
			counts[key] = int(counts.get(key,0)) + 1
	levels.market /= definitions.size()
	for key: String in counts: levels[key] /= counts[key]
	for key: String in Factors.PREMIUMS: levels[key] = 100.0 * Factors.level(run,key,minute)
	cache[minute] = levels
	return levels


static func histories(run: RunState, definitions: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var end := elapsed_minutes(run)
	var start := Exchange.start(run)
	for definition: Dictionary in definitions:
		var title: String = definition.id
		var samples := PackedVector2Array()
		var volume := {}
		var trades := traded_prices(run, title)
		var legacy_end := end if start < 0 else mini(end, start - 1)
		if legacy_end >= 0:
			var ticks := range(0, legacy_end + 1, SET_MINUTES)
			for key in [NEWS_KEY, SUPPLY_KEY]:
				ticks.append_array(run.narrative_flags.get(key, {}).get(title, []))
			ticks.sort()
			for minute: int in ticks:
				if minute > legacy_end: break
				if samples.is_empty() or samples[-1].x != minute:
					samples.append(Vector2(minute, _legacy(run, definition, minute)))
			for sale in trades:
				if sale.x <= legacy_end:
					var bar := floori(sale.x / BAR_MINUTES)
					volume[bar] = int(volume.get(bar, 0)) + 1
		if start >= 0 and end >= start:
			var book := _book(run, definition, end)
			for i in book.times.size():
				var minute: int = book.times[i]
				if minute > end: break
				var price := Factors.title_mark(run, title, book.marks[i], minute)
				if samples.is_empty() or samples[-1].y != price:
					samples.append(Vector2(minute, price))
				var bar := minute / BAR_MINUTES
				volume[bar] = int(volume.get(bar, 0)) + int(book.lots[i])
		rows.append({"id": title, "name": definition.display_name, "samples": samples, "trades": trades,
			"bars": candles(samples, volume, end), "outlook": outlook(run, title)})
	return rows


static func candles(samples: PackedVector2Array, volume: Dictionary, end: int, quarters_per_bar := 1) -> Array[Dictionary]:
	var bars: Array[Dictionary] = []
	if samples.is_empty(): return bars
	quarters_per_bar = maxi(1, quarters_per_bar)
	var price := samples[0].y
	var interval := BAR_MINUTES * quarters_per_bar
	var cursor := 0
	for tick in range(int(samples[0].x) / interval, end / interval + 1):
		var minute := tick * interval
		var bar := {"minute": minute, "open": price, "high": price, "low": price, "close": price, "volume": 0}
		if not volume.is_empty():
			for quarter in range(minute / BAR_MINUTES, mini((tick + 1) * quarters_per_bar, end / BAR_MINUTES + 1)):
				bar.volume += int(volume.get(quarter, 0))
		while cursor < samples.size() and samples[cursor].x < minute + interval and samples[cursor].x <= end:
			if samples[cursor].y > 0:
				price = samples[cursor].y
				bar.high = maxf(bar.high, price)
				bar.low = minf(bar.low, price)
				bar.close = price
			cursor += 1
		bars.append(bar)
	return bars


# Before a serial is issued, only the public title has a price.
static func before_issue(title_samples: PackedVector2Array, issue: int) -> PackedVector2Array:
	var prior := PackedVector2Array()
	if issue <= 0: return prior
	for mark in title_samples:
		if mark.x > issue: break
		prior.append(mark)
	if not prior.is_empty() and prior[-1].x < issue:
		prior.append(Vector2(issue, prior[-1].y))
	return prior


static func print_history(run: RunState, ticket: Dictionary, title_row: Dictionary) -> Dictionary:
	var first := int(ticket.get("first", 0))
	var closed := int(ticket.get("opened", -1))
	var end := elapsed_minutes(run) if closed < 0 else mini(closed, elapsed_minutes(run))
	var reference: PackedVector2Array = title_row.samples
	var cursor := 0
	while cursor + 1 < reference.size() and reference[cursor + 1].x <= first:
		cursor += 1
	var samples := PackedVector2Array([Vector2(first, print_price(run, ticket, int(reference[cursor].y), first))])
	var ticks := {}
	for i in range(cursor + 1, reference.size()):
		if reference[i].x > end: break
		ticks[int(reference[i].x)] = true
	add_premium_ticks(run, ticks, first, end)
	var timeline := ticks.keys()
	timeline.sort()
	for minute: int in timeline:
		while cursor+1 < reference.size() and reference[cursor+1].x <= minute: cursor += 1
		var price := print_price(run, ticket, int(reference[cursor].y), minute)
		if samples[-1].y != price:
			samples.append(Vector2(minute, price))
	var tape := traded_prices(run, ticket.type_id, ticket.copy_id)
	var volume := {}
	for sale in tape:
		var tick := floori(sale.x / BAR_MINUTES)
		volume[tick] = int(volume.get(tick, 0)) + 1
	var bars := candles(samples, volume, end)
	if closed >= 0:
		samples.append(Vector2(end, 0))
	return {"id": ticket.copy_id, "name": title_row.name, "samples": samples, "trades": tape,
		"bars": bars, "closed": closed >= 0, "outlook": title_row.outlook, "reference": before_issue(reference, first)}


static func add_premium_ticks(run: RunState, ticks: Dictionary, first: int, end: int) -> void:
	var opening := Factors.start(run)
	if opening < 0: return
	var next := opening + (maxi(first-opening,0) / Exchange.INDICATION + 1) * Exchange.INDICATION
	for minute in range(next, end+1, Exchange.INDICATION): ticks[minute] = true
