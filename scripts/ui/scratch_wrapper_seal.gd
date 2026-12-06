extends Control

signal seal_broken
signal put_back

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const Stage := preload("res://scripts/ui/scratch_opening_stage.gd")
const Felt := preload("res://assets/art/scratch_tickets/lottery_mat.webp")
const NO_POINTER := -2
const MOUSE := -1

var bag: Dictionary
var style: Wrapper.ItemArt.Styles.Profile
var fraction := 0.0
var pointer := NO_POINTER
var origin := Vector2.ZERO
var start_fraction := 0.0
var still := false


func _ready() -> void:
	focus_mode = FOCUS_ALL
	focus_exited.connect(release_grip)
	visibility_changed.connect(release_grip)
	resized.connect(queue_redraw)


func prepare(item: Dictionary, reduce_motion: bool) -> void:
	bag = item
	style = Wrapper.ItemArt.Styles.resolve(item.product,item.get("series",""))
	still = reduce_motion
	fraction = 0.0
	release_grip()
	accessibility_name = str(bag.display_name)
	accessibility_description = instructions()
	queue_redraw()


func instructions() -> String:
	match style.seam:
		"booster": return "Drag the lid tab up, or press ↑ in steps."
		"bundle": return "Drag the sleeve tab right, or press → in steps."
		_: return "Drag the foil tab across the top seam, or press → in steps."


func release_grip() -> void:
	pointer = NO_POINTER
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()


func _frame() -> Rect2:
	return Wrapper.ItemArt.Regions.art_frame(Wrapper.display_bounds(size),style.artwork.get_size())


func _path() -> Rect2:
	var frame := _frame()
	var start := Vector2(0.06,0.11)
	var travel := Vector2(0.88,0)
	match style.seam:
		"booster":
			start = Vector2(0.53,0.42)
			travel = Vector2(0,-0.34)
		"bundle":
			start = Vector2(0.46,0.46)
			travel = Vector2(0.36,0)
	return Rect2(frame.position+start*frame.size,travel*frame.size)


func grip_position() -> Vector2:
	var path := _path()
	return path.position+path.size*fraction


func _advance(value: float) -> void:
	if fraction >= 1.0: return
	fraction = clampf(maxf(fraction,value),0,1)
	queue_redraw()
	if fraction >= 1.0:
		release_grip()
		seal_broken.emit()


func _press(id: int, point: Vector2) -> void:
	if pointer != NO_POINTER or point.distance_to(grip_position())>27: return
	grab_focus()
	pointer = id
	origin = point
	start_fraction = fraction
	mouse_default_cursor_shape = CURSOR_DRAG
	queue_redraw()


func _drag(id: int, point: Vector2) -> void:
	if id != pointer: return
	var travel := _path().size
	var distance := start_fraction*travel.length()+(point-origin).dot(travel.normalized())
	_advance(1.0 if distance>=travel.length()-2.0 else distance/maxf(1,travel.length()))


func _gui_input(event: InputEvent) -> void:
	if not visible or not style or fraction>=1.0: return
	var advance_action := "ui_up" if style.seam=="booster" else "ui_right"
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		put_back.emit()
	elif event.is_action_pressed(advance_action,true) or event.is_action_pressed("ui_accept",true):
		accept_event()
		_advance(fraction+0.25)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and not event.canceled: _press(MOUSE,event.position)
		elif pointer==MOUSE: release_grip()
	elif event is InputEventMouseMotion:
		if pointer==MOUSE:
			accept_event()
			_drag(MOUSE,event.position)
		elif pointer==NO_POINTER:
			mouse_default_cursor_shape = CURSOR_DRAG if event.position.distance_to(grip_position())<=27 else CURSOR_ARROW
	elif event is InputEventScreenTouch:
		accept_event()
		if event.pressed and not event.canceled: _press(event.index,event.position)
		elif pointer==event.index: release_grip()
	elif event is InputEventScreenDrag and pointer==event.index:
		accept_event()
		_drag(event.index,event.position)


func _draw() -> void:
	if not style: return
	draw_texture_rect(Felt,Rect2(Vector2.ZERO,size),false)
	Stage.heading(self,size.x,Wrapper.ItemArt.Series.name_of(bag.get("series","")),style.accent)
	var count := int(Wrapper.ItemArt.Styles.Paper.PRODUCTS.get(bag.product,{}).get("packs",0))
	Wrapper.draw(self,style,Wrapper.display_bounds(size),fraction,0.0,bag,count,still)
	var path := _path()
	var tip := grip_position()
	var axis := path.size.normalized()
	var side := axis.orthogonal()
	var ink := Color("#fff0bf")
	draw_dashed_line(tip,path.end,Color("#392b33"),3,6)
	draw_dashed_line(tip,path.end,Color("#f4d68d"),1,6)
	var tab := PackedVector2Array([tip+axis*9,tip-axis*2+side*9,tip-axis*15+side*9,tip-axis*15-side*9,tip-axis*2-side*9])
	draw_colored_polygon(tab,ink if pointer==NO_POINTER else Color.WHITE)
	tab.append(tab[0])
	draw_polyline(tab,Color("#553b35"),1.5,true)
	draw_polyline(PackedVector2Array([tip-axis*6+side*4,tip-axis*2,tip-axis*6-side*4]),Color("#553b35"),2,true)
