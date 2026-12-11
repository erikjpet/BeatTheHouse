extends Control
## Luke's Dive Bar illustration, fitted beneath the game's room objects.
## The fixed architecture uses retained draw commands.

const ART_SIZE := Vector2(1935, 720)
const ART_ORIGIN := Vector2(325, 0)
const NO_POINTER := Vector2(-1000, -1000)
const HOVER_OPEN := 12.0 / 90.0

# Successive planes in the illustration, from the back wall to the near table.
enum FurnitureDepth { BACK, COUNTER, POOL, CARDS }
const CARD_OFFSET := Vector2(105, 0)
const COUNTER_FRONT := [Vector2(67,356), Vector2(824,356), Vector2(845,385), Vector2(845,401), Vector2(835,401), Vector2(835,501), Vector2(58,501), Vector2(58,401), Vector2(48,401), Vector2(48,385)]
const POOL_FRONT := [Vector2(955,368), Vector2(1275,368), Vector2(1290,446), Vector2(1290,475), Vector2(940,475), Vector2(940,446)]
const CARD_FRONT := [Vector2(950,508), Vector2(1180,508), Vector2(1210,535), Vector2(1210,566), Vector2(1188,584), Vector2(942,584), Vector2(920,566), Vector2(920,535)]

var paint_transform := Transform2D.IDENTITY
var moving_art := Node2D.new()
var paint: CanvasItem
var art_offset := ART_ORIGIN
var previous_mouse := NO_POINTER
var mouse_ready := false
var exit_open := 0.0
var motion_strength := 1.0

var water_wave: float = 0.0
var water_velocity: float = 0.0
var water_inside: bool = false
var bottle_angles: Array[float] = []
var bottle_speeds: Array[float] = []
var bottle_fall: Array[float] = []
var bottle_drop: Array[float] = []
var bottle_lean: Array[float] = []
var bottle_wait: Array[float] = []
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
var balls: Array[Vector2] = [Vector2(1065,400),Vector2(1105,416),Vector2(1125,394),Vector2(1145,422),Vector2(1185,407)]
var velocities: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var ball_inside: Array[bool] = [false,false,false,false,false]
const POOL_POCKETS = [Vector2(970,382),Vector2(1260,382),Vector2(958,432),Vector2(1272,432),Vector2(1115,382),Vector2(1115,432)]
const POOL_START = [Vector2(1065,400),Vector2(1105,416),Vector2(1125,394),Vector2(1145,422),Vector2(1185,407)]
var pool_sink: Array[float] = [-1,-1,-1,-1,-1]
var pool_target: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var pool_drop: float = -1.0
var pool_reset_wait: float = 0.0
var moth_position := Vector2(1110, 275)
var moth_velocity := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(moving_art)
	moving_art.draw.connect(_draw_moving_art)
	for index in range(26):
		bottle_angles.append(0.0)
		bottle_speeds.append(0.0)
		bottle_wait.append(0.0)
		bottle_fall.append(-1.0)
		bottle_drop.append(0.0)
		bottle_lean.append(0.0)


func fit_room(room_rect: Rect2) -> void:
	position = room_rect.position
	size = ART_SIZE
	scale = room_rect.size / ART_SIZE


func advance(delta: float, local_pointer: Vector2, camera_moving: bool) -> void:
	var art_pointer := (local_pointer - position) / scale
	mouse = art_pointer - ART_ORIGIN if Rect2(Vector2.ZERO, ART_SIZE).has_point(art_pointer) else NO_POINTER
	# Hover follows the moving room. Keep camera motion out of the prop physics.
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
	# Cosmetic register interaction: hover or sweep through, then auto-close.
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
	# Test the swipe against the moving shade in its local coordinates.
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
			# Positive rotation moves a downward hanging arm to the left.
			lamp_velocity = clampf(lamp_velocity-local_swipe.x*0.012*motion_strength,-2.8,2.8)
	stool_mouse = mouse
	lamp_velocity += (-lamp_angle*15.0-lamp_velocity*3.5)*delta
	lamp_angle = clampf(lamp_angle+lamp_velocity*delta,-0.38,0.38)
	if absf(lamp_angle) >= 0.38 and lamp_angle*lamp_velocity > 0.0:
		lamp_velocity = 0.0
	update_pool(delta, swipe)
	update_moth(delta)
	var opener_near: bool = mouse.distance_to(Vector2(815,278)) < 22.0
	if opener_near and not opener_inside:
		opener_speed += clampf(swipe.x * 0.12,-5.0,5.0)
	opener_inside = opener_near
	opener_speed += (-opener_angle*19.0-opener_speed*3.0)*delta
	opener_angle += opener_speed*delta


