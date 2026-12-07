extends Control

# Station furniture in the same 1280 x 720 world space as its controls.
const SHADOW := Color("#100f1c")
const BRASS := Color("#b09061")
const ENAMEL := Color("#204640")
const METAL := Color("#435758")
const PAPER := Color("#dac8a0")


func _plate(box: Rect2, face: Color, rim: Color) -> void:
	draw_rect(Rect2(box.position + Vector2(4, 5), box.size), SHADOW)
	draw_rect(box, rim)
	draw_rect(box.grow(-3), SHADOW)
	draw_rect(box.grow(-5), face)
	for corner in [box.position + Vector2(8, 8), Vector2(box.end.x - 8, box.position.y + 8),
			box.end - Vector2(8, 8), Vector2(box.position.x + 8, box.end.y - 8)]:
		draw_circle(corner, 2, rim)


func _draw() -> void:
	# Fascia under the station roof and the posts bolted into the platform.
	_plate(Rect2(235, 152, 823, 47), ENAMEL, BRASS)
	for x in [56, 421]:
		draw_rect(Rect2(x, 490, 10, 119), SHADOW)
		draw_rect(Rect2(x + 2, 500, 3, 108), METAL)
		draw_rect(Rect2(x - 9, 606, 28, 5), SHADOW)
	_plate(Rect2(32, 210, 420, 374), Color("#302c29"), BRASS)
	for y in [382, 522]:
		draw_rect(Rect2(42, y, 400, 4), BRASS)
		draw_rect(Rect2(42, y + 4, 400, 3), SHADOW)
	_plate(Rect2(469, 260, 333, 196), ENAMEL, METAL)
	# The dispatch notebook rests on the low counter beneath the wheels.
	draw_rect(Rect2(463, 468, 344, 226), SHADOW)
	draw_rect(Rect2(466, 464, 338, 226), Color("#745f4a"))
	draw_rect(Rect2(470, 469, 330, 216), PAPER)
	for line in range(508, 682, 20):
		draw_line(Vector2(479, line), Vector2(792, line), Color("#b6ad92"))
	for x in range(500, 792, 38):
		draw_rect(Rect2(x, 460, 4, 16), METAL)
	# Bay rollsign suspended by two rods from the canopy.
	for x in [887, 1218]:
		draw_rect(Rect2(x, 202, 5, 90), SHADOW)
	_plate(Rect2(848, 280, 407, 88), Color("#182827"), BRASS)
	draw_rect(Rect2(1016, 543, 8, 64), METAL)
	_plate(Rect2(890, 541, 309, 50), ENAMEL, BRASS)
