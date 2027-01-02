extends Window

const Sweep := preload("res://scripts/ui/tickets/scratch_mat_sweep.gd")
const Trim := preload("res://scripts/games/salon_trim.gd")
const MasterBinder := preload("res://scripts/ui/tickets/scratch_master_binder.gd")
const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const WRAPPER_ORDER := {"booster":0,"bundle":1,"pack":2}
const MatStyle := preload("res://scripts/ui/tickets/scratch_mat_style.gd")
const Art := preload("res://scripts/ui/ui_art.gd")

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
var host
var materials := preload("res://scripts/ui/tickets/scratch_mat_opening_mix.gd").new()
var game: GameModule
var playfield := TextureRect.new()
var travel := preload("res://scripts/ui/tickets/scratch_mat_motion.gd").new()
var inspection := Control.new()
var lift: Tween
var slip_fade: Tween
var surface := GameSurfaceCanvas.new()
var hand := preload("res://scripts/ui/tickets/scratch_ticket_hand.gd").new()
var hand_scroll := ScrollContainer.new()
var seal: Control
var opening_scroll := ScrollContainer.new()
var opening: Control
var pending_print_discoveries := {}
var pack_followups: Array[String] = []
var scratch_pull := Button.new()
var tab_orders := MenuButton.new()
var show_hand := Button.new()
var browsing_hand := true
var filing: Tween
var sweep: Sweep
var spray: Array = []
var selected_copy := ""
var filed := Label.new()
var status := Label.new()
var mat := {}
var ui := {}
var ids: Array[String] = []
var wrappers := {}
var selected_wrapper := ""
var wrapper_generation := 0
var auto_scratch := Button.new()
var auto_queue: Array[String] = []
var auto_index := 0
var stopping := false
var primary_button := Button.new()
var next_button := Button.new()
var opening_speed := Button.new()
var resolver := CollectionItemResolver.new()
var waiting_for_tray := false
var home := false
var home_copy := ""

var cash := Button.new()
var heading := Label.new()
var picker := HBoxContainer.new()
var footer := HBoxContainer.new()
var put_away := Button.new()
var return_to_storage := Button.new()
var add_to_binder := Button.new()
var discard_changes := ConfirmationDialog.new()
var primary_action := ""
var last_hint := ""


# Both ticket mats use this counter. Load its configured texture with
# the mat script during delivery or while browsing the shelf.
static func _static_init() -> void:
	var _counter := Wrapper.ItemArt.STOCK.counter


func install(app) -> void:
	host = app
	visible = false
	borderless = true
	transient = true
	exclusive = true
	unresizable = true
	title = "Scratch mat"
	app.add_child(self)
	add_child(materials)
	focus_exited.connect(materials.silence)
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := VisualStyle.pixel_box(VisualStyle.DARK_2,VisualStyle.AMBER,1)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: frame.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	picker.add_theme_constant_override("separation",10)
	body.add_child(picker)
	var emblem := TextureRect.new()
	emblem.texture = Art.icon("wallet")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size.x = 32
	picker.add_child(emblem)
	heading.text = title
	heading.add_theme_color_override("font_color",VisualStyle.color("yellow"))
	heading.add_theme_font_size_override("font_size",VisualStyle.TYPE_TITLE)
	picker.add_child(heading)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	filed.add_theme_color_override("font_color",VisualStyle.SOFT)
	picker.add_child(filed)
	MatStyle.button(tab_orders)
	tab_orders.text = "Pull tabs"
	tab_orders.hide()
	tab_orders.get_popup().index_pressed.connect(_open_tab_order)
	picker.add_child(tab_orders)
	MatStyle.button(scratch_pull)
	scratch_pull.text = "Scratch ticket"
	scratch_pull.hide()
	scratch_pull.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	scratch_pull.pressed.connect(func(): _choose_reward(opening.current_ticket()))
	picker.add_child(scratch_pull)
	MatStyle.button(show_hand)
	show_hand.text = "Show hand"
	show_hand.pressed.connect(_return_to_hand)
	picker.add_child(show_hand)
	MatStyle.button(return_to_storage)
	return_to_storage.pressed.connect(_store_copy)
	return_to_storage.hide()
	picker.add_child(return_to_storage)
	MatStyle.button(put_away)
	Art.apply_control_icon(put_away,"close","Put away scratch mat",20,true)
	put_away.custom_minimum_size.x = VisualStyle.TOUCH_TARGET
	put_away.pressed.connect(_put_away)
	picker.add_child(put_away)
	picker.custom_minimum_size.y = maxf(show_hand.get_combined_minimum_size().y,put_away.get_combined_minimum_size().y)
	playfield.texture = Wrapper.ItemArt.STOCK.counter
	playfield.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	playfield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	playfield.clip_contents = true
	playfield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(playfield)
	travel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: Control in [travel,inspection,hand_scroll]:
		playfield.add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for layer: Control in [surface,opening_scroll]:
		inspection.add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	playfield.add_child(hand.plate)
	hand_scroll.offset_bottom = -hand.DETAIL_HEIGHT
	hand_scroll.add_child(hand)
	hand_scroll.get_v_scroll_bar().value_changed.connect(func(_value): hand.queue_redraw())
	hand.chosen.connect(_select)
	hand.showcase_changed.connect(_update_binder_action)
	hand.pack_gripped.connect(_grip_hand_pack)
	hand.quote_for_item = _hand_value
	opening_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opening_scroll.follow_focus = true
	opening_scroll.hide()
	surface.surface_action.connect(_action)
	surface.surface_pointer_action.connect(_pointer)
	footer.add_theme_constant_override("separation",10)
	body.add_child(footer)
	var status_scroll := ScrollContainer.new()
	status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	status_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(status_scroll)
	status_scroll.add_child(status)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",VisualStyle.TYPE_BODY_LARGE)
	status.add_theme_color_override("font_color",VisualStyle.SOFT)
	MatStyle.button(add_to_binder)
	add_to_binder.text = "Add to master binder"
	add_to_binder.hide()
	add_to_binder.pressed.connect(_request_binder_slot)
	footer.add_child(add_to_binder)
	MatStyle.button(cash)
	MatStyle.tint(cash,Trim.GOLD,true)
	cash.custom_minimum_size.x = 136
	cash.text = "Cash out"
	cash.pressed.connect(func(): _action("cash_in_tickets",0,false))
	footer.add_child(cash)
	MatStyle.button(primary_button,true)
	MatStyle.tint(primary_button,Trim.MINT,false)
	primary_button.pressed.connect(_primary_pressed)
	footer.add_child(primary_button)
	MatStyle.button(opening_speed)
	opening_speed.text = "2×"
	opening_speed.accessibility_name = "Double opening speed"
	opening_speed.tooltip_text = "Toggle double opening speed"
	opening_speed.toggle_mode = true
	opening_speed.hide()
	footer.add_child(opening_speed)
	MatStyle.button(next_button,true)
	next_button.text = "Next"
	next_button.hide()
	next_button.pressed.connect(_advance_opening)
	footer.add_child(next_button)
	# Keep Stop at the right edge, including during the win pause.
	MatStyle.button(auto_scratch)
	MatStyle.tint(auto_scratch,Trim.MINT,false)
	auto_scratch.custom_minimum_size.x = 196
	auto_scratch.hide()
	auto_scratch.pressed.connect(_toggle_auto_scratch)
	footer.add_child(auto_scratch)
	for action: Button in [cash,primary_button,opening_speed,next_button,auto_scratch]:
		footer.custom_minimum_size.y = maxf(footer.custom_minimum_size.y,action.get_combined_minimum_size().y)
	discard_changes.title = "Put away without saving?"
	discard_changes.dialog_text = "Your last scratch could not be saved. Keep the mat open to retry, or discard the unsaved changes."
	discard_changes.ok_button_text = "Discard changes"
	discard_changes.cancel_button_text = "Keep scratching"
	discard_changes.confirmed.connect(func():
		home_copy = ""
		hide())
	add_child(discard_changes)
	close_requested.connect(_put_away)
	window_input.connect(_window_input)
	app.get_viewport().size_changed.connect(_resize_if_open)
	visibility_changed.connect(_visibility)


