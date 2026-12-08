extends "res://scripts/ui/roadside_material_audio.gd"

const Value := preload("res://scripts/ui/scratch_opening_value.gd")

var run: RunState
var home := false
var groups := {}
var current: Value
var pulls := {}
var quotes := {}
var pack_ask := 0
var heard := {}

func use_mat(active_run: RunState, at_home: bool) -> void:
	if run != active_run or home != at_home:
		groups.clear()
	run = active_run
	home = at_home
	current = null
	silence()

func _value_for(key: String, item: Dictionary) -> Value:
	if groups.has(key): return groups[key]
	var value := Value.new(run)
	value.gold = home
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
	var ordinary := bag.merged({"product":"pack","guaranteed_foil":false},true)
	pack_ask = current.ask(ordinary,resolver)
	for ticket: Dictionary in contents.get("tickets",[]):
		_track(ticket.copy_id,ticket,current.print_value(ticket))
	for pack: Dictionary in contents.get("packs",[]):
		var id := str(pack.instance_id) if home else str(pack.vendor_key)
		_track(id,pack,current.sealed_value(pack,resolver))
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

func _accent(key: String) -> bool:
	if heard.has(key) or not pulls.has(key): return false
	var item: Dictionary = pulls[key]
	if item.get("foil",false) or item.get("misprint",false) or (item.has("type_id") and quotes[key] >= pack_ask and pack_ask > 0):
		tap(FOIL_PRINT,-7.5)
	elif item.get("guaranteed_foil",false):
		tap(FOIL_BAND,-13.0)
	else:
		return false
	heard[key] = true
	return true

func pull_cue(opening, receipt: String) -> void:
	if opening.current < 0 or opening.current >= opening.rewards.size() or opening.elapsed < opening.skip_target: return
	var item: Dictionary = opening.rewards[opening.current].print_data
	var key := str(item.key)
	if opening.product == "bundle" and item.has("icon"):
		if receipt.begins_with(opening.receipt+"/pull/"): tap(SLIP,-11.0)
		elif receipt.begins_with(opening.receipt+"/stamp/"): tap(LAND,-12.0)
		return
	if receipt.begins_with(opening.receipt+"/pull/"):
		tap(LAND,-12.0)
		_show_price(key)
		if not item.get("foil",false) and not item.get("guaranteed_foil",false): _accent(key)
	elif receipt.begins_with(opening.receipt+"/stamp/"):
		_accent(key)

func finish_sheet() -> void:
	var accent := false
	for key: String in pulls:
		_show_price(key)
		if not accent: accent = _accent(key)
	_sound_return(0.68 if accent else 0.18)

func scratch_started(key: String) -> void:
	if groups.has(key):
		var value: Value = groups[key]
		value.start_scratch(key)
	cancel_return()

func filed(key: String, ticket: Dictionary, prize: int) -> void:
	current = _value_for(key,ticket)
	current.pending.erase(key)
	current.held[key] = Value.Stock.Paper.gold_for_prize(prize) if home else prize
	groups.erase(key)
	_sound_return(0.35)

func _sound_return(delay: float) -> void:
	if current != null and current.paid >= 0 and current.pending.is_empty():
		play_return(current.total()-current.paid,delay)

func return_text() -> String:
	if current == null or current.paid < 0 or not current.pending.is_empty(): return ""
	if home: return "Prize %d gold · Paid %d gold" % [current.total(),current.paid]
	return "Est. return $%d · Paid $%d · %s" % [current.total(),current.paid,current.balance_text()]
