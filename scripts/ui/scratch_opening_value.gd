extends RefCounted

const Stock := preload("res://scripts/core/scratch_vendor_stock.gd")
const Market := Stock.Trade.Market

var market: RunState
var gold := false
var held := {}
var pending := {}
var paid := 0


func _init(run: RunState) -> void:
	market = run


func ask(wrapper: Dictionary, resolver: CollectionItemResolver) -> int:
	return Stock.wrapper_ask(market,wrapper,resolver)


func print_value(ticket: Dictionary) -> int:
	var definition := Stock.Paper.Series.definition(ticket.type_id)
	return Market.print_price(market,ticket,Market.current_quote(market,definition),Market.elapsed_minutes(market))


func sealed_value(wrapper: Dictionary, resolver: CollectionItemResolver) -> int:
	return Stock.Cargo.market_value(market,wrapper,resolver)


func start_scratch(key: String) -> void:
	held.erase(key)
	pending[key] = true


func total() -> int:
	var amount := 0
	for value: int in held.values(): amount += value
	return amount


func balance_text() -> String:
	var delta := total()-paid
	if delta==0: return "Break-even"
	return "$%d %s" % [absi(delta),"ahead" if delta>0 else "behind"]