func _grip_hand_pack(index: int, pointer: int, window_point: Vector2, uv: Vector2) -> void:
	if not browsing_hand or filing: return
	_select(index)
	if not _seal_visible() or not seal.tear: return
	seal.grip_from_display(pointer,window_point,uv)


func _window_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _seal_visible() and seal.has_focus(): return  # The focused seal handles this input.
		set_input_as_handled()
		if not auto_queue.is_empty(): _toggle_auto_scratch()
		elif _seal_visible(): _return_to_hand()
		elif opening_scroll.visible and opening.review>=0: opening.close_review()
		elif opening_scroll.visible and not opening.complete: opening.finish()
		elif browsing_hand: _put_away()
		else: _return_to_hand()


func _resize_if_open() -> void:
	if visible: _fit_window()


func _fit_window() -> void:
	var extent: Vector2 = host.get_viewport_rect().size * 0.96
	filed.visible = browsing_hand and extent.x >= 530
	size = Vector2i(extent)
	move_to_center()


func _primary_pressed() -> void:
	if not auto_queue.is_empty(): return
	if sweep and filing:
		filing.custom_step(sweep.duration()+0.1)
		return
	if _seal_visible() or opening_scroll.visible: return
	if filing and primary_action == "finish_scratch":
		_finish_filing(status.text)
		return
	if primary_action == "open_scratch_wrapper":
		_open_wrapper(wrapper_generation)
	elif not primary_action.is_empty():
		_action(primary_action,0,false)


func _advance_opening() -> void:
	if filing or not next_button.visible: return
	if _seal_visible():
		seal.advance_opening()
	elif opening_scroll.visible:
		if opening.review >= 0:
			opening.close_review()
		elif not opening.complete:
			opening.next_pull(true)
		else:
			var next := _next_revealed_wrapper()
			if next.is_empty(): _return_to_hand()
			else: _choose_reward(next)
	elif browsing_hand:
		_select(hand.items.find_custom(func(item): return wrappers.has(item.id)))
	elif wrappers.has(selected_wrapper):
		_open_wrapper(wrapper_generation)
	else:
		_return_to_hand()


func _next_revealed_wrapper() -> String:
	for tile in opening.rewards:
		var key := str(tile.print_data.key)
		if wrappers.has(key): return key
	return ""


func _set_next_step(description: String) -> void:
	next_button.visible = not description.is_empty()
	next_button.tooltip_text = description
	next_button.accessibility_description = description
	opening_speed.visible = next_button.visible


func _list_tab_orders() -> void:
	var orders := tab_orders.get_popup()
	orders.clear()
	if home or host.run_state.is_tutorial_run(): return
	var local := RunState.portable_ticket_origin_key(host.run_state.current_environment)
	var piles: Dictionary = host.run_state.portable_ticket_piles.get("pull_tabs", {})
	for key in piles:
		if host.current_screen == host.SCREEN_GAME and (host.current_game == null or host.current_game.get_id() != "pull_tabs" or key != local):
			continue
		var pile: Dictionary = piles[key]
		var count := int(pile.get("ticket_stack", []).size())
		if count == 0: continue
		orders.add_item("%s  ·  %d" % [pile.origin_name, count])
		orders.set_item_metadata(orders.item_count - 1, key)


func _open_tab_order(index: int) -> void:
	var origin := str(tab_orders.get_popup().get_item_metadata(index))
	_put_away()
	host.ticket_desk.call_deferred("open_pull_tabs", origin)


func open_mat() -> void:
	_clear_auto_scratch()
	pack_followups.clear()
	_reset_lift()
	travel.clear()
	_stop_filing()
	var run: RunState = host.run_state
	if run == null or run.is_terminal(): return
	_clear_opening()
	home = host.meta_session_active
	materials.use_mat(run,home)
	home_copy = ""
	selected_wrapper = ""
	if host.current_game!=null and host.current_game.get_id()=="scratch_tickets" and host.current_screen==host.SCREEN_GAME:
		var machine: Dictionary = run.current_environment.get("game_states",{}).get("scratch_tickets",{})
		if host._crt_practice_active():
			# Leaving a practice cabinet ends its session. Keep the same run
			# behind the mat and use the cabinet's normal pickup for a ready tray.
			if not machine.get("tray_stack",[]).is_empty():
				if float(machine.get("checkout_seconds",0.0)) > 0.001:
					host._show_message("Let the lift finish, then open the scratch mat.")
					return
				host._on_game_surface_action("scratch_collect_tray",0)
		else:
			if not machine.get("tray_stack",[]).is_empty(): machine["deliver_to_wallet"] = true
			host.back_to_environment()
			if host.current_screen==host.SCREEN_GAME: return
	host.close_run_inventory()
	if host.meta_session_active:
		host._ensure_full_content_library_loaded()
	game = host._game_module_for_id("scratch_tickets") if home else host.room_runtime.ticket_counter()
	if game == null: return
	mat = {"id":"player_ticket_wallet","display_name":"Ticket wallet","inventory_mat":true,"game_states":{}}
	ui = {"reduce_motion":host.user_settings.reduce_motion, "scratch_single_focus":true}
	surface.set_game_module(game)
	status.text = ""
	if home:
		run.portable_ticket_piles.get("scratch_tickets",{}).erase(RunState.portable_ticket_origin_key(mat))
	else:
		var local: Dictionary=game.call("_ensure_machine_state",run,mat,true)
		var filed := {}
		for receipt: Dictionary in local.winner_pile: filed[Trade.copy_key(run,receipt)] = true
		var owned := Trade.wallet_tickets(run)
		for id in owned:
			var receipt: Dictionary = owned[id]
			if not filed.has(id) and receipt.get("settled",false) and not receipt.get("paid",false) and int(receipt.get("payout",0))>0:
				local.winner_pile.append(Trade.take(run,id))
		game.call("_write_machine_state",mat,local,run,false)
	_list_tab_orders()
	waiting_for_tray = not home and _pending_delivery(run)
	browsing_hand = true
	selected_copy = ""
	_list()
	_render()
	_fit_window()
	popup_centered(size)
	hand.grab_focus()
	hand.fan_out(host.user_settings.reduce_motion)


func resume_after_binder(id: String, message: String) -> void:
	var previous := hand.items.find_custom(func(item): return item.id == id)
	open_mat()
	if not visible: return
	status.text = message
	if previous >= 0 and not hand.items.is_empty():
		hand._focus_item(mini(previous,hand.items.size()-1),true)
		hand._reveal_highlight.call_deferred()


func _process(_delta: float) -> void:
	if not visible: return
	if not spray.is_empty():
		if Time.get_ticks_msec()-int(spray.back().born) >= ScratchTicketFoilRenderer.FLAKE_MSEC:
			spray.clear()
		surface.queue_redraw()
	if not waiting_for_tray: return
	if _pending_delivery(host.run_state): return
	waiting_for_tray = false
	_list()
	_render()


