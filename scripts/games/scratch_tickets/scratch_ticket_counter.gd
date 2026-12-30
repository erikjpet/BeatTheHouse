extends "res://scripts/games/scratch_tickets/scratch_ticket_room_game.gd"

# The counter owns the queue, sales and settlement. The interactive game
# adds the ticket mat and input after these rules load.

const RegionModelScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd")
const MaskScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_mask.gd")
const TicketRoll := preload("res://scripts/core/tickets/scratch_ticket_roll.gd")
const VendingLayout := preload("res://scripts/games/scratch_tickets/scratch_vending_layout.gd")
const FEEDER_LEAD_MINUTES := 12
const TicketMarket := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const BUY_ACTION := "buy_scratch_ticket"
const SETTLE_ACTION := "settle_scratch_ticket"
const REVEAL_ACTION := "scratch_reveal"
const SCALPER_GIFT_HEAT_REDUCTION := 8
const SCALPER_GIFT_ACTION_ID := "give_unscratched_ticket"
const SCALPER_LOW_TIER_MAX_SALE_PRICE := 8
const SCALPER_LOW_TIER_ITEM_CLASSES := ["permanent", "temporary"]
const BIG_WIN_THRESHOLD := TicketTrade.BIG_WIN_THRESHOLD
const DEFAULT_SWEEP_THRESHOLD := 0.80
var _alarm_run_id := 0
var _alarm_tick_msec := -1
var _queue_heat_pulse_left := 0.0


func wager_cost_for_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> int:
	if action_id != BUY_ACTION:
		return 0
	var machine := _ensure_machine_state(run_state, environment, false)
	var stock := _dictionary_array(machine.get("stock", []))
	var index := int(ui_state.get("scratch_stock_index", 0))
	var quantity := maxi(1, int(ui_state.get("scratch_buy_quantity", 1)))
	if index < 0 or index >= stock.size():
		return maxi(0, stake)
	return maxi(1, int((stock[index] as Dictionary).get("price", stake))) * quantity


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return resolve_with_context(action_id, stake, run_state, environment, rng, {})


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	match action_id:
		BUY_ACTION:
			return _resolve_purchase(stake, run_state, environment, rng, ui_state)
		REVEAL_ACTION:
			return _resolve_reveal(run_state, environment, rng, false, false)
		SETTLE_ACTION:
			return _resolve_reveal(run_state, environment, rng, true, bool(ui_state.get("scratch_discard_unfinished", false)))
	return _scratch_empty_result(action_id, environment, "That scratch-ticket action is unavailable.")


func environment_action_command(hook_id: String, action_id: String, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	if hook_id == REDEEM_HOOK_ID and action_id == "cash_cabinet_winners":
		var quote := TicketTrade.winner_quote(run_state)
		if quote.copies.is_empty():
			return {"handled": true, "message": "No unpaid winning tickets."}
		var heat := TicketTrade.file_paid_winners(run_state, quote, "vending_machine", 0, not _is_practice_environment(environment))
		var message := "Machine paid $%d for %d winning ticket(s)." % [quote.gross, quote.copies.size()]
		var deltas := GameModule.empty_result_deltas()
		deltas.bankroll_delta = quote.gross
		deltas.suspicion_delta = heat
		deltas.messages = [message]
		deltas.story_log = [{"type":"scratch_ticket_redemption", "redeemer":"vending_machine", "game_id":get_id(),
			"ticket_count":quote.copies.size(), "bankroll_delta":quote.gross, "suspicion_delta":heat}]
		return {"handled":true, "result":GameModule.build_action_result({"ok":true, "type":"game_action",
			"source_id":get_id(), "game_id":get_id(), "action_id":action_id, "action_kind":"legal", "stake":0,
			"environment_id":environment.get("id",""), "won":true, "payout":quote.gross, "bankroll_delta":quote.gross,
			"suspicion_delta":heat, "deltas":deltas, "message":message})}
	if hook_id != REDEEM_HOOK_ID or action_id != REDEEM_ACTION_ID:
		return {"handled": false}
	return {"handled": true, "result": _resolve_redemption(run_state, environment, rng)}


func scalper_gift_status(run_state: RunState, environment: Dictionary) -> Dictionary:
	if run_state == null:
		return {"available": false, "reason": "No active run."}
	var machine := _ensure_machine_state(run_state, environment, false)
	if _is_practice_environment(environment) or run_state.is_tutorial_run():
		return {"available": false, "reason": "Vince does not trade during practice."}
	if not bool(machine.get("scalper_present", false)):
		return {"available": false, "reason": "Vince is not here."}
	var visit_token := str(machine.get("scalper_visit_token", ""))
	if visit_token.is_empty():
		return {"available": false, "reason": "This encounter is not ready."}
	if str(machine.get("scalper_gift_visit_token", "")) == visit_token:
		return {"available": false, "reason": "Vince already took one ticket this visit.", "used": true}
	var eligible := _eligible_scalper_gift_ticket(machine)
	if eligible.is_empty():
		return {"available": false, "reason": "You have no untouched scratch ticket."}
	return {
		"available": true,
		"reason": "",
		"ticket_id": str(eligible.get("ticket_id", "")),
		"ticket_name": str(eligible.get("ticket_name", "Scratch Ticket")),
		"source": str(eligible.get("source", "")),
	}


func resolve_scalper_gift(run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var status := scalper_gift_status(run_state, environment)
	if not bool(status.get("available", false)) or rng == null:
		return _scratch_empty_result(SCALPER_GIFT_ACTION_ID, environment, str(status.get("reason", "That ticket trade is unavailable.")))
	var machine := _ensure_machine_state(run_state, environment, true)
	var eligible := _eligible_scalper_gift_ticket(machine)
	if eligible.is_empty() or str(machine.get("scalper_gift_visit_token", "")) == str(machine.get("scalper_visit_token", "")):
		return _scratch_empty_result(SCALPER_GIFT_ACTION_ID, environment, "That ticket trade is no longer available.")
	var consumed := _consume_scalper_gift_ticket(machine, eligible)
	if consumed.is_empty():
		return _scratch_empty_result(SCALPER_GIFT_ACTION_ID, environment, "Vince cannot take that ticket.")
	var reward_item_id := ""
	var reward_item_name := ""
	if scalper_gift_reward_for_roll(rng.randi_range(0, 99)):
		var reward_pool := scalper_low_tier_item_pool(run_state)
		if not reward_pool.is_empty():
			reward_item_id = str(reward_pool[rng.randi_range(0, reward_pool.size() - 1)])
			var reward_definition := library.item(reward_item_id) if library != null else {}
			reward_item_name = str(reward_definition.get("display_name", reward_item_id.replace("_", " ").capitalize()))
	var visit_token := str(machine.get("scalper_visit_token", ""))
	machine["scalper_gift_visit_token"] = visit_token
	machine["scalper_gift_count"] = int(machine.get("scalper_gift_count", 0)) + 1
	machine["scalper_last_gift_ticket_id"] = str(consumed.get("id", ""))
	machine["scalper_last_gift_reward_item_id"] = reward_item_id
	_write_machine_state(environment, machine, run_state, false)
	TicketTrade.lot(run_state, consumed)
	var ticket_name := str(consumed.get("display_name", "scratch ticket"))
	var message := "Vince pockets your untouched %s. Heat drops by %d." % [ticket_name, SCALPER_GIFT_HEAT_REDUCTION]
	if reward_item_id.is_empty():
		message += " He gives you nothing back."
	else:
		message += " He palms you %s in return." % reward_item_name
	var deltas := GameModule.empty_result_deltas()
	deltas["suspicion_delta"] = -SCALPER_GIFT_HEAT_REDUCTION
	deltas["inventory_add"] = [] if reward_item_id.is_empty() else [reward_item_id]
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "scratch_scalper_ticket_gift",
		"game_id": get_id(),
		"action_id": SCALPER_GIFT_ACTION_ID,
		"ticket_id": str(consumed.get("id", "")),
		"ticket_type": str(consumed.get("type_id", "")),
		"reward_item_id": reward_item_id,
		"rewarded": not reward_item_id.is_empty(),
		"heat_reduction_points": SCALPER_GIFT_HEAT_REDUCTION,
		"scalper_visit_token": visit_token,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": SCALPER_HOOK_ID,
		"game_id": get_id(),
		"action_id": SCALPER_GIFT_ACTION_ID,
		"action_kind": "social",
		"environment_id": str(environment.get("id", "")),
		"environment_archetype_id": str(environment.get("archetype_id", "")),
		"message": message,
		"deltas": deltas,
	})
	result["scalper_gift"] = true
	result["scalper_gift_visit_token"] = visit_token
	result["scalper_gift_ticket_id"] = str(consumed.get("id", ""))
	result["scalper_gift_reward_item_id"] = reward_item_id
	result["scalper_gift_rewarded"] = not reward_item_id.is_empty()
	result["host_apply_result"] = true
	return result


