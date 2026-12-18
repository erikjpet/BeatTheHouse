extends "res://scripts/ui/apartment_floor.gd"
## Both sliding cutaways sample this single painted hallway.

func _draw() -> void:
	draw_set_transform(Vector2(0, ROOM_DROP) / pixel_size, 0, Vector2.ONE / pixel_size)
	_panel_wall(1010, 555)
	_floorboards(596, 555)
	_draw_hall_painting(1.0)
	for x in [480, 850]:
		var tint := Color("f9a25d") if x == 480 else Color("69d3eb")
		_mood_pool(Vector2(x, 274), Vector2(118, 121), tint, 0.24)
		rect(x - 34, 250, 68, 48, "100f20")
		rect(x - 32, 248, 64, 46, "98695a")
		rect(x - 29, 251, 58, 40, "181e2f")
		draw_rect(Rect2(x - 28, 288, 56, 3), tint)
		rect(x - 60, 296, 120, 260, "151a29")
		rect(x - 58, 547, 116, 8, "795755")
	# Small framed print beside the bathroom door.
	rect(644, 226, 100, 145, "161a2b")
	rect(640, 222, 100, 145, "976552")
	rect(644, 226, 92, 137, "e4bc87")
	rect(650, 232, 80, 125, "3a3857")
	draw_circle(Vector2(690, 275), 27, Color("f58e7c"))
	for i in range(4):
		rect(660, 272 + i * 8, 60, 2 + i, "3a3857")
	for i in range(8):
		var height := 14 + (i * 37) % 39
		rect(650 + i * 10, 342 - height, 10, height, "1c233a")
		rect(652 + i * 10, 348 - height, 4, 5, "58b6b7")
	rect(650, 340, 80, 17, "1c233a")
	rect(660, 346, 60, 2, "aa6581")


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
