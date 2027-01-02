extends "res://scripts/ui/audio/roadside_material_audio.gd"

const Stock := preload("res://scripts/core/tickets/scratch_vendor_stock.gd")
const Market := Stock.Trade.Market


class OpeningReturn:
	extends RefCounted

	var held := {}
	var pending := {}
	var paid := 0

	func total() -> int:
		var amount := 0
		for value: int in held.values():
			amount += value
		return amount

var run: RunState
var home := false
var groups := {}
var current: OpeningReturn
var pulls := {}
var quotes := {}
var pack_ask := 0
var heard := {}
var landed := false


# Prepare wrapper sounds with the mat, during ticket delivery on desktop.
func _init() -> void:
	super()
	TEAR = preload(TEAR_PATH)
	SLEEVE = preload(SLEEVE_PATH)
	ADHESIVE = preload(ADHESIVE_PATH)
	FOIL_EDGE = preload(FOIL_EDGE_PATH)
	FOIL_PAIR_EDGE = preload(FOIL_PAIR_EDGE_PATH)
	FOIL_BAND = preload(FOIL_BAND_PATH)


func use_mat(active_run: RunState, at_home: bool) -> void:
	if run != active_run or home != at_home:
		groups.clear()
	run = active_run
	home = at_home
	current = null
	silence()


func _value_for(key: String, item: Dictionary) -> OpeningReturn:
	if groups.has(key): return groups[key]
	var value := OpeningReturn.new()
	value.paid = int(item.get("purchase_gold" if home else "purchase_cash",-1))
	return value


func accept_opening(key: String, bag: Dictionary, contents: Dictionary, resolver: CollectionItemResolver) -> void:
	current = _value_for(key,bag)
	groups.erase(key)
	current.held.erase(key)
	current.pending.erase(key)
	pulls.clear()
	quotes.clear()
	heard.clear()
	landed = false
	var ordinary := bag.merged({"product":"pack","guaranteed_foil":false},true)
	pack_ask = Stock.wrapper_ask(run,ordinary,resolver)
	for ticket: Dictionary in contents.get("tickets",[]):
		_track(ticket.copy_id,ticket,Market.current_print_price(run,ticket))
	for pack: Dictionary in contents.get("packs",[]):
		var id := str(pack.instance_id) if home else str(pack.vendor_key)
		_track(id,pack,Stock.Cargo.market_value(run,pack,resolver))
	opened_wrapper()


func _track(key: String, item: Dictionary, quote: int) -> void:
	pulls[key] = item
	quotes[key] = quote
	if current.paid >= 0:
		groups[key] = current
		current.pending[key] = true


func _show_price(key: String) -> void:
	if current.paid >= 0 and not home and quotes.has(key):
		current.held[key] = quotes[key]
		current.pending.erase(key)


func _accent_rank(key: String) -> int:
	if heard.has(key) or not pulls.has(key): return 0
	var item: Dictionary = pulls[key]
	if item.get("foil",false) or item.get("misprint",false): return 3
	if item.get("guaranteed_foil",false): return 2
	return 1 if item.has("type_id") and quotes[key] >= pack_ask and pack_ask > 0 else 0


func _accent(key: String) -> void:
	var rank := _accent_rank(key)
	if rank == 0: return
	if rank == 2: tap(FOIL_BAND,-13.0)
	else: tap(FOIL_PRINT,-7.5 if rank == 3 else -10.0)
	heard[key] = true


func pull_cue(opening, receipt: String) -> void:
	if opening.current < 0 or opening.current >= opening.rewards.size() or opening.elapsed < opening.skip_target: return
	var item: Dictionary = opening.rewards[opening.current].print_data
	var key := str(item.key)
	if opening.product == "bundle" and item.has("icon"):
		if receipt.begins_with(opening.receipt+"/pull/"): tap(SLIP,-11.0)
		elif receipt.begins_with(opening.receipt+"/stamp/"):
			landed = true
			tap(LAND,-12.0)
		return
	if receipt.begins_with(opening.receipt+"/pull/"):
		landed = true
		tap(LAND,-13.5)
		_show_price(key)
		if not item.get("foil",false) and not item.get("guaranteed_foil",false): _accent(key)
	elif receipt.begins_with(opening.receipt+"/stamp/"):
		_accent(key)


func finish_sheet() -> void:
	var best := ""
	var best_rank := 0
	for key: String in pulls:
		_show_price(key)
		var rank := _accent_rank(key)
		if rank > best_rank:
			best = key
			best_rank = rank
	if not landed:
		landed = true
		tap(LAND,-15.0)
	if heard.is_empty() or _return_gap() == 0.0:
		_accent(best)
	_sound_return(0.18)


func scratch_started(key: String) -> void:
	if not groups.has(key): return
	var value: OpeningReturn = groups[key]
	if value.pending.has(key): return
	value.held.erase(key)
	value.pending[key] = true
	if value == current: cancel_return()


func filed(key: String, ticket: Dictionary, prize: int, play_sound := true) -> void:
	current = _value_for(key,ticket)
	current.pending.erase(key)
	current.held[key] = Stock.Paper.gold_for_prize(prize) if home else prize
	groups.erase(key)
	if play_sound: sound_filed()


func sound_filed() -> void:
	_sound_return(0.35)


func _sound_return(delay: float) -> void:
	if current != null and current.paid >= 0 and current.pending.is_empty():
		play_return(current.total()-current.paid,delay)


func return_text() -> String:
	if current == null or current.paid < 0 or not current.pending.is_empty(): return ""
	var total := current.total()
	if home: return "Prize %d gold · Paid %d gold" % [total,current.paid]
	var delta := total - current.paid
	var balance := "Break-even" if delta == 0 else "$%d %s" % [absi(delta),"ahead" if delta > 0 else "behind"]
	return "Est. return $%d · Paid $%d · %s" % [total,current.paid,balance]
