extends Control

signal chosen(index: int)
signal showcase_changed
signal pack_gripped(index: int, pointer: int, window_point: Vector2, uv: Vector2)

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Travel := preload("res://scripts/ui/scratch_mat_motion.gd")
const MAX_COLUMNS := 10
const GUTTER := 14.0
const DETAIL_HEIGHT := 105.0

var items: Array[Dictionary] = []
var highlighted := 0
var focused_index := -1
var pressed_index := -1
var press_position := Vector2.ZERO
var press_scroll := 0
var pointer_id := -2
var drag_axis := Vector2.ZERO
var plate_pressed := false
var hover_anchor := Vector2.INF
var hover_uv := Vector2.ZERO
var hand_scroll: ScrollContainer
var viewport_width := 0.0
var columns := 1
var resting_bottom := 0.0
var stock_sizes: Array[Vector2] = []
var largest_item_edge := 1.0
var frames: Array[Rect2] = []
var resting: Array[Transform2D] = []
var draw_order: Array[int] = []
var offsets_from: Array[Vector2] = []
var offsets_to: Array[Vector2] = []
var blend := 1.0
var plate_from_x := 0.0
var arrivals := {}
var spread := 1.0
var motion: Tween
var focus_motion: Tween
var scroll_motion: Tween
var reduce_motion := false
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
	resized.connect(_fit)
	hand_scroll.visibility_changed.connect(_show_plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",0)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	plate.mouse_filter = MOUSE_FILTER_STOP
	plate.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	plate.gui_input.connect(_plate_input)
	var style := VisualStyle.pixel_box(VisualStyle.DARK_2,VisualStyle.AMBER,1)
	for side in [SIDE_LEFT,SIDE_RIGHT]: style.set_content_margin(side,8)
	for side in [SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,3)
	plate.add_theme_stylebox_override("panel",style)
	plate.add_child(column)
	for label: Label in [series_line,name_line,attributes,note]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.add_theme_font_size_override("font_size",17 if label == name_line else 13)
		label.add_theme_color_override("font_color",VisualStyle.YELLOW if label == series_line else VisualStyle.WHITE if label == name_line else VisualStyle.SOFT)
		column.add_child(label)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate.minimum_size_changed.connect(queue_redraw)
	plate.hide()
	_fit()


func present(cards: Array[Dictionary], selected_id: String) -> void:
	var previous := str(items[focused_index].id) if focused_index >= 0 else ""
	if focus_motion: focus_motion.kill()
	if scroll_motion: scroll_motion.kill()
	pressed_index = -1
	pointer_id = -2
	hover_anchor = Vector2.INF
	plate_pressed = false
	focused_index = -1
	highlighted = 0
	items = cards
	stock_sizes.clear()
	largest_item_edge = 1.0
	for card in cards:
		var stock := ItemArt.physical_size(card)
		stock_sizes.append(stock)
		largest_item_edge = maxf(largest_item_edge,maxf(stock.x,stock.y))
	offsets_from.resize(items.size())
	offsets_from.fill(Vector2.ZERO)
	offsets_to = offsets_from.duplicate()
	blend = 1.0
	_fit()
	var restore := selected_id if not selected_id.is_empty() else previous
	var index := items.find_custom(func(card): return card.id == restore)
	if index >= 0: _focus_item(index,true)
	_show_plate()
	_describe()


func _fit() -> void:
	if hand_scroll == null: return
	viewport_width = maxf(1,size.x)
	var field := maxf(1,viewport_width-GUTTER*2)
	var edge := clampf(minf(field*0.52,hand_scroll.size.y*0.78),46,278)
	columns = clampi(1+floori((field-edge)/maxf(38,edge*0.23)),1,MAX_COLUMNS)
	frames.clear()
	resting.clear()
	for stock in stock_sizes:
		var extent := stock*(edge/largest_item_edge)
		frames.append(Rect2(-extent*0.5,extent))
	var y := GUTTER+edge*0.10
	var bottom := y
	for first in range(0,items.size(),columns):
		var count := mini(columns,items.size()-first)
		var row_height := 0.0
		var span := 0.0
		var steps: Array[float] = []
		for col in count:
			var extent := frames[first+col].size
			row_height = maxf(row_height,extent.y)
			if col > 0:
				var previous_width := frames[first+col-1].size.x
				# A wide carton should still leave the middle of a much smaller print accessible.
				var step := maxf((previous_width+extent.x)*0.30,maxf(previous_width,extent.x)*0.58)
				steps.append(step)
				span += step
		var ends := (frames[first].size.x+frames[first+count-1].size.x)*0.5
		var squeeze := clampf((field-ends-edge*0.16)/maxf(1,span),0.0,1.0)
		var x := (viewport_width-span*squeeze)*0.5+(frames[first].size.x-frames[first+count-1].size.x)*0.25
		for col in count:
			var frame := frames[first+col]
			var side := (2.0*col-(count-1))/maxi(5,count-1)
			var center := Vector2(x, y + (row_height-frame.size.y)*0.28 + frame.size.y*0.5 + side*side*row_height*0.15)
			var pose := Transform2D(deg_to_rad(14.0)*side,center)
			resting.append(pose)
			bottom = maxf(bottom,(pose*frame).end.y)
			if col < steps.size(): x += steps[col]*squeeze
		y += row_height*0.53
	custom_minimum_size.y = ceilf(bottom+GUTTER)
	var pad := maxf(0,(hand_scroll.size.y-custom_minimum_size.y)*0.5)
	if focused_index >= 0: _fit_slip()
	resting_bottom = bottom+pad
	for i in resting.size(): resting[i].origin.y += pad
	_set_focus_targets()
	_order_fans()
	queue_redraw()


func _set_focus_targets() -> void:
	# Part the selected fan only. The other rows keep their stacking and spacing.
	offsets_to.fill(Vector2.ZERO)
	if focused_index < 0: return
	var first := focused_index-focused_index%columns
	for i in range(first,mini(first+columns,items.size())):
		var distance := i-focused_index
		var falloff := maxf(0.25,1.0-absi(distance)*0.10)
		offsets_to[i] = Vector2(signi(distance)*frames[focused_index].size.x*0.43*falloff,1.0 if distance==0 else 0.0)


func _order_fans() -> void:
	draw_order.clear()
	for first in range(0,items.size(),columns):
		var count := mini(columns,items.size()-first)
		var crown := focused_index if focused_index >= first and focused_index < first+count else first+floori(count*0.5)
		for i in range(first,crown): draw_order.append(i)
		for i in range(first+count-1,crown,-1): draw_order.append(i)
		if crown != focused_index: draw_order.append(crown)
	if focused_index >= 0: draw_order.append(focused_index)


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
	for i in draw_order:
		var transform := get_global_transform()*_pose(i)
		if visible_area.intersects(transform*_bounds(i)):
			result[items[i].id] = {"item":items[i], "pose":Travel.print_pose(transform,_bounds(i))}
	return result


func _set_spread(value: float) -> void:
	spread = value
	queue_redraw()


func _focus_item(index: int, immediate := false) -> void:
	if index == focused_index: return
	if focus_motion: focus_motion.kill()
	var had_focus := focused_index >= 0
	plate_from_x = plate.position.x+plate.size.x*0.5
	focused_index = index
	for i in items.size():
		offsets_from[i] = offsets_from[i].lerp(offsets_to[i],blend)
	_set_focus_targets()
	_order_fans()
	if index >= 0:
		highlighted = index
		var item := items[index]
		series_line.text = item.collection
		name_line.text = item.name
		attributes.text = item.attributes
		if item.get("box",false) and str(item.id).is_valid_int(): attributes.text += " · #%s" % item.id
		var value := str(quote_for_item.call(item)) if quote_for_item.is_valid() else ""
		note.text = item.note if value.is_empty() else "%s · %s" % [item.note,value]
		_fit_slip()
		if not had_focus: plate_from_x = resting[index].origin.x
	blend = 1.0 if reduce_motion or immediate else 0.0
	if blend < 1.0:
		focus_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		focus_motion.tween_method(_blend_focus,0.0,1.0,Travel.TRAVEL)
	_show_plate()
	_describe()
	showcase_changed.emit()
	queue_redraw()


func _fit_slip() -> void:
	var width := maxf(1,minf(520,viewport_width-8))
	var panel := plate.get_theme_stylebox("panel")
	var text_width := maxf(1,width-panel.get_minimum_size().x)
	var font := note.get_theme_font("font")
	var wrapped := font.get_multiline_string_size(note.text,HORIZONTAL_ALIGNMENT_CENTER,text_width,note.get_theme_font_size("font_size"))
	note.custom_minimum_size.y = ceilf(wrapped.y)
	plate.size = Vector2(width,plate.get_combined_minimum_size().y)


func _show_plate() -> void:
	plate.visible = hand_scroll.is_visible_in_tree() and focused_index >= 0


func _blend_focus(value: float) -> void:
	blend = value
	queue_redraw()


func _pose(i: int) -> Transform2D:
	var offset := offsets_from[i].lerp(offsets_to[i],blend)
	var frame := frames[i]
	var center := resting[i].origin
	var margin := minf(center.x,minf(viewport_width-center.x,frame.size.x*0.55+GUTTER))
	center.x = clampf(center.x+offset.x,margin,viewport_width-margin)
	center.y -= offset.y*frame.size.y*0.12
	var target := Transform2D(resting[i].get_rotation()*(1-offset.y),Vector2.ONE*(1+offset.y*0.09),0,center)
	if spread >= 1: return target
	var start := target
	if arrivals.has(items[i].id):
		start = get_global_transform().affine_inverse()*arrivals[items[i].id].pose*Travel.print_pose(Transform2D.IDENTITY,frame).affine_inverse()
	else:
		start.origin = Vector2(lerpf(viewport_width*0.5,center.x,0.24),hand_scroll.scroll_vertical+hand_scroll.size.y+frame.size.y*0.52)
		start = start.scaled_local(Vector2.ONE*0.85)
	return start.interpolate_with(target,spread)


func _bounds(i: int) -> Rect2:
	return frames[i]


func _draw() -> void:
	if hand_scroll == null: return
	var view := Rect2(0,hand_scroll.scroll_vertical,viewport_width,hand_scroll.size.y)
	for i in draw_order:
		var pose := _pose(i)
		if not view.intersects(pose*frames[i]): continue
		draw_set_transform_matrix(pose)
		ItemArt.draw(self,items[i],frames[i],false,reduce_motion)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if items.is_empty():
		draw_string(get_theme_default_font(),Vector2(0,hand_scroll.size.y*0.5),"Your hand is empty",HORIZONTAL_ALIGNMENT_CENTER,viewport_width,21,Color("#fff1d5"))
	elif plate.visible:
		# Container minimums settle after the labels receive their new width.
		plate.size.y = plate.get_combined_minimum_size().y
		var width := plate.size.x
		var x := lerpf(plate_from_x,_pose(focused_index).origin.x,blend)
		var y := minf(resting_bottom-hand_scroll.scroll_vertical+10,plate.get_parent_control().size.y-plate.size.y-5)
		plate.position = Vector2(clampf(x-width*0.5,4,viewport_width-width-4),maxf(0,y))


func _hit(point: Vector2) -> int:
	for n in range(draw_order.size()-1,-1,-1):
		var i := draw_order[n]
		if frames[i].has_point(_pose(i).affine_inverse()*point): return i
	return -1


func _describe() -> void:
	accessibility_name = "Your ticket hand"
	if items.is_empty(): accessibility_description = "Empty"; return
	var item := items[highlighted]
	accessibility_description = "%s. %s. %s. %s. %d of %d. Arrow keys to browse, Enter to open." % [item.collection,item.name,item.attributes,item.note,highlighted+1,items.size()]


func _reveal_highlight(animate := false) -> void:
	if items.is_empty() or hand_scroll == null: return
	var center := resting[highlighted].origin
	var margin := frames[highlighted].size.y*0.61+GUTTER
	var top := float(hand_scroll.scroll_vertical)
	var dest := clampf(top,center.y+margin-hand_scroll.size.y,center.y-margin)
	dest = clampf(dest,0,maxf(0,custom_minimum_size.y-hand_scroll.size.y))
	if scroll_motion: scroll_motion.kill()
	if animate and not reduce_motion and absf(dest-top)>1:
		scroll_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		scroll_motion.tween_property(hand_scroll,"scroll_vertical",roundi(dest),Travel.TRAVEL)
	else: hand_scroll.scroll_vertical = roundi(dest)


func _plate_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			plate_pressed = not event.canceled
		else:
			var activate: bool = plate_pressed and not event.canceled and Rect2(Vector2.ZERO,plate.size).has_point(event.position)
			plate_pressed = false
			if activate and focused_index >= 0: chosen.emit(focused_index)
		plate.accept_event()


func _press(point: Vector2, pointer: int) -> void:
	if scroll_motion: scroll_motion.kill()
	pointer_id = pointer
	drag_axis = Vector2.ZERO
	press_position = get_global_transform()*point
	press_scroll = hand_scroll.scroll_vertical
	# The fan can lift away from a stationary mouse between hover and press.
	var anchored := pointer < 0 and focused_index >= 0 and point.distance_to(hover_anchor) <= 7
	pressed_index = focused_index if anchored else _hit(point)
	var grip_pose := _pose(pressed_index) if pressed_index >= 0 else Transform2D.IDENTITY
	_focus_item(pressed_index)
	if pressed_index >= 0 and items[pressed_index].get("product","") == "pack":
		var rect := _bounds(pressed_index)
		var uv := hover_uv if anchored else (grip_pose.affine_inverse()*point-rect.position)/rect.size
		# A finger can scroll a tall hand from a pack's body. Its crimp still lifts immediately.
		if Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv) and (pointer < 0 or size.y <= hand_scroll.size.y+1 or uv.y <= 0.21):
			var index := pressed_index
			pressed_index = -1
			pointer_id = -2
			accept_event()
			pack_gripped.emit(index,pointer,press_position,uv)


