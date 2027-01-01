@tool
extends EditorScenePostImport

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const MeshBatch := preload("res://scripts/ui/city/city_mesh_batch.gd")
const SurfaceTiles := preload("res://scripts/ui/city/city_surface_tiles.gd")
const Buildings := preload("res://scripts/ui/city/city_buildings.gd")
# Larger submissions for the repeated opaque street frontage. Keep the same
# limit for individual structures so long bridges and rail spans cull on their
# own bounds. The original vertices and material flags still reach the GPU.
const STREET_SECTOR := 132.0
const SCENERY_BATCH_SIZE := 384
const MAX_STREET_SCENERY_EXTENT := 88.0
const DISTANT_WARD_START := 360.0
const DISTANT_WARD_CELLS := [168.0, 216.0, 240.0]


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


func _post_import(scene: Node) -> Object:
	var textures := {}
	var prepared_meshes := {}
	var batcher := MeshBatch.new()
	var street_sectors := {}
	var prepared_materials := {}
	SurfaceTiles.split(scene)
	var models := scene.find_children("*", "MeshInstance3D", true, false)
	var playable_bounds := _playable_footprint(models)
	var players := scene.find_children("*", "AnimationPlayer", true, false)
	var player_paths: Array[NodePath] = []
	for player in players:
		player_paths.append(scene.get_path_to(player))
	scene.set_meta("city_animation_players", player_paths)
	var animated := _animated_nodes(players)
	for item: MeshInstance3D in models:
		if not item.mesh:
			continue
		for surface in item.mesh.get_surface_count():
			var source := item.mesh.surface_get_material(surface) as BaseMaterial3D
			if source and not prepared_materials.has(source):
				prepare_material(source, textures)
				prepared_materials[source] = true

	batcher.prepare(textures.values())
	scene.set_meta("city_facade_images", batcher.facade_images)
	scene.set_meta("city_facade_material", batcher.paint)
	for item: MeshInstance3D in models:
		if not item.mesh:
			continue
		var extras: Dictionary = item.get_meta("extras", {})
		if not prepared_meshes.has(item.mesh):
			var scenery := extras.has("ward_chunk") or item.has_meta("city_static_batch")
			prepared_meshes[item.mesh] = batcher.combine(item.mesh, scenery) if item.mesh is ArrayMesh else item.mesh
		if not extras.has("ward_chunk") and _is_street_scenery(item, animated):
			var cell := _sector_cell(_model_center(item), STREET_SECTOR)
			_add_to_group(street_sectors, [item.get_parent(), cell], item)

	var cutaways := _build_street_sectors(scene, street_sectors, batcher)
	var instance_groups := {}
	for item: MeshInstance3D in models:
		if not item.mesh:
			continue
		item.mesh = prepared_meshes[item.mesh]
		if item.has_meta("street_sector_member"):
			var properties := _cutaway_properties(item)
			if not properties.is_empty():
				var sector: Array = cutaways[item.get_meta("street_sector_member")]
				# Only compact the known property order. Preserve custom fields.
				sector.append(properties.values() if properties.keys() == Buildings.CUTAWAY_FIELDS else properties)
				item.free()
				continue
			item.hide()
		var extras: Dictionary = item.get_meta("extras", {})
		if not extras.has("ward_chunk"):
			continue
		var chunk: Variant = extras.ward_chunk
		if playable_bounds.has_area():
			var center := _model_center(item)
			var distance := _distance_to_city(center, playable_bounds)
			if distance >= DISTANT_WARD_START:
				var band := mini(floori((distance - DISTANT_WARD_START) / 200.0), DISTANT_WARD_CELLS.size() - 1)
				var cell := _sector_cell(center, DISTANT_WARD_CELLS[band])
				chunk = Vector3i(cell.x, band, cell.y)
		_add_to_group(instance_groups, [item.get_parent(), item.mesh, chunk], item)
	var scenery := {}
	_build_ward_instances(scene, instance_groups, scenery)
	var registration: Array[NodePath] = []
	for item: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if not _ready_scenery(item):
			registration.append(scene.get_path_to(item))
			continue
		# The registration list now separates finished scenery from runtime work.
		# Leave any additional author metadata intact.
		if not animated.has(item) and item.get_child_count() == 0:
			scenery[item] = true
		item.remove_meta("city_static_batch")
		var extras: Dictionary = item.get_meta("extras", {})
		if extras.size() == 1 and extras.has("ward_chunk"):
			item.remove_meta("extras")
	scene.set_meta("city_registration", registration)
	_pack_scenery(scene, scenery)
	return scene


# Keep consecutive static leaves together in scene order. The map can then
# instantiate them within its existing installation budget, before the reveal.
func _pack_scenery(scene: Node, scenery: Dictionary) -> void:
	var groups: Array[Node3D] = []
	var group: Node3D
	for item in scene.find_children("*", "GeometryInstance3D", true, false):
		if not scenery.has(item):
			group = null
			continue
		var parent := item.get_parent()
		if group == null or group.get_parent() != parent or group.get_child_count() >= SCENERY_BATCH_SIZE:
			group = Node3D.new()
			group.name = "Scenery %d" % groups.size()
			parent.add_child(group, true)
			parent.move_child(group, item.get_index())
			groups.append(group)
		item.owner = null
		item.reparent(group, false)
		item.owner = group
	# Capture all sibling indices before removing any of the groups.
	var batches := []
	for part in groups:
		var packed := PackedScene.new()
		if packed.pack(part) != OK:
			part.owner = scene
			for item in part.get_children():
				item.owner = scene
			continue
		batches.append([scene.get_path_to(part.get_parent()), part.get_index(), _scenery_data(packed)])
	for part in groups:
		if part.owner == null:
			part.free()
	scene.set_meta("city_scenery", batches)


