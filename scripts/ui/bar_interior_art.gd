extends Control

signal bottles_dropped(count: int)
signal numbered_bottles_dropped(indices: Array[int])
signal numbered_bottle_landed(index: int, point: Vector2, fall_energy: float)

const PoolNight := preload("res://scripts/core/bar_pool_night.gd")
const Pool := preload("res://scripts/ui/dive_bar/bar_pool.gd")
const BallArt := preload("res://scripts/ui/dive_bar/bar_pool_ball_art.gd")
const Regular := preload("res://scripts/ui/dive_bar/bar_pool_opponent.gd")
const BottleSplash := preload("res://scripts/ui/dive_bar/dive_bar_bottle_splash.gd")
const SPLASH_MATERIAL := preload("res://scripts/ui/dive_bar/dive_bar_bottle_splash.gdshader")

const ART_SIZE := Vector2(1935, 720)
const ART_ORIGIN := Vector2(325, 0)
const NO_POINTER := Vector2(-1000, -1000)
const HOVER_OPEN := 12.0 / 90.0
const EDGE_PAN_ZONE := 0.05
const EDGE_PAN_MAX_SPEED := 0.5  # Viewport widths per second.

enum FurnitureDepth { BACK, COUNTER, POOL, CARDS }
const CARD_OFFSET := Vector2(105, 0)
const COUNTER_BACK_EDGE := 356.0
const COUNTER_BASE := 501.0
const COUNTER_FRONT := [Vector2(67, COUNTER_BACK_EDGE), Vector2(824, COUNTER_BACK_EDGE), Vector2(845,385), Vector2(845,401), Vector2(835,401), Vector2(835, COUNTER_BASE), Vector2(58, COUNTER_BASE), Vector2(58,401), Vector2(48,401), Vector2(48,385)]
const BOTTLE_IMPACT_FLOOR := 456.0
const LOWER_SHELF_DROP := BOTTLE_IMPACT_FLOOR - 295.0
const POOL_FRONT := [Vector2(955,368), Vector2(1275,368), Vector2(1290,446), Vector2(1290,475), Vector2(940,475), Vector2(940,446)]
const CARD_FRONT := [Vector2(950,508), Vector2(1180,508), Vector2(1210,535), Vector2(1210,566), Vector2(1188,584), Vector2(942,584), Vector2(920,566), Vector2(920,535)]

const ATLAS_PATH := "res://assets/art/environments/bar_fixtures.png"
const ATLAS_SIZE := Vector2i(1936, 1228)
const BACKDROP := Rect2(0, 0, 1935, 720)
const COUNTER := Rect2(0, 722, 832, 504)
const COUNTER_ORIGIN := Vector2(20, 48)
const POOL := Rect2(836, 722, 364, 192)
const POOL_ORIGIN := Vector2(932, 358)
const CARDS := Rect2(1204, 722, 540, 209)
const CARDS_ORIGIN := Vector2(980, 497)
const REGISTER := Rect2(838, 934, 768, 91)
const REGISTER_ORIGIN := Vector2(40, 263)
const REGISTER_CHANGE_TRAY := Rect2(504, 324, 131, 26)
const REGISTER_CHANGE_POINT := Vector2(527, 334)
const REGISTER_PAYOUT_POINT := Vector2(692, 325)
const BOTTLE_ORIGIN := Vector2(840, 1030)
const BOTTLE_CELL := Vector2(34, 90)
const HALF_PIXEL := Vector2(0.5, 0)
var atlas: Texture2D
var neon_paths: Array[PackedVector2Array] = []
var neon_colors: Array[Color] = []
var neon_phases: Array[float] = []
var _neon_lengths: Array[float] = []

const WALL_VANISHING_POINT := Vector2(430, 240)
const WALL_BACK_TOP := Vector2(-235, 65)
const WALL_BACK_FLOOR := Vector2(-235, 410)
const WALL_DEPTH := 1.0 - 90.0 / 755.0
const WALL_NEAR_TOP := WALL_VANISHING_POINT + (WALL_BACK_TOP - WALL_VANISHING_POINT) / WALL_DEPTH
const WALL_NEAR_FLOOR := WALL_VANISHING_POINT + (WALL_BACK_FLOOR - WALL_VANISHING_POINT) / WALL_DEPTH
static var _exit_door := PackedVector2Array([
	WALL_NEAR_TOP.lerp(WALL_NEAR_FLOOR, 0.18),
	WALL_NEAR_TOP.lerp(WALL_BACK_TOP, 0.43).lerp(WALL_NEAR_FLOOR.lerp(WALL_BACK_FLOOR, 0.43), 0.18),
	WALL_NEAR_FLOOR.lerp(WALL_BACK_FLOOR, 0.43),
	WALL_NEAR_FLOOR,
])

var paint_transform := Transform2D.IDENTITY
var moving_art: PaintNode
## The painter in use: a child layer's or the room's.
var paint: PaintLayers
var art_offset := ART_ORIGIN
var previous_mouse := NO_POINTER
var mouse_ready := false
var exit_open := 0.0
var motion_strength := 1.0

const WATER_LEVEL := -43.0
var water_wave: float = 0.0
var water_velocity: float = 0.0
var water_inside: bool = false
var bottle_angles: Array[float] = []
var bottle_speeds: Array[float] = []
var bottle_fall: Array[float] = []
var bottle_drop: Array[float] = []
var bottle_lean: Array[float] = []
var bottle_wait: Array[float] = []
var bottle_label_count := -1
var register_change_cents := 0
var bottle_labels: Array[int] = []
var bottle_spawn_age: Array[float] = []
var _numbered_falls: PaintNode
var _shelf: PaintNode
var _shelf_was_moving := false
var _register_change_layer: PaintNode
var _drawn_change_cents := -1
var _splash_batch: MultiMesh
var _splash_serial := 0
var _fell_last_frame := false
var _counter_splashes: Array[BottleSplash] = []
var tap_angles: Array[float] = [0.0, 0.0, 0.0]
var tap_speeds: Array[float] = [0.0, 0.0, 0.0]
var drawer_open: float = 0.0
var drawer_target: float = 0.0
var register_hover_hold: float = 0.0
var opener_angle: float = 0.0
var opener_speed: float = 0.0
var opener_inside: bool = false
var clock: float = 0.0
var mouse: Vector2 = NO_POINTER
var stool_motion: Array[float] = [0,0,0,0,0,0]
var stool_speed: Array[float] = [0,0,0,0,0,0]
var stool_mouse := NO_POINTER
var lamp_angle: float = 0.0
var lamp_velocity: float = 0.0
var pool := Pool.new()
var pool_night: Dictionary = {}
var room_has_dot := false
var ball_art := BallArt.new()
var room_ball_contact := -1
var pool_sounds: Dictionary = {}
var moth_position := Vector2(1110, 275)
var moth_velocity := Vector2.ZERO


func _ready() -> void:
	atlas = load(ATLAS_PATH)
	prepare_neon()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ball_art)
	moving_art = PaintNode.new(_draw_moving_art)
	add_child(moving_art)
	pool.impact.connect(_play_pool_impact)
	reset_visit()


func reset_visit() -> void:
	for values in [bottle_angles, bottle_speeds, bottle_wait, bottle_drop, bottle_lean]:
		var bottles: Array[float] = values
		bottles.resize(26)
		bottles.fill(0.0)
	bottle_fall.resize(26)
	bottle_fall.fill(-1.0)
	bottle_labels.resize(26)
	bottle_labels.fill(bottle_label_count)
	bottle_spawn_age.resize(26)
	bottle_spawn_age.fill(1.0)
	_counter_splashes.clear()
	previous_mouse = NO_POINTER
	stool_mouse = NO_POINTER
	mouse = NO_POINTER
	mouse_ready = false
	room_ball_contact = -1
	pool_night = {}
	pool.rack()
	ball_art.sync(pool)
	moving_art.queue_redraw()
	if _numbered_falls != null:
		_shelf.queue_redraw()
		_numbered_falls.queue_redraw()
		_splash_batch.visible_instance_count = 0


func set_pool_night(state: Dictionary) -> void:
	var changed: bool = state.get("key") != pool_night.get("key") or state.get("phase") != pool_night.get("phase")
	var live_result: bool = state.get("key") == pool_night.get("key") and pool.match_state.winner >= 0
	pool_night = state
	if not changed:
		return
	var saved: Dictionary = state.get("table", {})
	if PoolNight.playing(str(state.get("phase", ""))) or (not live_result and int(saved.get("winner", -1)) >= 0):
		pool.restore_match(saved)
	elif (state.is_empty() or state.get("phase") == "offer") and pool.match_state.enabled:
		pool.rack()
	ball_art.sync(pool)
	moving_art.queue_redraw()


