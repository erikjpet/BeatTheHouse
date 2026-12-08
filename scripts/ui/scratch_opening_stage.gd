extends RefCounted

const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
const Reward := preload("res://scripts/ui/scratch_opening_reward.gd")
const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const Envelope := preload("res://scripts/ui/scratch_bundle_envelope.gd")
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


static func rail_center(extent: Vector2, index: int, count: int, active: int) -> Vector2:
	var window := mini(count,maxi(1,floori((extent.x-48)/53.0)))
	var first := clampi(active-window/2,0,count-window)
	var step := minf(62,(extent.x-28)/window)
	return Vector2((extent.x-(window-1)*step)*0.5+(index-first)*step,extent.y-29)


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
		index: int, seal: float, phase: float, cut: Tear, zoom: float) -> void:
	var packet := Wrapper.frame_for(extent,style)
	var packet_zoom := packet.size.y/Reward.Art.package_size(style).y
	var space := arena.size.min(Vector2(480,302))
	var mouth := packet.position+packet.size*Vector2(0.5,maxf(Tear.HIGH,cut.height_at(0.5))+0.018)
	# Paint back to front. The actual torn face above this canvas masks the
	# hidden portions of both tickets until the wrapper slides clear of them.
	for i in range(rewards.size()-1,maxi(0,index)-1,-1):
		var tile: Reward = rewards[i]
		var stock := tile.display_frame(Rect2(-arena.size*0.5,arena.size),zoom)
		var sideways := stock.size.x>stock.size.y
		var packed_size := Vector2(stock.size.y,stock.size.x) if sideways else stock.size
		var fit := minf(packet_zoom/zoom,minf(packet.size.x*0.80/packed_size.x,packet.size.y*0.75/packed_size.y))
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
		var scale := lerpf(fit,1.0,turn)
		if index>=0 and i==index: continue # Draw the leading ticket with its inspection and filing beats below.
		c.draw_set_transform(center,angle,Vector2.ONE*scale)
		c.draw_rect(Rect2(stock.position+Vector2(2,3),stock.size),Color(0.02,0.05,0.04,0.43))
		tile.face(c,stock)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _sleeve_pull(c: Control, source: Rect2, arena: Rect2, style, wrapper: Dictionary, tile: Reward,
		phase: float, side: int, destination: Vector2, still: bool) -> Rect2:
	if not source.has_area(): return Rect2()
	var arrive := smoothstep(0.0, Envelope.FLAP_READY, phase)
	var turn := smoothstep(0.065, Envelope.FLAP_READY, phase) * PI
	var depart := smoothstep(0.69, 0.86, phase)
	var width := minf(arena.size.x * 0.82, arena.size.y * 0.96)
	var size := source.size.lerp(source.size * (width / source.size.x), arrive)
	# Rotate around the printed body, below the transparent space around the clip.
	var pivot := Vector2(0.5, 0.655)
	var side_room := minf(arena.size.x * 0.18, (arena.size.x - width) * 0.45)
	var resting := arena.get_center() + Vector2(side * side_room, arena.size.y * 0.14)
	var center := (source.position + source.size * pivot).lerp(resting, arrive)
	var lift_arc := sin(turn)
	center += Vector2(side * size.x * 0.07, -size.y * 0.12) * lift_arc
	center.y += size.y * 0.24 * depart
	var sleeve := Rect2(center - size * pivot, size)
	var pocket := Envelope.pocket_on(sleeve)
	var series := str(wrapper.get("series", ""))
	var plates := Reward.Art.STOCK.print_for(wrapper)
	if phase < Envelope.FLAP_READY:
		var across := Vector2(maxf(0.016, absf(cos(turn))), side * 0.075 * lift_arc)
		var pose := Transform2D(across, Vector2.DOWN, center).translated_local(-center)
		c.draw_set_transform_matrix(pose)
		if turn < PI * 0.5:
			Reward.Art.draw_sleeve_front(c, style, wrapper, sleeve, plates.ink.darkened(0.24 * lift_arc), still)
		else:
			Envelope.draw_back(c, sleeve, style.face_for(plates), 1.0)
			Envelope.draw(c, pocket, series, 0.0, 1.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return pose * pocket
	var opacity := 1.0 - depart
	if opacity > 0: Envelope.draw_back(c, sleeve, style.face_for(plates), opacity)
	var pull := smoothstep(0.49, 0.72, phase)
	var lift := pocket.get_center() - Vector2(0, pocket.size.y * 1.20 * pull)
	var display := smoothstep(0.69, 0.84, phase)
	lift = lift.lerp(arena.get_center(), display)
	var edge := lerpf(pocket.size.y * 0.75, minf(240, arena.size.y * 0.90), display)
	var file := smoothstep(0.88, 1.0, phase)
	edge = lerpf(edge, tile.thumbnail().size.y, file)
	var item_size := Vector2.ONE * edge
	var item := Rect2(lift.lerp(destination, file) - item_size * 0.5, item_size)
	var flap := smoothstep(Envelope.FLAP_READY, 0.54, phase)
	Envelope.draw(c, pocket, series, flap, opacity, tile.collectible_face.bind(c, item, display))
	return pocket if is_zero_approx(flap) else item


static func draw(c: Control, extent: Vector2, style, series: String, rewards: Array, index: int,
	phase: float, seal: float, sealed_count: int, accent: Color, inspecting: bool, wrapper: Dictionary, still: bool, cut: Tear, sleeve_side: int, quality: int) -> Rect2:
	var w := extent.x
	var h := extent.y
	var n := rewards.size()
	if n==0: return Rect2()
	var compact := h<345
	var rail_y := h-29.0
	var window := mini(n,maxi(1,floori((w-48)/53.0)))
	var first := clampi(index-window/2,0,n-window)
	var destination := rail_center(extent,index,n,index)
	var label_h := 49.0 if compact else 65.0
	var label_w := minf(434,w-48)
	var label := Rect2((w-label_w)*0.5,rail_y-22-label_h,label_w,label_h)
	var arena := Rect2(w*0.10,45,w*0.80,maxf(20,label.position.y-58))
	var parking := Rect2(w*0.50,arena.position.y,w*0.47,arena.size.y)
	if style.seam == "bundle" and sleeve_side < 0: parking.position.x = w * 0.03
	var zoom := maxf(0.001,minf(arena.size.x,arena.size.y)/Reward.Art.TICKET_LONG_EDGE)
	heading(c,w,Reward.Art.Series.name_of(series),accent)
	if not inspecting:
		for i in window:
			var k := first+i
			var center := rail_center(extent,k,n,index)
			_slot(c,center,k+1,k<index,accent)
			if k<index: rewards[k].face(c,rewards[k].thumbnail(center))
	if cut and not inspecting and index<n:
		_ticket_stack(c,arena,extent,style,rewards,index,seal,phase,cut,zoom)
	var box := Wrapper.frame_for(extent,style,1.0)
	var container := box
	var envelope_pull: bool = style.seam == "bundle" and index == sealed_count and not inspecting
	if not cut and not inspecting:
		var parked := Wrapper.fit_frame(parking,style,Wrapper.motion_bounds(style.seam,1.0,sleeve_side))
		zoom = parked.size.x/Reward.Art.package_size(style).x
		var carry := smoothstep(0.20,0.94,seal)
		container = Rect2(box.position.lerp(parked.position,carry),box.size.lerp(parked.size,carry))
		var retreat := smoothstep(0.77,0.99,phase) if index==n-1 else 0.0
		var removed := maxi(0,index)
		if index>=0 and index<sealed_count:
			removed += 1
		if not envelope_pull:
			Wrapper.draw(c,style,container,1.0,retreat,wrapper,maxi(0,sealed_count-removed),still,sleeve_side,quality)
	if index<0:
		return Rect2()
	var tile: Reward = rewards[index]
	if envelope_pull:
		var sleeve := Wrapper.bundle_sleeve_frame(container, 1.0, sleeve_side)
		var item := _sleeve_pull(c, sleeve, arena, style, wrapper, tile, phase, sleeve_side, destination, still)
		if phase >= 0.68 and phase < 0.98:
			_pull_label(c, label, index, tile, accent, compact, w)
		return item
	var enter := smoothstep(0,0.32,phase)
	var leave := 0.0 if inspecting else smoothstep(0.82,1,phase)
	var card := arena.size.min(Vector2(480,302))
	var display := card if tile.print_data.has("icon") else arena.size
	# The sleeve stays on the side the player pulled while the pack comes close for inspection.
	if style.seam == "bundle" and index < sealed_count:
		zoom = minf(arena.size.y, w * 0.45) / Reward.Art.TICKET_LONG_EDGE
	var frame := tile.display_frame(Rect2(-display*0.5,display),zoom)
	var position := arena.get_center()
	var angle := 0.0
	var extraction_scale := Vector2.ONE
	var stored_basis := Transform2D.IDENTITY
	var from_well := false
	if not cut and not inspecting:
		position.x = w * (0.70 if style.seam == "bundle" and sleeve_side < 0 else 0.30)
		var grip := Vector2(0.54,0.22) if style.seam=="booster" else Vector2(0.5,0.5)+Wrapper.stack_offset(1.0,sleeve_side)
		if style.seam=="booster" and index<sealed_count:
			grip = Wrapper.Carton.pack_origin(index)
		elif style.seam=="bundle" and index<sealed_count:
			grip = Reward.Art.bundle_slot(index,1.0,sleeve_side).get_center()+Wrapper.stack_offset(1.0,sleeve_side)
		var source := container.position+container.size*grip
		position = source.lerp(position,enter)
		var arc := sin(enter*PI)
		match style.entrance:
			"lift":
				position.y -= minf(36,h*0.085)*arc
				angle = (-PI*0.5 if index<sealed_count else 0.13)*(1.0-enter)
			"slide":
				position.x -= sleeve_side*minf(28,w*0.035)*arc
				angle = -sleeve_side*0.14*arc
			"turn":
				position.y -= 12.0*arc
				angle = -0.36*(1.0-enter)
		var start_scale := Vector2.ONE*minf(container.size.x*0.36/frame.size.x,container.size.y*0.58/frame.size.y)
		if tile.print_data.get("product","")=="pack":
			var packet_size := container.size*Reward.Art.bundle_slot(index).size
			if style.seam=="booster":
				var well := Wrapper.Carton.pack_footprint(index)
				var x_axis := ((well[0]-well[3])+(well[1]-well[2]))*container.size*0.5/frame.size.x
				var y_axis := ((well[2]-well[3])+(well[1]-well[0]))*container.size*0.5/frame.size.y
				stored_basis=Transform2D(x_axis,y_axis,Vector2.ZERO)
				from_well=true
			start_scale=packet_size/frame.size
		extraction_scale=start_scale.lerp(Vector2.ONE,enter)
	if cut and not inspecting:
		var settle := (1.0-smoothstep(0,0.26,phase)) if index>0 else 0.0
		position = arena.get_center()+Vector2(-cut.side*minf(23,card.x*0.06),minf(12,card.y*0.06))*settle
		angle = -cut.side*0.095*settle
	position = position.lerp(destination,leave)
	var scale := extraction_scale.lerp(Vector2.ONE*(tile.thumbnail().size.y/frame.size.y),leave)
	var pose := Transform2D(angle*(1.0-leave),scale,0,position)
	if from_well and enter<1.0:
		pose = stored_basis.interpolate_with(Transform2D.IDENTITY,enter)
		pose.origin = position
	c.draw_set_transform_matrix(pose)
	if tile.print_data.has("icon"):
		c.draw_rect(Rect2(frame.position+Vector2(3,5),frame.size),Color(0.02,0.06,0.045,0.36))
	tile.face(c,frame)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if tile.featured() and phase>=0.43 and phase<0.88 and w>=390:
		var mark := "FOIL"
		if tile.print_data.has("icon"): mark = "COLLECTIBLE"
		elif tile.print_data.get("box",false): mark = "GUARANTEED"
		elif tile.print_data.get("misprint",false): mark = "DOUBLE STRUCK"
		var stamp_w := 85.0 if compact else 115.0
		var stamp_position := Vector2(minf(w-stamp_w*0.62-12,position.x+frame.size.x*0.46+stamp_w*0.30),arena.end.y-16)
		var strike := smoothstep(0.43,0.54,phase)
		c.draw_set_transform(stamp_position-Vector2(0,(1-strike)*18),-0.10,Vector2.ONE*lerpf(1.22,1,strike))
		var seal_rect := Rect2(-stamp_w*0.5,-13,stamp_w,26)
		c.draw_rect(seal_rect,Color("#e2cf98"))
		c.draw_rect(seal_rect.grow(-3),Color("#7b4432"),false,1.5)
		caption(c,seal_rect,mark,13,Color("#673e32"))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if phase>=0.24 and leave<0.90:
		_pull_label(c, label, index, tile, accent, compact, w)
	return pose * frame


static func _pull_label(c: Control, label: Rect2, index: int, tile: Reward, accent: Color, compact: bool, w: float) -> void:
	Reward.stub(c,label,accent.darkened(0.3))
	var number_w := 45.0 if w<450 else 61.0
	var split := label.position.x+number_w
	c.draw_dashed_line(Vector2(split,label.position.y+4),Vector2(split,label.end.y-4),MARK,1,3)
	caption(c,Rect2(label.position,Vector2(number_w,label.size.y)),"%02d" % (index+1),21,Reward.INK)
	var title := Rect2(split+6,label.position.y+2,label.size.x-number_w-17,label.size.y*0.55)
	caption(c,title,tile.print_data.title,19 if compact else 23,Reward.INK)
	caption(c,Rect2(title.position.x,title.end.y,title.size.x,label.size.y*0.39),tile.print_data.detail,13 if compact else 15,Reward.MUTED)
