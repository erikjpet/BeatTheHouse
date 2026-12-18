extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Market := preload("res://scripts/core/run_solver/sealed_scratch_objective.gd")
const MILESTONE := "chaser.find"


static func compatible(wrapper: Dictionary, target: Dictionary) -> bool:
	var series := str(wrapper.get("series", Paper.Series.LEGACY))
	return target.get("type_id") in Paper.Series.titles(series) \
		and Paper.Edition.of(wrapper) == target.get("edition") \
		and Paper.PRODUCTS.has(wrapper.get("product", ""))


static func available(wrapper: Dictionary, target: Dictionary) -> bool:
	return compatible(wrapper, target) and not bool(wrapper.get("seal_broken", false))


static func rotate(wrapper: Dictionary, target: Dictionary) -> bool:
	return target.get("edition") != Paper.Edition.ORIGINAL and wrapper.get("series") == target.get("series") \
		and Paper.PRODUCTS.has(wrapper.get("product", "")) and not bool(wrapper.get("seal_broken", false))


static func seek(view: Dictionary, market: Dictionary, memory: Dictionary, rules: Dictionary, load_piece: Callable) -> Dictionary:
	var target: Dictionary = market["target"]
	var wrappers: Array = market.get("held", []).filter(compatible.bind(target))
	if not wrappers.is_empty():
		# Open matching child packs first. A booster or bundle supplies more packs
		# only when the opened ones missed the selected print.
		var pack_index := wrappers.find_custom(func(wrapper: Dictionary) -> bool: return wrapper.get("product") == "pack")
		if bool(target.get("foil", false)):
			var foil_pack := wrappers.find_custom(func(wrapper: Dictionary) -> bool:
				return wrapper.get("product") == "pack" and bool(wrapper.get("guaranteed_foil", false)))
			if foil_pack >= 0:
				pack_index = foil_pack
		var wrapper: Dictionary = wrappers[maxi(pack_index, 0)]
		var intent := "chase_open_pack" if wrapper.get("product") == "pack" else "chase_open_box"
		return Decision.make("", intent, str(wrapper.get("id", "")), {"item": wrapper["label"]}, MILESTONE)
	if target.get("edition") == Paper.Edition.ORIGINAL:
		return Decision.make("", "chase_legacy", "", {}, MILESTONE)
	var offers: Array = market.get("offers", [])
	var stocked_formats := {}
	for offer: Dictionary in offers:
		if rotate(offer, target):
			stocked_formats[offer["product"]] = true
	var stock := market.merged({"vince_lots_full": stocked_formats.size() == Paper.PRODUCTS.size()}, true)
	return Market.seek(view, stock, memory, rules, load_piece, available.bind(target), rotate.bind(target), MILESTONE)
