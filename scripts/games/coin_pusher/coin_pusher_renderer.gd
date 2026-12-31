class_name CoinPusherRenderer
extends RefCounted

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")


const CoinPusherSolverAPIScript := preload("res://scripts/games/coin_pusher/coin_pusher_solver_api.gd")
const Cabinet := preload("res://scripts/games/coin_pusher/pusher_cabinet.gd")
const DESIGN_SIZE := CoinPusherGame.CABINET_SIZE
var skin := Cabinet.new()
var _kick := Vector2.ZERO
const PLAYFIELD_RECT := Cabinet.SCREEN
# Same projection as the native batch. The cabinet is built around it.
const DECK_WIDTH := 796.0 * 0.91
const DECK_DEPTH := 276.0 * 0.34
const DECK_FRONT := 338.0
const CHUTE_Y := 92.0
const SCHEMA_DEFAULT_WIDTH := 100000.0
const SCHEMA_DEFAULT_BACK_Y := 78000.0
const SCHEMA_DEFAULT_COIN_HEIGHT := 950.0
const SCHEMA_DEFAULT_COIN_RADIUS := 2350.0
const REAR_WIDTH_FACTOR := 0.78
const COIN_RX := SCHEMA_DEFAULT_COIN_RADIUS / SCHEMA_DEFAULT_WIDTH * DECK_WIDTH
const COIN_RY := 12.0
const Z_LAYER_OFFSET := 10.0
const ELLIPSE_SEGMENTS := 12
const PEG_OCTAGON := [
	Vector2(1.0, 0.0), Vector2(0.70710678, 0.70710678),
	Vector2(0.0, 1.0), Vector2(-0.70710678, 0.70710678),
	Vector2(-1.0, 0.0), Vector2(-0.70710678, -0.70710678),
	Vector2(0.0, -1.0), Vector2(0.70710678, -0.70710678),
]
const BATCH_CAPACITY := 600
const STATIC_CACHE_LAYER_COUNT := 4
const STATIC_CACHE_LAYER_SHELL := 0
const STATIC_CACHE_LAYER_PLAYFIELD_PRE := 1
const STATIC_CACHE_LAYER_PLAYFIELD_POST := 2
const STATIC_CACHE_LAYER_BACKGLASS := 3
const ATLAS_FRAME_SIZE := Vector2i(40, 32)
const ROTATION_VARIANTS := [-0.12, -0.04, 0.04, 0.12]
const AIRBORNE_SHADOW_OFFSET := Vector2(12, 10)
const MAX_FEATURE_ITEM_TEXTURES := 64

const NEUTRAL_CABINET := {
	"identity": "generic", "marquee": "COIN PUSHER", "palette": "neutral", "topper_style": "none", "marquee_subline": "",
	"backglass_display": {"style": "none"},
	"body_colors": {"default": "#c9c5b8"}, "body_labels": {},
	"colors": {"body": "#454851", "side": "#252831", "trim": "#b8b4a8", "light": "#f4f1e8", "glass": "#8ba3ad", "deck": "#24343a", "platform": "#77746b", "backglass": "#30343c"},
}

var _coin_texture: Texture2D
var _coin_multimesh: MultiMesh
var _coin_mesh: Mesh
var _sorted_body_cache: Array = []
var _sorted_body_cache_key := ""
var _sorted_body_cache_source: Array = []
var _coin_transform_buffer := PackedVector2Array()
var _coin_color_buffer := PackedColorArray()
var _palette_cache_key := ""
var _palette_cache: Dictionary = {}
var _static_cache_viewports: Array[SubViewport] = []
var _static_cache_canvases: Array[Control] = []
var _static_cache_key := ""
var _static_cache_pending := true
var _static_cache_pending_layers := [true, true, true, true]
var _static_cache_host: Control
var _static_cache_font: Font
var _static_cache_pixel_size := Vector2i.ZERO
var _static_cache_state_key := ""
var _static_cache_backglass_key := ""
var _static_cache_locked := false
var _hardware_cache_canvas: Control
var _hardware_cache_host: Control
var _hardware_cache_key := ""
var _hardware_cache_prepared_for_next_draw := false
var _entry_hardware_layout_static_key := ""
var _entry_hardware_layout_carriage := -1
var _entry_hardware_layout_cache: Dictionary = {}
var _hardware_catalog_cache_key := ""
var _hardware_catalog_cache: Array = []
var _delivery_board_cache: Dictionary = {}
var _delivery_board_cache_values := Vector4i()
var _delivery_board_cache_x_max := 0
var _delivery_board_cache_valid := false
var _world_width := SCHEMA_DEFAULT_WIDTH
var _world_back_y := SCHEMA_DEFAULT_BACK_Y
var _coin_height := SCHEMA_DEFAULT_COIN_HEIGHT
var _coin_radius := SCHEMA_DEFAULT_COIN_RADIUS
var _perf_stage_samples: Dictionary = {}
var _prepared_batch: Dictionary = {}
var _prepared_batch_static_key := ""
var _prepared_batch_session_key := ""
var _prepared_batch_view_serial := -1
var _prepared_batch_alpha := -1.0
var _prepared_batch_uploaded := false
var _feature_item_texture_cache: Dictionary = {}


func draw(surface, state: Dictionary) -> bool:
	if str(state.get("surface_renderer", "")) != "coin_pusher":
		return false
	var capture_stages := bool(state.get("coin_pusher_perf_stage_capture", false))
	var stage_started_usec := Time.get_ticks_usec() if capture_stages else 0
	_ensure_coin_batch()
	_configure_projection(state)
	surface.surface_begin_design_space(DESIGN_SIZE)
	var cabinet := _cabinet(state)
	var colors := _colors(cabinet)
	if bool(state.get("coin_pusher_locked", false)):
		colors = _locked_colors(colors)
	skin.setup(cabinet,colors)
	_kick = skin.kick(state)
	var static_cached := _prepare_static_cache(surface, state)
	stage_started_usec = _capture_perf_stage("setup_cache", stage_started_usec, capture_stages)
	if not static_cached:
		_draw_floor_and_shell(surface, cabinet, colors)
	else:
		_draw_static_cache_texture(surface, STATIC_CACHE_LAYER_SHELL)
	stage_started_usec = _capture_perf_stage("shell", stage_started_usec, capture_stages)
	if not static_cached:
		_draw_backglass(surface, state, cabinet, colors)
	else:
		_draw_static_cache_texture(surface, STATIC_CACHE_LAYER_BACKGLASS)
	stage_started_usec = _capture_perf_stage("backglass", stage_started_usec, capture_stages)
	_shift_playfield(surface)
	if not static_cached:
		_draw_playfield(surface, state, colors, cabinet)
		stage_started_usec = _capture_perf_stage("playfield_uncached", stage_started_usec, capture_stages)
	else:
		_draw_static_cache_texture(surface, STATIC_CACHE_LAYER_PLAYFIELD_PRE)
		stage_started_usec = _capture_perf_stage("static_pre", stage_started_usec, capture_stages)
		_draw_playfield(surface, state, colors, cabinet, false, true, false, false)
		stage_started_usec = _capture_perf_stage("platform", stage_started_usec, capture_stages)
		_draw_static_cache_texture(surface, STATIC_CACHE_LAYER_PLAYFIELD_POST)
		stage_started_usec = _capture_perf_stage("static_post", stage_started_usec, capture_stages)
		_draw_playfield(surface, state, colors, cabinet, false, false, false, true)
		stage_started_usec = _capture_perf_stage("bodies", stage_started_usec, capture_stages)
	_draw_glass(surface, colors)
	if _kick != Vector2.ZERO:
		surface.surface_begin_design_space(DESIGN_SIZE)
	skin.lights(surface,state,colors)
	stage_started_usec = _capture_perf_stage("glass", stage_started_usec, capture_stages)
	if not _prepare_hardware_cache(surface, state):
		_draw_hardware(surface, state, colors)
	skin.hardware_feedback(surface, state, _entry_hardware_layout(state))
	CoinPusherGame.Camera.draw(surface, state, int(surface.surface_simulation_time_msec()))
	var reading := bool(state.get("coin_pusher_rules_open", false))
	var rules_hover := _hardware_hovered(surface, state, CoinPusherGame.RULES_ACTION)
	skin.rocker(surface, Cabinet.RULES, "RULES", reading or rules_hover, true)
	if reading:
		# The card is the sole hit target. Closing it cannot fire the control underneath.
		surface.surface_add_exact_hit(Rect2(Vector2.ZERO, DESIGN_SIZE), CoinPusherGame.RULES_ACTION)
	else:
		surface.surface_add_exact_hit(Cabinet.RULES, CoinPusherGame.RULES_ACTION)
		_register_hardware_hits(surface, state)
	stage_started_usec = _capture_perf_stage("hardware", stage_started_usec, capture_stages)
	surface.surface_end_design_space()
	_capture_perf_stage("end_design_space", stage_started_usec, capture_stages)
	return true


func _shift_playfield(surface) -> void:
	if _kick != Vector2.ZERO and surface is Control:
		var transform: Dictionary = surface.debug_design_space_transform(DESIGN_SIZE,_kick)
		surface.draw_set_transform(transform.position,0.0,transform.scale)


func reset_performance_stage_counters() -> void:
	_perf_stage_samples.clear()


func performance_stage_counters() -> Dictionary:
	return _perf_stage_samples.duplicate(true)


func prepare_render_state(state: Dictionary) -> void:
	if str(state.get("surface_renderer", "")) != "coin_pusher":
		return
	if _prepared_batch_matches(state):
		_prepare_hardware_for_next_draw(state)
		_entry_hardware_layout(state)
		return
	_configure_projection(state)
	var cabinet := _cabinet(state)
	var geometry_value: Variant = state.get("coin_pusher_geometry")
	var apparatus_value: Variant = state.get("coin_pusher_apparatus")
	var body_colors_value: Variant = cabinet.get("body_colors")
	var current_packed_value: Variant = state.get("coin_pusher_current_packed")
	var previous_packed_value: Variant = state.get("coin_pusher_previous_packed")
	var geometry: Dictionary = geometry_value if typeof(geometry_value) == TYPE_DICTIONARY else {}
	var apparatus: Dictionary = apparatus_value if typeof(apparatus_value) == TYPE_DICTIONARY else {}
	var body_colors: Dictionary = body_colors_value if typeof(body_colors_value) == TYPE_DICTIONARY else {}
	var current_packed: PackedInt64Array = current_packed_value if typeof(current_packed_value) == TYPE_PACKED_INT64_ARRAY else PackedInt64Array()
	var previous_packed: PackedInt64Array = previous_packed_value if typeof(previous_packed_value) == TYPE_PACKED_INT64_ARRAY else PackedInt64Array()
	if current_packed.is_empty():
		_clear_prepared_batch()
		return
	_ensure_coin_batch()
	var alpha := 1.0 if bool(state.get("reduce_motion", false)) else clampf(float(state.get("coin_pusher_interpolation_alpha", 1.0)), 0.0, 1.0)
	var config := _batch_config(apparatus, geometry, body_colors)
	_prepared_batch = CoinPusherSolverAPIScript.native_live_render_batch_packed(config, current_packed, previous_packed, alpha)
	if _prepared_batch.is_empty():
		_clear_prepared_batch()
		return
	_animate_native_arrivals(state, _prepared_batch)
	_prepared_batch_static_key = str(state.get("coin_pusher_static_content_key", ""))
	_prepared_batch_session_key = str(state.get("coin_pusher_presentation_session_key", ""))
	_prepared_batch_view_serial = int(state.get("coin_pusher_presentation_view_serial", -1))
	_prepared_batch_alpha = alpha
	_upload_prepared_batch()
	_prepare_hardware_for_next_draw(state)
	_entry_hardware_layout(state)


