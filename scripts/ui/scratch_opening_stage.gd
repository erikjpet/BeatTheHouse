extends RefCounted

const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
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


static func _slot(c: Control, center: Vector2, number: int, filled: bool, accent: Color) -> void:
	var frame := Rect2(center-Vector2(20,13),Vector2(40,26))
	c.draw_rect(frame,Color("#17352f"))
	c.draw_rect(frame,Color(accent,0.85 if filled else 0.34),false,1)
	if not filled: caption(c,frame,"%02d" % number,12,Color(accent,0.8))


static func shedding_packet(extent: Vector2, style, time: float, side: int) -> Rect2:
	var packet := Wrapper.frame_for(extent,style)
	var descend := smoothstep(0.13,0.97,time)
	packet.position += Vector2(side*packet.size.x*0.09,extent.y-packet.position.y+6.0)*descend
	return packet


static func _ticket_stack(c: Control, arena: Rect2, extent: Vector2, style, rewards: Array,
		index: int, seal: float, phase: float, cut: Tear) -> void:
	var packet := Wrapper.frame_for(extent,style)
	var space := arena.size.min(Vector2(480,302))
	var area := Rect2(-space*0.5,space)
	var mouth := packet.position+packet.size*Vector2(0.5,maxf(Tear.HIGH,cut.height_at(0.5))+0.018)
	# Paint back to front. The actual torn face above this canvas masks the
	# hidden portions of both tickets until the wrapper slides clear of them.
	for i in range(rewards.size()-1,maxi(0,index)-1,-1):
		var tile: Reward = rewards[i]
		var stock := Reward.Art.Regions.art_frame(area,Reward.Art.physical_size(tile.print_data))
		var sideways := stock.size.x>stock.size.y
		var packed_size := Vector2(stock.size.y,stock.size.x) if sideways else stock.size
		var fit := minf(packet.size.x*0.80/packed_size.x,packet.size.y*0.75/packed_size.y)
		var packed_center := mouth+Vector2(0,packed_size.y*fit*0.5+i*packet.size.y*0.024)
		var layer := float(i)
		if index>=0:
			layer -= index
			if index>0: layer += 1.0-smoothstep(0,0.26,phase)
		var fan := Vector2(-cut.side*layer*minf(23,space.x*0.06),layer*minf(12,space.y*0.06))
		var rest := arena.get_center()+fan
		var travel := clampf(seal-i*0.10*sin(PI*seal),0,1)
		var turn := smoothstep(0.48,0.98,travel)
		var center := packed_center.lerp(rest,smoothstep(0.18,0.96,travel))
		center.y -= packet.size.y*0.065*sin(PI*travel)
		var angle := lerpf(-cut.side*PI*0.5 if sideways else 0.0,-cut.side*layer*0.095,turn)
		var scale := lerpf(fit,1.0-0.055*layer,turn)
		# Leave the heading and pocket rail clear while a long print rotates.
		if seal<1.0:
			var height := absf(sin(angle))*stock.size.x+absf(cos(angle))*stock.size.y
			var room := 2.0*minf(center.y-42.0,extent.y-44.0-center.y)
			scale = minf(scale,maxf(1,room)/maxf(1,height))
		if index>=0 and i==index: continue # Draw the leading ticket with its inspection and filing beats below.
		c.draw_set_transform(center,angle,Vector2.ONE*scale)
		c.draw_rect(Rect2(stock.position+Vector2(2,3),stock.size),Color(0.02,0.05,0.04,0.43))
		tile.face(c,area)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw(c: Control, extent: Vector2, style, series: String, rewards: Array, index: int,
	phase: float, seal: float, sealed_count: int, accent: Color, inspecting: bool, wrapper: Dictionary, still: bool, cut: Tear, sleeve_side: int, quality: int) -> void:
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
	if cut and not inspecting and index<n:
		_ticket_stack(c,arena,extent,style,rewards,index,seal,phase,cut)
	if index<0:
		var box := Wrapper.frame_for(extent,style)
		if seal>0.45 and not cut:
			var emergence := smoothstep(0.45,0.96,seal)
			var first_pull: Reward = rewards[0]
			var aspect := Reward.Art.physical_size(first_pull.print_data) if not first_pull.print_data.has("icon") else Vector2.ONE
			var stage_size := arena.size.min(Vector2(480,302))
			var stock := Reward.Art.Regions.art_frame(Rect2(-stage_size*0.5,stage_size),aspect)
			var pose := _entry(style.entrance,0.0,w,arena.size.y)
			var source := box.position+box.size*(Vector2(0.54,0.22) if style.seam=="booster" else Vector2(0.5-sleeve_side*0.33,0.50+sleeve_side*0.063))
			var center := source.lerp(arena.get_center()+Vector2(pose.x,pose.y),emergence)
			c.draw_set_transform(center,pose.z*emergence,Vector2.ONE*lerpf(0.40,1.0,emergence))
			if style.entrance=="turn": _back(c,stock,accent)
			else: first_pull.face(c,Rect2(-stage_size*0.5,stage_size))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		if not cut: Wrapper.draw(c,style,box,1.0,smoothstep(0.51,0.84,seal),wrapper,sealed_count,still,sleeve_side,quality)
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
	var turns: bool = style.entrance=="turn" and not cut
	var scale_x := maxf(0.018,absf(cos(PI*enter))) if turns else 1.0
	var show_back := turns and enter<0.5
	if cut and not inspecting:
		var settle := (1.0-smoothstep(0,0.26,phase)) if index>0 else 0.0
		position = arena.get_center()+Vector2(-cut.side*minf(23,card.x*0.06),minf(12,card.y*0.06))*settle
		angle = -cut.side*0.095*settle
	position = position.lerp(destination,leave)
	var scale := lerpf(1.0,minf(34.0/frame.size.x,20.0/frame.size.y),leave)
	if cut and index>0 and not inspecting: scale *= lerpf(0.945,1.0,smoothstep(0,0.26,phase))
	c.draw_set_transform(position,angle,Vector2(scale*scale_x,scale))
	c.draw_rect(Rect2(frame.position+Vector2(3,5),frame.size),Color(0.02,0.06,0.045,0.5))
	if show_back:
		_back(c,frame,accent)
	else:
		tile.face(c,artwork)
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