func _draw() -> void:
	paint = self
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(ART_ORIGIN)
	rect(-325,0,1935,720,"11172b")
	# Wall panels and ceiling
	rect(-325,0,1935,65,"171827")
	# Subtle ceiling boards, converging toward the same room center.
	for y in [8,26,42,55]:
		line(Vector2(-325,y),Vector2(1610,y),"101321",2)
	for x in range(-500,2000,240):
		line(Vector2(x,0),depth_point(Vector2(x,0),0.27),"20202e",1)
	rect(-325,64,1935,351,"101b30")
	for i in range(-3,20):
		rect(i*112,65,2,350,"20283b")
	rect(-325,310,1935,105,"131b29")
	rect(-325,310,1935,5,"493344")
	wood_floor()
	mood_pool(Vector2(420,545),Vector2(390,100),Color(0.75,0.34,0.19,0.23))
	mood_pool(Vector2(1110,535),Vector2(220,100),Color(0.94,0.58,0.24,0.30))
	mood_pool(Vector2(915,440),Vector2(155,42),Color(0.68,0.15,0.38,0.18))
	mood_pool(Vector2(1450,450),Vector2(185,65),Color(0.85,0.46,0.22,0.18))
	directional_shadows()
	_art_transform(art_offset+Vector2(175,0),0,Vector2.ONE)
	# Restroom entrance with its own label.
	rect(1300,151,110,264,"382a37")
	rect(1307,158,96,257,"242333")
	rect(1313,164,84,245,"292737")
	paint.draw_circle(Vector2(1320,310),4,Color("92785e"))
	rect(1315,195,80,44,"51404a")
	rect(1318,198,74,38,"9c8b72")
	paint.draw_circle(Vector2(1355,210),6,Color("4e4145"))
	paint.draw_arc(Vector2(1355,210),4,0,PI,16,Color("d8c3a0"),1.5)
	var restroom_text := "RESTROOMS"
	var text_width := ThemeDB.fallback_font.get_string_size(restroom_text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	label_at(restroom_text,Vector2(1355-text_width*0.5,229),10,"40343e")
	_art_transform(art_offset,0,Vector2.ONE)
	# Back bar cabinetry
	rect(65,95,735,235,"111827")
	rect(78,106,709,210,"493641")
	rect(86,114,693,194,"171e34")
	for y in [190,295]:
		rect(88,y,689,8,"795345")
		rect(88,y+8,689,4,"4c344b")
		rect(90,y-3,685,3,"a16c50")
	road_sign()


func _draw_moving_art() -> void:
	paint = moving_art
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	entrance_wall()
	floor_crack()
	broken_beer_bottle()
	games_ceiling()
	arcade_racer()
	for index in range(13):
		var bottle_x := 105.0 + index * 51.0
		if bottle_fall[index] < 0.0:
			bottle(bottle_x, 190, index, index)
		if bottle_fall[index + 13] < 0.0:
			bottle(bottle_x + 8, 295, index + 4, index + 13)
	wall_memorabilia()
	back_counter()
	for index in range(26):
		if bottle_fall[index] >= 0.0:
			@warning_ignore("integer_division")
			var row := index / 13
			bottle(105.0 + (index % 13) * 51.0 + row * 8.0, 190.0 + row * 105.0, (index % 13) + row * 4, index)
	entrance_atm()
	water_station()
	decorative_signs()
	dartboard(Vector2(1280, 220))
	pub_high_top(Vector2(1500, 495), 0.76)
	ceiling_fan()


func draw_furniture(room: CanvasItem, plane: int) -> void:
	paint = room
	paint_transform = get_transform()
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	match plane:
		FurnitureDepth.COUNTER:
			bar_return()
			bar_support()
			counter_face()
			counter_props()
			trash_can()
			for index in range(6):
				stool(Vector2(175 + index * 110, 455), stool_motion[index])
		FurnitureDepth.POOL:
			pool_table()
			lamp_beam()
			lamp()
			draw_moth()
		FurnitureDepth.CARDS:
			pub_high_top(Vector2(1460, 650), 0.91)
			art_offset += CARD_OFFSET
			_art_transform(art_offset)
			card_table()


func _art_transform(origin: Vector2, angle := 0.0, axes := Vector2.ONE) -> void:
	paint.draw_set_transform_matrix(paint_transform * Transform2D(angle, axes, 0.0, origin))


# A slot's Behind/Front override wins. A standard object's feet decide its
# floor depth, while a supported prop rests above its own playing surface.
static func object_plane(foot_y: float, layer: int, tabletop: String) -> FurnitureDepth:
	if layer < 0:
		return FurnitureDepth.BACK
	if layer > 0 or tabletop == "bar_card_table" or foot_y >= 680.0:
		return FurnitureDepth.CARDS
	if tabletop == "pool_table" or foot_y >= 543.0:
		return FurnitureDepth.POOL
	if tabletop == "bar_counter" or foot_y >= 501.0:
		return FurnitureDepth.COUNTER
	return FurnitureDepth.BACK


# Transparent spaces between table legs leave the object behind reachable.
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



func counter_face() -> void:
	poly([depth_point(Vector2(48, 385), 0.20), depth_point(Vector2(845, 385), 0.20), Vector2(845, 385), Vector2(48, 385)], "70463f")
	rect(48, 385, 797, 16, "95684f")
	line(depth_point(Vector2(125, 385), 0.20), depth_point(Vector2(845, 385), 0.20), "98634d")
	line(Vector2(50, 386), Vector2(843, 386), "b17b58")
	rect(58,401,777,100,"48253e")
	for i in range(7):
		rect(70+i*108,411,99,72,"492c3d")
		rect(74+i*108,415,91,64,"3c2635")
	rect(58,488,777,9,"74523f")


func rect(x:float,y:float,w:float,h:float,c:String) -> void:
	paint.draw_rect(Rect2(x,y,w,h),Color(c))


func poly(points: Array, c: String) -> void:
	paint.draw_colored_polygon(PackedVector2Array(points),Color(c))


func line(a:Vector2,b:Vector2,c:String,w:float=1.0) -> void:
	paint.draw_line(a,b,Color(c),w)


func label_at(s:String,p:Vector2,size:int,c:String) -> void:
	paint.draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))


func bottle(x:float,y:float,i:int,index:int) -> void:
	var colors: Array[String] = ["a64b69","367e79","b47b47","69568f","547e53"]
	var h: float = 43+float(i%4)*8
	var w: float = 19+float(i%3)*4
	var p: Vector2 = Vector2(x+w/2,y-h/2)
	var pivot := Vector2(x+w/2,y)
	if bottle_fall[index] >= 0.0:
		pivot += Vector2(clampf(bottle_angles[index]*minf(bottle_fall[index],0.6)*22.0,-24.0,24.0),bottle_drop[index])
	_art_transform(art_offset+pivot,bottle_angles[index],Vector2.ONE)
	x = -w/2
	y = 0
	rect(x+5,y-h-15,w-10,18,"c4a16d")
	rect(x+4,y-h-17,w-8,5,"e4bb82")
	poly([Vector2(x+5,y-h),Vector2(x,y-h+9),Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y-h+9),Vector2(x+w-5,y-h)],colors[i%5])
	var reflection := Color("c5a5a0").lerp(Color("fff5df"), clampf(1.0-mouse.distance_to(p)/35.0,0.0,1.0))
	paint.draw_rect(Rect2(x+3,y-h+12,3,h-16),reflection)
	rect(x+4,y-25,w-8,16,"d9bb94")
	rect(x+6,y-21,w-12,2,"685568")
	_art_transform(art_offset,0,Vector2.ONE)


func stool(p:Vector2,shift:float) -> void:
	_art_transform(art_offset+p,0,Vector2.ONE)
	_art_transform(art_offset+p,0,Vector2.ONE)
	poly([Vector2(-25,82),Vector2(25,82),Vector2(34,91),Vector2(-34,91)],"101321")
	rect(-5,5,10,79,"96746b")
	rect(-2,8,3,70,"e3b28c")
	line(Vector2(-22,53),Vector2(22,53),"b28b73",5)
	# Round swivel seat with rotating upholstery seams and highlights.
	_art_transform(art_offset+(p+Vector2(0,8)),0,Vector2(1.0,1.0*0.36))
	for layer in range(12,0,-2):
		paint.draw_circle(Vector2(0,float(layer)*2.2),41,Color("48283d").lerp(Color("87495f"),1.0-float(layer)/14.0))
	paint.draw_circle(Vector2.ZERO,41,Color("773b58"))
	paint.draw_circle(Vector2(0,-8),39,Color("794054"))
	paint.draw_arc(Vector2(0,-8),38,PI,TAU,40,Color("9c596c"),2)
	paint.draw_arc(Vector2(0,-8),35,0,TAU,48,Color("a56a76"),2)
	for k in range(4):
		var a := shift+k*TAU/4.0
		paint.draw_line(Vector2(0,-8)+Vector2.from_angle(a)*8,Vector2(0,-8)+Vector2.from_angle(a)*32,Color("83445e"),2)
	paint.draw_circle(Vector2(0,-8)+Vector2.from_angle(shift)*24,4,Color("f1b3ae"))
	_art_transform(art_offset,0,Vector2.ONE)


