extends RefCounted

const Kit := preload("res://scripts/ui/game_props/game_prop_kit.gd")
const Cabinet := preload("res://scripts/games/claw_cabinet_geometry.gd")
const Variants := preload("res://scripts/games/claw_variants.gd")
const CabinetSkin := preload("res://scripts/games/claw_cabinet_skin.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")

# A room-scale pixel drawing. The base and shadow use the original fixture bounds.
const DESIGN := Vector2(54, 68)
const INK := Color("#151622")
const CHROME := Color("#bdc9be")
const TITLES := {Variants.LAST_STOP:"LAST STOP", Variants.ORBIT:"LUCKY ORBIT", Variants.COUNT:"COUNT ROOM"}

static func draw(c: CanvasItem, space: Rect2, object: Dictionary, selected: bool, disabled: bool, time: float) -> void:
	var height := minf(space.size.y, space.size.x * 1.18)
	var size := Vector2(height * 0.84, height)
	var bounds := Rect2(Vector2(space.get_center().x - size.x / 2, space.end.y - height).round(), size)
	var t := Transform2D(0, size / DESIGN, 0, bounds.position)
	var visual: Dictionary = object.get("visual_state", {})
	var kind := str(visual.get("variant", Variants.LAST_STOP))
	var skin := CabinetSkin.palette(kind)
	Kit.draw_base_shadow(c, bounds, skin.shadow)
	_shell(c, t, skin)
	_glass(c, t, kind, skin, visual)
	_stock(c, t, visual, time)
	_gantry(c, t, time + Kit.phase(object))
	_front(c, t, kind, skin, time)
	Kit.draw_state(c, bounds, selected, disabled)


static func _box(c: CanvasItem, t: Transform2D, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(t * Rect2(x, y, w, h), color)


static func _line(c: CanvasItem, t: Transform2D, points: PackedVector2Array, color: Color, width := 1.0) -> void:
	c.draw_polyline(t * points, color, maxf(0.8, width * t.x.length()))


static func _shell(c: CanvasItem, t: Transform2D, skin: Dictionary) -> void:
	for x in [5, 41]:
		_box(c, t, x, 63, 6, 4, INK)
	_box(c, t, 2, 5, 46, 60, INK)
	_box(c, t, 3, 6, 44, 57, skin.enamel)
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(48,5),Vector2(53,1),Vector2(53,58),Vector2(48,65)]), skin.shadow)
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(2,5),Vector2(7,1),Vector2(53,1),Vector2(48,5)]), skin.metal)
	_line(c, t, [Vector2(7,1),Vector2(53,1),Vector2(53,58)], INK)
	_line(c, t, [Vector2(6,4),Vector2(10,2),Vector2(48,2)], skin.light)
	# Side window, above the kicked-out edge of the physical control deck.
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(49,13),Vector2(52,10),Vector2(52,43),Vector2(49,47)]), Color("#3d5964"))
	_line(c, t, [Vector2(51,16),Vector2(51,31)], Color("#79a5a6"))
	for y in [53,56,59]:
		_line(c, t, [Vector2(49,y),Vector2(52,y-3)], INK)


