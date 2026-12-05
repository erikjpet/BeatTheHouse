extends RefCounted

const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const TOP_LEFT := Vector2.ZERO
const TOP_RIGHT := Vector2.RIGHT
const BOTTOM_LEFT := Vector2.DOWN
const BOTTOM_RIGHT := Vector2.ONE

# Each seam follows the printing on the corresponding physical wrapper. The UVs
# stay on the original artwork as individual pieces rotate or fold.
static func draw(canvas: Control, product: String, bounds: Rect2, progress: float, series := "") -> void:
	var texture: Texture2D = ItemArt.PACKAGE_ART[product]
	var frame := ItemArt.Regions.art_frame(bounds, texture.get_size())
	var open := smoothstep(0.12, 0.51, progress)
	var retreat := smoothstep(0.51, 0.84, progress)
	var alpha := 1.0-retreat
	if alpha <= 0.0: return
	frame.position.y += frame.size.y*(0.36*retreat-0.045*sin(PI*smoothstep(0.0,0.3,progress)))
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
			var strip := PackedVector2Array([TOP_LEFT,TOP_RIGHT])
			seam.reverse()
			strip.append_array(seam)
			_piece(canvas,texture,frame,strip,ink,Vector2(0.09,-0.16)*open,-0.24*open,Vector2.ONE,Vector2(0.12,0.08))
		"bundle":
			if open>0.0:
				# Under the sliding paper sleeve are the same two foil packs the player receives.
				for i in 2:
					var center := frame.get_center()+frame.size*Vector2((i-0.5)*open*0.13,(i-0.5)*0.17)
					canvas.draw_set_transform(center,-PI/2.0-0.08+(i-0.5)*open*0.10,Vector2.ONE)
					var pack_rect := ItemArt.Regions.art_frame(Rect2(-frame.size.y*0.40,-frame.size.x*0.46,frame.size.y*0.8,frame.size.x*0.92),ItemArt.PACKAGE_ART.pack.get_size())
					canvas.draw_texture_rect(ItemArt.PACKAGE_ART.pack,pack_rect,false,Color(tint,alpha*open))
				canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			var lt := Vector2(0.272,0)
			var lb := Vector2(0.338,1)
			var ends_ink := Color(tint,alpha*(1.0-open))
			var rt := Vector2(0.655,0)
			var rb := Vector2(0.785,1)
			_piece(canvas,texture,frame,PackedVector2Array([TOP_LEFT,lt,lb,BOTTOM_LEFT]),ends_ink,Vector2(-0.08,0.06)*open,-0.065*open)
			_piece(canvas,texture,frame,PackedVector2Array([rt,TOP_RIGHT,BOTTOM_RIGHT,rb]),ends_ink,Vector2(0.08,0.04)*open,0.07*open)
			_piece(canvas,texture,frame,PackedVector2Array([lt,rt,rb,lb]),ink,Vector2(0.03,-0.32)*open,-0.24*open,Vector2(1.0-0.47*open,1),Vector2(0.52,0.64))
			ItemArt.stamp(canvas,product,series,frame,alpha,Vector2(0.03,-0.32)*open,-0.24*open,Vector2(1.0-0.47*open,1),Vector2(0.52,0.64))
		"booster":
			var left := Vector2(0,0.11)
			var corner := Vector2(0.17,0.40)
			var right := Vector2(1,0.30)
			var rim := PackedVector2Array([left,Vector2(0.80,0.012),right,corner])
			var inside := PackedVector2Array()
			for uv in rim: inside.append(frame.position+uv*frame.size)
			canvas.draw_colored_polygon(inside,Color(0.13,0.17,0.16,alpha))
			# Crimped ends form four rows in the open carton, following its perspective.
			for i in 4:
				var t := 0.12+i*0.195
				var a := left.lerp(corner,t)
				var b := Vector2(0.80,0.012).lerp(right,t)
				var edge := b-a
				var lower := Vector2(0.022,0.045)
				var ends := PackedVector2Array([a+edge*0.07,b-edge*0.07,b-edge*0.07+lower,a+edge*0.07+lower])
				var points := PackedVector2Array()
				for uv in ends: points.append(frame.position+uv*frame.size)
				canvas.draw_colored_polygon(points,ink,PackedVector2Array([Vector2(0.04,0.025),Vector2(0.96,0.025),Vector2(0.96,0.16),Vector2(0.04,0.16)]),ItemArt.PACKAGE_ART.pack)
			inside.append(inside[0])
			canvas.draw_polyline(inside,Color(0.72,0.54,0.32,alpha),2,true)
			var lip := PackedVector2Array([left,corner,Vector2(0.49,0.357),Vector2(0.51,0.455),Vector2(0.61,0.448),Vector2(0.64,0.338),right])
			var body := lip.duplicate()
			body.append_array(PackedVector2Array([BOTTOM_RIGHT,BOTTOM_LEFT]))
			_piece(canvas,texture,frame,body,ink)
			ItemArt.stamp(canvas,product,series,frame,alpha)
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