func scalper_low_tier_item_pool(run_state: RunState = null) -> Array[String]:
	var result: Array[String] = []
	if library == null:
		return result
	for item_value in library.items:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		var item_class := str(item.get("class", "")).strip_edges().to_lower()
		if item_id.is_empty() or not bool(item.get("sellable", false)) or item_class not in SCALPER_LOW_TIER_ITEM_CLASSES:
			continue
		var sale_price := int(item.get("sale_price", 0))
		if sale_price <= 0 or sale_price > SCALPER_LOW_TIER_MAX_SALE_PRICE or int(item.get("price_min", 0)) <= 0 or int(item.get("price_max", 0)) <= 0:
			continue
		if run_state != null and not library.item_enabled_for_challenge(item_id, run_state.challenge_config):
			continue
		if run_state != null and run_state.inventory.has(item_id):
			continue
		result.append(item_id)
	result.sort()
	return result


func _resolve_purchase(_stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, false)
	var stock := _dictionary_array(machine.get("stock", []))
	var stock_index := int(ui_state.get("scratch_stock_index", 0))
	if _vince_first(machine) or machine.get("line", "") == "checkout":
		return _scratch_empty_result(BUY_ACTION, environment, "Wait for the current checkout.")
	var quantity := maxi(1, int(ui_state.get("scratch_buy_quantity", 1)))
	if stock_index < 0 or stock_index >= stock.size():
		return _scratch_empty_result(BUY_ACTION, environment, "That vending slot is empty.")
	var slot: Dictionary = stock[stock_index]
	var price := maxi(1, int(slot.get("price", 1)))
	if int(slot.get("remaining", 0)) < quantity:
		return _scratch_empty_result(BUY_ACTION, environment, "%s is sold out." % str(slot.get("display_name", "That ticket")))
	var total_price := price * quantity
	if run_state.bankroll < total_price:
		return _scratch_empty_result(BUY_ACTION, environment, "Not enough cash for this ticket stack.")
	if slot.has("product"):
		if quantity > 1:
			return _scratch_empty_result(BUY_ACTION, environment, "Sealed packs and bundles vend one at a time.")
		if ui_state.get("scratch_wrapper_key", "") != slot.stock_key:
			return _scratch_empty_result(BUY_ACTION, environment, "The shelf has changed. Select the new pack or bundle.")
		return _vend_wrapper(run_state, environment, machine, stock_index, ui_state, rng)
	var ticket_type := _ticket_type(str(slot.get("type_id", "")))
	if ticket_type.is_empty():
		return _scratch_empty_result(BUY_ACTION, environment, "That ticket type is unavailable.")
	var first_purchase_number := int(machine.get("purchased_count", 0)) + 1
	var luck := run_state.effective_luck() if run_state != null else 0
	var sees_through := run_state != null and not run_state.challenge_cheat_actions_disabled()
	var xray_capacity := maxi(0, run_state.item_effect_total("scratch_peek_cells", get_family()) if sees_through else 0)
	var tarot_strength := maxi(0, run_state.item_effect_total("scratch_fortune_hint", get_family()) if run_state != null else 0)
	var shield_capacity := maxi(0, run_state.item_effect_total("scratch_penalty_shields", get_family()) if run_state != null else 0)
	var tray := _dictionary_array(machine.get("tray_stack", []))
	var purchased_tickets: Array = []
	for offset in range(quantity):
		var purchase_number := first_purchase_number + offset
		var ticket_rng := rng if quantity == 1 and rng != null else (rng.fork("scratch-purchase:%d" % purchase_number) if rng != null else _seeded_rng("scratch-purchase:%d" % purchase_number))
		var ticket := _roll_ticket(ticket_type, ticket_rng, luck, "%s:%d" % [str(environment.get("id", "room")), purchase_number], false)
		_stamp_roll(run_state, environment, slot, ticket)
		ticket.purchase_cash = price
		TicketTrade.record_purchase(run_state, ticket)
		TicketTrade.discover(run_state, ticket)
		if xray_capacity > 0:
			ticket["xray_peeks"] = _xray_peeks(ticket, mini(xray_capacity, ticket_rng.randi_range(2, 3)), ticket_rng)
		if tarot_strength > 0:
			ticket["fortune_tier"] = _fortune_tier(ticket)
		_reserve_penalty_shields(ticket, shield_capacity)
		purchased_tickets.append(ticket)
		# Purchased stock belongs to the physical delivery tray until the player collects it.
		tray.append(ticket)
	slot["remaining"] = maxi(0, int(slot.get("remaining", 0)) - quantity)
	stock[stock_index] = slot
	machine["stock"] = stock
	machine["tray_stack"] = tray
	machine.erase("sealed_dispense")
	machine["player_pickup_priority"] = true
	if machine.get("line", "") == "front":
		machine["line"] = "checkout"
		machine["checkout_seconds"] = quantity * DISPENSE_DURATION_MSEC / 1000.0
	machine["purchased_count"] = first_purchase_number + quantity - 1
	var first_ticket: Dictionary = purchased_tickets[0]
	machine["last_ticket_id"] = str(first_ticket.get("id", ""))
	var dispense_started_msec := _dispense_time_msec(run_state, ui_state)
	machine["last_dispense_id"] = "scratch-dispense:%s:%d" % [str(first_ticket.get("id", first_purchase_number)), dispense_started_msec]
	machine["last_dispense_slot"] = stock_index
	machine["dispense_started_msec"] = dispense_started_msec
	machine["last_dispense_events"] = _scratch_dispense_events_for_tickets(purchased_tickets, stock_index)
	machine["last_counter_transaction"] = {
		"kind": "purchase",
		"phase": "handover",
		"ticket_count": quantity,
		"tendered": total_price,
		"price": total_price,
		"change": 0,
		"ticket_id": str(first_ticket.get("id", "")),
		"completed": true,
	}
	_write_machine_state(environment, machine, run_state, false)
	var message := "%s%s paid for. Let the lift finish, then click the delivery tray." % [str(first_ticket.get("display_name", "A scratch ticket")), " x%d" % quantity if quantity > 1 else ""]
	message += " %s · market $%d untouched." % [TicketTrade.label(first_ticket), TicketMarket.current_print_price(run_state, first_ticket, ticket_type)]
	var xray_peeks := _dictionary_array(first_ticket.get("xray_peeks", []))
	if not xray_peeks.is_empty():
		message += " X-Ray Glasses ghost %d symbols through the coating." % xray_peeks.size()
	if not str(first_ticket.get("fortune_tier", "")).is_empty():
		message += " The tarot reads %s." % str(first_ticket.get("fortune_tier", "")).to_upper()
	var xray_heat := maxi(0, run_state.item_effect_total("scratch_peek_heat", get_family(), "cheat") if run_state != null and xray_capacity > 0 else 0)
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = -total_price
	deltas["suspicion_delta"] = xray_heat
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": BUY_ACTION,
		"ticket_id": str(first_ticket.get("id", "")),
		"ticket_type": str(first_ticket.get("type_id", "")),
		"cost": total_price,
		"quantity": quantity,
		"bankroll_delta": -total_price,
		"luck_modifier": luck,
		"outcome_fixed_at_purchase": true,
		"xray_peek_count": xray_peeks.size(),
		"xray_surveillance_heat": xray_heat,
		"environment_id": str(environment.get("id", "")),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": BUY_ACTION,
		"action_kind": "legal",
		"stake": total_price,
		"bankroll_delta": -total_price,
		"suspicion_delta": xray_heat,
		"deltas": deltas,
		"won": false,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	# Keep masks out of copied purchase receipts.
	var purchase_receipts: Array = []
	for purchased_ticket: Dictionary in purchased_tickets:
		purchase_receipts.append(_compact_purchase_receipt(purchased_ticket))
	result["scratch_ticket"] = purchase_receipts[0]
	result["scratch_purchased_tickets"] = purchase_receipts
	result["scratch_buy_quantity"] = quantity
	result["scratch_outcome_fixed_at_purchase"] = true
	result["suppress_music_outcome"] = true
	result["surface_audio_cue"] = "ticket_dispenser"
	result["surface_audio_context"] = {"action": "scratch_buy"}
	result["scratch_luck_modifier"] = luck
	result["scratch_xray_peeks"] = xray_peeks
	result["scratch_fortune"] = str(first_ticket.get("fortune_tier", ""))
	result["defer_bankroll_zero_failure"] = true
	GameModule.apply_result(run_state, result, rng)
	return result


