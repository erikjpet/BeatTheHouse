extends "res://scripts/ui/world_map_canvas.gd"

const Survey := preload("res://scripts/ui/city/street_survey.gd")
const Palette := preload("res://scripts/ui/city/city_palette.gd")
const Buildings := preload("res://scripts/ui/city/city_buildings.gd")
const RouteFraming := preload("res://scripts/ui/city/route_framing.gd")
const StreetRoute := preload("res://scripts/ui/city/street_route.gd")
const TravelMarker := preload("res://scripts/ui/city/travel_marker.gd")
const PIN_SHEET := preload("res://assets/city/venue_pins.png")
const PIN_CELL := 24
# Half-extents of the exposed rail cross section, including a little clearance
# for the train and the subpixel camera snap. The survey rail uses ground X/Z.
const RAIL_END_HALF_SIZE := Vector3(5, 7, 5)
const PLAYER_PIN := Color("#69ffda")
const OPTION_PIN := Color("#ffb742")
const ROUTE_PIN := Color("#49adff")
const PIN_INK := Color("#081425")

# Row order in the 4-column pixel-art sheet.
const PIN_ARCHETYPES := [
	"gas_station_casino", "corner_store", "pawn_shop", "bar",
	"small_underground_casino", "kitty_cat_lounge", "motel", "motel_room",
	"grand_casino", "grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage",
]
var venue_symbols := {}

const MODEL := "res://assets/city/night_city.glb"
const SCENE_REGISTRATION_BUDGET_USEC := 4000
const DEFAULT_TILT := 42.0
const DEFAULT_BEARING := 10.0
const MIN_TILT := 22.0
const MAX_TILT := 78.0

class CompatibilityWarmup extends SubViewport:
	var sample := MeshInstance3D.new()
	var instanced := MultiMeshInstance3D.new()
	var outline := ColorRect.new()
	var street_label := Label3D.new()
	var materials: Array[Material] = []
	var step := 0

	func prepare(lighting: Environment, antialiasing: Viewport.MSAA, variants: Array[Material], outline_material: Material) -> void:
		size = Vector2i(4, 4)
		world_3d = World3D.new()
		world_3d.environment = lighting
		msaa_3d = antialiasing
		materials = variants
		# Same vertex and lighting paths as the city; a tiny viewport keeps
		# this work to shader preparation without drawing the full street grid.
		var camera_node := Camera3D.new()
		camera_node.position.z = 4.0
		add_child(camera_node)
		camera_node.current = true
		add_child(DirectionalLight3D.new())
		var geometry := BoxMesh.new()
		sample.mesh = geometry
		add_child(sample)
		var mesh_instances := MultiMesh.new()
		mesh_instances.transform_format = MultiMesh.TRANSFORM_3D
		mesh_instances.mesh = geometry
		mesh_instances.instance_count = 1
		mesh_instances.set_instance_transform(0, Transform3D.IDENTITY)
		instanced.multimesh = mesh_instances
		instanced.hide()
		add_child(instanced)
		outline.size = Vector2(size)
		outline.material = outline_material
		outline.hide()
		add_child(outline)
		street_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		street_label.font_size = 21
		street_label.outline_size = 5
		street_label.pixel_size = 0.105
		street_label.text = "Street"
		street_label.hide()
		add_child(street_label)
		render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

	func draw_next_variant() -> bool:
		if step < materials.size():
			sample.material_override = materials[step]
		elif step == materials.size():
			sample.hide()
			instanced.material_override = materials[0]
			instanced.show()
		elif step == materials.size() + 1:
			instanced.hide()
			street_label.show()
		elif step == materials.size() + 2:
			street_label.hide()
			outline.show()
		else:
			return false
		step += 1
		render_target_update_mode = SubViewport.UPDATE_ONCE
		return true