static func _glass(c: CanvasItem, t: Transform2D, kind: String, skin: Dictionary, visual: Dictionary) -> void:
	_box(c, t, 4, 11, 43, 38, INK)
	_box(c, t, 5, 12, 41, 35, Color("#253749"))
	var floor_color := Color("#786773")
	if kind == Variants.ORBIT:
		_box(c, t, 8, 13, 38, 25, Color("#20233d"))
		for p in [Vector2(12,20),Vector2(18,15),Vector2(29,23),Vector2(42,16),Vector2(23,30)]:
			_box(c, t, p.x, p.y, 1, 1, CHROME)
		var planet := t * Transform2D(-0.22, Vector2(36,24))
		CabinetSkin.oval(c, planet, Vector2.ZERO, Vector2(4.4,4), Color("#cb9187"))
		_line(c, planet, [Vector2(-3,-1),Vector2(3,-1)], Color("#f4bd91"))
		c.draw_polyline(CabinetSkin.ellipse(planet, Vector2.ZERO, Vector2(7,1.6), 0, TAU, 18), Color("#edc892"), maxf(1,t.x.length()))
		floor_color = Color("#4b4d72")
	elif kind == Variants.COUNT:
		_box(c, t, 8, 13, 38, 25, Color("#244039"))
		# Keep the rim and fixed bottom ball readable at this scale.
		var center := Vector2(29,24)
		CabinetSkin.oval(c, t, center, Vector2(14,10), skin.metal)
		# Group the wheel into legible sectors while keeping the rolled color under the ball.
		var sector := TAU / 18
		var phase := PI/2 - (int(visual.get("wheel_pocket",0)) + 0.5)*sector
		for i in 18:
			var points := CabinetSkin.ellipse(t, center, Vector2(12,8.5), phase+i*sector, phase+(i+1)*sector, 3)
			points.append(t * center)
			c.draw_colored_polygon(points, Color("#b34f4e") if i%2 == 0 else INK)
		CabinetSkin.oval(c, t, center, Vector2(8,5.5), Color("#8c6247"))
		_line(c, t, [center-Vector2(4,0),center+Vector2(4,0)], skin.light)
		_box(c, t, center.x-1, center.y-3, 2, 5, skin.metal)
		_box(c, t, center.x-1, center.y+7, 2, 2, Color("#fff2ce"))
		floor_color = Color("#3c6859")
	else:
		_box(c, t, 8, 23, 38, 13, Color("#83515c"))
		c.draw_circle(t * Vector2(36,25), 4*t.x.length(), Color("#f0b16c"))
		_box(c, t, 31, 26, 10, 1, Color("#ad6970"))
		c.draw_colored_polygon(t * PackedVector2Array([Vector2(8,31),Vector2(17,26),Vector2(24,30),Vector2(31,27),Vector2(40,30),Vector2(46,28),Vector2(46,37),Vector2(8,37)]), Color("#36374c"))
	var bed := PackedVector2Array([Vector2(5,47),Vector2(11,34),Vector2(46,34),Vector2(46,47)])
	c.draw_colored_polygon(t * bed, floor_color)
	_line(c, t, [Vector2(5,47),Vector2(11,34),Vector2(46,34)], skin.metal)
	if kind == Variants.ORBIT:
		var hub := _bed_point(Variants.CENTER)
		for radius in Variants.RING_RADII:
			var points := PackedVector2Array()
			for step in 25:
				points.append(t * _bed_point(Variants.orbit_point(TAU*step/24, radius)))
			c.draw_polyline(points, Color("#a3a7bf"), maxf(0.7,t.x.length()*0.55))
		c.draw_circle(t * hub, 2.6*t.x.length(), Color("#ffc661"))
		_box(c, t, hub.x-1, hub.y-1, 1.5, 1.5, Color("#fff0a7"))
	var right_open := kind == Variants.COUNT and int(visual.get("wheel_pocket",0)) % 2 == 1
	var mouth := Vector2(5,3) * Cabinet.PRIZE_ENLARGEMENT
	_box(c, t, 6, 47-mouth.y, mouth.x, mouth.y, skin.metal if right_open else INK)
	if kind == Variants.COUNT:
		_box(c, t, 46-mouth.x, 47-mouth.y, mouth.x, mouth.y, INK if right_open else skin.metal)


# The back row is higher, narrower and offset into the right-hand side of the case.
static func _bed_point(cell: Vector2) -> Vector2:
	var depth := clampf(cell.y / 5.7, 0, 1)
	return Vector2(lerpf(12,7,depth) + cell.x*lerpf(2.9,3.4,depth), 34.2 + depth*11.7)


