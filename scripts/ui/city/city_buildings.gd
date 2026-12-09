extends RefCounted

var buildings: Array[MeshInstance3D] = []
var bounds: Array[AABB] = []
var leases := {}
var baseline := {}
var faded := {}
var ghost_materials := {}

func register(city: Node3D) -> void:
	for item in city.find_children("*","MeshInstance3D",true,false):
		var building := item as MeshInstance3D
		var title := String(building.name)
		if title.begins_with("Lease "):
			leases[title.trim_prefix("Lease ")] = building
			baseline[building] = building.position
		# Large survey-wide batches contain road markings, public passages and
		# terrain. They are ground-level and must never fade as a single object.
		var box := building.global_transform * building.get_aabb()
		if building.mesh != null and box.size.y > 1.8 and maxf(box.size.x,box.size.z) < 135:
			buildings.append(building)
			bounds.append(box)

func place(survey: RefCounted) -> void:
	for key in leases:
		var lot: Dictionary = survey.data.sites[key]
		var dest: Dictionary = survey.data.sites[survey.assigned[key]]
		leases[key].position = baseline[leases[key]] + Vector3(dest.ref[0]-lot.ref[0],0,dest.ref[1]-lot.ref[1])
	for i in buildings.size():
		bounds[i] = buildings[i].global_transform * buildings[i].get_aabb()

func reveal(survey: RefCounted, archetype: String, toward_camera: Vector3) -> void:
	var next := {}
	var lot: Dictionary = survey.site(archetype)
	if not lot.is_empty():
		var selected: MeshInstance3D = leases.get(survey.venue(archetype))
		var ref: Array = lot.ref
		var focus_box := AABB(Vector3(ref[0]-6,0,ref[1]-5),Vector3(12,11,10))
		if selected:
			focus_box = selected.global_transform * selected.get_aabb()
		var center := focus_box.get_center()
		var right := Vector3.UP.cross(toward_camera).normalized()
		var width := absf(right.x)*focus_box.size.x + absf(right.z)*focus_box.size.z
		var samples := PackedVector3Array()
		for across: float in [-0.4,0.0,0.4]:
			for height: float in [.12,.45,.78]:
				var point := center + right*width*across
				point.y = focus_box.position.y + focus_box.size.y*height
				samples.append(point)
		for i in buildings.size():
			var building := buildings[i]
			if building == selected or (survey.venue(archetype) == "queen" and String(building.name).begins_with("Delta Queen")) or (survey.venue(archetype) == "room" and String(building.name).begins_with("Motel west wing")):
				continue
			var box := bounds[i]
			for point in samples:
				if not box.has_point(point) and box.intersects_segment(point, point+toward_camera*1100.0) != null:
					next[building] = true
					break
	for item in faded:
		if not next.has(item):
			for surface in item.mesh.get_surface_count():
				item.set_surface_override_material(surface,null)
	for item in next:
		if faded.has(item):
			continue
		for surface in item.mesh.get_surface_count():
			var original: Material = item.mesh.surface_get_material(surface)
			if original is BaseMaterial3D:
				if not ghost_materials.has(original):
					var ghost: BaseMaterial3D = original.duplicate()
					ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					ghost.albedo_color.a = 0.10
					ghost_materials[original] = ghost
				item.set_surface_override_material(surface,ghost_materials[original])
	faded = next
