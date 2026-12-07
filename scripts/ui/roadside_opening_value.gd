extends RefCounted

const Stock := preload("res://scripts/core/scratch_vendor_stock.gd")
const Market := Stock.Trade.Market

# A fixed swap-table session makes comparisons repeatable and keeps the mat
# independent of a player's wallet. All figures here are in run dollars.
var market := RunState.new()
var held := {}
var pending := {}
var paid := 0

func _init() -> void:
	market.seed_text = "Roadside sound mat"

func reset() -> void:
	held.clear()
	pending.clear()
	paid = 0

func ask(wrapper: Dictionary, resolver: CollectionItemResolver) -> int:
	market.narrative_flags[Stock.BOXES] = {"sample":wrapper}
	return Stock.box_price(market,"sample",[],resolver)

func print_value(ticket: Dictionary) -> int:
	var definition := Stock.Paper.Series.definition(ticket.type_id)
	return Market.print_price(market,ticket,Market.current_quote(market,definition),Market.elapsed_minutes(market))

func sealed_value(wrapper: Dictionary, resolver: CollectionItemResolver) -> int:
	return Stock.Cargo.market_value(market,wrapper,resolver)

func start_scratch(key: String) -> void:
	held.erase(key)
	pending[key] = true

func finish_scratch(ticket: Dictionary) -> void:
	pending.erase(ticket.copy_id)
	held[ticket.copy_id] = int(ticket.payout)

func total() -> int:
	var amount := 0
	for value: int in held.values(): amount += value
	return amount

func balance_text() -> String:
	var delta := total()-paid
	if delta==0: return "Break-even"
	return "$%d %s" % [absi(delta),"ahead" if delta>0 else "behind"]
