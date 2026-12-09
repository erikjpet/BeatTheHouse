extends RefCounted

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Terms := preload("res://scripts/core/scratch_vendor_terms.gd")
const SERIES := ["roadside", "neon", "sunday"]
const BAYS := ["roadside", "neon", "sunday", "bundle"]
const BAGDEF := 9000
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
static var resolver := CollectionItemResolver.new()


static func delivery_count(roll: int) -> int:
	var percentile := posmod(roll, 100)
	if percentile < Terms.DRY_PERCENT: return 0
	return 1 if percentile < Terms.DRY_PERCENT + 40 else 2


static func initial(definitions: Array, machine_rng: RngStream, stream_key: String, practice_session := false, run: RunState = null) -> Array:
	var stock: Array = []
	for ticket_type_value in definitions:
		var ticket_type: Dictionary = ticket_type_value
		var count_range := ticket_type.get("stock_count", [0, 5]) as Array
		var maximum := 100 if practice_session else clampi(int(count_range[1]) if count_range.size() > 1 else 5, 1, 5)
		var stock_roll := machine_rng.randi_range(0, 19)
		# Consume one stable roll per family so stock remains deterministic when
		# ticket families are added or migrated.
		var remaining := 100 if practice_session else (0 if stock_roll < 15 else mini(maximum, stock_roll - 14))
		stock.append({
			"type_id": str(ticket_type.get("id", "")),
			"edition": Paper.Edition.for_seed(stream_key + str(ticket_type.id)),
			"next_serial": 1 + RunState.text_to_seed(stream_key + str(ticket_type.id) + "roll") % 90,
			"display_name": str(ticket_type.get("display_name", "Ticket")),
			"price": maxi(1, int(ticket_type.get("price", 1))),
			"remaining": remaining,
			"capacity": maximum,
			"stock_weight": maxi(1, int(ticket_type.get("stock_weight", 1))),
			"size_id": str(ticket_type.get("size_id", "medium_square")),
			"palette": ticket_type.get("face", {}).get("palette", {}).duplicate(),
			"release_availability": "active",
		})
	append_product_bays(stock, stream_key, run)
	return stock


static func append_product_bays(stock: Array, key: String, run: RunState = null) -> void:
	for bay: String in BAYS:
		if not stock.any(func(row): return row.get("bay", "") == bay):
			stock.append(product_slot(bay, key + "/" + bay, run))


static func product_slot(bay: String, key: String, run: RunState = null) -> Dictionary:
	if run != null: key = run.seed_text + "/" + key
	var product := "bundle" if bay == "bundle" else "pack"
	var series: String = SERIES[RunState.text_to_seed(key + "/series") % SERIES.size()] if bay == "bundle" else bay
	var sticker := int(Paper.PACK_PRICES[series])
	if product == "bundle": sticker = sticker * 2 + 1
	var name := "%s %s" % [series.capitalize(), product.capitalize()]
	var row := {"type_id": "sealed_" + bay, "bay": bay, "product": product, "series": series,
		"edition": Paper.Edition.for_seed(key), "display_name": name, "price": sticker,
		"remaining": 1, "capacity": 1, "stock_weight": 1, "release_availability": "active",
		"palette": {"accent": "#" + Paper.Series.tint({"series": series}).to_html(false)}, "stock_key": key}
	# Match the series' loose-ticket face-to-market ratio, up to the printed sticker.
	# Lock the price and edition together when this physical copy enters its bay.
	if run != null:
		var face := 0
		var market := 0
		for title: String in Paper.Series.titles(series):
			var definition := Paper.Series.definition(title)
			face += int(definition.price)
			market += Paper.Trade.Market.current_quote(run, definition)
		var bag := wrapper(row, key, "Ticket vending machine")
		var mark := Cargo.market_value(run, bag, resolver)
		row.price = clampi(roundi(float(mark * face) / maxi(1, market)), 1, sticker)
	return row


static func wrapper(row: Dictionary, id: String, source: String) -> Dictionary:
	var bag := Paper.metadata(row.product, id, row.edition, row.series)
	bag.merge({"bagdef_id": BAGDEF, "vendor_key": id, "rng_seed": id, "source": source})
	return bag


static func refill(stock: Array, count: int, rng: RngStream, shipment: String, run: RunState = null) -> Array[int]:
	var loaded_slots: Array[int] = []
	for _ticket_index in range(clampi(count, 0, 2)):
		var eligible_indexes: Array[int] = []
		var total_weight := 0
		for index in range(stock.size()):
			var slot: Dictionary = stock[index]
			if int(slot.get("remaining", 0)) >= int(slot.get("capacity", 5)):
				continue
			eligible_indexes.append(index)
			total_weight += maxi(1, int(slot.get("stock_weight", 1)))
		if eligible_indexes.is_empty() or total_weight <= 0:
			break
		var pick := rng.randi_range(1, total_weight)
		var chosen_index := int(eligible_indexes.back())
		for index in eligible_indexes:
			pick -= maxi(1, int((stock[index] as Dictionary).get("stock_weight", 1)))
			if pick <= 0:
				chosen_index = index
				break
		var chosen: Dictionary = stock[chosen_index]
		if chosen.has("product"):
			chosen = product_slot(str(chosen.bay), shipment + "/" + str(chosen_index), run)
			chosen.remaining = 0
		chosen["remaining"] = int(chosen.get("remaining", 0)) + 1
		stock[chosen_index] = chosen
		loaded_slots.append(chosen_index)
	return loaded_slots
