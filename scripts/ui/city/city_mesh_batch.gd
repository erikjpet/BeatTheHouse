@tool
extends RefCounted

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const SLOTS := [&"facade", &"facade_b", &"facade_c", &"facade_d"]
var materials := {}
var source_parts := {}

# Keep the original triangles, vertex colors, normals, and repeating UVs.
# UV2 carries a texture slot and lighting mode for each triangle.
func combine(source: ArrayMesh) -> ArrayMesh:
	if source.get_surface_count() < 2:
		return source
	var parts := _parts(source)
	if parts.is_empty():
		return source
	var result := _join(parts)
	result.resource_name = source.resource_name
	return result


func combine_sector(sources: Array, origin: Vector3) -> ArrayMesh:
	var by_material := {}
	for item: MeshInstance3D in sources:
		var pose := item.transform
		pose.origin -= origin
		var item_parts := _parts(item.mesh)
		if item_parts.is_empty():
			return null
		for part: Array in item_parts:
			var material: BaseMaterial3D = part[0]
			if not by_material.has(material):
				by_material[material] = []
			by_material[material].append([material, part[1], pose])
	# Finish each texture together to fit several kinds of street furniture in a draw.
	var parts := []
	for group: Array in by_material.values():
		parts.append_array(group)
	return _join(parts)


func _parts(source: ArrayMesh) -> Array:
	if not source_parts.has(source):
		source_parts[source] = _read_parts(source)
	return source_parts[source]


func _read_parts(source: ArrayMesh) -> Array:
	if source.get_blend_shape_count() > 0:
		return []
	var parts := []
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var material := source.surface_get_material(i) as BaseMaterial3D
		if not material or source.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return []
		for slot in Mesh.ARRAY_MAX:
			if slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
				if arrays[slot] == null:
					return []
			elif slot not in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV] and arrays[slot] != null:
				return []
		parts.append([material, arrays, Transform3D.IDENTITY])
	return parts


func _join(parts: Array) -> ArrayMesh:
	var result := ArrayMesh.new()
	var i := 0
	while i < parts.size():
		var textures: Array[Texture2D] = []
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var coords := PackedVector2Array()
		var tags := PackedVector2Array()
		var indices := PackedInt32Array()
		while i < parts.size():
			var part: BaseMaterial3D = parts[i][0]
			var texture := part.albedo_texture
			var slot := textures.find(texture) if texture else -1
			if texture and slot < 0:
				if textures.size() == SLOTS.size():
					break
				slot = textures.size()
				textures.append(texture)
			var arrays: Array = parts[i][1]
			var pose: Transform3D = parts[i][2]
			var offset := vertices.size()
			var source_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			if pose != Transform3D.IDENTITY:
				source_vertices = source_vertices.duplicate()
				source_normals = source_normals.duplicate()
				var normal_basis := pose.basis.inverse().transposed()
				for j in source_vertices.size():
					source_vertices[j] = pose * source_vertices[j]
					source_normals[j] = (normal_basis * source_normals[j]).normalized()
			vertices.append_array(source_vertices)
			normals.append_array(source_normals)
			colors.append_array(arrays[Mesh.ARRAY_COLOR])
			if arrays[Mesh.ARRAY_TEX_UV] != null:
				coords.append_array(arrays[Mesh.ARRAY_TEX_UV])
			else:
				coords.resize(vertices.size())
			var flags := 1 if part.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED else 0
			if part.resource_name in Palette.WINDOW_ATLASES:
				flags = 2
			var part_tags := PackedVector2Array()
			part_tags.resize(vertices.size() - offset)
			part_tags.fill(Vector2(slot, flags))
			tags.append_array(part_tags)
			var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if offset != 0:
				triangles = triangles.duplicate()
				for j in triangles.size():
					triangles[j] += offset
			indices.append_array(triangles)
			i += 1
		var joined := []
		joined.resize(Mesh.ARRAY_MAX)
		joined[Mesh.ARRAY_VERTEX] = vertices
		joined[Mesh.ARRAY_NORMAL] = normals
		joined[Mesh.ARRAY_COLOR] = colors
		joined[Mesh.ARRAY_TEX_UV] = coords
		joined[Mesh.ARRAY_TEX_UV2] = tags
		joined[Mesh.ARRAY_INDEX] = indices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined)
		if not materials.has(textures):
			var paint := ShaderMaterial.new()
			paint.shader = Palette.OVERVIEW
			paint.set_shader_parameter("surface_tags", true)
			for slot in textures.size():
				paint.set_shader_parameter(SLOTS[slot], textures[slot])
			materials[textures] = paint
		result.surface_set_material(result.get_surface_count() - 1, materials[textures])
	return result
