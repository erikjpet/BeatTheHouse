extends Control

signal chosen(index: int)
signal pack_gripped(index: int, pointer: int, window_point: Vector2, uv: Vector2)

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Travel := preload("res://scripts/ui/scratch_mat_motion.gd")
const SECTION_NAMES := {"ticket":"Tickets", "booster":"Boxes", "bundle":"Bundles", "pack":"Packs"}
const MAX_COLUMNS := 10
const GUTTER := 12.0
const HEADER := 28.0
const CAPTION := 19.0
const DETAIL_HEIGHT := 86.0

var items: Array[Dictionary] = []
var highlighted := 0
var focused_index := -1
var pressed_index := -1
var press_position := Vector2.ZERO
var press_scroll := 0
var pointer_id := -2
var plate_pressed := false
var hand_scroll: ScrollContainer
var viewport_width := 0.0
var largest_item_edge := 1.0
var columns := 1
var cells: Array[Rect2] = []
var rows: Array[Vector2i] = []
var row_for_item: Array[int] = []
var headings: Dictionary = {}
var arrivals := {}
var spread := 1.0
var motion: Tween
var focus_motion: Tween
var reduce_motion := false
var lift := 1.0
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
	plate.hide()
	_fit()


func present(cards: Array[Dictionary], selected_id: String) -> void:
	var previous := str(items[focused_index].id) if focused_index >= 0 else ""
	pressed_index = -1
	pointer_id = -2
	plate_pressed = false
	focused_index = -1
	highlighted = 0
	items = cards
	largest_item_edge = 1.0
	for i in cards.size():
		var stock := ItemArt.physical_size(cards[i])
		largest_item_edge = maxf(largest_item_edge,maxf(stock.x,stock.y))
		if cards[i].id == selected_id: highlighted = i
	_fit()
	var previous_index := items.find_custom(func(card): return card.id == previous)
	if not items.is_empty(): _focus_item(previous_index if previous_index >= 0 and selected_id.is_empty() else highlighted)
	_show_plate()
	_describe()


func _fit() -> void:
	if hand_scroll == null: return
	viewport_width = maxf(1,hand_scroll.size.x-hand_scroll.get_v_scroll_bar().get_combined_minimum_size().x)
	var field := maxf(1,viewport_width-GUTTER*2)
	columns = clampi(floori(field/92),1,MAX_COLUMNS)
	cells.clear()
	rows.clear()
	row_for_item.clear()
	headings.clear()
	var width := minf(208,field/clampi(items.size(),1,columns))
	var height := clampf(minf(width,hand_scroll.size.y*0.73),55,183)
	var y := GUTTER
	var start := 0
	while start < items.size():
		var kind := str(items[start].get("product","ticket"))
		var end := start+1
		while end < items.size() and str(items[end].get("product","ticket")) == kind: end += 1
		headings[y] = "%s  ·  %d" % [SECTION_NAMES.get(kind,"Items"),end-start]
		y += HEADER
		for first in range(start,end,columns):
			var count := mini(columns,end-first)
			var left := (viewport_width-width*mini(columns,end-start))*0.5
			for col in count:
				cells.append(Rect2(left+width*col,y,width,height))
				row_for_item.append(rows.size())
			rows.append(Vector2i(first,count))
			y += height+CAPTION+8
		start = end
	custom_minimum_size = Vector2(0,y+GUTTER)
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
	for i in cells.size():
		var transform := get_global_transform()*_pose(i)
		if visible_area.intersects(transform*_bounds(i)):
			result[items[i].id] = {"item":items[i], "pose":Travel.print_pose(transform,_bounds(i))}
	return result


func _set_spread(value: float) -> void:
	spread = value
	queue_redraw()


func _focus_item(index: int) -> void:
	if index == focused_index: return
	if focus_motion: focus_motion.kill()
	focused_index = index
	if index >= 0:
		highlighted = index
		var item: Dictionary = items[index]
		series_line.text = item.collection
		name_line.text = item.name
		attributes.text = item.attributes
		var value := str(quote_for_item.call(item)) if quote_for_item.is_valid() else ""
		note.text = item.note if value.is_empty() else "%s · %s" % [item.note,value]
		lift = 1.0 if reduce_motion else 0.0
		if not reduce_motion:
			focus_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			focus_motion.tween_method(_set_lift,0.0,1.0,0.18)
	_show_plate()
	_describe()
	queue_redraw()


func _show_plate() -> void:
	plate.visible = hand_scroll.is_visible_in_tree() and focused_index >= 0


func _set_lift(value: float) -> void:
	lift = value
	queue_redraw()


func _pose(i: int) -> Transform2D:
	var cell := cells[i]
	var row := rows[row_for_item[i]]
	var fan := 0.0 if row.y == 1 else (2.0*(i-row.x)/(row.y-1)-1)*minf(1,(row.y-1)*0.2)
	var raised := lift if focused_index == i else 0.0
	var center := cell.get_center()+Vector2(0,absf(fan)*2-raised*3)
	var target := Transform2D(deg_to_rad(fan*6*(1-raised)),Vector2.ONE*(1+raised*0.04),0,center)
	if spread >= 1: return target
	var start := target
	if arrivals.has(items[i].id):
		start = get_global_transform().affine_inverse()*arrivals[items[i].id].pose*Travel.print_pose(Transform2D.IDENTITY,_bounds(i)).affine_inverse()
	else:
		start.origin += Vector2(-fan*cell.size.x*0.12,cell.size.y*0.3)
		start = start.scaled_local(Vector2.ONE*0.85)
	return start.interpolate_with(target,spread)


