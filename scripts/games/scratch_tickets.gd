class_name ScratchTicketsGame
extends "res://scripts/games/scratch_ticket_room_game.gd"

# Production Scratch Ticket host: deterministic stock/outcomes, physical vending
# and tray flow, free-form masks, filing/discard, redemption, and collection.

const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const RegionModelScript := preload("res://scripts/games/scratch_ticket_region_model.gd")
const BackgroundRendererScript := preload("res://scripts/games/scratch_ticket_background_renderer.gd")
const IconRendererScript := preload("res://scripts/games/scratch_ticket_icon_renderer.gd")
const FoilRendererScript := preload("res://scripts/games/scratch_ticket_foil_renderer.gd")
const MatRenderer := preload("res://scripts/games/scratch_mat_renderer.gd")
const MaskScript := preload("res://scripts/games/scratch_ticket_mask.gd")
const MachineRendererScript := preload("res://scripts/games/scratch_ticket_machine_renderer.gd")
const FEEDER_LEAD_MINUTES := 12
const TicketMarket := preload("res://scripts/core/scratch_ticket_market.gd")
const SURFACE_DESIGN_SIZE := Vector2(VisualStyleScript.GAME_BOARD_SIZE)
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const C_YELLOW := VisualStyleScript.YELLOW
const C_PINK := VisualStyleScript.PINK
const BUY_ACTION := "buy_scratch_ticket"
const SCRUB_ACTION := "scratch_scrub"
const SCRATCH_ALL_ACTION := "scratch_all"
const SETTLE_ACTION := "settle_scratch_ticket"
const REVEAL_ACTION := "scratch_reveal"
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
const SCALPER_GIFT_HEAT_REDUCTION := 8
const SCALPER_GIFT_ACTION_ID := "give_unscratched_ticket"
const SCALPER_LOW_TIER_MAX_SALE_PRICE := 8
const SCALPER_LOW_TIER_ITEM_CLASSES := ["permanent", "temporary"]
const MACHINE_RECT := Rect2(18, 13, 278, 404)
const PLAY_SURFACE_RECT := Rect2(306, 48, 586, 370)
const DEFAULT_TICKET_RECT := Rect2(422, 54, 354, 356)
const STATUS_HUD_RECT := Rect2(306, 8, 460, 34)
const WIN_PILE_RECT := Rect2(33, 331, 82, 56)
const LOSS_PILE_RECT := Rect2(131, 331, 82, 56)
const BIG_WIN_THRESHOLD := TicketTrade.BIG_WIN_THRESHOLD
const COLLECTION_TOTAL := 7
const DEFAULT_BRUSH_RADIUS := 15.0
const DEFAULT_SWEEP_THRESHOLD := 0.80
const DISCARD_ARM_DISTANCE := 120.0
const DISCARD_DROP_DISTANCE := 190.0
const CROSSWORD_LAYOUT_SLOTS := [
	{"dir": "across", "x": 2, "y": 3, "length": 5},
	{"dir": "down", "x": 2, "y": 2, "length": 5},
	{"dir": "down", "x": 4, "y": 3, "length": 4},
	{"dir": "down", "x": 6, "y": 3, "length": 4},
	{"dir": "across", "x": 1, "y": 4, "length": 4},
	{"dir": "across", "x": 4, "y": 5, "length": 4},
	{"dir": "across", "x": 6, "y": 6, "length": 4},
]
const CROSSWORD_PUZZLE_FAMILIES := [
	{"base": ["CHIPS", "SCORE", "INTO", "SLOT", "COIN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["HOUSE", "CHIPS", "USED", "EVEN", "WINS", "EVER"], "finals": ["NEWS", "NAME", "NEXT", "NEED", "NOTE"]},
	{"base": ["LUCKY", "BLACK", "CASH", "YEAR", "DATA", "STAR"], "finals": ["REEL", "ROLL", "RACE", "READ", "ROAD"]},
	{"base": ["CARDS", "SCORE", "REEL", "SPIN", "MORE", "EDIT"], "finals": ["NEWS", "NAME", "NEXT", "NEED", "NOTE"]},
	{"base": ["POKER", "SPINS", "KNOW", "REEL", "SIGN", "OVER"], "finals": ["LOSS", "LUCK", "LIKE", "LIST", "LAST"]},
	{"base": ["MONEY", "EMAIL", "NEWS", "YEAR", "GAME", "WHAT"], "finals": ["REEL", "ROLL", "RACE", "READ", "ROAD"]},
	{"base": ["STAKE", "USING", "ANTE", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["COINS", "SCORE", "INTO", "SLOT", "COIN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["ROYAL", "PRICE", "YEAR", "LOSS", "DICE", "ALSO"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["VAULT", "EVERY", "USED", "THIS", "BETS", "EDIT"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["GAMES", "AGAIN", "MAKE", "SLOT", "DATA", "KNOW"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["TABLE", "STAKE", "BETS", "EACH", "GAME", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["HANDS", "CHIPS", "NEWS", "SLOT", "DICE", "WOOD"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["REELS", "PRICE", "ELSE", "SLOT", "WILL", "SHOW"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["SPINS", "USING", "INTO", "SLOT", "SIGN", "TOOK"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["RAISE", "PRICE", "INTO", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["TOKEN", "STAKE", "KNOW", "NEED", "MAIN", "OVER"], "finals": ["DICE", "DEAL", "DATE", "DATA", "DOES"]},
	{"base": ["ABOUT", "CARDS", "ODDS", "THAT", "GRID", "DEAL"], "finals": ["TELL", "TILE", "THIS", "TIME", "THEY"]},
	{"base": ["THERE", "STAKE", "EACH", "EAST", "DATA", "CASH"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["CLICK", "SCORE", "INTO", "KNOW", "COIN", "TOOK"], "finals": ["WINS", "WILD", "WITH", "WILL", "WHAT"]},
	{"base": ["PRICE", "SPINS", "INTO", "EACH", "SIGN", "TECH"], "finals": ["HAND", "HAVE", "HOME", "HERE", "HELP"]},
	{"base": ["EMAIL", "DEALS", "ANTE", "LOSS", "MAIN", "TEST"], "finals": ["SLOT", "SPIN", "SUIT", "STAR", "SITE"]},
	{"base": ["WORLD", "AWARD", "REEL", "DICE", "GAME", "EACH"], "finals": ["EVEN", "EAST", "EASY", "EVER", "ELSE"]},
	{"base": ["AFTER", "CARDS", "TELL", "RACE", "FREE", "LUCK"], "finals": ["EACH", "EVEN", "EAST", "EASY", "EVER"]},
	{"base": ["BOOKS", "ABOUT", "ODDS", "SLOT", "GOLD", "DOOR"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["LINKS", "BLACK", "NEWS", "SLOT", "GAME", "WOOD"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
	{"base": ["ORDER", "HOUSE", "DEAL", "REEL", "JUNE", "ACES"], "finals": ["LOSS", "LUCK", "LIKE", "LIST", "LAST"]},
	{"base": ["ITEMS", "FIRST", "EACH", "SLOT", "AREA", "COOL"], "finals": ["TELL", "TILE", "THAT", "THIS", "TIME"]},
]
const CROSSWORD_PUZZLE_CYCLE := 140
const CROSSWORD_LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
var _alarm_run_id := 0
var _alarm_tick_msec := -1
const QUEUE_HEAT_PULSE_SEC := 1.5
var _queue_heat_pulse_left := 0.0
var _foil_renderer := FoilRendererScript.new()
var active_ticket_rect := DEFAULT_TICKET_RECT


func uses_room_focus() -> bool:
	return true


func gameplay_model() -> String:
	return GameModule.GAMEPLAY_MODEL_FULL_SIMULATION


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


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, false)
	var active_ticket := _dict_ref(machine.get("active_ticket", {}))
	if not active_ticket.is_empty():
		TicketMarket.apply_foil_prize(active_ticket)
		# Build the high-resolution foil at the presentation boundary. The purchase
		# transaction fixes every outcome and durable field first, without making
		# settlement latency depend on allocating a 49,152-sample render mask.
		_ensure_ticket_regions(active_ticket)
	var stock := _stock_view(machine)
	var tray := _dictionary_array(machine.get("tray_stack", []))
	var queue := _dictionary_array(machine.get("pending_queue", []))
	var crumbs := _dictionary_array(ui_state.get("scratch_crumbs", []))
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
	_configure_active_ticket_layout(active_ticket, compact_mode)
	var result_ready := bool(active_ticket.get("result_ready", false))
	var cabinet_quote := {} if run_state == null or environment.get("inventory_mat", false) else TicketTrade.winner_quote(run_state)
	var counter_ritual := _scratch_counter_ritual(machine, active_ticket, run_state, environment)
	var spec := GameModule.surface_spec({
		"inventory_mat": bool(environment.get("inventory_mat",false)),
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
		"scratch_ticket": active_ticket,
		"scratch_tray_stack": tray,
		"scratch_tray_count": tray.size(),
		"sealed_dispense": machine.get("sealed_dispense", false),
		"scratch_tray_ready": not tray.is_empty() and float(machine.get("checkout_seconds", 0.0)) <= 0.001,
		"scratch_queue": queue,
		"scratch_queue_count": queue.size(),
		"scratch_result_ready": result_ready,
		"scratch_result_summary": _ticket_result_summary(active_ticket),
		"scratch_result_reason": _ticket_win_reason(active_ticket) if result_ready else "",
		"scratch_pending_payout": _pending_payout(machine),
		"cabinet_cashout": int(cabinet_quote.get("gross", 0)),
		"scratch_current_winnings": _visible_pending_payout(machine),
		"scratch_active_price": int(active_ticket.get("price", 0)),
		"scratch_winner_count": _dictionary_array(machine.get("winner_pile", [])).size(),
		"scratch_loser_count": _dictionary_array(machine.get("loser_pile", [])).size() + maxi(0, int(machine.get("loser_archive_count", 0))),
		"scratch_winner_pile": machine.get("winner_pile", []),
		"scratch_loser_pile": machine.get("loser_pile", []),
		"scratch_last_settled_ticket": _copy_dict(machine.get("last_settled_ticket", {})),
		"scratch_last_settled_pile": str(machine.get("last_settled_pile", "")),
		"scratch_machine_style": "physical_lottery_vending_cabinet",
		"scratch_machine_art_features": ["floor_unit", "jackpot_marquee", "glass_stock_rows", "touch_selection_console", "foil_pack_display", "selection_buttons", "motorized_lift_rails", "moving_pickup_shelf", "dispensing_tray", "waste_basket", "security_camera"],
		"scratch_ticket_face_style": "strict_three_layer_printed_ticket",
		"scratch_ticket_render_layers": _ticket_render_layers(active_ticket),
		"scratch_foil_style_id": _ticket_foil_style_id(active_ticket),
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
		"scratch_xray_peeks": _dictionary_array(active_ticket.get("xray_peeks", [])) if result_ready else [],
		"scratch_fortune": str(active_ticket.get("fortune_tier", "")) if result_ready else "",
		"scratch_penalty_shields": int(machine.get("penalty_shields_remaining", 0)),
		"scratch_rules": "%s Winners wait for the sales counter." % _ticket_play_label(str(active_ticket.get("type_id", "")), _dict_ref(active_ticket.get("mechanic", {}))) if not active_ticket.is_empty() else _machine_empty_rules(machine, stock),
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
	if not spec.inventory_mat:
		spec["room_focus_size"] = MachineRendererScript.DESIGN
		spec["surface_renderer_opaque"] = true
		spec["surface_back_rect"] = MachineRendererScript.LEAVE_BUTTON
		var cabinet := MachineRendererScript.CASE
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
		MachineRendererScript.draw(surface, state, glow)
		return true
	surface.surface_begin_design_space(SURFACE_DESIGN_SIZE)
	if not state.get("surface_parent_background",false):
		MatRenderer.draw_counter(surface,Rect2(Vector2.ZERO,SURFACE_DESIGN_SIZE))
	if state.has("scratch_filing_face"):
		_draw_mat_filing(surface,state)
		return true
	if state.has("scratch_wrapper"):
		MatRenderer.wrapper(surface,state)
		return true
	var ticket := _dict_ref(state.get("scratch_ticket",{}))
	if not state.get("scratch_single_focus",false):
		MatRenderer.ticket_slip(surface,state,_ticket_play_label(str(ticket.get("type_id","")),{}))
	if not state.get("scratch_single_focus",false) or state.get("scratch_drag_active",false):
		MatRenderer.discard(surface,_discard_target(state),bool(state.get("scratch_trash_armed",false)))
	_draw_ticket(surface,state,render_context)
	if not state.get("scratch_single_focus",false): _draw_file_animation(surface,state)
	return true


func _ticket_render_layers(ticket: Dictionary) -> Array:
	if ticket.is_empty():
		return []
	return ["background", "icons", "foil"]


func _ticket_foil_style_id(ticket: Dictionary) -> String:
	if ticket.is_empty():
		return ""
	return FoilRendererScript.style_id(ticket)


func surface_action_command(surface_action: String, index: int, _confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var machine := _ensure_machine_state(run_state, environment, false)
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
			if _dict_ref(machine.get("active_ticket", {})).is_empty():
				return GameModule.surface_command({"message": "There is no ticket to file."})
			if not _ticket_complete(_dict_ref(machine.get("active_ticket", {}))):
				return GameModule.surface_command({"message": "Scratch every box before filing."})
			return GameModule.surface_command({
				"action_id": SETTLE_ACTION,
				"action_kind": "legal",
				"direct_resolve": true,
				"skip_stake_validation": true,
				"preserve_surface_ui_state": false,
				"message": "Ticket filed.",
			})
		DISCARD_TICKET_ACTION:
			if _dict_ref(machine.get("active_ticket", {})).is_empty():
				return GameModule.surface_command({"message": "There is no ticket to discard."})
			var discard_state := ui_state.duplicate(false)
			discard_state["scratch_discard_unfinished"] = true
			return GameModule.surface_command({
				"ui_state": discard_state,
				"action_id": SETTLE_ACTION,
				"action_kind": "legal",
				"direct_resolve": true,
				"skip_stake_validation": true,
				"preserve_surface_ui_state": false,
				"message": "Ticket dropped in the waste basket.",
			})
	return {"handled": false}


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
			return GameModule.surface_command({
				"ui_state": next_state,
				"action_id": SETTLE_ACTION,
				"action_kind": "legal",
				"direct_resolve": true,
				"skip_stake_validation": true,
				"preserve_surface_ui_state": false,
				"message": "Ticket swiped into the waste basket.",
				"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP,
				"surface_audio_cue": "paper_peel",
			})
		_write_machine_state(environment, machine, run_state, false)
		return _scratch_pointer_surface_command(machine, next_state, {"surface_audio_loop_stop": SCRATCH_AUDIO_LOOP})
	if phase != "move" or not bool(next_state.get("scratch_drag_active", false)):
		return _scratch_pointer_surface_command(machine, next_state)
	var previous: Vector2 = next_state.get("scratch_last_pointer", board_position)
	next_state["scratch_last_pointer"] = board_position
	if previous.distance_squared_to(board_position) < 2.25:
		return _scratch_pointer_surface_command(machine, next_state)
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
	next_state["scratch_crumbs"] = [] if reduce_motion else _crumbs_for_segment(previous, board_position, int(scratch_result.get("erased_samples", 0)))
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
	var rect := MachineRendererScript.waste_basket_drop_rect(MACHINE_RECT)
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


func measure_rtp(type_id: String, samples: int = 20000, seed_text: String = "SCRATCH-RTP") -> Dictionary:
	var ticket_type := _ticket_type(type_id)
	var table := _dictionary_array(ticket_type.get("prize_table", []))
	var total_weight := 0
	for entry_value in table:
		total_weight += maxi(0, int((entry_value as Dictionary).get("weight", 0)))
	var price := maxi(1, int(ticket_type.get("price", 1)))
	var stream_seed := RunState.text_to_seed("%s:%s" % [seed_text, type_id])
	var stream_state := posmod(stream_seed, RngStream.MODULUS)
	if stream_state == 0:
		stream_state = 1
	var total_cost := 0
	var total_return := 0
	for _sample in range(maxi(1, samples)):
		stream_state = int((stream_state * RngStream.MULTIPLIER) % RngStream.MODULUS)
		var roll := 1 + int(stream_state % maxi(1, total_weight))
		var cursor := 0
		var payout := 0
		for entry_value in table:
			var entry: Dictionary = entry_value
			cursor += maxi(0, int(entry.get("weight", 0)))
			if roll <= cursor:
				payout = maxi(0, int(entry.get("payout", 0)))
				break
		total_cost += price
		total_return += payout
	return {
		"type_id": type_id,
		"samples": maxi(1, samples),
		"cost": total_cost,
		"return": total_return,
		"rtp": float(total_return) / float(maxi(1, total_cost)),
	}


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
	var xray_capacity := maxi(0, run_state.item_effect_total("scratch_peek_cells", get_family()) if run_state != null else 0)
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
		TicketTrade.discover(run_state, ticket)
		if xray_capacity > 0:
			ticket["xray_peeks"] = _xray_peeks(ticket, mini(xray_capacity, ticket_rng.randi_range(2, 3)), ticket_rng)
		if tarot_strength > 0:
			ticket["fortune_tier"] = _fortune_tier(ticket)
		_reserve_penalty_shields(ticket, shield_capacity)
		purchased_tickets.append(ticket)
		# Purchased stock belongs to the physical delivery tray until the player
		# collects it. Outcomes remain fixed here, but no scratch mask is allocated
		# and no ticket can be played through the moving mechanism.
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
	var first_ticket: Dictionary = purchased_tickets[0] if not purchased_tickets.is_empty() else {}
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
	message += " %s · market $%d untouched." % [TicketTrade.label(first_ticket), TicketMarket.print_price(run_state, first_ticket, TicketMarket.current_quote(run_state, ticket_type), TicketMarket.elapsed_minutes(run_state))]
	if not _dictionary_array(first_ticket.get("xray_peeks", [])).is_empty():
		message += " X-Ray Glasses ghost %d symbols through the coating." % _dictionary_array(first_ticket.get("xray_peeks", [])).size()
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
		"xray_peek_count": _dictionary_array(first_ticket.get("xray_peeks", [])).size(),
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
	# The live active ticket owns the high-resolution mask. Action results are
	# deep-copied for presentation/history, so return mask-free purchase receipts
	# rather than duplicating 49,152 samples at the purchase boundary.
	var purchase_receipts: Array = []
	for purchased_value in purchased_tickets:
		if typeof(purchased_value) != TYPE_DICTIONARY:
			continue
		purchase_receipts.append(_compact_purchase_receipt(purchased_value as Dictionary))
	result["scratch_ticket"] = purchase_receipts[0] if not purchase_receipts.is_empty() else {}
	result["scratch_purchased_tickets"] = purchase_receipts
	result["scratch_buy_quantity"] = quantity
	result["scratch_outcome_fixed_at_purchase"] = true
	result["suppress_music_outcome"] = true
	result["surface_audio_cue"] = "ticket_dispenser"
	result["surface_audio_context"] = {"action": "scratch_buy"}
	result["scratch_luck_modifier"] = luck
	result["scratch_xray_peeks"] = _dictionary_array(first_ticket.get("xray_peeks", [])).duplicate(true)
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
	# The machine owns the complete fixed outcome. The action result only needs
	# the durable public identity used by profile/report consumers; carrying the
	# full mechanic grid made result routing deep-copy large Bingo/Crossword
	# payloads a second time at the purchase boundary.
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
	for ticket_value in tray:
		if typeof(ticket_value) == TYPE_DICTIONARY:
			queue.append(ticket_value)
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
		if not _ticket_complete(ticket) and not discard_unfinished:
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
			if typeof(next_ticket) == TYPE_DICTIONARY:
				_ensure_ticket_regions(next_ticket)
		machine["pending_queue"] = queue
		machine["active_ticket"] = next_ticket
		if typeof(next_ticket) == TYPE_DICTIONARY and not (next_ticket as Dictionary).is_empty():
			machine["penalty_shields_remaining"] = maxi(0, int((next_ticket as Dictionary).get("lucky_penny_assist", 0)))
		else:
			machine["penalty_shields_remaining"] = 0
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
		if typeof(next_ticket) == TYPE_DICTIONARY and not (next_ticket as Dictionary).is_empty():
			message += " Next up: %s." % str((next_ticket as Dictionary).get("display_name", "ticket"))
	else:
		ticket["result_ready"] = _ticket_complete(ticket)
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


func _scratch_counter_ritual(machine: Dictionary, active_ticket: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var winners := _dictionary_array(machine.get("winner_pile", []))
	var losers := _dictionary_array(machine.get("loser_pile", []))
	var suspicion := run_state.suspicion_level() if run_state != null else 0
	var transaction := _copy_dict(machine.get("last_counter_transaction", {}))
	var stock_total := _stock_total(machine)
	var phase := "selection"
	if not winners.is_empty():
		phase = "redemption_ready"
	elif not active_ticket.is_empty():
		phase = "file" if bool(active_ticket.get("result_ready", false)) else "play"
	elif not _dictionary_array(machine.get("tray_stack", [])).is_empty():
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
	var stock_rows := _dictionary_array(machine.get("stock", []))
	var rack_rows: Array = []
	for row_value in stock_rows:
		var row: Dictionary = row_value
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
			{"id": "losing_ticket_pile", "count": losers.size() + maxi(0, int(machine.get("loser_archive_count", 0))), "visible": true, "material_energy": "spent"},
		],
		"transaction": transaction,
		"attention": {"tier": staff_state, "suspicion": suspicion, "reveals_hidden_outcomes": false},
	}


func _roll_ticket(ticket_type: Dictionary, rng: RngStream, luck_modifier: int, purchase_key: String, initialize_mask: bool = true) -> Dictionary:
	var prize := _weighted_prize(ticket_type, rng, luck_modifier)
	var mechanic := _copy_dict(ticket_type.get("mechanic", {}))
	var content := _build_mechanic_content(str(mechanic.get("type", "")), mechanic, prize, rng, purchase_key)
	var ticket_id := "%s:%s:%s" % [str(ticket_type.get("id", "ticket")), purchase_key, str(rng.randi_range(100000, 999999))]
	var ticket := {
		"id": ticket_id,
		"type_id": str(ticket_type.get("id", "")),
		"display_name": str(ticket_type.get("display_name", "Scratch Ticket")),
		"price": maxi(1, int(ticket_type.get("price", 1))),
		"top_prize": _definition_top_prize(ticket_type),
		"size_id": str(ticket_type.get("size_id", "medium_square")),
		"face": _copy_dict(ticket_type.get("face", {})),
		"mechanic": mechanic,
		"scratch": _copy_dict(ticket_type.get("scratch", {})),
		"outcome_id": str(prize.get("id", "blank")),
		"payout": maxi(0, int(prize.get("payout", 0))),
		"outcome": prize.duplicate(true),
		"mechanic_result": content,
		"spots": _dictionary_array(content.get("spots", [])),
		"outcome_fixed_at_purchase": true,
		"luck_modifier": luck_modifier,
		"settled": false,
	}
	var evaluated := _evaluate_mechanic(ticket)
	if evaluated != int(prize.get("payout", 0)):
		push_error("Scratch mechanic %s printed $%d but outcome row requires $%d." % [str(ticket.get("type_id", "")), evaluated, int(prize.get("payout", 0))])
		ticket["payout"] = maxi(0, int(prize.get("payout", 0)))
	else:
		ticket["payout"] = evaluated
	if initialize_mask:
		_initialize_ticket_mask(ticket, ticket_type)
	return ticket


func _definition_top_prize(ticket_type: Dictionary) -> int:
	var top := 0
	for prize_value in _dictionary_array(ticket_type.get("prize_table", [])):
		top = maxi(top, int((prize_value as Dictionary).get("payout", 0)))
	return top


func _initialize_ticket_mask(ticket: Dictionary, ticket_type: Dictionary) -> void:
	MaskScript.initialize(ticket, ticket_type)


func _ticket_art_regions(ticket: Dictionary) -> Array:
	return RegionModelScript.build(ticket)


func _sections_from_regions(regions: Array) -> Array:
	return MaskScript.sections_from_regions(regions)


func _build_mechanic_content(mechanic_type: String, mechanic: Dictionary, prize: Dictionary, rng: RngStream, generation_key: String = "") -> Dictionary:
	match mechanic_type:
		"match_two_of_three":
			return _build_two_fer_content(mechanic, prize, rng)
		"key_number_match":
			return _build_lucky_sevens_content(prize, rng)
		"tic_tac_toe":
			return _build_tic_tac_gold_content(prize, rng)
		"crossword":
			return _build_crossword_content(mechanic, prize, rng, generation_key)
		"bingo":
			return _build_bingo_content(prize, rng)
		"beat_dealer_poker":
			return _build_holdem_content(mechanic, prize, rng)
		"multi_game_vault":
			return _build_vault_content(prize, rng)
	return {"spots": []}


func _build_two_fer_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream) -> Dictionary:
	var match_symbol := str(prize.get("match_symbol", ""))
	var symbol_pool: Array = ["CLOVER", "BELL", "STAR", "2FER"]
	var symbols: Array = ["CLOVER", "BELL", "STAR"]
	if not match_symbol.is_empty():
		symbol_pool.erase(match_symbol)
		var other := str(symbol_pool[rng.randi_range(0, symbol_pool.size() - 1)])
		symbols = [match_symbol, match_symbol, other]
	else:
		_shuffle_array(symbol_pool, rng)
		symbols = [symbol_pool[0], symbol_pool[1], symbol_pool[2]]
	_shuffle_array(symbols, rng)
	var spots: Array = []
	for index in range(symbols.size()):
		spots.append({"index": index, "section_id": "play", "symbol": str(symbols[index]), "role": "pair_spot"})
	return {"spots": spots, "symbols": symbols, "legend": _copy_dict(mechanic.get("legend", {}))}


func _build_lucky_sevens_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var winning_seven := bool(prize.get("winning_seven", false))
	var bonus := bool(prize.get("bonus", false))
	var bonus_prize := 50 if bonus else 0
	var number_pool: Array = []
	for number in range(1, 41):
		if number != 7:
			number_pool.append(number)
	_shuffle_array(number_pool, rng)
	var winning_numbers: Array = [7, number_pool.pop_back()] if winning_seven else [number_pool.pop_back(), number_pool.pop_back()]
	var your_numbers: Array = []
	while your_numbers.size() < 6:
		var candidate := int(number_pool.pop_back())
		if not winning_numbers.has(candidate):
			your_numbers.append(candidate)
	var your_seven_count := clampi(int(prize.get("your_seven_count", 0)), 0, 6)
	var match_count := clampi(int(prize.get("match_count", 0)), 0, 6 - your_seven_count)
	for index in range(your_seven_count):
		your_numbers[index] = 7
	for index in range(match_count):
		your_numbers[your_seven_count + index] = int(winning_numbers[index % winning_numbers.size()])
	_shuffle_array(your_numbers, rng)
	var winner_count := 6 if winning_seven else your_seven_count + match_count
	var prizes := _split_amount(maxi(0, int(prize.get("payout", 0)) - bonus_prize), winner_count)
	var your_spots: Array = []
	var spots: Array = []
	for index in range(winning_numbers.size()):
		spots.append({"index": spots.size(), "section_id": "winning_numbers", "number": int(winning_numbers[index]), "role": "winning_number"})
	var prize_cursor := 0
	for index in range(your_numbers.size()):
		var number := int(your_numbers[index])
		var winner := winning_seven or number == 7 or winning_numbers.has(number)
		var amount := int(prizes[prize_cursor]) if winner and prize_cursor < prizes.size() else 0
		if winner:
			prize_cursor += 1
		var spot := {"index": spots.size(), "section_id": "your_numbers", "number": number, "prize": amount, "winner": winner, "auto_seven": number == 7, "role": "your_number"}
		your_spots.append(spot)
		spots.append(spot)
	var bonus_spot := {"index": spots.size(), "section_id": "bonus", "number": 7 if bonus else int(number_pool.pop_back()), "prize": bonus_prize, "winner": bonus, "role": "bonus_number"}
	spots.append(bonus_spot)
	return {"spots": spots, "winning_numbers": winning_numbers, "your_numbers": your_spots, "winning_seven": winning_seven, "bonus": bonus, "bonus_prize": bonus_prize, "bonus_number": int(bonus_spot.get("number", 0))}


func _build_tic_tac_gold_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var requested_lines := clampi(int(prize.get("line_count", 0)), 0, 8)
	var marks := _tic_marks_for_line_count_with_rng(requested_lines, rng)
	var completed := _tic_completed_lines(marks)
	var bonus := bool(prize.get("bonus", false))
	var payout := maxi(0, int(prize.get("payout", 0)))
	var bonus_prize := payout if bonus else 0
	var line_amounts := _split_amount(payout - bonus_prize, completed.size())
	var line_prizes: Array = []
	line_prizes.resize(8)
	line_prizes.fill(0)
	for index in range(completed.size()):
		line_prizes[int(completed[index])] = int(line_amounts[index])
	var spots: Array = []
	for index in range(9):
		spots.append({"index": index, "section_id": "board", "mark": "WIN" if bool(marks[index]) else "MISS", "role": "board_mark", "variant": rng.randi_range(0, 7)})
	spots.append({"index": 9, "section_id": "bonus", "mark": "GOLD" if bonus else "DUST", "prize": bonus_prize, "role": "bonus", "variant": rng.randi_range(0, 7)})
	return {"spots": spots, "marks": marks, "completed_lines": completed, "line_prizes": line_prizes, "bonus": bonus, "bonus_prize": bonus_prize, "print_variant": rng.randi_range(1000, 9999)}


func _build_crossword_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream, generation_key: String = "") -> Dictionary:
	var puzzle_index := _crossword_puzzle_index(generation_key, rng)
	var words := _crossword_layout_words(puzzle_index)
	var layout := _crossword_layout_entries(words)
	var requested_count := clampi(int(prize.get("word_count", 0)), 0, words.size())
	var valid_completed_sets := _crossword_valid_completed_sets(words, requested_count)
	if valid_completed_sets.is_empty():
		push_error("Crossword puzzle %d cannot represent exactly %d completed words." % [puzzle_index, requested_count])
		return {"spots": []}
	var selected_words: Array = valid_completed_sets[rng.randi_range(0, valid_completed_sets.size() - 1)]
	var bank := _crossword_letter_bank(words, selected_words, rng)
	var completed_words: Array = []
	for word_value in words:
		if _crossword_word_complete(str(word_value), bank):
			completed_words.append(str(word_value))
	var completed_count := completed_words.size()
	if completed_count != requested_count:
		push_error("Crossword puzzle %d printed %d completed words but prize requires %d." % [puzzle_index, completed_count, requested_count])
	var spots: Array = []
	for index in range(bank.size()):
		spots.append({"index": spots.size(), "section_id": "letter_bank", "letter": str(bank[index]), "bank_index": index, "role": "bank_letter"})
	var cell_map: Dictionary = {}
	for entry in layout:
		var word := str(entry.get("word", ""))
		var across := str(entry.get("dir", "")) == "across"
		for letter_index in range(word.length()):
			var column := int(entry.get("x", 0)) + (letter_index if across else 0)
			var row := int(entry.get("y", 0)) + (0 if across else letter_index)
			var key := "%d,%d" % [column, row]
			var letter := word.substr(letter_index, 1)
			var cell: Dictionary = cell_map.get(key, {"column": column, "row": row, "letter": letter, "words": [], "complete": false, "matched": bank.has(letter)})
			var cell_words: Array = cell.get("words", []) if typeof(cell.get("words", [])) == TYPE_ARRAY else []
			if not cell_words.has(word):
				cell_words.append(word)
			cell["words"] = cell_words
			cell["complete"] = bool(cell.get("complete", false)) or completed_words.has(word)
			cell["matched"] = bool(cell.get("matched", false)) or bank.has(letter)
			cell_map[key] = cell
	var keys := cell_map.keys()
	keys.sort()
	for key in keys:
		var cell: Dictionary = cell_map[key]
		cell["index"] = spots.size()
		cell["section_id"] = "crossword"
		cell["role"] = "crossword_cell"
		spots.append(cell)
	return {
		"spots": spots,
		"letter_bank": bank,
		"words": words,
		"completed_words": completed_words,
		"word_count": completed_count,
		"legend": _copy_dict(mechanic.get("legend", {})),
		"crossword_layout": layout,
		"puzzle_id": "crossword-%05d" % puzzle_index,
		"puzzle_generation": "procedural_interlocking_v2",
	}


func _crossword_puzzle_index(generation_key: String, rng: RngStream) -> int:
	if generation_key.is_empty():
		return rng.randi_range(0, CROSSWORD_PUZZLE_CYCLE - 1) if rng != null else 0
	var separator := generation_key.rfind(":")
	if separator >= 0:
		var suffix := generation_key.substr(separator + 1)
		if suffix.is_valid_int():
			var purchase_namespace := generation_key.left(separator)
			var namespace_offset := posmod(RunState.text_to_seed(purchase_namespace), CROSSWORD_PUZZLE_CYCLE)
			return posmod(namespace_offset + int(suffix), CROSSWORD_PUZZLE_CYCLE)
	return posmod(RunState.text_to_seed(generation_key), CROSSWORD_PUZZLE_CYCLE)


func _crossword_layout_words(puzzle_index: int) -> Array:
	var cursor := posmod(puzzle_index, CROSSWORD_PUZZLE_CYCLE)
	var family_index := floori(float(cursor) / 5.0)
	var final_index := cursor % 5
	var family: Dictionary = CROSSWORD_PUZZLE_FAMILIES[family_index]
	var words: Array = (family.get("base", []) as Array).duplicate(false)
	words.append(str((family.get("finals", []) as Array)[final_index]))
	return words


func _crossword_layout_entries(words: Array) -> Array:
	var result: Array = []
	for index in range(mini(words.size(), CROSSWORD_LAYOUT_SLOTS.size())):
		var entry: Dictionary = (CROSSWORD_LAYOUT_SLOTS[index] as Dictionary).duplicate(true)
		var word := str(words[index])
		if word.length() != int(entry.get("length", 0)):
			push_error("Crossword puzzle word %s does not fit layout slot %d." % [word, index])
		entry["word"] = word
		entry.erase("length")
		result.append(entry)
	return result


func _crossword_valid_completed_sets(words: Array, completed_count: int) -> Array:
	var result: Array = []
	for selection_mask in range(1 << words.size()):
		var selected_words: Array = []
		for word_index in range(words.size()):
			if (selection_mask & (1 << word_index)) != 0:
				selected_words.append(str(words[word_index]))
		if selected_words.size() != completed_count:
			continue
		var required_letters := _crossword_letter_set(selected_words)
		if required_letters.size() > 18:
			continue
		var exact := true
		for word_value in words:
			var word := str(word_value)
			if selected_words.has(word):
				continue
			var has_blocker := false
			for letter_index in range(word.length()):
				if not required_letters.has(word.substr(letter_index, 1)):
					has_blocker = true
					break
			if not has_blocker:
				exact = false
				break
		if exact:
			result.append(selected_words)
	return result


func _crossword_letter_bank(words: Array, completed_words: Array, rng: RngStream) -> Array:
	var required_letters := _crossword_letter_set(completed_words)
	var blocked_letters := {}
	for word_value in words:
		var word := str(word_value)
		if completed_words.has(word):
			continue
		var blocker_candidates: Array = []
		for letter_index in range(word.length()):
			var letter := word.substr(letter_index, 1)
			if not required_letters.has(letter) and not blocker_candidates.has(letter):
				blocker_candidates.append(letter)
		_shuffle_array(blocker_candidates, rng)
		if blocker_candidates.is_empty():
			push_error("Crossword word %s has no letter available to keep it incomplete." % word)
			continue
		blocked_letters[str(blocker_candidates[0])] = true
	var bank: Array = required_letters.keys()
	var fillers: Array = []
	for letter_index in range(CROSSWORD_LETTERS.length()):
		var letter := CROSSWORD_LETTERS.substr(letter_index, 1)
		if not required_letters.has(letter) and not blocked_letters.has(letter):
			fillers.append(letter)
	_shuffle_array(fillers, rng)
	for filler_value in fillers:
		if bank.size() >= 18:
			break
		bank.append(str(filler_value))
	if bank.size() != 18:
		push_error("Crossword letter bank contains %d letters instead of 18." % bank.size())
	_shuffle_array(bank, rng)
	return bank


func _crossword_letter_set(words: Array) -> Dictionary:
	var letters := {}
	for word_value in words:
		var word := str(word_value)
		for letter_index in range(word.length()):
			letters[word.substr(letter_index, 1)] = true
	return letters


func _crossword_word_complete(word: String, bank: Array) -> bool:
	for letter_index in range(word.length()):
		if not bank.has(word.substr(letter_index, 1)):
			return false
	return true


func _build_bingo_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var caller_numbers := _bingo_called_numbers(rng)
	var total_lines := maxi(0, int(prize.get("line_count", 0)))
	var blackout_cards := clampi(int(prize.get("blackout_cards", 0)), 0, 4)
	var cards: Array = []
	var spots: Array = []
	for number in caller_numbers:
		spots.append({"index": spots.size(), "section_id": "callers", "number": int(number), "role": "caller"})
	var paying_card_count := blackout_cards if blackout_cards > 0 else mini(4, int(ceil(float(total_lines) / 2.0)))
	var card_payouts := _split_amount(maxi(0, int(prize.get("payout", 0))), maxi(1, paying_card_count))
	var payout_cursor := 0
	var remaining_lines := 0 if blackout_cards > 0 else total_lines
	for card_index in range(4):
		var blackout := card_index < blackout_cards
		var daubed: Array = []
		daubed.resize(25)
		daubed.fill(false)
		if blackout:
			daubed.fill(true)
		else:
			daubed[12] = true
			var requested_card_lines := mini(remaining_lines, 2)
			remaining_lines -= requested_card_lines
			for line_index in range(requested_card_lines):
				for column in range(5):
					daubed[line_index * 5 + column] = true
		var numbers := _bingo_card_numbers(card_index, daubed, caller_numbers)
		for cell_index in range(25):
			daubed[cell_index] = cell_index == 12 or caller_numbers.has(int(numbers[cell_index]))
		var card_lines := _bingo_completed_line_count(daubed)
		var pays := blackout or card_lines > 0
		var card_payout := int(card_payouts[payout_cursor]) if pays and payout_cursor < card_payouts.size() else 0
		if pays:
			payout_cursor += 1
		var card := {"index": card_index, "numbers": numbers, "daubed": daubed, "completed_lines": card_lines, "blackout": blackout, "payout": card_payout}
		cards.append(card)
		for cell_index in range(25):
			spots.append({"index": spots.size(), "section_id": "card_%d" % (card_index + 1), "number": int(numbers[cell_index]), "daubed": bool(daubed[cell_index]), "role": "bingo_cell"})
	return {"spots": spots, "caller_numbers": caller_numbers, "cards": cards, "line_count": total_lines, "blackout_cards": blackout_cards}


func _bingo_called_numbers(rng: RngStream = null) -> Array:
	if rng == null:
		return [1, 4, 7, 10, 13, 16, 19, 22, 25, 28, 31, 35, 39, 43, 46, 49, 52, 55, 58, 61, 64, 67, 70, 73]
	var result: Array = []
	var counts := [5, 5, 4, 5, 5]
	for column in range(5):
		var pool: Array = []
		for number in range(column * 15 + 1, column * 15 + 16):
			pool.append(number)
		_shuffle_array(pool, rng)
		for index in range(int(counts[column])):
			result.append(pool[index])
	_shuffle_array(result, rng)
	return result


func _bingo_card_numbers(card_index: int, daubed: Array, caller_numbers: Array) -> Array:
	var numbers: Array = []
	numbers.resize(25)
	var called_by_column: Array = [[], [], [], [], []]
	var uncalled_by_column: Array = [[], [], [], [], []]
	for column in range(5):
		for number in range(column * 15 + 1, column * 15 + 16):
			if caller_numbers.has(number):
				(called_by_column[column] as Array).append(number)
			else:
				(uncalled_by_column[column] as Array).append(number)
	var called_cursor := [0, 0, 0, 0, 0]
	var uncalled_cursor := [0, 0, 0, 0, 0]
	for cell_index in range(25):
		if cell_index == 12:
			numbers[cell_index] = 0
			continue
		var column := cell_index % 5
		var pool: Array = called_by_column[column] if bool(daubed[cell_index]) else uncalled_by_column[column]
		var cursor: Array = called_cursor if bool(daubed[cell_index]) else uncalled_cursor
		var pool_index := (int(cursor[column]) + card_index) % pool.size()
		numbers[cell_index] = int(pool[pool_index])
		cursor[column] = int(cursor[column]) + 1
	return numbers


func _bingo_completed_line_count(daubed: Array) -> int:
	if daubed.size() < 25:
		return 0
	var lines := 0
	for row in range(5):
		var row_complete := true
		for column in range(5):
			row_complete = row_complete and bool(daubed[row * 5 + column])
		lines += 1 if row_complete else 0
	for column in range(5):
		var column_complete := true
		for row in range(5):
			column_complete = column_complete and bool(daubed[row * 5 + column])
		lines += 1 if column_complete else 0
	var diagonal_a := true
	var diagonal_b := true
	for index in range(5):
		diagonal_a = diagonal_a and bool(daubed[index * 5 + index])
		diagonal_b = diagonal_b and bool(daubed[index * 5 + (4 - index)])
	lines += 1 if diagonal_a else 0
	lines += 1 if diagonal_b else 0
	return lines


func _build_holdem_content(mechanic: Dictionary, prize: Dictionary, rng: RngStream) -> Dictionary:
	var your_rank := str(prize.get("your_rank", "HIGH CARD"))
	var dealer_rank := str(prize.get("dealer_rank", "PAIR"))
	var rank_order := _string_array(mechanic.get("rank_order", []))
	var wild := bool(prize.get("wild", false))
	var base_your_rank := your_rank
	var final_rank_index := rank_order.find(your_rank)
	if wild and final_rank_index > 0:
		base_your_rank = str(rank_order[final_rank_index - 1])
	var your_hand := _poker_hand_for_rank(your_rank, bool(prize.get("pocket_aces", false)), rng)
	var dealer_hand := _poker_hand_for_rank(dealer_rank, false, rng)
	_shuffle_array(your_hand, rng)
	_shuffle_array(dealer_hand, rng)
	var spots: Array = []
	for card_value in your_hand:
		spots.append({"index": spots.size(), "section_id": "your_hand", "card": str(card_value), "role": "your_card"})
	for card_value in dealer_hand:
		spots.append({"index": spots.size(), "section_id": "dealer_hand", "card": str(card_value), "role": "dealer_card"})
	spots.append({"index": spots.size(), "section_id": "wild", "card": "WILD" if wild else "NO WILD", "role": "wild"})
	return {"spots": spots, "your_hand": your_hand, "dealer_hand": dealer_hand, "base_your_rank": base_your_rank, "your_rank": your_rank, "dealer_rank": dealer_rank, "wild": wild, "pocket_aces": bool(prize.get("pocket_aces", false)), "printed_prize": maxi(0, int(prize.get("payout", 0)))}


func _build_vault_content(prize: Dictionary, rng: RngStream) -> Dictionary:
	var payout := maxi(0, int(prize.get("payout", 0)))
	var multiplier := clampi(int(prize.get("multiplier", 2)), 2, 20)
	var hit_count := clampi(int(prize.get("ladder_hits", 0)), 0, 5)
	var gold_bar := bool(prize.get("gold_bar", false))
	var vault_win := bool(prize.get("vault_win", false))
	var winning_rungs := 5 if gold_bar else hit_count
	var ladder_total := payout / 5 if vault_win else payout
	var vault_payout := payout - ladder_total
	var ladder_base_total := ladder_total / multiplier
	var ladder_remainder := ladder_total - ladder_base_total * multiplier
	var ladder_base_prizes := _random_split_amount(ladder_base_total, winning_rungs, rng)
	var rung_order := [0, 1, 2, 3, 4]
	_shuffle_array(rung_order, rng)
	var winning_indices: Array = rung_order.slice(0, winning_rungs)
	var ladder: Array = []
	var spots: Array = [{"index": 0, "section_id": "multiplier", "multiplier": multiplier, "role": "multiplier"}]
	var payout_cursor := 0
	for rung in range(5):
		var match_win := winning_indices.has(rung)
		var base_prize := int(ladder_base_prizes[payout_cursor]) if match_win and payout_cursor < ladder_base_prizes.size() else 0
		var multiplied_prize := base_prize * multiplier + (ladder_remainder if payout_cursor == 0 and match_win else 0)
		if match_win:
			payout_cursor += 1
		var entry := {"rung": rung + 1, "match": match_win, "base_prize": base_prize, "payout": multiplied_prize}
		ladder.append(entry)
		spots.append({"index": spots.size(), "section_id": "cash_ladder", "rung": rung + 1, "match": match_win, "base_prize": base_prize, "payout": multiplied_prize, "role": "ladder"})
	spots.append({"index": spots.size(), "section_id": "gold_bar", "symbol": "GOLD BAR" if gold_bar else "BRASS", "win_all": gold_bar, "role": "gold_bar"})
	spots.append({"index": spots.size(), "section_id": "final_vault", "symbol": "OPEN" if vault_win else "SEALED", "payout": vault_payout, "role": "vault"})
	return {"spots": spots, "multiplier": multiplier, "ladder": ladder, "gold_bar": gold_bar, "vault_win": vault_win, "vault_payout": vault_payout}


func _evaluate_mechanic(ticket: Dictionary) -> int:
	var mechanic: Dictionary = ticket.get("mechanic", {}) if typeof(ticket.get("mechanic", {})) == TYPE_DICTIONARY else {}
	var result: Dictionary = ticket.get("mechanic_result", {}) if typeof(ticket.get("mechanic_result", {})) == TYPE_DICTIONARY else {}
	match str(mechanic.get("type", "")):
		"match_two_of_three":
			var symbols: Array = result.get("symbols", []) if typeof(result.get("symbols", [])) == TYPE_ARRAY else []
			var legend: Dictionary = result.get("legend", {}) if typeof(result.get("legend", {})) == TYPE_DICTIONARY else {}
			for symbol_value in symbols:
				if symbols.count(symbol_value) >= 2:
					return maxi(0, int(legend.get(str(symbol_value), 0)))
		"key_number_match":
			var winning: Array = result.get("winning_numbers", []) if typeof(result.get("winning_numbers", [])) == TYPE_ARRAY else []
			var win_all := winning.has(7)
			var total := 0
			for spot_value in _dictionary_array(result.get("your_numbers", [])):
				var spot: Dictionary = spot_value
				var number := int(spot.get("number", -1))
				if win_all or number == 7 or winning.has(number):
					total += maxi(0, int(spot.get("prize", 0)))
			if bool(result.get("bonus", false)) and int(result.get("bonus_number", 0)) == 7:
				total += maxi(0, int(result.get("bonus_prize", 0)))
			return total
		"tic_tac_toe":
			var total := maxi(0, int(result.get("bonus_prize", 0))) if bool(result.get("bonus", false)) else 0
			var line_prizes: Array = result.get("line_prizes", []) if typeof(result.get("line_prizes", [])) == TYPE_ARRAY else []
			for line_index in _tic_completed_lines(result.get("marks", []) if typeof(result.get("marks", [])) == TYPE_ARRAY else []):
				if int(line_index) < line_prizes.size():
					total += maxi(0, int(line_prizes[int(line_index)]))
			return total
		"crossword":
			var legend: Dictionary = result.get("legend", {}) if typeof(result.get("legend", {})) == TYPE_DICTIONARY else {}
			return maxi(0, int(legend.get(str(int(result.get("word_count", 0))), 0)))
		"bingo":
			var total := 0
			for card_value in _dictionary_array(result.get("cards", [])):
				total += maxi(0, int((card_value as Dictionary).get("payout", 0)))
			return total
		"beat_dealer_poker":
			var pocket_aces := bool(result.get("pocket_aces", false))
			var rank_order := _string_array(mechanic.get("rank_order", []))
			var your_rank := rank_order.find(str(result.get("your_rank", "")))
			var dealer_rank := rank_order.find(str(result.get("dealer_rank", "")))
			return maxi(0, int(result.get("printed_prize", 0))) if pocket_aces or your_rank > dealer_rank else 0
		"multi_game_vault":
			var total := maxi(0, int(result.get("vault_payout", 0))) if bool(result.get("vault_win", false)) else 0
			var multiplier := clampi(int(result.get("multiplier", 2)), 2, 20)
			var gold_bar := bool(result.get("gold_bar", false))
			for rung_value in _dictionary_array(result.get("ladder", [])):
				var rung: Dictionary = rung_value
				if bool(rung.get("match", false)) or gold_bar:
					total += maxi(0, int(rung.get("base_prize", 0)) * multiplier)
					if int(rung.get("base_prize", 0)) * multiplier != int(rung.get("payout", 0)):
						total += maxi(0, int(rung.get("payout", 0)) - int(rung.get("base_prize", 0)) * multiplier)
			return total
	return 0


func _split_amount(total: int, count: int) -> Array:
	var result: Array = []
	if count <= 0:
		return result
	var base := floori(float(maxi(0, total)) / float(count))
	var remainder := maxi(0, total) % count
	for index in range(count):
		result.append(base + (1 if index < remainder else 0))
	return result


func _shuffle_array(values: Array, rng: RngStream) -> void:
	for index in range(values.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var held: Variant = values[index]
		values[index] = values[swap_index]
		values[swap_index] = held


func _tic_line_indices() -> Array:
	return [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]


func _tic_completed_lines(marks: Array) -> Array:
	var result: Array = []
	if marks.size() < 9:
		return result
	var lines := _tic_line_indices()
	for line_index in range(lines.size()):
		var line: Array = lines[line_index]
		if bool(marks[int(line[0])]) and bool(marks[int(line[1])]) and bool(marks[int(line[2])]):
			result.append(line_index)
	return result


func _tic_marks_for_line_count(line_count: int) -> Array:
	for bits in range(512):
		var marks: Array = []
		for index in range(9):
			marks.append((bits & (1 << index)) != 0)
		if _tic_completed_lines(marks).size() == line_count:
			return marks
	var full: Array = []
	full.resize(9)
	full.fill(line_count >= 8)
	return full


func _tic_marks_for_line_count_with_rng(line_count: int, rng: RngStream) -> Array:
	var candidates: Array = []
	for bits in range(512):
		var marks: Array = []
		for index in range(9):
			marks.append((bits & (1 << index)) != 0)
		if _tic_completed_lines(marks).size() == line_count:
			candidates.append(marks)
	if candidates.is_empty():
		return _tic_marks_for_line_count(line_count)
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func _poker_hand_for_rank(rank_name: String, pocket_aces: bool, rng: RngStream = null) -> Array:
	var suit_offset := rng.randi_range(0, 3) if rng != null else 0
	var rank_offset := rng.randi_range(0, 7) if rng != null else 0
	if pocket_aces:
		return [_card_code(14, suit_offset), _card_code(14, suit_offset + 1), _card_code(9 + rank_offset % 4, suit_offset + 2), _card_code(5 + rank_offset % 3, suit_offset + 3), _card_code(2 + rank_offset % 2, suit_offset)]
	match rank_name:
		"PAIR":
			var pair_rank := 10 + rank_offset % 4
			return [_card_code(pair_rank, suit_offset), _card_code(pair_rank, suit_offset + 1), _card_code(8, suit_offset + 2), _card_code(5, suit_offset + 3), _card_code(2, suit_offset)]
		"TWO PAIR":
			var high_pair := 11 + rank_offset % 3
			var low_pair := 6 + rank_offset % 3
			return [_card_code(high_pair, suit_offset), _card_code(high_pair, suit_offset + 1), _card_code(low_pair, suit_offset + 2), _card_code(low_pair, suit_offset + 3), _card_code(2, suit_offset)]
		"STRAIGHT":
			var straight_high := 8 + rank_offset % 5
			var straight_hand: Array = []
			for index in range(5):
				straight_hand.append(_card_code(straight_high - index, suit_offset + index))
			return straight_hand
		"FLUSH":
			var flush_hand: Array = []
			for rank in [13, 11, 8, 5 + rank_offset % 2, 2]:
				flush_hand.append(_card_code(rank, suit_offset))
			return flush_hand
		"FULL HOUSE":
			var triple_rank := 10 + rank_offset % 4
			var pair_rank := 4 + rank_offset % 4
			return [_card_code(triple_rank, suit_offset), _card_code(triple_rank, suit_offset + 1), _card_code(triple_rank, suit_offset + 2), _card_code(pair_rank, suit_offset), _card_code(pair_rank, suit_offset + 1)]
		"FOUR KIND":
			var quad_rank := 7 + rank_offset % 7
			var quad_hand: Array = []
			for suit in range(4):
				quad_hand.append(_card_code(quad_rank, suit))
			quad_hand.append(_card_code(2 + rank_offset % 3, suit_offset))
			return quad_hand
		"STRAIGHT FLUSH":
			var flush_high := 8 + rank_offset % 5
			var straight_flush_hand: Array = []
			for index in range(5):
				straight_flush_hand.append(_card_code(flush_high - index, suit_offset))
			return straight_flush_hand
		"ROYAL FLUSH":
			var royal_hand: Array = []
			for rank in [14, 13, 12, 11, 10]:
				royal_hand.append(_card_code(rank, suit_offset))
			return royal_hand
	return [_card_code(14, suit_offset), _card_code(11, suit_offset + 3), _card_code(8, suit_offset + 2), _card_code(5, suit_offset + 1), _card_code(2 + rank_offset % 2, suit_offset)]


func _card_code(rank: int, suit: int) -> String:
	var rank_label := "A" if rank == 14 else "K" if rank == 13 else "Q" if rank == 12 else "J" if rank == 11 else str(rank)
	return "%s%s" % [rank_label, ["S", "H", "C", "D"][posmod(suit, 4)]]


func _random_split_amount(total: int, count: int, rng: RngStream) -> Array:
	if count <= 0:
		return []
	if rng == null or count == 1:
		return _split_amount(total, count)
	var weights: Array = []
	var weight_total := 0
	for _index in range(count):
		var weight := rng.randi_range(2, 11)
		weights.append(weight)
		weight_total += weight
	var result: Array = []
	var assigned := 0
	for index in range(count):
		var amount := maxi(0, int(floor(float(total) * float(weights[index]) / float(weight_total))))
		result.append(amount)
		assigned += amount
	var remainder_index := rng.randi_range(0, count - 1)
	result[remainder_index] = int(result[remainder_index]) + maxi(0, total - assigned)
	var result_total := 0
	for amount in result:
		result_total += int(amount)
	if result_total != total:
		result[0] = int(result[0]) + (total - result_total)
	return result


func _weighted_prize(ticket_type: Dictionary, rng: RngStream, luck_modifier: int) -> Dictionary:
	var table := _dictionary_array(ticket_type.get("prize_table", []))
	if table.is_empty():
		return {"id": "blank", "payout": 0}
	var total := 0
	for entry_value in table:
		total += maxi(0, int((entry_value as Dictionary).get("weight", 0)))
	var roll := clampi(rng.randi_range(1, maxi(1, total)) + luck_modifier * 18, 1, maxi(1, total))
	var cursor := 0
	for entry_value in table:
		var entry: Dictionary = entry_value
		cursor += maxi(0, int(entry.get("weight", 0)))
		if roll <= cursor:
			return entry.duplicate(true)
	return (table[table.size() - 1] as Dictionary).duplicate(true)


func _reserve_penalty_shields(ticket: Dictionary, count: int) -> void:
	var assist := maxi(0, count)
	ticket["lucky_penny_assist"] = assist
	if assist <= 0:
		return
	var scratch := _copy_dict(ticket.get("scratch", {}))
	scratch["sweep_threshold"] = maxf(0.75, float(scratch.get("sweep_threshold", DEFAULT_SWEEP_THRESHOLD)) - minf(0.05, float(assist) * 0.01))
	ticket["scratch"] = scratch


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


func _draw_compact_tabs(surface, active_tab: String) -> void:
	var origin := Vector2(306, 8) if active_tab == "machine" else Vector2(18, 8)
	_draw_compact_tab(surface, Rect2(origin, Vector2(118, 30)), "MACHINE", "scratch_compact_machine", active_tab == "machine")
	_draw_compact_tab(surface, Rect2(origin + Vector2(124, 0), Vector2(118, 30)), "TICKET", "scratch_compact_ticket", active_tab == "ticket")


func _draw_compact_tab(surface, rect: Rect2, label: String, action: String, selected: bool) -> void:
	surface.draw_rect(rect, Color("#17644c") if selected else Color("#171313"))
	surface.draw_rect(rect, Color("#69efb3") if selected else Color("#7d6249"), false, 2)
	surface.surface_label_centered(label, rect, 9, C_WHITE if selected else C_SOFT)
	surface.surface_add_hit(rect, action, 0)


func _draw_ticket(surface, state: Dictionary, render_context: Dictionary = {}) -> void:
	var ticket := _dict_ref(state.get("scratch_ticket", {}))
	_configure_active_ticket_layout(ticket, bool(state.get("scratch_compact_mode", false)))
	if not state.get("scratch_single_focus",false):
		_draw_result_piles(surface, state)
		_draw_queue_stack(surface, state)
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
	BackgroundRendererScript.draw(surface, ticket, art_frame)
	MatRenderer.ItemArt.Finish.ticket(surface,ticket,art_frame,state.get("scratch_reduce_motion",false))
	if layer_count >= 2:
		IconRendererScript.draw(surface, ticket, art_frame)
	if layer_count >= 3:
		_foil_renderer.draw(surface, ticket, art_frame, state)
	if state.get("scratch_single_focus",false) and not state.get("scratch_drag_active",false):
		MatRenderer.focus_ticket(surface,art_frame,ticket,SURFACE_DESIGN_SIZE)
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
	surface.surface_label("Filed tickets",Vector2(34,292),17,MatRenderer.GOLD)
	if due > 0:
		surface.surface_label("$%d due" % due,Vector2(151,292),13,Color("#bee7c9"))
	MatRenderer.pocket(surface,WIN_PILE_RECT,winners,true,_array_ref(state.get("scratch_winner_pile",[])),state.get("scratch_reduce_motion",false))
	MatRenderer.pocket(surface,LOSS_PILE_RECT,int(state.get("scratch_loser_count",0)),false,_array_ref(state.get("scratch_loser_pile",[])),state.get("scratch_reduce_motion",false))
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
		if BackgroundRendererScript.texture_for(type_id) != null:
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


func _draw_mat_filing(surface, state: Dictionary) -> void:
	var ticket: Dictionary = state.scratch_filing_face
	var progress := float(state.scratch_filing_progress)
	var winning: bool = state.scratch_last_settled_pile == "winner_pile"
	var target := WIN_PILE_RECT if winning else LOSS_PILE_RECT
	MatRenderer.prize_slip(surface,int(ticket.payout))
	for winner: bool in [true,false]:
		var rect := WIN_PILE_RECT if winner else LOSS_PILE_RECT
		var pile: Array = state.scratch_winner_pile if winner else state.scratch_loser_pile
		var count := int(state.scratch_winner_count if winner else state.scratch_loser_count)
		if winner == winning and progress < 1.0:
			pile = pile.slice(0,maxi(0,pile.size()-1))
			count -= 1
		MatRenderer.pocket(surface,rect,maxi(0,count),winner,pile,state.get("scratch_reduce_motion",false))
	if progress >= 1.0: return
	var full := _ticket_art_frame(ticket,_ticket_rect_for_size(ticket.get("size_id","medium_square")))
	var filed: Array = state.scratch_winner_pile if winning else state.scratch_loser_pile
	var sleeve := _ticket_art_frame(ticket,MatRenderer.pocket_slot(target,clampi(filed.size()-1,0,2)))
	var frame := Rect2(full.position.lerp(sleeve.position,progress),full.size.lerp(sleeve.size,progress))
	frame.position.y -= 38.0*sin(progress*PI)
	BackgroundRendererScript.draw(surface,ticket,frame)
	MatRenderer.ItemArt.Finish.ticket(surface,ticket,frame,state.get("scratch_reduce_motion",false))
	IconRendererScript.draw(surface,ticket,frame)
	if progress > 0.84:
		var count := int(state.scratch_winner_count if winning else state.scratch_loser_count)
		MatRenderer.pocket_front(surface,target,maxi(0,count-1),winning)


func _draw_file_animation(surface, state: Dictionary) -> void:
	if not bool(surface.surface_animation_active(FILE_CHANNEL)):
		return
	var ticket := _dict_ref(state.get("scratch_last_settled_ticket", {}))
	if ticket.is_empty():
		return
	var progress := _ease_in_out_cubic(surface.surface_animation_progress(FILE_CHANNEL))
	var discarded := bool(ticket.get("discarded_unfinished", false))
	var winner := str(state.get("scratch_last_settled_pile", "")) == "winner_pile"
	var basket := MachineRendererScript.waste_basket_rect(MACHINE_RECT)
	var target := basket.get_center() if discarded else WIN_PILE_RECT.get_center() if winner else LOSS_PILE_RECT.get_center()
	var source := active_ticket_rect.get_center()
	var position := source.lerp(target, progress)
	var size := active_ticket_rect.size.lerp(Vector2(54, 38), progress)
	_draw_mini_scratch_ticket(surface, ticket, Rect2(position - size * 0.5, size), 1.0 - progress * 0.35)


func _ease_in_out_cubic(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5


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


func _machine_empty_rules(machine: Dictionary, stock: Array) -> String:
	var tray_count := _dictionary_array(machine.get("tray_stack", [])).size()
	if tray_count > 0:
		return "%d delivered ticket%s waiting. Click the machine tray to move %s into the play area." % [tray_count, "" if tray_count == 1 else "s", "it" if tray_count == 1 else "them"]
	for slot_value in stock:
		if typeof(slot_value) == TYPE_DICTIONARY and int((slot_value as Dictionary).get("remaining", 0)) > 0:
			return "Buy a ticket, scratch each silver box, then file the result."
	if bool(machine.get("scalper_present", false)):
		return "A scalper is camped beside the machine. Every slot is empty while he watches the release."
	return "This machine is sold out for now. It releases a small batch every three hours, but posts no countdown."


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
# On first arrival the room generator takes over this exact stock and any ticket in the lift.
func advance_unvisited_gas(run: RunState, seconds: float) -> void:
	if not VendorTerms.needs_unvisited_gas_tick(run):
		return
	var room := {"id":VendorTerms.GAS,"world_node_id":VendorTerms.GAS,"archetype_id":VendorTerms.GAS,"display_name":"Gas Station","vendor_projection":true,"game_states":{}}
	var cabinet: Dictionary = run.narrative_flags.get(VendorTerms.UNVISITED,{})
	if cabinet.is_empty(): cabinet=_generate_machine_state(run,room,run.create_rng("gas-vendor-stock"))
	room.game_states[get_id()]=cabinet
	run.narrative_flags[VendorTerms.UNVISITED]=cabinet
	advance_line(run,room,seconds,false,0)

# Vince only buys loose tickets. When someone queues, count physical copies
# across bays before starting his next purchase; an in-flight sale is already his.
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


# Cabinet staging reads only currently visible prints and the portable ticket
# already in play. The normal draw path still owns all art and fallback rules.
func cabinet_art_paths(run: RunState, environment: Dictionary) -> PackedStringArray:
	var machine: Dictionary = environment.get("game_states", {}).get(get_id(), {})
	var prints: Array = (machine.get("stock", []) as Array).duplicate()
	var portable := run.portable_ticket_state(get_id(), environment)
	prints.append(portable.get("active_ticket", machine.get("active_ticket", {})))
	prints.append_array(portable.get("tray_stack", machine.get("tray_stack", [])))
	var paths := PackedStringArray()
	var packaging := MachineRendererScript.StockArt.STOCK
	for item: Dictionary in prints:
		if item.has("product"):
			var path := str(packaging.variants.get(packaging.variant_key(item), ""))
			if not path.is_empty() and not paths.has(path):
				paths.append(path)
		else:
			for path in BackgroundRendererScript.plate_paths(str(item.get("type_id", "")), BackgroundRendererScript.Edition.of(item)):
				if not paths.has(path):
					paths.append(path)
	return paths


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
	# Measure the pulse on the same clock as queue Heat. A room refresh can
	# rebase the canvas clock between a milestone and its first rendered frame.
	if at_cabinet and _queue_heat_pulse_left > 0.0:
		_queue_heat_pulse_left = maxf(0.0, _queue_heat_pulse_left - delta)
		queue_changed = _queue_heat_pulse_left == 0.0
	var crossed_window := run.game_clock_minutes >= int(machine.get("next_restock_absolute_minute", 2147483647))
	if crossed_window:
		changed = _advance_restock_schedule(run, environment, machine) or changed
	# Room preparation can commit the same window before the cabinet ticks.
	# Announce the committed load once, whichever path stocked the shelves.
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
	# Stock is committed at the window. A waiting buyer sees it seated before Vince takes his turn.
	if at_cabinet and machine.has("restock_started_msec"):
		var elapsed := now_msec - int(machine.restock_started_msec)
		if elapsed >= 0 and elapsed < MachineRendererScript.HATCH_MSEC + machine.restock_slots.size() * MachineRendererScript.LOAD_TICKET_MSEC:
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
	var tray := _dictionary_array(machine.get("tray_stack", []))
	for index in range(tray.size()):
		var ticket: Dictionary = tray[index]
		if _ticket_is_unscratched(ticket):
			return {
				"source": "tray_stack",
				"index": index,
				"ticket_id": str(ticket.get("id", "")),
				"ticket_name": str(ticket.get("display_name", "Scratch Ticket")),
			}
	var queue := _dictionary_array(machine.get("pending_queue", []))
	for index in range(queue.size()):
		var ticket: Dictionary = queue[index]
		if _ticket_is_unscratched(ticket):
			return {
				"source": "pending_queue",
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
	if source == "tray_stack":
		var tray := _dictionary_array(machine.get("tray_stack", []))
		var tray_index := int(eligible.get("index", -1))
		if tray_index < 0 or tray_index >= tray.size() or not _ticket_is_unscratched(tray[tray_index] as Dictionary):
			return {}
		var consumed_tray_ticket: Dictionary = tray[tray_index]
		tray.remove_at(tray_index)
		machine["tray_stack"] = tray
		return consumed_tray_ticket
	if source == "pending_queue":
		var queue := _dictionary_array(machine.get("pending_queue", []))
		var index := int(eligible.get("index", -1))
		if index < 0 or index >= queue.size() or not _ticket_is_unscratched(queue[index] as Dictionary):
			return {}
		var consumed: Dictionary = queue[index]
		queue.remove_at(index)
		machine["pending_queue"] = queue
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


func _ticket_play_label(type_id: String, _mechanic: Dictionary) -> String:
	match RegionModelScript.Series.layout(type_id):
		"two_fer": return "Match any two symbols."
		"lucky_7s": return "Match a winning number; every 7 has power."
		"tic_tac_gold": return "Complete win lines and check the bonus."
		"crossword_corner": return "Reveal 18 letters and complete at least three words."
		"bonus_bingo": return "Call 24 numbers and complete lines or a blackout."
		"high_roller_holdem": return "Beat the dealer with the better five-card hand."
		"golden_vault": return "Match ladder rungs, multiply, and open the vault."
	return "Scratch every printed result area."


func _machine_state_for_pointer(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var value: Variant = states.get(get_id(), {})
	if typeof(value) == TYPE_DICTIONARY and not (value as Dictionary).is_empty():
		return value as Dictionary
	return _ensure_machine_state(run_state, environment, true)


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
					return "Matched two %s symbols." % str(symbol_value).capitalize()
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
			return "Dealer's %s beat your %s." % [str(result.get("dealer_rank", "hand")).capitalize(), str(result.get("your_rank", "hand")).capitalize()]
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


func _visible_pending_payout(machine: Dictionary) -> int:
	var total := _pending_payout(machine)
	var active: Dictionary = machine.get("active_ticket", {}) if typeof(machine.get("active_ticket", {})) == TYPE_DICTIONARY else {}
	if bool(active.get("result_ready", false)) and not bool(active.get("settled", false)):
		total += maxi(0, int(active.get("payout", 0)))
	return total


func _ticket_complete(ticket: Dictionary) -> bool:
	return MaskScript.ticket_complete(ticket)


func _ticket_scratch_rect(_ticket: Dictionary) -> Rect2:
	var size_id := str(_ticket.get("size_id", "medium_square"))
	return _ticket_art_frame(_ticket, _ticket_rect_for_size(size_id, false))


func _ticket_art_frame(ticket: Dictionary, ticket_rect: Rect2) -> Rect2:
	return RegionModelScript.art_frame(ticket_rect, RegionModelScript.art_size(str(ticket.get("type_id", ""))))


func _ticket_rect_for_size(size_id: String, _compact: bool = false) -> Rect2:
	var size := Vector2(354, 356)
	match size_id:
		"small_rectangle": size = Vector2(500, 224)
		"medium_square": size = Vector2(354, 356)
		"large_rectangle": size = Vector2(548, 356)
		"tall": size = Vector2(292, 366)
	# Match the original print envelope without distorting the individual artwork.
	size.x = minf(size.x,472.0)
	return Rect2((SURFACE_DESIGN_SIZE-size)*0.5,size)


func _size_orientation(size_id: String) -> String:
	match size_id:
		"small_rectangle": return "wide_short"
		"medium_square": return "balanced"
		"large_rectangle": return "wide_tall"
		"tall": return "narrow_tall"
	return "balanced"


func _configure_active_ticket_layout(ticket: Dictionary, compact: bool) -> void:
	var size_id := str(ticket.get("size_id", "medium_square")) if not ticket.is_empty() else "medium_square"
	active_ticket_rect = _ticket_rect_for_size(size_id, compact)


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
	var machine := _ensure_machine_state(run_state, environment, false)
	# Paid tickets stay in their tray or play area. An earlier surface's lift
	# receipt must stay settled even when the new clock eventually catches up.
	return {"scratch_settled_dispense_id": str(machine.get("last_dispense_id", "")),
		"scratch_settled_restock": int(machine.get("restock_cursor_absolute_minute", -1))}


func _dispense_time_msec(run: RunState, ui: Dictionary) -> int:
	if ui.has("surface_presentation_time_msec"):
		return maxi(1, int(ui.surface_presentation_time_msec))
	return GameModule.deterministic_time_msec(run, ui)


func _scratch_dispense_can_animate(machine: Dictionary, ui_state: Dictionary) -> bool:
	var receipt := str(machine.get("last_dispense_id", ""))
	if receipt.is_empty() or receipt == str(ui_state.get("scratch_settled_dispense_id", "")):
		return false
	var tray_value: Variant = machine.get("tray_stack", [])
	if (typeof(tray_value) != TYPE_ARRAY or (tray_value as Array).is_empty()) and not machine.get("sealed_dispense", false):
		return false
	var started_msec := int(machine.get("dispense_started_msec", 0))
	var now_msec := int(ui_state.get("surface_presentation_time_msec", ui_state.get("surface_time_msec", started_msec)))
	# Retain the existing Pull Tabs cold-clock fallback for callers without a
	# restored surface snapshot. An old lift cannot keep paid tickets trapped.
	return started_msec > 0 and now_msec >= started_msec


func _scratch_animation_channels(machine: Dictionary, reduce_motion: bool, ui_state: Dictionary = {}) -> Array:
	var dispense_events := _scratch_dispense_event_array(machine.get("last_dispense_events", []), int(machine.get("last_dispense_slot", -1)))
	return [
		GameModule.surface_animation_channel(DISPENSE_CHANNEL, str(machine.get("last_dispense_id", "")), _scratch_dispense_duration_msec(dispense_events), int(machine.get("dispense_started_msec", 0)), {"active": _scratch_dispense_can_animate(machine, ui_state), "clock_source": "presentation", "metadata": {"event_count": dispense_events.size(), "ticket_id": str(machine.get("last_ticket_id", "")), "slot": int(machine.get("last_dispense_slot", 0))}}),
		GameModule.surface_animation_channel(FILE_CHANNEL, str(machine.get("last_file_id", "")), FILE_DURATION_MSEC, int(machine.get("file_started_msec", 0)), {"metadata": {"pile": str(machine.get("last_settled_pile", ""))}}),
		GameModule.surface_animation_channel(SWEEP_CHANNEL, str(machine.get("last_sweep_id", "")), 0 if reduce_motion else SWEEP_DURATION_MSEC, int(machine.get("sweep_started_msec", 0)), {"metadata": {"region": str(machine.get("last_sweep_section", ""))}}),
	]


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
	# The moving paper needs only its public print identity. Keep the fixed prize,
	# mechanic result, and item hints out of the presentation/audio event stream.
	var art := {"id":str(ticket.get("id", "")), "display_name":str(ticket.get("display_name", "Ticket"))}
	for field in ["type_id", "product", "series", "edition", "size_id", "foil"]:
		if ticket.has(field): art[field] = ticket[field]
	art["face"] = _copy_dict(ticket.get("face", {}))
	return art


func _scratch_dispense_duration_msec(events: Array) -> int:
	if events.is_empty():
		return DISPENSE_DURATION_MSEC
	var duration := DISPENSE_DURATION_MSEC
	for event_value in events:
		if typeof(event_value) == TYPE_DICTIONARY:
			duration = maxi(duration, int((event_value as Dictionary).get("start_msec", 0)) + DISPENSE_DURATION_MSEC)
	return duration


func _crumbs_for_segment(from: Vector2, to: Vector2, erased_samples: int) -> Array:
	var result: Array = []
	var count := mini(8, maxi(2, erased_samples / 3))
	for index in range(count):
		var t := float(index + 1) / float(count + 1)
		var point := from.lerp(to, t)
		result.append({"x": point.x + float((index % 3) - 1) * 4.0, "y": point.y + float((index % 2) * 2 - 1) * 5.0, "r": 1.5 + float(index % 2)})
	return result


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
