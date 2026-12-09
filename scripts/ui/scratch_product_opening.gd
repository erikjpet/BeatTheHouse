extends Control

signal opened
signal selected(key: String)
signal pack_gripped(key: String, pointer: int, window_point: Vector2, uv: Vector2)
signal beat_changed
signal sound(cue: String, receipt: String)

const PackFace := preload("res://scripts/ui/scratch_pack_face.gd")
const Reward := preload("res://scripts/ui/scratch_opening_reward.gd")
const Travel := preload("res://scripts/ui/scratch_mat_motion.gd")
const Stage := preload("res://scripts/ui/scratch_opening_stage.gd")
const Styles := preload("res://scripts/ui/scratch_package_styles.gd")
const SPREAD_SECONDS := 0.45

var face := PackFace.new()
var wrapper_clip := Control.new()
var tear: PackFace.Tear
var sleeve_side := 0
var quality := 0
var product := ""
var series := ""
var wrapper: Dictionary
var still := false
var style: Styles.Profile
var accent := Color.WHITE
var rewards: Array[Reward] = []
var starts: Array[float] = []
var sealed_count := 0
var receipt := ""
var summary_time := 0.0
var flap_time := -1.0
var elapsed := 0.0
var progress := 0.0
var current := -1
var review := -1
var phase := 0.0
var last_sounded := -1
var last_stamped := -1
var complete := false
var review_motion: Tween
var review_mix := 0.0
var motion: Tween
var skip_target := -1.0
var drawn_ticket := ""
var drawn_ticket_rect := Rect2()
var holding_pull := false
var down_msec := 0
var click := preload("res://scripts/ui/table_click.gd").new()


func _ready() -> void:
	wrapper_clip.mouse_filter = MOUSE_FILTER_IGNORE
	wrapper_clip.clip_contents = true
	add_child(wrapper_clip)
	wrapper_clip.add_child(face)
	face.hide()
	resized.connect(_layout)
	accessibility_name = "Pack opening"


func present(bag: Dictionary, result: Dictionary, home: bool, reduce_motion: bool, cut: PackFace.Tear, side: int, foils: int) -> void:
	clear()
	tear = cut
	sleeve_side = side
	quality = foils
	wrapper = bag
	still = reduce_motion
	product = bag.product
	series = bag.get("series","")
	style = Styles.resolve(product,series)
	accent = style.accent.lerp(Reward.Art.Series.tint(bag),0.38)
	receipt = str(bag.get("vendor_key",bag.get("instance_id",product)))
	for ticket: Dictionary in result.get("tickets",[]):
		var detail := "%s #%03d" % [Styles.Paper.Edition.of(ticket),ticket.get("serial",0)]
		if ticket.get("foil",false): detail += " · Foil"
		if ticket.get("misprint",false): detail += " · Double-struck"
		_add_reward({"key":str(ticket.copy_id),"type_id":ticket.type_id,"title":ticket.display_name,
			"condition":"Untouched","edition":Styles.Paper.Edition.of(ticket),"foil":ticket.get("foil",false),"misprint":ticket.get("misprint",false),"detail":detail})
	for pack: Dictionary in result.get("packs",[]):
		var guaranteed := bool(pack.get("guaranteed_foil",false))
		var kind := str(pack.get("product","pack"))
		var detail := "Guaranteed foil" if guaranteed else str(pack.get("contents","Sealed"))
		var edition := Styles.Paper.Edition.of(pack)
		if not edition.is_empty(): detail = "%s · %s" % [edition,detail]
		var name := str(Styles.Paper.PRODUCTS.get(kind,{}).get("name",pack.display_name))
		if pack.get("series",series)!=series: name = "%s · %s" % [Reward.Art.Series.name_of(pack.series),name]
		_add_reward({"key":str(pack.instance_id) if home else str(pack.vendor_key),"box":true,
			"product":pack.get("product","pack"),"series":pack.get("series",series),
			"title":name,"detail":detail,"edition":edition,"inner_pack":true,"guaranteed_foil":guaranteed})
		sealed_count += 1
	var gear: Dictionary = result.get("run_item",{})
	if not gear.is_empty():
		var meta: Dictionary = gear.meta_collection
		var path := "res://assets/art/items/%s.png" % gear.icon_key
		var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
		_add_reward({"key":"","title":result.definition.display_name,"tier":meta.tier,"icon":texture,
			"detail":"%s · %s" % [str(meta.tier).capitalize(),str(meta.condition_band).capitalize()]})
	summary_time = style.seal_seconds
	for tile in rewards:
		starts.append(summary_time)
		summary_time += style.pull_seconds + (style.special_hold if tile.featured() else 0.0)
	if product == "bundle" and sealed_count < rewards.size() and rewards[sealed_count].print_data.has("icon"):
		flap_time = lerpf(starts[sealed_count], summary_time, Stage.Envelope.FLAP_READY)
	sound.emit(style.seal_cue,receipt+"/seal")
	if reduce_motion and flap_time >= 0: _wait_at_flap()
	elif reduce_motion or rewards.is_empty(): _settle_sheet()
	else: _play_from(0.0)