func _vend_wrapper(run: RunState, environment: Dictionary, machine: Dictionary, index: int, ui: Dictionary, rng: RngStream) -> Dictionary:
	var slot: Dictionary = machine.stock[index]
	var id := "%s/vending/%s/%s" % [run.narrative_flags.get("scratch_run_token", run.seed_text), _machine_identity(environment), slot.stock_key]
	var cargo: Dictionary = run.narrative_flags.get(CabinetStock.Cargo.CARGO, {})
	var bag := CabinetStock.wrapper(slot, id, str(environment.get("display_name", "Ticket vending machine")))
	var price := int(slot.price)
	bag.purchase_cash = price
	cargo[id] = bag
	run.narrative_flags[CabinetStock.Cargo.CARGO] = cargo
	slot.remaining = 0
	machine.sealed_dispense = true
	machine.purchased_count = int(machine.get("purchased_count", 0)) + 1
	machine.last_ticket_id = id
	machine.last_dispense_id = id
	machine.last_dispense_slot = index
	machine.dispense_started_msec = _dispense_time_msec(run, ui)
	machine.last_dispense_events = _scratch_dispense_events_for_tickets([bag.merged({"id": id})], index)
	_write_machine_state(environment, machine, run, false)
	var message := "%s · $%d. Filed sealed in your bag. Open it on the scratch mat." % [bag.display_name, price]
	var deltas := GameModule.empty_result_deltas()
	deltas.bankroll_delta = -price
	deltas.messages = [message]
	deltas.story_log = [{"type":"game_action","game_id":get_id(),"action_id":BUY_ACTION,"product":bag.product,
		"series":bag.series,"cost":price,"bankroll_delta":-price,"environment_id":environment.get("id","")}]
	var result := GameModule.build_action_result({"ok":true,"type":"game_action","source_id":get_id(),"game_id":get_id(),
		"action_id":BUY_ACTION,"action_kind":"legal","stake":price,"bankroll_delta":-price,"deltas":deltas,
		"environment_id":environment.get("id",""),"message":message})
	result["surface_audio_cue"] = "ticket_dispenser"
	result["defer_bankroll_zero_failure"] = true
	GameModule.apply_result(run, result, rng)
	return result


