extends Control

signal chosen(index: int)
signal pack_gripped(index: int, pointer: int, window_point: Vector2, uv: Vector2)

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Travel := preload("res://scripts/ui/scratch_mat_motion.gd")
const GUTTER := 24.0
const MIN_STEP := 52.0

var items: Array[Dictionary] = []
var highlighted := 0
var pressed_index := -1
var press_position := Vector2.ZERO
var press_scroll := 0
var arrivals := {}
var spread := 1.0
var motion: Tween
var viewport_width := 0.0
var hand_scroll: ScrollContainer
var focused_index := -1
var hover_anchor := Vector2.INF
var focus_motion: Tween
var reduce_motion := false
var focus_from: Array[Vector2] = []
var focus_to: Array[Vector2] = []
var mix := 1.0
var plate_origin := 0.0
var plate_target := 0.0
var plate_from_y := -1.0
var quote_for_item: Callable
var plate := PanelContainer.new()
var series_line := Label.new()
var name_line := Label.new()
var attributes := Label.new()
var note := Label.new()


func _ready() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	hand_scroll = get_parent() as ScrollContainer
	hand_scroll.resized.connect(_fit)
	mouse_exited.connect(func(): _focus_item(-1))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",0)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var style := VisualStyle.pixel_box(VisualStyle.DARK_2,VisualStyle.AMBER,1)
	for side in [SIDE_LEFT,SIDE_RIGHT]: style.set_content_margin(side,10)
	for side in [SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,5)
	plate.add_theme_stylebox_override("panel",style)
	plate.add_child(column)
	add_child(plate)
	for line: Label in [series_line,name_line,attributes,note]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = MOUSE_FILTER_IGNORE
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size",19 if line==name_line else 13)
		line.add_theme_color_override("font_color",VisualStyle.YELLOW if line==series_line else VisualStyle.WHITE if line==name_line else VisualStyle.SOFT)
		column.add_child(line)
	plate.hide()
	resized.connect(queue_redraw)
	_fit()


func present(cards: Array[Dictionary], selected_id: String) -> void:
	pressed_index = -1
	var previous := str(items[focused_index].id) if focused_index>=0 else ""
	if focus_motion: focus_motion.kill()
	items = cards
	focused_index = -1
	hover_anchor = Vector2.INF
	plate.hide()
	focus_from.resize(items.size())
	focus_from.fill(Vector2.ZERO)
	focus_to = focus_from.duplicate()
	mix = 1.0
	highlighted = 0
	for i in items.size():
		if items[i].id == selected_id: highlighted = i
	_fit()
	for i in items.size():
		if items[i].id == previous:
			_focus_item(i)
			break
	_describe()


func _fit() -> void:
	if hand_scroll == null: return
	viewport_width = hand_scroll.size.x
	custom_minimum_size.x = maxf(0, _card_edge() + GUTTER*2 + (items.size()-1)*MIN_STEP) if items.size()>1 else 0.0
	queue_redraw()


func fan_out(reduce: bool, origins := {}) -> void:
	reduce_motion = reduce
	if motion: motion.kill()
	arrivals = origins
	spread = 1.0 if reduce or items.is_empty() else 0.0
	if spread < 1.0:
		motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		motion.tween_method(_set_spread,0.0,1.0,Travel.TRAVEL)
		motion.tween_callback(func(): arrivals = {})
	queue_redraw()
	_reveal_highlight.call_deferred()


func placements() -> Dictionary:
	var result := {}
	var visible_area := hand_scroll.get_global_rect()
	for i in items.size():
		var transform := get_global_transform()*_pose(i)
		if visible_area.intersects(transform*_bounds(i)):
			result[items[i].id] = {"item":items[i], "pose":Travel.print_pose(transform,_bounds(i))}
	return result


func _set_spread(value: float) -> void:
	spread = value
	queue_redraw()


func _card_edge() -> float:
	return clampf(minf(viewport_width*0.58, (hand_scroll.size.y-92)*0.74),44,232) if hand_scroll else 180.0


func _spacing() -> float:
	var edge := _card_edge()
	return minf(edge*0.64, (size.x-edge-GUTTER*2)/maxi(1,items.size()-1))