func _add_reward(data: Dictionary) -> void:
	var tile := Reward.new()
	var index := rewards.size()
	tile.setup(data,accent,index,still)
	tile.hide()
	add_child(tile)
	rewards.append(tile)
	tile.pressed.connect(_choose.bind(index))
	if data.get("product","")=="pack": tile.gui_input.connect(_grip_pack.bind(tile))


func _grip_pack(event: InputEvent, tile: Reward) -> void:
	if not complete or review>=0 or event.device==InputEvent.DEVICE_ID_EMULATION: return
	var pointer: int
	if event is InputEventScreenTouch and event.pressed and not event.canceled: pointer = event.index
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled: pointer = -1
	else: return
	var art := tile.art_rect()
	if not art.has_point(event.position): return
	tile.accept_event()
	pack_gripped.emit(tile.print_data.key,pointer,tile.get_global_transform()*event.position,(event.position-art.position)/art.size)


func current_ticket() -> String:
	if product != "pack" or current < 0 or current >= rewards.size(): return ""
	return str(rewards[current].print_data.key)


func can_scratch(key: String) -> bool:
	if product != "pack" or key.is_empty(): return false
	for i in mini(current + 1, rewards.size()):
		if rewards[i].print_data.key == key: return true
	return false


func _ticket_at(point: Vector2) -> String:
	if product != "pack" or current < 0 or current >= rewards.size(): return ""
	if drawn_ticket == current_ticket() and drawn_ticket_rect.has_point(point): return drawn_ticket
	for i in current:
		var slot := Stage.rail_center(_extent(),i,rewards.size(),current)
		if rewards[i].thumbnail(slot).grow(4).has_point(point): return str(rewards[i].print_data.key)
	return ""


func placements() -> Dictionary:
	var result := {}
	if not drawn_ticket.is_empty() and drawn_ticket == current_ticket() and drawn_ticket_rect.has_area():
		result[drawn_ticket] = {"item":rewards[current].print_data,"pose":Travel.print_pose(get_global_transform(),drawn_ticket_rect)}
	var view := (get_parent() as Control).get_global_rect()
	for tile in rewards:
		if not tile.visible or not view.intersects(tile.get_global_transform()*tile.art_rect()): continue
		var key := str(tile.print_data.key)
		if key.is_empty(): key = "@collectible"
		result[key] = {"item":tile.print_data,"pose":Travel.print_pose(tile.get_global_transform(),tile.art_rect())}
	return result


func _choose(index: int) -> void:
	if not complete and not can_scratch(str(rewards[index].print_data.key)): return
	if review >= 0:
		close_review()
		return
	var key := str(rewards[index].print_data.key)
	if not key.is_empty():
		selected.emit(key)
	else:
		review = index
		_inspect_to(1.0)
		beat_changed.emit()


func close_review() -> void:
	if review < 0: return
	rewards[review].grab_focus()
	review = -1
	_inspect_to(0.0)
	beat_changed.emit()


func _inspect_to(value: float) -> void:
	if review_motion: review_motion.kill()
	if still:
		_review_progress(value)
	else:
		review_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		review_motion.tween_method(_review_progress,review_mix,value,Travel.TRAVEL)
		_layout()


func _review_progress(value: float) -> void:
	review_mix = value
	_layout()


