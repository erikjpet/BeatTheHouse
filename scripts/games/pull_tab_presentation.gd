extends "res://scripts/games/pull_tab_room_game.gd"


const TICKET_STACK_VIEW_LIMIT := 9
const TRAY_COLUMN_VIEW_LIMIT := 8
const SORTED_PILE_VIEW_LIMIT := 10
const ACTIVE_DISPENSE_EVENT_LIMIT := 48
const RendererScript := preload("res://scripts/games/pull_tab_renderer.gd")
const PULL_TAB_DISPENSE_CHANNEL := MachineSpecScript.PULL_TAB_DISPENSE_CHANNEL
const PULL_TAB_REVEAL_CHANNEL := MachineSpecScript.PULL_TAB_REVEAL_CHANNEL
const PULL_TAB_REVEAL_TOTAL_MSEC := MachineSpecScript.PULL_TAB_REVEAL_TOTAL_MSEC
const PULL_TAB_FILE_CHANNEL := MachineSpecScript.PULL_TAB_FILE_CHANNEL
const PULL_TAB_FILE_DURATION_MSEC := 400
const PULL_TAB_COLLECT_TRAY_ACTION := MachineSpecScript.PULL_TAB_COLLECT_TRAY_ACTION
const PULL_TAB_FILE_TICKET_ACTION := MachineSpecScript.PULL_TAB_FILE_TICKET_ACTION
const PULL_TAB_AUTO_OPEN_ACTION := MachineSpecScript.PULL_TAB_AUTO_OPEN_ACTION
const PULL_TAB_GLIMMER_UI_STATE_KEYS := [
	"pull_tab_glimmer_initialized",
	"pull_tab_glimmer_enabled",
	"pull_tab_glimmer_session_ordinal",
	"pull_tab_glimmer_event_ordinal",
	"pull_tab_glimmer_next_due_msec",
	"pull_tab_glimmer_hide_due_msec",
]
const Sight := preload("res://scripts/games/cheats/sight.gd")
const Sleight := preload("res://scripts/games/cheats/sleight.gd")
const PULL_TAB_LOW_TICKET_RATIO := 0.12
const PULL_TAB_THIN_TICKET_RATIO := 0.25
const PULL_TAB_LAST_TICKET_COUNT := 12
var _pull_tab_glimmer_session_ordinal := 0
var _pull_tab_glimmer_target: Dictionary = {}
var _pull_tab_glimmer_target_machine_fingerprint := ""


func uses_room_focus() -> bool:
	return true


