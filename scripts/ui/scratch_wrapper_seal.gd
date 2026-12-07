extends Control

signal seal_broken
signal put_back
signal foil_crinkled
signal instructions_changed

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const PackFace := preload("res://scripts/ui/scratch_pack_face.gd")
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
var pressed_uv := Vector2.ZERO
var sleeve_side := 0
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
	visibility_changed.connect(release_grip)
	resized.connect(queue_redraw)


func prepare(item: Dictionary, reduce_motion: bool) -> void:
	bag = item
	exposure_recorded = false
	style = Wrapper.ItemArt.Styles.resolve(item.product,item.get("series",""))
	still = reduce_motion
	fraction = 0.0
	sleeve_side = 0
	quality = Wrapper.ItemArt.Styles.Paper.wrapper_foils(item)
	tear = PackFace.Tear.new(style.artwork.get_size(),quality) if style.seam=="pack" else null
	face.hide()
	face.strain = Vector2.ZERO
	next_crinkle = 0.05
	release_grip()
	accessibility_name = str(bag.display_name)
	accessibility_description = instructions()
	queue_redraw()


static func resale_hint(product: String) -> String:
	match product:
		"booster": return "Peeling the sticker is safe. Lifting the lid ends sealed resale."
		"bundle": return "The first slide of the sleeve ends sealed resale."
		_: return "The first tear that shows a glow ends sealed resale."


func instructions() -> String:
	var terms := "Seal broken. You can finish opening later." if exposure_recorded or bag.get("seal_broken", false) else resale_hint(str(bag.product))
	match style.seam:
		"booster":
			if fraction<Wrapper.PEEL_END: return terms + " Peel up with a drag or ↑."
			return terms + " Lift with a drag or ↑."
		"bundle": return terms + " Slide the band with a drag or ← / →."
		_:
			if tear.has_cut: return terms + " Continue from the tear or press Enter."
			return terms + " Drag from either top corner or press ←, → or Enter."


func release_grip() -> void:
	pointer = NO_POINTER
	face.relax()
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()


func _frame() -> Rect2:
	return Wrapper.frame_for(size,style)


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
	var reveals_finish := value > Wrapper.PEEL_END if style.seam=="booster" else value > 0.0
	if reveals_finish and not _expose(): return
	fraction = clampf(maxf(fraction,value),0,1)
	if fraction>=0.99999: fraction = 1.0
	queue_redraw()
	if fraction >= 1.0:
		release_grip()
		seal_broken.emit()


func _can_grip(point: Vector2) -> bool:
	if tear:
		var frame := _frame()
		return tear.can_grip((point-frame.position)/frame.size)
	return Wrapper.can_grip(style.seam,fraction,sleeve_side,point,_frame())

func _press(id: int, point: Vector2) -> void:
	if pointer!=NO_POINTER or not _can_grip(point): return
	if tear:
		var frame := _frame()
		pressed_uv = (point-frame.position)/frame.size
		tear.begin(pressed_uv)
	grab_focus()
	pointer = id
	origin = point
	start_fraction = fraction
	mouse_default_cursor_shape = CURSOR_DRAG
	queue_redraw()


func _drag(id: int, point: Vector2) -> void:
	if id != pointer: return
	if tear:
		var frame := _frame()
		var uv := (point-frame.position)/frame.size
		if not tear.in_band(uv):
			release_grip()
		elif (uv.x-pressed_uv.x)*tear.side>0.002:
			_cut_to(uv)
		return
	var delta := (point-origin)/_frame().size
	if style.seam=="bundle":
		if sleeve_side==0:
			if absf(delta.x)<0.014: return
			sleeve_side = 1 if delta.x>0 else -1
		_advance(start_fraction+delta.x*sleeve_side/0.45)
	elif start_fraction<Wrapper.PEEL_END:
		_box_step(start_fraction-delta.y/0.15*Wrapper.PEEL_END)
	else:
		_box_step(Wrapper.lifted_to(start_fraction,delta.y))


func _cut_to(uv: Vector2) -> void:
	if (uv.x-tear.tip.x)*tear.side <= 0 or not _expose(): return
	var last := tear.tip
	var had_cut := tear.has_cut
	tear.extend(uv)
	if not had_cut and tear.has_cut:
		accessibility_description = instructions()
		instructions_changed.emit()
	face.tug((tear.tip-last)*Vector2(1.0,1.0/style.artwork.get_size().aspect()))
	if tear.progress>=next_crinkle and tear.progress<1.0:
		next_crinkle = tear.progress+0.31
		foil_crinkled.emit()
	_advance(tear.progress)

func _key_tear(event: InputEvent) -> bool:
	var side := 0
	if event.is_action_pressed("ui_left",true): side = -1
	elif event.is_action_pressed("ui_right",true): side = 1
	elif event.is_action_pressed("ui_accept",true): side = tear.side if tear.has_cut else 1
	else: return false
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
			if not event.canceled: _drag(MOUSE,event.position)
			release_grip()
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
			if not event.canceled: _drag(event.index,event.position)
			release_grip()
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
