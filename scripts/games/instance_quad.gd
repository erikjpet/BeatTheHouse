extends RefCounted


static func make(size: Vector2) -> ArrayMesh:
	# ArrayMesh works in the 2D-only export profile.
	var half_size := size * 0.5
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(half_size.x, -half_size.y, 0.0),
		Vector3(-half_size.x, -half_size.y, 0.0),
		Vector3(half_size.x, half_size.y, 0.0),
		Vector3(-half_size.x, half_size.y, 0.0),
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
