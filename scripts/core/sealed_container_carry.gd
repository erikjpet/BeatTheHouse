extends RefCounted

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const CARGO := "sealed_container_cargo"
const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const OPENED := "opened_ticket_wrappers"
const LOANS := "sealed_container_loans"


static func check_out(service: MetaCollectionService, run: RunState, capacity: int) -> void:
	var shelf := service.ticket_shelf()
	run.broken_wrapper_seals = shelf.broken_seals
	var cargo := {}
	var loans := []
	for entry in shelf.container_packed.duplicate():
		if loans.size() >= capacity:
			break
		var id := str(entry)
		var bag := service.sealed_container(int(id))
		if bag.is_empty() or shelf.container_leases.has(id):
			continue
		# The one profile record owns the sealed contents. The run holds its receipt.
		shelf.container_leases[id] = run.narrative_flags.scratch_run_token
		shelf.container_packed.erase(entry)
		cargo[id] = {"instance_id": int(id), "seal_broken":bag.get("seal_broken",false), "display_name": bag.get("display_name", "Collection bag"),
			"series":bag.get("series",Paper.Series.LEGACY), "edition":bag.get("edition",""),
			"bagdef_id": bag.bagdef_id, "product": bag.get("product", ""), "guaranteed_foil": bag.get("guaranteed_foil", false)}
		if bag.has("purchase_cash"): cargo[id].purchase_cash = bag.purchase_cash
		if bag.has("collation"): cargo[id].collation = bag.collation
		cargo[id].market_lot = Market.Factors.lot_id(bag)
		if bag.get("bundle_pack", false): cargo[id].bundle_pack = true
		loans.append(id)
	run.narrative_flags[CARGO] = cargo
	run.narrative_flags[LOANS] = loans


static func carried_wrapper(service: MetaCollectionService, run: RunState, id: String) -> Dictionary:
	var cargo: Dictionary = run.narrative_flags.get(CARGO,{})
	var bag: Dictionary = cargo.get(id,{})
	if bag.is_empty(): return {}
	var shelf := service.ticket_shelf()
	if str(bag.get("vendor_key","")) == id:
		Paper.refresh_legacy(bag)
		return {} if shelf.container_returns.has(id) else bag
	var token: String = run.narrative_flags.get("scratch_run_token","")
	if token.is_empty() or shelf.container_leases.get(id,"") != token: return {}
	return service.sealed_container(int(id))


static func open_product(service: MetaCollectionService, run: RunState, id: String, resolver: CollectionItemResolver) -> Dictionary:
	var bag := carried_wrapper(service,run,id)
	if run.is_terminal() or not Paper.PRODUCTS.has(bag.get("product","")):
		return {"ok":false,"message":"That wrapper is unavailable."}
	var cargo: Dictionary = run.narrative_flags[CARGO]
	var result := {"ok":true,"tickets":[],"packs":[]}
	if bag.product == "pack":
		var tickets := Paper.mint_pack(bag)
		if tickets.size() != Paper.Series.PACK_SIZE: return {"ok":false,"message":"The ticket edition is unavailable."}
		for ticket: Dictionary in tickets: Trade.pocket(run,ticket)
		result.tickets = tickets
		result.message = "Opened two untouched tickets."
	else:
		var contents := Paper.roll_contents(bag,resolver,RngStream.new(),true)
		if contents.is_empty(): return {"ok":false,"message":"The box edition is unavailable."}
		var bonus: Dictionary = contents.item
		var gear := resolver.resolve_run_item(bonus)
		gear.id = "wrapped/"+str(bonus.wrapper_item_key)
		gear.wrapper_collectible = bonus
		run.inventory.append(gear)
		run.invalidate_inventory_effect_cache()
		for child: Dictionary in contents.packs:
			cargo[child.vendor_key] = child
		result.run_item = gear
		result.definition = contents.definition
		result.packs = contents.packs
		result.message = "%s and %d sealed packs." % [gear.display_name,contents.packs.size()]
	cargo.erase(id)
	if bag.get("vendor_key","") == id:
		var opened: Dictionary = run.narrative_flags.get(OPENED,{})
		opened[id] = true
		run.narrative_flags[OPENED] = opened
	return result


