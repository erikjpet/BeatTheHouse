extends VBoxContainer

const Paper := preload("res://scripts/core/scratch_ticket_collection.gd")
const Seal := preload("res://scripts/ui/scratch_wrapper_seal.gd")
const Opening := preload("res://scripts/ui/scratch_product_opening.gd")
const Board := preload("res://scripts/ui/roadside_scratch_audition.gd")
const MaterialAudio := preload("res://scripts/ui/roadside_material_audio.gd")
const MatStyle := preload("res://scripts/ui/scratch_mat_style.gd")
const ROOM_THEME := preload("res://assets/audio/roadside_foley/gas_station_room.wav")
# This ordinary unguaranteed collation rolls a blank 2-fer first, then Mile Marker.
const PACK := {"product":"pack","series":"roadside","edition":"Blue","display_name":"Roadside Lottery",
	"collation":2,"rng_seed":"foley","opening_seed":"foley/11","instance_id":8}

var sound := MaterialAudio.new()
var seal := Seal.new()
var opening := Opening.new()
var scroll := ScrollContainer.new()
var board := Board.new()
var stage := TextureRect.new()
var heading := Label.new()
var picker := OptionButton.new()
var resolver := CollectionItemResolver.new()
var value := preload("res://scripts/ui/roadside_opening_value.gd").new()
var balance := Label.new()
var back := Button.new()
var original: Dictionary
var results := {}
var scratched := {}
var revealed := {}
var restoring := false
var same_pack_ask := 0
var status := Label.new()
var sound_button := Button.new()
var room: AudioStreamPlayer
var music_button: Button
var music_fade: Tween
var shorten := Button.new()
var replay := Button.new()
var close := Button.new()
var prompt := Label.new()
var slip := Timer.new()
var tickets: Array = []
var child_packs: Array = []
var reduced := false
var last_move_usec := 0
var first_tooth := true
var heard_finishes := {}

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#222923"))

