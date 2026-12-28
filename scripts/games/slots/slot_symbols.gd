extends RefCounted
## Reel art is drawn once into small, transparent sprites. The drum crops the
## texture at the window edge without stretching partial rows during a spin.

const Metal := preload("res://scripts/games/machine_cabinet.gd")
const INK := Color("#160e27")
const PAPER := Color("#fff8d5")
const GOLD := Color("#ffb027")
const RED := Color("#f12a49")
const ICE := Color("#abdfff")
const SIZE := 64
const ANIMALS := {
	# Half-portraits, mirrored at the nose. Horns, manes and ruffs differ.
	"BUFFALO": [
		"      bb", "    bbll", " w bllll", " wblhlbl", " wwlblbl", "  wwbbbl",
		" bbdbbbb", "  bwydbb", "  bdbdbb", "  bdbdll", "   bdlhh", "   bdldb",
		"    bdbb", "     bdd", "      db", "       d"],
	"WOLF": [
		" d      ", " bdb    ", " blbd bb", " blhblhl", "  blhlbl", "  blbbbl",
		" ldlhblb", " bbdydlh", "blhbdlwh", " lwhhlww", "  blwwdd", "   blwbd",
		"    bhlw", "     blh", "      bl", "       b"],
	"ELK": [
		"  w     ", "w w  w  ", "www  w  ", "  whhh  ", "     wh ", " lh  bwb",
		"  blblhl", "   dblbl", "    bybl", "    dbhl", "    dblh", "     blh",
		"     bwd", "     bdd", "      bh", "       b"],
	"HORSE": [
		"    b  d", "    lbdd", "   blhbb", "   blbbd", "   blblb", "  dbhlbl",
		"  blbdhw", " dbhylhw", " dbblblw", " dbdbhlh", " dbdblhl", "dbdbbblh",
		" bdbblhh", "  dbblbd", "    bbdl", "      bb"],
	"EAGLE": [
		"        ", "      ww", "    wwwh", "   wwhww", "  whwwhh", " wwwhhww",
		" whddhww", "wwhwydhy", " hwwhhyy", "whhwwyyy", " hwlhhyy", "wlhwhhly",
		" hhlwlhh", "  hhlwhh", "    hhlw", "      hh"],
}
var textures: Dictionary = {}


# Use the reel strip's own colours and silhouettes. A printed enamel reel,
# a dot-matrix insert and a neon tube each need a different finish.
var paints: Dictionary = {}
var model := -1
## Neon outlines shimmer with the cabinet lights.
var clock := 0.0


func configure(definition: Dictionary, cabinet: int) -> void:
	if model == cabinet:
		return
	model = cabinet
	textures.clear()
	paints.clear()
	var config: Dictionary = definition.get("slot_buffalo_config" if cabinet>=3 else "slot_pinball_config",{})
	for entry in config.get("symbols",[]):
		var colors: Array = entry.colors
		paints[entry.id] = [Color(colors[0]),Color(colors[1]),Color(colors[2])]


