extends RefCounted

const ROLL_PATH := "res://scripts/core/tickets/scratch_ticket_roll.gd"
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const INDEPENDENT_DRAWS := 2
const BUNDLE_FOIL_DRAW := 3
const COLLATION := BUNDLE_FOIL_DRAW
const ALL_FOIL_PACK_ODDS := 15
const NATURAL_FOIL_ODDS := 40
const FRAME_CAPACITY := 6
const DOLLARS_PER_GOLD := 25
const MAX_GOLD_PER_TICKET := 500
const PACK_PRICES := {"roadside": 4, "neon": 7, "sunday": 14}
# The included collectible averages about 58 gold at the counter.
const BOX_ITEM_PRICE := 64
const WRAPPER_BAGDEF_ID := 9000
const PRODUCTS := {
	"pack": {"name": "Ticket pack", "contents": "2 untouched tickets", "packs": 0},
	"bundle": {"name": "Pack bundle", "contents": "2 sealed packs + 1 rolled item", "packs": 2},
	"booster": {"name": "Booster box", "contents": "4 sealed packs + 1 rolled item · 1 guaranteed foil", "packs": 4},
}


static func product_price(product: String, series: String) -> int:
	var pack_price := int(PACK_PRICES.get(series, PACK_PRICES.roadside))
	if product == "pack": return pack_price
	return int(PRODUCTS[product].packs) * pack_price + BOX_ITEM_PRICE


static func normalized(value: Variant) -> Dictionary:
	var shelf: Dictionary = value if value is Dictionary else {}
	for key in ["copies", "hand_tickets", "hand_wrappers", "leases", "receipts", "discoveries", "reward_receipts", "discovered_assets", "stocked_runs", "carry_rewards", "container_leases", "container_returns", "broken_seals", "binder_slots", "claimed_pages", "trophies"]:
		if not shelf.get(key) is Dictionary:
			shelf[key] = {}
	if str(shelf.get("profile_namespace", "")).is_empty():
		shelf["profile_namespace"] = Crypto.new().generate_random_bytes(16).hex_encode()
	for key in ["frames", "packed", "container_packed"]:
		if not shelf.get(key) is Array:
			shelf[key] = []
	if not shelf.get("sal") is Dictionary:
		shelf.sal = {}
	shelf["chase_print"] = chase_print(shelf.get("chase_print", {}))
	if not shelf.get("series_stock", false):
		for series: String in Series.SETS:
			for product: String in PRODUCTS:
				var initial := 2 if product == "pack" else 1
				if series == "roadside": initial = maxi(0, int(shelf.sal.get(product,initial)))
				shelf.sal[series + "/" + product] = initial
		for product in PRODUCTS: shelf.sal.erase(product)
		shelf.series_stock = true
	for ticket: Dictionary in shelf.copies.values():
		Trade.Market.apply_foil_prize(ticket)
		if ticket.has("type_id"):
			shelf.discoveries[Trade.variant_key(ticket)] = true
		if ticket.has("foil_mask_deflate"):
			var packed := Marshalls.base64_to_raw(str(ticket.foil_mask_deflate))
			var expected := int(ticket.get("foil_mask_size", 0))
			if expected > 0 and expected <= 49152:
				var bytes := packed.decompress(expected, FileAccess.COMPRESSION_DEFLATE)
				if bytes.size() == expected:
					ticket["latex_mask"] = Array(bytes)
					ticket.erase("foil_mask_deflate")
					ticket.erase("foil_mask_size")
	for field in ["frames", "packed"]:
		for id in shelf[field].duplicate():
			if shelf.copies.has(id) and marked(shelf.copies[id]):
				shelf[field].erase(id)
	for id in shelf.hand_tickets.keys():
		if not available_for_home_hand(shelf, id):
			shelf.hand_tickets.erase(id)
	return shelf


static func available_for_home_hand(shelf: Dictionary, id: String) -> bool:
	var ticket: Dictionary = shelf.copies.get(id, {})
	return not ticket.is_empty() and not ticket.get("settled", false) and not ticket.get("paid", false) \
		and not shelf.leases.has(id) and id not in shelf.packed and id not in shelf.frames and id not in shelf.binder_slots.values()


