extends RefCounted

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const TOP_LEFT := Vector2.ZERO
const TOP_RIGHT := Vector2.RIGHT
const BOTTOM_LEFT := Vector2.DOWN
const BOTTOM_RIGHT := Vector2.ONE

static func display_bounds(extent: Vector2) -> Rect2:
	var room := Rect2(extent.x*0.15,42,extent.x*0.70,maxf(25,extent.y-103))
	var box := room.size.min(Vector2(480,345))
	return Rect2(room.get_center()-box*0.5,box)


# Each seam follows the printing on the corresponding physical wrapper. The UVs
# stay on the original artwork as individual pieces rotate or fold.
static func draw(canvas: Control, style: ItemArt.Styles.Profile, bounds: Rect2, open: float, retreat: float, item: Dictionary, sealed_count: int, still: bool) -> void:
	var series := str(item.get("series",""))
	var texture := style.artwork
	var product := style.seam
	var pack_texture := ItemArt.Styles.resolve("pack",series).artwork
	var frame := ItemArt.Regions.art_frame(bounds, texture.get_size())
	var alpha := 1.0-retreat
	if alpha <= 0.0: return
	frame.position.y += frame.size.y*0.36*retreat
	var tint := ItemArt.Series.tint({"series":series})
	var ink := Color(tint,alpha)
	match product:
		"pack":
			var seam := PackedVector2Array()
			for i in 15:
				seam.append(Vector2(i/14.0,0.115 + (0.012 if i%2==0 else -0.009) - i*0.0015))
			var body := seam.duplicate()
			body.append_array(PackedVector2Array([BOTTOM_RIGHT,BOTTOM_LEFT]))
			_piece(canvas,texture,frame,body,ink)
			ItemArt.stamp(canvas,product,series,frame,alpha)
			ItemArt.Finish.wrapper(canvas,item,style,frame,still,alpha)
			# The torn end lifts first. The joined end stays on the printed seam
			# until the tear reaches it, with each strip sampling its original ink.
			var lift := clampf((frame.position.y-42)/maxf(1,frame.size.y),0.0,0.14)
			for i in seam.size()-1:
				var a := seam[i]
				var b := seam[i+1]
				var strip := PackedVector2Array([Vector2(a.x,0),Vector2(b.x,0),b,a])
				var points := PackedVector2Array()
				for uv in strip:
					var free := smoothstep(0.0,0.12,open*1.12-uv.x)
					var slack := maxf(0,open-uv.x)
					var curl := Vector2(0.64*slack+0.025*free,-lift*free*(0.45+0.55*slack))
					points.append(frame.position+(uv+curl)*frame.size)
				canvas.draw_colored_polygon(points,ink,strip,texture)
				if open>a.x:
					canvas.draw_line(points[3],points[2],Color(0.96,0.85,0.65,alpha),1.1,true)
		"bundle":
			if open>0.0:
				# The exposed pack edges follow the number of sealed children granted.
				for i in mini(sealed_count,3):
					var center := frame.get_center()+frame.size*Vector2((i-0.5)*open*0.13,(i-0.5)*0.17)
					canvas.draw_set_transform(center,-PI/2.0-0.08+(i-0.5)*open*0.10,Vector2.ONE)
					var pack_rect := ItemArt.Regions.art_frame(Rect2(-frame.size.y*0.40,-frame.size.x*0.46,frame.size.y*0.8,frame.size.x*0.92),pack_texture.get_size())
					canvas.draw_texture_rect(pack_texture,pack_rect,false,Color(tint,alpha*open))
				canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			var lt := Vector2(0.272,0)
			var lb := Vector2(0.338,1)
			var ends_ink := Color(tint,alpha*(1.0-open))
			var rt := Vector2(0.655,0)
			var rb := Vector2(0.785,1)
			_piece(canvas,texture,frame,PackedVector2Array([TOP_LEFT,lt,lb,BOTTOM_LEFT]),ends_ink,Vector2(-0.08,0.06)*open,-0.065*open)
			_piece(canvas,texture,frame,PackedVector2Array([rt,TOP_RIGHT,BOTTOM_RIGHT,rb]),ends_ink,Vector2(0.08,0.04)*open,0.07*open)
			_piece(canvas,texture,frame,PackedVector2Array([lt,rt,rb,lb]),ink,Vector2(0.36,-0.26)*open,-0.24*open,Vector2(1.0-0.47*open,1),Vector2(0.52,0.64))
			ItemArt.stamp(canvas,product,series,frame,alpha,Vector2(0.36,-0.26)*open,-0.24*open,Vector2(1.0-0.47*open,1),Vector2(0.52,0.64))
			ItemArt.Finish.wrapper(canvas,item,style,frame,still,alpha,Vector2(0.36,-0.26)*open,-0.24*open,Vector2(1.0-0.47*open,1),Vector2(0.52,0.64))
		"booster":
			var left := Vector2(0,0.11)
			var corner := Vector2(0.17,0.40)
			var right := Vector2(1,0.30)
			var rim := PackedVector2Array([left,Vector2(0.80,0.012),right,corner])
			var inside := PackedVector2Array()
			for uv in rim: inside.append(frame.position+uv*frame.size)
			canvas.draw_colored_polygon(inside,Color(0.13,0.17,0.16,alpha))
			# The crimped edges follow the open carton’s perspective.
			for i in mini(sealed_count,8):
				var t := 0.12+i*0.78/maxi(1,mini(sealed_count,8))
				var a := left.lerp(corner,t)
				var b := Vector2(0.80,0.012).lerp(right,t)
				var edge := b-a
				var lower := Vector2(0.022,0.045)
				var ends := PackedVector2Array([a+edge*0.07,b-edge*0.07,b-edge*0.07+lower,a+edge*0.07+lower])
				var points := PackedVector2Array()
				for uv in ends: points.append(frame.position+uv*frame.size)
				canvas.draw_colored_polygon(points,ink,PackedVector2Array([Vector2(0.04,0.025),Vector2(0.96,0.025),Vector2(0.96,0.16),Vector2(0.04,0.16)]),pack_texture)
			inside.append(inside[0])
			canvas.draw_polyline(inside,Color(0.72,0.54,0.32,alpha),2,true)
			var lip := PackedVector2Array([left,corner,Vector2(0.49,0.357),Vector2(0.51,0.455),Vector2(0.61,0.448),Vector2(0.64,0.338),right])
			var body := lip.duplicate()
			body.append_array(PackedVector2Array([BOTTOM_RIGHT,BOTTOM_LEFT]))
			_piece(canvas,texture,frame,body,ink)
			ItemArt.stamp(canvas,product,series,frame,alpha)
			ItemArt.Finish.wrapper(canvas,item,style,frame,still,alpha)
			var lid := PackedVector2Array([TOP_LEFT,TOP_RIGHT])
			lip.reverse()
			lid.append_array(lip)
			_piece(canvas,texture,frame,lid,ink,Vector2(0,-0.14)*open,-0.055*open,Vector2(1,1.0-0.55*open),Vector2(0.45,0.055))


static func _piece(canvas: Control, texture: Texture2D, frame: Rect2, uvs: PackedVector2Array, tint: Color,
		shift := Vector2.ZERO, angle := 0.0, stretch := Vector2.ONE, pivot := Vector2(0.5,0.5)) -> void:
	var points := PackedVector2Array()
	var anchor := frame.position+(pivot+shift)*frame.size
	for uv in uvs:
		points.append(anchor+((uv-pivot)*frame.size*stretch).rotated(angle))
	canvas.draw_colored_polygon(points,tint,uvs,texture)