func _focus_item(index: int) -> void:
	if index == focused_index: return
	if focus_motion: focus_motion.kill()
	var previous := focused_index
	focused_index = index
	if index<0: hover_anchor = Vector2.INF
	for i in items.size():
		focus_from[i] = focus_from[i].lerp(focus_to[i],mix)
		var distance := i-index
		var shove := signi(distance)*maxf(0.35,1.0-(absi(distance)-1)*0.12)
		focus_to[i] = Vector2(shove,1.0 if i==index else 0.0) if index>=0 else Vector2.ZERO
	if index>=0:
		highlighted = index
		var row: Dictionary = items[index]
		series_line.text = row.collection
		name_line.text = row.name
		attributes.text = row.attributes
		var value := str(quote_for_item.call(row)) if quote_for_item.is_valid() else ""
		note.text = row.note if value.is_empty() else "%s · %s" % [row.note,value]
		plate_origin = lerpf(plate_origin,plate_target,mix) if previous>=0 else float(index)
		plate_target = float(index)
		plate_from_y = plate.position.y if previous>=0 else -1.0
		_describe()
	plate.visible = index>=0
	mix = 1.0 if reduce_motion else 0.0
	if not reduce_motion:
		focus_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		focus_motion.tween_method(_blend_focus,0.0,1.0,0.32)
	queue_redraw()


func _blend_focus(value: float) -> void:
	mix = value
	queue_redraw()


func _pose(i: int) -> Transform2D:
	var edge := _card_edge()
	var step := _spacing()
	var side := (2.0*i/(items.size()-1)-1.0) if items.size()>1 else 0.0
	var amount := side*minf(1.0, (items.size()-1)/5.0)
	var offset := Vector2((i-(items.size()-1)*0.5)*step,amount*amount*edge*0.18)
	var highlight := focus_from[i].lerp(focus_to[i],mix)
	var center := Vector2(size.x*0.5,(size.y-88)*0.53) + offset
	center.x += highlight.x * clampf(edge-step,edge*0.18,edge*0.60)
	center.y -= highlight.y * edge*0.10
	var target := Transform2D(deg_to_rad(16.0)*amount*(1.0-highlight.y),Vector2.ONE*(1.0+highlight.y*0.05),0,center)
	if spread >= 1.0: return target
	var start := target
	if arrivals.has(items[i].id):
		var source: Transform2D = arrivals[items[i].id].pose
		start = get_global_transform().affine_inverse()*source*Travel.print_pose(Transform2D.IDENTITY,_bounds(i)).affine_inverse()
	else:
		start.origin = Vector2(center.x-offset.x*0.32,size.y+edge*0.58)
		start = start.scaled_local(Vector2.ONE*0.85)
	return start.interpolate_with(target,spread)


func _bounds(i: int) -> Rect2:
	var dimensions := ItemArt.physical_size(items[i])
	var edge := _card_edge()
	if items[i].get("box",false):
		edge = clampf(edge * maxf(dimensions.x,dimensions.y) / ItemArt.PACKAGE_LENGTH.booster,minf(edge,76.0),edge)
	var fitted := dimensions * (edge/maxf(dimensions.x,dimensions.y))
	return Rect2(-fitted*0.5,fitted)


func _draw_card(i: int, lifted: bool) -> void:
	var pose := _pose(i)
	var left := float(hand_scroll.scroll_horizontal)
	if pose.origin.x+_card_edge()<left or pose.origin.x-_card_edge()>left+viewport_width: return
	draw_set_transform_matrix(pose)
	var rect := _bounds(i)
	if lifted:
		draw_rect(rect.grow(3),Color("#e6c78a"),false,2.0,true)
	ItemArt.draw(self,items[i],rect,false,reduce_motion)


