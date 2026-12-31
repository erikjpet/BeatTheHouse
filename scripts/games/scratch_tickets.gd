class_name ScratchTicketsGame
extends "res://scripts/games/scratch_tickets/scratch_ticket_sales.gd"


const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const BackgroundRendererScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_background_renderer.gd")
const IconRendererScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_icon_renderer.gd")
const FoilRendererScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_foil_renderer.gd")
const SURFACE_DESIGN_SIZE := Vector2(VisualStyleScript.GAME_BOARD_SIZE)
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const C_YELLOW := VisualStyleScript.YELLOW
const C_PINK := VisualStyleScript.PINK
const SCRUB_ACTION := "scratch_scrub"
const SCRATCH_ALL_ACTION := "scratch_all"
const FILE_TICKET_ACTION := "scratch_file_ticket"
const DISCARD_TICKET_ACTION := "scratch_discard"
const COLLECT_TRAY_ACTION := "scratch_collect_tray"
const DISPENSE_CHANNEL := "scratch_ticket_dispense"
const FILE_CHANNEL := "scratch_ticket_file"
const SWEEP_CHANNEL := "scratch_box_pop"
const FILE_DURATION_MSEC := 620
const SWEEP_DURATION_MSEC := 220
const SCRATCH_AUDIO_LOOP := "scratch_paper_foley_loop"
const SCRATCH_POP_CUE := "scratch_box_pop"
const MACHINE_RECT := Rect2(18, 13, 278, 404)
const WASTE_BASKET := Rect2(MACHINE_RECT.position + Vector2(205, 319), Vector2(57, 72))
const PLAY_SURFACE_RECT := Rect2(306, 48, 586, 370)
const DEFAULT_TICKET_RECT := Rect2(422, 54, 354, 356)
const STATUS_HUD_RECT := Rect2(306, 8, 460, 34)
const WIN_PILE_RECT := Rect2(33, 331, 82, 56)
const LOSS_PILE_RECT := Rect2(131, 331, 82, 56)
const COLLECTION_TOTAL := 7
const DEFAULT_BRUSH_RADIUS := 15.0
const DISCARD_ARM_DISTANCE := 120.0
const DISCARD_DROP_DISTANCE := 190.0
const QUEUE_HEAT_PULSE_SEC := 1.5

static var machine_renderer: Script:
	get:
		if machine_renderer == null:
			machine_renderer = load(GameModuleRegistry.SCRATCH_MACHINE_RENDERER_PATH) as Script
		return machine_renderer
static var mat_renderer: Script
var _foil_renderer := FoilRendererScript.new()
var active_ticket_rect := DEFAULT_TICKET_RECT


static func _ensure_mat_renderer() -> void:
	if mat_renderer == null:
		mat_renderer = load("res://scripts/games/scratch_tickets/scratch_mat_renderer.gd") as Script


func uses_room_focus() -> bool:
	return true


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, true)
	machine.erase("restock_started_msec")
	_alarm_tick_msec = -1
	_queue_heat_pulse_left = 0.0
	machine["watched_restock"] = int(machine.get("restock_cursor_absolute_minute", -1))
	if str(machine.get("line","")).is_empty():
		machine.line = "behind" if _vince_first(machine) else "front"
		if not (machine.tray_stack as Array).is_empty(): machine.line = "checkout"
	var stock := _stock_view(machine)
	# Warm the layouts a player can buy before the dispense animation starts.
	for slot_value in stock:
		var slot: Dictionary = slot_value
		if not slot.has("product") and int(slot.get("remaining", 0)) > 0:
			MaskScript.prime(_ticket_type(str(slot.get("type_id", ""))))
	var result := super.enter(run_state, environment)
	result["message"] = "The scratcher vending machine hums beside %s's sales counter. The camera tracks the queue. Each second in line adds Heat. Take your order to the inventory mat to scratch it." % _redeemer_label(environment)
	result["scratch_stock_count"] = stock.size()
	result["scratch_stock_available"] = _stock_total(machine)
	result["scratch_scalper_present"] = bool(machine.get("scalper_present", false))
	return result


func present_queue_heat_pulse() -> void:
	_queue_heat_pulse_left = QUEUE_HEAT_PULSE_SEC


func queue_heat_glow(reduce_motion: bool) -> float:
	if _queue_heat_pulse_left <= 0.0:
		return 0.0
	if reduce_motion:
		return 0.8
	var elapsed := QUEUE_HEAT_PULSE_SEC - _queue_heat_pulse_left
	var rise := lerpf(0.25, 1.0, smoothstep(0.0, 0.26, elapsed))
	return rise * (1.0 - smoothstep(0.65, QUEUE_HEAT_PULSE_SEC, elapsed))


