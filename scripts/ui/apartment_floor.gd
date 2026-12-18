extends Node2D
## Luke's Apartment.gd, adapted for direct interaction in Beat the House.
## Positions use his 2320 x 720 apartment coordinates throughout.
const ROOM_DROP := 30.0
const pixel_size := 2.0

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