func _prepare_hardware_for_next_draw(state: Dictionary) -> void:
	if not is_instance_valid(_hardware_cache_host):
		return
	_prepare_hardware_cache(_hardware_cache_host, state, false)
	_hardware_cache_prepared_for_next_draw = true


func _prepared_batch_matches(state: Dictionary) -> bool:
	if _prepared_batch.is_empty():
		return false
	var alpha := 1.0 if bool(state.get("reduce_motion", false)) else clampf(float(state.get("coin_pusher_interpolation_alpha", 1.0)), 0.0, 1.0)
	return _prepared_batch_static_key == str(state.get("coin_pusher_static_content_key", "")) \
		and _prepared_batch_session_key == str(state.get("coin_pusher_presentation_session_key", "")) \
		and _prepared_batch_view_serial == int(state.get("coin_pusher_presentation_view_serial", -1)) \
		and _prepared_batch_alpha == alpha


func _clear_prepared_batch() -> void:
	_prepared_batch = {}
	_prepared_batch_static_key = ""
	_prepared_batch_session_key = ""
	_prepared_batch_view_serial = -1
	_prepared_batch_alpha = -1.0
	_prepared_batch_uploaded = false


func release_surface_host(surface) -> void:
	# The shared surface owns Web cache nodes.
	if _hardware_cache_host == surface:
		if is_instance_valid(_hardware_cache_canvas):
			_hardware_cache_canvas.visible = false
			_hardware_cache_canvas.queue_free()
		_hardware_cache_canvas = null
		_hardware_cache_host = null
		_hardware_cache_key = ""
		_hardware_cache_prepared_for_next_draw = false
	if _static_cache_host == surface:
		for viewport in _static_cache_viewports:
			if is_instance_valid(viewport):
				viewport.queue_free()
		_static_cache_viewports.clear()
		_static_cache_canvases.clear()
		_static_cache_host = null
		_static_cache_key = ""
		_static_cache_state_key = ""
		_static_cache_backglass_key = ""
		_static_cache_pending = true
		_static_cache_pending_layers = [true, true, true, true]
		if is_instance_valid(_static_cache_font) and _static_cache_font.changed.is_connected(_on_static_cache_font_changed):
			_static_cache_font.changed.disconnect(_on_static_cache_font_changed)
		_static_cache_font = null
	_clear_prepared_batch()


func _batch_config(apparatus: Dictionary, geometry: Dictionary, colors: Dictionary) -> Dictionary:
	return {
		"world_width": _world_width, "world_back_y": _world_back_y,
		"coin_height": _coin_height, "coin_radius": _coin_radius,
		"board": _delivery_board(apparatus, geometry), "body_colors": colors,
	}


func _upload_prepared_batch() -> void:
	if _prepared_batch.is_empty() or typeof(_prepared_batch.get("buffer", null)) != TYPE_PACKED_FLOAT32_ARRAY:
		_prepared_batch_uploaded = false
		return
	var count := int(_prepared_batch.get("count", 0))
	if _coin_multimesh.instance_count != count:
		_coin_multimesh.instance_count = count
	_coin_multimesh.visible_instance_count = count
	_coin_multimesh.buffer = _prepared_batch["buffer"] as PackedFloat32Array
	_prepared_batch_uploaded = true


func _capture_perf_stage(stage_id: String, started_usec: int, enabled: bool) -> int:
	if not enabled:
		return 0
	var finished_usec := Time.get_ticks_usec()
	var samples: Array = _perf_stage_samples.get(stage_id, [])
	samples.append(finished_usec - started_usec)
	_perf_stage_samples[stage_id] = samples
	return finished_usec


func _locked_colors(colors: Dictionary) -> Dictionary:
	var result := colors.duplicate(false)
	for key in result.keys():
		if result[key] is Color:
			result[key] = (result[key] as Color).darkened(0.78)
	return result


func _draw_floor_and_shell(surface, cabinet: Dictionary, colors: Dictionary) -> void:
	skin.setup(cabinet,colors)
	skin.shell(surface,colors)


func _draw_backglass(surface, state: Dictionary, _cabinet_data: Dictionary, colors: Dictionary) -> void:
	skin.goal(surface,state.get("coin_pusher_goal",{}),colors)


func _draw_playfield(surface, state: Dictionary, colors: Dictionary, cabinet: Dictionary, draw_static_pre: bool = true, draw_platform: bool = true, draw_static_post: bool = true, draw_bodies: bool = true) -> void:
	var geometry_value: Variant = state.get("coin_pusher_geometry")
	var apparatus_value: Variant = state.get("coin_pusher_apparatus")
	var geometry: Dictionary = geometry_value if typeof(geometry_value) == TYPE_DICTIONARY else {}
	var apparatus: Dictionary = apparatus_value if typeof(apparatus_value) == TYPE_DICTIONARY else {}
	var current_face_y := float(state.get("coin_pusher_face_position_y", 43000))
	var previous_face_y := float(state.get("coin_pusher_previous_face_position_y", current_face_y))
	var interpolation_alpha := 1.0 if bool(state.get("reduce_motion", false)) else clampf(float(state.get("coin_pusher_interpolation_alpha", 1.0)), 0.0, 1.0)
	var face_y := int(round(lerpf(previous_face_y, current_face_y, interpolation_alpha)))
	var platform_top_z := int(geometry.get("platform_top_z", 3600))
	# The drop board sits slightly forward of the back plate. End the visible
	# shelf at its foot so the lowest pegs stay in the upright glass.
	var board := _delivery_board(apparatus, geometry)
	var back_plate_y := mini(int(geometry.get("back_plate_y", 78000)), int(board.y))
	var tray_lip_y := int(geometry.get("tray_lip_y", 4000))
	var payout_ramp_run := maxi(1, int(geometry.get("payout_ramp_run", 6500)))
	var payout_ramp_rise := maxi(0, int(geometry.get("payout_ramp_rise", 900)))
	var payout_apron_drop := maxi(1, int(geometry.get("payout_apron_drop", 3000)))
	if draw_static_pre:
		surface.draw_rect(PLAYFIELD_RECT, Color("#07131c"))
		_draw_side_walls(surface, colors, back_plate_y, platform_top_z)
	var back_left := _project(0, back_plate_y, 0)
	var back_right := _project(int(geometry.get("width", 100000)), back_plate_y, 0)
	if draw_static_pre:
		surface.surface_filled_polygon(PackedVector2Array([back_left + Vector2(0, -20), back_right + Vector2(0, -20), back_right + Vector2(0, 6), back_left + Vector2(0, 6)]), colors["trim"].darkened(0.35)) # SA2_PER_FRAME_OK: four projected public geometry points.
		_draw_delivery_board(surface, apparatus, geometry, colors)
	var lip_left := _project(0, tray_lip_y, payout_ramp_rise)
	var lip_right := _project(int(geometry.get("width", 100000)), tray_lip_y, payout_ramp_rise)
	var ramp_back_left := _project(0, tray_lip_y + payout_ramp_run, 0)
	var ramp_back_right := _project(int(geometry.get("width", 100000)), tray_lip_y + payout_ramp_run, 0)
	var face_left := _project(0, face_y, 0)
	var face_right := _project(int(geometry.get("width", 100000)), face_y, 0)
	var authored_deck := _project_deck_polygon(geometry)
	if (authored_deck.size() >= 3 and draw_static_pre) or (authored_deck.size() < 3 and draw_platform):
		surface.surface_filled_polygon(authored_deck if authored_deck.size() >= 3 else PackedVector2Array([ramp_back_left, ramp_back_right, face_right, face_left]), colors["deck"]) # SA2_PER_FRAME_OK: bounded authored public geometry.
	if draw_static_pre:
		surface.surface_filled_polygon(PackedVector2Array([lip_left, lip_right, ramp_back_right, ramp_back_left]), colors["deck"].lightened(0.16)) # SA2_PER_FRAME_OK: fixed four-point edge plate.
		surface.draw_line(ramp_back_left, ramp_back_right, Color(colors["light"], 0.52), 1.5)
		surface.draw_line(lip_left, lip_right, colors["light"], 2.0)
		for i in 21:
			var p := lip_left.lerp(lip_right, (i + 0.5) / 21.0)
			surface.draw_line(p + Vector2(-4, -3), p + Vector2(1, -12), Color(colors.trim, 0.45), 4)
	var top_face_left := _project(0, face_y, platform_top_z)
	var top_face_right := _project(int(geometry.get("width", 100000)), face_y, platform_top_z)
	var top_back_left := _project(0, back_plate_y, platform_top_z)
	var top_back_right := _project(int(geometry.get("width", 100000)), back_plate_y, platform_top_z)
	if draw_platform:
		# Etched guides sit under the pile and disappear under the advancing plate.
		var extended := int(geometry.get("face_extended_y", 43000))
		for lane in [0.333, 0.667]:
			var seam := ramp_back_left.lerp(ramp_back_right, lane)
			var start := _project_f(_world_width * lane, extended, 0)
			surface.draw_line(face_left.lerp(face_right, lane), seam, Color(colors.light, 0.11), 2)
			for k in 3:
				var p := seam.lerp(start, 0.18 + k * 0.085)
				surface.draw_polyline(PackedVector2Array([p - Vector2(10, 6), p, p + Vector2(10, -6)]), Color(colors.light, 0.28), 3)
		_draw_gutters(surface, state, geometry, face_y)
		skin.moving_shelf(surface, top_back_left, top_back_right, top_face_left, top_face_right, face_left.y)
	if draw_static_post:
		# The retained viewport changes size throughout the entry zoom.
		# Pegs stay fixed in cabinet space under the viewport transform.
		var content := str(state.get("coin_pusher_static_content_key", ""))
		if not draw_bodies and surface is GameSurfaceCanvas and not content.is_empty():
			surface.surface_still("delivery_pegs", _draw_delivery_pegs.bind(surface, apparatus, geometry, colors), [content, _coin_height, colors.trim])
		else:
			_draw_delivery_pegs(surface, apparatus, geometry, colors)
		# Show the overhang past the lip. Only the front of the chute hides a coin.
		var apron_z := payout_ramp_rise - payout_apron_drop
		var apron_left := _project(0, tray_lip_y, apron_z)
		apron_left.y = minf(apron_left.y, PLAYFIELD_RECT.end.y)
		_draw_payout_edge_face(surface, lip_left, lip_right, apron_left, Vector2(lip_right.x, apron_left.y), colors)
	if draw_bodies:
		if state.get("coin_pusher_variation_id") == "vault_drop":
			skin.vault_meters(surface, state)
		_draw_delivery_targets(surface, state, apparatus, geometry, false)
		_draw_interpolated_bodies(surface, state, colors, cabinet)
		_draw_delivery_targets(surface, state, apparatus, geometry, true)
		for fall: Dictionary in state.get("coin_pusher_front_falls", []):
			var age := int(state.coin_pusher_tick) - int(fall.tick)
			if age >= 0 and age < CoinPusherGame.EDGE_GLOW_TICKS:
				var lip := _project(fall.x, tray_lip_y, payout_ramp_rise)
				skin.front_drop(surface, lip, age, state.get("reduce_motion", false))


