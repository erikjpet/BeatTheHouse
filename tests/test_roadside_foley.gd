extends SceneTree

const Audition := preload("res://scenes/roadside_foley.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if "--wallet" in OS.get_cmdline_user_args():
		if await _try_wallet(): quit(0)
		return
	var mat = Audition.instantiate()
	root.add_child(mat)
	await process_frame
	if not mat.get("sound"):
		_fail("The Roadside mat must start with its audio director.")
		return
	for bank: AudioStreamWAV in mat.sound.takes:
		if bank.format!=AudioStreamWAV.FORMAT_16_BITS or bank.stereo or bank.data.size()%6!=0:
			_fail("Each contact bank must import as three equal mono PCM takes.")
			return
	_select_product(mat,0)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	var seal = mat.seal
	var bounds: Rect2 = seal._frame()
	var seam_y: float = seal.tear.SEAM_Y
	var bus := AudioServer.get_bus_index(&"SFX")
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus,recorder)
	recorder.set_recording_active(true)
	_button(seal,bounds.position+bounds.size*Vector2(0.03,seam_y),true)
	for i in range(1,16):
		await create_timer(0.02).timeout
		_drag(seal,bounds.position+bounds.size*Vector2(0.03+0.41*i/15.0,seam_y))
	if seal.tear.progress<=0 or mat.sound.target_gain<=0 or mat.sound.friction.stream!=mat.sound.TEAR:
		_fail("An accepted tear must drive the foil texture (progress %.2f, gain %.3f, pointer %d)." % [seal.tear.progress,mat.sound.target_gain,seal.pointer])
		return
	_button(seal,bounds.position+bounds.size*seal.tear.tip,false)
	if mat.sound.target_gain!=0:
		_fail("A released grip must quiet the tear.")
		return
	await create_timer(0.24).timeout
	_button(seal,bounds.position+bounds.size*seal.tear.tip,true)
	for i in range(1,15):
		_drag(seal,bounds.position+bounds.size*Vector2(0.03+0.94*i/14.0,seam_y))
		await create_timer(0.013).timeout
	_button(seal,bounds.position+bounds.size*Vector2(0.97,seam_y),false)
	if mat.tickets.size()!=2 or mat.tickets[0].payout!=0 or mat.tickets[0].type_id!="two_fer":
		_fail("The common fixture must open onto a losing 2-fer.")
		return
	for ticket: Dictionary in mat.tickets:
		if ticket.foil:
			_fail("The audition uses two standard prints.")
			return
	await create_timer(4.7).timeout
	var board = mat.board
	if not board.visible:
		_fail("The contents must lead into the playable ticket.")
		return
	var panel: Rect2 = board.Regions.rect_for(board.ticket.scratch_regions[0],board.frame())
	var a := panel.get_center()-Vector2(16,0)
	var b := panel.get_center()+Vector2(16,0)
	_button(board,a,true)
	for i in range(1,12):
		await create_timer(0.023).timeout
		_drag(board,a.lerp(b,i/11.0))
	if mat.sound.target_gain<=0 or mat.sound.friction.stream!=mat.sound.SCRATCH:
		_fail("Fresh coating must drive the scratch texture.")
		return
	if not mat.value.pending.has(board.ticket.copy_id) or mat.value.held.has(board.ticket.copy_id):
		_fail("A scratched ticket must drop its untouched quote and keep its prize private.")
		return
	_drag(board,board.frame().position)
	_drag(board,board.frame().position+Vector2(8,2))
	if mat.sound.target_gain!=0:
		_fail("Bare paper must quiet friction.")
		return
	_button(board,board.frame().position+Vector2(8,2),false)
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	root.push_input(space,true)
	for i in 900:
		await create_timer(0.016).timeout
		if board.ticket.result_ready: break
	if not board.ticket.result_ready or board.ticket.payout!=0:
		_fail("Completing the real scratch mask must yield the blank.")
		return
	if not mat.value.pending.is_empty() or mat.value.total()!=mat.value.print_value(mat.tickets[1]):
		_fail("A blank must replace just its own value while retaining the other print.")
		return
	mat.back.pressed.emit()
	mat.opening.rewards[0].pressed.emit()
	if not board.ticket.result_ready or mat.value.held[board.ticket.copy_id]!=0:
		_fail("Revisiting a blank must preserve its scratched face and zero return.")
		return
	space.pressed = false
	root.push_input(space,true)
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if not evidence.is_empty() and recording:
		recording.save_to_wav(evidence.path_join("pack-and-scratch.wav"))
	if not evidence.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(evidence.path_join("finished-ticket.png"))
	mat.restart()
	if not seal.visible or seal.tear.progress!=0 or not mat.tickets.is_empty():
		_fail("Replay must restore an unopened common pack.")
		return
	recorder.set_recording_active(true)
	if not await _try_containers(mat): return
	recorder.set_recording_active(false)
	if not evidence.is_empty():
		recorder.get_recording().save_to_wav(evidence.path_join("sleeve-seal-and-lid.wav"))
	print("PASS Roadside foil, regrip, two standard prints, fresh and bare coating, blank, replay")
	print("PASS sleeve in both directions, separate peel and lid grips, nested contents and replay")
	var mix := AudioEffectRecord.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Master"),mix)
	mix.set_recording_active(true)
	if not await _try_finishes(mat): return
	mix.set_recording_active(false)
	if not evidence.is_empty():
		mix.get_recording().save_to_wav(evidence.path_join("foil-with-room-music.wav"))
	var master := AudioServer.get_bus_index(&"Master")
	AudioServer.remove_bus_effect(master,AudioServer.get_bus_effect_count(master)-1)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	mat.queue_free()
	await create_timer(0.25).timeout
	print("PASS room music, common and foil seams, visible foil prints, and distinct contact takes")
	if not await _try_wallet(): return
	quit(0)