static func marked(ticket: Dictionary) -> bool:
	return Trade.condition(ticket) != "Untouched"


static func slot_state(shelf: Dictionary, key: String) -> String:
	var id: String = shelf.binder_slots.get(key, "")
	if shelf.copies.has(id):
		return "Scratched" if marked(shelf.copies[id]) else "Unscratched"
	return "Seen" if shelf.discoveries.has(key) else "Unknown"


static func set_for_print(ticket: Dictionary) -> String:
	return Trade.Market.Factors.set_of(str(ticket.get("type_id", "")))


# Coating samples are numbers. A separate array isolates the next stroke
# without recursively copying every sample. Keep all other fields private.
static func detached_print(ticket: Dictionary) -> Dictionary:
	var mask: Variant = ticket.get("latex_mask")
	if not mask is Array or mask.is_empty():
		return ticket.duplicate(true)
	var copy := ticket.merged({"latex_mask": []}, true).duplicate(true)
	copy.latex_mask = mask.duplicate(false)
	return copy


static func for_storage(shelf: Dictionary) -> Dictionary:
	var saved := shelf.duplicate(false)
	var copies: Dictionary = shelf.copies.duplicate(false)
	for id in copies:
		var ticket: Dictionary = copies[id]
		var mask: Array = ticket.get("latex_mask", [])
		if mask.is_empty() or mask.size() > 49152:
			continue
		var compact := ticket.duplicate(false)
		compact.erase("latex_mask")
		compact["foil_mask_size"] = mask.size()
		compact["foil_mask_deflate"] = Marshalls.raw_to_base64(PackedByteArray(mask).compress(FileAccess.COMPRESSION_DEFLATE))
		copies[id] = compact
	saved.copies = copies
	return saved


static func metadata(product: String, seed_text: String, edition: String = "", series: String = "", collation: int = COLLATION) -> Dictionary:
	if series.is_empty():
		series = Series.SETS.keys()[RunState.text_to_seed(seed_text + "/series") % Series.SETS.size()]
	if edition.is_empty():
		edition = Edition.for_seed(seed_text)
	var bag := {"product":product, "collation":collation, "series":series, "edition":Edition.canonical(edition), "contents":PRODUCTS[product].contents}
	bag.display_name = wrapper_name(bag)
	return bag


static func stock_wrapper(product: String, id: String, edition: String, series: String, source: String) -> Dictionary:
	var bag := metadata(product, id, edition, series)
	bag.merge({"bagdef_id": WRAPPER_BAGDEF_ID, "vendor_key": id, "rng_seed": id, "source": source})
	return bag


static func wrapper_name(bag: Dictionary) -> String:
	var product := str(bag.get("product",""))
	if not PRODUCTS.has(product):
		return str(bag.get("display_name", "Collection bag"))
	var name := "%s %s" % [Edition.of(bag), PRODUCTS[product].name.to_lower()]
	var series := str(bag.get("series", Series.LEGACY))
	return name if series == Series.LEGACY else "%s · %s" % [Series.name_of(series), name]


static func seal_condition(bag: Dictionary, broken: bool) -> String:
	if not broken: return "Sealed"
	return "Tampered with" if bag.get("product","")=="pack" else "Broken seal"


static func contents_label(bag: Dictionary) -> String:
	var kind := str(bag.get("product",""))
	if not PRODUCTS.has(kind): return "One mystery collectible"
	var packs := int(PRODUCTS[kind].packs)
	var label := "%d untouched tickets" % Series.PACK_SIZE
	if packs > 0:
		label = "%d sealed packs (%d tickets total) + 1 mystery collectible" % [packs,packs*Series.PACK_SIZE]
	if kind == "booster" or bag.get("guaranteed_foil",false): label += " · 1 guaranteed foil"
	return label


static func lineup(series: String) -> String:
	var names := PackedStringArray()
	for title: String in Series.titles(series):
		names.append(str(Series.definition(title).display_name))
	return ", ".join(names)


static func refresh_legacy(bag: Dictionary) -> void:
	if PRODUCTS.has(bag.get("product","")) and not bag.has("series"):
		bag.merge(metadata(bag.product, str(bag.get("rng_seed","")), str(bag.get("edition","Original")), Series.LEGACY, int(bag.get("collation",1))),true)
		if bag.get("guaranteed_foil",false): bag.contents += " · 1 guaranteed foil"


