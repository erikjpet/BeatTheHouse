extends RefCounted

const DRY_PERCENT := 50
const GAS := "gas_station_casino"
const UNVISITED := "vince_unvisited_gas_stock"
const PERIOD := 180
const LEAD := 18
const RETURN := 12

static func gas_phase(run: RunState) -> int:
	if run.narrative_flags.has("vince_gas_phase"):
		return int(run.narrative_flags.vince_gas_phase)
	var phase := RunState.text_to_seed(run.seed_text + "/gas-delivery") % PERIOD
	for node: Dictionary in run.world_map.get("nodes",[]):
		if str(node.get("id","")) != GAS: continue
		var machine: Dictionary=node.get("environment",{}).get("game_states",{}).get("scratch_tickets",{})
		phase=int(machine.get("restock_phase_minute",phase))
		break
	run.narrative_flags["vince_gas_phase"]=phase
	return phase

static func delivery(run: RunState, boundary: int) -> bool:
	var rng := run.create_rng("scratch-restock:world:gas_station_casino:%d" % boundary)
	# Use the same roll table as the vending motor.
	return int(rng.randi_range(0, 99)) >= DRY_PERCENT

static func trip(run: RunState) -> int:
	if run == null or run.is_tutorial_run(): return -1
	var now := run.game_clock_minutes
	var active := int(run.narrative_flags.get("vince_gas_visiting",-1))
	var finished := int(run.narrative_flags.get("vince_gas_finished",-1))
	if active >= 0 and now >= active - LEAD and now < active + PERIOD - LEAD:
		if active != finished or now < int(run.narrative_flags.get("vince_gas_back_at",0)): return active
	var last := now - posmod(now - gas_phase(run), PERIOD)
	for boundary: int in [last, last + PERIOD]:
		if boundary != finished and now >= boundary - LEAD and now < boundary + RETURN and delivery(run, boundary):
			return boundary
	return -1

static func at_table(run: RunState) -> bool:
	return run != null and not run.is_terminal() and run.current_environment.get("archetype_id") == "small_underground_casino" and run.current_environment.get("current_layer_id") == "club"

static func receipt(run: RunState, id: String, side: String, period: int) -> Dictionary:
	var book: Dictionary = run.narrative_flags.get("scratch_negotiations", {})
	if int(book.get("period", -1)) != period: return {}
	return book.get("offers", {}).get(side + "/" + id, {})

static func negotiate(run: RunState, id: String, side: String, period: int, listed: int, bold: bool) -> Dictionary:
	if not at_table(run) or trip(run) >= 0 or listed < 1: return {}
	var previous := receipt(run, id, side, period)
	if not previous.is_empty(): return previous
	var book: Dictionary = run.narrative_flags.get("scratch_negotiations", {})
	if int(book.get("period", -1)) != period: book = {"period":period,"offers":{}}
	var rng := run.create_rng("swap/haggle/%d/%s/%s" % [period,side,id])
	var accepted := rng.randi_range(0,99) < (32 if bold else 72)
	var amount := maxi(1, roundi(listed * (0.15 if bold else 0.08)))
	var buying := side in ["Ask","Box"]
	var price := maxi(1, listed + (-amount if buying else amount)) if accepted else listed
	var deal := {"listed":listed,"price":price,"accepted":accepted}
	book.offers[side + "/" + id] = deal
	run.narrative_flags["scratch_negotiations"] = book
	return deal

static func price(run: RunState, id: String, side: String, period: int, listed: int) -> int:
	var deal := receipt(run,id,side,period)
	return int(deal.price) if listed > 0 and int(deal.get("listed",-1)) == listed else listed
