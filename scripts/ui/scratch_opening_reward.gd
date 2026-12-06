extends Button

const Art := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const PAPER := Color("#eadcc2")
const INK := Color("#2e302e")
const MUTED := Color("#515746")
var print_data: Dictionary
var gear_texture: Texture2D
var accent: Color
var number: int


func setup(data: Dictionary, ink: Color, index: int) -> void:
	print_data = data
	gear_texture = data.get("icon")
	if gear_texture: texture_filter = TEXTURE_FILTER_NEAREST
	accent = ink
	number = index + 1
	flat = true
	for state in ["normal","focus","hover","pressed","disabled","hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	accessibility_name = "%s, %s" % [data.title,data.detail]
	tooltip_text = accessibility_name
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func featured() -> bool:
	return print_data.get("foil",false) or print_data.get("misprint",false) or print_data.has("icon")


func face(canvas: Control, area: Rect2) -> Rect2:
	if not print_data.has("icon"):
		var art := Art.draw(canvas,print_data,area,false)
		if print_data.get("box",false) and print_data.get("foil",false) and art.size.x>=32:
			var band := Rect2(art.position+art.size*Vector2(-0.025,0.64),art.size*Vector2(1.05,0.14))
			canvas.draw_rect(Rect2(band.position+Vector2(0,2),band.size),Color("#483622"))
			canvas.draw_rect(band,Color("#e5c879"))
			canvas.draw_line(band.position,Vector2(band.end.x,band.position.y),Color("#fff1aa"),1)
			var font_size := clampi(floori(band.size.x/7.5),7,17)
			var font := canvas.get_theme_default_font()
			var y := band.get_center().y+(font.get_ascent(font_size)-font.get_descent(font_size))*0.5
			canvas.draw_string(font,Vector2(band.position.x,y),"FOIL INSIDE",HORIZONTAL_ALIGNMENT_CENTER,band.size.x,font_size,INK)
		return art
	var mount := Art.Regions.art_frame(area,Vector2.ONE)
	canvas.draw_rect(mount,Color("#232e2b"))
	canvas.draw_rect(mount.grow(-2),VisualStyle.rarity_outline_color(print_data.tier),false,2)
	if gear_texture:
		canvas.draw_texture_rect(gear_texture,Art.Regions.art_frame(mount.grow(-9),gear_texture.get_size()),false)
	else:
		canvas.draw_string(ThemeDB.fallback_font,mount.position+Vector2(0,mount.size.y*0.59),print_data.title.left(1),HORIZONTAL_ALIGNMENT_CENTER,mount.size.x,28,PAPER)
	return mount


static func stub(canvas: CanvasItem, rect: Rect2, stripe: Color) -> void:
	canvas.draw_rect(Rect2(rect.position+Vector2(2,4),rect.size),Color(0.02,0.06,0.05,0.55))
	canvas.draw_rect(rect,PAPER)
	canvas.draw_rect(Rect2(rect.position,Vector2(4,rect.size.y)),stripe)
	var y := rect.position.y+8
	while y < rect.end.y-2:
		canvas.draw_circle(Vector2(rect.end.x,y),2.2,Color("#27463c"))
		y += 10


func _draw() -> void:
	var paper := Rect2(Vector2(4,3),size-Vector2(9,10))
	stub(self,paper,accent.darkened(0.28))
	var font := get_theme_default_font()
	draw_string(font,paper.position+Vector2(10,17),"%02d" % number,HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
	var label_height := minf(85,paper.size.y*0.48)
	var divide := paper.end.y-label_height
	var art := Rect2(paper.position+Vector2(13,23),Vector2(paper.size.x-26,maxf(12,divide-paper.position.y-29)))
	face(self,art)
	draw_dashed_line(Vector2(paper.position.x+9,divide),Vector2(paper.end.x-9,divide),Color("#ada389"),1,4)
	draw_multiline_string(font,Vector2(paper.position.x+8,divide+20),print_data.title,HORIZONTAL_ALIGNMENT_CENTER,paper.size.x-16,16,2,INK)
	draw_multiline_string(font,Vector2(paper.position.x+8,divide+minf(58,label_height-18)),print_data.detail,HORIZONTAL_ALIGNMENT_CENTER,paper.size.x-16,13,2,MUTED)
	if is_hovered() or has_focus():
		VisualStyle.draw_focus_corners(self,paper.grow(2),Color("#ffda87"),1.0,true)
