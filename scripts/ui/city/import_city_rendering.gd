@tool
extends EditorScenePostImport

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const MeshBatch := preload("res://scripts/ui/city/city_mesh_batch.gd")
const SurfaceTiles := preload("res://scripts/ui/city/city_surface_tiles.gd")
const STREET_SECTOR := 72.0
const NEAR_WARD_DEPTH := 260.0
const DISTANT_WARD_START := 360.0
const DISTANT_WARD_CELLS := [168.0, 216.0, 240.0]

# The glTF embeds PNGs. Godot imports their full-size images, even when the
# glTF sampler requests mipmaps. Store one prefiltered pyramid per city atlas.
func prepare_material(material: BaseMaterial3D, textures: Dictionary) -> void:
	var original := material.albedo_texture
	if not original:
		return
	if not textures.has(original):
		var img := original.get_image()
		if not img:
			return
		if img.is_compressed() and img.decompress() != OK:
			return
		if not img.has_mipmaps() and img.generate_mipmaps() != OK:
			return
		var filtered := ImageTexture.create_from_image(img)
		filtered.resource_name = original.resource_name
		textures[original] = filtered
	material.albedo_texture = textures[original]
	if material.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST,BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS]:
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	else:
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

# Share materials within models, then submit nearby static scenery in small
# sectors. The furthest repeated buildings still share their geometry.
func _post_import(scene: Node) -> Object:
	var textures := {}
	var prepared_meshes := {}
	var batcher := MeshBatch.new()
	var street_sectors := {}
	var near_wards := {}
	var prepared_materials := {}
	SurfaceTiles.split(scene)
	var models := scene.find_children("*", "MeshInstance3D", true, false)
	var playable_bounds := _playable_footprint(models)
	for item: MeshInstance3D in models:
		if not item.mesh:
			continue
		if not prepared_meshes.has(item.mesh):
			for surface in item.mesh.get_surface_count():
				var source := item.mesh.surface_get_material(surface) as BaseMaterial3D
				if source and not prepared_materials.has(source):
					prepare_material(source, textures)
					prepared_materials[source] = true
			prepared_meshes[item.mesh] = batcher.combine(item.mesh) if item.mesh is ArrayMesh else item.mesh
		var extras: Dictionary = item.get_meta("extras", {})
		if extras.has("ward_chunk"):
			if playable_bounds.has_area() and item.mesh is ArrayMesh:
				var center := _model_center(item)
				if _distance_to_city(center, playable_bounds) < NEAR_WARD_DEPTH:
					_add_to_group(near_wards, [item.get_parent(), _sector_cell(center, STREET_SECTOR)], item)
		elif _is_street_scenery(item):
			var cell := _sector_cell(_model_center(item), STREET_SECTOR)
			_add_to_group(street_sectors, [item.get_parent(), cell], item)

	_build_street_sectors(scene, street_sectors, batcher)
	var baked_wards := _build_near_wards(scene, near_wards, batcher)
	var instance_groups := {}
	for item: MeshInstance3D in models:
		if not item.mesh or baked_wards.has(item):
			continue
		item.mesh = prepared_meshes[item.mesh]
		var extras: Dictionary = item.get_meta("extras", {})
		if not extras.has("ward_chunk"):
			continue
		var chunk: Variant = extras.ward_chunk
		if playable_bounds.has_area():
			var center := _model_center(item)
			var distance := _distance_to_city(center, playable_bounds)
			if distance >= DISTANT_WARD_START:
				# Keep small visibility bounds where players spend most of their
				# time. Further away, group repeated geometry across more blocks.
				var band := mini(floori((distance - DISTANT_WARD_START) / 200.0), DISTANT_WARD_CELLS.size() - 1)
				var cell := _sector_cell(center, DISTANT_WARD_CELLS[band])
				chunk = Vector3i(cell.x, band, cell.y)
		_add_to_group(instance_groups, [item.get_parent(), item.mesh, chunk], item)
	_build_ward_instances(scene, instance_groups)
	for item: MeshInstance3D in baked_wards:
		item.free()
	return scene


func _playable_footprint(models: Array[Node]) -> Rect2:
	for item: MeshInstance3D in models:
		if item.name == &"Survey terrain":
			var box := item.transform * item.get_aabb()
			return Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	return Rect2()


