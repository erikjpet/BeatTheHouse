extends "res://scripts/ui/apartment_floor.gd"

# Static furnishings and all floor shadows share one texture. The live layer
# animates over it, including when no input arrives or the placement tool is open.
var light := Vector4(-1, -1, -1, -1)


func set_light(day: float, bedroom: float, living: float, tv: float) -> void:
	var next := (Vector4(day, bedroom, living, tv) * 8.0).round() / 8.0
	if next == light:
		return
	light = next
	queue_redraw()
	var target := get_viewport() as SubViewport
	target.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_mood_pool(Vector2(400,463),Vector2(135,39),Color(1.0,0.62,0.32),0.24*light.y)
	_mood_pool(Vector2(1536,469),Vector2(175,47),Color(1.0,0.63,0.33),0.29*light.z)
	_mood_pool(Vector2(1880,461),Vector2(220,40),Color(1.0,0.70,0.40),0.18)
	_mood_pool(Vector2(300,447),Vector2(125,25),Color(0.39,0.62,0.96),0.13*(1.0-light.x))
	_mood_pool(Vector2(475,590),Vector2(155,38),Color(1.0,0.68,0.42),0.10)
	_mood_pool(Vector2(850,590),Vector2(130,34),Color(0.65,0.67,0.91),0.08)
	_soft_contact(Vector2(84.5,424),Vector2(74,8),0.40)
	_soft_contact(Vector2(415,431),Vector2(46,12),0.32)
	_soft_contact(Vector2(1880,430),Vector2(177,15),0.35)
	_soft_contact(Vector2(2105,430),Vector2(51,13),0.38)
	_soft_contact(Vector2(2020,501),Vector2(29,10),0.34)
	_soft_contact(Vector2(1536,442),Vector2(24,9),0.34)
	_soft_contact(Vector2(1573,445),Vector2(26,10),0.36)
	_soft_contact(Vector2(1875,500),Vector2(112,15),0.40)
	_soft_contact(Vector2(1793,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1827,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1913,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1947,545),Vector2(9,5),0.35)
	draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_draw_connected_bath()
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	rect(1010,105,64,300,"29283c")
	rect(1010,105,64,5,"494052")
	rect(1010,112,64,2,"5b4b58")
	rect(1010,405,64,15,"4a3545")
	draw_set_transform(Vector2(-50,ROOM_DROP-40)/pixel_size,0,Vector2.ONE/pixel_size)
	_draw_bedroom_rug()
	draw_set_transform(Vector2(118,ROOM_DROP-40)/pixel_size,0,Vector2(0.82,1)/pixel_size)
	_soft_contact(Vector2(270,468),Vector2(112,18),0.40)
	draw_set_transform(Vector2(118,ROOM_DROP-40)/pixel_size,0,Vector2(0.82,1)/pixel_size)
	# Front-facing bed: headboard against wall, foot toward viewer.
	rect(70,290,230,130,"44303e")
	rect(77,298,216,8,"956b66")
	for i in range(5): rect(86+i*42,310,2,77,"654754")
	poly([Vector2(85,350),Vector2(285,350),Vector2(300,465),Vector2(70,465)],"d0b8b3")
	rect(70,465,230,40,"513847"); rect(75,471,220,8,"966879")
	rect(82,505,10,10,"29232e"); rect(278,505,10,10,"29232e")
	for x in [94,190]:
		poly([Vector2(x,354),Vector2(x+86,354),Vector2(x+90,388),Vector2(x-4,388)],"d8c5bc")
		rect(x+5,358,76,3,"eee0d1")
	poly([Vector2(85,395),Vector2(285,395),Vector2(300,465),Vector2(70,465)],"8c607a")
	rect(70,465,230,20,"795069")
	for i in range(7):
		draw_line(Vector2(92+i*29,397),Vector2(79+i*35,463),Color("a5768d"),2)
	rect(74,448,222,8,"d4bda5"); rect(70,456,230,12,"b59b86")
	_soft_contact(Vector2(1340,445),Vector2(166,21),0.43)
	draw_set_transform(Vector2(420+20,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Kitchenette: layered joinery and warm task lighting.
	rect(1275,153,340,116,"302936")
	rect(1275,153,5,107,"49343f")
	rect(1280,150,330,110,"493b49")
	for i in range(4):
		_kitchen_panel(1285+i*81,157,75,95,true)
	rect(1280,265,330,80,"343342")
	for j in range(4):
		for i in range(11):
			var tx := 1281+i*30
			var ty := 266+j*19
			rect(tx,ty,28,17,["51434a","59474b","4c4149"][ (i+j*2)%3 ])
			rect(tx,ty,28,1,"6a5152")
	for i in range(16):
		draw_rect(Rect2(1280,262+i*5,330,5),Color(1.0,0.66,0.32,0.19*pow(1.0-float(i)/16.0,2)))
	rect(1282,258,326,4,"ffe0a6")
	rect(1280,354,330,76,"49343e")
	for i in range(4):
		_kitchen_panel(1285+i*81,360,75,61,false)
	rect(1280,422,330,8,"302631")
	poly([Vector2(1270,340),Vector2(1270,329),Vector2(1606,329),Vector2(1620,340)],"d1ad90")
	rect(1270,340,350,14,"a67b68")
	rect(1270,340,350,3,"e0b99a")
	rect(1270,351,350,3,"79574f")
	poly([Vector2(1386,331),Vector2(1468,331),Vector2(1474,339),Vector2(1380,339)],"b4b8b5")
	poly([Vector2(1393,333),Vector2(1461,333),Vector2(1465,337),Vector2(1388,337)],"394851")
	draw_arc(Vector2(1430,324),13,PI,TAU,16,Color("8d9697"),5)
	draw_arc(Vector2(1430,323),12,PI,TAU,16,Color("e3d4bd"),2)
	rect(1439,324,4,12,"d4bda0")
	for i in range(8):
		draw_rect(Rect2(1275,330+i,338,1),Color(1.0,0.76,0.49,0.12*(1.0-float(i)/8.0)))
	# Coffee maker, soap, dish rack and cutting board.
	rect(1290,300,33,36,"34313b"); rect(1293,303,27,7,"77747a")
	rect(1297,313,20,18,"1e252d"); rect(1300,319,13,12,"99755e")
	rect(1290,334,35,3,"a38c7e")
	rect(1360,316,10,17,"64837e"); rect(1363,312,5,5,"d5bba1")
	rect(1500,331,45,6,"827e78")
	for i in range(4):
		draw_arc(Vector2(1507+i*9,331),8,PI,TAU,10,Color("e4d1b7"),3)
	rect(1570,300,24,35,"98674e"); rect(1578,294,8,9,"98674e")
	for i in range(3): rect(1574+i*6,306,1,25,"b18160")
	_draw_fridge()
	# Entrance is embedded in the rear wall; its sill meets the floor.
	rect(1718,105,182,315,"393342")
	rect(1735,182,132,238,"96776f")
	rect(1742,190,118,230,"101b2b")
	rect(1735,418,132,5,"9b8073")
	rect(1718,405,17,15,"4a3545"); rect(1867,405,33,15,"4a3545")
	# Breakfast island: overhang, solid base, recessed plinth and upholstered stools.
	draw_rect(Rect2(1318,494,235,13),Color(0.08,0.06,0.10,0.32))
	poly([Vector2(1310,375),Vector2(1330,401),Vector2(1330,500),Vector2(1310,474)],"503c48")
	rect(1330,401,215,99,"654650")
	rect(1330,402,215,3,"795762")
	rect(1330,405,3,88,"795762")
	rect(1542,405,3,88,"503c48")
	# Fixed decorative millwork, not doors: continuous inset and narrow timber ribs.
	rect(1340,414,195,73,"503942")
	rect(1343,417,189,67,"70505a")
	for rib in range(12):
		var rx: float = 1347.0+float(rib)*15.5
		rect(rx,420,3,61,"805d65")
		rect(rx+3,420,2,61,"49343e")
	rect(1340,414,195,3,"392c36")
	rect(1340,484,195,3,"8a646b")
	for island_shade in range(8):
		draw_rect(Rect2(1330,402+island_shade*2,215,2),Color(0.10,0.06,0.09,0.12*(1.0-float(island_shade)/8.0)))
	rect(1335,493,205,7,"382a35")
	poly([Vector2(1303,365),Vector2(1515,365),Vector2(1551,391),Vector2(1328,391)],"cba48a")
	poly([Vector2(1303,365),Vector2(1328,391),Vector2(1328,402),Vector2(1303,376)],"896353")
	rect(1328,391,223,11,"a47b65"); rect(1328,391,223,2,"e2b99b")
	for i in range(14): rect(1330+(i*37)%180,369+(i*7)%16,12,1,"b99078")
	# Shallow ceramic bowl, with fruit occluded by the front rim.
	draw_rect(Rect2(1420,373,32,3),Color(0.22,0.12,0.10,0.18))
	poly([Vector2(1418,365),Vector2(1454,365),Vector2(1448,375),Vector2(1424,375)],"91604d")
	poly([Vector2(1418,365),Vector2(1424,361),Vector2(1448,361),Vector2(1454,365),Vector2(1448,369),Vector2(1424,369)],"68443d")
	for i in range(4):
		draw_circle(Vector2(1426+i*6,364-(i%2)*3),6,Color(["d49b56","c87b48","e1ad64"][i%3]))
	poly([Vector2(1418,366),Vector2(1424,369),Vector2(1448,369),Vector2(1454,366),Vector2(1448,375),Vector2(1424,375)],"ae775a")
	draw_line(Vector2(1424,369),Vector2(1448,369),Color("d2a084"),2)
	rect(1429,375,14,2,"76504a")
	for x in [1370,1490]:
		draw_rect(Rect2(x-22,541,44,5),Color(0.08,0.06,0.10,0.26))
		for side in [-1,1]:
			draw_line(Vector2(x+side*10,460),Vector2(x+side*17,545),Color("61483f"),6)
			draw_line(Vector2(x+side*10-2,465),Vector2(x+side*17-2,542),Color("9b7158"),2)
		draw_line(Vector2(x-13,520),Vector2(x+13,520),Color("a18a7d"),3)
		draw_set_transform(Vector2(x+440,ROOM_DROP+458)/pixel_size,0,Vector2(1.0,0.45)/pixel_size)
		draw_circle(Vector2(0,10),21,Color("35565e"))
		draw_circle(Vector2.ZERO,21,Color("64888a"))
		draw_arc(Vector2.ZERO,18,PI,TAU,18,Color("91aaa2"),2)
		draw_set_transform(Vector2(440,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	draw_set_transform(Vector2(90,ROOM_DROP+74)/pixel_size,0,Vector2(1.10,0.84)/pixel_size)
	_draw_closet()
	draw_set_transform(Vector2(210,ROOM_DROP-32)/pixel_size,0,Vector2(1.30,1.0)/pixel_size)
	rect(18,156,70,90,"161a26"); rect(23,161,60,80,"53617e")
	rect(23,200,60,41,"b66b78"); draw_circle(Vector2(63,188),12,Color("f5b57d"))
	rect(23,220,60,21,"38546b")
	draw_line(Vector2(34,231),Vector2(42,183),Color("222e42"),3)
	for i in range(5):
		var angle := PI+i*0.75
		draw_line(Vector2(42,183),Vector2(42,183)+Vector2(cos(angle),sin(angle))*15,Color("222e42"),3)
	# Woven geometric rug, projected onto the floor.
	draw_set_transform(Vector2(420+320,ROOM_DROP-24)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(440,470),Vector2(710,470),Vector2(760,625),Vector2(395,625)],"754e59")
	poly([Vector2(451,480),Vector2(699,480),Vector2(740,612),Vector2(415,612)],"405c65")
	for i in range(7):
		var y := 486.0+i*18
		var spread := (y-480)*0.3
		draw_line(Vector2(452-spread,y),Vector2(698+spread,y),Color("ad786c"),3)
	for i in range(16): rect(404+i*22,625,3,7,"b08b78")
	_soft_contact(Vector2(1310,550),Vector2(111,25),0.40)
	# Separate floor-standing console, clear of the TV stand.
	_soft_contact(Vector2(1644,607),Vector2(28,10),0.38)
	draw_set_transform(Vector2(550,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(1070,582),Vector2(1107,582),Vector2(1118,590),Vector2(1081,590)],"b9a7a1")
	poly([Vector2(1070,582),Vector2(1081,590),Vector2(1081,610),Vector2(1070,602)],"71656c")
	rect(1081,590,37,20,"91848a")
	rect(1085,594,28,3,"39343e")
	rect(1086,602,4,3,"80ad8c")
	rect(1103,602,10,3,"51454e")
	draw_polyline(PackedVector2Array([Vector2(1100,583),Vector2(1094,577),Vector2(1070,577),Vector2(1061,569)]),Color("24232c"),2,true)
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_soft_contact(Vector2(1535,599),Vector2(87,23),0.43)
	_soft_contact(Vector2(269.7,657),Vector2(145,10),0.36)


func _draw_closet() -> void:
	# Bedroom-local coordinates; recessed against the rear wall.
	rect(-72,139,134,281,"302735")
	rect(-67,145,124,269,"493943")
	rect(-64,150,118,255,"80604f")
	rect(-60,156,110,248,"59434a")
	# Fixed walnut panel and sliding mirrored panel on separate rails.
	rect(-5,150,59,255,"694b4b")
	draw_rect(Rect2(-1,155,51,245),Color("99746a"),false,2)
	for i in range(11):
		rect(2+i*4,161+(i%3)*5,2,225-(i%3)*8,"775655")
	var mx := -64.0
	rect(mx,150,59,255,"aa8c7d")
	rect(mx+4,155,51,245,"694b4b")
	for i in range(11): rect(mx+7+i*4,161,2,225,"775655")
	rect(mx+49,263,3,27,"d2b59a")
	rect(-67,145,124,5,"b49782")
	rect(-67,405,124,5,"a28b7c")
	rect(-72,410,134,7,"4a3545")

func _draw_bedroom_rug() -> void:
	# Centered on bed axis (world x 269.7); clear of wardrobe.
	poly([Vector2(220,460),Vector2(420,460),Vector2(425,550),Vector2(215,550)],"344650")
	poly([Vector2(228,468),Vector2(412,468),Vector2(417,542),Vector2(223,542)],"526a76")
	poly([Vector2(236,476),Vector2(404,476),Vector2(409,534),Vector2(231,534)],"435965")
	for i in range(11):
		var t: float = float(i)/10.0
		var l: Vector2 = Vector2(236,476).lerp(Vector2(231,534),t)
		var r: Vector2 = Vector2(404,476).lerp(Vector2(409,534),t)
		draw_line(l,r,Color(0.67,0.73,0.72,0.12),1)
	for i in range(21):
		rect(219+i*10,550,2,4,"87939a")

func _draw_connected_bath() -> void:
	rect(-420,105,410,315,"465963")
	for y in range(180,420,35):
		for x in range(-420,-10,40):
			rect(x,y,minf(39.0,-10.0-x),minf(34.0,420.0-y),["4b6068","50636b","485b64"][posmod(x+y,3)])
	rect(-420,105,410,5,"78848a")
	rect(-420,405,410,15,"65747a")
	for y in range(180,420,35):
		rect(-420,y,410,1,"78868a")
	for x in range(-420,-10,40):
		rect(x,180,1,225,"697b80")
	rect(-420,420,410,115,"e5e2dc")
	for y in range(420,535,23):
		for x in range(-420,-10,40):
			rect(x,y,minf(39.0,-10.0-x),minf(22.0,535.0-y),["e5e2dc","dededb","eeebe5"][posmod(x+y,3)])
	for y in range(420,535,23): rect(-420,y,410,1,"b7b9b9")
	for x in range(-420,-9,40):
		draw_line(Vector2(x,420),Vector2(clampf(-215+(x+215)*1.15,-420,-10),535),Color("b7b9b9"),1)
	# Vanity moved left of the doorway, with bevels and cabinet fronts.
	rect(-244,311,98,110,"59464d")
	poly([Vector2(-254,300),Vector2(-146,300),Vector2(-136,310),Vector2(-244,310)],"ded2bd")
	rect(-244,310,108,8,"a99b8d")
	for x in [-238,-190]:
		rect(x,325,43,83,"80636a")
		draw_rect(Rect2(x+4,330,35,73),Color("a18182"),false,1)
		rect(x+30,345,3,12,"d2b58b")
	rect(-235,175,85,100,"a99b8d"); rect(-230,180,75,90,"718997")
	draw_line(Vector2(-225,258),Vector2(-160,189),Color("849da8"),2)
	rect(-226,301,65,5,"667d88"); rect(-196,283,4,18,"d4c5ac")
	rect(-245,289,8,11,"8eaa9d")
	rect(-243,277,3,15,"d4b9a0")
	rect(-244,276,5,4,"e0e5d8")
	# Vanity light, toiletries and towel rail.
	_mood_pool(Vector2(828,179),Vector2(65,36),Color(1.0,0.78,0.53),0.17)
	draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	rect(-226,164,66,5,"a79b91")
	rect(-220,166,54,4,"f2d6a7")
	rect(-158,290,9,11,"b6a18e")
	rect(-155,286,3,4,"d4c9b8")
	rect(-149,294,8,7,"879d9c")
	rect(-126,251,38,4,"aeb7b5")
	rect(-123,255,31,48,"b4a29c")
	rect(-120,257,3,43,"d2bdb0")
	rect(-123,297,31,3,"8c7979")
	# Toilet paper holder on the wall beside the tank.
	rect(-108,367,20,4,"a7b1b2")
	rect(-105,370,15,13,"ddd7ca")
	rect(-92,371,3,10,"b5ada3")
	_soft_contact(Vector2(964,452),Vector2(27,8),0.30)
	draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Toilet: tank, pedestal, bowl and seat, grounded in floor space.
	rect(-80,351,48,61,"c9c8c2"); rect(-83,348,54,6,"f0eee7")
	rect(-79,355,4,49,"e4e2dc")
	rect(-36,355,4,49,"a7acae")
	rect(-72,358,10,3,"8e9b9e")
	draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(-73,423),Vector2(-40,423),Vector2(-45,453),Vector2(-68,453)],"a8ada7")
	draw_circle(Vector2(-56,420),26,Color("b9bcb5"))
	draw_circle(Vector2(-56,416),24,Color("ded8cb"))
	draw_circle(Vector2(-56,416),15,Color("81949b"))

	# Recessed shower tray and curtain folds.
	rect(-405,170,150,300,"596f7b")
	poly([Vector2(-405,470),Vector2(-255,470),Vector2(-245,487),Vector2(-415,487)],"b4b9b5")
	rect(-415,487,170,7,"7e8c8e")
	poly([Vector2(-240,475),Vector2(-155,475),Vector2(-145,510),Vector2(-250,510)],"526e73")
	for i in range(5): rect(-238,480+i*5,82,1,"6a8588")
	for i in range(12): rect(-241+i*8,510,2,3,"81999b")

func _draw_fridge() -> void:
	rect(1620,185,90,245,"77808b")
	rect(1625,190,80,234,"313e4b")
	rect(1629,194,72,226,"c3d2ce")
	for y in [258,310,365,416]:
		rect(1629,y,72,4,"879eaa")
	for i in range(5):
		var x := 1633+i*13
		rect(x,288,10,20,["b95352","588e89","c9a45e"][i%3])
		rect(x,287,10,3,"e2ded4")
	rect(1636,220,24,34,"879d9c"); rect(1671,231,23,23,"b59b76")
	rect(1635,337,18,26,"d9c9a2"); rect(1660,342,32,21,"809b83")

func _kitchen_panel(x: float,y: float,w: float,h: float,upper: bool) -> void:
	rect(x,y,w,h,"775564")
	rect(x+2,y+2,w-4,2,"a17a80")
	rect(x+2,y+4,2,h-6,"986f77")
	rect(x+w-3,y+3,2,h-4,"4e3544")
	rect(x+7,y+7,w-14,h-14,"614653")
	rect(x+9,y+9,w-18,h-18,"805d67")
	for j in range(8):
		var gx := x+11+j*(w-22)/8.0
		rect(gx,y+12+(j%3)*5,1,maxf(4,h-29-(j%3)*5),"89636b")
	var hy := y+h-16 if upper else y+10
	rect(x+w-24,hy+2,16,4,"4b3540")
	rect(x+w-25,hy,16,3,"c4a58a")
	rect(x+w-24,hy,13,1,"e5c7a0")

func _soft_contact(center: Vector2, radii: Vector2, opacity: float) -> void:
	# Local light direction in projected floor coordinates. Keep contact anchored.
	var light_x: float = 1536.0
	var light_y: float = 350.0
	if center.x < 590.0:
		light_x = lerpf(365.0,415.0,light.y*(1.0-light.x))
	elif center.x < 1010.0:
		light_x = 810.0
	elif center.x > 1700.0:
		light_x = 1880.0
	elif light.w > 0.01:
		light_x = lerpf(light_x,1468.0,light.w*0.65)
		light_y = lerpf(light_y,494.0,light.w*0.65)
	var away := Vector2((center.x-light_x)*0.32,center.y-light_y).normalized()
	var reach: float = clampf(radii.x*0.28+radii.y*1.1,8.0,54.0)
	var shift := Vector2(away.x*reach,away.y*reach*0.42)
	# Broad penumbra, fading away from the footprint.
	for i in range(12):
		var t: float = float(i)/12.0
		var extent := radii*Vector2(1.12-t*0.55,1.12-t*0.48)
		draw_set_transform((center+shift*(0.75-t*0.5)+Vector2(0,ROOM_DROP))/pixel_size,0,extent/pixel_size)
		draw_circle(Vector2.ZERO,1.0,Color(0.055,0.035,0.065,opacity*(0.018+0.045*t)))
	# Narrower ambient occlusion immediately beneath the object.
	for i in range(10):
		var t: float = float(i)/10.0
		var extent := radii*Vector2(0.95-t*0.35,0.63-t*0.36)
		draw_set_transform((center+Vector2(0,ROOM_DROP))/pixel_size,0,extent/pixel_size)
		draw_circle(Vector2.ZERO,1.0,Color(0.045,0.028,0.055,opacity*(0.045+0.09*t)))
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)


func _mood_pool(center: Vector2, radii: Vector2, tint: Color, strength: float) -> void:
	draw_set_transform((center+Vector2(0,ROOM_DROP))/pixel_size,0,radii/pixel_size)
	for i in range(18):
		var t := float(i)/18.0
		draw_circle(Vector2.ZERO,1.0-t*0.92,Color(tint,strength*(0.025+0.075*t)))
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
