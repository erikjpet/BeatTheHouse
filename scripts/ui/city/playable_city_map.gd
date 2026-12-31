extends "res://scripts/ui/world_map_canvas.gd"

const Survey := preload("res://scripts/ui/city/street_survey.gd")
const Palette := preload("res://scripts/ui/city/city_palette.gd")
const Buildings := preload("res://scripts/ui/city/city_buildings.gd")
const RouteFraming := preload("res://scripts/ui/city/route_framing.gd")
const StreetRoute := preload("res://scripts/ui/city/street_route.gd")
const TravelMarker := preload("res://scripts/ui/city/travel_marker.gd")
const VenueCard := preload("res://scripts/ui/city/map_venue_card.gd")
const PIN_SHEET := preload("res://assets/city/venue_pins.png")
const PIN_CELL := 24
const RAIL_END_HALF_SIZE := Vector3(5, 7, 5)
const PLAYER_PIN := Color("#69ffda")
const OPTION_PIN := Color("#ffb742")
const ROUTE_PIN := Color("#49adff")
const PIN_INK := Color("#081425")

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
const MAX_ARRIVAL_TURN := 30.0
const GUIDANCE_FADE_SECONDS := 0.2

class CompatibilityWarmup extends SubViewport:
	var sample := MeshInstance3D.new()
	var instanced := MultiMeshInstance3D.new()
	var outline := TextureRect.new()
	var street_label := StreetRoute.create_street_label()
	var materials: Array[Material] = []
	var step := 0
	var glyph_jobs: Array[Array] = []
	var next_glyph_job := 0

	func prepare(lighting: Environment, antialiasing: Viewport.MSAA, variants: Array[Material],
			outline_material: Material, mask: Texture2D, ui_font: Font) -> void:
		size = Vector2i(4, 4)
		world_3d = World3D.new()
		world_3d.environment = lighting
		msaa_3d = antialiasing
		materials = variants
		var camera_node := Camera3D.new()
		camera_node.projection = Camera3D.PROJECTION_ORTHOGONAL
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
		outline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		outline.texture = mask
		outline.size = Vector2(size)
		outline.material = outline_material
		outline.hide()
		add_child(outline)
		street_label.text = "Street"
		if OS.has_feature("web"):
			_queue_glyphs(ThemeDB.fallback_font, Vector2i(street_label.font_size, 0))
			_queue_glyphs(ThemeDB.fallback_font, Vector2i(street_label.font_size, street_label.outline_size))
			for font_size: int in [12, 13, 14]:
				_queue_glyphs(ui_font, Vector2i(font_size, 0))
			_queue_glyphs(VenueCard.DISPLAY, Vector2i(22, 0))

		street_label.hide()
		add_child(street_label)
		render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

	func _queue_glyphs(font: Font, pixel_size: Vector2i) -> void:
		var rids := font.get_rids()
		if rids.is_empty():
			return
		# Fill the text atlas in small batches while the city installs. Street
		# labels and the first venue card otherwise rasterize all of their
		# glyphs and upload the atlas repeatedly in the same visible frame.
		for start in range(32, 127, 24):
			glyph_jobs.append([rids[0], pixel_size, start, mini(start + 23, 126)])
		glyph_jobs.append([rids[0], pixel_size, 183, 183])
		glyph_jobs.append([rids[0], pixel_size, 8211, 8217])

	func draw_next_variant() -> bool:
		if next_glyph_job < glyph_jobs.size():
			var job: Array = glyph_jobs[next_glyph_job]
			TextServerManager.get_primary_interface().font_render_range(job[0], job[1], job[2], job[3])
			next_glyph_job += 1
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
			return next_glyph_job < glyph_jobs.size()
		step += 1
		render_target_update_mode = SubViewport.UPDATE_ONCE
		return true


var _compatibility_warmup: CompatibilityWarmup
var _compatibility_warmup_done := false
var _inspection_warmup_pending := false
var _inspection_warmup_stops: Array[String] = []
var _inspection_previews: Array[Callable] = []
var _next_inspection_warmup_stop := 0
var survey := Survey.new()
var _district_bounds := _survey_rect(survey.data.bounds)
var _terrain_bounds := _survey_rect(survey.data.terrainBounds)
var buildings := Buildings.new()
var city_view := SubViewport.new()
var city_surface := CanvasTexture.new()
var _software_city := false
var _map_pixels := Vector2i(2, 2)
var _ride_pixels := Vector2i(2, 2)
var share_ride_view := OS.has_feature("web")
var ride_view: SubViewport
var ride_camera: Camera3D
var ride_surface: CanvasTexture
var silhouette_view := SubViewport.new()
var silhouette_camera := Camera3D.new()
var silhouette := TextureRect.new()
var silhouette_crop := AtlasTexture.new()
var silhouette_material := StandardMaterial3D.new()
var silhouette_parts := {}
var silhouette_sources: Array = []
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
var _next_scenery_batch := 0
var center := Vector3(600,15,400)
var span := 460.0
var tilt := DEFAULT_TILT
var bearing := DEFAULT_BEARING
var loading := false
var city_enabled := false
var city_drag := false
var orbit_drag := false
var orbit_start_angles := Vector2.ZERO
var drag_start := Vector2.ZERO
var drag_last := Vector2.ZERO
var dragged := false
var pending_pan := Vector2.ZERO
var pending_pinch := false
var trip_elapsed := -1.0
var trip_duration := 0.0
var trip_mode := ""
var ride_axes := Basis.IDENTITY
var arrival_angles := Vector2.ZERO
var arrival_door := Vector3.ZERO
var arrival_focus_uv := Vector2.ZERO
var arrival_width := 0.0
var current_street := ""
var last_selection := ""
var last_selected_node_id := ""
var selection_points := PackedVector3Array()
var selection_anchor := Vector3.ZERO
var roof_anchors := {}
var selection_rect_dirty := true
var selection_screen_rect := Rect2()
var screen_from_world := Transform3D.IDENTITY
var screen_middle := Vector2.ZERO
var screen_pixels_per_unit := 1.0
var _stop_pins: Dictionary[String, Vector3] = {}
var route_screen_points := PackedVector3Array()
var route_screen_bounds := Rect2()
var fit_limit_axes := Basis()
var fit_limit_size := Vector2i.ZERO
var fit_limit_span := 0.0
var pan_limit_key: Array = []
var pan_limit_low := Vector2.ZERO
var pan_limit_high := Vector2.ZERO
var view_key := ""
var route_origin := ""
var route_options := {}
var route_legs := {}
var has_view := false
enum Framing { ROUTES, CITY, VENUE, MANUAL }
var framing := Framing.ROUTES
var overview_active: bool:
	get: return framing == Framing.ROUTES
var whole_city_active: bool:
	get: return framing == Framing.CITY
var overview_points := PackedVector3Array()
const CITY_ROOF_HEIGHT := 40.0
var goal_center := Vector3.ZERO
var goal_span := 0.0
var goal_tilt := DEFAULT_TILT
var goal_bearing := DEFAULT_BEARING
var moving_view := false
var inspecting_venue: bool:
	get: return framing == Framing.VENUE
var route_return_view := {}
var callout_height := 180.0
const ROUTE_CONTEXT_SPAN := 120.0
const ROUTE_CLICK_RADIUS := 12.0
const ROOF_PIN_OFFSET := 38.0
const MASK_MIN_SIZE := Vector2(128, 128)
const WEB_MASK_RESERVE := Vector2(256, 256)
# Both the core terrain and its apron are opaque above this plane.
const GROUND_DEPTH_FLOOR := -1.0
var stops: Array = []
var reveal_angle := Vector2(INF,INF)
var browse_center := Vector3.ZERO
var browse_span := 0.0
var start_span := 0.0
var start_center := Vector3.ZERO
var _browse_ride_restore_pending := false
var train_cars: Array[MeshInstance3D] = []
var railway := Curve3D.new()
var rail_ends := PackedVector3Array()
var rail_distance := 0.0