func _ready() -> void:
	add_child(sound)
	add_theme_constant_override("separation",0)
	var header := _row()
	heading.text = "Scratch mat"
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size",22)
	header.add_child(heading)
	MatStyle.button(picker)
	picker.accessibility_name = "Package to open"
	for kind: String in ["pack","bundle","booster"]:
		picker.add_item(Paper.PRODUCTS[kind].name)
		picker.set_item_metadata(picker.item_count-1,kind)
	for count in [1,2]:
		picker.add_item("Single foil pack" if count==1 else "Double foil pack")
		picker.set_item_metadata(picker.item_count-1,"foil_%d" % count)
	picker.add_item("Break-even pack")
	picker.set_item_metadata(picker.item_count-1,"even")
	picker.select(3)
	picker.item_selected.connect(func(_index: int): restart())
	header.add_child(picker)
	_button(header,sound_button,"Effects on",_mute)
	# In Developer settings the actual room already has a live music transport.
	if get_window()==get_tree().root:
		room = AudioStreamPlayer.new()
		music_button = Button.new()
		var theme_stream: AudioStreamWAV = ROOM_THEME
		theme_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		theme_stream.loop_end = roundi(theme_stream.get_length()*theme_stream.mix_rate)
		room.bus = &"Music"
		room.stream = theme_stream
		room.volume_db = -60
		add_child(room)
		# A headless export check has no room transport to wind down.
		if DisplayServer.get_name()!="headless": room.play()
		_button(header,music_button,"Music on",_toggle_music)
		music_button.toggle_mode = true
		music_button.set_pressed_no_signal(true)
		_set_music_level(true)
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(_close_mat,CONNECT_ONE_SHOT)
	_button(header,replay,"Replay pack",restart)
	_button(header,close,"Close",func(): get_window().close_requested.emit())
	close.visible = get_window()!=get_tree().root
	stage.texture = Seal.Wrapper.ItemArt.STOCK.counter
	stage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage.clip_contents = true
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(stage)
	for layer: Control in [seal,scroll,board]:
		stage.add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(prompt)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.set_anchor_and_offset(SIDE_LEFT,0.075,0)
	prompt.set_anchor_and_offset(SIDE_TOP,0.40,0)
	prompt.add_theme_color_override("font_color",Color("#ecd4a5"))
	prompt.add_theme_font_size_override("font_size",17)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opening.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opening.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(opening)
	var ledger_row := _row()
	balance.add_theme_font_size_override("font_size",16)
	balance.add_theme_color_override("font_color",Color("#ead6a9"))
	balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balance.tooltip_text = "Estimated run-dollar return includes market values for untouched tickets and sealed packs, plus revealed prizes. The bonus collectible carries no cash sale price."
	balance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_row.add_child(balance)
	var footer := _row()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",16)
	footer.add_child(status)
	_button(footer,back,"Back to pulls",_go_back)
	_button(footer,shorten,"Go to ticket",opening.finish)
	seal.confirm_exposure = func():
		if value.held.erase(Paper.wrapper_key(seal.bag)): _update_balance("Opening inner pack")
		return true
	seal.foil_advanced.connect(_tear)
	seal.wrapper_advanced.connect(_wrapper_moved)
	seal.grip_released.connect(sound.lift)
	seal.seal_broken.connect(_open)
	seal.instructions_changed.connect(_show_grip_hint)
	seal.put_back.connect(restart)
	opening.sound.connect(_pull_sound)
	opening.opened.connect(_show_contents)
	opening.selected.connect(_choose_pull)
	opening.pack_gripped.connect(func(key: String, pointer: int, window_point: Vector2, uv: Vector2):
		_choose_pull(key)
		if seal.visible: seal.grip_from_display(pointer,window_point,uv))
	board.rubbed.connect(func(speed: float, coverage: float):
		if not value.pending.has(board.ticket.copy_id):
			sound.cancel_return()
			value.start_scratch(board.ticket.copy_id)
			_update_balance()
		sound.stroke(sound.SCRATCH,speed,coverage))
	board.lifted.connect(sound.lift)
	board.cleared.connect(func(): sound.tap(sound.FLECK,-13.0))
	board.finished.connect(func():
		var amount := int(board.ticket.payout)
		status.text = "No prize · $0" if amount==0 else "Printed prize · $%d" % amount
		value.finish_scratch(board.ticket)
		_update_balance()
		if value.pending.is_empty(): sound.play_return(value.total()-value.paid,0.15)
		back.grab_focus())
	slip.one_shot = true
	slip.wait_time = 0.07
	add_child(slip)
	slip.timeout.connect(func(): sound.tap(sound.SLIP,-7.5))
	get_window().focus_exited.connect(_lost_focus)
	restart()

func _row() -> HBoxContainer:
	var margin := MarginContainer.new()
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,18)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,8)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	margin.add_child(row)
	return row

func _button(row: HBoxContainer, button: Button, caption: String, action: Callable) -> void:
	button.text = caption
	MatStyle.button(button)
	button.pressed.connect(action)
	row.add_child(button)

func restart() -> void:
	value.reset()
	original = {}
	results.clear()
	scratched.clear()
	var kind := str(picker.get_selected_metadata())
	if kind.begins_with("foil_") or kind=="even":
		var sample := PACK.duplicate()
		# Real independent finish draws. Replay repeats the paper, not the sound takes.
		sample.opening_seed = "roadside/mix/97" if kind=="foil_1" else "roadside/mix/79"
		if kind=="even":
			sample.opening_seed = "roadside/return/1"
			sample.rng_seed = sample.opening_seed
		replay.text = "Replay pack"
		_prepare(sample)
		return
	replay.text = "Replay box" if kind=="booster" else "Replay "+kind
	if kind=="pack":
		_prepare(PACK)
		return
	var wrapper := Paper.metadata(kind,"foley/"+kind,"Blue","roadside")
	var blue_bags := resolver.bag_item_definitions("","blue")
	wrapper.merge({"rng_seed":"foley/"+kind,"instance_id":9 if kind=="bundle" else 10,
		"bagdef_id":blue_bags[0].itemdef_id})
	_prepare(wrapper)