static func _stock(c: CanvasItem, t: Transform2D, visual: Dictionary, time: float) -> void:
	for parcel: Dictionary in visual.get("prizes", []):
		var cell := Vector2(parcel.x, parcel.y)
		if parcel.has("orbit"):
			var angle := float(parcel.orbit) + float(visual.orbit_phase) + time*Variants.WHEEL_SPEED
			cell = Variants.orbit_point(angle, parcel.radius, visual.get("legacy_orbit",false))
		var item := Prizes.entry(parcel.item)
		var sprite: Texture2D = item.texture
		var ink: Rect2 = item.ink
		var size := ink.size / maxf(ink.size.x,ink.size.y) * lerpf(4.1,5.6,clampf(cell.y/5.7,0,1)) * Cabinet.PRIZE_ENLARGEMENT
		var base := _bed_point(cell)
		_box(c, t, base.x-size.x*0.45, base.y-0.5, size.x, 1, Color("#30323d"))
		c.draw_texture_rect_region(sprite, t * Rect2(base-Vector2(size.x/2,size.y),size), ink)


static func _gantry(c: CanvasItem, t: Transform2D, time: float) -> void:
	_line(c, t, [Vector2(6,15),Vector2(45,15)], Color("#6f838c"))
	var x := 23.0 + 8.0*sin(time*0.65)
	_box(c, t, x-3, 13.5, 6, 3, INK)
	_box(c, t, x-2, 14, 4, 1.5, CHROME)
	_box(c, t, x-0.6, 16.5, 1.2, 5.5, Color("#e5c698"))
	var head := t * Transform2D(0, Vector2.ONE*Cabinet.CLAW_SCALE, 0, Vector2(x,21))
	_box(c, head, -2, 0, 4, 3, Color("#d2a36c"))
	for side in [-1,1]:
		var arm := PackedVector2Array([Vector2(side,2),Vector2(side*4.6,5),Vector2(side*3.2,8)])
		_line(c, head, arm, INK, 2.4)
		_line(c, head, arm, CHROME, 1.1)


static func _front(c: CanvasItem, t: Transform2D, kind: String, skin: Dictionary, time: float) -> void:
	for x in [3,46]:
		_box(c, t, x, 12, 1, 36, skin.metal)
		_box(c, t, x, 13, 1, 12, CHROME)
	_line(c, t, [Vector2(6,21),Vector2(9,16)], Color("#819aa180"))
	_box(c, t, 2, 5, 46, 8, INK)
	_box(c, t, 3, 5, 44, 7, skin.sign)
	for x in [4,44]:
		var light: Color = skin.light if sin(time*2+x) > -0.3 else skin.metal
		_box(c, t, x, 7, 2, 3, light)
	var font := ThemeDB.fallback_font
	var title := str(TITLES.get(kind, "LAST STOP"))
	var width := 36*t.x.length()
	var font_size := maxi(1, roundi(t.y.length()*6.3))
	while font_size > 1 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	c.draw_string(font, t * Vector2(7,10.8), title, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, skin.light)
	# The shelf projects forward of the glass. The coin slot and return sit below it.
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(4,48),Vector2(47,48),Vector2(46,53),Vector2(1,53)]), skin.metal)
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(5,48),Vector2(46,48),Vector2(45,52),Vector2(2,52)]), skin.sign.lightened(0.18))
	_box(c, t, 1, 53, 45, 2, INK)
	_box(c, t, 4, 53, 38, 0.8, CHROME)
	_box(c, t, 7, 50, 7, 2, INK)
	_box(c, t, 10, 47, 1.5, 4, CHROME)
	c.draw_circle(t * Vector2(10.5,46.6), 2.6*t.x.length(), INK)
	c.draw_circle(t * Vector2(10.5,46.2), 2*t.x.length(), skin.cap)
	_box(c, t, 9.5, 45, 1.3, 1, skin.light)
	_box(c, t, 29, 49, 5, 2, INK)
	_box(c, t, 30, 50, 2, 0.7, skin.light)
	_box(c, t, 37, 49, 6, 2.5, INK)
	_box(c, t, 38, 48.5, 4, 2, skin.cap)
	_box(c, t, 38, 48.5, 3, 0.7, skin.light)
	_box(c, t, 7, 57, 4, 5, skin.metal)
	_box(c, t, 8, 58, 1.2, 3, INK)
	_box(c, t, 16, 56, 19, 6, skin.shadow)
	_box(c, t, 17, 57, 17, 4, INK)
	_box(c, t, 18, 57, 15, 1, CHROME.darkened(0.25))
	_box(c, t, 4, 63, 42, 1, skin.metal)
