extends RefCounted

const Kit := preload("res://scripts/ui/game_props/game_prop_kit.gd")

const Variants := preload("res://scripts/games/claw_variants.gd")
const Cabinet := preload("res://scripts/games/claw_cabinet_geometry.gd")

static func draw(c: CanvasItem, space: Rect2, object: Dictionary, selected: bool, disabled: bool, time: float) -> void:
	var height := minf(space.size.y,space.size.x*1.18)
	var size := Vector2(height*0.84,height)
	var rect := Rect2(Vector2(space.get_center().x-size.x/2,space.end.y-height).round(),size)
	var ink := Color("#171622")
	var visual: Dictionary = object.get("visual_state", {})
	var kind := str(visual.get("variant", Variants.LAST_STOP))
	var enamel := Color("#984451")
	if kind == Variants.ORBIT: enamel = Color("#454e81")
	elif kind == Variants.COUNT: enamel = Color("#30645c")
	var cream := Color("#ffdfa4")
	Kit.draw_base_shadow(c,rect,Color("#99715b"))
	# Use the close-up's cabinet corners, simplified for the room's pixel density.
	# Fit the whole fixture in its room slot, including the roof above the close-up.
	var roof_y := Cabinet.project(Cabinet.ROOF_LEFT,1).y
	var full_scale := size / Vector2(Cabinet.DESIGN.x, Cabinet.DESIGN.y-roof_y)
	var view := Transform2D(0.0, full_scale, 0.0, rect.position-Vector2(0,roof_y)*full_scale)
	c.draw_colored_polygon(view*Cabinet.panel(Cabinet.ROOF_RIGHT,Vector2(418,434),0,1),Color("#432a37"))
	var top := Cabinet.ROOF_Y
	var glass := Cabinet.GLASS_TOP
	c.draw_rect(view*Rect2(12,top,406,434-top),ink)
	c.draw_rect(view*Rect2(17,top+6,396,428-(top+6)),enamel)
	c.draw_rect(view*Rect2(25,glass-2,380,Cabinet.FLOOR_Y-(glass-2)),Color("#213a4b"))
	var left := Vector2(Cabinet.GLASS_LEFT,Cabinet.FLOOR_Y)
	var right := Vector2(Cabinet.GLASS_RIGHT,Cabinet.FLOOR_Y)
	c.draw_colored_polygon(view*Cabinet.panel(left,right,0,1),Color("#615b63"))
	c.draw_colored_polygon(view*Cabinet.panel(Vector2(25,glass-1),left,0,1),Color("#334851"))
	c.draw_colored_polygon(view*Cabinet.panel(Vector2(418,glass),Vector2(418,Cabinet.FLOOR_Y),0,1),Color("#2e4852"))
	if kind == Variants.ORBIT:
		var disk := PackedVector2Array()
		for i in 24:
			var a := TAU*i/24
			disk.append(view*Cabinet.project(Vector2(220+80*cos(a),Cabinet.FLOOR_Y),0.5+0.28*sin(a)))
		c.draw_colored_polygon(disk,Color("#847996"))
	elif kind == Variants.COUNT:
		var wheel := view*Vector2(188,137)
		c.draw_circle(wheel,height*0.052,cream)
		for i in 8:
			var a := TAU*i/8
			c.draw_colored_polygon(PackedVector2Array([wheel,wheel+Vector2.from_angle(a)*height*0.045,wheel+Vector2.from_angle(a+TAU/8)*height*0.045]),ink if i%2 else Color("#c75e60"))
	for prize in [Vector2(117,0.27),Vector2(287,0.67)]:
		var ground := Cabinet.project(Vector2(prize.x,Cabinet.FLOOR_Y),prize.y)
		var dims := Vector2(37,27)*Cabinet.depth_scale(prize.y)
		c.draw_rect(view*Rect2(ground-dims*0.5,dims),cream if prize.x < 200 else Color("#84c2bb"))
	var depth := 0.54
	var rail := Cabinet.rail_point(207+71*sin(time*0.65+Kit.phase(object)),depth)
	c.draw_line(view*Cabinet.rail_point(Cabinet.GLASS_LEFT+5,depth),view*Cabinet.rail_point(Cabinet.GLASS_RIGHT-5,depth),Color("#698691"),maxf(1,height*0.007))
	var head := Vector2(rail.x,Cabinet.raised_head_y(depth))
	c.draw_line(view*rail,view*head,cream,maxf(1,height*0.01))
	for side in [-1,1]:
		c.draw_line(view*head,view*(head+Vector2(side*23,28)*Cabinet.depth_scale(depth)),cream,maxf(1,height*0.016))
	c.draw_colored_polygon(view*Cabinet.panel(Cabinet.ROOF_LEFT,Cabinet.ROOF_RIGHT,0,1),Color("#61777c"))
	c.draw_rect(view*Rect2(14,top-2,403,40),cream)
	c.draw_rect(view*Rect2(22,top+3,386,29),Color("#214c52"))
	c.draw_rect(view*Rect2(67,top+13,166,6),cream)

	var near_left := Cabinet.SHELF_LEFT
	var near_right := Cabinet.SHELF_RIGHT
	var lip := Vector2.DOWN*9
	c.draw_colored_polygon(view*PackedVector2Array([near_right,Cabinet.shelf_back(near_right),Cabinet.project(near_right+lip,Cabinet.SHELF_DEPTH),near_right+lip]),Color("#422635"))
	c.draw_colored_polygon(view*PackedVector2Array([Cabinet.shelf_back(near_left),Cabinet.shelf_back(near_right),near_right,near_left]),Color("#527079"))
	c.draw_rect(view*Rect2(near_left,Vector2(near_right.x-near_left.x,lip.y)),ink)
	c.draw_line(view*near_left,view*near_right,Color("#b2c8c3"),maxf(1,height*0.006))
	c.draw_rect(view*Rect2(50,347,61,6),ink)
	c.draw_line(view*Vector2(80,350),view*Vector2(79,331),cream,maxf(1,height*0.012))
	c.draw_circle(view*Vector2(79,330),height*0.035,Color("#c75e60"))
	c.draw_rect(view*Rect2(344,334,39,12),cream)
	c.draw_rect(view*Rect2(105,399,127,30),ink)
	c.draw_rect(view*Rect2(110,402,117,7),Color("#66828a"))
	for x in [32,383]: c.draw_rect(view*Rect2(x,429,16,10),ink)
	Kit.draw_state(c,rect,selected,disabled)