func _surface_rows(value: Variant) -> Array:
	# surface_spec owns the deep copy. Keep the same filter for older saves.
	var rows: Array = []
	for row in _array_ref(value):
		if row is Dictionary:
			rows.append(row)
	return rows


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var machine := _room_machine_summary(run_state, environment)
	var inventory_mat := bool(environment.get("inventory_mat", false))
	var active_ticket := _dict_ref(machine.get("active_ticket", {}))
	# Only the mat displays the playable ticket. For cabinet totals the
	# foil correction changes scalar fields and mask upgrades replace
	# whole arrays, so the cabinet can read the existing mask in place.
	if not inventory_mat:
		active_ticket = active_ticket.duplicate(false)
		machine["active_ticket"] = active_ticket
	if not active_ticket.is_empty():
		TicketMarket.apply_foil_prize(active_ticket)
		# Commit purchase outcomes before allocating the render mask.
		_ensure_ticket_regions(active_ticket)
	var stock := _stock_view(machine)
	# The tray paints the same sealed prints as the lift. Keep the play
	# data in the machine until collection.
	var tray := _surface_rows(machine.get("tray_stack", [])).map(_scratch_ticket_animation_payload)
	var queue := _surface_rows(machine.get("pending_queue", []))
	var crumbs := _surface_rows(ui_state.get("scratch_crumbs", []))
	var discovered := _active_discovered_ticket_types(_string_array(run_state.narrative_flags.get("scratch_ticket_types_discovered", [])) if run_state != null else [])
	var collection_complete := discovered.size() >= COLLECTION_TOTAL
	var last_dispense_id := str(machine.get("last_dispense_id", ""))
	var dispense_events := _scratch_dispense_event_array(machine.get("last_dispense_events", []), int(machine.get("last_dispense_slot", -1)))
	var dispense_duration_msec := _scratch_dispense_duration_msec(dispense_events)
	var dispense_can_animate := _scratch_dispense_can_animate(machine, ui_state)
	var dispense_start := int(machine.get("dispense_started_msec", 0))
	var dispense_offset := 0
	if not (machine.get("vince_ticket", {}) as Dictionary).is_empty() or machine.get("line", "") == "checkout":
		var remaining := float(machine.get("vince_seconds", 0)) if not (machine.get("vince_ticket", {}) as Dictionary).is_empty() else float(machine.get("checkout_seconds", 0))
		dispense_offset = clampi(dispense_duration_msec - roundi(remaining * 1000), 0, dispense_duration_msec)
		dispense_start = _dispense_time_msec(run_state, ui_state)
	var last_file_id := str(machine.get("last_file_id", ""))
	var reduce_motion := _reduce_motion_enabled(ui_state)
	var compact_mode := _small_screen_enabled(ui_state)
	var compact_tab := str(ui_state.get("scratch_compact_tab", "ticket" if not active_ticket.is_empty() else "machine"))
	if compact_tab not in ["machine", "ticket"]:
		compact_tab = "ticket" if not active_ticket.is_empty() else "machine"
	var sweep_duration := 0 if reduce_motion else SWEEP_DURATION_MSEC
	_configure_active_ticket_layout(active_ticket)
	var result_ready := bool(active_ticket.get("result_ready", false))
	var cabinet_quote := {} if run_state == null or environment.get("inventory_mat", false) else TicketTrade.winner_quote(run_state)
	var counter_ritual := _scratch_counter_ritual(machine, active_ticket, run_state, environment)
	var spec := GameModule.surface_spec({
		"inventory_mat": inventory_mat,
		"print_label": TicketTrade.label(active_ticket) if not active_ticket.is_empty() else "",
		"surface_renderer": "scratch_tickets",
		"surface_life": "scratch_vending_machine",
		"surface_cast": "counter_staff_and_machine",
		"counter_ritual": counter_ritual,
		"counter_phase": str(counter_ritual.get("phase", "selection")),
		"counter_actors": counter_ritual.get("actors", []),
		"counter_objects": counter_ritual.get("objects", []),
		"counter_attention": counter_ritual.get("attention", {}),
		"surface_controls_native": true,
		"surface_fixed_price_actions": true,
		"surface_stake_controls_required": false,
		"surface_animates_idle": true,
		"surface_embeds_outcomes": true,
		"surface_realtime_state_refresh": false,
		"surface_pointer_coalesce_moves": true,
		"machine_name": str(machine.get("machine_name", "Highway Scratch Center")),
		"scratch_stock": stock,
		"scratch_stock_available": _stock_total(machine),
		"scratch_restock_interval_minutes": RESTOCK_INTERVAL_MINUTES,
		"scratch_restock_schedule_public": false,
		"scratch_scalper_present": bool(machine.get("scalper_present", false)),
		"line": str(machine.get("line", "")),
		"last_delivery": str(machine.get("last_delivery", "")),
		"restock_slots": machine.get("restock_slots", []),
		"restock_event_count": int(machine.get("restock_event_count", 0)),
		"restock_result": _restock_result(machine),
		"restock_started_msec": int(machine.get("restock_started_msec", -1)) if int(ui_state.get("scratch_settled_restock", -1)) != int(machine.get("watched_restock", -1)) else -1,
		"feeder_ready": bool(machine.get("feeder_ready", false)),
		"queue_heat": run_state.suspicion_level() if run_state != null else 0,
		"alarm_tick_msec": _queue_alarm_time(run_state, machine),
		"scratch_ticket": active_ticket if inventory_mat else {},
		"scratch_tray_stack": tray,
		"scratch_tray_count": tray.size(),
		"sealed_dispense": machine.get("sealed_dispense", false),
		"scratch_tray_ready": not tray.is_empty() and float(machine.get("checkout_seconds", 0.0)) <= 0.001,
		# The waiting stack is drawn on the play mat only.
		"scratch_queue": queue if inventory_mat else [],
		"scratch_queue_count": queue.size(),
		"scratch_result_ready": result_ready,
		"scratch_result_summary": _ticket_result_summary(active_ticket),
		"scratch_result_reason": _ticket_win_reason(active_ticket) if result_ready else "",
		"scratch_pending_payout": _pending_payout(machine),
		"cabinet_cashout": int(cabinet_quote.get("gross", 0)),
		"scratch_current_winnings": _visible_pending_payout(machine),
		"scratch_active_price": int(active_ticket.get("price", 0)),
		"scratch_winner_count": _ticket_count(machine.get("winner_pile")),
		"scratch_loser_count": _ticket_count(machine.get("loser_pile")) + maxi(0, int(machine.get("loser_archive_count", 0))),
		"scratch_winner_pile": machine.get("winner_pile", []),
		"scratch_loser_pile": machine.get("loser_pile", []),
		"scratch_last_settled_ticket": _copy_dict(machine.get("last_settled_ticket", {})),
		"scratch_last_settled_pile": str(machine.get("last_settled_pile", "")),
		"scratch_machine_style": "physical_lottery_vending_cabinet",
		"scratch_machine_art_features": ["floor_unit", "jackpot_marquee", "glass_stock_rows", "touch_selection_console", "foil_pack_display", "selection_buttons", "motorized_lift_rails", "moving_pickup_shelf", "dispensing_tray", "waste_basket", "security_camera"],
		"scratch_ticket_face_style": "strict_three_layer_printed_ticket",
		"scratch_ticket_render_layers": _ticket_render_layers(active_ticket),
		"scratch_foil_style_id": "" if active_ticket.is_empty() else FoilRendererScript.style_id(active_ticket),
		"scratch_mask_kind": str(_dict_ref(active_ticket.get("scratch", {})).get("mask_kind", "")),
		"scratch_discard_rule": "Discarded winners are filed safely and remain payable at the sales counter.",
		"scratch_discard_interaction": "Deliberately drag the ticket into the highlighted basket opening.",
		"scratch_discard_available": not active_ticket.is_empty(),
		"scratch_dispense_animation": dispense_can_animate,
		"scratch_dispense_events": dispense_events,
		"scratch_crumbs": crumbs,
		"scratch_drag_active": bool(ui_state.get("scratch_drag_active", false)),
		"scratch_last_pointer": ui_state.get("scratch_last_pointer", Vector2.ZERO),
		"scratch_drag_origin": ui_state.get("scratch_drag_origin", Vector2.ZERO),
		"scratch_trash_armed": bool(ui_state.get("scratch_trash_armed", false)),
		"scratch_discard_drag_progress": float(ui_state.get("scratch_discard_drag_progress", 0.0)),
		"scratch_reduce_motion": reduce_motion,
		"scratch_compact_mode": compact_mode,
		"scratch_compact_tab": compact_tab,
		"scratch_ui_mode": "compact_tabs" if compact_mode else "machine_surface_split",
		"scratch_core_surface_scroll": false,
		"scratch_all_available": not active_ticket.is_empty(),
		"scratch_size_id": str(active_ticket.get("size_id", "")),
		"scratch_size_orientation": _size_orientation(str(active_ticket.get("size_id", ""))),
		"scratch_ticket_rect": {"x": active_ticket_rect.position.x, "y": active_ticket_rect.position.y, "w": active_ticket_rect.size.x, "h": active_ticket_rect.size.y},
		"scratch_brush_radius": float(_copy_dict(active_ticket.get("scratch", {})).get("brush_radius", DEFAULT_BRUSH_RADIUS)),
		"scratch_drunk_level": run_state.drunk_level if run_state != null else 0,
		"scratch_collection_count": discovered.size(),
		"scratch_collection_total": COLLECTION_TOTAL,
		"scratch_collection_complete": collection_complete,
		"scratch_collection_status": "FULL SET FOUND" if collection_complete else "%d/%d PRINTS FOUND" % [discovered.size(), COLLECTION_TOTAL],
		"scratch_held_ticket_type": "",
		"scratch_xray_peeks": _surface_rows(active_ticket.get("xray_peeks", [])) if not result_ready and run_state != null and not run_state.challenge_cheat_actions_disabled() else [],
		"scratch_fortune": str(active_ticket.get("fortune_tier", "")) if result_ready else "",
		"scratch_penalty_shields": int(machine.get("penalty_shields_remaining", 0)),
		"scratch_rules": "%s Winners wait for the sales counter." % _ticket_play_label(str(active_ticket.get("type_id", ""))) if not active_ticket.is_empty() else _machine_empty_rules(machine, stock),
		"surface_animation_channels": [
			GameModule.surface_animation_channel(DISPENSE_CHANNEL, last_dispense_id, dispense_duration_msec, dispense_start, {"active": dispense_can_animate or not (machine.get("vince_ticket", {}) as Dictionary).is_empty() or machine.get("line", "") == "checkout", "clock_source": "presentation", "elapsed_offset_msec": dispense_offset, "metadata": {"event_count": dispense_events.size(), "ticket_id": str(machine.get("last_ticket_id", "")), "slot": int(machine.get("last_dispense_slot", 0))}}),
			GameModule.surface_animation_channel(FILE_CHANNEL, last_file_id, FILE_DURATION_MSEC, int(machine.get("file_started_msec", 0)), {"metadata": {"pile": str(machine.get("last_settled_pile", ""))}}),
			GameModule.surface_animation_channel(SWEEP_CHANNEL, str(machine.get("last_sweep_id", "")), sweep_duration, int(machine.get("sweep_started_msec", 0)), {"metadata": {"region": str(machine.get("last_sweep_section", ""))}}),
		],
		"surface_action_blocks": [
			{"actions": ["scratch_buy", COLLECT_TRAY_ACTION], "while_animation": DISPENSE_CHANNEL},
		],
		"surface_ui_protected_regions": [
			{"x": MACHINE_RECT.position.x, "y": MACHINE_RECT.position.y, "w": MACHINE_RECT.size.x, "h": MACHINE_RECT.size.y},
			{"x": STATUS_HUD_RECT.position.x, "y": STATUS_HUD_RECT.position.y, "w": STATUS_HUD_RECT.size.x, "h": STATUS_HUD_RECT.size.y},
			{"x": active_ticket_rect.position.x, "y": active_ticket_rect.position.y, "w": active_ticket_rect.size.x, "h": active_ticket_rect.size.y},
		],
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "scratch_ticket_machine",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {BUY_ACTION: "ticket_dispenser", COLLECT_TRAY_ACTION: "ticket_navigation", SCRATCH_ALL_ACTION: "ticket_peel", FILE_TICKET_ACTION: "paper_peel", SCRATCH_POP_CUE: SCRATCH_POP_CUE},
			"state_sync": {
				"method": "scratch_dispense_state",
				"animation_channel": DISPENSE_CHANNEL,
			},
		}),
	})
	if spec.inventory_mat:
		# Prepare the mat before the hand fans out and the player lifts a print.
		_ensure_mat_renderer()
	else:
		spec["room_focus_size"] = machine_renderer.DESIGN
		spec["surface_renderer_opaque"] = true
		spec["surface_back_rect"] = machine_renderer.LEAVE_BUTTON
		var cabinet: Rect2 = machine_renderer.CASE
		spec["surface_ui_protected_regions"] = [{"x": cabinet.position.x, "y": cabinet.position.y, "w": cabinet.size.x, "h": cabinet.size.y}]
	return spec


