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


# Bounds are in units of the closed wrapper. The seal and its hit targets
# use the same projection as the wrapper that continues into the reveal.
static func motion_bounds(seam: String, fraction: float, side: int) -> Rect2:
	var closed := Rect2(Vector2.ZERO,Vector2.ONE)
	if seam=="booster":
		var rise := 0.40*smoothstep(PEEL_END,1.0,fraction)
		return Rect2(0,-rise,1,1+rise)
	if seam=="bundle":
		var stack := Rect2(stack_offset(fraction,side),Vector2.ONE)
		var sleeve := Rect2(stack.position+sleeve_offset(fraction,side),Vector2.ONE)
		var bounds := stack.merge(sleeve)
		for i in 2:
			var pack := ItemArt.bundle_slot(i,fraction,side)
			bounds = bounds.merge(Rect2(stack.position+pack.position,pack.size))
		return bounds
	return closed


static func fit_frame(area: Rect2, style: ItemArt.Styles.Profile, bounds: Rect2) -> Rect2:
	var stock := ItemArt.package_size(style)
	var span := stock*bounds.size
	var zoom := maxf(0.0,minf(area.size.x/span.x,area.size.y/span.y))
	var fitted := stock*zoom
	return Rect2(area.get_center()-bounds.get_center()*fitted,fitted)


static func frame_for(extent: Vector2, style: ItemArt.Styles.Profile, fraction := 0.0) -> Rect2:
	var area := Rect2(extent*0.05,extent*0.90)
	var bounds := motion_bounds(style.seam,fraction,0)
	if style.seam=="bundle":
		# Either end can be pulled. Keep the camera steady under the finger.
		bounds = motion_bounds("bundle",1.0,-1).merge(motion_bounds("bundle",1.0,1))
	return fit_frame(area,style,bounds)


static func sleeve_offset(open: float, side: int) -> Vector2:
	# A tight sleeve gives a little at first, then slips clear of the foil.
	var slide := open-0.075*sin(PI*open*2.0)*(1.0-open)
	return Vector2(side*1.025*slide,-side*0.148*open+0.06*smoothstep(0.78,1.0,open))

static func stack_offset(open: float, side: int) -> Vector2:
	return Vector2(-side*0.33*open,side*0.063*open)

static func grip_uv(product: String, open: float, side: int) -> Vector2:
	if product=="bundle": return Vector2(0.50,0.62)+sleeve_offset(open,side)+stack_offset(open,side)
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
			return absf(local.x-local.y*0.085)<0.46 and local.y> -0.27 and local.y<0.36
		"booster":
			if open<PEEL_END:
				return (frame.size*(uv-grip)).length()<=maxf(16.0,frame.size.x*0.078)
			var lift := (open-PEEL_END)/(1.0-PEEL_END)
			var a := frame.position+Carton.lid_grip(lift,0.0)*frame.size
			var b := frame.position+Carton.lid_grip(lift,1.0)*frame.size
			return point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))<=maxf(18,frame.size.y*0.12)
	return false

# The black paper sleeve and the two sealed inner packets are separately printed.
static func _bundle(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, side: int, remaining: int, ink: Color, still: bool, envelope_inside: bool) -> void:
	frame.position += frame.size*stack_offset(open,side)
	var sleeve := frame
	sleeve.position += frame.size*sleeve_offset(open,side)
	ItemArt.draw_bundle(c,style,item,frame,sleeve,remaining,ink,still,open,side,envelope_inside)

static func draw(canvas: Control, style: ItemArt.Styles.Profile, frame: Rect2, open: float, retreat: float, item: Dictionary, count: int, still: bool, side: int, quality: int, envelope_inside := true) -> void:
	if retreat>=1: return
	var plates := ItemArt.STOCK.print_for(item)
	var ink := Color(plates.ink,1.0-retreat)
	frame.position.y += frame.size.y*0.38*retreat
	if style.seam=="booster":
		var peel := minf(1,open/PEEL_END)
		var lift := maxf(0,(open-PEEL_END)/(1.0-PEEL_END))
		Carton.draw(canvas,frame,style,item,ink,peel,lift,count,plates.inner_pack)
		if lift>0.0 and lift<1.0:
			var left := Carton.project(0,Carton.DEPTH,Carton.RIM)
			var right := Carton.project(1,Carton.DEPTH,Carton.RIM)
			canvas.draw_line(frame.position+left*frame.size,frame.position+right*frame.size,Color(Tear.GLOW[mini(quality,2)],ink.a*0.42*sin(PI*lift)),maxf(0.6,frame.size.x*0.003),true)
	elif style.seam=="bundle": _bundle(canvas,frame,style,item,open,side,count,ink,still,envelope_inside)
	elif open<=0:
		var printed := ItemArt.wrapper_texture(item,style)
		ItemArt.contact_shadow(canvas,frame,printed,ink.a)
		canvas.draw_texture_rect(printed,frame,false,ink)
		ItemArt.Print.stamp(canvas,style.seam,item,frame,ink.a)
		ItemArt.Finish.wrapper(canvas,item,style,frame,still,ink.a,printed)