# Provides display/input state for the pull-tab cabinet without mutating state.
func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var machine := _read_machine_state(run_state, environment)
	_restore_purchase_order(machine)
	var wager_currency := GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var pending_payout := _pending_winner_payout(machine)
	var stack_count := _array_size(machine.get("ticket_stack", []))
	var tray_count := _array_size(machine.get("tray_stack", []))
	var winner_count := _array_size(machine.get("winner_pile", []))
	var loser_count := _array_size(machine.get("loser_pile", [])) + maxi(0, int(machine.get("loser_archive_count", 0)))
	var dispense_events := _dispense_event_view_list(machine, ui_state)
	var dispense_duration_msec := _dispense_animation_duration_msec(dispense_events)
	var last_dispense_id := str(machine.get("last_dispense_id", machine.get("last_ticket_id", "")))
	if dispense_events.is_empty():
		last_dispense_id = ""
	var dispense_started_msec := int(machine.get("dispense_started_msec", 0)) if not last_dispense_id.is_empty() else 0
	var reveal_animation_id := str(ui_state.get("pull_tab_reveal_animation_id", ""))
	var reveal_ticket_id := str(ui_state.get("pull_tab_reveal_animation_ticket_id", ""))
	var file_animation_id := str(ui_state.get("pull_tab_file_animation_id", ""))
	var file_ticket := _copy_dict(ui_state.get("pull_tab_file_animation_ticket", {}))
	var file_pile := str(ui_state.get("pull_tab_file_animation_pile", ""))
	var item_surface := _pull_tab_item_surface_state(machine, run_state, environment)
	var presentation_time_msec := _pull_tab_presentation_time_msec(ui_state, run_state)
	var sweep_start := int(machine.get("scan_started_msec", 0))
	var sweeping := sweep_start > 0 and presentation_time_msec >= sweep_start and presentation_time_msec - sweep_start < MachineSpecScript.PULL_TAB_SCAN_MSEC
	var counter_ritual := _pull_tab_counter_ritual(machine, run_state, environment)
	var glimmer_projection := _pull_tab_glimmer_public_projection(machine, environment, ui_state)
	var capacity := run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 0
	var deals := _deal_view_list(machine, run_state, item_surface)
	var cashout_heat := 0
	if winner_count > 0 and run_state != null:
		var winners := _array_view(machine.get("winner_pile", []))
		var risk := _redemption_context(machine, winners, run_state, environment, maxi(1, _ticket_cost_total(winners)))
		cashout_heat = int(risk.heat)
	var spec := GameModule.surface_spec({
		"surface_renderer": "pull_tab_machine",
		"room_focus_size": RendererScript.DESIGN,
		"surface_renderer_opaque": true,
		"surface_back_rect": {"x": 791, "y": 8, "w": 86, "h": 34},
		"surface_life": "counter_merchandise",
		"surface_cast": "counter_staff_and_stock",
		"counter_ritual": counter_ritual,
		"counter_phase": str(counter_ritual.get("phase", "selection")),
		"counter_actors": counter_ritual.get("actors", []),
		"counter_objects": counter_ritual.get("objects", []),
		"counter_attention": counter_ritual.get("attention", {}),
		"surface_controls_native": true,
		"surface_fixed_price_actions": true,
		"surface_stake_controls_required": false,
		"surface_time_msec": int(ui_state.get("surface_time_msec", dispense_started_msec)),
		"surface_presentation_time_msec": presentation_time_msec,
		"surface_animates_idle": true,
		"surface_embeds_outcomes": true,
		"surface_ui_preference_keys": PULL_TAB_GLIMMER_UI_STATE_KEYS,
		"reduce_motion": bool(ui_state.get("reduce_motion", false)),
		"machine_name": str(machine.get("machine_name", "Pull-Tab Counter Stock")),
		"wager_currency": wager_currency,
		"pull_tab_rules": "Buy a ticket, then peel its three windows top to bottom. Match three symbols on a row to win.",
		"pull_tab_format": "Deal flare: game, form, serial, ticket count, price, prize chart. Ticket: same form/serial plus three sealed windows.",
		"pull_tab_item_state": item_surface,
		"cheat_beat": Sleight.beat("penlight:%d" % int(item_surface.penlight_fx.at), str(item_surface.penlight_fx.cue)) if not item_surface.penlight_fx.is_empty() else {},
		"pull_tab_deals": deals,
		"pull_tab_set": _ticket_set_offer(deals, capacity),
		"pull_tab_staff": _counter_staff_label(environment),
		"pull_tab_cashout_heat": cashout_heat,
		"pull_tab_collect_column": int(ui_state.get("pull_tab_collect_column", 0)),
		"pull_tab_tray_column_counts": _tray_column_counts(machine),
		"pull_tab_pending_payout": pending_payout,
		"pull_tab_pending_payout_label": PlayerTextScript.format_currency_account_balance(wager_currency, pending_payout),
		"pull_tab_pending_payout_text": PlayerTextScript.format_currency_amount(wager_currency, pending_payout),
		"pull_tab_redeemable_count": winner_count,
		"pull_tab_winner_count": winner_count,
		"pull_tab_loser_count": loser_count,
		"pull_tab_stack_count": stack_count,
		"pull_tab_tray_count": tray_count,
		"pull_tab_stack_cursor": _stack_cursor(ui_state, stack_count),
		"pull_tab_active_ticket_id": _active_ticket_id(machine, ui_state),
		"pull_tab_last_ticket_id": str(machine.get("last_ticket_id", "")),
		"pull_tab_last_dispense_id": last_dispense_id,
		"pull_tab_dispense_events": dispense_events,
		"pull_tab_reveal_animation_id": reveal_animation_id,
		"pull_tab_reveal_animation_ticket_id": reveal_ticket_id,
		"pull_tab_file_animation_id": file_animation_id,
		"pull_tab_file_animation_ticket": file_ticket,
		"pull_tab_file_animation_pile": file_pile,
		"pull_tab_auto_open_active": bool(ui_state.get("pull_tab_auto_open_active", false)),
		"pull_tab_auto_open_total": int(ui_state.get("pull_tab_auto_open_total", 0)),
		"pull_tab_glimmer": glimmer_projection,
		"native_selected_surface_actions": _selected_surface_actions(ui_state),
		"surface_action_bindings": {
			"legal": {"action": "pull_tab_buy", "index": 0},
			"cheat": {"action": "pull_tab_detector_scan", "index": 0},
		},
		"surface_animation_channels": [
			GameModule.surface_animation_channel(
				MachineSpecScript.PULL_TAB_SCAN_CHANNEL,
				"scan:%d" % sweep_start if sweeping else "",
				MachineSpecScript.PULL_TAB_SCAN_MSEC, sweep_start, {"clock_source": "presentation"}
			),
			GameModule.surface_animation_channel(
				PULL_TAB_DISPENSE_CHANNEL,
				last_dispense_id,
				dispense_duration_msec,
				dispense_started_msec,
				{
					"clock_source": "presentation",
					"metadata": {"event_count": dispense_events.size(), "ticket_id": str(machine.get("last_ticket_id", ""))},
				}
			),
			GameModule.surface_animation_channel(
				MachineSpecScript.PULL_TAB_COLLECT_CHANNEL,
				str(ui_state.get("pull_tab_collected_id", "")), 320
			),
			GameModule.surface_animation_channel(
				PULL_TAB_REVEAL_CHANNEL,
				reveal_animation_id,
				int(ui_state.get("pull_tab_peel_duration_msec", PULL_TAB_REVEAL_TOTAL_MSEC)),
				0,
				{"metadata": {"ticket_id": reveal_ticket_id}}
			),
			GameModule.surface_animation_channel(
				PULL_TAB_FILE_CHANNEL,
				file_animation_id,
				PULL_TAB_FILE_DURATION_MSEC,
				0,
				{"metadata": {"ticket_id": str(file_ticket.get("id", "")), "pile": file_pile}}
			),
		],
		"surface_action_blocks": [
			{"actions": ["pull_tab_detector_scan", "pull_tab_buy", "pull_tab_buy_all"], "while_animation": MachineSpecScript.PULL_TAB_SCAN_CHANNEL, "reason": "Reading the columns…"},
			{"action": PULL_TAB_COLLECT_TRAY_ACTION, "while_animation": PULL_TAB_DISPENSE_CHANNEL},
			{"actions": ["pull_tab_reveal_next", "pull_tab_next_unopened", PULL_TAB_FILE_TICKET_ACTION, "pull_tab_prev", "pull_tab_next", "pull_tab_select", "pull_tab_latest"], "while_animation": PULL_TAB_REVEAL_CHANNEL},
			{"actions": ["pull_tab_reveal_next", "pull_tab_next_unopened", PULL_TAB_FILE_TICKET_ACTION, "pull_tab_prev", "pull_tab_next", "pull_tab_select", "pull_tab_latest"], "while_animation": PULL_TAB_FILE_CHANNEL},
		],
		"surface_ui_protected_regions": [{"x": 203, "y": 6, "w": 500, "h": 418}],
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "pull_tab_dispenser",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"pull_tab_buy": "ticket_dispenser",
				"pull_tab_buy_all": "ticket_dispenser",
				PULL_TAB_COLLECT_TRAY_ACTION: "ticket_navigation",
				PULL_TAB_AUTO_OPEN_ACTION: "ticket_navigation",
				PULL_TAB_FILE_TICKET_ACTION: "ticket_navigation",
				"pull_tab_prev": "ticket_navigation",
				"pull_tab_next": "ticket_navigation",
				"pull_tab_latest": "ticket_navigation",
				"pull_tab_select": "ticket_navigation",
				"pull_tab_next_unopened": "ticket_navigation",
				"pull_tab_detector_scan": "machine_button",
				"pull_tab_light_move": "ticket_navigation",
			},
			"state_sync": {
				"method": "pull_tab_dispense_state",
				"animation_channel": PULL_TAB_DISPENSE_CHANNEL,
			},
		}),
	})
	# Each view already owns a detached copy of its tickets.
	spec["pull_tab_stack"] = _ticket_stack_view(machine, ui_state)
	spec["pull_tab_tray_stack"] = _tray_ticket_view_list(machine)
	spec["pull_tab_winner_pile"] = _ticket_pile_view_list(machine, "winner_pile")
	spec["pull_tab_loser_pile"] = _ticket_pile_view_list(machine, "loser_pile")
	return spec


