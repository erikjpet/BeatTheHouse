extends RefCounted

# The public tape is the only market data stored in saves. The derived book can
# be replayed from the run seed without changing the run's gameplay RNG.
const BAR := 15
const INDICATION := 5
const TAPE := "scratch_exchange_orders"
const REGIMES := ["Bear market", "Rangebound", "Bull market"]
const SLOW_START := "scratch_slow_market_start"
const INTRADAY_START := "scratch_intraday_start"


static func slow_at(run: RunState, minute: int) -> bool:
	var first := int(run.narrative_flags.get(SLOW_START, -1))
	return first >= 0 and minute >= first


static func start(run: RunState) -> int:
	if int(run.narrative_flags.get("scratch_market_version", 1)) >= 4:
		return 0
	return int(run.narrative_flags.get("scratch_exchange_start", -1))


static func record(run: RunState, title: String, minute: int, kind: String) -> void:
	if start(run) < 0 or minute < start(run):
		return
	var tape: Dictionary = run.narrative_flags.get(TAPE, {})
	var orders: Array = tape.get(title, [])
	orders.append({"minute": minute, "kind": kind})
	tape[title] = orders
	run.narrative_flags[TAPE] = tape
	if run.ticket_exchange_cache.has("public_flow"):
		_add_flow(run.ticket_exchange_cache.public_flow, minute, kind)


static func _stream(run: RunState, key: String) -> RngStream:
	var stream := RngStream.new()
	stream.configure(RunState.text_to_seed(run.seed_text + "/" + key))
	return stream


static func _add_flow(flow: Dictionary, minute: int, kind: String) -> void:
	var weight := 0
	match kind:
		"win": weight = 4
		"supply": weight = -4
		"Ask", "Collector", "Gambler": weight = 1
		"Vince", "Shop": weight = -1
	var tick := minute / BAR
	flow[tick] = int(flow.get(tick, 0)) + weight


static func _public_flow(run: RunState) -> Dictionary:
	if not run.ticket_exchange_cache.has("public_flow"):
		var flow := {}
		for orders: Array in run.narrative_flags.get(TAPE, {}).values():
			for order: Dictionary in orders:
				_add_flow(flow, order.minute, order.kind)
		run.ticket_exchange_cache["public_flow"] = flow
	return run.ticket_exchange_cache.public_flow


static func board(run: RunState, tick: int) -> Dictionary:
	var cache := run.ticket_exchange_cache
	var states: Array = cache.get("board", [])
	var intraday_start := int(run.narrative_flags.get(INTRADAY_START, -1))
	while states.size() <= tick:
		var index := states.size()
		var rng := _stream(run, "ticket-board/%d" % index)
		var program := rng.randi_range(-1, 1)
		var previous_risk := 0
		var previous_direction := 0
		var exposure := 0.0
		var slow := slow_at(run, index * BAR)
		var intraday := slow and intraday_start >= 0 and index * BAR >= intraday_start
		var remaining: int
		var strength := 1.0
		if intraday:
			remaining = rng.randi_range(3, 6)
			strength = rng.randi_range(35, 100) / 100.0
		else:
			remaining = rng.randi_range(28, 64) if slow else rng.randi_range(4, 10)
		var demand := 0.0
		if index > 0:
			var previous: Dictionary = states.back()
			previous_risk = previous.risk
			previous_direction = previous.direction
			exposure = previous.exposure
			demand = previous.demand
			if previous.remaining > 1 and not (intraday and index * BAR == intraday_start):
				program = previous.program
				remaining = previous.remaining - 1
				strength = previous.strength
			else:
				program = posmod(int(previous.program) + 1 + rng.randi_range(1, 2), 3) - 1
		# Outside buyers work orders over several auctions. Last quarter's public
		# flow reinforces or offsets them. Crowded positions attract profit-taking.
		var public_flow := clampi(int(_public_flow(run).get(index - 1, 0)), -10, 10)
		var risk := clampi(roundi(previous_risk * 0.56 - exposure * 0.025) + public_flow + program * rng.randi_range(5, 9) + rng.randi_range(-3, 3), -19, 19)
		var direction := 0
		if risk >= 6 or (previous_direction == 1 and risk >= 3): direction = 1
		if risk <= -6 or (previous_direction == -1 and risk <= -3): direction = -1
		# Each fresh program has its own strength. A reversal can peter out
		# well inside the previous range or carry on to a new local extreme.
		if intraday:
			demand = lerpf(demand, risk / 19.0 * 0.13 * strength, 0.42)
		elif slow:
			demand = lerpf(demand, risk / 19.0 * 0.075, 0.09)
		states.append({"direction": direction, "program": program, "remaining": remaining, "risk": risk, "exposure": exposure * 0.91 + risk, "demand": demand, "strength": strength, "intraday": intraday})
	cache["board"] = states
	return states[tick]