func update_pool(delta: float, swipe: Vector2) -> void:
	if pool_drop >= 0.0:
		pool_drop += delta
		if pool_drop >= 1.25:
			pool_drop = -1.0
		return
	var all_sunk := true
	for i in range(balls.size()):
		if pool_sink[i] >= 0.0:
			pool_sink[i] = minf(1.0,pool_sink[i]+delta*4.0)
			balls[i] = balls[i].lerp(pool_target[i],1.0-exp(-18.0*delta))
			if pool_sink[i] < 1.0:
				all_sunk = false
			continue
		all_sunk = false
		var nearest := Geometry2D.get_closest_point_to_segment(balls[i],mouse-swipe,mouse) if swipe.length_squared()>0.01 else mouse
		var near := nearest.distance_to(balls[i]) < 12.0
		if near and swipe.length_squared()>0.1:
			velocities[i] += swipe.limit_length(35.0)*8.0*motion_strength
		ball_inside[i] = near
		velocities[i] = velocities[i].limit_length(240.0)
	for step in range(4):
		var dt := delta/4.0
		for i in range(balls.size()):
			if pool_sink[i]>=0.0:
				continue
			balls[i] += velocities[i]*dt
			velocities[i] *= exp(-1.9*dt)
			for pocket in POOL_POCKETS:
				if balls[i].distance_to(pocket)<17.0:
					pool_sink[i]=0.0
					pool_target[i]=pocket
					velocities[i]=Vector2.ZERO
					break
			if pool_sink[i]>=0.0:
				continue
			var left := lerpf(975.0,965.0,clampf((balls[i].y-388.0)/40.0,0.0,1.0))+5.0
			var right := 2230.0-left
			if balls[i].x<left or balls[i].x>right:
				balls[i].x=clampf(balls[i].x,left,right)
				velocities[i].x *= -0.78
			if balls[i].y<393.0 or balls[i].y>423.0:
				balls[i].y=clampf(balls[i].y,393.0,423.0)
				velocities[i].y *= -0.78
		for i in range(balls.size()):
			if pool_sink[i]>=0.0:
				continue
			for j in range(i+1,balls.size()):
				if pool_sink[j]>=0.0:
					continue
				var diff := balls[j]-balls[i]
				var dist := diff.length()
				if dist<10.0:
					var normal := diff/dist if dist>0.001 else Vector2.RIGHT
					balls[i]-=normal*(10.0-dist)*0.5
					balls[j]+=normal*(10.0-dist)*0.5
					var closing := (velocities[i]-velocities[j]).dot(normal)
					if closing>0.0:
						velocities[i]-=normal*closing*0.94
						velocities[j]+=normal*closing*0.94
	if all_sunk:
		pool_reset_wait += delta
		if pool_reset_wait>0.65:
			pool_reset_wait=0.0
			pool_drop=0.0
			for i in range(balls.size()):
				balls[i]=POOL_START[i]
				pool_sink[i]=-1.0
				velocities[i]=Vector2.ZERO
				ball_inside[i]=false


func pool_table() -> void:
	# Symmetrical projection, with continuous cabinet and cushion rails.
	for p in [Vector2(965,430),Vector2(1245,430),Vector2(950,473),Vector2(1260,473)]:
		var h: float = 503.0-p.y if p.y < 450.0 else 543.0-p.y
		poly([p,p+Vector2(20,0),p+Vector2(15,h),p+Vector2(5,h)],"392b3b")
		line(p+Vector2(3,0),p+Vector2(7,h),"59404a",3)
	poly([Vector2(940,446),Vector2(1290,446),Vector2(1290,475),Vector2(940,475)],"4b2b40")
	rect(951,454,328,5,"694151")
	rect(954,468,322,5,"352333")
	poly([Vector2(955,368),Vector2(1275,368),Vector2(1290,446),Vector2(940,446)],"79505a")
	poly([Vector2(970,382),Vector2(1260,382),Vector2(1272,432),Vector2(958,432)],"173d3b")
	poly([Vector2(975,388),Vector2(1255,388),Vector2(1265,428),Vector2(965,428)],"205c52")
	line(Vector2(962,372),Vector2(1268,372),"a07070",2)
	line(Vector2(946,442),Vector2(1284,442),"a07070",2)
	for p in [Vector2(970,382),Vector2(1260,382),Vector2(958,432),Vector2(1272,432),Vector2(1115,382),Vector2(1115,432)]:
		_art_transform(art_offset+p,0,Vector2(1.0,1.0*0.7))
		paint.draw_circle(Vector2.ZERO,9,Color("50343f"))
		paint.draw_circle(Vector2.ZERO,6.5,Color("101a24"))
		_art_transform(art_offset,0,Vector2.ONE)
	var cols: Array[String] = ["fff0d4","d9a43c","b74767","4766a4","d77b44"]
	for i in range(balls.size()):
		if pool_sink[i]>=1.0:
			continue
		var height := 0.0
		var radius := 5.0
		if pool_drop>=0.0:
			var t := pool_drop-float(i)*0.12
			if t<0.0:
				continue
			if t<0.42:
				height=65.0*(1.0-pow(t/0.42,2.0))
			else:
				var bounce := t-0.42
				height=absf(sin(bounce*22.0))*8.0*exp(-bounce*10.0)
		if pool_sink[i]>=0.0:
			radius *= 1.0-pool_sink[i]
		var pos := balls[i]-Vector2(0,height)
		if pool_sink[i]<0.0:
			paint.draw_circle(balls[i]+Vector2(2,3),6,Color(0.05,0.20,0.19,lerpf(0.65,0.15,clampf(height/65.0,0.0,1.0))))
		paint.draw_circle(pos,radius,Color(cols[i]))
		paint.draw_circle(pos+Vector2(-2,-2)*(radius/5.0),radius*0.3,Color("fff0d4"))


func lamp_beam() -> void:
	var angle: float = lamp_angle+sin(clock*1.1)*0.004*motion_strength
	var end := Vector2(1110,65)+Vector2(0,170).rotated(angle)
	# Nested feathered trapezoids: no light above the shade.
	for i in range(12):
		var t: float = float(i)/11.0
		var top: float = lerpf(105.0,62.0,t)
		var bottom: float = lerpf(177.0,90.0,t)
		var depth: float = lerpf(235.0,185.0,t)
		var points := PackedVector2Array()
		for p in [Vector2(-top,16),Vector2(top,16),Vector2(bottom,depth),Vector2(-bottom,depth)]:
			points.append(end+p.rotated(angle))
		# Fade along the beam as well as across its edges.
		paint.draw_polygon(points,PackedColorArray([Color(1.0,0.73,0.39,0.024),Color(1.0,0.73,0.39,0.024),Color(1.0,0.73,0.39,0.0),Color(1.0,0.73,0.39,0.0)]))


func lamp() -> void:
	var pivot: Vector2 = Vector2(1110,65)
	var angle: float = lamp_angle+sin(clock*1.1)*0.004*motion_strength
	var end: Vector2 = pivot+Vector2(0,170).rotated(angle)
	line(pivot,end,"a6a1a1",3)

	_art_transform(art_offset+end,angle,Vector2.ONE)
	poly([Vector2(-85,-18),Vector2(85,-18),Vector2(110,10),Vector2(-110,10)],"a47a45")
	rect(-110,10,220,6,"ffe2a0")
	_art_transform(art_offset,0,Vector2.ONE)


func dartboard(p:Vector2) -> void:
	paint.draw_circle(p,39,Color("0e1525"))
	paint.draw_circle(p,34,Color("b78d62"))
	for i in range(20):
		var a:float = i*TAU/20.0
		var b:float = (i+1)*TAU/20.0
		poly([p,p+Vector2.from_angle(a)*30,p+Vector2.from_angle(b)*30],"263d40" if i%2==0 else "c5aa85")
	paint.draw_arc(p,22,0,TAU,48,Color("a84661"),3)
	paint.draw_circle(p,8,Color("477b66"))
	paint.draw_circle(p,4,Color("ce5268"))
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
	# Lower shelf bottles whose fall path intersects glass stacks or register.
	if index < 13:
		return false
	var x: float = 125.0+float(index%13)*51.0
	return (x >= 100.0 and x <= 235.0) or (x >= 625.0 and x <= 755.0)


