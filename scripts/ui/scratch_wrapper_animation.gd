extends RefCounted

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
const PEEL_END := 0.35
# Rear hinge and front corners in the printed carton's perspective.
const BACK_L := Vector2(0.038,0.126)
const BACK_R := Vector2(0.814,0.010)
const FRONT_L := Vector2(0.176,0.388)
const FRONT_R := Vector2(0.982,0.279)
const SEAL := Vector2(0.563,0.398)
# v, left and right edges of the curved paper band, measured along the stack.
const BAND := [Vector3(0.0,0.265,0.625),Vector3(0.27,0.272,0.659),
	Vector3(0.34,0.292,0.686),Vector3(0.56,0.328,0.740),Vector3(0.66,0.335,0.759),
	Vector3(0.82,0.334,0.757),Vector3(0.96,0.317,0.736),Vector3(1.2,0.312,0.729)]


# The inspection slip, working seal and emerging contents share this tabletop.
static func board_rect(extent: Vector2, rect: Rect2) -> Rect2:
	var design := Vector2(VisualStyle.GAME_BOARD_SIZE)
	var scale := minf(extent.x/design.x,extent.y/design.y)
	return Rect2((extent-design*scale)*0.5+rect.position*scale,rect.size*scale)


static func frame_for(extent: Vector2, style: ItemArt.Styles.Profile) -> Rect2:
	var bounds := Rect2(324,43,526,344)
	if style.seam == "booster":
		# Leave room above the printed carton for its raised lid.
		bounds.position.y += 65
		bounds.size.y -= 65
	return board_rect(extent,ItemArt.Regions.art_frame(bounds,style.artwork.get_size()))


static func sleeve_offset(open: float, side: int) -> Vector2:
	return Vector2(side*0.78*open,-side*0.148*open+0.06*smoothstep(0.78,1.0,open))

static func _stack_offset(open: float, side: int) -> Vector2:
	return Vector2(-side*0.33*open,side*0.063*open)

static func _lid_point(uv: Vector2, lift: float) -> Vector2:
	# A point on the back fold stays put. The front rim arcs up, goes edge-on,
	# then turns over to show the unprinted inside of the lid.
	var hinge_y := lerpf(BACK_L.y,BACK_R.y,(uv.x-BACK_L.x)/(BACK_R.x-BACK_L.x))
	var depth := (uv.y-hinge_y)/0.28
	var angle := lift*1.82
	return uv+Vector2((cos(angle)-1.0)*0.146*depth,((cos(angle)-1.0)*0.26-sin(angle)*0.22)*depth)

static func grip_uv(product: String, open: float, side: int) -> Vector2:
	if product=="bundle": return Vector2(0.52,0.49)+sleeve_offset(open,side)+_stack_offset(open,side)
	if open<PEEL_END: return SEAL+Vector2(0.025,-0.155)*(open/PEEL_END)
	return _lid_point(FRONT_L.lerp(FRONT_R,0.52),(open-PEEL_END)/(1.0-PEEL_END))

static func lifted_to(start: float, drag_y: float) -> float:
	# Invert the projected arc so the rim follows the finger even as the lid
	# goes edge-on. Regripping resumes from the current angle.
	var target_y := grip_uv("booster",start,0).y+drag_y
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
			var a := frame.position+_lid_point(FRONT_L,lift)*frame.size
			var b := frame.position+_lid_point(FRONT_R,lift)*frame.size
			return point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))<=maxf(18,frame.size.y*0.12)
	return false