func fit_room(room_rect: Rect2) -> void:
	position = room_rect.position
	size = ART_SIZE
	scale = room_rect.size / ART_SIZE


func layer_numbered_bottles_behind_counter() -> void:
	_shelf = PaintNode.new(_draw_shelf)
	add_child(_shelf)
	move_child(_shelf, moving_art.get_index())
	_register_change_layer = PaintNode.new(_draw_change_layer)
	add_child(_register_change_layer)
	move_child(_register_change_layer, moving_art.get_index() + 1)
	var clip := Control.new()
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.size = Vector2(ART_SIZE.x, COUNTER_BACK_EDGE)
	_numbered_falls = PaintNode.new(_draw_numbered_falls)
	clip.add_child(_numbered_falls)
	_splash_batch = MultiMesh.new()
	_splash_batch.transform_format = MultiMesh.TRANSFORM_2D
	_splash_batch.use_colors = true
	_splash_batch.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_splash_batch.mesh = quad
	_splash_batch.instance_count = 26 * BottleSplash.MAX_PIECES
	_splash_batch.visible_instance_count = 0
	var particles := MultiMeshInstance2D.new()
	particles.multimesh = _splash_batch
	particles.position = ART_ORIGIN
	var material := ShaderMaterial.new()
	material.shader = SPLASH_MATERIAL
	particles.material = material
	clip.add_child(particles)
	add_child(clip)
	# Draw the break over the lower shelf and register. The menu draws the
	# foreground counter after this room, and the clip masks below its rear lip.
	move_child(clip, _register_change_layer.get_index() + 1)


func redraw_menu_art() -> void:
	moving_art.queue_redraw()
	var falling := false
	var moving := false
	for i in range(26):
		if bottle_fall[i] >= 0.0:
			moving = true
			if _fall_is_visible(i):
				falling = true
				break
		elif not moving and _bottle_is_moving(i):
			moving = true
	if moving or _shelf_was_moving or _shelf.ink.settling:
		_shelf.queue_redraw()
	_shelf_was_moving = moving
	if _drawn_change_cents != register_change_cents:
		_register_change_layer.queue_redraw()
	if falling or _fell_last_frame:
		_numbered_falls.queue_redraw()
	_fell_last_frame = falling
	var next := 0
	var motion := lerpf(0.60, 1.0, motion_strength)
	for splash in _counter_splashes:
		next = splash.write_instances(_splash_batch, next, motion)
	_splash_batch.visible_instance_count = next


func refresh_shelf_labels() -> void:
	bottle_labels.fill(bottle_label_count)
	if _shelf != null:
		_shelf.queue_redraw()


static func edge_pan_speed(screen_fraction: float) -> float:
	if screen_fraction < 0.0 or screen_fraction > 1.0:
		return 0.0
	var edge := minf(screen_fraction, 1.0 - screen_fraction)
	if edge >= EDGE_PAN_ZONE:
		return 0.0
	var depth := 1.0 - edge / EDGE_PAN_ZONE
	return (pow(2.0, 4.0 * depth) - 1.0) / 15.0 * signf(screen_fraction - 0.5)


func advance(delta: float, local_pointer: Vector2, camera_moving: bool) -> void:
	var art_pointer := (local_pointer - position) / scale
	mouse = art_pointer - ART_ORIGIN if Rect2(Vector2.ZERO, ART_SIZE).has_point(art_pointer) else NO_POINTER
	if camera_moving:
		previous_mouse = mouse
		stool_mouse = mouse
	delta = clampf(delta, 0.0, 0.05)
	exit_open = lerpf(exit_open, 1.0 if is_exit_door(mouse) else 0.0, 1.0 - exp(-9.0 * delta))
	clock += delta
	var near_water := Rect2(-85,265,70,90).has_point(mouse)
	if near_water and not water_inside:
		water_velocity += 48.0
	if near_water and previous_mouse.x > -900.0:
		water_velocity += clampf((mouse.x-previous_mouse.x)*0.25,-8.0,8.0)
	water_inside = near_water
	water_velocity += (-water_wave*24.0-water_velocity*3.0)*delta
	water_wave = clampf(water_wave+water_velocity*delta,-8.0,8.0)
	update_bottles(delta)
	var swipe := mouse - stool_mouse
	if stool_mouse.x < -900.0 or mouse.x < -900.0:
		swipe = Vector2.ZERO
	for i in range(6):
		var center := Vector2(175+i*110,455)
		var nearest := Geometry2D.get_closest_point_to_segment(center,stool_mouse,mouse) if swipe.length_squared() > 0.01 else mouse
		if nearest.distance_to(center) < 40.0 and absf(swipe.x) > 0.5:
			stool_speed[i] = clampf(stool_speed[i]+swipe.x*0.065*motion_strength,-9.0,9.0)
		stool_motion[i] = fposmod(stool_motion[i]+stool_speed[i]*delta,TAU)
		stool_speed[i] *= exp(-1.7*delta)
	for i in range(3):
		var tap_center := Vector2(302+i*32, 292)
		if mouse.distance_to(tap_center) < 17.0:
			tap_speeds[i] = clampf(tap_speeds[i]+swipe.x*0.045,-4.0,4.0)
		tap_speeds[i] += (-tap_angles[i]*24.0-tap_speeds[i]*5.0)*delta
		tap_angles[i] = clampf(tap_angles[i]+tap_speeds[i]*delta,-0.42,0.42)
	var register_rect := Rect2(640,266,104,72)
	var register_hit: bool = register_rect.has_point(mouse)
	if not register_hit and swipe.length_squared() > 0.25:
		var corners := [register_rect.position, Vector2(register_rect.end.x,register_rect.position.y),register_rect.end,Vector2(register_rect.position.x,register_rect.end.y)]
		for i in range(4):
			if Geometry2D.segment_intersects_segment(stool_mouse,mouse,corners[i],corners[(i+1)%4]) != null:
				register_hit = true
				break
	if register_hit:
		register_hover_hold = 0.8
	else:
		register_hover_hold = maxf(0.0,register_hover_hold-delta)
	drawer_target = 1.0 if register_hover_hold > 0.0 else 0.0
	drawer_open = lerpf(drawer_open,drawer_target,1.0-exp(- (18.0 if drawer_target > drawer_open else 9.0)*delta))
	var shade_angle: float = lamp_angle+sin(clock*1.1)*0.004*motion_strength
	var shade_center: Vector2 = Vector2(1110,65)+Vector2(0,170).rotated(shade_angle)
	var shade_rect := Rect2(-110,-18,220,34)
	var local_mouse := (mouse-shade_center).rotated(-shade_angle)
	var local_previous := (stool_mouse-shade_center).rotated(-shade_angle)
	var local_swipe := swipe.rotated(-shade_angle)
	var inside: bool = shade_rect.has_point(local_mouse)
	if swipe.length_squared() > 0.25:
		var hit: bool = inside or shade_rect.has_point(local_previous)
		if not hit:
			var corners := [shade_rect.position, Vector2(shade_rect.end.x,shade_rect.position.y),shade_rect.end,Vector2(shade_rect.position.x,shade_rect.end.y)]
			for i in range(4):
				if Geometry2D.segment_intersects_segment(local_previous,local_mouse,corners[i],corners[(i+1)%4]) != null:
					hit = true
					break
		if hit:
			lamp_velocity = clampf(lamp_velocity-local_swipe.x*0.012*motion_strength,-2.8,2.8)
	stool_mouse = mouse
	lamp_velocity += (-lamp_angle*15.0-lamp_velocity*3.5)*delta
	lamp_angle = clampf(lamp_angle+lamp_velocity*delta,-0.38,0.38)
	if absf(lamp_angle) >= 0.38 and lamp_angle*lamp_velocity > 0.0:
		lamp_velocity = 0.0
	update_moth(delta)
	var opener_near: bool = mouse.distance_to(Vector2(815,278)) < 22.0
	if opener_near and not opener_inside:
		opener_speed += clampf(swipe.x * 0.12,-5.0,5.0)
	opener_inside = opener_near
	opener_speed += (-opener_angle*19.0-opener_speed*3.0)*delta
	opener_angle += opener_speed*delta


