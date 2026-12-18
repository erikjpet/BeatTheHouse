extends Control

signal seal_broken
signal put_back
signal foil_crinkled
signal foil_advanced(distance: float)
signal wrapper_advanced(previous: float, current: float)
signal grip_released
signal sleeve_slipped
signal instructions_changed

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const PackFace := preload("res://scripts/ui/tickets/scratch_pack_face.gd")
const NO_POINTER := -2
const MOUSE := -1

var bag: Dictionary
var style: Wrapper.ItemArt.Styles.Profile
var fraction := 0.0
var pointer := NO_POINTER
var origin := Vector2.ZERO
var start_fraction := 0.0
var still := false
var tear: PackFace.Tear
var face := PackFace.new()
var next_crinkle := 0.05
const TAMPER_AT := 0.5
var reform: Tween
var held_from_display := false
var display_grip_start := Vector2.ZERO
var relative_tear := false
var pressed_uv := Vector2.ZERO
var hint_timer := Timer.new()
var hint := PanelContainer.new()
var hint_text := Label.new()
var sleeve_side := 0
var grip_side := 0
var sleeve_snap: Tween
var quality := 0
var confirm_exposure: Callable
var exposure_recorded := false
var grip_guide := Control.new()


func _ready() -> void:
	add_child(face)
	add_child(grip_guide)
	grip_guide.mouse_filter = MOUSE_FILTER_IGNORE
	grip_guide.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	grip_guide.draw.connect(_draw_grips)
	face.hide()
	focus_mode = FOCUS_ALL
	focus_exited.connect(release_grip)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	hint_text.mouse_filter = MOUSE_FILTER_IGNORE
	hint_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_stylebox_override("panel",VisualStyle.pixel_box(Color("#272726"),Color("#e8c574"),1))
	hint.add_child(hint_text)
	add_child(hint)
	hint.hide()
	hint_timer.one_shot = true
	hint_timer.wait_time = 10.0
	add_child(hint_timer)
	hint_timer.timeout.connect(_show_hint)
	visibility_changed.connect(_visibility_changed)
	resized.connect(queue_redraw)


func prepare(item: Dictionary, reduce_motion: bool) -> void:
	_stop_reform()
	bag = item
	exposure_recorded = item.get("seal_broken",false)
	style = Wrapper.ItemArt.Styles.resolve(item.product,item.get("series",""))
	still = reduce_motion
	fraction = 0.0
	sleeve_side = 0
	quality = Wrapper.ItemArt.Styles.Paper.sealed_foil_hint(item)
	tear = PackFace.Tear.new(style.artwork.get_size(),quality) if style.seam=="pack" else null
	face.hide()
	face.strain = Vector2.ZERO
	next_crinkle = 0.05
	pointer = NO_POINTER
	face.relax()
	_restart_hint()
	accessibility_name = Wrapper.ItemArt.Styles.Paper.wrapper_name(bag)
	accessibility_description = instructions()
	queue_redraw()


static func resale_hint(product: String) -> String:
	match product:
		"booster": return "Peeling the sticker is safe. Lifting the lid ends sealed resale."
		"bundle": return "The first slide of the sleeve ends sealed resale."
		_: return "Releasing a tear halfway or farther marks the pack Tampered with."


func instructions() -> String:
	var terms := "Seal broken. You can finish opening later." if exposure_recorded or bag.get("seal_broken", false) else resale_hint(str(bag.product))
	match style.seam:
		"booster":
			if fraction<Wrapper.PEEL_END: return terms + " Peel the red seal up with a drag or ↑."
			return terms + " Lift the front rim with a drag or ↑."
		"bundle": return terms + " Pull the sleeve to either side or press ← / →."
		_:
			if exposure_recorded: return "Tampered with · drag across the pack to finish opening it."
			if fraction>=TAMPER_AT: return "Keep pulling to open. Releasing now marks the pack Tampered with."
			return "Drag to peek, or use ← / → / Enter. Release before halfway to keep sealed resale."


func _visibility_changed() -> void:
	if not is_visible_in_tree(): release_grip()
	_restart_hint()


func _restart_hint() -> void:
	hint.hide()
	hint_timer.stop()
	if style and style.seam=="booster" and fraction<1.0 and is_visible_in_tree(): hint_timer.start()