static func reconcile(service: MetaCollectionService, run: RunState) -> bool:
	var shelf := service.ticket_shelf()
	run.broken_wrapper_seals = shelf.broken_seals
	var token: String = run.narrative_flags.scratch_run_token
	var changed := false
	var cargo: Dictionary = run.narrative_flags.get(CARGO, {})
	for key in cargo.keys():
		if cargo[key].has("vendor_key") and shelf.container_returns.has(str(key)):
			cargo.erase(key)
			changed = true
	var removed_gear := false
	for gear in run.inventory.duplicate():
		if gear is Dictionary and gear.has("wrapper_collectible") and shelf.container_returns.has(gear.wrapper_collectible.wrapper_item_key):
			run.inventory.erase(gear)
			removed_gear = true
	if removed_gear:
		run.invalidate_inventory_effect_cache()
		changed = true
	for id: String in run.narrative_flags.get(LOANS, []):
		if cargo.has(id) and service.sealed_container(int(id)).get("seal_broken",false) and not cargo[id].get("seal_broken",false):
			cargo[id].seal_broken = true
			changed = true
		if shelf.container_leases.get(id, "") == token:
			continue
		if shelf.container_returns.has(token + "/" + id) or shelf.container_leases.has(id) or service.sealed_container(int(id)).is_empty():
			cargo.erase(id)
			continue
		shelf.container_leases[id] = token
		shelf.container_packed.erase(id)
		changed = true
	return changed


static func settle(service: MetaCollectionService, run: RunState) -> bool:
	var shelf := service.ticket_shelf()
	var cargo: Dictionary = run.narrative_flags.get(CARGO, {})
	var token := str(run.narrative_flags.get("scratch_run_token", ""))
	var changed := false
	for id in run.narrative_flags.get(OPENED,{}):
		if not shelf.container_returns.has(id):
			shelf.container_returns[id] = true
			changed = true
	if run.run_status == RunState.RUN_STATUS_ENDED:
		for gear in run.inventory:
			if not gear is Dictionary or not gear.has("wrapper_collectible"): continue
			var bonus: Dictionary = gear.wrapper_collectible
			var key := str(bonus.wrapper_item_key)
			if shelf.container_returns.has(key): continue
			if not service.grant_instance(bonus).is_empty():
				shelf.container_returns[key] = true
				changed = true
		for id in cargo:
			var box: Dictionary = cargo[id]
			if str(box.get("vendor_key",""))!=str(id) or shelf.container_returns.has(str(id)): continue
			var grant := service.grant_bag(int(box.bagdef_id),str(box.rng_seed),box)
			if not grant.is_empty():
				shelf.container_returns[str(id)] = true
				changed = true
	for id: String in run.narrative_flags.get(LOANS, []):
		if shelf.container_leases.get(id, "") != token:
			continue
		if not cargo.has(id):
			service._remove_bag(int(id))
		shelf.container_returns[token + "/" + id] = true
		shelf.container_leases.erase(id)
		changed = true
	return changed


static func seal_broken(run: RunState, bag: Dictionary) -> bool:
	return bag.get("seal_broken",false) or run.broken_wrapper_seals.has(Paper.wrapper_key(bag))


static func market_value(run: RunState, bag: Dictionary, resolver: CollectionItemResolver, minute: int = -1) -> int:
	minute = Market.elapsed_minutes(run) if minute < 0 else mini(minute,Market.elapsed_minutes(run))
	var pool := resolver.bag_definition(int(bag.bagdef_id))
	if pool.is_empty(): return 0
	var grade := CollectionItemResolver.TIERS.find(str(pool.tier))
	var collectible := 6 * (1 << maxi(0, grade))
	var format := str(bag.get("product",""))
	if format.is_empty(): return collectible
	if not Paper.PRODUCTS.has(format): return 0
	var spot := _wrapper_spot(run,bag,minute,collectible)
	var start := int(run.narrative_flags.get(Market.Factors.APPRECIATION_START,-1))
	if format == "booster" and start >= 0 and minute > start:
		var opening := _wrapper_spot(run,bag,start,collectible)
		if Market.Exchange.slow_at(run, minute):
			var handover := int(run.narrative_flags[Market.Exchange.SLOW_START])
			var base := opening
			if handover > start:
				base = _wrapper_spot(run,bag,handover,collectible)
				opening = _box_mark(opening,base)
			# A sealed box follows one quarter of its basket's moves while the
			# full daily premium accrues to its whole opening value.
			spot = opening * lerpf(1.0, spot / base, 0.25)
		else:
			spot = _box_mark(opening,spot)
	return maxi(1,roundi(spot * Market.Factors.run_premium(run,minute)))