func update_bottles(delta: float) -> void:
	if not mouse_ready:
		previous_mouse = mouse
		mouse_ready = true
	var movement := mouse - previous_mouse
	if mouse.x < -900.0 or previous_mouse.x < -900.0:
		movement = Vector2.ZERO
	for i in range(26):
		if bottle_fall[i] >= 0.0:
			bottle_fall[i] += delta
			var floor_drop: float = 456.0-(190.0+float(i / 13)*105.0)
			var t_hit: float = sqrt(2.0*floor_drop/980.0)
			var t: float = bottle_fall[i]
			if t < t_hit:
				bottle_drop[i] = 490.0*t*t
				bottle_angles[i] += bottle_speeds[i]*delta
			else:
				var bounce_t: float = t-t_hit
				bottle_drop[i] = floor_drop-maxf(0.0,75.0*bounce_t-490.0*bounce_t*bounce_t)
				bottle_angles[i] = lerpf(bottle_angles[i],signf(bottle_speeds[i])*PI*0.5,1.0-exp(-9.0*delta))
			if bottle_fall[i] > 2.2+float(i%4)*0.23:
				bottle_fall[i] = -1.0
				bottle_drop[i] = 0.0
				bottle_angles[i] = 0.0
				bottle_speeds[i] = 0.0
				bottle_lean[i] = 0.0
			continue
		var row: int = i / 13
		var center := Vector2(117+(i%13)*51+row*8,158+row*105)
		var nearest := Geometry2D.get_closest_point_to_segment(center,previous_mouse,mouse) if movement.length_squared()>0.01 else mouse
		if movement.length()>1.0 and movement.length()<350.0 and nearest.distance_to(center)<28.0 and bottle_wait[i]<=0.0:
			var direction := signf(movement.x) if absf(movement.x)>0.5 else (1.0 if i%2==0 else -1.0)
			bottle_speeds[i] += direction*clampf(movement.length()*0.065,0.25,3.8)*motion_strength
			bottle_lean[i] = 0.0
			bottle_wait[i] = 0.18
		var old := bottle_angles[i]
		bottle_wait[i] = maxf(0.0,bottle_wait[i]-delta)
		bottle_speeds[i] += ((bottle_lean[i]-old)*(6.5+float(i%5)*1.2)-bottle_speeds[i]*(2.2+float(i%3)*0.35))*delta
		bottle_angles[i] = clampf(old+bottle_speeds[i]*delta,-0.9,0.9)
		if absf(old)<0.46 and absf(bottle_angles[i])>=0.46:
			var direction: int = 1 if bottle_angles[i]>0 else -1
			var neighbor := i+direction
			if (i%4==1 or i%7==3) and not bottle_blocked(i):
				bottle_fall[i] = 0.0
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


func tube(points: Array, color: Color) -> void:
	var path := PackedVector2Array(points)
	for width in [18.0, 12.0, 7.0]:
		var halo := color
		halo.a = 0.09
		paint.draw_polyline(path, halo, width)
	paint.draw_polyline(path, color, 4.0)
	paint.draw_polyline(path, color.lerp(Color.WHITE,0.45), 1.8)
	# Round joins and end caps prevent gaps at low resolution.
	for point in path:
		paint.draw_circle(point,2.0,color)
		paint.draw_circle(point,0.9,color.lerp(Color.WHITE,0.45))


func wood_floor() -> void:
	# Project a regular staggered plank grid onto the floor plane.
	rect(-325,410,1935,310,"211923")
	var shades := ["302129","33232a","35252b","312229","34242a"]
	for r in range(16):
		var t0: float = float(r)/16.0
		var t1: float = float(r+1)/16.0
		var y0: float = 410.0+310.0*(0.55*t0+0.45*t0*t0)
		var y1: float = 410.0+310.0*(0.55*t1+0.45*t1*t1)
		var w0: float = lerpf(86.0,150.0,t0)
		var w1: float = lerpf(86.0,150.0,t1)
		for j in range(-13,25):
			var k: float = float(j)+float(r%2)*0.5
			var a := Vector2(640.0+k*w0,y0)
			var b := Vector2(640.0+(k+1.0)*w0-1.0,y0)
			var c := Vector2(640.0+(k+1.0)*w1-1.0,y1-1.0)
			var d := Vector2(640.0+k*w1,y1-1.0)
			if maxf(b.x, c.x) < -327.0 or minf(a.x, d.x) > 1612.0:
				continue
			poly([a,b,c,d],shades[posmod(j*7+r*3,5)])
			line(a,b,"402c30",1.0)
			var left := a.lerp(d,0.55)
			var right := b.lerp(c,0.55)
			line(left.lerp(right,0.18),left.lerp(right,0.78),"2c2028",1.0)


func trace_letter(points: Array, color: Color, phase: float) -> void:
	var path := PackedVector2Array(points)
	tube(points,color)
	var length: float = 0.0
	for i in range(1,path.size()):
		length += path[i-1].distance_to(path[i])
	var head: float = fposmod(clock*42.0+phase,length+125.0)
	var walked: float = 0.0
	for i in range(1,path.size()):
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
			trace_letter(points,color,float(-i*17))


func decorative_signs() -> void:
	var center: float = 915.0
	mood_pool(Vector2(center,117),Vector2(150,40),Color(0.82,0.10,0.35,0.22))
	mood_pool(Vector2(center,162),Vector2(145,45),Color(0.10,0.75,0.72,0.16))
	sign_word("DIVE",Vector2(center-40.6*2.0,90),2.0,Color("ed367d"))
	sign_word("COLD BEER",Vector2(center-93.1*1.05,144),1.05,Color("43c9c3"))


func directional_shadows() -> void:
	cast_shadow(Vector2(58,497),777.0,Vector2(-65,40))
	for i in range(6):
		cast_shadow(Vector2(175+i*110-34,546),68.0,Vector2(-43,35))
	for p in [Vector2(965,503),Vector2(1245,503),Vector2(950,543),Vector2(1260,543)]:
		cast_shadow(p,20.0,Vector2(-55,38))


func cast_shadow(p: Vector2, width: float, offset: Vector2) -> void:
	var right := p+Vector2(width,0)
	paint.draw_polygon(PackedVector2Array([p,right,right+offset,p+offset]),PackedColorArray([Color(0.025,0.025,0.06,0.55),Color(0.025,0.025,0.06,0.55),Color(0.025,0.025,0.06,0.12),Color(0.025,0.025,0.06,0.12)]))


func plate(p: Vector2, _angle: float, state: String, number: String, base: String, ink: String) -> void:
	_art_transform(art_offset+p,0.0,Vector2(1.0,1.0*0.65))
	rect(-2,3,98,33,"090e1a")
	rect(0,0,96,30,base)
	paint.draw_rect(Rect2(2,2,92,26),Color(ink),false,1.5)
	label_at(state,Vector2(8,10),8,ink)
	label_at(number,Vector2(13,24),14,ink)
	for x in [5,90]:
		paint.draw_circle(Vector2(x,5),1.5,Color("34303b"))
	_art_transform(art_offset,0,Vector2.ONE)