func draw_tile(s, id: String, cell: Rect2, velocity: float, phase := 0.0, full_cell := Rect2()) -> void:
	if full_cell.has_area() and not is_equal_approx(cell.size.y, full_cell.size.y):
		# Crop the moving face against the drum instead of scaling the sprite
		# down into the visible sliver and back up on every revolution.
		var paper := Color("#f9e7bd") if model == 0 else Color("#311c18") if model == 3 else INK
		s.draw_rect(cell,paper)
		var margin := [11,5,4,10,3,3][model] as int
		draw(s,id,full_cell.grow(-1-margin),cell,1.0-velocity*0.21)
		return
	if cell.size.y<13:
		return
	var palette: Array = paints.get(id,[ICE,INK,GOLD])
	var color: Color = palette[0]
	var trim: Color = palette[2]
	var r := cell.grow(-1)
	var c := r.get_center()
	var back := Color(color,0.16)
	var inset := 3.0
	match model:
		0: # Printed enamel medallions on a porcelain drum
			s.draw_rect(r,Color("#f9e7bd"))
			s.draw_rect(r,Color("#bc8756"),false,2)
			for d in [-1,1]:
				var y: float = c.y+d*(r.size.y*0.5-6)
				s.draw_rect(Rect2(r.position.x+6,y,r.size.x-12,1),Color("#ab4c37"))
			inset = 11
		1: # Dot matrix glass, lit corners and dark inserts
			s.draw_rect(r,Color("#03101e"))
			s.draw_rect(r,back)
			s.draw_rect(r,Color(trim,0.58),false,1)
			for d in [-1,1]:
				s.draw_rect(Rect2(c.x+d*(r.size.x*0.5-5)-2,c.y-2,4,4),trim)
			inset = 5
		2: # Black glass with clipped luminous outlines
			var oct := _octagon(r,minf(r.size.y*0.21,10.0))
			s.draw_colored_polygon(oct,Color(color,0.12))
			s.live(func() -> void:
				s.draw_polyline(oct,Color(trim,0.6+(0.5+0.48*sin(clock*6+phase))*0.29),1.4,true))
			inset = 4
		3: # Leather tooling and a brass animal plaque
			s.draw_rect(r,Color("#311c18"))
			s.draw_rect(r,Color(GOLD,0.48),false,2)
			s.draw_rect(r.grow(-5),Color(GOLD,0.26),false,1)
			inset = 10
		4: # The paytable ranks are printed on actual ivory playing cards.
			s.draw_rect(r,Color("#431729" if id in ANIMALS else "#201835",0.68))
			s.draw_rect(r,Color(trim,0.5),false,1)
		5: # Gilded chips in separate sockets
			var tray := _octagon(r,minf(9,r.size.y*0.23))
			s.draw_colored_polygon(tray,Color("#081e23"))
			s.draw_polyline(tray,Color("#b08344"),1)
			for side in [-1,1]:
				s.draw_circle(c+Vector2(side*(r.size.x*0.5-7),0),2,trim)
			inset = 3
	var stamp := r.grow(-inset)
	if not stamp.has_area():
		return
	var nameplate: bool = model in [0,3] and id!="BLANK" and velocity<0.05 and r.size.y>=74
	if nameplate:
		var height := 21.0
		stamp.size.y -= height
		var plate := Rect2(stamp.position+Vector2(0,stamp.size.y),Vector2(stamp.size.x,height))
		var caption: String = {"DOUBLE_7":"DOUBLE 7","GOLD_TOKEN":"GOLD","SUNSET":"WILD","SUNSET_2X":"WILD x2","SUNSET_3X":"WILD x3"}.get(id,id)
		s.draw_rect(plate,Color("#661f23" if model==0 else "#120d1b"))
		s.surface_label_centered_plain(caption,plate,13,PAPER)
	draw(s,id,stamp,r,1.0-velocity*0.21)


func _octagon(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),
		b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut),a+Vector2(cut,0)])


func draw(s, id: String, target: Rect2, clip: Rect2, alpha := 1.0) -> void:
	if id.is_empty():
		return
	var size := Vector2.ONE * minf(target.size.x,target.size.y)
	var dest := Rect2(target.get_center() - size * 0.5, size)
	var drawn := dest.intersection(clip)
	if not drawn.has_area():
		return
	if not textures.has(id):
		textures[id] = _sprite(id)
	var uv := Rect2((drawn.position - dest.position) / size * SIZE, drawn.size / size * SIZE)
	s.draw_texture_rect_region(textures[id], drawn, uv, Color(Color.WHITE, alpha))


func _disc(img: Image, x: int, y: int, radius: int, c: Color) -> void:
	for dy in range(-radius, radius + 1):
		var width := floori(sqrt(radius*radius - dy*dy))
		img.fill_rect(Rect2i(x - width, y + dy, 2*width + 1, 1), c)


func _roundel(img: Image, x: int, y: int, radius: int, c: Color) -> void:
	_disc(img, x, y+2, radius, INK)
	_disc(img, x, y, radius, INK)
	_disc(img, x, y, radius-2, PAPER)
	_disc(img, x, y+1, radius-3, c.darkened(0.57))
	_disc(img, x, y-1, radius-4, c)
	_disc(img, x-3, y-4, radius-8, c.lightened(0.16))
	_disc(img, x-radius/3, y-radius/2, maxi(2,radius/6), Color.WHITE)