func _prepare(wrapper: Dictionary) -> void:
	wrapper = wrapper.duplicate()
	if not wrapper.has("bagdef_id"):
		wrapper.bagdef_id = resolver.bag_item_definitions("","blue")[0].itemdef_id
	if original.is_empty():
		original = wrapper
		value.paid = value.ask(wrapper,resolver)
	var ordinary := wrapper.duplicate()
	ordinary.product = "pack"
	ordinary.guaranteed_foil = false
	same_pack_ask = value.ask(ordinary,resolver)
	slip.stop()
	sound.silence()
	opening.clear()
	scroll.hide()
	board.hide()
	shorten.hide()
	back.hide()
	tickets = []
	child_packs = []
	heard_finishes.clear()
	revealed.clear()
	first_tooth = true
	last_move_usec = 0
	heading.text = "Roadside Lottery"
	seal.show()
	seal.prepare(wrapper,reduced)
	_update_balance()
	var key := Paper.wrapper_key(wrapper)
	if results.has(key):
		restoring = true
		_present_result(wrapper,results[key],true)
		restoring = false
		return
	prompt.text = "%s\n%s edition\n%s" % [Paper.PRODUCTS[wrapper.product].name,wrapper.edition,
		str(Paper.PRODUCTS[wrapper.product].contents).replace(" + ","\n+ ").replace(" · ","\n")]
	prompt.show()
	_show_grip_hint()
	seal.grab_focus()

func _show_grip_hint() -> void:
	match seal.style.seam:
		"bundle": status.text = "Grip the black sleeve and slide it left or right. You can also use ← or →."
		"booster":
			status.text = "Peel the red seal upward, or press ↑." if seal.fraction<Seal.Wrapper.PEEL_END else "Grip the front rim and lift the lid, or press ↑."
		_: status.text = "Keep pulling across to open, or press Enter." if seal.tear.has_cut else "Tear across from either top corner, or use ←, → or Enter."

func _speed(distance: float) -> float:
	var now := Time.get_ticks_usec()
	var delta := clampf((now-last_move_usec)*0.000001,0.006,0.07)
	last_move_usec = now
	return distance/delta/2.0

func _tear(distance: float) -> void:
	if first_tooth:
		sound.tap(sound.TOOTH,-6.0)
		first_tooth = false
	sound.stroke(sound.TEAR,_speed(distance),1.0,-8.5,seal.quality)

func _wrapper_moved(previous: float, current: float) -> void:
	var distance := absf(current-previous)
	var peel_end := Seal.Wrapper.PEEL_END
	if seal.style.seam=="bundle":
		sound.stroke(sound.SLEEVE,_speed(distance),lerpf(1.0,0.25,current),-10.0,seal.quality)
	elif previous<peel_end:
		sound.stroke(sound.ADHESIVE,_speed(distance/peel_end),1.0,-9.5)
		if current>=peel_end:
			sound.lift()
			sound.tap(sound.TAB_FREE,-9.0)
			last_move_usec = 0
	else:
		var lift := (current-peel_end)/(1.0-peel_end)
		sound.stroke(sound.HINGE,_speed(distance/(1.0-peel_end)),0.42+0.58*sin(PI*lift),-12.0,seal.quality)