func _draw_side_walls(surface, colors: Dictionary, back_y: int, height: int) -> void:
	var left := _project_f(0, back_y, height)
	skin.chamber(surface, left, CHUTE_Y, colors)


func _draw_gutters(surface, state: Dictionary, geometry: Dictionary, face_y: int) -> void:
	var gutter := int(geometry.get("gutter_x", 3000))
	var width := int(geometry.get("width", 100000))
	var lip := int(geometry.get("tray_lip_y", 4000))
	var rise := int(geometry.get("payout_ramp_rise", 900))
	for side: int in [-1, 1]:
		var x := 0 if side < 0 else width
		var inner := x - side * gutter
		var last := int(state.get("coin_pusher_gutter_left" if side < 0 else "coin_pusher_gutter_right", -999))
		var points := PackedVector2Array([_project(x, face_y, 0), _project(x, lip, rise), _project(inner, lip, rise), _project(inner, face_y, 0)])
		skin.gutter(surface, points, side, int(state.get("coin_pusher_tick", 0)) - last)


func _draw_delivery_board(surface, apparatus: Dictionary, geometry: Dictionary, colors: Dictionary) -> void:
	var board := _delivery_board(apparatus, geometry)
	var x_min := float(board["x_min"])
	var x_max := float(board["x_max"])
	var z_top := float(board["z_top"])
	var z_bottom := float(board["z_bottom"])
	var corners := PackedVector2Array([ # SA2_PER_FRAME_OK: fixed four-point delivery-board geometry.
		_project_delivery_board_point(board, x_min, z_top),
		_project_delivery_board_point(board, x_max, z_top),
		_project_delivery_board_point(board, x_max, z_bottom),
		_project_delivery_board_point(board, x_min, z_bottom),
	])
	surface.surface_filled_polygon(corners, Color(colors["backglass"], 0.84)) # SA2_PER_FRAME_OK: fixed authored four-point delivery surface.
	skin.backdrop(surface,Rect2(corners[0],corners[2]-corners[0]),colors)
	corners.append(corners[0])
	surface.surface_polyline(corners, colors["trim"], 2.0)
	# The lower board edge is the exact upper-platform catchment seam.
	var landing_left := _project_delivery_board_point(board, x_min, z_bottom)
	var landing_right := _project_delivery_board_point(board, x_max, z_bottom)
	surface.draw_line(landing_left, landing_right, Color(colors["light"], 0.72), 2.0)


func _draw_delivery_pegs(surface, apparatus: Dictionary, geometry: Dictionary, colors: Dictionary) -> void:
	var board := _delivery_board(apparatus, geometry)
	var pegs: Array = apparatus.get("pegs", []) if typeof(apparatus.get("pegs", [])) == TYPE_ARRAY else []
	for peg_value in pegs:
		if typeof(peg_value) != TYPE_DICTIONARY:
			continue
		var peg: Dictionary = peg_value
		var peg_projection := _project_delivery_peg(board, peg)
		var point: Vector2 = peg_projection["center"]
		var radius: Vector2 = peg_projection["radius"]
		# Short projecting steel pins. Keep the bright tip on the collision point.
		surface.draw_line(point + Vector2(3, 5), point, Color.BLACK, 4)
		surface.draw_line(point - Vector2(0, 4), point, Cabinet.STEEL, 5)
		_draw_filled_peg_ellipse(surface, point, radius.x, maxf(2.5, radius.y), Cabinet.WHITE)
		_draw_filled_peg_ellipse(surface, point + Vector2(0, 1), radius.x * 0.7, 1.6, colors.trim)


func _draw_delivery_targets(surface, state: Dictionary, apparatus: Dictionary, geometry: Dictionary, overlay: bool) -> void:
	var board := _delivery_board(apparatus, geometry)
	var hits: Dictionary = state.get("coin_pusher_cup_hits", {})
	for target: Dictionary in apparatus.get("targets", []):
		var mouth := _project_delivery_board_point(board, target.x, target.z)
		if overlay:
			if hits.has(target.id):
				skin.capture_flash(surface, state, hits[target.id], mouth)
		else:
			var edge := _project_delivery_board_point(board, target.x + target.mouth_radius, target.z)
			skin.catcher(surface, state, target, mouth, edge.distance_to(mouth))


