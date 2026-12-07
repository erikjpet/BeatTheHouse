extends RefCounted

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Tear := preload("res://scripts/ui/scratch_pack_tear.gd")
const PEEL_END := 0.35
# Rear hinge and front corners in the printed carton's perspective.
const BACK_L := Vector2(0.043,0.012)
const BACK_R := Vector2(0.957,0.012)
const FRONT_L := Vector2(0.013,0.755)
const FRONT_R := Vector2(0.987,0.755)
const SEAL := Vector2(0.500,0.837)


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
	# All inspected containers share a camera scale. A pack lies inside the
	# carton at its normal width and two sit side by side in the sleeve.
	var dimensions: Vector2 = ItemArt.package_size(style) * (372.0 / ItemArt.PACKAGE_LENGTH.booster)
	return board_rect(extent,Rect2(bounds.get_center()-dimensions*0.5,dimensions))


static func sleeve_offset(open: float, side: int) -> Vector2:
	return Vector2(side*0.78*open,-side*0.148*open+0.06*smoothstep(0.78,1.0,open))

static func _stack_offset(open: float, side: int) -> Vector2:
	return Vector2(-side*0.33*open,side*0.063*open)

static func _lid_point(uv: Vector2, lift: float) -> Vector2:
	# A point on the back fold stays put. The front rim arcs up, goes edge-on,
	# then turns over to show the lining inside the lid.
	var depth := (uv.y-BACK_L.y)/(FRONT_L.y-BACK_L.y)
	var angle := lift*1.98
	var rise := (FRONT_L.y-BACK_L.y)*(cos(angle)-1.0)-0.045*sin(angle)
	return uv+depth*Vector2(0.024*sin(angle),rise)

static func grip_uv(product: String, open: float, side: int) -> Vector2:
	if product=="bundle": return Vector2(0.50,0.62)+sleeve_offset(open,side)+_stack_offset(open,side)
	if open<PEEL_END: return SEAL+Vector2(0.014,-0.155)*(open/PEEL_END)
	return _lid_point(FRONT_L.lerp(FRONT_R,0.52),(open-PEEL_END)/(1.0-PEEL_END))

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
			var a := frame.position+_lid_point(FRONT_L,lift)*frame.size
			var b := frame.position+_lid_point(FRONT_R,lift)*frame.size
			return point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))<=maxf(18,frame.size.y*0.12)
	return false