func _compact_purchase_receipt(ticket: Dictionary) -> Dictionary:
	# Return only the durable public identity.
	var receipt: Dictionary = {}
	for field_value in RunState.PORTABLE_SCRATCH_RECEIPT_FIELDS:
		var field := str(field_value)
		if ticket.has(field):
			receipt[field] = ticket[field]
	receipt["outcome_fixed_at_purchase"] = bool(ticket.get("outcome_fixed_at_purchase", true))
	receipt["luck_modifier"] = int(ticket.get("luck_modifier", 0))
	receipt["mask_compacted"] = true
	return receipt


func _collect_scratch_tray(machine: Dictionary, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var tray := _dictionary_array(machine.get("tray_stack", []))
	if tray.is_empty():
		return GameModule.surface_command({"message": "The delivery tray is empty."})
	var queue := _dictionary_array(machine.get("pending_queue", []))
	var active := _dict_ref(machine.get("active_ticket", {}))
	if machine.get("line", "") == "checkout":
		if float(machine.get("checkout_seconds", 0.0)) > 0.001:
			return GameModule.surface_command({"message": "The lift is still dispensing your order."})
		machine["line"] = "front"
	machine["player_pickup_priority"] = false
	var collected_count := tray.size()
	if active.is_empty():
		active = tray.pop_front()
		machine["active_ticket"] = active
		machine["penalty_shields_remaining"] = maxi(0, int(active.get("lucky_penny_assist", 0)))
	queue.append_array(tray)
	machine["tray_stack"] = []
	machine["pending_queue"] = queue
	machine["last_counter_transaction"] = {
		"kind": "tray_collection",
		"phase": "play",
		"ticket_count": collected_count,
		"completed": true,
	}
	_write_machine_state(environment, machine, run_state)
	var next_state := ui_state.duplicate(true)
	next_state["scratch_compact_tab"] = "ticket"
	return GameModule.surface_command({
		"ui_state": next_state,
		"environment_changed": true,
		"message": "You lift %d ticket%s from the tray into the play area." % [collected_count, "" if collected_count == 1 else "s"],
	})


func _resolve_reveal(run_state: RunState, environment: Dictionary, rng: RngStream, settle: bool, discard_unfinished: bool = false) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, true)
	var ticket := _dict_ref(machine.get("active_ticket", {}))
	if ticket.is_empty():
		return _scratch_empty_result(SETTLE_ACTION if settle else REVEAL_ACTION, environment, "There is no ticket on the scratch surface.")
	TicketMarket.apply_foil_prize(ticket)
	var payout := int(ticket.get("payout", 0))
	var message := "The printed result shows through."
	if settle:
		if not MaskScript.ticket_complete(ticket) and not discard_unfinished:
			return _scratch_empty_result(SETTLE_ACTION, environment, "Some latex still covers this ticket.")
		TicketMarket.register_copy(run_state, TicketTrade.identify(run_state, ticket), true)
		ticket["settled"] = true
		ticket["result_ready"] = true
		ticket["discarded_unfinished"] = discard_unfinished
		ticket = MaskScript.compact_settled(ticket)
		var pile_name := "winner_pile" if payout > 0 else "loser_pile"
		var pile := _dictionary_array(machine.get(pile_name, []))
		pile.append(ticket)
		if payout == 0:
			TicketTrade.pocket(run_state, ticket.duplicate(true))
		machine[pile_name] = pile
		var queue := _dictionary_array(machine.get("pending_queue", []))
		var next_ticket := {}
		if not queue.is_empty():
			next_ticket = queue.pop_front()
			_ensure_ticket_regions(next_ticket)
		machine["pending_queue"] = queue
		machine["active_ticket"] = next_ticket
		machine["penalty_shields_remaining"] = maxi(0, int(next_ticket.get("lucky_penny_assist", 0)))
		machine["last_settled_ticket"] = ticket.duplicate(false)
		machine["last_settled_pile"] = pile_name
		machine["last_file_id"] = "scratch-file:%s" % str(ticket.get("id", pile.size()))
		machine["file_started_msec"] = GameModule.deterministic_time_msec(run_state, {})
		if discard_unfinished:
			message = "%s discarded. %s" % [
				str(ticket.get("display_name", "Ticket")),
				"Any winner is filed safely for counter redemption." if payout > 0 else "No prize was forfeited.",
			]
		else:
			message = "%s: %s %s" % [str(ticket.get("display_name", "Ticket")), _ticket_result_summary(ticket), _ticket_win_reason(ticket)]
		if not next_ticket.is_empty():
			message += " Next up: %s." % str(next_ticket.get("display_name", "ticket"))
	else:
		ticket["result_ready"] = MaskScript.ticket_complete(ticket)
		machine["active_ticket"] = ticket
	_write_machine_state(environment, machine, run_state)
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "scratch_ticket_discard" if discard_unfinished else "scratch_ticket_settle" if settle else "scratch_ticket_reveal",
		"game_id": get_id(),
		"action_id": SETTLE_ACTION if settle else REVEAL_ACTION,
		"ticket_id": str(ticket.get("id", "")),
		"ticket_type": str(ticket.get("type_id", "")),
		"pending_clerk_payout": payout if settle else 0,
		"discarded_unfinished": discard_unfinished,
		"bankroll_delta": 0,
		"suspicion_delta": 0,
		"environment_id": str(environment.get("id", "")),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": SETTLE_ACTION if settle else REVEAL_ACTION,
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": 0,
		"deltas": deltas,
		"won": settle and payout > 0,
		"payout": 0,
		"pending_payout": payout if settle else 0,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	result["defer_bankroll_zero_failure"] = RunState.scratch_ticket_resolution_pending(machine)
	result["scratch_discarded_unfinished"] = discard_unfinished
	result["scratch_discard_preserved_winner"] = discard_unfinished and payout > 0
	result["suppress_music_outcome"] = settle
	if settle:
		result["scratch_discovered_type_id"] = str(ticket.get("type_id", ""))
	GameModule.apply_result(run_state, result, rng)
	return result