# WebGL can expose the same generic adapter name on GPUs and on software
# rasterizers. Keep native resolution unless the browser identifies a CPU path.
func _web_software_renderer() -> bool:
	if not OS.has_feature("web"):
		return false
	var path: Variant = JavaScriptBridge.eval("""
		(() => {
			const gl = document.querySelector('canvas')?.getContext('webgl2');
			const info = gl?.getExtension('WEBGL_debug_renderer_info');
			return info && /swiftshader|llvmpipe|softpipe|microsoft basic render driver/i.test(
				gl.getParameter(info.UNMASKED_RENDERER_WEBGL)) ? "cpu" : "default";
		})()
	""", true)
	return str(path) == "cpu"


func _city_target_size(pixels: Vector2i) -> Vector2i:
	if not _software_city:
		return pixels
	# Limit only the 3D buffer. Keep the camera, text, pins and input in
	# display coordinates and preserve the antialiasing and animation cadence.
	var scale := minf(1.0, 320.0 / maxf(pixels.x, pixels.y))
	return Vector2i((Vector2(pixels) * scale).round()).max(Vector2i(2, 2))


func _ready() -> void:
	_software_city = _web_software_renderer()
	visibility_changed.connect(_restore_browse_view_after_ride)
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
	city_view.mesh_lod_threshold = 12.0 if _software_city else (4.5 if OS.has_feature("web") else 0.0)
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
	# Render only selected meshes into the mask.
	silhouette_view.world_3d = World3D.new()
	silhouette_view.size = Vector2i(MASK_MIN_SIZE)
	silhouette_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silhouette_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	silhouette_view.transparent_bg = true
	silhouette_view.handle_input_locally = false
	silhouette_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	city_view.add_child(silhouette_view)
	silhouette_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	silhouette_camera.near = camera.near
	silhouette_view.add_child(silhouette_camera)
	silhouette_camera.current = true
	silhouette_crop.atlas = silhouette_view.get_texture()
	silhouette.texture = silhouette_crop
	buildings.cutaway_texture = silhouette_crop.atlas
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
	if not OS.has_feature("web"):
		_prepare_compatibility_shaders()


func _prepare_compatibility_shaders() -> void:
	if _compatibility_warmup != null or DisplayServer.get_name() == "headless" \
			or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	var paint := StandardMaterial3D.new()
	var locator := ShaderMaterial.new()
	locator.shader = preload("res://scripts/ui/city/traveler_locator.gdshader")
	var variants: Array[Material] = [Palette.surface(paint), Palette.cutaway(paint),
		paint, street.neon, street.occluded, locator]
	_compatibility_warmup = CompatibilityWarmup.new()
	_compatibility_warmup.prepare(city_view.world_3d.environment, city_view.msaa_3d, variants,
		silhouette.material as ShaderMaterial, silhouette_crop.atlas, get_theme_font("font", "Label"))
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
	_stop_pins.clear()
	super(value)
	if not city_enabled:
		return
	if not _city_ready:
		_prepare_compatibility_shaders()
		if city == null and not loading and ResourceLoader.exists(MODEL):
			loading = ResourceLoader.load_threaded_request(MODEL,"PackedScene") == OK
		return
	if moved:
		buildings.place(survey)
		has_view = false
		view_key = ""
		route_return_view.clear()
	_apply_snapshot()

func update_city_selection(value: Dictionary) -> bool:
	if not _active_city():
		return false
	snapshot["selected_node_id"] = value["selected_node_id"]
	snapshot["clock_minute_of_day"] = value["clock_minute_of_day"]
	snapshot["reduce_motion"] = value["reduce_motion"]
	_apply_snapshot()
	return true

func _process(delta: float) -> void:
	if preparing_city_shaders():
		# Keep the primed shader and Label3D materials resident once their
		# viewport has finished drawing. Releasing them discards the warm variants.
		_compatibility_warmup_done = not _compatibility_warmup.draw_next_variant()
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
		if trip_elapsed < 0:
			if pending_pinch:
				finish_pinch()
			elif city_drag and dragged:
				_apply_pending_pan()
			elif moving_view or tilt != goal_tilt or bearing != goal_bearing:
				_advance_camera(delta)
		if not bool(snapshot.get("reduce_motion",false)):
			_move_train(delta)
		queue_redraw()


func preparing_city_shaders() -> bool:
	return _compatibility_warmup != null and not _compatibility_warmup_done


func _exit_tree() -> void:
	# Collect the pending load before shutdown.
	if loading and city == null:
		if ResourceLoader.load_threaded_get_status(MODEL) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(MODEL)
		loading = false
	if is_instance_valid(city) and city.get_parent() == null:
		city.free()


func _city_nodes(index: StringName, node_type: String) -> Array[Node]:
	if not city.has_meta(index):
		return city.find_children("*", node_type, true, false)
	var nodes: Array[Node] = []
	for path: NodePath in city.get_meta(index):
		nodes.append(city.get_node(path))
	city.remove_meta(index)
	return nodes


func _advance_city_installation() -> void:
	if city.get_parent() == null:
		var metric := Node3D.new()
		metric.scale = Vector3.ONE / float(survey.data.meters)
		city.hide()
		city_view.add_child(metric)
		metric.add_child(city)
		_pending_city_meshes = _city_nodes(&"city_registration", "MeshInstance3D")
		return
	var deadline := Time.get_ticks_usec() + SCENE_REGISTRATION_BUDGET_USEC
	var uploaded_bank := false
	if city.has_meta("city_facade_images"):
		var banks: Array = city.get_meta("city_facade_images")
		if not banks.is_empty():
			# The largest bank is last. Upload it first, keeping the shader index.
			var index := banks.size() - 1
			# The headless renderer can reject a texture when binding the shader.
			if DisplayServer.get_name() != "headless":
				var material: ShaderMaterial = city.get_meta("city_facade_material")
				var layers := Texture2DArray.new()
				if layers.create_from_images(banks[index]) == OK:
					material.set_shader_parameter("facade_layers_%d" % index, layers)
			# Release each source bank without editing the packed scene's array.
			city.set_meta("city_facade_images", banks.slice(0, index))
			uploaded_bank = true
		else:
			city.remove_meta("city_facade_images")
			city.remove_meta("city_facade_material")
	# Use spare upload time for scenery. A slow upload gets its own frame.
	if city.has_meta("city_scenery"):
		var batches: Array = city.get_meta("city_scenery")
		# During uploads leave room for another batch as heavy as the last.
		# Once the uploads end, use the whole budget to finish the scene.
		var batch_cost := 0
		while _next_scenery_batch < batches.size():
			var started := Time.get_ticks_usec()
			if started + batch_cost >= deadline:
				return
			var batch: Array = batches[_next_scenery_batch]
			var parent := city.get_node(batch[0])
			var part := (batch[2] as PackedScene).instantiate()
			parent.add_child(part)
			parent.move_child(part, batch[1])
			_next_scenery_batch += 1
			if uploaded_bank:
				batch_cost = Time.get_ticks_usec() - started
		city.remove_meta("city_scenery")
	if uploaded_bank or Time.get_ticks_usec() >= deadline:
		return
	if _next_city_mesh < _pending_city_meshes.size():
		while _next_city_mesh < _pending_city_meshes.size():
			var item := _pending_city_meshes[_next_city_mesh] as MeshInstance3D
			buildings.register_mesh(item)
			_next_city_mesh += 1
			if Time.get_ticks_usec() >= deadline:
				break
		return
	_pending_city_meshes.clear()
	_finish_city_installation()