func _type(img: Image, word: String, y: int, h: int, color: Color, italic := false) -> void:
	var w := mini(h+1, 54 / (word.length()*6-1))
	var start := (SIZE-w*(word.length()*6-1))/2
	for layer in 4:
		for i in word.length():
			var glyph: Array = Metal.LETTERS.get(word[i], [])
			for j in glyph.size():
				var border := PAPER if w>=5 and color!=PAPER else INK
				var ink: Color = [INK, INK, border, color.lightened(0.35) if j < 3 else color][layer]
				for k in 5:
					if int(glyph[j]) & (16 >> k):
						var x := start + (i*6+k)*w + (3-j if italic else 0)
						var box := Rect2i(x, y+j*h+(3 if layer==0 else 0), w, h)
						img.fill_rect(box.grow([3,2,1,0][layer]),ink)


func _sprite(id: String) -> Texture2D:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var palette: Array = paints.get(id,[ICE,INK,GOLD])
	var primary: Color = palette[0]
	var secondary: Color = palette[1]
	var trim: Color = palette[2]
	if id in ANIMALS:
		var fur := Color("#bd7037") if id=="BUFFALO" else primary
		if id in ["WOLF","EAGLE"]:
			fur = secondary.lerp(fur,0.47)
		if model!=4:
			_disc(img,32,32,30,INK)
			_disc(img,32,31,29,GOLD)
			_disc(img,32,31,26,secondary.darkened(0.64))
		var colors := {"b":fur.darkened(0.48),"d":INK,"l":fur,"h":fur.lightened(0.56),"w":PAPER,"y":GOLD}
		for layer in 2:
			for y in 16:
				var row: String = ANIMALS[id][y]
				for x in 8:
					if row[x] == " ":
						continue
					for px in [x,15-x]:
						var tile := Rect2i(px*3+8,y*3+7,3,3)
						img.fill_rect(tile.grow(1-layer),INK if layer==0 else colors[row[x]])
	elif id in ["A","K","Q","J","10"]:
		var red := id in ["A","Q","10"]
		var ink := Color("#bd2529") if red else INK
		match model:
			3,4:
				img.fill_rect(Rect2i(8,2,48,60),INK)
				img.fill_rect(Rect2i(10,4,44,56),GOLD)
				img.fill_rect(Rect2i(11,5,42,54),PAPER)
				for i in 2:
					var p := Vector2i(17+29*i,11+41*i)
					for j in range(-4,5):
						var w := 4-absi(j)
						img.fill_rect(Rect2i(p.x-w,p.y+j,w*2+1,1),ink)
				_print_ink(img,id,ink)
			_:
				var enamel: Color = {"A":Color("#f5413b"),"K":Color("#3189ff"),"Q":Color("#ca3ee5"),"J":Color("#05b78e"),"10":Color("#b05d2c")}[id]
				_disc(img,32,32,30,GOLD)
				_disc(img,32,32,27,INK)
				_disc(img,32,32,25,enamel.darkened(0.36))
				for i in 10:
					var pos := Vector2(32,32)+Vector2.from_angle(i*TAU/10.0)*27
					_disc(img,roundi(pos.x),roundi(pos.y),2,PAPER)
				_type(img,id,15,5,PAPER)
	else:
		match id:
			"BLANK":
				img.fill_rect(Rect2i(19,30,26,4),Color(INK,0.31))
				img.fill_rect(Rect2i(19,30,26,1),Color(PAPER,0.29))
			"CHERRY":
				for i in 21:
					for x in [19+i,43-i/4]:
						img.fill_rect(Rect2i(x-3,29-i,7,10), INK)
						img.fill_rect(Rect2i(x-1,29-i,3,9), Color("#62cc36"))
				for i in 15:
					img.fill_rect(Rect2i(8+i*2,7+i/3,4,2+mini(i,14-i)*2), Color("#187635"))
					img.fill_rect(Rect2i(8+i*2,7+i/3,3,1+mini(i,14-i)), Color("#8eda2d"))
				_roundel(img,18,42,14,RED)
				_roundel(img,44,39,14,RED)
			"PINBALL","BALL":
				_roundel(img,32,30,27,primary if id=="PINBALL" else ICE)
				_disc(img,34,34,18,Color("#42618f"))
				_disc(img,39,40,10,Color("#85b5cb"))
				_disc(img,26,19,8,Color.WHITE)
				_disc(img,43,23,4,PAPER)
				if id=="PINBALL":
					_type(img,"PIN",23,4,primary)
			"BUMPER":
				_roundel(img,32,35,25,primary)
				_roundel(img,32,26,21,secondary)
				_disc(img,32,26,11,INK)
				_disc(img,32,26,8,primary)
			"SPINNER":
				for i in 4:
					var p := Vector2(32,31)+Vector2.from_angle(i*PI/2)*20
					_roundel(img,roundi(p.x),roundi(p.y),9,secondary if i%2 else primary)
				_roundel(img,32,31,15,trim)
			"BAR", "WILD", "DOUBLE":
				img.fill_rect(Rect2i(1,12,62,40),INK)
				img.fill_rect(Rect2i(3,14,58,34),primary)
				img.fill_rect(Rect2i(5,16,54,30),INK)
				_type(img,"2X" if id=="DOUBLE" else id,21,3,primary)
			"7","DOUBLE_7":
				_type(img,"7" if id=="7" else "77",6,7,RED if model==0 else GOLD,true)
			"GOLD_TOKEN","CASH":
				_roundel(img,32,30,28,primary)
				_disc(img,32,30,20,primary.darkened(0.62))
				_disc(img,32,30,18,primary.darkened(0.20))
				_type(img,"G" if id=="GOLD_TOKEN" else "C",16,4,secondary)
			"SUNSET","SUNSET_2X","SUNSET_3X":
				_roundel(img,32,30,27,primary)
				_disc(img,32,29,16,GOLD)
				for i in 4:
					img.fill_rect(Rect2i(9+i*2,30+i*5,46-i*4,3), Color("#cb2067"))
				_type(img,"WILD" if id=="SUNSET" else id.right(2),27,4,PAPER)
			_:
				_type(img,id,10,6,primary,true)
	if model==1:
		for y in range(2,SIZE,3):
			for x in SIZE:
				var c := img.get_pixel(x,y)
				img.set_pixel(x,y,c.darkened(0.43))
	elif model==2:
		_neon(img,trim)
	return ImageTexture.create_from_image(img)