static func _poly(canvas: Control, frame: Rect2, coords: PackedVector2Array, ink: Color, uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	canvas.draw_colored_polygon(_points(frame, coords),ink,uvs,texture)

static func _points(frame: Rect2, coords: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for uv in coords: points.append(frame.position+uv*frame.size)
	return points

static func _printed_piece(c: Control, frame: Rect2, surface_uv: PackedVector2Array, print_uv: PackedVector2Array,
		ink: Color, style: ItemArt.Styles.Profile, item: Dictionary, still: bool) -> void:
	var vertices := _points(frame, surface_uv)
	c.draw_colored_polygon(vertices, ink, print_uv, style.artwork)
	ItemArt.Finish.wrapper_piece(c,item,style,vertices,print_uv,still,ink.a)

static func _band_cell(a: Vector2, b: Vector2, top: float, bottom: float, slope := 0.19) -> PackedVector2Array:
	return PackedVector2Array([Vector2(a.x,top-a.x*slope),Vector2(a.y,top-a.y*slope),
		Vector2(b.y,bottom-b.y*slope),Vector2(b.x,bottom-b.x*slope)])

# Restore only the area hidden by a removable piece. Borrow neighbouring
# print along the same perspective lines and feather the two samples together.
static func _bridge(c: Control, frame: Rect2, tex: Texture2D, a: Vector3, b: Vector3, width: float, slope: float, ink: Color) -> void:
	var panel := _band_cell(Vector2(a.y,a.z),Vector2(b.y,b.z),a.x,b.x,slope)
	var left := _band_cell(Vector2(a.y-0.002,a.y-width),Vector2(b.y-0.002,b.y-width),a.x,b.x,slope)
	var right := _band_cell(Vector2(a.z+width,a.z+0.002),Vector2(b.z+width,b.z+0.002),a.x,b.x,slope)
	_poly(c,frame,panel,ink,left,tex)
	var points := PackedVector2Array()
	for uv in panel: points.append(frame.position+uv*frame.size)
	var clear := Color(ink,0.0)
	c.draw_polygon(points,PackedColorArray([clear,ink,ink,clear]),right,tex)

static func _sleeve_end(c: Control, sleeve: Rect2, open: float, side: int, alpha: float) -> void:
	var slack := smoothstep(0.68,1.0,open)
	if slack<=0: return
	var mouth := PackedVector2Array()
	var back := PackedVector2Array()
	for i in range(1,BAND.size()-1):
		var row: Vector3 = BAND[i]
		var x := row.y if side>0 else row.z
		var uv := Vector2(x,row.x-0.19*x)
		var t := (row.x-0.27)/(0.96-0.27)
		mouth.append(uv)
		back.append(uv-Vector2(side*0.112,-0.016)*slack*sin(PI*clampf(t,0,1)))
	back.reverse()
	# Omit the coincident endpoints where paper bends around the crimp.
	mouth.append_array(back.slice(1,back.size()-1))
	_poly(c,sleeve,mouth,Color(Color("#704836"),alpha))
	var rim := PackedVector2Array()
	for uv in back: rim.append(sleeve.position+uv*sleeve.size)
	c.draw_polyline(rim,Color(Color("#dbba84"),alpha),maxf(1,sleeve.size.x*0.006),true)

static func _bundle(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, side: int, ink: Color, light: Color, still: bool) -> void:
	frame.position += frame.size*_stack_offset(open,side)
	var sleeve := frame
	sleeve.position += frame.size*sleeve_offset(open,side)
	_sleeve_end(c,sleeve,open,side,ink.a)
	var border := PackedVector2Array()
	for i in range(BAND.size()-1):
		var a: Vector3 = BAND[i]
		var b: Vector3 = BAND[i+1]
		var left := _band_cell(Vector2(0,a.y),Vector2(0,b.y),a.x,b.x)
		var right := _band_cell(Vector2(a.z,1),Vector2(b.z,1),a.x,b.x)
		var band := _band_cell(Vector2(a.y,a.z),Vector2(b.y,b.z),a.x,b.x)
		# Continue the uncovered foil beneath the moving sleeve. Both factory
		# crimps remain on the stack, and the collection stamp travels on paper.
		_bridge(c,frame,style.artwork,a,b,0.074,0.19,ink)
		_printed_piece(c,frame,left,left,ink,style,item,still)
		_printed_piece(c,frame,right,right,ink,style,item,still)
		if a.x>=0.27 and a.x<0.96:
			border.append(sleeve.position+sleeve.size*band[0 if side>0 else 1])
	# Draw the entire band after the stack; neighbouring strips can overlap as
	# the slanted band slips off the horizontal packs.
	for i in range(BAND.size()-1):
		var a: Vector3 = BAND[i]
		var b: Vector3 = BAND[i+1]
		var uv := _band_cell(Vector2(a.y,a.z),Vector2(b.y,b.z),a.x,b.x)
		_printed_piece(c,sleeve,uv,uv,ink,style,item,still)
	if border.size()>1: c.draw_polyline(border,Color(light,ink.a*sin(PI*open)*0.74),2.2,true)
	ItemArt.stamp(c,"bundle",item.get("series",""),sleeve,ink.a)

static func _booster(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, count: int, ink: Color, light: Color, still: bool) -> void:
	var peel := minf(1.0,open/PEEL_END)
	var lift := maxf(0.0,(open-PEEL_END)/(1.0-PEEL_END))
	var rim := PackedVector2Array([BACK_L,BACK_R,FRONT_R,FRONT_L])
	_poly(c,frame,rim,Color(Color("#192827"),ink.a))
	var series := str(item.get("series",""))
	var foil := ItemArt.Styles.resolve("pack",series).artwork
	for i in count:
		var t := 0.12+0.78*i/maxi(count,1)
		var left := BACK_L.lerp(FRONT_L,t)
		var right := BACK_R.lerp(FRONT_R,t)
		var strip := PackedVector2Array([left.lerp(right,0.055),left.lerp(right,0.94),
			left.lerp(right,0.94)+Vector2(0.013,0.035),left.lerp(right,0.055)+Vector2(0.013,0.035)])
		_poly(c,frame,strip,ink,PackedVector2Array([Vector2(0.04,0.022),Vector2(0.96,0.022),Vector2(0.96,0.16),Vector2(0.04,0.16)]),foil)
	var edge_l := Vector2(0,0.13)
	var edge_r := Vector2(1,0.277)
	var body := PackedVector2Array([edge_l,FRONT_L,edge_r,Vector2.ONE,Vector2.DOWN])
	_printed_piece(c,frame,body,body,ink,style,item,still)
	ItemArt.stamp(c,"booster",series,frame,ink.a)
	# Restore the printed rim beneath the gold closure from the neighbouring
	# run of identical trim. The original seal is drawn separately as it curls.
	var behind_seal := [Vector3(0.399,0.478,0.655),Vector3(0.444,0.487,0.648),Vector3(0.485,0.494,0.637),
		Vector3(0.521,0.514,0.621),Vector3(0.539,0.539,0.600),Vector3(0.547,0.558,0.577)]
	for i in range(behind_seal.size()-1):
		_bridge(c,frame,style.artwork,behind_seal[i],behind_seal[i+1],0.028,0.14,ink)
	var lid_uv := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,edge_r,FRONT_L,edge_l])
	var lid := PackedVector2Array()
	for uv in lid_uv: lid.append(_lid_point(uv,lift))
	# Keep the transparent outer corners of the original art even when the
	# camera sees the cardboard back of the printed panel.
	var depth := _lid_point(FRONT_L,lift).y-BACK_L.y
	if depth>0.012:
		_printed_piece(c,frame,lid,lid_uv,ink,style,item,still)
	elif depth< -0.012:
		var underside := PackedVector2Array()
		for uv in rim: underside.append(_lid_point(uv,lift))
		_poly(c,frame,underside,Color(Color("#a78556"),ink.a))
		var inset := PackedVector2Array()
		var middle := Vector2.ZERO
		for uv in underside: middle+=uv*0.25
		for uv in underside: inset.append(uv.lerp(middle,0.08))
		_poly(c,frame,inset,Color(Color("#c6a779"),ink.a))
		for i in [0,1]:
			var a: Vector2 = underside[i].lerp(underside[3-i],0.14)
			var b: Vector2 = underside[i].lerp(underside[3-i],0.84)
			var across: Vector2 = (underside[1-i]-underside[i])*0.06
			c.draw_line(frame.position+(a+across)*frame.size,frame.position+(b+across)*frame.size,Color(Color("#957347"),ink.a*0.65),1,true)
	var lip_a := frame.position+frame.size*_lid_point(FRONT_L,lift)
	var lip_b := frame.position+frame.size*_lid_point(FRONT_R,lift)
	c.draw_line(lip_a,lip_b,Color(Color("#d2b478"),ink.a),maxf(1,frame.size.y*0.012),true)
	if lift>0:
		c.draw_line(frame.position+FRONT_L*frame.size,frame.position+FRONT_R*frame.size,
			Color(light,ink.a*0.7*sin(PI*lift)),maxf(1,frame.size.y*0.012),true)
	else:
		# The lower scalloped gold tongue rolls up over the top edge.
		var tab := PackedVector2Array([Vector2(0.488,0.348),Vector2(0.648,0.327),Vector2(0.632,0.405),
			Vector2(0.615,0.443),Vector2(0.585,0.464),Vector2(0.549,0.465),Vector2(0.512,0.435)])
		var curled := PackedVector2Array()
		for uv in tab:
			var fold_y := lerpf(FRONT_L.y,FRONT_R.y,(uv.x-FRONT_L.x)/(FRONT_R.x-FRONT_L.x))
			var d := uv.y-fold_y
			curled.append(Vector2(uv.x+0.018*peel,fold_y+d*cos(peel*2.52)-peel*0.012))
		if absf(cos(peel*2.52))>0.03:
			_poly(c,frame,curled,ink if peel<0.62 else Color(Color("#b08a4c"),ink.a),tab,style.artwork)

static func draw(canvas: Control, style: ItemArt.Styles.Profile, frame: Rect2, open: float, retreat: float, item: Dictionary, count: int, still: bool, side: int, quality: int) -> void:
	if retreat>=1: return
	var ink := Color(ItemArt.Series.tint(item),1.0-retreat)
	frame.position.y += frame.size.y*0.38*retreat
	var light: Color = Tear.GLOW[mini(quality,2)]
	if open<=0:
		canvas.draw_texture_rect(style.artwork,frame,false,ink)
		ItemArt.stamp(canvas,style.seam,item.get("series",""),frame,ink.a)
		ItemArt.Finish.wrapper(canvas,item,style,frame,still,ink.a)
	elif style.seam=="bundle": _bundle(canvas,frame,style,item,open,side,ink,light,still)
	else: _booster(canvas,frame,style,item,open,count,ink,light,still)