var _compatibility_warmup: CompatibilityWarmup
var survey := Survey.new()
var buildings := Buildings.new()
var city_view := SubViewport.new()
var city_surface := CanvasTexture.new()
var ride_view: SubViewport
var ride_camera: Camera3D
var ride_surface: CanvasTexture
var silhouette_view := SubViewport.new()
var silhouette_camera := Camera3D.new()
var silhouette := TextureRect.new()
var silhouette_material := StandardMaterial3D.new()
var silhouette_parts := {}
var silhouette_venue := ""
var silhouette_far := 2500.0
var route_depth_bias := 0.000012
var camera := Camera3D.new()
var key_light := DirectionalLight3D.new()
var night_mix := -1.0
var trip_departure_minute := 0
var trip_arrival_minute := 0
var street := StreetRoute.new()
var rider := TravelMarker.new()
var city: Node3D
var _city_ready := false
var _first_city_draw_frame := -1
var _pending_city_meshes: Array[Node] = []
var _next_city_mesh := 0
var _next_facade_array := 0
var center := Vector3(600,15,400)
var span := 460.0
var tilt := DEFAULT_TILT
var bearing := DEFAULT_BEARING
var loading := false
var city_enabled := false
var city_drag := false
var orbit_drag := false
var drag_start := Vector2.ZERO
var drag_last := Vector2.ZERO
var dragged := false
var trip_elapsed := -1.0
var trip_duration := 0.0
var trip_mode := ""
var current_street := ""
var last_selection := ""
var selection_points := PackedVector3Array()
var selection_anchor := Vector3.ZERO
var roof_faces := {}
var selection_rect_dirty := true
var selection_screen_rect := Rect2()
var screen_from_world := Transform3D.IDENTITY
var screen_middle := Vector2.ZERO
var screen_pixels_per_unit := 1.0
var route_screen_points := PackedVector2Array()
var view_key := ""
var route_options := {}
var has_view := false
var overview_active := true
var orbiting_overview := false
var overview_points := PackedVector3Array()
var overview_height := 0.0
var goal_center := Vector3.ZERO
var goal_span := 0.0
var goal_tilt := DEFAULT_TILT
var goal_bearing := DEFAULT_BEARING
var moving_view := false
var inspecting_venue := false
var callout_height := 180.0
const ROOF_PIN_OFFSET := 38.0
const MASK_MIN_SIZE := Vector2(128, 128)
# Both the core terrain and its apron are opaque above this plane.
const GROUND_DEPTH_FLOOR := -1.0
var stops: Array = []
var reveal_angle := Vector2(INF,INF)
var browse_center := Vector3.ZERO
var browse_span := 0.0
var start_span := 0.0
var start_center := Vector3.ZERO
var train_cars: Array[MeshInstance3D] = []
var railway := Curve3D.new()
var rail_ends := PackedVector3Array()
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
	city_view.msaa_3d = Viewport.MSAA_4X
	city_view.handle_input_locally = false
	add_child(city_view)
	city_surface.diffuse_texture = city_view.get_texture()
	city_surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	city_view.world_3d.environment = env
	key_light.rotation_degrees = Vector3(-52,-36,0)
	city_view.add_child(key_light)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1
	camera.far = 2500
	city_view.add_child(camera)
	camera.current = true
	# The mask needs only the selected meshes. Its camera can avoid traversing
	# the lit city a second time, and its shader only writes opaque coverage.
	silhouette_view.world_3d = World3D.new()
	silhouette_view.size = Vector2i(MASK_MIN_SIZE)
	silhouette_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silhouette_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	silhouette_view.transparent_bg = true
	silhouette_view.handle_input_locally = false
	silhouette_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# The city samples this cropped viewport as well as outlining it in 2D.
	# Render the child mask before the city uses it.
	city_view.add_child(silhouette_view)
	silhouette_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	silhouette_camera.near = camera.near
	silhouette_view.add_child(silhouette_camera)
	silhouette_camera.current = true
	silhouette.texture = silhouette_view.get_texture()
	buildings.cutaway_texture = silhouette.texture
	silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stroke := ShaderMaterial.new()
	stroke.shader = preload("res://scripts/ui/city/venue_silhouette.gdshader")
	silhouette.material = stroke
	silhouette.hide()
	add_child(silhouette)
	silhouette.stretch_mode = TextureRect.STRETCH_SCALE
	city_view.add_child(street)
	city_view.add_child(rider)
	rider.hide()
	RenderingServer.frame_pre_draw.connect(_update_silhouette_poses)
	resized.connect(_on_city_resize)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		var paint := StandardMaterial3D.new()
		var locator := ShaderMaterial.new()
		locator.shader = preload("res://scripts/ui/city/traveler_locator.gdshader")
		var variants: Array[Material] = [Palette.surface(paint), Palette.cutaway(paint),
			paint, street.neon, street.occluded, locator]
		_compatibility_warmup = CompatibilityWarmup.new()
		_compatibility_warmup.prepare(env, city_view.msaa_3d, variants, stroke)
		add_child(_compatibility_warmup)

func _light_city(clock_minutes: float) -> void:
	var amount := Palette.night_mix(clock_minutes)
	if is_equal_approx(amount, night_mix):
		return
	night_mix = amount
	RenderingServer.global_shader_parameter_set("city_night_mix", amount)
	var env := city_view.world_3d.environment
	env.background_color = Color("#91bad6").lerp(Color("#0e122b"), amount)
	env.ambient_light_color = Color("#aacbf2").lerp(Color("#ada9dd"), amount)
	env.ambient_light_energy = lerpf(0.96, 0.67, amount)
	key_light.light_color = Color("#fff3de").lerp(Color("#c8d8ff"), amount)
	key_light.light_energy = lerpf(1.08, 0.77, amount)

func set_map_snapshot(value: Dictionary) -> void:
	city_enabled = value.has("city_seed")
	var new_seed: int = int(value.get("city_seed",0))
	var moved := survey.layout_seed != new_seed
	survey.set_seed(new_seed)
	super(value)
	if not city_enabled:
		return
	if not _city_ready:
		if city == null and not loading and ResourceLoader.exists(MODEL):
			loading = ResourceLoader.load_threaded_request(MODEL,"PackedScene") == OK
		return
	if moved:
		buildings.place(survey)
		has_view = false
		view_key = ""
	_apply_snapshot()

func _process(delta: float) -> void:
	if _compatibility_warmup != null:
		if not _compatibility_warmup.draw_next_variant():
			_compatibility_warmup.queue_free()
			_compatibility_warmup = null
	if loading and city == null:
		var status := ResourceLoader.load_threaded_get_status(MODEL)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(MODEL) as PackedScene
			if resource:
				city = resource.instantiate() as Node3D
			if city == null:
				loading = false
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if status == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_get(MODEL)
			loading = false
	elif city != null and not _city_ready and not preparing_city_shaders():
		_advance_city_installation()
	if not _active_city():
		super(delta)
	elif is_visible_in_tree() or trip_elapsed >= 0:
		if trip_elapsed < 0 and not city_drag and (moving_view or tilt != goal_tilt or bearing != goal_bearing):
			_advance_camera(delta)
		if not bool(snapshot.get("reduce_motion",false)):
			_move_train(delta)
		queue_redraw()


func preparing_city_shaders() -> bool:
	return _compatibility_warmup != null


func _exit_tree() -> void:
	# A run can end before the first map frame collects its background load.
	# Finish only our outstanding request, without instantiating a city on exit.
	if loading and city == null:
		if ResourceLoader.load_threaded_get_status(MODEL) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(MODEL)
		loading = false
	if is_instance_valid(city) and city.get_parent() == null:
		city.free()


func _advance_city_installation() -> void:
	if city.get_parent() == null:
		var metric := Node3D.new()
		metric.scale = Vector3.ONE / float(survey.data.meters)
		city.hide()
		city_view.add_child(metric)
		metric.add_child(city)
		_pending_city_meshes = city.find_children("*", "MeshInstance3D", true, false)
		return
	if city.has_meta("city_facade_images"):
		var banks: Array = city.get_meta("city_facade_images")
		if _next_facade_array < banks.size():
			var material: ShaderMaterial = city.get_meta("city_facade_material")
			var layers := Texture2DArray.new()
			if layers.create_from_images(banks[_next_facade_array]) == OK:
				material.set_shader_parameter("facade_layers_%d" % _next_facade_array, layers)
			_next_facade_array += 1
			return
		city.remove_meta("city_facade_images")
		city.remove_meta("city_facade_material")
	if _next_city_mesh < _pending_city_meshes.size():
		var deadline := Time.get_ticks_usec() + SCENE_REGISTRATION_BUDGET_USEC
		while _next_city_mesh < _pending_city_meshes.size():
			buildings.register_mesh(_pending_city_meshes[_next_city_mesh] as MeshInstance3D)
			_next_city_mesh += 1
			if Time.get_ticks_usec() >= deadline:
				break
		return
	_pending_city_meshes.clear()
	_finish_city_installation()


