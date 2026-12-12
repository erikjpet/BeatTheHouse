@tool
extends EditorScenePostImport

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const MeshBatch := preload("res://scripts/ui/city/city_mesh_batch.gd")
const STREET_SECTOR := 64.0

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

# Share surfaces within each model. The outer wards also share instances;
# buildings near playable stops retain their own transforms and opacity.
func _post_import(scene: Node) -> Object:
	var chunks := {}
	var distant_meshes := {}
	var materials := {}
	var textures := {}
	var prepared_meshes := {}
	var batcher := MeshBatch.new()
	var street_sectors := {}
	var prepared_materials := {}
	var models := scene.find_children("*","MeshInstance3D",true,false)
	for item: MeshInstance3D in models:
		if item.mesh and not prepared_meshes.has(item.mesh):
			for surface in item.mesh.get_surface_count():
				var source := item.mesh.surface_get_material(surface) as BaseMaterial3D
				if source and not prepared_materials.has(source):
					prepare_material(source,textures)
					prepared_materials[source] = true
			prepared_meshes[item.mesh] = batcher.combine(item.mesh) if item.mesh is ArrayMesh else item.mesh
		if _is_street_scenery(item):
			var bounds := item.transform * item.get_aabb()
			var mid := bounds.get_center()
			var cell := Vector2i(floori(mid.x / STREET_SECTOR), floori(mid.z / STREET_SECTOR))
			var key := [item.get_parent(), cell]
			if not street_sectors.has(key):
				street_sectors[key] = []
			street_sectors[key].append(item)
	_build_street_sectors(scene, street_sectors, batcher)

	for item: MeshInstance3D in models:
		if item.mesh:
			item.mesh = prepared_meshes[item.mesh]
		var extras: Dictionary = item.get_meta("extras",{})
		if not extras.has("ward_chunk"):
			continue
		var parent := item.get_parent()
		var key := [parent,item.mesh,extras.ward_chunk]
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(item)

	for key: Array in chunks:
		var items: Array = chunks[key]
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
				mesh.surface_set_material(i,materials[original])
			distant_meshes[source] = mesh
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = distant_meshes[source]
		batch.instance_count = items.size()
		var first := items.front() as MeshInstance3D
		var origin := first.position
		var group := MultiMeshInstance3D.new()
		group.name = "Outer ward " + str(key[2]) + " " + source.resource_name
		key[0].add_child(group,true)
		group.owner = scene
		group.position = origin
		group.multimesh = batch
		for i in items.size():
			var item := items[i] as MeshInstance3D
			var pose := item.transform
			pose.origin -= origin
			batch.set_instance_transform(i,pose)
			item.free()
	return scene

# These surveyed frontages are fixed scenery. Moving landmarks and seeded
# venue leases are kept out of the sector mesh.
func _is_street_scenery(item: MeshInstance3D) -> bool:
	var title := String(item.name)
	return item.mesh is ArrayMesh and (title.begins_with("Street walls ") \
		or title.begins_with("Commercial frontage ") \
		or (title.begins_with("Ward ") and " frontage " in title))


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
