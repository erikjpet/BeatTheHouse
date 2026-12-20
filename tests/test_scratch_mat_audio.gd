extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if await _try_wallet(): quit(0)


func _try_wallet() -> bool:
	const Cargo := preload("res://scripts/core/collection/sealed_container_carry.gd")
	var app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.start_foundation_run("PAID-PACK-FOLEY")
	app.user_settings.reduce_motion = true
	var bag := Cargo.Paper.metadata("pack","wallet-audio","Blue","roadside")
	bag.merge({"vendor_key":"wallet-audio","purchase_cash":123,"rng_seed":"wallet-audio",
		"bagdef_id":CollectionItemResolver.new().bag_item_definitions("","blue")[0].itemdef_id,"guaranteed_foil":true},true)
	var bundle := bag.duplicate()
	bundle.merge({"vendor_key":"wallet-bundle","product":"bundle","purchase_cash":1,"guaranteed_foil":false},true)
	var box := bundle.merged({"vendor_key":"wallet-booster","product":"booster"},true)
	app.run_state.narrative_flags[Cargo.CARGO] = {bag.vendor_key:bag,bundle.vendor_key:bundle,box.vendor_key:box}
	app.open_run_inventory()
	app.run_inventory_screen.scratch_requested.emit(false)
	var mat = app.ticket_desk.mat
	if mat == null or not mat.visible:
		_fail("Inventory must open the live wallet mat.")
		return false
	if DisplayServer.get_name() == "headless":
		# Headless popup windows default to a single pixel.
		mat.content_scale_size = Vector2i(1228, 691)
		mat.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		mat.size = mat.content_scale_size
	mat.prepare_wrapper(bag.vendor_key)
	await process_frame
	await process_frame
	var seal = mat.seal
	var sound = mat.materials
	var frame: Rect2 = seal._frame()
	if not frame.has_area():
		_fail("The scratch mat needs a usable wrapper before the tear gesture.")
		return false
	var start := frame.position+frame.size*Vector2(0.03,seal.tear.SEAM_Y)
	var bus := AudioServer.get_bus_index(&"SFX")
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus,recorder)
	recorder.set_recording_active(true)
	_button(seal,start,true)
	await _stroke(seal,start,Vector2(frame.size.x*0.4,0))
	if sound.friction.stream!=sound.TEAR or sound.sheen_gain<=0:
		_fail("A paid foil pack opened from run inventory must layer sheen onto the moving tear.")
		return false
	await _stroke(seal,start+Vector2(frame.size.x*0.4,0),Vector2(frame.size.x*0.55,0))
	_button(seal,start+Vector2(frame.size.x*0.95,0),false)
	if not mat.opening.complete or sound.current.paid!=123 or sound.return_voice.stream!=sound.RETURN_BEHIND:
		_fail("The wallet must score the two revealed tickets against their recorded package price.")
		return false
	var foil_key: String
	for tile in mat.opening.rewards:
		if tile.print_data.foil: foil_key = str(tile.print_data.key)
	if not sound.landed or sound.last_take.get(sound.LAND,-1)<0 or not sound.heard.has(foil_key):
		_fail("The instant sheet must land once and highlight its foil pull.")
		return false
	if sound.return_delay.is_stopped() or sound.return_voice.playing:
		_fail("The price cue must wait for the foil accent.")
		return false
	var key: String = mat.opening.rewards[0].print_data.key
	mat.opening.rewards[0].pressed.emit()
	var ticket: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
	var rect: Rect2 = mat.game.call("_ticket_scratch_rect",ticket)
	var cell: int = ticket.latex_mask.find(255)
	var columns := int(ticket.scratch.mask_columns)
	var point := rect.position+(Vector2(cell%columns,floori(float(cell)/columns))+Vector2(0.5,0.5))/Vector2(columns,ticket.scratch.mask_rows)*rect.size
	mat._pointer("scratch_scrub",0,"begin",point)
	mat._pointer("scratch_scrub",0,"move",point+Vector2(8,2))
	if sound.friction.stream!=sound.SCRATCH or not sound.current.pending.has(key) or not sound.return_delay.is_stopped():
		_fail("Scratching a real wallet print must drive the recording and suspend its untouched quote.")
		return false
	mat._action("scratch_all",0,false)
	if sound.target_gain!=0.0:
		_fail("Clearing the ticket must let the scratch texture fade before the result.")
		return false
	if sound.current.pending.has(key) or sound.current.held.get(key,-1)!=int(ticket.payout):
		_fail("Filing the wallet print must replace its quote with the revealed prize.")
		return false
	await create_timer(0.9).timeout
	mat._return_to_hand()
	mat.prepare_wrapper(bundle.vendor_key)
	await process_frame
	var grip: Vector2 = seal.grip_position()
	var width: float = seal._frame().size.x
	_button(seal,grip,true)
	await _stroke(seal,grip,Vector2.LEFT*width*0.24)
	if sound.friction.stream!=sound.SLEEVE or sound.target_gain<=0:
		_fail("The wallet bundle must play its sleeve as it slides.")
		return false
	_button(seal,grip+Vector2.LEFT*width*0.24,false)
	if sound.target_gain!=0:
		_fail("Releasing the sleeve must quiet the friction.")
		return false
	grip = seal.grip_position()
	_button(seal,grip,true)
	await _stroke(seal,grip,Vector2.LEFT*width*0.48)
	_button(seal,grip+Vector2.LEFT*width*0.48,false)
	if not mat.opening.complete or mat.opening.sealed_count!=2 or sound.return_voice.stream!=sound.RETURN_AHEAD:
		_fail("Opening the wallet bundle must reveal its two sealed packs and score their value.")
		return false
	mat.opening.rewards[0].pressed.emit()
	if not seal.visible or seal.bag.product!="pack":
		_fail("The wallet must put the selected inner pack on the same scratch mat.")
		return false
	mat._return_to_hand()
	mat.prepare_wrapper(box.vendor_key)
	await process_frame
	for distance: float in [0.17,0.51]:
		grip = seal.grip_position()
		var movement := Vector2.UP*float(seal._frame().size.y)*distance
		_button(seal,grip,true)
		await _stroke(seal,grip,movement)
		_button(seal,grip+movement,false)
	if not mat.opening.complete or mat.opening.sealed_count!=4:
		_fail("Peeling and lifting from the visible grips must open the booster.")
		return false
	mat.opening.rewards[0].pressed.emit()
	if not seal.visible or seal.bag.product!="pack":
		_fail("A pack taken out of the booster must be ready to tear.")
		return false
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if not evidence.is_empty() and recording: recording.save_to_wav(evidence.path_join("wallet-opening.wav"))
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	print("PASS wallet foil tear, scratching, prizes, sleeve release, lid lift, nested packs and return cues")
	mat.hide()
	app.queue_free()
	await process_frame
	return true


func _stroke(seal, start: Vector2, movement: Vector2) -> void:
	for i in range(1,17):
		await create_timer(0.018).timeout
		_drag(seal,start+movement*i/16.0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)


func _button(control: Control, point: Vector2, pressed: bool) -> void:
	_mouse_button(control.get_viewport(),control.get_global_transform_with_canvas()*point,pressed)


func _mouse_button(viewport: Viewport, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	viewport.push_input(event,true)


func _drag(control: Control, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = control.get_global_transform_with_canvas()*point
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	control.get_viewport().push_input(event,true)
