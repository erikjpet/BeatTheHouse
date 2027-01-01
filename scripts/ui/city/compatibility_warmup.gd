extends SubViewport

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const StreetRoute := preload("res://scripts/ui/city/street_route.gd")
const VenueCard := preload("res://scripts/ui/city/map_venue_card.gd")

var sample := MeshInstance3D.new()
var instanced := MultiMeshInstance3D.new()
var outline := TextureRect.new()
var street_label := StreetRoute.create_street_label()
var materials: Array[Material] = []
var step := 0
var glyph_jobs: Array[Array] = []
var next_glyph_job := 0


func prepare(lighting: Environment, antialiasing: Viewport.MSAA, street: StreetRoute,
		outline_material: Material, mask: Texture2D, ui_font: Font) -> void:
	size = Vector2i(4, 4)
	world_3d = World3D.new()
	world_3d.environment = lighting
	msaa_3d = antialiasing
	var paint := StandardMaterial3D.new()
	var locator := ShaderMaterial.new()
	locator.shader = preload("res://scripts/ui/city/traveler_locator.gdshader")
	materials = [Palette.surface(paint), null,
		paint, street.neon, street.occluded, locator]
	var camera_node := Camera3D.new()
	camera_node.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_node.position.z = 4.0
	add_child(camera_node)
	camera_node.current = true
	add_child(DirectionalLight3D.new())
	var geometry := BoxMesh.new()
	sample.mesh = geometry
	add_child(sample)
	var mesh_instances := MultiMesh.new()
	mesh_instances.transform_format = MultiMesh.TRANSFORM_3D
	mesh_instances.mesh = geometry
	mesh_instances.instance_count = 1
	mesh_instances.set_instance_transform(0, Transform3D.IDENTITY)
	instanced.multimesh = mesh_instances
	instanced.hide()
	add_child(instanced)
	outline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	outline.texture = mask
	outline.size = Vector2(size)
	outline.material = outline_material
	outline.hide()
	add_child(outline)
	street_label.text = "Street"
	if OS.has_feature("web"):
		_queue_glyphs(ThemeDB.fallback_font, Vector2i(street_label.font_size, 0))
		_queue_glyphs(ThemeDB.fallback_font, Vector2i(street_label.font_size, street_label.outline_size))
		for font_size: int in [12, 13, 14]:
			_queue_glyphs(ui_font, Vector2i(font_size, 0))
		_queue_glyphs(VenueCard.DISPLAY, Vector2i(22, 0))

	street_label.hide()
	add_child(street_label)
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _queue_glyphs(font: Font, pixel_size: Vector2i) -> void:
	var rids := font.get_rids()
	if rids.is_empty():
		return
	# Fill the text atlas in small batches while the city installs. Street
	# labels and the first venue card otherwise rasterize all of their
	# glyphs and upload the atlas repeatedly in the same visible frame.
	for start in range(32, 127, 24):
		glyph_jobs.append([rids[0], pixel_size, start, mini(start + 23, 126)])
	glyph_jobs.append([rids[0], pixel_size, 183, 183])
	glyph_jobs.append([rids[0], pixel_size, 8211, 8217])


func draw_next_variant() -> bool:
	if next_glyph_job < glyph_jobs.size():
		var job: Array = glyph_jobs[next_glyph_job]
		TextServerManager.get_primary_interface().font_render_range(job[0], job[1], job[2], job[3])
		next_glyph_job += 1
	# Setting a shader prepares it on first use. Build one cutaway pass
	# per frame so both are ready for the second sample draw.
	if step == 0:
		materials[1] = Palette.cutaway_pass(materials[0], Palette.CUTAWAY)
	elif step == 1:
		materials[1].next_pass = Palette.cutaway_pass(materials[0], Palette.FADED)
	if step < materials.size():
		sample.material_override = materials[step]
	elif step == materials.size():
		sample.hide()
		instanced.material_override = materials[0]
		instanced.show()
	elif step == materials.size() + 1:
		instanced.hide()
		street_label.show()
	elif step == materials.size() + 2:
		street_label.hide()
		outline.show()
	else:
		return next_glyph_job < glyph_jobs.size()
	step += 1
	render_target_update_mode = SubViewport.UPDATE_ONCE
	return true