func _draw() -> void:
	draw_texture_rect_region(atlas, BACKDROP, BACKDROP)


func _draw_moving_art(ink: PaintLayers) -> void:
	paint = ink
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	if exit_open * HOVER_OPEN > 0.002:
		entrance_wall(true)
		paint.still("entrance props", ThemeDB.fallback_font, _draw_entrance_props)
	arcade_road()
	clock_hand()
	opener()
	if _shelf == null:
		_draw_standing_bottles()
	paint.draw_texture_rect_region(atlas, Rect2(REGISTER_ORIGIN, REGISTER.size), REGISTER)
	register_drawer()
	if _numbered_falls == null:
		_draw_falling_bottles()
	paint.still("water station", _water_is_flat(), water_station)
	for i in neon_paths.size():
		trace_letter(neon_paths[i], neon_colors[i], neon_phases[i], _neon_lengths[i])
	draw_dart(Vector2(1280,220))
	ceiling_fan()


func _draw_numbered_falls(ink: PaintLayers) -> void:
	paint = ink
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_draw_falling_bottles()


func _draw_shelf(ink: PaintLayers) -> void:
	paint = ink
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	_draw_standing_bottles()


## Bottles at rest are painted together and kept. The others move alone.
func _draw_standing_bottles() -> void:
	var start := 0
	for index in range(27):
		var loose := index == 26 or bottle_fall[index] >= 0.0 or _bottle_is_moving(index)
		if not loose:
			continue
		if index > start:
			_art_transform(art_offset)
			paint.still(start, [index, bottle_labels.slice(start, index)], _draw_resting_bottles.bind(start, index))
		if index < 26 and bottle_fall[index] < 0.0:
			_draw_bottle(index)
		start = index + 1
	_art_transform(art_offset)


func _draw_resting_bottles(from: int, to: int) -> void:
	for index in range(from, to):
		_draw_bottle(index)


func _bottle_is_moving(index: int) -> bool:
	return absf(bottle_angles[index]) > 0.0003 or bottle_spawn_age[index] < 0.25 \
		or (mouse != NO_POINTER and mouse.distance_squared_to(bottle_center(index)) < 42.0 * 42.0)


func _draw_change_layer(ink: PaintLayers) -> void:
	paint = ink
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	_draw_register_change()
	_drawn_change_cents = register_change_cents


func _fall_is_visible(index: int) -> bool:
	var shelf_y := 190.0 if index < 13 else 295.0
	return shelf_y + bottle_drop[index] - 86.0 < COUNTER_BACK_EDGE


func _draw_bottle(index: int) -> void:
	var row := int(index >= 13)
	var column := index % 13
	bottle(105.0 + column * 51.0 + row * 8.0, 190.0 + row * 105.0, column + row * 4, index)


func _draw_falling_bottles() -> void:
	for index in range(26):
		if bottle_fall[index] >= 0.0 and (_numbered_falls == null or _fall_is_visible(index)):
			_draw_bottle(index)
	_art_transform(art_offset)


func draw_furniture(room: PaintLayers, plane: int) -> void:
	paint = room
	paint_transform = get_transform()
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	match plane:
		FurnitureDepth.COUNTER:
			paint.draw_texture_rect_region(atlas, Rect2(COUNTER_ORIGIN, COUNTER.size), COUNTER)
			tap_handles()
			paint.still("bar stools", stool_motion.duplicate(), _draw_stools)
		FurnitureDepth.POOL:
			Regular.draw_person(paint, _extra_regular(), Regular.ROOM_FOOT, 0.94, clock)
			paint.draw_texture_rect_region(atlas, Rect2(POOL_ORIGIN, POOL.size), POOL)
			if pool.moving:
				pool_balls()
			else:
				# A pocketed ball can still be sinking after the others stop.
				paint.still("pool balls", [pool.balls.duplicate(), pool.pocketed.duplicate(),
					pool.sink_time.duplicate(), pool.match_state.ball_in_hand, ball_art.order.duplicate()], pool_balls)
			lamp_beam()
			lamp()
			draw_moth()
		FurnitureDepth.CARDS:
			paint.draw_texture_rect_region(atlas, Rect2(CARDS_ORIGIN, CARDS.size), CARDS)


func _art_transform(origin: Vector2, angle := 0.0, axes := Vector2.ONE) -> void:
	paint.draw_set_transform_matrix(paint_transform * Transform2D(angle, axes, 0.0, origin))


static func object_plane(foot_y: float, layer: int, tabletop: String) -> FurnitureDepth:
	if layer < 0:
		return FurnitureDepth.BACK
	if layer > 0 or tabletop in ["bar_card_table", "bar_games_table"] or foot_y >= 680.0:
		return FurnitureDepth.CARDS
	if tabletop == "pool_table" or foot_y >= 543.0:
		return FurnitureDepth.POOL
	if tabletop in ["bar_counter", "bar_tap_counter"] or foot_y >= 501.0:
		return FurnitureDepth.COUNTER
	return FurnitureDepth.BACK


static func solid_plane(point: Vector2) -> FurnitureDepth:
	var card := point - CARD_OFFSET
	if Geometry2D.is_point_in_polygon(card, CARD_FRONT) or Rect2(960,565,13,115).has_point(card) or Rect2(1165,565,13,115).has_point(card):
		return FurnitureDepth.CARDS
	if Geometry2D.is_point_in_polygon(point, POOL_FRONT):
		return FurnitureDepth.POOL
	for leg: Vector2 in [Vector2(965,430), Vector2(1245,430), Vector2(950,473), Vector2(1260,473)]:
		var h := (503.0 if leg.y < 450.0 else 543.0) - leg.y
		if Geometry2D.is_point_in_polygon(point - leg, PackedVector2Array([Vector2.ZERO, Vector2(20,0), Vector2(15,h), Vector2(5,h)])):
			return FurnitureDepth.POOL
	if Geometry2D.is_point_in_polygon(point, COUNTER_FRONT):
		return FurnitureDepth.COUNTER
	return FurnitureDepth.BACK


func rect(x:float,y:float,w:float,h:float,c:String) -> void:
	paint.draw_rect(Rect2(x,y,w,h),Color(c))


func poly(points: Array, c: String) -> void:
	paint.draw_colored_polygon(PackedVector2Array(points),Color(c))


func line(a:Vector2,b:Vector2,c:String,w:float=1.0) -> void:
	paint.draw_line(a,b,Color(c),w)


func label_at(s:String,p:Vector2,size:int,c:String) -> void:
	paint.draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))