func _draw_filled_peg_ellipse(surface, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array() # SA2_PER_FRAME_OK: fixed eight-point micro-pin primitive.
	for unit in PEG_OCTAGON:
		points.append(center + Vector2(unit.x * rx, unit.y * ry))
	surface.surface_filled_polygon(points, color)


func _draw_interpolated_bodies(surface, state: Dictionary, colors: Dictionary, cabinet: Dictionary) -> void:
	_ensure_coin_batch()
	var current: Array = state.get("coin_pusher_bodies", []) if typeof(state.get("coin_pusher_bodies", [])) == TYPE_ARRAY else []
	var previous: Array = state.get("coin_pusher_previous_bodies", []) if typeof(state.get("coin_pusher_previous_bodies", [])) == TYPE_ARRAY else []
	var alpha := 1.0 if bool(state.get("reduce_motion", false)) else clampf(float(state.get("coin_pusher_interpolation_alpha", 1.0)), 0.0, 1.0)
	if _draw_native_interpolated_bodies(surface, state, cabinet, current, previous, alpha):
		return
	var aligned_previous := alpha < 0.999 and _body_order_matches(current, previous)
	var previous_by_id := {}
	if alpha < 0.999 and not aligned_previous:
		for value in previous:
			if typeof(value) == TYPE_DICTIONARY:
				previous_by_id[str((value as Dictionary).get("id", ""))] = value
	var sorted_indices := _depth_sorted_body_indices(current, int(state.get("coin_pusher_presentation_view_serial", state.get("coin_pusher_liveness_ticks", 0))))
	var count := mini(BATCH_CAPACITY, sorted_indices.size())
	if _coin_multimesh.instance_count != count:
		_coin_multimesh.instance_count = count
	_coin_multimesh.visible_instance_count = count
	_coin_transform_buffer.resize(count * 3)
	_coin_color_buffer.resize(count)
	var feature_labels: Array = []
	var airborne_shadows: Array = []
	var geometry: Dictionary = state.get("coin_pusher_geometry", {}) if typeof(state.get("coin_pusher_geometry", {})) == TYPE_DICTIONARY else {}
	var apparatus: Dictionary = state.get("coin_pusher_apparatus", {}) if typeof(state.get("coin_pusher_apparatus", {})) == TYPE_DICTIONARY else {}
	var board := _delivery_board(apparatus, geometry)
	var board_y := int(board.get("y", 0))
	var board_z_bottom := float(board.get("z_bottom", 0.0))
	var body_colors: Dictionary = cabinet.get("body_colors", {}) if typeof(cabinet.get("body_colors", {})) == TYPE_DICTIONARY else {}
	var default_body_color := Color(str(body_colors.get("default", NEUTRAL_CABINET["body_colors"]["default"])))
	var body_color_cache := {"coin": default_body_color}
	var labels: Dictionary = cabinet.get("body_labels", {}) if typeof(cabinet.get("body_labels", {})) == TYPE_DICTIONARY else {}
	for instance_index in range(count):
		var body_index := int(sorted_indices[instance_index])
		var body: Dictionary = current[body_index]
		var body_id := str(body.get("id", ""))
		var kind := str(body.get("kind", "coin"))
		var x := float(int(body.get("x", 0)))
		var y := float(int(body.get("y", 0)))
		var z := float(int(body.get("z", 0)))
		if alpha < 0.999:
			var prior: Dictionary = previous[body_index] if aligned_previous else previous_by_id.get(body_id, body)
			var previous_x := int(prior.get("x", body.get("x", 0)))
			var previous_y := int(prior.get("y", body.get("y", 0)))
			var previous_z := int(prior.get("z", body.get("z", 0)))
			x = lerpf(float(previous_x), x, alpha)
			y = lerpf(float(previous_y), y, alpha)
			z = lerpf(float(previous_z), z, alpha)
		var falling := str(body.get("rest_state", "")) == "falling"
		var on_delivery_board := falling and absi(int(round(y)) - board_y) <= int(body.get("radius", 2350)) and z >= board_z_bottom
		var point := _project_delivery_board_point(board, x, z) if on_delivery_board else _project_f(x, y, z)
		if not body_color_cache.has(kind):
			body_color_cache[kind] = Color(str(body_colors.get(kind, body_colors.get("default", NEUTRAL_CABINET["body_colors"]["default"]))))
		var body_color: Color = body_color_cache.get(kind, default_body_color)
		var frame := posmod(body_id.hash(), ROTATION_VARIANTS.size())
		var rotation: float = ROTATION_VARIANTS[frame]
		var depth_scale := lerpf(1.0, REAR_WIDTH_FACTOR, clampf(y / _world_back_y, 0.0, 1.0))
		var radius_scale := float(body.get("radius", int(_coin_radius))) / _coin_radius
		var visual_scale := depth_scale * radius_scale
		if kind != "coin":
			var marker := {"kind": kind, "body_id": body_id, "point": point}
			point = _arrival_point(state, marker)
			feature_labels.append(marker)
		var transform := Transform2D(rotation, Vector2(visual_scale, visual_scale), 0.0, point)
		var transform_offset := instance_index * 3
		_coin_transform_buffer[transform_offset] = transform.x
		_coin_transform_buffer[transform_offset + 1] = transform.y
		_coin_transform_buffer[transform_offset + 2] = transform.origin
		_coin_color_buffer[instance_index] = body_color
		if falling:
			var shadow_point := _project_delivery_board_point(board, x, z) if on_delivery_board and z > board_z_bottom + _coin_height else _project_f(x, y, board_z_bottom)
			airborne_shadows.append({"point": shadow_point, "scale": visual_scale})
	for shadow_value in airborne_shadows:
		var shadow: Dictionary = shadow_value
		var shadow_scale := float(shadow.get("scale", 1.0))
		_draw_ellipse(surface, (shadow.get("point", Vector2.ZERO) as Vector2) + AIRBORNE_SHADOW_OFFSET, COIN_RX * 0.94 * shadow_scale, COIN_RY * 0.76 * shadow_scale, Color(0, 0, 0, 0.80), 0)
	# Keep instance order for overlapping bodies.
	_coin_multimesh.call("_set_transform_2d_array", _coin_transform_buffer)
	_coin_multimesh.call("_set_color_array", _coin_color_buffer)
	surface.surface_present_multimesh_batch(_coin_multimesh, _coin_texture, null, DESIGN_SIZE)
	for feature_value in feature_labels:
		_draw_feature_marker(surface, state, feature_value as Dictionary, labels)


func _draw_native_interpolated_bodies(surface, state: Dictionary, cabinet: Dictionary, current: Array, previous: Array, alpha: float) -> bool:
	var batch_is_prepared := _prepared_batch_matches(state)
	var batch := _prepared_batch if batch_is_prepared else {}
	if batch.is_empty():
		var geometry: Dictionary = state.get("coin_pusher_geometry", {}) if typeof(state.get("coin_pusher_geometry", {})) == TYPE_DICTIONARY else {}
		var apparatus: Dictionary = state.get("coin_pusher_apparatus", {}) if typeof(state.get("coin_pusher_apparatus", {})) == TYPE_DICTIONARY else {}
		var body_colors: Dictionary = cabinet.get("body_colors", {}) if typeof(cabinet.get("body_colors", {})) == TYPE_DICTIONARY else {}
		var batch_config := _batch_config(apparatus, geometry, body_colors)
		var current_packed: PackedInt64Array = state.get("coin_pusher_current_packed", PackedInt64Array()) if typeof(state.get("coin_pusher_current_packed", PackedInt64Array())) == TYPE_PACKED_INT64_ARRAY else PackedInt64Array() # SA2_PER_FRAME_OK: cold fallback only when the prepared native batch is unavailable.
		var previous_packed: PackedInt64Array = state.get("coin_pusher_previous_packed", PackedInt64Array()) if typeof(state.get("coin_pusher_previous_packed", PackedInt64Array())) == TYPE_PACKED_INT64_ARRAY else PackedInt64Array() # SA2_PER_FRAME_OK: cold fallback only when the prepared native batch is unavailable.
		batch = CoinPusherSolverAPIScript.native_live_render_batch_packed(batch_config, current_packed, previous_packed, alpha) if not current_packed.is_empty() else {}
		if batch.is_empty():
			batch = CoinPusherSolverAPIScript.native_live_render_batch(batch_config, current, previous, alpha)
		_animate_native_arrivals(state, batch)
	if batch.is_empty() or typeof(batch.get("buffer", null)) != TYPE_PACKED_FLOAT32_ARRAY:
		return false
	var count := int(batch.get("count", 0))
	if _coin_multimesh.instance_count != count:
		_coin_multimesh.instance_count = count
	_coin_multimesh.visible_instance_count = count
	for shadow_value in batch.get("shadows", []):
		var shadow: Dictionary = shadow_value
		var shadow_scale := float(shadow.get("scale", 1.0))
		_draw_ellipse(surface, (shadow.get("point", Vector2.ZERO) as Vector2) + AIRBORNE_SHADOW_OFFSET, COIN_RX * 0.94 * shadow_scale, COIN_RY * 0.76 * shadow_scale, Color(0, 0, 0, 0.80), 0)
	if not batch_is_prepared or not _prepared_batch_uploaded:
		_coin_multimesh.buffer = batch["buffer"] as PackedFloat32Array
	surface.surface_present_multimesh_batch(_coin_multimesh, _coin_texture, null, DESIGN_SIZE)
	var labels: Dictionary = cabinet.get("body_labels", {}) if typeof(cabinet.get("body_labels", {})) == TYPE_DICTIONARY else {}
	for feature_value in batch.get("features", []):
		_draw_feature_marker(surface, state, feature_value as Dictionary, labels)
	return true


func _marker_id(marker: Dictionary) -> String:
	if marker.has("body_id_number"):
		return "body_%05d" % int(marker.body_id_number)
	return str(marker.get("body_id", ""))


func _arrival_point(state: Dictionary, marker: Dictionary) -> Vector2:
	var end: Vector2 = marker.point
	var flights: Dictionary = state.get("coin_pusher_flights", {})
	var flight: Dictionary = flights.get(_marker_id(marker), {})
	if flight.is_empty() or state.get("reduce_motion", false):
		return end
	var age := float(int(state.coin_pusher_tick) - int(flight.tick)) + float(state.get("coin_pusher_interpolation_alpha", 0))
	if age >= 52:
		return end
	var start := Cabinet.feeder_exit(int(flight.side))
	# The carrier follows the current solver position, including moving supports.
	var t := clampf(age / 34.0, 0, 1)
	var point := start.lerp(end, t)
	point.y -= 4 * t * (1 - t) * 52
	if t >= 1:
		var bounce := (age - 34.0) / 18.0
		point.y -= 12 * absf(sin(bounce * TAU)) * (1.0 - bounce)
	marker["height"] = maxf(0, end.y - point.y)
	marker["landing"] = end
	marker["point"] = point
	return point


func _animate_native_arrivals(state: Dictionary, batch: Dictionary) -> void:
	if batch.is_empty() or state.get("coin_pusher_flights", {}).is_empty() or state.get("reduce_motion", false):
		return
	# The native batch includes a stamped base under each marker. Match its
	# projected center once per flying prize so no duplicate sits on the deck.
	var buffer: PackedFloat32Array = batch.buffer
	var moved := false
	for marker: Dictionary in batch.features:
		var end: Vector2 = marker.point
		var point := _arrival_point(state, marker)
		if end == point:
			continue
		for offset in range(0, buffer.size(), 12):
			if is_equal_approx(buffer[offset + 3], end.x) and is_equal_approx(buffer[offset + 7], end.y):
				buffer[offset + 3] = point.x
				buffer[offset + 7] = point.y
				moved = true
				break
	if moved:
		batch.buffer = buffer


func _draw_feature_marker(surface, state: Dictionary, feature: Dictionary, labels: Dictionary) -> void:
	var point: Vector2 = feature.get("point", Vector2.ZERO)
	var body_id := _marker_id(feature)
	if feature.has("landing"):
		var height := float(feature.height)
		var dest: Vector2 = feature.landing
		_draw_ellipse(surface, dest, 15, 7, Color(0, 0, 0, 0.52), 0)
		surface.draw_arc(dest, 18, 0, TAU, 24, Color(Cabinet.GOLD, 0.56), 1.5)
		if height > 10:
			var tail := point.direction_to(dest)
			for k: int in [-1, 0, 1]:
				var v := point + tail.orthogonal() * k * 8
				surface.draw_line(v - tail * 12, v - tail * (39 - 11 * abs(k)), Color(Cabinet.GOLD, 0.65), 2)
	var flight: Dictionary = state.get("coin_pusher_flights", {}).get(body_id, {})
	if not flight.is_empty() and not state.get("reduce_motion", false):
		var phase := (int(state.coin_pusher_tick) - int(flight.tick) - 34) / 32.0
		if phase >= 0 and phase < 1.0:
			surface.draw_arc(point, 15 + 18 * phase, 0, TAU, 28, Color(Cabinet.GOLD, 1 - phase), 2.5)
			for k in 8:
				var ray := Vector2.from_angle(k * TAU / 8)
				surface.draw_line(point + ray * (18 + 18 * phase), point + ray * (24 + 22 * phase), Color(Cabinet.WHITE, 1 - phase), 2)
	var item_views: Dictionary = state.get("coin_pusher_feature_items", {}) if typeof(state.get("coin_pusher_feature_items", {})) == TYPE_DICTIONARY else {}
	var item_value: Variant = item_views.get(body_id, null)
	if typeof(item_value) == TYPE_DICTIONARY:
		var item_view: Dictionary = item_value
		var texture := _feature_item_texture(ItemIconArt.path(str(item_view.get("asset_path", "")), str(item_view.get("item_id", item_view.get("id", "")))))
		if texture != null:
			surface.draw_circle(point, 15.0, Cabinet.GOLD)
			surface.draw_circle(point, 13.0, Color("#111722"))
			surface.draw_texture_rect(texture, Rect2(point - Vector2(10, 10), Vector2(20, 20)), false)
			var puck := str(item_view.get("puck_kind", ""))
			if not puck.is_empty():
				var tag := "x%d" % int(item_view.multiplier) if puck == "multiplier" else puck.to_upper()
				var badge := Rect2(point + Vector2(-14, 9), Vector2(28, 13))
				surface.draw_rect(badge, Cabinet.RED if puck == "dud" else Cabinet.MINT if puck == "multiplier" else Cabinet.GOLD)
				surface.surface_label_centered_plain(tag, badge, 10, Cabinet.DARK)
			elif state.get("coin_pusher_variation_id") == "vault_drop":
				skin.key_tag(surface, point + Vector2(6, 10))
			return
	var kind := str(feature.get("kind", ""))
	var label := str(labels.get(kind, kind.left(1).to_upper()))
	if not label.is_empty():
		surface.surface_reel_symbol_label(label, Rect2(point - Vector2(9, 8), Vector2(18, 16)), 10, Color("#111722"))


func _feature_item_texture(asset_path: String) -> Texture2D:
	if asset_path.is_empty():
		return null
	if _feature_item_texture_cache.has(asset_path):
		return _feature_item_texture_cache.get(asset_path, null) as Texture2D
	var texture: Texture2D = load(asset_path) as Texture2D if ResourceLoader.exists(asset_path) else null
	if _feature_item_texture_cache.size() >= MAX_FEATURE_ITEM_TEXTURES:
		_feature_item_texture_cache.clear()
	_feature_item_texture_cache[asset_path] = texture
	return texture


func _cabinet_layer_state(state: Dictionary) -> Dictionary:
	# Only the live playfield draws the coins. The controls and background
	# can outlive many pairs of solver updates, on desktop and Web.
	var snapshot := state.duplicate(false)
	snapshot.erase("coin_pusher_bodies")
	snapshot.erase("coin_pusher_previous_bodies")
	snapshot.erase("coin_pusher_current_packed")
	snapshot.erase("coin_pusher_previous_packed")
	return snapshot


func draw_static_cache_layer(surface, state: Dictionary, layer_index: int) -> void:
	_configure_projection(state)
	var cabinet := _cabinet(state)
	var colors := _colors(cabinet)
	if bool(state.get("coin_pusher_locked", false)):
		colors = _locked_colors(colors)
	surface.surface_begin_design_space(DESIGN_SIZE)
	match layer_index:
		STATIC_CACHE_LAYER_SHELL:
			_draw_floor_and_shell(surface, cabinet, colors)
		STATIC_CACHE_LAYER_PLAYFIELD_PRE:
			_draw_playfield(surface, state, colors, cabinet, true, false, false, false)
		STATIC_CACHE_LAYER_PLAYFIELD_POST:
			_draw_playfield(surface, state, colors, cabinet, false, false, true, false)
		STATIC_CACHE_LAYER_BACKGLASS:
			_draw_backglass(surface, state, cabinet, colors)
	surface.surface_end_design_space()


func draw_hardware_cache_layer(surface, state: Dictionary) -> void:
	_configure_projection(state)
	var cabinet := _cabinet(state)
	var colors := _colors(cabinet)
	if bool(state.get("coin_pusher_locked", false)):
		colors = _locked_colors(colors)
	surface.surface_begin_design_space(DESIGN_SIZE)
	_draw_hardware(surface, state, colors)
	surface.surface_end_design_space()


func _prepare_hardware_cache(surface, state: Dictionary, consume_prepared: bool = true) -> bool:
	# Protocol fixtures cannot own retained scene resources.
	if not surface is Control or not _retained_layer_cache_enabled(state):
		if is_instance_valid(_hardware_cache_canvas):
			_hardware_cache_canvas.visible = false
		return false
	if consume_prepared and _hardware_cache_prepared_for_next_draw and is_instance_valid(_hardware_cache_canvas) and _hardware_cache_host == surface:
		_hardware_cache_prepared_for_next_draw = false
		_hardware_cache_canvas.visible = true
		return true
	_hardware_cache_prepared_for_next_draw = false
	if not is_instance_valid(_hardware_cache_host) or _hardware_cache_host != surface:
		if is_instance_valid(_hardware_cache_canvas):
			_hardware_cache_canvas.queue_free()
		_hardware_cache_canvas = null
		_hardware_cache_host = surface
		_hardware_cache_key = ""
	var hardware_catalog := _hardware_catalog(state)
	var hover_action := ""
	for action_value in hardware_catalog:
		var action := str(action_value)
		if surface.surface_region_hovered(action):
			hover_action = action
			break
	var bindings_value: Variant = state.get("surface_action_bindings")
	var bindings: Dictionary = bindings_value if typeof(bindings_value) == TYPE_DICTIONARY else {}
	var enabled_signature := _hardware_enabled_signature(bindings, hardware_catalog)
	var key := _hardware_cache_signature(state, hover_action, enabled_signature)
	if not is_instance_valid(_hardware_cache_canvas):
		var canvas_script: Script = load("res://scripts/games/coin_pusher/coin_pusher_hardware_cache_canvas.gd")
		_hardware_cache_canvas = canvas_script.new() as Control
		_hardware_cache_canvas.set("state",{"room_focus_size":DESIGN_SIZE})
		_hardware_cache_canvas.name = "CoinPusherHardwareCache"
		_hardware_cache_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hardware_cache_canvas.position = Vector2.ZERO
		_hardware_cache_canvas.size = surface.size
		surface.add_child(_hardware_cache_canvas)
	_hardware_cache_canvas.visible = true
	if key != _hardware_cache_key or _hardware_cache_canvas.size != surface.size:
		_hardware_cache_key = key
		var hardware_state := _cabinet_layer_state(state)
		hardware_state["coin_pusher_hardware_hover_action"] = hover_action
		_hardware_cache_canvas.size = surface.size
		_hardware_cache_canvas.set("hardware_renderer", self)
		_hardware_cache_canvas.set("hardware_state", hardware_state)
		_hardware_cache_canvas.queue_redraw()
	return true


func _hardware_enabled_signature(bindings: Dictionary, hardware_catalog: Array) -> int:
	var result := 0
	var signature_bit := 0
	for action_value in hardware_catalog:
		if signature_bit < 62 and _binding_enabled(bindings, str(action_value)):
			result |= 1 << signature_bit
		signature_bit += 1
	return result


func _hardware_cache_signature(state: Dictionary, hover_action: String, enabled_signature: int) -> String:
	# Refresh the meter on a credit and when the cascade ends, never on a lamp tick.
	var win: Dictionary = state.get("coin_pusher_win", {})
	return "%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%s|%d|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d" % [
		str(state.get("coin_pusher_static_content_key", "")),
		int(state.get("coin_pusher_carriage_x", 0)),
		int(state.get("coin_pusher_selected_hole", 0)),
		1 if bool(state.get("coin_pusher_skill_stop_engaged", false)) else 0,
		int(state.get("coin_pusher_drop_queue_count", 0)),
		int(state.get("coin_pusher_drop_charge_count", 0)),
		int(state.get("coin_pusher_tray_count", 0)),
		int(state.get("coin_pusher_tray_value", 0)),
		1 if bool(state.get("coin_pusher_locked", false)) else 0,
		1 if bool(state.get("coin_pusher_rules_open", false)) else 0,
		enabled_signature,
		hover_action,
		int(state.get("coin_pusher_vault_selected_cell", 0)),
		str(state.get("coin_pusher_tell_label", "steady")),
		_feature_hardware_cache_key(state),
		int(state.get("coin_pusher_drop_cost", 1)),
		int(state.get("coin_pusher_drop_payable_count", 0)),
		int(state.get("coin_pusher_drop_payable_total", 0)),
		int(state.get("coin_pusher_drop_queue_total", 0)),
		int(state.get("coin_pusher_margin", 0)),
		int(state.get("coin_pusher_coins_paid", 0)),
		int(win.get("count", 0)),
		int(win.get("cash", 0)),
	]


func _feature_hardware_cache_key(state: Dictionary) -> String:
	var descriptor_value: Variant = state.get("coin_pusher_feature_hardware")
	var descriptor: Dictionary = descriptor_value if typeof(descriptor_value) == TYPE_DICTIONARY else {}
	var authored_key := str(descriptor.get("cache_key", ""))
	# Serialize descriptors only for compatibility fixtures.
	return authored_key if not authored_key.is_empty() else JSON.stringify(descriptor, "", true)


func _prepare_static_cache(surface, state: Dictionary) -> bool:
	# Retain only commands with complete design-space dependencies.
	if not surface is Control:
		return false
	if not _retained_layer_cache_enabled(state):
		return false
	var state_key := str(state.get("coin_pusher_static_content_key", "missing"))
	var locked := bool(state.get("coin_pusher_locked", false))
	var backglass_key := _backglass_cache_signature(state, _cabinet(state))
	var requested_pixel_size := Vector2i(maxi(1, int(round(surface.size.x))), maxi(1, int(round(surface.size.y))))
	var requested_font: Font = surface.get_theme_default_font()
	if not _static_cache_pending \
			and not _static_cache_key.is_empty() \
			and is_instance_valid(_static_cache_host) \
			and _static_cache_host == surface \
			and _static_cache_pixel_size == requested_pixel_size \
			and _static_cache_font == requested_font \
			and _static_cache_state_key == state_key \
			and _static_cache_backglass_key == backglass_key \
			and _static_cache_locked == locked:
		return true
	var transform: Dictionary = surface.debug_design_space_transform(DESIGN_SIZE)
	var design_scale: Vector2 = transform.get("design_scale", Vector2.ONE)
	var board_rect: Rect2 = surface.board_rect()
	# Cache at full logical-surface size to preserve the transform.
	if design_scale != Vector2.ONE or board_rect.size.x < 1.0 or board_rect.size.y < 1.0:
		_static_cache_key = ""
		_static_cache_pending = true
		return false
	var cache_pixel_size := requested_pixel_size
	if not is_instance_valid(_static_cache_host) or _static_cache_host != surface:
		_recreate_static_cache_for_host(surface)
	var effective_font: Font = requested_font
	_bind_static_cache_font(effective_font)
	var font_identity: int = effective_font.get_instance_id() if effective_font != null else 0
	# The full snapshot owns the nested static-content fingerprint.
	var key := "%d:%d|%.3f:%.3f:%.3f:%.3f|%.4f:%.4f|%d|%s|%s|%d" % [
		cache_pixel_size.x,
		cache_pixel_size.y,
		board_rect.position.x,
		board_rect.position.y,
		board_rect.size.x,
		board_rect.size.y,
		(transform.get("scale", Vector2.ONE) as Vector2).x,
		(transform.get("scale", Vector2.ONE) as Vector2).y,
		font_identity,
		state_key,
		backglass_key,
		1 if locked else 0,
	]
	if _static_cache_viewports.is_empty():
		var canvas_script: Script = load("res://scripts/games/coin_pusher/coin_pusher_static_cache_canvas.gd")
		for layer_index in range(STATIC_CACHE_LAYER_COUNT):
			var viewport := SubViewport.new()
			viewport.name = "CoinPusherStaticCache%d" % layer_index
			viewport.size = cache_pixel_size
			viewport.transparent_bg = true
			viewport.disable_3d = true
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var canvas: Control = canvas_script.new() as Control
			canvas.name = "StaticLayer%d" % layer_index
			canvas.set("state",{"room_focus_size":DESIGN_SIZE})
			canvas.set("static_renderer", self)
			canvas.set("static_layer_index", layer_index)
			canvas.theme = _static_cache_theme_for_font(effective_font)
			canvas.position = Vector2.ZERO
			canvas.size = Vector2(cache_pixel_size)
			canvas.connect("static_cache_drawn", _on_static_cache_drawn.bind(layer_index))
			viewport.add_child(canvas)
			surface.add_child(viewport)
			_static_cache_viewports.append(viewport)
			_static_cache_canvases.append(canvas)
	if key != _static_cache_key:
		_static_cache_key = key
		_static_cache_pixel_size = cache_pixel_size
		_static_cache_state_key = state_key
		_static_cache_backglass_key = backglass_key
		_static_cache_locked = locked
		_static_cache_pending = true
		_static_cache_pending_layers = [true, true, true, true]
		for layer_index in range(STATIC_CACHE_LAYER_COUNT):
			var viewport := _static_cache_viewports[layer_index]
			var canvas := _static_cache_canvases[layer_index]
			viewport.size = cache_pixel_size
			canvas.size = Vector2(cache_pixel_size)
			canvas.theme = _static_cache_theme_for_font(effective_font)
			canvas.set("static_state", _cabinet_layer_state(state))
			canvas.queue_redraw()
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _static_cache_pending:
		return false
	return true


func _retained_layer_cache_enabled(state: Dictionary) -> bool:
	if OS.has_feature("web"):
		return true
	# Parity checks compare retained and immediate draw commands.
	if state.has("coin_pusher_static_cache_test"):
		return bool(state.get("coin_pusher_static_cache_test", false))
	return bool(state.get("coin_pusher_native_retained_layers", false))


func _draw_static_cache_texture(surface, layer_index: int) -> void:
	if layer_index < 0 or layer_index >= _static_cache_viewports.size():
		return
	# Composite in surface pixels, then restore the design transform.
	surface.surface_end_design_space()
	surface.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var moving := layer_index == STATIC_CACHE_LAYER_PLAYFIELD_PRE or layer_index == STATIC_CACHE_LAYER_PLAYFIELD_POST
	var delta := Vector2.ZERO
	if moving and _kick != Vector2.ZERO:
		delta = _kick * Vector2(surface.debug_design_space_transform(DESIGN_SIZE).scale)
	surface.draw_texture_rect(_static_cache_viewports[layer_index].get_texture(), Rect2(delta, surface.size), false)
	surface.surface_begin_design_space(DESIGN_SIZE)
	if moving: _shift_playfield(surface)
	_register_static_cache_text_rects(surface, layer_index)


func _register_static_cache_text_rects(surface, layer_index: int) -> void:
	if layer_index < 0 or layer_index >= _static_cache_canvases.size():
		return
	var rects_value: Variant = _static_cache_canvases[layer_index].get("surface_text_protected_rects")
	var rects: Array = rects_value if typeof(rects_value) == TYPE_ARRAY else []
	for rect_value in rects:
		if typeof(rect_value) == TYPE_RECT2:
			surface.surface_register_text_protected_rect(rect_value)


func _on_static_cache_drawn(layer_index: int) -> void:
	if layer_index >= 0 and layer_index < _static_cache_pending_layers.size():
		_static_cache_pending_layers[layer_index] = false
	_static_cache_pending = _static_cache_pending_layers.has(true)
	if not _static_cache_pending and is_instance_valid(_static_cache_host):
		_static_cache_host.queue_redraw()


func _recreate_static_cache_for_host(surface: Control) -> void:
	for viewport in _static_cache_viewports:
		if is_instance_valid(viewport):
			viewport.queue_free()
	_static_cache_viewports.clear()
	_static_cache_canvases.clear()
	_static_cache_host = surface
	_static_cache_key = ""
	_static_cache_state_key = ""
	_static_cache_backglass_key = ""
	_static_cache_pending = true
	_static_cache_pending_layers = [true, true, true, true]


func _bind_static_cache_font(font: Font) -> void:
	if _static_cache_font == font:
		return
	if is_instance_valid(_static_cache_font) and _static_cache_font.changed.is_connected(_on_static_cache_font_changed):
		_static_cache_font.changed.disconnect(_on_static_cache_font_changed)
	_static_cache_font = font
	if is_instance_valid(_static_cache_font) and not _static_cache_font.changed.is_connected(_on_static_cache_font_changed):
		_static_cache_font.changed.connect(_on_static_cache_font_changed)
	_static_cache_key = ""
	_static_cache_pending = true
	_static_cache_pending_layers = [true, true, true, true]


func _on_static_cache_font_changed() -> void:
	_static_cache_key = ""
	_static_cache_pending = true
	_static_cache_pending_layers = [true, true, true, true]
	if is_instance_valid(_static_cache_host):
		_static_cache_host.queue_redraw()


func _static_cache_theme_for_font(font: Font) -> Theme:
	var cache_theme := Theme.new()
	cache_theme.default_font = font
	return cache_theme


func _backglass_cache_signature(state: Dictionary, cabinet: Dictionary) -> String:
	var goal: Dictionary = state.get("coin_pusher_goal", {}) if typeof(state.get("coin_pusher_goal", {})) == TYPE_DICTIONARY else {}
	if not goal.is_empty():
		# Keep the authored ID as a conservative ownership boundary between machine goals.
		return JSON.stringify([
			"goal",
			str(goal.get("id", "")),
			str(goal.get("title", "MACHINE GOAL")),
			str(goal.get("instruction", "PUSH THE FEATURE PIECES")),
			maxi(1, int(goal.get("target", 1))),
			clampi(int(goal.get("progress", 0)), 0, maxi(1, int(goal.get("target", 1)))),
			maxi(0, int(goal.get("bonus_tokens", 0))),
			bool(goal.get("active", false)),
		], "", true)
	var display: Dictionary = cabinet.get("backglass_display", {}) if typeof(cabinet.get("backglass_display", {})) == TYPE_DICTIONARY else {}
	var style := str(display.get("style", "none"))
	var live_values: Array = []
	match style:
		"value_lamps":
			live_values.append(maxi(0, int(state.get(str(display.get("value_state_key", "")), 0))))
		"dual_value_dial":
			live_values.append(maxi(0, int(state.get(str(display.get("primary_state_key", "")), 0))))
			live_values.append(maxi(0, int(state.get(str(display.get("secondary_state_key", "")), 0))))
		"prize_showcase":
			live_values.append(maxi(0, int(state.get(str(display.get("count_state_key", "")), 0))))
	return JSON.stringify(["display", display, live_values], "", true)


func _depth_sorted_body_indices(bodies: Array, presentation_view_serial: int) -> Array:
	var first_id := str((bodies[0] as Dictionary).get("id", "")) if not bodies.is_empty() and typeof(bodies[0]) == TYPE_DICTIONARY else ""
	var last_id := str((bodies[bodies.size() - 1] as Dictionary).get("id", "")) if not bodies.is_empty() and typeof(bodies[bodies.size() - 1]) == TYPE_DICTIONARY else ""
	var key := "%d:%d:%s:%s" % [presentation_view_serial, bodies.size(), first_id, last_id]
	# Cache identity includes both array and publication serial.
	if key == _sorted_body_cache_key and is_same(bodies, _sorted_body_cache_source):
		return _sorted_body_cache
	_sorted_body_cache.resize(bodies.size())
	for body_index in range(bodies.size()):
		_sorted_body_cache[body_index] = body_index
	_sorted_body_cache.sort_custom(func(a_index: int, b_index: int) -> bool:
		var a: Dictionary = bodies[a_index]
		var b: Dictionary = bodies[b_index]
		var a_key := int(a.get("y", 0)) * 100000 - int(a.get("z", 0))
		var b_key := int(b.get("y", 0)) * 100000 - int(b.get("z", 0))
		return a_key > b_key if a_key != b_key else str(a.get("id", "")) < str(b.get("id", ""))
	)
	_sorted_body_cache_key = key
	_sorted_body_cache_source = bodies
	return _sorted_body_cache


func _body_order_matches(current: Array, previous: Array) -> bool:
	if current.size() != previous.size():
		return false
	for body_index in range(current.size()):
		if typeof(current[body_index]) != TYPE_DICTIONARY or typeof(previous[body_index]) != TYPE_DICTIONARY \
				or str((current[body_index] as Dictionary).get("id", "")) != str((previous[body_index] as Dictionary).get("id", "")):
			return false
	return true


func _ensure_coin_batch() -> void:
	if _coin_multimesh != null:
		return
	_coin_texture = _make_coin_texture()
	# The stamp already includes its transparent rim and shadow padding.
	_coin_mesh = _make_coin_quad_mesh(Vector2(ATLAS_FRAME_SIZE))
	_coin_multimesh = _new_coin_multimesh()


func _make_coin_quad_mesh(size: Vector2) -> ArrayMesh:
	# ArrayMesh works in the 2D-only export profile.
	var half_size := size * 0.5
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(half_size.x, -half_size.y, 0.0),
		Vector3(-half_size.x, -half_size.y, 0.0),
		Vector3(half_size.x, half_size.y, 0.0),
		Vector3(-half_size.x, half_size.y, 0.0),
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
		Vector2(1.0, 0.0),
		Vector2(0.0, 0.0),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _new_coin_multimesh() -> MultiMesh:
	var result := MultiMesh.new()
	result.transform_format = MultiMesh.TRANSFORM_2D
	result.use_colors = true
	result.instance_count = 0
	result.visible_instance_count = 0
	result.mesh = _coin_mesh
	return result


func _make_coin_texture() -> Texture2D:
	var image := Image.create(ATLAS_FRAME_SIZE.x, ATLAS_FRAME_SIZE.y, false, Image.FORMAT_RGBA8)
	# The same stamped token texture is instanced by the native and script batches.
	for y in range(ATLAS_FRAME_SIZE.y):
		for x in range(ATLAS_FRAME_SIZE.x):
			var local := Vector2(float(x) - ATLAS_FRAME_SIZE.x * 0.5, float(y) - ATLAS_FRAME_SIZE.y * 0.5 + 0.5)
			var ellipse := local.x * local.x / (COIN_RX * COIN_RX) + local.y * local.y / (COIN_RY * COIN_RY)
			var color := Color(0, 0, 0, 0)
			var shadow_local := local - Vector2(2.0, 3.0)
			var shadow_ellipse := shadow_local.x * shadow_local.x / (COIN_RX * COIN_RX) + shadow_local.y * shadow_local.y / (COIN_RY * COIN_RY)
			if shadow_ellipse <= 1.0:
				color = Color(0.04,0.03,0.06,0.75)
			var edge := Vector2(local.x/COIN_RX,(local.y-2.5)/COIN_RY)
			if edge.length_squared() <= 1.0:
				color = Color("#764733") if x%3 else Color("#b59068")
			if ellipse <= 1.0:
				var gleam := clampf(0.61-0.031*local.y-0.012*local.x,0.2,1.0)
				var shade := 0.76+0.24*gleam
				if ellipse > 0.88: shade = 0.44
				elif ellipse > 0.60: shade = 0.53 + gleam * 0.76
				elif ellipse > 0.48: shade = 0.54
				elif absf(local.x)*0.7+absf(local.y) < 5.2: shade = 0.57 if local.y>0 else 1.0
				color = Color(shade,shade,shade,1.0)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _draw_ellipse(surface, center: Vector2, rx: float, ry: float, color: Color, rotation_frame: int) -> void:
	var points := PackedVector2Array() # SA2_PER_FRAME_OK: bounded 12-segment fallback ellipse; coins use the batch node.
	var phase := float(rotation_frame) * PI * 0.5
	for index in range(ELLIPSE_SEGMENTS):
		var angle := float(index) / float(ELLIPSE_SEGMENTS) * TAU + phase
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	surface.surface_filled_polygon(points, color)
	points.append(points[0])
	surface.surface_polyline(points, color.lightened(0.20), 1.0)


func _draw_payout_edge_face(surface, top_left: Vector2, top_right: Vector2, bottom_left: Vector2, bottom_right: Vector2, colors: Dictionary) -> void:
	var face := PackedVector2Array([top_left, top_right, bottom_right, bottom_left]) # SA2_PER_FRAME_OK: bounded four-point foreground apron.
	surface.surface_filled_polygon(face, colors["deck"].darkened(0.30)) # SA2_PER_FRAME_OK: fixed opaque four-point shelf apron.
	surface.draw_line(top_left, top_right, colors["trim"], 3.0)
	surface.draw_line(bottom_left, bottom_right, colors["side"].darkened(0.24), 2.0)
	surface.draw_line(top_left, bottom_left, colors["trim"].darkened(0.28), 1.0)
	surface.draw_line(top_right, bottom_right, colors["trim"].darkened(0.28), 1.0)


func _draw_glass(surface, colors: Dictionary) -> void:
	surface.draw_line(PLAYFIELD_RECT.position + Vector2(8, 6), PLAYFIELD_RECT.position + Vector2(138, 6), Color(1, 1, 1, 0.28), 3.0)
	surface.draw_line(PLAYFIELD_RECT.position + Vector2(12, 15), PLAYFIELD_RECT.position + Vector2(75, 107), Color(1, 1, 1, 0.09), 18.0)
	surface.draw_rect(PLAYFIELD_RECT, Color(colors["glass"], 0.45), false, 2.0)


func _drop_control_label(state: Dictionary) -> String:
	var cost := maxi(1, int(state.get("coin_pusher_drop_cost", 1)))
	var charging := maxi(0, int(state.get("coin_pusher_drop_charge_count", 0)))
	if charging > 0:
		var count := maxi(0, int(state.get("coin_pusher_drop_payable_count", charging)))
		var total := maxi(0, int(state.get("coin_pusher_drop_payable_total", count * cost)))
		return "DROP $%d" % total if count > 0 else "NEED $%d" % cost
	return "DROP $%d" % cost


func _button(surface, state: Dictionary, rect: Rect2, action: String, title: String, sub: String, color: Color) -> void:
	var enabled := _binding_enabled(state.get("surface_action_bindings",{}),action)
	skin.cap(surface,rect,title,sub,color,enabled,_hardware_hovered(surface,state,action))


func _draw_hardware(surface, state: Dictionary, colors: Dictionary) -> void:
	skin.control_shelf(surface)
	var bindings: Dictionary = state.get("surface_action_bindings", {}) if typeof(state.get("surface_action_bindings", {})) == TYPE_DICTIONARY else {}
	var apparatus: Dictionary = state.get("coin_pusher_apparatus", {}) if typeof(state.get("coin_pusher_apparatus", {})) == TYPE_DICTIONARY else {}
	var layout := _entry_hardware_layout(state)
	if str(apparatus.get("type", "rail_slot")) == "hole_set":
		var targets: Array = layout.get("targets", []) if typeof(layout.get("targets", [])) == TYPE_ARRAY else []
		for target_value in targets:
			if typeof(target_value) != TYPE_DICTIONARY:
				continue
			var target: Dictionary = target_value
			var hole_index := int(target.get("index", 0))
			var hole_rect: Rect2 = target.get("rect", Rect2())
			var selected := hole_index == int(state.get("coin_pusher_selected_hole", 0))
			var center := hole_rect.get_center()
			surface.draw_circle(center, 22.0, Cabinet.DARK)
			surface.draw_circle(center, 20.0, colors.light if selected else Cabinet.STEEL)
			surface.draw_circle(center, 17.0, colors.trim if selected else Cabinet.INK)
			surface.draw_arc(center, 19.0, PI + 0.4, TAU - 0.4, 20, Cabinet.WHITE, 2)
			surface.draw_circle(center, 14.0, Cabinet.DARK)
			surface.surface_label_centered_plain(str(hole_index + 1), hole_rect, 14, colors.light)
			if selected:
				surface.draw_colored_polygon(PackedVector2Array([center + Vector2(-7, -33), center + Vector2(7, -33), center + Vector2(0, -23)]), colors.light)
			var hole_action := "coin_pusher_hole_%d" % hole_index
			if bindings.get(hole_action,{}).get("jammed",false):
				surface.draw_line(hole_rect.get_center()-Vector2(13,13),hole_rect.get_center()+Vector2(13,13),Cabinet.RED,4)
		surface.surface_label_centered_plain("PICK A", Rect2(54, 354, 86, 17), 11, colors.trim)
		surface.surface_label_centered_plain("CHUTE", Rect2(54, 369, 86, 20), 14, Cabinet.WHITE)
	else:
		skin.carriage(surface, layout.rail_start, layout.rail_end, layout.carriage)
		_button(surface,state,Cabinet.LEFT,"coin_pusher_carriage_left","<","",colors.trim)
		_button(surface,state,Cabinet.RIGHT,"coin_pusher_carriage_right",">","",colors.trim)
	var stopped := bool(state.get("coin_pusher_skill_stop_engaged", false))
	_button(surface, state, Cabinet.BRAKE, "coin_pusher_skill_stop", "RESUME" if stopped else "STOP", "", Cabinet.MINT if stopped else Cabinet.RED)
	var charging := int(state.get("coin_pusher_drop_charge_count", 0))
	var count := int(state.get("coin_pusher_drop_payable_count", charging))
	var subtitle := "Hold for more" if charging == 0 else "%d coins" % count
	_button(surface, state, Cabinet.DROP, "coin_pusher_drop", _drop_control_label(state), subtitle, Cabinet.GOLD)
	skin.tray(surface, state, _hardware_hovered(surface, state, "coin_pusher_collect"), _coin_texture)
	var variant := str(state.get("coin_pusher_variation_id", ""))
	if variant != "vault_drop":
		var hint := "Slide to aim. Coins pay at the front. Press COLLECT for prizes."
		if variant == "jackpot_ridge":
			hint = "Choose a chute. LOCK holds your multiplier. Nudge a DUD free."
		surface.surface_label_centered_plain(hint, Rect2(55, 393, 415, 24), 13, Cabinet.WHITE)
	skin.plunger(surface, state, colors, _binding_enabled(bindings, "coin_pusher_nudge"), _hardware_hovered(surface, state, "coin_pusher_nudge"))
	skin.cap(surface,Cabinet.EXIT,"LEAVE","",colors.trim,true,_hardware_hovered(surface,state,"surface_back"))
	_draw_feature_hardware(surface, state, bindings, colors)
	# Retained rails and chutes are on a child canvas above the playfield.
	if state.get("coin_pusher_rules_open", false):
		skin.rules_card(surface, state)


func _draw_feature_hardware(surface, state: Dictionary, bindings: Dictionary, colors: Dictionary) -> void:
	var descriptor: Dictionary = state.get("coin_pusher_feature_hardware", {}) if typeof(state.get("coin_pusher_feature_hardware", {})) == TYPE_DICTIONARY else {}
	_draw_selector_groups(surface, descriptor, bindings, colors)
	_draw_feature_panels(surface, descriptor, bindings, colors)


func _register_hardware_hits(surface, state: Dictionary) -> void:
	surface.surface_add_exact_hit(Cabinet.EXIT,"surface_back")
	var bindings: Dictionary = state.get("surface_action_bindings", {}) if typeof(state.get("surface_action_bindings", {})) == TYPE_DICTIONARY else {}
	var apparatus: Dictionary = state.get("coin_pusher_apparatus", {}) if typeof(state.get("coin_pusher_apparatus", {})) == TYPE_DICTIONARY else {}
	var layout := _entry_hardware_layout(state)
	if str(apparatus.get("type", "rail_slot")) == "hole_set":
		var targets: Array = layout.get("targets", []) if typeof(layout.get("targets", [])) == TYPE_ARRAY else []
		for target_value in targets:
			if typeof(target_value) != TYPE_DICTIONARY:
				continue
			var target: Dictionary = target_value
			var hole_index := int(target.get("index", 0))
			var hole_action := "coin_pusher_hole_%d" % hole_index
			if _binding_enabled(bindings, hole_action):
				surface.surface_add_exact_hit(target.get("rect", Rect2()), hole_action, hole_index)
	else:
		var drag_enabled := _binding_enabled(bindings, "coin_pusher_carriage_left") and _binding_enabled(bindings, "coin_pusher_carriage_right")
		if drag_enabled:
			surface.surface_add_drag_hit(layout.get("drag_rect", Rect2()), "coin_pusher_carriage_drag")
		if _binding_enabled(bindings, "coin_pusher_carriage_left"):
			surface.surface_add_exact_hit(Cabinet.LEFT, "coin_pusher_carriage_left")
		if _binding_enabled(bindings, "coin_pusher_carriage_right"):
			surface.surface_add_exact_hit(Cabinet.RIGHT, "coin_pusher_carriage_right")
	if _binding_enabled(bindings, "coin_pusher_skill_stop"):
		surface.surface_add_exact_hit(Cabinet.BRAKE, "coin_pusher_skill_stop")
	if _binding_enabled(bindings, "coin_pusher_collect"):
		surface.surface_add_exact_hit(Cabinet.CASH, "coin_pusher_collect")
	if _binding_enabled(bindings, "coin_pusher_drop"):
		surface.surface_add_hold_hit(Cabinet.DROP, "coin_pusher_drop_charge")
	if _binding_enabled(bindings, "coin_pusher_nudge"):
		surface.surface_add_exact_hit(Cabinet.NUDGE, "coin_pusher_nudge")
	_register_feature_hardware_hits(surface, state, bindings)


func _register_feature_hardware_hits(surface, state: Dictionary, bindings: Dictionary) -> void:
	var descriptor: Dictionary = state.get("coin_pusher_feature_hardware", {}) if typeof(state.get("coin_pusher_feature_hardware", {})) == TYPE_DICTIONARY else {}
	var groups: Array = descriptor.get("selector_groups", []) if typeof(descriptor.get("selector_groups", [])) == TYPE_ARRAY else []
	for group_value in groups:
		if typeof(group_value) != TYPE_DICTIONARY:
			continue
		var group: Dictionary = group_value
		var options: Array = group.get("options", []) if typeof(group.get("options", [])) == TYPE_ARRAY else []
		if options.is_empty():
			continue
		var group_rect: Rect2 = group.get("rect", Rect2())
		var width := group_rect.size.x / float(options.size())
		for option_index in range(options.size()):
			if typeof(options[option_index]) != TYPE_DICTIONARY:
				continue
			var option: Dictionary = options[option_index]
			var action := str(option.get("action", ""))
			if _binding_enabled(bindings, action) and not action.is_empty():
				var rect := Rect2(group_rect.position + Vector2(width * option_index, 0.0), Vector2(width - 2.0, group_rect.size.y))
				surface.surface_add_exact_hit(rect, action, int(option.get("index", option_index)))
	var panels: Array = descriptor.get("panels", []) if typeof(descriptor.get("panels", [])) == TYPE_ARRAY else []
	for panel_value in panels:
		if typeof(panel_value) != TYPE_DICTIONARY:
			continue
		for control_value in (panel_value as Dictionary).get("controls", []):
			if typeof(control_value) != TYPE_DICTIONARY:
				continue
			var control: Dictionary = control_value
			var action := str(control.get("action", ""))
			if not action.is_empty() and _binding_enabled(bindings, action):
				surface.surface_add_exact_hit(control.get("rect", Rect2()), action, int(control.get("index", 0)))


func _draw_selector_groups(surface, descriptor: Dictionary, bindings: Dictionary, _colors: Dictionary) -> void:
	var groups: Array = descriptor.get("selector_groups", []) if typeof(descriptor.get("selector_groups", [])) == TYPE_ARRAY else []
	for group_value in groups:
		var group: Dictionary = group_value
		var options: Array = group.get("options", []) if typeof(group.get("options", [])) == TYPE_ARRAY else []
		if options.is_empty():
			continue
		var group_rect: Rect2 = group.get("rect", Rect2())
		var width := group_rect.size.x / float(options.size())
		for option_index in range(options.size()):
			if typeof(options[option_index]) != TYPE_DICTIONARY:
				continue
			var option: Dictionary = options[option_index]
			var action := str(option.get("action", ""))
			var option_id := str(option.get("id", ""))
			var rect := Rect2(group_rect.position + Vector2(width * option_index, 0.0), Vector2(width - 2.0, group_rect.size.y))
			var enabled := _binding_enabled(bindings, action)
			var selected := option_id == str(group["selected"])
			skin.rocker(surface, rect, str(option.get("label", option_id)).to_upper(), selected, enabled)


func _draw_feature_panels(surface, descriptor: Dictionary, bindings: Dictionary, colors: Dictionary) -> void:
	var panels: Array = descriptor.get("panels", []) if typeof(descriptor.get("panels", [])) == TYPE_ARRAY else []
	for panel_value in panels:
		if typeof(panel_value) != TYPE_DICTIONARY:
			continue
		var panel: Dictionary = panel_value
		var panel_rect: Rect2 = panel.get("rect", Rect2())
		surface.draw_rect(panel_rect, colors["side"].darkened(0.12))
		surface.draw_rect(panel_rect, colors["trim"], false, 2.0)
		for control_value in panel.get("controls", []):
			if typeof(control_value) != TYPE_DICTIONARY:
				continue
			var control: Dictionary = control_value
			var rect: Rect2 = control.get("rect", Rect2())
			var action := str(control.get("action", ""))
			var selected := bool(control.get("selected", false))
			var enabled := action.is_empty() or _binding_enabled(bindings, action)
			var lit := bool(control.get("lit", false))
			var opened := bool(control.get("opened", false))
			var face: Color = colors.light if selected else Cabinet.MINT if lit else Cabinet.INK
			var ink := Cabinet.DARK if selected or lit else Cabinet.CHROME if opened else Cabinet.WHITE if enabled else Cabinet.STEEL
			skin.panel(surface, rect, face.lightened(0.18 if enabled else 0.04), face.darkened(0.12))
			surface.draw_rect(rect, colors.trim if enabled else Cabinet.STEEL.darkened(0.5), false, 1)
			if opened:
				surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), Cabinet.STEEL)
			surface.surface_label_centered_plain(str(control.get("label", "")), rect.grow(-1.0), int(control.get("font_size", 11)), ink)


