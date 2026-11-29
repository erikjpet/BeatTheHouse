extends RefCounted

const Kit := preload("res://scripts/ui/game_props/game_prop_kit.gd")

static func draw(c: CanvasItem, space: Rect2, object: Dictionary, selected: bool, disabled: bool, time: float) -> void:
	var height := minf(space.size.y,space.size.x*1.18)
	var size := Vector2(height*0.84,height)
	var rect := Rect2(Vector2(space.get_center().x-size.x/2,space.end.y-height).round(),size)
	var ink := Color("#171622")
	var cream := Color("#ffdfa4")
	Kit.draw_base_shadow(c,rect,Color("#99715b"))
	var areas := [
		[Rect2(0.84,0.08,0.12,0.83),Color("#432a37")], [Rect2(0.08,0.08,0.80,0.86),ink],
		[Rect2(0.11,0.10,0.74,0.81),Color("#984451")], [Rect2(0.17,0.03,0.65,0.12),cream],
		[Rect2(0.19,0.05,0.61,0.08),Color("#214c52")], [Rect2(0.28,0.08,0.43,0.025),cream],
		[Rect2(0.17,0.20,0.64,0.39),Color("#213a4b")], [Rect2(0.19,0.22,0.60,0.025),Color("#a7c1bf")],
		[Rect2(0.20,0.46,0.59,0.10),Color("#71555a")], [Rect2(0.22,0.48,0.11,0.06),cream],
		[Rect2(0.54,0.45,0.12,0.07),Color("#84c2bb")],
		[Rect2(0.34,0.75,0.30,0.12),ink], [Rect2(0.37,0.76,0.24,0.03),Color("#66828a")],
		[Rect2(0.14,0.93,0.10,0.055),ink], [Rect2(0.73,0.93,0.10,0.055),ink]]
	for area in areas:
		var part: Rect2 = area[0]
		c.draw_rect(Rect2(rect.position+part.position*size,part.size*size),area[1])
	var far_left := rect.position + size*Vector2(0.11,0.60)
	var far_right := far_left + size*Vector2(0.75,0)
	var overhang := size*Vector2(-0.035,0.075)
	var lip := size*Vector2(0,0.018)
	var near_left := far_left + overhang
	var near_right := far_right + overhang
	c.draw_colored_polygon(PackedVector2Array([near_right,far_right,far_right+size*Vector2(0,0.065),near_right+lip]),Color("#422635"))
	c.draw_colored_polygon(PackedVector2Array([far_left,far_right,near_right,near_left]),Color("#527079"))
	c.draw_rect(Rect2(near_left,Vector2(near_right.x-near_left.x,lip.y)),ink)
	c.draw_line(near_left,near_right,Color("#b2c8c3"),maxf(1,height*0.006))
	var mount := rect.position + size*Vector2(0.25,0.65)
	c.draw_rect(Rect2(mount-size*Vector2(0.055,0.009),size*Vector2(0.11,0.018)),ink)
	c.draw_line(mount,mount-size*Vector2(0,0.04),cream,maxf(1,height*0.012))
	c.draw_circle(mount-size*Vector2(0,0.046),height*0.03,Color("#c75e60"))
	c.draw_rect(Rect2(rect.position+size*Vector2(0.70,0.628),size*Vector2(0.085,0.029)),cream)
	var carriage := rect.position+size*Vector2(0.49+0.14*sin(time*0.65+Kit.phase(object)),0.24)
	var head := carriage+Vector2(0,height*0.115)
	c.draw_line(carriage,head,cream,maxf(1,height*0.012))
	for side in [-1,1]: c.draw_line(head,head+Vector2(side*height*0.046,height*0.052),cream,maxf(1,height*0.018))
	Kit.draw_state(c,rect,selected,disabled)