func _drag(point: Vector2) -> void:
	var delta := get_global_transform()*point-press_position
	if drag_axis == Vector2.ZERO:
		if delta.length() <= 8: return
		drag_axis = Vector2.RIGHT if absf(delta.x) > absf(delta.y) else Vector2.DOWN
		pressed_index = -1
	if drag_axis == Vector2.DOWN:
		hand_scroll.scroll_vertical = roundi(press_scroll-delta.y)
	else:
		var index := _hit(point)
		if index >= 0: _focus_item(index)


func _release(point: Vector2, canceled: bool) -> void:
	var index := pressed_index
	pressed_index = -1
	pointer_id = -2
	if not canceled and index >= 0 and press_position.distance_to(get_global_transform()*point) <= 8:
		chosen.emit(index)


func _gui_input(event: InputEvent) -> void:
	if items.is_empty(): return
	if event is InputEventScreenTouch:
		if event.pressed and pointer_id == -2: _press(event.position,event.index)
		elif not event.pressed and pointer_id == event.index: _release(event.position,event.canceled)
		accept_event()
	elif event is InputEventScreenDrag and event.index == pointer_id:
		_drag(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION: return
		if event.pressed and not event.canceled: _press(event.position,-1)
		elif pointer_id == -1: _release(event.position,event.canceled)
		accept_event()
	elif event is InputEventMouseMotion:
		if pointer_id == -1 and event.button_mask & MOUSE_BUTTON_MASK_LEFT: _drag(event.position)
		elif event.button_mask == 0 and hover_anchor.distance_to(event.position) > 7:
			var hovered := _hit(event.position)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if hovered >= 0 else CURSOR_ARROW
			hover_anchor = Vector2.INF
			if hovered >= 0 and hovered != focused_index:
				hover_anchor = event.position
				hover_uv = (_pose(hovered).affine_inverse()*event.position-frames[hovered].position)/frames[hovered].size
				_focus_item(hovered)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		chosen.emit(highlighted)
	else:
		var next := highlighted
		if event.is_action_pressed("ui_home"): next = 0
		elif event.is_action_pressed("ui_end"): next = items.size()-1
		elif event.is_action_pressed("ui_left",true): next -= 1
		elif event.is_action_pressed("ui_right",true): next += 1
		elif event.is_action_pressed("ui_up",true) or event.is_action_pressed("ui_down",true):
			var direction := -1 if event.is_action_pressed("ui_up",true) else 1
			var first := (floori(float(highlighted)/columns)+direction)*columns
			if first >= 0 and first < items.size():
				next = first
				for i in range(first+1,mini(first+columns,items.size())):
					if absf(resting[i].origin.x-resting[highlighted].origin.x) < absf(resting[next].origin.x-resting[highlighted].origin.x): next = i
		else: return
		hover_anchor = Vector2.INF
		_focus_item(clampi(next,0,items.size()-1))
		_reveal_highlight(true)
		accept_event()
