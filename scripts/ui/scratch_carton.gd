extends RefCounted

const Profile := preload("res://scripts/ui/scratch_opening_profile.gd")
const Print := preload("res://scripts/ui/scratch_wrapper_print.gd")

# World units are carton widths. Y runs from the hinge towards the player; Z is height.
const DEPTH := 0.68
const RIM := 0.152
const PAPER := 0.062
const PACK_TOP := 0.110
const COVER := Rect2(-0.012,-0.012,1.024,0.704)
const SHELL := Rect2(0,0,1,DEPTH)
const FACE_UV := [Vector2(0.045,0.008),Vector2(0.955,0.008),Vector2(0.988,0.751),Vector2(0.013,0.751)]
const WALL_UV := Rect2(0.030,0.866,0.940,0.115)
const SKIRT_UV := Rect2(0.025,0.759,0.950,0.089)
const UNIT := Rect2(0,0,1,1)
const TRAY_INK := Color("#263755")
const WELL_INK := Color("#55544f")

static func project(x: float, y: float, z: float) -> Vector2:
	# Fixed camera, 14 degrees left of center and 47 degrees above the counter.
	var across := x-0.5
	var depth := y-DEPTH*0.5
	var forward := -0.2377*across+0.9713*depth
	var perspective := 4.6/(4.6-0.6822*forward-0.7311*z)
	return Vector2(0.512,0.643)+Vector2(0.9713*across+0.2377*depth, (0.7311*forward-0.6822*z)*712.0/550.0)*0.77*perspective

static func lid_point(x: float, y: float, h: float, lift: float) -> Vector2:
	var angle := lift*1.60
	var depth := y-COVER.position.y
	return project(x,COVER.position.y+depth*cos(angle)-h*sin(angle),RIM+depth*sin(angle)+h*cos(angle))

static func lid_grip(lift: float, across := 0.50) -> Vector2:
	return lid_point(across,COVER.end.y,0.0,lift)

static func tab_grip(peel: float) -> Vector2:
	var fold := peel*2.58
	return lid_point(0.50,COVER.end.y+0.066*sin(fold),PAPER-0.099*cos(fold),0.0)

static func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])

static func _plane(rect: Rect2, z: float) -> PackedVector2Array:
	var quad := _corners(rect)
	for k in 4: quad[k]=project(quad[k].x,quad[k].y,z)
	return quad

static func _lid(rect: Rect2, z: float, lift: float) -> PackedVector2Array:
	var quad := _corners(rect)
	for k in 4: quad[k]=lid_point(quad[k].x,quad[k].y,z,lift)
	return quad

static func _pixels(frame: Rect2, quad: PackedVector2Array) -> PackedVector2Array:
	var points := quad.duplicate()
	for k in points.size(): points[k]=frame.position+points[k]*frame.size
	return points

static func _face(c: CanvasItem, frame: Rect2, quad: PackedVector2Array, color: Color, tex: Texture2D = null, uv := PackedVector2Array()) -> void:
	# At the instant it turns edge-on a paper face has no pixels.
	if absf((quad[1]-quad[0]).cross(quad[3]-quad[0]))<0.000002: return
	c.draw_colored_polygon(_pixels(frame,quad),color,uv,tex)

static func _side(top: PackedVector2Array, bottom: PackedVector2Array, i: int) -> PackedVector2Array:
	var j := (i+1)%4
	return PackedVector2Array([top[i],bottom[i],bottom[j],top[j]])

static func _walls(c: CanvasItem, frame: Rect2, top: PackedVector2Array, bottom: PackedVector2Array, tex: Texture2D, sample: Rect2, ink: Color) -> void:
	# Outward-facing walls alone are visible to the camera. The side facing the
	# key light is lighter than the long front return.
	var uv := PackedVector2Array([sample.position,Vector2(sample.position.x,sample.end.y),sample.end,Vector2(sample.end.x,sample.position.y)])
	for i in 4:
		var side := _side(top,bottom,i)
		if (side[1]-side[0]).cross(side[3]-side[0])<=0.0: continue
		var shade := 1.18 if i==3 else (0.91 if i==2 else 0.76)
		_face(c,frame,side,ink*Color(shade,shade,shade,1),tex,uv)

