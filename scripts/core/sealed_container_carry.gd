extends RefCounted

const Market := preload("res://scripts/core/scratch_ticket_market.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const CARGO := "sealed_container_cargo"
const LOANS := "sealed_container_loans"


static func check_out(service: MetaCollectionService, run: RunState, capacity: int) -> void:
	var shelf := service.ticket_shelf()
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
		cargo[id] = {"instance_id": int(id), "display_name": bag.get("display_name", "Collection bag"),
			"bagdef_id": bag.bagdef_id, "product": bag.get("product", ""), "guaranteed_foil": bag.get("guaranteed_foil", false)}
		loans.append(id)
	run.narrative_flags[CARGO] = cargo
	run.narrative_flags[LOANS] = loans


static func reconcile(service: MetaCollectionService, run: RunState) -> bool:
	var shelf := service.ticket_shelf()
	var token: String = run.narrative_flags.scratch_run_token
	var changed := false
	var cargo: Dictionary = run.narrative_flags.get(CARGO, {})
	for key in cargo.keys():
		if cargo[key].has("vendor_key") and shelf.container_returns.has(str(key)):
			cargo.erase(key)
			changed = true
	for id: String in run.narrative_flags.get(LOANS, []):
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
	if run.run_status == RunState.RUN_STATUS_ENDED:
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


static func bid(run: RunState, bag: Dictionary, definitions: Array, resolver: CollectionItemResolver, minute: int = -1) -> int:
	var paper := 0
	for definition: Dictionary in definitions:
		if str(definition.id) in Trade.TITLES:
			paper += Market.quote_at(run, definition, minute if minute >= 0 else Market.elapsed_minutes(run))
	var pack := maxi(1, roundi(3.0 * paper / Trade.TITLES.size()))
	var pool := resolver.bag_definition(int(bag.bagdef_id))
	if pool.is_empty():
		return 0
	var grade := CollectionItemResolver.TIERS.find(str(pool.tier))
	var item := 6 * (1 << maxi(0, grade))
	match str(bag.get("product", "")):
		"pack": return pack + (2 if bag.get("guaranteed_foil", false) else 0)
		"bundle": return 2 * pack + item
		"booster": return 4 * pack + item + 2
		"": return item
	return 0


static func sell(run: RunState, id: String, displayed: int, period: int, definitions: Array, resolver: CollectionItemResolver) -> String:
	if run.is_terminal() or run.current_environment.get("archetype_id") != "small_underground_casino" or run.current_environment.get("current_layer_id") != "club":
		return "Bring the container to the Punchline Swap Table."
	if Trade.Terms.trip(run)>=0: return "Vince has stepped out."
	var desk := Trade.set_for(run)
	var cargo: Dictionary = run.narrative_flags.get(CARGO, {})
	if not cargo.has(id) or period != int(desk.period) or desk.used.has("sealed"):
		return "That sealed order is closed."
	var price := bid(run, cargo[id], definitions, resolver)
	if price <= 0 or displayed != price:
		return "The sealed bid has changed."
	cargo.erase(id)
	desk.used["sealed"] = 1
	run.change_bankroll(price)
	return "Sold sealed for $%d." % price