static func _box_mark(opening: float, spot: float) -> float:
	# Compare ratios so a doubling and a halving count as equally severe shocks.
	# A sealed box passes through little ordinary volatility, but a severe
	# dislocation in its contents and packaging can overwhelm its daily gain.
	var skew := 1.0 - minf(opening,spot) / maxf(opening,spot)
	var exposure := lerpf(0.025,0.45,smoothstep(0.60,0.95,skew))
	return lerpf(opening,spot,exposure)


static func _wrapper_spot(run: RunState, bag: Dictionary, minute: int, collectible: int) -> float:
	var paper := 0
	var titles := Paper.Series.titles(str(bag.get("series",Paper.Series.LEGACY)))
	for title: String in titles:
		var definition := Paper.Series.definition(title)
		# Apply run appreciation once to the whole package, including its collectible.
		paper += Market.quote_at(run, definition, minute, false)
	var average_print := float(paper) / maxi(1,titles.size())
	var foil_premium := average_print * (Market.FOIL_MULTIPLIER-1.0) * Market.Factors.level(run,"foil",minute)
	var pack := Paper.Series.PACK_SIZE * (average_print + foil_premium / Paper.NATURAL_FOIL_ODDS)
	var guarantee := foil_premium * (1.0-1.0/Paper.NATURAL_FOIL_ODDS)
	if Paper.has_bundle_draw(bag) or bag.get("bundle_pack", false):
		pack += Paper.Series.PACK_SIZE * guarantee / Paper.ALL_FOIL_PACK_ODDS
	var contents := pack + (guarantee if bag.get("guaranteed_foil",false) else 0.0)
	if bag.product != "pack":
		var count := int(Paper.PRODUCTS[bag.product].packs)
		contents = count*pack + collectible + (guarantee if bag.product=="booster" else 0.0)
	return contents * Market.Factors.wrapper_multiplier(run,bag,minute)


static func bid(run: RunState, bag: Dictionary, _definitions: Array, resolver: CollectionItemResolver, minute: int = -1) -> int:
	if seal_broken(run,bag): return 0
	var value := market_value(run,bag,resolver,minute)
	# Ordinary collection bags have a fixed consignment value.
	if not Paper.PRODUCTS.has(bag.get("product","")) or value <= 0: return value
	return Trade.Terms.dealer_bid(run, value, minute, true)


static func sell(run: RunState, id: String, displayed: int, period: int, definitions: Array, resolver: CollectionItemResolver) -> String:
	if run.is_terminal() or run.current_environment.get("archetype_id") != "small_underground_casino" or run.current_environment.get("current_layer_id") != "club":
		return "Bring the container to the Punchline Swap Table."
	if Trade.Terms.trip(run)>=0: return "Vince has stepped out."
	var desk := Trade.set_for(run)
	var cargo: Dictionary = run.narrative_flags.get(CARGO, {})
	if not cargo.has(id) or period != int(desk.period) or desk.used.has("sealed"):
		return "That sealed order is closed."
	var price := Trade.Terms.price(run,id,"Cargo",period,bid(run,cargo[id],definitions,resolver))
	if price <= 0 or displayed != price:
		return "The sealed bid has changed."
	var paid := int(cargo[id].get("purchase_cash", -1))
	cargo.erase(id)
	desk.used["sealed"] = 1
	run.change_bankroll(price)
	return "Sold sealed for $%d." % price + Trade.resale_math(run, paid, price)