func _draw() -> void:
	if hand_scroll == null: return
	var left := float(hand_scroll.scroll_horizontal)
	if not items.is_empty():
		var top := focused_index if focused_index>=0 else items.size()/2
		for i in top: _draw_card(i,false)
		for i in range(items.size()-1,top,-1): _draw_card(i,false)
		_draw_card(top,focused_index>=0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if items.is_empty():
		draw_string(get_theme_default_font(),Vector2(left,size.y*0.50),"Your hand is empty",HORIZONTAL_ALIGNMENT_CENTER,viewport_width,21,Color("#fff1d5"))
	elif plate.visible:
		var width := minf(330,maxf(1,viewport_width-12))
		plate.size = Vector2(width,0)
		var slot := lerpf(plate_origin,plate_target,mix)
		var x := size.x*0.5 + (slot-(items.size()-1)*0.5)*_spacing()*spread
		var card := _pose(focused_index) * _bounds(focused_index)
		var y := minf(card.end.y+8,size.y-plate.size.y-4)
		plate.position = Vector2(clampf(x-width*0.5,left+6,left+viewport_width-width-6),lerpf(plate_from_y,y,mix) if plate_from_y>=0 else y)


func _hit(point: Vector2) -> int:
	if items.is_empty(): return -1
	# The plate is drawn above the fan. Keep the original hover point active
	# while its print lifts away from the pointer.
	if focused_index>=0 and (plate.get_rect().has_point(point) or point.distance_to(hover_anchor)<=8.0):
		return focused_index
	var top := focused_index if focused_index>=0 else items.size()/2
	if _bounds(top).has_point(_pose(top).affine_inverse()*point): return top
	for i in range(top+1,items.size()):
		if _bounds(i).has_point(_pose(i).affine_inverse()*point): return i
	for i in range(top-1,-1,-1):
		if _bounds(i).has_point(_pose(i).affine_inverse()*point): return i
	return -1


func _describe() -> void:
	accessibility_name = "Your ticket hand"
	if items.is_empty(): accessibility_description = "Empty"; return
	var row: Dictionary = items[highlighted]
	accessibility_description = "%s. %s. %s. %s. %d of %d. Arrow keys to browse, Enter to open." % [row.collection,row.name,row.attributes,note.text if focused_index>=0 else row.note,highlighted+1,items.size()]


func _reveal_highlight() -> void:
	if items.is_empty() or hand_scroll == null: return
	var x := size.x*0.5 + (highlighted-(items.size()-1)*0.5)*_spacing()
	var margin := _card_edge()*0.56
	var left := float(hand_scroll.scroll_horizontal)
	if x-margin<left: hand_scroll.scroll_horizontal = floori(x-margin)
	elif x+margin>left+viewport_width: hand_scroll.scroll_horizontal = ceili(x+margin-viewport_width)


func _grip_pack(point: Vector2, pointer: int) -> bool:
	var index := _hit(point)
	if index<0 or items[index].get("product","")!="pack": return false
	var frame := _bounds(index)
	var uv := (_pose(index).affine_inverse()*point-frame.position)/frame.size
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv): return false
	# Leave horizontal browsing available in a crowded hand. The top crimp
	# always lifts a pack and carries the same finger into the opening.
	if pointer>=0 and size.x>viewport_width+1 and uv.y>0.21: return false
	pressed_index = -1
	accept_event()
	pack_gripped.emit(index,pointer,get_global_transform()*point,uv)
	return true


func _gui_input(event: InputEvent) -> void:
	if items.is_empty(): return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if _grip_pack(event.position,event.index): return
	if event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0:
			if event.global_position.distance_to(press_position)>8:
				pressed_index = -1
				hand_scroll.scroll_horizontal = roundi(press_scroll + press_position.x-event.global_position.x)
				accept_event()
			return
		var index := _hit(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if index>=0 else CURSOR_ARROW
		if index>=0:
			if index!=focused_index: hover_anchor = event.position
			_focus_item(index)
		elif focused_index>=0 and not plate.get_rect().has_point(event.position):
			var pose := _pose(focused_index)
			var margin := minf(36,_card_edge()*0.24)
			if not _bounds(focused_index).grow(margin).has_point(pose.affine_inverse()*event.position):
				_focus_item(-1)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.canceled:
			pressed_index = -1
			accept_event()
			return
		if event.pressed:
			if event.device!=InputEvent.DEVICE_ID_EMULATION and _grip_pack(event.position,-1): return
			pressed_index = _hit(event.position)
			_focus_item(pressed_index)
			press_position = event.global_position
			press_scroll = hand_scroll.scroll_horizontal
		else:
			var index := pressed_index
			pressed_index = -1
			if index>=0 and event.global_position.distance_to(press_position)<=8:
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
		hover_anchor = Vector2.INF
		_focus_item(highlighted)
		_reveal_highlight()
		_describe()
		queue_redraw()
		accept_event()