func _try_wallet() -> bool:
	const Cargo := preload("res://scripts/core/sealed_container_carry.gd")
	var app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.start_foundation_run("PAID-PACK-FOLEY")
	app.user_settings.reduce_motion = true
	var bag := Cargo.Paper.metadata("pack","wallet-audio","Blue","roadside")
	bag.merge({"vendor_key":"wallet-audio","purchase_cash":123,"rng_seed":"wallet-audio",
		"bagdef_id":CollectionItemResolver.new().bag_item_definitions("","blue")[0].itemdef_id,"guaranteed_foil":true},true)
	app.run_state.narrative_flags[Cargo.CARGO] = {bag.vendor_key:bag}
	app.open_run_inventory()
	app.run_inventory_screen.scratch_requested.emit(false)
	var mat = app.ticket_desk.mat
	if mat == null or not mat.visible:
		_fail("Inventory must open the live wallet mat.")
		return false
	mat.prepare_wrapper(bag.vendor_key)
	await process_frame
	var seal = mat.seal
	var sound = mat.materials
	var frame: Rect2 = seal._frame()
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
	var key: String = mat.opening.rewards[0].print_data.key
	mat.opening.rewards[0].pressed.emit()
	var ticket: Dictionary = mat.mat.game_states.scratch_tickets.active_ticket
	var rect: Rect2 = mat.game.call("_ticket_scratch_rect",ticket)
	var cell: int = ticket.latex_mask.find(255)
	var columns := int(ticket.scratch.mask_columns)
	var point := rect.position+(Vector2(cell%columns,floori(float(cell)/columns))+Vector2(0.5,0.5))/Vector2(columns,ticket.scratch.mask_rows)*rect.size
	mat._pointer("scratch_scrub",0,"begin",point)
	mat._pointer("scratch_scrub",0,"move",point+Vector2(8,2))
	if sound.friction.stream!=sound.SCRATCH or not sound.current.pending.has(key):
		_fail("Scratching a real wallet print must drive the recording and suspend its untouched quote.")
		return false
	mat._pointer("scratch_scrub",0,"end",point+Vector2(8,2))
	mat._action("scratch_all",0,false)
	if sound.current.pending.has(key) or sound.current.held.get(key,-1)!=int(ticket.payout):
		_fail("Filing the wallet print must replace its quote with the revealed prize.")
		return false
	await create_timer(0.9).timeout
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	var evidence := OS.get_environment("BTH_QA_EVIDENCE_DIR")
	if not evidence.is_empty() and recording: recording.save_to_wav(evidence.path_join("wallet-opening.wav"))
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	print("PASS paid wallet pack, foil tear, return cue, scratch and prize")
	mat.hide()
	app.queue_free()
	await process_frame
	return true