func wall_memorabilia() -> void:
	# Narrow strip above the back bar; leave the neon and dartboard clear.
	plate(Vector2(96,79),-0.035,"FLORIDA","SUN 82","817c65","354e49")
	plate(Vector2(206,79),0.025,"NEVADA","777 NGT","626c80","b0a58a")
	plate(Vector2(316,79),-0.025,"CALIFORNIA","PAC 64","8b806d","59414b")
	# Small framed coastal postcard. Fit the narrow strip below the crown.
	_art_transform(art_offset+Vector2(0,79.0-66.0*0.65),0,Vector2(1.0,1.0*0.65))
	rect(438,66,82,29,"30232c")
	rect(442,69,74,23,"5b6879")
	rect(442,80,74,12,"355d63")
	paint.draw_circle(Vector2(499,77),5,Color("b58a69"))
	poly([Vector2(442,92),Vector2(442,84),Vector2(470,82),Vector2(487,92)],"87745e")
	line(Vector2(455,88),Vector2(459,72),"283b3b",2)
	for end in [Vector2(449,73),Vector2(451,68),Vector2(469,71),Vector2(467,77)]:
		line(Vector2(459,72),end,"283b3b",2)
	# A small enamel beer advertisement.
	rect(539,66,102,29,"352832")
	rect(542,69,96,23,"76534b")
	label_at("ICE COLD",Vector2(549,84),12,"b5a28a")
	_art_transform(art_offset,0,Vector2.ONE)
	# Working clock, kept clear of the bottle shelves.
	_art_transform(art_offset+Vector2(755,90),0,Vector2.ONE*0.65)
	var cp := Vector2.ZERO
	paint.draw_circle(cp+Vector2(2,3),17,Color("080e1b"))
	paint.draw_circle(cp,16,Color("655044"))
	paint.draw_circle(cp,13,Color("a39a7d"))
	for i in range(12):
		var v := Vector2.UP.rotated(i*TAU/12.0)
		line(cp+v*10,cp+v*12,"423b3c",1)
	var second := fposmod(clock, 60.0)
	line(cp,cp+Vector2.UP.rotated((9.0 + 40.0 / 60.0)*TAU/12.0)*7,"39343a",2)
	line(cp,cp+Vector2.UP.rotated(40.0*TAU/60.0)*10,"39343a",1.5)
	line(cp,cp+Vector2.UP.rotated(second*TAU/60.0)*11,"8c4e49",1)
	_art_transform(art_offset,0,Vector2.ONE)
	# Pinned bills and a small beer mirror on the open wall below the neon.
	for i in range(3):
		var p := Vector2(650+i*24,82+float(i%2)*3)
		_art_transform(art_offset+p,(i-1)*0.12,Vector2.ONE)
		rect(0,0,23,12,"68735d")
		paint.draw_rect(Rect2(2,2,19,8),Color("384e46"),false,1)
		paint.draw_circle(Vector2(11,6),3,Color("465d50"))
		paint.draw_circle(Vector2(11,1),1.4,Color("b28a67"))
	_art_transform(art_offset,0,Vector2.ONE)
	poster(Vector2(1380,145),70,80,1)
	poster(Vector2(-165,85),82,115,0)
	poster(Vector2(-67,144),82,105,2)
	# Hanging metal opener, spring-driven by cursor motion.
	var hook := Vector2(815,252)
	paint.draw_circle(hook,3,Color("8b7764"))
	_art_transform(art_offset+hook,opener_angle,Vector2.ONE)
	line(Vector2.ZERO,Vector2(0,13),"74665e",2)
	paint.draw_arc(Vector2(0,19),7,0,TAU,20,Color("9a8c78"),3)
	line(Vector2(0,26),Vector2(0,43),"8b7e70",5)
	line(Vector2(-1,28),Vector2(-1,40),"b3a18a",1)
	# Flat opener head with an open jaw.
	paint.draw_arc(Vector2(0,45),5,0.2,PI*1.75,20,Color("a99a78"),3)
	_art_transform(art_offset,0,Vector2.ONE)


func counter_props() -> void:
	# Low brass draft tower and three independently sprung handles.
	for i in range(5,0,-1):
		var spread := float(i)*1.5
		paint.draw_colored_polygon(PackedVector2Array([Vector2(278-spread,357),Vector2(388+spread,357),Vector2(380+spread,361+spread),Vector2(270-spread,361+spread)]),Color(0.09,0.06,0.09,0.075))
	rect(278,349,110,9,"343039")
	rect(282,347,102,3,"77634d")
	var handles: Array[String] = ["713747","426a60","9a784d"]
	for i in range(3):
		var x: float = 302.0+i*32.0
		rect(x-6,316,12,32,"66513d")
		rect(x-4,316,3,30,"a18a60")
		paint.draw_circle(Vector2(x,316),8,Color("8c7350"))
		line(Vector2(x,316),Vector2(x-10,310),"a38a60",7)
		line(Vector2(x-10,310),Vector2(x-10,300),"786449",5)
		_art_transform(art_offset+Vector2(x,310),tap_angles[i],Vector2.ONE)
		rect(-2,-13,4,14,"9b825d")
		poly([Vector2(-5,-13),Vector2(-7,-29),Vector2(7,-29),Vector2(5,-13)],handles[i])
		rect(-4,-27,8,3,"b7a17b")
		_art_transform(art_offset,0,Vector2.ONE)


func back_counter() -> void:
	poly([depth_point(Vector2(48,385),80.0/145.0),depth_point(Vector2(800,326),0.24),Vector2(800,326),depth_point(Vector2(48,385),59.0/145.0)],"523b37")
	rect(depth_point(Vector2(48,385),59.0/145.0).x,326,800-depth_point(Vector2(48,385),59.0/145.0).x,12,"372a32")
	glass_stack(Vector2(140,321),3)
	glass_stack(Vector2(173,321),2)
	glass_stack(Vector2(207,321),3)
	_art_transform(art_offset+Vector2(0,-34),0,Vector2.ONE)
	# Compact vintage register, angled keyboard and mechanical drawer.
	poly([Vector2(645,358),Vector2(737,358),Vector2(727,366),Vector2(635,366)],"362830")
	rect(645,336,92,22,"353b40")
	rect(650,307,78,30,"3f4748")
	rect(655,311,68,17,"172b2b")
	label_at("0.00",Vector2(687,324),13,"83ad89")
	poly([Vector2(650,331),Vector2(728,331),Vector2(740,349),Vector2(641,349)],"59605b")
	for r in range(3):
		for c in range(7):
			rect(651+c*11-r*2,333+r*5,7,3,"9b9380" if c<6 else "926052")
	var dy: float = drawer_open*13.0
	if dy > 0.5:
		rect(649,350,85,dy,"171d23")
		for i in range(4):
			rect(654+i*19,351,14,maxf(0.0,dy-2),"4d5949")
	rect(645,350+dy,92,10,"42474a")
	rect(681,353+dy,20,3,"99876b")

	_art_transform(art_offset,0,Vector2.ONE)