func draw_surface(surface, surface_state: Dictionary, _render_context: Dictionary = {}) -> bool:
	return RendererScript.draw(surface, surface_state)


# The master key takes one affordable ticket per live column, left to right.
# Quote and charge from the same selection, including partial sets.
func _ticket_set_offer(deals: Array, capacity: int) -> Dictionary:
	var indices: Array[int] = []
	var cost := 0
	for i in range(mini(PULL_TAB_MACHINE_COLUMN_COUNT, deals.size())):
		var deal: Dictionary = deals[i]
		var price := maxi(1, int(deal.get("price", 1)))
		if int(deal.get("remaining", 0)) > 0 and cost + price <= capacity:
			indices.append(i)
			cost += price
	return {"indices": indices, "cost": cost}


func _pull_tab_glimmer_public_projection(machine: Dictionary, environment: Dictionary, ui_state: Dictionary) -> Dictionary:
	var hidden := {"visible": false, "deal_index": -1, "offset": -1}
	if (
		not bool(ui_state.get("pull_tab_glimmer_initialized", false))
		or not bool(ui_state.get("pull_tab_glimmer_enabled", false))
		or int(ui_state.get("pull_tab_glimmer_session_ordinal", -1)) != _pull_tab_glimmer_session_ordinal
		or int(ui_state.get("pull_tab_glimmer_hide_due_msec", 0)) <= _pull_tab_glimmer_surface_time_msec(ui_state)
	):
		return hidden
	if _pull_tab_glimmer_target.is_empty():
		return hidden
	if _pull_tab_glimmer_target_machine_fingerprint != _pull_tab_glimmer_machine_fingerprint(machine, environment):
		return hidden
	var deal_index := int(_pull_tab_glimmer_target.get("deal_index", -1))
	var deals := _array_view(machine.get("deals", []))
	if deal_index < 0 or deal_index >= deals.size() or typeof(deals[deal_index]) != TYPE_DICTIONARY:
		return hidden
	var deal: Dictionary = deals[deal_index]
	if (
		str(deal.get("id", "")) != str(_pull_tab_glimmer_target.get("deal_id", ""))
		or str(deal.get("serial", "")) != str(_pull_tab_glimmer_target.get("serial", ""))
	):
		return hidden
	var ticket_number := int(_pull_tab_glimmer_target.get("ticket_number", -1))
	var offset := ticket_number - maxi(0, int(deal.get("unit_cursor", int(deal.get("initial_removed_count", 0))))) - 1
	var sleeve := _int_array(deal.get("ticket_sleeve", []))
	if offset < 0 or offset >= sleeve.size():
		return hidden
	var prize_index := int(_pull_tab_glimmer_target.get("prize_index", -1))
	if int(sleeve[offset]) != prize_index:
		return hidden
	var prizes := _dictionary_array(deal.get("prizes", []))
	if prize_index < 0 or prize_index >= prizes.size() or int((prizes[prize_index] as Dictionary).get("payout", 0)) <= 0:
		return hidden
	return {"visible": true, "deal_index": deal_index, "offset": offset}