func _finish_city_installation() -> void:
	buildings.place(survey)
	# Train cars derive their heading from the next position.
	railway.up_vector_enabled = false
	for p: Array in survey.data.rail:
		railway.add_point(Vector3(p[0],8.9,p[1]))
	for i: int in [0, railway.point_count-1]:
		var tip := railway.get_point_position(i)
		rail_ends.append(Vector3(tip.x, RAIL_END_HALF_SIZE.y, tip.z))
		var neighbor := railway.get_point_position(1 if i == 0 else i - 1)
		_add_train_shed(tip, neighbor)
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
	if OS.has_feature("web"):
		# Keep the first panorama and its routes off the placement frame.
		_inspection_warmup_pending = true
		get_tree().process_frame.connect(_show_installed_city, CONNECT_ONE_SHOT)
		return
	_show_installed_city()


func _show_installed_city() -> void:
	_inspection_warmup_pending = false
	loading = false
	for anim: AnimationPlayer in _city_nodes(&"city_animation_players", "AnimationPlayer"):
		for animation in anim.get_animation_list():
			if animation != "RESET":
				anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
				anim.play(animation)
				break
	city.show()
	if OS.has_feature("web") and _prepare_inspection_render():
		return
	_on_city_resize()
	_apply_snapshot()


func _prepare_inspection_render() -> bool:
	if size.x < 2.0 or size.y < 2.0:
		return false
	var origin := str(snapshot.get("current_node_id", ""))
	# Each inspection calls set_trip, preparing its curve and street labels
	# before the first click. The same route stays available for the ride.
	var routes: Array = []
	for id: String in nodes_by_id_cache:
		var stop: Dictionary = nodes_by_id_cache[id]
		_prepare_silhouette_parts(buildings.venue_meshes.get(survey.venue(_archetype(id)), []))
		if id != origin and stop.get("travel_enabled", false):
			_inspection_warmup_stops.append(id)
			routes.append(survey.route(_archetype(origin), _archetype(id), str(stop.get("city_method", "walk"))))
	if _inspection_warmup_stops.is_empty():
		return false
	# Build each alternate route mesh on the frame that first draws it.
	_inspection_previews = street.preview_builders(routes)
	# The first inspection begins at the overview pose. Warm there so the
	# first moving frame does not discover materials outside the tighter fit.
	var player_snapshot := snapshot
	snapshot = snapshot.duplicate(false)
	snapshot["selected_node_id"] = ""
	_on_city_resize()
	snapshot = player_snapshot
	# Warm the panorama before the cutaways. Panning can expose buildings
	# beyond the initial route crop that use another material variant.
	_inspection_warmup_pending = true
	var overview_size := camera.size
	camera.size = maxf(overview_size, _span_limit(camera.global_basis))
	city_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.frame_post_draw.connect(_restore_overview_size.bind(overview_size), CONNECT_ONE_SHOT)
	return true


func _restore_overview_size(overview_size: float) -> void:
	camera.size = overview_size
	if is_inside_tree():
		get_tree().process_frame.connect(_render_next_inspection, CONNECT_ONE_SHOT)


func _render_next_inspection() -> void:
	var stop := _inspection_warmup_stops[_next_inspection_warmup_stop]
	_inspection_previews[_next_inspection_warmup_stop].call()
	_next_inspection_warmup_stop += 1
	# Allocate each reachable stop's label and cutaway resources during city
	# installation. Draw one preview per frame without publishing a selection.
	_inspection_warmup_pending = false
	var player_snapshot := snapshot
	snapshot = snapshot.duplicate(false)
	snapshot["selected_node_id"] = stop
	_apply_snapshot(true)
	_update_silhouette_poses(true)
	silhouette.hide()
	snapshot = player_snapshot
	_inspection_warmup_pending = true
	city_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.frame_post_draw.connect(_finish_inspection_render, CONNECT_ONE_SHOT)


func _finish_inspection_render() -> void:
	if _next_inspection_warmup_stop < _inspection_warmup_stops.size():
		get_tree().process_frame.connect(_render_next_inspection, CONNECT_ONE_SHOT)
		return
	_inspection_previews.clear()
	_inspection_warmup_pending = false
	city_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	view_key = ""
	has_view = false
	_on_city_resize()
	queue_redraw()


# The full-city framing exposes both ends of the elevated line. Cover the
# train's wrap points with roofed terminals instead of clipping camera travel.
func _add_train_shed(tip: Vector3, neighbor: Vector3) -> void:
	var base := Transform3D(Basis.looking_at(neighbor - tip), tip)
	var sections := [
		[Vector3(0,-2.3,0), Vector3(9,1.9,17), Color("#33435a")],
		[Vector3(0,2.1,0), Vector3(9,0.8,17), Color("#6684a2")],
		[Vector3(0,2.65,0), Vector3(4,0.3,14), Color("#27384e")],
		[Vector3(0,0,5.8), Vector3(8,4,5), Color("#27384e")],
		[Vector3(0,1.7,-8.5), Vector3(8,0.35,0.25), Color("#ffc566")],
	]
	if tip.x > _district_bounds.get_center().x:
		# The eastern line terminates on a pier in the bay.
		sections.append([Vector3(0,-8.5,0), Vector3(16,1.8,23), Color("#566879")])
		for side: int in [-1, 1]:
			sections.append([Vector3(side*6,-6.9,0), Vector3(1.4,1.5,18), Color("#698590")])
			sections.append([Vector3(side*6,-6.0,0), Vector3(0.5,0.3,18), Color("#ffc566")])
	for side: int in [-1, 1]:
		sections.append([Vector3(side*3.75,0,0), Vector3(0.8,4,16.8), Color("#344958")])
		sections.append([Vector3(side*4.2,0.4,0), Vector3(0.14,0.7,15), Color("#91d6ec")])
		sections.append([Vector3(0,-5.5,side*5), Vector3(5,7,2), Color("#495772")])
	var terminal := MultiMeshInstance3D.new()
	var parts := MultiMesh.new()
	parts.transform_format = MultiMesh.TRANSFORM_3D
	parts.use_colors = true
	parts.mesh = BoxMesh.new()
	parts.instance_count = sections.size()
	for i in sections.size():
		var part: Array = sections[i]
		parts.set_instance_transform(i, Transform3D(Basis.from_scale(part[1]), part[0]))
		parts.set_instance_color(i, part[2])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	terminal.material_override = material
	terminal.multimesh = parts
	terminal.transform = base
	city_view.add_child(terminal)


func _move_train(delta: float) -> void:
	var length := railway.get_baked_length()
	if length < 2:
		return
	rail_distance += delta*10
	for i in train_cars.size():
		var d := fposmod(rail_distance+length*.45-i*8.3,length)
		var p := railway.sample_baked(d)
		var next := railway.sample_baked(minf(d+1,length))
		var heading := atan2(p.x - next.x, p.z - next.z)
		train_cars[i].transform = Transform3D(Basis(Vector3.UP, heading), p)


func _active_city() -> bool:
	return city_enabled and _city_ready and not _inspection_warmup_pending and is_instance_valid(city)


func allows_node_title(node_id: String) -> bool:
	return not city_enabled or (not node_id.is_empty() and node_id == snapshot.get("selected_node_id", ""))


func _texture_for_node(node: Dictionary) -> Texture2D:
	if city_enabled:
		var symbol: Texture2D = venue_symbols.get(node.get("archetype_id", node.get("id", "")))
		if symbol:
			return symbol
	return super(node)


func _plain_marker(is_current: bool, travel_enabled: bool) -> bool:
	return not _active_city() or (not is_current and not travel_enabled)