func _finish_city_installation() -> void:
	buildings.place(survey)
	for anim in city.find_children("*","AnimationPlayer",true,false):
		for animation in anim.get_animation_list():
			if animation != "RESET":
				anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
				anim.play(animation)
				break
	for p: Array in survey.data.rail:
		railway.add_point(Vector3(p[0],8.9,p[1]))
	for i: int in [0, railway.point_count-1]:
		var tip := railway.get_point_position(i)
		rail_ends.append(Vector3(tip.x, RAIL_END_HALF_SIZE.y, tip.z))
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
	_city_ready = true
	loading = false
	city.show()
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
	return city_enabled and _city_ready and is_instance_valid(city)

func allows_node_title(node_id: String) -> bool:
	return not city_enabled or (not node_id.is_empty() and node_id == snapshot.get("selected_node_id", ""))

func _texture_for_node(node: Dictionary) -> Texture2D:
	if city_enabled:
		var symbol: Texture2D = venue_symbols.get(node.get("archetype_id", node.get("id", "")))
		if symbol:
			return symbol
	return super(node)

func _draw_stop_marker(pos: Vector2, node: Dictionary, is_current: bool, selected: bool,
		color: Color, fill: Color, alpha: float) -> void:
	if not _active_city() or (not is_current and not node.get("travel_enabled", false)):
		super(pos, node, is_current, selected, color, fill, alpha)
		return
	var accent := PLAYER_PIN if is_current else (ROUTE_PIN if selected else OPTION_PIN)
	var radius := 20.0 if is_current or selected else 18.0
	draw_circle(pos, radius + 4.0, PIN_INK, true, -1.0, true)
	draw_circle(pos, radius, accent, false, 3.5, true)
	var icon := _texture_for_node(node)
	if icon:
		draw_texture_rect(icon, Rect2(pos - ICON_SIZE * 0.5, ICON_SIZE), false)
	else:
		draw_circle(pos, 6.0, accent)
	if is_current:
		var pulse := 0.0 if snapshot.get("reduce_motion", false) else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003)
		draw_circle(pos, radius + 7.0 + 3.0*pulse, Color(accent, 0.48-pulse*0.18), false, 2.5, true)
	elif selected:
		draw_arc(pos, radius + 6.5, -PI*0.75, PI*0.75, 32, ROUTE_PIN, 2.5, true)

func _you_tag_rect(pos: Vector2) -> Rect2:
	var tag_size := Vector2(39, 18)
	var y := pos.y - 39 if pos.y >= 41 else pos.y + 22
	return Rect2(Vector2(clampf(pos.x - tag_size.x/2, 2, maxf(2, size.x - tag_size.x - 2)), y).round(), tag_size)

func _draw_you_tag() -> void:
	var current := str(snapshot.get("current_node_id", ""))
	if current.is_empty() or current == snapshot.get("selected_node_id", "") or not node_is_in_view(current):
		return
	var rect := _you_tag_rect(local_position_for_node(current))
	draw_rect(rect.grow(2), PIN_INK)
	draw_rect(rect, PLAYER_PIN)
	var font := ThemeDB.fallback_font
	var baseline := rect.position + Vector2(0, roundf((rect.size.y - font.get_height(12))/2 + font.get_ascent(12)))
	draw_string(font, baseline, "YOU", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, PIN_INK)

func _draw_destination_node_label(pos: Vector2, node: Dictionary, color: Color) -> void:
	if not has_venue_callout():
		super(pos, node, color)

func _archetype(node_id: String) -> String:
	return str(nodes_by_id_cache.get(node_id,{}).get("archetype_id",node_id))

func address_for_node(node_id: String) -> String:
	return str(survey.site(_archetype(node_id)).get("address","")) if city_enabled else ""

func _apply_snapshot() -> void:
	if not _active_city() or trip_elapsed >= 0:
		return
	_light_city(snapshot.get("clock_minute_of_day", RunState.GAME_CLOCK_START_MINUTE))
	var origin := str(snapshot.get("current_node_id",""))
	var selected := str(snapshot.get("selected_node_id",""))
	var node: Dictionary = nodes_by_id_cache.get(selected,{})
	var method := str(node.get("city_method","walk"))
	var visible_stops: Array = []
	var available := {}
	for id in nodes_by_id_cache:
		visible_stops.append(_archetype(id))
		var option: Dictionary = nodes_by_id_cache[id]
		if id != origin and option.get("travel_enabled",false):
			available[id] = str(option.get("city_method","walk"))
	var key := "%s/%s/%s/%s/%s" % [survey.layout_seed,origin,selected,method,snapshot.get("reduce_motion",false)]
	var can_frame := size.x >= 2 and size.y >= 2
	if key == view_key and route_options == available and stops == visible_stops and (has_view or not can_frame):
		return
	var stops_changed := stops != visible_stops or not has_view
	var selection_changed := last_selection != _archetype(selected) or not has_view
	view_key = key
	route_options = available
	stops = visible_stops
	buildings.set_active_stops(survey, stops)
	last_selection = _archetype(selected)
	if stops_changed:
		overview_points.clear()
		for stop: String in stops:
			overview_points.append_array(_stop_points(stop))
		overview_height = 0.0
		for point in overview_points:
			overview_height = maxf(overview_height,point.y)
	var points := _stop_points(last_selection)
	if selection_changed or points != selection_points:
		selection_points = points
		selection_rect_dirty = true
	var legs := []
	var previews := []
	var from := _archetype(origin)
	for id: String in available:
		var trip := survey.route(from,_archetype(id),available[id])
		if id == selected:
			legs = trip
		else:
			previews.append(trip)
	street.previews.show()
	street.set_previews(previews,legs)
	var route_changed := legs != street.current_legs
	street.set_trip(legs,snapshot.get("reduce_motion",false))
	if selection_changed:
		_stop_framing()
	if (selection_changed or route_changed) and can_frame and not selection_points.is_empty():
		fit_selection(has_view and is_visible_in_tree())
	elif can_frame and (not has_view or (stops_changed and last_selection.is_empty())):
		show_all_stops(has_view and is_visible_in_tree())
	elif last_selection.is_empty():
		inspecting_venue = false
	_refresh_reveal()
	_sync_silhouette()
	layout_changed.emit()
	queue_redraw()

