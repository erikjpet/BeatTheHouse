extends RefCounted

const Variants := preload("res://scripts/games/claw_machine/claw_variants.gd")
const INK := Color("#151622")
const LAST_STOP := {"enamel":Color("#984451"),"shadow":Color("#422635"),"metal":Color("#b68554"),
	"light":Color("#ffdfa4"),"cap":Color("#c75e60"),"sign":Color("#204850")}
const ORBIT := {"enamel":Color("#42477c"),"shadow":Color("#272843"),"metal":Color("#8695b5"),
	"light":Color("#b9f3e7"),"cap":Color("#61abae"),"sign":Color("#232c51")}
const COUNT := {"enamel":Color("#30645c"),"shadow":Color("#402b2b"),"metal":Color("#b88a50"),
	"light":Color("#f5d79b"),"cap":Color("#bb4e4c"),"sign":Color("#173d39")}


static func palette(kind: String) -> Dictionary:
	match kind:
		Variants.ORBIT: return ORBIT
		Variants.COUNT: return COUNT
		_: return LAST_STOP


# Points are authored on the back panel so the graphics also fit the room prop.
static func ellipse(t: Transform2D, center: Vector2, radius: Vector2, start: float = 0, end: float = TAU, steps: int = 60) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps+1:
		points.append(t*(center+Vector2.from_angle(lerpf(start,end,float(i)/steps))*radius))
	return points


static var _unit_oval := PackedVector2Array()


static func oval(c, t: Transform2D, center: Vector2, radius: Vector2, color: Color) -> void:
	if _unit_oval.is_empty():
		_unit_oval = ellipse(Transform2D.IDENTITY, Vector2.ZERO, Vector2.ONE)
		_unit_oval.resize(_unit_oval.size() - 1)
	var local := Transform2D(0.0, radius, 0.0, center)
	c.draw_colored_polygon(t * (local * _unit_oval), color)