func _resolve_redemption(run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, true)
	var winners := _dictionary_array(machine.get("winner_pile", []))
	if winners.is_empty():
		return _scratch_empty_result(REDEEM_ACTION_ID, environment, "%s has no winning scratchers to cash." % _redeemer_label(environment))
	var payout := 0
	var big_wins := 0
	for index in winners.size():
		var ticket: Dictionary = winners[index]
		if str(ticket.get("id", "")).is_empty():
			ticket["id"] = "%s/receipt/%d" % [_machine_identity(environment), int(machine.get("redeemed_count", 0)) + index]
		var ticket_payout := maxi(0, int(ticket.get("payout", 0)))
		var filed: Dictionary = run_state.narrative_flags.get(TicketTrade.Wallet.FILED, {})
		if ticket.get("paid", false) or filed.has(TicketTrade.copy_key(run_state, ticket)):
			continue
		ticket["paid"] = true
		TicketTrade.pocket(run_state, ticket.duplicate(true))
		payout += ticket_payout
		if ticket_payout >= 10 * maxi(1, int(ticket.get("price", 1))) and not _is_practice_environment(environment):
			TicketMarket.record_public_win(run_state, str(ticket.get("type_id", "")))
		if ticket_payout >= BIG_WIN_THRESHOLD:
			big_wins += 1
	var heat := big_wins * 4
	machine["winner_pile"] = []
	machine["redeemed_count"] = int(machine.get("redeemed_count", 0)) + winners.size()
	machine["last_counter_transaction"] = {
		"kind": "redemption",
		"phase": "payout",
		"ticket_count": winners.size(),
		"payout": payout,
		"scrutiny": "extended" if big_wins > 0 else "standard",
		"completed": true,
	}
	_write_machine_state(environment, machine, run_state)
	var message := "%s scans %d ticket%s and counts out $%d." % [_redeemer_label(environment), winners.size(), "" if winners.size() == 1 else "s", payout]
	if heat > 0:
		message += " The large payout draws attention +%d." % heat
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = payout
	deltas["suspicion_delta"] = heat
	deltas["messages"] = [message]
	deltas["story_log"] = [{"type": "scratch_ticket_redemption", "game_id": get_id(), "action_id": REDEEM_ACTION_ID, "ticket_count": winners.size(), "bankroll_delta": payout, "suspicion_delta": heat, "environment_id": str(environment.get("id", ""))}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": REDEEM_ACTION_ID,
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": payout,
		"suspicion_delta": heat,
		"deltas": deltas,
		"won": payout > 0,
		"payout": payout,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})
	return result


func _roll_ticket(ticket_type: Dictionary, rng: RngStream, luck_modifier: int, purchase_key: String, initialize_mask: bool = true) -> Dictionary:
	return TicketRoll.roll(ticket_type, rng, luck_modifier, purchase_key, initialize_mask)


func _reserve_penalty_shields(ticket: Dictionary, count: int) -> void:
	var assist := maxi(0, count)
	ticket["lucky_penny_assist"] = assist
	if assist <= 0:
		return
	var scratch := _copy_dict(ticket.get("scratch", {}))
	scratch["sweep_threshold"] = maxf(0.75, float(scratch.get("sweep_threshold", DEFAULT_SWEEP_THRESHOLD)) - minf(0.05, float(assist) * 0.01))
	ticket["scratch"] = scratch


func _xray_peeks(ticket: Dictionary, count: int, rng: RngStream) -> Array:
	var spots := _dictionary_array(ticket.get("spots", []))
	var available := range(spots.size())
	var result: Array = []
	while not available.is_empty() and result.size() < maxi(0, count):
		var pick_index := rng.randi_range(0, available.size() - 1)
		var cell_index := int(available[pick_index])
		available.remove_at(pick_index)
		var spot: Dictionary = spots[cell_index]
		var value := str(spot.get("symbol", spot.get("number", spot.get("letter", spot.get("card", spot.get("mark", spot.get("word", "?")))))))
		result.append({"index": cell_index, "symbol": value, "section_id": str(spot.get("section_id", ""))})
	return result


func _fortune_tier(ticket: Dictionary) -> String:
	var payout := maxi(0, int(ticket.get("payout", 0)))
	var price := maxi(1, int(ticket.get("price", 1)))
	if payout <= 0:
		return "cold"
	return "hot" if payout >= price * 5 else "warm"


static func scalper_gift_reward_for_roll(roll: int) -> bool:
	return posmod(roll, 100) < SCALPER_GIFT_REWARD_CHANCE_PERCENT


func _stamp_roll(run: RunState, environment: Dictionary, slot: Dictionary, ticket: Dictionary) -> void:
	var serial := int(slot.get("next_serial", 1))
	slot["next_serial"] = serial + 1
	ticket["edition"] = TicketTrade.Edition.of(slot)
	ticket["series"] = TicketMarket.Factors.set_of(slot.type_id)
	ticket["collection"] = TicketTrade.Series.name_of(ticket.series)
	ticket["serial"] = serial
	ticket["copy_id"] = "%s/%s/%s/%d" % [run.narrative_flags.get("scratch_run_token", run.seed_text), _machine_identity(environment), slot.type_id, serial]
	ticket["foil"] = RunState.text_to_seed(ticket.copy_id + "/ink") % 40 == 0
	ticket["source"] = str(environment.get("display_name", "Vending machine"))
	TicketTrade.identify(run, ticket)
	TicketMarket.register_copy(run, ticket)
	_stamp_ticket_origin(ticket, environment)


func _update_feeder_ready(run: RunState, environment: Dictionary, machine: Dictionary, at_cabinet: bool) -> bool:
	var boundary := int(machine.get("next_restock_absolute_minute", -1))
	var remaining := boundary - run.game_clock_minutes
	var visible_now := false
	if at_cabinet and int(run.narrative_flags.get("scratch_market_version", 1)) >= 3 and remaining > 0 and remaining <= FEEDER_LEAD_MINUTES:
		# Preview the same seeded stock check without advancing the shelf RNG.
		if int(machine.get("feeder_checked_boundary", -1)) != boundary:
			var delivery := run.create_rng("scratch-restock:%s:%d" % [_machine_identity(environment), boundary])
			machine["feeder_has_stock"] = restock_count_for_roll(delivery.randi_range(0, 99), run, boundary) > 0
			machine["feeder_checked_boundary"] = boundary
		if machine.get("feeder_has_stock", false):
			for slot: Dictionary in machine.stock:
				if int(slot.remaining) < int(slot.capacity):
					visible_now = true
					break
	if visible_now == bool(machine.get("feeder_ready", false)):
		return false
	machine["feeder_ready"] = visible_now
	return true


# Vince uses the normal cabinet motor even before the player first visits Gas Station.


