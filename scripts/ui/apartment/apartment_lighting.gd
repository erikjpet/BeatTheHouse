extends "res://scripts/ui/apartment/apartment_floor.gd"

# Retained floor lighting sits below the live props and above the floorboards.
var ground: Texture2D
var furnishings: Texture2D
var light := Vector4(-1, -1, -1, -1)


func set_light(day: float, bedroom: float, living: float, tv: float) -> void:
	var next := Vector4(day, bedroom, living, tv)
	if next != light:
		light = next
		queue_redraw()


func _draw() -> void:
	draw_texture(ground, Vector2.ZERO)
	var bedside := Vector2(lerpf(365.0, 415.0, light.y * (1.0 - light.x)), 350)
	var lounge := Vector2(1536, 350).lerp(Vector2(1468, 494), light.w * 0.65)
	_mood_pool(Vector2(400,463),Vector2(135,39),Color(1.0,0.62,0.32),0.24*light.y)
	_mood_pool(Vector2(1536,469),Vector2(175,47),Color(1.0,0.63,0.33),0.29*light.z)
	_mood_pool(Vector2(300,447),Vector2(125,25),Color(0.39,0.62,0.96),0.13*(1.0-light.x))
	_soft_contact(Vector2(84.5,424),Vector2(74,8),0.40, bedside)
	_soft_contact(Vector2(415,431),Vector2(46,12),0.32, bedside)
	_soft_contact(Vector2(DRESSER.get_center().x, DRESSER.end.y), Vector2(54, 10), 0.36, bedside)
	_soft_contact(Vector2(1536,442),Vector2(24,9),0.34, lounge)
	_soft_contact(Vector2(1573,445),Vector2(26,10),0.36, lounge)
	draw_set_transform(Vector2(-50,ROOM_DROP-40)/pixel_size,0,Vector2.ONE/pixel_size)
	_draw_bedroom_rug()
	_soft_contact(Vector2(270,468),Vector2(112,18),0.40, bedside)
	_soft_contact(Vector2(1340,445),Vector2(166,21),0.43, lounge)
	# Woven geometric rug, projected onto the floor.
	draw_set_transform(Vector2(420+320,ROOM_DROP-24)/pixel_size,0,Vector2.ONE/pixel_size)
	poly([Vector2(440,470),Vector2(710,470),Vector2(760,625),Vector2(395,625)],"754e59")
	poly([Vector2(451,480),Vector2(699,480),Vector2(740,612),Vector2(415,612)],"405c65")
	for i in range(7):
		var y := 486.0+i*18
		var spread := (y-480)*0.3
		draw_line(Vector2(452-spread,y),Vector2(698+spread,y),Color("ad786c"),3)
	for i in range(16): rect(404+i*22,625,3,7,"b08b78")
	_soft_contact(Vector2(1310,550),Vector2(111,25),0.40, lounge)
	_soft_contact(Vector2(1644,607),Vector2(28,10),0.38, lounge)
	_soft_contact(Vector2(1535,599),Vector2(87,23),0.43, lounge)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_texture(furnishings, Vector2.ZERO)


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
