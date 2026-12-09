extends RefCounted

const OVERVIEW := preload("res://scripts/ui/city/city_overview.gdshader")
const SELECTED := preload("res://scripts/ui/city/selected_venue.gdshader")
const FIXED_VENUES := {"Motel west wing":"room", "Delta Queen":"queen",
	"Delta Queen paddle":"queen", "Beach parasols":"beach"}

var buildings: Array[MeshInstance3D] = []
var bounds: Array[AABB] = []
var leases := {}
var baseline := {}
var owners := {}
var venue_meshes := {}
var active_venues := {}
var highlighted := {}
var faded := {}
var ghost_materials := {}
var overview_materials := {}
var venue_light := ShaderMaterial.new()
var overview_amount := -1.0

func register(city: Node3D) -> void:
	venue_light.shader = SELECTED
	venue_light.render_priority = 5
	for item in city.find_children("*","MeshInstance3D",true,false):
		var building := item as MeshInstance3D
		if not building.mesh:
			continue
		var title := String(building.name)
		var owner: String = FIXED_VENUES.get(title,"")
		if title.begins_with("Lease "):
			owner = title.trim_prefix("Lease ")
			leases[owner] = building
			baseline[building] = building.position
		var box := building.global_transform * building.get_aabb()
		# Survey-wide ground and street-furniture batches have no building volume.
		# The elevated railway and cranes are individually addressable spans.
		if owner.is_empty() and (box.size.y < 1.8 or maxf(box.size.x,box.size.z) >= 135):
			continue
		buildings.append(building)
		bounds.append(box)
		if not owner.is_empty():
			owners[building] = owner
			if not venue_meshes.has(owner):
				venue_meshes[owner] = []
			venue_meshes[owner].append(building)
		_paint(building,1.0)

func place(survey: RefCounted) -> void:
	for key in leases:
		var lot: Dictionary = survey.data.sites[key]
		var dest: Dictionary = survey.data.sites[survey.assigned[key]]
		leases[key].position = baseline[leases[key]] + Vector3(dest.ref[0]-lot.ref[0],0,dest.ref[1]-lot.ref[1])
	for i in buildings.size():
		bounds[i] = buildings[i].global_transform * buildings[i].get_aabb()

func set_overview(amount: float) -> void:
	if absf(amount-overview_amount) < 0.01:
		return
	overview_amount = amount
	for mat: ShaderMaterial in overview_materials.values():
		mat.set_shader_parameter("survey_scale",amount)

func _paint(item: MeshInstance3D, opacity: float) -> void:
	for surface in item.mesh.get_surface_count():
		var original := item.mesh.surface_get_material(surface) as BaseMaterial3D
		if original == null:
			continue
		if opacity < 1.0:
			if not ghost_materials.has(opacity):
				ghost_materials[opacity] = {}
			var variants: Dictionary = ghost_materials[opacity]
			if not variants.has(original):
				var translucent := original.duplicate() as BaseMaterial3D
				translucent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				translucent.albedo_color.a = opacity
				translucent.cull_mode = BaseMaterial3D.CULL_BACK
				variants[original] = translucent
			item.set_surface_override_material(surface,variants[original])
		elif active_venues.has(owners.get(item,"")):
			item.set_surface_override_material(surface,null)
		else:
			if not overview_materials.has(original):
				var mat := ShaderMaterial.new()
				mat.shader = OVERVIEW
				if original.albedo_texture:
					mat.set_shader_parameter("facade",original.albedo_texture)
				mat.set_shader_parameter("luminous",original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
				mat.set_shader_parameter("survey_scale",maxf(0,overview_amount))
				overview_materials[original] = mat
			item.set_surface_override_material(surface,overview_materials[original])

func reveal(survey: RefCounted, stops: Array, selected: String, direction: Vector3) -> void:
	var selected_venue: String = survey.venue(selected)
	var next_highlight := {}
	for item: MeshInstance3D in venue_meshes.get(selected_venue,[]):
		next_highlight[item] = true
		item.material_overlay = venue_light
	for item: MeshInstance3D in highlighted:
		if not next_highlight.has(item):
			item.material_overlay = null
	highlighted = next_highlight

	var targets := {}
	for archetype: String in stops:
		var venue: String = survey.venue(archetype)
		if not venue_meshes.has(venue):
			continue
		if not targets.has(venue):
			targets[venue] = []
			for item: MeshInstance3D in venue_meshes[venue]:
				targets[venue].append(item.global_transform * item.get_aabb())
		var door: Vector3 = survey.pin(archetype)
		targets[venue].append(AABB(door-Vector3(1.5,2.5,1.5),Vector3(3,5,3)))

	# The survey includes unoccupied tenant slots. Only the destinations
	# present in this run should retain full contrast in the overview.
	var previous_venues := active_venues
	active_venues = {}
	for venue: String in targets:
		active_venues[venue] = true
	for venue: String in venue_meshes:
		if previous_venues.has(venue) != active_venues.has(venue):
			for item: MeshInstance3D in venue_meshes[venue]:
				if not faded.has(item):
					_paint(item,1.0)

	var next := {}
	for i in buildings.size():
		var item := buildings[i]
		if highlighted.has(item):
			continue
		var owner: String = owners.get(item,"")
		for venue: String in targets:
			if owner == venue:
				continue
			for target: AABB in targets[venue]:
				# Sweep the full roof-to-door volume towards the camera. Expanding
				# the blocker by the target half-extents reduces this to a slab test.
				var half_size := target.size * 0.5
				var box := AABB(bounds[i].position-half_size,bounds[i].size+target.size)
				var start := target.get_center()
				if box.intersects_segment(start,start+direction*1200.0) != null:
					# Both venues should read when their silhouettes overlap in browse.
					var opacity := 0.38 if targets.has(owner) and venue != selected_venue else 0.10
					next[item] = minf(next.get(item,1.0),opacity)
					break
			if next.get(item,1.0) == 0.10:
				break
	for item: MeshInstance3D in faded:
		if not next.has(item):
			_paint(item,1.0)
	for item: MeshInstance3D in next:
		if next[item] != faded.get(item,1.0):
			_paint(item,next[item])
	faded = next