func _feature_hardware_action_ids(state: Dictionary) -> Array:
	var result: Array = []
	var descriptor: Dictionary = state.get("coin_pusher_feature_hardware", {}) if typeof(state.get("coin_pusher_feature_hardware", {})) == TYPE_DICTIONARY else {}
	for group_value in descriptor.get("selector_groups", []):
		if typeof(group_value) == TYPE_DICTIONARY:
			for option_value in (group_value as Dictionary).get("options", []):
				if typeof(option_value) == TYPE_DICTIONARY and not str((option_value as Dictionary).get("action", "")).is_empty():
					result.append(str((option_value as Dictionary).get("action", "")))
	for panel_value in descriptor.get("panels", []):
		if typeof(panel_value) == TYPE_DICTIONARY:
			for control_value in (panel_value as Dictionary).get("controls", []):
				if typeof(control_value) == TYPE_DICTIONARY and not str((control_value as Dictionary).get("action", "")).is_empty():
					result.append(str((control_value as Dictionary).get("action", "")))
	return result


func _hardware_catalog(state: Dictionary) -> Array:
	var apparatus_value: Variant = state.get("coin_pusher_apparatus")
	var apparatus: Dictionary = apparatus_value if typeof(apparatus_value) == TYPE_DICTIONARY else {}
	var cache_key := "%s|%s|%s" % [
		str(state.get("coin_pusher_static_content_key", "")),
		str(apparatus.get("type", "rail_slot")),
		_feature_hardware_cache_key(state),
	]
	if cache_key == _hardware_catalog_cache_key:
		return _hardware_catalog_cache
	var result: Array = ["surface_back", CoinPusherGame.RULES_ACTION, "coin_pusher_drop", "coin_pusher_drop_charge", "coin_pusher_skill_stop", "coin_pusher_collect", "coin_pusher_nudge"]
	if str(apparatus.get("type", "rail_slot")) == "hole_set":
		for hole_index in range((apparatus.get("holes", []) as Array).size() if typeof(apparatus.get("holes", [])) == TYPE_ARRAY else 0):
			result.append("coin_pusher_hole_%d" % hole_index)
	else:
		result.append_array(["coin_pusher_carriage_drag", "coin_pusher_carriage_left", "coin_pusher_carriage_right"])
	result.append_array(_feature_hardware_action_ids(state))
	_hardware_catalog_cache_key = cache_key
	_hardware_catalog_cache = result
	return result


