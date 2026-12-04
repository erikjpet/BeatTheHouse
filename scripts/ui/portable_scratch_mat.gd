extends Window

const MatStyle := preload("res://scripts/ui/scratch_mat_style.gd")
const Art := preload("res://scripts/ui/ui_art.gd")

const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
var host
var game: GameModule
var surface := GameSurfaceCanvas.new()
var selector := OptionButton.new()
var status := Label.new()
var mat := {}
var ui := {}
var ids: Array[String] = []
var wrappers := {}
var selected_wrapper := ""
var wrapper_generation := 0
var primary_button := Button.new()
var resolver := CollectionItemResolver.new()
var waiting_for_tray := false
var home := false
var home_copy := ""

var cash := Button.new()
var heading := Label.new()
var put_away := Button.new()
var primary_action := ""
var last_hint := ""

func install(app) -> void:
	host = app
	visible = false
	borderless = true
	transient = true
	exclusive = true
	unresizable = true
	title = "Scratch mat"
	app.add_child(self)
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := VisualStyle.pixel_box(VisualStyle.DARK_2,VisualStyle.AMBER,1)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: frame.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	var picker := HBoxContainer.new()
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
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.fit_to_longest_item = false
	selector.clip_text = true
	selector.allow_reselect = true
	selector.accessibility_name = "Choose a ticket or sealed product"
	MatStyle.button(selector)
	selector.get_popup().add_theme_stylebox_override("panel",VisualStyle.state_box("normal"))
	selector.get_popup().add_theme_stylebox_override("hover",VisualStyle.state_box("selected"))
	picker.add_child(selector)
	selector.item_selected.connect(_select)
	MatStyle.button(put_away)
	Art.apply_control_icon(put_away,"close","Put away scratch mat",20,true)
	put_away.custom_minimum_size.x = VisualStyle.TOUCH_TARGET
	put_away.pressed.connect(hide)
	picker.add_child(put_away)
	body.add_child(surface)
	surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surface.surface_action.connect(_action)
	surface.surface_pointer_action.connect(_pointer)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",10)
	body.add_child(footer)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",VisualStyle.TYPE_BODY_LARGE)
	status.add_theme_color_override("font_color",VisualStyle.SOFT)
	footer.add_child(status)
	MatStyle.button(cash)
	cash.text = "Cash in winners"
	cash.pressed.connect(func(): _action("cash_in_tickets",0,false))
	footer.add_child(cash)
	MatStyle.button(primary_button,true)
	primary_button.pressed.connect(_primary_pressed)
	footer.add_child(primary_button)
	close_requested.connect(hide)
	window_input.connect(_window_input)
	app.get_viewport().size_changed.connect(_resize_if_open)
	visibility_changed.connect(_visibility)


func _window_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not selector.get_popup().visible:
		set_input_as_handled()
		hide()


func _resize_if_open() -> void:
	if visible: _fit_window()


func _fit_window() -> void:
	var extent: Vector2 = host.get_viewport_rect().size * 0.96
	heading.visible = extent.x >= 530
	size = Vector2i(minf(extent.x,1050),minf(extent.y,610))
	move_to_center()


func _primary_pressed() -> void:
	if primary_action == "open_scratch_wrapper":
		_open_wrapper(wrapper_generation)
	elif not primary_action.is_empty():
		_action(primary_action,0,false)

func open_mat() -> void:
	var run: RunState = host.run_state
	if run == null or run.is_terminal(): return
	home = host.meta_session_active
	home_copy = ""
	selected_wrapper = ""
	if host.current_game!=null and host.current_game.get_id()=="scratch_tickets" and host.current_screen==host.SCREEN_GAME:
		var machine: Dictionary = run.current_environment.get("game_states",{}).get("scratch_tickets",{})
		if not machine.get("tray_stack",[]).is_empty():
			machine["deliver_to_wallet"] = true
			waiting_for_tray = true
		host.back_to_environment()
		if host.current_screen==host.SCREEN_GAME: return
	host.close_run_inventory()
	game = host._game_module_for_id("scratch_tickets")
	if game == null: return
	mat = {"id":"player_ticket_wallet","display_name":"Ticket wallet","inventory_mat":true,"game_states":{}}
	ui = {"reduce_motion":host.user_settings.reduce_motion}
	surface.set_game_module(game)
	status.text = ""
	if home:
		run.portable_ticket_piles.get("scratch_tickets",{}).erase(RunState.portable_ticket_origin_key(mat))
	else:
		var local: Dictionary=game.call("_ensure_machine_state",run,mat,true)
		var filed := {}
		for receipt: Dictionary in local.winner_pile: filed[Trade.copy_key(run,receipt)] = true
		var owned := Trade.owned(run)
		for id in owned:
			var receipt: Dictionary = owned[id]
			if not filed.has(id) and receipt.get("settled",false) and not receipt.get("paid",false) and int(receipt.get("payout",0))>0:
				local.winner_pile.append(Trade.take(run,id))
		game.call("_write_machine_state",mat,local,run,false)
	waiting_for_tray = not home and _pending_delivery(run)
	_list()
	if selected_wrapper.is_empty() and _active_id().is_empty() and (not ids.is_empty() or not wrappers.is_empty()): _select(0)
	_render()
	_fit_window()
	popup_centered(size)
	selector.grab_focus()

