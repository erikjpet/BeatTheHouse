extends RefCounted

const Style := preload("res://scripts/ui/visual_style.gd")
const Observer := preload("res://scripts/core/room_observer.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")
const CLAW_SHADOW := preload("res://assets/art/games/claw_shadow.tres")
const TAG := Rect2(266,51,136,31)
const CLOCK := Rect2(263,321,58,41)
const DIGIT_MASK := [0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
const SEGMENTS := [Rect2(2,0,7,2),Rect2(9,2,2,6),Rect2(9,10,2,6),Rect2(2,16,7,2),
	Rect2(0,10,2,6),Rect2(0,2,2,6),Rect2(2,8,7,2)]
const PRIZE_SCALE := 1.4
const FINGER_REACH := 30.0
const CONTACT := 0.38
const GRASPED := 0.48
const HOME := Vector2i(0, 5)
const CHUTE_MOUTH := Rect2(30, 267, 46, 32)
const CHUTE_LIP := 4.0
const ARRIVED := 0.82
const DESIGN := Vector2(450,440)
# Cabinet coordinates describe the front elevation. Depth runs from the glass
# at 0 to the back wall at 1, looking down and in from the player's right.
const VANISHING_POINT := Vector2(562, -252)
const REAR_SCALE := 0.85
const FLOOR_Y := 303.0
const RAIL_Y := 158.0
const BED_BACK := 158.0
const BED_FRONT := 303.0
const GLASS_LEFT := 25.0
const GLASS_RIGHT := 405.0
const SHELF_DEPTH := 0.21
const STICK := Rect2(13,298,132,66)
const PLUNGER := Rect2(326,309,75,54)
const COIN := Rect2(22,401,74,32)
const METER := Rect2(145,323,108,36)
const RELAY := Rect2(242,401,80,32)
const TRAY := Rect2(1,154,25,90)
const EXIT := Rect2(331,401,79,32)
const INK := Color("#131521")
const SHADE := Color("#422635")
const ENAMEL := Color("#984451")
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


static func project(point: Vector2, depth: float) -> Vector2:
	return point.lerp(VANISHING_POINT, depth * (1.0 - REAR_SCALE))


static func depth_scale(depth: float) -> float:
	return lerpf(1.0, REAR_SCALE, depth)


# A sheet or strip running front-to-back, between two front-elevation points.
static func depth_panel(s, a: Vector2, b: Vector2, near: float, far: float, color: Color) -> void:
	poly(s,[project(a,near),project(b,near),project(b,far),project(a,far)],color)


static func body(s) -> void:
	for x in [32,383]:
		box(s,x,429,16,10,INK)
		box(s,x+3,433,10,4,BLUE)
	var side_top := Vector2(418,48)
	var side_foot := Vector2(418,434)
	depth_panel(s,side_top,side_foot,0,1,SHADE)
	s.draw_line(project(side_top,1),project(side_foot,1),INK,3)
	depth_panel(s,Vector2(418,307),Vector2(418,313),0,1,ENAMEL)
	for y in range(382,416,6):
		var slot := Vector2(418,y)
		s.draw_line(project(slot,0.18),project(slot,0.78),INK,2)
	plate(s,Rect2(12,82,406,352),ENAMEL,BRASS)
	box(s,19,434,390,2,BRASS)


static func trim(s, t: float) -> void:
	# The side glass and the front mullion sit in front of the mechanism.
	var side_top := Vector2(418,87)
	var side_sill := Vector2(418,FLOOR_Y)
	depth_panel(s,side_top,side_sill,0,1,Color(0.30,0.54,0.61,0.16))
	for edge in [side_top,side_sill]:
		s.draw_line(edge,project(edge,1),INK,4)
		s.draw_line(edge,project(edge,1),BLUE,2)
	s.draw_line(project(side_top,1),project(side_sill,1),CHROME.darkened(0.35),2)
	for x in [14,411]:
		box(s,x,84,6,348,SHADE)
		box(s,x+1,87,2,216,CHROME)
		for y in [91,297,373,425]: rivet(s,x,y)
	# Pressed metal roof, attached to the same top corners as the side skin.
	var left := Vector2(12,48)
	var right := Vector2(418,48)
	depth_panel(s,left,right,0,1,Color("#51676b"))
	depth_panel(s,left,right,0.93,1,CHROME)
	depth_panel(s,left,right,0.04,0.10,BLUE)
	for x in [24,401]:
		s.draw_line(project(Vector2(x,48),0.14),project(Vector2(x,48),0.91),BLUE,2)
	for i in 5:
		var depth := 0.29 + i*0.09
		s.draw_line(project(Vector2(304,48),depth),project(Vector2(365,48),depth),INK,2)
	s.draw_line(right,project(right,1),BRASS,2)
	plate(s,Rect2(10,47,410,41),SHADE,CHROME)
	plate(s,Rect2(17,47,397,38),RED,BRASS)
	plate(s,Rect2(25,45,382,39),Color("#204850"),CREAM)
	for i in 19:
		var x := 30+i*20
		var lit := posmod(i-floori(t*3.2),5) in [0,1]
		box(s,x,48,5,2,CREAM if lit else BRASS)
		box(s,x,80,5,2,CREAM if lit else BRASS)
	label(s,"LAST STOP",Rect2(34,51,100,28),17,CREAM)
	label(s,"CLAW",Rect2(135,48,116,34),28,CREAM)


static func bed_plan(x: float, y: float) -> Vector2:
	# Keep the original stock layout and the narrow lane at the chute in bed space.
	var inset := maxf(1.0-x, 0.0)*6
	return Vector2(82+(x-1)*30.5+(y-3)*(x-5.5)*0.4+inset,173+(y-1)*27.5)


static func floor_depth(plan_y: float) -> float:
	return inverse_lerp(BED_FRONT, BED_BACK, plan_y)


static func floor_point(plan: Vector2) -> Vector2:
	return project(Vector2(plan.x,FLOOR_Y), floor_depth(plan.y))


static func bed(x: float, y: float) -> Vector2:
	return floor_point(bed_plan(x,y))


static func chute_catches(impact: Vector2) -> bool:
	return CHUTE_MOUTH.grow(CHUTE_LIP).has_point(bed_plan(impact.x, impact.y))


static func draw_chute(s) -> void:
	var left := Vector2(CHUTE_MOUTH.position.x, FLOOR_Y)
	var right := Vector2(CHUTE_MOUTH.end.x, FLOOR_Y)
	var near := floor_depth(CHUTE_MOUTH.end.y)
	var far := floor_depth(CHUTE_MOUTH.position.y)
	depth_panel(s,left,right,near,far,INK)
	depth_panel(s,left+Vector2.RIGHT*2,right-Vector2.RIGHT*2,near+0.013,far-0.013,Color("#211e27"))
	s.draw_line(project(left,far),project(right,far),BRASS,2)
	s.draw_line(project(left,far),project(left,near),BLUE.darkened(0.2),2)
	s.draw_line(project(left,near),project(right,near),CHROME.darkened(0.25),2)
	label(s,"CHUTE",Rect2(floor_point(CHUTE_MOUTH.get_center())-Vector2(21,6),Vector2(42,12)),8,BRASS)


static func window(s, t: float) -> void:
	var left := Vector2(GLASS_LEFT,FLOOR_Y)
	var right := Vector2(GLASS_RIGHT,FLOOR_Y)
	var back_left := project(left,1)
	var back_right := project(right,1)
	var back_top := project(Vector2(GLASS_LEFT,85),1)
	s.draw_rect(Rect2(back_top,back_right-back_top),Color("#24384a"))

	# The sunset is printed on the back wall and meets the rear edge of the bed.
	var mural := Transform2D(0.0, Vector2.ONE*REAR_SCALE, 0.0, back_left - Vector2(GLASS_LEFT,164)*REAR_SCALE)
	s.draw_rect(mural*Rect2(25,118,380,46),Color("#714953"))
	s.draw_circle(mural*Vector2(312,111),23*REAR_SCALE,Color("#e9a566"))
	for y in [114,121,128]: s.draw_rect(mural*Rect2(288,y,48,2),Color("#84535b"))
	s.draw_colored_polygon(mural*PackedVector2Array([Vector2(25,150),Vector2(65,129),Vector2(107,144),Vector2(170,116),Vector2(211,139),Vector2(258,124),Vector2(305,145),Vector2(360,126),Vector2(405,145),Vector2(405,164),Vector2(25,164)]),Color("#444053"))
	s.draw_colored_polygon(mural*PackedVector2Array([Vector2(25,157),Vector2(89,139),Vector2(135,158),Vector2(221,142),Vector2(281,160),Vector2(337,145),Vector2(405,158),Vector2(405,164),Vector2(25,164)]),Color("#363649"))
	s.draw_rect(mural*Rect2(44,136,3,28),INK)
	s.draw_rect(mural*Rect2(38,132,29,12),SHADE)
	s.draw_rect(mural*Rect2(41,135,22,2),CREAM)
	for i in 6: s.draw_rect(mural*Rect2(70+i*7,157,5,5),BRASS if i%2==0 else RED)
	for i in 4: s.draw_rect(mural*Rect2(137+i*64,85+(i%2)*11,2,2),Color("#a5a4a0"))

	# Through the front glass the inside of the left wall is visible.
	var left_top := Vector2(GLASS_LEFT,85)
	s.draw_polygon(PackedVector2Array([left_top,back_top,back_left,left]),
			PackedColorArray([Color("#273744"),Color("#314953"),Color("#41505b"),Color("#2d3c48")]))
	for y in [107,247,296]:
		var seam := Vector2(GLASS_LEFT,y)
		s.draw_line(seam,project(seam,1),BLUE.darkened(0.35),2)
	s.draw_line(back_top,back_left,BLUE,3)

	# The flocked floor, chute, and both tracks share the same depth direction.
	s.draw_polygon(PackedVector2Array([back_left,back_right,right,left]),
			PackedColorArray([Color("#474851"),Color("#484951"),Color("#5a555e"),Color("#58545c")]))
	for i in 132:
		var fleck := Vector2(28+posmod(i*89,369), BED_BACK+2+posmod(i*31,140))
		var pos := floor_point(fleck)
		var scale := depth_scale(floor_depth(fleck.y))
		box(s,pos.x,pos.y,(3+i%6)*scale,1.5*scale,[Color("#68636b"),Color("#424850"),Color("#777078")][i%3])
	s.draw_line(back_left,back_right,INK,2)
	s.draw_line(left,back_left,CHROME.darkened(0.35),2)
	s.draw_line(right,back_right,BLUE,2)
	draw_chute(s)
	for x in [GLASS_LEFT+5, GLASS_RIGHT-5]:
		var rail := Vector2(x,RAIL_Y)
		s.draw_line(rail,project(rail,1),INK,5)
		s.draw_line(rail,project(rail,1),BLUE,2)
		for depth in [0.04,0.5,0.96]:
			var foot := project(rail,depth)
			s.draw_rect(Rect2(foot-Vector2(2,1),Vector2(4,3)),BRASS)
	var lamp := 0.62+0.12*sin(t*2.0)
	box(s,25,88,380,3,INK)
	box(s,28,89,374,1,Color(0.71,0.94,0.89,lamp))


static func return_position(gantry: Vector2, progress: float) -> Vector2:
	return gantry.lerp(Vector2(HOME), smoothstep(0, ARRIVED, progress))


static func item_rect(id: int, at: Vector2, scale: float) -> Rect2:
	var dims: Vector2 = (Prizes.ALL[id].sprite_size * PRIZE_SCALE * scale).round()
	return Rect2((at - Vector2(dims.x * 0.5, dims.y * 0.64)).round(), dims)


static func ink_rect(id: int, at: Vector2, size_scale: float) -> Rect2:
	var sprite := item_rect(id, at, size_scale)
	var ink: Rect2 = Prizes.ALL[id].ink
	var scale := sprite.size / 32.0
	return Rect2(sprite.position + ink.position * scale, ink.size * scale)


static func prize_under_hook(stock: Array, gantry: Vector2) -> int:
	var point := bed(gantry.x, gantry.y)
	var target := -1
	var front_row := -1
	for i in stock.size():
		var p: Dictionary = stock[i]
		var grip := bed(p.x, p.y)
		# A visible grip marker identifies its own prize even in an overlapping pile.
		if grip.distance_squared_to(point) <= 36.0: return i
		if int(p.y) >= front_row and ink_rect(int(p.item), grip, depth_scale(depth_at_floor(grip))).has_point(point):
			front_row = int(p.y)
			target = i
	return target


static func grip_marker(s, at: Vector2, turned: bool) -> void:
	s.draw_arc(at, 4, 0, TAU, 12, INK, 3)
	s.draw_arc(at, 4, 0, TAU, 12, CREAM if turned else BRASS, 1.5)


static func depth_at_floor(ground: Vector2) -> float:
	return inverse_lerp(FLOOR_Y, project(Vector2(0,FLOOR_Y),1).y, ground.y)


static func grip_closure(phase: String, progress: float) -> float:
	match phase:
		"lift": return smoothstep(CONTACT, GRASPED, progress)
		"choice": return 1.0
		"carry": return 1.0 - smoothstep(ARRIVED, 1.0, progress)
		_: return 0.0


static func crane(s, head: Vector2, depth: float, closure: float) -> void:
	var x := head.x
	var left := project(Vector2(GLASS_LEFT+5,RAIL_Y),depth)
	var right := project(Vector2(GLASS_RIGHT-5,RAIL_Y),depth)
	var rail_y := left.y
	var scale := depth_scale(depth)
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
	box(s,x-3*scale,cable_top,6*scale,maxf(0,head.y-cable_top),INK)
	for y in range(roundi(cable_top)+1,int(head.y)-4,5): box(s,x-2*scale,y,4*scale,2,CHROME)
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
	return Vector2.DOWN * FINGER_REACH * depth_scale(depth_at_floor(ground))


static func raised_head(ground: Vector2) -> Vector2:
	var scale := depth_scale(depth_at_floor(ground))
	return ground - Vector2.DOWN * (FLOOR_Y - RAIL_Y - 38.0) * scale


static func lift_head(origin: Vector2, progress: float) -> Vector2:
	var contact_y := origin.y - finger_offset(origin).y
	var raised_y := raised_head(origin).y
	var y := lerpf(raised_y, contact_y, smoothstep(0, CONTACT, progress)) if progress < CONTACT else lerpf(contact_y, raised_y, smoothstep(GRASPED, 1, progress))
	return Vector2(origin.x, y)


static func falling_prize(release: Vector2, landing: Vector2, progress: float) -> Vector2:
	var fall := clampf(progress / 0.83, 0, 1)
	var bounce := clampf((progress - 0.83) / 0.17, 0, 1)
	return Vector2(lerpf(release.x, landing.x, fall), lerpf(release.y, landing.y, fall*fall) - 4*sin(bounce*PI))


static func fall_into_chute(s, id: int, release: Vector2, scale: float, progress: float) -> void:
	var fall := clampf(progress, 0, 1)
	var mouth := floor_point(CHUTE_MOUTH.get_center())
	var rim_y := floor_point(CHUTE_MOUTH.end).y
	var bottom := rim_y + item_rect(id, Vector2.ZERO, scale).size.y
	var at := Vector2(lerpf(release.x, mouth.x, smoothstep(0, 0.8, fall)), lerpf(release.y, bottom, fall*fall))
	var sprite := item_rect(id, at, scale)
	var visible_height := clampf(rim_y - sprite.position.y, 0, sprite.size.y)
	if visible_height <= 0: return
	var texture: Texture2D = Prizes.ALL[id].texture
	var source := Rect2(Vector2.ZERO, texture.get_size())
	source.size.y *= visible_height / sprite.size.y
	sprite.size.y = visible_height
	s.draw_texture_rect_region(texture, sprite, source)
	if at.y + 4 < rim_y: grip_marker(s,at,true)


static func mechanism(s, state: Dictionary, m: Dictionary, now: int) -> int:
	var gantry: Vector2 = state.get("gantry", Vector2(m.x, m.y))
	var origin := bed(gantry.x, gantry.y)
	var flight := clampf((now - int(m.get("started",now))) / maxf(1, int(m.due) - int(m.get("started",now))), 0, 1)
	var track := return_position(gantry, flight) if m.phase == "carry" else gantry
	var ground := bed(track.x, track.y)
	var depth := depth_at_floor(ground)
	var head := raised_head(ground)
	var held := int(m.held)
	var lifted: bool = m.phase in ["choice","carry"] or (m.phase=="lift" and flight>=CONTACT)
	if m.phase=="lift":
		head = lift_head(origin, flight)
	elif m.phase == "idle" and not s.reduce_motion:
		head.x += sin(now/420.0)*1.2
	for row in range(1,6):
		for i in m.stock.size():
			var p: Dictionary = m.stock[i]
			if int(p.y)!=row or (lifted and i==held): continue
			var pos := bed(int(p.x),row)
			var scale := depth_scale(depth_at_floor(pos))
			var sprite := item_rect(int(p.item),pos,scale)
			box(s,pos.x-sprite.size.x*0.38,sprite.end.y-2,sprite.size.x*0.76,3,INK)
			s.draw_texture_rect(Prizes.ALL[int(p.item)].texture,sprite,false)
			if m.prompt=="claw_rock" and i==int(state.rock_target):
				var direction: Vector2i = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][int(m.dir)]
				var target := bed(clampi(int(p.x)+direction.x,1,10),clampi(row+direction.y,1,5))
				s.draw_arc(target,8,0,TAU,12,CREAM,2)
			if m.phase in ["idle","aim"] and m.prompt=="":
				hit(s,ink_rect(int(p.item),pos,scale).grow(2),"claw_prize",i)
	var shadow_size := Vector2(54,21) * depth_scale(depth)
	s.draw_texture_rect(CLAW_SHADOW, Rect2(ground - shadow_size*0.5, shadow_size), false)
	# Draw the brass pickup eyes last so the next row cannot hide a target.
	for i in m.stock.size():
		if lifted and i==held: continue
		var p: Dictionary = m.stock[i]
		grip_marker(s,bed(p.x,p.y),bool(p.turned))
	var target := prize_under_hook(m.stock, gantry) if not lifted else held
	var attached := lifted and held>=0
	if attached:
		var prize: Dictionary = m.stock[held]
		# Keep the point the fingers actually caught, including off-center catches.
		var catch_offset := (bed(prize.x, prize.y) - origin) / depth_scale(depth_at_floor(origin))
		var prize_scale := depth_scale(depth)
		var at := head + finger_offset(ground) + catch_offset * prize_scale
		var landing: Vector2i = state.slip_cell
		var rising: bool = m.phase=="lift"
		var release := ARRIVED
		if landing != Vector2i.ZERO:
			var slip := int(m.slip_roll)/100.0
			release = 0.56+0.19*slip if rising else slip
		elif m.phase == "carry":
			landing = HOME
		var entering_chute := false
		var id := int(prize.item)
		if landing != Vector2i.ZERO and flight >= release:
			attached = false
			target = -1
			var release_track := gantry if rising else return_position(gantry, release)
			var release_ground := bed(release_track.x, release_track.y)
			var release_head := lift_head(origin, release) if rising else raised_head(release_ground)
			var release_scale := depth_scale(depth_at_floor(release_ground))
			var release_point := release_head + finger_offset(release_ground) + catch_offset * release_scale
			var fall := (flight-release) / minf(0.32,1.0-release)
			var landing_ground := floor_point(CHUTE_MOUTH.get_center()) if landing == HOME else bed(landing.x,landing.y)
			prize_scale = lerpf(release_scale, depth_scale(depth_at_floor(landing_ground)), clampf(fall,0,1))
			entering_chute = landing == HOME
			if entering_chute:
				fall_into_chute(s, id, release_point, prize_scale, fall)
			else:
				at = falling_prize(release_point, landing_ground, fall)
		if not entering_chute:
			s.draw_texture_rect(Prizes.ALL[id].texture,item_rect(id,at,prize_scale),false)
			grip_marker(s,at,not attached)
	crane(s,head,depth,grip_closure(m.phase, flight))
	for x in [42,379]:
		s.draw_line(Vector2(x,108),Vector2(x-10,124),Color(0.73,0.90,0.94,0.25),2)
	box(s,22,303,385,5,BLUE)
	box(s,24,304,380,1,CHROME)
	return target