func _stop_points(archetype: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	var door := survey.pin(archetype)
	if door == Vector3.ZERO:
		return points
	points.append(door)
	for part: MeshInstance3D in buildings.venue_meshes.get(survey.venue(archetype),[]):
		var box := part.get_aabb()
		for i in 8:
			points.append(part.global_transform*box.get_endpoint(i))
	return points

# The bounding box includes empty space above sloped roofs. Intersect a
# vertical line through the model with its projected triangles so the pin's
# leader meets the rendered roof. Recompute only on selection or rotation.
func _roof_anchor(axes: Basis) -> Vector3:
	var to_camera := axes.inverse()
	var bounds := AABB(to_camera * selection_points[0], Vector3.ZERO)
	for p in selection_points:
		bounds = bounds.expand(to_camera * p)
	var middle := bounds.get_center().x
	var best := -INF
	var anchor := selection_points[0]
	for part: MeshInstance3D in buildings.venue_meshes.get(survey.venue(last_selection), []):
		if not roof_faces.has(part.mesh):
			roof_faces[part.mesh] = part.mesh.get_faces()
		var faces: PackedVector3Array = roof_faces[part.mesh]
		var to_view := Transform3D(to_camera, Vector3.ZERO) * part.global_transform
		for i in range(0, faces.size(), 3):
			var a := to_view * faces[i+2]
			for j in 3:
				var b := to_view * faces[i+j]
				var width := b.x-a.x
				if absf(width) > 0.0001 and middle >= minf(a.x,b.x) and middle <= maxf(a.x,b.x):
					var hit := a.lerp(b, (middle-a.x)/width)
					if hit.y > best:
						best = hit.y
						anchor = axes * hit
				a = b
	return anchor

func _selected_building_rect() -> Rect2:
	if selection_points.is_empty():
		return Rect2()
	if selection_rect_dirty:
		selection_screen_rect = Rect2(_screen_position(selection_points[0]), Vector2.ZERO)
		for i in range(1, selection_points.size()):
			selection_screen_rect = selection_screen_rect.expand(_screen_position(selection_points[i]))
		selection_rect_dirty = false
	return selection_screen_rect

func local_visual_rect_for_node(node_id: String) -> Rect2:
	var marker := super(node_id)
	if _active_city() and node_id == snapshot.get("current_node_id", "") and not allows_node_title(node_id):
		marker = marker.merge(_you_tag_rect(local_position_for_node(node_id)).grow(2))
	if _active_city() and not selection_points.is_empty() and node_id == snapshot.get("selected_node_id",""):
		return marker.merge(_selected_building_rect())
	return marker

func has_venue_callout() -> bool:
	return _active_city() and not selection_points.is_empty() and not snapshot.get("selected_node_id","").is_empty()

func set_callout_height(height: float) -> void:
	if is_equal_approx(height, callout_height):
		return
	callout_height = height
	if inspecting_venue and has_venue_callout() and trip_elapsed < 0:
		fit_selection()

func fit_selection(animate := true) -> void:
	if not _active_city():
		return
	if selection_points.is_empty():
		show_all_stops(animate)
		return
	inspecting_venue = true
	overview_active = false
	orbiting_overview = false
	var points := selection_points.duplicate()
	points.append(survey.pin(_archetype(str(snapshot.current_node_id))))
	for i in street.path.point_count:
		points.append(street.path.get_point_position(i))
	# Frame the route at the player's angle. If it is too tight for the
	# card above the roof, the venue card can use its existing side placement.
	var axes := _view_axes(goal_tilt, goal_bearing)
	selection_anchor = _roof_anchor(axes)
	var padding := _rail_end_padding(axes)
	var pose := RouteFraming.fit(points, selection_anchor, axes, size, minf(span, 120.0), 0.0,
			ROOF_PIN_OFFSET, rail_ends, padding)
	if pose.is_empty():
		pose = _fit_pose(points, axes)
	else:
		var above := RouteFraming.fit(points, selection_anchor, axes, size, pose.span, callout_height,
				ROOF_PIN_OFFSET + 33.0, rail_ends, padding)
		if not above.is_empty() and above.span <= pose.span + 0.1:
			pose = above
	has_view = true
	_frame(pose.center, pose.span, animate)


func show_all_stops(animate := true) -> void:
	inspecting_venue = false
	orbiting_overview = false
	overview_active = true
	if _active_city() and not overview_points.is_empty():
		_fit_points(overview_points,animate)

func _fit_points(points: PackedVector3Array, animate: bool) -> void:
	var pose := _fit_pose(points,_view_axes(goal_tilt,goal_bearing))
	has_view = true
	_frame(pose.center,pose.span,animate)

func _fit_pose(points: PackedVector3Array, axes: Basis) -> Dictionary:
	var box := AABB(axes.inverse()*points[0],Vector3.ZERO)
	for i in range(1,points.size()):
		box = box.expand(axes.inverse()*points[i])
	var usable := Vector2(maxf(size.x,1),maxf(size.y,1))
	# The marker and current-location halo have fixed pixel sizes at every zoom.
	var margin := minf(42.0, minf(usable.x,usable.y)*0.15)
	usable -= Vector2.ONE*margin*2.0
	var fitted := maxf(box.size.y/usable.y,box.size.x/usable.x)*size.y
	fitted = clampf(fitted,60.0,_span_limit(axes))
	var focus := axes*box.get_center()
	return {"center":_bounded_center(focus,fitted,axes),"span":fitted}

func _view_axes(pitch: float, yaw: float) -> Basis:
	return Basis(Vector3.UP,deg_to_rad(yaw)) * Basis(Vector3.RIGHT,-deg_to_rad(pitch))

func _ground_at(point: Vector3, axes: Basis) -> Vector3:
	return point - axes.z * (point.y/axes.z.y)

func _on_ground(vector: Vector3) -> Vector3:
	return _ground_at(vector,camera.global_basis)

func _survey_rect(terrain := false) -> Rect2:
	var limits: Array = survey.data.terrainBounds if terrain else survey.data.bounds
	return Rect2(Vector2(limits[0],limits[1]),Vector2(limits[2]-limits[0],limits[3]-limits[1])).grow(-3.0)

func _render_size() -> Vector2i:
	return ride_view.size if trip_elapsed >= 0 else city_view.size


func _footprint_per_unit(axes: Basis) -> Vector2:
	# An orthographic unit on screen projects farther along the ground at a low pitch.
	var bounds := _render_size()
	var aspect := float(bounds.x) / bounds.y
	var horizontal := Vector2(axes.x.x,axes.x.z).abs()*aspect
	var vertical := _ground_at(axes.y,axes)
	return (horizontal+Vector2(vertical.x,vertical.z).abs())*0.5

func _span_limit(axes: Basis) -> float:
	# The original playable district sets the scale. The surrounding wards only
	# provide scenery when looking past an edge venue.
	var footprint := _footprint_per_unit(axes)*2.0
	var district := _survey_rect()
	var limit := minf(district.size.x/footprint.x, district.size.y/footprint.y)
	var middle := district.get_center()
	var home := axes.inverse() * Vector3(middle.x, RAIL_END_HALF_SIZE.y, middle.y)
	var bounds := _render_size()
	var aspect := float(bounds.x) / bounds.y
	var padding := _rail_end_padding(axes)
	for end: Vector3 in rail_ends:
		var tip := axes.inverse() * end
		var gap := Vector2(absf(tip.x-home.x), absf(tip.y-home.y)) - padding - Vector2.ONE
		limit = minf(limit, 2.0 * maxf(gap.x/aspect, gap.y))
	return limit

func _rail_end_padding(axes: Basis) -> Vector2:
	return Vector2(axes.x.abs().dot(RAIL_END_HALF_SIZE), axes.y.abs().dot(RAIL_END_HALF_SIZE))

func _bounded_center(at: Vector3, fitted: float, axes: Basis) -> Vector3:
	var city_rect := _survey_rect()
	# Looking across a high roof puts its projected focus beyond the ground lot.
	var roof_offset := _ground_at(Vector3.UP*overview_height,axes)
	city_rect = city_rect.merge(Rect2(city_rect.position+Vector2(roof_offset.x,roof_offset.z),city_rect.size))
	var terrain := _survey_rect(true)
	var half_view := _footprint_per_unit(axes)*fitted
	var low := city_rect.position.max(terrain.position+half_view)
	var high := city_rect.end.min(terrain.end-half_view)
	var ground := _ground_at(at,axes)
	var bounded := Vector3(clampf(ground.x,low.x,maxf(low.x,high.x)),0,clampf(ground.z,low.y,maxf(low.y,high.y)))
	# Clip the pan from the district center in the camera plane. Only a view
	# that would expose a rail cutoff is stopped; edge venues stay pannable.
	var middle := _survey_rect().get_center()
	var home := _ground_at(Vector3(middle.x, RAIL_END_HALF_SIZE.y, middle.y), axes)
	var start := axes.inverse() * home
	var target := axes.inverse() * bounded
	start.z = 0
	target.z = 0
	var bounds := _render_size()
	var aspect := float(bounds.x) / bounds.y
	var half := Vector2(aspect, 1) * fitted * 0.5 + _rail_end_padding(axes)
	for end: Vector3 in rail_ends:
		var tip := axes.inverse() * end
		var region := AABB(Vector3(tip.x-half.x, tip.y-half.y, -1), Vector3(half.x*2, half.y*2, 2))
		var hit: Variant = region.intersects_segment(start, target)
		if hit != null:
			target = hit
	return _ground_at(axes * target, axes)

func _frame(at: Vector3, requested: float, animate := true) -> void:
	var axes := _view_axes(goal_tilt,goal_bearing)
	var limit := _span_limit(axes)
	if inspecting_venue:
		goal_span = requested
		goal_center = _ground_at(at, axes)
	else:
		goal_span = clampf(requested,minf(60,limit),limit)
		goal_center = _bounded_center(at,goal_span,axes)
	moving_view = true
	if not animate or bool(snapshot.get("reduce_motion",false)):
		_settle_camera()

func _settle_camera() -> void:
	orbiting_overview = false
	if moving_view:
		center = goal_center
		span = goal_span
	tilt = goal_tilt
	bearing = goal_bearing
	moving_view = false
	_update_camera()

func _advance_camera(delta: float) -> void:
	var weight := 1.0-exp(-8.0*delta)
	if moving_view:
		center = center.lerp(goal_center, weight)
		span = lerpf(span, goal_span, weight)
	tilt = lerpf(tilt,goal_tilt,weight)
	bearing = rad_to_deg(lerp_angle(deg_to_rad(bearing),deg_to_rad(goal_bearing),weight))
	if orbiting_overview and not overview_points.is_empty():
		# A diagonal silhouette can be wider midway through a turn than at either end.
		var pose := _fit_pose(overview_points,_view_axes(tilt,bearing))
		center = pose.center
		span = pose.span
	var position_settled := not moving_view or (center.distance_to(goal_center) < .06 and absf(span - goal_span) < .04)
	var angle_settled := absf(tilt - goal_tilt) < .04 and absf(angle_difference(deg_to_rad(bearing), deg_to_rad(goal_bearing))) < .0007
	if position_settled and angle_settled:
		_settle_camera()
	else:
		_update_camera()

func _stop_framing() -> void:
	orbiting_overview = false
	moving_view = false
	goal_center = center
	goal_span = span

func view_angles() -> Vector2:
	return Vector2(goal_tilt, goal_bearing)


func adjust_view(command: int) -> void:
	if not _active_city():
		return
	match command:
		0: _set_view_angles(goal_tilt - 8.0, goal_bearing)
		1: _set_view_angles(goal_tilt + 8.0, goal_bearing)
		2: _set_view_angles(goal_tilt, goal_bearing - 15.0)
		3: _set_view_angles(goal_tilt, goal_bearing + 15.0)
		4: fit_selection()
		5: _set_view_angles(DEFAULT_TILT, DEFAULT_BEARING)


func _set_view_angles(pitch: float, yaw: float) -> void:
	var adjusted := Vector2(clampf(pitch, MIN_TILT, MAX_TILT), wrapf(yaw, -180.0, 180.0))
	if adjusted.is_equal_approx(view_angles()):
		return
	goal_tilt = adjusted.x
	goal_bearing = adjusted.y
	if inspecting_venue and has_venue_callout():
		fit_selection()
	elif overview_active and not overview_points.is_empty():
		orbiting_overview = true
		_fit_points(overview_points, true)
	else:
		if has_venue_callout():
			selection_anchor = _roof_anchor(_view_axes(goal_tilt, goal_bearing))
		_frame(center, span)


func handle_orbit_input(event: InputEvent) -> bool:
	if not _active_city() or trip_elapsed >= 0:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		orbit_drag = event.pressed and not city_drag
		return not city_drag
	if event is InputEventMouseMotion and orbit_drag:
		# A release outside the holder must not make the next hover rotate.
		orbit_drag = (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if orbit_drag:
			_set_view_angles(goal_tilt + event.relative.y * 0.22, goal_bearing - event.relative.x * 0.24)
			return true
	return false


func _refresh_reveal() -> void:
	reveal_angle = Vector2(tilt, bearing)
	buildings.reveal(survey, last_selection if trip_elapsed < 0 else "", camera.global_basis.z)


func _update_camera() -> void:
	var axes := _view_axes(tilt,bearing)
	var target := ride_camera if trip_elapsed >= 0 else camera
	var bounds := _render_size()
	var rendered_span := span
	if inspecting_venue and trip_elapsed < 0:
		# During an eased pan/rotation keep the cutoffs and the terrain boundary
		# offscreen as well. The final pose already satisfies these bounds.
		var rect := _survey_rect(true)
		var ground := Vector2(center.x, center.z)
		var room := (ground - rect.position).min(rect.end - ground) / _footprint_per_unit(axes)
		rendered_span = minf(span, minf(room.x, room.y))
		var aspect := float(bounds.x) / bounds.y
		for tip in rail_ends:
			var delta := axes.inverse() * (tip-center)
			var gap := Vector2(absf(delta.x), absf(delta.y)) - _rail_end_padding(axes)
			rendered_span = minf(rendered_span, maxf(1.0, 2.0 * maxf(gap.x/aspect, gap.y)))
	else:
		span = minf(span, _span_limit(axes))
		center = _bounded_center(center,span,axes)
		rendered_span = span
	# The map can finish mounting while hidden during a player's first trip.
	# Keep the render projection valid before its browse camera has been framed.
	rendered_span = maxf(1.0, rendered_span)
	var distance := maxf(950.0,span*.5*axes.y.y/axes.z.y+265.0)
	var original_far := maxf(2500.0, distance * 2.0 + 300.0)
	silhouette_far = original_far
	# Anchor the orthographic sample lattice to the city. Keep the logical camera
	# continuous so slow drags accumulate and rotation/zoom never discard input.
	var pixel := rendered_span / bounds.y
	var u := center.dot(axes.x)
	var v := center.dot(axes.y)
	var rendered := center + axes.x*(snappedf(u,pixel)-u) + axes.y*(snappedf(v,pixel)-v)
	target.transform = Transform3D(axes, rendered + axes.z * distance)
	target.size = rendered_span
	var far := _visible_depth_limit(rendered, axes, distance, rendered_span, original_far)
	if target.far != far:
		target.far = far
	var bias := 0.000012 * (original_far - target.near) / (far - target.near)
	if bias != route_depth_bias:
		route_depth_bias = bias
		street.occluded.set_shader_parameter("route_depth_bias", route_depth_bias)
	if trip_elapsed >= 0:
		return
	screen_from_world = camera.global_transform.inverse()
	screen_middle = Vector2(bounds) * 0.5
	screen_pixels_per_unit = bounds.y / camera.size
	selection_rect_dirty = true
	_sync_silhouette()
	if trip_elapsed < 0 and not last_selection.is_empty():
		var turn := rad_to_deg(angle_difference(deg_to_rad(reveal_angle.y), deg_to_rad(bearing))) if reveal_angle.is_finite() else INF
		var angle_delta := Vector2(tilt - reveal_angle.x, turn).length()
		if angle_delta >= 1.0 or (tilt == goal_tilt and bearing == goal_bearing and angle_delta > 0.0001):
			_refresh_reveal()
	if trip_elapsed < 0:
		_rebuild_node_screen_position_cache()
		layout_changed.emit()
	queue_redraw()

func _screen_position(world: Vector3) -> Vector2:
	var local := screen_from_world * world
	return screen_middle + Vector2(local.x, -local.y) * screen_pixels_per_unit


func _visible_depth_limit(view_center: Vector3, axes: Basis, distance: float,
		view_span: float, original_far: float) -> float:
	var floor_center := _ground_at(view_center - Vector3.UP * GROUND_DEPTH_FLOOR, axes)
	var half_footprint := _footprint_per_unit(axes) * view_span
	var footprint := Rect2(Vector2(floor_center.x, floor_center.z) - half_footprint, half_footprint * 2.0)
	if not _survey_rect(true).encloses(footprint):
		return original_far
	# Every view ray now meets opaque land or water. The ray at the top edge
	# travels furthest before reaching it, so anything beyond this plane is
	# already hidden by the survey, including at the most tilted angle.
	var top := view_center.y + absf(axes.y.y) * view_span * 0.5
	return minf(original_far, distance + (top - GROUND_DEPTH_FLOOR) / axes.z.y)


func _sync_silhouette() -> void:
	if trip_elapsed >= 0 or not has_venue_callout():
		buildings.set_cutaway_rect(Rect2())
		silhouette.hide()
		return
	var venue: String = survey.venue(last_selection)
	var new_venue := venue != silhouette_venue
	if new_venue:
		silhouette_venue = venue
		_sync_silhouette_parts()
	var view := Vector2(city_view.size)
	var projected := _selected_building_rect().grow(4.0)
	var start := projected.position.floor().clamp(Vector2.ZERO, view)
	var end := projected.end.ceil().clamp(Vector2.ZERO, view)
	var covered := end - start
	if covered.x < 2 or covered.y < 2:
		buildings.set_cutaway_rect(Rect2())
		silhouette.hide()
		return
	# Grow in discrete steps so a camera tween does not keep reallocating the
	# mask. Even with spare space, each mask texel is one rendered city pixel.
	var reserved := Vector2(silhouette_view.size)
	if new_venue and (reserved.x > covered.x * 2.0 or reserved.y > covered.y * 2.0):
		reserved = MASK_MIN_SIZE
	var needed := Vector2(nearest_po2(ceili(covered.x)), nearest_po2(ceili(covered.y)))
	var mask_size := needed.max(reserved).min(view)
	var region := Rect2(start.min(view - mask_size), mask_size)
	var offset := region.get_center() - view * 0.5
	var units_per_pixel := camera.size / view.y
	var axes := camera.transform.basis
	buildings.set_cutaway_rect(region)
	var mask_pose := camera.transform.translated(
		(axes.x * offset.x - axes.y * offset.y) * units_per_pixel)
	var mask_span := region.size.y * units_per_pixel
	var previous_pose := silhouette_camera.transform
	# Pixel-snapped pans move the cropped result on screen without necessarily
	# changing its view of the venue. Keep the mask until that projection or
	# one of its autonomous meshes changes.
	if new_venue or not silhouette.visible or silhouette_view.size != Vector2i(region.size) \
			or previous_pose.basis != mask_pose.basis \
			or previous_pose.origin.distance_squared_to(mask_pose.origin) > 0.00000001 \
			or silhouette_camera.size != mask_span or silhouette_camera.far != silhouette_far:
		silhouette_view.size = Vector2i(region.size)
		silhouette_camera.transform = mask_pose
		silhouette_camera.size = mask_span
		silhouette_camera.far = silhouette_far
		silhouette_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ui_scale := size / view
	silhouette.position = region.position * ui_scale
	silhouette.size = region.size * ui_scale
	silhouette.show()


func _sync_silhouette_parts() -> void:
	var source: Array = buildings.venue_meshes.get(survey.venue(last_selection), [])
	for part: MeshInstance3D in silhouette_parts.keys():
		if not source.has(part):
			silhouette_parts[part].hide()
			silhouette_parts[part].queue_free()
			silhouette_parts.erase(part)
	for part: MeshInstance3D in source:
		if silhouette_parts.has(part):
			continue
		var projection := MeshInstance3D.new()
		projection.mesh = part.mesh
		projection.material_override = silhouette_material
		silhouette_view.add_child(projection)
		silhouette_parts[part] = projection
	_update_silhouette_poses()


func _update_silhouette_poses() -> void:
	if not silhouette.is_visible_in_tree():
		return
	for part: MeshInstance3D in silhouette_parts:
		var projection: MeshInstance3D = silhouette_parts[part]
		var shown := part.is_visible_in_tree()
		if projection.visible != shown:
			projection.visible = shown
			silhouette_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		if projection.transform != part.global_transform:
			projection.transform = part.global_transform
			silhouette_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _on_city_resize() -> void:
	if not _active_city() or trip_elapsed >= 0 or size.x < 2 or size.y < 2:
		return
	var viewport_changed := city_view.size != Vector2i(size.round())
	city_view.size = Vector2i(size.round())
	if not has_view:
		_apply_snapshot()
		return
	if viewport_changed and inspecting_venue and has_venue_callout():
		fit_selection(false)
		return
	if viewport_changed and overview_active:
		show_all_stops(false)
		return
	_update_camera()
	if moving_view:
		_frame(goal_center,goal_span)

func _rebuild_node_screen_position_cache() -> void:
	if not _active_city() or not camera.is_inside_tree():
		super()
		return
	route_screen_points.clear()
	for i in street.path.point_count:
		route_screen_points.append(_screen_position(street.path.get_point_position(i)))
	node_screen_position_cache.clear()
	for id in nodes_by_id_cache:
		var p := survey.pin(_archetype(id))
		node_screen_position_cache[id] = _screen_position(p) if p != Vector3.ZERO else _normalized_position_from_variant(nodes_by_id_cache[id].get("position",{}))

	if has_venue_callout():
		node_screen_position_cache[snapshot.selected_node_id] = _screen_position(selection_anchor) - Vector2(0, ROOF_PIN_OFFSET)

func route_overlaps_card(card: Rect2) -> bool:
	if route_screen_points.is_empty():
		return false
	var origin := str(snapshot.get("current_node_id", ""))
	if origin != snapshot.get("selected_node_id", "") and card.intersects(local_visual_rect_for_node(origin)):
		return true
	# A long street can cross the card with both vertices outside it.
	var padded := card.grow(10)
	var slab := AABB(Vector3(padded.position.x, padded.position.y, -1), Vector3(padded.size.x, padded.size.y, 2))
	for i in range(1, route_screen_points.size()):
		var a := route_screen_points[i-1]
		var b := route_screen_points[i]
		if slab.intersects_segment(Vector3(a.x,a.y,0), Vector3(b.x,b.y,0)) != null:
			return true
	return false

func _draw() -> void:
	if not _active_city():
		silhouette.hide()
		super()
		return
	if _first_city_draw_frame < 0 and is_visible_in_tree():
		_first_city_draw_frame = Engine.get_process_frames()
	draw_texture_rect(city_surface,Rect2(Vector2.ZERO,size),false)
	if has_venue_callout():
		var pin := local_position_for_node(snapshot.selected_node_id)
		var anchor := _screen_position(selection_anchor)
		draw_line(pin, anchor, PIN_INK, 4.0, true)
		draw_line(pin, anchor, ROUTE_PIN, 2.0, true)
		draw_circle(anchor, 3.0, ROUTE_PIN, true, -1.0, true)
	_draw_nodes()
	_draw_you_tag()
	_draw_courier_header()
	_draw_sweep_marker()

func zoom_map(step: int, local_anchor := Vector2(-1,-1)) -> bool:
	if not _active_city():
		return super(step,local_anchor)
	inspecting_venue = false
	var anchor := local_anchor if local_anchor.x >= 0 else size*.5
	var axes := camera.global_basis
	var limit := _span_limit(axes)
	var requested := clampf((goal_span if moving_view else span)*pow(NAVIGATION_ZOOM_INCREMENT,step),minf(60,limit),limit)
	overview_active = false
	orbiting_overview = false
	var offset := _on_ground(camera.project_position(anchor,950)-center)
	_frame(center+offset*(1.0-requested/span),requested)
	return true

func _pan(displacement: Vector3) -> void:
	center += _on_ground(displacement)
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
		inspecting_venue = false
		overview_active = false
		var movement := (drag_last - at) / screen_pixels_per_unit
		var axes := camera.global_basis
		_pan(axes.x * movement.x - axes.y * movement.y)
		drag_last = at
	return dragged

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
	# The legacy canvas resets after every button press. The city owns its
	# persistent camera and exposes an explicit Fit action in the View menu.
	if not _active_city():
		super()

func can_start_ride(receipt: Dictionary) -> bool:
	# Compatibility compiles city shaders on their first visible draw. The
	# existing street cinematic can start immediately while the city map is
	# still cold; use the live city view after it has presented a whole frame.
	if not _active_city() or not is_inside_tree() or _first_city_draw_frame < 0 \
			or Engine.get_process_frames() <= _first_city_draw_frame:
		return false
	return survey.venue(str(receipt.get("origin_archetype_id", ""))) \
			!= survey.venue(str(receipt.get("effective_destination_archetype_id", "")))


func prepare_ride_view(display_size: Vector2) -> void:
	var pixels := Vector2i(display_size.round()).max(Vector2i(2, 2))
	if ride_view == null:
		ride_view = SubViewport.new()
		ride_view.world_3d = city_view.world_3d
		ride_view.msaa_3d = city_view.msaa_3d
		ride_view.handle_input_locally = false
		ride_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(ride_view)
		ride_camera = Camera3D.new()
		ride_camera.projection = camera.projection
		ride_camera.near = camera.near
		ride_view.add_child(ride_camera)
		ride_camera.current = true
		ride_surface = CanvasTexture.new()
		ride_surface.diffuse_texture = ride_view.get_texture()
		ride_surface.texture_filter = city_surface.texture_filter
	elif ride_view.size == pixels:
		return
	ride_view.size = pixels
	if trip_elapsed < 0:
		ride_camera.transform = camera.transform
		ride_camera.size = camera.size
		ride_camera.far = camera.far
		# Resolve the full-size 4x target during departure preparation. The
		# overview keeps its own allocation and camera when the player returns.
		ride_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func start_ride(receipt: Dictionary, display_size: Vector2) -> Texture2D:
	if not can_start_ride(receipt):
		return null
	var from := str(receipt.get("origin_archetype_id",""))
	var to := str(receipt.get("effective_destination_archetype_id",""))
	trip_mode = str(receipt.get("travel_method_kind",""))
	var legs := survey.route(from,to,trip_mode)
	if legs.is_empty():
		return null
	prepare_ride_view(display_size)
	ride_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_stop_framing()
	silhouette.hide()
	street.previews.hide()
	street.set_trip(legs,bool(snapshot.get("reduce_motion",false)))
	browse_center = center
	browse_span = span
	last_selection = to
	trip_elapsed = 0
	_refresh_reveal()
	trip_departure_minute = receipt.get("departed_game_clock_minutes", snapshot.get("clock_minute_of_day", RunState.GAME_CLOCK_START_MINUTE))
	trip_arrival_minute = receipt.get("arrived_game_clock_minutes", trip_departure_minute + int(receipt.get("base_minutes", 0)))
	start_center = center
	var previous_height := maxi(1, city_view.size.y)
	start_span = maxf(1.0, minf(span * ride_view.size.y / previous_height, _span_limit(camera.global_basis)))
	trip_duration = clampf(2.6+street.path.get_baked_length()*.004,3.2,6.0)
	rider.show()
	advance_ride(0)
	return ride_surface

func advance_ride(delta: float) -> bool:
	if trip_elapsed < 0:
		return false
	trip_elapsed += maxf(0,delta)
	var t := clampf(trip_elapsed/trip_duration,0,1)
	_light_city(lerpf(trip_departure_minute, trip_arrival_minute, t))
	var length := street.path.get_baked_length()
	var d := length*smoothstep(0,1,t)
	var p := street.path.sample_baked(d)
	var ahead := street.path.sample_baked(minf(length,d+2))
	var leg := street.leg_at(d)
	current_street = street.streets[leg]
	var mode := "night_cab" if trip_mode=="night_cab" and street.modes[leg]=="taxi" else street.modes[leg]
	rider.move_to(p,ahead,mode,d)
	var ease := smoothstep(0.0,1.2,trip_elapsed)
	center = start_center.lerp(_on_ground(p+Vector3.UP*5),ease)
	span = lerpf(start_span,81.0 if trip_mode=="walk" else 101.0,ease)
	_update_camera()
	return t < 1.0

func resize_ride(display_size: Vector2) -> void:
	if trip_elapsed >= 0 and Vector2i(display_size.round()) != ride_view.size:
		prepare_ride_view(display_size)
		_update_camera()

func finish_ride() -> void:
	if trip_elapsed < 0:
		return
	trip_elapsed = -1
	ride_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	rider.hide()
	center = browse_center
	span = browse_span
	_stop_framing()
	view_key = ""
	_on_city_resize()
	_apply_snapshot()