func _print_ink(img: Image, word: String, ink: Color) -> void:
	var w := 3 if word=="10" else 5
	for i in word.length():
		var glyph: Array = Metal.LETTERS[word[i]]
		for j in 7:
			for k in 5:
				if int(glyph[j]) & (16 >> k):
					var x := (SIZE-w*(word.length()*6-1))/2 + (i*6+k)*w
					img.fill_rect(Rect2i(x,14+5*j,w,5),ink)


func _neon(img: Image, trim: Color) -> void:
	# Keep the original luminance for neighbours as we paint in place.
	# In RGBA8, -1 is always beyond the edge threshold for an opaque pixel.
	var light := PackedFloat64Array()
	light.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var c := img.get_pixel(x,y)
			light[y * SIZE + x] = c.get_luminance() if c.a >= 0.5 else -1.0
	for y in range(1, SIZE - 1):
		for x in range(1, SIZE - 1):
			var index := y * SIZE + x
			var center := light[index]
			if center < 0.0:
				continue
			var edge := absf(light[index - 1] - center) > 0.36 or absf(light[index + 1] - center) > 0.36 \
					or absf(light[index - SIZE] - center) > 0.36 or absf(light[index + SIZE] - center) > 0.36
			var c := img.get_pixel(x,y)
			if edge:
				img.set_pixel(x,y,trim.lightened(0.42) if c==INK else c.lightened(0.29))
			elif c!=INK:
				img.set_pixel(x,y,c.darkened(0.4))