func advance_unvisited_gas(run: RunState, seconds: float) -> void:
	if not VendorTerms.needs_unvisited_gas_tick(run):
		return
	var room := {"id":VendorTerms.GAS,"world_node_id":VendorTerms.GAS,"archetype_id":VendorTerms.GAS,"display_name":"Gas Station","vendor_projection":true,"game_states":{}}
	var cabinet: Dictionary = run.narrative_flags.get(VendorTerms.UNVISITED,{})
	if cabinet.is_empty(): cabinet=_generate_machine_state(run,room,run.create_rng("gas-vendor-stock"))
	room.game_states[get_id()]=cabinet
	run.narrative_flags[VendorTerms.UNVISITED]=cabinet
	advance_line(run,room,seconds,false,0)


# Count in-flight sales in the buyer’s queue inventory.


func _next_scalper_slot(stock: Array, player_waiting: bool) -> int:
	var first := -1
	var available := 0
	for index in stock.size():
		var slot: Dictionary = stock[index]
		if slot.has("product") or int(slot.remaining) <= 0: continue
		if first == -1: first = index
		available += int(slot.remaining)
		if not player_waiting or available > 1: return first
	return -1


func advance_line(run: RunState, environment: Dictionary, delta: float, at_cabinet: bool, now_msec: int) -> bool:
	return not advance_line_update(run, environment, delta, at_cabinet, now_msec).is_empty()


func _queue_alarm_time(run: RunState, machine: Dictionary) -> int:
	var active := run != null and _alarm_run_id == run.get_instance_id() and not str(machine.get("line", "")).is_empty()
	return _alarm_tick_msec if active else -1


func advance_line_update(run: RunState, environment: Dictionary, delta: float, at_cabinet: bool, now_msec: int) -> Dictionary:
	var machine: Dictionary = environment.get("game_states", {}).get(get_id(), {})
	if machine.is_empty() or delta <= 0:
		return {}
	if environment.get("archetype_id")==VendorTerms.GAS and not environment.get("vendor_projection",false) and not _is_practice_environment(environment):
		run.narrative_flags.erase(VendorTerms.UNVISITED)
	var changed := false
	var queue_changed := false
	if environment.get("archetype_id") == VendorTerms.GAS or _scratch_visit_token(run, environment) != str(machine.get("scalper_visit_token", "")):
		changed = _refresh_scalper_for_visit(run, environment, machine)
	# Use the queue Heat clock for its visual pulse.
	if at_cabinet and _queue_heat_pulse_left > 0.0:
		_queue_heat_pulse_left = maxf(0.0, _queue_heat_pulse_left - delta)
		queue_changed = _queue_heat_pulse_left == 0.0
	var crossed_window := run.game_clock_minutes >= int(machine.get("next_restock_absolute_minute", 2147483647))
	if crossed_window:
		changed = _advance_restock_schedule(run, environment, machine) or changed
	# Room preparation can commit the same window before the cabinet ticks.
	var window := int(machine.get("restock_cursor_absolute_minute", -1))
	var last_watched := int(machine.get("watched_restock", -1))
	var saw_window := window > last_watched if last_watched >= 0 else crossed_window or window == run.game_clock_minutes
	if at_cabinet and machine.has("restock_slots") and saw_window:
		machine["watched_restock"] = window
		if not machine.restock_slots.is_empty(): machine["restock_started_msec"] = now_msec
		changed = true
		if int(machine.get("last_restock_stocked_count", 0)) > 0:
			learn_schedule(run, environment, machine)
	changed = _update_feeder_ready(run, environment, machine, at_cabinet) or changed
	var line := str(machine.get("line", ""))
	if at_cabinet and not line.is_empty() and int(machine.get("delivery_boundary", -1)) > int(machine.get("observed_boundary", -1)):
		learn_schedule(run, environment, machine)
		machine["observed_boundary"] = machine.delivery_boundary
		changed = true
	if not at_cabinet and machine.get("player_pickup_priority", false):
		machine["player_pickup_priority"] = false
	if not at_cabinet and not line.is_empty():
		machine["line"] = ""
		line = ""
	if line in ["front", "behind", "checkout"]:
		var seconds := float(machine.get("wait_fraction", 0.0)) + delta
		var whole := floori(seconds + 0.000001)
		machine["wait_fraction"] = maxf(0, seconds - whole)
		if whole > 0:
			var applied := run.add_suspicion("scratch_wait", whole, "behavior", false, {"source_id": "scratch_queue"})
			if applied > 0:
				_alarm_run_id = run.get_instance_id()
				_alarm_tick_msec = now_msec
			queue_changed = true
	if float(machine.get("checkout_seconds",0.0)) > 0.0:
		machine["checkout_seconds"] = maxf(0, float(machine.get("checkout_seconds", 0.0)) - delta)
		if machine.checkout_seconds == 0.0 and not machine.get("tray_stack", []).is_empty():
			changed = true
	if machine.get("deliver_to_wallet",false) and float(machine.get("checkout_seconds",0.0)) <= 0.001:
		for print_copy: Dictionary in machine.tray_stack: TicketTrade.pocket(run,print_copy)
		machine.tray_stack = []
		machine.erase("deliver_to_wallet")
		machine.player_pickup_priority = false
		_write_machine_state(environment,machine,run,false)
		changed = true
	if line == "behind" and not machine.get("scalper_present",false):
		machine.line = "front"
		changed = true
	if not _vince_first(machine):
		return _queue_update(run, machine, changed, queue_changed)
	if at_cabinet and machine.has("restock_started_msec"):
		var elapsed := now_msec - int(machine.restock_started_msec)
		if elapsed >= 0 and elapsed < VendingLayout.restock_msec(machine.restock_slots.size()):
			return _queue_update(run, machine, changed, queue_changed)
	if environment.get("archetype_id") == VendorTerms.GAS and VendorTerms.trip(run) > run.game_clock_minutes:
		return _queue_update(run, machine, changed, queue_changed)
	while delta > 0.000001:
		var ticket: Dictionary = machine.get("vince_ticket", {})
		if ticket.is_empty():
			var index := _next_scalper_slot(machine.stock, line == "behind")
			if index == -1:
				var left := float(machine.get("vince_leave_seconds", 2.0)) - delta
				machine["vince_leave_seconds"] = maxf(0, left)
				if left <= 0.000001:
					machine["departed_visit"] = machine.get("scalper_visit_token", "")
					if environment.get("archetype_id")==VendorTerms.GAS:
						machine["vince_finished_trip"] = VendorTerms.trip(run)
						run.narrative_flags["vince_gas_finished"] = machine.vince_finished_trip
						run.narrative_flags["vince_gas_back_at"] = run.game_clock_minutes + 2
					machine["scalper_present"] = false
					machine["scalper_knows_schedule"] = false
					if line == "behind":
						machine["line"] = "front"
					if is_same(environment, run.current_environment):
						_reconcile_scalper_membership(environment, run)
					changed = true
				break
			var slot: Dictionary = machine.stock[index]
			var key := "vince/%s/%s/%s" % [_machine_identity(environment), slot.type_id, slot.get("next_serial", 1)]
			ticket = _roll_ticket(_ticket_type(slot.type_id), run.create_rng(key), 0, key, false)
			_stamp_roll(run, environment, slot, ticket)
			slot.remaining = int(slot.remaining) - 1
			machine["vince_ticket"] = ticket
			machine["vince_seconds"] = DISPENSE_DURATION_MSEC / 1000.0
			machine["vince_leave_seconds"] = 2.0
			machine["last_dispense_id"] = ticket.copy_id
			machine["last_dispense_slot"] = index
			machine["dispense_started_msec"] = now_msec
			machine["last_dispense_events"] = _scratch_dispense_events_for_tickets([ticket], index)
			changed = true
		var spent := minf(delta, float(machine.vince_seconds))
		delta -= spent
		machine.vince_seconds = float(machine.vince_seconds) - spent
		if float(machine.vince_seconds) <= 0.000001:
			if environment.get("archetype_id")==VendorTerms.GAS: ticket.vendor_trip = VendorTerms.trip(run)
			TicketTrade.lot(run, ticket)
			machine.erase("vince_ticket")
			machine["last_dispense_id"] = ""
			machine["scalper_cleared_count"] = int(machine.get("scalper_cleared_count", 0)) + 1
			changed = true
	return _queue_update(run, machine, changed, queue_changed)


