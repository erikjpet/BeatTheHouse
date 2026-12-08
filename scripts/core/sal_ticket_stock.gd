extends RefCounted

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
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


static func machine_count(roll: int) -> int:
	if roll < 80: return 1
	if roll < 97: return 2
	return 3


static func offers(shelf: Dictionary, shop: String, day: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not LABELS.has(shop): return rows
	var ledger: Dictionary = shelf.get(shop, {})
	var current := maxi(period(shop, day), int(ledger.get("period", -1)))
	var seed := "%s/%d" % [shop, current]
	var count := machine_count(draw(seed, "count") % 100) if shop == MACHINE else 3
	var pool := Paper.Series.catalog().duplicate()
	for slot in count:
		var key := "%s/%d" % [seed, slot]
		var index := draw(key, "title") % pool.size()
		var definition: Dictionary = pool.pop_at(index)
		if int(ledger.get("period", -1)) == current and str(slot) in ledger.get("taken", []): continue
		var face_price := int(definition.price)
		rows.append({"id": "%s/%s" % [shelf.profile_namespace, key], "period": current, "slot": slot, "type_id": definition.id,
			"display_name": definition.display_name, "condition": "Untouched", "series": Paper.set_for_print({"type_id": definition.id}),
			"serial": 1 + draw(key, "serial") % 999, "edition": Paper.Trade.EDITIONS[draw(key, "edition") % Paper.Trade.EDITIONS.size()],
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