func glass_stack(p: Vector2, count: int) -> void:
	for i in range(count):
		var y: float = p.y-i*8.0
		poly([Vector2(p.x-10,y),Vector2(p.x+10,y),Vector2(p.x+7,y-23),Vector2(p.x-7,y-23)],"405456")
		line(Vector2(p.x-10,y),Vector2(p.x+10,y),"81918b",2)
		line(Vector2(p.x-5,y-20),Vector2(p.x-7,y-3),"718781",2)


func water_dispenser(p: Vector2) -> void:
	rect(p.x-24,p.y-15,48,15,"343c42")
	poly([p+Vector2(-22,-15),p+Vector2(-25,-52),p+Vector2(-18,-64),p+Vector2(18,-64),p+Vector2(25,-52),p+Vector2(22,-15)],"304c5b")
	var surface: Array = []
	for j in range(21):
		var x: float = -20.0+float(j)*2.0
		var wave: float = water_wave*sin(x*0.105+clock*5.0)
		surface.append(p+Vector2(x,-43.0+wave))
	var fill_points: Array = surface.duplicate()
	fill_points.append(p+Vector2(20,-18))
	fill_points.append(p+Vector2(-20,-18))
	poly(fill_points,"385d6b")
	for j in range(surface.size()-1):
		line(surface[j],surface[j+1],"64858b",1.5)
	rect(p.x-17,p.y-53,4,32,"68858b")

	# Side-mounted transparent cup sleeve with visible nested rims.
	rect(p.x+25,p.y+5,15,39,"293640")
	for i in range(5):
		var y: float = p.y+11.0+i*5.0
		poly([Vector2(p.x+27,y),Vector2(p.x+38,y),Vector2(p.x+36,y+12),Vector2(p.x+29,y+12)],"b5ad99")
		line(Vector2(p.x+26,y),Vector2(p.x+39,y),"ded0b6",1.5)
	rect(p.x+25,p.y+39,15,3,"657078")


func water_station() -> void:
	# Customer-facing freestanding cooler at the left end of the bar.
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


func trash_can() -> void:
	# Tucked under the left end of the customer counter.
	var p := Vector2(94,508)
	cast_shadow(p+Vector2(-17,0),34.0,Vector2(-24,18))
	poly([p+Vector2(-20,-43),p+Vector2(20,-43),p+Vector2(15,0),p+Vector2(-15,0)],"30323b")
	poly([p+Vector2(-16,-39),p+Vector2(-8,-39),p+Vector2(-6,-3),p+Vector2(-12,-3)],"44434a")
	rect(p.x-21,p.y-47,42,6,"55515a")
	rect(p.x-17,p.y-46,34,3,"181a25")
	line(p+Vector2(-12,-35),p+Vector2(-9,-7),"55505a",1.0)


func poster(p: Vector2, w: float, h: float, kind: int) -> void:
	rect(p.x+3,p.y+4,w,h,"090e1a")
	rect(p.x,p.y,w,h,"483740")
	_art_transform(art_offset+p,0,Vector2.ONE)
	rect(4,4,w-8,h-8,"263849")
	if kind == 0:
		rect(7,7,w-14,h*0.52,"78545f")
		paint.draw_circle(Vector2(w*0.65,h*0.35),19,Color("bd8c70"))
		rect(7,h*0.55,w-14,h*0.24,"35575e")
		for j in range(4):
			line(Vector2(12,h*0.59+j*5),Vector2(w-12,h*0.59+j*5),"62777a",1)
		line(Vector2(20,h*0.77),Vector2(27,h*0.25),"202d39",4)
		for q in [Vector2(9,26),Vector2(14,17),Vector2(39,16),Vector2(48,29)]:
			line(Vector2(27,h*0.25),q,"202d39",3)
		label_at("COASTAL",Vector2(10,h-10),12,"c1a58c")
	elif kind == 1:
		paint.draw_circle(Vector2(w*0.5,h*0.39),27,Color("151c2b"))
		for r in [23,19,15]:
			paint.draw_arc(Vector2(w*0.5,h*0.39),r,0,TAU,40,Color("3c4657"),1)
		paint.draw_circle(Vector2(w*0.5,h*0.39),9,Color("aa716f"))
		label_at("MIDNIGHT",Vector2(8,h-22),11,"c4a28c")
		label_at("RADIO",Vector2(8,h-9),11,"c4a28c")
	else:
		rect(7,7,w-14,h-14,"65434f")
		poly([Vector2(20,28),Vector2(w-20,28),Vector2(w*0.5,65)],"b78d7c")
		line(Vector2(w*0.5,65),Vector2(w*0.5,76),"d1b59b",3)
		line(Vector2(w*0.5-13,76),Vector2(w*0.5+13,76),"d1b59b",3)
		paint.draw_circle(Vector2(w-26,25),7,Color("a4a174"))
		label_at("AFTER HOURS",Vector2(9,h-12),10,"d1b59b")
	_art_transform(art_offset,0,Vector2.ONE)


func card_table() -> void:
	# Compact burgundy card table, viewed from the same shallow angle.
	cast_shadow(Vector2(965,680),205,Vector2(-40,20))
	for x in [960,1165]:
		rect(x,565,13,115,"302333")
		rect(x+2,568,4,110,"59404a")
	paint.draw_colored_polygon(CARD_FRONT,Color("382330"))
	poly([Vector2(950,508),Vector2(1180,508),Vector2(1210,535),Vector2(1188,566),Vector2(942,566),Vector2(920,535)],"80505c")
	poly([Vector2(956,515),Vector2(1174,515),Vector2(1197,535),Vector2(1180,557),Vector2(950,557),Vector2(933,535)],"633344")
	line(Vector2(950,568),Vector2(1180,568),"a06a72",2)
	# Fine felt markings and a dealer tray at the back edge.
	line(Vector2(959,518),Vector2(1170,518),"986c71",1)
	for x in [975,1020,1065,1110,1155]:
		_art_transform(art_offset+Vector2(x,548),0,Vector2(1.0,1.0*0.55))
		paint.draw_arc(Vector2.ZERO,10,0,TAU,24,Color("b28e83"),1.4)
		_art_transform(art_offset,0,Vector2.ONE)
	paint.draw_arc(Vector2(1065,510),32,0.55,PI-0.55,24,Color("a77b72"),1.2)
	rect(1098,520,65,10,"33252f")
	for i in range(6):
		var cx: float = 1102+i*10
		rect(cx,522,7,6,["ad8c68","a75a62","62817b"][i%3])
		line(Vector2(cx+2,522),Vector2(cx+2,528),"d0b49a",1)
	for j in range(2):
		var cx: float = 990+j*12
		rect(cx+1,522,11,15,"352631")
		rect(cx,520,11,15,"d8cbb0")
		label_at("A" if j==0 else "K",Vector2(cx+1,527),7,"874b55" if j==0 else "30313a")
		paint.draw_circle(Vector2(cx+6,531),2,Color("874b55" if j==0 else "30313a"))
	for j in range(3):
		var cp := Vector2(1145+j*7,545-j*2)
		paint.draw_circle(cp+Vector2(0,2),4,Color("372934"))
		paint.draw_circle(cp,4,Color("b68b67" if j%2==0 else "9b5262"))
		paint.draw_arc(cp,2.5,0,TAU,16,Color("d0b49a"),1)
	# Padded rim seam and cabinet hardware.
	line(Vector2(946,562),Vector2(1184,562),"a16c76",1.5)
	for x in [950,1180]:
		rect(x,572,5,3,"9c795e")


