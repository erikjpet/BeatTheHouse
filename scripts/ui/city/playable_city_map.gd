extends "res://scripts/ui/world_map_canvas.gd"

const Survey := preload("res://scripts/ui/city/street_survey.gd")
const Buildings := preload("res://scripts/ui/city/city_buildings.gd")
const StreetRoute := preload("res://scripts/ui/city/street_route.gd")
const TravelMarker := preload("res://scripts/ui/city/travel_marker.gd")
const PIN_SHEET := preload("res://assets/city/venue_pins.png")
const PIN_CELL := 24
# Row order in the 4-column pixel-art sheet.
const PIN_ARCHETYPES := [
	"gas_station_casino", "corner_store", "pawn_shop", "bar",
	"small_underground_casino", "kitty_cat_lounge", "motel", "motel_room",
	"grand_casino", "grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage",
]
var venue_symbols := {}

const MODEL := "res://assets/city/night_city.glb"
var survey := Survey.new()
var buildings := Buildings.new()
var city_view := SubViewport.new()
var camera := Camera3D.new()
var street := StreetRoute.new()
var rider := TravelMarker.new()
var city: Node3D
var center := Vector3(600,15,400)
var span := 460.0
var tilt := 42.0
var bearing := 10.0
var loading := false
var city_enabled := false
var city_drag := false
var drag_start := Vector2.ZERO
var drag_last := Vector2.ZERO
var dragged := false
var trip_elapsed := -1.0
var trip_duration := 0.0
var trip_mode := ""
var current_street := ""
var last_selection := ""
var view_key := ""
var framing: Tween
var start_span := 0.0
var start_center := Vector3.ZERO
var train_cars: Array[MeshInstance3D] = []
var railway := Curve3D.new()
var rail_distance := 0.0

func _ready() -> void:
	for i in PIN_ARCHETYPES.size():
		var symbol := AtlasTexture.new()
		symbol.atlas = PIN_SHEET
		symbol.region = Rect2((i % 4) * PIN_CELL, floori(i / 4.0) * PIN_CELL, PIN_CELL, PIN_CELL)
		symbol.filter_clip = true
		venue_symbols[PIN_ARCHETYPES[i]] = symbol
	super()
	city_view.world_3d = World3D.new()
	city_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	city_view.handle_input_locally = false
	add_child(city_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141622")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#bcc1d2")
	env.ambient_light_energy = .67
	city_view.world_3d.environment = env
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52,-36,0)
	key_light.light_color = Color("#ffe4d4")
	key_light.light_energy = .77
	city_view.add_child(key_light)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1
	camera.far = 2500
	city_view.add_child(camera)
	camera.current = true
	city_view.add_child(street)
	city_view.add_child(rider)
	rider.hide()
	resized.connect(_on_city_resize)

func set_map_snapshot(value: Dictionary) -> void:
	city_enabled = value.has("city_seed")
	var new_seed: int = int(value.get("city_seed",0))
	var moved := survey.layout_seed != new_seed
	survey.set_seed(new_seed)
	super(value)
	if not city_enabled:
		return
	if city == null:
		if not loading and ResourceLoader.exists(MODEL):
			loading = ResourceLoader.load_threaded_request(MODEL,"PackedScene") == OK
		return
	if moved:
		buildings.place(survey)
		view_key = ""
	_apply_snapshot()

func _process(delta: float) -> void:
	if loading and ResourceLoader.load_threaded_get_status(MODEL) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		loading = false
		if ResourceLoader.load_threaded_get_status(MODEL) == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(MODEL) as PackedScene
			if resource:
				_install_city(resource)
	if not _active_city():
		super(delta)
	elif is_visible_in_tree() or trip_elapsed >= 0:
		if not bool(snapshot.get("reduce_motion",false)):
			_move_train(delta)
		queue_redraw()

func _install_city(resource: PackedScene) -> void:
	var metric := Node3D.new()
	metric.scale = Vector3.ONE / float(survey.data.meters)
	city_view.add_child(metric)
	city = resource.instantiate()
	metric.add_child(city)
	buildings.register(city)
	buildings.place(survey)
	for anim in city.find_children("*","AnimationPlayer",true,false):
		for animation in anim.get_animation_list():
			if animation != "RESET":
				anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
				anim.play(animation)
				break
	for p: Array in survey.data.rail:
		railway.add_point(Vector3(p[0],8.9,p[1]))
	for i in 5:
		var car := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.5,2.2,7.8)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("#bc887b") if i == 0 else Color("#9094a6")
		box.material = paint
		car.mesh = box
		city_view.add_child(car)
		train_cars.append(car)
	_move_train(0)
	_on_city_resize()
	_apply_snapshot()

