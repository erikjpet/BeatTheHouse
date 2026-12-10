@tool
extends EditorScenePostImport

const OVERVIEW := preload("res://scripts/ui/city/city_overview.gdshader")

# glTF keeps individually placed models for art tools. Only the far scenery is
# batched on import. Buildings near playable stops still participate in reveal.
func _post_import(scene: Node) -> Object:
	var chunks := {}
	var distant_meshes := {}
	var materials := {}
	for item: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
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
			var mesh := source.duplicate() as Mesh
			for i in mesh.get_surface_count():
				var original := source.surface_get_material(i) as BaseMaterial3D
				if not original:
					continue
				if not materials.has(original):
					var mat := ShaderMaterial.new()
					mat.shader = OVERVIEW
					mat.set_shader_parameter("survey_scale",0.85)
					mat.set_shader_parameter("luminous",original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
					if original.albedo_texture:
						mat.set_shader_parameter("facade",original.albedo_texture)
					materials[original] = mat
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