func _select_product(mat, index: int) -> void:
	mat.picker.select(index)
	mat.picker.item_selected.emit(index)

func _stroke(seal, start: Vector2, movement: Vector2) -> void:
	for i in range(1,17):
		await create_timer(0.018).timeout
		_drag(seal,start+movement*i/16.0)

func _try_containers(mat) -> bool:
	var seal = mat.seal
	_select_product(mat,1)
	await process_frame
	for direction: int in [-1,1]:
		var start: Vector2 = seal.grip_position()
		var span: float = seal._frame().size.x
		_button(seal,start,true)
		await _stroke(seal,start,Vector2(direction*span*0.22,0))
		if seal.sleeve_side!=direction or seal.fraction<=0 or mat.sound.friction.stream!=mat.sound.SLEEVE:
			_fail("Sleeve motion must follow either end with paper friction.")
			return false
		var held: float = seal.fraction
		_button(seal,start+Vector2(direction*span*0.22,0),false)
		await create_timer(0.22).timeout
		if seal.fraction!=held or mat.sound.friction.playing:
			_fail("A paused sleeve must keep its position and fall quiet.")
			return false
		start = seal.grip_position()
		_button(seal,start,true)
		# Release after the clip clears and let the sleeve slide free.
		var finish := start+Vector2(direction*span*0.42,0)
		await _stroke(seal,start,finish-start)
		_button(seal,finish,false)
		await create_timer(0.30).timeout
		if mat.opening.product!="bundle" or mat.opening.sealed_count!=2 or mat.opening.rewards.size()!=3:
			_fail("A free sleeve must yield the two sealed packs and collectible (side %d, from %.2f to %.2f, %d packs)." % [direction,held,seal.fraction,mat.opening.sealed_count])
			return false
		mat.restart()
	_select_product(mat,2)
	await process_frame
	var grip: Vector2 = seal.grip_position()
	var height: float = seal._frame().size.y
	_button(seal,grip,true)
	await _stroke(seal,grip,Vector2.UP*height*0.085)
	if mat.sound.friction.stream!=mat.sound.ADHESIVE or mat.sound.target_gain<=0:
		_fail("Peeling the red seal must drive adhesive friction.")
		return false
	await _stroke(seal,grip+Vector2.UP*height*0.085,Vector2.UP*height*0.24)
	_button(seal,grip+Vector2.UP*height*0.325,false)
	await create_timer(0.35).timeout
	if seal.fraction!=seal.Wrapper.PEEL_END or mat.sound.friction.playing or not mat.child_packs.is_empty():
		_fail("Peeling alone must leave a closed, quiet booster.")
		return false
	grip = seal.grip_position()
	_button(seal,grip,true)
	await _stroke(seal,grip,Vector2.UP*height*0.21)
	if mat.sound.friction.stream!=mat.sound.HINGE or mat.sound.target_gain<=0:
		_fail("The moving lid must drive its own hinge rub.")
		return false
	await _stroke(seal,grip+Vector2.UP*height*0.21,Vector2.UP*height*0.34)
	_button(seal,grip+Vector2.UP*height*0.55,false)
	if mat.opening.product!="booster" or mat.opening.sealed_count!=4 or mat.opening.rewards.size()!=5:
		_fail("The lifted lid must yield four sealed packs and one collectible.")
		return false
	mat.opening.finish()
	await create_timer(0.85).timeout
	if not mat.opening.complete:
		_fail("The booster contents sheet must settle.")
		return false
	var inner = mat.opening.rewards[0]
	var inner_point: Vector2 = inner.get_global_transform_with_canvas()*inner.art_rect().get_center()
	var viewport: Viewport = inner.get_viewport()
	_mouse_button(viewport,inner_point,true)
	_mouse_button(viewport,inner_point,false)
	if not seal.visible or seal.bag.product!="pack" or not seal.bag.has("source_bag_instance_id"):
		_fail("Choosing a child must put that actual inner pack on the mat.")
		return false
	var child_key: String = mat.Paper.wrapper_key(seal.bag)
	var box_cost: int = mat.value.paid
	var siblings: int = mat.value.total()-int(mat.value.held[child_key])
	mat.reduced = true
	mat._open()
	var child_total: int = siblings+mat.value.print_value(mat.tickets[0])+mat.value.print_value(mat.tickets[1])
	mat.back.pressed.emit()
	if mat.value.paid!=box_cost or mat.value.total()!=child_total or mat.value.held.has(child_key):
		_fail("The original box cost must carry through and its inner pack must be replaced once.")
		return false
	mat.reduced = false
	mat.restart()
	if not seal.visible or seal.bag.product!="booster" or seal.fraction!=0:
		_fail("Replay must restore the selected box and its paper seal.")
		return false
	return true

