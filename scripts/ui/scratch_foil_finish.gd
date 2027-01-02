extends RefCounted

const Profile := preload("res://scripts/ui/scratch_opening_profile.gd")
const RAMPS := {
	"prism": ["76eacf00","68f4dc40","91b7ff76","fff3eca0","ffacd96c","ffd98a45","ffd98a00"],
	"violet": ["9966ed00","ac73fa44","f187e182","fff3ef9c","8cdaff80","a186fa42","a186fa00"],
	"pearl": ["89d8ca00","79e6cf46","b3f2de7a","ffffedb0","e3c4e979","8ad7d644","8ad7d600"],
	"gold": ["d1a14800","e8ad4745","ffdf7986","fff8d4b4","f2cd7684","eaa34947","eaa34900"],
}
const OFFSETS := [0.0,0.22,0.42,0.49,0.54,0.72,1.0]
static var textures := {}


static func _gradient(kind: String) -> GradientTexture1D:
	if not textures.has(kind):
		var gradient := Gradient.new()
		var colors := PackedColorArray()
		for hex: String in RAMPS[kind]: colors.append(Color(hex))
		gradient.offsets = PackedFloat32Array(OFFSETS)
		gradient.colors = colors
		var texture := GradientTexture1D.new()
		texture.width = 128
		texture.gradient = gradient
		textures[kind] = texture
	return textures[kind]


static func _light(canvas, item: Dictionary, still: bool) -> float:
	if still: return 0.48
	var ink := _painter(canvas)
	if ink != null: ink.note_clock()
	if not canvas is PaintLayers: keep_shining(canvas)
	var id := str(item.get("vendor_key",item.get("copy_id",item.get("id",item.get("key",item.get("instance_id",""))))))
	var offset := float(id.hash()%997)/997.0
	var phase := Time.get_ticks_msec()*0.001/3.6 + offset
	return 0.50 + 0.64*sin(TAU*phase)


## Draws the canvas again soon, so the light keeps moving.
static func keep_shining(canvas: CanvasItem) -> void:
	if canvas.is_inside_tree() and not canvas.has_meta(&"_foil_redraw") and canvas.is_visible_in_tree() and canvas.get_window().visible:
		canvas.set_meta(&"_foil_redraw",true)
		canvas.get_tree().create_timer(0.05,false).timeout.connect(_redraw.bind(weakref(canvas)))


## Rooms and tables draw through a painter. Other controls draw on themselves.
static func _painter(canvas) -> PaintLayers:
	return canvas if canvas is PaintLayers else canvas.get(&"ink")


static func _redraw(ref: WeakRef) -> void:
	var canvas := ref.get_ref() as CanvasItem
	if canvas:
		canvas.remove_meta(&"_foil_redraw")
		if canvas.is_inside_tree() and canvas.is_visible_in_tree() and canvas.get_window().visible:
			canvas.queue_redraw()


static func _glaze(canvas, corners: PackedVector2Array, finish: String, light: float, alpha: float) -> void:
	var x := 0.5-(light+0.20)*1.62
	var uvs := PackedVector2Array([Vector2(x,0.5),Vector2(x+1.62,0.5),Vector2(x+2.27,0.5),Vector2(x+0.65,0.5)])
	canvas.draw_colored_polygon(corners,Color(1,1,1,alpha),uvs,_gradient(finish))


static func _rect_points(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])


static func ticket(canvas, item: Dictionary, frame: Rect2, still: bool) -> void:
	if not item.get("foil",false) or not frame.has_area(): return
	var weight := clampf(minf(frame.size.x,frame.size.y)*0.018,0.85,3)
	_shine(canvas,still,func() -> void: _glaze(canvas,_rect_points(frame),"prism",_light(canvas,item,still),0.86))
	canvas.draw_line(frame.position,Vector2(frame.end.x,frame.position.y),Color("#a1f1e1"),weight)
	canvas.draw_line(Vector2(frame.position.x,frame.end.y),frame.end,Color("#cbb8f1"),weight)
	var center := frame.position+frame.size*Vector2(0.93,0.095)
	var r := clampf(minf(frame.size.x,frame.size.y)*0.04,1.4,6.4)
	var facet := PackedVector2Array([center-Vector2(0,r),center+Vector2(r*0.75,0),center+Vector2(0,r),center-Vector2(r*0.75,0)])
	canvas.draw_colored_polygon(facet,Color("#795b94"))
	canvas.draw_colored_polygon(PackedVector2Array([facet[0],facet[1],facet[3]]),Color("#e3ffef"))


## Only the moving light is painted again. The print under it can stay still.
static func _shine(canvas, still: bool, paint: Callable) -> void:
	var ink := null if still else _painter(canvas)
	if ink == null: paint.call()
	else: ink.live(paint)