func _process(_delta: float) -> void:
	if not visible or not waiting_for_tray: return
	if _pending_delivery(host.run_state): return
	waiting_for_tray = false
	_list()
	if selected_wrapper.is_empty() and _active_id().is_empty() and (not ids.is_empty() or not wrappers.is_empty()): _select(0)
	_render()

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

func _list() -> void:
	var run: RunState = host.run_state
	selector.clear()
	ids.clear()
	var held: Dictionary = host.meta_collection_service.ticket_shelf().copies if home else Trade.owned(run)
	var in_tray := {}
	for pile: Dictionary in run.portable_ticket_piles.get("scratch_tickets",{}).values():
		for print_copy: Dictionary in pile.get("tray_stack",[]): in_tray[Trade.copy_key(run,print_copy)] = true
	for id: String in held:
		if home and host.meta_collection_service.ticket_shelf().leases.has(id):continue
		if in_tray.has(id) or held[id].get("settled",false) or held[id].get("paid",false): continue
		ids.append(id)
		selector.add_item(Trade.label(held[id]))
	wrappers.clear()
	var service: MetaCollectionService = host.meta_collection_service
	if home:
		var shelf := service.ticket_shelf()
		for bag: Dictionary in service.unopened_bags():
			var id := str(bag.instance_id)
			if not Cargo.Paper.PRODUCTS.has(bag.get("product","")): continue
			if not shelf.container_leases.has(id) and not shelf.container_packed.has(id): wrappers[id] = bag
	else:
		for id: String in run.narrative_flags.get(Cargo.CARGO,{}):
			var bag := Cargo.carried_wrapper(service,run,id)
			if Cargo.Paper.PRODUCTS.has(bag.get("product","")): wrappers[id] = bag
	for id: String in wrappers:
		selector.add_item(str(wrappers[id].display_name))
		selector.set_item_metadata(selector.item_count-1,id)
	if wrappers.has(selected_wrapper):
		selector.select(ids.size()+wrappers.keys().find(selected_wrapper))
		return
	selected_wrapper = ""
	var active := ids.find(_active_id())
	if active >= 0: selector.select(active)
	if ids.is_empty() and wrappers.is_empty(): selector.add_item("No tickets or sealed packs")

func _select(index: int) -> void:
	if index < 0 or index >= selector.item_count: return
	selector.select(index)
	status.text = ""
	var wrapper_id: Variant = selector.get_item_metadata(index)
	wrapper_generation += 1
	if wrapper_id is String and wrappers.has(wrapper_id):
		selected_wrapper = wrapper_id
		_render()
		return
	selected_wrapper = ""
	if index >= ids.size() or ids[index] == _active_id():
		_render()
		return
	var run: RunState = host.run_state
	var ticket: Dictionary = host.meta_collection_service.ticket_shelf().copies[ids[index]].duplicate(true) if home else Trade.take(run,ids[index])
	if ticket.is_empty(): return
	var state: Dictionary = game.call("_ensure_machine_state",run,mat,true)
	if not home and not state.active_ticket.is_empty(): Trade.pocket(run,state.active_ticket)
	home_copy = ids[index] if home else ""
	state.active_ticket = ticket
	game.call("_write_machine_state",mat,state,run)
	ui.erase("scratch_drag_active")
	_save("Scratch mat saved.")
	_render()

func _open_wrapper(generation: int) -> void:
	if not visible or generation != wrapper_generation or not wrappers.has(selected_wrapper): return
	var service: MetaCollectionService = host.meta_collection_service
	var result := service.open_shelf_ticket_product(int(selected_wrapper)) if home else Cargo.open_product(service,host.run_state,selected_wrapper,resolver)
	status.text = str(result.message)
	if not result.ok: return
	selected_wrapper = ""
	wrapper_generation += 1
	if not home: _save("Opened ticket wrapper.")
	_list()
	var child_index := -1
	if not result.get("tickets",[]).is_empty():
		child_index = ids.find(str(result.tickets[0].copy_id))
	elif not result.get("packs",[]).is_empty():
		var child: Dictionary = result.packs[0]
		var key := str(child.instance_id) if home else str(child.vendor_key)
		if wrappers.has(key): child_index = ids.size()+wrappers.keys().find(key)
	if child_index >= 0: _select(child_index)
	status.text = "Opened three tickets." if not result.get("tickets",[]).is_empty() else str(result.message)
	_render()
	host._refresh()