## Leaves its own transform behind.
func bottle(x:float,y:float,i:int,index:int) -> void:
	var h: float = 43+float(i%4)*8
	var w: float = 19+float(i%3)*4
	var p: Vector2 = Vector2(x+w/2,y-h/2)
	var pivot := Vector2(x+w/2,y)
	if bottle_fall[index] >= 0.0:
		pivot += Vector2(clampf(bottle_angles[index]*minf(bottle_fall[index],0.6)*22.0,-24.0,24.0),bottle_drop[index])
	var age := bottle_spawn_age[index]
	var rise := smoothstep(0.0, 0.24, age)
	# Resting bottles share one transform, so they can be drawn together. It
	# keeps the half pixel under each bottle, which decides how its number looks.
	var angle := bottle_angles[index]
	var foot := pivot - HALF_PIXEL
	if bottle_fall[index] >= 0.0 or _bottle_is_moving(index):
		foot = Vector2.ZERO
		_art_transform(art_offset+pivot,angle,Vector2(1.0, lerpf(0.82, 1.0, rise)))
	else:
		angle = 0.0
		_art_transform(art_offset+HALF_PIXEL)
	var region := Rect2(BOTTLE_ORIGIN + Vector2(i * BOTTLE_CELL.x, 0), BOTTLE_CELL)
	paint.draw_texture_rect_region(atlas, Rect2(foot + Vector2(-17, -86), BOTTLE_CELL), region)
	var proximity := clampf(1.0 - mouse.distance_to(p) / 35.0, 0.0, 1.0)
	if proximity > 0.0:
		paint.draw_rect(Rect2(foot + Vector2(-w/2+3,-h+12),Vector2(3,h-16)), Color("c5a5a0").lerp(Color("fff5df"), proximity))
	if bottle_labels[index] >= 0:
		var drink: Dictionary = BottleSplash.DRINKS[i % BottleSplash.DRINKS.size()]
		var liquid: Color = drink.liquid
		var level := minf(-34.0, -h + 13.0 + float(index % 3) * 3.0)
		var left := -w * 0.5 + 5.0
		var right := w * 0.5 - 3.0
		var slosh := clampf(angle * 5.0, -3.0, 3.0)
		var surface := foot + Vector2(left, clampf(level - slosh, -h + 9.0, -31.0))
		var far_surface := foot + Vector2(right, clampf(level + slosh, -h + 9.0, -31.0))
		paint.draw_colored_polygon(PackedVector2Array([surface, far_surface, foot + Vector2(right, -29.0), foot + Vector2(left, -29.0)]),
			Color(liquid, 0.36))
		paint.draw_line(surface, far_surface, Color(liquid.lightened(0.33), 0.53), 1.0)
		var stamp := str(bottle_labels[index])
		var font := ThemeDB.fallback_font
		var label_width := maxf(w, 25.0)
		var point_size := mini(19, floori(19.0 * (label_width - 3.0) / maxf(1.0, font.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x)))
		var label := Rect2(foot + Vector2(-label_width * 0.5, -30.0), Vector2(label_width, 23.0))
		var paper := Color("#e5ba80").lerp(drink.glass, 0.16)
		paint.draw_rect(label, paper.lerp(Color("#fff0c2"), (1.0 - rise) * 0.8))
		paint.draw_line(label.position + Vector2(0, 1), Vector2(label.end.x, label.position.y + 1), Color("#ffe1a4"), 1.0)
		paint.draw_line(Vector2(label.position.x, label.end.y), label.end, Color("#824e38"), 2.0)
		var baseline := label.get_center().y + (font.get_ascent(point_size) - font.get_descent(point_size)) * 0.5
		paint.draw_string(font, Vector2(label.position.x, baseline), stamp, HORIZONTAL_ALIGNMENT_CENTER, label_width, point_size, Color("#34212b"))


func _draw_stools() -> void:
	for i in range(6):
		var shift := stool_motion[i]
		var p := Vector2(175 + i * 110, 455)
		_art_transform(art_offset+p+Vector2(0,8),0,Vector2(1,0.36))
		for k in range(4):
			var a := shift+k*TAU/4.0
			paint.draw_line(Vector2(0,-8)+Vector2.from_angle(a)*8,Vector2(0,-8)+Vector2.from_angle(a)*32,Color("83445e"),2)
		paint.draw_circle(Vector2(0,-8)+Vector2.from_angle(shift)*24,4,Color("f1b3ae"))


func pool_to_art(point: Vector2) -> Vector2:
	var fraction := point / Pool.TABLE_SIZE
	var back := Vector2(970, 379.5).lerp(Vector2(1260, 379.5), fraction.x)
	var front := Vector2(958, 429.5).lerp(Vector2(1272, 429.5), fraction.x)
	return back.lerp(front, fraction.y)


func _art_to_pool(point: Vector2) -> Vector2:
	var depth := (point.y - 379.5) / 50.0
	var left := lerpf(970.0, 958.0, depth)
	var right := lerpf(1260.0, 1272.0, depth)
	return Vector2((point.x - left) / (right - left), depth) * Pool.TABLE_SIZE


func brush_pool(previous: Vector2, point: Vector2) -> void:
	if PoolNight.playing(str(pool_night.get("phase", ""))):
		return
	var motion := point - previous
	if motion.length_squared() < 0.36:
		return
	var stroke_bounds := Rect2(previous, Vector2.ZERO).expand(point).grow(6.0)
	if not stroke_bounds.intersects(Rect2(951, 373, 328, 63)):
		room_ball_contact = -1
		return
	var first_ball := -1
	var first_distance := INF
	for ball in range(Pool.BALL_COUNT):
		if pool.pocketed[ball] or pool.ball_scale(ball) == 0.0:
			continue
		var center := pool_to_art(pool.balls[ball])
		var radius := lerpf(3.5, 4.8, pool.balls[ball].y / Pool.TABLE_SIZE.y)
		if ball == room_ball_contact:
			if point.distance_squared_to(center) > (radius + 2.0) ** 2:
				room_ball_contact = -1
			continue
		var contact := Geometry2D.get_closest_point_to_segment(center, previous, point)
		var distance := previous.distance_squared_to(contact)
		if distance < first_distance and contact.distance_squared_to(center) <= (radius + 1.0) ** 2:
			first_ball = ball
			first_distance = distance
	if first_ball >= 0:
		pool.bump(first_ball, ((_art_to_pool(point) - _art_to_pool(previous)) * 9.0).limit_length(230.0))
		room_ball_contact = first_ball


func advance_pool(delta: float) -> bool:
	if not pool.advance(delta):
		return false
	ball_art.sync(pool)
	return true


func pool_balls() -> void:
	for ball in ball_art.order:
		var visibility := pool.ball_scale(ball)
		if visibility > 0.0:
			var point := pool.balls[ball]
			var radius := lerpf(3.5, 4.8, point.y / Pool.TABLE_SIZE.y)
			ball_art.draw_ball(paint, ball, pool_to_art(point), radius * visibility)


func _play_pool_impact(kind: String, strength: float) -> void:
	var player := pool_sounds.get(kind) as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = &"SFX"
		player.max_polyphony = 3
		player.stream = _pool_impact_sample(kind)
		add_child(player)
		pool_sounds[kind] = player
	player.volume_db = linear_to_db(0.12 + 0.64 * strength)
	player.play()


func _pool_impact_sample(kind: String) -> AudioStreamWAV:
	var frequency := 820.0
	var duration := 0.075
	match kind:
		"cue":
			frequency = 1240.0
		"rail":
			frequency = 160.0
		"pocket":
			frequency = 245.0
			duration = 0.14
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var samples := int(duration * sample.mix_rate)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var progress := float(i) / samples
		var phase := TAU * frequency * float(i) / sample.mix_rate
		var envelope := smoothstep(0.0, 0.025, progress) * pow(1.0 - progress, 4.0)
		var sound := sin(phase) + 0.31 * sin(phase * 1.65) + 0.17 * sin(phase * 3.42)
		data.encode_s16(i * 2, int(sound * envelope * 3900.0))
	sample.data = data
	return sample


func _extra_regular() -> String:
	var regular := PoolNight.opponent(pool_night)
	return "" if regular == "Dot" and room_has_dot else regular


func opponent_at(point: Vector2) -> bool:
	return not _extra_regular().is_empty() and Rect2(Regular.ROOM_FOOT - Vector2(24,74), Vector2(48,55)).has_point(point)


func pool_hint(point: Vector2, focused: bool, focused_table_hint := "Pool table · Click to take a shot") -> String:
	var regular := PoolNight.opponent(pool_night)
	if opponent_at(point):
		return "%s · Cash game available" % regular if pool_night.get("phase") == "offer" else "%s · Pool table" % regular
	if focused:
		for ball in ball_art.order:
			if not pool.pocketed[ball] and pool_to_art(pool.balls[ball]).distance_squared_to(point) < 36:
				return Pool.ball_name(ball)
		return focused_table_hint
	return "Pool table"


func lamp_beam() -> void:
	var angle: float = lamp_angle+sin(clock*1.1)*0.004*motion_strength
	var end := Vector2(1110,65)+Vector2(0,170).rotated(angle)
	_art_transform(art_offset+end,angle)
	paint.still("lamp beam", null, _paint_lamp_beam)
	_art_transform(art_offset)


func _paint_lamp_beam() -> void:
	var colors := PackedColorArray([
		Color(1.0,0.73,0.39,0.024), Color(1.0,0.73,0.39,0.024),
		Color(1.0,0.73,0.39,0.0), Color(1.0,0.73,0.39,0.0),
	])
	for i in range(12):
		var t: float = float(i)/11.0
		var top: float = lerpf(105.0,62.0,t)
		var bottom: float = lerpf(177.0,90.0,t)
		var depth: float = lerpf(235.0,185.0,t)
		var points := PackedVector2Array([Vector2(-top,16),Vector2(top,16),Vector2(bottom,depth),Vector2(-bottom,depth)])
		paint.draw_polygon(points,colors)


