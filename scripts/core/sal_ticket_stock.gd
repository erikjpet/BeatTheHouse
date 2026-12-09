extends RefCounted

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Cabinet := preload("res://scripts/core/scratch_cabinet_stock.gd")
const TABLE := "sal_trade_table"
const MACHINE := "sal_ticket_machine"
const LABELS := {TABLE: "Sal's Trading Table", MACHINE: "Ticket Vending Machine"}


# The Daily Challenge reads the device's local calendar date. Count civil days
# from that same date, independent of DST and of the clock inside a run.
static func today() -> int:
	return Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system() + "T00:00:00") / 86400


static func period(shop: String, day: int) -> int:
	# 1970-01-01 was Thursday. Each table period starts on a Monday.
	return day - posmod(day + 3, 7) if shop == TABLE else day


static func draw(key: String, stream: String) -> int:
	return (key + "/" + stream).sha256_text().left(8).hex_to_int()


# Home has no run clock. Advance the feeder at the run clock's normal speed.
static func machine_window(seconds: int, profile_key: String) -> int:
	var phase := draw(profile_key, "cabinet-phase") % Cabinet.Terms.PERIOD
	return floori((seconds * 60.0 / RunState.REAL_SECONDS_PER_GAME_HOUR - phase) / Cabinet.Terms.PERIOD)


static func advance_machine(shelf: Dictionary, window: int) -> Dictionary:
	var previous: Dictionary = shelf.get(MACHINE, {})
	if previous.has("stock") and int(previous.window) >= window: return previous
	var key := "%s/sal-cabinet" % shelf.profile_namespace
	var machine := previous.duplicate(true)
	if not machine.has("stock"):
		var rng := RngStream.new()
		rng.configure(draw(key, str(window)))
		var definitions: Array = Paper.Series.catalog().filter(func(row): return not Paper.Series.PRINTS.has(row.id))
		machine = {"stock":Cabinet.initial(definitions, rng, key + "/" + str(window)), "window":window, "loaded":[]}
		# IDs from the retired daily dispenser cannot be tendered at the new cabinet.
	while int(machine.window) < window:
		machine.window = int(machine.window) + 1
		machine.loaded = []
		if machine.stock.all(func(row): return int(row.remaining) >= int(row.capacity)):
			machine.window = window
			break
		var shipment := key + "/" + str(machine.window)
		var rng := RngStream.new()
		rng.configure(draw(shipment, "delivery"))
		var count := Cabinet.delivery_count(rng.randi_range(0, 99))
		machine.loaded = Cabinet.refill(machine.stock, count, rng, shipment)
	return machine


static func machine_offer(shelf: Dictionary, row: Dictionary, slot: int) -> Dictionary:
	var offer := row.duplicate(false)
	var serial := int(row.get("next_serial", 1))
	offer.id = "%s/sal/%s/%s" % [shelf.profile_namespace, row.type_id, row.get("stock_key", str(serial))]
	offer.slot = slot
	offer.serial = serial
	offer.face_price = row.price
	offer.gold = Paper.gold_for_prize(int(row.price))
	if not row.has("product"):
		offer.series = Paper.set_for_print(row)
		offer.foil = draw(offer.id, "finish") % Paper.NATURAL_FOIL_ODDS == 0
	return offer


static func offers(shelf: Dictionary, shop: String, day: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if shop != TABLE: return rows
	var ledger: Dictionary = shelf.get(shop, {})
	var current := maxi(period(shop, day), int(ledger.get("period", -1)))
	var seed := "%s/%d" % [shop, current]
	var count := 3
	var pool := Paper.Series.catalog().duplicate()
	for slot in count:
		var key := "%s/%d" % [seed, slot]
		var index := draw(key, "title") % pool.size()
		var definition: Dictionary = pool.pop_at(index)
		if int(ledger.get("period", -1)) == current and str(slot) in ledger.get("taken", []): continue
		var face_price := int(definition.price)
		rows.append({"id": "%s/%s" % [shelf.profile_namespace, key], "period": current, "slot": slot, "type_id": definition.id,
			"display_name": definition.display_name, "condition": "Untouched", "series": Paper.set_for_print({"type_id": definition.id}),
			"serial": 1 + draw(key, "serial") % 999, "edition": Paper.Edition.from_roll(draw(key, "edition")),
			"foil": draw(key, "finish") % Paper.NATURAL_FOIL_ODDS == 0, "face_price": face_price,
			"gold": Paper.gold_for_prize(face_price)})
	return rows


static func tradeable(shelf: Dictionary, id: String, face_price: int) -> bool:
	if not shelf.hand_tickets.has(id) or not Paper.available_for_home_hand(shelf, id): return false
	var ticket: Dictionary = shelf.copies[id]
	return not Paper.marked(ticket) and int(ticket.get("price", 0)) >= face_price


static func mint(offer: Dictionary, shop: String) -> Dictionary:
	var rng := RngStream.new()
	rng.configure(draw(offer.id, "prize"))
	var machine: Variant = load("res://scripts/games/scratch_tickets.gd").new()
	var ticket: Dictionary = machine._roll_ticket(Paper.Series.definition(offer.type_id), rng, 0, offer.id, false)
	for field in ["edition", "serial", "series", "foil"]: ticket[field] = offer[field]
	ticket.merge({"copy_id": offer.id, "source": LABELS[shop], "collection": Paper.Series.name_of(offer.series)})
	Paper.Trade.Market.apply_foil_prize(ticket)
	return ticket
