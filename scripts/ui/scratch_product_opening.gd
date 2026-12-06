extends Control

signal opened
signal selected(key: String)
signal beat_changed
signal sound(cue: String, receipt: String)

const Reward := preload("res://scripts/ui/scratch_opening_reward.gd")
const Stage := preload("res://scripts/ui/scratch_opening_stage.gd")
const Styles := preload("res://scripts/ui/scratch_package_styles.gd")
const Felt := preload("res://assets/art/scratch_tickets/lottery_mat.webp")
const SPREAD_SECONDS := 0.45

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
var elapsed := 0.0
var progress := 0.0
var current := -1
var review := -1
var phase := 0.0
var seal_sounded := false
var last_sounded := -1
var last_stamped := -1
var complete := false
var motion: Tween
var holding_seal := false
var holding_pull := false
var down_msec := 0
var seal_origin := Vector2.ZERO
var held_time := 0.0
var click := preload("res://scripts/ui/table_click.gd").new()


func _ready() -> void:
	resized.connect(_layout)
	accessibility_name = "Pack opening"


func present(bag: Dictionary, result: Dictionary, home: bool, reduce_motion: bool) -> void:
	clear()
	wrapper = bag
	still = reduce_motion
	product = bag.product
	series = bag.get("series","")
	style = Styles.resolve(product,series)
	accent = style.accent.lerp(Reward.Art.Series.tint(bag),0.38)
	receipt = str(bag.get("vendor_key",bag.get("instance_id",product)))
	for ticket: Dictionary in result.get("tickets",[]):
		var detail := "%s #%03d" % [ticket.get("edition","Original"),ticket.get("serial",0)]
		if ticket.get("foil",false): detail += " · Foil"
		if ticket.get("misprint",false): detail += " · Double-struck"
		_add_reward({"key":str(ticket.copy_id),"type_id":ticket.type_id,"title":ticket.display_name,
			"condition":"Untouched","foil":ticket.get("foil",false),"misprint":ticket.get("misprint",false),"detail":detail})
	for pack: Dictionary in result.get("packs",[]):
		var guaranteed := bool(pack.get("guaranteed_foil",false))
		var kind := str(pack.get("product","pack"))
		var detail := "Guaranteed foil" if guaranteed else str(pack.get("contents","Sealed"))
		var edition := str(pack.get("edition",""))
		if not edition.is_empty(): detail = "%s · %s" % [edition,detail]
		var name := str(Styles.Paper.PRODUCTS.get(kind,{}).get("name",pack.display_name))
		if pack.get("series",series)!=series: name = "%s · %s" % [Reward.Art.Series.name_of(pack.series),name]
		_add_reward({"key":str(pack.instance_id) if home else str(pack.vendor_key),"box":true,
			"product":pack.get("product","pack"),"series":pack.get("series",series),
			"title":name,"detail":detail,"guaranteed_foil":guaranteed})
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
	if reduce_motion or rewards.is_empty(): finish()
	else: _play_from(0.0)


func _add_reward(data: Dictionary) -> void:
	var tile := Reward.new()
	var index := rewards.size()
	tile.setup(data,accent,index,still)
	tile.hide()
	add_child(tile)
	rewards.append(tile)
	tile.pressed.connect(_choose.bind(index))


func _choose(index: int) -> void:
	if not complete or review>=0: return
	var key := str(rewards[index].print_data.key)
	if not key.is_empty():
		selected.emit(key)
	else:
		review = index
		texture_filter = TEXTURE_FILTER_NEAREST
		_layout()
		beat_changed.emit()


func close_review() -> void:
	if review<0: return
	var tile := rewards[review]
	review = -1
	texture_filter = TEXTURE_FILTER_PARENT_NODE
	_layout()
	tile.grab_focus()
	beat_changed.emit()


func clear() -> void:
	if motion: motion.kill()
	motion = null
	holding_seal = false
	holding_pull = false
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
	seal_sounded = false
	last_sounded = -1
	last_stamped = -1
	complete = false
	custom_minimum_size.y = 0.0


