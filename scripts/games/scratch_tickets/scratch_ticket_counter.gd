extends "res://scripts/games/scratch_tickets/scratch_ticket_room_game.gd"

# Vince's line and wallet payouts run without loading the player's
# purchase, scratching and filing rules.

const TicketRoll := preload("res://scripts/core/tickets/scratch_ticket_roll.gd")
const VendingLayout := preload("res://scripts/games/scratch_tickets/scratch_vending_layout.gd")
const FEEDER_LEAD_MINUTES := 12
const TicketMarket := preload("res://scripts/core/tickets/scratch_ticket_market.gd")
const BIG_WIN_THRESHOLD := TicketTrade.BIG_WIN_THRESHOLD
var _alarm_run_id := 0
var _alarm_tick_msec := -1
var _queue_heat_pulse_left := 0.0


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