func lamp() -> void:
	var pivot: Vector2 = Vector2(1110,65)
	var angle: float = lamp_angle+sin(clock*1.1)*0.004*motion_strength
	var end: Vector2 = pivot+Vector2(0,170).rotated(angle)
	line(pivot,end,"a6a1a1",3)

	_art_transform(art_offset+end,angle,Vector2.ONE)
	poly([Vector2(-85,-18),Vector2(85,-18),Vector2(110,10),Vector2(-110,10)],"a47a45")
	rect(-110,10,220,6,"ffe2a0")
	_art_transform(art_offset,0,Vector2.ONE)


func draw_dart(p: Vector2) -> void:
	var wobble:float = sin(clock*18.0)*3.0 if mouse.distance_to(p)<42 else 0.0
	line(p+Vector2(12,-5),p+Vector2(29,-20+wobble),"d9b28a",2)
	poly([p+Vector2(29,-20+wobble),p+Vector2(35,-28+wobble),p+Vector2(37,-16+wobble)],"d45582")


func update_moth(delta: float) -> void:
	var angle: float = lamp_angle + sin(clock * 1.1) * 0.012 * motion_strength
	var center: Vector2 = Vector2(1110, 65) + Vector2(0, 170).rotated(angle) + Vector2(0, 40)
	var pause: float = smoothstep(0.65, 0.95, sin(clock * 0.37))
	var target: Vector2 = center + Vector2(sin(clock * 2.3) * 64.0 + sin(clock * 5.1) * 12.0, sin(clock * 3.2) * 18.0 + sin(clock * 6.7) * 5.0) * (1.0 - pause * 0.8)
	var away: Vector2 = moth_position - mouse
	if away.length() < 48.0:
		target += away.normalized() * (48.0 - away.length()) * 1.5
	moth_velocity = moth_velocity.lerp((target - moth_position) * 5.0, 1.0 - exp(-8.0 * delta))
	moth_position += moth_velocity * delta
	moth_position = moth_position.clamp(center - Vector2(105, 17), center + Vector2(105, 65))


func draw_moth() -> void:
	var p: Vector2 = moth_position.round()
	var flap: float = 2.0 + absf(sin(clock * 42.0)) * 5.0
	var angle: float = moth_velocity.angle() + PI / 2.0 if moth_velocity.length() > 4.0 else 0.0
	_art_transform(art_offset + p * 1.0, angle, Vector2.ONE * 1.0)
	poly([Vector2.ZERO, Vector2(-flap, -4), Vector2(-flap, 1), Vector2(-2, 3)], "e2bc89")
	poly([Vector2.ZERO, Vector2(flap, -4), Vector2(flap, 1), Vector2(2, 3)], "f4d6a2")
	line(Vector2(0,-3), Vector2(0,4), "85664f", 2)
	_art_transform(art_offset, 0, Vector2.ONE * 1.0)


func bottle_blocked(index: int) -> bool:
	if index < 13:
		return false
	var x: float = 125.0+float(index%13)*51.0
	return (x >= 100.0 and x <= 235.0) or (x >= 625.0 and x <= 755.0)


func bottle_center(index: int) -> Vector2:
	var row: int = index / 13
	return Vector2(117 + (index % 13) * 51 + row * 8, 158 + row * 105)


func bottle_shelf_contains(pointer: Vector2) -> bool:
	return bottle_label_count >= 0 and Rect2(68.0, 108.0, 712.0, 204.0).has_point(pointer)


func tap_numbered_bottle(pointer: Vector2, margin := 0.0) -> bool:
	if bottle_label_count < 0:
		return false
	for i in range(bottle_fall.size()):
		var center := bottle_center(i)
		if bottle_fall[i] < 0.0 and Rect2(center - Vector2(18, 36), Vector2(36, 68)).grow(margin).has_point(pointer):
			_nudge_numbered_bottle(i, 5.5 if pointer.x <= center.x else -5.5)
			return true
	return false


func brush_numbered_bottles(from: Vector2, to: Vector2, nudged: int) -> int:
	var travel := to - from
	if bottle_label_count < 0 or travel.is_zero_approx():
		return nudged
	const REACH := Vector2(27.0, 44.0)
	var strength := clampf(5.5 + travel.length() * 0.018, 5.5, 7.7)
	for i in range(bottle_fall.size()):
		var flag := 1 << i
		if bottle_fall[i] >= 0.0 or (nudged & flag) != 0:
			continue
		var center := bottle_center(i)
		var contact := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, (from - center) / REACH, (to - center) / REACH)
		if contact.length_squared() <= 1.0:
			var direction := signf(travel.x) if absf(travel.x) > 1.0 else (1.0 if contact.x <= 0.0 else -1.0)
			_nudge_numbered_bottle(i, direction * strength)
			nudged |= flag
	return nudged


func _nudge_numbered_bottle(index: int, speed: float) -> void:
	bottle_speeds[index] = speed
	bottle_lean[index] = 0.0
	bottle_wait[index] = 0.22


func update_bottles(delta: float) -> void:
	for i in range(_counter_splashes.size() - 1, -1, -1):
		var splash := _counter_splashes[i]
		splash.age += delta
		if splash.age >= splash.duration:
			_counter_splashes.remove_at(i)
	if not mouse_ready:
		previous_mouse = mouse
		mouse_ready = true
	var movement := mouse - previous_mouse
	if mouse.x < -900.0 or previous_mouse.x < -900.0:
		movement = Vector2.ZERO
	var distance := movement.length()
	var brushing := distance > 1.0 and distance < 350.0
	var dropped := 0
	var numbered_drops: Array[int] = []
	for i in range(26):
		bottle_spawn_age[i] = minf(1.0, bottle_spawn_age[i] + delta)
		if bottle_fall[i] >= 0.0:
			var previous_fall := bottle_fall[i]
			bottle_fall[i] += delta
			var floor_drop: float = BOTTLE_IMPACT_FLOOR-(190.0+float(i / 13)*105.0)
			var t_hit: float = sqrt(2.0*floor_drop/980.0)
			var t: float = bottle_fall[i]
			if t < t_hit:
				bottle_drop[i] = 490.0*t*t
				bottle_angles[i] += bottle_speeds[i]*delta
			else:
				var bounce_t: float = t-t_hit
				bottle_drop[i] = floor_drop-maxf(0.0,75.0*bounce_t-490.0*bounce_t*bounce_t)
				bottle_angles[i] = lerpf(bottle_angles[i],signf(bottle_speeds[i])*PI*0.5,1.0-exp(-9.0*delta))
				if bottle_label_count >= 0 and previous_fall < t_hit:
					var skid := clampf(bottle_angles[i] * minf(t_hit, 0.6) * 22.0, -24.0, 24.0)
					var lip := Vector2(clampf(bottle_center(i).x + skid, 114.0, 764.0), COUNTER_BACK_EDGE)
					var fall_energy := floor_drop / LOWER_SHELF_DROP
					if _numbered_falls != null:
						var sprite := (i % 13) + (4 if i >= 13 else 0)
						var push := clampf(bottle_speeds[i] / 3.0, -1.0, 1.0)
						_splash_serial += 1
						var visual_seed := _splash_serial * 96601 + i * 1319 + bottle_label_count * 8009
						var span := Vector2(COUNTER_FRONT[0].x + 15.0, COUNTER_FRONT[1].x - 15.0)
						_counter_splashes.append(BottleSplash.new(lip, sprite, fall_energy, push, visual_seed, span))
					numbered_bottle_landed.emit(i, ART_ORIGIN + lip, fall_energy)
			if bottle_fall[i] > 2.2+float(i%4)*0.23:
				bottle_fall[i] = -1.0
				bottle_drop[i] = 0.0
				bottle_angles[i] = 0.0
				bottle_speeds[i] = 0.0
				bottle_lean[i] = 0.0
				if bottle_label_count >= 0:
					bottle_labels[i] = bottle_label_count
					bottle_spawn_age[i] = 0.0
			continue
		var row: int = i / 13
		if brushing and bottle_wait[i] <= 0.0:
			var center := bottle_center(i)
			var nearest := Geometry2D.get_closest_point_to_segment(center, previous_mouse, mouse)
			if nearest.distance_to(center) < 28.0:
				var direction := signf(movement.x) if absf(movement.x)>0.5 else (1.0 if i%2==0 else -1.0)
				var brush_strength := 1.0 if bottle_label_count >= 0 else motion_strength
				bottle_speeds[i] += direction*clampf(distance*0.065,0.25,3.8)*brush_strength
				bottle_lean[i] = 0.0
				bottle_wait[i] = 0.18
		var old := bottle_angles[i]
		bottle_wait[i] = maxf(0.0,bottle_wait[i]-delta)
		bottle_speeds[i] += ((bottle_lean[i]-old)*(6.5+float(i%5)*1.2)-bottle_speeds[i]*(2.2+float(i%3)*0.35))*delta
		bottle_angles[i] = clampf(old+bottle_speeds[i]*delta,-0.9,0.9)
		if absf(old)<0.46 and absf(bottle_angles[i])>=0.46:
			var direction: int = 1 if bottle_angles[i]>0 else -1
			var neighbor := i+direction
			if bottle_label_count >= 0 or ((i%4==1 or i%7==3) and not bottle_blocked(i)):
				bottle_fall[i] = 0.0
				dropped += 1
				if bottle_label_count >= 0:
					numbered_drops.append(i)
					bottle_speeds[i] = direction * clampf(absf(bottle_speeds[i]) * 0.57, 1.4, 3.0)
				else:
					bottle_speeds[i] = direction*1.65
			elif neighbor>=row*13 and neighbor<row*13+13 and bottle_fall[neighbor]<0.0:
				bottle_speeds[neighbor] += direction*0.85
				if i%3==0:
					bottle_lean[i] = direction*0.48
					bottle_lean[neighbor] = direction*0.12
					bottle_speeds[i] *= 0.2
		if absf(bottle_lean[i])>0.3:
			var support := i+(1 if bottle_lean[i]>0 else -1)
			if support<row*13 or support>=row*13+13 or bottle_fall[support]>=0.0:
				bottle_lean[i] = 0.0
	previous_mouse = mouse
	if dropped > 0:
		bottles_dropped.emit(dropped)
	if not numbered_drops.is_empty():
		numbered_bottles_dropped.emit(numbered_drops)