func _render() -> void:
	var state := game.surface_state(host.run_state,mat,ui)
	state.game_id = "scratch_tickets"
	state.surface_controls_native = false
	state.surface_renderer_opaque = true
	state.scratch_mat_print_count = ids.size()
	state.scratch_mat_sealed_count = wrappers.size()
	var ticket: Dictionary = state.get("scratch_ticket",{})
	primary_action = ""
	var tip := "Choose a ticket or sealed pack from your inventory."
	if wrappers.has(selected_wrapper):
		var wrapper: Dictionary = wrappers[selected_wrapper]
		var spec: Dictionary = Cargo.Paper.PRODUCTS[wrapper.product]
		primary_button.text = "Open "+str(spec.name).to_lower()
		primary_action = "open_scratch_wrapper"
		state.scratch_wrapper = {"box":true,"product":wrapper.product,"name":spec.name,
			"edition":wrapper.get("edition","Original"),"contents":wrapper.get("contents",spec.contents)}
		state.wrapper_generation = wrapper_generation
		tip = "Click the wrapper to open it."
	elif not ticket.is_empty():
		var ready := bool(ticket.get("result_ready",false))
		primary_action = "scratch_file_ticket" if ready else "scratch_all"
		primary_button.text = "File ticket" if ready else "Clear all"
		tip = "Click the ticket to file it." if ready else "Drag across the foil to scratch."
	elif ids.is_empty() and wrappers.is_empty():
		tip = "Tickets and sealed packs you collect appear here."
	primary_button.visible = not primary_action.is_empty()
	cash.visible = selected_wrapper.is_empty() and int(state.scratch_winner_count)>0
	if status.text.is_empty() or status.text == last_hint:
		status.text = tip
	last_hint = tip
	surface.render_game_snapshot(state)

func _action(action: String,index: int,confirm: bool) -> void:
	if action=="surface_back":
		hide()
		return
	if action == "open_scratch_wrapper":
		_open_wrapper(index)
		return
	if not selected_wrapper.is_empty(): return
	var run: RunState = host.run_state
	if action=="cash_in_tickets":
		if home or not host._shopkeeper_available() and not run.current_environment.get("game_ids",[]).has("scratch_tickets"):
			status.text = "Take winning tickets to a shop or scratch-ticket counter."
			return
		var rng := run.create_rng("portable-ticket-redemption")
		var result: Dictionary = game.environment_action_command("scratch_ticket_clerk","redeem_scratch_winners",run,mat,rng).get("result",{})
		if result.get("ok",false): GameModule.apply_result(run,result,rng)
		status.text = str(result.get("message",""))
	else:
		_apply(game.surface_action_command(action,index,confirm,ui,run,mat))
	_save("Ticket wallet saved.")
	_list()
	_render()
	host._refresh()

func _pointer(action: String,index: int,phase: String,position: Vector2) -> void:
	if not selected_wrapper.is_empty(): return
	ui["surface_time_msec"] = Time.get_ticks_msec()
	var cmd := game.surface_pointer_command(action,index,phase,position,ui,host.run_state,mat)
	_apply(cmd)
	if cmd.has("surface_state_patch"): surface.apply_surface_state_patch(cmd.surface_state_patch)
	else: _render()
	if phase=="end":
		var state: Dictionary = mat.game_states.scratch_tickets
		game.call("_write_machine_state",mat,state,host.run_state,false)
		_save("Scratch progress saved.")
		_list()
		_render()

func _apply(cmd: Dictionary) -> void:
	ui = cmd.get("ui_state",ui)
	if cmd.has("surface_audio_loop_stop"): surface.surface_stop_audio_loop(cmd.surface_audio_loop_stop)
	if cmd.has("surface_audio_loop_start"): surface.surface_start_audio_loop(cmd.surface_audio_loop_start, cmd.get("surface_audio_loop_volume_db",-10.0),cmd.get("surface_audio_loop_pitch",1.0))
	if cmd.has("surface_audio_cue"): surface.surface_play_audio_cue(cmd.surface_audio_cue,cmd.get("surface_audio_context",{}))
	if cmd.has("message"): status.text = str(cmd.message)
	if cmd.get("direct_resolve",false):
		var run: RunState = host.run_state
		var result := game.resolve_with_context(cmd.action_id,0,run,mat,run.create_rng("portable-ticket-action"),ui)
		status.text = str(result.get("message",""))
		if result.has("scratch_discovered_type_id"): host._record_scratch_ticket_discovery(str(result.scratch_discovered_type_id))

func _visibility() -> void:
	if not visible and game!=null and not mat.is_empty():
		_save("Scratch mat put away.")
		surface.stop_surface_audio()
		surface.clear_runtime_state()

func _save(message: String) -> void:
	if not home:
		host._autosave_foundation_run(message)
		return
	if home_copy.is_empty():return
	var shelf: Dictionary=host.meta_collection_service.ticket_shelf()
	if not shelf.copies.has(home_copy) or shelf.leases.has(home_copy):return
	var local: Dictionary=mat.game_states.scratch_tickets
	for ticket: Dictionary in [local.get("active_ticket",{}),local.get("last_settled_ticket",{})]:
		if not ticket.is_empty() and Trade.copy_key(host.run_state,ticket)==home_copy:
			shelf.copies[home_copy]=ticket.duplicate(true)
			if host.meta_collection_service.save()!=OK:status.text="Could not save this print. Keep the mat open and try again."
			return
