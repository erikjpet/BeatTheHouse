extends GameSurfaceCanvas

const Stock := preload("res://scripts/core/sal_ticket_stock.gd")
const Cabinet := preload("res://scripts/games/scratch_ticket_machine_renderer.gd")
var desk
var tickets_in_tray := []
var displayed_ids := {}
var dispense_channel := {}
var events := []
var receipt := ""


func open_counter(owner_desk) -> void:
	desk = owner_desk
	set_game_module(desk.host._game_module_for_id("scratch_tickets"))
	if not surface_action.is_connected(_operate): surface_action.connect(_operate)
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
	var available := service.sal_print_offers(Stock.MACHINE)
	var rows := []
	displayed_ids.clear()
	for index in 7: rows.append({"empty_bay": true})
	for offer in available:
		var definition := Stock.Paper.Series.definition(offer.type_id)
		rows[offer.slot] = {"type_id": offer.type_id, "display_name": offer.display_name, "edition": offer.edition,
			"remaining": 1, "price": offer.gold, "gold_price": true, "palette": definition.face.palette}
		displayed_ids[int(offer.slot)] = offer.id
	var channels := [] if dispense_channel.is_empty() else [dispense_channel]
	var reduced: bool = desk.host._reduce_motion_enabled()
	var gold := int(service.presentation_snapshot().gold_balance)
	render_game_snapshot({"game_id":"scratch_tickets", "surface_renderer":"scratch_tickets", "inventory_mat":false,
		"room_focus_size":Cabinet.DESIGN, "surface_renderer_opaque":true, "surface_controls_native":true,
		"surface_back_rect":Cabinet.LEAVE_BUTTON, "reduce_motion":reduced, "scratch_reduce_motion":reduced,
		"sal_gold":gold, "sal_receipt":receipt, "scratch_stock":rows, "scratch_stock_available":available.size(),
		"scratch_collection_status":"DAILY STOCK", "scratch_tray_count":tickets_in_tray.size(), "scratch_tray_stack":tickets_in_tray,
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
	var controls := hit_regions.filter(func(hit): return hit.action in ["scratch_buy", "scratch_collect_tray", "surface_back"])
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
	if action == "scratch_collect_tray":
		if not desk.host._reduce_motion_enabled() and surface_animation_active(Cabinet.DISPENSE_CHANNEL): return
		tickets_in_tray.clear()
		receipt = "Filed in your home ticket box."
		refresh_stock()
		return
	if action != "scratch_buy" or not displayed_ids.has(index) or surface_animation_active(Cabinet.DISPENSE_CHANNEL): return
	var id: String = displayed_ids[index]
	var service: MetaCollectionService = desk.host.meta_collection_service
	var result := service.take_sal_print(Stock.MACHINE, id)
	if result.ok:
		var ticket: Dictionary = service.ticket_shelf().copies[id]
		tickets_in_tray.append(ticket)
		events = surface_game_module._scratch_dispense_events_for_tickets([ticket], index)
		if not desk.host._reduce_motion_enabled():
			dispense_channel = GameModule.surface_animation_channel(Cabinet.DISPENSE_CHANNEL, id, Cabinet.DISPENSE_DURATION_MSEC,
				surface_presentation_time_msec(), {"clock_source":"presentation"})
		receipt = "Ticket filed at home. Collect from the tray."
	else:
		receipt = result.message
	refresh_stock()
	desk.host._refresh()