func trace_letter(path: PackedVector2Array, color: Color, phase: float, length: float) -> void:
	var head: float = fposmod(clock*42.0+phase,length+125.0)
	if head-16.0 > length:
		return
	var walked: float = 0.0
	for i in range(1,path.size()):
		if walked >= head:
			break
		var d: float = path[i-1].distance_to(path[i])
		if d < 0.01:
			continue
		var lo: float = clampf((head-16.0-walked)/d,0,1)
		var hi: float = clampf((head-walked)/d,0,1)
		if hi > lo:
			var a := path[i-1].lerp(path[i],lo)
			var b := path[i-1].lerp(path[i],hi)
			paint.draw_line(a,b,Color(1,1,0.9,0.045),4)
			paint.draw_line(a,b,color.lerp(Color.WHITE,0.65),2.0)
		walked += d


func sign_word(word: String, origin: Vector2, scale: float, color: Color) -> void:
	var glyphs := {
		"D":[[[0,0],[0,20],[9,20],[15,15],[15,5],[9,0],[0,0]]],
		"I":[[[0,0],[15,0]],[[7.5,0],[7.5,20]],[[0,20],[15,20]]],
		"V":[[[0,0],[7.5,20],[15,0]]],
		"E":[[[15,0],[0,0],[0,20],[15,20]],[[0,10],[12,10]]],
		"C":[[[15,2],[11,0],[4,0],[0,5],[0,15],[4,20],[11,20],[15,18]]],
		"O":[[[4,0],[11,0],[15,4],[15,16],[11,20],[4,20],[0,16],[0,4],[4,0]]],
		"L":[[[0,0],[0,20],[15,20]]],
		"B":[[[0,20],[0,0],[10,0],[15,4],[15,7],[10,10],[0,10]],[[10,10],[15,13],[15,17],[10,20],[0,20]]],
		"R":[[[0,20],[0,0],[10,0],[15,4],[15,7],[10,10],[0,10]],[[8,10],[15,20]]]
	}
	for i in range(word.length()):
		var ch: String = word.substr(i,1)
		if not glyphs.has(ch):
			continue
		for stroke in glyphs[ch]:
			var points: Array = []
			for xy in stroke:
				var pt: Vector2 = origin+Vector2(i*21+float(xy[0])+(20.0-float(xy[1]))*0.16,float(xy[1]))*scale
				points.append(pt)
			var path := PackedVector2Array(points)
			var length := 0.0
			for j in range(1,path.size()):
				length += path[j-1].distance_to(path[j])
			neon_paths.append(path)
			_neon_lengths.append(length)
			neon_colors.append(color)
			neon_phases.append(float(-i*17))


func prepare_neon() -> void:
	if not neon_paths.is_empty():
		return
	var center := 915.0
	sign_word("DIVE",Vector2(center-40.6*2.0,90),2.0,Color("ed367d"))
	sign_word("COLD BEER",Vector2(center-93.1*1.05,144),1.05,Color("43c9c3"))


func cast_shadow(p: Vector2, width: float, offset: Vector2) -> void:
	var right := p+Vector2(width,0)
	paint.draw_polygon(PackedVector2Array([p,right,right+offset,p+offset]),PackedColorArray([Color(0.025,0.025,0.06,0.55),Color(0.025,0.025,0.06,0.55),Color(0.025,0.025,0.06,0.12),Color(0.025,0.025,0.06,0.12)]))


func clock_hand() -> void:
	_art_transform(art_offset + Vector2(755,90), 0, Vector2.ONE * 0.65)
	line(Vector2.ZERO, Vector2.UP.rotated(fposmod(clock, 60.0) * TAU / 60.0) * 11, "8c4e49", 1)
	_art_transform(art_offset)


func opener() -> void:
	var hook := Vector2(815,252)
	paint.draw_circle(hook,3,Color("8b7764"))
	_art_transform(art_offset+hook,opener_angle,Vector2.ONE)
	paint.still("bottle opener", null, _draw_bottle_opener)
	_art_transform(art_offset,0,Vector2.ONE)


func _draw_bottle_opener() -> void:
	line(Vector2.ZERO,Vector2(0,13),"74665e",2)
	paint.draw_arc(Vector2(0,19),7,0,TAU,20,Color("9a8c78"),3)
	line(Vector2(0,26),Vector2(0,43),"8b7e70",5)
	line(Vector2(-1,28),Vector2(-1,40),"b3a18a",1)
	paint.draw_arc(Vector2(0,45),5,0.2,PI*1.75,20,Color("a99a78"),3)


func tap_handles() -> void:
	const HANDLES := ["713747","426a60","9a784d"]
	for i in range(3):
		var x := 302.0 + i * 32.0
		_art_transform(art_offset+Vector2(x,310),tap_angles[i],Vector2.ONE)
		paint.still(["tap handle", i], null, _paint_tap_handle.bind(HANDLES[i]))
	_art_transform(art_offset)


func _paint_tap_handle(color: String) -> void:
	rect(-2,-13,4,14,"9b825d")
	poly([Vector2(-5,-13),Vector2(-7,-29),Vector2(7,-29),Vector2(5,-13)],color)
	rect(-4,-27,8,3,"b7a17b")


func register_drawer() -> void:
	_art_transform(art_offset + Vector2(0,-34))
	var dy: float = drawer_open*13.0
	if dy > 0.5:
		rect(649,350,85,dy,"171d23")
		for i in range(4):
			rect(654+i*19,351,14,maxf(0.0,dy-2),"4d5949")
	rect(645,350+dy,92,10,"42474a")
	rect(681,353+dy,20,3,"99876b")

	_art_transform(art_offset,0,Vector2.ONE)


func _draw_register_change() -> void:
	var tray := REGISTER_CHANGE_TRAY
	paint.draw_rect(Rect2(tray.position + Vector2(2, 3), tray.size), Color("#1d1b25"))
	paint.draw_rect(tray, Color("#43323b"))
	paint.draw_rect(tray.grow(-2), Color("#272530"))
	paint.draw_line(tray.position + Vector2(1, 1), Vector2(tray.end.x - 1, tray.position.y + 1), Color("#a18166"), 1.0)
	var pile := mini(10, ceili(float(register_change_cents) / 10.0))
	for i in range(pile):
		var c := REGISTER_CHANGE_POINT + Vector2(float(i % 4) * 8.0 - 12.0, 6.0 - floorf(i / 4.0) * 5.0)
		var metal := Color("#a76e52") if i % 3 == 0 else Color("#bfbbb5")
		_art_transform(art_offset + c, 0.0, Vector2(1.0, 0.49))
		paint.draw_circle(Vector2(0, 2), 5.7, metal.darkened(0.40), true, -1.0, true)
		paint.draw_circle(Vector2.ZERO, 5.7, metal, true, -1.0, true)
		paint.draw_arc(Vector2.ZERO, 4.5, PI, TAU, 12, metal.lightened(0.42), 1.0, true)
	_art_transform(art_offset)
	var font := ThemeDB.fallback_font
	paint.draw_string(font, tray.position + Vector2(48, 17), "%d¢ / %d¢" % [register_change_cents, MetaCollectionService.DIVE_BAR_CHANGE_TARGET],
		HORIZONTAL_ALIGNMENT_CENTER, 78.0, 15, Color("#e9cd9c"))
	var progress := minf(1.0, float(register_change_cents) / MetaCollectionService.DIVE_BAR_CHANGE_TARGET)
	paint.draw_rect(Rect2(tray.position + Vector2(49, 21), Vector2(76, 2)), Color("#584246"))
	paint.draw_rect(Rect2(tray.position + Vector2(49, 21), Vector2(76 * progress, 2)), Color("#e5b977"))