func _binding_enabled(bindings: Dictionary, action: String) -> bool:
	if not bindings.has(action) or typeof(bindings[action]) != TYPE_DICTIONARY:
		return false
	return bool((bindings[action] as Dictionary).get("enabled", false))


func _entry_hardware_layout(state: Dictionary) -> Dictionary:
	var static_key := str(state.get("coin_pusher_static_content_key", ""))
	var carriage_state := int(state.get("coin_pusher_carriage_x", 50000))
	if not static_key.is_empty() and static_key == _entry_hardware_layout_static_key and carriage_state == _entry_hardware_layout_carriage:
		return _entry_hardware_layout_cache
	var apparatus_value: Variant = state.get("coin_pusher_apparatus")
	var geometry_value: Variant = state.get("coin_pusher_geometry")
	var apparatus: Dictionary = apparatus_value if typeof(apparatus_value) == TYPE_DICTIONARY else {}
	var geometry: Dictionary = geometry_value if typeof(geometry_value) == TYPE_DICTIONARY else {}
	var board := _delivery_board(apparatus, geometry)
	var z_top := float(board.get("z_top", 24000))
	if str(apparatus.get("type", "rail_slot")) == "hole_set":
		var targets: Array = []
		var holes: Array = apparatus.get("holes", []) if typeof(apparatus.get("holes", [])) == TYPE_ARRAY else []
		for hole_index in range(holes.size()):
			var center := _project_delivery_board_point(board, float(holes[hole_index]), z_top)
			targets.append({"index": hole_index, "action": "coin_pusher_hole_%d" % hole_index, "center": center, "rect": Rect2(center - Vector2(22, 22), Vector2(44, 44))})
		var hole_result := {"type": "hole_set", "targets": targets}
		if not static_key.is_empty():
			_entry_hardware_layout_static_key = static_key
			_entry_hardware_layout_carriage = carriage_state
			_entry_hardware_layout_cache = hole_result
		return hole_result
	var rail: Dictionary = apparatus.get("rail", {}) if typeof(apparatus.get("rail", {})) == TYPE_DICTIONARY else {}
	var rail_min := int(rail.get("x_min", 8000))
	var rail_max := maxi(rail_min + 1, int(rail.get("x_max", 92000)))
	var carriage := clampi(int(state.get("coin_pusher_carriage_x", (rail_min + rail_max) / 2)), rail_min, rail_max)
	var rail_start := _project_delivery_board_point(board, float(rail_min), z_top)
	var rail_end := _project_delivery_board_point(board, float(rail_max), z_top)
	var carriage_point := _project_delivery_board_point(board, float(carriage), z_top)
	var rail_result := {"type": "rail_slot", "rail_start": rail_start, "rail_end": rail_end, "carriage": carriage_point, "drag_rect": Rect2(Vector2(minf(rail_start.x, rail_end.x), rail_start.y - 22.0), Vector2(absf(rail_end.x - rail_start.x), 44.0))}
	if not static_key.is_empty():
		_entry_hardware_layout_static_key = static_key
		_entry_hardware_layout_carriage = carriage_state
		_entry_hardware_layout_cache = rail_result
	return rail_result