func _pull_tab_glimmer_machine_fingerprint(machine: Dictionary, environment: Dictionary) -> String:
	var deal_identity: Array = []
	for deal_value in _array_view(machine.get("deals", [])):
		if typeof(deal_value) != TYPE_DICTIONARY:
			continue
		var deal: Dictionary = deal_value
		deal_identity.append({
			"id": str(deal.get("id", "")),
			"serial": str(deal.get("serial", "")),
			"form": str(deal.get("form", "")),
			"ticket_count": int(deal.get("ticket_count", 0)),
			"initial_removed_count": int(deal.get("initial_removed_count", 0)),
		})
	var public_identity := {
		"game_id": get_id(),
		"state_key": transient_state_key_context(),
		"environment_id": str(environment.get("id", "")),
		"archetype_id": str(environment.get("archetype_id", "")),
		"world_node_id": str(environment.get("world_node_id", environment.get("node_id", ""))),
		"machine_name": str(machine.get("machine_name", "")),
		"deals": deal_identity,
	}
	return JSON.stringify(public_identity).sha256_text()


# Drunk timing scales Auto Open, not the real-time glimmer.
func _pull_tab_glimmer_surface_time_msec(ui_state: Dictionary) -> int:
	return int(ui_state.get("surface_time_msec", Time.get_ticks_msec()))


func _deal_view_list(machine: Dictionary, run_state: RunState, item_surface: Dictionary) -> Array:
	var result: Array = []
	var deals := _array_view(machine.get("deals", []))
	var marks := {}
	for mark: Dictionary in item_surface.xray_targets:
		marks[int(mark.deal_index)] = mark
	var detector_highlight_index := int(item_surface.get("tab_detector_highlight_index", -1))
	for index in range(deals.size()):
		if typeof(deals[index]) != TYPE_DICTIONARY:
			continue
		var deal: Dictionary = deals[index]
		var price := int(deal.get("price", 1))
		var remaining := int(deal.get("remaining", 0))
		var prizes := _array_view(deal.get("prizes", []))
		var tension := _deal_tension_state(deal)
		var xray_target: Dictionary = marks.get(index, {})
		var view: Dictionary = {
			"id": str(deal.get("id", "")),
			"index": index,
			"display_name": str(deal.get("display_name", "")),
			"theme": str(deal.get("theme", "")),
			"form": str(deal.get("form", "")),
			"serial": str(deal.get("serial", "")),
			"price": price,
			"ticket_count": int(deal.get("ticket_count", remaining)),
			"remaining": remaining,
			"sold": int(deal.get("sold", 0)),
			"initial_removed_count": int(deal.get("initial_removed_count", 0)),
			"enabled": run_state != null and run_state.wager_capacity_for_game(get_id()) >= price and remaining > 0,
			"prize_rows": _prize_rows_for_view(prizes),
			"palette": _copy_dict(deal.get("palette", {})),
			"xray_target": xray_target,
			"tab_detector_highlight": index == detector_highlight_index,
			"tab_detector_active": bool(item_surface.get("tab_detector_active", false)),
			"tab_detector_next_heat": int(item_surface.get("tab_detector_next_heat", TAB_DETECTOR_BASE_HEAT)),
		}
		for key in tension.keys():
			view[key] = tension[key]
		result.append(view)
	return result