func _water_is_flat() -> bool:
	# The spring can keep settling long after both extremes round to the
	# same vertex. Keep simulating it and check the full range every draw.
	var heights := Vector2(WATER_LEVEL - water_wave, WATER_LEVEL + water_wave)
	return heights.x == heights.y


func water_dispenser(p: Vector2) -> void:
	rect(p.x-24,p.y-15,48,15,"343c42")
	poly([p+Vector2(-22,-15),p+Vector2(-25,-52),p+Vector2(-18,-64),p+Vector2(18,-64),p+Vector2(25,-52),p+Vector2(22,-15)],"304c5b")
	var draw_surface := func() -> void:
		var surface: Array = []
		for j in range(21):
			var x: float = -20.0+float(j)*2.0
			var wave: float = water_wave*sin(x*0.105+clock*5.0)
			surface.append(p+Vector2(x,WATER_LEVEL+wave))
		for j in range(surface.size()-1):
			poly([surface[j],surface[j+1],Vector2(surface[j+1].x,p.y-18),Vector2(surface[j].x,p.y-18)],"385d6b")
		for j in range(surface.size()-1):
			line(surface[j],surface[j+1],"64858b",1.5)
	if _water_is_flat():
		draw_surface.call()
	else:
		paint.live(draw_surface)
	rect(p.x-17,p.y-53,4,32,"68858b")

	rect(p.x+25,p.y+5,15,39,"293640")
	for i in range(5):
		var y: float = p.y+11.0+i*5.0
		poly([Vector2(p.x+27,y),Vector2(p.x+38,y),Vector2(p.x+36,y+12),Vector2(p.x+29,y+12)],"b5ad99")
		line(Vector2(p.x+26,y),Vector2(p.x+39,y),"ded0b6",1.5)
	rect(p.x+25,p.y+39,15,3,"657078")


func water_station() -> void:
	var p := Vector2(-50,422)
	cast_shadow(p+Vector2(-23,0),46.0,Vector2(-24,17))
	rect(p.x-23,p.y-91,46,91,"39434a")
	rect(p.x-19,p.y-87,36,83,"4b5053")
	rect(p.x-17,p.y-76,32,32,"222e39")
	rect(p.x-15,p.y-47,30,4,"69706c")
	for i in range(2):
		var tx: float = p.x-9+i*15
		rect(tx-4,p.y-79,8,5,"92565b" if i==0 else "527e96")
		rect(tx-2,p.y-74,4,9,"a2a39a")
		line(Vector2(tx,p.y-65),Vector2(tx+3,p.y-65),"c2b9a5",2)
	rect(p.x-13,p.y-48,26,3,"85857a")
	for i in range(5):
		line(p+Vector2(-11+i*5,-48),p+Vector2(-11+i*5,-45),"343c42",1)
	water_dispenser(p+Vector2(0,-91))


func arcade_road() -> void:
	var x := 1350.0
	var y := 238.0
	for i in range(3):
		var z: float = fposmod(clock*0.65+float(i)/3.0,1.0)
		rect(x+43-z*2,y+58+z*z*27,2+z*3,2+z*5,"c1aa80")


func entrance_wall(door_only := false) -> void:
	var vp := WALL_VANISHING_POINT
	var near_top := WALL_NEAR_TOP
	var near_floor := WALL_NEAR_FLOOR
	var back_top := WALL_BACK_TOP
	var back_floor := WALL_BACK_FLOOR
	var crown_bottom := back_top + Vector2(0,10)
	var crown_bevel := back_top + Vector2(0,3)
	var near_bottom := vp+(crown_bottom-vp)/WALL_DEPTH
	var near_bevel := vp+(crown_bevel-vp)/WALL_DEPTH
	var right_top := Vector2(1610,back_top.y)
	var right_bevel := Vector2(1610,crown_bevel.y)
	var right_bottom := Vector2(1610,crown_bottom.y)
	if not door_only:
		poly([near_top,back_top,back_floor,near_floor],"222131")
		poly([near_top,back_top,crown_bevel,near_bevel],"503741")
		poly([back_top,right_top,right_bevel,crown_bevel],"503741")
		poly([near_bevel,crown_bevel,crown_bottom,near_bottom],"392b37")
		poly([crown_bevel,right_bevel,right_bottom,crown_bottom],"392b37")
		line(near_bottom,crown_bottom,"281f2d",1)
		line(crown_bottom,right_bottom,"281f2d",1)
		line(near_floor,back_floor,"62423e",5)
		line(near_floor.lerp(near_top,0.29),back_floor.lerp(back_top,0.29),"503741",4)
	var door_a := _exit_door[0]
	var door_b := _exit_door[1]
	var door_c := _exit_door[2]
	var opening: float = exit_open*HOVER_OPEN
	var angle: float = opening * PI * 0.5
	var closed_scale: float = (door_c.y-vp.y)/(near_floor.y-vp.y)
	var depth_delta: float = 1.0/closed_scale-1.0
	var projected_scale: float = 1.0/(1.0+depth_delta*cos(angle))
	var transverse: Vector2 = Vector2(-95.0*sin(angle),0.0)
	var leaf_c: Vector2 = vp+(near_floor-vp+transverse)*projected_scale
	var leaf_b: Vector2 = vp+(door_a-vp+transverse)*projected_scale
	poly([door_a,door_b,door_c,near_floor],"13131e")
	if opening > 0.002:
		poly([door_a,door_b,door_c,near_floor],"597d91")
		for i in range(9):
			var u := fposmod(clock * 0.8 + float(i) * 0.137,1.0)
			var v := float(i)/9.0
			var rain_top := door_a.lerp(door_b,v).lerp(near_floor.lerp(door_c,v),u)
			line(rain_top,rain_top+Vector2(-1,8),"8eafbd",0.7)
		line(door_b,door_c,"b1d4df",maxf(0.5,opening*5.0))
	poly([door_a,leaf_b,leaf_c,near_floor],"513640")
	var center := (door_a+leaf_b+leaf_c+near_floor)*0.25
	poly([door_a.lerp(center,0.10),leaf_b.lerp(center,0.10),leaf_c.lerp(center,0.10),near_floor.lerp(center,0.10)],"322634")
	var handle := leaf_b.lerp(leaf_c,0.62).lerp(door_a.lerp(near_floor,0.62),0.12)
	var handle_end := leaf_b.lerp(leaf_c,0.70).lerp(door_a.lerp(near_floor,0.70),0.12)
	line(handle,handle_end,"b58a60",4)
	if not door_only:
		line(crown_bottom,back_floor,"222131",2)
		line(back_floor,Vector2(1610,410),"49343c",4)
		var a := near_floor+Vector2(4,4)
		var b := door_c+Vector2(4,4)
		var c := b+Vector2(105,0)
		var d := a+Vector2(118,0)
		poly([a,b,c,d],"302630")
		var mat_center := (a+b+c+d)*0.25
		poly([a.lerp(mat_center,0.12),b.lerp(mat_center,0.12),c.lerp(mat_center,0.12),d.lerp(mat_center,0.12)],"49343e")
		for i in range(1,12):
			var f := float(i)/12.0
			line(a.lerp(b,f).lerp(mat_center,0.16),d.lerp(c,f).lerp(mat_center,0.16),"40303a",1)

	if opening > 0.002:
		draw_threshold_light(near_floor, door_c, leaf_c, opening)