static func series(run: RunState, title: String, minute: int, fundamental: float, opening: float) -> Dictionary:
	var books: Dictionary = run.ticket_exchange_cache.get("titles", {})
	var book: Dictionary = books.get(title, {})
	if book.is_empty():
		var rng := _stream(run, "ticket-liquidity/" + title)
		book = {"price": opening, "fair": fundamental, "momentum": 0.0, "depth": rng.randi_range(64, 108),
			"beta": rng.randi_range(80, 120) / 100.0, "pressure": 0.0, "cursor": 0,
			"next": start(run) + INDICATION, "times": PackedInt32Array([start(run)]),
			"marks": PackedFloat64Array([opening]), "lots": PackedInt32Array([0])}
		books[title] = book
		run.ticket_exchange_cache["titles"] = books
	var tape: Array = run.narrative_flags.get(TAPE, {}).get(title, [])
	while true:
		var order_minute := int(tape[book.cursor].minute) if book.cursor < tape.size() else 2147483647
		var next := mini(order_minute, int(book.next))
		if next > minute:
			break
		if next == book.next:
			_clear(run, title, next, book)
			book.next += INDICATION
		else:
			_fill(book, next, str(tape[book.cursor].kind), slow_at(run, next))
			book.cursor += 1
	return book


static func _clear(run: RunState, title: String, minute: int, book: Dictionary) -> void:
	var tick := minute / BAR
	var auction := minute % BAR == 0
	var market := board(run, tick)
	var rng := _stream(run, "ticket-flow/%s/%d" % [title, minute])
	if slow_at(run, minute):
		if not book.has("anchor"):
			# Continue an old book from its last traded level at the handover.
			book.anchor = book.marks[0] if int(run.narrative_flags[SLOW_START]) == 0 else book.price
		var customers := rng.randi_range(7, 18) if auction else rng.randi_range(2, 6)
		var imbalance := rng.randi_range(-customers, customers)
		var target: float = book.anchor * (1.0 + market.demand * book.beta)
		var adjustment := 0.22 if market.intraday else 0.055
		var noise := 0.035 if market.intraday else 0.006
		var move := adjustment * (target / float(book.price) - 1.0)
		move += noise * (imbalance + float(book.pressure)) / float(book.depth)
		book.pressure *= 0.92
		_mark(book, minute, move, customers + absi(imbalance))
		return
	var scale := 1.0 if auction else 0.22
	# Buyers follow breadth and recent returns. Value buyers and profit takers
	# lean against a dislocation from prize value. Small books move further.
	var value_flow := 13.0 * log(float(book.fair) / float(book.price))
	var trend_flow := clampf(book.momentum * 42.0, -8, 8)
	var flow: float = scale * (market.risk * book.beta + value_flow + trend_flow + book.pressure)
	var customers := rng.randi_range(7, 18) if auction else rng.randi_range(2, 6)
	var imbalance := roundi(flow) + rng.randi_range(-customers, customers)
	var buyers := customers + maxi(0, imbalance)
	var sellers := customers + maxi(0, -imbalance)
	var move := clampf(float(buyers - sellers) / book.depth, -0.36, 0.38)
	book.pressure *= 0.68 if auction else 0.92
	_mark(book, minute, move, mini(buyers, sellers) + absi(imbalance))


static func _fill(book: Dictionary, minute: int, kind: String, slow: bool) -> void:
	var demand := 0.0
	var lots := 0
	match kind:
		"win": demand = 32.0
		"supply": demand = -23.0
		"Ask", "Collector", "Gambler":
			demand = 3.0 if kind == "Collector" else 2.0
			lots = 1
		"Vince", "Shop":
			demand = -2.0
			lots = 1
	# A collector's premium and a shop's face-value guarantee are individual
	# executions. Their order direction affects the book, not their sticker price.
	if slow and lots > 0: demand *= 0.4
	book.pressure = clampf(book.pressure + demand * 0.30, -18, 18)
	_mark(book, minute, demand / float(book.depth), lots)


static func _mark(book: Dictionary, minute: int, move: float, lots: int) -> void:
	var previous := float(book.price)
	book.price = clampf(previous * (1.0 + move), book.fair * 0.40, book.fair * 2.85)
	book.momentum = lerpf(book.momentum, float(book.price) / previous - 1.0, 0.42)
	book.times.append(minute)
	book.marks.append(book.price)
	book.lots.append(lots)