func _model_center(item: MeshInstance3D) -> Vector2:
	var center := (item.transform * item.get_aabb()).get_center()
	return Vector2(center.x, center.z)


func _distance_to_city(point: Vector2, bounds: Rect2) -> float:
	var gap := (bounds.position - point).max(point - bounds.end)
	return maxf(0.0, maxf(gap.x, gap.y))


func _sector_cell(center: Vector2, cell_size: float) -> Vector2i:
	return Vector2i((center / cell_size).floor())


func _add_to_group(groups: Dictionary, key: Array, item: MeshInstance3D) -> void:
	if not groups.has(key):
		groups[key] = []
	groups[key].append(item)


func _build_near_wards(scene: Node, sectors: Dictionary, batcher: MeshBatch) -> Dictionary:
	var baked := {}
	for key: Array in sectors:
		var members: Array = sectors[key]
		if members.size() < 3:
			continue
		var cell: Vector2i = key[1]
		var origin := Vector3(cell.x, 0, cell.y) * STREET_SECTOR
		var mesh := batcher.combine_sector(members, origin)
		if not mesh:
			continue
		var batch := MeshInstance3D.new()
		batch.name = "Outer ward sector %s %s" % [cell.x, cell.y]
		batch.mesh = mesh
		batch.position = origin
		batch.set_meta("city_static_batch", true)
		key[0].add_child(batch, true)
		batch.owner = scene
		for item: MeshInstance3D in members:
			baked[item] = true
	return baked


func _build_ward_instances(scene: Node, groups: Dictionary) -> void:
	var distant_meshes := {}
	var materials := {}
	for key: Array in groups:
		var items: Array = groups[key]
		var source: Mesh = key[1]
		if not distant_meshes.has(source):
			var mesh := source
			for i in mesh.get_surface_count():
				var original := source.surface_get_material(i) as BaseMaterial3D
				if not original:
					continue
				if mesh == source:
					mesh = source.duplicate() as Mesh
				if not materials.has(original):
					materials[original] = Palette.surface(original)
				mesh.surface_set_material(i, materials[original])
			distant_meshes[source] = mesh
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = distant_meshes[source]
		batch.instance_count = items.size()
		var first := items.front() as MeshInstance3D
		var origin := first.position
		var group := MultiMeshInstance3D.new()
		group.name = "Outer ward " + str(key[2]) + " " + source.resource_name
		key[0].add_child(group, true)
		group.owner = scene
		group.position = origin
		group.multimesh = batch
		var local_bounds := batch.mesh.get_aabb()
		var bounds := AABB()
		for i in items.size():
			var item := items[i] as MeshInstance3D
			var pose := item.transform
			pose.origin -= origin
			batch.set_instance_transform(i, pose)
			var box := pose * local_bounds
			bounds = box if i == 0 else bounds.merge(box)
			item.free()
		batch.custom_aabb = bounds.grow(0.01)


# Ward templates and the numbered towers and wharves are stationary even
# when neighbouring signs or rooftop effects have animation tracks.
func _is_street_scenery(item: MeshInstance3D) -> bool:
	if not item.mesh is ArrayMesh or item.has_meta("city_static_batch"):
		return false
	var title := String(item.name)
	if title.begins_with("Street walls ") or title.begins_with("Commercial frontage "):
		return true
	if title.begins_with("Ward "):
		return title.rsplit(" ", false, 1)[-1].is_valid_int()
	return (title.begins_with("Tower ") or title.begins_with("Wharf ")) and title.get_slice(" ", 1).is_valid_int()


func _build_street_sectors(scene: Node, sectors: Dictionary, batcher: MeshBatch) -> void:
	var id := 0
	for key: Array in sectors:
		var members: Array = sectors[key]
		if members.size() < 3:
			continue
		var cell: Vector2i = key[1]
		var origin := Vector3(cell.x, 0, cell.y) * STREET_SECTOR
		var mesh := batcher.combine_sector(members, origin)
		if not mesh:
			continue
		var batch := MeshInstance3D.new()
		batch.name = "Street sector %s" % id
		batch.mesh = mesh
		batch.position = origin
		batch.set_meta("street_sector_batch", id)
		batch.hide()
		key[0].add_child(batch, true)
		batch.owner = scene
		for item: MeshInstance3D in members:
			item.set_meta("street_sector_member", id)
		id += 1
