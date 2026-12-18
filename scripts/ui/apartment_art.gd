extends Node2D
## Luke's Apartment.gd, adapted for direct interaction in Beat the House.
## Positions use his 2320 x 720 apartment coordinates throughout.
const ROOM_DROP := 30.0
const pixel_size := 2.0

const Floor = preload("res://scripts/ui/apartment_floor.gd")
const FRIDGE_HIT := Rect2(2060,185,90,245)
const BIN_HIT := Rect2(1998,425,45,75)
const STASH_HIT := Rect2(1205,416,210,140)
const HIDDEN := Vector2(-1000,-1000)
var cursor := HIDDEN
var pan_x := 0.0
var clock := 0.0
var game_hour := 21.0
var tv_on := false
var tv_glow := 0.0
var show_envelope := false
var ticket_shelf := false
var cutaway := false
var reduced_motion := false
var table_lift := 0.0
var table_hold := 0.0
var storage_open := false
var fridge_open := 0.0
var bin_open := 0.0
var door := 0.0
var bedroom_reveal := 0.0
var bath_reveal := 0.0
var bedroom_door := 0.0
var bath_door := 0.0
var bedroom_light := 1.0
var living_light := 1.0
var corner_lamp := true
var night_lamp := true
var active_space := "Living room"
var exiting := false
var routine := ""
var routine_time := 0.0
var coffee_time := 0.0
var sway := 0.0
var furniture_open: Dictionary = {}
var lamp_rock := 0.0
var lamp_velocity := 0.0
var bedside_rock := 0.0
var bedside_velocity := 0.0
var chain_angle := 0.0
var chain_velocity := 0.0
var previous_hover_cursor := HIDDEN
var tap_zone := HIDDEN
var tap_timer := 0.0

func _ready() -> void:
	var floor_art := Floor.new()
	floor_art.show_behind_parent = true
	add_child(floor_art)

func _process(dt: float) -> void:
	clock += dt
	coffee_time = maxf(0.0, coffee_time - dt)
	tap_timer = maxf(0.0,tap_timer-dt)
	if tap_timer <= 0.0:
		tap_zone = HIDDEN
	if routine != "":
		routine_time += dt
		if routine_time >= 2.8:
			routine = ""
	var bed := cutaway or active_space == "Bedroom"
	var bath := cutaway or active_space == "Bathroom"
	var transition := 1.0 if reduced_motion else dt
	bedroom_door = move_toward(bedroom_door,1.0 if bed else 0.0,transition*4.5)
	bath_door = move_toward(bath_door,1.0 if bath else 0.0,transition*4.5)
	bedroom_reveal = move_toward(bedroom_reveal,1.0 if bed and bedroom_door>0.38 else 0.0,transition*3.4)
	bath_reveal = move_toward(bath_reveal,1.0 if bath and bath_door>0.38 else 0.0,transition*3.4)
	door = move_toward(door,1.0 if exiting else 0.0,dt*3.0)
	tv_glow = move_toward(tv_glow,1.0 if tv_on else 0.0,dt*2.5)
	bedroom_light = move_toward(bedroom_light,float(night_lamp),dt*4)
	living_light = move_toward(living_light,float(corner_lamp),dt*4)
	fridge_open = move_toward(fridge_open,1.0 if FRIDGE_HIT.has_point(cursor) or FRIDGE_HIT.has_point(tap_zone) else 0.0,dt*2.8)
	bin_open = move_toward(bin_open,1.0 if BIN_HIT.has_point(cursor) or BIN_HIT.has_point(tap_zone) else 0.0,dt*5.0)
	table_hold = 0.55 if storage_open or STASH_HIT.has_point(cursor) else maxf(0.0, table_hold-dt)
	table_lift = move_toward(table_lift,float(table_hold>0),dt*3.0)
	sway = lerpf(sway,clampf((cursor.x-1573)/40,-1.0,1.0) if Rect2(1519,342,115,115).has_point(cursor) else 0.0,minf(dt*7,1))
	_update_furniture(dt)
	queue_redraw()

func tap(at: Vector2) -> void:
	tap_zone = at
	tap_timer = 0.85

func start_routine(action: String) -> void:
	routine = action
	routine_time = 0.0

func rect(x: float,y: float,w: float,h: float,c: String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(c))
func poly(points: Array,c: String) -> void:
	draw_colored_polygon(PackedVector2Array(points),Color(c))

