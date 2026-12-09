extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Edition := preload("res://scripts/core/scratch_print_edition.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")

# These numeric codes are durable. Append new codes without renumbering existing prints.
const TITLES := {"two_fer": 0, "lucky_7s": 1, "tic_tac_gold": 2, "crossword_corner": 3,
	"bonus_bingo": 4, "high_roller_holdem": 5, "golden_vault": 6, "mile_marker": 7, "pit_stop_gold": 8, "neon_sevens": 9, "last_call": 10, "double_feature": 11}
const EDITIONS := {Edition.ORIGINAL: 0, Edition.NORMAL: 1, Edition.ALTERNATE: 2, Edition.FIRST: 3}
const PRODUCTS := {"pack": 0, "bundle": 1, "booster": 2}
const BAG_POOLS := [9000, 9001, 9002, 9003, 9004, 9010, 9011, 9012, 9013, 9014]


static func container_label(bag: Dictionary, resolver: CollectionItemResolver) -> String:
	var pool := resolver.bag_definition(int(bag.get("bagdef_id", 0)))
	var label: String = Paper.wrapper_name(bag) if bag.has("product") else str(bag.get("display_name", pool.get("display_name", "Collection bag")))
	if bag.get("product", "") in ["bundle", "booster"] and not pool.is_empty():
		return "%s · %s" % [label, pool.display_name]
	if bag.get("guaranteed_foil", false):
		return label + " · guaranteed foil"
	return label


static func ticket_types() -> Array:
	return Series.catalog()


static func ticket_definition(ticket: Dictionary) -> int:
	var title: String = ticket.get("type_id", "")
	var edition := Edition.of(ticket)
	if not TITLES.has(title) or not EDITIONS.has(edition):
		return 0
	return 120000 + 100 * int(TITLES[title]) + 2 * int(EDITIONS[edition]) + int(bool(ticket.get("foil", false)))


static func wrapper_definition(bag: Dictionary) -> int:
	var pool := int(bag.get("bagdef_id", 0))
	if not bag.has("product"):
		return pool
	var product: String = bag.product
	var edition := Edition.canonical(str(bag.get("edition", "")))
	if not PRODUCTS.has(product) or not EDITIONS.has(edition) or not BAG_POOLS.has(pool):
		return 0
	# Loose packs have identical ticket odds across item pools. Bundles and boxes
	# also contain a rolled item, so their collection/tier pool is part of the SKU.
	var pool_code := 0 if product == "pack" else BAG_POOLS.find(pool)
	var series := str(bag.get("series",Series.LEGACY))
	if series != Series.LEGACY and not Series.SETS.has(series): return 0
	var series_code := int(Series.SETS.get(series,{}).get("code",0))
	return 130000 + 10000 * series_code + 1000 * int(PRODUCTS[product]) + 32 * pool_code + 2 * int(EDITIONS[edition]) + int(bool(bag.get("guaranteed_foil", false)))


static func instance_key(profile: String, id: Variant, paper: bool = false) -> String:
	return "%s/%s/%s" % [profile, "print" if paper else "asset", str(id)]


static func record(profile: String, kind: String, asset: Dictionary, custody: String) -> Dictionary:
	var paper := kind == "ticket"
	var definition := ticket_definition(asset) if paper else wrapper_definition(asset) if kind == "container" else int(asset.get("itemdef_id", 0))
	var key := instance_key(profile, asset.get("copy_id", "") if paper else asset.get("instance_id", 0), paper)
	if kind=="container" and asset.has("vendor_key"): key=instance_key(profile,asset.vendor_key)
	if kind == "item" and asset.has("wrapper_item_key"): key = instance_key(profile,asset.wrapper_item_key)
	var props := {}
	for field in ["series", "collection", "type_id", "serial", "foil", "misprint", "guaranteed_foil", "seal_broken", "potency", "condition", "resonance", "usage", "paid"]:
		if asset.has(field):
			props[field] = asset[field]
	if asset.has("edition"):
		props["edition"] = Edition.of(asset)
	if paper:
		props["paper_condition"] = preload("res://scripts/core/scratch_ticket_trade.gd").condition(asset)
	var parent := str(asset.get("source_vendor_key",asset.get("source_bag_instance_id","")))
	return {"asset_id": key, "itemdefid": definition, "kind": kind, "custody": custody,
		"quantity": 1, "authority": "local", "parent_asset_id": instance_key(profile, parent) if not parent.is_empty() and parent!="0" else "",
		"properties": props}


static func itemdefs(resolver: CollectionItemResolver, ticket_types: Array) -> Array:
	var rows: Array = []
	for group: Array in [resolver.item_definitions(), resolver.bag_item_definitions()]:
		for definition: Dictionary in group:
			rows.append(_definition(int(definition.itemdef_id), str(definition.display_name)))
	for title: Dictionary in ticket_types:
		for edition: String in EDITIONS:
			for foil in [false, true]:
				var id := ticket_definition({"type_id": title.id, "edition": edition, "foil": foil})
				if id > 0:
					rows.append(_definition(id, "%s %s%s" % [edition, title.display_name, " Foil" if foil else ""]))
	for series: String in [Series.LEGACY] + Series.SETS.keys():
		var prefix := "" if series == Series.LEGACY else Series.name_of(series) + " · "
		for product: String in PRODUCTS:
			for pool: int in ([9000] if product == "pack" else BAG_POOLS):
				for edition: String in Edition.CURRENT:
					for guarantee in ([false, true] if product == "pack" else [false]):
						var id := wrapper_definition({"series":series, "bagdef_id": pool, "product": product, "edition": edition, "guaranteed_foil": guarantee})
						var label := str({"pack": "ticket pack", "bundle": "pack bundle", "booster": "booster box"}[product])
						var contents := " · " + str(resolver.bag_definition(pool).get("display_name", "")) if product != "pack" else ""
						rows.append(_definition(id, prefix + "%s %s%s%s" % [edition, label, " (guaranteed foil)" if guarantee else "", contents]))
	return rows


static func _definition(id: int, label: String) -> Dictionary:
	return {"itemdefid": id, "type": "item", "name": label, "tradable": false, "marketable": false, "auto_stack": false}