func _return_to_hand() -> void:
	if _save("Scratch progress saved."):
		_browse("")


func _browse(message: String) -> void:
	_clear_auto_scratch()
	materials.silence()
	for id: String in pack_followups:
		_announce_pull(id)
	pack_followups.clear()
	var origins := _placements()
	var landing: bool = filing != null and not host.user_settings.reduce_motion
	_reset_lift()
	_stop_filing()
	_clear_opening()
	browsing_hand = true
	home_copy = ""
	selected_wrapper = ""
	wrapper_generation += 1
	surface.stop_surface_audio()
	if not landing: surface.clear_runtime_state()
	for key in ["scratch_drag_active","scratch_last_pointer","scratch_drag_origin","scratch_drag_moved","scratch_trash_armed","scratch_discard_drag_progress","scratch_discard_unfinished","scratch_crumbs"]:
		ui.erase(key)
	_list()
	status.text = message
	_render()
	hand.grab_focus()
	travel.retreat(origins,hand.items.map(func(row): return row.id),host.user_settings.reduce_motion)
	hand.fan_out(host.user_settings.reduce_motion,origins)
	if landing:
		surface.show()
		_fade_inspection(travel.TRAVEL)


func _pending_delivery(run: RunState) -> bool:
	if run.current_environment.get("game_states",{}).get("scratch_tickets",{}).get("deliver_to_wallet",false): return true
	for node: Dictionary in run.world_map.get("nodes",[]):
		var stored: Dictionary = node.get("environment",{})
		if stored.get("id","")==run.current_environment.get("id",""): continue
		if stored.get("game_states",{}).get("scratch_tickets",{}).get("deliver_to_wallet",false): return true
	return false


func _active_id() -> String:
	var state: Dictionary = game.call("_ensure_machine_state",host.run_state,mat,false)
	var active: Dictionary = state.get("active_ticket",{})
	return "" if active.is_empty() else Trade.copy_key(host.run_state,active)


func _purchase_order(ticket: Dictionary, index: int) -> Vector3i:
	if ticket.has("purchase_order"): return Vector3i(1,int(ticket.purchase_order),index)
	# Older machines encoded the sale number just before the random suffix.
	# Legacy copies come first, with hand order breaking ties across machines.
	var parts := str(ticket.get("id","")).split(":")
	var sale := int(parts[-2]) if parts.size() >= 4 and parts[-2].is_valid_int() else 0
	return Vector3i(0,sale,index)


func _seal_visible() -> bool:
	return seal != null and seal.visible


func _install_opening() -> void:
	seal = host.script_loader.consume_run_ui_script_prewarm_result(host.ticket_desk.SEAL_PATH).new()
	materials.bind_wrapper(seal)
	inspection.add_child(seal)
	inspection.move_child(seal, opening_scroll.get_index())
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.hide()
	seal.confirm_exposure = _break_seal
	seal.seal_broken.connect(_commit_opening)
	seal.instructions_changed.connect(func(): status.text = seal.instructions())
	seal.put_back.connect(_return_to_hand)
	focus_exited.connect(seal.release_grip)
	opening = host.script_loader.consume_run_ui_script_prewarm_result(host.ticket_desk.OPENING_PATH).new()
	opening.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opening.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opening_scroll.add_child(opening)
	opening.opened.connect(_opening_finished)
	opening.beat_changed.connect(_render_opening)
	opening.sound.connect(func(_cue: String, receipt: String): materials.pull_cue(opening,receipt))
	opening.selected.connect(_choose_reward)
	opening.pack_gripped.connect(_grip_reward_pack)
	opening_speed.toggled.connect(opening.set_double_speed)


func _list() -> void:
	var run: RunState = host.run_state
	var cards: Array[Dictionary] = []
	ids.clear()
	var held: Dictionary = host.meta_collection_service.ticket_shelf().copies if home else Trade.wallet_tickets(run)
	var in_tray := {}
	for pile: Dictionary in run.portable_ticket_piles.get("scratch_tickets",{}).values():
		for print_copy: Dictionary in pile.get("tray_stack",[]): in_tray[Trade.copy_key(run,print_copy)] = true
	var ordered_ids: Array = host.meta_collection_service.ticket_shelf().hand_tickets.keys() if home else held.keys()
	if home: ordered_ids = ordered_ids.filter(func(id): return held.has(id))
	var orders := {}
	for index in ordered_ids.size():
		var key: String = ordered_ids[index]
		orders[key] = _purchase_order(held[key],index)
	ordered_ids.sort_custom(func(a,b): return orders[a] < orders[b])
	for id: String in ordered_ids:
		if home:
			var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
			if not Cargo.Paper.available_for_home_hand(shelf,id): continue
		if in_tray.has(id) or held[id].get("settled",false) or held[id].get("paid",false): continue
		ids.append(id)
		var copy: Dictionary = held[id]
		var details := "%s #%03d · %s" % [Trade.Edition.of(copy),int(copy.get("serial",0)),"Foil" if copy.get("foil",false) else "Standard"]
		if copy.get("foil",false): details += " · 2× winning prizes"
		if copy.get("misprint",false): details += " · Double-struck"
		cards.append({"id":id,"label":Trade.label(copy),"name":copy.get("display_name","Ticket"),"collection":copy.get("collection","Roadside Lottery"),
			"attributes":details,"note":"$%d face · %s" % [int(copy.get("price",0)),Trade.condition(copy)],
			"type_id":copy.type_id,"edition":Trade.Edition.of(copy),"foil":copy.get("foil",false),"condition":Trade.condition(copy)})
	wrappers.clear()
	var service: MetaCollectionService = host.meta_collection_service
	if home:
		var shelf := service.ticket_shelf()
		for id: String in shelf.hand_wrappers:
			var bag := service.sealed_container(int(id))
			if not Cargo.Paper.PRODUCTS.has(bag.get("product","")): continue
			if not shelf.container_leases.has(id) and not shelf.container_packed.has(id): wrappers[id] = bag
	else:
		for id: String in run.narrative_flags.get(Cargo.CARGO,{}):
			var bag := Cargo.carried_wrapper(service,run,id)
			if Cargo.Paper.PRODUCTS.has(bag.get("product","")): wrappers[id] = bag
	var wrapper_ids := wrappers.keys()
	wrapper_ids.sort_custom(func(a,b):
		var left: Dictionary = wrappers[a]
		var right: Dictionary = wrappers[b]
		if left.product != right.product: return WRAPPER_ORDER[left.product] < WRAPPER_ORDER[right.product]
		var left_series := str(left.get("series",""))
		var right_series := str(right.get("series",""))
		return str(a).naturalnocasecmp_to(str(b)) < 0 if left_series == right_series else left_series < right_series)
	var ordered_wrappers := {}
	for id: String in wrapper_ids:
		ordered_wrappers[id] = wrappers[id]
		var bag: Dictionary = wrappers[id]
		var series: String = bag.get("series",Cargo.Paper.Series.LEGACY)
		var spec: Dictionary = Cargo.Paper.PRODUCTS[bag.product]
		var contents := Cargo.Paper.contents_label(bag)
		var broken := bag.get("seal_broken",false) as bool or (not home and Cargo.seal_broken(run,bag))
		if broken and not bag.get("seal_broken",false):
			bag = bag.duplicate()
			bag.seal_broken = true
			ordered_wrappers[id] = bag
		cards.append({"id":id,"label":Cargo.Paper.wrapper_name(bag),"name":spec.name,"collection":Cargo.Paper.Series.name_of(series),
			"attributes":"%s · %s" % [Trade.Edition.of(bag),Cargo.Paper.seal_condition(bag,broken)],"note":contents,"box":true,"product":bag.product,"series":series,
			"inner_pack":Wrapper.ItemArt.STOCK.is_inner_pack(bag),"edition":bag.get("edition","Original"),
			"guaranteed_foil":bag.get("guaranteed_foil",false)})
	wrappers = ordered_wrappers
	if opening == null and not wrappers.is_empty():
		_install_opening()
	hand.present(cards,selected_copy)