func _bounds(i: int) -> Rect2:
	var cell := cells[i]
	var edge := maxf(1,minf(cell.size.x-12,cell.size.y-12))
	var fitted := ItemArt.physical_size(items[i])*(edge/largest_item_edge)
	return Rect2(-fitted*0.5,fitted)


func _draw() -> void:
	if hand_scroll == null: return
	var view := Rect2(0,hand_scroll.scroll_vertical,viewport_width,hand_scroll.size.y)
	var font := get_theme_default_font()
	for y: float in headings:
		if y+HEADER < view.position.y or y > view.end.y: continue
		draw_string(font,Vector2(GUTTER+3,y+18),headings[y],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#fff1d5"))
		draw_line(Vector2(GUTTER,y+HEADER-3),Vector2(viewport_width-GUTTER,y+HEADER-3),Color("#baa37d"),1)
	for i in cells.size():
		var cell := cells[i]
		if not view.intersects(cell.grow(CAPTION)): continue
		draw_set_transform_matrix(_pose(i))
		var rect := _bounds(i)
		if focused_index == i: draw_rect(rect.grow(2),Color("#e6c78a"),false,1.5,true)
		ItemArt.draw(self,items[i],rect,false,reduce_motion)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var caption := str(items[i].name)
		if items[i].get("box",false):
			caption = str(items[i].edition)
			if str(items[i].id).is_valid_int(): caption += " #%s" % items[i].id
		draw_string_outline(font,Vector2(cell.position.x,cell.end.y+13),caption,HORIZONTAL_ALIGNMENT_CENTER,cell.size.x,13,3,Color("#272521"))
		draw_string(font,Vector2(cell.position.x,cell.end.y+13),caption,HORIZONTAL_ALIGNMENT_CENTER,cell.size.x,13,Color("#fff1d5"))
	if items.is_empty():
		draw_string(font,Vector2(0,hand_scroll.size.y*0.5),"Your hand is empty",HORIZONTAL_ALIGNMENT_CENTER,viewport_width,21,Color("#fff1d5"))


func _hit(point: Vector2) -> int:
	for i in cells.size():
		if cells[i].grow_side(SIDE_BOTTOM,CAPTION).has_point(point): return i
	return -1


func _describe() -> void:
	accessibility_name = "Your ticket hand"
	if items.is_empty(): accessibility_description = "Empty"; return
	var item := items[highlighted]
	accessibility_description = "%s. %s. %s. %s. %d of %d. Arrow keys to browse, Enter to open." % [item.collection,item.name,item.attributes,item.note,highlighted+1,items.size()]


func _reveal_highlight() -> void:
	if items.is_empty() or hand_scroll == null: return
	var cell := cells[highlighted].grow_side(SIDE_BOTTOM,CAPTION)
	var top := hand_scroll.scroll_vertical
	if cell.position.y < top: hand_scroll.scroll_vertical = floori(cell.position.y-GUTTER)
	elif cell.end.y > top+hand_scroll.size.y: hand_scroll.scroll_vertical = ceili(cell.end.y-hand_scroll.size.y+GUTTER)


func _plate_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			plate_pressed = not event.canceled
		else:
			var activate: bool = plate_pressed and not event.canceled and plate.get_local_rect().has_point(event.position)
			plate_pressed = false
			if activate and focused_index >= 0: chosen.emit(focused_index)
		plate.accept_event()


func _press(point: Vector2, pointer: int) -> void:
	pointer_id = pointer
	press_position = get_global_transform()*point
	press_scroll = hand_scroll.scroll_vertical
	pressed_index = _hit(point)
	_focus_item(pressed_index)
	if pressed_index >= 0 and items[pressed_index].get("product","") == "pack":
		var rect := _bounds(pressed_index)
		var uv := (_pose(pressed_index).affine_inverse()*point-rect.position)/rect.size
		# A finger can scroll a tall hand from a pack's body. Its crimp still lifts immediately.
		if Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv) and (pointer < 0 or size.y <= hand_scroll.size.y+1 or uv.y <= 0.21):
			var index := pressed_index
			pressed_index = -1
			pointer_id = -2
			accept_event()
			pack_gripped.emit(index,pointer,press_position,uv)


func _drag(point: Vector2) -> void:
	var delta := get_global_transform()*point-press_position
	if delta.length() > 8 or pressed_index < 0:
		pressed_index = -1
		hand_scroll.scroll_vertical = roundi(press_scroll-delta.y)


func _release(point: Vector2, canceled: bool) -> void:
	var index := pressed_index
	pressed_index = -1
	pointer_id = -2
	if not canceled and index >= 0 and press_position.distance_to(get_global_transform()*point) <= 8 and _hit(point) == index:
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
		elif event.button_mask == 0:
			var hovered := _hit(event.position)
			if hovered >= 0: _focus_item(hovered)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		chosen.emit(highlighted)
	else:
		var row_index := row_for_item[highlighted]
		if event.is_action_pressed("ui_home"): highlighted = 0
		elif event.is_action_pressed("ui_end"): highlighted = items.size()-1
		elif event.is_action_pressed("ui_left",true): highlighted = maxi(0,highlighted-1)
		elif event.is_action_pressed("ui_right",true): highlighted = mini(items.size()-1,highlighted+1)
		elif event.is_action_pressed("ui_up",true) or event.is_action_pressed("ui_down",true):
			var col := highlighted-rows[row_index].x
			var direction := -1 if event.is_action_pressed("ui_up",true) else 1
			var next := rows[clampi(row_index+direction,0,rows.size()-1)]
			highlighted = next.x+mini(col,next.y-1)
		else: return
		_focus_item(highlighted)
		_reveal_highlight()
		accept_event()