func draw_threshold_light(hinge: Vector2, jamb: Vector2, leaf_tip: Vector2, opening: float) -> void:
	# Anchor rays to the threshold.
	var direction := Vector2(1.0, 0.58).normalized()
	var threshold: Vector2 = hinge - jamb
	var denominator: float = threshold.cross(direction)
	if absf(denominator) < 0.001:
		return
	var aperture: float = clampf((leaf_tip-jamb).cross(direction)/denominator, 0.0, 1.0)
	aperture = lerpf(aperture, 1.0, smoothstep(0.28, 0.8, opening))
	if aperture < 0.001:
		return
	# Rain moves every pass. The beam only changes with the projected opening.
	paint.still("threshold light", [hinge, jamb, aperture], _paint_threshold_light.bind(hinge, jamb, direction, aperture))


func _paint_threshold_light(hinge: Vector2, jamb: Vector2, direction: Vector2, aperture: float) -> void:
	var gap: Vector2 = jamb.lerp(hinge, aperture)
	var reach: float = lerpf(125.0, 365.0, aperture)
	var obstacles: Array[Rect2] = [Rect2(-270, 413, 41, 9), Rect2(-219, 493, 30, 15), Rect2(-170, 493, 29, 15)]
	var count := 20
	var bands := 8
	var spread: float = lerpf(0.12, 0.34, aperture)
	var origins: Array[Vector2] = []
	var directions: Array[Vector2] = []
	var lengths: Array[float] = []
	for i in range(count+1):
		var u: float = float(i)/float(count)
		var origin: Vector2 = jamb.lerp(gap,u)
		var ray: Vector2 = direction.rotated((u-0.5)*spread*2.0)
		origins.append(origin)
		directions.append(ray)
		lengths.append(origin.distance_to(threshold_ray_end(origin,ray,reach,obstacles)))
	for i in range(count):
		var limit := minf(lengths[i], lengths[i+1])
		var u0 := float(i)/float(count)
		var u1 := float(i+1)/float(count)
		var left := origins[i]
		var right := origins[i+1]
		var left_color := door_beam_color(u0, 0.0, aperture)
		var right_color := door_beam_color(u1, 0.0, aperture)
		var start := 0.0
		for j in range(1, bands+1):
			var end := minf(reach*float(j)/float(bands), limit)
			if end - start < 0.01:
				break
			# Adjacent bands share both corners of the lit edge.
			var far_left := origins[i]+directions[i]*end
			var far_right := origins[i+1]+directions[i+1]*end
			var far_left_color := door_beam_color(u0, end/reach, aperture)
			var far_right_color := door_beam_color(u1, end/reach, aperture)
			paint.draw_polygon(PackedVector2Array([left, right, far_right, far_left]),
				PackedColorArray([left_color, right_color, far_right_color, far_left_color]))
			start = end
			left = far_left
			right = far_right
			left_color = far_left_color
			right_color = far_right_color


func door_beam_color(u: float, t: float, aperture: float) -> Color:
	var feather: float = lerpf(0.001,0.32,smoothstep(0.0,0.65,t))
	var edge: float = lerpf(1.0, smoothstep(0.0,feather,minf(u,1.0-u)), smoothstep(0.0,0.12,t))
	var falloff: float = 1.0-smoothstep(0.05,1.0,t)
	return Color(0.48,0.76,0.90,0.30*lerpf(0.45,1.0,aperture)*edge*falloff)


func threshold_ray_end(origin: Vector2, direction: Vector2, reach: float, obstacles: Array[Rect2]) -> Vector2:
	var endpoint: Vector2 = origin + direction * reach
	var distance: float = reach
	for obstacle in obstacles:
		if obstacle.has_point(origin):
			return origin
		var corners := PackedVector2Array([obstacle.position, Vector2(obstacle.end.x, obstacle.position.y), obstacle.end, Vector2(obstacle.position.x, obstacle.end.y)])
		for i in range(4):
			var hit: Variant = Geometry2D.segment_intersects_segment(origin, endpoint, corners[i], corners[(i+1)%4])
			if hit != null:
				var hit_point: Vector2 = hit
				distance = minf(distance, origin.distance_to(hit_point))
	return origin + direction * distance


static func exit_door_bounds() -> Rect2:
	var bounds := Rect2(_exit_door[0], Vector2.ZERO)
	for point in _exit_door:
		bounds = bounds.expand(point)
	return bounds


func is_exit_door(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, _exit_door)


func _draw_entrance_props() -> void:
	broken_beer_bottle()
	entrance_atm()


func entrance_atm() -> void:
	var p := Vector2(-270,419)
	var d := Vector2(12,-3)
	var shape := [Vector2(0,0),Vector2(0,-132),Vector2(21,-132),Vector2(25,-94),Vector2(37,-76),Vector2(37,-66),Vector2(29,-66),Vector2(29,0)]
	poly([p,p+Vector2(29,0),p+Vector2(29,0)+d,p+d],"191923")
	for i in range(1,7):
		var a: Vector2 = p+shape[i]
		var b: Vector2 = p+shape[i+1]
		poly([a,b,b+d,a+d],"62545a" if i==1 else ("4b505a" if i==2 else "343440"))
	var side: Array = []
	for v in shape:
		side.append(p+v)
	poly(side,"45414b")
	var a := p+Vector2(21,-132)
	var b := p+Vector2(25,-94)
	poly([a.lerp(b,0.24)+d*0.12,a.lerp(b,0.24)+d*0.88,a.lerp(b,0.88)+d*0.88,a.lerp(b,0.88)+d*0.12],"202b37")
	poly([a.lerp(b,0.32)+d*0.20,a.lerp(b,0.32)+d*0.80,a.lerp(b,0.80)+d*0.80,a.lerp(b,0.80)+d*0.20],"527d83")
	for i in range(3):
		for j in range(3):
			var k := p+Vector2(25,-94)+d*(0.22+i*0.22)+Vector2(12,18)*(0.2+j*0.23)
			poly([k,k+d*0.12,k+d*0.12+Vector2(2,3),k+Vector2(2,3)],"b3a18a")
	line(p+Vector2(29,-51)+d*0.2,p+Vector2(29,-51)+d*0.8,"141c28",3)
	label_at("ATM",p+Vector2(2,-113),9,"a9c5c0")
	for i in range(3):
		line(p+Vector2(5,-25+i*5),p+Vector2(20,-25+i*5),"302e39",2)


func ceiling_fan() -> void:
	var hub := Vector2(430,82)
	line(Vector2(430,0),hub,"6b4b42",6)
	# Turn the blades together in their own plane before foreshortening.
	var plane := Transform2D(0.0, Vector2(1,0.28), 0.0, art_offset+hub)
	paint.draw_set_transform_matrix(paint_transform * plane * Transform2D(clock*2.6,Vector2.ZERO))
	paint.still("fan blades", null, _paint_fan_blades)
	_art_transform(art_offset)
	paint.draw_circle(hub,12,Color("493139"))
	paint.draw_circle(hub+Vector2(0,5),8,Color("a47a50"))


func _paint_fan_blades() -> void:
	var blade := PackedVector2Array([Vector2(9,-4),Vector2(83,-10),Vector2(99,-3),Vector2(92,9),Vector2(12,6)])
	for i in range(4):
		paint.draw_colored_polygon(Transform2D(float(i)*PI*0.5,Vector2.ZERO) * blade,Color("654039"))


func broken_beer_bottle() -> void:
	var p := Vector2(-105,584)
	poly([p+Vector2(-18,3),p+Vector2(15,-4),p+Vector2(25,5),p+Vector2(-9,12)],"211c29")
	poly([p+Vector2(-15,-3),p+Vector2(2,-10),p+Vector2(10,-8),p+Vector2(14,-5),p+Vector2(21,-7),p+Vector2(19,-2),p+Vector2(23,0),p+Vector2(13,3),p+Vector2(8,7),p+Vector2(-10,11)],"35594b")
	poly([p+Vector2(-9,-5),p+Vector2(0,-8),p+Vector2(5,5),p+Vector2(-4,8)],"a18b64")
	line(p+Vector2(-13,-2),p+Vector2(-9,6),"62816a",2)
	line(p+Vector2(12,-4),p+Vector2(19,-6),"819779",1)
	for offset in [Vector2(28,3),Vector2(35,-4),Vector2(20,12),Vector2(39,9)]:
		var q: Vector2 = p+offset
		poly([q,q+Vector2(5,-2),q+Vector2(3,3)],"537460")
		line(q,q+Vector2(5,-2),"87977a",1)
