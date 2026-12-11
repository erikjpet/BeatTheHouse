@tool
extends RefCounted

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const SLOTS := [&"facade", &"facade_b", &"facade_c", &"facade_d"]
var materials := {}

# The survey uses indexed triangles with vertex colors, normals and repeating UVs.
# Keep the original mesh boundaries for culling, animations and per-building fades.
# UV2 carries a texture slot and lighting mode for each triangle.
func combine(source: ArrayMesh) -> ArrayMesh:
	if source.get_surface_count() < 2 or source.get_blend_shape_count() > 0:
		return source
	var all_arrays := []
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		if not source.surface_get_material(i) is BaseMaterial3D or source.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return source
		for slot in Mesh.ARRAY_MAX:
			if slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
				if arrays[slot] == null:
					return source
			elif slot not in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV] and arrays[slot] != null:
				return source
		all_arrays.append(arrays)
	var result := ArrayMesh.new()
	result.resource_name = source.resource_name
	var i := 0
	while i < all_arrays.size():
		var textures: Array[Texture2D] = []
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var coords := PackedVector2Array()
		var tags := PackedVector2Array()
		var indices := PackedInt32Array()
		while i < all_arrays.size():
			var part := source.surface_get_material(i) as BaseMaterial3D
			var texture := part.albedo_texture
			var slot := textures.find(texture) if texture else -1
			if texture and slot < 0:
				if textures.size() == SLOTS.size():
					break
				slot = textures.size()
				textures.append(texture)
			var arrays: Array = all_arrays[i]
			var offset := vertices.size()
			vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			normals.append_array(arrays[Mesh.ARRAY_NORMAL])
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
