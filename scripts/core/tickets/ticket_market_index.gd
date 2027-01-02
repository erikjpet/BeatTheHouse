extends RefCounted

const Stock := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")
const Market := Stock.Trade.Market
const COMPONENTS := {"format/ticket":"Loose tickets", "format/pack":"Packs", "format/bundle":"Bundles", "format/booster":"Booster boxes"}
static var _resolver := CollectionItemResolver.new()
static var _baskets := {}


static func level(run: RunState, minute: int) -> float:
	return levels(run, minute).market


static func times(run: RunState, first: int, end: int) -> Array:
	var minutes := {first: true}
	minutes[end] = true
	for minute in range((first / Market.Exchange.INDICATION + 1) * Market.Exchange.INDICATION, end, Market.Exchange.INDICATION):
		minutes[minute] = true
	for orders: Array in run.narrative_flags.get(Market.Exchange.TAPE, {}).values():
		for i in range(orders.size()-1, -1, -1):
			var minute := int(orders[i].minute)
			if minute < first: break
			if minute <= end: minutes[minute] = true
	if Market.Exchange.start(run) < 0 or first < Market.Exchange.start(run):
		for key in [Market.NEWS_KEY, Market.SUPPLY_KEY]:
			for events: Array in run.narrative_flags.get(key, {}).values():
				for i in range(events.bsearch(first), events.bsearch(end, false)):
					minutes[events[i]] = true
	var ticks := minutes.keys()
	ticks.sort()
	return ticks


static func names() -> Dictionary:
	var labels := {"market":"Global market"}
	for series: String in Market.Series.SETS: labels["set/"+series] = Market.Series.name_of(series)
	labels.merge(COMPONENTS)
	labels.merge(Market.Factors.PREMIUMS)
	return labels


static func levels(run: RunState, minute: int) -> Dictionary:
	minute = clampi(minute, 0, Market.elapsed_minutes(run))
	var revision := int(run.narrative_flags.get("scratch_market_revision",0))
	var cache: Dictionary = run.ticket_exchange_cache.get_or_add("index_levels",{})
	if cache.get("revision",-1) != revision or cache.size() > 400:
		cache.clear()
		cache.revision = revision
	if cache.has(minute): return cache[minute]
	var marks := {}
	var ticket_points := 0.0
	var counts := {}
	var definitions := Market.Series.catalog()
	var paper := {}
	var ticket_openings: Dictionary = cache.get_or_add("ticket_openings", {})
	for definition: Dictionary in definitions:
		var quote := Market.quote_at(run, definition, minute, true, paper)
		if not ticket_openings.has(definition.id):
			ticket_openings[definition.id] = quote if minute == 0 else Market.quote_at(run, definition, 0)
		var value := 100.0 * quote / int(ticket_openings[definition.id])
		ticket_points += value
		var set_id := Market.Factors.set_of(definition.id)
		if not set_id.is_empty():
			var key := "set/"+set_id
			marks[key] = float(marks.get(key,0.0)) + value
			counts[key] = int(counts.get(key,0)) + 1
	marks["format/ticket"] = ticket_points / definitions.size()
	# A trade at minute zero invalidates the whole index, including the
	# opening paper averages used by booster boxes. Later marks stay local.
	var print_averages := {0: cache.get_or_add("opening_averages", {}), "index_basket": true}
	var prices: Dictionary = print_averages.get_or_add(minute, {})
	prices.paper = paper
	var baskets := _sealed_baskets()
	var openings: Dictionary = cache.get_or_add("sealed_openings", {})
	for format: String in baskets:
		var wrappers: Array = baskets[format]
		if not openings.has(format):
			var opening := PackedInt32Array()
			for wrapper: Dictionary in wrappers:
				opening.append(Stock.Cargo.market_value(run, wrapper, _resolver, 0, print_averages))
			openings[format] = opening
		var points := 0.0
		for i in wrappers.size():
			var price := Stock.Cargo.market_value(run, wrappers[i], _resolver, minute, print_averages)
			points += 100.0 * price / openings[format][i]
		marks["format/"+format] = points / wrappers.size()
	var total := 0.0
	for component: String in COMPONENTS: total += marks[component]
	marks.market = total / COMPONENTS.size()
	for key: String in counts: marks[key] /= counts[key]
	for key: String in Market.Factors.PREMIUMS: marks[key] = 100.0 * Market.Factors.level(run,key,minute)
	cache[minute] = marks
	return marks


static func _sealed_baskets() -> Dictionary:
	if _baskets.is_empty():
		for format: String in Stock.FORMATS:
			var wrappers := []
			for series: String in Market.Series.SETS:
				for edition: String in Stock.Trade.EDITIONS:
					var wrapper := Stock.Paper.metadata(format, "", edition, series)
					wrapper.bagdef_id = Stock.WRAPPER_BAGDEF_ID
					wrappers.append(wrapper)
			_baskets[format] = wrappers
	return _baskets
