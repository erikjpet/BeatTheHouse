extends Node2D
## Luke's Apartment.gd, adapted for direct interaction in Beat the House.
## Positions use his 2320 x 720 apartment coordinates throughout.
const ROOM_DROP := 30.0
const pixel_size := 2.0

# All soft shadows use the same white disk. Tinted quads batch together,
# avoiding hundreds of new circle meshes during a single light fade.
static var disk: Texture2D


static func _disk_texture() -> Texture2D:
	var mask := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		var dy := y + 0.5 - 64.0
		var span := roundi(sqrt(64.0 * 64.0 - dy * dy))
		mask.fill_rect(Rect2i(64 - span, y, span * 2, 1), Color.WHITE)
	return ImageTexture.create_from_image(mask)


func rect(x: float,y: float,w: float,h: float,c: String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(c))
func poly(points: Array,c: String) -> void:
	draw_colored_polygon(PackedVector2Array(points),Color(c))

func _draw() -> void:
	draw_set_transform(Vector2(0, ROOM_DROP)/pixel_size, 0, Vector2.ONE/pixel_size)
	rect(0,-ROOM_DROP,2320,768,"171a2a")
	# Shallow ceiling plane and front cutaway edge.
	poly([Vector2(0,105),Vector2(2320,105),Vector2(2320,60),Vector2(0,60)],"242535")
	rect(0,57,2320,3,"353342")
	rect(0,105,2320,315,"29283c")
	rect(0,405,2320,15,"4a3545")
	for i in range(10):
		var y := 420.0+float(i*i)*4.0
		var next_y := minf(720.0,420.0+float((i+1)*(i+1))*4.0)
		if y >= 720: break
		rect(0,y,2320,next_y-y,["45333a","49363d","413139"][i%3])
		rect(0,y,2320,1,"594149")
		for j in range(12):
			var x := float(j*185+(i%2)*92)
			draw_line(Vector2(x,y),Vector2(x+(x-640)*0.035,next_y),Color("382a32"),1)
	for i in range(220):
		var x := float((i*137+29)%1900)
		var y := float(426+(i*73)%240)
		draw_rect(Rect2(x,y,8+(i%5)*5,1),Color(0.78,0.53,0.40,0.08))
	# Low-profile entrance mat, directly inside the front door (world x 2241).
	poly([Vector2(2178,431),Vector2(2302,431),Vector2(2310,471),Vector2(2170,471)],"302c34")
	poly([Vector2(2182,435),Vector2(2298,435),Vector2(2305,467),Vector2(2175,467)],"57515a")
	for row in range(7):
		var my: float = 437.0+row*4.0
		for col in range(19):
			var mx: float = 2184.0+col*6.0
			rect(mx,my,3,1,"6b6267" if (row+col)%2 == 0 else "49444d")
	# Bedroom fitted carpet: stops at the hallway threshold.
	rect(0,420,590,300,"8b786b")
	for row in range(60):
		var cy: float = 420.0 + row * 5.0
		for col in range(99):
			var cx: float = col * 6.0 + float((row + col) % 2)
			var shade: float = float((row * 17 + col * 31) % 11) / 10.0
			if cx >= 590.0: continue
			draw_rect(Rect2(cx,cy,minf(3.0,590.0-cx),1.0),Color(0.62+shade*0.10,0.53+shade*0.09,0.46+shade*0.08,0.38))
	rect(0,420,590,2,"766359")
	rect(0,105,2320,5,"494052")
	rect(0,112,2320,2,"5b4b58")
	rect(0,401,2320,3,"80606a")
	_mood_pool(Vector2(1880,461),Vector2(220,40),Color(1.0,0.70,0.40),0.18)
	_mood_pool(Vector2(475,590),Vector2(155,38),Color(1.0,0.68,0.42),0.10)
	_mood_pool(Vector2(850,590),Vector2(130,34),Color(0.65,0.67,0.91),0.08)
	_soft_contact(Vector2(1880,430),Vector2(177,15),0.35)
	_soft_contact(Vector2(2105,430),Vector2(51,13),0.38)
	_soft_contact(Vector2(2020,501),Vector2(29,10),0.34)
	_soft_contact(Vector2(1875,500),Vector2(112,15),0.40)
	_soft_contact(Vector2(1793,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1827,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1913,545),Vector2(9,5),0.35)
	_soft_contact(Vector2(1947,545),Vector2(9,5),0.35)


func _ellipse(center: Vector2, radii: Vector2, tint: Color) -> void:
	if disk == null:
		disk = _disk_texture()
	draw_texture_rect(disk, Rect2(center - radii, radii * 2.0), false, tint)


func _soft_contact(center: Vector2, radii: Vector2, opacity: float, source: Vector2 = Vector2(1880,350)) -> void:
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	var away := Vector2((center.x-source.x)*0.32,center.y-source.y).normalized()
	var reach := clampf(radii.x * 0.28 + radii.y * 1.1, 8.0, 54.0)
	var shift := Vector2(away.x*reach,away.y*reach*0.42)
	# Broad penumbra, fading away from the footprint.
	for i in range(12):
		var t: float = float(i)/12.0
		var extent := radii*Vector2(1.12-t*0.55,1.12-t*0.48)
		_ellipse(center + shift * (0.75 - t * 0.5), extent, Color(0.055,0.035,0.065,opacity*(0.018+0.045*t)))
	for i in range(10):
		var t: float = float(i)/10.0
		var extent := radii*Vector2(0.95-t*0.35,0.63-t*0.36)
		_ellipse(center, extent, Color(0.045,0.028,0.055,opacity*(0.045+0.09*t)))


func _mood_pool(center: Vector2, radii: Vector2, tint: Color, strength: float) -> void:
	draw_set_transform(Vector2(0,ROOM_DROP)/pixel_size,0,Vector2.ONE/pixel_size)
	for i in range(18):
		var t := float(i)/18.0
		_ellipse(center, radii * (1.0 - t * 0.92), Color(tint,strength*(0.025+0.075*t)))