func _deal_tension_state(deal: Dictionary) -> Dictionary:
	var ticket_count := maxi(1, int(deal.get("ticket_count", DEFAULT_DEAL_COUNT)))
	var remaining := clampi(int(deal.get("remaining", 0)), 0, ticket_count)
	var remaining_percent := int(round(100.0 * float(remaining) / float(ticket_count)))
	if remaining <= 0:
		return {
			"tension_state": "sold_out",
			"tension_label": "SOLD OUT",
			"last_tickets": false,
			"remaining_percent": 0,
		}
	var last_threshold := maxi(3, mini(PULL_TAB_LAST_TICKET_COUNT, int(round(float(ticket_count) * PULL_TAB_LOW_TICKET_RATIO))))
	if remaining <= last_threshold:
		return {
			"tension_state": "last_tickets",
			"tension_label": "LAST %d" % remaining,
			"last_tickets": true,
			"remaining_percent": remaining_percent,
		}
	if float(remaining) / float(ticket_count) <= PULL_TAB_THIN_TICKET_RATIO:
		return {
			"tension_state": "thin",
			"tension_label": "%d LEFT" % remaining,
			"last_tickets": false,
			"remaining_percent": remaining_percent,
		}
	return {
		"tension_state": "stocked",
		"tension_label": "%d LEFT" % remaining,
		"last_tickets": false,
		"remaining_percent": remaining_percent,
	}


# A carried hand still belongs to its original counter. No stock is generated
# and no redemption is offered while the player is away from the machine.
func wallet_environment(run: RunState, key: String) -> Dictionary:
	var pile: Dictionary = run.portable_ticket_piles.get(get_id(), {}).get(key, {})
	if pile.get("ticket_stack", []).is_empty(): return {}
	var origin := {
		"id": pile.get("origin_environment_id", ""), "world_node_id": pile.get("origin_world_node_id", ""),
		"archetype_id": pile.get("origin_archetype_id", ""), "display_name": pile.get("origin_name", ""),
		"inventory_mat": true, "game_states": {get_id(): {"deals": [], "item_state": {}}},
	}
	if RunState.portable_ticket_origin_key(origin) != key: return {}
	return origin


func mat_tickets(run: RunState, environment: Dictionary, ui_state: Dictionary) -> Array[Dictionary]:
	var machine := _read_machine_state(run, environment, Preview.ROOM)
	_restore_purchase_order(machine)
	var tickets: Array = machine.ticket_stack
	var reveals: Dictionary = ui_state.get("pull_tab_reveals", {})
	var currency := GameModule.presentation_currency_for_game(run, get_id(), environment)
	var cards: Array[Dictionary] = []
	for i in tickets.size():
		var ticket: Dictionary = tickets[i]
		var opened: bool = maxi(int(ticket.get("revealed_count", 0)), int(reveals.get(ticket.id, 0))) >= ticket.rows.size()
		var won := opened and int(ticket.payout) > 0
		var value := PlayerTextScript.format_currency_amount(currency, ticket.payout) if won else ""
		var order := int(ticket.purchase_order)
		cards.append({
			"pull_tab": true, "id": ticket.id, "name": ticket.display_name, "palette": _copy_dict(ticket.palette),
			"stack_index": i, "order": order,
			"collection": "Purchase %03d" % order,
			"attributes": "%s   /   %s   /   %s" % [PlayerTextScript.format_currency_amount(currency, ticket.price), ticket.serial, ticket.ticket_number],
			"opened": opened, "won": won, "rows": _copy_array(ticket.rows) if opened else [],
			"read_mark": str(ticket.get("read_mark", "")),
			"note": "Won " + value if won else "No match" if opened else str(ticket.read_mark) + " mark" if ticket.has("read_mark") else "Sealed",
		})
	return cards