static var wrapper_masks := {}


static func _wrapper_mask(art: Texture2D) -> Texture2D:
	if not wrapper_masks.has(art):
		var mask := art.get_image()
		if mask.is_compressed(): mask.decompress()
		mask.convert(Image.FORMAT_RGBA8)
		# Black at zero brightness becomes white at inverted contrast.
		# Godot applies this to RGB across all mip levels, leaving alpha alone.
		mask.adjust_bcs(0.0, -1.0, 1.0)
		wrapper_masks[art] = ImageTexture.create_from_image(mask)
	return wrapper_masks[art]


static func wrapper(canvas, item: Dictionary, style: Profile, frame: Rect2, still: bool, alpha := 1.0, printed: Texture2D = null) -> void:
	if not frame.has_area(): return
	wrapper_piece(canvas, item, style, _rect_points(frame), _rect_points(Rect2(0,0,1,1)), still, alpha, printed)
	if not item.get("guaranteed_foil", false) or style.seam != "pack": return
	var band := Rect2(frame.position+frame.size*Vector2(0.04,0.845),frame.size*Vector2(0.90,0.075))
	var texture: Texture2D = Profile.STOCK.foil_band
	canvas.draw_texture_rect(texture,band,false,Color(1,1,1,alpha))
	_shine(canvas, still, func() -> void:
		_masked_glaze(canvas, _rect_points(band), _rect_points(Rect2(0,0,1,1)), _wrapper_mask(texture), "gold", _light(canvas,item,still), alpha))


static func wrapper_piece(canvas, item: Dictionary, style: Profile, points: PackedVector2Array,
		uvs: PackedVector2Array, still: bool, opacity: float, printed: Texture2D = null) -> void:
	var finish := style.wrapper_finish
	if finish == "matte" and style.seam == "pack" and item.get("guaranteed_foil", false): finish = "gold"
	if finish == "matte" or opacity <= 0: return
	_shine(canvas, still, func() -> void:
		_masked_glaze(canvas, points, uvs, _wrapper_mask(printed if printed != null else style.artwork), finish, _light(canvas,item,still), opacity))


static func _masked_glaze(canvas, points: PackedVector2Array, uvs: PackedVector2Array, mask: Texture2D,
		finish: String, light: float, opacity: float) -> void:
	var gradient := _gradient(finish).gradient
	var bands := gradient.offsets
	# Each torn flap is a narrow slice. Project it onto the same axis as
	# the light bands and leave a margin for polygon clipping precision.
	var first := INF
	var last := -INF
	for uv in uvs:
		var position := uv.x + 0.4 * uv.y
		first = minf(first, position - 0.001)
		last = maxf(last, position + 0.001)
	if light + (bands[0]-0.5) / 1.62 + 0.2 > last or light + (bands[-1]-0.5) / 1.62 + 0.2 < first:
		return
	var ink := _painter(canvas)
	var triangles := Geometry2D.triangulate_polygon(uvs)
	for i in range(0, triangles.size(), 3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		var tri := PackedVector2Array([uvs[a], uvs[b], uvs[c]])
		var source := Transform2D(uvs[b]-uvs[a], uvs[c]-uvs[a], uvs[a])
		var target := Transform2D(points[b]-points[a], points[c]-points[a], points[a])
		var mapping := target * source.affine_inverse()
		for j in range(bands.size()-1):
			var lo := light + (bands[j]-0.5) / 1.62 + 0.2
			var hi := light + (bands[j+1]-0.5) / 1.62 + 0.2
			if hi < first: continue
			if lo > last: break
			var strip := PackedVector2Array([Vector2(lo+0.4,-1),Vector2(hi+0.4,-1),Vector2(hi-0.8,2),Vector2(lo-0.8,2)])
			for clipped: PackedVector2Array in Geometry2D.intersect_polygons(tri, strip):
				if clipped.size() < 3: continue
				var vertices := mapping * clipped
				var colors := PackedColorArray()
				var start := gradient.get_color(j)
				var end := gradient.get_color(j+1)
				for uv: Vector2 in clipped:
					var t := clampf((uv.x + 0.4 * uv.y - lo) / (hi-lo),0,1)
					var color := start.lerp(end,t)
					color.a *= opacity
					colors.append(color)
				if ink != null:
					ink.draw_convex(vertices, colors, clipped, mask)
					continue
				var indices := Geometry2D.triangulate_polygon(vertices)
				if not indices.is_empty():
					RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices,
						vertices, colors, clipped, PackedInt32Array(), PackedFloat32Array(), mask.get_rid())