func _queue_update(run: RunState, machine: Dictionary, changed: bool, queue_changed: bool) -> Dictionary:
	if changed:
		return {"refresh_room": true}
	if queue_changed:
		return {"queue_heat": run.suspicion_level(), "alarm_tick_msec": _queue_alarm_time(run, machine)}
	return {}


# An empty hand can still offer cash for filed tickets. A live print
# needs the playable module to restore its foil and mask.
func wallet_overview(run: RunState, environment: Dictionary) -> Dictionary:
	var machine := _ensure_machine_state(run, environment, false)
	if not _dict_ref(machine.get("active_ticket")).is_empty():
		return {}
	return {
		"scratch_pending_payout": _pending_payout(machine),
		"scratch_winner_count": _ticket_count(machine.get("winner_pile")),
		"scratch_winner_pile": machine.get("winner_pile", []),
	}


func play_pocket_copy(run: RunState, id: String) -> bool:
	var wallet: Dictionary = run.narrative_flags.get(TicketTrade.WALLET, {})
	if not wallet.has(id):
		return false
	var machine := _ensure_machine_state(run, run.current_environment, true)
	if _vince_first(machine):
		return false
	var ticket: Dictionary = wallet[id]
	if ticket.get("paid", false) or TicketTrade.condition(ticket) == "No prize":
		return false
	wallet.erase(id)
	if ticket.get("settled", false):
		machine.winner_pile.append(ticket)
	elif (machine.active_ticket as Dictionary).is_empty():
		machine.active_ticket = ticket
	else:
		machine.pending_queue.append(ticket)
	_write_machine_state(run.current_environment, machine, run)
	return true


func _eligible_scalper_gift_ticket(machine: Dictionary) -> Dictionary:
	for source in ["tray_stack", "pending_queue"]:
		var tickets := _dictionary_array(machine.get(source, []))
		for index in range(tickets.size()):
			var ticket: Dictionary = tickets[index]
			if _ticket_is_unscratched(ticket):
				return {
					"source": source,
					"index": index,
					"ticket_id": str(ticket.get("id", "")),
					"ticket_name": str(ticket.get("display_name", "Scratch Ticket")),
				}
	var active := _dict_ref(machine.get("active_ticket", {}))
	if _ticket_is_unscratched(active):
		return {
			"source": "active_ticket",
			"index": -1,
			"ticket_id": str(active.get("id", "")),
			"ticket_name": str(active.get("display_name", "Scratch Ticket")),
		}
	return {}


func _consume_scalper_gift_ticket(machine: Dictionary, eligible: Dictionary) -> Dictionary:
	var source := str(eligible.get("source", ""))
	if source in ["tray_stack", "pending_queue"]:
		var tickets := _dictionary_array(machine.get(source, []))
		var index := int(eligible.get("index", -1))
		if index < 0 or index >= tickets.size() or not _ticket_is_unscratched(tickets[index] as Dictionary):
			return {}
		var consumed: Dictionary = tickets[index]
		tickets.remove_at(index)
		machine[source] = tickets
		return consumed
	if source == "active_ticket":
		var active := _dict_ref(machine.get("active_ticket", {}))
		if not _ticket_is_unscratched(active):
			return {}
		machine["active_ticket"] = {}
		machine["penalty_shields_remaining"] = 0
		return active
	return {}


static func _ticket_is_unscratched(ticket: Dictionary) -> bool:
	if ticket.is_empty() or bool(ticket.get("result_ready", false)):
		return false
	var regions_value: Variant = ticket.get("scratch_regions", [])
	if typeof(regions_value) == TYPE_ARRAY:
		for region_value in regions_value as Array:
			if typeof(region_value) != TYPE_DICTIONARY:
				continue
			var region: Dictionary = region_value
			var sample_total := maxi(0, int(region.get("sample_total", 0)))
			var remaining_units := maxi(0, int(region.get("mask_remaining_units", sample_total * 255)))
			if bool(region.get("revealed", false)) or float(region.get("coverage", 0.0)) > 0.0 or remaining_units < sample_total * 255:
				return false
	return true


func _write_machine_state(environment: Dictionary, machine: Dictionary, run_state: RunState = null, normalize_before_write: bool = true) -> void:
	var prior_scalper_present := false
	var prior_states_value: Variant = environment.get("game_states", {})
	if typeof(prior_states_value) == TYPE_DICTIONARY:
		var prior_machine_value: Variant = (prior_states_value as Dictionary).get(get_id(), {})
		if typeof(prior_machine_value) == TYPE_DICTIONARY:
			prior_scalper_present = bool((prior_machine_value as Dictionary).get("scalper_present", false))
	if normalize_before_write:
		_normalize_machine_state(machine, run_state)
	var portable := RunState.compact_portable_ticket_state(get_id(), _portable_ticket_player_state(machine), false)
	for field in ["active_ticket", "tray_stack", "pending_queue", "winner_pile", "loser_pile", "loser_archive_count", "pending_penalty", "penalty_shields_remaining", "last_settled_ticket", "last_settled_pile", "last_file_id", "file_started_msec", "last_sweep_id", "last_sweep_section", "sweep_started_msec"]:
		if portable.has(field):
			machine[field] = portable[field]
	var states := _game_states_for_write(environment)
	states[get_id()] = machine
	environment["game_states"] = states
	if run_state != null:
		run_state.remember_portable_ticket_state(get_id(), environment, portable)
	_reconcile_persisted_scalper_transition(environment, machine, run_state, prior_scalper_present)