func _play_from(time: float) -> void:
	if motion: motion.kill()
	holding_seal = false
	holding_pull = false
	_advance(time)
	var end := summary_time+SPREAD_SECONDS
	motion = create_tween()
	motion.tween_method(_advance,time,end,maxf(0.01,end-time))
	motion.tween_callback(finish)


func next_pull() -> void:
	if complete or product.is_empty(): return
	var next := current+1
	if next>=rewards.size(): finish()
	else: _play_from(starts[next])


func finish() -> void:
	if complete or product.is_empty(): return
	if motion: motion.kill()
	motion = null
	complete = true
	texture_filter = TEXTURE_FILTER_PARENT_NODE
	holding_seal = false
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
	if not seal_sounded and time>=style.seal_seconds*0.3:
		seal_sounded = true
		sound.emit(style.seal_cue,receipt+"/seal")
	if current>=0 and current<rewards.size():
		var next := starts[current+1] if current+1<starts.size() else summary_time
		phase = clampf((time-starts[current])/(next-starts[current]),0,1)
		if last_sounded!=current and phase>=0.22:
			last_sounded = current
			sound.emit(style.landing_cue,receipt+"/pull/"+str(current))
		if rewards[current].featured() and phase>=0.48 and last_stamped!=current:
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
	var sheet := review<0 and (complete or current==rewards.size())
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
		var source := Vector2(size.x*0.5+(float(i)-0.5*(rewards.size()-1))*minf(62.0,(size.x-36)/rewards.size()),_extent().y-29)
		tile.size = slot-Vector2(5,4)
		tile.pivot_offset = tile.size*0.5
		tile.position = source.lerp(target,spread)-tile.pivot_offset
		tile.scale = Vector2.ONE*lerpf(0.13,1.0,spread)
		tile.disabled = not complete
		tile.focus_mode = FOCUS_ALL if complete else FOCUS_NONE
		tile.mouse_filter = MOUSE_FILTER_STOP if complete else MOUSE_FILTER_IGNORE
	queue_redraw()


func _extent() -> Vector2:
	return Vector2(size.x,minf(size.y,(get_parent() as Control).size.y))


func _gui_input(event: InputEvent) -> void:
	if product.is_empty() or (complete and review<0): return
	if event is InputEventMouseMotion:
		click.completed(event)
		if holding_seal:
			var delta: Vector2 = event.position-seal_origin
			var travel := -delta.y if style.seam=="booster" else delta.x
			var fraction := maxf(0,travel)/clampf(minf(size.x,_extent().y)*0.4,50,160)
			var time := minf(style.seal_seconds,held_time+style.seal_seconds*fraction)
			_advance(maxf(time,elapsed))
			if current>=0: _play_from(elapsed)
			accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var tapped := click.completed(event,"pull")
		if event.pressed and not event.canceled and motion and current<rewards.size():
			down_msec = Time.get_ticks_msec()
			if current<0:
				holding_seal = true
				seal_origin = event.position
				held_time = elapsed
			else:
				var end := starts[current+1] if current+1<starts.size() else summary_time
				_advance(clampf(elapsed,lerpf(starts[current],end,0.46),lerpf(starts[current],end,0.74)))
				holding_pull = true
			motion.pause()
		elif not event.pressed or event.canceled:
			if holding_seal:
				holding_seal = false
				if not tapped: _play_from(elapsed)
			if holding_pull:
				holding_pull = false
				if not tapped or Time.get_ticks_msec()-down_msec>=350:
					_play_from(elapsed)
					return
			if tapped:
				if review>=0: close_review()
				else: next_pull()


func _draw() -> void:
	draw_texture_rect(Felt,Rect2(Vector2.ZERO,size),false)
	if product.is_empty(): return
	if review<0 and current==rewards.size():
		Stage.heading(self,size.x,"%s  ·  %d pulls" % [Reward.Art.Series.name_of(series),rewards.size()],accent)
	else:
		Stage.draw(self,_extent(),style,series,rewards,review if review>=0 else current,0.58 if review>=0 else phase,
			clampf(elapsed/style.seal_seconds,0,1),sealed_count,accent,review>=0,wrapper,still)