func _open() -> void:
	var wrapper := seal.bag
	var result: Dictionary
	sound.lift()
	value.held.erase(Paper.wrapper_key(wrapper))
	if seal.quality>0: sound.tap(sound.FOIL_BAND,-13.0)
	if wrapper.product=="pack":
		sound.tap(sound.RELEASE,-9.0)
		tickets = Paper.mint_pack(wrapper)
		result = {"tickets":tickets}
		status.text = "Drawing the two tickets out of the wrapper."
		shorten.text = "Go to ticket" if picker.get_selected_metadata()=="pack" else "Show tickets"
		slip.start()
	else:
		if wrapper.product=="bundle": sound.tap(sound.SLEEVE_FREE,-10.5)
		else: sound.tap(sound.LID_STOP,-8.5)
		result = Paper.roll_contents(wrapper,resolver,RngStream.new())
		child_packs = result.packs
		result.run_item = resolver.resolve_run_item(result.item)
		status.text = "%d sealed packs and a collectible." % child_packs.size()
		shorten.text = "Show contents"
	results[Paper.wrapper_key(wrapper)] = result
	_present_result(wrapper,result,reduced)

func _present_result(wrapper: Dictionary, result: Dictionary, instant: bool) -> void:
	tickets = result.get("tickets",[])
	child_packs = result.get("packs",[])
	seal.hide()
	prompt.hide()
	scroll.show()
	shorten.show()
	opening.present(wrapper,result,false,instant,seal.tear,seal.sleeve_side,seal.quality)
	if not opening.complete: shorten.grab_focus()

func _pull_sound(_cue: String, receipt: String) -> void:
	if opening.current<0 or opening.current>=opening.rewards.size() or opening.elapsed<opening.skip_target:
		return
	if receipt.begins_with(opening.receipt+"/pull/"):
		_reveal_value(opening.current)
		if child_packs.is_empty():
			sound.tap(sound.LAND,-12.0)
			if not tickets[opening.current].get("foil",false) and value.print_value(tickets[opening.current])>=same_pack_ask:
				sound.tap(sound.FOIL_PRINT,-7.5)
		else:
			sound.tap(sound.LAND,-11.0 if opening.current==child_packs.size() else -14.0)
	elif receipt.begins_with(opening.receipt+"/stamp/"):
		_sound_finish(opening.current)

func _sound_finish(index: int) -> bool:
	if heard_finishes.has(index): return false
	var print_data: Dictionary = opening.rewards[index].print_data
	if print_data.get("foil",false):
		sound.tap(sound.FOIL_PRINT,-7.5)
	elif print_data.get("guaranteed_foil",false):
		sound.tap(sound.FOIL_BAND,-13.0)
	else: return false
	heard_finishes[index] = true
	return true

func _show_contents() -> void:
	shorten.hide()
	# Skip and Reduce Motion bring several prints into view together. Give that
	# single reveal one finish cue, even if several foil prints are on the sheet.
	if not restoring:
		var special := false
		var good_print := false
		for i in opening.rewards.size():
			if not revealed.has(i) and i<tickets.size() and value.print_value(tickets[i])>=same_pack_ask:
				good_print = true
			_reveal_value(i)
			if not special: special = _sound_finish(i)
		if good_print and not special: sound.tap(sound.FOIL_PRINT,-7.5)
		if value.pending.is_empty(): sound.play_return(value.total()-value.paid,0.68 if special or good_print else 0.18)
	for tile in opening.rewards:
		var data: Dictionary = tile.print_data
		var key := str(data.key)
		if results.has(key):
			data.detail = "Opened · View pulls"
		elif value.pending.has(key):
			data.condition = "Scratched"
			data.detail = "Partly scratched · Prize pending"
		elif scratched.has(key) and scratched[key].result_ready:
			data.condition = "Scratched"
			data.detail = "Scratched · $%d prize" % value.held[key]
		elif not key.is_empty() and value.held.has(key):
			data.detail += " · $%d market" % value.held[key]
		tile.accessibility_name = "%s, %s" % [data.title,data.detail]
		tile.tooltip_text = tile.accessibility_name
		tile.queue_redraw()
	_update_balance()
	if picker.get_selected_metadata()=="pack" and not restoring:
		_show_ticket(tickets[0])
		return
	status.text = "Choose a pack, or inspect the collectible." if not child_packs.is_empty() else "Choose a ticket to inspect or scratch."
	back.text = "Back to "+str(Paper.PRODUCTS[original.product].name).to_lower()
	back.visible = Paper.wrapper_key(seal.bag)!=Paper.wrapper_key(original)
	if not opening.rewards.is_empty(): opening.rewards[0].grab_focus()

