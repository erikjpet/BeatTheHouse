extends WorldMapCanvas

signal arrival_requested(progress: float)

const GOLD := Color("#ffd27d")
const AQUA := Color("#70f5df")
const GLASS := Color("#0e1725")
var cursor: Dictionary = {}
var visits := {}
var captions: Array[Dictionary] = []


func _ready() -> void:
	super()
	layout_changed.connect(_place_captions)
	tooltip_text = "Select a stop to seek. Drag to pan or scroll to zoom. Double-click the map to fit the route."


func set_run_report_replay(frames: Array, reduced: bool, segments: Array = []) -> void:
	super(frames,reduced,segments)
	visits.clear()
	for i in frames.size():
		var id := str(frames[i].get("node_id",""))
		if id.is_empty(): continue
		if not visits.has(id): visits[id] = []
		visits[id].append(i)
	_place_captions()


func _compute_map_view_bounds() -> Rect2:
	if navigation_user_view_active: return navigation_user_view_bounds
	var bounds := super()
	var center := bounds.get_center()
	var aspect := maxf(0.01,_normalized_view_aspect())
	# Expand the camera aperture around every visited stop; retain street-map proportions.
	if bounds.size.aspect()<aspect: bounds.size.x = minf(1,bounds.size.y*aspect)
	else: bounds.size.y = minf(1,bounds.size.x/aspect)
	bounds.position = (center-bounds.size*0.5).clamp(Vector2.ZERO,Vector2.ONE-bounds.size)
	return bounds


func _background_destination_rect(rect: Rect2, bounds: Rect2) -> Rect2:
	var texture := _background_texture()
	if not texture: return rect
	return _aspect_fitted_destination_rect(rect,texture.get_size()*bounds.size)


func _place_captions() -> void:
	captions.clear()
	if size.x<8 or size.y<8: return
	var font := ThemeDB.fallback_font
	var used: Array[Rect2] = []
	for id in visits:
		if node_screen_position_cache.has(id):
			var pin: Vector2 = node_screen_position_cache[id]
			used.append(Rect2(pin-Vector2(15,15),Vector2(30,30)))
	for id in visits:
		if not node_screen_position_cache.has(id): continue
		var at: Vector2 = node_screen_position_cache[id]
		if not Rect2(Vector2.ZERO,size).has_point(at): continue
		var first: int = visits[id][0]
		var label := str(replay_keyframes[first].get("label",id))
		var icon := _texture_for_node(nodes_by_id_cache.get(id,{}))
		var extra := 31.0 if icon else 12.0
		var dims := Vector2(minf(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+extra,size.x*0.40),23)
		var offsets := [Vector2(18,-dims.y/2),Vector2(-18-dims.x,-dims.y/2),Vector2(-dims.x/2,-18-dims.y),Vector2(-dims.x/2,18)]
		for offset: Vector2 in offsets:
			var r := Rect2(at+offset,dims)
			if not Rect2(Vector2(2,2),size-Vector2(4,4)).encloses(r): continue
			if used.any(func(other: Rect2): return other.intersects(r)): continue
			captions.append({"id":id,"rect":r,"label":label,"icon":icon})
			used.append(r.grow(2))
			break


func _stop_at(at: Vector2) -> String:
	var best := 17.0
	var result := ""
	for id in visits:
		if not node_screen_position_cache.has(id): continue
		var dist := at.distance_to(node_screen_position_cache[id])
		if dist<=best:
			best = dist
			result = str(id)
	if result.is_empty():
		for card in captions:
			if (card.rect as Rect2).has_point(at): return card.id
	return result


func _get_tooltip(at: Vector2) -> String:
	var id := _stop_at(at)
	if id.is_empty(): return tooltip_text
	var lines := PackedStringArray()
	for i: int in visits[id]:
		var frame: Dictionary = replay_keyframes[i]
		lines.append("%02d   %s · %s" % [i+1,frame.get("label",id),RunReportViewModel.format_game_clock(int(frame.get("game_clock_minutes",RunState.GAME_CLOCK_START_MINUTE)))])
	return "\n".join(lines)


