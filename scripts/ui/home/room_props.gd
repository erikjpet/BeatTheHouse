extends RefCounted

# Local silhouettes use the room’s two-pixel grid and the same light pass
# as the drawers, sofa and worktop. The anchor is the contact point.
const INK := "332838"
const BRASS := "dbac72"
const SHADOW := "20192694"


static func _box(ink, at: Vector2, x: int, y: int, w: int, h: int, color: String) -> void:
	ink.draw_rect(Rect2(at + Vector2(x,y) * 2, Vector2(w,h) * 2), Color(color))


static func luggage(ink, at: Vector2, kind: String) -> void:
	var wide := kind in ["suitcase", "trunk"]
	var trunk := kind == "trunk"
	var pack := kind == "backpack"
	var w := 17 if trunk else (15 if wide else 12)
	var h := 26 if pack else (21 if wide else 17)
	var leather := "527376" if pack else ("885557" if wide else "97634e")
	var edge := "859890" if pack else "c58b68"
	_box(ink, at, -w-2, -2, w*2+7, 4, SHADOW)
	_box(ink, at, -6, -h-6, 12, 7, INK)
	_box(ink, at, -4, -h-4, 8, 5, "6f5251")
	_box(ink, at, -4, -h-5, 8, 1, edge)
	_box(ink, at, -w, -h+2, w*2, h-2, INK)
	_box(ink, at, -w+2, -h, w*2-4, h-1, INK)
	_box(ink, at, -w+1, -h+3, w*2-2, h-5, "523c47")
	_box(ink, at, -w+2, -h+1, w*2-6, h-4, leather)
	_box(ink, at, -w+2, -h+1, w*2-6, 1, edge)
	_box(ink, at, -w+1, -h+6, w*2-3, 2, INK)
	if pack:
		_box(ink, at, -9, -15, 16, 11, "354854")
		_box(ink, at, -8, -14, 14, 8, "608586")
		_box(ink, at, -8, -14, 14, 1, edge)
		_box(ink, at, -4, -21, 5, 3, BRASS)
	else:
		for x in [-w+5, w-9]:
			_box(ink, at, x, -h+1, 3, h-3, "553a41")
			_box(ink, at, x, -h+1, 1, h-4, "785453")
			_box(ink, at, x, -h+5, 3, 3, BRASS)
		_box(ink, at, -4, -h+5, 5, 4, INK)
		_box(ink, at, -3, -h+6, 3, 2, BRASS)
	if trunk:
		for x in [-w+1, w-5]:
			for y in [-h+2,-5]: _box(ink, at, x, y, 4, 4, "ac8867")


static func bundle(ink, at: Vector2, index: int) -> void:
	var color: String = ["a46755","57868b","896481"][index]
	_box(ink, at, -9, -1, 20, 3, SHADOW)
	_box(ink, at, -9, -17, 18, 17, INK)
	_box(ink, at, -8, -15, 16, 14, "573f49")
	_box(ink, at, -8, -16, 14, 13, color)
	_box(ink, at, -9, -17, 16, 3, "c59470")
	_box(ink, at, -3, -17, 3, 15, "f0cc92")
	_box(ink, at, -4, -13, 6, 5, "a33c41")
	_box(ink, at, -3, -13, 3, 1, "ea8365")


static func keepsake(ink, at: Vector2, id: String) -> void:
	_box(ink, at, -10, -1, 22, 3, SHADOW)
	if "glass" in id:
		for x in [-10,1]:
			_box(ink, at, x, -6, 9, 6, INK)
			_box(ink, at, x+1, -5, 6, 2, "566779")
			_box(ink, at, x+2, -5, 2, 1, "c9d5cd")
		_box(ink, at, -2,-5,4,1,INK)
	elif "key" in id or "coin" in id or "watch" in id:
		_box(ink, at, -8,-12,12,12,INK)
		_box(ink, at, -7,-11,10,9,BRASS)
		_box(ink, at, -5,-9,6,5,"76606a")
		_box(ink, at, 2,-6,8,2,BRASS)
		_box(ink, at, 7,-5,2,3,BRASS)
	elif "drink" in id or "coffee" in id or "bottle" in id:
		_box(ink, at, -4,-18,8,8,INK)
		_box(ink, at, -6,-13,12,13,INK)
		_box(ink, at, -5,-12,9,10,"517478")
		_box(ink, at, -4,-11,7,6,"e0bb8d")
		_box(ink, at, -3,-18,6,2,BRASS)
	else:
		var color: String = ["c59176","8cb2ae","d8b27d","b98692"][absi(id.hash()) % 4]
		_box(ink, at, -8,-17,16,17,INK)
		_box(ink, at, -7,-16,13,14,"e2ceb2")
		_box(ink, at, -7,-16,13,3,color)
		_box(ink, at, -6,-11,6,1,"825462")
		_box(ink, at, -6,-8,9,1,"987070")
		_box(ink, at, 1,-6,4,3,color)


static func number(ink, at: Vector2, count: int) -> void:
	var digits := str(count)
	_box(ink, at, -1,-1,digits.length()*4+1,7,INK)
	for i in digits.length():
		var mask: int = [31599,11415,29671,29647,23497,31183,31215,29257,31727,31695][int(digits[i])]
		for j in 15:
			if mask & (1 << (14-j)): _box(ink, at, i*4+j%3, floori(j/3.0), 1,1,"f7d6a0")