func _draw_stop_marker(pos: Vector2, node: Dictionary, is_current: bool, selected: bool,
		color: Color, fill: Color, alpha: float) -> void:
	if _plain_marker(is_current, node.get("travel_enabled", false)):
		super(pos, node, is_current, selected, color, fill, alpha)
		return
	var accent := PLAYER_PIN if is_current else (ROUTE_PIN if selected else OPTION_PIN)
	var radius := 20.0 if is_current or selected else 18.0
	ink.draw_circle(pos, radius + 4.0, PIN_INK, true, -1.0, true)
	ink.draw_circle(pos, radius, accent, false, 3.5, true)
	var icon := _texture_for_node(node)
	if icon:
		ink.draw_texture_rect(icon, Rect2(pos - ICON_SIZE * 0.5, ICON_SIZE), false)
	else:
		ink.draw_circle(pos, 6.0, accent)
	if is_current:
		ink.live(func() -> void:
			var pulse := 0.0 if snapshot.get("reduce_motion", false) else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003)
			ink.draw_circle(pos, radius + 7.0 + 3.0*pulse, Color(accent, 0.48-pulse*0.18), false, 2.5, true))
	elif selected:
		ink.draw_arc(pos, radius + 6.5, -PI*0.75, PI*0.75, 32, ROUTE_PIN, 2.5, true)


# Both visibility and visual bounds refresh the projected stops before this lookup.
func _you_tag_rect(node_id: String) -> Rect2:
	var pos: Vector2 = node_screen_position_cache.get(node_id, Vector2.ZERO)
	var tag_size := Vector2(39, 18)
	var above := pos.y >= 41
	if above and pos.y + 42 < size.y:
		for id in route_options:
			var other: Vector2 = node_screen_position_cache.get(id, Vector2.ZERO)
			if absf(other.x - pos.x) < 42 and other.y < pos.y and other.y > pos.y - 64:
				above = false
				break
	var y := pos.y - 39 if above else pos.y + 22
	return Rect2(Vector2(clampf(pos.x - tag_size.x/2, 2, maxf(2, size.x - tag_size.x - 2)), y).round(), tag_size)


func _draw_you_tag() -> void:
	var current := str(snapshot.get("current_node_id", ""))
	if current.is_empty() or current == snapshot.get("selected_node_id", "") or not node_is_in_view(current):
		return
	var rect := _you_tag_rect(current)
	ink.draw_rect(rect.grow(2), PIN_INK)
	ink.draw_rect(rect, PLAYER_PIN)
	var font := ThemeDB.fallback_font
	var baseline := rect.position + Vector2(0, roundf((rect.size.y - font.get_height(12))/2 + font.get_ascent(12)))
	ink.draw_string(font, baseline, "YOU", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, PIN_INK)


func _draw_destination_node_label(pos: Vector2, node: Dictionary, color: Color) -> void:
	if not has_venue_callout():
		super(pos, node, color)


func _archetype(node_id: String) -> String:
	return str(nodes_by_id_cache.get(node_id,{}).get("archetype_id",node_id))


func address_for_node(node_id: String) -> String:
	return str(survey.site(_archetype(node_id)).get("address","")) if city_enabled else ""


func _apply_snapshot(warming := false) -> void:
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
	var stops_changed := route_origin != origin or stops != visible_stops or route_options != available or not has_view
	route_origin = origin
	var selection_changed := last_selected_node_id != selected or not has_view
	var animate := has_view and is_visible_in_tree() and not warming
	if not warming:
		if has_view and last_selected_node_id.is_empty() and not selected.is_empty():
			route_return_view = {"center": center, "span": camera.size, "framing": framing}
		last_selected_node_id = selected
	view_key = key
	route_options = available
	stops = visible_stops
	buildings.set_active_stops(survey, stops)
	last_selection = _archetype(selected)
	if stops_changed:
		overview_points = _stop_points(_archetype(origin))
		for id in available:
			overview_points.append_array(_stop_points(_archetype(id)))
	var points := _stop_points(last_selection)
	if selection_changed or points != selection_points:
		selection_points = points
		selection_rect_dirty = true
	var legs := []
	var previews := []
	var from := _archetype(origin)
	if stops_changed:
		route_legs.clear()
	for id: String in available:
		if stops_changed:
			route_legs[id] = survey.route(from, _archetype(id), available[id])
		var trip: Array = route_legs[id]
		if stops_changed:
			for leg: Array in trip:
				for p: Array in leg[2]:
					overview_points.append(Vector3(p[0], 0.58, p[1]))
		if id == selected:
			legs = trip
		else:
			previews.append(trip)
	street.previews.show()
	street.set_previews(previews,legs)
	var route_changed := legs != street.current_legs
	street.set_trip(legs,snapshot.get("reduce_motion",false))
	if (selection_changed or route_changed) and can_frame and not selection_points.is_empty():
		fit_selection(animate)
	elif can_frame and selection_changed and selected.is_empty() and not route_return_view.is_empty():
		_restore_browse_view(animate)
	elif can_frame and (not has_view or (stops_changed and last_selection.is_empty())):
		if whole_city_active:
			show_whole_city(animate)
		else:
			show_all_stops(animate)
	elif can_frame and selection_changed and selected.is_empty():
		show_all_stops(animate)
	elif last_selection.is_empty() and inspecting_venue:
		framing = Framing.MANUAL
	_refresh_reveal()
	_sync_silhouette()
	layout_changed.emit()
	queue_redraw()


func _restore_browse_view(animate: bool) -> void:
	var previous := route_return_view
	route_return_view = {}
	if previous.framing == Framing.CITY:
		show_whole_city(animate)
	elif previous.framing == Framing.ROUTES:
		show_all_stops(animate)
	else:
		framing = Framing.MANUAL
		_frame(previous.center, previous.span, animate)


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


func _roof_anchor(axes: Basis) -> Vector3:
	# A card resize, pan or return visit changes the framing but not the
	# roof intersection. Include moving parts and relocated lots in the key.
	var transforms: Array[Transform3D] = []
	for part: MeshInstance3D in buildings.venue_meshes.get(survey.venue(last_selection), []):
		transforms.append(part.global_transform)
	var cached: Dictionary = roof_anchors.get(last_selection, {})
	if cached.get("axes") == axes and cached.transforms == transforms and cached.points == selection_points:
		return cached.anchor
	var anchor := _project_roof(axes)
	roof_anchors[last_selection] = {"axes": axes, "transforms": transforms, "points": selection_points, "anchor": anchor}
	return anchor


func _project_roof(axes: Basis) -> Vector3:
	var to_camera := axes.inverse()
	var bounds := AABB(to_camera * selection_points[0], Vector3.ZERO)
	for p in selection_points:
		bounds = bounds.expand(to_camera * p)
	var middle := bounds.get_center().x
	var best := -INF
	var anchor := selection_points[0]
	for part: MeshInstance3D in buildings.venue_meshes.get(survey.venue(last_selection), []):
		var to_view := Transform3D(to_camera, Vector3.ZERO) * part.global_transform
		var projected := to_view * part.mesh.get_faces()
		for i in range(0, projected.size(), 3):
			# Only triangles crossing the pin's vertical line can support it.
			var a := projected[i + 2]
			var bx := projected[i].x
			var cx := projected[i + 1].x
			if (a.x < middle and bx < middle and cx < middle) or (a.x > middle and bx > middle and cx > middle):
				continue
			for j in 3:
				var b := projected[i + j]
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
		var local := screen_from_world * selection_points
		for i in local.size():
			var point := screen_middle + Vector2(local[i].x, -local[i].y) * screen_pixels_per_unit
			selection_screen_rect = Rect2(point, Vector2.ZERO) if i == 0 else selection_screen_rect.expand(point)
		selection_rect_dirty = false
	return selection_screen_rect


func local_visual_rect_for_node(node_id: String) -> Rect2:
	var marker := super(node_id)
	if _active_city() and node_id == snapshot.get("current_node_id", "") and not allows_node_title(node_id):
		marker = marker.merge(_you_tag_rect(node_id).grow(2))
	if _active_city() and not selection_points.is_empty() and node_id == snapshot.get("selected_node_id",""):
		return marker.merge(_selected_building_rect())
	return marker


func has_venue_callout() -> bool:
	return _active_city() and not selection_points.is_empty() and not snapshot.get("selected_node_id","").is_empty()