func select_copy(id: String, origins := {}) -> void:
	_select(hand.items.find_custom(func(item): return item.id == id),origins)


func _binder_copy_id() -> String:
	if not home or host.ticket_desk.location() != "Ticket Shelf" or filing or _seal_visible() or opening_scroll.visible: return ""
	if browsing_hand:
		var index := hand.focused_index
		if index < 0 or hand.items[index].get("box",false): return ""
		return str(hand.items[index].id)
	return home_copy if selected_wrapper.is_empty() and home_copy == selected_copy else ""


func _update_binder_action() -> void:
	var id := _binder_copy_id()
	var shelf: Dictionary = host.meta_collection_service.ticket_shelf() if not id.is_empty() else {}
	var copy: Dictionary = shelf.get("copies",{}).get(id,{})
	add_to_binder.visible = not copy.is_empty() and shelf.hand_tickets.has(id) and not Cargo.Paper.set_for_print(copy).is_empty()
	if not add_to_binder.visible: return
	var placed := str(shelf.binder_slots.get(Trade.variant_key(copy),""))
	add_to_binder.disabled = not placed.is_empty() and (not Cargo.Paper.marked(shelf.copies[placed]) or Cargo.Paper.marked(copy))
	add_to_binder.text = "Pocket filled" if add_to_binder.disabled else "Add to master binder"
	add_to_binder.tooltip_text = "This pocket already holds a matching copy." if add_to_binder.disabled else "File %s in its matching pocket." % Trade.label(copy)


func _request_binder_slot() -> void:
	var id := _binder_copy_id()
	if id.is_empty() or not _save("Scratch progress saved."): return
	_update_binder_action()
	if not add_to_binder.visible or add_to_binder.disabled: return
	var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
	var placed := str(shelf.binder_slots.get(Trade.variant_key(shelf.copies[id]),""))
	if placed.is_empty():
		_file_in_binder(id,"")
	else:
		MasterBinder.confirm_discard(self,shelf,placed,id,_file_in_binder.bind(id,placed))


func _file_in_binder(id: String, expected: String) -> void:
	if not visible or id != _binder_copy_id(): return
	var service: MetaCollectionService = host.meta_collection_service
	var shelf := service.ticket_shelf()
	var copy: Dictionary = shelf.copies.get(id,{})
	if copy.is_empty(): return
	var series := Cargo.Paper.set_for_print(copy)
	var edition := str(copy.get("edition","Original"))
	var foil := bool(copy.get("foil",false))
	var slot := Trade.variant_key(copy)
	var page := Cargo.Paper.page_key(series,edition,foil)
	var claimed: bool = shelf.claimed_pages.has(page)
	var message := service.change_binder_slot(series,edition,foil,copy.type_id,id,false,expected,true)
	shelf = service.ticket_shelf()
	if shelf.binder_slots.get(slot,"") != id or shelf.hand_tickets.has(id):
		status.text = message
		_update_binder_action()
		return
	home_copy = ""
	hide()
	host.ticket_desk.show_filed_hand_ticket(series,slot,id,message,page if not claimed and shelf.claimed_pages.has(page) else "")


func _store_copy() -> void:
	if not home or browsing_hand or opening_scroll.visible or filing or selected_copy.is_empty(): return
	if not _save("Scratch progress saved."): return
	var wrapper := not selected_wrapper.is_empty()
	if not host.meta_collection_service.set_home_hand(selected_copy,wrapper,false):
		status.text = "Could not put that copy away. Try again."
		return
	_browse("Returned to the storage shelf." if wrapper else "Returned to the ticket box.")
	host.ticket_desk.sync_entry()


func _hand_value(item: Dictionary) -> String:
	if home:
		if item.get("box", false): return ""
		var definition := Cargo.Paper.Series.definition(item.type_id)
		if definition.is_empty(): return ""
		var multiplier := Trade.Market.FOIL_PRIZE_MULTIPLIER if item.get("foil", false) else 1
		var top := 0
		for row: Dictionary in definition.prize_table:
			top = maxi(top, Cargo.Paper.gold_for_prize(int(row.payout) * multiplier))
		return "Up to %d gold · %.1f%% blank at neutral luck" % [top, Trade.Market.payout_stats(definition).blank_percent]
	var run: RunState = host.run_state
	if wrappers.has(item.id):
		if Cargo.seal_broken(run,wrappers[item.id]): return Cargo.Paper.seal_condition(wrappers[item.id],true)
		var sealed_value := Cargo.market_value(run,wrappers[item.id],resolver)
		return "Sealed market $%d" % sealed_value if sealed_value>0 else ""
	if item.get("condition","") != "Untouched": return ""
	var ticket: Dictionary = Trade.owned(run).get(item.id,{})
	var definition := Cargo.Paper.Series.definition(item.type_id)
	if ticket.is_empty() or definition.is_empty(): return ""
	var value := Trade.Market.current_print_price(run, ticket, definition)
	return "Market $%d" % value


func _focus_frame() -> Rect2:
	if not selected_wrapper.is_empty() and wrappers.has(selected_wrapper):
		var bag: Dictionary = wrappers[selected_wrapper]
		return Wrapper.frame_for(surface.size,Wrapper.ItemArt.Styles.resolve(bag.product,bag.get("series","")))
	var ticket: Dictionary = mat.get("game_states",{}).get("scratch_tickets",{}).get("active_ticket",{})
	if ticket.is_empty(): return Rect2()
	return Wrapper.board_rect(surface.size,game.call("_ticket_scratch_rect",ticket))


func _placements() -> Dictionary:
	var poses := travel.placements()
	if opening_scroll.visible:
		poses.merge(opening.placements(),true)
	elif browsing_hand:
		poses.merge(hand.placements(),true)
	elif not filing and not selected_copy.is_empty():
		var frame := _focus_frame()
		var index := hand.items.find_custom(func(item): return item.id == selected_copy)
		if frame.has_area() and index >= 0:
			poses[selected_copy] = {"item":hand.items[index],"pose":travel.print_pose(inspection.get_global_transform(),frame)}
	return poses


func _reset_lift() -> void:
	if lift: lift.kill()
	lift = null
	inspection.rotation = 0.0
	inspection.scale = Vector2.ONE
	inspection.position = Vector2.ZERO


func _lift_from(origins: Dictionary) -> void:
	travel.retreat(origins,[selected_copy],host.user_settings.reduce_motion)
	_reset_lift()
	var frame := _focus_frame()
	if host.user_settings.reduce_motion or not origins.has(selected_copy) or not frame.has_area(): return
	var pose: Transform2D = playfield.get_global_transform().affine_inverse()*origins[selected_copy].pose
	inspection.pivot_offset = frame.get_center()
	inspection.rotation = pose.get_rotation()
	inspection.scale = Vector2.ONE*(pose.get_scale().x/frame.size.x)
	inspection.position = pose.origin-frame.get_center()
	lift = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift.tween_property(inspection,"rotation",0.0,travel.TRAVEL)
	lift.tween_property(inspection,"scale",Vector2.ONE,travel.TRAVEL)
	lift.tween_property(inspection,"position",Vector2.ZERO,travel.TRAVEL)