func _try_finishes(mat) -> bool:
	var sound = mat.sound
	# The container check has consumed part of the landing bank. Begin at a
	# refill boundary and keep its previous take to exercise the crossover.
	sound.remaining[sound.LAND].clear()
	var prior := int(sound.last_take.get(sound.LAND,-1))
	var round_takes := []
	for i in 6:
		sound._next_take(sound.LAND)
		var take: int = sound.last_take[sound.LAND]
		if take==prior or take in round_takes:
			_fail("Contact takes must cycle without adjacent repeats, including on refill.")
			return false
		prior = take
		round_takes.append(take)
		if round_takes.size()==3: round_takes.clear()
	if not mat.room.playing or mat.room.bus!=&"Music":
		_fail("The standalone mat must play the room theme through Music.")
		return false
	for preset: int in [0,5,3,4]:
		_select_product(mat,preset)
		await create_timer(0.34).timeout
		var count := preset-2 if preset in [3,4] else 0
		var seal = mat.seal
		var rect: Rect2 = seal._frame()
		var start := rect.position+rect.size*Vector2(0.03,seal.tear.SEAM_Y)
		var half := Vector2(rect.size.x*0.41,0)
		_button(seal,start,true)
		await _stroke(seal,start,half)
		if seal.quality!=count or sound.sheen.playing!=(count>0):
			_fail("Only real foil contents should colour the moving wrapper.")
			return false
		if count>0 and sound.sheen.stream!=(sound.FOIL_EDGE if count==1 else sound.FOIL_PAIR_EDGE):
			_fail("One and two foils must select their own harmonic texture.")
			return false
		_button(seal,start+half,false)
		await create_timer(0.30).timeout
		if sound.sheen.playing:
			_fail("The foil layer must fall quiet at rest.")
			return false
		_button(seal,start,true)
		await _stroke(seal,start,Vector2(rect.size.x*0.95,0))
		_button(seal,start+Vector2(rect.size.x*0.95,0),false)
		for frame in 85:
			if mat.opening.complete: break
			await create_timer(0.08).timeout
		if not mat.opening.complete or mat.heard_finishes.size()!=count:
			_fail("Each visible foil print must sound once and each ordinary print must stay unmarked.")
			return false
		for i in mat.tickets.size():
			if mat.tickets[i].foil!=mat.heard_finishes.has(i):
				_fail("The finish cue must match the ticket whose face is up.")
				return false
		var expected: int = mat.value.print_value(mat.tickets[0])+mat.value.print_value(mat.tickets[1])
		var net: int = expected-mat.value.paid
		var cue: AudioStream = sound.RETURN_AHEAD if net>0 else (sound.RETURN_BEHIND if net<0 else sound.RETURN_EVEN)
		if mat.value.paid<=0 or mat.value.total()!=expected or sound.return_voice.stream!=cue:
			_fail("The heard return must use the same signed dollars as the shown return.")
			return false
		if (preset==5 and net!=0) or (preset==0 and net>=0) or (preset==3 and net<=0):
			_fail("The comparison must demonstrate below cost, break-even and above cost.")
			return false
		print("PULL MIX · ",count," foil · paid ",mat.value.paid," · value ",expected," · net ",net)
		await create_timer(1.0).timeout
	# Reduce Motion presents a single sheet. Its simultaneous double foil reveal
	# should get one accent instead of two overlapping strikes.
	mat.reduced = true
	sound.muted = true
	_select_product(mat,4)
	mat._open()
	if mat.heard_finishes.size()!=1:
		_fail("An instant sheet should consolidate foil finishes into one audible cue.")
		return false
	sound.muted = false
	mat.music_button.set_pressed_no_signal(false)
	mat._toggle_music()
	await create_timer(0.25).timeout
	if mat.room.volume_linear>0.001 or sound.muted:
		_fail("The room toggle must leave the material voices available.")
		return false
	return true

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