func _ticket_stack_view(machine: Dictionary, ui_state: Dictionary) -> Array:
	var tickets := _array_view(machine.get("ticket_stack", []))
	var reveals := _copy_dict(ui_state.get("pull_tab_reveals", {}))
	var reveal_ticket_id := str(ui_state.get("pull_tab_reveal_animation_ticket_id", ""))
	var reveal_animation_id := str(ui_state.get("pull_tab_reveal_animation_id", ""))
	var result: Array = []
	if tickets.is_empty():
		return result
	var cursor := _stack_cursor(ui_state, tickets.size())
	var source_indices := [cursor]
	var radius := 1
	while source_indices.size() < mini(tickets.size(), TICKET_STACK_VIEW_LIMIT):
		var right := cursor + radius
		if right < tickets.size():
			source_indices.append(right)
		if source_indices.size() >= mini(tickets.size(), TICKET_STACK_VIEW_LIMIT):
			break
		var left := cursor - radius
		if left >= 0:
			source_indices.append(left)
		radius += 1
		if left < 0 and right >= tickets.size():
			break
	for source_index in source_indices:
		var ticket := _ticket_dict(tickets[source_index])
		if ticket.is_empty():
			continue
		var ticket_id := str(ticket.get("id", ""))
		var row_count := _array_size(ticket.get("rows", []))
		var revealed := maxi(clampi(int(ticket.get("revealed_count", 0)), 0, row_count), clampi(int(reveals.get(ticket_id, 0)), 0, row_count))
		var deal := _deal_for_ticket(machine, ticket)
		var ticket_view := _ticket_display_payload(ticket, deal)
		ticket_view["stack_index"] = source_index
		ticket_view["selected"] = source_index == cursor
		ticket_view["revealed_count"] = revealed
		ticket_view["fully_revealed"] = revealed >= row_count
		if ticket_id == reveal_ticket_id:
			ticket_view["reveal_animation_id"] = reveal_animation_id
		result.append(ticket_view)
	return result


func _tray_ticket_view_list(machine: Dictionary) -> Array:
	var tray := _array_view(machine.get("tray_stack", []))
	var visible_by_column: Array = []
	for _column in range(PULL_TAB_MACHINE_COLUMN_COUNT):
		visible_by_column.append([])
	for index in range(tray.size() - 1, -1, -1):
		if typeof(tray[index]) != TYPE_DICTIONARY:
			continue
		var source_ticket: Dictionary = tray[index]
		var deal_index := _deal_index_for_ticket(machine, source_ticket)
		var column_tickets: Array = visible_by_column[deal_index]
		if column_tickets.size() >= TRAY_COLUMN_VIEW_LIMIT:
			continue
		var ticket := _ticket_dict(source_ticket)
		if ticket.is_empty():
			continue
		var deal := _deal_for_ticket(machine, ticket)
		var previous_rows: Array = [] if column_tickets.is_empty() else column_tickets.back().prize_rows
		var ticket_view := _ticket_display_payload(ticket, deal, previous_rows)
		ticket_view["deal_index"] = deal_index
		ticket_view["tray_index"] = index
		ticket_view["revealed_count"] = 0
		ticket_view["fully_revealed"] = false
		column_tickets.append(ticket_view)
	var result: Array = []
	for deal_index in range(PULL_TAB_MACHINE_COLUMN_COUNT):
		var column_tickets: Array = visible_by_column[deal_index]
		column_tickets.reverse()
		result.append_array(column_tickets)
	return result


func _tray_column_counts(machine: Dictionary) -> Array:
	var counts: Array = []
	for _column in range(PULL_TAB_MACHINE_COLUMN_COUNT):
		counts.append(0)
	for value in _array_view(machine.get("tray_stack", [])):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var deal_index := _deal_index_for_ticket(machine, value as Dictionary)
		counts[deal_index] = int(counts[deal_index]) + 1
	return counts


func _deal_index_for_ticket(machine: Dictionary, ticket: Dictionary) -> int:
	if ticket.has("deal_index"):
		return clampi(int(ticket.get("deal_index", 0)), 0, PULL_TAB_MACHINE_COLUMN_COUNT - 1)
	var deal_id := str(ticket.get("deal_id", ""))
	var deals := _array_view(machine.get("deals", []))
	for index in range(deals.size()):
		if typeof(deals[index]) != TYPE_DICTIONARY:
			continue
		if str((deals[index] as Dictionary).get("id", "")) == deal_id:
			return clampi(index, 0, PULL_TAB_MACHINE_COLUMN_COUNT - 1)
	return 0