func _select(index: int, origins := {}) -> void:
	if filing or index < 0 or index >= hand.items.size(): return
	if origins.is_empty(): origins = _placements()
	_restore_inspection()
	status.text = ""
	browsing_hand = false
	surface.set_game_module(game)
	selected_copy = str(hand.items[index].id)
	wrapper_generation += 1
	selected_wrapper = selected_copy if wrappers.has(selected_copy) else ""
	if not selected_wrapper.is_empty():
		_render()
		_lift_from(origins)
		prepare_wrapper(selected_wrapper)
		return
	home_copy = selected_copy if home else ""
	if home:
		var shelf: Dictionary = host.meta_collection_service.ticket_shelf()
		if not shelf.hand_tickets.has(home_copy) or not Cargo.Paper.available_for_home_hand(shelf,home_copy):
			_browse("This print is no longer available to scratch.")
			return
	if selected_copy == _active_id():
		_focus_ticket(origins)
		return
	var run: RunState = host.run_state
	var ticket: Dictionary = Cargo.Paper.detached_print(host.meta_collection_service.ticket_shelf().copies.get(selected_copy, {})) if home else Trade.take(run,selected_copy)
	if ticket.is_empty():
		_browse("This print is no longer in your hand.")
		return
	var state: Dictionary = game.call("_ensure_machine_state",run,mat,true)
	if not home and not state.active_ticket.is_empty(): Trade.pocket(run,state.active_ticket)
	state.active_ticket = ticket
	game.call("_write_machine_state",mat,state,run)
	ui.erase("scratch_drag_active")
	if not home: _save("Scratch mat saved.")
	_focus_ticket(origins)


func _focus_ticket(origins: Dictionary) -> void:
	if _file_ready(): return
	_render()
	_lift_from(origins)
	show_hand.grab_focus()


func _open_wrapper(generation: int) -> void:
	if generation != wrapper_generation: return
	prepare_wrapper(selected_wrapper)


func prepare_wrapper(id: String) -> void:
	if not visible or _seal_visible() or opening_scroll.visible or not wrappers.has(id): return
	if browsing_hand or selected_wrapper != id:
		select_copy(id)
		return
	surface.apply_surface_state_patch({"working_seal":true})
	surface.show()
	cash.hide()
	filed.hide()
	primary_action = ""
	primary_button.hide()
	show_hand.show()
	materials.begin_wrapper()
	seal.prepare(wrappers[id],host.user_settings.reduce_motion)
	heading.text = str(wrappers[id].display_name)
	status.text = seal.instructions()
	seal.show()
	_set_next_step("Advance the wrapper")
	seal.grab_focus()


func _break_seal() -> bool:
	var bag: Dictionary = wrappers.get(selected_wrapper,{})
	var service: MetaCollectionService = host.meta_collection_service
	if home and not service.ticket_shelf().hand_wrappers.has(selected_wrapper):
		status.text = "This wrapper is no longer in your hand."
		return false
	if not service.break_wrapper_seal(bag):
		status.text = "Couldn’t save the seal. Try opening it again."
		return false
	bag.seal_broken = true
	var inspected: Dictionary = surface.state.scratch_wrapper.duplicate()
	inspected.seal_broken = true
	surface.apply_surface_state_patch({"scratch_wrapper":inspected})
	if not home:
		var run: RunState = host.run_state
		run.broken_wrapper_seals = service.ticket_shelf().broken_seals
		run.narrative_flags[Cargo.CARGO][selected_wrapper].seal_broken = true
	return true


func _commit_opening() -> void:
	if not visible or not _seal_visible() or seal.fraction<1.0: return
	seal.hide()
	if not wrappers.has(selected_wrapper):
		_browse("That wrapper is no longer available.")
		return
	var service: MetaCollectionService = host.meta_collection_service
	var bag: Dictionary = wrappers[selected_wrapper]
	var result := service.open_shelf_ticket_product(int(selected_wrapper)) if home else Cargo.open_product(service,host.run_state,selected_wrapper,resolver)
	if not result.ok:
		_browse(str(result.message))
		return
	var discoveries: Array = result.get("discoveries", [])
	if home:
		host.meta_items.apply_meta_environment(host.meta_session_location_id)
		host.meta_items.refresh_meta_item_interaction()
	else:
		_save("Opened ticket wrapper.")
		discoveries = host.meta_items.save_new_print_discoveries(result.get("tickets", []))
	for ticket: Dictionary in discoveries:
		pending_print_discoveries[ticket.copy_id] = ticket
	materials.accept_opening(selected_wrapper,bag,result,resolver)
	_present_opening(bag,result)
	host._refresh()


func _present_opening(bag: Dictionary, result: Dictionary) -> void:
	_stop_filing()
	selected_wrapper = ""
	wrapper_generation += 1
	browsing_hand = false
	home_copy = ""
	_fade_inspection(0.0 if host.user_settings.reduce_motion else 0.42)
	hand_scroll.hide()
	opening_scroll.show()
	opening_scroll.scroll_vertical = 0
	opening.present(bag,result,home,host.user_settings.reduce_motion,seal.tear,seal.sleeve_side,seal.quality)
	selected_copy = str(opening.rewards.front().print_data.key) if not opening.rewards.is_empty() else ""
	_list()
	heading.text = Cargo.Paper.wrapper_name(bag)
	if Cargo.Paper.is_all_foil_pack(bag):
		heading.text = "%s · All-foil pack" % Cargo.Paper.Series.name_of(bag.series)
	_render_opening()
	if not opening.complete: next_button.grab_focus()
	elif not opening.rewards.is_empty(): opening.rewards.front().grab_focus()
	else: next_button.grab_focus()


func _announce_pull(id: String) -> void:
	if pending_print_discoveries.has(id):
		host.ticket_desk.announce_discoveries([pending_print_discoveries[id]])
		pending_print_discoveries.erase(id)


func _render_opening() -> void:
	auto_scratch.hide()
	add_to_binder.hide()
	return_to_storage.hide()
	for index in mini(opening.current + 1, opening.rewards.size()):
		var id: String = opening.rewards[index].print_data.key
		_announce_pull(id)
	filed.hide()
	show_hand.visible = opening.complete and opening.review < 0
	scratch_pull.visible = not opening.current_ticket().is_empty()
	cash.hide()
	primary_action = ""
	primary_button.hide()
	if opening.review>=0:
		_set_next_step("Back to contents")
		status.text = "Collectible added to your inventory."
		next_button.grab_focus()
	elif opening.complete:
		_set_next_step("Select the next pack" if not _next_revealed_wrapper().is_empty() else "Show hand")
		status.text = "Choose a ticket to scratch, or show your hand to keep it untouched." if opening.product=="pack" else "Choose a sealed pack to open, or show your hand to keep the packs sealed."
		var balance := materials.return_text()
		if not balance.is_empty(): status.text += "  ·  "+balance
	else:
		_set_next_step("Reveal the next pull" if opening.current+1 < opening.rewards.size() else "Show contents")
		if opening.current<0: status.text = "Seal opened."
		elif scratch_pull.visible: status.text = "Tap the ticket to scratch it, or reveal the next pull."
		elif opening.current<opening.rewards.size(): status.text = "Pull %d of %d · Hold to inspect" % [opening.current+1,opening.rewards.size()]
		else: status.text = "Laying out the contents."