static func star(c, t: Transform2D, at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var ray := size if i%2 == 0 else size*0.29
		points.append(t*(at+Vector2.from_angle(i*TAU/8)*ray))
	c.draw_colored_polygon(points,color)


static func space_wall(c, t: Transform2D, clock: Callable) -> void:
	c.draw_rect(t*Rect2(25,5,380,159),Color("#1b2038"))
	var nebula := PackedVector2Array([Vector2(25,150),Vector2(113,108),Vector2(178,102),Vector2(253,61),Vector2(336,49),Vector2(405,19),Vector2(405,39),Vector2(335,70),Vector2(269,77),Vector2(180,121),Vector2(106,124),Vector2(25,160)])
	c.draw_colored_polygon(t*nebula,Color("#302c49"))
	for i in 67:
		var at := Vector2(30+posmod(i*89,369),12+posmod(i*i*13+i*37,148))
		var color := Color("#676788") if i%3 else Color("#acb5c8")
		c.draw_rect(t*Rect2(at,Vector2(2 if i%5 else 3,2)),color)
	var map := PackedVector2Array([Vector2(47,87),Vector2(66,69),Vector2(92,76),Vector2(111,62),Vector2(139,72)])
	c.draw_polyline(t*map,Color("#46546d"),1)
	for p in map: star(c,t,p,3,Color("#afd5d2"))
	c.live(func() -> void:
		var time: float = clock.call()
		for i in 5:
			var at := Vector2(154+i*51,32+posmod(i*37,104))
			star(c,t,at,3.4+0.7*sin(time*1.4+i),Color("#f7dcab")))
	var planet := Vector2(300,93)
	var rings := t*Transform2D(-0.22,planet)
	c.draw_polyline(ellipse(rings,Vector2.ZERO,Vector2(55,11)),Color("#917d8c"),maxf(1,3*t.x.length()))
	var disk := t*Transform2D(0.12,planet)
	oval(c,disk,Vector2.ZERO,Vector2(29,27),Color("#684968"))
	for stripe in [[-19,12,"#b07a83"],[-12,21,"#d99b88"],[-4,26,"#dfaf91"],[4,27,"#c58e86"],[13,23,"#8e6077"]]:
		var y := float(stripe[0])
		var w := float(stripe[1])
		c.draw_line(disk*Vector2(-w,y),disk*Vector2(w,y),Color(stripe[2]),maxf(1,4*t.x.length()))
	c.draw_polyline(ellipse(rings,Vector2.ZERO,Vector2(55,11),0,PI,32),Color("#e8c391"),maxf(1,3*t.x.length()))
	c.draw_polyline(ellipse(rings,Vector2.ZERO,Vector2(49,8),0,PI,32),Color("#ad999e"),maxf(1,1.4*t.x.length()))
	oval(c,t,Vector2(175,112),Vector2(11,11),Color("#586b8a"))
	oval(c,t,Vector2(172,110),Vector2(8,8),Color("#91afbb"))
	for pit in [Vector2(168,109),Vector2(174,115),Vector2(175,104)]:
		c.draw_rect(t*Rect2(pit,Vector2(3,2)),Color("#71899e"))

# Measure height perpendicular to the wheel face.
const WHEEL_CENTER := Vector2(214,52)
const WHEEL_RADIUS := 140.0
const WHEEL_TILT := PI*0.26
const BALL_ANGLE := PI/2


static func wheel_point(point: Vector2, height: float) -> Vector2:
	var depth := point.y*sin(WHEEL_TILT) + height*cos(WHEEL_TILT)
	var scale := 800.0/(800.0-depth)
	return WHEEL_CENTER + Vector2(point.x,point.y*cos(WHEEL_TILT)-height*sin(WHEEL_TILT))*scale


static func wheel_arc(t: Transform2D, radius: float, height: float, start: float = 0, end: float = TAU, steps: int = 64) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps+1:
		var direction := Vector2.from_angle(lerpf(start,end,float(i)/steps))
		points.append(t*wheel_point(direction*radius,height))
	return points


static func wheel_disc(c, t: Transform2D, radius: float, height: float, color: Color) -> void:
	var points := wheel_arc(t,radius,height)
	points.resize(points.size()-1)
	c.draw_colored_polygon(points,color)


static func _wheel_rim(c, t: Transform2D, outer: float) -> void:
	var line := t.x.length()
	c.draw_rect(t*Rect2(25,4,380,160),Color("#1f3a37"))
	for x in [30,400]:
		for y in [11,155]:
			var dx := 1.0 if x < 200 else -1.0
			var dy := 1.0 if y < 80 else -1.0
			var at := Vector2(x,y)
			c.draw_polyline(t*PackedVector2Array([at+Vector2(0,28*dy),at,at+Vector2(53*dx,0)]),Color("#9e794e"),maxf(1,line*2))
			star(c,t,at+Vector2(10*dx,8*dy),4,Color("#d4b17d"))
	wheel_disc(c,t,WHEEL_RADIUS+2,-3,INK)
	wheel_disc(c,t,WHEEL_RADIUS,1,Color("#835741"))
	wheel_disc(c,t,WHEEL_RADIUS-1,5,Color("#cea76d"))
	wheel_disc(c,t,WHEEL_RADIUS-4,5,Color("#653d33"))
	c.draw_polyline(wheel_arc(t,WHEEL_RADIUS-6,5,PI,TAU,32),Color("#ae7450"),maxf(1,line*2))
	wheel_disc(c,t,outer+2,2,Color("#debd83"))


static func _wheel_center(c, t: Transform2D, inner: float) -> void:
	var line := t.x.length()
	wheel_disc(c,t,inner,-3,Color("#e3c28b"))
	wheel_disc(c,t,inner-3,-3,Color("#4d332e"))
	wheel_disc(c,t,WHEEL_RADIUS*0.58,-6,Color("#875a43"))
	c.draw_polyline(wheel_arc(t,WHEEL_RADIUS*0.53,-6,0,PI,32),Color("#b87c51"),maxf(1,2*line))


static func _wheel_axle(c, t: Transform2D, spindle: Vector2) -> void:
	var line := t.x.length()
	wheel_disc(c,t,19,-5,Color("#493335"))
	wheel_disc(c,t,16,-2,Color("#c49e66"))
	c.draw_line(t*wheel_point(Vector2.ZERO,-2),t*spindle,Color("#ab8454"),maxf(1,line*7))


static func _wheel_ball(c, t: Transform2D, spindle: Vector2) -> void:
	oval(c,t,spindle,Vector2(6,6),Color("#f6d99a"))
	var ball := wheel_point(Vector2.from_angle(BALL_ANGLE)*WHEEL_RADIUS*0.79,1)
	oval(c,t,ball+Vector2(2,2),Vector2(5.5,5),INK)
	oval(c,t,ball,Vector2(5,5),Color("#f2dfb7"))
	oval(c,t,ball-Vector2(1.5,1.5),Vector2(2,2),Color("#fff6d9"))


# Each pocket is three adjacent quads, even as the tilted wheel turns.
static var _pocket_indices := PackedInt32Array([0,1,6, 0,6,7, 1,2,5, 1,5,6, 2,3,4, 2,4,5])
static var _red := PackedColorArray([Color("#ad4846")])
static var _black := PackedColorArray([Color("#252930")])


static func roulette_wall(c, t: Transform2D, phase: float) -> void:
	var ink: PaintLayers = c.ink
	var line := t.x.length()
	var outer := WHEEL_RADIUS*0.90
	var inner := WHEEL_RADIUS*0.67
	c.surface_still("wheel_rim", _wheel_rim.bind(c,t,outer), t)
	var sector := PackedVector2Array()
	sector.resize(8)
	for i in 36:
		var a := phase+TAU*i/36
		var b := a+TAU/36
		# Four points along the rim, then four back along the inner edge.
		for j in 4:
			var fraction := float(j)/3
			sector[j] = t*wheel_point(Vector2.from_angle(lerpf(a,b,fraction))*outer,2)
			sector[j+4] = t*wheel_point(Vector2.from_angle(lerpf(b,a,fraction))*inner,-3)
		ink.draw_triangles(sector,_red if i%2==0 else _black,_pocket_indices)
		c.draw_line(sector[0],sector[-1],Color("#bb9c68"),maxf(0.6,line))
	c.surface_still("wheel_center", _wheel_center.bind(c,t,inner), t)
	for i in 8:
		var v := Vector2.from_angle(phase+i*TAU/8)
		star(c,t,wheel_point(v*WHEEL_RADIUS*0.47,-5),3,Color("#d7af79"))
	var spindle := wheel_point(Vector2.ZERO,12)
	c.surface_still("wheel_axle", _wheel_axle.bind(c,t,spindle), t)
	for i in 4:
		var arm := wheel_point(Vector2.from_angle(phase+i*PI/2)*21,12)
		c.draw_line(t*spindle,t*arm,Color("#e6c88e"),maxf(1,line*3))
		oval(c,t,arm,Vector2(3,3),Color("#f6dc9c"))
	c.surface_still("wheel_ball", _wheel_ball.bind(c,t,spindle), t)


static func roulette_phase(m: Dictionary, now: int) -> float:
	var progress := clampf((now-int(m.get("spin_started",-10000)))/1400.0,0,1)
	return BALL_ANGLE-(int(m.get("wheel_pocket",0))+0.5)*TAU/36+TAU*3*pow(1-progress,2)