static func merge_discoveries(shelf: Dictionary, run: RunState, new_prints: Array = []) -> bool:
	var changed := false
	for key in run.narrative_flags.get("scratch_owned_prints", {}):
		if not shelf.discoveries.get(key, false):
			shelf.discoveries[key] = true
			var print_data: Variant = run.narrative_flags.scratch_owned_prints[key]
			if print_data is Dictionary: new_prints.append(print_data)
			changed = true
	return changed


static func remember(shelf: Dictionary, id: String, ticket: Dictionary) -> void:
	shelf.copies[id] = ticket.duplicate(true)
	shelf.discoveries[Trade.variant_key(ticket)] = true


static func loose_count(shelf: Dictionary) -> int:
	return shelf.copies.size() - shelf.binder_slots.size()


static func filed_ids(shelf: Dictionary) -> Dictionary:
	var filed := {}
	for id in shelf.binder_slots.values():
		filed[id] = true
	return filed


# Packed tickets stay visible in the box but cannot be filed or cleared.
static func shelf_ids(shelf: Dictionary, include_packed := false) -> Array:
	var filed := filed_ids(shelf)
	var ids := []
	for id in shelf.copies:
		if shelf.hand_tickets.has(id) or filed.has(id) or id in shelf.frames or shelf.leases.has(id): continue
		if include_packed or id not in shelf.packed:
			ids.append(id)
	return ids


static func box_contents(shelf: Dictionary) -> Dictionary:
	var contents := {"untouched": [], "to_file": []}
	for id in shelf_ids(shelf, true):
		if marked(shelf.copies[id]):
			contents.to_file.append(id)
		else:
			contents.untouched.append(id)
	return contents


static func box_ids(shelf: Dictionary, awaiting_filing := false) -> Array:
	var contents := box_contents(shelf)
	return contents.to_file if awaiting_filing else contents.untouched


static func progress(shelf: Dictionary, series: String) -> Vector2i:
	var count := Vector2i.ZERO
	for title in Series.titles(series):
		for edition in Trade.EDITIONS:
			for foil in [false, true]:
				count.y += 1
				if shelf.binder_slots.has(slot_key(title, edition, foil)): count.x += 1
	return count


static func location(shelf: Dictionary, id: String, filed: Dictionary = filed_ids(shelf)) -> String:
	if shelf.leases.has(id): return "Out on tonight’s run"
	if shelf.hand_tickets.has(id): return "Hand"
	if shelf.frames.has(id): return "Frame"
	if shelf.packed.has(id): return "Packed"
	if filed.has(id): return "Binder"
	return "Box" if marked(shelf.copies[id]) else "Shelf"


static func page_bonus(foil: bool) -> int:
	return 22 if foil else 8


static func page_key(series: String, edition: String, foil: bool) -> String:
	return "%s/%s/%s" % [series, Edition.saved_name(edition), foil]


static func slot_key(title: String, edition: String, foil: bool) -> String:
	return Trade.variant_key({"type_id": title, "edition": edition, "foil": foil})