static func _blend(quad: PackedVector2Array, uv: Vector2) -> Vector2:
	return quad[0].lerp(quad[1],uv.x).lerp(quad[3].lerp(quad[2],uv.x),uv.y)

static func _slot(i: int) -> Rect2:
	return Rect2(0.041+0.468*(i%2),0.037+0.310*floori(i/2.0),0.450,0.287)

static func pack_footprint(i: int) -> PackedVector2Array:
	return _plane(_slot(i).grow(-0.009),PACK_TOP)

static func pack_origin(i: int) -> Vector2:
	var center := _slot(i).get_center()
	return project(center.x,center.y,PACK_TOP)

static func _tray(c: CanvasItem, frame: Rect2, profile: Profile, item: Dictionary, remaining: int, pack: Texture2D, ink: Color) -> void:
	_face(c,frame,_plane(SHELL,RIM),Color(TRAY_INK,ink.a))
	var printed := item.merged({"inner_pack":true},true)
	for i in 4:
		var well := _slot(i)
		var mouth := _plane(well,RIM-0.004)
		var floor_quad := _plane(well.grow(-0.012),0.059)
		_face(c,frame,mouth,Color(WELL_INK,ink.a))
		_face(c,frame,floor_quad,Color(Color("#99989b"),ink.a),profile.lid_lining,_corners(UNIT))
		for edge in 4:
			var side := _side(mouth,floor_quad,edge)
			if (side[1]-side[0]).cross(side[3]-side[0])>=0: continue
			var value := Color("#817f75") if edge==0 else Color("#aaa18c")
			_face(c,frame,side,Color(value,ink.a))
		if i>=4-remaining:
			var face := pack_footprint(i)
			_face(c,frame,face,ink,pack,PackedVector2Array([Vector2.RIGHT,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]))
			var stamp := Print.stamp_corners("pack",printed)
			for k in 4: stamp[k]=_blend(face,Vector2(stamp[k].y,1.0-stamp[k].x))
			Print.stamp(c,"pack",printed,frame,ink.a,stamp)
	# Cover the recessed faces with the die-cut deck. Its front and side lips
	# occlude the foil where the camera sees across the opening at an angle.
	var insert := SHELL.grow(-0.014)
	var first := _slot(0)
	var last := _slot(3)
	var xs := [insert.position.x,first.position.x,first.end.x,last.position.x,last.end.x,insert.end.x]
	var ys := [insert.position.y,first.position.y,first.end.y,last.position.y,last.end.y,insert.end.y]
	for row in 5:
		for col in 5:
			if row%2==1 and col%2==1: continue
			var a := Vector2(xs[col],ys[row])
			var b := Vector2(xs[col+1],ys[row+1])
			var strip := Rect2(a,b-a)
			var uv := Rect2(a/SHELL.size,strip.size/SHELL.size)
			_face(c,frame,_plane(strip,RIM),Color(Color("#b0b9c1"),ink.a),profile.lid_lining,_corners(uv))

static func _label_point(source: Vector2, lift: float) -> Vector2:
	var v := inverse_lerp(FACE_UV[0].y,FACE_UV[3].y,source.y)
	var u := inverse_lerp(lerpf(FACE_UV[0].x,FACE_UV[3].x,v),lerpf(FACE_UV[1].x,FACE_UV[2].x,v),source.x)
	var pt := COVER.position+COVER.size*Vector2(u,v)
	return lid_point(pt.x,pt.y,PAPER,lift)