func _show_hint() -> void:
	if not is_visible_in_tree() or not style or style.seam!="booster" or fraction>=1.0: return
	hint_text.text = "Pull the red seal up ↑" if fraction<Wrapper.PEEL_END else "Lift the front edge of the lid ↑"
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	var width := minf(size.x-12.0,310.0)
	hint.offset_left = -width*0.5
	hint.offset_right = width*0.5
	hint.offset_top = 5
	hint.offset_bottom = 40
	hint.show()


func _stop_reform() -> void:
	if reform: reform.kill()
	reform = null


func _reform_to(value: float) -> void:
	tear.retract(value)
	fraction = tear.progress
	queue_redraw()


func release_grip() -> void:
	if pointer != NO_POINTER:
		grip_released.emit()
	held_from_display = false
	if sleeve_snap: sleeve_snap.kill()
	sleeve_snap = null
	pointer = NO_POINTER
	face.relax()
	mouse_default_cursor_shape = CURSOR_ARROW
	if tear and not tear.has_cut: tear.side = 0
	if tear and tear.has_cut and fraction<1.0 and not (reform and reform.is_running()):
		var saved := fraction<TAMPER_AT or _expose()
		next_crinkle = 0.05
		if still or not is_visible_in_tree() or not saved:
			_reform_to(0.0)
		else:
			reform = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			reform.tween_method(_reform_to,fraction,0.0,0.20)
		accessibility_description = instructions()
		if saved: instructions_changed.emit()
	queue_redraw()


func _frame() -> Rect2:
	return Wrapper.frame_for(size,style,fraction)


func grip_position() -> Vector2:
	var frame := _frame()
	var uv := tear.tip if tear else Wrapper.grip_uv(style.seam,fraction,sleeve_side)
	return frame.position+uv*frame.size


func _box_step(value: float) -> void:
	if fraction<Wrapper.PEEL_END and value>=Wrapper.PEEL_END:
		_advance(Wrapper.PEEL_END)
		release_grip()
		accessibility_description = instructions()
		instructions_changed.emit()
		foil_crinkled.emit()
	else: _advance(value)


func _expose() -> bool:
	if exposure_recorded: return true
	exposure_recorded = confirm_exposure.is_valid() and bool(confirm_exposure.call())
	if exposure_recorded and not tear:
		accessibility_description = instructions()
		instructions_changed.emit()
	return exposure_recorded


func _advance(value: float) -> void:
	if fraction >= 1.0: return
	if value<=fraction: return
	var previous := fraction
	var reached_half := tear!=null and fraction<TAMPER_AT and value>=TAMPER_AT
	var reveals_finish := value>=1.0 if tear else (value>Wrapper.PEEL_END if style.seam=="booster" else value>0.0)
	if reveals_finish and not _expose():
		if tear:
			pointer = NO_POINTER
			_reform_to(0.0)
		return
	if style.seam=="booster": _restart_hint()
	elif style.seam=="bundle":
		if fraction<0.15 and value>=0.15: foil_crinkled.emit()
		if fraction<0.84 and value>=0.84: sleeve_slipped.emit()
	fraction = clampf(maxf(fraction,value),0,1)
	if fraction>=0.99999: fraction = 1.0
	if not tear:
		wrapper_advanced.emit(previous,fraction)
	if reached_half and fraction<1.0:
		accessibility_description = instructions()
		instructions_changed.emit()
	queue_redraw()
	if fraction >= 1.0:
		release_grip()
		seal_broken.emit()


func _can_grip(point: Vector2) -> bool:
	if tear:
		var frame := _frame()
		return frame.grow(4.0).has_point(point) or tear.can_grip((point-frame.position)/frame.size)
	return Wrapper.can_grip(style.seam,fraction,sleeve_side,point,_frame())


func grip_from_display(id: int, window_point: Vector2, uv: Vector2) -> void:
	var frame := _frame()
	_press(id,frame.position+frame.size*uv)
	held_from_display = pointer==id
	display_grip_start = window_point


func _input(event: InputEvent) -> void:
	if not held_from_display: return
	var mouse := pointer==MOUSE
	var move: bool = (mouse and event is InputEventMouseMotion) or (event is InputEventScreenDrag and event.index==pointer)
	var up: bool = (mouse and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and event.index==pointer and not event.pressed)
	if not move and not up: return
	get_viewport().set_input_as_handled()
	var point: Vector2 = origin+event.position-display_grip_start
	if move: _drag(pointer,point)
	else: _drop(pointer,point,event.canceled)