func _opening_finished() -> void:
	materials.finish_sheet()
	_render_opening()
	if opening_scroll.visible and not opening.rewards.is_empty():
		opening.rewards.front().grab_focus()


func _grip_reward_pack(key: String, pointer: int, window_point: Vector2, uv: Vector2) -> void:
	_choose_reward(key)
	if selected_wrapper==key and _seal_visible(): seal.grip_from_display(pointer,window_point,uv)


func _choose_reward(key: String) -> void:
	if key.is_empty() or not opening_scroll.visible: return
	if not opening.complete and not opening.can_scratch(key): return
	if not ids.has(key) and not wrappers.has(key):
		_return_to_hand()
		return
	var origins := _placements()
	if opening.product == "pack":
		for tile in opening.rewards:
			var id := str(tile.print_data.key)
			if id != key and ids.has(id): pack_followups.append(id)
	_clear_opening()
	select_copy(key,origins)


func _fade_inspection(seconds: float) -> void:
	if slip_fade: slip_fade.kill()
	slip_fade = create_tween()
	slip_fade.tween_property(surface,"modulate:a",0.0,seconds)
	slip_fade.tween_callback(surface.hide)


func _restore_inspection() -> void:
	if slip_fade: slip_fade.kill()
	slip_fade = null
	surface.modulate.a = 1.0


func _clear_opening() -> void:
	if pack_followups.is_empty(): pending_print_discoveries.clear()
	scratch_pull.hide()
	_restore_inspection()
	if seal != null: seal.hide()
	_set_next_step("")
	opening_scroll.hide()
	if opening != null: opening.clear()


func _mat_surface_state() -> Dictionary:
	if browsing_hand and not home and hand.items.is_empty():
		var overview: Dictionary = game.call("wallet_overview", host.run_state, mat)
		if not overview.is_empty():
			return overview
	var playable: GameModule = host._game_module_for_id("scratch_tickets")
	if game != playable:
		game = playable
		surface.set_game_module(game)
	return game.surface_state(host.run_state, mat, ui)


func _render() -> void:
	tab_orders.visible = browsing_hand and tab_orders.get_popup().item_count > 0
	if filing or _seal_visible(): return
	if opening_scroll.visible:
		_render_opening()
		return
	var state := _mat_surface_state()
	state.game_id = "scratch_tickets"
	state.surface_controls_native = false
	state.surface_renderer_opaque = true
	state.surface_parent_background = true
	state.scratch_single_focus = true
	state.scratch_spray = spray
	state.scratch_mat_print_count = ids.size()
	state.scratch_mat_sealed_count = wrappers.size()
	var ticket: Dictionary = state.get("scratch_ticket",{})
	primary_action = ""
	return_to_storage.visible = home and not browsing_hand
	return_to_storage.text = "Return to shelf" if not selected_wrapper.is_empty() else "Return to ticket box"
	var tip := "Tap or click to inspect. Swipe across the hand or use the arrow keys to browse."
	hand_scroll.visible = browsing_hand
	surface.visible = not browsing_hand
	show_hand.visible = not browsing_hand
	filed.visible = browsing_hand and host.get_viewport_rect().size.x*0.96 >= 530
	var winners := int(state.scratch_winner_count)
	filed.text = "%d unpaid %s" % [winners, "winner" if winners == 1 else "winners"] if winners > 0 else ""
	if home:
		filed.text = "%d gold" % int(host.meta_collection_service.presentation_snapshot().gold_balance)
	if browsing_hand:
		heading.text = "Your hand  ·  %d" % hand.items.size()
		_set_next_step("" if wrappers.is_empty() else "Select the next sealed item")
		if tab_orders.visible: tip = "Choose Pull tabs to open a hand from The Master."
		elif hand.items.is_empty(): tip = "Choose Move to hand at the storage shelf or ticket box." if home else "Collect tickets or open packs to fill your hand."
	elif wrappers.has(selected_wrapper):
		_set_next_step("Open this wrapper")
		var wrapper: Dictionary = wrappers[selected_wrapper]
		var spec: Dictionary = Cargo.Paper.PRODUCTS[wrapper.product]
		heading.text = Cargo.Paper.wrapper_name(wrapper)
		primary_button.text = "Open "+str(spec.name).to_lower()
		primary_action = "open_scratch_wrapper"
		state.scratch_wrapper = {"box":true,"product":wrapper.product,"name":spec.name,"series":wrapper.get("series",Cargo.Paper.Series.LEGACY),
			"id":selected_wrapper,"inner_pack":Wrapper.ItemArt.STOCK.is_inner_pack(wrapper),"edition":wrapper.get("edition","Original"),"contents":Cargo.Paper.contents_label(wrapper),
			"guaranteed_foil":wrapper.get("guaranteed_foil",false),"seal_broken":wrapper.get("seal_broken",false)}
		state.wrapper_generation = wrapper_generation
		tip = Cargo.Paper.seal_condition(wrapper,true) + ". Finish opening whenever you like." if wrapper.get("seal_broken",false) else "Safe to inspect. " + seal.resale_hint(str(wrapper.product))
	elif not ticket.is_empty():
		_set_next_step("" if wrappers.is_empty() else "Show hand")
		primary_action = "scratch_all"
		primary_button.custom_minimum_size.x = 152
		primary_button.text = "Scratch one" if ids.size() > 1 else "Auto scratch"
		heading.text = Trade.label(ticket)
		tip = "Rub the foil or scratch this ticket. Auto scratch all starts with the oldest ticket." if ids.size() > 1 else "Drag across the foil or auto scratch this ticket. Finished tickets file automatically."
		if home:
			tip = "Rub the foil. Sal pays up to %d gold per winner at the pawn shop." % Cargo.Paper.MAX_GOLD_PER_TICKET
	else:
		_set_next_step("")
		if ids.is_empty() and wrappers.is_empty():
			tip = "Tickets and sealed packs you collect appear here."
	if auto_queue.is_empty():
		auto_scratch.visible = selected_wrapper.is_empty() and (ids.size() > 1 or (browsing_hand and not ids.is_empty()))
		auto_scratch.text = "Auto scratch all (%d)" % ids.size() if ids.size() > 1 else "Auto scratch"
		auto_scratch.tooltip_text = "Scratch loose tickets oldest first. Pause on wins and leave packs sealed."
		if browsing_hand and ids.size() > 1:
			tip = "Choose a ticket or auto scratch the hand, oldest first. Packs stay sealed."
	_update_binder_action()
	primary_button.visible = not primary_action.is_empty() and auto_queue.is_empty()
	primary_button.tooltip_text = "Scratch the remaining foil on this ticket and file it" if primary_action == "scratch_all" else ""
	_cash_offer(state)
	if home and browsing_hand and not Cargo.Paper.gold_claims(host.meta_collection_service.ticket_shelf()).is_empty():
		tip = "Sal pays gold for home winners, including those in master sets. File or discard scratched tickets at the shelf."
	if status.text.is_empty() or status.text == last_hint:
		status.text = tip
	last_hint = tip
	if not browsing_hand: surface.render_game_snapshot(state)


