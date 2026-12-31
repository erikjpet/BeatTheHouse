class_name ScratchTicketFoilRenderer
extends RefCounted


const EMPTY_PALETTE := {}
const Trim := preload("res://scripts/games/salon_trim.gd")
const FLAKE_MSEC := 290

var _batch: MultiMesh
var _white_texture: ImageTexture
var _mask: Array = []
var _regions: Array = []
var _peeks: Array = []
var _art_frame := Rect2()
var _dimensions := Vector2i.ZERO
var _mask_revision := -1
var _type_id := ""
var _palette: Dictionary = {}
var _base := Color.WHITE
var _glint := Color.WHITE
var _row_batches: Dictionary = {}
var _region_batches: Dictionary = {}
var _sweeping := false


func draw(surface, ticket: Dictionary, art_frame: Rect2, state: Dictionary) -> void:
	var scratch: Variant = ticket.get("scratch")
	var mask: Variant = ticket.get("latex_mask")
	var regions: Variant = ticket.get("scratch_regions")
	if not scratch is Dictionary or not mask is Array or not regions is Array:
		return
	var dimensions := Vector2i(maxi(1, int(scratch.get("mask_columns", 1))), maxi(1, int(scratch.get("mask_rows", 1))))
	if mask.size() != dimensions.x * dimensions.y:
		return
	var revision := int(ticket.get("mask_revision", -1))
	var type_id := str(ticket.get("type_id", ""))
	var palette: Variant = ticket.get("palette")
	var face: Variant = ticket.get("face")
	if face is Dictionary:
		palette = face.get("palette", palette)
	if not palette is Dictionary:
		palette = EMPTY_PALETTE
	var peeks: Array = state.get("scratch_xray_peeks", [])
	var layout_changed: bool = not is_same(regions, _regions) or peeks != _peeks or _art_frame != art_frame \
		or _dimensions != dimensions or _type_id != type_id or _palette != palette
	if layout_changed:
		_region_batches.clear()
		_row_batches.clear()
	if _batch == null or layout_changed or not is_same(mask, _mask) or _mask_revision != revision:
		# Several strokes can land between draws. Only the immediately
		# following revision can use the last stroke's bounds.
		var changed := Rect2i(Vector2i.ZERO, dimensions)
		_sweeping = state.get("scratch_sweeping", false)
		if not _sweeping:
			_region_batches.clear()
		elif is_same(mask, _mask) and revision == _mask_revision + 1:
			changed = ticket.get("sweep_bounds", changed)
		_mask = mask
		_regions = regions
		_peeks = peeks
		_art_frame = art_frame
		_dimensions = dimensions
		_mask_revision = revision
		_type_id = type_id
		_palette = palette.duplicate(false)
		_build_batch(changed)
	if _batch.instance_count > 0:
		surface.draw_multimesh(_batch, _white_texture)
	if state.get("scratch_drag_active",false) or state.get("scratch_sweeping",false):
		if state.get("scratch_discard_drag_progress",0.0) > 0.0: return
		var point: Vector2 = state.scratch_last_pointer
		var radius := float(scratch.get("brush_radius",15.0))
		if art_frame.grow(radius).has_point(point):
			_coin(surface,point,radius)
	if not state.get("scratch_reduce_motion",false):
		_flecks(surface,state.get("scratch_spray",[]))


# Keep the contact edge at the pointer so you can see the fresh print below it.
static func _coin(surface, point: Vector2, radius: float) -> void:
	var center := point + Vector2(radius*0.24,-radius*0.78)
	var brass := Color("#a9612e")
	surface.draw_arc(point,radius*0.82,0.15,PI-0.15,14,Color(Trim.IVORY,0.68),1.0)
	surface.draw_circle(center+Vector2(2,4),radius+1,Trim.SHADOW)
	surface.draw_circle(center+Vector2(0,2),radius,brass)
	surface.draw_circle(center,radius,Trim.GOLD)
	surface.draw_arc(center,radius-1,PI,TAU,16,Trim.IVORY,2)
	for i in 16:
		var dir := Vector2.from_angle(i*TAU/16)
		surface.draw_line(center+dir*radius*0.78,center+dir*radius*0.91,brass,1)
	surface.draw_circle(center,radius*0.68,brass,false,1)
	Trim.diamond(surface,center,Vector2(0.36,0.52)*radius,brass)
	Trim.diamond(surface,center-Vector2(0,1),Vector2(0.22,0.33)*radius,Trim.IVORY)