func _select_stop(at: Vector2) -> void:
	var id := _stop_at(at)
	if id.is_empty(): return
	var selected: int = visits[id][0]
	for i: int in visits[id]:
		if float(replay_keyframes[i].get("progress",0))>replay_progress+0.00001:
			selected = i
			break
	arrival_requested.emit(float(replay_keyframes[selected].get("progress",0)))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch and not event.pressed and navigation_drag_active:
		var moved := end_navigation_drag()
		if not moved and not event.canceled: _select_stop(event.position)
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and event.double_click and _stop_at(event.position).is_empty():
			reset_navigation_view()
			accept_event()
			return
		if not event.pressed and navigation_drag_active:
			var moved := end_navigation_drag()
			if not moved and not event.canceled: _select_stop(event.position)
			accept_event()
			return
	super(event)


func _draw() -> void:
	_ensure_layout_cache()
	var face := Rect2(Vector2.ZERO,size)
	_draw_background(face)
	# The complete itinerary remains behind the played portion, including return trips.
	for i in range(1,replay_keyframes.size()):
		var a_id := str(replay_keyframes[i-1].get("node_id",""))
		var b_id := str(replay_keyframes[i].get("node_id",""))
		if not node_screen_position_cache.has(a_id) or not node_screen_position_cache.has(b_id): continue
		var a: Vector2 = node_screen_position_cache[a_id]
		var b: Vector2 = node_screen_position_cache[b_id]
		if a.distance_to(b)<1: continue
		draw_line(a,b,Color("#161322"),7,true)
		draw_dashed_line(a,b,Color("#e3c282"),2,7,true)
		var amount := 0.0
		if i<=int(cursor.get("leg_index",0)): amount = 1
		elif i==int(cursor.get("leg_index",0))+1 and cursor.get("phase")=="travel":
			amount = float(cursor.get("amount",0))
		if amount>0: draw_line(a,a.lerp(b,amount),GOLD,3,true)
		if a.distance_to(b)>64:
			var dir := a.direction_to(b)
			var tip := a.lerp(b,0.58)
			draw_colored_polygon(PackedVector2Array([tip+dir*5,tip-dir*4+dir.orthogonal()*4,tip-dir*4-dir.orthogonal()*4]),GOLD)
	for card in captions:
		var rect: Rect2 = card.rect
		draw_rect(rect,Color("#0b1420",0.94))
		draw_rect(Rect2(rect.position,Vector2(2,rect.size.y)),GOLD)
		var text_x := 6.0
		if card.icon:
			draw_texture_rect(card.icon,Rect2(rect.position+Vector2(4,2),Vector2(19,19)),false)
			text_x = 25.0
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(text_x,16),card.label,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-text_x-4,13,Color("#fff1cf"))
	for id in visits:
		if not node_screen_position_cache.has(id): continue
		var at: Vector2 = node_screen_position_cache[id]
		if not face.grow(20).has_point(at): continue
		var number: int = visits[id][0]+1
		if cursor.get("phase")=="dwell" and str(id)==str(cursor.get("from_id","")): number=int(cursor.get("leg_index",0))+1
		draw_circle(at,13,GLASS)
		draw_arc(at,12,0,TAU,32,GOLD,2,true)
		draw_string(ThemeDB.fallback_font,at+Vector2(-12,5),str(number),HORIZONTAL_ALIGNMENT_CENTER,24,13,Color.WHITE)
	var from := str(cursor.get("from_id",""))
	var to := str(cursor.get("to_id",from))
	if node_screen_position_cache.has(from) and node_screen_position_cache.has(to):
		var at: Vector2 = node_screen_position_cache[from]
		at = at.lerp(node_screen_position_cache[to],float(cursor.get("amount",0)))
		draw_arc(at,17,0,TAU,48,Color(AQUA,0.23),5,true)
		draw_arc(at,16,0,TAU,48,AQUA,2,true)
		if cursor.get("phase")=="travel":
			draw_colored_polygon(PackedVector2Array([at+Vector2.UP*6,at+Vector2.RIGHT*6,at+Vector2.DOWN*6,at+Vector2.LEFT*6]),AQUA)
	draw_rect(face.grow(-0.5),Color("#507775"),false,1)