func _cash_offer(state: Dictionary) -> void:
	cash.visible = not home and selected_wrapper.is_empty()
	if not cash.visible: return
	var amount := int(state.scratch_pending_payout)
	cash.disabled = amount <= 0 or not auto_queue.is_empty()
	cash.text = "Cash out $%d" % amount if amount > 0 else "Cash out"
	var heat := 0
	for ticket: Dictionary in state.scratch_winner_pile:
		if int(ticket.payout) >= Trade.BIG_WIN_THRESHOLD: heat += 4
	if heat: cash.text += "  +%d Heat" % heat
	cash.tooltip_text = "Redeem all filed winners at a shop or ticket counter" if amount else "File a winning ticket to cash out"


func _clear_auto_scratch() -> void:
	if auto_queue.is_empty(): return
	auto_queue.clear()
	auto_index = 0
	stopping = false
	auto_scratch.disabled = false
	MatStyle.tint(auto_scratch,Trim.MINT,false)


func _toggle_auto_scratch() -> void:
	if not auto_queue.is_empty():
		# This ticket has already settled. Never start another one after Stop.
		stopping = true
		auto_scratch.disabled = true
		auto_scratch.text = "Stopping…"
		return
	if filing or ids.is_empty() or not selected_wrapper.is_empty() or opening_scroll.visible: return
	if not browsing_hand and not _save("Scratch progress saved."): return
	for id: String in pack_followups: _announce_pull(id)
	pack_followups.clear()
	# Only the loose copies in hand at the click belong to this batch.
	auto_queue.assign(ids)
	auto_scratch.text = "Stop auto"
	auto_scratch.tooltip_text = "Finish this ticket and stop. The rest stay in your hand."
	MatStyle.tint(auto_scratch,Trim.ROSE,true)
	_auto_scratch_next()


func _auto_scratch_next() -> void:
	var id := auto_queue[auto_index]
	auto_index += 1
	select_copy(id)
	if auto_queue.is_empty(): return # Selection failed and returned to the hand.
	if not filing: _action("scratch_all",0,false)
	if not filing:
		_clear_auto_scratch()
		_render()
		return
	auto_scratch.grab_focus()


func _action(action: String,index: int,confirm: bool) -> void:
	if sweep or _seal_visible() or opening_scroll.visible: return
	if filing:
		if action != "cash_in_tickets" or home or cash.disabled: return
		_browse("")
	if action=="unfocus_scratch_item":
		if not browsing_hand: _return_to_hand()
		return
	if action=="surface_back":
		_put_away()
		return
	if action == "open_scratch_wrapper":
		_open_wrapper(index)
		return
	if not selected_wrapper.is_empty() or (browsing_hand and action!="cash_in_tickets"): return
	var run: RunState = host.run_state
	if action=="cash_in_tickets":
		if home or host.meta_session_active: return
		if not host._shopkeeper_available() and not run.current_environment.get("game_ids",[]).has("scratch_tickets"):
			status.text = "Take winning tickets to a shop or scratch-ticket counter. Vince charges $%d per ticket at his stand." % Trade.VINCE_REDEMPTION_FEE
			return
		var rng := run.create_rng("portable-ticket-redemption")
		var result: Dictionary = game.environment_action_command("scratch_ticket_clerk","redeem_scratch_winners",run,mat,rng).get("result",{})
		if result.get("ok",false): GameModule.apply_result(run,result,rng)
		status.text = str(result.get("message",""))
	else:
		if action == "scratch_all" and not host.user_settings.reduce_motion:
			var face: Dictionary = mat.game_states.scratch_tickets.active_ticket
			if not face.is_empty() and not face.get("result_ready",false):
				sweep = Sweep.new(face,game.call("_ticket_scratch_rect",face))
		if _apply(game.surface_action_command(action,index,confirm,ui,run,mat)) or _file_ready(): return
		sweep = null
	_save("Ticket wallet saved.")
	_list()
	_render()
	host._refresh()


func _pointer(action: String,index: int,phase: String,position: Vector2) -> void:
	if filing or browsing_hand or opening_scroll.visible or not selected_wrapper.is_empty(): return
	ui["surface_time_msec"] = Time.get_ticks_msec()
	var cmd := game.surface_pointer_command(action,index,phase,position,ui,host.run_state,mat)
	if _apply(cmd) or _file_ready(): return
	if cmd.has("surface_state_patch"):
		if cmd.has("scratch_stroke_distance"): _scatter(ui.get("scratch_crumbs",[]))
		cmd.surface_state_patch.scratch_spray = spray
		surface.apply_surface_state_patch(cmd.surface_state_patch)
	else: _render()
	if phase=="end":
		# The surface patch already shows the stroke. Rebuild the hand when it is opened.
		_save("Scratch progress saved.")


func _file_ready() -> bool:
	var machine: Dictionary = mat.game_states.scratch_tickets
	var ticket: Dictionary = machine.get("active_ticket",{})
	if browsing_hand or ticket.is_empty() or not ticket.get("result_ready",false) or ticket.get("settled",false): return false
	if Trade.copy_key(host.run_state,ticket) != selected_copy: return false
	var cmd := game.surface_action_command("scratch_file_ticket",0,false,ui,host.run_state,mat)
	if not cmd.get("direct_resolve",false): return false
	return _apply(cmd)


func _scatter(chips: Array) -> void:
	spray.append_array(chips)
	while spray.size() > 36: spray.pop_front()


func _stop_filing() -> void:
	sweep = null
	spray.clear()
	if filing:
		filing.kill()
		filing = null


func _after_file(face: Dictionary) -> void:
	auto_scratch.visible = not auto_queue.is_empty()
	add_to_binder.hide()
	return_to_storage.hide()
	var receipt: Dictionary = mat.game_states.scratch_tickets.last_settled_ticket
	var payout := int(receipt.payout)
	var result := "%s · $%d won · Filed" % [receipt.display_name,payout] if payout > 0 else "%s · No prize · Discarded" % receipt.display_name
	if not _save("Finished ticket filed."):
		_clear_auto_scratch()
		auto_scratch.hide()
		sweep = null
		if home_copy.is_empty():
			_browse(status.text)
		else:
			primary_button.hide()
			status.text = "Could not save the finished ticket. Choose Show hand to retry."
			show_hand.grab_focus()
		return
	if home:
		result = "%s · %s · File or discard at the Ticket Shelf" % [receipt.display_name, "Blank" if payout == 0 else "Sal pays %d gold" % Cargo.Paper.gold_for_prize(payout)]
	# Update pack returns at settlement, even if the player closes the mat
	# mid-stroke. The prize sound waits for the visible reveal.
	materials.filed(selected_copy,face,0 if receipt.get("discarded_unfinished",false) else payout, sweep == null)
	if not auto_queue.is_empty():
		heading.text = _auto_heading(receipt)
	if sweep:
		primary_button.text = "Show result"
		primary_button.tooltip_text = "Skip the scratch animation"
		status.text = "Scratching this ticket…" if auto_queue.is_empty() else "Oldest first  ·  Pauses on wins"
		cash.disabled = true
		_set_next_step("")
		show_hand.hide()
		surface.apply_surface_state_patch({"scratch_ticket":sweep.face,"scratch_sweeping":true,
			"scratch_drag_active":false,"scratch_last_pointer":sweep.point,"scratch_discard_drag_progress":0.0})
		filing = create_tween()
		filing.tween_method(_sweep_step,0.0,1.0,sweep.duration() * (1.0 if auto_queue.is_empty() else 0.70))
		filing.finished.connect(_present_file.bind(face,receipt,result),CONNECT_ONE_SHOT)
		return
	_present_file(face,receipt,result)


