extends GameSurfaceCanvas

const Stock := preload("res://scripts/core/tickets/sal_ticket_stock.gd")
const Cabinet := preload("res://scripts/games/scratch_tickets/scratch_ticket_machine_renderer.gd")
var desk
var tickets_in_tray := []
var displayed_ids := {}
var dispense_channel := {}
var events := []
var shown_window := -1
var loader_start := -1
var claims := {}
var receipt := ""


func open_counter(owner_desk) -> void:
	desk = owner_desk
	set_game_module(desk.host._game_module_for_id("scratch_tickets"))
	if not surface_action.is_connected(_operate): surface_action.connect(_operate)
	shown_window = -1
	loader_start = -1
	refresh_stock()
	desk.host.environment_canvas.focused_game_object = Stock.MACHINE
	desk.table_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show()
	grab_focus()


func close_counter() -> void:
	hide()
	desk.host.environment_canvas.focused_game_object = ""
	desk.table_view.mouse_filter = Control.MOUSE_FILTER_STOP
	clear_runtime_state()
	tickets_in_tray.clear()
	dispense_channel.clear()
	events.clear()
	receipt = ""
	desk.host._apply_focus_layout()


func refresh_stock() -> void:
	var service: MetaCollectionService = desk.host.meta_collection_service
	var machine := service.sal_machine_state()
	var rows: Array = machine.get("stock", []).duplicate(true)
	var window := int(machine.get("window", -1))
	var loaded: Array = machine.get("loaded", [])
	if window != shown_window:
		loader_start = surface_simulation_time_msec() if shown_window >= 0 and not loaded.is_empty() else -1
		receipt = ""
	shown_window = window
	displayed_ids.clear()
	var available := 0
	for i in rows.size():
		var row: Dictionary = rows[i]
		var offer := Stock.machine_offer(service.ticket_shelf(), row, i)
		row.price = offer.gold
		row.gold_price = true
		row.recent_delivery = i in loaded
		if row.remaining > 0: displayed_ids[i] = offer.id
		available += int(row.remaining)
	claims = Stock.Paper.gold_claims(service.ticket_shelf())
	var prize := 0
	for amount: int in claims.values(): prize += amount
	var channels := [] if dispense_channel.is_empty() else [dispense_channel]
	var reduced: bool = desk.host._reduce_motion_enabled()
	var gold := int(service.presentation_snapshot().gold_balance)
	render_game_snapshot({"game_id":"scratch_tickets", "surface_renderer":"scratch_tickets", "inventory_mat":false,
		"room_focus_size":Cabinet.DESIGN, "surface_renderer_opaque":true, "surface_controls_native":true,
		"surface_back_rect":Cabinet.LEAVE_BUTTON, "reduce_motion":reduced, "scratch_reduce_motion":reduced,
		"sal_gold":gold, "cabinet_cashout":prize, "restock_started_msec":loader_start, "restock_slots":loaded,
		"restock_result":"No stock delivered.", "surface_animates_idle":true, "sal_receipt":receipt, "scratch_stock":rows, "scratch_stock_available":available,
		"scratch_collection_status":"HOME STOCK", "scratch_tray_count":tickets_in_tray.size(), "scratch_tray_stack":tickets_in_tray,
		"scratch_dispense_events":events, "surface_animation_channels":channels,
		"surface_audio":GameModule.surface_audio_spec({"profile_id":"scratch_ticket_machine","action_cues":{"scratch_buy":"ticket_dispenser","scratch_collect_tray":"ticket_navigation"}})})


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton):
		super._gui_input(event)
		return
	if not event.is_pressed() or event.is_echo(): return
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		close_counter()
		return
	var controls := hit_regions.filter(func(hit): return hit.action in ["scratch_buy", "scratch_collect_tray", "cash_in_tickets", "surface_back"])
	if controls.is_empty(): return
	var current := controls.find_custom(func(hit): return hit.action == hovered_surface_action and int(hit.index) == hovered_surface_index)
	if event.is_action_pressed("ui_accept"):
		var hit: Dictionary = controls[maxi(0, current)]
		accept_event()
		surface_action.emit(hit.action, int(hit.index), false)
		return
	var forward := event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next")
	var backward := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_focus_prev")
	if forward or backward:
		var next: Dictionary = controls[posmod(current + (1 if forward else -1), controls.size())]
		hovered_surface_action = next.action
		hovered_surface_index = int(next.index)
		accept_event()
		queue_redraw()


func _operate(action: String, index: int, _confirm: bool) -> void:
	if not visible or desk.location() != "Sealed stock": return
	if action == "surface_back":
		close_counter()
		return
	if action == "cash_in_tickets":
		var result: Dictionary = desk.host.meta_collection_service.redeem_ticket_gold(claims)
		receipt = result.message
		refresh_stock()
		desk.host._refresh()
		return
	if action == "scratch_collect_tray":
		if not desk.host._reduce_motion_enabled() and surface_animation_active(Cabinet.DISPENSE_CHANNEL): return
		tickets_in_tray.clear()
		receipt = "Collected. Check your ticket box or Bag Shelf."
		refresh_stock()
		return
	if action != "scratch_buy" or not displayed_ids.has(index) or surface_animation_active(Cabinet.DISPENSE_CHANNEL): return
	var id: String = displayed_ids[index]
	var service: MetaCollectionService = desk.host.meta_collection_service
	var result := service.take_sal_print(Stock.MACHINE, id)
	if result.ok:
		var ticket: Dictionary = result.item.duplicate(false)
		ticket.id = id
		tickets_in_tray.append(ticket)
		events = surface_game_module._scratch_dispense_events_for_tickets([ticket], index)
		if not desk.host._reduce_motion_enabled():
			dispense_channel = GameModule.surface_animation_channel(Cabinet.DISPENSE_CHANNEL, id, Cabinet.DISPENSE_DURATION_MSEC,
				surface_presentation_time_msec(), {"clock_source":"presentation"})
		receipt = result.message
	else:
		receipt = result.message
	refresh_stock()
	desk.host._refresh()