func set_callout_height(height: float, refit := true) -> void:
	if is_equal_approx(height, callout_height):
		return
	callout_height = height
	if refit and inspecting_venue and has_venue_callout() and trip_elapsed < 0:
		fit_selection()


func fit_selection(animate := true) -> void:
	if not _active_city():
		return
	if selection_points.is_empty():
		show_all_stops(animate)
		return
	framing = Framing.VENUE
	var points := selection_points.duplicate()
	points.append(survey.pin(_archetype(str(snapshot.current_node_id))))
	points.append_array(street.waypoints)
	var axes := _view_axes(goal_tilt, goal_bearing)
	selection_anchor = _roof_anchor(axes)
	var padding := _rail_end_padding(axes)
	var pose := RouteFraming.fit(points, selection_anchor, axes, size, ROUTE_CONTEXT_SPAN, 0.0,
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
	framing = Framing.ROUTES
	if _active_city() and not overview_points.is_empty():
		_fit_points(overview_points,animate)


func show_whole_city(animate := true) -> void:
	framing = Framing.CITY
	if _active_city():
		has_view = true
		var middle := _district_bounds.get_center()
		var axes := _view_axes(goal_tilt, goal_bearing)
		_frame(Vector3(middle.x, CITY_ROOF_HEIGHT * 0.5, middle.y), _span_limit(axes), animate)


func _fit_points(points: PackedVector3Array, animate: bool) -> void:
	var pose := _fit_pose(points,_view_axes(goal_tilt,goal_bearing))
	has_view = true
	_frame(pose.center,pose.span,animate)


func _fit_pose(points: PackedVector3Array, axes: Basis) -> Dictionary:
	var to_camera := axes.inverse()
	var box := AABB(to_camera*points[0],Vector3.ZERO)
	for i in range(1,points.size()):
		box = box.expand(to_camera*points[i])
	var usable := Vector2(maxf(size.x,1),maxf(size.y,1))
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


static func _survey_rect(limits: Array) -> Rect2:
	return Rect2(Vector2(limits[0],limits[1]),Vector2(limits[2]-limits[0],limits[3]-limits[1])).grow(-3.0)


func _render_size() -> Vector2i:
	return _ride_pixels if trip_elapsed >= 0 else _map_pixels


func _footprint_per_unit(axes: Basis) -> Vector2:
	var bounds := _render_size()
	var aspect := float(bounds.x) / bounds.y
	var horizontal := Vector2(axes.x.x,axes.x.z).abs()*aspect
	var vertical := _ground_at(axes.y,axes)
	return (horizontal+Vector2(vertical.x,vertical.z).abs())*0.5


func _span_limit(axes: Basis) -> float:
	var bounds := _render_size()
	if fit_limit_size == bounds and fit_limit_axes == axes:
		return fit_limit_span
	# Project the entire playable district, independent of this run's revealed
	# pins. Leave enough room for the tallest venue and its marker at any yaw.
	var district := _district_bounds.size
	var extent := Vector3(district.x, CITY_ROOF_HEIGHT, district.y)
	var viewport := Vector2(bounds)
	var usable := viewport - Vector2.ONE * minf(72.0, viewport.y * 0.24)
	var required := maxf(axes.x.abs().dot(extent) / usable.x, axes.y.abs().dot(extent) / usable.y)
	var terrain_limit := _terrain_bounds.size / (_footprint_per_unit(axes) * 2.0)
	var limit := minf(required * viewport.y, minf(terrain_limit.x, terrain_limit.y))
	fit_limit_axes = axes
	fit_limit_size = bounds
	fit_limit_span = limit
	return limit


func _rail_end_padding(axes: Basis) -> Vector2:
	return Vector2(axes.x.abs().dot(RAIL_END_HALF_SIZE), axes.y.abs().dot(RAIL_END_HALF_SIZE))


func _bounded_center(at: Vector3, fitted: float, axes: Basis) -> Vector3:
	var key := [axes, _render_size(), fitted]
	if pan_limit_key != key:
		pan_limit_key = key
		var district := _district_bounds
		var terrain := _terrain_bounds
		var footprint := _footprint_per_unit(axes) * fitted
		var roof := _ground_at(Vector3.UP * CITY_ROOF_HEIGHT, axes)
		var inset := district.size * 0.32 * pow(fitted / _span_limit(axes), 2.0)
		# Keep every corner on rendered terrain. At full zoom-out keep the
		# district in view, then release the edges as the player zooms in.
		pan_limit_low = (district.position + inset + Vector2(roof.x, roof.z).min(Vector2.ZERO)).max(terrain.position + footprint)
		pan_limit_high = (district.end - inset + Vector2(roof.x, roof.z).max(Vector2.ZERO)).min(terrain.end - footprint).max(pan_limit_low)
	var ground := _ground_at(at, axes)
	return Vector3(clampf(ground.x, pan_limit_low.x, pan_limit_high.x), 0,
			clampf(ground.z, pan_limit_low.y, pan_limit_high.y))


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
	if moving_view:
		center = goal_center
		span = goal_span
	tilt = goal_tilt
	bearing = goal_bearing
	moving_view = false
	_update_camera()


func _advance_camera(delta: float) -> void:
	var weight := 1.0-exp(-11.0*minf(delta, 0.065))
	if moving_view:
		center = center.lerp(goal_center, weight)
		span = lerpf(span, goal_span, weight)
	var turn_weight := 1.0 - exp(-22.0 * minf(delta, 0.065)) if orbit_drag else weight
	tilt = lerpf(tilt,goal_tilt,turn_weight)
	bearing = rad_to_deg(lerp_angle(deg_to_rad(bearing),deg_to_rad(goal_bearing),turn_weight))
	var position_settled := not moving_view or (center.distance_to(goal_center) < .06 and absf(span - goal_span) < .04)
	var angle_settled := absf(tilt - goal_tilt) < .04 and absf(angle_difference(deg_to_rad(bearing), deg_to_rad(goal_bearing))) < .0007
	if position_settled and angle_settled:
		_settle_camera()
	else:
		_update_camera()


func _stop_framing() -> void:
	moving_view = false
	goal_center = center
	goal_span = span


func view_angles() -> Vector2:
	return Vector2(goal_tilt, goal_bearing)


func camera_axes() -> Basis:
	return _view_axes(tilt, bearing)


func orbit_from(start: Vector2, movement: Vector2) -> void:
	if not _active_city() or city_drag or trip_elapsed >= 0:
		return
	orbit_drag = true
	_set_view_angles(start.x + movement.y * 0.4, start.y - movement.x * 0.55, false)


func finish_orbit() -> void:
	if orbit_drag:
		orbit_drag = false
		_finish_orbit()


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
		7: zoom_map(1)
		8: zoom_map(-1)


func _set_view_angles(pitch: float, yaw: float, refit := true) -> void:
	var adjusted := Vector2(clampf(pitch, MIN_TILT, MAX_TILT), wrapf(yaw, -180.0, 180.0))
	if adjusted.is_equal_approx(view_angles()):
		return
	goal_tilt = adjusted.x
	goal_bearing = adjusted.y
	if refit:
		_finish_orbit()
	elif bool(snapshot.get("reduce_motion", false)):
		_settle_camera()


func _finish_orbit() -> void:
	if inspecting_venue and has_venue_callout():
		fit_selection()
	elif whole_city_active:
		show_whole_city()
	elif overview_active and not overview_points.is_empty():
		_fit_points(overview_points, true)
	else:
		if has_venue_callout():
			selection_anchor = _roof_anchor(_view_axes(goal_tilt, goal_bearing))
		_frame(goal_center if moving_view else center, goal_span if moving_view else span)


func handle_orbit_input(event: InputEvent) -> bool:
	if not _active_city() or trip_elapsed >= 0 or event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if orbit_drag and not event.pressed and view_angles() != orbit_start_angles:
			_finish_orbit()
		orbit_drag = event.pressed and not city_drag
		if orbit_drag:
			orbit_start_angles = view_angles()
		return not city_drag
	if event is InputEventMouseMotion and orbit_drag:
		# A lost release must end rotation.
		orbit_drag = (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if orbit_drag:
			_set_view_angles(goal_tilt + event.relative.y * 0.22, goal_bearing - event.relative.x * 0.24, false)
			return true
		if view_angles() != orbit_start_angles:
			_finish_orbit()
	return false


func _refresh_reveal() -> void:
	reveal_angle = Vector2(tilt, bearing)
	buildings.reveal(survey, last_selection if trip_elapsed < 0 else "", camera.global_basis.z)


func _update_camera() -> void:
	var axes := ride_axes if trip_elapsed >= 0 else _view_axes(tilt,bearing)
	var target := ride_camera if trip_elapsed >= 0 else camera
	var bounds := _render_size()
	if whole_city_active and orbit_drag and not moving_view and trip_elapsed < 0:
		var middle := _district_bounds.get_center()
		center = _ground_at(Vector3(middle.x, CITY_ROOF_HEIGHT * 0.5, middle.y), axes)
		span = _span_limit(axes)
	var rendered_span := span
	if trip_elapsed < 0 and (inspecting_venue or moving_view or orbit_drag):
		var rect := _terrain_bounds
		var ground := Vector2(center.x, center.z)
		var room := (ground - rect.position).min(rect.end - ground) / _footprint_per_unit(axes)
		rendered_span = minf(span, minf(room.x, room.y))
	else:
		span = minf(span, _span_limit(axes))
		center = _bounded_center(center,span,axes)
		rendered_span = span
	rendered_span = maxf(1.0, rendered_span)
	var distance := maxf(950.0,span*.5*axes.y.y/axes.z.y+265.0)
	var original_far := maxf(2500.0, distance * 2.0 + 300.0)
	silhouette_far = original_far
	# Snap the sample grid while preserving drag precision.
	var pixel := rendered_span / bounds.y
	var u := center.dot(axes.x)
	var v := center.dot(axes.y)
	var rendered := center + axes.x*(snappedf(u,pixel)-u) + axes.y*(snappedf(v,pixel)-v)
	var pose := Transform3D(axes, rendered + axes.z * distance)
	if target.transform != pose:
		target.transform = pose
	if target.size != rendered_span:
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
	if not _terrain_bounds.encloses(footprint):
		return original_far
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
	var view := Vector2(_map_pixels)
	var projected := _selected_building_rect().grow(4.0)
	var full_start := projected.position.floor()
	var full_end := projected.end.ceil()
	var start := full_start.clamp(Vector2.ZERO, view)
	var end := full_end.clamp(Vector2.ZERO, view)
	var covered := end - start
	if covered.x < 2 or covered.y < 2:
		buildings.set_cutaway_rect(Rect2())
		silhouette.hide()
		return
	var reserved := Vector2(silhouette_view.size)
	if OS.has_feature("web"):
		# Reserve framebuffer storage before the first visible inspection. The
		# projected coverage still uses one mask texel per city pixel.
		reserved = reserved.max(WEB_MASK_RESERVE)
	elif new_venue and (reserved.x > covered.x * 2.0 or reserved.y > covered.y * 2.0):
		reserved = MASK_MIN_SIZE
	var needed := Vector2(nearest_po2(ceili(covered.x)), nearest_po2(ceili(covered.y)))
	var mask_size := needed.max(reserved).min(view)
	var mask_start := start.min(view - mask_size)
	# Keep the crop attached to the venue on pixel-aligned pans. The map
	# holder clips the outline at its edges, so the mask can straddle them
	# without changing its camera or redrawing an unchanged silhouette.
	if full_end.x - full_start.x <= mask_size.x:
		mask_start.x = full_start.x
	if full_end.y - full_start.y <= mask_size.y:
		mask_start.y = full_start.y
	var region := Rect2(mask_start, mask_size)
	var offset := region.get_center() - view * 0.5
	var units_per_pixel := camera.size / view.y
	var axes := camera.transform.basis
	var ratio := Vector2(city_view.size) / view
	buildings.set_cutaway_rect(Rect2(region.position * ratio, region.size * ratio))
	var mask_pose := camera.transform.translated(
		(axes.x * offset.x - axes.y * offset.y) * units_per_pixel)
	var mask_span := region.size.y * units_per_pixel
	var previous_pose := silhouette_camera.transform
	# A snapped pan can reuse the cropped view.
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
	# Keep the backing mask stable but shade only the visible outline.
	silhouette_crop.region = Rect2(start - region.position, covered)
	silhouette.position = start * ui_scale
	silhouette.size = covered * ui_scale
	silhouette.show()


func _sync_silhouette_parts() -> void:
	var source: Array = buildings.venue_meshes.get(survey.venue(last_selection), [])
	for part: MeshInstance3D in silhouette_sources:
		if not source.has(part):
			silhouette_parts[part].hide()
	silhouette_sources = source
	_prepare_silhouette_parts(source)
	_update_silhouette_poses()


func _prepare_silhouette_parts(source: Array) -> void:
	for part: MeshInstance3D in source:
		if silhouette_parts.has(part):
			continue
		var projection := MeshInstance3D.new()
		projection.mesh = part.mesh
		projection.material_override = silhouette_material
		projection.hide()
		silhouette_view.add_child(projection)
		silhouette_parts[part] = projection


func _update_silhouette_poses(allow_hidden := false) -> void:
	if not allow_hidden and not silhouette.is_visible_in_tree():
		return
	for part: MeshInstance3D in silhouette_sources:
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
	var viewport_changed := _map_pixels != Vector2i(size.round())
	_map_pixels = Vector2i(size.round())
	city_view.size = _city_target_size(_map_pixels)
	if not has_view:
		_apply_snapshot()
		return
	if viewport_changed and inspecting_venue and has_venue_callout():
		_update_camera()
		fit_selection(is_visible_in_tree())
		return
	if viewport_changed and whole_city_active:
		show_whole_city(is_visible_in_tree())
		return
	if viewport_changed and overview_active:
		_update_camera()
		show_all_stops(is_visible_in_tree())
		return
	_update_camera()
	if moving_view:
		_frame(goal_center,goal_span)


func _rebuild_node_screen_position_cache() -> void:
	if not _active_city() or not camera.is_inside_tree():
		super()
		return
	# Keep the view and screen transforms separate so each point rounds as before.
	var local := screen_from_world * street.waypoints
	if not local.is_empty():
		var pixels := Basis.from_scale(Vector3(screen_pixels_per_unit, -screen_pixels_per_unit, 0))
		local = Transform3D(pixels, Vector3(screen_middle.x, screen_middle.y, 0)) * local
		route_screen_bounds = Rect2(Vector2(local[0].x, local[0].y), Vector2.ZERO)
		for point in local:
			route_screen_bounds = route_screen_bounds.expand(Vector2(point.x, point.y))
	# All fare card candidates test the same segments against a 3D slab.
	route_screen_points = local
	# The snapshot fixes each stop's door. Only the camera changes during a pan.
	if _stop_pins.is_empty():
		for id in nodes_by_id_cache:
			_stop_pins[id] = survey.pin(_archetype(id))
	node_screen_position_cache.clear()
	for id in _stop_pins:
		var p: Vector3 = _stop_pins[id]
		node_screen_position_cache[id] = _screen_position(p) if p != Vector3.ZERO else _normalized_position_from_variant(nodes_by_id_cache[id].get("position",{}))

	if has_venue_callout():
		node_screen_position_cache[snapshot.selected_node_id] = _screen_position(selection_anchor) - Vector2(0, ROOF_PIN_OFFSET)


func route_origin_rect() -> Rect2:
	var origin := str(snapshot.get("current_node_id", ""))
	if route_screen_points.is_empty() or origin == snapshot.get("selected_node_id", ""):
		return Rect2()
	return local_visual_rect_for_node(origin)


func route_overlaps_card(card: Rect2, origin_rect: Rect2) -> bool:
	if route_screen_points.is_empty():
		return false
	if origin_rect.has_area() and card.intersects(origin_rect):
		return true
	var padded := card.grow(10)
	if not padded.intersects(route_screen_bounds, true):
		return false
	var slab := AABB(Vector3(padded.position.x, padded.position.y, -1), Vector3(padded.size.x, padded.size.y, 2))
	# Fare cards start beside the destination, at the end of the route.
	for i in range(route_screen_points.size() - 1, 0, -1):
		if slab.intersects_segment(route_screen_points[i-1], route_screen_points[i]) != null:
			return true
	return false


func _paint_map() -> void:
	if not _active_city():
		silhouette.hide()
		super()
		return
	if _first_city_draw_frame < 0 and is_visible_in_tree():
		_first_city_draw_frame = Engine.get_process_frames()
	ink.draw_texture_rect(city_surface,Rect2(Vector2.ZERO,size),false)
	if has_venue_callout():
		var pin := local_position_for_node(snapshot.selected_node_id)
		var anchor := _screen_position(selection_anchor)
		ink.draw_line(pin, anchor, PIN_INK, 4.0, true)
		ink.draw_line(pin, anchor, ROUTE_PIN, 2.0, true)
		ink.draw_circle(anchor, 3.0, ROUTE_PIN, true, -1.0, true)
	_draw_nodes(true)
	_draw_you_tag()
	_draw_courier_header()
	_draw_sweep_marker()


func zoom_map(step: int, local_anchor := Vector2(-1,-1)) -> bool:
	if not _active_city():
		return super(step,local_anchor)
	return zoom_city(pow(NAVIGATION_ZOOM_INCREMENT, step), local_anchor)


func zoom_city(scale: float, local_anchor := Vector2(-1, -1)) -> bool:
	if not _active_city() or trip_elapsed >= 0 or (city_drag and dragged) or pending_pinch or orbit_drag or scale <= 0.0:
		return false
	var anchor := local_anchor if local_anchor.x >= 0 else screen_middle
	var current_axes := camera.global_basis
	var destination_axes := _view_axes(goal_tilt, goal_bearing)
	var limit := _span_limit(destination_axes)
	var visible_span := camera.size
	var base_span := goal_span if moving_view and framing == Framing.MANUAL else visible_span
	var requested := clampf(base_span * scale, minf(60, limit), limit)
	if is_equal_approx(requested, base_span):
		return true
	var offset := (anchor - screen_middle) / screen_pixels_per_unit
	var ground_offset := _ground_at(current_axes.x * offset.x - current_axes.y * offset.y, current_axes)
	var target_offset := _ground_at(destination_axes.x * offset.x - destination_axes.y * offset.y,
			destination_axes) * (requested / visible_span)
	# Ease both parts of the camera transform from the pose currently on screen.
	span = visible_span
	framing = Framing.MANUAL
	_frame(center + ground_offset - target_offset, requested)
	return true


func pinch_map(previous: Vector2, current: Vector2, other: Vector2) -> void:
	if not _active_city() or trip_elapsed >= 0 or orbit_drag or previous == current:
		return
	# Accumulate both fingers' events against one pose per rendered frame.
	# The point under the old midpoint follows the new midpoint, even at a zoom limit.
	if not pending_pinch:
		span = camera.size
		goal_tilt = tilt
		goal_bearing = bearing
		_stop_framing()
		framing = Framing.MANUAL
		pending_pinch = true
	var axes := camera.global_basis
	var limit := _span_limit(axes)
	var scale := maxf(previous.distance_to(other), 12.0) / maxf(current.distance_to(other), 12.0)
	var next_span := clampf(span * scale, minf(60.0, limit), limit)
	var before := (previous.lerp(other, 0.5) - screen_middle) * span
	var after := (current.lerp(other, 0.5) - screen_middle) * next_span
	var offset := (before - after) / _map_pixels.y
	center += _ground_at(axes.x * offset.x - axes.y * offset.y, axes)
	span = next_span


func finish_pinch() -> void:
	if pending_pinch:
		pending_pinch = false
		_update_camera()
		_stop_framing()


func _apply_pending_pan() -> void:
	if pending_pan == Vector2.ZERO:
		return
	var movement := pending_pan / screen_pixels_per_unit
	var axes := camera.global_basis
	center += _on_ground(axes.x * movement.x - axes.y * movement.y)
	pending_pan = Vector2.ZERO
	_update_camera()


func begin_navigation_drag(at: Vector2) -> void:
	if not _active_city():
		super(at)
		return
	if city_drag or orbit_drag:
		return
	city_drag = true
	dragged = false
	pending_pan = Vector2.ZERO
	drag_start = at
	drag_last = at


func update_navigation_drag(at: Vector2) -> bool:
	if not _active_city():
		return super(at)
	if not city_drag:
		return false
	if not dragged:
		if at.distance_to(drag_start) < NAVIGATION_DRAG_THRESHOLD:
			return false
		dragged = true
		span = camera.size
		_stop_framing()
		framing = Framing.MANUAL
	pending_pan += drag_last - at
	drag_last = at
	return true


func preserves_route_on_pan() -> bool:
	return _active_city()


func navigation_drag_in_progress() -> bool:
	return city_drag if _active_city() else super()


func end_navigation_drag() -> bool:
	if not _active_city():
		return super()
	_apply_pending_pan()
	city_drag = false
	return dragged


func route_at(at: Vector2) -> String:
	if not _active_city() or trip_elapsed >= 0 or not Rect2(Vector2.ZERO, size).has_point(at):
		return ""
	var closest := ""
	var best := ROUTE_CLICK_RADIUS * ROUTE_CLICK_RADIUS
	var closest_door := INF
	for id: String in route_legs:
		var legs: Array = route_legs[id]
		var distance := INF
		for leg: Array in legs:
			var previous := Vector2.INF
			for point: Array in leg[2]:
				var screen := _screen_position(Vector3(point[0], 0.58, point[1]))
				if previous.is_finite():
					var on_route := Geometry2D.get_closest_point_to_segment(at, previous, screen)
					distance = minf(distance, at.distance_squared_to(on_route))
				previous = screen
		if distance > best and not is_equal_approx(distance, best):
			continue
		var door := at.distance_squared_to(_screen_position(survey.pin(_archetype(id))))
		# Shared stretches belong to the selected route first, then to the nearer stop.
		if is_equal_approx(distance, best) and not closest.is_empty() and id != last_selected_node_id:
			if closest == last_selected_node_id or door >= closest_door:
				continue
		closest = id
		best = distance
		closest_door = door
	return closest


func reset_navigation_view() -> void:
	if not _active_city():
		super()


func can_start_ride(receipt: Dictionary) -> bool:
	if not _active_city() or not is_inside_tree() or _first_city_draw_frame < 0 \
			or Engine.get_process_frames() <= _first_city_draw_frame:
		return false
	return survey.venue(str(receipt.get("origin_archetype_id", ""))) \
			!= survey.venue(str(receipt.get("effective_destination_archetype_id", "")))


func prepare_ride_view(display_size: Vector2) -> void:
	# Layout runs before departure, which can still be cancelled. Keep the
	# map's size and camera until the ride actually takes over.
	if share_ride_view and trip_elapsed < 0:
		return
	var pixels := Vector2i(display_size.round()).max(Vector2i(2, 2))
	if ride_view == null:
		# WebGL can run out of memory allocating a second multisampled city
		# while loading the destination. The ride covers the map, so share it.
		if share_ride_view:
			ride_view = city_view
			ride_surface = city_surface
		else:
			ride_view = SubViewport.new()
			ride_view.world_3d = city_view.world_3d
			ride_view.msaa_3d = city_view.msaa_3d
			ride_view.mesh_lod_threshold = city_view.mesh_lod_threshold
			ride_view.handle_input_locally = false
			ride_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			add_child(ride_view)
			ride_surface = CanvasTexture.new()
			ride_surface.diffuse_texture = ride_view.get_texture()
			ride_surface.texture_filter = city_surface.texture_filter
		ride_camera = Camera3D.new()
		ride_camera.projection = camera.projection
		# The ride header already shows the current street.
		ride_camera.cull_mask &= ~StreetRoute.STREET_LABEL_LAYER
		ride_camera.near = camera.near
		ride_view.add_child(ride_camera)
		ride_camera.current = ride_view != city_view
	elif _ride_pixels == pixels and ride_view.size == _city_target_size(pixels):
		return
	_ride_pixels = pixels
	ride_view.size = _city_target_size(pixels)
	if trip_elapsed < 0:
		ride_camera.transform = camera.transform
		ride_camera.size = camera.size
		ride_camera.far = camera.far
		ride_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func start_ride(receipt: Dictionary, display_size: Vector2, focus_uv: Vector2) -> Texture2D:
	if not can_start_ride(receipt):
		return null
	var from := str(receipt.get("origin_archetype_id",""))
	var to := str(receipt.get("effective_destination_archetype_id",""))
	trip_mode = str(receipt.get("travel_method_kind",""))
	var legs := survey.route(from,to,trip_mode)
	if legs.is_empty():
		return null
	trip_elapsed = 0
	prepare_ride_view(display_size)
	if ride_view == city_view:
		ride_camera.make_current()
	ride_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_stop_framing()
	silhouette.hide()
	street.previews.hide()
	street.set_trip(legs,bool(snapshot.get("reduce_motion",false)))
	browse_center = center
	browse_span = span
	last_selection = to
	_refresh_reveal()
	trip_departure_minute = receipt.get("departed_game_clock_minutes", snapshot.get("clock_minute_of_day", RunState.GAME_CLOCK_START_MINUTE))
	trip_arrival_minute = receipt.get("arrived_game_clock_minutes", trip_departure_minute + int(receipt.get("base_minutes", 0)))
	start_center = center
	var previous_height := maxi(1, _map_pixels.y)
	start_span = maxf(1.0, minf(span * _ride_pixels.y / previous_height, _span_limit(camera.global_basis)))
	var route_length := street.path.get_baked_length()
	trip_duration = clampf(2.6+route_length*.004,3.2,6.0)
	arrival_door = survey.pin(to)
	arrival_focus_uv = focus_uv.clamp(Vector2(0.44, 0.55), Vector2(0.56, 0.78))
	var lot := survey.site(to)
	var frontage: Array = lot.ref
	var approach := arrival_door - Vector3(float(frontage[0]), arrival_door.y, float(frontage[1]))
	if approach.is_zero_approx():
		approach = street.path.sample_baked(maxf(0.0, route_length - 20.0)) - arrival_door
	arrival_angles = _frontage_angles(atan2(approach.x, approach.z), survey.venue(to))
	arrival_width = float(lot.get("width", 42.0))
	rider.show()
	advance_ride(0)
	return ride_surface


func _frontage_angles(front_bearing: float, venue: String) -> Vector2:
	var best := Vector2(34.0, bearing)
	var best_score := -INF
	var turn := rad_to_deg(angle_difference(deg_to_rad(bearing), front_bearing))
	var front := clampf(turn, -MAX_ARRIVAL_TURN, MAX_ARRIVAL_TURN)
	for pitch: float in [34.0, 49.0, 62.0]:
		for offset: float in [front, 0.0, -MAX_ARRIVAL_TURN, MAX_ARRIVAL_TURN]:
			var axes := _view_axes(pitch, bearing + offset)
			var clearance := buildings.frontage_clearance(arrival_door + Vector3.UP * 2.0, axes.z, venue)
			if pitch == 34.0 and offset == front and clearance >= 170.0:
				return Vector2(pitch, bearing + offset)
			var score := minf(clearance, 170.0) - (pitch - 34.0) - absf(offset - front) * 0.4 - absf(offset) * 0.25
			if score > best_score:
				best_score = score
				best = Vector2(pitch, bearing + offset)
	return best


func advance_ride(delta: float) -> bool:
	if trip_elapsed < 0:
		return false
	trip_elapsed += maxf(0,delta)
	var t := ride_progress()
	_light_city(lerpf(trip_departure_minute, trip_arrival_minute, t))
	var length := street.path.get_baked_length()
	var d := length*smoothstep(0,1,t)
	var p := street.path.sample_baked(d)
	var ahead := street.path.sample_baked(minf(length,d+2))
	var leg := street.leg_at(d)
	current_street = street.streets[leg]
	var mode := "night_cab" if trip_mode=="night_cab" and street.modes[leg]=="taxi" else street.modes[leg]
	rider.move_to(p,ahead,mode,d)
	var remaining := trip_duration - trip_elapsed
	if remaining < GUIDANCE_FADE_SECONDS:
		_set_guidance_opacity(smoothstep(0.0, GUIDANCE_FADE_SECONDS, remaining))
	var departure := smoothstep(0.0, 1.2, trip_elapsed)
	var approach := smoothstep(0.60, 1.0, t)
	var ride_angles := Vector2(tilt, bearing).lerp(arrival_angles, smoothstep(0.38, 0.84, t))
	ride_axes = _view_axes(ride_angles.x, ride_angles.y)
	var aspect := float(_ride_pixels.x) / _ride_pixels.y
	var cruising_span := 81.0 if trip_mode == "walk" else 101.0
	var facade_span := clampf(arrival_width / (aspect * 0.66), 25.0, 46.0)
	span = lerpf(lerpf(start_span, cruising_span, departure), facade_span, approach)

	# Round the camera path at intersections while the rider follows the street
	# exactly. Taper the sample window to land on the actual end of the route.
	var radius := minf(span * 0.12, minf(d, length - d))
	var neighbors := street.path.sample_baked(d - radius) + street.path.sample_baked(d + radius)
	var track := p.lerp(neighbors * 0.5, 0.5)
	var offset := (arrival_focus_uv - Vector2(0.5, 0.5)) * Vector2(aspect, -1.0) * span
	var focus := track + Vector3.UP * lerpf(5.0, 1.1, approach)
	focus -= (ride_axes.x * offset.x + ride_axes.y * offset.y) * approach
	center = start_center.lerp(_ground_at(focus, ride_axes), departure)
	_update_camera()
	return t < 1.0


func _set_guidance_opacity(opacity: float) -> void:
	street.neon.set_shader_parameter("guidance_opacity", opacity)
	street.occluded.set_shader_parameter("guidance_opacity", opacity)
	rider.locator_material.set_shader_parameter("guidance_opacity", opacity)


func ride_progress() -> float:
	return clampf(trip_elapsed / trip_duration, 0.0, 1.0)


func resize_ride(display_size: Vector2) -> void:
	if trip_elapsed >= 0 and Vector2i(display_size.round()) != _ride_pixels:
		prepare_ride_view(display_size)
		advance_ride(0.0)


func finish_ride() -> void:
	if trip_elapsed < 0:
		return
	trip_elapsed = -1
	_set_guidance_opacity(1.0)
	if ride_view == city_view:
		camera.make_current()
	else:
		ride_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	rider.hide()
	center = browse_center
	span = browse_span
	_stop_framing()
	view_key = ""
	_browse_ride_restore_pending = true
	_restore_browse_view_after_ride()
	if ride_view == city_view and _browse_ride_restore_pending:
		# The exterior has replaced the last ride frame. Release its full-size
		# WebGL targets until the map restores its own size on the next open.
		city_view.size = Vector2i(2, 2)


func _restore_browse_view_after_ride() -> void:
	# The exterior shot still covers the map. Restore its viewport when it is next opened.
	if _browse_ride_restore_pending and is_visible_in_tree() and trip_elapsed < 0:
		_browse_ride_restore_pending = false
		_on_city_resize()
		_apply_snapshot()