func surface_pointer_uses_lightweight_ui_state(surface_action: String) -> bool:
	return surface_action == SCRUB_ACTION


func draw_surface(surface, state: Dictionary, render_context: Dictionary = {}) -> bool:
	if str(state.get("surface_renderer", "")) != "scratch_tickets":
		return false
	if not state.get("inventory_mat",false):
		var watching := not str(state.get("line", "")).is_empty()
		var glow := queue_heat_glow(bool(state.get("scratch_reduce_motion", false))) if watching else 0.0
		machine_renderer.draw(surface, state, glow)
		return true
	_ensure_mat_renderer()
	surface.surface_begin_design_space(SURFACE_DESIGN_SIZE)
	if not state.get("surface_parent_background",false):
		surface.surface_still("counter",mat_renderer.draw_counter.bind(surface,Rect2(Vector2.ZERO,SURFACE_DESIGN_SIZE)))
	if state.has("scratch_filing_face"):
		_draw_mat_filing(surface,state)
		return true
	if state.has("scratch_wrapper"):
		surface.surface_still("wrapper",mat_renderer.wrapper.bind(surface,state))
		return true
	var ticket := _dict_ref(state.get("scratch_ticket",{}))
	if not state.get("scratch_single_focus",false):
		surface.surface_still("slip",mat_renderer.ticket_slip.bind(surface,state,_ticket_play_label(str(ticket.get("type_id","")))),surface.surface_state_stamp("scratch_ticket"))
	if not state.get("scratch_single_focus",false) or state.get("scratch_drag_active",false):
		var basket := _discard_target(state)
		surface.surface_still("discard",mat_renderer.discard.bind(surface,basket,bool(state.get("scratch_trash_armed",false))),basket)
	_draw_ticket(surface,state,render_context)
	if not state.get("scratch_single_focus",false): _draw_file_animation(surface,state)
	return true


func release_surface_host(surface) -> void:
	# The cabinet and the mat share this game. Only the mat draws foil.
	if surface.state.get("inventory_mat", false):
		_foil_renderer.clear()


func surface_moving_state() -> PackedStringArray:
	return ["scratch_ticket", "scratch_last_pointer", "scratch_drag_origin", "scratch_crumbs", "scratch_spray", "scratch_discard_drag_progress",
		"scratch_celebration", "scratch_filing_progress", "queue_heat", "alarm_tick_msec", "counter_attention", "counter_ritual"]


func _ticket_render_layers(ticket: Dictionary) -> Array:
	if ticket.is_empty():
		return []
	return ["background", "icons", "foil"]