func _draw() -> void:
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_mood_pool(Vector2(400,463),Vector2(135,39),Color(1.0,0.62,0.32),0.24*bedroom_light)
	_mood_pool(Vector2(1536,469),Vector2(175,47),Color(1.0,0.63,0.33),0.29*living_light)
	_mood_pool(Vector2(1880,461),Vector2(220,40),Color(1.0,0.70,0.40),0.18)
	_mood_pool(Vector2(300,447),Vector2(125,25),Color(0.39,0.62,0.96),0.13*(1.0-_daylight()))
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
	# Hallway lighting is independent of bedroom.
	# Panoramic window and distant coastal towers.
	draw_set_transform(Vector2(420+254+650*0.25,ROOM_DROP)/pixel_size,0,Vector2(0.78,0.95)/pixel_size)
	rect(460,124,385,226,"141e38")
	_draw_skyline(Rect2(468,132,369,210),780.0,0.78)
	for i in range(8):
		var x := 470+fposmod(clock*18+i*53,360)
		rect(x,310+i%3*7,12,1,"a4a0a2")
	rect(646,124,7,226,"536071"); rect(460,226,385,7,"536071")
	for side in [0,1]:
		for i in range(5): rect(448+side*370+i*8,124,8,239,"59405e" if i%2==0 else "47354f")
	# Window frame bevels and small city reflections.
	rect(460,124,385,5,"75808b"); rect(460,345,385,5,"252936")
	for i in range(14):
		var x := 478.0+i*25
		var h := 4.0+float(i%4)*3
		draw_rect(Rect2(x,302,h,2),Color(0.95,0.62,0.43,0.38))
	# Bed, sofa, kitchenette, rug and console.
	draw_set_transform(Vector2(1020,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_draw_connected_bath()
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	rect(1010,105,64,300,"29283c")
	rect(1010,105,64,5,"494052")
	rect(1010,112,64,2,"5b4b58")
	rect(1010,405,64,15,"4a3545")
	_draw_living_drawers()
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
	draw_set_transform(Vector2(375-310*0.90,ROOM_DROP-30)/pixel_size,0,Vector2(0.90,1)/pixel_size)
	# Nightstand and warm bedside lamp.
	rect(315,391,75,69,"60454a"); rect(310,386,85,8,"a67d69")
	for i in range(2):
		_draw_sliding_drawer(321,400+i*27,63,22,furniture_open.get(Vector2(384.9,370+i*27),0.0))
	for i in range(8): draw_circle(Vector2(337,342),64-i*6,Color(1,0.65,0.3,0.018 * bedroom_light))
	var bedside_base := Vector2(337,386)
	var bedside_top := bedside_base+Vector2(0,-39).rotated(bedside_rock)
	draw_line(bedside_base,bedside_top,Color("b68d72"),4)
	rect(325,382,24,4,"92705f")
	var shade := PackedVector2Array()
	for v in [Vector2(324,325),Vector2(350,325),Vector2(358,350),Vector2(316,350)]:
		shade.append(bedside_base+(v-bedside_base).rotated(bedside_rock))
	draw_colored_polygon(shade,Color("77636d").lerp(Color("ffd093"),bedroom_light))
	rect(360,370,25,15,"292c37"); rect(364,374,17,5,"70c1b6")
	draw_set_transform(Vector2(420+320,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	_soft_contact(Vector2(1340,445),Vector2(166,21),0.43)
	draw_set_transform(Vector2(740,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(455,310),Vector2(465,298),Vector2(745,298),Vector2(755,310),Vector2(755,420),Vector2(455,420)],"54394f")
	for i in range(3):
		var x := 474.0+i*88
		poly([Vector2(x,310),Vector2(x+7,305),Vector2(x+77,305),Vector2(x+84,312),Vector2(x+82,378),Vector2(x,378)],"80566d")
		rect(x+7,308,70,3,"a47789")
		poly([Vector2(x,380),Vector2(x+82,380),Vector2(x+88,404),Vector2(x-4,404)],"95677b")
		rect(x-4,404,92,15,"795267")
		rect(x+2,405,80,2,"b08391")
		for j in range(9): rect(x+8+j*7,388+(j%3)*3,4,1,"a57483")
	rect(455,419,300,21,"573b50")
	for x in [445,735]:
		poly([Vector2(x,360),Vector2(x+6,350),Vector2(x+24,350),Vector2(x+30,359),Vector2(x+30,432),Vector2(x+24,440),Vector2(x,440)],"80566e")
		rect(x+6,352,18,4,"ae8190")
	for x in [475,730]: rect(x,440,10,8,"211e29")
	poly([Vector2(480,337),Vector2(530,329),Vector2(541,373),Vector2(535,382),Vector2(487,386),Vector2(480,378)],"624653")
	poly([Vector2(480,335),Vector2(489,331),Vector2(526,327),Vector2(533,333),Vector2(538,371),Vector2(530,378),Vector2(491,381),Vector2(484,374)],"c4a18c")
	poly([Vector2(484,374),Vector2(491,377),Vector2(530,374),Vector2(538,367),Vector2(535,379),Vector2(491,383)],"a27b70")
	draw_line(Vector2(489,337),Vector2(526,332),Color("dec0a4"),2)
	draw_line(Vector2(486,341),Vector2(491,370),Color("d2af97"),2)
	poly([Vector2(680,337),Vector2(723,342),Vector2(725,378),Vector2(718,385),Vector2(674,379),Vector2(670,372)],"3a505a")
	poly([Vector2(682,334),Vector2(719,339),Vector2(725,346),Vector2(719,374),Vector2(712,379),Vector2(680,375),Vector2(674,369)],"52747a")
	poly([Vector2(674,369),Vector2(682,372),Vector2(712,376),Vector2(719,370),Vector2(717,381),Vector2(680,377)],"405c65")
	draw_line(Vector2(684,339),Vector2(717,344),Color("77959a"),2)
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
	_draw_bin()
	# Entrance is embedded in the rear wall; its sill meets the floor.
	rect(1718,105,182,315,"393342")
	rect(1735,182,132,238,"96776f")
	rect(1742,190,118,230,"101b2b")
	_draw_hinged_leaf(Vector2(1744,192),115.0,226.0,door,1.0,-1.0,Color("594655"),true)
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

	# Rent envelope on the island.
	if show_envelope:
		poly([Vector2(1345,373),Vector2(1380,373),Vector2(1390,382),Vector2(1355,382)],"e9d9b0")
		draw_line(Vector2(1347,374),Vector2(1368,379),Color("956553"),1.5)
		draw_line(Vector2(1368,379),Vector2(1380,374),Color("956553"),1.5)
		rect(1365,377,5,4,"b95654")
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
	draw_set_transform(Vector2(420+90,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Bedroom window, with the print relocated to the left wall.
	draw_set_transform(Vector2(265,ROOM_DROP+27)/pixel_size,0,Vector2(0.92,0.90)/pixel_size)
	_draw_bedroom_window()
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
	# Warm lamp and reactive plant.
	_mood_pool(Vector2(1536,277),Vector2(133,153),Color(1.0,0.62,0.31),0.18*living_light)
	draw_set_transform(Vector2(776,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	var lamp_base := Vector2(760,438)
	draw_line(lamp_base,lamp_base+Vector2(0,-178).rotated(lamp_rock),Color("b38a71"),5)
	rect(742,435,36,7,"655061")
	var lamp_shade := PackedVector2Array()
	for v in [Vector2(735,220),Vector2(785,220),Vector2(800,265),Vector2(720,265)]:
		lamp_shade.append(lamp_base+(v-lamp_base).rotated(lamp_rock))
	draw_colored_polygon(lamp_shade,Color("736372").lerp(Color("ffc780"),living_light))
	var chain_top := lamp_base+(Vector2(780,264)-lamp_base).rotated(lamp_rock)
	var chain_end := chain_top+Vector2(0,29).rotated(chain_angle+lamp_rock)
	draw_line(chain_top,chain_end,Color("aa8a69"),1.5)
	for i in range(1,7):
		draw_circle(chain_top.lerp(chain_end,float(i)/6.0),1.5,Color("d9b68b"))
	draw_circle(chain_end,2.5,Color("b58d67"))
	# Layered philodendron foliage: curved stems and pointed leaf blades.
	var crown := Vector2(797,407)
	var leaf_angles: Array[float] = [-2.82,-2.34,-1.85,-1.40,-0.94,-0.45,-0.12]
	var leaf_lengths: Array[float] = [49.0,62.0,69.0,72.0,62.0,56.0,49.0]
	for i in range(7):
		var a: float = leaf_angles[i]
		var d := Vector2(cos(a),sin(a))
		var n := Vector2(-d.y,d.x)
		var bend := Vector2(sway*15.0,0.0)
		var tip := crown+d*leaf_lengths[i]+bend
		var base := crown.lerp(tip,0.36)
		var mid := base.lerp(tip,0.48)+n*3.0
		var w: float = 12.0+float(i%3)*2.0
		var stem_mid := crown.lerp(base,0.55)+Vector2(0,3)
		var stem := PackedVector2Array([crown,stem_mid,base])
		draw_polyline(stem,Color("426d60"),4.0)
		var blade := PackedVector2Array([base,base.lerp(mid,0.55)+n*w*0.72,mid+n*w,tip.lerp(mid,0.28)+n*w*0.46,tip,tip.lerp(mid,0.28)-n*w*0.42,mid-n*w,base.lerp(mid,0.55)-n*w*0.66])
		draw_colored_polygon(blade,Color(["477b69","568b73","649980"][i%3]))
		draw_colored_polygon(PackedVector2Array([base,mid+n*w,tip,mid]),Color(["5b9279","6aa087","76aa8b"][i%3]))
		draw_line(base,mid,Color("91b49a"),1.5)
		draw_line(mid,tip.lerp(mid,0.18),Color("91b49a"),1.0)
	# Pot rim covers the stem roots; tapered ceramic body.
	poly([Vector2(780,405),Vector2(815,405),Vector2(811,444),Vector2(784,444)],"a36c63")
	poly([Vector2(803,407),Vector2(815,405),Vector2(811,444),Vector2(803,444)],"85545a")
	rect(778,401,39,7,"bd8673")
	rect(781,401,33,2,"684b49")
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

	if not ticket_shelf:
		# Wall-mounted treasure shelves, with small casino souvenirs.
		draw_set_transform(Vector2(420+606-920*0.62,ROOM_DROP+48)/pixel_size,0,Vector2(0.62,0.85)/pixel_size)
		for y in [145,215]:
			rect(920,y,245,7,"a27b69"); rect(925,y+7,235,4,"4c3742")
			for x in [940,1140]: rect(x,y+10,5,15,"66505a")
		for i in range(5): rect(935+i*12,115-i%3*5,9,30+i%3*5,["80627b","527c83","b08a70"][i%3])
		rect(1020,133,28,12,"72514e"); rect(1031,111,6,22,"d7aa63")
		poly([Vector2(1019,96),Vector2(1049,96),Vector2(1043,113),Vector2(1025,113)],"d7aa63")
		for i in range(3):
			draw_circle(Vector2(1090+i*18,136),8,Color("b96b75" if i%2==0 else "6d9a99"))
		rect(940,189,35,26,"b6a18c"); rect(944,193,27,18,"52677d")
		draw_circle(Vector2(960,200),5,Color("e6ac79"))
		for i in range(4): rect(1000+i*3,211-i*4,29,4,"a35f6d" if i%2==0 else "d1b78f")
		rect(1085,194,35,21,"697f85"); rect(1090,189,25,5,"b4b4a5")

	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	if coffee_time > 0.0:
		for i in range(4):
			var phase := fposmod(clock * 0.82 + i * 0.25, 1.0)
			var steam := Vector2(1744 + sin(clock * 6 + i) * 4, 308 - phase * 32)
			draw_arc(steam, 4.0 + phase * 2.0, 1.8, 4.8, 8, Color(1, 0.94, 0.84, 0.72 * (1.0 - phase)), 2)
	_draw_coffee_table()
	_draw_front_dresser()
	_draw_bedroom_lighting()
	_draw_room_doors()
	_draw_console_prop()
	_draw_tv_prop()
	_draw_tv_light()
	if living_light < 1.0:
		_mood_pool(Vector2(1470,320),Vector2(460,395),Color(0.04,0.05,0.15),0.6*(1.0-living_light)*(1.0-0.75*_daylight()))

func _draw_room_doors() -> void:
	# Two full-width leaves take the place of the edge-on walking trigger.
	var bed_alpha := 1.0-smoothstep(0,1,bedroom_reveal)
	var bath_alpha := 1.0-smoothstep(0,1,bath_reveal)
	if bed_alpha > 0:
		# The dresser and the carpet belong behind the closed bedroom door.
		draw_rect(Rect2(0,555,596,165),Color(Color("45333a"),bed_alpha))
		for row in range(3):
			var y := 555.0+row*54.0
			draw_rect(Rect2(0,y,596,1),Color(Color("594149"),bed_alpha))
			for col in range(3):
				var x := 62.0+col*185+(row%2)*92
				draw_line(Vector2(x,y),Vector2(x+(x-640)*0.035,y+54),Color(Color("382a32"),bed_alpha))
		draw_rect(Rect2(0,105,596,450),Color(0.20,0.18,0.24,bed_alpha))
		draw_rect(Rect2(0,105,596,6),Color(0.38,0.31,0.35,bed_alpha))
		draw_rect(Rect2(0,535,596,20),Color(0.29,0.23,0.27,bed_alpha))
		_draw_hall_painting(bed_alpha)
		_draw_hall_door(420,bedroom_door,bed_alpha)
	if bath_alpha > 0:
		_draw_private_facade(596,1010,bath_reveal)
		_draw_hall_door(790,bath_door,bath_alpha)
	for x in [590,998]:
		rect(x,105,12,450,"62515f")
		rect(x,105,3,450,"88717a")

func _draw_coffee_table() -> void:
	draw_set_transform(Vector2(740,ROOM_DROP-24)/pixel_size,0,Vector2.ONE/pixel_size)
	# Lift-top table, storage well and hinged metal supports.
	rect(475,540,8,40,"302532"); rect(655,540,8,40,"302532")
	rect(470,505,200,42,"60454a"); rect(478,510,184,30,"79534f")
	poly([Vector2(480,480),Vector2(660,480),Vector2(670,510),Vector2(470,510)],"362b36")
	rect(489,487,162,19,"24242e")
	rect(500,489,44,13,"ad8069"); rect(552,491,27,11,"597d83"); rect(604,487,25,15,"b8a48e")
	var lift := smoothstep(0.0,1.0,table_lift)*38.0
	for x in [488,642]:
		draw_line(Vector2(x,507),Vector2(x+8,480-lift),Color("b0a29a"),4)
	poly([Vector2(480,475-lift),Vector2(660,475-lift),Vector2(670,510-lift),Vector2(470,510-lift)],"a47b6b")
	rect(470,510-lift,200,7,"694b4b")
	for i in range(8): rect(485+i*21,484-lift+(i%3)*7,15,2,"bb9180")
	rect(500,489-lift,50,16,"c4a68c"); rect(600,483-lift,17,20,"e0bca0")
	draw_arc(Vector2(617,491-lift),6,-PI/2,PI/2,10,Color("e0bca0"),2)

	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)

func _draw_tv_prop() -> void:
	_soft_contact(Vector2(1535,599),Vector2(87,23),0.43)
	draw_set_transform(Vector2(550,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Rear-facing CRT: horizontal edges and shallow rightward depth match the island.
	poly([Vector2(900,545),Vector2(1034,545),Vector2(1060,570),Vector2(926,570)],"a27b69")
	poly([Vector2(900,545),Vector2(926,570),Vector2(926,619),Vector2(900,594)],"493743")
	rect(926,570,134,49,"65474e")
	rect(926,570,134,3,"b18b78")
	poly([Vector2(912,438),Vector2(1018,438),Vector2(1042,462),Vector2(936,462)],"454550")
	poly([Vector2(912,438),Vector2(936,462),Vector2(936,570),Vector2(912,546)],"363946")
	rect(936,462,106,108,"292b38")
	rect(942,468,94,94,"30323e")
	# Only a narrow sliver of the screen is visible from behind.
	poly([Vector2(915,451),Vector2(922,458),Vector2(922,535),Vector2(915,528)],"657d88" if tv_on else "252d39")
	if tv_glow > 0.01:
		var tint := _tv_color()
		draw_colored_polygon(PackedVector2Array([Vector2(915,451),Vector2(922,458),Vector2(922,535),Vector2(915,528)]),Color(tint,tv_glow))
	for i in range(6): draw_line(Vector2(960,483+i*5),Vector2(1018,483+i*5),Color("171a25"),2)
	rect(980,537,30,12,"242630")
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)

func _draw_console_prop() -> void:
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
func _draw_bedroom_lighting() -> void:
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Cool ambient darkness is confined to the bedroom cutaway footprint.
	var darkness := (1.0-bedroom_light)*0.62*(1.0-0.7*_daylight())
	if darkness > 0.001:
		draw_colored_polygon(PackedVector2Array([Vector2(0,105),Vector2(595,105),Vector2(595,720),Vector2(0,720)]),Color(0.035,0.065,0.15,darkness))

func _draw_private_facade(left: float, right: float, reveal: float) -> void:
	var opacity := 1.0-smoothstep(0.0,1.0,reveal)
	if opacity <= 0.001: return
	# A single opaque base also conceals the floor and all room furnishings.
	draw_rect(Rect2(left,105,right-left,450),Color(0.20,0.18,0.24,opacity))
	draw_rect(Rect2(left,105,right-left,6),Color(0.38,0.31,0.35,opacity))
	draw_rect(Rect2(left,113,right-left,2),Color(0.48,0.39,0.42,opacity))
	draw_rect(Rect2(left,535,right-left,20),Color(0.29,0.23,0.27,opacity))
	draw_rect(Rect2(left,535,right-left,3),Color(0.49,0.38,0.40,opacity))


func _draw_hall_painting(opacity: float) -> void:
	# Framed coastal modernist print, attached to the dissolving hallway wall.
	var origin := Vector2(96,218)
	var layers := [
		[Rect2(5,7,244,166),"17151e"],
		[Rect2(0,0,244,166),"785447"],
		[Rect2(2,2,240,162),"c29a72"],
		[Rect2(7,7,230,152),"4e3837"],
		[Rect2(11,11,222,144),"dfc8a6"],
		[Rect2(20,20,204,126),"597c99"],
		[Rect2(20,87,204,59),"477c83"],
		[Rect2(20,112,204,34),"355c72"],
		[Rect2(20,73,73,28),"e0bda0"],
		[Rect2(20,70,80,5),"f1d6b5"],
		[Rect2(35,80,23,21),"557c83"],
		[Rect2(63,80,20,21),"456678"],
		[Rect2(20,101,105,5),"d4a38a"],
		[Rect2(20,106,110,3),"edc6a3"]
	]
	for layer in layers:
		var r: Rect2 = layer[0]
		draw_rect(Rect2(origin+r.position,r.size),Color(Color(layer[1]),opacity))
	draw_circle(origin+Vector2(174,53),17,Color(Color("f1c78f"),opacity))
	for i in range(7):
		var x := float(135+i*9)
		draw_rect(Rect2(origin+Vector2(x,91+i*6),Vector2(25-i*2,2)),Color(Color("a2b7b3"),opacity*0.65))
	var trunk := origin+Vector2(108,104)
	var crown := origin+Vector2(114,48)
	draw_line(trunk,crown,Color(Color("343e46"),opacity),3)
	for tip in [Vector2(88,43),Vector2(94,32),Vector2(118,30),Vector2(139,39),Vector2(139,57),Vector2(99,62)]:
		draw_line(crown,origin+tip,Color(Color("344e50"),opacity),4)


func _draw_hall_door(x: float, opening: float, alpha: float) -> void:
	var top := 310.0
	var bottom := 555.0
	# Inward leaf is behind the foreground jambs and lintel.
	_draw_hinged_leaf(Vector2(x+6,top+6),108.0,239.0,opening,1.0,-1.0,Color("594655"),true,alpha)
	for side in [x-12,x+120]:
		rect(side,top-12,12,257,"514550"+"%02x" % int(alpha*255))
		rect(side+2,top-12,3,257,"77616a"+"%02x" % int(alpha*255))
	rect(x-12,top-12,144,12,"514550"+"%02x" % int(alpha*255))
	rect(x,top,120,6,"98776f"+"%02x" % int(alpha*255))
	rect(x,top,6,245,"98776f"+"%02x" % int(alpha*255))
	rect(x+114,top,6,245,"98776f"+"%02x" % int(alpha*255))
	poly([Vector2(x,555),Vector2(x+120,555),Vector2(x+126,562),Vector2(x-6,562)],"8b746b"+"%02x" % int(alpha*255))

# Orthographic oblique projection: rotate in the floor plane, then project depth.
# Every panel detail shares the same local basis and fixed vertical hinge.
func _draw_hinged_leaf(h: Vector2,w: float,height: float,amount: float,side: float,swing: float,base: Color,wood: bool,alpha: float = 1.0) -> void:
	var angle: float = clampf(amount,0.0,1.0)*PI*0.5
	var axis := Vector2(side*(cos(angle)+0.10*sin(angle)),0.30*swing*sin(angle))
	var normal := Vector2(-side*sin(angle)+0.10*side*cos(angle),0.30*swing*cos(angle))
	var edge := axis*w
	var thickness := normal*5.0
	var down := Vector2(0,height)
	if absf(axis.x) > 0.005:
		draw_colored_polygon(PackedVector2Array([h,h+edge,h+edge+down,h+down]),Color(base,alpha))
	draw_colored_polygon(PackedVector2Array([h+edge,h+edge+thickness,h+edge+thickness+down,h+edge+down]),Color(base.darkened(0.30),alpha))
	draw_colored_polygon(PackedVector2Array([h,h+thickness,h+edge+thickness,h+edge]),Color(base.lightened(0.24),alpha))
	if absf(axis.x) > 0.08:
		if wood:
			var inset := axis*9.0
			var top := Vector2(0,13)
			var bottom := Vector2(0,height-14)
			draw_colored_polygon(PackedVector2Array([h+inset+top,h+edge-inset+top,h+edge-inset+bottom,h+inset+bottom]),Color(base.lightened(0.10),alpha))
			var knob := h+axis*(w-15.0)+Vector2(0,height*0.54)
			draw_circle(knob,3.5,Color(0.89,0.74,0.51,alpha))
		else:
			var handle := h+axis*(w-9.0)
			draw_line(handle+Vector2(0,15),handle+Vector2(0,height-15),Color(0.83,0.79,0.72,alpha),3.0)
			if height < 100.0:
				for i in range(3):
					var m := h+axis*(22.0+i*13.0)+Vector2(0,14+i%2*12)
					draw_colored_polygon(PackedVector2Array([m,m+axis*8.0,m+axis*8.0+Vector2(0,9),m+Vector2(0,9)]),Color(0.77,0.63,0.49,alpha))

func _draw_bedroom_window() -> void:
	# Drawn in bedroom-local coordinates, behind the bed and above its headboard.
	rect(112,112,196,156,"191f30")
	_draw_skyline(Rect2(119,119,182,142),374.0,0.92)
	rect(207,119,5,142,"65717e"); rect(119,190,182,5,"65717e")
	rect(108,264,204,6,"89777c")
	# Anchored curtain folds: motion grows toward the free hem.
	for side in range(2):
		var base := 104.0 if side == 0 else 279.0
		for fold in range(5):
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for j in range(13):
				var t := float(j)/12.0
				var wave := t*t*(sin(clock*1.65-t*4.0+fold*0.55+side)*3.5+sin(clock*0.83+t*2.0+side)*2.0)
				var xx := base+fold*7.0+wave
				var yy := 106.0+t*174.0
				left.append(Vector2(xx,yy))
				right.append(Vector2(xx+7.5,yy))
			right.reverse()
			left.append_array(right)
			draw_colored_polygon(left,Color(["64536c","80677e","9b7e91","725c76","51435e"][fold]))
	rect(99,103,219,4,"9b8a91")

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
	if routine == "brush":
		for i in range(5):
			var yy := fposmod(clock*70.0+i*4.0,18.0)
			draw_line(Vector2(-194,298+yy*0.25),Vector2(-194+sin(i)*2,298+yy*0.25+3),Color(0.65,0.86,0.93,0.75),1.5)
		draw_circle(Vector2(-194,304),3+sin(clock*15),Color(0.65,0.86,0.93,0.4))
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

	if routine == "flush":
		for i in range(3):
			draw_arc(Vector2(-56,416),6+i*3,clock*6+i*2,clock*6+i*2+3,12,Color("cde9e5"),2)
	# Recessed shower tray and curtain folds.
	rect(-405,170,150,300,"596f7b")
	poly([Vector2(-405,470),Vector2(-255,470),Vector2(-245,487),Vector2(-415,487)],"b4b9b5")
	rect(-415,487,170,7,"7e8c8e")
	for i in range(10):
		var x := -400.0+i*14.0
		poly([Vector2(x,178),Vector2(x+14,178),Vector2(x+12+sin(clock*1.5+i)*1.5,470),Vector2(x-1,470)],["748b91","657b83","82979b"][i%3])
		rect(x+2,181,2,285,"8a9da0")
	rect(-405,170,150,5,"c5c7bc")
	for i in range(10):
		draw_arc(Vector2(-397+i*14,176),3,0,PI,8,Color("d0d1c5"),1.5)
	if routine == "shower":
		for i in range(12):
			var t := fposmod(routine_time*0.5+i*0.13,1.0)
			draw_circle(Vector2(-385+i*10+sin(clock+i)*8,190-t*70),12+t*15,Color(0.8,0.85,0.86,0.12*(1-t)))
	poly([Vector2(-240,475),Vector2(-155,475),Vector2(-145,510),Vector2(-250,510)],"526e73")
	for i in range(5): rect(-238,480+i*5,82,1,"6a8588")
	for i in range(12): rect(-241+i*8,510,2,3,"81999b")

func _draw_skyline(area: Rect2, world_left: float, scale_x: float) -> void:
	var origin := world_left - pan_x * 0.12
	var day := _daylight()
	var dawn := maxf(0.0,1.0-absf(game_hour-6.0)/2.5)+maxf(0.0,1.0-absf(game_hour-18.0)/2.5)
	var top := Color("17284e").lerp(Color("74a9c9"),day)
	var bottom := Color("a45d72").lerp(Color("e5d4b2"),day).lerp(Color("e99b76"),dawn*0.7)
	for i in range(48):
		var t := float(i)/48.0
		draw_rect(Rect2(area.position.x,area.position.y+area.size.y*t,area.size.x,area.size.y/48.0+0.5),top.lerp(bottom,t))
	# Single celestial body at a fixed panoramic coordinate; clip scanlines to glass.
	var moon := Vector2(area.position.x+(1100.0-origin)/scale_x,area.position.y+area.size.y*(0.23+0.3*cos(game_hour*TAU/24.0)))
	if world_left < 400.0: moon.x = area.position.x+area.size.x*fposmod(game_hour+6.0,12.0)/12.0
	for i in range(35):
		var star := area.position+Vector2(fposmod(i*37.0,area.size.x),fposmod(i*19.0,area.size.y*0.65))
		draw_rect(Rect2(star,Vector2(1,1)),Color(0.9,0.9,1.0,(1.0-day)*0.65))
	for dy in range(-22,23):
		var half := sqrt(maxf(0.0,484.0-float(dy*dy)))
		var strip := Rect2(moon.x-half,moon.y+dy,half*2,1).intersection(area)
		if strip.has_area(): draw_rect(strip,Color("ffd3a0"))
	var horizon := area.position.y+area.size.y*0.82
	draw_rect(Rect2(area.position.x,horizon,area.size.x,area.end.y-horizon),Color("234b60"))
	for i in range(floori(origin/42.0)-1,ceili((origin+area.size.x*scale_x)/42.0)+1):
		var x := area.position.x+(float(i*42)-origin)/scale_x
		var h := float(25+posmod(i*37,76))*area.size.y/229.0
		var tower := Rect2(x,horizon-h,31.0/scale_x,h).intersection(area)
		if tower.has_area(): draw_rect(tower,Color("28384f"))
		for j in range(3):
			for k in range(int(h/11)):
				if posmod(i+j+k,3)!=0:
					var pane := Rect2(x+4+j*8,horizon-h+4+k*11,3,4).intersection(area)
					if pane.has_area(): draw_rect(pane,Color("d7a477").lerp(Color("657b8b"),day))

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
	_draw_hinged_leaf(Vector2(1705,190),80.0,70.0,fridge_open,-1.0,1.0,Color("9197a0"),false)
	_draw_hinged_leaf(Vector2(1705,265),80.0,159.0,fridge_open,-1.0,1.0,Color("858b96"),false)

func _draw_bin() -> void:
	draw_set_transform(Vector2(780,ROOM_DROP+57)/pixel_size,0,Vector2.ONE/pixel_size)
	rect(1218,378,45,65,"41434e")
	rect(1222,383,36,55,"777d83")
	rect(1225,385,4,49,"969ca0")
	rect(1233,437,16,6,"aaa6a0")
	rect(1218,375,45,7,"242630")
	var rise := bin_open*22.0
	poly([Vector2(1218,375),Vector2(1263,375),Vector2(1258,375-rise),Vector2(1222,375-rise)],"92999d")
	draw_set_transform(Vector2(440,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)


func _tv_color() -> Color:
	return Color("79bde9").lerp(Color("d59bb9"),0.5+0.5*sin(clock*1.4+sin(clock*0.7)))

func _draw_tv_light() -> void:
	if tv_glow < 0.001: return
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	# Screen aperture in world coordinates, matching the CRT drawing transform.
	var tint := _tv_color()
	var power := tv_glow*(0.93+0.07*sin(clock*3.1))
	var source := Vector2(1468,494)
	var axis := Vector2(-0.48,-0.88).normalized()
	var reach := 390.0

	var blockers: Array[Rect2] = [Rect2(1210,451-table_lift*38,200,67+table_lift*38),Rect2(1185,298,310,142)]
	var origins: Array[Vector2] = []
	var rays: Array[Vector2] = []
	var lengths: Array[float] = []
	var count := 40
	for i in range(count+1):
		var u := float(i)/float(count)
		var origin := source+Vector2(0,lerpf(-29.0,29.0,u))
		# Rays must all face away from the vertical screen. A ray pointing
		# behind it folds the first quad over itself as the light fans out.
		var ray := axis.rotated(lerpf(0.37,-0.90,u))
		origins.append(origin)
		rays.append(ray)
		lengths.append(_tv_ray_length(origin,ray,reach,blockers))
	for i in range(count):
		var limit := minf(lengths[i],lengths[i+1])
		if limit < 0.2: continue
		for j in range(7):
			var d0 := limit*float(j)/7.0
			var d1 := limit*float(j+1)/7.0
			var u0 := float(i)/float(count)
			var u1 := float(i+1)/float(count)
			draw_polygon(PackedVector2Array([origins[i]+rays[i]*d0,origins[i+1]+rays[i+1]*d0,origins[i+1]+rays[i+1]*d1,origins[i]+rays[i]*d1]),PackedColorArray([_tv_beam_color(tint,power,u0,d0/reach),_tv_beam_color(tint,power,u1,d0/reach),_tv_beam_color(tint,power,u1,d1/reach),_tv_beam_color(tint,power,u0,d1/reach)]))
	# Light the near-facing surface of each blocker, without filling its shadow.
	for i in range(1,count):
		var d := lengths[i]
		if d >= reach or d < 2.0: continue
		var hit := origins[i]+rays[i]*d
		var c := _tv_beam_color(tint,power,float(i)/float(count),d/reach)
		c.a *= 0.65
		draw_line(hit,hit+rays[i]*5.0,c,3.0)

func _tv_beam_color(tint: Color,power: float,u: float,t: float) -> Color:
	var edge := smoothstep(0.0,lerpf(0.06,0.30,t),minf(u,1.0-u))
	return Color(tint,0.34*power*edge*(1.0-smoothstep(0.0,1.0,t)))

func _tv_ray_length(origin: Vector2,ray: Vector2,reach: float,blockers: Array[Rect2]) -> float:
	var distance := reach
	for obstacle in blockers:
		if obstacle.has_point(origin): continue
		var corners := PackedVector2Array([obstacle.position,Vector2(obstacle.end.x,obstacle.position.y),obstacle.end,Vector2(obstacle.position.x,obstacle.end.y)])
		for i in range(4):
			var hit: Variant = Geometry2D.segment_intersects_segment(origin,origin+ray*reach,corners[i],corners[(i+1)%4])
			if hit != null:
				var point: Vector2 = hit
				distance = minf(distance,origin.distance_to(point))
	return distance

func _kitchen_panel(x: float,y: float,w: float,h: float,upper: bool) -> void:
	var key := Vector2(440+x,y)
	var amount: float = float(furniture_open.get(key,0.0)) if upper else 0.0
	if amount > 0.015:
		_draw_cabinet_open(x,y,w,h,amount,upper)
		return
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

func _draw_living_drawers() -> void:
	# Narrow chest under the living room shelves.
	rect(1012,330,54,87,"49343e")
	poly([Vector2(1012,330),Vector2(1066,330),Vector2(1073,337),Vector2(1019,337)],"ad8770")
	rect(1019,337,54,79,"77545a")
	for i in range(3):
		var y := 341+i*24
		_draw_sliding_drawer(1022,y,48,21,furniture_open.get(Vector2(1022,y),0.0))
	rect(1021,416,5,5,"302631")
	rect(1064,416,5,5,"302631")

func _daylight() -> float:
	return smoothstep(5.0,8.0,game_hour)*(1.0-smoothstep(17.0,20.0,game_hour))

func _soft_contact(center: Vector2, radii: Vector2, opacity: float) -> void:
	# Local light direction in projected floor coordinates. Keep contact anchored.
	var light_x: float = 1536.0
	var light_y: float = 350.0
	if center.x < 590.0:
		light_x = lerpf(365.0,415.0,bedroom_light*(1.0-_daylight()))
	elif center.x < 1010.0:
		light_x = 810.0
	elif center.x > 1700.0:
		light_x = 1880.0
	elif tv_glow > 0.01:
		light_x = lerpf(light_x,1468.0,tv_glow*0.65)
		light_y = lerpf(light_y,494.0,tv_glow*0.65)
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


func _update_furniture(dt: float) -> void:
	var zones: Array[Rect2] = [Rect2(122,535,285,125)]
	for i in range(4):
		zones.append(Rect2(1725+i*81,157,75,95))
	for i in range(3):
		zones.append(Rect2(1022,341+i*24,48,21))
	for i in range(2):
		zones.append(Rect2(384.9,370+i*27,56.7,22))
	for zone in zones:
		var active: bool = zone.has_point(cursor) or zone.has_point(tap_zone)
		if zone.position.x < 590 and bedroom_reveal < 0.85: active = false
		furniture_open[zone.position] = move_toward(float(furniture_open.get(zone.position,0.0)),1.0 if active else 0.0,dt*4.0)
	var dx: float = clampf(cursor.x-previous_hover_cursor.x,-35.0,35.0)
	if previous_hover_cursor.x < -900 or cursor.x < -900: dx = 0.0
	var lamp_zone := Rect2(1496,220,80,220)
	var bedside_zone := Rect2(380,295,42,61)
	var chain_zone := Rect2(1543,260,30,38)
	var step: float = minf(dt,0.033)
	if lamp_zone.has_point(cursor):
		lamp_velocity += dx*0.003
		if not lamp_zone.has_point(previous_hover_cursor): lamp_velocity += 0.45
	if bedroom_reveal > 0.85 and bedside_zone.has_point(cursor):
		bedside_velocity += dx*0.006
		if not bedside_zone.has_point(previous_hover_cursor): bedside_velocity += 0.7
	if chain_zone.has_point(cursor) or chain_zone.has_point(previous_hover_cursor): chain_velocity += dx*0.055
	lamp_velocity += (-lamp_rock*45.0-lamp_velocity*7.0)*step
	bedside_velocity += (-bedside_rock*52.0-bedside_velocity*7.0)*step
	chain_velocity += (-chain_angle*32.0-chain_velocity*4.0)*step
	lamp_rock = clampf(lamp_rock+lamp_velocity*step,-0.055,0.055)
	bedside_rock = clampf(bedside_rock+bedside_velocity*step,-0.13,0.13)
	chain_angle = clampf(chain_angle+chain_velocity*step,-0.8,0.8)
	previous_hover_cursor = cursor

func _draw_sliding_drawer(x: float,y: float,w: float,h: float,amount: float) -> void:
	var d: float = amount*13.0
	rect(x,y,w,h,"392b35")
	if d > 0.1:
		poly([Vector2(x,y),Vector2(x+w,y),Vector2(x+w+3,y+d),Vector2(x+3,y+d)],"ab8170")
		poly([Vector2(x+4,y+2),Vector2(x+w-4,y+2),Vector2(x+w-1,y+d),Vector2(x+7,y+d)],"4c3940")
	rect(x+3*amount,y+d,w,h,"91696a")
	rect(x+2+3*amount,y+d+2,w-4,1,"b18a7b")
	rect(x+w*0.5-6+3*amount,y+d+h*0.43,12,3,"d1ad84")

func _draw_cabinet_open(x: float,y: float,w: float,h: float,amount: float,upper: bool) -> void:
	rect(x,y,w,h,"49343e")
	rect(x+4,y+4,w-8,h-8,"302832")
	for i in range(2):
		var sy: float = y+float(i+1)*(h-8.0)/2.0
		for j in range(3):
			var cx: float = x+12.0+j*(w-22.0)/3.0
			rect(cx,sy-11,9,10,"c4b8a7" if upper else "88786e")
			rect(cx,sy-11,9,2,"e3d5bc")
		rect(x+4,sy,w-8,3,"987361")
	_draw_hinged_leaf(Vector2(x,y),w,h,amount*0.88,1.0,1.0,Color("805d67"),true)


func _draw_front_dresser() -> void:
	_soft_contact(Vector2(269.7,657),Vector2(145,10),0.36)
	# Shadow helper resets the transform; apply the dresser offset afterwards.
	draw_set_transform(Vector2(47.2,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	var d: float = float(furniture_open.get(Vector2(122,535),0.0))*12.0
	if d > 0.1:
		rect(82,535-d,268,15,"a7806e")
		rect(88,535-d,256,3,"49343e")
	poly([Vector2(75,535),Vector2(350,535),Vector2(360,552),Vector2(85,552)],"ad8570")
	poly([Vector2(75,535),Vector2(85,552),Vector2(85,650),Vector2(75,633)],"63464c")
	rect(85,552,275,98,"76545a")
	rect(91,558,263,86,"684950")
	rect(95,562,255,2,"906b68")
	rect(91,650,10,7,"403039")
	rect(344,650,10,7,"403039")
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
