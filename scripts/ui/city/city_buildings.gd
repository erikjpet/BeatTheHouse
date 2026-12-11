extends RefCounted

const Palette := preload("res://scripts/ui/city/city_palette.gd")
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
var surface_variants := {}
const SELECTION_LAYER := 1 << 19

func register_mesh(building: MeshInstance3D) -> void:
	if not building.mesh:
		return
	var title := String(building.name)
	var owner: String = FIXED_VENUES.get(title, "")
	if title.begins_with("Lease "):
		owner = title.trim_prefix("Lease ")
		leases[owner] = building
		baseline[building] = building.position
	_paint(building, 1.0)
	var box := building.global_transform * building.get_aabb()
	# Survey-wide ground and street-furniture batches have no building volume.
	# The elevated railway and cranes are individually addressable spans.
	if owner.is_empty() and (box.size.y < 1.8 or maxf(box.size.x, box.size.z) >= 135):
		return
	buildings.append(building)
	bounds.append(box)
	if not owner.is_empty():
		owners[building] = owner
		if not venue_meshes.has(owner):
			venue_meshes[owner] = []
		venue_meshes[owner].append(building)

func place(survey: RefCounted) -> void:
	for key in leases:
		var lot: Dictionary = survey.data.sites[key]
		var dest: Dictionary = survey.data.sites[survey.assigned[key]]
		leases[key].position = baseline[leases[key]] + Vector3(dest.ref[0]-lot.ref[0],0,dest.ref[1]-lot.ref[1])
	for i in buildings.size():
		bounds[i] = buildings[i].global_transform * buildings[i].get_aabb()

func _paint(item: MeshInstance3D, opacity: float) -> void:
	var venue := active_venues.has(owners.get(item, ""))
	# Stops and translucent blockers share the city lighting while retaining their contrast.
	var style := Vector2(opacity, 1.0 if venue else 0.0)
	if not surface_variants.has(style):
		surface_variants[style] = {}
	var materials: Dictionary = surface_variants[style]
	for surface in item.mesh.get_surface_count():
		var original := item.mesh.surface_get_material(surface)
		if not (original is BaseMaterial3D or original is ShaderMaterial):
			continue
		if not materials.has(original):
			materials[original] = Palette.surface(original, opacity, venue)
		var desired: Material = materials[original]
		var override_paint: Material = null if desired == original else desired
		if item.get_surface_override_material(surface) != override_paint:
			item.set_surface_override_material(surface, override_paint)

func reveal(survey: RefCounted, stops: Array, selected: String, direction: Vector3) -> void:
	var selected_venue: String = survey.venue(selected)
	var next_highlight := {}
	for item: MeshInstance3D in venue_meshes.get(selected_venue,[]):
		next_highlight[item] = true
		item.layers |= SELECTION_LAYER
	for item: MeshInstance3D in highlighted:
		if not next_highlight.has(item):
			item.layers &= ~SELECTION_LAYER
	highlighted = next_highlight

	var targets := {}
	for archetype: String in stops:
		var venue: String = survey.venue(archetype)
		if not venue_meshes.has(venue):
			continue
		if not targets.has(venue):
			targets[venue] = []
			# The alley is an open passage. Keep its flanking walls visible
			# unless they actually block the player-facing entrance.
			if venue != "alley":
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
				_paint(item, faded.get(item, 1.0))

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
