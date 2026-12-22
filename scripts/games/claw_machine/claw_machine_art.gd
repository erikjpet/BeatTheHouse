extends RefCounted

const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const CabinetSkin := preload("res://scripts/games/claw_machine/claw_cabinet_skin.gd")
const Motion := preload("res://scripts/games/claw_machine/claw_motion.gd")
const Cabinet := preload("res://scripts/games/claw_machine/claw_cabinet_geometry.gd")
const Observer := preload("res://scripts/core/rooms/room_observer.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
const CLAW_SHADOW := preload("res://assets/art/games/claw_shadow.tres")
const TAG := Rect2(266,Cabinet.ROOF_Y+3,136,31)
const CLOCK := Rect2(263,321,58,41)
const DIGIT_MASK := [0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
const SEGMENTS := [Rect2(2,0,7,2),Rect2(9,2,2,6),Rect2(9,10,2,6),Rect2(2,16,7,2),
	Rect2(0,10,2,6),Rect2(0,2,2,6),Rect2(2,8,7,2)]
const PRIZE_SCALE := 1.4 * Cabinet.PRIZE_ENLARGEMENT
const FINGER_REACH := 30.0
const CONTACT := Motion.CONTACT
const GRASPED := 0.48
const HOME := Vector2i(0, 5)
const CHUTE_SIZE := Vector2(46,32) * Cabinet.PRIZE_ENLARGEMENT
const CHUTE_MOUTH := Rect2(Vector2(30,299-CHUTE_SIZE.y), CHUTE_SIZE)
const CHUTE_LIP := 4.0
const ARRIVED := Variants.ARRIVED
const DESIGN := Cabinet.DESIGN
const BED_BACK := 158.0
const BED_FRONT := 303.0
const STICK := Rect2(13,298,132,66)
const PLUNGER := Rect2(326,309,75,54)
const COIN := Rect2(22,401,74,32)
const METER := Rect2(145,323,108,36)
const RELAY := Rect2(242,401,80,32)
const TRAY := Rect2(1,154,25,90)
const EXIT := Rect2(331,401,79,32)
const INK := Color("#131521")
const SHADE := Color("#422635")
const RED := Color("#c75e60")
const CREAM := Color("#ffdfa4")
const BRASS := Color("#b68554")
const CHROME := Color("#b2c8c3")
const BLUE := Color("#3e626c")
const TEAL := Color("#76dfd1")


static func box(s, x: float, y: float, w: float, h: float, color: Color) -> void:
	s.draw_rect(Rect2(x,y,w,h),color)


static func poly(s, pts: Array, color: Color) -> void:
	s.draw_colored_polygon(PackedVector2Array(pts),color)


static func plate(s, r: Rect2, color: Color, lip: Color) -> void:
	s.draw_rect(r,INK)
	s.draw_rect(r.grow(-2),color)
	s.draw_line(r.position+Vector2(2,2),Vector2(r.end.x-3,r.position.y+2),lip,2)


static func label(s, words: String, r: Rect2, px: int, color: Color) -> void:
	s.surface_label_centered_plain(words,r,px,color)


static func hit(s, r: Rect2, action: String, index: int = -1) -> void:
	if action.is_empty(): return
	s.surface_add_exact_hit(r,action,index)
	if s.state.get("cabinet_focus","") == action or s.surface_region_hovered(action,index):
		s.draw_rect(r.grow(-1),CREAM,false,1)


static func rivet(s, x: int, y: int) -> void:
	box(s,x,y,4,4,INK)
	box(s,x,y,3,2,CHROME)
	box(s,x+1,y+1,2,1,BLUE)


static func depth_panel(s, a: Vector2, b: Vector2, near: float, far: float, color: Color) -> void:
	s.draw_colored_polygon(Cabinet.panel(a,b,near,far),color)


static func body(s, kind: String) -> void:
	var skin := CabinetSkin.palette(kind)
	for x in [32,383]:
		box(s,x,429,16,10,INK)
		box(s,x+3,433,10,4,BLUE)
	var side_top := Cabinet.ROOF_RIGHT
	var side_foot := Vector2(418,434)
	depth_panel(s,side_top,side_foot,0,1,skin.shadow)
	s.draw_line(Cabinet.project(side_top,1),Cabinet.project(side_foot,1),INK,3)
	depth_panel(s,Vector2(418,307),Vector2(418,313),0,1,skin.enamel)
	for y in range(382,416,6):
		var slot := Vector2(418,y)
		s.draw_line(Cabinet.project(slot,0.18),Cabinet.project(slot,0.78),INK,2)
	plate(s,Rect2(12,Cabinet.GLASS_TOP-5,406,434-(Cabinet.GLASS_TOP-5)),skin.enamel,skin.metal)
	box(s,19,434,390,2,skin.metal)


static func trim(s, variant: String) -> void:
	var skin := CabinetSkin.palette(variant)
	var themed := variant in [Variants.ORBIT,Variants.COUNT]
	var side_top := Vector2(418,Cabinet.GLASS_TOP)
	var side_sill := Vector2(418,Cabinet.FLOOR_Y)
	depth_panel(s,side_top,side_sill,0,1,Color(0.30,0.54,0.61,0.16))
	for edge in [side_top,side_sill]:
		s.draw_line(edge,Cabinet.project(edge,1),INK,4)
		s.draw_line(edge,Cabinet.project(edge,1),BLUE,2)
	s.draw_line(Cabinet.project(side_top,1),Cabinet.project(side_sill,1),CHROME.darkened(0.35),2)
	for x in [14,411]:
		box(s,x,Cabinet.GLASS_TOP-3,6,435-Cabinet.GLASS_TOP,skin.shadow)
		box(s,x+1,Cabinet.GLASS_TOP,2,Cabinet.FLOOR_Y-Cabinet.GLASS_TOP,CHROME)
		for y in [int(Cabinet.GLASS_TOP)+4,297,373,425]: rivet(s,x,y)
	var top := Cabinet.ROOF_Y
	var visible_depth := top / (top - Cabinet.project(Cabinet.ROOF_LEFT,1).y)
	depth_panel(s,Cabinet.ROOF_LEFT,Cabinet.ROOF_RIGHT,0,visible_depth,BLUE)
	plate(s,Rect2(10,top-1,410,41),skin.shadow,CHROME)
	plate(s,Rect2(17,top-1,397,38),skin.cap,skin.metal)
	plate(s,Rect2(25,top-3,382,39),skin.sign,skin.light)
	s.live(func() -> void:
		var step := floori(clock(s)*3.2)
		for i in 19:
			var lamp: Color = skin.light if posmod(i-step,5) in [0,1] else skin.metal
			box(s,30+i*20,top,5,2,lamp)
			box(s,30+i*20,top+32,5,2,lamp))
	if themed:
		for x in [18,408]:
			for y in [77,121,258]:
				box(s,x,y,3,10,skin.shadow)
				box(s,x,y+1,2,6,skin.light if variant == Variants.ORBIT else skin.metal)
		for x in [43,238]:
			var badge := Vector2(x,top+17)
			if variant == Variants.ORBIT:
				CabinetSkin.star(s,Transform2D.IDENTITY,badge,7,skin.light)
				s.draw_arc(badge,10,0.4,2.6,10,skin.metal,1)
			else:
				poly(s,[badge+Vector2.UP*8,badge+Vector2.RIGHT*5,badge+Vector2.DOWN*8,badge+Vector2.LEFT*5],skin.metal)
				box(s,badge.x-1,badge.y-3,2,5,skin.light)
	if variant == Variants.ORBIT:
		label(s,"LUCKY ORBIT",Rect2(30,top,222,34),24,CREAM)
	elif variant == Variants.COUNT:
		label(s,"THE COUNT ROOM",Rect2(30,top,222,34),21,CREAM)
	else:
		label(s,"LAST STOP",Rect2(34,top+3,100,28),17,CREAM)
		label(s,"CLAW",Rect2(135,top,116,34),28,CREAM)


static func bed_plan(x: float, y: float) -> Vector2:
	var inset := maxf(1.0-x, 0.0)*6
	return Vector2(82+(x-1)*30.5+(y-3)*(x-5.5)*0.4+inset,173+(y-1)*27.5)


static func floor_depth(plan_y: float) -> float:
	return inverse_lerp(BED_FRONT, BED_BACK, plan_y)


static func floor_point(plan: Vector2) -> Vector2:
	return Cabinet.project(Vector2(plan.x,Cabinet.FLOOR_Y), floor_depth(plan.y))


static func bed(x: float, y: float) -> Vector2:
	return floor_point(bed_plan(x,y))


static func mouth_for(home: Vector2i) -> Rect2:
	return Rect2(Vector2(Cabinet.GLASS_RIGHT,BED_FRONT)-CHUTE_MOUTH.size,CHUTE_MOUTH.size) if home == Variants.RIGHT else CHUTE_MOUTH


static func chute_catches(impact: Vector2, home: Vector2i = HOME) -> bool:
	return mouth_for(home).grow(CHUTE_LIP).has_point(bed_plan(impact.x, impact.y))


static func draw_chute(s, home: Vector2i, open: bool, colored: bool) -> void:
	var mouth := mouth_for(home)
	var left := Vector2(mouth.position.x, Cabinet.FLOOR_Y)
	var right := Vector2(mouth.end.x, Cabinet.FLOOR_Y)
	var near := floor_depth(mouth.end.y)
	var far := floor_depth(mouth.position.y)
	depth_panel(s,left,right,near,far,INK)
	depth_panel(s,left+Vector2.RIGHT*2,right-Vector2.RIGHT*2,near+0.013,far-0.013,Color("#211e27"))
	s.draw_line(Cabinet.project(left,far),Cabinet.project(right,far),BRASS,2)
	s.draw_line(Cabinet.project(left,far),Cabinet.project(left,near),BLUE.darkened(0.2),2)
	s.draw_line(Cabinet.project(left,near),Cabinet.project(right,near),CHROME.darkened(0.25),2)

	if not open:
		depth_panel(s,left,right,near,far,BLUE.darkened(0.4))
		for i in range(1,6):
			var at := left.lerp(right,i/6.0)
			s.draw_line(Cabinet.project(at,near),Cabinet.project(at,far),CHROME.darkened(0.5),1)
	if colored:
		var lamp := Color("#dc6960") if home == HOME else Color("#25212b")
		var lip := Cabinet.project(left.lerp(right,0.5),near)
		plate(s,Rect2(lip-Vector2(16,2),Vector2(32,5)),lamp,CREAM if open else BRASS)


static func orbit_ring(old_bed: bool, radius: float, start: float, end: float, steps: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps+1:
		var p := Variants.orbit_point(lerpf(start,end,float(i)/steps),radius,old_bed)
		points.append(bed(p.x,p.y))
	return points


static func wheel_bed(s, m: Dictionary) -> void:
	var old_bed := not m.has("orbit_layout")
	var center := Variants.orbit_point(0,0,old_bed)
	var edge := orbit_ring(old_bed,1.0,0,TAU,72)
	s.draw_colored_polygon(edge.slice(0,-1),Color("#303556"))
	s.draw_polyline(edge,Color("#1b2133"),6)
	s.draw_polyline(edge,Color("#a4a0b7"),2)
	for radius in Variants.RING_RADII:
		s.draw_polyline(orbit_ring(old_bed,radius,0,TAU,72),Color("#8794b4"),1.5)
	s.live(func() -> void:
		var phase := Variants.angle(m,int(s.surface_simulation_time_msec()))
		for i in 12:
			var a := phase+i*TAU/12
			s.draw_polyline(orbit_ring(old_bed,0.96,a,a+0.13,4),Color("#99bfbd"),2)
			var pin := Variants.orbit_point(a,0.92,old_bed)
			s.draw_circle(bed(pin.x,pin.y),1.4,Color("#dcbb86")))
	var hub := bed(center.x,center.y)
	deck_oval(s,hub+Vector2(0,2),Vector2(24,12),Color("#21243a"))
	deck_oval(s,hub,Vector2(24,12),Color("#886540"))
	deck_oval(s,hub,Vector2(21,10),Color("#b98b51"))
	var sun := hub-Vector2(0,6)
	s.live(func() -> void:
		var phase := Variants.angle(m,int(s.surface_simulation_time_msec()))
		var rays := PackedVector2Array()
		for i in 32:
			var ray := 1.0 if i%2 else 0.76
			var a := i*TAU/32+phase*0.25
			rays.append(sun+Vector2.from_angle(a)*Vector2(23,20)*ray)
		s.draw_colored_polygon(rays,Color("#eb9b47")))
	s.draw_circle(sun,14,Color("#e6833f"))
	s.draw_circle(sun-Vector2(1,1),12,Color("#ffc363"))
	s.draw_circle(sun-Vector2(3,3),8,Color("#ffe49b"))
	s.draw_arc(sun+Vector2(1,1),9,0.15,1.7,9,Color("#ed9b49"),2)
	s.live(func() -> void:
		for i in 3:
			var at := sun+Vector2(-6+3*i,-5+i%2)
			box(s,at.x+sin(clock(s)+i),at.y,2,1,Color("#fff1bc")))


static func count_felt(s) -> void:
	for offset in [0,4]:
		var border := Rect2(32+offset,BED_BACK+4+offset,366-2*offset,135-2*offset)
		var points := PackedVector2Array()
		for p in [border.position,Vector2(border.end.x,border.position.y),border.end,Vector2(border.position.x,border.end.y),border.position]:
			points.append(floor_point(p))
		s.draw_polyline(points,Color("#88734f") if offset==0 else Color("#537469"),1)
	var center := Vector2(218,230)
	for radius: int in [45,36]:
		var points := PackedVector2Array()
		for dir in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			points.append(floor_point(center+dir*Vector2(radius,radius*0.54)))
		s.draw_polyline(points,Color("#6f8269"),1)


static func window(s, m: Dictionary, wheel_phase: float) -> void:
	var left := Vector2(Cabinet.GLASS_LEFT,Cabinet.FLOOR_Y)
	var right := Vector2(Cabinet.GLASS_RIGHT,Cabinet.FLOOR_Y)
	var back_left := Cabinet.project(left,1)
	var back_right := Cabinet.project(right,1)
	var left_top := Vector2(Cabinet.GLASS_LEFT,Cabinet.GLASS_TOP-2)
	var back_top := Cabinet.project(left_top,1)
	s.draw_rect(Rect2(back_top,back_right-back_top),Color("#24384a"))

	var mural := Transform2D(0.0, Vector2.ONE*Cabinet.REAR_SCALE, 0.0, back_left - Vector2(Cabinet.GLASS_LEFT,164)*Cabinet.REAR_SCALE)
	var kind := str(m.get("variant",""))
	var skin := CabinetSkin.palette(kind)
	if kind == Variants.ORBIT:
		CabinetSkin.space_wall(s,mural,clock.bind(s))
	elif kind == Variants.COUNT:
		CabinetSkin.roulette_wall(s,mural,wheel_phase)
	else:
		s.draw_rect(mural*Rect2(25,118,380,46),Color("#714953"))
		s.draw_circle(mural*Vector2(312,111),23*Cabinet.REAR_SCALE,Color("#e9a566"))
		for y in [114,121,128]: s.draw_rect(mural*Rect2(288,y,48,2),Color("#84535b"))
		s.draw_colored_polygon(mural*PackedVector2Array([Vector2(25,150),Vector2(65,129),Vector2(107,144),Vector2(170,116),Vector2(211,139),Vector2(258,124),Vector2(305,145),Vector2(360,126),Vector2(405,145),Vector2(405,164),Vector2(25,164)]),Color("#444053"))
		s.draw_colored_polygon(mural*PackedVector2Array([Vector2(25,157),Vector2(89,139),Vector2(135,158),Vector2(221,142),Vector2(281,160),Vector2(337,145),Vector2(405,158),Vector2(405,164),Vector2(25,164)]),Color("#363649"))
		s.draw_rect(mural*Rect2(44,136,3,28),INK)
		s.draw_rect(mural*Rect2(38,132,29,12),SHADE)
		s.draw_rect(mural*Rect2(41,135,22,2),CREAM)
		for i in 6: s.draw_rect(mural*Rect2(70+i*7,157,5,5),BRASS if i%2==0 else RED)
		for i in 4: s.draw_rect(mural*Rect2(137+i*64,85+(i%2)*11,2,2),Color("#a5a4a0"))

	var wall := PackedColorArray([Color("#273744"),Color("#314953"),Color("#41505b"),Color("#2d3c48")])
	var felt := PackedColorArray([Color("#474851"),Color("#484951"),Color("#5a555e"),Color("#58545c")])
	var flecks := PackedColorArray([Color("#68636b"),Color("#424850"),Color("#777078")])
	if kind == Variants.ORBIT:
		wall = PackedColorArray([Color("#24283e"),Color("#373653"),Color("#514962"),Color("#323b58")])
		felt = PackedColorArray([Color("#292c48"),Color("#303551"),Color("#414761"),Color("#414461")])
		flecks = PackedColorArray([Color("#585777"),Color("#333953"),Color("#68607c")])
	elif kind == Variants.COUNT:
		wall = PackedColorArray([Color("#422e30"),Color("#563b33"),Color("#634637"),Color("#3c302d")])
		felt = PackedColorArray([Color("#214f48"),Color("#284f47"),Color("#366957"),Color("#346051")])
		flecks = PackedColorArray([Color("#386758"),Color("#2f574b"),Color("#457261")])
	s.draw_polygon(PackedVector2Array([left_top,back_top,back_left,left]),wall)
	for y in [Cabinet.GLASS_TOP+20,247,296]:
		var seam := Vector2(Cabinet.GLASS_LEFT,y)
		s.draw_line(seam,Cabinet.project(seam,1),skin.metal.darkened(0.38) if kind in [Variants.ORBIT,Variants.COUNT] else BLUE.darkened(0.35),2)
	if kind in [Variants.ORBIT,Variants.COUNT]:
		for i in 4:
			var d := 0.16+i*0.21
			var upper := Cabinet.project(Vector2(Cabinet.GLASS_LEFT,190),d)
			var lower := Cabinet.project(Vector2(Cabinet.GLASS_LEFT,236),d)
			s.draw_line(upper,lower,skin.shadow,4)
			s.draw_line(upper,lower-Vector2(0,8),skin.metal,1)
			if kind == Variants.ORBIT: box(s,upper.x-1,upper.y+4,3,4,skin.light)
	s.draw_line(back_top,back_left,skin.metal if kind in [Variants.ORBIT,Variants.COUNT] else BLUE,3)
	s.draw_polygon(PackedVector2Array([back_left,back_right,right,left]),felt)
	for i in 132:
		var fleck := Vector2(28+posmod(i*89,369), BED_BACK+2+posmod(i*31,140))
		var pos := floor_point(fleck)
		var scale := Cabinet.depth_scale(floor_depth(fleck.y))
		box(s,pos.x,pos.y,(3+i%6)*scale,1.5*scale,flecks[i%3])
	s.draw_line(back_left,back_right,INK,2)
	s.draw_line(left,back_left,CHROME.darkened(0.35),2)
	s.draw_line(right,back_right,BLUE,2)
	if kind == Variants.ORBIT: wheel_bed(s,m)
	elif kind == Variants.COUNT: count_felt(s)
	var home := Variants.home(m)
	draw_chute(s,HOME,home == HOME,m.get("variant","") == Variants.COUNT)
	if m.get("variant","") == Variants.COUNT: draw_chute(s,Variants.RIGHT,home == Variants.RIGHT,true)
	for x in [Cabinet.GLASS_LEFT+5, Cabinet.GLASS_RIGHT-5]:
		var front := Cabinet.rail_point(x,0)
		var back := Cabinet.rail_point(x,1)
		s.draw_line(front,back,INK,5)
		s.draw_line(front,back,BLUE,2)
		for depth in [0.04,0.5,0.96]:
			var foot := Cabinet.rail_point(x,depth)
			s.draw_rect(Rect2(foot-Vector2(2,1),Vector2(4,3)),BRASS)
	box(s,25,Cabinet.GLASS_TOP+1,380,3,INK)
	s.live(func() -> void: box(s,28,Cabinet.GLASS_TOP+2,374,1,Color(0.71,0.94,0.89,0.62+0.12*sin(clock(s)*2.0))))


static func return_position(gantry: Vector2, progress: float, home: Vector2i = HOME) -> Vector2:
	return Variants.route(gantry,progress,home)


static func item_rect(id: Variant, at: Vector2, scale: float) -> Rect2:
	var dims: Vector2 = (Prizes.entry(id).sprite_size * PRIZE_SCALE * scale).round()
	return Rect2((at - Vector2(dims.x * 0.5, dims.y * 0.64)).round(), dims)


static func ink_rect(id: Variant, at: Vector2, size_scale: float) -> Rect2:
	var sprite := item_rect(id, at, size_scale)
	var ink: Rect2 = Prizes.entry(id).ink
	var scale := sprite.size / 32.0
	return Rect2(sprite.position + ink.position * scale, ink.size * scale)


# Fit replacement art inside the original grip target so a cosmetic choice cannot change a win.
static func prize_draw_rect(id: Variant, at: Vector2, size_scale: float) -> Rect2:
	var prize := Prizes.entry(id)
	if not prize.has("draw_ink"):
		return item_rect(id, at, size_scale)
	var target := ink_rect(id, at, size_scale)
	var ink: Rect2 = prize.draw_ink
	var scale := minf(target.size.x / ink.size.x, target.size.y / ink.size.y)
	var texture: Texture2D = prize.texture
	return Rect2(target.get_center() - ink.get_center() * scale, texture.get_size() * scale)


static func prize_under_hook(stock: Array, gantry: Vector2) -> int:
	var point := bed(gantry.x, gantry.y)
	var target := -1
	var front_row := -INF
	for i in stock.size():
		var p: Dictionary = stock[i]
		var grip := bed(p.x, p.y)
		# Prefer the grip directly under the hook when prizes overlap.
		if grip.distance_squared_to(point) <= 36.0: return i
		if float(p.y) >= front_row and ink_rect(p.item, grip, Cabinet.depth_scale(depth_at_floor(grip))).has_point(point):
			front_row = p.y
			target = i
	return target


static func grip_marker(s, at: Vector2, turned: bool) -> void:
	s.draw_arc(at, 4, 0, TAU, 12, INK, 3)
	s.draw_arc(at, 4, 0, TAU, 12, CREAM if turned else BRASS, 1.5)


static func depth_at_floor(ground: Vector2) -> float:
	return inverse_lerp(Cabinet.FLOOR_Y, Cabinet.project(Vector2(0,Cabinet.FLOOR_Y),1).y, ground.y)


static func grip_closure(phase: String, progress: float) -> float:
	match phase:
		"lift": return smoothstep(CONTACT, GRASPED, progress)
		"choice": return 1.0
		"carry": return 1.0 - smoothstep(ARRIVED, 1.0, progress)
		_: return 0.0


static func crane(s, head: Vector2, depth: float, closure: float, x: float) -> void:
	var left := Cabinet.rail_point(Cabinet.GLASS_LEFT+5,depth)
	var right := Cabinet.rail_point(Cabinet.GLASS_RIGHT-5,depth)
	var rail_y := left.y
	var scale := Cabinet.depth_scale(depth)
	box(s,left.x,rail_y-2,right.x-left.x,5*scale,INK)
	box(s,left.x,rail_y-1,right.x-left.x,1,BLUE)
	for end: Vector2 in [left,right]:
		box(s,end.x-3*scale,rail_y-3*scale,6*scale,7*scale,BLUE)
		box(s,end.x-2*scale,rail_y-2*scale,3*scale,2*scale,BRASS)
	plate(s,Rect2(Vector2(x,rail_y) - Vector2(17,7)*scale, Vector2(34,16)*scale),BLUE,CHROME)
	for dx in [-13,9]:
		box(s,x+dx*scale,rail_y+4*scale,7*scale,6*scale,INK)
		box(s,x+(dx+1)*scale,rail_y+4*scale,3*scale,2*scale,BRASS)
	var cable_top := rail_y + 10*scale
	var anchor := Vector2(x,cable_top)
	s.draw_line(anchor,head,INK,6*scale)
	s.draw_line(anchor,head,CHROME.darkened(0.35),2*scale)
	var cable := head-anchor
	for i in range(2,int(cable.length())-3,5):
		var link := anchor+cable.normalized()*i
		s.draw_rect(Rect2(link-Vector2(1,0),Vector2(3*scale,1)),CHROME)
	scale *= Cabinet.CLAW_SCALE
	plate(s,Rect2(head-Vector2(12,7)*scale,Vector2(24,15)*scale),BRASS,CREAM)
	var elbow_width := lerpf(26, 13, closure)
	var tip_width := lerpf(21, 4, closure)
	for side in [-1,1]:
		var elbow := head+Vector2(side*elbow_width,17)*scale
		var tip := head+Vector2(side*tip_width,FINGER_REACH)*scale
		var arm := PackedVector2Array([head+Vector2(side*6,4)*scale,elbow,tip,tip+Vector2(-side*4,-2)*scale])
		s.draw_polyline(arm,INK,7*scale)
		s.draw_polyline(arm,CHROME,3*scale)
		s.draw_circle(elbow,3*scale,BRASS)
	s.draw_line(head+Vector2(1,5)*scale,head+Vector2(3,24)*scale,BLUE,4*scale)


static func finger_offset(ground: Vector2) -> Vector2:
	return Vector2.DOWN * FINGER_REACH * Cabinet.CLAW_SCALE * Cabinet.depth_scale(depth_at_floor(ground))


static func raised_head(ground: Vector2) -> Vector2:
	return Vector2(ground.x, Cabinet.raised_head_y(depth_at_floor(ground)))


static func lift_head(origin: Vector2, progress: float) -> Vector2:
	var contact_y := origin.y - finger_offset(origin).y
	var raised_y := raised_head(origin).y
	var y := lerpf(raised_y, contact_y, smoothstep(0, CONTACT, progress)) if progress < CONTACT else lerpf(contact_y, raised_y, smoothstep(GRASPED, 1, progress))
	return Vector2(origin.x, y)


static func falling_prize(release: Vector2, landing: Vector2, progress: float) -> Vector2:
	var fall := clampf(progress / 0.83, 0, 1)
	var bounce := clampf((progress - 0.83) / 0.17, 0, 1)
	return Vector2(lerpf(release.x, landing.x, fall), lerpf(release.y, landing.y, fall*fall) - 4*sin(bounce*PI))


static func fall_into_chute(s, id: Variant, release: Vector2, scale: float, progress: float, home: Vector2i, show_grip_markers: bool) -> void:
	var fall := clampf(progress, 0, 1)
	var mouth := floor_point(mouth_for(home).get_center())
	var rim_y := floor_point(mouth_for(home).end).y
	var bottom := rim_y + item_rect(id, Vector2.ZERO, scale).size.y
	var at := Vector2(lerpf(release.x, mouth.x, smoothstep(0, 0.8, fall)), lerpf(release.y, bottom, fall*fall))
	var sprite := prize_draw_rect(id, at, scale)
	var visible_height := clampf(rim_y - sprite.position.y, 0, sprite.size.y)
	if visible_height <= 0: return
	var texture: Texture2D = Prizes.entry(id).texture
	var source := Rect2(Vector2.ZERO, texture.get_size())
	source.size.y *= visible_height / sprite.size.y
	sprite.size.y = visible_height
	s.draw_texture_rect_region(texture, sprite, source)
	if show_grip_markers and at.y + 4 < rim_y: grip_marker(s,at,true)


static func mechanism(s, state: Dictionary, m: Dictionary, now: int) -> int:
	var show_grip_markers := bool(state.get("show_grip_markers",false))
	var gantry: Vector2 = state.get("gantry", Vector2(m.x, m.y))
	var home := Variants.return_home(m)
	var stock := Variants.posed_stock(m,now)
	var flight := Motion.phase_progress(m,now)
	var track := return_position(Variants.return_start(m),flight,home) if m.phase == "carry" else gantry
	var pivot_ground := bed(track.x,track.y)
	var swing := Vector2.ZERO
	if m.phase == "aim": swing = state.get("swing",Vector2.ZERO)
	elif m.phase == "lift": swing = Motion.drop_offset(m,flight)
	var hook := track+swing
	var ground := bed(hook.x,hook.y)
	var depth := depth_at_floor(pivot_ground)
	var head := raised_head(ground)
	head.y = raised_head(pivot_ground).y + (ground.y-pivot_ground.y)*0.65
	var held := int(m.held)
	var lifted: bool = m.phase in ["choice","carry"] or (m.phase=="lift" and flight>=CONTACT)
	if m.phase == "lift":
		var lowered := lift_head(ground,flight)
		var drop_fraction := smoothstep(0,CONTACT,flight) if flight < CONTACT else 1.0-smoothstep(GRASPED,1,flight)
		head.y = lowered.y + (head.y-raised_head(ground).y)*(1.0-drop_fraction)
	elif m.phase == "idle" and not s.reduce_motion:
		head.x += sin(now/420.0)
	var turning: bool = m.get("variant","") == Variants.ORBIT
	s.surface_still("prizes",prizes.bind(s,state,m,stock,held if lifted else -1),[now if turning else 0,lifted])
	var shadow_scale := Cabinet.depth_scale(depth)
	var shadow_size := Vector2(54,21) * shadow_scale * Cabinet.CLAW_SCALE
	s.draw_texture_rect(CLAW_SHADOW, Rect2(ground - shadow_size*0.5, shadow_size), false)
	if m.phase in ["idle", "aim"]:
		var guide := Color(CREAM, 0.30)
		for arm in [Vector2(9,0), Vector2(-9,0), Vector2(0,6), Vector2(0,-6)]:
			var tip: Vector2 = arm * shadow_scale
			s.draw_line(ground + tip*0.4, ground + tip, guide, 1.0)
	if show_grip_markers:
		for i in stock.size():
			if lifted and i==held: continue
			var p: Dictionary = stock[i]
			grip_marker(s,bed(p.x,p.y),bool(p.turned))
	var target := prize_under_hook(stock, hook) if not lifted else held
	var attached := lifted and held>=0
	if attached:
		var prize: Dictionary = stock[held]
		var contact := gantry + Motion.drop_offset(m,CONTACT)
		var origin := bed(contact.x,contact.y)
		var catch_offset := (bed(prize.x, prize.y) - origin) / Cabinet.depth_scale(depth_at_floor(origin))
		var prize_scale := Cabinet.depth_scale(depth)
		var at := head + finger_offset(ground) + catch_offset * prize_scale
		var landing: Vector2i = state.slip_cell
		var rising: bool = m.phase=="lift"
		var release := ARRIVED
		if landing != Vector2i.ZERO:
			var slip := int(m.slip_roll)/100.0
			release = 0.56+0.19*slip if rising else slip
		elif m.phase == "carry":
			landing = home
		var entering_chute := false
		var id: Variant = prize.item
		if landing != Vector2i.ZERO and flight >= release:
			attached = false
			target = -1
			var release_track := gantry if rising else return_position(Variants.return_start(m), release,home)
			if rising: release_track += Motion.drop_offset(m,release)
			var release_ground := bed(release_track.x, release_track.y)
			var release_head := lift_head(release_ground, release) if rising else raised_head(release_ground)
			var release_scale := Cabinet.depth_scale(depth_at_floor(release_ground))
			var release_point := release_head + finger_offset(release_ground) + catch_offset * release_scale
			var fall := (flight-release) / minf(0.32,1.0-release)
			var rest := Variants.landing_point(m,Vector2(landing))
			var landing_ground := floor_point(mouth_for(home).get_center()) if landing == home else bed(rest.x,rest.y)
			prize_scale = lerpf(release_scale, Cabinet.depth_scale(depth_at_floor(landing_ground)), clampf(fall,0,1))
			entering_chute = landing == home
			if entering_chute:
				fall_into_chute(s, id, release_point, prize_scale, fall, home, show_grip_markers)
			else:
				at = falling_prize(release_point, landing_ground, fall)
		if not entering_chute:
			s.draw_texture_rect(Prizes.entry(id).texture,prize_draw_rect(id,at,prize_scale),false)
			if show_grip_markers: grip_marker(s,at,not attached)
	crane(s,head,depth,grip_closure(m.phase, flight),pivot_ground.x)
	for x in [42,379]:
		s.draw_line(Vector2(x,108),Vector2(x-10,124),Color(0.73,0.90,0.94,0.25),2)
	box(s,22,303,385,5,BLUE)
	box(s,24,304,380,1,CHROME)
	return target


static func prizes(s, state: Dictionary, m: Dictionary, stock: Array, held: int) -> void:
	var order := range(stock.size())
	order.sort_custom(func(a:int,b:int): return stock[a].y < stock[b].y)
	for i in order:
		var p: Dictionary = stock[i]
		if i==held: continue
		var pos := bed(p.x,p.y)
		var scale := Cabinet.depth_scale(depth_at_floor(pos))
		var sprite := item_rect(p.item,pos,scale)
		box(s,pos.x-sprite.size.x*0.38,sprite.end.y-2,sprite.size.x*0.76,3,INK)
		s.draw_texture_rect(Prizes.entry(p.item).texture,prize_draw_rect(p.item,pos,scale),false)
		if m.prompt=="claw_rock" and i==int(state.rock_target):
			var direction: Vector2i = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][int(m.dir)]
			var cell := (Vector2(p.x,p.y).round()+Vector2(direction)).clamp(Vector2.ONE,Vector2(10,5))
			var rest := Variants.landing_point(m,cell)
			var target := bed(rest.x,rest.y)
			s.draw_arc(target,8,0,TAU,12,CREAM,2)
		if m.phase in ["idle","aim"] and m.prompt=="":
			hit(s,ink_rect(p.item,pos,scale).grow(2),"claw_prize",i)


static func prize_tag(s, m: Dictionary, target: int) -> void:
	plate(s,TAG,INK,BRASS)
	label(s,"UNDER CLAW",Rect2(TAG.position + Vector2(3,1), Vector2(TAG.size.x-6,12)),9,TEAL)
	var name_text: String = Prizes.entry(m.stock[target].item).name if target >= 0 else "—"
	label(s,name_text,Rect2(TAG.position + Vector2(3,13), Vector2(TAG.size.x-6,17)),11,CREAM)
	if target >= 0 and m.phase in ["aim","idle"] and m.prompt == "":
		hit(s,TAG,"claw_inspect")


static func countdown(s, seconds: int, phase: String) -> void:
	plate(s,CLOCK,INK,CHROME)
	var caption := "AUTO CARRY" if phase == "choice" else "AUTO DROP"
	label(s,caption,Rect2(CLOCK.position+Vector2(1,1), Vector2(CLOCK.size.x-2,13)),9,CHROME)
	var light := RED.lightened(0.25) if seconds >= 0 and seconds <= 5 else CREAM
	var digits := clampi(seconds,0,99)
	for place in 2:
		var digit := floori(digits / 10.0) if place == 0 else digits % 10
		var mask: int = 0x40 if seconds < 0 else DIGIT_MASK[digit]
		var at := CLOCK.position + Vector2(15 + place*16,17)
		for i in SEGMENTS.size():
			var part: Rect2 = SEGMENTS[i]
			s.draw_rect(Rect2(at+part.position,part.size), light if (mask & (1 << i)) != 0 else SHADE.darkened(0.35))


static func control_shelf(s, kind: String, skin: Dictionary) -> void:
	var front_left := Cabinet.SHELF_LEFT
	var front_right := Cabinet.SHELF_RIGHT
	var back_left := Cabinet.shelf_back(front_left)
	var back_right := Cabinet.shelf_back(front_right)
	var lip := Vector2(0,9)
	var cheek_heel := Cabinet.project(front_right+lip,Cabinet.SHELF_DEPTH)
	poly(s,[front_right,back_right,cheek_heel,front_right+lip],skin.shadow)
	s.draw_line(cheek_heel,front_right+lip,INK,2)
	s.draw_line(back_right+Vector2(-2,8),front_right+Vector2(1,2),skin.metal.darkened(0.32),2)
	var finish := PackedColorArray([Color("#405c62"),Color("#344c55"),Color("#4b6970"),Color("#628184")])
	if kind == Variants.ORBIT:
		finish = PackedColorArray([Color("#444766"),Color("#363d59"),Color("#505574"),Color("#66688a")])
	elif kind == Variants.COUNT:
		finish = PackedColorArray([Color("#654539"),Color("#513932"),Color("#795143"),Color("#91684c")])
	s.draw_polygon(PackedVector2Array([back_left,back_right,front_right,front_left]),finish)
	if kind == Variants.ORBIT:
		for y in [314,318]:
			s.draw_polyline(PackedVector2Array([Vector2(111,y),Vector2(138,y),Vector2(148,y+8),Vector2(226,y+8),Vector2(235,y),Vector2(327,y)]),skin.metal,1)
			s.draw_circle(Vector2(111,y),2,skin.light)
		for x in range(124,245,10): box(s,x,356,1,4 if x%20==4 else 2,skin.light)
	elif kind == Variants.COUNT:
		for i in 7:
			var y := 315+i*7
			s.draw_polyline(PackedVector2Array([Vector2(24,y),Vector2(104,y-1),Vector2(156,y+1),Vector2(247,y-2),Vector2(329,y),Vector2(399,y-1)]),Color("#795441"),1)
		for y in [313,359]: s.draw_line(Vector2(23,y),Vector2(403,y),skin.metal,1)
		for x in [132,234]: CabinetSkin.star(s,Transform2D.IDENTITY,Vector2(x,344),5,skin.light)
	s.draw_line(back_left,back_right,INK,3)
	s.draw_line(back_left+Vector2(2,4),back_right+Vector2(-3,4),BLUE,2)
	s.draw_line(back_left+Vector2(2,5),front_left+Vector2(3,-2),CHROME.darkened(0.22),2)
	s.draw_line(back_right,front_right,INK,2)
	for row in 4:
		var slot := Vector2(174-row,328+row*5)
		s.draw_line(slot+Vector2.DOWN*2,slot+Vector2(42,2),Color("#789094"),1)
		s.draw_line(slot,slot+Vector2(42,0),Color("#2a4048"),2)
	for x in [20,387]: rivet(s,x,358)
	poly(s,[front_left,front_right,front_right+lip,front_left+lip],INK)
	box(s,5,366,front_right.x-6,2,skin.metal if kind in [Variants.ORBIT,Variants.COUNT] else CHROME)
	box(s,6,369,front_right.x-8,2,skin.shadow if kind in [Variants.ORBIT,Variants.COUNT] else BLUE)
	box(s,13,371,front_right.x-21,1,skin.metal.darkened(0.33))


static func deck_oval(s, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * radii)
	s.draw_colored_polygon(points, color)


static func joystick(s, lever: Vector2, skin: Dictionary) -> void:
	var home := STICK.get_center()
	var mount := home + Vector2(2,19)
	deck_oval(s,mount+Vector2(2,2),Vector2(32,11),Color("#314951"))
	deck_oval(s,mount,Vector2(32,11),INK)
	deck_oval(s,mount-Vector2(0,2),Vector2(30,9),CHROME)
	deck_oval(s,mount-Vector2(0,3),Vector2(27,7),BLUE)
	for dx in [-24,22]: rivet(s,roundi(mount.x)+dx,roundi(mount.y)-4)
	deck_oval(s,mount-Vector2(0,4),Vector2(14,6),INK)
	var knob := home + lever * Vector2(19,9)
	s.draw_line(mount+Vector2(0,3),knob,INK,9)
	s.draw_line(mount+Vector2(-1,2),knob-Vector2(1,0),CHROME,5)
	s.draw_circle(knob,21,INK)
	s.draw_circle(knob-Vector2(0,1),19,skin.enamel)
	s.draw_circle(knob-Vector2(2,4),16,skin.cap)
	box(s,knob.x-10,knob.y-13,8,3,CREAM)


static func controls(s, state: Dictionary, m: Dictionary, dial: int) -> void:
	var aim: bool = m.phase=="aim"
	var pending: bool = m.prompt!=""
	var cheat: bool = not state.disabled_cheats and not m.cheated
	var kind := str(m.get("variant",""))
	var skin := CabinetSkin.palette(kind)
	joystick(s,state.get("lever",Vector2.ZERO),skin)
	if (aim and not pending) or m.prompt=="claw_rock":
		s.surface_add_drag_hit(s._design_rect_to_board(STICK),"claw_stick")
	countdown(s,int(state.countdown_seconds),str(m.phase))
	if m.prompt in ["claw_rock","claw_hold"]:
		plate(s,METER,INK,BRASS)
		for i in 8:
			var cell := Rect2(151+i*12,329,10,8)
			s.draw_rect(cell,TEAL if i in [3,4] else BLUE)
			if i==dial: s.draw_rect(cell.grow(1),CREAM,false,2)
		label(s,"STEP DIAL",Rect2(148,340,102,14),11,TEAL)
		hit(s,METER,"claw_step")
	var action := "claw_confirm" if pending else ("claw_drop" if aim else ("claw_carry" if m.phase=="choice" else ""))
	var cap := "DROP"
	if pending: cap = {"claw_forfeit":"FORFEIT","claw_rock":"ROCK","claw_hold":"HOLD"}.get(m.prompt,"DROP")
	elif m.phase=="choice": cap="CARRY"
	var center := PLUNGER.get_center()
	deck_oval(s,center+Vector2(1,7),Vector2(25,17),INK)
	deck_oval(s,center+Vector2(0,4),Vector2(24,16),BRASS)
	deck_oval(s,center+Vector2(0,2),Vector2(21,15),skin.enamel if action!="" else INK)
	deck_oval(s,center-Vector2(0,1),Vector2(20,14),skin.cap if action!="" else skin.shadow)
	label(s,cap,PLUNGER,12,CREAM)
	hit(s,PLUNGER,action)
	plate(s,Rect2(4,156,16,79),skin.shadow,skin.metal)
	box(s,6,168,9,49,INK)
	box(s,4,171,7,40,CHROME)
	box(s,4,175,2,32,CREAM)
	label(s,"ROCK",Rect2(1,221,23,12),8,CREAM)
	if cheat and aim and m.prompt in ["","claw_rock"]: hit(s,TRAY,"claw_cancel" if pending else "claw_rock")
	plate(s,COIN,Color("#4d5155"),CHROME)
	plate(s,Rect2(27,404,16,25),INK,BRASS)
	box(s,33,407,4,17,CHROME)
	box(s,34,409,2,12,INK)
	label(s,"$5",Rect2(45,402,47,16),13,CREAM)
	var waiting := int(m.get("queued_plays",0))
	var coin_label := "PLAY" if m.phase == "idle" else "+1 PLAY"
	if waiting > 0: coin_label = "%d QUEUED" % waiting
	label(s,coin_label,Rect2(44,418,50,12),9,TEAL if waiting > 0 else CREAM)
	if not pending and state.can_add_play: hit(s,COIN,"claw_play")
	plate(s,Rect2(105,401,127,32),skin.shadow,skin.metal)
	plate(s,Rect2(110,404,117,25),INK,CHROME)
	for i in 3: box(s,114,406+i*3,109,2,BLUE.darkened(i*0.13))
	label(s,"PRIZE RETURN",Rect2(111,414,115,14),10,CREAM)
	plate(s,RELAY,skin.shadow,skin.metal)
	box(s,247,408,17,18,INK)
	s.draw_line(Vector2(255,424),Vector2(261 if m.armed else 250,408),CHROME,4)
	label(s,"RELAY",Rect2(264,403,55,13),10,CREAM)
	label(s,"ARMED" if m.armed else "OFF",Rect2(264,416,55,13),9,TEAL)
	if cheat and ((aim and not pending) or m.phase=="choice") and m.prompt!="claw_forfeit":
		hit(s,RELAY,"claw_cancel" if pending else ("claw_hold" if m.phase=="choice" else "claw_arm"))
	plate(s,EXIT,skin.shadow,skin.metal)
	label(s,"CANCEL" if pending else "LEAVE",EXIT,12,CREAM)
	hit(s,EXIT,"claw_cancel" if pending else "surface_back")


static func readout(s, state: Dictionary, m: Dictionary, now: int) -> void:
	plate(s,Rect2(17,375,395,25),INK,BRASS)
	var text := str(m.message)
	if m.prompt in ["claw_rock","claw_hold"]:
		var gaze_time := int(s.observer_clock.call()) if s.observer_clock.is_valid() else now
		var seen := Observer.witnessed(state.room_observer,gaze_time)
		var risk := int(state.risk_watched if seen else state.risk_away)
		var direction: String = ["left","right","back","forward"][int(m.dir)]
		text = ("%s • Heat %d to %d. " % ["Watching" if seen else "Looking away",state.shown_heat,risk]) + ("Rock "+direction+"?" if m.prompt=="claw_rock" else "Hold the relay?")
		if risk==100: text += " Police at 100."
	elif m.prompt=="claw_forfeit":
		text = "Forfeit this play and cancel queued plays?" if int(m.get("queued_plays",0)) > 0 else "Leave this paid play? Press FORFEIT to spend the $5 or CANCEL to stay."
	elif m.phase=="idle" and m.stock.is_empty(): text="All eligible prizes collected."
	elif m.phase=="idle" and int(state.cash)<=5: text="A drop costs $5. You need more than $5 to play."
	var lines := PackedStringArray([""])
	for word in text.replace("•","·").split(" "):
		var last := lines.size()-1
		if lines[last].length()+word.length()>60 and last<2: lines.append(word)
		else: lines[last] += (" " if not lines[last].is_empty() else "")+word
	var h := 23.0/lines.size()
	for i in lines.size(): label(s,lines[i],Rect2(21,376+i*h,387,h),9 if lines.size()>2 else 11,CREAM if m.prompt!="" else TEAL)


static func draw(s, state: Dictionary) -> bool:
	var m: Dictionary = state.get("claw",{})
	if m.is_empty(): return false
	var now := int(s.surface_simulation_time_msec())
	s.surface_begin_design_space(DESIGN)
	var kind := str(m.get("variant",""))
	var wheel_phase := CabinetSkin.roulette_phase(m,now) if kind == Variants.COUNT else 0.0
	s.surface_still("cabinet",func() -> void:
		body(s,kind)
		window(s,m,wheel_phase),wheel_phase)
	var target := mechanism(s,state,m,now)
	s.surface_still("trim",trim.bind(s,kind))
	s.surface_still("tag",prize_tag.bind(s,m,target),target)
	s.surface_still("shelf",control_shelf.bind(s,kind,CabinetSkin.palette(kind)))
	var asking: bool = m.prompt in ["claw_rock","claw_hold"]
	var dial := 0 if not asking else int(m.step) if int(m.get("step",-1))>=0 else floori(now/200.0)%8
	s.surface_still("controls",controls.bind(s,state,m,dial),[dial,state.get("lever",Vector2.ZERO),state.countdown_seconds])
	if asking: readout(s,state,m,now)
	else: s.surface_still("readout",readout.bind(s,state,m,now))
	return true


static func clock(s) -> float:
	return 0.0 if s.reduce_motion else int(s.surface_simulation_time_msec())/1000.0
