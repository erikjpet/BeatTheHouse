extends Node2D
## Luke's Apartment.gd, adapted for direct interaction in Beat the House.
## Positions use his 2320 x 720 apartment coordinates throughout.
const ROOM_DROP := 30.0
const pixel_size := 2.0
# Both room floors stop here, leaving the same planks visible through either cutaway.
const CUTAWAY_EDGE := 535
const DRESSER := Rect2(466, 334, 110, 98)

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
	rect(0,-ROOM_DROP,2320,768,"131927")
	# Slats disappear into the ceiling above the molding.
	for i in range(9):
		rect(0, -24 + i * 14, 2320, 2, "0e1422")
		rect(0, -22 + i * 14, 2320, 2, "1b2436")
	for x in range(96, 2320, 384):
		rect(x, -30, 12, 136, "0d1423")
		rect(x, -30, 3, 136, "312937")
	_panel_wall(2320, 420)
	_card_light()
	_floorboards(2320, 420)
	# Low-profile entrance mat, directly inside the front door (world x 2241).
	poly([Vector2(2178,431),Vector2(2302,431),Vector2(2310,471),Vector2(2170,471)],"302c34")
	poly([Vector2(2182,435),Vector2(2298,435),Vector2(2305,467),Vector2(2175,467)],"57515a")
	for row in range(7):
		var my: float = 437.0+row*4.0
		for col in range(19):
			var mx: float = 2184.0+col*6.0
			rect(mx,my,3,1,"6b6267" if (row+col)%2 == 0 else "49444d")
	# Bedroom fitted carpet: stops at the hallway threshold.
	rect(0, 420, 590, CUTAWAY_EDGE - 420, "8b786b")
	for row in range(ceili((CUTAWAY_EDGE - 420) / 5.0)):
		var cy: float = 420.0 + row * 5.0
		for col in range(99):
			var cx: float = col * 6.0 + float((row + col) % 2)
			var shade: float = float((row * 17 + col * 31) % 11) / 10.0
			if cx >= 590.0: continue
			draw_rect(Rect2(cx,cy,minf(3.0,590.0-cx),1.0),Color(0.62+shade*0.10,0.53+shade*0.09,0.46+shade*0.08,0.38))
	rect(0,420,590,2,"766359")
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


func _panel_wall(w: int, bottom: int) -> void:
	rect(0, 105, w, bottom - 105, "1d293e")
	for x in range(30, w, 84):
		rect(x, 107, 2, bottom - 108, "152036")
		rect(x + 2, 107, 2, bottom - 108, "29354a")
	for i in range(7):
		draw_rect(Rect2(0, 112 + i * 7, w, 7), Color(0.03, 0.05, 0.11, 0.21 - 0.03 * i))
	var rail := bottom - 100
	rect(0, rail, w, 100, "202337")
	for x in range(6, w - 92, 96):
		rect(x, rail + 14, 88, 64, "141b2b")
		rect(x + 2, rail + 16, 86, 62, "383144")
		rect(x + 4, rail + 18, 82, 58, "212238")
	rect(0, rail, w, 9, "4c3342")
	rect(0, rail, w, 2, "8c635a")
	rect(0, rail + 9, w, 4, "131a29")
	rect(0, 100, w, 10, "4c3844")
	rect(0, 100, w, 2, "88625b")
	rect(0, 110, w, 4, "70505a")
	rect(0, bottom - 17, w, 17, "422e3d")
	rect(0, bottom - 18, w, 3, "74505a")
	rect(0, bottom - 5, w, 5, "281f30")


func _floorboards(w: int, first: int) -> void:
	for row in range(10):
		var y := first + row * row * 4
		var end_y := mini(720, first + (row + 1) * (row + 1) * 4)
		if y >= end_y:
			break
		rect(0, y, w, end_y - y, ["3d303a","40323b","392d38"][row % 3])
		rect(0, y, w, 2, "261f2e")
		rect(0, y + 2, w, 1, "5c4049")
		for x in range(38 + (row % 2) * 108, w, 216):
			var drift := (float(x) / w - 0.5) * (end_y - y) * 0.66
			draw_line(Vector2(x,y),Vector2(x + drift,end_y),Color("241f2c"),2)
	for i in range(floori(w / 7.0)):
		var x := (i * 137 + 29) % w
		var y := first + (i * 73) % (720 - first)
		draw_rect(Rect2(x, y, 8 + (i % 5) * 6, 2), Color(0.85,0.59,0.46,0.075))


# The two bent tubes share the Bar's cool glass and pink lettering. Only
# the little glint in apartment_art needs to move.
func _card_light() -> void:
	_mood_pool(Vector2(1641, 214), Vector2(125, 112), Color("16d6e9"), 0.18)
	_mood_pool(Vector2(1660, 218), Vector2(83, 89), Color("ff487e"), 0.25)
	var back := PackedVector2Array([Vector2(1622,242),Vector2(1602,177),Vector2(1650,163),Vector2(1655,181)])
	var front := PackedVector2Array([Vector2(1646,251),Vector2(1633,247),Vector2(1650,180),Vector2(1697,192),Vector2(1680,260),Vector2(1653,253)])
	var heart := PackedVector2Array([Vector2(1664,231),Vector2(1654,214),Vector2(1658,207),Vector2(1665,209),Vector2(1668,215),Vector2(1674,211),Vector2(1680,214),Vector2(1679,222),Vector2(1664,231)])
	draw_line(Vector2(1646, 228), Vector2(1646, 324), Color("101829"), 3)
	draw_line(Vector2(1646, 324), Vector2(1612, 362), Color("101829"), 3)
	for y in [184,230]:
		rect(1603, y, 85, 5, "312131")
	_neon(back, Color("29dce4"))
	_neon(PackedVector2Array([Vector2(1622,242),Vector2(1634,238)]), Color("29dce4"))
	_neon(front, Color("ff4776"))
	_neon(heart, Color("ff4776"))


func _neon(path: PackedVector2Array, hue: Color) -> void:
	draw_polyline(path, Color(hue, 0.10), 15)
	draw_polyline(path, Color(hue, 0.23), 9)
	draw_polyline(path, hue, 5)
	draw_polyline(path, hue.lightened(0.68), 2)
