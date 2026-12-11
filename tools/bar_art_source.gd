extends "res://scripts/ui/bar_interior_art.gd"
## Source geometry for the Bar atlas, used by bake_bar_art.gd.


func draw_backdrop() -> void:
	rect(-325,0,1935,720,"11172b")
	# Wall panels and ceiling
	rect(-325,0,1935,65,"171827")
	# Subtle ceiling boards, converging toward the same room center.
	for y in [8,26,42,55]:
		line(Vector2(-325,y),Vector2(1610,y),"101321",2)
	for x in range(-500,2000,240):
		line(Vector2(x,0),depth_point(Vector2(x,0),0.27),"20202e",1)
	rect(-325,64,1935,351,"101b30")
	for i in range(-3,20):
		rect(i*112,65,2,350,"20283b")
	rect(-325,310,1935,105,"131b29")
	rect(-325,310,1935,5,"493344")
	wood_floor()
	mood_pool(Vector2(420,545),Vector2(390,100),Color(0.75,0.34,0.19,0.23))
	mood_pool(Vector2(1110,535),Vector2(220,100),Color(0.94,0.58,0.24,0.30))
	mood_pool(Vector2(915,440),Vector2(155,42),Color(0.68,0.15,0.38,0.18))
	mood_pool(Vector2(1450,450),Vector2(185,65),Color(0.85,0.46,0.22,0.18))
	directional_shadows()
	_art_transform(art_offset+Vector2(175,0),0,Vector2.ONE)
	# Restroom entrance with its own label.
	rect(1300,151,110,264,"382a37")
	rect(1307,158,96,257,"242333")
	rect(1313,164,84,245,"292737")
	paint.draw_circle(Vector2(1320,310),4,Color("92785e"))
	rect(1315,195,80,44,"51404a")
	rect(1318,198,74,38,"9c8b72")
	paint.draw_circle(Vector2(1355,210),6,Color("4e4145"))
	paint.draw_arc(Vector2(1355,210),4,0,PI,16,Color("d8c3a0"),1.5)
	var restroom_text := "RESTROOMS"
	var text_width := ThemeDB.fallback_font.get_string_size(restroom_text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	label_at(restroom_text,Vector2(1355-text_width*0.5,229),10,"40343e")
	_art_transform(art_offset,0,Vector2.ONE)
	# Back bar cabinetry
	rect(65,95,735,235,"111827")
	rect(78,106,709,210,"493641")
	rect(86,114,693,194,"171e34")
	for y in [190,295]:
		rect(88,y,689,8,"795345")
		rect(88,y+8,689,4,"4c344b")
		rect(90,y-3,685,3,"a16c50")
	road_sign()


# Authoring entry point used by tools/bake_bar_art.gd. Only fixed artwork is
# rasterized. The same Godot paths still define the shapes and their poses.
func draw_atlas(target: CanvasItem) -> void:
	paint = target
	paint_transform = Transform2D.IDENTITY
	art_offset = ART_ORIGIN
	_art_transform(art_offset)
	draw_backdrop()
	entrance_wall()
	draw_exit_sign()
	floor_crack()
	broken_beer_bottle()
	games_ceiling()
	arcade_racer()
	wall_memorabilia()
	entrance_atm()
	mood_pool(Vector2(915,117), Vector2(150,40), Color(0.82,0.10,0.35,0.22))
	mood_pool(Vector2(915,162), Vector2(145,45), Color(0.10,0.75,0.72,0.16))
	prepare_neon()
	for i in neon_paths.size():
		tube(neon_paths[i], neon_colors[i])
	dartboard(Vector2(1280,220))
	pub_high_top(Vector2(1500,495),0.76)
	art_offset = COUNTER.position - COUNTER_ORIGIN
	_art_transform(art_offset)
	bar_return()
	bar_support()
	counter_face()
	counter_props()
	trash_can()
	for i in range(6):
		stool(Vector2(175 + i * 110, 455))
	art_offset = POOL.position - POOL_ORIGIN
	_art_transform(art_offset)
	pool_table()
	art_offset = CARDS.position - CARDS_ORIGIN
	_art_transform(art_offset)
	pub_high_top(Vector2(1460,650),0.91)
	art_offset += CARD_OFFSET
	_art_transform(art_offset)
	card_table()
	art_offset = REGISTER.position - REGISTER_ORIGIN
	_art_transform(art_offset)
	back_counter()
	for i in range(17):
		_art_transform(BOTTLE_ORIGIN + Vector2(i * BOTTLE_CELL.x + 17, 86))
		draw_bottle_face(i)


func draw_exit_sign() -> void:
	var door := exit_door_bounds()
	var sign_at := Vector2(door.position.x + 3, door.position.y - 21)
	rect(sign_at.x + 1, sign_at.y + 2, 35, 16, "181624")
	rect(sign_at.x, sign_at.y, 35, 16, "4e2839")
	rect(sign_at.x + 2, sign_at.y + 2, 31, 12, "9f384e")
	label_at("EXIT", sign_at + Vector2(6, 12), 11, "fff0c6")


func counter_face() -> void:
	poly([depth_point(Vector2(48, 385), 0.20), depth_point(Vector2(845, 385), 0.20), Vector2(845, 385), Vector2(48, 385)], "70463f")
	rect(48, 385, 797, 16, "95684f")
	line(depth_point(Vector2(125, 385), 0.20), depth_point(Vector2(845, 385), 0.20), "98634d")
	line(Vector2(50, 386), Vector2(843, 386), "b17b58")
	rect(58,401,777,100,"48253e")
	for i in range(7):
		rect(70+i*108,411,99,72,"492c3d")
		rect(74+i*108,415,91,64,"3c2635")
	rect(58,488,777,9,"74523f")


func draw_bottle_face(i: int) -> void:
	var colors := ["a64b69","367e79","b47b47","69568f","547e53"]
	var h: float = 43+float(i%4)*8
	var w: float = 19+float(i%3)*4
	var x := -w/2
	rect(x+5,-h-15,w-10,18,"c4a16d")
	rect(x+4,-h-17,w-8,5,"e4bb82")
	poly([Vector2(x+5,-h),Vector2(x,-h+9),Vector2(x,0),Vector2(x+w,0),Vector2(x+w,-h+9),Vector2(x+w-5,-h)],colors[i%5])
	rect(x+3,-h+12,3,h-16,"c5a5a0")
	rect(x+4,-25,w-8,16,"d9bb94")
	rect(x+6,-21,w-12,2,"685568")


func stool(p:Vector2) -> void:
	_art_transform(art_offset+p,0,Vector2.ONE)
	poly([Vector2(-25,82),Vector2(25,82),Vector2(34,91),Vector2(-34,91)],"101321")
	rect(-5,5,10,79,"96746b")
	rect(-2,8,3,70,"e3b28c")
	line(Vector2(-22,53),Vector2(22,53),"b28b73",5)
	# Round swivel seat with rotating upholstery seams and highlights.
	_art_transform(art_offset+(p+Vector2(0,8)),0,Vector2(1.0,1.0*0.36))
	for layer in range(12,0,-2):
		paint.draw_circle(Vector2(0,float(layer)*2.2),41,Color("48283d").lerp(Color("87495f"),1.0-float(layer)/14.0))
	paint.draw_circle(Vector2.ZERO,41,Color("773b58"))
	paint.draw_circle(Vector2(0,-8),39,Color("794054"))
	paint.draw_arc(Vector2(0,-8),38,PI,TAU,40,Color("9c596c"),2)
	paint.draw_arc(Vector2(0,-8),35,0,TAU,48,Color("a56a76"),2)
	_art_transform(art_offset)


func pool_table() -> void:
	# Symmetrical projection, with continuous cabinet and cushion rails.
	for p in [Vector2(965,430),Vector2(1245,430),Vector2(950,473),Vector2(1260,473)]:
		var h: float = 503.0-p.y if p.y < 450.0 else 543.0-p.y
		poly([p,p+Vector2(20,0),p+Vector2(15,h),p+Vector2(5,h)],"392b3b")
		line(p+Vector2(3,0),p+Vector2(7,h),"59404a",3)
	poly([Vector2(940,446),Vector2(1290,446),Vector2(1290,475),Vector2(940,475)],"4b2b40")
	rect(951,454,328,5,"694151")
	rect(954,468,322,5,"352333")
	poly([Vector2(955,368),Vector2(1275,368),Vector2(1290,446),Vector2(940,446)],"79505a")
	poly([Vector2(970,382),Vector2(1260,382),Vector2(1272,432),Vector2(958,432)],"173d3b")
	poly([Vector2(975,388),Vector2(1255,388),Vector2(1265,428),Vector2(965,428)],"205c52")
	line(Vector2(962,372),Vector2(1268,372),"a07070",2)
	line(Vector2(946,442),Vector2(1284,442),"a07070",2)
	for p in [Vector2(970,382),Vector2(1260,382),Vector2(958,432),Vector2(1272,432),Vector2(1115,382),Vector2(1115,432)]:
		_art_transform(art_offset+p,0,Vector2(1.0,1.0*0.7))
		paint.draw_circle(Vector2.ZERO,9,Color("50343f"))
		paint.draw_circle(Vector2.ZERO,6.5,Color("101a24"))
		_art_transform(art_offset,0,Vector2.ONE)


func dartboard(p:Vector2) -> void:
	paint.draw_circle(p,39,Color("0e1525"))
	paint.draw_circle(p,34,Color("b78d62"))
	for i in range(20):
		var a:float = i*TAU/20.0
		var b:float = (i+1)*TAU/20.0
		poly([p,p+Vector2.from_angle(a)*30,p+Vector2.from_angle(b)*30],"263d40" if i%2==0 else "c5aa85")
	paint.draw_arc(p,22,0,TAU,48,Color("a84661"),3)
	paint.draw_circle(p,8,Color("477b66"))
	paint.draw_circle(p,4,Color("ce5268"))


func tube(path: PackedVector2Array, color: Color) -> void:
	for width in [18.0, 12.0, 7.0]:
		var halo := color
		halo.a = 0.09
		paint.draw_polyline(path, halo, width)
	paint.draw_polyline(path, color, 4.0)
	paint.draw_polyline(path, color.lerp(Color.WHITE,0.45), 1.8)
	# Round joins and end caps prevent gaps at low resolution.
	for point in path:
		paint.draw_circle(point,2.0,color)
		paint.draw_circle(point,0.9,color.lerp(Color.WHITE,0.45))


func wood_floor() -> void:
	# Project a regular staggered plank grid onto the floor plane.
	rect(-325,410,1935,310,"211923")
	var shades := ["302129","33232a","35252b","312229","34242a"]
	for r in range(16):
		var t0: float = float(r)/16.0
		var t1: float = float(r+1)/16.0
		var y0: float = 410.0+310.0*(0.55*t0+0.45*t0*t0)
		var y1: float = 410.0+310.0*(0.55*t1+0.45*t1*t1)
		var w0: float = lerpf(86.0,150.0,t0)
		var w1: float = lerpf(86.0,150.0,t1)
		for j in range(-13,25):
			var k: float = float(j)+float(r%2)*0.5
			var a := Vector2(640.0+k*w0,y0)
			var b := Vector2(640.0+(k+1.0)*w0-1.0,y0)
			var c := Vector2(640.0+(k+1.0)*w1-1.0,y1-1.0)
			var d := Vector2(640.0+k*w1,y1-1.0)
			if maxf(b.x, c.x) < -327.0 or minf(a.x, d.x) > 1612.0:
				continue
			poly([a,b,c,d],shades[posmod(j*7+r*3,5)])
			line(a,b,"402c30",1.0)
			var left := a.lerp(d,0.55)
			var right := b.lerp(c,0.55)
			line(left.lerp(right,0.18),left.lerp(right,0.78),"2c2028",1.0)


func directional_shadows() -> void:
	cast_shadow(Vector2(58,497),777.0,Vector2(-65,40))
	for i in range(6):
		cast_shadow(Vector2(175+i*110-34,546),68.0,Vector2(-43,35))
	for p in [Vector2(965,503),Vector2(1245,503),Vector2(950,543),Vector2(1260,543)]:
		cast_shadow(p,20.0,Vector2(-55,38))


func plate(p: Vector2, _angle: float, state: String, number: String, base: String, ink: String) -> void:
	_art_transform(art_offset+p,0.0,Vector2(1.0,1.0*0.65))
	rect(-2,3,98,33,"090e1a")
	rect(0,0,96,30,base)
	paint.draw_rect(Rect2(2,2,92,26),Color(ink),false,1.5)
	label_at(state,Vector2(8,10),8,ink)
	label_at(number,Vector2(13,24),14,ink)
	for x in [5,90]:
		paint.draw_circle(Vector2(x,5),1.5,Color("34303b"))
	_art_transform(art_offset,0,Vector2.ONE)


func wall_memorabilia() -> void:
	# Narrow strip above the back bar; leave the neon and dartboard clear.
	plate(Vector2(96,79),-0.035,"FLORIDA","SUN 82","817c65","354e49")
	plate(Vector2(206,79),0.025,"NEVADA","777 NGT","626c80","b0a58a")
	plate(Vector2(316,79),-0.025,"CALIFORNIA","PAC 64","8b806d","59414b")
	# Small framed coastal postcard. Fit the narrow strip below the crown.
	_art_transform(art_offset+Vector2(0,79.0-66.0*0.65),0,Vector2(1.0,1.0*0.65))
	rect(438,66,82,29,"30232c")
	rect(442,69,74,23,"5b6879")
	rect(442,80,74,12,"355d63")
	paint.draw_circle(Vector2(499,77),5,Color("b58a69"))
	poly([Vector2(442,92),Vector2(442,84),Vector2(470,82),Vector2(487,92)],"87745e")
	line(Vector2(455,88),Vector2(459,72),"283b3b",2)
	for end in [Vector2(449,73),Vector2(451,68),Vector2(469,71),Vector2(467,77)]:
		line(Vector2(459,72),end,"283b3b",2)
	# A small enamel beer advertisement.
	rect(539,66,102,29,"352832")
	rect(542,69,96,23,"76534b")
	label_at("ICE COLD",Vector2(549,84),12,"b5a28a")
	_art_transform(art_offset,0,Vector2.ONE)
	# Working clock, kept clear of the bottle shelves.
	_art_transform(art_offset+Vector2(755,90),0,Vector2.ONE*0.65)
	var cp := Vector2.ZERO
	paint.draw_circle(cp+Vector2(2,3),17,Color("080e1b"))
	paint.draw_circle(cp,16,Color("655044"))
	paint.draw_circle(cp,13,Color("a39a7d"))
	for i in range(12):
		var v := Vector2.UP.rotated(i*TAU/12.0)
		line(cp+v*10,cp+v*12,"423b3c",1)
	line(cp,cp+Vector2.UP.rotated((9.0 + 40.0 / 60.0)*TAU/12.0)*7,"39343a",2)
	line(cp,cp+Vector2.UP.rotated(40.0*TAU/60.0)*10,"39343a",1.5)
	_art_transform(art_offset,0,Vector2.ONE)
	# Pinned bills and a small beer mirror on the open wall below the neon.
	for i in range(3):
		var p := Vector2(650+i*24,82+float(i%2)*3)
		_art_transform(art_offset+p,(i-1)*0.12,Vector2.ONE)
		rect(0,0,23,12,"68735d")
		paint.draw_rect(Rect2(2,2,19,8),Color("384e46"),false,1)
		paint.draw_circle(Vector2(11,6),3,Color("465d50"))
		paint.draw_circle(Vector2(11,1),1.4,Color("b28a67"))
	_art_transform(art_offset,0,Vector2.ONE)
	poster(Vector2(1380,145),70,80,1)
	poster(Vector2(-165,85),82,115,0)
	poster(Vector2(-67,144),82,105,2)


func counter_props() -> void:
	# Low brass draft tower and three independently sprung handles.
	for i in range(5,0,-1):
		var spread := float(i)*1.5
		paint.draw_colored_polygon(PackedVector2Array([Vector2(278-spread,357),Vector2(388+spread,357),Vector2(380+spread,361+spread),Vector2(270-spread,361+spread)]),Color(0.09,0.06,0.09,0.075))
	rect(278,349,110,9,"343039")
	rect(282,347,102,3,"77634d")
	for i in range(3):
		var x: float = 302.0+i*32.0
		rect(x-6,316,12,32,"66513d")
		rect(x-4,316,3,30,"a18a60")
		paint.draw_circle(Vector2(x,316),8,Color("8c7350"))
		line(Vector2(x,316),Vector2(x-10,310),"a38a60",7)
		line(Vector2(x-10,310),Vector2(x-10,300),"786449",5)


func back_counter() -> void:
	poly([depth_point(Vector2(48,385),80.0/145.0),depth_point(Vector2(800,326),0.24),Vector2(800,326),depth_point(Vector2(48,385),59.0/145.0)],"523b37")
	rect(depth_point(Vector2(48,385),59.0/145.0).x,326,800-depth_point(Vector2(48,385),59.0/145.0).x,12,"372a32")
	glass_stack(Vector2(140,321),3)
	glass_stack(Vector2(173,321),2)
	glass_stack(Vector2(207,321),3)
	_art_transform(art_offset+Vector2(0,-34),0,Vector2.ONE)
	# Compact vintage register, angled keyboard and mechanical drawer.
	poly([Vector2(645,358),Vector2(737,358),Vector2(727,366),Vector2(635,366)],"362830")
	rect(645,336,92,22,"353b40")
	rect(650,307,78,30,"3f4748")
	rect(655,311,68,17,"172b2b")
	label_at("0.00",Vector2(687,324),13,"83ad89")
	poly([Vector2(650,331),Vector2(728,331),Vector2(740,349),Vector2(641,349)],"59605b")
	for r in range(3):
		for c in range(7):
			rect(651+c*11-r*2,333+r*5,7,3,"9b9380" if c<6 else "926052")
	_art_transform(art_offset)


func glass_stack(p: Vector2, count: int) -> void:
	for i in range(count):
		var y: float = p.y-i*8.0
		poly([Vector2(p.x-10,y),Vector2(p.x+10,y),Vector2(p.x+7,y-23),Vector2(p.x-7,y-23)],"405456")
		line(Vector2(p.x-10,y),Vector2(p.x+10,y),"81918b",2)
		line(Vector2(p.x-5,y-20),Vector2(p.x-7,y-3),"718781",2)


func trash_can() -> void:
	# Tucked under the left end of the customer counter.
	var p := Vector2(94,508)
	cast_shadow(p+Vector2(-17,0),34.0,Vector2(-24,18))
	poly([p+Vector2(-20,-43),p+Vector2(20,-43),p+Vector2(15,0),p+Vector2(-15,0)],"30323b")
	poly([p+Vector2(-16,-39),p+Vector2(-8,-39),p+Vector2(-6,-3),p+Vector2(-12,-3)],"44434a")
	rect(p.x-21,p.y-47,42,6,"55515a")
	rect(p.x-17,p.y-46,34,3,"181a25")
	line(p+Vector2(-12,-35),p+Vector2(-9,-7),"55505a",1.0)


func poster(p: Vector2, w: float, h: float, kind: int) -> void:
	rect(p.x+3,p.y+4,w,h,"090e1a")
	rect(p.x,p.y,w,h,"483740")
	_art_transform(art_offset+p,0,Vector2.ONE)
	rect(4,4,w-8,h-8,"263849")
	if kind == 0:
		rect(7,7,w-14,h*0.52,"78545f")
		paint.draw_circle(Vector2(w*0.65,h*0.35),19,Color("bd8c70"))
		rect(7,h*0.55,w-14,h*0.24,"35575e")
		for j in range(4):
			line(Vector2(12,h*0.59+j*5),Vector2(w-12,h*0.59+j*5),"62777a",1)
		line(Vector2(20,h*0.77),Vector2(27,h*0.25),"202d39",4)
		for q in [Vector2(9,26),Vector2(14,17),Vector2(39,16),Vector2(48,29)]:
			line(Vector2(27,h*0.25),q,"202d39",3)
		label_at("COASTAL",Vector2(10,h-10),12,"c1a58c")
	elif kind == 1:
		paint.draw_circle(Vector2(w*0.5,h*0.39),27,Color("151c2b"))
		for r in [23,19,15]:
			paint.draw_arc(Vector2(w*0.5,h*0.39),r,0,TAU,40,Color("3c4657"),1)
		paint.draw_circle(Vector2(w*0.5,h*0.39),9,Color("aa716f"))
		label_at("MIDNIGHT",Vector2(8,h-22),11,"c4a28c")
		label_at("RADIO",Vector2(8,h-9),11,"c4a28c")
	else:
		rect(7,7,w-14,h-14,"65434f")
		poly([Vector2(20,28),Vector2(w-20,28),Vector2(w*0.5,65)],"b78d7c")
		line(Vector2(w*0.5,65),Vector2(w*0.5,76),"d1b59b",3)
		line(Vector2(w*0.5-13,76),Vector2(w*0.5+13,76),"d1b59b",3)
		paint.draw_circle(Vector2(w-26,25),7,Color("a4a174"))
		label_at("AFTER HOURS",Vector2(9,h-12),10,"d1b59b")
	_art_transform(art_offset,0,Vector2.ONE)


func card_table() -> void:
	# Compact burgundy card table, viewed from the same shallow angle.
	cast_shadow(Vector2(965,680),205,Vector2(-40,20))
	for x in [960,1165]:
		rect(x,565,13,115,"302333")
		rect(x+2,568,4,110,"59404a")
	paint.draw_colored_polygon(CARD_FRONT,Color("382330"))
	poly([Vector2(950,508),Vector2(1180,508),Vector2(1210,535),Vector2(1188,566),Vector2(942,566),Vector2(920,535)],"80505c")
	poly([Vector2(956,515),Vector2(1174,515),Vector2(1197,535),Vector2(1180,557),Vector2(950,557),Vector2(933,535)],"633344")
	line(Vector2(950,568),Vector2(1180,568),"a06a72",2)
	# Fine felt markings and a dealer tray at the back edge.
	line(Vector2(959,518),Vector2(1170,518),"986c71",1)
	for x in [975,1020,1065,1110,1155]:
		_art_transform(art_offset+Vector2(x,548),0,Vector2(1.0,1.0*0.55))
		paint.draw_arc(Vector2.ZERO,10,0,TAU,24,Color("b28e83"),1.4)
		_art_transform(art_offset,0,Vector2.ONE)
	paint.draw_arc(Vector2(1065,510),32,0.55,PI-0.55,24,Color("a77b72"),1.2)
	rect(1098,520,65,10,"33252f")
	for i in range(6):
		var cx: float = 1102+i*10
		rect(cx,522,7,6,["ad8c68","a75a62","62817b"][i%3])
		line(Vector2(cx+2,522),Vector2(cx+2,528),"d0b49a",1)
	for j in range(2):
		var cx: float = 990+j*12
		rect(cx+1,522,11,15,"352631")
		rect(cx,520,11,15,"d8cbb0")
		label_at("A" if j==0 else "K",Vector2(cx+1,527),7,"874b55" if j==0 else "30313a")
		paint.draw_circle(Vector2(cx+6,531),2,Color("874b55" if j==0 else "30313a"))
	for j in range(3):
		var cp := Vector2(1145+j*7,545-j*2)
		paint.draw_circle(cp+Vector2(0,2),4,Color("372934"))
		paint.draw_circle(cp,4,Color("b68b67" if j%2==0 else "9b5262"))
		paint.draw_arc(cp,2.5,0,TAU,16,Color("d0b49a"),1)
	# Padded rim seam and cabinet hardware.
	line(Vector2(946,562),Vector2(1184,562),"a16c76",1.5)
	for x in [950,1180]:
		rect(x,572,5,3,"9c795e")


# Shared stylized perspective: horizontal convergence is deliberately mild
# to preserve the existing nearly straight-on composition.
func depth_point(p: Vector2, amount: float) -> Vector2:
	return Vector2(430.0+(p.x-430.0)*(1.0-amount*0.25),240.0+(p.y-240.0)*(1.0-amount))


func games_ceiling() -> void:
	# Solid dropped ceiling: front fascia reaches the main ceiling plane.
	var near_left := Vector2(1295,98)
	var near_right := Vector2(1750,98)
	var back_left := depth_point(near_left,0.22)
	var back_right := depth_point(near_right,0.22)
	var upper_left := Vector2(near_left.x,0)
	var upper_right := Vector2(near_right.x,0)
	poly([upper_left,upper_right,near_right,near_left],"352631")
	poly([Vector2(back_left.x,0),upper_left,near_left,back_left],"29212d")
	poly([near_left,near_right,back_right,back_left],"3b2930")
	line(near_left,near_right,"62423e",4)
	line(near_left,back_left,"63443f",2)
	line(back_left,back_right,"63443f",2)
	for t in [0.25,0.5,0.75]:
		line(near_left.lerp(back_left,t),near_right.lerp(back_right,t),"4b3237",1)
	for x in [1320.0,1530.0]:
		var fixture := Vector2(x,111)
		_art_transform(art_offset+fixture,0,Vector2(1.0,1.0*0.35))
		paint.draw_circle(Vector2.ZERO,16,Color("77533d"))
		paint.draw_circle(Vector2.ZERO,10,Color("d9ad70"))
		_art_transform(art_offset,0,Vector2.ONE)
		for i in range(8):
			var t := float(i)/7.0
			var w := lerpf(82.0,38.0,t)
			paint.draw_polygon(PackedVector2Array([fixture+Vector2(-9,2),fixture+Vector2(9,2),fixture+Vector2(w,290),fixture+Vector2(-w,290)]),PackedColorArray([Color(1.0,0.65,0.32,0.025),Color(1.0,0.65,0.32,0.025),Color(1.0,0.65,0.32,0.0),Color(1.0,0.65,0.32,0.0)]))


func mood_pool(p: Vector2, radii: Vector2, tint: Color) -> void:
	# Nested soft ellipses on the floor, behind all furniture.
	for i in range(16,0,-1):
		var t := float(i)/16.0
		var points := PackedVector2Array()
		for j in range(48):
			var a := float(j)*TAU/48.0
			points.append(p+Vector2(cos(a)*radii.x,sin(a)*radii.y)*t)
		var c := tint
		c.a = tint.a*(1.0-t*0.65)/16.0
		paint.draw_colored_polygon(points,c)


func arcade_racer() -> void:
	# Compact vintage driving cabinet tucked against the back wall.
	var x: float = 1350.0
	var y: float = 238.0
	cast_shadow(Vector2(x,419),100,Vector2(-28,18))
	poly([Vector2(x,y),Vector2(x+83,y),Vector2(x+94,y+17),Vector2(x+94,y+181),Vector2(x,y+181)],"392c3e")
	rect(x+5,y+5,77,24,"74404a")
	label_at("TURBO",Vector2(x+13,y+22),15,"d2ae79")
	rect(x+8,y+34,71,62,"111723")
	rect(x+13,y+39,61,49,"344b58")
	poly([Vector2(x+13,y+88),Vector2(x+39,y+56),Vector2(x+49,y+56),Vector2(x+74,y+88)],"4d454e")
	rect(x+8,y+99,75,12,"78504b")
	paint.draw_circle(Vector2(x+46,y+108),15,Color("151722"))
	paint.draw_arc(Vector2(x+46,y+108),12,0,TAU,32,Color("80716c"),3)
	line(Vector2(x+34,y+108),Vector2(x+58,y+108),"80716c",3)
	line(Vector2(x+46,y+108),Vector2(x+46,y+119),"80716c",3)
	rect(x+9,y+132,8,38,"9a5a4b")
	rect(x+20,y+132,5,38,"b18a60")
	# Molded seat and low base.
	rect(x+50,y+177,65,10,"241c2a")
	poly([Vector2(x+70,y+127),Vector2(x+92,y+127),Vector2(x+105,y+162),Vector2(x+69,y+162)],"553342")
	rect(x+48,y+160,57,13,"71404d")
	rect(x+66,y+173,18,8,"312330")


func bar_return() -> void:
	var front := depth_point(Vector2(48,385),0.20)
	var inner := depth_point(Vector2(125,385),0.20)
	var back := depth_point(Vector2(48,385),59.0/145.0)
	var back_inner := depth_point(Vector2(125,385),59.0/145.0)
	var outer := Vector2(48,385)
	# One uninterrupted projected outside edge and matching cabinet fascia.
	poly([back,outer,Vector2(60,497),back+Vector2(0,112)],"392737")
	poly([back+Vector2(5,18),outer+Vector2(5,18),Vector2(63,482),back+Vector2(5,97)],"482c3d")
	poly([back+Vector2(0,103),Vector2(60,488),Vector2(60,497),back+Vector2(0,112)],"74523f")
	poly([back,back_inner,inner,front],"70463f")
	poly([back,outer,outer+Vector2(0,16),back+Vector2(0,12)],"70463f")
	line(back,outer,"98634d",1)
	poly([back_inner,inner,inner+Vector2(0,9),back_inner+Vector2(0,9)],"523b37")
	line(back_inner,inner,"98634d",2)


func bar_support() -> void:
	var x := 134.0
	var top := 59.0
	var foot := 374.0
	poly([Vector2(x-12,top),Vector2(x+12,top),Vector2(x+12,foot-8),Vector2(x-12,foot-8)],"35262d")
	rect(x-12,top,5,foot-top-8,"65463e")
	rect(x+8,top,4,foot-top-8,"241e2a")
	rect(x-18,top-5,36,10,"4d3538")
	rect(x-15,top+5,30,6,"65463e")
	poly([Vector2(x-16,foot-10),Vector2(x+16,foot-10),Vector2(x+19,foot),Vector2(x-19,foot)],"65463e")
	rect(x-19,foot,38,4,"432e32")
	line(Vector2(x-18,foot),Vector2(x+18,foot),"91634c",1)


func road_sign() -> void:
	var p := Vector2(-125,255)
	rect(p.x-30,p.y-39,64,84,"0b1220")
	rect(p.x-32,p.y-42,64,84,"77634e")
	rect(p.x-29,p.y-39,58,78,"b5a58a")
	rect(p.x-27,p.y-37,54,74,"b5a58a")
	label_at("SPEED",p+Vector2(-22,-17),13,"34313a")
	label_at("LIMIT",p+Vector2(-20,-2),13,"34313a")
	label_at("35",p+Vector2(-17,26),28,"34313a")
	for v in [Vector2(-25,-35),Vector2(25,-35),Vector2(-25,35),Vector2(25,35)]:
		paint.draw_circle(p+v,1.5,Color("59463b"))


func pub_high_top(p: Vector2, size_factor: float) -> void:
	cast_shadow(p+Vector2(-25,0)*size_factor,50*size_factor,Vector2(-35,18)*size_factor)
	_art_transform(art_offset+p,0,Vector2.ONE*size_factor)
	poly([Vector2(-23,-5),Vector2(23,-5),Vector2(30,2),Vector2(22,8),Vector2(-22,8),Vector2(-30,2)],"24212e")
	rect(-5,-100,10,102,"39313a")
	rect(-4,-99,3,98,"766052")
	poly([Vector2(-55,-108),Vector2(55,-108),Vector2(55,-99),Vector2(40,-91),Vector2(-40,-91),Vector2(-55,-99)],"493039")
	_art_transform(art_offset+(p+Vector2(0,-108)*size_factor),0,Vector2(1.0*size_factor,1.0*size_factor*0.28))
	paint.draw_circle(Vector2.ZERO,55,Color("785044"))
	paint.draw_arc(Vector2.ZERO,53,0,TAU,48,Color("a27557"),2)
	paint.draw_circle(Vector2(-22,0),8,Color("49343e"))
	paint.draw_circle(Vector2(20,9),8,Color("49343e"))
	_art_transform(art_offset,0,Vector2.ONE)


func floor_crack() -> void:
	var points := [Vector2(1360,424),Vector2(1372,427),Vector2(1380,424),Vector2(1391,431),Vector2(1406,430),Vector2(1418,434)]
	for i in range(points.size()-1):
		line(points[i]+Vector2(0,2),points[i+1]+Vector2(0,2),"65443d",1)
		line(points[i],points[i+1],"17151e",2)
	line(points[3],Vector2(1387,437),"17151e",1)