func _flecks(surface, flakes: Array) -> void:
	var now := Time.get_ticks_msec()
	for chip: Dictionary in flakes:
		var t := float(now-chip.born)/FLAKE_MSEC
		if t >= 1.0: continue
		var offset := Vector2(chip.vx*t, chip.vy*t+36*t*t)
		var p := Vector2(chip.x,chip.y)+offset
		var v := Vector2.from_angle(chip.vx+6*t)*float(chip.r)*(1.0-t)
		var color := _base.lerp(Color.WHITE,0.78) if chip.vx > 0.0 else _glint
		surface.draw_line(p-v+Vector2.DOWN,p+v+Vector2.DOWN,Trim.SHADOW,2)
		surface.draw_line(p-v,p+v,Color(color,1.0-t*t),1.5)


static func style_id(ticket: Dictionary) -> String:
	return "%s_integrated_security_foil" % str(ticket.get("type_id", "ticket"))


func clear() -> void:
	if _batch == null:
		return
	_batch = null
	_mask = []
	_regions = []
	_peeks = []
	_region_batches.clear()
	_row_batches.clear()


func _build_batch(changed: Rect2i) -> void:
	var colors := _foil_colors(_palette)
	_base = colors[0]
	var dark: Color = colors[1]
	_glint = colors[2]
	var buffer := PackedFloat32Array()
	for region_value in _regions:
		if region_value is Dictionary:
			_append_region(buffer, region_value, dark, changed)
	if _batch == null:
		_batch = MultiMesh.new()
		_batch.transform_format = MultiMesh.TRANSFORM_2D
		_batch.use_colors = true
		_batch.mesh = _make_unit_quad()
		if _white_texture == null:
			var pixel := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			pixel.fill(Color.WHITE)
			_white_texture = ImageTexture.create_from_image(pixel)
	_batch.instance_count = int(buffer.size() / 12.0)
	if not buffer.is_empty():
		_batch.buffer = buffer


static func _make_unit_quad() -> ArrayMesh:
	# Keep the same centered unit quad so the foil's instance transforms stay identical.
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0.5, -0.5, 0.0),
		Vector3(-0.5, -0.5, 0.0),
		Vector3(0.5, 0.5, 0.0),
		Vector3(-0.5, 0.5, 0.0),
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
		Vector2(1.0, 0.0),
		Vector2(0.0, 0.0),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _append_region(buffer: PackedFloat32Array, region: Dictionary, dark: Color, changed: Rect2i) -> void:
	var columns := _dimensions.x
	var rows := _dimensions.y
	var art_frame := _art_frame
	var values: Array = region.get("art_rect", []) if typeof(region.get("art_rect", [])) == TYPE_ARRAY else []
	if values.size() < 4:
		return
	var column_start := clampi(ceili(float(values[0]) * columns - 0.5), 0, columns)
	var column_end := clampi(ceili((float(values[0]) + float(values[2])) * columns - 0.5), column_start, columns)
	var row_start := clampi(ceili(float(values[1]) * rows - 0.5), 0, rows)
	var row_end := clampi(ceili((float(values[1]) + float(values[3])) * rows - 0.5), row_start, rows)
	# A coin pass usually misses most spots. Keep their rows together
	# in print order until a stroke or reveal reaches them.
	var bounds := Rect2i(column_start, row_start, column_end - column_start, row_end - row_start)
	if not bounds.intersects(changed) and _region_batches.has(bounds):
		buffer.append_array(_region_batches[bounds])
		return
	var start := buffer.size()
	var sample_size := Vector2(art_frame.size.x / float(columns), art_frame.size.y / float(rows))
	# Let the original print show through without scratching the physical ticket.
	var opacity := 1.0
	for peek: Dictionary in _peeks:
		if int(peek.get("index", -1)) == int(region.spot_index):
			opacity = 0.42
			break
	var outside := column_start >= changed.end.x or column_end <= changed.position.x
	for row in range(row_start, row_end):
		var key := Vector3i(column_start, column_end, row)
		var cached: Array = _row_batches.get(key, [])
		if not cached.is_empty() and (outside or row < changed.position.y or row >= changed.end.y):
			buffer.append_array(cached[1])
			continue
		var offset := row * columns
		var samples := _mask.slice(offset + column_start, offset + column_end)
		if not cached.is_empty() and cached[0] == samples:
			buffer.append_array(cached[1])
			continue
		var row_buffer := PackedFloat32Array()
		var column := 0
		while column < samples.size():
			var alpha_bucket := _alpha_bucket(int(samples[column]))
			if alpha_bucket <= 0:
				column += 1
				continue
			var run_start := column
			column += 1
			while column < samples.size() and _alpha_bucket(int(samples[column])) == alpha_bucket:
				column += 1
			var alpha := float(alpha_bucket) / 32.0 * opacity
			var run_rect := Rect2(
				art_frame.position + Vector2(float(column_start + run_start) * sample_size.x, float(row) * sample_size.y),
				Vector2(float(column - run_start) * sample_size.x + 0.20, sample_size.y + 0.20)
			)
			_append_run(row_buffer, run_rect, row, alpha, dark)
		_row_batches[key] = [samples, row_buffer]
		buffer.append_array(row_buffer)
	if _sweeping:
		_region_batches[bounds] = buffer.slice(start)