static func _cover(c: CanvasItem, frame: Rect2, style: Profile, item: Dictionary, lift: float, ink: Color) -> void:
	var outside := _lid(COVER,PAPER,lift)
	var lip := _lid(COVER,0,lift)
	var facing := (outside[1]-outside[0]).cross(outside[3]-outside[0])
	if facing>0.0001:
		# Project smaller print panels so a diagonal across the record cannot
		# introduce a visible change of slope on the broad foreshortened lid.
		for y in 3:
			for x in 3:
				var part := Rect2(x/3.0,y/3.0,1.0/3.0,1.0/3.0)
				var area := Rect2(COVER.position+COVER.size*part.position,COVER.size*part.size)
				var uv := _corners(part)
				for k in 4: uv[k]=_blend(PackedVector2Array(FACE_UV),uv[k])
				_face(c,frame,_lid(area,PAPER,lift),ink,style.artwork,uv)
		var stamp := Print.stamp_corners("booster",item)
		for k in 4: stamp[k]=_label_point(stamp[k],lift)
		Print.stamp(c,"booster",item,frame,ink.a,stamp)
	elif facing< -0.0001:
		_face(c,frame,lip,Color(TRAY_INK,ink.a))
		var inner := COVER.grow(-0.014)
		var mouth := _lid(inner,0.0,lift)
		var liner := _lid(inner,PAPER-0.008,lift)
		_face(c,frame,mouth,Color(Color("#a3a5a6"),ink.a),style.lid_lining,_corners(UNIT))
		_face(c,frame,liner,Color(Color("#e2e7eb"),ink.a),style.lid_lining,PackedVector2Array([Vector2.DOWN,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]))
		for edge in 4:
			var side := _side(mouth,liner,edge)
			if (side[1]-side[0]).cross(side[3]-side[0])>=0: continue
			_face(c,frame,side,Color(Color("#918371") if edge==2 else Color("#a89c88"),ink.a))
	_walls(c,frame,outside,lip,style.artwork,SKIRT_UV,ink)

static func _tab_point(across: float, length: float, peel: float) -> Vector2:
	if length<=0.31:
		return lid_point(across,lerpf(COVER.end.y-0.045,COVER.end.y,length/0.31),PAPER+0.001,0)
	var d := (length-0.31)/0.69
	return lid_point(across,COVER.end.y+0.002+0.08*d*sin(peel*2.6),PAPER-0.116*d*cos(peel*2.6),0)

static func _tab(c: CanvasItem, frame: Rect2, style: Profile, peel: float, ink: Color) -> void:
	var levels := [0.0,0.31,0.52,0.75,1.0]
	var fade := 1.0-smoothstep(0.76,1.0,peel)
	for i in levels.size()-1:
		var a: float=levels[i]
		var b: float=levels[i+1]
		var quad := PackedVector2Array([_tab_point(0.411,a,peel),_tab_point(0.589,a,peel),_tab_point(0.589,b,peel),_tab_point(0.411,b,peel)])
		var uv := Rect2(292.0/712.0,(382.0+104*a)/550.0,128.0/712.0,104*(b-a)/550.0)
		_face(c,frame,quad,Color(ink,ink.a*fade),style.removable_artwork,_corners(uv))

static func draw(c: CanvasItem, frame: Rect2, style: Profile, item: Dictionary, ink: Color, peel: float, lift: float, remaining: int, pack: Texture2D) -> void:
	var foot := _plane(SHELL,0)
	var center := _blend(foot,Vector2(0.5,0.5))
	var core := foot.duplicate()
	var penumbra := foot.duplicate()
	for k in 4:
		core[k]=center+(foot[k]-center)*0.996+Vector2(0.005,0.008)
		penumbra[k]=center+(foot[k]-center)*1.035+Vector2(0.014,0.025)
	var shadow := Color(0.04,0.05,0.055,0.48*ink.a)
	_face(c,frame,core,shadow)
	for k in 4:
		var j := (k+1)%4
		var ring := PackedVector2Array([core[k],core[j],penumbra[j],penumbra[k]])
		c.draw_polygon(_pixels(frame,ring),PackedColorArray([shadow,shadow,Color(shadow,0),Color(shadow,0)]))
	if lift>0.0: _tray(c,frame,style,item,remaining,pack,ink)
	_walls(c,frame,_plane(SHELL,RIM),foot,style.artwork,WALL_UV,ink)
	_cover(c,frame,style,item,lift,ink)
	if peel<1.0: _tab(c,frame,style,peel,ink)