func _press(id: int, point: Vector2) -> void:
	if pointer!=NO_POINTER or not _can_grip(point): return
	if sleeve_snap: sleeve_snap.kill()
	sleeve_snap = null
	if tear:
		var frame := _frame()
		if tear.has_cut and not (reform and reform.is_running()): release_grip()
		_stop_reform()
		if tear.has_cut: _reform_to(0.0)
		pressed_uv = (point-frame.position)/frame.size
		relative_tear = not tear.can_grip(pressed_uv)
		if not relative_tear: tear.begin(pressed_uv)
	grab_focus()
	pointer = id
	origin = point
	start_fraction = fraction
	grip_side = sleeve_side
	mouse_default_cursor_shape = CURSOR_DRAG
	queue_redraw()


func _drag(id: int, point: Vector2) -> void:
	if id != pointer: return
	if tear:
		var frame := _frame()
		var uv := (point-frame.position)/frame.size
		if relative_tear:
			var offset := uv-pressed_uv
			if tear.side==0:
				if absf(offset.x)<0.025 or absf(offset.x)<absf(offset.y): return
				tear.begin(Vector2(0 if offset.x>0 else 1,PackFace.Tear.SEAM_Y))
			var start := PackFace.Tear.EDGE if tear.side==1 else 1.0-PackFace.Tear.EDGE
			_cut_to(Vector2(start+offset.x,clampf(PackFace.Tear.SEAM_Y+offset.y*0.20,PackFace.Tear.LOW,PackFace.Tear.HIGH)))
		elif tear.in_band(uv) and (uv.x-pressed_uv.x)*tear.side>0.002:
			_cut_to(uv)
		return
	var delta := (point-origin)/Wrapper.frame_for(size,style,start_fraction).size
	if style.seam=="bundle":
		var travel := start_fraction*grip_side+delta.x/0.70
		if sleeve_side==0 and absf(travel)<0.018: return
		sleeve_side = int(signf(travel))
		if absf(travel)<fraction:
			var previous := fraction
			fraction = absf(travel)
			wrapper_advanced.emit(previous,fraction)
			queue_redraw()
		else: _advance(absf(travel))
	elif start_fraction<Wrapper.PEEL_END:
		_box_step(start_fraction-delta.y/0.15*Wrapper.PEEL_END)
	else:
		_box_step(Wrapper.lifted_to(start_fraction,delta.y))


func _cut_to(uv: Vector2) -> void:
	if (uv.x-tear.tip.x)*tear.side <= 0: return
	var last := tear.tip
	var had_cut := tear.has_cut
	tear.extend(uv)
	if tear.tip != last:
		foil_advanced.emit(absf(tear.tip.x-last.x))
	if not had_cut and tear.has_cut:
		accessibility_description = instructions()
		instructions_changed.emit()
	face.tug((tear.tip-last)*Vector2(1.0,1.0/style.artwork.get_size().aspect()))
	if tear.progress>=next_crinkle and tear.progress<1.0:
		next_crinkle = tear.progress+0.31
		foil_crinkled.emit()
	_advance(tear.progress)


func advance_opening() -> void:
	if not visible or not style or fraction >= 1.0 or pointer != NO_POINTER: return
	if tear:
		if reform and reform.is_running():
			_stop_reform()
			_reform_to(0.0)
		if not tear.has_cut: tear.begin(Vector2(0.0, PackFace.Tear.SEAM_Y))
		_cut_to(Vector2(1.0 if tear.side == 1 else 0.0, tear.tip.y))
	elif style.seam == "booster":
		_box_step(Wrapper.PEEL_END if fraction < Wrapper.PEEL_END else 1.0)
	else:
		if sleeve_side == 0: sleeve_side = 1
		_advance(1.0)


func _key_tear(event: InputEvent) -> bool:
	var side := 0
	if event.is_action_pressed("ui_left",true): side = -1
	elif event.is_action_pressed("ui_right",true): side = 1
	elif event.is_action_pressed("ui_accept",true): side = tear.side if tear.has_cut else 1
	else: return false
	if reform and reform.is_running():
		_stop_reform()
		_reform_to(0.0)
	if not tear.has_cut:
		tear.begin(Vector2(0.0 if side==1 else 1.0,PackFace.Tear.SEAM_Y))
	if tear.side==side:
		_cut_to(tear.tip+Vector2(side*0.24,0))
	return true