func _queue_dispense_events(machine: Dictionary, tickets: Array, deal_indices: Array, now_msec: int = -1) -> void:
	if now_msec < 0:
		now_msec = Time.get_ticks_msec()
	var started_msec := int(machine.get("dispense_started_msec", 0))
	var active_events := _active_dispense_events(machine, now_msec)
	if started_msec <= 0 or active_events.is_empty():
		started_msec = now_msec
		active_events = []
	var start_offset_msec := maxi(0, now_msec - started_msec)
	# Overlap adjacent columns but keep rapid purchases in the same order as
	# the paper in the tray. A second press must not overtake a four-pack.
	if not active_events.is_empty():
		start_offset_msec = maxi(start_offset_msec, int(active_events.back().start_msec) + PULL_TAB_DISPENSE_STAGGER_MSEC)
	var new_events := _dispense_events_for_tickets(tickets, deal_indices, start_offset_msec, active_events.size())
	active_events.append_array(new_events)
	if active_events.size() > ACTIVE_DISPENSE_EVENT_LIMIT:
		active_events = active_events.slice(active_events.size() - ACTIVE_DISPENSE_EVENT_LIMIT, active_events.size())
	machine["dispense_started_msec"] = started_msec
	machine["last_dispense_id"] = "dispense_batch:%d" % started_msec
	machine["last_dispense_events"] = active_events


func _dispense_events_for_tickets(tickets: Array, deal_indices: Array, base_start_msec: int = 0, sequence_offset: int = 0) -> Array:
	var events: Array = []
	for index in range(tickets.size()):
		if typeof(tickets[index]) != TYPE_DICTIONARY:
			continue
		var ticket: Dictionary = tickets[index]
		var deal_index := int(deal_indices[index]) if index < deal_indices.size() else index
		var start_msec := maxi(0, base_start_msec) + index * PULL_TAB_DISPENSE_STAGGER_MSEC
		events.append({
			"ticket_id": str(ticket.get("id", "")),
			"ticket": _ticket_animation_payload(ticket),
			"deal_index": clampi(deal_index, 0, PULL_TAB_MACHINE_COLUMN_COUNT - 1),
			"sequence_index": sequence_offset + index,
			"start_msec": start_msec,
			"drop_start_msec": PULL_TAB_DISPENSE_DROP_START_MSEC,
			"drop_duration_msec": PULL_TAB_DISPENSE_DROP_DURATION_MSEC,
		})
	return events


func _dispense_event_view_list(machine: Dictionary, ui_state: Dictionary = {}) -> Array:
	var now_msec := int(machine.get("dispense_started_msec", 0))
	if ui_state.has("surface_presentation_time_msec") or ui_state.has("surface_time_msec"):
		now_msec = maxi(1, _pull_tab_presentation_time_msec(ui_state))
	# The counter preview has already normalized and detached the event list.
	return _active_dispense_events(machine, now_msec, true)


func _pull_tab_presentation_time_msec(ui_state: Dictionary, run_state: RunState = null) -> int:
	if ui_state.has("surface_presentation_time_msec"):
		return maxi(1, int(ui_state.get("surface_presentation_time_msec", 0)))
	return GameModule.deterministic_time_msec(run_state, ui_state)


func _active_dispense_events(machine: Dictionary, now_msec: int, normalized: bool = false) -> Array:
	var started_msec := int(machine.get("dispense_started_msec", 0))
	# An old visual receipt must not keep purchased tickets trapped in the tray.
	if started_msec <= 0 or now_msec < started_msec:
		return []
	var elapsed_msec := maxi(0, now_msec - started_msec)
	var result: Array = []
	var events: Array = machine.last_dispense_events if normalized else _dispense_event_array(machine.get("last_dispense_events", []))
	for event: Dictionary in events:
		var event_end_msec := _dispense_end(event)
		if elapsed_msec <= event_end_msec:
			result.append(event)
	if result.size() > ACTIVE_DISPENSE_EVENT_LIMIT:
		return result.slice(result.size() - ACTIVE_DISPENSE_EVENT_LIMIT, result.size())
	return result


func _dispense_end(event: Dictionary) -> int:
	return int(event.start_msec) + int(event.drop_start_msec) + int(event.drop_duration_msec)


func _dispense_animation_duration_msec(events: Array) -> int:
	var end := 0
	for event in events:
		end = maxi(end, _dispense_end(event))
	return end