# Shared stylized perspective: horizontal convergence is deliberately mild
# to preserve the existing nearly straight-on composition.


func depth_point(p: Vector2, amount: float) -> Vector2:
	return Vector2(430.0+(p.x-430.0)*(1.0-amount*0.25),240.0+(p.y-240.0)*(1.0-amount))


func games_ceiling() -> void:
	# Solid dropped ceiling: front fascia reaches the main ceiling plane.
	var near_left := Vector2(1295,98)
	var near_right := Vector2(1750,98)
	var back_left := depth_point(near_left,0.22)
	var back_right := depth_point(near_right,0.22)
	var upper_left := Vector2(near_left.x,0)
	var upper_right := Vector2(near_right.x,0)
	poly([upper_left,upper_right,near_right,near_left],"352631")
	poly([Vector2(back_left.x,0),upper_left,near_left,back_left],"29212d")
	poly([near_left,near_right,back_right,back_left],"3b2930")
	line(near_left,near_right,"62423e",4)
	line(near_left,back_left,"63443f",2)
	line(back_left,back_right,"63443f",2)
	for t in [0.25,0.5,0.75]:
		line(near_left.lerp(back_left,t),near_right.lerp(back_right,t),"4b3237",1)
	for x in [1320.0,1530.0]:
		var fixture := Vector2(x,111)
		_art_transform(art_offset+fixture,0,Vector2(1.0,1.0*0.35))
		paint.draw_circle(Vector2.ZERO,16,Color("77533d"))
		paint.draw_circle(Vector2.ZERO,10,Color("d9ad70"))
		_art_transform(art_offset,0,Vector2.ONE)
		for i in range(8):
			var t := float(i)/7.0
			var w := lerpf(82.0,38.0,t)
			paint.draw_polygon(PackedVector2Array([fixture+Vector2(-9,2),fixture+Vector2(9,2),fixture+Vector2(w,290),fixture+Vector2(-w,290)]),PackedColorArray([Color(1.0,0.65,0.32,0.025),Color(1.0,0.65,0.32,0.025),Color(1.0,0.65,0.32,0.0),Color(1.0,0.65,0.32,0.0)]))


func mood_pool(p: Vector2, radii: Vector2, tint: Color) -> void:
	# Nested soft ellipses on the floor, behind all furniture.
	for i in range(16,0,-1):
		var t := float(i)/16.0
		var points := PackedVector2Array()
		for j in range(48):
			var a := float(j)*TAU/48.0
			points.append(p+Vector2(cos(a)*radii.x,sin(a)*radii.y)*t)
		var c := tint
		c.a = tint.a*(1.0-t*0.65)/16.0
		paint.draw_colored_polygon(points,c)


func arcade_racer() -> void:
	# Compact vintage driving cabinet tucked against the back wall.
	var x: float = 1350.0
	var y: float = 238.0
	cast_shadow(Vector2(x,419),100,Vector2(-28,18))
	poly([Vector2(x,y),Vector2(x+83,y),Vector2(x+94,y+17),Vector2(x+94,y+181),Vector2(x,y+181)],"392c3e")
	rect(x+5,y+5,77,24,"74404a")
	label_at("TURBO",Vector2(x+13,y+22),15,"d2ae79")
	rect(x+8,y+34,71,62,"111723")
	rect(x+13,y+39,61,49,"344b58")
	poly([Vector2(x+13,y+88),Vector2(x+39,y+56),Vector2(x+49,y+56),Vector2(x+74,y+88)],"4d454e")
	for i in range(3):
		var z: float = fposmod(clock*0.65+float(i)/3.0,1.0)
		rect(x+43-z*2,y+58+z*z*27,2+z*3,2+z*5,"c1aa80")
	rect(x+8,y+99,75,12,"78504b")
	paint.draw_circle(Vector2(x+46,y+108),15,Color("151722"))
	paint.draw_arc(Vector2(x+46,y+108),12,0,TAU,32,Color("80716c"),3)
	line(Vector2(x+34,y+108),Vector2(x+58,y+108),"80716c",3)
	line(Vector2(x+46,y+108),Vector2(x+46,y+119),"80716c",3)
	rect(x+9,y+132,8,38,"9a5a4b")
	rect(x+20,y+132,5,38,"b18a60")
	# Molded seat and low base.
	rect(x+50,y+177,65,10,"241c2a")
	poly([Vector2(x+70,y+127),Vector2(x+92,y+127),Vector2(x+105,y+162),Vector2(x+69,y+162)],"553342")
	rect(x+48,y+160,57,13,"71404d")
	rect(x+66,y+173,18,8,"312330")


func entrance_wall() -> void:
	# One vanishing point for the side wall, door, trim and mat.
	var vp := Vector2(430,240)
	var near_top := Vector2(-325,0)
	var near_floor := Vector2(-325,433.01)
	var t := 90.0/755.0
	# Preserve the existing back-wall junction; extend its rays toward camera.
	near_top = vp+(Vector2(-235,65)-vp)/(1.0-t)
	near_floor = vp+(Vector2(-235,410)-vp)/(1.0-t)
	var back_top := Vector2(-235,65)
	var back_floor := Vector2(-235,410)
	poly([near_top,back_top,back_floor,near_floor],"222131")
	# Continuous crown molding: both runs share the same miter vertices.
	var crown_bottom := back_top + Vector2(0,10)
	var crown_bevel := back_top + Vector2(0,3)
	var near_bottom := vp+(crown_bottom-vp)/(1.0-t)
	var near_bevel := vp+(crown_bevel-vp)/(1.0-t)
	var right_top := Vector2(1610,back_top.y)
	var right_bevel := Vector2(1610,crown_bevel.y)
	var right_bottom := Vector2(1610,crown_bottom.y)
	poly([near_top,back_top,crown_bevel,near_bevel],"503741")
	poly([back_top,right_top,right_bevel,crown_bevel],"503741")
	poly([near_bevel,crown_bevel,crown_bottom,near_bottom],"392b37")
	poly([crown_bevel,right_bevel,right_bottom,crown_bottom],"392b37")
	line(near_bottom,crown_bottom,"281f2d",1)
	line(crown_bottom,right_bottom,"281f2d",1)
	line(near_floor,back_floor,"62423e",5)
	line(near_floor.lerp(near_top,0.29),back_floor.lerp(back_top,0.29),"503741",4)
	var door_a := near_top.lerp(near_floor,0.18)
	var door_b := near_top.lerp(back_top,0.43).lerp(near_floor.lerp(back_floor,0.43),0.18)
	var door_c := near_floor.lerp(back_floor,0.43)
	var opening: float = exit_open*HOVER_OPEN
	# Outward swing: the room's depth axis converges on vp, while its
	# transverse axis is horizontal. Project both free corners at the same depth.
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
	# All rays originate on the fixed floor threshold, never on the moving leaf.
	# A diagonal incoming direction projects into the room and toward the camera.
	var direction := Vector2(1.0, 0.58).normalized()
	var threshold: Vector2 = hinge - jamb
	var denominator: float = threshold.cross(direction)
	if absf(denominator) < 0.001:
		return
	var aperture: float = clampf((leaf_tip-jamb).cross(direction)/denominator, 0.0, 1.0)
	# At the wide-open cinematic angle the whole threshold is exposed.
	aperture = lerpf(aperture, 1.0, smoothstep(0.28, 0.8, opening))
	if aperture < 0.001:
		return
	var gap: Vector2 = jamb.lerp(hinge, aperture)
	var reach: float = lerpf(125.0, 365.0, aperture)
	var obstacles: Array[Rect2] = [Rect2(-270, 413, 41, 9), Rect2(-219, 493, 30, 15), Rect2(-170, 493, 29, 15)]
	# Fan rays from the same threshold, with feathered sides and distance falloff.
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
		for j in range(bands):
			var d0: float = reach*float(j)/float(bands)
			var d1: float = reach*float(j+1)/float(bands)
			if d0 >= minf(lengths[i],lengths[i+1]):
				break
			var e: float = minf(d1,minf(lengths[i],lengths[i+1]))
			var points := PackedVector2Array([origins[i]+directions[i]*d0,origins[i+1]+directions[i+1]*d0,origins[i+1]+directions[i+1]*e,origins[i]+directions[i]*e])
			var u0: float = float(i)/float(count)
			var u1: float = float(i+1)/float(count)
			paint.draw_polygon(points,PackedColorArray([door_beam_color(u0,d0/reach,aperture),door_beam_color(u1,d0/reach,aperture),door_beam_color(u1,e/reach,aperture),door_beam_color(u0,e/reach,aperture)]))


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


