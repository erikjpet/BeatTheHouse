extends RefCounted
## Cabinet metalwork, backlit glass and mechanical keys. The play surface owns inputs.
## The metalwork is kept on the GPU, so read `clock` only inside s.live().

const DARK := Color("#090912")
const STEEL := Color("#718198")
const WHITE := Color("#f8ffff")
const GOLD := Color("#ffda66")
const RED := Color("#ff745e")

var main: Color
var second: Color
var rim: Color
var tint: Color
var theme: String
var clock: float
var marquee: Texture2D
var winning: bool
var alarm: bool
var lamps: Texture2D
var lamp_rows: Dictionary = {}
const BULB := 20
const LEVELS := 16

# Each cabinet marquee is rasterized once from its own lamp lettering.
const LETTERS := {
	"A":[14,17,17,31,17,17,17], "B":[30,17,17,30,17,17,30], "C":[15,16,16,16,16,16,15],
	"D":[30,17,17,17,17,17,30], "E":[31,16,16,30,16,16,31], "J":[7,2,2,2,2,18,12],
	"K":[17,18,20,24,20,18,17], "L":[16,16,16,16,16,16,31], "N":[17,25,25,21,19,19,17],
	"O":[14,17,17,17,17,17,14], "P":[30,17,17,30,16,16,16], "R":[30,17,17,30,20,18,17],
	"S":[15,16,16,14,1,1,30], "T":[31,4,4,4,4,4,4], "U":[17,17,17,17,17,17,14],
	"I":[31,4,4,4,4,4,31], "F":[31,16,16,30,16,16,16], "G":[15,16,16,23,17,17,15],
	"H":[17,17,17,31,17,17,17], "M":[17,27,21,21,17,17,17], "Q":[14,17,17,17,21,18,13],
	"V":[17,17,17,17,17,10,4], "W":[17,17,17,21,21,21,10], "X":[17,17,10,4,10,17,17],
	"Y":[17,17,10,4,4,4,4], "0":[14,17,19,21,25,17,14], "1":[4,12,4,4,4,4,14],
	"2":[14,17,1,2,4,8,31], "3":[30,1,1,14,1,1,30], "7":[31,17,2,4,8,8,8],
}


func _logo(title: String) -> Texture2D:
	var w := 4 if theme == "gold" else 5 if theme == "deuces" else 6
	var art := Image.create(title.length() * w * 6 + 18, 58, false, Image.FORMAT_RGBA8)
	for layer in 4:
		var border: int = [3, 2, 1, 0][layer]
		for i in title.length():
			var glyph: Array = LETTERS.get(title[i], [])
			var neon := main if i < title.find(" ") or theme == "gold" else second
			for y in glyph.size():
				var color := [neon.darkened(0.56), DARK, neon, neon.lightened(0.86 if y < 4 else 0.43)][layer] as Color
				for x in 5:
					if int(glyph[y]) & (16 >> x):
						var slant := 0 if theme == "gold" else (6 - y)
						var pos := Vector2i(5 + (i * 6 + x) * w + slant, 5 + y * 6 + (4 if layer == 0 else 0))
						art.fill_rect(Rect2i(pos, Vector2i(w, 6)).grow(border), color)
	return ImageTexture.create_from_image(art)


static func panel(s, r: Rect2, top: Color, bottom: Color) -> void:
	# A rectangular panel always has the same vertical blend on both edges.
	s.draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]), PackedVector2Array())


# One shared sprite sheet for the rail, marquee and alert lights. Keep the
# individual chase phases, but submit one textured quad per bulb.
# Stamp each disc a row at a time. Sample at pixel centers, including the
# half-pixel shift up and left for the small reflection.
static func _lamp_disc(radius: float, center: float) -> Array[Rect2i]:
	var spans: Array[Rect2i] = []
	for y in BULB:
		var dy := y + 0.5 - center
		if absf(dy) >= radius:
			continue
		var reach := sqrt(radius * radius - dy * dy)
		var left := ceili(center - reach - 0.5)
		var right := floori(center + reach - 0.5)
		spans.append(Rect2i(left, y, right - left + 1, 1))
	return spans


func _build_lamps() -> Texture2D:
	var palette := [main, second, GOLD, RED, Color("#81ffca")]
	lamp_rows.clear()
	var sheet := Image.create(BULB*LEVELS, BULB*palette.size(), false, Image.FORMAT_RGBA8)
	var mid := BULB * 0.5
	var discs := [_lamp_disc(9.5, mid), _lamp_disc(6.5, mid), _lamp_disc(5.5, mid),
		_lamp_disc(4.1, mid), _lamp_disc(2.3, mid - 0.5)]
	for row in palette.size():
		var ink: Color = palette[row]
		lamp_rows[ink] = row*BULB
		for level in LEVELS:
			var power := float(level)/(LEVELS-1)
			var core := ink.darkened(0.72*(1.0-power))
			var shades := [Color(ink,power*0.08), Color(ink,power*0.23),
				DARK.lerp(ink,0.25*power), core, core.lerp(WHITE,smoothstep(0.35,1.0,power))]
			var origin := Vector2i(level*BULB,row*BULB)
			for i in discs.size():
				var shade: Color = shades[i]
				for span: Rect2i in discs[i]:
					sheet.fill_rect(Rect2i(origin + span.position, span.size), shade)
	return ImageTexture.create_from_image(sheet)


func lamp(s, p: Vector2, radius: float, c: Color, power: float) -> void:
	var size := Vector2.ONE*radius*5
	var src := Rect2(roundi(power*(LEVELS-1))*BULB,lamp_rows[c],BULB,BULB)
	s.draw_texture_rect_region(lamps,Rect2(p-size*0.5,size),src)


func key(s, rect: Rect2, title: String, subtitle: String, action: String, index: int, color: Color, enabled: bool, lit := false) -> void:
	var interactive := enabled and not action.is_empty()
	var hover: bool = interactive and s.surface_region_hovered(action,index)
	var c := color.lightened(0.25) if hover else color
	var face := rect.grow(-4)
	face.size.y -= 5
	if hover:
		face.position.y += 2
	if interactive:
		s.surface_add_exact_hit(rect,action,index)
	if enabled and (lit or hover):
		s.live(func() -> void:
			s.draw_rect(rect.grow(3), Color(c,0.21 + 0.09*sin(clock*5))))
	s.draw_rect(rect,DARK)
	s.draw_rect(rect.grow(-2),rim.darkened(0.52))
	s.draw_rect(rect.grow(-3), c.darkened(0.61) if enabled else Color("#191928"))
	panel(s,face,c.lightened(0.34) if enabled else Color("#535769"),c.darkened(0.12) if enabled else Color("#303242"))
	s.draw_rect(Rect2(face.position+Vector2(2,1),Vector2(face.size.x-4,2)),Color(WHITE,0.53 if enabled else 0.13))
	s.draw_rect(Rect2(face.position+Vector2(3,face.size.y-3),Vector2(face.size.x-6,2)),Color(DARK,0.28))
	var ink := DARK if enabled else Color("#a3acbc")
	if subtitle.is_empty():
		s.surface_label_centered_plain(title,face.grow(-3),21 if lit else 16,ink)
	else:
		s.surface_label_centered_plain(title,Rect2(face.position+Vector2(3,2),Vector2(face.size.x-6,23)),16,ink)
		s.surface_label_centered_plain(subtitle,Rect2(face.position+Vector2(3,24),Vector2(face.size.x-6,16)),11,ink)
