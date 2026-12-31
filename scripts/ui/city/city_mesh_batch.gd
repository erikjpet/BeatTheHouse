@tool
extends RefCounted

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const ARRAY_COUNT := 9
const LAYERS_PER_ARRAY := 16
const MAX_SECTOR_MEMBERS := 256
var texture_tags := {}
var source_parts := {}
var paint := ShaderMaterial.new()
var facade_images: Array[Array] = []


func prepare(atlases: Array) -> void:
	var groups := {}
	for texture: Texture2D in atlases:
		var image := texture.get_image()
		if image == null or image.is_compressed():
			continue
		var key := Vector3i(image.get_width(), image.get_height(), image.get_format())
		if not groups.has(key):
			groups[key] = []
		groups[key].append([texture, image])

	paint.shader = Palette.OVERVIEW
	paint.set_shader_parameter("surface_tags", true)
	paint.set_shader_parameter("packed_surface_tags", true)
	var slot := 0
	for group: Array in groups.values():
		if slot == ARRAY_COUNT:
			break
		if group.size() > LAYERS_PER_ARRAY:
			continue
		var images: Array[Image] = []
		for entry: Array in group:
			images.append(entry[1])
		facade_images.append(images)
		for layer in group.size():
			texture_tags[group[layer][0]] = slot * LAYERS_PER_ARRAY + layer
		slot += 1


func combine(source: ArrayMesh, scenery := false) -> ArrayMesh:
	var parts := _parts(source)
	if parts.is_empty():
		return source
	var result := _join(parts, scenery)
	result.resource_name = source.resource_name
	return result


func combine_sector(sources: Array, origin: Vector3) -> ArrayMesh:
	var parts := []
	for index in sources.size():
		var item := sources[index] as MeshInstance3D
		var pose := item.transform
		pose.origin -= origin
		var item_parts := _parts(item.mesh)
		if item_parts.is_empty():
			return null
		for part: Array in item_parts:
			parts.append([part[0], part[1], pose, index + 1])
	return _join(parts, true)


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
		if material.albedo_texture != null and not texture_tags.has(material.albedo_texture):
			return []
		for slot in Mesh.ARRAY_MAX:
			if slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
				if arrays[slot] == null:
					return []
			elif slot not in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV] and arrays[slot] != null:
				return []
		parts.append([material, arrays, Transform3D.IDENTITY])
	return parts


func _join(parts: Array, scenery: bool) -> ArrayMesh:
	var result := ArrayMesh.new()
	# Non-sector batches need only a facade and lighting. The city shader
	# uses RGB, leaving one byte per vertex for both. Keep the full field
	# for sector membership and texture banks with more than eight layers.
	var compact := true
	for part_data: Array in parts:
		var texture_tag: int = texture_tags.get(part_data[0].albedo_texture, -1)
		if part_data.size() > 3 or texture_tag % LAYERS_PER_ARRAY >= 8:
			compact = false
			break
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var coords := PackedVector2Array()
	var tags := PackedFloat32Array()
	var indices := PackedInt32Array()
	for part_data: Array in parts:
		var part: BaseMaterial3D = part_data[0]
		var texture_tag: int = texture_tags.get(part.albedo_texture, -1)
		var arrays: Array = part_data[1]
		var pose: Transform3D = part_data[2]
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
		if compact:
			# Each lighting mode gets 80 codes. Zero means no texture.
			var slot := 0 if texture_tag < 0 else 1 + (texture_tag / LAYERS_PER_ARRAY) * 8 + texture_tag % 8
			var alpha := float(flags * 80 + slot) / 255.0
			for j in range(offset, colors.size()):
				colors[j].a = alpha
		else:
			var part_tags := PackedFloat32Array()
			part_tags.resize(vertices.size() - offset)
			var member: int = part_data[3] if part_data.size() > 3 else 0
			# All 19 bits fit exactly in a float32. Opaque alpha selects this format.
			part_tags.fill((texture_tag + 1) | (flags << 8) | (member << 10))
			tags.append_array(part_tags)
		var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if offset != 0:
			triangles = triangles.duplicate()
			for j in triangles.size():
				triangles[j] += offset
		indices.append_array(triangles)

	var joined := []
	joined.resize(Mesh.ARRAY_MAX)
	joined[Mesh.ARRAY_VERTEX] = vertices
	joined[Mesh.ARRAY_NORMAL] = normals
	joined[Mesh.ARRAY_COLOR] = colors
	joined[Mesh.ARRAY_TEX_UV] = coords
	joined[Mesh.ARRAY_INDEX] = indices
	var lods := _scenery_lods(vertices, indices) if scenery else {}
	var format := 0
	if not compact:
		joined[Mesh.ARRAY_CUSTOM0] = tags
		format = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined, [], lods, format)
	result.surface_set_material(0, paint)
	return result


# Join coincident corners across UV and normal seams at import time. Remove
# small disconnected details as a whole, never individual faces of a building.
static func _root(parent: PackedInt32Array, index: int) -> int:
	while parent[index] != index:
		parent[index] = parent[parent[index]]
		index = parent[index]
	return index


static func _scenery_lods(vertices: PackedVector3Array, indices: PackedInt32Array) -> Dictionary:
	var parent := PackedInt32Array()
	parent.resize(vertices.size())
	var corners := {}
	for i in vertices.size():
		parent[i] = corners.get_or_add(vertices[i], i)
	for i in range(0, indices.size(), 3):
		var root := _root(parent, indices[i])
		parent[_root(parent, indices[i + 1])] = root
		parent[_root(parent, indices[i + 2])] = root

	var largest := PackedFloat32Array()
	largest.resize(vertices.size())
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		var root := _root(parent, indices[i])
		largest[root] = maxf(largest[root], (b - a).cross(c - a).length() * 0.5)

	var lods := {}
	var previous := indices.size()
	for edge: float in [1.5, 4.0]:
		var threshold := edge * edge * 0.5
		var detail := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			if largest[_root(parent, indices[i])] < threshold:
				continue
			detail.append(indices[i])
			detail.append(indices[i + 1])
			detail.append(indices[i + 2])
		if not detail.is_empty() and detail.size() < previous:
			lods[edge] = detail
			previous = detail.size()
	return lods