func project_entry_hardware_layout(state: Dictionary) -> Dictionary:
	_configure_projection(state)
	return _entry_hardware_layout(state)


func _hardware_hovered(surface, state: Dictionary, action: String) -> bool:
	if state.has("coin_pusher_hardware_hover_action"):
		return str(state.get("coin_pusher_hardware_hover_action", "")) == action
	return bool(surface.surface_region_hovered(action))


func _project(x: int, y: int, z: int) -> Vector2:
	return _project_f(float(x), float(y), float(z))


func _project_f(x: float, y: float, z: float) -> Vector2:
	var depth := clampf(y / _world_back_y, 0.0, 1.0)
	var width_factor := lerpf(1.0, REAR_WIDTH_FACTOR, depth)
	var center_x := PLAYFIELD_RECT.get_center().x
	var screen_x := center_x + (x / _world_width - 0.5) * DECK_WIDTH * width_factor
	var screen_y := DECK_FRONT - depth * DECK_DEPTH - z / _coin_height * Z_LAYER_OFFSET
	return Vector2(screen_x, screen_y)


func _cabinet(state: Dictionary) -> Dictionary:
	var authored_value: Variant = state.get("coin_pusher_cabinet")
	var authored: Dictionary = authored_value if typeof(authored_value) == TYPE_DICTIONARY else {}
	if not authored.is_empty():
		return authored
	return NEUTRAL_CABINET


