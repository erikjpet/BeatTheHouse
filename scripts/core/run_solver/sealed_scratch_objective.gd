extends RefCounted

const Decision := preload("res://scripts/core/run_solver/decision.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const GAS := "gas_station_casino"
const VINCE := "small_underground_casino"
const MILESTONE := "collector.acquire"


static func qualifies(item: Dictionary) -> bool:
	return _sealed_lot(item) and Edition.of(item) == Edition.FIRST


static func seek(view: Dictionary, market: Dictionary, memory: Dictionary, rules: Dictionary, load_piece: Callable,
		match_offer: Callable = Callable(), rotate_offer: Callable = Callable(), milestone: String = MILESTONE) -> Dictionary:
	if not match_offer.is_valid():
		match_offer = qualifies
	if not rotate_offer.is_valid():
		rotate_offer = _sealed_lot
	var step := _market_step(view, market, memory, rules, load_piece, match_offer, rotate_offer)
	step["milestone"] = milestone
	return step


static func _market_step(view: Dictionary, market: Dictionary, memory: Dictionary, rules: Dictionary, load_piece: Callable,
		match_offer: Callable, rotate_offer: Callable) -> Dictionary:
	var now := int(market.get("minute", 0))
	var checked_at := int(memory.get("gas_checked_at", -1))
	var gas_recent := checked_at >= 0 and now - checked_at < int(rules.get("recheck_minutes", 180))
	var cash := int(view.get("run", {}).get("cash", 0))
	var spending_cash := cash - int(rules.get("cash_reserve", 10))
	var at_gas: bool = market.get("location") == GAS
	var at_vince := bool(market.get("at_vince", false))
	if at_gas and bool(market.get("cabinet_visible", false)):
		if bool(market.get("cabinet_busy", false)):
			return _step("collect_wait_machine")
		memory["gas_checked_at"] = now
		var bundle := _best_offer(market.get("offers", []), spending_cash, match_offer)
		if not bundle.is_empty():
			return _step("collect_buy", str(bundle["id"]), {"item": bundle["label"]})
		return _travel(view, VINCE, spending_cash, load_piece)
	if at_vince:
		if bool(market.get("vince_away", false)):
			return _step("collect_wait_vince") if gas_recent else _travel(view, GAS, spending_cash, load_piece)
		var offers: Array = market.get("offers", [])
		var wrapper := _best_offer(offers, spending_cash, match_offer)
		if not wrapper.is_empty():
			return _step("collect_buy", str(wrapper["id"]), {"item": wrapper["label"]})
		if offers.any(match_offer):
			return _step("collect_trade") if bool(market.get("can_trade", false)) else _step("collect_fund")
		if not gas_recent:
			return _travel(view, GAS, spending_cash, load_piece)
		if bool(market.get("can_trade_spare_wrapper", false)):
			return _step("collect_trade")
		if bool(market.get("vince_lots_full", false)):
			var swap := _best_offer(offers, spending_cash, rotate_offer)
			if not swap.is_empty():
				return _step("collect_rotate", str(swap["id"]), {"item": swap["label"]})
			return _step("collect_trade") if bool(market.get("can_trade", false)) else _step("collect_fund")
		return _step("collect_restock")
	if at_gas and not gas_recent:
		return _step("collect_check_machine", "game:scratch_tickets")
	if market.get("location") == VINCE and gas_recent:
		return _step("collect_visit_vince")
	return _travel(view, VINCE if gas_recent else GAS, spending_cash, load_piece)


static func _best_offer(offers: Array, budget: int, accepts: Callable) -> Dictionary:
	var best := {}
	for offer: Dictionary in offers:
		var price := int(offer.get("price", 0))
		if accepts.call(offer) and price > 0 and price <= budget \
			and (best.is_empty() or price < int(best["price"])):
			best = offer
	return best


static func _sealed_lot(item: Dictionary) -> bool:
	return item.get("product") in ["bundle", "booster"] and not bool(item.get("seal_broken", false))


static func _travel(view: Dictionary, destination: String, spending_cash: int, load_piece: Callable) -> Dictionary:
	var travel: Dictionary = view.get("travel", {})
	if travel.is_empty() and load_piece.is_valid():
		travel = load_piece.call("travel")
	var nodes: Array = travel.get("nodes", [])
	var index := nodes.find_custom(func(node: Dictionary) -> bool: return node.get("id") == destination)
	if destination == VINCE and (index < 0 or bool(nodes[index].get("locked", false))):
		return _step("collect_find_tip", "event:parking_lot_tip")
	if index >= 0:
		var stop: Dictionary = nodes[index]
		if bool(stop.get("locked", false)):
			return _step("collect_restock")
		if int(stop.get("cost", 0)) > spending_cash:
			return _step("collect_fund")
	var place := "the Gas Station" if destination == GAS else "the Punchline"
	return _step("travel_to", destination, {"place": place})


static func _step(intent: String, target: String = "", params: Dictionary = {}) -> Dictionary:
	return Decision.make("", intent, target, params, MILESTONE)
