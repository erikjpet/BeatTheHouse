extends BaseButton

# Printed ticket tabs, stitched felt actions and brass tools on the cashier’s counter.
const Serif := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
const GOLD := Color("#dfb875")
const CREAM := Color("#fff0cf")
var caption := ""
var finish := "cloth"
var dye := Color("#284e49")
var selected := false


func setup(label: String, material: String, color: Color) -> void:
	caption = label
	accessibility_name = label
	finish = material
	dye = color
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var hot := is_hovered() and not disabled
	var down := is_pressed() or selected
	var y := 2.0 if down else 0.0
	var r := Rect2(Vector2(1,y+1),size-Vector2(3,5))
	if r.size.x < 2 or r.size.y < 2: return
	var color := dye.lightened(0.12 if hot else 0.0)
	var ink := CREAM
	if finish == "paper" or (finish == "index" and selected):
		color = Color("#fff0cc") if hot else Color("#eed6a6")
		ink = Color("#492f33")
	if disabled:
		color = color.darkened(0.28)
		ink = ink.lerp(color,0.38)
	draw_rect(Rect2(r.position+Vector2(2,3),r.size),Color("#201d1c"))
	var cut := 5.0
	var p := r.position
	var e := r.end
	var shape := PackedVector2Array([p+Vector2(cut,0),Vector2(e.x-cut,p.y),Vector2(e.x,p.y+cut),e,e-Vector2(r.size.x,0),p+Vector2(0,cut)])
	draw_colored_polygon(shape,color)
	draw_rect(r.grow(-3),Color(GOLD,0.65),false,1.0)
	if finish == "cloth":
		for x in [r.position.x+9,r.end.x-9]:
			draw_circle(Vector2(x,r.get_center().y),2,GOLD)
	elif finish == "index":
		draw_rect(Rect2(r.position.x+4,r.end.y-4,r.size.x-8,3),dye.lightened(0.35))
	var font := Serif if finish == "cloth" or finish == "index" else ThemeDB.fallback_font
	var points := 17 if finish in ["cloth","index"] else 15
	while points>10 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>r.size.x-16: points-=1
	var base := r.get_center().y+(font.get_ascent(points)-font.get_descent(points))*0.5
	draw_string(font,Vector2(r.position.x,base),caption,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,points,ink)
	if has_focus() and get_viewport().gui_get_focus_owner()==self:
		draw_rect(r.grow(-1),CREAM,false,2)
