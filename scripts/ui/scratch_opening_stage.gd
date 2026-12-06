extends RefCounted

const Reward := preload("res://scripts/ui/scratch_opening_reward.gd")
const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const PAPER := Reward.PAPER
const MARK := Color("#c1b587")


static func caption(c: Control, rect: Rect2, value: String, pixels: int, ink: Color) -> void:
	var font := c.get_theme_default_font()
	while pixels>11 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>rect.size.x:
		pixels -= 1
	var base := rect.get_center().y+(font.get_ascent(pixels)-font.get_descent(pixels))*0.5
	c.draw_string(font,Vector2(rect.position.x,base),value,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,pixels,ink)


static func heading(c: Control, width: float, title: String, accent: Color) -> void:
	var label_width := minf(width*0.78,c.get_theme_default_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+28)
	var x := (width-label_width)*0.5
	var y := 26.0
	c.draw_line(Vector2(22,y),Vector2(x,y),Color(accent,0.48),1)
	c.draw_line(Vector2(width-x,y),Vector2(width-22,y),Color(accent,0.48),1)
	caption(c,Rect2(x,12,label_width,28),title,14,PAPER)


static func _back(c: Control, frame: Rect2, accent: Color) -> void:
	c.draw_rect(frame,PAPER)
	var stock := frame.grow(-3)
	c.draw_rect(stock,Color("#623d3c"))
	c.draw_rect(stock.grow(-4),accent,false,1.5)
	var center := stock.get_center()
	for i in 5:
		var d := stock.size*float(i+1)*0.079
		c.draw_polyline(PackedVector2Array([center-Vector2(d.x,0),center-Vector2(0,d.y),center+Vector2(d.x,0),center+Vector2(0,d.y),center-Vector2(d.x,0)]),Color(accent,0.46),1,true)
	var band := Rect2(stock.position.x+5,center.y-9,stock.size.x-10,18)
	c.draw_rect(band,Color("#623d3c"))
	caption(c,band,"BEAT THE HOUSE",13,PAPER)


static func _foil(c: Control, frame: Rect2, phase: float) -> void:
	if phase<=0.0 or phase>=1.0: return
	var stride := frame.size.x*0.26
	var slant := frame.size.y*0.34
	var x := lerpf(frame.position.x-stride-slant,frame.end.x+slant,phase)
	var outline := PackedVector2Array([frame.position,Vector2(frame.end.x,frame.position.y),frame.end,Vector2(frame.position.x,frame.end.y)])
	for i in 2:
		var w := stride * (0.24 if i==1 else 1.0)
		var band := PackedVector2Array([Vector2(x+slant,frame.position.y),Vector2(x+slant+w,frame.position.y),Vector2(x+w,frame.end.y),Vector2(x,frame.end.y)])
		for piece in Geometry2D.intersect_polygons(outline,band):
			if piece.size()>=3: c.draw_colored_polygon(piece,Color(0.78,1,0.9,0.28 if i==1 else 0.14))


static func _slot(c: Control, center: Vector2, number: int, filled: bool, accent: Color) -> void:
	var frame := Rect2(center-Vector2(20,13),Vector2(40,26))
	c.draw_rect(frame,Color("#17352f"))
	c.draw_rect(frame,Color(accent,0.85 if filled else 0.34),false,1)
	if not filled: caption(c,frame,"%02d" % number,12,Color(accent,0.8))