static func prize_tag(s, m: Dictionary, target: int) -> void:
	plate(s,TAG,INK,BRASS)
	label(s,"UNDER CLAW",Rect2(TAG.position + Vector2(3,1), Vector2(TAG.size.x-6,12)),9,TEAL)
	var name_text: String = Prizes.ALL[int(m.stock[target].item)].name if target >= 0 else "â€”"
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


static func control_shelf(s) -> void:
	# The deck rises toward the glass. Its rear corners use the roof's sightlines.
	var front_left := Vector2(4,365)
	var front_right := Vector2(412,365)
	var back_left := project(Vector2(front_left.x,326),SHELF_DEPTH)
	var back_right := project(Vector2(front_right.x,326),SHELF_DEPTH)
	var lip := Vector2(0,9)
	var cheek_heel := project(front_right+lip,SHELF_DEPTH)
	poly(s,[front_right,back_right,cheek_heel,front_right+lip],SHADE)
	s.draw_line(cheek_heel,front_right+lip,INK,2)
	s.draw_line(back_right+Vector2(-2,8),front_right+Vector2(1,2),BRASS.darkened(0.32),2)
	s.draw_polygon(PackedVector2Array([back_left,back_right,front_right,front_left]),
			PackedColorArray([Color("#405c62"),Color("#344c55"),Color("#4b6970"),Color("#628184")]))
	s.draw_line(back_left,back_right,INK,3)
	s.draw_line(back_left+Vector2(2,4),back_right+Vector2(-3,4),BLUE,2)
	s.draw_line(back_left+Vector2(2,5),front_left+Vector2(3,-2),CHROME.darkened(0.22),2)
	s.draw_line(back_right,front_right,INK,2)
	# The recessed speaker slots follow the rake of the panel.
	for row in 4:
		var slot := Vector2(174-row,328+row*5)
		s.draw_line(slot+Vector2.DOWN*2,slot+Vector2(42,2),Color("#789094"),1)
		s.draw_line(slot,slot+Vector2(42,0),Color("#2a4048"),2)
	for x in [20,387]: rivet(s,x,358)
	poly(s,[front_left,front_right,front_right+lip,front_left+lip],INK)
	box(s,5,366,front_right.x-6,2,CHROME)
	box(s,6,369,front_right.x-8,2,BLUE)
	box(s,13,371,front_right.x-21,1,BRASS.darkened(0.33))