# Keep only the render data for plain static leaves. If the artist adds
# any other property or behavior, preserve the complete scene instead.
func _scenery_data(packed: PackedScene) -> Variant:
	var state := packed.get_state()
	if state.get_connection_count() != 0:
		return packed
	var geometry: Array[Resource] = []
	var poses: Array[Transform3D] = []
	var baked := PackedByteArray()
	for i in range(1, state.get_node_count()):
		if state.get_node_type(i) not in [&"MeshInstance3D", &"MultiMeshInstance3D"] or not state.get_node_groups(i).is_empty():
			return packed
		var mesh: Resource
		var pose := Transform3D.IDENTITY
		var gi := GeometryInstance3D.GI_MODE_STATIC
		for j in state.get_node_property_count(i):
			var value: Variant = state.get_node_property_value(i, j)
			match state.get_node_property_name(i, j):
				&"mesh", &"multimesh": mesh = value
				&"transform": pose = value
				&"gi_mode": gi = value
				&"skeleton":
					if not value.is_empty(): return packed
				_: return packed
		if mesh == null or gi == GeometryInstance3D.GI_MODE_DYNAMIC:
			return packed
		geometry.append(mesh)
		poses.append(pose)
		baked.append(int(gi == GeometryInstance3D.GI_MODE_STATIC))
	return {"name": state.get_node_name(0), "geometry": geometry, "poses": poses, "baked": baked}


# Static batches never block a venue. Only a material conversion or a
# surface override would give register_mesh() any work to do for them.
func _ready_scenery(item: MeshInstance3D) -> bool:
	if not item.has_meta("city_static_batch") or not item.mesh or String(item.name).begins_with("Lease "):
		return false
	for i in item.mesh.get_surface_count():
		if not item.mesh.surface_get_material(i) is ShaderMaterial or item.get_surface_override_material(i):
			return false
	return true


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


func _build_ward_instances(scene: Node, groups: Dictionary, scenery: Dictionary) -> void:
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
		if items.size() == 1:
			# A single ward model needs neither an instance buffer nor the
			# instanced shader path. Keep its original world bounds and art.
			var item: MeshInstance3D = items[0]
			item.mesh = distant_meshes[source]
			item.set_meta("city_static_batch", true)
			continue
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
		scenery[group] = true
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


func _animated_nodes(players: Array[Node]) -> Dictionary:
	var nodes := {}
	for player: AnimationPlayer in players:
		var root := player.get_node_or_null(player.root_node)
		if root == null:
			continue
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			for i in animation.get_track_count():
				var path := animation.track_get_path(i).get_concatenated_names()
				var target := root if path.is_empty() else root.get_node_or_null(NodePath(path))
				if target != null:
					nodes[target] = true
	return nodes


func _is_street_scenery(item: MeshInstance3D, animated: Dictionary) -> bool:
	if not item.mesh is ArrayMesh or item.has_meta("city_static_batch"):
		return false
	var title := String(item.name)
	if title.begins_with("Lease ") or Buildings.FIXED_VENUES.has(title):
		return false
	var ancestor: Node = item
	while ancestor != null:
		if animated.has(ancestor):
			return false
		ancestor = ancestor.get_parent()
	var extent := (item.transform * item.get_aabb()).size
	return maxf(extent.x, extent.z) <= MAX_STREET_SCENERY_EXTENT


# The combined sector already draws these static leaves. Save the same
# properties Godot would pack, without instantiating a hidden node per leaf.
func _cutaway_properties(item: MeshInstance3D) -> Dictionary:
	if item.get_child_count() > 0 or item.get_script() != null or not item.get_groups().is_empty():
		return {}
	var packed := PackedScene.new()
	if packed.pack(item) != OK:
		return {}
	var state := packed.get_state()
	var properties := {&"name": item.name, &"transform": Transform3D.IDENTITY}
	for i in state.get_node_property_count(0):
		properties[state.get_node_property_name(0, i)] = state.get_node_property_value(0, i)
	return properties


func _build_street_sectors(scene: Node, sectors: Dictionary, batcher: MeshBatch) -> Array[Array]:
	var cutaways: Array[Array] = []
	var id := 0
	for key: Array in sectors:
		var members: Array = sectors[key]
		if members.size() < 3 or members.size() > MeshBatch.MAX_SECTOR_MEMBERS:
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
		cutaways.append([])
		batch.set_meta("street_cutaways", cutaways[id])
		key[0].add_child(batch, true)
		batch.owner = scene
		for index in members.size():
			var item: MeshInstance3D = members[index]
			item.set_meta("street_sector_member", id)
			item.set_meta("street_sector_index", index)
		id += 1
	return cutaways