func _move_train(delta: float) -> void:
	var length := railway.get_baked_length()
	if length < 2:
		return
	rail_distance += delta*10
	for i in train_cars.size():
		var d := fposmod(rail_distance+length*.45-i*8.3,length)
		var p := railway.sample_baked(d)
		var next := railway.sample_baked(minf(d+1,length))
		train_cars[i].position = p
		train_cars[i].rotation.y = atan2(p.x-next.x,p.z-next.z)

func _active_city() -> bool:
	return city_enabled and is_instance_valid(city)

func allows_node_title(node_id: String) -> bool:
	return not city_enabled or (not node_id.is_empty() and node_id == snapshot.get("selected_node_id", ""))

func _texture_for_node(node: Dictionary) -> Texture2D:
	if city_enabled:
		var symbol: Texture2D = venue_symbols.get(node.get("archetype_id", node.get("id", "")))
		if symbol:
			return symbol
	return super(node)

func _archetype(node_id: String) -> String:
	return str(nodes_by_id_cache.get(node_id,{}).get("archetype_id",node_id))

func address_for_node(node_id: String) -> String:
	return str(survey.site(_archetype(node_id)).get("address","")) if city_enabled else ""

func _apply_snapshot() -> void:
	if not _active_city() or trip_elapsed >= 0:
		return
	var origin := str(snapshot.get("current_node_id",""))
	var selected := str(snapshot.get("selected_node_id",""))
	var node: Dictionary = nodes_by_id_cache.get(selected,{})
	var method := str(node.get("city_method","walk"))
	var key := "%s/%s/%s/%s/%s" % [survey.layout_seed,origin,selected,method,snapshot.get("reduce_motion",false)]
	if key == view_key:
		_rebuild_node_screen_position_cache()
		return
	var ease_selection := not view_key.is_empty() and is_visible_in_tree() and not bool(snapshot.get("reduce_motion",false))
	view_key = key
	last_selection = _archetype(selected)
	var legs := survey.route(_archetype(origin),last_selection,method) if node.get("travel_enabled",false) else []
	street.set_trip(legs,snapshot.get("reduce_motion",false))
	fit_selection(ease_selection)
	buildings.reveal(survey,last_selection,camera.global_basis.z)
	layout_changed.emit()
	queue_redraw()

func fit_selection(animate := false) -> void:
	if not _active_city():
		return
	_stop_framing()
	var previous_center := center
	var previous_span := span
	var points := PackedVector3Array()
	if street.path.point_count >= 2:
		for i in street.path.point_count:
			points.append(street.path.get_point_position(i))
	else:
		for id in nodes_by_id_cache:
			var p := survey.pin(_archetype(id))
			if p != Vector3.ZERO:
				points.append(p)
	if points.is_empty():
		return
	# Fit in camera space so both ends of a diagonal street retain margin.
	var axes := Basis(Vector3.UP,deg_to_rad(bearing)) * Basis(Vector3.RIGHT,-deg_to_rad(tilt))
	var first := axes.inverse()*points[0]
	var box := AABB(first,Vector3.ZERO)
	for p in points:
		box = box.expand(axes.inverse()*p)
	center = axes*box.get_center()
	var reserved := preview_card_inset() if street.path.point_count >= 2 else 0.0
	var aspect := maxf(size.x-reserved,1)/maxf(size.y,1)
	span = clampf(maxf(box.size.y*1.58+58,box.size.x*1.38/aspect+49),135,830)
	center += axes.x * reserved*.5*span/maxf(size.y,1)
	if street.path.point_count < 2:
		span = maxf(span,235)
		center.y += 12
	if animate:
		var destination := center
		var fitted := span
		center = previous_center
		span = previous_span
		framing = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		framing.tween_method(func(weight: float):
			center = previous_center.lerp(destination,weight)
			span = lerpf(previous_span,fitted,weight)
			_update_camera(), 0.0,1.0,.4)
	else:
		_update_camera()

func _stop_framing() -> void:
	if framing:
		framing.kill()
		framing = null

func adjust_view(command: int) -> void:
	if not _active_city():
		return
	_stop_framing()
	match command:
		0: tilt = maxf(22,tilt-8)
		1: tilt = minf(78,tilt+8)
		2: bearing = fposmod(bearing-15,360)
		3: bearing = fposmod(bearing+15,360)
		4: fit_selection()
	_update_camera()
	buildings.reveal(survey,last_selection,camera.global_basis.z)

func _update_camera() -> void:
	var yaw := deg_to_rad(bearing)
	var pitch := deg_to_rad(tilt)
	var eye := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	camera.position = center+eye*950
	camera.look_at(center,Vector3.UP)
	camera.size = span
	_rebuild_node_screen_position_cache()
	if trip_elapsed < 0:
		layout_changed.emit()
	queue_redraw()

