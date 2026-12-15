@tool
extends RefCounted

# These static surveys span several streets. Partition their original
# triangles so the camera can cull pavement, props and road paint by area.
const WIDE_LAYERS := {
	"Outer harbor and terraces": true,
	"Ward pavements": true,
	"Block furnishings": true,
	"Public passage fittings": true,
	"Crossings and bus stops": true,
	"Outer lane markings": true,
}
const STREET_FITTINGS := {
	"Block furnishings": true,
	"Public passage fittings": true,
	"Crossings and bus stops": true,
}
const TILE_WIDTH := 160.0
const WIDE_TRIANGLES := Vector2i(2147483647, 2147483647)
const SUPPORTED_ARRAYS := [
	Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT,
	Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX,
]


static func split(scene: Node) -> void:
	var fittings := {}
	for model: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if WIDE_LAYERS.has(String(model.name)) and model.mesh is ArrayMesh:
			_split_layer(model, scene, fittings)
	for placement: Array in fittings:
		var tiles: Dictionary = fittings[placement]
		for key: Vector2i in tiles:
			_add_panel(scene, placement, "Street fittings tile %s" % key, tiles[key])


static func _split_layer(model: MeshInstance3D, scene: Node, fittings: Dictionary) -> void:
	var tiles := {}
	for index in model.mesh.get_surface_count():
		var arrays := model.mesh.surface_get_arrays(index)
		if model.mesh.surface_get_primitive_type(index) != Mesh.PRIMITIVE_TRIANGLES:
			return
		for slot in arrays.size():
			if slot not in SUPPORTED_ARRAYS and arrays[slot] != null:
				return
		if arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_INDEX] == null:
			return
		var material := model.mesh.surface_get_material(index)
		var triangles_by_tile := _partition(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX])
		for key: Vector2i in triangles_by_tile:
			if not tiles.has(key):
				tiles[key] = []
			var compact := _compact_surface(arrays, triangles_by_tile[key])
			tiles[key].append([compact, material])
	if tiles.size() < 2:
		return

	var placement := [model.get_parent(), model.transform, model.layers, model.cast_shadow]
	var merge_fittings := STREET_FITTINGS.has(String(model.name))
	if merge_fittings and not fittings.has(placement):
		fittings[placement] = {}
	for key: Vector2i in tiles:
		if merge_fittings and key != WIDE_TRIANGLES:
			var fittings_tiles: Dictionary = fittings[placement]
			if not fittings_tiles.has(key):
				fittings_tiles[key] = []
			fittings_tiles[key].append_array(tiles[key])
		else:
			_add_panel(scene, placement, "%s tile %s" % [model.name, key], tiles[key])
	model.free()


static func _add_panel(scene: Node, placement: Array, title: String, surfaces: Array) -> void:
	var mesh := ArrayMesh.new()
	for surface: Array in surfaces:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface[0])
		mesh.surface_set_material(mesh.get_surface_count() - 1, surface[1])
	var panel := MeshInstance3D.new()
	panel.name = title
	panel.mesh = mesh
	panel.transform = placement[1]
	panel.layers = placement[2]
	panel.cast_shadow = placement[3]
	panel.set_meta("city_static_batch", true)
	var parent: Node = placement[0]
	parent.add_child(panel, true)
	panel.owner = scene


static func _partition(vertices: PackedVector3Array, indices: PackedInt32Array) -> Dictionary:
	var cells := {}
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		var extent := a.max(b).max(c) - a.min(b).min(c)
		# A bay floor or other long triangle belongs to its own mesh, so it
		# cannot expand the culling bounds of the surrounding small triangles.
		var key := WIDE_TRIANGLES
		if maxf(extent.x, extent.z) <= TILE_WIDTH:
			var centroid := (a + b + c) / (3.0 * TILE_WIDTH)
			key = Vector2i(floori(centroid.x), floori(centroid.z))
		if not cells.has(key):
			var empty: Array[int] = []
			cells[key] = empty
		var cell: Array[int] = cells[key]
		cell.append(indices[i])
		cell.append(indices[i + 1])
		cell.append(indices[i + 2])
	return cells


static func _compact_surface(source: Array, source_indices: Array[int]) -> Array:
	var source_points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var source_normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL] if source[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var source_tangents: PackedFloat32Array = source[Mesh.ARRAY_TANGENT] if source[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var source_colors: PackedColorArray = source[Mesh.ARRAY_COLOR] if source[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var source_uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV] if source[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var remap := {}

	for original in source_indices:
		if not remap.has(original):
			remap[original] = points.size()
			points.append(source_points[original])
			if not source_normals.is_empty():
				normals.append(source_normals[original])
			if not source_tangents.is_empty():
				for axis in 4:
					tangents.append(source_tangents[original * 4 + axis])
			if not source_colors.is_empty():
				colors.append(source_colors[original])
			if not source_uv.is_empty():
				uv.append(source_uv[original])
		indices.append(remap[original])

	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = points
	result[Mesh.ARRAY_INDEX] = indices
	if not normals.is_empty():
		result[Mesh.ARRAY_NORMAL] = normals
	if not tangents.is_empty():
		result[Mesh.ARRAY_TANGENT] = tangents
	if not colors.is_empty():
		result[Mesh.ARRAY_COLOR] = colors
	if not uv.is_empty():
		result[Mesh.ARRAY_TEX_UV] = uv
	return result