static func _poly(canvas: Control, frame: Rect2, coords: PackedVector2Array, ink: Color, uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	var points := PackedVector2Array()
	for uv in coords: points.append(frame.position+uv*frame.size)
	canvas.draw_colored_polygon(points,ink,uvs,texture)

# The black paper sleeve and the two sealed inner packets are separately printed.
static func _bundle(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, side: int, remaining: int, ink: Color, still: bool) -> void:
	frame.position += frame.size*_stack_offset(open,side)
	var sleeve := frame
	sleeve.position += frame.size*sleeve_offset(open,side)
	var capacity := int(ItemArt.Styles.Paper.PRODUCTS.bundle.packs)
	var printed := item.merged({"inner_pack":true},true)
	for i in range(maxi(0,capacity-remaining),capacity):
		var packet := Rect2(frame.position+frame.size*Vector2((17.0+307.0*i)/640.0,3.0/567.0),frame.size*Vector2(300.0/640.0,554.0/567.0))
		c.draw_texture_rect(ItemArt.INNER_PACK,packet,false,ink)
		ItemArt.stamp(c,"pack",printed,packet,ink.a)
	c.draw_texture_rect(style.removable_artwork,sleeve,false,ink)
	ItemArt.stamp(c,"bundle",item,sleeve,ink.a)
	ItemArt.Finish.wrapper(c,item,style,sleeve,still,ink.a)

static func _well(across: float, depth: float) -> Vector2:
	return BACK_L.lerp(FRONT_L,depth).lerp(BACK_R.lerp(FRONT_R,depth),across)

static func pack_slot(index: int) -> Vector2:
	return Vector2(0.257 if index%2==0 else 0.743,0.255 if index<2 else 0.745)

static func pack_origin(index: int) -> Vector2:
	var slot := pack_slot(index)
	return _well(slot.x,slot.y)

static func pack_footprint(index: int) -> PackedVector2Array:
	var slot := pack_slot(index)
	return PackedVector2Array([_well(slot.x-0.234,slot.y-0.222),_well(slot.x+0.234,slot.y-0.222),
		_well(slot.x+0.234,slot.y+0.222),_well(slot.x-0.234,slot.y+0.222)])

static func _tray(c: Control, frame: Rect2, remaining: int, item: Dictionary, ink: Color) -> void:
	var printed := item.merged({"inner_pack":true},true)
	var rim := PackedVector2Array([BACK_L,BACK_R,FRONT_R,FRONT_L])
	_poly(c,frame,rim,Color(Color("#25365b"),ink.a))
	var capacity := int(ItemArt.Styles.Paper.PRODUCTS.booster.packs)
	for i in capacity:
		var well := pack_footprint(i)
		_poly(c,frame,well,Color(Color("#151522"),ink.a))
		if i<capacity-remaining: continue
		var center := pack_origin(i)
		for k in well.size(): well[k]=well[k].lerp(center,0.04)
		_poly(c,frame,well,ink,PackedVector2Array([Vector2.RIGHT,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]),ItemArt.INNER_PACK)
		var slip := ItemArt.stamp_corners("pack",printed)
		for k in slip.size():
			var uv := slip[k]
			slip[k]=well[3].lerp(well[0],uv.x).lerp(well[2].lerp(well[1],uv.x),uv.y)
		ItemArt.stamp(c,"pack",printed,frame,ink.a,slip)

static func _booster(c: Control, frame: Rect2, style: ItemArt.Styles.Profile, item: Dictionary, open: float, count: int, ink: Color, light: Color, still: bool) -> void:
	var peel := minf(1.0,open/PEEL_END)
	var lift := maxf(0.0,(open-PEEL_END)/(1.0-PEEL_END))
	var rim := PackedVector2Array([BACK_L,BACK_R,FRONT_R,FRONT_L])
	if lift>0.0: _tray(c,frame,count,item,ink)
	var bare := style.uncovered_artwork
	# Keep the entire front wall fixed, down to the worn corners of the base.
	var base := PackedVector2Array([Vector2(0,FRONT_L.y),Vector2(1,FRONT_R.y),Vector2.ONE,Vector2.DOWN])
	_poly(c,frame,base,ink,base,bare)
	var front := _lid_point(FRONT_L,lift)
	if front.y>BACK_L.y+0.004:
		var top_uv := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2(1,FRONT_R.y),Vector2(0,FRONT_L.y)])
		var top := PackedVector2Array()
		for uv in top_uv: top.append(_lid_point(uv,lift))
		_poly(c,frame,top,ink,top_uv,bare)
		var stamp := ItemArt.stamp_corners("booster",item)
		for k in stamp.size(): stamp[k]=_lid_point(stamp[k],lift)
		ItemArt.stamp(c,"booster",item,frame,ink.a,stamp)
	elif front.y<BACK_L.y-0.004:
		var underside := PackedVector2Array()
		var center := Vector2.ZERO
		for uv in rim:
			var point := _lid_point(uv,lift)
			underside.append(point)
			center+=point*0.25
		_poly(c,frame,underside,Color(Color("#354672"),ink.a))
		for k in underside.size(): underside[k]=underside[k].lerp(center,0.055)
		_poly(c,frame,underside,Color(Color.WHITE,ink.a),PackedVector2Array([Vector2.DOWN,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]),style.lid_lining)
	if lift>0.0:
		var a := frame.position+front*frame.size
		var b := frame.position+_lid_point(FRONT_R,lift)*frame.size
		c.draw_line(a,b,Color(Color("#d6bb93"),ink.a),maxf(1,frame.size.y*0.007),true)
		c.draw_line(frame.position+FRONT_L*frame.size,frame.position+FRONT_R*frame.size,
			Color(light,ink.a*0.6*sin(PI*lift)),maxf(1,frame.size.y*0.008),true)
	elif peel<1.0:
		# The physical paper seal peels away from its lower torn edge.
		var tab_uv := PackedVector2Array([Vector2(0.40,0.69),Vector2(0.60,0.69),Vector2(0.60,0.895),Vector2(0.40,0.895)])
		var tab := PackedVector2Array()
		for uv in tab_uv:
			tab.append(Vector2(uv.x+0.014*peel,0.70+(uv.y-0.70)*cos(2.62*peel)-0.035*peel))
		if absf(cos(2.62*peel))>0.035:
			_poly(c,frame,tab,Color(ink,ink.a*(1.0-smoothstep(0.78,1.0,peel))),tab_uv,style.removable_artwork)

static func draw(canvas: Control, style: ItemArt.Styles.Profile, frame: Rect2, open: float, retreat: float, item: Dictionary, count: int, still: bool, side: int, quality: int) -> void:
	if retreat>=1: return
	var ink := Color(ItemArt.Series.tint(item),1.0-retreat)
	frame.position.y += frame.size.y*0.38*retreat
	var light: Color = Tear.GLOW[mini(quality,2)]
	if open<=0:
		canvas.draw_texture_rect(style.artwork,frame,false,ink)
		ItemArt.stamp(canvas,style.seam,item,frame,ink.a)
		ItemArt.Finish.wrapper(canvas,item,style,frame,still,ink.a)
	elif style.seam=="bundle": _bundle(canvas,frame,style,item,open,side,count,ink,still)
	else: _booster(canvas,frame,style,item,open,count,ink,light,still)