func _colors(cabinet: Dictionary) -> Dictionary:
	var source_value: Variant = cabinet.get("colors")
	var source: Dictionary = source_value if typeof(source_value) == TYPE_DICTIONARY else {}
	var palette_key := "%s:%s" % [str(cabinet.get("identity", "generic")), str(cabinet.get("palette", ""))]
	if palette_key == _palette_cache_key:
		return _palette_cache
	var fallback: Dictionary = NEUTRAL_CABINET["colors"]
	var result := {}
	for key in ["body", "side", "trim", "light", "glass", "deck", "platform", "backglass"]:
		result[key] = Color(str(source.get(key, fallback.get(key, "#ffffff"))))
	_palette_cache_key = palette_key
	_palette_cache = result
	return _palette_cache


func _configure_projection(state: Dictionary) -> void:
	var geometry_value: Variant = state.get("coin_pusher_geometry")
	var geometry: Dictionary = geometry_value if typeof(geometry_value) == TYPE_DICTIONARY else {}
	_world_width = maxf(1.0, float(geometry.get("width", SCHEMA_DEFAULT_WIDTH)))
	_world_back_y = maxf(1.0, float(geometry.get("back_plate_y", SCHEMA_DEFAULT_BACK_Y)))
	_coin_height = maxf(1.0, float(state.get("coin_pusher_coin_height", SCHEMA_DEFAULT_COIN_HEIGHT)))
	_coin_radius = maxf(1.0, float(state.get("coin_pusher_coin_radius", SCHEMA_DEFAULT_COIN_RADIUS)))


func _delivery_board(apparatus: Dictionary, geometry: Dictionary) -> Dictionary:
	var authored_value: Variant = apparatus.get("drop_board")
	var authored: Dictionary = authored_value if typeof(authored_value) == TYPE_DICTIONARY else {}
	var width := int(geometry.get("width", SCHEMA_DEFAULT_WIDTH))
	var platform_top := int(geometry.get("platform_top_z", 3600))
	var y := int(authored.get("y", geometry.get("drop_y", SCHEMA_DEFAULT_BACK_Y)))
	var z_top := int(authored.get("z_top", geometry.get("drop_z", 24000)))
	var z_bottom := int(authored.get("z_bottom", platform_top))
	var x_min := int(authored.get("x_min", 0))
	var x_max := int(authored.get("x_max", width))
	var values := Vector4i(y, z_top, z_bottom, x_min)
	if _delivery_board_cache_valid and values == _delivery_board_cache_values and x_max == _delivery_board_cache_x_max:
		return _delivery_board_cache
	_delivery_board_cache_values = values
	_delivery_board_cache_x_max = x_max
	_delivery_board_cache_valid = true
	_delivery_board_cache = {
		"y": y,
		"z_top": z_top,
		"z_bottom": z_bottom,
		"x_min": x_min,
		"x_max": x_max,
	}
	return _delivery_board_cache


func _project_delivery_board_point(board: Dictionary, x: float, z: float) -> Vector2:
	var z_bottom := float(board.get("z_bottom", 3600))
	var z_top := maxf(z_bottom + 1.0, float(board.get("z_top", 24000)))
	var t := clampf((z - z_bottom) / (z_top - z_bottom), 0.0, 1.0)
	var landing := _project_f(x, float(board.get("y", SCHEMA_DEFAULT_BACK_Y)), z_bottom)
	# Size the glass for the largest hardware selection.
	var top_y := CHUTE_Y
	return Vector2(landing.x, lerpf(landing.y, top_y, t))


func _project_delivery_peg(board: Dictionary, peg: Dictionary) -> Dictionary:
	var x := float(peg.get("x", 0))
	var z := float(peg.get("z", 0))
	var r := maxf(1.0, float(peg.get("r", 1)))
	var center := _project_delivery_board_point(board, x, z)
	var radius_x := center.distance_to(_project_delivery_board_point(board, x + r, z))
	var radius_z := center.distance_to(_project_delivery_board_point(board, x, z + r))
	return {"center": center, "radius": Vector2(maxf(1.0, radius_x), maxf(1.0, radius_z))}


func _project_deck_polygon(geometry: Dictionary) -> PackedVector2Array:
	var authored: Array = geometry.get("deck_polygon", []) if typeof(geometry.get("deck_polygon", [])) == TYPE_ARRAY else []
	var points := PackedVector2Array()
	for point_value in authored:
		if typeof(point_value) == TYPE_DICTIONARY:
			var point: Dictionary = point_value
			points.append(_project(int(point.get("x", 0)), int(point.get("y", 0)), int(point.get("z", 0))))
		elif typeof(point_value) == TYPE_ARRAY and (point_value as Array).size() >= 2:
			var point_array: Array = point_value
			points.append(_project(int(point_array[0]), int(point_array[1]), int(point_array[2]) if point_array.size() >= 3 else 0))
	return points