func _choose_pull(key: String) -> void:
	for child: Dictionary in child_packs:
		if str(child.vendor_key)==key:
			_prepare(child)
			return
	for ticket: Dictionary in tickets:
		if str(ticket.copy_id)==key:
			sound.tap(sound.SLIP,-12.0)
			_show_ticket(ticket)
			return

func _show_ticket(ticket: Dictionary) -> void:
	scroll.hide()
	heading.text = "%s  /  %s #%03d" % [ticket.display_name,ticket.edition,ticket.serial]
	if ticket.get("foil",false): heading.text += " · Foil"
	status.text = "Rub the coated panels. With a keyboard, hold Space to scratch."
	var key := str(ticket.copy_id)
	board.present(scratched.get(key,ticket),reduced,scratched.has(key))
	if board.ticket.result_ready: status.text = "Printed prize · $%d" % int(board.ticket.payout)
	back.text = "Back to pulls"
	back.show()

func _go_back() -> void:
	if board.visible:
		scratched[board.ticket.copy_id] = board.ticket.duplicate(true)
		_prepare(seal.bag)
	else:
		_prepare(original)

func _reveal_value(index: int) -> void:
	if revealed.has(index): return
	revealed[index] = true
	var reward: Dictionary = opening.rewards[index].print_data
	var amount := 0
	if not tickets.is_empty():
		amount = value.print_value(tickets[index])
	elif index<child_packs.size():
		amount = value.sealed_value(child_packs[index],resolver)
	# The bonus collectible has no run cash sale price.
	value.held[reward.key] = amount
	_update_balance("%s · $%d" % [reward.title,amount] if not str(reward.key).is_empty() else "Collectible · no cash sale")

func _update_balance(pull := "") -> void:
	balance.text = "Pack cost $%d" % value.paid if original.get("product","pack")=="pack" else "Purchase cost $%d" % value.paid
	if value.held.is_empty() and value.pending.is_empty() and pull.is_empty(): return
	balance.text += ("   ·   Revealed value $%d" if not pull.is_empty() else "   ·   Est. return $%d") % value.total()
	if not value.pending.is_empty(): balance.text += "   ·   Scratch prize pending"
	elif not pull.is_empty(): balance.text += "   ·   "+pull
	else: balance.text += "   ·   "+value.balance_text()

func _lost_focus() -> void:
	seal.release_grip()
	board.release()
	slip.stop()
	sound.silence()

func _mute() -> void:
	sound.muted = not sound.muted
	sound.silence()
	sound_button.text = "Effects off" if sound.muted else "Effects on"
	if board.visible: board.grab_focus()
	elif seal.visible: seal.grab_focus()

func _toggle_music() -> void:
	_set_music_level(music_button.button_pressed)
	music_button.text = "Music on" if music_button.button_pressed else "Music off"
	if board.visible: board.grab_focus()
	elif seal.visible: seal.grab_focus()

func _set_music_level(enabled: bool) -> void:
	if music_fade: music_fade.kill()
	music_fade = create_tween()
	music_fade.tween_property(room,"volume_linear",db_to_linear(-17.5) if enabled else 0.0,0.18)

func _close_mat() -> void:
	hide()
	_set_music_level(false)
	sound.muted = true
	sound.silence()
	await music_fade.finished
	room.stop()
	# Give the audio thread a mix block to release the looping voice before quit.
	await get_tree().create_timer(0.10).timeout
	get_tree().quit()

func _exit_tree() -> void:
	if is_instance_valid(room): room.stop()
	if is_instance_valid(sound): sound.silence()