func _append_run(buffer: PackedFloat32Array, rect: Rect2, row: int, alpha: float, dark: Color) -> void:
	# Material variation is anchored to the ticket row, never to the start of a run.
	var phase := posmod(row,12)
	var grain := float(posmod(row*19,13))/12.0
	var shine := 0.5+0.5*sin(float(row)*0.32)
	var coat := _base.lerp(dark,0.21*grain).lerp(_glint,0.34*shine)
	_append_quad(buffer, rect, Color(coat.r, coat.g, coat.b, alpha))
	# Clip the diagonal reflection to each surviving run of foil.
	var glint_start := _art_frame.position.x+fposmod(row*1.6,76.0)-76.0
	var x := glint_start+floorf((rect.position.x-glint_start)/76.0)*76.0
	while x < rect.end.x:
		var left := maxf(x,rect.position.x)
		var width := minf(x+13.0,rect.end.x)-left
		if width > 0.0:
			_append_quad(buffer,Rect2(left,rect.position.y,width,rect.size.y),Color(_glint,0.22*alpha))
		x += 76.0
	if phase == 0 or phase == 6:
		var line_color := _glint if phase == 0 else dark
		line_color.a = (0.20 if phase == 0 else 0.14) * alpha
		_append_quad(buffer, Rect2(rect.position - Vector2(0, 0.5), Vector2(rect.size.x, 1)), line_color)


static func _append_quad(buffer: PackedFloat32Array, rect: Rect2, color: Color) -> void:
	var center := rect.get_center()
	buffer.append(rect.size.x)
	buffer.append(0.0)
	buffer.append(0.0)
	buffer.append(center.x)
	buffer.append(0.0)
	buffer.append(rect.size.y)
	buffer.append(0.0)
	buffer.append(center.y)
	buffer.append(color.r)
	buffer.append(color.g)
	buffer.append(color.b)
	buffer.append(color.a)


static func _foil_colors(palette: Dictionary) -> Array:
	# Keep unbroken latex distinct from both cream paper and dark printed art.
	var latex := Color(str(palette.get("latex","#aeb3bd")))
	var accent := Color(str(palette.get("accent","#b44961")))
	var base := Color("#a6b4c3").lerp(latex,0.17)
	return [base,Color("#39485c").lerp(accent,0.13),Color("#f4fcff")]


static func _alpha_bucket(alpha: int) -> int:
	if alpha <= 0:
		return 0
	return clampi(ceili(float(alpha) / 8.0), 1, 32)