func surface_action_command(surface_action: String, index: int, _confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	# These commands only read the machine. Settlement happens in resolve_with_context.
	var read_only := surface_action in ["scratch_buy", "scratch_compact_machine", "scratch_compact_ticket", FILE_TICKET_ACTION, DISCARD_TICKET_ACTION]
	var machine := _room_machine_summary(run_state, environment) if read_only else _ensure_machine_state(run_state, environment, false)
	if _vince_first(machine) and surface_action not in ["scratch_wait", "scratch_compact_machine", "scratch_compact_ticket"]:
		return GameModule.surface_command({"message": "Vince has the machine. Wait behind him or leave."})
	match surface_action:
		"scratch_wait":
			var position := str(machine.get("line", ""))
			if position == "checkout":
				return GameModule.surface_command({"message": "Collect your tickets from the tray."})
			_alarm_tick_msec = -1
			_queue_heat_pulse_left = 0.0
			machine["observed_boundary"] = int(machine.get("delivery_boundary", -1))
			machine["line"] = ("behind" if _vince_first(machine) else "front") if position.is_empty() else ""
			_write_machine_state(environment, machine, run_state, false)
			return GameModule.surface_command({"environment_changed": true, "message": "Left the line." if machine.line == "" else "The queue camera can see you behind Vince." if machine.line == "behind" else "First in line. The camera has you in frame."})
		"scratch_compact_machine", "scratch_compact_ticket":
			var tab_state := ui_state.duplicate(false)
			tab_state["scratch_compact_tab"] = "machine" if surface_action.ends_with("machine") else "ticket"
			return GameModule.surface_command({"ui_state": tab_state, "message": "Ticket machine." if surface_action.ends_with("machine") else "Scratch surface."})
		"scratch_buy":
			var stock := _dictionary_array(machine.get("stock", []))
			var quantity := 1 + maxi(0, int(index / 100))
			var stock_index := posmod(index, 100)
			if stock_index < 0 or stock_index >= stock.size():
				return GameModule.surface_command({"message": "That vending slot is empty."})
			var slot: Dictionary = stock[stock_index]
			if slot.has("product") and quantity > 1:
				return GameModule.surface_command({"message": "Sealed packs and bundles vend one at a time."})
			var price := maxi(1, int(slot.get("price", 1)))
			if int(slot.get("remaining", 0)) < quantity:
				return GameModule.surface_command({"message": "%s is sold out." % str(slot.get("display_name", "That ticket"))})
			if run_state.bankroll < price * quantity:
				return GameModule.surface_command({"message": "You need $%d for that stack." % (price * quantity)})
			var next_state := ui_state.duplicate(true)
			next_state["scratch_stock_index"] = stock_index
			next_state["scratch_buy_quantity"] = quantity
			if slot.has("product"): next_state["scratch_wrapper_key"] = slot.stock_key
			next_state["scratch_compact_tab"] = "machine"
			return GameModule.surface_command({
				"ui_state": next_state,
				"action_id": BUY_ACTION,
				"action_kind": "legal",
				"direct_resolve": true,
				"set_stake": price * quantity,
				"selected_index": stock_index,
			})
		COLLECT_TRAY_ACTION:
			return _collect_scratch_tray(machine, ui_state, run_state, environment)
		SCRATCH_ALL_ACTION:
			var active_ticket := _dict_ref(machine.get("active_ticket", {}))
			if active_ticket.is_empty():
				return GameModule.surface_command({"message": "Buy a ticket first."})
			TicketMarket.register_copy(run_state, TicketTrade.identify(run_state, active_ticket), true)
			_reveal_all(machine)
			_write_machine_state(environment, machine, run_state)
			var reveal := {
				"environment_changed": true,
				"message": "The remaining latex crumbles away. Read the result, then click the ticket to file it.",
				"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP,
				"surface_audio_cue": "ticket_win" if int(active_ticket.get("payout", 0)) > 0 else SCRATCH_POP_CUE,
			}
			_add_revealed_return(reveal,active_ticket)
			return GameModule.surface_command(reveal)
		FILE_TICKET_ACTION:
			var active_ticket := _dict_ref(machine.get("active_ticket", {}))
			if active_ticket.is_empty():
				return GameModule.surface_command({"message": "There is no ticket to file."})
			if not MaskScript.ticket_complete(active_ticket):
				return GameModule.surface_command({"message": "Scratch every box before filing."})
			return _settle_ticket_command({"message": "Ticket filed."})
		DISCARD_TICKET_ACTION:
			if _dict_ref(machine.get("active_ticket", {})).is_empty():
				return GameModule.surface_command({"message": "There is no ticket to discard."})
			var discard_state := ui_state.duplicate(false)
			discard_state["scratch_discard_unfinished"] = true
			return _settle_ticket_command({
				"ui_state": discard_state,
				"message": "Ticket dropped in the waste basket.",
			})
	return {"handled": false}


func _settle_ticket_command(command: Dictionary) -> Dictionary:
	command["action_id"] = SETTLE_ACTION
	command["action_kind"] = "legal"
	command["direct_resolve"] = true
	command["skip_stake_validation"] = true
	command["preserve_surface_ui_state"] = false
	return GameModule.surface_command(command)


func surface_pointer_command(surface_action: String, _index: int, phase: String, board_position: Vector2, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action != SCRUB_ACTION:
		return {"handled": false}
	var next_state := ui_state
	var machine := _machine_state_for_pointer(run_state, environment)
	if _vince_first(machine):
		return GameModule.surface_command({"message": "Vince has the machine."})
	if phase == "begin":
		next_state["scratch_drag_active"] = true
		next_state["scratch_drag_moved"] = false
		next_state["scratch_last_pointer"] = board_position
		next_state["scratch_drag_origin"] = board_position
		next_state["scratch_trash_armed"] = false
		next_state["scratch_discard_drag_progress"] = 0.0
		next_state["scratch_crumbs"] = []
		return _scratch_pointer_surface_command(machine, next_state)
	if phase == "end":
		var drag_origin: Vector2 = next_state.get("scratch_drag_origin", board_position)
		var drop_rect := _discard_target(ui_state)
		var deliberate_drop := bool(next_state.get("scratch_drag_moved", false))
		deliberate_drop = deliberate_drop and bool(next_state.get("scratch_trash_armed", false))
		deliberate_drop = deliberate_drop and drag_origin.distance_to(board_position) >= DISCARD_DROP_DISTANCE
		deliberate_drop = deliberate_drop and drop_rect.has_point(board_position)
		next_state["scratch_drag_active"] = false
		next_state.erase("scratch_last_pointer")
		next_state.erase("scratch_drag_origin")
		next_state["scratch_trash_armed"] = false
		next_state["scratch_discard_drag_progress"] = 0.0
		next_state["scratch_crumbs"] = []
		if deliberate_drop and not _dict_ref(machine.get("active_ticket", {})).is_empty():
			next_state["scratch_discard_unfinished"] = true
			return _settle_ticket_command({
				"ui_state": next_state,
				"message": "Ticket swiped into the waste basket.",
				"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP,
				"surface_audio_cue": "paper_peel",
			})
		_write_machine_state(environment, machine, run_state, false)
		return _scratch_pointer_surface_command(machine, next_state, {"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP})
	if phase != "move" or not bool(next_state.get("scratch_drag_active", false)):
		return _scratch_pointer_surface_command(machine, next_state)
	var previous: Vector2 = next_state.get("scratch_last_pointer", board_position)
	# Accumulate slow one-pixel moves instead of dropping every sample.
	if previous.distance_squared_to(board_position) < 2.25:
		return _scratch_pointer_surface_command(machine, next_state)
	next_state["scratch_last_pointer"] = board_position
	next_state["scratch_drag_moved"] = true
	var drag_origin: Vector2 = next_state.get("scratch_drag_origin", previous)
	var active_ticket := _dict_ref(machine.get("active_ticket", {}))
	var discard_progress := _discard_drag_progress(drag_origin, board_position, active_ticket, _discard_target(ui_state))
	next_state["scratch_discard_drag_progress"] = discard_progress
	if discard_progress >= 0.52:
		next_state["scratch_trash_armed"] = true
	var scratch_result := _scratch_segment(machine, previous, board_position)
	if int(scratch_result.get("erased_samples", 0)) <= 0:
		return _scratch_pointer_surface_command(machine, next_state, {"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP})
	TicketMarket.register_copy(run_state, TicketTrade.identify(run_state, active_ticket), true)
	var reduce_motion := _reduce_motion_enabled(next_state)
	next_state["scratch_crumbs"] = [] if reduce_motion else scratch_crumbs_for_segment(previous, board_position, int(scratch_result.get("erased_samples", 0)))
	var swept_sections: Array = scratch_result.get("swept_sections", []) if typeof(scratch_result.get("swept_sections", [])) == TYPE_ARRAY else []
	if not swept_sections.is_empty():
		machine["sweep_started_msec"] = GameModule.deterministic_time_msec(run_state, next_state)
	var completed := bool(scratch_result.get("ticket_complete", false))
	if completed:
		_write_machine_state(environment, machine, run_state, false)
	var penalty := int(scratch_result.get("penalty", 0))
	var distance := previous.distance_to(board_position)
	var activity := clampf(distance / 24.0, 0.0, 1.0)
	var command := {
		"environment_changed": false,
		"surface_audio_loop_start": SCRATCH_AUDIO_LOOP,
		"surface_audio_loop_volume_db": lerpf(-19.0, -10.5, activity),
		"surface_audio_loop_pitch": lerpf(0.92, 1.06, activity),
		"scratch_stroke_distance": distance,
		"scratch_fresh_coverage": scratch_result.fresh_coverage,
	}
	if not swept_sections.is_empty():
		command["message"] = str(scratch_result.get("message", "That spot clears clean."))
		command["surface_audio_cue"] = SCRATCH_POP_CUE
	if completed:
		_add_revealed_return(command,active_ticket)
		command.erase("surface_audio_loop_start")
		command["surface_audio_loop_stop"] = SCRATCH_AUDIO_LOOP
		command["environment_changed"] = true
		command["message"] = "%s Click the ticket to file it." % str(scratch_result.get("message", "Result revealed."))
		if int(_dict_ref(machine.get("active_ticket", {})).get("payout", 0)) > 0:
			command["surface_audio_cue"] = "ticket_win"
	elif penalty > 0:
		command["message"] = str(scratch_result.get("message", "The coating tears."))
		command.erase("surface_audio_loop_start")
		command["surface_audio_loop_stop"] = SCRATCH_AUDIO_LOOP
		command["action_id"] = REVEAL_ACTION
		command["action_kind"] = "legal"
		command["direct_resolve"] = true
		command["skip_stake_validation"] = true
	return _scratch_pointer_surface_command(machine, next_state, command, not swept_sections.is_empty())


func _add_revealed_return(command: Dictionary, ticket: Dictionary) -> void:
	if ticket.get("result_ready",false) and ticket.has("purchase_cash"):
		command.scratch_return = int(ticket.payout) - int(ticket.purchase_cash)


func _scratch_pointer_surface_command(machine: Dictionary, ui_state: Dictionary, extra: Dictionary = {}, refresh_animation_channels: bool = false) -> Dictionary:
	var command := extra
	var active_ticket: Dictionary = machine.get("active_ticket", {}) if typeof(machine.get("active_ticket", {})) == TYPE_DICTIONARY else {}
	var pending_queue: Array = machine.get("pending_queue", []) if typeof(machine.get("pending_queue", [])) == TYPE_ARRAY else []
	var reduce_motion := _reduce_motion_enabled(ui_state)
	command["handled"] = true
	command["ui_state"] = ui_state
	command["surface_transient"] = true
	var patch := {
		"scratch_ticket": active_ticket,
		"scratch_queue": pending_queue,
		"scratch_queue_count": pending_queue.size(),
		"scratch_result_ready": bool(active_ticket.get("result_ready", false)),
		"scratch_result_summary": _ticket_result_summary(active_ticket),
		"scratch_result_reason": _ticket_win_reason(active_ticket) if bool(active_ticket.get("result_ready", false)) else "",
		"scratch_current_winnings": _visible_pending_payout(machine),
		"scratch_crumbs": ui_state.get("scratch_crumbs", []),
		"scratch_drag_active": bool(ui_state.get("scratch_drag_active", false)),
		"scratch_last_pointer": ui_state.get("scratch_last_pointer", Vector2.ZERO),
		"scratch_drag_origin": ui_state.get("scratch_drag_origin", Vector2.ZERO),
		"scratch_trash_armed": bool(ui_state.get("scratch_trash_armed", false)),
		"scratch_discard_drag_progress": float(ui_state.get("scratch_discard_drag_progress", 0.0)),
		"scratch_penalty_shields": int(machine.get("penalty_shields_remaining", 0)),
		"scratch_reduce_motion": reduce_motion,
	}
	if refresh_animation_channels:
		patch["surface_animation_channels"] = _scratch_animation_channels(machine, reduce_motion, ui_state)
	command["surface_state_patch"] = patch
	return command


func _discard_target(state: Dictionary) -> Rect2:
	var rect := Rect2(WASTE_BASKET.position + Vector2(7, 9), WASTE_BASKET.size - Vector2(14, 18))
	if state.get("scratch_single_focus", false): rect.position.x = 36
	return rect


func _discard_drag_progress(origin: Vector2, point: Vector2, ticket: Dictionary, basket: Rect2) -> float:
	var pointer_frame := _ticket_art_frame(ticket, active_ticket_rect) if not ticket.is_empty() else active_ticket_rect
	if not pointer_frame.grow(4.0).has_point(origin):
		return 0.0
	var approach := basket.grow(46.0)
	if not approach.has_point(point):
		return 0.0
	var leftward_distance := origin.x - point.x
	var total_distance := origin.distance_to(point)
	if leftward_distance < DISCARD_ARM_DISTANCE or total_distance < DISCARD_ARM_DISTANCE:
		return 0.0
	var travel_progress := inverse_lerp(DISCARD_ARM_DISTANCE, DISCARD_DROP_DISTANCE, total_distance)
	var target_progress := 1.0 - clampf(point.distance_to(basket.get_center()) / maxf(1.0, approach.size.length() * 0.5), 0.0, 1.0)
	return clampf(maxf(travel_progress, target_progress), 0.0, 1.0)


func _scratch_counter_ritual(machine: Dictionary, active_ticket: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var winners := _ticket_count(machine.get("winner_pile"))
	var losers := _ticket_count(machine.get("loser_pile"))
	var suspicion := run_state.suspicion_level() if run_state != null else 0
	var transaction := _copy_dict(machine.get("last_counter_transaction", {}))
	var stock_total := _stock_total(machine)
	var phase := "selection"
	if winners > 0:
		phase = "redemption_ready"
	elif not active_ticket.is_empty():
		phase = "file" if bool(active_ticket.get("result_ready", false)) else "play"
	elif _ticket_count(machine.get("tray_stack")) > 0:
		phase = "handover"
	elif str(transaction.get("phase", "")) == "handover":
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
	elif phase in ["handover", "selection"] and not transaction.is_empty():
		staff_state = "serving"
	elif stock_total <= 0:
		staff_state = "bored"
	var rack_rows: Array = []
	for row in _array_ref(machine.get("stock")):
		if not row is Dictionary:
			continue
		rack_rows.append({
			"type_id": str(row.get("type_id", "")),
			"remaining": maxi(0, int(row.get("remaining", 0))),
			"capacity": maxi(0, int(row.get("capacity", 0))),
			"material_energy": "lit" if int(row.get("remaining", 0)) > 0 else "spent",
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
			{"id": "ticket_rack", "state": "stocked" if stock_total > 0 else "empty", "stock": rack_rows, "material_energy": "interactive" if stock_total > 0 else "spent"},
			{"id": "counter", "state": phase, "material_energy": "active" if phase in ["handover", "redemption_ready"] else "ambient"},
			{"id": "losing_ticket_pile", "count": losers + maxi(0, int(machine.get("loser_archive_count", 0))), "visible": true, "material_energy": "spent"},
		],
		"transaction": transaction,
		"attention": {"tier": staff_state, "suspicion": suspicion, "reveals_hidden_outcomes": false},
	}


func _scratch_segment(machine: Dictionary, from: Vector2, to: Vector2) -> Dictionary:
	var ticket_value: Variant = machine.get("active_ticket", {})
	if typeof(ticket_value) != TYPE_DICTIONARY or (ticket_value as Dictionary).is_empty():
		return {"erased_samples": 0, "message": "Buy a ticket first."}
	var ticket: Dictionary = ticket_value
	var result := MaskScript.scratch(ticket, from, to, _ticket_scratch_rect(ticket))
	var swept: Array = result.get("swept_regions", []) if typeof(result.get("swept_regions", [])) == TYPE_ARRAY else []
	if not swept.is_empty():
		var last_region: Dictionary = swept.back()
		machine["last_sweep_section"] = str(last_region.get("id", "region"))
		machine["last_sweep_id"] = "scratch-pop:%s:%s:%d" % [str(ticket.get("id", "ticket")), str(last_region.get("id", "region")), int(ticket.get("mask_revision", 0))]
	return result


func _reveal_all(machine: Dictionary) -> void:
	var ticket_value: Variant = machine.get("active_ticket", {})
	if typeof(ticket_value) != TYPE_DICTIONARY or (ticket_value as Dictionary).is_empty():
		return
	MaskScript.reveal_all(ticket_value as Dictionary)


func _draw_ticket(surface, state: Dictionary, render_context: Dictionary = {}) -> void:
	var ticket := _dict_ref(state.get("scratch_ticket", {}))
	_configure_active_ticket_layout(ticket)
	if not state.get("scratch_single_focus",false):
		surface.surface_still("piles", func() -> void:
			_draw_result_piles(surface, state)
			_draw_queue_stack(surface, state))
	if ticket.is_empty():
		_foil_renderer.clear()
		_draw_empty_ticket_outline(surface, state)
		return
	var render_rect := active_ticket_rect
	if bool(state.get("scratch_drag_active", false)):
		var pointer: Vector2 = state.get("scratch_last_pointer", active_ticket_rect.get_center())
		var discard_drag := clampf(float(state.get("scratch_discard_drag_progress", 0.0)), 0.0, 1.0)
		if discard_drag > 0.0:
			var dragged_size := active_ticket_rect.size.lerp(Vector2(120, 76), discard_drag)
			var dragged_center := active_ticket_rect.get_center().lerp(pointer + Vector2(45, -50), discard_drag)
			render_rect = Rect2(dragged_center - dragged_size * 0.5, dragged_size)
	var art_frame := _ticket_art_frame(ticket, render_rect)
	var layer_count := clampi(int(render_context.get("scratch_layer_count", state.get("scratch_debug_layer_count", 3))), 1, 3)
	surface.surface_still("print", func() -> void:
		BackgroundRendererScript.draw(surface, ticket, art_frame)
		mat_renderer.ItemArt.Finish.ticket(surface,ticket,art_frame,state.get("scratch_reduce_motion",false))
		if layer_count >= 2:
			IconRendererScript.draw(surface, ticket, art_frame), [art_frame, layer_count, ticket.get("id"),
			ticket.get("type_id"), TicketTrade.Edition.of(ticket), ticket.get("foil"), ticket.get("serial"),
			ticket.get("face"), ticket.get("spots"), ticket.get("result_ready"), ticket.get("payout"),
			state.get("scratch_reduce_motion", false)])
	if layer_count >= 3:
		_foil_renderer.draw(surface, ticket, art_frame, state)
	if state.get("scratch_single_focus",false) and render_rect == active_ticket_rect:
		surface.surface_still("docket", mat_renderer.focus_ticket.bind(surface,art_frame,ticket,_ticket_play_label(str(ticket.type_id))), [art_frame, surface.surface_state_stamp("scratch_ticket")])
	if state.get("scratch_sweeping",false): return
	if bool(ticket.get("result_ready", false)):
		surface.surface_add_exact_invisible_hit(art_frame, FILE_TICKET_ACTION, 0)
	else:
		surface.surface_add_drag_hit(art_frame.grow(2), SCRUB_ACTION, 0)


func _draw_queue_stack(surface, state: Dictionary) -> void:
	var queue := _array_ref(state.get("scratch_queue", []))
	var count := int(state.get("scratch_queue_count", queue.size()))
	if count <= 0:
		return
	var origin := PLAY_SURFACE_RECT.end - Vector2(104, 88)
	for index in range(mini(4, count)):
		var ticket: Dictionary = queue[index] if index < queue.size() and typeof(queue[index]) == TYPE_DICTIONARY else {}
		_draw_mini_scratch_ticket(surface, ticket, Rect2(origin + Vector2(float(index) * 7.0, float(index) * 5.0), Vector2(74, 48)), 0.72)
	var badge := Rect2(origin + Vector2(2, 55), Vector2(88, 21))
	surface.draw_rect(badge, Color("#171313"))
	surface.draw_rect(badge, Color("#ffcf49"), false, 2)
	surface.surface_label_centered("%d WAITING" % count, badge, 7, C_WHITE)


func _draw_result_piles(surface, state: Dictionary) -> void:
	var winners := int(state.get("scratch_winner_count",0))
	var due := int(state.get("scratch_current_winnings",0))
	surface.surface_label("Filed tickets",Vector2(34,292),17,mat_renderer.GOLD)
	if due > 0:
		surface.surface_label("$%d due" % due,Vector2(151,292),13,Color("#bee7c9"))
	mat_renderer.pocket(surface,WIN_PILE_RECT,winners,true,_array_ref(state.get("scratch_winner_pile",[])),state.get("scratch_reduce_motion",false))
	mat_renderer.pocket(surface,LOSS_PILE_RECT,int(state.get("scratch_loser_count",0)),false,_array_ref(state.get("scratch_loser_pile",[])),state.get("scratch_reduce_motion",false))
	if winners>0: surface.surface_add_hit(WIN_PILE_RECT,"cash_in_tickets",0)


func _draw_empty_ticket_outline(surface, state: Dictionary) -> void:
	var rect := Rect2(active_ticket_rect.get_center()-Vector2(90,115),Vector2(180,230))
	surface.draw_dashed_line(rect.position,Vector2(rect.end.x,rect.position.y),Color("#63877a"),1,5)
	surface.draw_dashed_line(Vector2(rect.end.x,rect.position.y),rect.end,Color("#63877a"),1,5)
	surface.draw_dashed_line(rect.end,Vector2(rect.position.x,rect.end.y),Color("#63877a"),1,5)
	surface.draw_dashed_line(Vector2(rect.position.x,rect.end.y),rect.position,Color("#63877a"),1,5)
	surface.surface_label_centered("Awaiting delivery" if int(state.get("scratch_tray_count",0))>0 else "No ticket selected",rect,14,Color("#c2d4ba"))


func _draw_mini_scratch_ticket(surface, ticket: Dictionary, rect: Rect2, alpha: float) -> void:
	var type_id := str(ticket.get("type_id",""))
	if not type_id.is_empty():
		rect = _ticket_art_frame(ticket,rect)
		if BackgroundRendererScript.texture_for(type_id, BackgroundRendererScript.Edition.of(ticket)) != null:
			surface.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.0, 0.0, 0.0, 0.18 * alpha))
			BackgroundRendererScript.draw_print(surface, ticket, rect, Color(1.0, 1.0, 1.0, alpha))
			return
	var face := _dict_ref(ticket.get("face", {}))
	var palette := _dict_ref(face.get("palette", ticket.get("palette", {})))
	var paper := Color(str(palette.get("paper", "#fff2c7")))
	var accent := Color(str(palette.get("accent", "#ef3156")))
	var ink := Color(str(palette.get("ink", "#35152e")))
	surface.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(0.0, 0.0, 0.0, 0.18 * alpha))
	surface.draw_rect(rect, Color(paper.r, paper.g, paper.b, alpha))
	surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x, maxf(7.0, rect.size.y * 0.24))), Color(accent.r, accent.g, accent.b, alpha))
	surface.surface_label(str(ticket.get("display_name", "TICKET")).to_upper().left(12), rect.position + Vector2(4, minf(16.0, rect.size.y * 0.44)), 6, Color(ink.r, ink.g, ink.b, alpha))
	for mark in range(3):
		surface.draw_circle(rect.position + Vector2(rect.size.x * (0.35 + mark * 0.20), rect.size.y * 0.72), maxf(2.0, rect.size.y * 0.08), Color(accent.r, accent.g, accent.b, 0.45 * alpha))


func scratch_result_details(ticket: Dictionary) -> Dictionary:
	if not ticket.get("result_ready",false): return {}
	_ensure_mat_renderer()
	return {"scratch_reason":_ticket_win_reason(ticket), "scratch_winning_marks":mat_renderer.winning_marks(ticket)}


func _draw_mat_filing(surface, state: Dictionary) -> void:
	var ticket: Dictionary = state.scratch_filing_face
	var progress := float(state.scratch_filing_progress)
	var winning: bool = state.scratch_last_settled_pile == "winner_pile"
	var target := WIN_PILE_RECT if winning else LOSS_PILE_RECT
	var burst := float(state.get("scratch_celebration",1.0))
	surface.surface_still("prize",mat_renderer.prize_slip.bind(surface,ticket,str(state.get("scratch_reason","")),burst),burst)
	for winner: bool in [true,false]:
		var rect := WIN_PILE_RECT if winner else LOSS_PILE_RECT
		var pile: Array = state.scratch_winner_pile if winner else state.scratch_loser_pile
		var count := int(state.scratch_winner_count if winner else state.scratch_loser_count)
		if winner == winning and progress < 1.0:
			pile = pile.slice(0,maxi(0,pile.size()-1))
		surface.surface_still(["pocket",winner],mat_renderer.pocket.bind(surface,rect,maxi(0,count),winner,pile,state.get("scratch_reduce_motion",false)),pile.size())
	if progress >= 1.0: return
	var full := _ticket_art_frame(ticket,_ticket_rect_for_size(ticket.get("size_id","medium_square")))
	var filed: Array = state.scratch_winner_pile if winning else state.scratch_loser_pile
	var sleeve := _ticket_art_frame(ticket,mat_renderer.pocket_slot(target,clampi(filed.size()-1,0,2)))
	var frame := Rect2(full.position.lerp(sleeve.position,progress),full.size.lerp(sleeve.size,progress))
	frame.position.y -= 38.0*sin(progress*PI)
	BackgroundRendererScript.draw(surface,ticket,frame)
	mat_renderer.ItemArt.Finish.ticket(surface,ticket,frame,state.get("scratch_reduce_motion",false))
	IconRendererScript.draw(surface,ticket,frame)
	if winning and progress < 0.15:
		mat_renderer.light_wins(surface,frame,state.get("scratch_winning_marks",[]),burst,1.0-progress/0.15)
	if progress > 0.84:
		var count := int(state.scratch_winner_count if winning else state.scratch_loser_count)
		mat_renderer.pocket_front(surface,target,count,winning)


func _draw_file_animation(surface, state: Dictionary) -> void:
	if not bool(surface.surface_animation_active(FILE_CHANNEL)):
		return
	var ticket := _dict_ref(state.get("scratch_last_settled_ticket", {}))
	if ticket.is_empty():
		return
	var progress := _ease_in_out_cubic(surface.surface_animation_progress(FILE_CHANNEL))
	var discarded := bool(ticket.get("discarded_unfinished", false))
	var winner := str(state.get("scratch_last_settled_pile", "")) == "winner_pile"
	var target := WASTE_BASKET.get_center() if discarded else WIN_PILE_RECT.get_center() if winner else LOSS_PILE_RECT.get_center()
	var source := active_ticket_rect.get_center()
	var position := source.lerp(target, progress)
	var size := active_ticket_rect.size.lerp(Vector2(54, 38), progress)
	_draw_mini_scratch_ticket(surface, ticket, Rect2(position - size * 0.5, size), 1.0 - progress * 0.35)


func _ease_in_out_cubic(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5


func _machine_empty_rules(machine: Dictionary, stock: Array) -> String:
	var tray_count := _ticket_count(machine.get("tray_stack"))
	if tray_count > 0:
		return "%d delivered ticket%s waiting. Click the machine tray to move %s into the play area." % [tray_count, "" if tray_count == 1 else "s", "it" if tray_count == 1 else "them"]
	for slot_value in stock:
		if typeof(slot_value) == TYPE_DICTIONARY and int((slot_value as Dictionary).get("remaining", 0)) > 0:
			return "Buy a ticket, scratch each silver box, then file the result."
	if bool(machine.get("scalper_present", false)):
		return "A scalper is camped beside the machine. Every slot is empty while he watches the release."
	return "This machine is sold out for now. It releases a small batch every three hours, but posts no countdown."


func cabinet_art_paths(run: RunState, environment: Dictionary) -> PackedStringArray:
	var machine: Dictionary = environment.get("game_states", {}).get(get_id(), {})
	var prints: Array = (machine.get("stock", []) as Array).duplicate()
	var portable := run.portable_ticket_state(get_id(), environment)
	prints.append(portable.get("active_ticket", machine.get("active_ticket", {})))
	prints.append_array(portable.get("tray_stack", machine.get("tray_stack", [])))
	var paths := PackedStringArray()
	var packaging: Resource = machine_renderer.StockArt.STOCK
	for item: Dictionary in prints:
		var path: String
		if item.has("product"):
			path = str(packaging.variants.get(packaging.variant_key(item), ""))
		else:
			path = BackgroundRendererScript.plate_path(str(item.get("type_id", "")), BackgroundRendererScript.Edition.of(item))
		if not path.is_empty() and not paths.has(path):
			paths.append(path)
	return paths


func _ticket_play_label(type_id: String) -> String:
	match RegionModelScript.Series.layout(type_id):
		"two_fer": return "Match any two symbols."
		"lucky_7s": return "Match a winning number or uncover a 7."
		"tic_tac_gold": return "Complete win lines and check the bonus."
		"crossword_corner": return "Reveal 18 letters and complete at least three words."
		"bonus_bingo": return "Call 24 numbers and complete lines or a blackout."
		"high_roller_holdem": return "Beat the dealer’s hand or find pocket aces."
		"golden_vault": return "Match ladder rungs, multiply, and open the vault."
	return "Scratch every printed result area."


func _machine_state_for_pointer(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var value: Variant = states.get(get_id(), {})
	if typeof(value) == TYPE_DICTIONARY and not (value as Dictionary).is_empty():
		return value as Dictionary
	return _ensure_machine_state(run_state, environment, true)


func _active_discovered_ticket_types(discovered_type_ids: Array) -> Array:
	var discovered_set: Dictionary = {}
	for type_id_value in discovered_type_ids:
		var type_id := str(type_id_value)
		if ACTIVE_TICKET_TYPE_IDS.has(type_id):
			discovered_set[type_id] = true
	var active: Array = []
	for type_id in ACTIVE_TICKET_TYPE_IDS:
		if discovered_set.has(type_id):
			active.append(type_id)
	return active


func _visible_pending_payout(machine: Dictionary) -> int:
	var total := _pending_payout(machine)
	var active: Dictionary = machine.get("active_ticket", {}) if typeof(machine.get("active_ticket", {})) == TYPE_DICTIONARY else {}
	if bool(active.get("result_ready", false)) and not bool(active.get("settled", false)):
		total += maxi(0, int(active.get("payout", 0)))
	return total


func _ticket_scratch_rect(ticket: Dictionary) -> Rect2:
	var size_id := str(ticket.get("size_id", "medium_square"))
	return _ticket_art_frame(ticket, _ticket_rect_for_size(size_id))


func _ticket_art_frame(ticket: Dictionary, ticket_rect: Rect2) -> Rect2:
	return RegionModelScript.art_frame(ticket_rect, RegionModelScript.art_size(str(ticket.get("type_id", ""))))


func _ticket_rect_for_size(size_id: String) -> Rect2:
	var size := Vector2(354, 356)
	match size_id:
		"small_rectangle": size = Vector2(500, 224)
		"large_rectangle": size = Vector2(548, 356)
		"tall": size = Vector2(292, 366)
	# Match the original print envelope without distorting the individual artwork.
	size.x = minf(size.x,472.0)
	return Rect2((SURFACE_DESIGN_SIZE-size)*0.5,size)


func _size_orientation(size_id: String) -> String:
	match size_id:
		"small_rectangle": return "wide_short"
		"large_rectangle": return "wide_tall"
		"tall": return "narrow_tall"
	return "balanced"


func _configure_active_ticket_layout(ticket: Dictionary) -> void:
	active_ticket_rect = _ticket_rect_for_size(str(ticket.get("size_id", "medium_square")))


func _reduce_motion_enabled(ui_state: Dictionary) -> bool:
	if bool(ui_state.get("reduce_motion", false)):
		return true
	var runtime: Dictionary = ui_state.get("surface_runtime_status", {}) if typeof(ui_state.get("surface_runtime_status", {})) == TYPE_DICTIONARY else {}
	return bool(runtime.get("reduce_motion", false))


func _small_screen_enabled(ui_state: Dictionary) -> bool:
	if bool(ui_state.get("small_screen", false)):
		return true
	var runtime: Dictionary = ui_state.get("surface_runtime_status", {}) if typeof(ui_state.get("surface_runtime_status", {})) == TYPE_DICTIONARY else {}
	return bool(runtime.get("small_screen_mode", false))


func restored_surface_ui_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var machine := _room_machine_summary(run_state, environment)
	return {"scratch_settled_dispense_id": str(machine.get("last_dispense_id", "")),
		"scratch_settled_restock": int(machine.get("restock_cursor_absolute_minute", -1))}


func _scratch_dispense_can_animate(machine: Dictionary, ui_state: Dictionary) -> bool:
	var receipt := str(machine.get("last_dispense_id", ""))
	if receipt.is_empty() or receipt == str(ui_state.get("scratch_settled_dispense_id", "")):
		return false
	var tray_value: Variant = machine.get("tray_stack", [])
	if (typeof(tray_value) != TYPE_ARRAY or (tray_value as Array).is_empty()) and not machine.get("sealed_dispense", false):
		return false
	var started_msec := int(machine.get("dispense_started_msec", 0))
	var now_msec := int(ui_state.get("surface_presentation_time_msec", ui_state.get("surface_time_msec", started_msec)))
	# Retain the cold-clock fallback without a restored surface.
	return started_msec > 0 and now_msec >= started_msec


func _scratch_animation_channels(machine: Dictionary, reduce_motion: bool, ui_state: Dictionary = {}) -> Array:
	var dispense_events := _scratch_dispense_event_array(machine.get("last_dispense_events", []), int(machine.get("last_dispense_slot", -1)))
	return [
		GameModule.surface_animation_channel(DISPENSE_CHANNEL, str(machine.get("last_dispense_id", "")), _scratch_dispense_duration_msec(dispense_events), int(machine.get("dispense_started_msec", 0)), {"active": _scratch_dispense_can_animate(machine, ui_state), "clock_source": "presentation", "metadata": {"event_count": dispense_events.size(), "ticket_id": str(machine.get("last_ticket_id", "")), "slot": int(machine.get("last_dispense_slot", 0))}}),
		GameModule.surface_animation_channel(FILE_CHANNEL, str(machine.get("last_file_id", "")), FILE_DURATION_MSEC, int(machine.get("file_started_msec", 0)), {"metadata": {"pile": str(machine.get("last_settled_pile", ""))}}),
		GameModule.surface_animation_channel(SWEEP_CHANNEL, str(machine.get("last_sweep_id", "")), 0 if reduce_motion else SWEEP_DURATION_MSEC, int(machine.get("sweep_started_msec", 0)), {"metadata": {"region": str(machine.get("last_sweep_section", ""))}}),
	]


func _scratch_dispense_duration_msec(events: Array) -> int:
	if events.is_empty():
		return DISPENSE_DURATION_MSEC
	var duration := DISPENSE_DURATION_MSEC
	for event_value in events:
		if typeof(event_value) == TYPE_DICTIONARY:
			duration = maxi(duration, int((event_value as Dictionary).get("start_msec", 0)) + DISPENSE_DURATION_MSEC)
	return duration


func scratch_crumbs_for_segment(from: Vector2, to: Vector2, erased_samples: int) -> Array:
	var result: Array = []
	var now := Time.get_ticks_msec()
	var count := clampi(erased_samples / 8,2,7)
	for index in count:
		var point := from.lerp(to,float(index+1)/(count+1))
		var seed := posmod(roundi(point.x + point.y) + index*13,31)
		var side := 1 if index%2 else -1
		result.append({"born":now, "x":point.x+side*6, "y":point.y+3,
			"vx":side*(8+seed*0.64), "vy":-16-seed, "r":1.1+(seed%4)*0.52})
	return result