static func deck_oval(s, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * radii)
	s.draw_colored_polygon(points, color)


static func joystick(s, lever: Vector2) -> void:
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
	s.draw_circle(knob-Vector2(0,1),19,ENAMEL)
	s.draw_circle(knob-Vector2(2,4),16,RED)
	box(s,knob.x-10,knob.y-13,8,3,CREAM)


static func controls(s, state: Dictionary, m: Dictionary, now: int) -> void:
	var aim: bool = m.phase=="aim"
	var pending: bool = m.prompt!=""
	var cheat: bool = not state.disabled_cheats and not m.cheated
	control_shelf(s)
	joystick(s, state.get("lever",Vector2.ZERO))
	if (aim and not pending) or m.prompt=="claw_rock":
		s.surface_add_drag_hit(s._design_rect_to_board(STICK),"claw_stick")
	countdown(s,int(state.countdown_seconds),str(m.phase))
	if m.prompt in ["claw_rock","claw_hold"]:
		plate(s,METER,INK,BRASS)
		var dial := int(m.step) if int(m.get("step",-1))>=0 else floori(now/200.0)%8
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
	deck_oval(s,center+Vector2(0,2),Vector2(21,15),ENAMEL if action!="" else INK)
	deck_oval(s,center-Vector2(0,1),Vector2(20,14),RED if action!="" else SHADE)
	label(s,cap,PLUNGER,12,CREAM)
	hit(s,PLUNGER,action)
	plate(s,Rect2(4,156,16,79),SHADE,BRASS)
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
	label(s,"PLAY",Rect2(45,418,47,12),9,CREAM)
	if m.phase=="idle" and not m.stock.is_empty() and int(state.cash)>5: hit(s,COIN,"claw_play")
	plate(s,Rect2(105,401,127,32),SHADE,BRASS)
	plate(s,Rect2(110,404,117,25),INK,CHROME)
	for i in 3: box(s,114,406+i*3,109,2,BLUE.darkened(i*0.13))
	label(s,"PRIZE RETURN",Rect2(111,414,115,14),10,CREAM)
	plate(s,RELAY,SHADE,BRASS)
	box(s,247,408,17,18,INK)
	s.draw_line(Vector2(255,424),Vector2(261 if m.armed else 250,408),CHROME,4)
	label(s,"RELAY",Rect2(264,403,55,13),10,CREAM)
	label(s,"ARMED" if m.armed else "OFF",Rect2(264,416,55,13),9,TEAL)
	if cheat and ((aim and not pending) or m.phase=="choice") and m.prompt!="claw_forfeit":
		hit(s,RELAY,"claw_cancel" if pending else ("claw_hold" if m.phase=="choice" else "claw_arm"))
	plate(s,EXIT,SHADE,BRASS)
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
		text = ("%s â€¢ Heat %d to %d. " % ["Watching" if seen else "Looking away",state.shown_heat,risk]) + ("Rock "+direction+"?" if m.prompt=="claw_rock" else "Hold the relay?")
		if risk==100: text += " Police at 100."
	elif m.prompt=="claw_forfeit": text="Leave this paid play? Press FORFEIT to spend the $5 or CANCEL to stay."
	elif m.phase=="idle" and m.stock.is_empty(): text="All eligible prizes collected."
	elif m.phase=="idle" and int(state.cash)<=5: text="A drop costs $5. You need more than $5 to play."
	var lines := PackedStringArray([""])
	for word in text.replace("â€¢","Â·").split(" "):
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
	var t := 0.0 if s.reduce_motion else now/1000.0
	body(s)
	window(s,t)
	var target := mechanism(s,state,m,now)
	trim(s,t)
	prize_tag(s,m,target)
	controls(s,state,m,now)
	readout(s,state,m,now)
	return true
