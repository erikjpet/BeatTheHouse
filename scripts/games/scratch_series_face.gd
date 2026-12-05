extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Regions := preload("res://scripts/games/scratch_ticket_region_model.gd")

# Print directly into the measured ticket frame so pockets, hand cards and the mat share one face.
static func draw(surface: CanvasItem, id: String, rect: Rect2) -> void:
	var design: Dictionary = Series.PRINTS[id]
	var ink := Color(design.ink)
	var paper := Color(design.paper)
	var accent := Color(design.accent)
	var h := rect.size.y
	var w := rect.size.x
	surface.draw_rect(rect,ink)
	surface.draw_rect(rect.grow(-h*0.024),accent,false,maxf(0.5,h*0.009))
	# Offset fine-line borders, guilloche and corner stamps are printed below the play fields.
	var fine := ink.lerp(accent,0.27)
	for i in 5:
		var bottom := rect.position+rect.size*Vector2(0.025,0.80+i*0.033)
		var line := PackedVector2Array()
		for j in 31:
			var t := j/30.0
			line.append(bottom+Vector2(w*0.95*t,h*0.018*sin(t*TAU*3.0+i*0.65)))
		surface.draw_polyline(line,fine,maxf(0.6,h*0.004))
	var stock := Rect2(rect.position+rect.size*Vector2(0.045,0.143),rect.size*Vector2(0.91,0.18))
	surface.draw_rect(stock,ink.lerp(accent,0.12))
	for side: float in [0.0,1.0]:
		var corner := rect.position+rect.size*Vector2(0.075+0.85*side,0.25)
		var r := minf(w,h)*0.043
		surface.draw_arc(corner,r,0,TAU,12,accent,maxf(0.6,r*0.12),true)
		surface.draw_circle(corner,r*0.48,paper)
	var stripe := Rect2(rect.position + rect.size*Vector2(0.045,0.075),rect.size*Vector2(0.91,0.055))
	match id:
		"mile_marker":
			surface.draw_dashed_line(stripe.position,stripe.position+Vector2(stripe.size.x,0),paper,h*0.014,w*0.06)
		"pit_stop_gold":
			for i in 20:
				var cell := Vector2(stripe.size.x/10.0,stripe.size.y/2.0)
				surface.draw_rect(Rect2(stripe.position+cell*Vector2(i%10,i/10),cell),paper if (i%10+i/10)%2==0 else ink)
		"neon_sevens":
			for i in 3:
				var y := stripe.position.y+i*h*0.022
				surface.draw_line(Vector2(stripe.position.x,y),Vector2(stripe.end.x,y),accent.lightened(0.15*i),h*0.01)
		"last_call":
			for i in 12:
				var center := stripe.position+Vector2((i+0.5)*stripe.size.x/12.0,stripe.size.y*0.5)
				surface.draw_circle(center,stripe.size.y*0.31,paper if i%2==0 else accent)
		"double_feature":
			surface.draw_rect(stripe,accent)
			for i in 18:
				surface.draw_rect(Rect2(stripe.position+stripe.size*Vector2((i+0.2)/18.0,0.18),stripe.size*Vector2(0.027,0.64)),ink)
	var wide: bool = design.layout == "two_fer"
	_line(surface,rect,design.name.to_upper(),0.36 if wide else 0.26,0.185 if wide else 0.115,paper)
	var face := int(Series.definition(id).price)
	_line(surface,rect,"$%d     /     %s" % [face,"HIGHWAY ISSUE" if id in ["mile_marker","pit_stop_gold"] else "NIGHT ISSUE" if id in ["neon_sevens","last_call"] else "SUNDAY MATINEE"],0.97,0.034,accent)
	var caption := "MATCH A PAIR" if wide else "WINNING NOS.     /     YOUR NUMBERS" if design.layout=="lucky_7s" else "COMPLETE A LINE     /     BONUS"
	_line(surface,rect,caption,0.465 if wide else 0.382,0.065 if wide else 0.043,accent)
	for spot: Dictionary in Regions.layout_template(id):
		var target := Regions.rect_for(spot,rect)
		surface.draw_rect(target.grow(h*0.017),fine)
		surface.draw_rect(target.grow(h*0.009),accent)
		surface.draw_rect(target,paper)
	var footer := "CLOVER $2   /   BELL $4   /   STAR $10   /   2FER $50" if wide else "BONUS 7 WINS $50" if design.layout=="lucky_7s" else "CHECK EVERY LINE AND THE BONUS"
	_line(surface,rect,footer,0.909,0.065 if wide else 0.04,paper)


static func _line(surface: CanvasItem, rect: Rect2, words: String, baseline: float, scale: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var px := maxi(1,roundi(rect.size.y*scale))
	var available := rect.size.x*0.88
	var width := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if width > available: px = maxi(1,floori(px*available/width))
	surface.draw_string(font,rect.position+rect.size*Vector2(0.04,baseline),words,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x*0.92,px,color)