func is_exit_door(point: Vector2) -> bool:
	var vp := Vector2(430,240)
	var ratio: float = 1.0-90.0/755.0
	var top := vp+(Vector2(-235,65)-vp)/ratio
	var bottom := vp+(Vector2(-235,410)-vp)/ratio
	var a := top.lerp(bottom,0.18)
	var b := top.lerp(Vector2(-235,65),0.43).lerp(bottom.lerp(Vector2(-235,410),0.43),0.18)
	var c := bottom.lerp(Vector2(-235,410),0.43)
	return Geometry2D.is_point_in_polygon(point,PackedVector2Array([a,b,c,bottom]))


func entrance_atm() -> void:
	# Extrude a single side silhouette along the side-wall axis.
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


func bar_return() -> void:
	var front := depth_point(Vector2(48,385),0.20)
	var inner := depth_point(Vector2(125,385),0.20)
	var back := depth_point(Vector2(48,385),59.0/145.0)
	var back_inner := depth_point(Vector2(125,385),59.0/145.0)
	var outer := Vector2(48,385)
	# One uninterrupted projected outside edge and matching cabinet fascia.
	poly([back,outer,Vector2(60,497),back+Vector2(0,112)],"392737")
	poly([back+Vector2(5,18),outer+Vector2(5,18),Vector2(63,482),back+Vector2(5,97)],"482c3d")
	poly([back+Vector2(0,103),Vector2(60,488),Vector2(60,497),back+Vector2(0,112)],"74523f")
	poly([back,back_inner,inner,front],"70463f")
	poly([back,outer,outer+Vector2(0,16),back+Vector2(0,12)],"70463f")
	line(back,outer,"98634d",1)
	poly([back_inner,inner,inner+Vector2(0,9),back_inner+Vector2(0,9)],"523b37")
	line(back_inner,inner,"98634d",2)


func bar_support() -> void:
	var x := 134.0
	var top := 59.0
	var foot := 374.0
	poly([Vector2(x-12,top),Vector2(x+12,top),Vector2(x+12,foot-8),Vector2(x-12,foot-8)],"35262d")
	rect(x-12,top,5,foot-top-8,"65463e")
	rect(x+8,top,4,foot-top-8,"241e2a")
	rect(x-18,top-5,36,10,"4d3538")
	rect(x-15,top+5,30,6,"65463e")
	poly([Vector2(x-16,foot-10),Vector2(x+16,foot-10),Vector2(x+19,foot),Vector2(x-19,foot)],"65463e")
	rect(x-19,foot,38,4,"432e32")
	line(Vector2(x-18,foot),Vector2(x+18,foot),"91634c",1)


func road_sign() -> void:
	var p := Vector2(-125,255)
	rect(p.x-30,p.y-39,64,84,"0b1220")
	rect(p.x-32,p.y-42,64,84,"77634e")
	rect(p.x-29,p.y-39,58,78,"b5a58a")
	rect(p.x-27,p.y-37,54,74,"b5a58a")
	label_at("SPEED",p+Vector2(-22,-17),13,"34313a")
	label_at("LIMIT",p+Vector2(-20,-2),13,"34313a")
	label_at("35",p+Vector2(-17,26),28,"34313a")
	for v in [Vector2(-25,-35),Vector2(25,-35),Vector2(-25,35),Vector2(25,35)]:
		paint.draw_circle(p+v,1.5,Color("59463b"))


func ceiling_fan() -> void:
	var hub := Vector2(430,82)
	line(Vector2(430,0),hub,"6b4b42",6)
	for i in range(4):
		var angle := clock*2.6+float(i)*PI*0.5
		var blade: Array = []
		for p in [Vector2(9,-4),Vector2(83,-10),Vector2(99,-3),Vector2(92,9),Vector2(12,6)]:
			var q: Vector2 = p.rotated(angle)
			blade.append(hub+Vector2(q.x,q.y*0.28))
		poly(blade,"654039")
	paint.draw_circle(hub,12,Color("493139"))
	paint.draw_circle(hub+Vector2(0,5),8,Color("a47a50"))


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


func pub_high_top(p: Vector2, size_factor: float) -> void:
	cast_shadow(p+Vector2(-25,0)*size_factor,50*size_factor,Vector2(-35,18)*size_factor)
	_art_transform(art_offset+p,0,Vector2.ONE*size_factor)
	poly([Vector2(-23,-5),Vector2(23,-5),Vector2(30,2),Vector2(22,8),Vector2(-22,8),Vector2(-30,2)],"24212e")
	rect(-5,-100,10,102,"39313a")
	rect(-4,-99,3,98,"766052")
	poly([Vector2(-55,-108),Vector2(55,-108),Vector2(55,-99),Vector2(40,-91),Vector2(-40,-91),Vector2(-55,-99)],"493039")
	_art_transform(art_offset+(p+Vector2(0,-108)*size_factor),0,Vector2(1.0*size_factor,1.0*size_factor*0.28))
	paint.draw_circle(Vector2.ZERO,55,Color("785044"))
	paint.draw_arc(Vector2.ZERO,53,0,TAU,48,Color("a27557"),2)
	paint.draw_circle(Vector2(-22,0),8,Color("49343e"))
	paint.draw_circle(Vector2(20,9),8,Color("49343e"))
	_art_transform(art_offset,0,Vector2.ONE)


func floor_crack() -> void:
	var points := [Vector2(1360,424),Vector2(1372,427),Vector2(1380,424),Vector2(1391,431),Vector2(1406,430),Vector2(1418,434)]
	for i in range(points.size()-1):
		line(points[i]+Vector2(0,2),points[i+1]+Vector2(0,2),"65443d",1)
		line(points[i],points[i+1],"17151e",2)
	line(points[3],Vector2(1387,437),"17151e",1)