func _key_wrapper(event: InputEvent) -> bool:
	var accept := event.is_action_pressed("ui_accept",true)
	if style.seam=="booster":
		if not accept and not event.is_action_pressed("ui_up",true): return false
		_box_step(fraction+(Wrapper.PEEL_END/2 if fraction<Wrapper.PEEL_END else (1.0-Wrapper.PEEL_END)/3))
	else:
		var side := sleeve_side if sleeve_side!=0 else 1
		if event.is_action_pressed("ui_left",true): side = -1
		elif event.is_action_pressed("ui_right",true): side = 1
		elif not accept: return false
		if sleeve_side!=0 and sleeve_side!=side: return true
		sleeve_side = side
		_advance(fraction+0.25)
	return true


func _drop(id: int, point: Vector2, canceled: bool) -> void:
	if not canceled: _drag(id,point)
	var clears_clip := not canceled and style.seam=="bundle" and fraction>=0.84 and fraction<1.0
	release_grip()
	if clears_clip:
		if still: _advance(1.0)
		else:
			sleeve_snap = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			sleeve_snap.tween_method(_advance,fraction,1.0,0.14)


func _gui_input(event: InputEvent) -> void:
	if not visible or not style or fraction>=1.0: return
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		put_back.emit()
	elif tear and pointer==NO_POINTER and _key_tear(event):
		accept_event()
	elif not tear and pointer==NO_POINTER and _key_wrapper(event):
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and not event.canceled: _press(MOUSE,event.position)
		elif pointer==MOUSE:
			_drop(MOUSE,event.position,event.canceled)
	elif event is InputEventMouseMotion:
		if pointer==MOUSE:
			accept_event()
			_drag(MOUSE,event.position)
		elif pointer==NO_POINTER:
			mouse_default_cursor_shape = CURSOR_DRAG if _can_grip(event.position) else CURSOR_ARROW
	elif event is InputEventScreenTouch:
		accept_event()
		if event.pressed and not event.canceled: _press(event.index,event.position)
		elif pointer==event.index:
			_drop(event.index,event.position,event.canceled)
	elif event is InputEventScreenDrag and pointer==event.index:
		accept_event()
		_drag(event.index,event.position)


func _grip_mark(point: Vector2, direction: Vector2) -> void:
	var length := clampf(_frame().size.y*0.09,14,25)
	var end := point+direction*length
	var normal := direction.orthogonal()
	var line := PackedVector2Array([point+direction*4,end,end-direction*5+normal*4,end,end-direction*5-normal*4])
	for width in [4.0,1.6]:
		var ink := Color("#332a24") if width>2.0 else Color("#fff3c8")
		grip_guide.draw_arc(point,4.5,0,TAU,14,ink,width,true)
		grip_guide.draw_polyline(line,ink,width,true)


func _draw_grips() -> void:
	if not style or pointer!=NO_POINTER or fraction>=1.0: return
	var frame := _frame()
	if tear and not tear.has_cut:
		for side: int in [-1,1]:
			var corner := Vector2(0.05 if side==1 else 0.95,PackFace.Tear.SEAM_Y)
			_grip_mark(frame.position+frame.size*corner,Vector2(side,0))
	elif tear:
		_grip_mark(grip_position(),Vector2(tear.side,0))
	elif style.seam=="bundle" and sleeve_side==0:
		_grip_mark(grip_position(),Vector2.LEFT)
		_grip_mark(grip_position(),Vector2.RIGHT)
	else:
		_grip_mark(grip_position(),Vector2(sleeve_side,0) if style.seam=="bundle" else Vector2.UP)


func _draw() -> void:
	grip_guide.queue_redraw()
	if not style: return
	if tear:
		Wrapper.ItemArt.contact_shadow(self,_frame(),Wrapper.ItemArt.wrapper_texture(bag,style),1.0)
		face.display(_frame(),bag,tear,still)
		return
	var count := int(Wrapper.ItemArt.Styles.Paper.PRODUCTS.get(bag.product,{}).get("packs",0))
	Wrapper.draw(self,style,_frame(),fraction,0.0,bag,count,still,sleeve_side,quality)
