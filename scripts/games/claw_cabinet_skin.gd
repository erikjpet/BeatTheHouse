extends RefCounted

const Variants := preload("res://scripts/games/claw_variants.gd")
const INK := Color("#151622")
# Lacquer, shadow, edge metal, lit trim, and the face of each physical control.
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

static func oval(c: CanvasItem, t: Transform2D, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := ellipse(t,center,radius)
	points.resize(points.size()-1)
	c.draw_colored_polygon(points,color)

static func star(c: CanvasItem, t: Transform2D, at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var ray := size if i%2 == 0 else size*0.29
		points.append(t*(at+Vector2.from_angle(i*TAU/8)*ray))
	c.draw_colored_polygon(points,color)

static func space_wall(c: CanvasItem, t: Transform2D, time: float) -> void:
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
	for i in 5:
		var at := Vector2(154+i*51,32+posmod(i*37,104))
		star(c,t,at,3.4+0.7*sin(time*1.4+i),Color("#f7dcab"))
	# The rings pass behind and in front of the banded gas giant.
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

static func roulette_wall(c: CanvasItem, t: Transform2D, phase: float) -> void:
	var center := Vector2(210,84)
	var axes := Vector2(184,75)
	var line := t.x.length()
	c.draw_rect(t*Rect2(25,4,380,160),Color("#1f3a37"))
	# Cabinetmaker's corner inlays surround the turned walnut frame.
	for x in [30,400]:
		for y in [11,155]:
			var dx := 1.0 if x < 200 else -1.0
			var dy := 1.0 if y < 80 else -1.0
			var at := Vector2(x,y)
			c.draw_polyline(t*PackedVector2Array([at+Vector2(0,28*dy),at,at+Vector2(53*dx,0)]),Color("#9e794e"),maxf(1,line*2))
			star(c,t,at+Vector2(10*dx,8*dy),4,Color("#d4b17d"))
	oval(c,t,center+Vector2.DOWN*2,axes+Vector2(4,3),INK)
	oval(c,t,center,axes,Color("#c19a60"))
	oval(c,t,center,axes-Vector2(3,2),Color("#693e37"))
	c.draw_polyline(ellipse(t,center,axes-Vector2(6,3),PI,TAU),Color("#b77652"),maxf(1,2*line))
	oval(c,t,center,axes*0.92,Color("#e0bc7a"))
	var outer := axes*0.90
	var inner := axes*0.66
	for i in 36:
		var a := phase+TAU*i/36
		var b := a+TAU/36
		var sector := ellipse(t,center,outer,a,b,3)
		sector.append_array(ellipse(t,center,inner,b,a,3))
		c.draw_colored_polygon(sector,Color("#ad4846") if i%2==0 else Color("#252930"))
		var v := Vector2.from_angle(a)
		c.draw_line(t*(center+inner*v),t*(center+outer*v),Color("#bb9c68"),maxf(0.6,line))
	oval(c,t,center,inner,Color("#e3c28b"))
	oval(c,t,center,axes*0.63,Color("#442d2c"))
	oval(c,t,center+Vector2(0,1),axes*0.55,Color("#855542"))
	c.draw_polyline(ellipse(t,center+Vector2(0,2),axes*0.51,0,PI),Color("#b87c51"),maxf(1,2*line))
	for i in 8:
		var v := Vector2.from_angle(phase+i*TAU/8)
		star(c,t,center+v*axes*0.46,3,Color("#d7af79"))
	oval(c,t,center+Vector2.DOWN*3,Vector2(30,10),Color("#493335"))
	oval(c,t,center,Vector2(26,9),Color("#c49e66"))
	var spindle := center-Vector2.DOWN*7
	for i in 4:
		var arm := spindle+Vector2.from_angle(phase+i*PI/2)*Vector2(23,10)
		c.draw_line(t*spindle,t*arm,Color("#e6c88e"),maxf(1,line*3))
		oval(c,t,arm,Vector2(4,3),Color("#f6dc9c"))
	oval(c,t,spindle-Vector2.DOWN*2,Vector2(7,6),Color("#f6d99a"))
	# The fixed ivory ball marks the pocket that actually opens the chute.
	var ball := center-Vector2(0,axes.y*0.78)
	oval(c,t,ball+Vector2(2,2),Vector2(5,4),INK)
	oval(c,t,ball,Vector2(4.5,4),Color("#fff0ce"))

static func roulette_phase(m: Dictionary, now: int) -> float:
	var progress := clampf((now-int(m.get("spin_started",-10000)))/1400.0,0,1)
	return -PI/2-(int(m.get("wheel_pocket",0))+0.5)*TAU/36+TAU*3*pow(1-progress,2)
