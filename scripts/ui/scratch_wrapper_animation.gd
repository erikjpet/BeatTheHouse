extends RefCounted

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
const PEEL_END := 0.35
const Carton := ItemArt.Carton

# The inspection slip, working seal and emerging contents share this tabletop.
static func board_rect(extent: Vector2, rect: Rect2) -> Rect2:
	var design := Vector2(VisualStyle.GAME_BOARD_SIZE)
	var scale := minf(extent.x/design.x,extent.y/design.y)
	return Rect2((extent-design*scale)*0.5+rect.position*scale,rect.size*scale)


static func frame_for(extent: Vector2, style: ItemArt.Styles.Profile) -> Rect2:
	var bounds := Rect2(324,43,526,344)
	if style.seam == "booster":
		# Leave room above the printed carton for its raised lid.
		bounds.position.y += 96
		bounds.size.y -= 96
	# All inspected containers share a camera scale. A pack lies inside the
	# carton at its normal width and two sit side by side in the sleeve.
	var dimensions: Vector2 = ItemArt.package_size(style) * (340.0 / ItemArt.PACKAGE_LENGTH.booster)
	return board_rect(extent,Rect2(bounds.get_center()-dimensions*0.5,dimensions))


static func sleeve_offset(open: float, side: int) -> Vector2:
	return Vector2(side*1.025*open,-side*0.148*open+0.06*smoothstep(0.78,1.0,open))

static func _stack_offset(open: float, side: int) -> Vector2:
	return Vector2(-side*0.33*open,side*0.063*open)

static func grip_uv(product: String, open: float, side: int) -> Vector2:
	if product=="bundle": return Vector2(0.50,0.62)+sleeve_offset(open,side)+_stack_offset(open,side)
	if open<PEEL_END: return Carton.tab_grip(open/PEEL_END)
	return Carton.lid_grip((open-PEEL_END)/(1.0-PEEL_END))

static func lifted_to(start: float, drag_y: float) -> float:
	# Invert the projected arc so the rim follows the finger even as the lid
	# goes edge-on. Regripping resumes from the current angle.
	var travel := grip_uv("booster",PEEL_END,0).y-grip_uv("booster",1.0,0).y
	var target_y := grip_uv("booster",start,0).y+drag_y*travel/0.50
	var low := start
	var high := 1.0
	if target_y<=grip_uv("booster",1.0,0).y+0.008: return high
	if drag_y>=0.0: return low
	for i in 10:
		var mid := (low+high)*0.5
		if grip_uv("booster",mid,0).y>target_y: low = mid
		else: high = mid
	return (high+low)*0.5

static func can_grip(product: String, open: float, side: int, point: Vector2, frame: Rect2) -> bool:
	var uv := (point-frame.position)/frame.size
	var grip := grip_uv(product,open,side)
	match product:
		"bundle":
			var local := uv-grip
			return absf(local.x-local.y*0.085)<0.19 and absf(local.y)<0.29
		"booster":
			if open<PEEL_END:
				return (frame.size*(uv-grip)).length()<=maxf(16.0,frame.size.x*0.078)
			var lift := (open-PEEL_END)/(1.0-PEEL_END)
			var a := frame.position+Carton.lid_grip(lift,0.0)*frame.size
			var b := frame.position+Carton.lid_grip(lift,1.0)*frame.size
			return point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))<=maxf(18,frame.size.y*0.12)
	return false

# The black paper sleeve and the two sealed inner packets are separately printed.
static func _bundle(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, side: int, remaining: int, ink: Color, still: bool) -> void:
	frame.position += frame.size*_stack_offset(open,side)
	var sleeve := frame
	sleeve.position += frame.size*sleeve_offset(open,side)
	var capacity := int(ItemArt.Styles.Paper.PRODUCTS.bundle.packs)
	var printed := item.merged({"inner_pack":true},true)
	for i in range(maxi(0,capacity-remaining),capacity):
		var packet := Rect2(frame.position+frame.size*Vector2((17.0+307.0*i)/640.0,3.0/567.0),frame.size*Vector2(300.0/640.0,554.0/567.0))
		ItemArt.contact_shadow(c,packet,ItemArt.INNER_PACK,ink.a)
		c.draw_texture_rect(ItemArt.INNER_PACK,packet,false,ink)
		ItemArt.Print.stamp(c,"pack",printed,packet,ink.a)
	ItemArt.contact_shadow(c,sleeve,style.removable_artwork,ink.a)
	c.draw_texture_rect(style.removable_artwork,sleeve,false,ink)
	ItemArt.Print.stamp(c,"bundle",item,sleeve,ink.a)
	ItemArt.Finish.wrapper(c,item,style,sleeve,still,ink.a)

static func draw(canvas: Control, style: ItemArt.Styles.Profile, frame: Rect2, open: float, retreat: float, item: Dictionary, count: int, still: bool, side: int, quality: int) -> void:
	if retreat>=1: return
	var ink := Color(ItemArt.Series.tint(item),1.0-retreat)
	frame.position.y += frame.size.y*0.38*retreat
	if style.seam=="booster":
		var peel := minf(1,open/PEEL_END)
		var lift := maxf(0,(open-PEEL_END)/(1.0-PEEL_END))
		Carton.draw(canvas,frame,style,item,ink,peel,lift,count,ItemArt.INNER_PACK)
		if lift>0.0 and lift<1.0:
			var left := Carton.project(0,Carton.DEPTH,Carton.RIM)
			var right := Carton.project(1,Carton.DEPTH,Carton.RIM)
			canvas.draw_line(frame.position+left*frame.size,frame.position+right*frame.size,Color(Tear.GLOW[mini(quality,2)],ink.a*0.42*sin(PI*lift)),maxf(0.6,frame.size.x*0.003),true)
	elif open<=0:
		ItemArt.contact_shadow(canvas,frame,style.artwork,ink.a)
		canvas.draw_texture_rect(style.artwork,frame,false,ink)
		ItemArt.Print.stamp(canvas,style.seam,item,frame,ink.a)
		ItemArt.Finish.wrapper(canvas,item,style,frame,still,ink.a)
	elif style.seam=="bundle": _bundle(canvas,frame,style,item,open,side,count,ink,still)
