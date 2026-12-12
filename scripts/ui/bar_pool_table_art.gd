extends Node2D
## Luke's angled table with a front rail wide enough for the chalk and Leave plate.
## The standing fixture is retained between frames. Balls and cue are drawn above it.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const DESIGN := Vector2(640, 296)
const TIP_PLATE := Rect2(78, 204, 62, 24)
const LEAVE_PLATE := Rect2(453, 209, 77, 21)
const TIP_PANEL := Rect2(68, 227, 151, 63)
const TIP_CENTER := Vector2(103, 264)
const TIP_RADIUS := 17.0
const ELEVATION_TRACK := Rect2(143, 254, 59, 21)


static func project(point: Vector2) -> Vector2:
	var uv := point / Pool.TABLE_SIZE
	return Vector2(320.0 + (uv.x - 0.5) * lerpf(409.0, 503.0, uv.y), lerpf(80.0, 200.0, uv.y))


static func unproject(point: Vector2) -> Vector2:
	var depth := (point.y - 80.0) / 120.0
	return Vector2(0.5 + (point.x - 320.0) / maxf(1.0, lerpf(409.0, 503.0, depth)), depth) * Pool.TABLE_SIZE


func _poly(points: PackedVector2Array, color: String) -> void:
	draw_colored_polygon(points, Color(color))


func _box(x: float, y: float, w: float, h: float, color: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(color))


func _ellipse(center: Vector2, radii: Vector2, color: String) -> void:
	var rim := PackedVector2Array()
	for i in range(28):
		rim.append(center + Vector2.from_angle(TAU * i / 28.0) * radii)
	draw_colored_polygon(rim, Color(color))


func _draw() -> void:
	# The amber shade and painted legs use the same profile as the room fixture.
	_box(319, -4, 1.5, 39, "a6a1a1")
	_poly([Vector2(272,32),Vector2(366,32),Vector2(379,44),Vector2(259,44)], "a47a45")
	_box(260,44,118,2,"ffe2a0")
	_poly([Vector2(261,46),Vector2(377,46),Vector2(411,77),Vector2(229,77)], "efc17a0c")
	_ellipse(Vector2(320,281),Vector2(264,9),"18151f99")
	for x in [63,553]:
		_poly([Vector2(x,228),Vector2(x+23,228),Vector2(x+15,281),Vector2(x+6,281)], "342836")
		draw_line(Vector2(x+5,232),Vector2(x+8,277),Color("785560"),2)
		_box(x+5,278,12,3,"6e534e")
	_poly([Vector2(38,199),Vector2(602,199),Vector2(596,229),Vector2(585,242),Vector2(54,242),Vector2(42,228)], "362735")
	_poly([Vector2(40,199),Vector2(600,199),Vector2(594,226),Vector2(583,237),Vector2(56,237),Vector2(44,226)], "5b394c")
	_poly([Vector2(48,215),Vector2(592,215),Vector2(586,230),Vector2(56,230)], "48303e")
	_box(56,234,528,2,"805966")
	_poly([Vector2(95,69),Vector2(544,69),Vector2(602,201),Vector2(596,209),Vector2(43,209),Vector2(38,201)], "302633")
	_poly([Vector2(97,70),Vector2(542,70),Vector2(599,201),Vector2(594,205),Vector2(46,205),Vector2(41,201)], "895f62")
	_poly([Vector2(100,73),Vector2(539,73),Vector2(593,200),Vector2(47,200)], "6b4856")
	draw_line(Vector2(46,203),Vector2(594,203),Color("ba837a"),1)
	_poly([Vector2(105,75),Vector2(535,75),Vector2(582,200),Vector2(60,200)], "19483e")
	var corners := PackedVector2Array([project(Vector2.ZERO),project(Vector2(Pool.TABLE_SIZE.x,0)),project(Pool.TABLE_SIZE),project(Vector2(0,Pool.TABLE_SIZE.y))])
	draw_polygon(corners,PackedColorArray([Color("306a59"),Color("316d5e"),Color("235b4d"),Color("285f51")]))
	draw_line(corners[0],corners[1],Color("488473"),1.4)
	draw_line(corners[3],corners[2],Color("65917b"),1.6)
	for t in [0.125,0.25,0.375,0.625,0.75,0.875]:
		var bx: float = lerpf(106.0,534.0,t)
		var fx: float = lerpf(53.0,589.0,t)
		_box(bx-1.5,72,3,1.5,"c2a27c")
		_poly([Vector2(fx,200),Vector2(fx+2.5,201.5),Vector2(fx,203),Vector2(fx-2.5,201.5)], "d1b187")
	for t in [0.25,0.5,0.75]:
		for side in [0,1]:
			var x: float = lerpf(537.0,591.0,t) if side else lerpf(102.0,48.0,t)
			var y: float = lerpf(75.0,199.0,t)
			_poly([Vector2(x,y-1.8),Vector2(x+2,y),Vector2(x,y+1.8),Vector2(x-2,y)],"b99b7a")
	for pocket: Vector2 in Pool.POCKETS:
		var center := project(pocket)
		var depth := pocket.y / Pool.TABLE_SIZE.y
		var radius := Vector2(lerpf(9.0,11.5,depth),lerpf(5.2,6.5,depth))
		_ellipse(center,radius + Vector2(1.3,1.1),"977463")
		_ellipse(center,radius,"242730")
		_ellipse(center+Vector2(0,0.7),radius-Vector2(1.7,1.0),"111a1e")
	_box(285,211,71,11,"77525e")
	_box(287,213,67,6,"201d25")
	_box(288,219,65,1,"85616a")
	# Blue chalk and sleeve.
	_poly([Vector2(88,212),Vector2(98,208),Vector2(109,211),Vector2(99,216)], "78afac")
	_poly([Vector2(88,212),Vector2(99,216),Vector2(99,224),Vector2(88,220)], "436266")
	_poly([Vector2(99,216),Vector2(109,211),Vector2(109,220),Vector2(99,224)], "284451")
	_box(90,218,9,2,"bb9c76")
	_box(96,211,5,1.5,"395f68")
	_box(458,212,69,15,"aa846a")
	_box(459,213,67,13,"352a38")
	_box(461,218,2,2,"ae987c")
	_box(522,218,2,2,"ae987c")
	draw_string(ThemeDB.fallback_font,Vector2(465,223),"LEAVE",HORIZONTAL_ALIGNMENT_CENTER,55,10,Color("ead2a5"))
	draw_string(ThemeDB.fallback_font,Vector2(111,220),"TIP",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("ead2a5"))