func _sweep_step(progress: float) -> void:
	var previous := sweep.point
	var erased := sweep.advance(progress)
	if erased > 0:
		_scatter(game.call("scratch_crumbs_for_segment",previous,sweep.point,erased))
		materials.stroke(materials.SCRATCH,0.86,minf(1.0,erased/80.0))
	else:
		materials.lift()
	surface.apply_surface_state_patch({"scratch_ticket":sweep.face,"scratch_last_pointer":sweep.point,"scratch_spray":spray})


func _auto_heading(receipt: Dictionary) -> String:
	return "Auto scratch  ·  %d of %d  ·  %s" % [auto_index,auto_queue.size(),receipt.display_name]


func _present_file(face: Dictionary, receipt: Dictionary, result: String) -> void:
	var payout := int(receipt.payout)
	if sweep:
		sweep = null
		materials.lift()
		materials.scratch_command({"surface_audio_cue":"ticket_win" if payout > 0 else "scratch_box_pop"},false)
		materials.sound_filed()
	var balance := materials.return_text()
	if not balance.is_empty(): result += "  ·  "+balance
	if receipt.get("discarded_unfinished",false):
		_browse(result)
	else:
		var state := game.surface_state(host.run_state,mat,ui)
		state.merge({"game_id":"scratch_tickets","surface_controls_native":false,"surface_renderer_opaque":true,"surface_parent_background":true,
			"scratch_single_focus":true,"scratch_reduce_motion":host.user_settings.reduce_motion,"scratch_filing_face":face,"scratch_filing_progress":0.0},true)
		# Obtain render details from the open cabinet. Static references to
		# its script here would load the playable game during room inspection.
		state.merge(game.call("scratch_result_details",face),true)
		state.scratch_celebration = 1.0 if host.user_settings.reduce_motion else 0.0
		surface.surface_stop_audio_loop("scratch_paper_foley_loop")
		surface.render_game_snapshot(state)
		_cash_offer(state)
		# Reserve the right-hand action so a fast second click on Show result
		# cannot accidentally redeem the player's entire pile.
		show_hand.hide()
		var automated := not auto_queue.is_empty()
		primary_button.visible = not automated
		primary_button.text = "Show hand" if pack_followups.is_empty() else "Next ticket"
		primary_button.tooltip_text = ""
		primary_action = "finish_scratch"
		_set_next_step("")
		surface.show()
		heading.text = _auto_heading(receipt) if automated else receipt.display_name
		status.text = result
		filing = create_tween()
		var hold := 1.65 if payout > 0 else (0.28 if automated else 0.78)
		if payout > 0 and not host.user_settings.reduce_motion:
			filing.tween_method(_celebrate,0.0,1.0,0.88)
			hold -= 0.88
		filing.tween_interval(hold)
		if host.user_settings.reduce_motion:
			filing.tween_callback(_file_progress.bind(1.0))
		else:
			filing.tween_method(_file_progress,0.0,1.0,0.40 if automated else 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		filing.tween_interval(0.12 if automated else 0.30)
		filing.finished.connect(_finish_filing.bind(result),CONNECT_ONE_SHOT)
	host._refresh()


func _finish_filing(result: String) -> void:
	if not auto_queue.is_empty():
		if not stopping and auto_index < auto_queue.size():
			_stop_filing()
			_auto_scratch_next()
			return
		_browse("Stopped after %d of %d  ·  %s" % [auto_index,auto_queue.size(),result] if stopping else result)
		return
	if not pack_followups.is_empty():
		var id: String = pack_followups.pop_front()
		_list()
		if ids.has(id):
			_stop_filing()
			_announce_pull(id)
			select_copy(id)
			return
	_browse(result)


func _celebrate(progress: float) -> void:
	surface.apply_surface_state_patch({"scratch_celebration":progress})


func _file_progress(progress: float) -> void:
	surface.apply_surface_state_patch({"scratch_filing_progress":progress})


func _apply(cmd: Dictionary) -> bool:
	ui = cmd.get("ui_state",ui)
	if cmd.has("scratch_stroke_distance"): materials.scratch_started(selected_copy)
	if not sweep and not materials.scratch_command(cmd,false) and cmd.has("surface_audio_cue"):
		host._play_environment_audio_cue(cmd.surface_audio_cue,-10.0,"scratch_ticket_machine",cmd.get("surface_audio_context",{}))
	if cmd.has("message"): status.text = str(cmd.message)
	if cmd.get("direct_resolve",false):
		var run: RunState = host.run_state
		var settling: bool = cmd.action_id == "settle_scratch_ticket"
		var face: Dictionary = mat.game_states.scratch_tickets.get("active_ticket",{}) if settling else {}
		var result := game.resolve_with_context(cmd.action_id,0,run,mat,run.create_rng("portable-ticket-action"),ui)
		status.text = str(result.get("message",""))
		if result.has("scratch_discovered_type_id"): host.meta_items.record_scratch_ticket_discovery(str(result.scratch_discovered_type_id))
		if settling and not face.is_empty() and result.get("ok",false):
			_after_file(face)
			return true
	return false


func _put_away() -> void:
	if home:
		if not _save("Scratch mat put away.") and not home_copy.is_empty():
			discard_changes.popup_centered()
			discard_changes.get_cancel_button().grab_focus()
			return
		home_copy = ""
	hide()


func _visibility() -> void:
	if not visible: materials.silence()
	if not visible and game!=null and not mat.is_empty():
		_clear_auto_scratch()
		pack_followups.clear()
		_stop_filing()
		_reset_lift()
		travel.clear()
		_clear_opening()
		_save("Scratch mat put away.")
		surface.stop_surface_audio()
		surface.clear_runtime_state()
		if host._crt_practice_active() and host.current_game == game:
			host._refresh()


func _save(message: String) -> bool:
	if not home:
		host._autosave_foundation_run(message)
		return true
	if home_copy.is_empty(): return true
	var shelf: Dictionary=host.meta_collection_service.ticket_shelf()
	var previous: Dictionary = shelf.copies.get(home_copy, {})
	if previous.is_empty() or shelf.leases.has(home_copy) or shelf.packed.has(home_copy) or shelf.frames.has(home_copy) or shelf.binder_slots.values().has(home_copy):
		home_copy = ""
		status.text = "This ticket is no longer available on the mat."
		return false
	if previous.get("settled", false) or previous.get("paid", false): return true
	var local: Dictionary=mat.game_states.scratch_tickets
	for ticket: Dictionary in [local.get("active_ticket",{}),local.get("last_settled_ticket",{})]:
		if not ticket.is_empty() and Trade.copy_key(host.run_state,ticket)==home_copy:
			if not shelf.hand_tickets.has(home_copy): return false
			if previous == ticket: return true
			var previous_frames: Array = shelf.frames.duplicate()
			shelf.copies[home_copy]=Cargo.Paper.detached_print(ticket)
			if ticket.get("settled",false): shelf.hand_tickets.erase(home_copy)
			if host.meta_collection_service.save() != OK:
				host.meta_collection_service.ticket_shelf().hand_tickets[home_copy] = true
				host.meta_collection_service.ticket_shelf().copies[home_copy] = previous
				host.meta_collection_service.ticket_shelf().frames = previous_frames
				status.text = "Could not save this print. Try again."
				return false
			return true
	return true