static func draw(c: Control, extent: Vector2, style, series: String, rewards: Array, index: int,
	phase: float, seal: float, sealed_count: int, accent: Color, inspecting: bool) -> void:
	var w := extent.x
	var h := extent.y
	var n := rewards.size()
	if n==0: return
	var compact := h<345
	var rail_y := h-29.0
	var window := mini(n,maxi(1,floori((w-48)/53.0)))
	var first := clampi(index-window/2,0,n-window)
	var step := minf(62,(w-28)/window)
	var rail_start := (w-(window-1)*step)*0.5
	var destination := Vector2(rail_start+(index-first)*step,rail_y)
	var label_h := 49.0 if compact else 65.0
	var label_w := minf(434,w-48)
	var label := Rect2((w-label_w)*0.5,rail_y-22-label_h,label_w,label_h)
	var arena := Rect2(w*0.10,45,w*0.80,maxf(20,label.position.y-58))
	heading(c,w,Reward.Art.Series.name_of(series),accent)
	if not inspecting:
		for i in window:
			var k := first+i
			var center := Vector2(rail_start+i*step,rail_y)
			_slot(c,center,k+1,k<index,accent)
			if k<index: rewards[k].face(c,Rect2(center-Vector2(17,10),Vector2(34,20)))
	if index<0:
		var room := Rect2(w*0.15,42,w*0.70,maxf(25,rail_y-74))
		var box := room.size.min(Vector2(480,345))
		if seal>0.45:
			var emergence := smoothstep(0.45,0.96,seal)
			var first_pull: Reward = rewards[0]
			var aspect := Reward.Art.physical_size(first_pull.print_data) if not first_pull.print_data.has("icon") else Vector2.ONE
			var stage_size := arena.size.min(Vector2(480,302))
			var stock := Reward.Art.Regions.art_frame(Rect2(-stage_size*0.5,stage_size),aspect)
			var pose := _entry(style.entrance,0.0,w,arena.size.y)
			var center := room.get_center().lerp(arena.get_center()+Vector2(pose.x,pose.y),emergence)
			c.draw_set_transform(center,pose.z*emergence,Vector2.ONE*lerpf(0.40,1.0,emergence))
			if style.entrance=="turn": _back(c,stock,accent)
			else: first_pull.face(c,Rect2(-stage_size*0.5,stage_size))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		Wrapper.draw(c,style,Rect2(room.get_center()-box*0.5,box),seal,series,sealed_count)
		return
	var tile: Reward = rewards[index]
	var enter := smoothstep(0,0.32,phase)
	var leave := 0.0 if inspecting else smoothstep(0.82,1,phase)
	var card := arena.size.min(Vector2(480,302))
	var artwork := Rect2(-card*0.5,card)
	var aspect := Vector2.ONE if tile.print_data.has("icon") else Reward.Art.physical_size(tile.print_data)
	var frame := Reward.Art.Regions.art_frame(artwork,aspect)
	var pose := _entry(style.entrance,enter,w,arena.size.y)
	var position := arena.get_center()+Vector2(pose.x,pose.y)
	var angle := pose.z
	var turns: bool = style.entrance=="turn"
	var scale_x := maxf(0.018,absf(cos(PI*enter))) if turns else 1.0
	var show_back := turns and enter<0.5
	position = position.lerp(destination,leave)
	var scale := lerpf(1.0,minf(34.0/frame.size.x,20.0/frame.size.y),leave)
	c.draw_set_transform(position,angle,Vector2(scale*scale_x,scale))
	c.draw_rect(Rect2(frame.position+Vector2(3,5),frame.size),Color(0.02,0.06,0.045,0.5))
	if show_back:
		_back(c,frame,accent)
	else:
		tile.face(c,artwork)
		if tile.print_data.get("foil",false) and not tile.print_data.get("box",false):
			_foil(c,frame,inverse_lerp(0.32,0.78,phase))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if tile.featured() and phase>=0.43 and phase<0.88 and w>=390:
		var mark := "FOIL"
		if tile.print_data.has("icon"): mark = "COLLECTIBLE"
		elif tile.print_data.get("box",false): mark = "GUARANTEED"
		elif tile.print_data.get("misprint",false): mark = "DOUBLE STRUCK"
		var stamp_w := 85.0 if compact else 115.0
		var stamp_position := Vector2(minf(w-stamp_w*0.62-12,arena.get_center().x+frame.size.x*0.46+stamp_w*0.30),arena.end.y-16)
		var strike := smoothstep(0.43,0.54,phase)
		c.draw_set_transform(stamp_position-Vector2(0,(1-strike)*18),-0.10,Vector2.ONE*lerpf(1.22,1,strike))
		var seal_rect := Rect2(-stamp_w*0.5,-13,stamp_w,26)
		c.draw_rect(seal_rect,Color("#e2cf98"))
		c.draw_rect(seal_rect.grow(-3),Color("#7b4432"),false,1.5)
		caption(c,seal_rect,mark,13,Color("#673e32"))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if phase>=0.24 and leave<0.90:
		Reward.stub(c,label,accent.darkened(0.3))
		var number_w := 45.0 if w<450 else 61.0
		var split := label.position.x+number_w
		c.draw_dashed_line(Vector2(split,label.position.y+4),Vector2(split,label.end.y-4),MARK,1,3)
		caption(c,Rect2(label.position,Vector2(number_w,label_h)),"%02d" % (index+1),21,Reward.INK)
		var title := Rect2(split+6,label.position.y+2,label_w-number_w-17,label_h*0.55)
		caption(c,title,tile.print_data.title,19 if compact else 23,Reward.INK)
		caption(c,Rect2(title.position.x,title.end.y,title.size.x,label_h*0.39),tile.print_data.detail,13 if compact else 15,Reward.MUTED)


static func _entry(entrance: String, t: float, width: float, height: float) -> Vector3:
	match entrance:
		"slide": return Vector3(-(1-t)*width*0.31,0,-0.22*(1-t))
		"lift": return Vector3(0,(1-t)*height*0.62-sin(PI*t)*12,0.13*(1-t))
		_: return Vector3(0,(1-t)*22-sin(PI*t)*9,-0.10*(1-t))