func _game_states_for_write(environment: Dictionary) -> Dictionary:
	var value: Variant = environment.get("game_states", {})
	return (value as Dictionary).duplicate(false) if typeof(value) == TYPE_DICTIONARY else {}


func _ticket_result_summary(ticket: Dictionary) -> String:
	if ticket.is_empty() or not bool(ticket.get("result_ready", false)):
		return ""
	var payout := maxi(0, int(ticket.get("payout", 0)))
	if payout > 0 and ticket.has("foil_base_prize"):
		return "FOIL · $%d × 2 = $%d" % [ticket.foil_base_prize, payout]
	return "WIN $%d" % payout if payout > 0 else "NO WIN"


func _ticket_win_reason(ticket: Dictionary) -> String:
	if ticket.is_empty():
		return ""
	var result := _dict_ref(ticket.get("mechanic_result", {}))
	var payout := maxi(0, int(ticket.get("payout", 0)))
	match RegionModelScript.Series.layout(str(ticket.get("type_id", ""))):
		"two_fer":
			var symbols: Array = result.get("symbols", []) if typeof(result.get("symbols", [])) == TYPE_ARRAY else []
			for symbol_value in symbols:
				if symbols.count(symbol_value) >= 2:
					if RegionModelScript.Series.PRINTS.has(str(ticket.type_id)): return "Two symbols matched."
					return "Two %s symbols matched." % ("2FER" if symbol_value == "2FER" else str(symbol_value).to_lower())
			return "No two symbols matched."
		"lucky_7s":
			if bool(result.get("bonus", false)) and int(result.get("bonus_number", 0)) == 7:
				return "Bonus 7 paid $%d." % int(result.get("bonus_prize", 0))
			if bool(result.get("winning_seven", false)):
				return "Winning 7 pays every prize."
			var winners := 0
			for spot_value in _dictionary_array(result.get("your_numbers", [])):
				if bool((spot_value as Dictionary).get("winner", false)):
					winners += 1
			return "%d number%s paid." % [winners, "" if winners == 1 else "s"] if winners > 0 else "No number matched and no 7 appeared."
		"tic_tac_gold":
			var lines := _array_ref(result.get("completed_lines", [])).size()
			if bool(result.get("bonus", false)):
				return "Bonus GOLD paid%s." % (" with %d win line%s" % [lines, "" if lines == 1 else "s"] if lines > 0 else "")
			return "%d win line%s completed." % [lines, "" if lines == 1 else "s"] if lines > 0 else "No full WIN line."
		"crossword_corner":
			var words := int(result.get("word_count", 0))
			return "%d word%s completed." % [words, "" if words == 1 else "s"] if payout > 0 else "Fewer than three words completed."
		"bonus_bingo":
			var lines := int(result.get("line_count", 0))
			var blackouts := int(result.get("blackout_cards", 0))
			if blackouts > 0:
				return "%d blackout card%s paid." % [blackouts, "" if blackouts == 1 else "s"]
			return "%d bingo line%s paid." % [lines, "" if lines == 1 else "s"] if lines > 0 else "No bingo line completed."
		"high_roller_holdem":
			if bool(result.get("pocket_aces", false)):
				return "Pocket aces paid the full prize."
			if payout > 0:
				return "Your %s beat the dealer's %s." % [str(result.get("your_rank", "hand")).capitalize(), str(result.get("dealer_rank", "hand")).capitalize()]
			return "The dealer won with %s." % str(result.get("dealer_rank", "hand")).capitalize()
		"golden_vault":
			if bool(result.get("vault_win", false)) and bool(result.get("gold_bar", false)):
				return "Gold bar and final vault both opened."
			if bool(result.get("vault_win", false)):
				return "The final vault opened."
			if bool(result.get("gold_bar", false)):
				return "Gold bar paid every ladder rung."
			var hits := 0
			for rung_value in _dictionary_array(result.get("ladder", [])):
				if bool((rung_value as Dictionary).get("match", false)):
					hits += 1
			return "%d ladder rung%s matched." % [hits, "" if hits == 1 else "s"] if hits > 0 else "The vault stayed sealed."
	return "Ticket complete."


func _dispense_time_msec(run: RunState, ui: Dictionary) -> int:
	if ui.has("surface_presentation_time_msec"):
		return maxi(1, int(ui.surface_presentation_time_msec))
	return GameModule.deterministic_time_msec(run, ui)


func _scratch_dispense_events_for_tickets(tickets: Array, stock_index: int) -> Array:
	var result: Array = []
	for index in range(tickets.size()):
		if typeof(tickets[index]) != TYPE_DICTIONARY:
			continue
		var ticket: Dictionary = tickets[index]
		result.append({
			"ticket_id": str(ticket.get("id", "")),
			"ticket": _scratch_ticket_animation_payload(ticket),
			"slot": stock_index,
			"sequence_index": index,
			"start_msec": index * DISPENSE_DURATION_MSEC,
			"duration_msec": DISPENSE_DURATION_MSEC,
			"lift_arrive_msec": 470,
			"pickup_msec": 650,
			"lower_start_msec": 720,
			"tray_land_msec": 1360,
		})
	return result


func _scratch_ticket_animation_payload(ticket: Dictionary) -> Dictionary:
	var art := {"id":str(ticket.get("id", "")), "display_name":str(ticket.get("display_name", "Ticket"))}
	for field in ["type_id", "product", "series", "edition", "size_id", "foil"]:
		if ticket.has(field): art[field] = ticket[field]
	art["face"] = _copy_dict(ticket.get("face", {}))
	return art


func _scratch_empty_result(action_id: String, environment: Dictionary, message: String) -> Dictionary:
	return GameModule.build_action_result({
		"ok": false,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": 0,
		"deltas": GameModule.empty_result_deltas(),
		"won": false,
		"environment_id": str(environment.get("id", "")),
		"message": message,
	})


func environment_hook_is_recovery(hook_id: String, action_id: String) -> bool:
	return hook_id == "scratch_ticket_clerk" and action_id in ["", "redeem_scratch_winners", "cash_cabinet_winners"]