static func chase_print(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var series := str(value.get("series", ""))
	var title := str(value.get("type_id", ""))
	var edition := Edition.canonical(str(value.get("edition", "")))
	if not Series.SETS.has(series) or title not in Series.titles(series) or edition not in Edition.CURRENT + [Edition.ORIGINAL]:
		return {}
	var foil := bool(value.get("foil", false))
	return {"series": series, "type_id": title, "edition": edition, "foil": foil,
		"slot": slot_key(title, edition, foil)}


static func wrapper_key(bag: Dictionary) -> String:
	return str(bag.get("vendor_key",bag.get("instance_id","")))


static func roll_instance(bag: Dictionary) -> int:
	return int(bag.get("roll_instance", bag.get("instance_id", 0)))


static func roll_contents(bag: Dictionary, resolver: CollectionItemResolver, rng: RngStream, in_run: bool = false) -> Dictionary:
	var options := resolver.bag_item_options_for_bag(int(bag.bagdef_id))
	if options.is_empty(): return {}
	var seed := str(bag.get("rng_seed","meta"))
	var number := roll_instance(bag)
	var seed_text := "%s/%d" % [seed,number]
	var count := int(PRODUCTS.get(bag.get("product",""),{}).get("packs",0))
	if count > 0: rng.configure(RunState.text_to_seed("wrapped-item/"+seed_text))
	var definition: Dictionary = options[rng.randi_range(0,options.size()-1)]
	var reveal_seed := "%s|bag:%d|itemdef:%d|state:%d" % [seed,number,definition.itemdef_id,rng.state_value]
	var rolled := resolver.roll_instance(int(definition.itemdef_id),reveal_seed)
	rolled.merge({"source":bag.get("source","bag"),"source_id":bag.get("source_id",""),
		"source_bag_instance_id":int(bag.get("instance_id",0)),"source_rng_seed":seed},true)
	if bag.has("vendor_key"): rolled.source_vendor_key = bag.vendor_key
	var parent := str(bag.get("vendor_key",bag.get("instance_id",0)))
	var stable_keys := in_run or bag.has("vendor_key") or bag.has("instance_id")
	if count > 0 and stable_keys: rolled.wrapper_item_key = parent+"/item"
	return {"definition":definition,"item":rolled,"packs":_child_packs(bag,seed,seed_text,count,parent,stable_keys)}


static func _child_packs(bag: Dictionary, seed: String, seed_text: String, count: int, parent: String, stable_keys: bool) -> Array:
	var children := []
	for i in count:
		var key := "%s/pack%d" % [seed_text,i]
		var child := metadata("pack",key,bag.edition,bag.get("series",Series.LEGACY),int(bag.get("collation",1)))
		child.merge({"rng_seed":key,"bagdef_id":bag.bagdef_id,"source":wrapper_name(bag),
			"source_bag_instance_id":int(bag.get("instance_id",0)),
			"opening_seed":"%s/pack%d" % [bag.get("opening_seed",seed_text),i]})
		if stable_keys:
			child.vendor_key = "%s/pack/%d" % [parent,i]
			child.roll_instance = 0
		if bag.has("vendor_key"): child.source_vendor_key = bag.vendor_key
		if has_bundle_draw(bag): child.bundle_pack = true
		child.guaranteed_foil = bag.product == "booster" and i == RunState.text_to_seed(str(seed)+"/foil") % count
		if child.guaranteed_foil: child.contents += " · 1 guaranteed foil"
		children.append(child)
	return children


static func has_bundle_draw(bag: Dictionary) -> bool:
	return bag.get("product", "") == "bundle" and int(bag.get("collation", 1)) >= BUNDLE_FOIL_DRAW


static func is_all_foil_pack(bag: Dictionary) -> bool:
	if not bag.get("bundle_pack", false): return false
	return _pack_draw(bag, _pack_roll_key(bag) + "/all-foil") % ALL_FOIL_PACK_ODDS == 0


static func sealed_foil_hint(bag: Dictionary) -> int:
	if has_bundle_draw(bag) or bag.get("bundle_pack", false): return 0
	return wrapper_foils(bag)


static func wrapper_foils(bag: Dictionary) -> int:
	if bag.product=="pack": return pack_foils(bag).count(true)
	var seed := str(bag.get("rng_seed","meta"))
	var count := int(PRODUCTS.get(bag.product,{}).get("packs",0))
	var children := _child_packs(bag,seed,"%s/%d" % [seed,roll_instance(bag)],count,"",false)
	var foils := 0
	for pack: Dictionary in children: foils += pack_foils(pack).count(true)
	return foils


static func _pack_roll_key(bag: Dictionary) -> String:
	return str(bag.get("opening_seed","%s/%d" % [bag.rng_seed,roll_instance(bag)]))


# Independent digest draws avoid the low-bit correlation between title and ink.
static func _pack_draw(bag: Dictionary, key: String) -> int:
	if int(bag.get("collation",1)) < INDEPENDENT_DRAWS: return RunState.text_to_seed(key)
	return key.sha256_text().left(8).hex_to_int()


# Reading the finish rolls does not generate prizes, claim tickets or advance RNG.
static func pack_foils(bag: Dictionary) -> Array[bool]:
	var key := _pack_roll_key(bag)
	var all_foil := is_all_foil_pack(bag)
	var guaranteed_index := _pack_draw(bag,key+"/foil") % Series.PACK_SIZE
	var flags: Array[bool] = []
	for i in Series.PACK_SIZE:
		var natural := _pack_draw(bag,"pack/%s/%d/ink" % [key,i]) % NATURAL_FOIL_ODDS == 0
		flags.append(all_foil or natural or (bag.get("guaranteed_foil",false) and i==guaranteed_index))
	return flags


# Sealed packs and both vendors print without a luck bonus or a playable mask.
static var _ticket_roll: Script


static func roll_collectible(definition: Dictionary, rng: RngStream, id: String) -> Dictionary:
	if _ticket_roll == null:
		_ticket_roll = load(ROLL_PATH)
	return _ticket_roll.roll(definition, rng, 0, id, false)


static func mint_pack(bag: Dictionary) -> Array:
	var series := str(bag.get("series",Series.LEGACY))
	var pool := Series.titles(series).duplicate()
	if pool.size() < Series.PACK_SIZE: return []
	var result := []
	var number := roll_instance(bag)
	var seed_key := "%s/%d" % [bag.rng_seed, number]
	var roll_key := _pack_roll_key(bag)
	var foils := pack_foils(bag)
	for i in Series.PACK_SIZE:
		var id := "pack/%s/%d" % [seed_key, i]
		var roll := "pack/%s/%d" % [roll_key, i]
		var index := _pack_draw(bag,roll + "/title") % pool.size()
		var definition := Series.definition(str(pool[index]))
		if series != Series.LEGACY: pool.remove_at(index)
		if definition.is_empty(): return []
		var rng := RngStream.new()
		rng.configure(RunState.text_to_seed(roll + "/prize"))
		var ticket := roll_collectible(definition, rng, id)
		ticket.merge({"copy_id": id, "edition": Edition.of(bag), "serial": 1 + (number if number > 0 else RunState.text_to_seed(seed_key) % 333) * 3 + i,
			"series": series, "collection": Series.name_of(series), "source": wrapper_name(bag), "source_bag_instance_id": int(bag.get("instance_id",0)), "foil": foils[i]}, true)
		if bag.has("vendor_key"): ticket.source_vendor_key = bag.vendor_key
		Trade.Market.apply_foil_prize(ticket)
		result.append(ticket)
	return result


static func gold_for_prize(prize: int) -> int:
	if prize <= 0:
		return 0
	if prize <= 5000:
		return 1 + (prize - 1) / DOLLARS_PER_GOLD
	if prize <= 15000:
		return 200 + (prize - 5000) / 200
	var dollars_above_royal := mini(prize, 100000) - 15000
	return 250 + dollars_above_royal * (MAX_GOLD_PER_TICKET - 250) / (100000 - 15000)


static func gold_prize_terms() -> String:
	return "Prizes through $5,000 pay 1 gold per $%d, rounded up. Larger wins pay up to %d gold per ticket." % [DOLLARS_PER_GOLD, MAX_GOLD_PER_TICKET]


static func gold_claims(shelf: Dictionary) -> Dictionary:
	var offers := {}
	for id: String in shelf.copies:
		var ticket: Dictionary = shelf.copies[id]
		if shelf.leases.has(id) or shelf.packed.has(id) or ticket.get("paid", false) or not ticket.get("settled", false):
			continue
		var gold := gold_for_prize(int(ticket.get("payout", 0)))
		if gold > 0:
			offers[id] = gold
	return offers


static func toggle(shelf: Dictionary, id: String, field: String, carry_capacity := 0) -> String:
	if shelf.binder_slots.values().has(id):
		return "Remove this print from its master binder first."
	if not shelf.copies.has(id) or shelf.leases.has(id) or field not in ["frames", "packed"]:
		return "That copy is away from home."
	if shelf.hand_tickets.has(id): return "Return this print to the ticket box first."
	var entries: Array = shelf[field]
	if entries.has(id):
		entries.erase(id)
		return "Removed from frame." if field == "frames" else "Unpacked."
	if marked(shelf.copies[id]): return "File scratched tickets in a master set or discard them."
	if entries.size() >= (FRAME_CAPACITY if field == "frames" else carry_capacity):
		return "All six mounts are occupied." if field == "frames" else "Your loadout is full."
	entries.append(id)
	shelf["packed" if field == "frames" else "frames"].erase(id)
	return "Framed." if field == "frames" else "Packed for the next run."


static func check_out(shelf: Dictionary, run: RunState, room: int) -> void:
	var token := str(run.narrative_flags.scratch_run_token)
	var loans := []
	for key in shelf.packed.duplicate():
		if loans.size() >= room:
			break
		if shelf.leases.has(key) or not shelf.copies.has(key) or shelf.binder_slots.values().has(key) or marked(shelf.copies[key]):
			continue
		Trade.pocket(run, shelf.copies[key].duplicate(true))
		shelf.leases[key] = token
		shelf.packed.erase(key)
		loans.append(key)
	run.narrative_flags["scratch_loans"] = loans


static func reconcile_loans(shelf: Dictionary, run: RunState) -> bool:
	var token := str(run.narrative_flags.get("scratch_run_token", ""))
	var filed: Dictionary = run.narrative_flags.get(Trade.Wallet.FILED, {})
	var changed := false
	for id in run.narrative_flags.get("scratch_loans", []):
		if shelf.leases.get(id, "") == token:
			continue
		var receipt := "%s/%s" % [token, id]
		if shelf.receipts.has(receipt) or shelf.leases.has(id) or not shelf.copies.has(id) or shelf.binder_slots.values().has(id):
			if not run.is_terminal():
				Trade.take(run, id)
			continue
		# Keep the ticket usable until the profile records the grant.
		var newer_payment: bool = shelf.copies[id].get("paid", false) and not filed.get(id, {}).get("paid", false)
		if shelf.packed.has(id) and not newer_payment and not marked(shelf.copies[id]):
			shelf.leases[id] = token
			shelf.packed.erase(id)
		else:
			shelf.receipts[receipt] = true
			Trade.take(run, id)
		changed = true
	return changed


static func remove_returned_copies(shelf: Dictionary, run: RunState) -> bool:
	if shelf.receipts.is_empty():
		return false
	var token := str(run.narrative_flags.get("scratch_run_token", run.seed_text))
	var returned: Dictionary = run.narrative_flags.get("scratch_returns", {})
	var changed := false
	var binder: Dictionary = run.narrative_flags.get(Trade.BINDER, {})
	for id in binder.keys():
		if shelf.receipts.has("%s/%s" % [token, id]) and shelf.copies.has(id):
			binder.erase(id)
			changed = true
	for id in Trade.owned(run):
		if not shelf.receipts.has("%s/%s" % [token, id]):
			continue
		var copy := Trade.take(run, id)
		if not copy.is_empty():
			returned[id] = Trade.label(copy)
			if Trade.condition(copy) == "No prize":
				Trade.take(run, id)
			changed = true
	if changed:
		run.narrative_flags["scratch_returns"] = returned
	return changed


static func settle(shelf: Dictionary, run: RunState) -> bool:
	var changed := false
	var owned := Trade.owned(run)
	for id in run.narrative_flags.get("scratch_loans", []):
		if shelf.leases.get(id, "") != run.narrative_flags.get("scratch_run_token", ""):
			continue
		if owned.has(id):
			remember(shelf, id, owned[id])
		else:
			shelf.copies.erase(id)
		shelf.leases.erase(id)
		shelf.receipts["%s/%s" % [run.narrative_flags.scratch_run_token, id]] = true
		changed = true
	return changed


static func extract(shelf: Dictionary, run: RunState, id: String, capacity: int) -> String:
	if run.run_status != RunState.RUN_STATUS_ENDED or not run.meta_collection_enabled_for_run():
		return "Take tickets home after a successful run."
	var receipt := "%s/%s" % [run.narrative_flags.get("scratch_run_token", run.seed_text), id]
	if shelf.receipts.has(receipt) or shelf.copies.has(id):
		return "This copy has already returned home."
	if loose_count(shelf) >= capacity:
		return "The Ticket Shelf is full."
	var ticket: Dictionary = Trade.owned(run).get(id, {})
	if ticket.is_empty():
		return "That copy has changed hands."
	remember(shelf, id, Trade.identify(run, ticket))
	shelf.receipts[receipt] = true
	return "Choose File or Discard at the Ticket Shelf." if marked(ticket) else "On your Ticket Shelf."
