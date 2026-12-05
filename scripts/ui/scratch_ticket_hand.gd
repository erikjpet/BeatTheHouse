extends Control

signal chosen(index: int)

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Felt := preload("res://assets/art/scratch_tickets/lottery_mat.webp")
const GUTTER := 24.0
const MIN_STEP := 52.0

var items: Array[Dictionary] = []
var highlighted := 0
var pressed_index := -1
var press_position := Vector2.ZERO
var press_scroll := 0
var spread := 1.0
var motion: Tween
var viewport_width := 0.0
var hand_scroll: ScrollContainer


func _ready() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	hand_scroll = get_parent() as ScrollContainer
	hand_scroll.resized.connect(_fit)
	resized.connect(queue_redraw)
	_fit()


func present(cards: Array[Dictionary], selected_id: String) -> void:
	pressed_index = -1
	items = cards
	highlighted = 0
	for i in items.size():
		if items[i].id == selected_id: highlighted = i
	_fit()
	_describe()


func _fit() -> void:
	if hand_scroll == null: return
	viewport_width = hand_scroll.size.x
	custom_minimum_size.x = maxf(0, _card_edge() + GUTTER*2 + (items.size()-1)*MIN_STEP) if items.size()>1 else 0.0
	queue_redraw()


func fan_out(reduce_motion: bool) -> void:
	if motion: motion.kill()
	spread = 1.0 if reduce_motion or items.size()<2 else 0.0
	if spread == 0.0:
		motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		motion.tween_method(_set_spread,0.0,1.0,0.27)
	queue_redraw()
	_reveal_highlight.call_deferred()


func _set_spread(value: float) -> void:
	spread = value
	queue_redraw()


func _card_edge() -> float:
	return clampf(minf(viewport_width*0.59, hand_scroll.size.y*0.57), 70, 232) if hand_scroll else 180.0


func _spacing() -> float:
	var edge := _card_edge()
	return minf(edge*0.64, (size.x-edge-GUTTER*2)/maxi(1,items.size()-1))


func _pose(i: int) -> Transform2D:
	var edge := _card_edge()
	var step := _spacing()
	var side := (2.0*i/(items.size()-1)-1.0) if items.size()>1 else 0.0
	var amount := side*minf(1.0, (items.size()-1)/5.0)
	var offset := Vector2((i-(items.size()-1)*0.5)*step,amount*amount*edge*0.18)
	offset *= spread
	var center := Vector2(size.x*0.5,size.y*0.49) + offset
	return Transform2D(deg_to_rad(14.0)*amount*spread,center)


func _bounds(i: int) -> Rect2:
	var dimensions := ItemArt.physical_size(items[i])
	var fitted := dimensions * (_card_edge()/maxf(dimensions.x,dimensions.y))
	return Rect2(-fitted*0.5,fitted)


func _draw_card(i: int, lifted: bool) -> void:
	var pose := _pose(i)
	if lifted: pose.origin.y -= _card_edge()*0.09
	draw_set_transform_matrix(pose)
	var rect := _bounds(i)
	if lifted:
		draw_rect(rect.grow(3),Color("#e6c78a"),false,2.0,true)
	ItemArt.draw(self,items[i],rect,false)


func _draw() -> void:
	if hand_scroll == null: return
	var left := float(hand_scroll.scroll_horizontal)
	draw_texture_rect(Felt,Rect2(left,0,viewport_width,size.y),false)
	for i in items.size():
		if i == highlighted: continue
		var x := _pose(i).origin.x
		if x+_card_edge()>left and x-_card_edge()<left+viewport_width: _draw_card(i,false)
	if not items.is_empty(): _draw_card(highlighted,true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var font := get_theme_default_font()
	var caption := str(items[highlighted].label) if not items.is_empty() else "Your hand is empty"
	var width := maxf(1.0,viewport_width-32)
	draw_string(font,Vector2(left+16,size.y*0.88),caption,HORIZONTAL_ALIGNMENT_CENTER,width,21,Color("#fff1d5"))


func _hit(point: Vector2) -> int:
	if items.is_empty(): return -1
	var lifted := _pose(highlighted)
	lifted.origin.y -= _card_edge()*0.09
	if _bounds(highlighted).has_point(lifted.affine_inverse()*point): return highlighted
	for i in range(items.size()-1,-1,-1):
		if _bounds(i).has_point(_pose(i).affine_inverse()*point): return i
	return -1


func _describe() -> void:
	accessibility_name = "Your ticket hand"
	accessibility_description = "Empty" if items.is_empty() else "%s, %d of %d. Use the arrow keys to choose and Enter to open." % [items[highlighted].label,highlighted+1,items.size()]


func _reveal_highlight() -> void:
	if items.is_empty() or hand_scroll == null: return
	var x := size.x*0.5 + (highlighted-(items.size()-1)*0.5)*_spacing()
	var margin := _card_edge()*0.56
	var left := float(hand_scroll.scroll_horizontal)
	if x-margin<left: hand_scroll.scroll_horizontal = floori(x-margin)
	elif x+margin>left+viewport_width: hand_scroll.scroll_horizontal = ceili(x+margin-viewport_width)


func _gui_input(event: InputEvent) -> void:
	if items.is_empty(): return
	if event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0:
			if event.global_position.distance_to(press_position)>8:
				pressed_index = -1
				hand_scroll.scroll_horizontal = roundi(press_scroll + press_position.x-event.global_position.x)
				accept_event()
			return
		var index := _hit(event.position)
		if index >= 0 and index != highlighted:
			highlighted = index
			_describe()
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_index = _hit(event.position)
			press_position = event.global_position
			press_scroll = hand_scroll.scroll_horizontal
		else:
			var index := pressed_index
			pressed_index = -1
			if index>=0 and _hit(event.position)==index:
				accept_event()
				chosen.emit(index)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and size.x>viewport_width:
		var direction := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		hand_scroll.scroll_horizontal += roundi(direction*MIN_STEP*event.factor)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		chosen.emit(highlighted)
	elif event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true) or event.is_action_pressed("ui_home") or event.is_action_pressed("ui_end"):
		if event.is_action_pressed("ui_home"): highlighted = 0
		elif event.is_action_pressed("ui_end"): highlighted = items.size()-1
		else: highlighted = clampi(highlighted + (1 if event.is_action_pressed("ui_right",true) else -1),0,items.size()-1)
		_reveal_highlight()
		_describe()
		queue_redraw()
		accept_event()