func clear() -> void:
	mouse_default_cursor_shape = CURSOR_ARROW
	if review_motion: review_motion.kill()
	review_motion = null
	review_mix = 0.0
	face.hide()
	tear = null
	if motion: motion.kill()
	motion = null
	holding_pull = false
	drawn_ticket = ""
	drawn_ticket_rect = Rect2()
	click.reset()
	for tile in rewards:
		remove_child(tile)
		tile.queue_free()
	rewards.clear()
	starts.clear()
	wrapper = {}
	product = ""
	texture_filter = TEXTURE_FILTER_PARENT_NODE
	progress = 0.0
	elapsed = 0.0
	current = -1
	review = -1
	phase = 0.0
	sealed_count = 0
	last_sounded = -1
	last_stamped = -1
	flap_time = -1.0
	skip_target = -1.0
	complete = false
	custom_minimum_size.y = 0.0


func _play_from(time: float, hurry_until := -1.0) -> void:
	if motion: motion.kill()
	holding_pull = false
	var end := flap_time if flap_time >= 0 else summary_time + SPREAD_SECONDS
	hurry_until = minf(hurry_until, end)
	skip_target = hurry_until
	_advance(time)
	motion = create_tween()
	if hurry_until > time:
		# Accelerate the existing extraction and filing path from its current pose.
		var seconds := minf(hurry_until-time,0.22 if hurry_until < end else 0.58)
		motion.tween_method(_advance,time,hurry_until,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		time = hurry_until
	if end > time:
		motion.tween_method(_advance,time,end,end-time)
	motion.tween_callback(_wait_at_flap if flap_time >= 0 else _settle_sheet)


func flap_ready() -> bool:
	return flap_time >= 0 and is_equal_approx(elapsed, flap_time)


func _wait_at_flap() -> void:
	motion = null
	_advance(flap_time)
	beat_changed.emit()


func next_pull() -> void:
	if complete or product.is_empty(): return
	if flap_ready():
		flap_time = -1.0
		mouse_default_cursor_shape = CURSOR_ARROW
		if still: _settle_sheet()
		else:
			_play_from(elapsed)
			beat_changed.emit()
		return
	if flap_time >= 0 and current == sealed_count:
		if skip_target < flap_time: _play_from(elapsed, flap_time)
		return
	var next := current+1
	if next>=rewards.size():
		finish()
	elif starts[next] > skip_target or (motion and not motion.is_running()):
		_play_from(elapsed,starts[next])


func finish() -> void:
	if complete or product.is_empty(): return
	flap_time = -1.0
	if still:
		_settle_sheet()
		return
	var end := summary_time+SPREAD_SECONDS
	if skip_target < end: _play_from(elapsed,end)


func _settle_sheet() -> void:
	if complete or product.is_empty(): return
	if motion: motion.kill()
	motion = null
	complete = true
	mouse_default_cursor_shape = CURSOR_ARROW
	texture_filter = TEXTURE_FILTER_PARENT_NODE
	holding_pull = false
	current = rewards.size()
	progress = 1.0
	_layout()
	opened.emit()


func _advance(time: float) -> void:
	elapsed = time
	progress = time/(summary_time+SPREAD_SECONDS)
	var prior := current
	while current+1<starts.size() and time>=starts[current+1]:
		current += 1
	if time>=summary_time:
		current = rewards.size()
	if current>=0 and current<rewards.size():
		var next := starts[current+1] if current+1<starts.size() else summary_time
		phase = clampf((time-starts[current])/(next-starts[current]),0,1)
		var envelope_item := product == "bundle" and rewards[current].print_data.has("icon")
		var sound_at := Stage.Envelope.FLAP_READY + 0.02 if envelope_item else 0.22
		if not still and last_sounded!=current and phase>=sound_at:
			last_sounded = current
			sound.emit(style.landing_cue,receipt+"/pull/"+str(current))
		var settled_at := 0.84 if envelope_item else 0.48
		if rewards[current].featured() and phase>=settled_at and last_stamped!=current:
			last_stamped = current
			sound.emit(style.stamp_cue,receipt+"/stamp/"+str(current))
	if current!=prior:
		texture_filter = TEXTURE_FILTER_NEAREST if current>=0 and current<rewards.size() and rewards[current].gear_texture else TEXTURE_FILTER_PARENT_NODE
		beat_changed.emit()
	if current==rewards.size(): _layout()
	else: queue_redraw()


func _columns() -> int:
	return clampi(floori((size.x-26)/154.0),1,maxi(1,rewards.size()))


func _layout() -> void:
	if rewards.is_empty(): return
	var sheet := complete or current==rewards.size()
	var cols := _columns()
	var rows := ceili(float(rewards.size())/cols)
	custom_minimum_size.y = 58+rows*178.0 if sheet else 0.0
	var slot := Vector2(minf(252,(size.x-28)/cols),clampf((size.y-60)/rows,178,267))
	var top := maxf(44,(size.y-slot.y*rows+32)*0.5)
	var spread := 1.0 if complete else smoothstep(summary_time,summary_time+SPREAD_SECONDS,elapsed)
	for i in rewards.size():
		var tile := rewards[i]
		tile.visible = sheet
		if not sheet: continue
		var row := i/cols
		var count := mini(cols,rewards.size()-row*cols)
		var target := Vector2(size.x*0.5+((i%cols)+0.5-count*0.5)*slot.x,top+(row+0.5)*slot.y)
		var source := Stage.rail_center(_extent(),i,rewards.size(),rewards.size()-1)
		tile.size = slot-Vector2(5,4)
		tile.pivot_offset = tile.size*0.5
		var art := tile.art_rect()
		var thumbnail := tile.thumbnail().size.y/art.size.y
		var sheet_scale := lerpf(thumbnail,1.0,spread)
		var from := source-(art.get_center()-tile.pivot_offset)*thumbnail
		var center := from.lerp(target,spread)
		var gear := tile.print_data.has("icon")
		if gear and review_mix > 0.0:
			var view := get_parent() as ScrollContainer
			var display := Vector2(size.x*0.5,view.scroll_vertical+view.size.y*0.5)
			center = center.lerp(display,review_mix)
			var zoom := minf((view.size.y-24)/tile.size.y,(view.size.x-24)/tile.size.x)
			sheet_scale = lerpf(sheet_scale,zoom,review_mix)
		tile.position = center-tile.pivot_offset
		tile.scale = Vector2.ONE*sheet_scale
		tile.z_index = 1 if gear and review_mix>0 else 0
		tile.modulate.a = 1.0 if gear else 1.0-0.74*review_mix
		var selectable := complete or can_scratch(str(tile.print_data.key))
		tile.disabled = not selectable
		tile.focus_mode = FOCUS_ALL if selectable else FOCUS_NONE
		# Once put back, the moving collectible must not cover the next pack's hit target.
		var returning_gear := gear and review < 0 and review_mix > 0.0
		tile.mouse_filter = MOUSE_FILTER_STOP if selectable and not returning_gear else MOUSE_FILTER_IGNORE
	queue_redraw()


func _extent() -> Vector2:
	return Vector2(size.x,minf(size.y,(get_parent() as Control).size.y))


func _gui_input(event: InputEvent) -> void:
	if product.is_empty() or (complete and review<0): return
	if flap_ready() and event is InputEventMouse:
		var on_pocket := drawn_ticket_rect.has_point(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if on_pocket else CURSOR_ARROW
		if click.completed(event, "flap" if on_pocket else ""):
			accept_event()
			next_pull()
		return
	if event is InputEventMouseMotion:
		click.completed(event)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var key := _ticket_at(event.position)
		var tapped := click.completed(event,key if not key.is_empty() else "pull")
		if event.pressed and not event.canceled and motion and current>=0 and current<rewards.size():
			down_msec = Time.get_ticks_msec()
			holding_pull = true
			motion.pause()
		elif not event.pressed or event.canceled:
			if holding_pull:
				holding_pull = false
				if not tapped or Time.get_ticks_msec()-down_msec>=350:
					_play_from(elapsed)
					return
			if tapped:
				if not key.is_empty(): selected.emit(key)
				elif review>=0: close_review()
				else: next_pull()


func _draw() -> void:
	if product.is_empty(): return
	var seal := clampf(elapsed/style.seal_seconds,0,1)
	if tear and current<0:
		wrapper_clip.size = _extent()-Vector2(0,12)
		var frame := Stage.shedding_packet(_extent(),style,seal,tear.side)
		face.display(frame,wrapper,tear,still,seal)
	else: face.hide()
	if current==rewards.size():
		Stage.heading(self,size.x,"%s  ·  %d pulls" % [Reward.Art.Series.name_of(series),rewards.size()],accent)
	else:
		drawn_ticket = current_ticket()
		drawn_ticket_rect = Stage.draw(self,_extent(),style,series,rewards,review if review>=0 else current,0.58 if review>=0 else phase,
			seal,sealed_count,accent,review>=0,wrapper,still,tear,sleeve_side,quality)