func _ticket_pile_view_list(machine: Dictionary, pile_name: String) -> Array:
	var tickets := _array_view(machine.get(pile_name, []))
	var result: Array = []
	var start_index := maxi(0, tickets.size() - SORTED_PILE_VIEW_LIMIT)
	for ticket_index in range(start_index, tickets.size()):
		var view := _ticket_dict(tickets[ticket_index])
		if view.is_empty():
			continue
		view["pile"] = pile_name
		view["stack_index"] = ticket_index
		view["pile_depth_index"] = maxi(0, int(view.get("pile_depth_index", ticket_index)))
		result.append(view)
	return result


func _ticket_cost_total(tickets: Array) -> int:
	var total := 0
	for ticket_value in tickets:
		if typeof(ticket_value) == TYPE_DICTIONARY:
			total += maxi(1, int((ticket_value as Dictionary).get("price", 1)))
	return total


func _pull_tab_remaining_count(machine: Dictionary) -> int:
	var total := 0
	for deal_value in _array_view(machine.get("deals", [])):
		total += maxi(0, int((deal_value as Dictionary).get("remaining", 0)))
	return total


func _pull_tab_counter_ritual(machine: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var winners := _array_view(machine.get("winner_pile", []))
	var losers := _array_view(machine.get("loser_pile", []))
	var play_stack := _array_view(machine.get("ticket_stack", []))
	var tray := _array_view(machine.get("tray_stack", []))
	var suspicion := run_state.suspicion_level() if run_state != null else 0
	var transaction := _copy_dict(machine.get("last_counter_transaction", {}))
	var remaining_count := _pull_tab_remaining_count(machine)
	var phase := "selection"
	if not winners.is_empty():
		phase = "redemption_ready"
	elif not play_stack.is_empty():
		phase = "play"
	elif not tray.is_empty() or str(transaction.get("phase", "")) == "handover":
		phase = "handover"
	var staff_state := "idle"
	if suspicion >= 70:
		staff_state = "refusing"
	elif suspicion >= 45:
		staff_state = "suspicious"
	elif suspicion >= 20:
		staff_state = "watching"
	elif phase == "redemption_ready":
		staff_state = "paying_out"
	elif phase == "handover":
		staff_state = "serving"
	elif remaining_count <= 0:
		staff_state = "bored"
	var deal_rows: Array = []
	for deal_value in _array_view(machine.get("deals", [])):
		var deal: Dictionary = deal_value
		deal_rows.append({
			"deal_id": str(deal.get("id", "")),
			"remaining": maxi(0, int(deal.get("remaining", 0))),
			"material_energy": "lit" if int(deal.get("remaining", 0)) > 0 else "spent",
		})
	return {
		"version": 1,
		"phase": phase,
		"actors": [{
			"id": "counter_staff",
			"label": _redeemer_label(environment),
			"state": staff_state,
			"material_energy": "alert" if staff_state in ["watching", "suspicious", "refusing"] else "working" if staff_state in ["serving", "paying_out"] else "ambient",
		}],
		"objects": [
			{"id": "deal_rack", "state": "stocked" if remaining_count > 0 else "empty", "stock": deal_rows, "material_energy": "interactive" if remaining_count > 0 else "spent"},
			{"id": "counter", "state": phase, "material_energy": "active" if phase in ["handover", "redemption_ready"] else "ambient"},
			{"id": "losing_tab_pile", "count": losers.size() + maxi(0, int(machine.get("loser_archive_count", 0))), "visible": true, "material_energy": "spent"},
		],
		"transaction": transaction,
		"attention": {"tier": staff_state, "suspicion": suspicion, "reveals_hidden_outcomes": false},
	}


func _active_ticket_id(machine: Dictionary, ui_state: Dictionary) -> String:
	var tickets := _array_view(machine.get("ticket_stack", []))
	if tickets.is_empty():
		return ""
	var cursor := _stack_cursor(ui_state, tickets.size())
	if cursor >= 0 and cursor < tickets.size() and typeof(tickets[cursor]) == TYPE_DICTIONARY:
		return str((tickets[cursor] as Dictionary).get("id", ""))
	return ""


func _stack_cursor(ui_state: Dictionary, ticket_count: int) -> int:
	if ticket_count <= 0:
		return 0
	return clampi(int(ui_state.get("pull_tab_stack_cursor", 0)), 0, ticket_count - 1)


func _selected_surface_actions(ui_state: Dictionary) -> Array:
	var action_id := str(ui_state.get("selected_action_id", ""))
	var action_kind := str(ui_state.get("selected_action_kind", ""))
	if action_id == "buy_tab" and action_kind == "legal":
		return ["pull_tab_buy"]
	if action_id == "tab_detector_scan" and action_kind == "cheat":
		return ["pull_tab_detector_scan"]
	return []