func _on_city_resize() -> void:
	if not _active_city() or trip_elapsed >= 0 or size.x < 2 or size.y < 2:
		return
	city_view.size = Vector2i(size.round())
	fit_selection()

func _rebuild_node_screen_position_cache() -> void:
	if not _active_city() or not camera.is_inside_tree():
		super()
		return
	node_screen_position_cache.clear()
	for id in nodes_by_id_cache:
		var p := survey.pin(_archetype(id))
		node_screen_position_cache[id] = camera.unproject_position(p) if p != Vector3.ZERO else _normalized_position_from_variant(nodes_by_id_cache[id].get("position",{}))

func _draw() -> void:
	if not _active_city():
		super()
		if city_enabled and loading:
			draw_string(ThemeDB.fallback_font,Vector2(14,size.y-12),"Loading city streets…",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
		return
	draw_texture_rect(city_view.get_texture(),Rect2(Vector2.ZERO,size),false)
	_draw_nodes()
	_draw_courier_header()
	_draw_sweep_marker()

func zoom_map(step: int, local_anchor := Vector2(-1,-1)) -> bool:
	if not _active_city():
		return super(step,local_anchor)
	_stop_framing()
	var anchor := local_anchor if local_anchor.x >= 0 else size*.5
	var before := camera.project_position(anchor,950)
	span = clampf(span*pow(.82,step),60,850)
	camera.size = span
	_pan(before-camera.project_position(anchor,950))
	return true

func _pan(displacement: Vector3) -> void:
	# Intersect the two parallel camera rays with the horizontal street plane.
	displacement -= camera.global_basis.z*(displacement.y/camera.global_basis.z.y)
	var limits: Array = survey.data.bounds
	center.x = clampf(center.x+displacement.x,limits[0],limits[2])
	center.z = clampf(center.z+displacement.z,limits[1],limits[3])
	_update_camera()

func begin_navigation_drag(at: Vector2) -> void:
	if not _active_city():
		super(at)
		return
	_stop_framing()
	city_drag = true
	dragged = false
	drag_start = at
	drag_last = at

func update_navigation_drag(at: Vector2) -> bool:
	if not _active_city():
		return super(at)
	if not city_drag:
		return false
	dragged = dragged or at.distance_to(drag_start) >= NAVIGATION_DRAG_THRESHOLD
	if dragged:
		_pan(camera.project_position(drag_last,950)-camera.project_position(at,950))
		drag_last = at
	return dragged

func preview_card_inset() -> float:
	return 386.0 if _active_city() and size.x >= 920 else 0.0

func preserves_route_on_pan() -> bool:
	return _active_city()

func navigation_drag_in_progress() -> bool:
	return city_drag if _active_city() else super()

func end_navigation_drag() -> bool:
	if not _active_city():
		return super()
	city_drag = false
	return dragged

func reset_navigation_view() -> void:
	if _active_city():
		fit_selection()
	else:
		super()

func start_ride(receipt: Dictionary, display_size: Vector2) -> Texture2D:
	if not _active_city() or not is_inside_tree():
		return null
	var from := str(receipt.get("origin_archetype_id",""))
	var to := str(receipt.get("effective_destination_archetype_id",""))
	trip_mode = str(receipt.get("travel_method_kind",""))
	var legs := survey.route(from,to,trip_mode)
	if legs.is_empty():
		return null
	_stop_framing()
	street.set_trip(legs,false)
	buildings.reveal(survey,"",camera.global_basis.z)
	trip_elapsed = 0
	city_view.size = Vector2i(display_size.round()).max(Vector2i(2,2))
	start_center = center
	start_span = span
	trip_duration = clampf(2.6+street.path.get_baked_length()*.004,3.2,6.0)
	rider.show()
	advance_ride(0)
	return city_view.get_texture()

func advance_ride(delta: float) -> bool:
	if trip_elapsed < 0:
		return false
	trip_elapsed += maxf(0,delta)
	var t := clampf(trip_elapsed/trip_duration,0,1)
	var length := street.path.get_baked_length()
	var d := length*smoothstep(0,1,t)
	var p := street.path.sample_baked(d)
	var ahead := street.path.sample_baked(minf(length,d+2))
	var leg := street.leg_at(d)
	current_street = street.streets[leg]
	var mode := "night_cab" if trip_mode=="night_cab" and street.modes[leg]=="taxi" else street.modes[leg]
	rider.move_to(p,ahead,mode,d)
	var ease := smoothstep(0,.19,t)
	center = start_center.lerp(p+Vector3.UP*5,ease)
	span = lerpf(start_span,81.0 if mode=="walk" else 101.0,ease)
	_update_camera()
	return t < 1.0

func finish_ride() -> void:
	if trip_elapsed < 0:
		return
	trip_elapsed = -1
	rider.hide()
	view_key = ""
	_on_city_resize()
	_apply_snapshot()
