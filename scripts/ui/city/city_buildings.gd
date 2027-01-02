extends RefCounted

const Palette := preload("res://scripts/ui/city/city_palette.gd")
const FIXED_VENUES := {"Motel west wing":"room", "Delta Queen":"queen",
	"Delta Queen paddle":"queen", "Beach parasols":"beach"}

# Each static cutaway starts as its saved properties. Its mesh takes
# the same slot on first use, keeping bounds and cell indices stable.
var buildings: Array = []
var bounds: Array[AABB] = []
var leases := {}
var baseline := {}
var owners := {}
var venue_meshes := {}
var active_venues := {}
var highlighted: Array = []
var faded := {}
var surface_variants := {}
var cutaway_texture: Texture2D
var cutaway_rect := Vector4.ZERO
var active_cutaway_passes: Array[ShaderMaterial] = []
const SELECTION_LAYER := 1 << 19
# Common packed scene fields, in the order the importer writes them.
const CUTAWAY_FIELDS := [
	&"name", &"transform", &"gi_mode", &"mesh", &"skeleton",
	&"metadata/street_sector_member", &"metadata/street_sector_index",
]
const REVEAL_CELL := 40.0
const LOW_ROOF := 40.0
const REVEAL_LENGTH := 1200.0
const REVEAL_CACHE_LIMIT := 48
const CANDIDATE_CACHE_LIMIT := 8

var street_sectors := {}
var split_sector_members := {}
var sector_masks := {}
var item_sectors := {}
var reveal_cells: Dictionary[Vector2i, PackedInt32Array] = {}
var tall_cells: Dictionary[Vector2i, PackedInt32Array] = {}
var candidate_cache := {}
var _seen_buildings := PackedByteArray()
var reveal_cache := {}
var tallest_blocker := 0.0
var _placement_seed: Variant
var _indexed_buildings := 0


# One node follows the parent for a whole group. Each mesh still has its
# own render instance, bounds, materials and LOD. Hold its resource until
# the group leaves the world, including when city installation is cancelled.
class SceneryGroup extends Node3D:
	var geometry: Array
	var poses: Array
	var baked: PackedByteArray
	var instances: Array[RID] = []
	var positioned_at: Transform3D

	func _init(source: Dictionary) -> void:
		geometry = source.geometry
		poses = source.poses
		baked = source.baked
		name = source.name
		set_notify_transform(true)

	func _notification(what: int) -> void:
		match what:
			NOTIFICATION_ENTER_WORLD:
				var scenario := get_world_3d().scenario
				var shown := is_visible_in_tree()
				instances.resize(geometry.size())
				for i in instances.size():
					var mesh: Resource = geometry[i]
					var instance := RenderingServer.instance_create2(mesh.get_rid(), scenario)
					instances[i] = instance
					RenderingServer.instance_set_layer_mask(instance, 1)
					RenderingServer.instance_geometry_set_cast_shadows_setting(instance, RenderingServer.SHADOW_CASTING_SETTING_ON)
					RenderingServer.instance_geometry_set_flag(instance, RenderingServer.INSTANCE_FLAG_USE_BAKED_LIGHT, baked[i] != 0)
					RenderingServer.instance_set_visible(instance, shown)
				_position_instances()
			NOTIFICATION_TRANSFORM_CHANGED:
				# Entering the world also queues a transform notification.
				if global_transform != positioned_at:
					_position_instances()
			NOTIFICATION_VISIBILITY_CHANGED:
				var shown := is_visible_in_tree()
				for instance in instances:
					RenderingServer.instance_set_visible(instance, shown)
			NOTIFICATION_EXIT_WORLD:
				for instance in instances:
					RenderingServer.free_rid(instance)
				instances.clear()

	func _position_instances() -> void:
		positioned_at = global_transform
		for i in instances.size():
			var pose: Transform3D = poses[i]
			RenderingServer.instance_set_transform(instances[i], positioned_at * pose)


func _can_block_venue(box: AABB) -> bool:
	return box.size.y >= 1.8 and maxf(box.size.x, box.size.z) < 135


func register_mesh(building: MeshInstance3D) -> void:
	if not building.mesh:
		return
	if building.has_meta("street_sector_batch"):
		street_sectors[building.get_meta("street_sector_batch")] = building
		var parent_pose := building.get_parent_node_3d().global_transform
		var transform_index := CUTAWAY_FIELDS.find(&"transform")
		var mesh_index := CUTAWAY_FIELDS.find(&"mesh")
		for properties in building.get_meta("street_cutaways", []):
			var pose: Transform3D = properties[transform_index] if properties is Array else properties.get(&"transform", Transform3D.IDENTITY)
			var mesh: Mesh = properties[mesh_index] if properties is Array else properties.mesh
			var box := (parent_pose * pose) * mesh.get_aabb()
			if not _can_block_venue(box):
				continue
			buildings.append(properties)
			bounds.append(box)
		if building.has_meta("street_cutaways"):
			building.remove_meta("street_cutaways")
		building.show()
		return
	if building.has_meta("street_sector_member"):
		# The sector draws this building until reveal() paints its cutaway.
		item_sectors[building] = building.get_meta("street_sector_member")
		building.hide()
	else:
		_paint(building, false)
	var title := String(building.name)
	var owner: String = FIXED_VENUES.get(title, "")
	if title.begins_with("Lease "):
		owner = title.trim_prefix("Lease ")
		leases[owner] = building
		baseline[building] = building.position
	if building.has_meta("city_static_batch"):
		return
	var box := building.global_transform * building.get_aabb()
	if owner.is_empty() and not _can_block_venue(box):
		return
	buildings.append(building)
	bounds.append(box)
	if not owner.is_empty():
		owners[building] = owner
		if not venue_meshes.has(owner):
			venue_meshes[owner] = []
		venue_meshes[owner].append(building)


# The city stays hidden until every blocker has been indexed. A different
# seed during installation moves the leases and starts the index over.
func place(survey: RefCounted, deadline := 0) -> bool:
	if deadline == 0 or _placement_seed != survey.layout_seed:
		_placement_seed = survey.layout_seed
		_indexed_buildings = 0
		for key in leases:
			var lot: Dictionary = survey.data.sites[key]
			var dest: Dictionary = survey.data.sites[survey.assigned[key]]
			leases[key].position = baseline[leases[key]] + Vector3(dest.ref[0]-lot.ref[0],0,dest.ref[1]-lot.ref[1])
		reveal_cells.clear()
		tall_cells.clear()
		candidate_cache.clear()
		reveal_cache.clear()
		tallest_blocker = 0.0
	for i in range(_indexed_buildings, buildings.size()):
		# Deferred sector members are static and have no animated ancestor.
		var item: Variant = buildings[i]
		if item is MeshInstance3D:
			bounds[i] = item.global_transform * item.get_aabb()
		var box := bounds[i]
		tallest_blocker = maxf(tallest_blocker, box.end.y)
		var first := _cell(box.position)
		var last := _cell(box.end)
		var tall_or_wide := box.end.y > LOW_ROOF or last.x - first.x > 1 or last.y - first.y > 1
		for row in range(first.y, last.y + 1):
			for col in range(first.x, last.x + 1):
				var cell := Vector2i(col, row)
				if not reveal_cells.has(cell):
					reveal_cells[cell] = PackedInt32Array()
				reveal_cells[cell].append(i)
				if tall_or_wide:
					if not tall_cells.has(cell):
						tall_cells[cell] = PackedInt32Array()
					tall_cells[cell].append(i)
		if deadline > 0 and i % 64 == 63 and Time.get_ticks_usec() >= deadline:
			_indexed_buildings = i + 1
			return false
	_indexed_buildings = buildings.size()
	return true


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / REVEAL_CELL), floori(point.z / REVEAL_CELL))


func _swept_cells(target: AABB, direction: Vector3, height: float) -> Rect2i:
	var distance := REVEAL_LENGTH
	if direction.y > 0.0:
		distance = clampf((height - target.position.y) / direction.y, 0.0, REVEAL_LENGTH)
	var swept := target.merge(AABB(target.position + direction * distance, target.size)).grow(0.01)
	var first := _cell(swept.position)
	return Rect2i(first, _cell(swept.end) - first + Vector2i.ONE)


func _blocker_candidates(target: AABB, direction: Vector3) -> PackedInt32Array:
	var cells := _swept_cells(target, direction, tallest_blocker)
	# The frontage probe allows 1.5 m clearance. Beyond that height
	# only tall buildings can still reach the ascending sight line.
	var nearby := _swept_cells(target, direction, LOW_ROOF + 1.5)
	var key := [cells, nearby]
	if candidate_cache.has(key):
		return candidate_cache[key]
	# A small roof can start one cell before the one it obstructs.
	# Visit its first cell as usual to keep cutaway creation in order.
	nearby = nearby.grow_individual(1, 1, 0, 0)
	var candidates := PackedInt32Array()
	if _seen_buildings.size() != buildings.size():
		_seen_buildings.resize(buildings.size())
	_seen_buildings.fill(0)
	for row in range(cells.position.y, cells.end.y):
		for col in range(cells.position.x, cells.end.x):
			var cell := Vector2i(col, row)
			var grid := reveal_cells if nearby.has_point(cell) else tall_cells
			if not grid.has(cell):
				continue
			for index: int in grid[cell]:
				if not _seen_buildings[index]:
					_seen_buildings[index] = 1
					candidates.append(index)
	if candidate_cache.size() >= CANDIDATE_CACHE_LIMIT:
		candidate_cache.clear()
	candidate_cache[key] = candidates
	return candidates


func frontage_clearance(point: Vector3, direction: Vector3, venue: String) -> float:
	var probe := AABB(point - Vector3(3.0, 0.5, 3.0), Vector3(6.0, 1.0, 6.0))
	var end := point + direction * REVEAL_LENGTH
	var closest := REVEAL_LENGTH
	for index: int in _blocker_candidates(probe, direction):
		var item: Variant = buildings[index]
		if owners.get(item if item is MeshInstance3D else null, "") == venue:
			continue
		var box := bounds[index]
		var hit: Variant = box.grow(1.5).intersects_segment(point, end)
		if hit != null:
			closest = minf(closest, point.distance_to(hit))
	return closest


func set_cutaway_rect(rect: Rect2) -> void:
	var pixels := Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	if pixels == cutaway_rect:
		return
	cutaway_rect = pixels
	for material in active_cutaway_passes:
		material.set_shader_parameter("venue_mask_rect", pixels)


func _paint(item: MeshInstance3D, cut_away: bool) -> void:
	var venue := active_venues.has(owners.get(item, ""))
	var style := Vector2i(int(cut_away), int(venue))
	if not surface_variants.has(style):
		surface_variants[style] = {}
	var materials: Dictionary = surface_variants[style]
	for surface in item.mesh.get_surface_count():
		var original := item.mesh.surface_get_material(surface)
		if not (original is BaseMaterial3D or original is ShaderMaterial):
			continue
		if not materials.has(original):
			if cut_away:
				var solid := Palette.cutaway(original, venue)
				var overlap := solid.next_pass as ShaderMaterial
				for material in [solid, overlap]:
					material.set_shader_parameter("venue_mask", cutaway_texture)
				materials[original] = solid
			else:
				materials[original] = Palette.surface(original, venue)
		var desired: Material = materials[original]
		var override_paint: Material = null if desired == original else desired
		if item.get_surface_override_material(surface) != override_paint:
			item.set_surface_override_material(surface, override_paint)


func set_active_stops(survey: RefCounted, stops: Array) -> void:
	var next := {}
	for stop: String in stops:
		var venue: String = survey.venue(stop)
		if venue_meshes.has(venue):
			next[venue] = true
	if active_venues == next:
		return
	var previous := active_venues
	active_venues = next
	var restyled_blocker := false
	for venue: String in venue_meshes:
		if previous.has(venue) != active_venues.has(venue):
			for item: MeshInstance3D in venue_meshes[venue]:
				# Warm roof intersections before inspection, only for stops on this map.
				if active_venues.has(venue):
					item.mesh.generate_triangle_mesh()
				var is_blocker := faded.has(item)
				_paint(item, is_blocker)
				restyled_blocker = restyled_blocker or is_blocker
	if restyled_blocker:
		_sync_active_cutaway_passes()


func reveal(survey: RefCounted, selected: String, direction: Vector3) -> void:
	var venue: String = survey.venue(selected)
	# Each mesh belongs to one venue. Orbiting only changes the blockers.
	var next_highlight: Array = venue_meshes.get(venue, [])
	if next_highlight != highlighted:
		for item: MeshInstance3D in next_highlight:
			item.layers |= SELECTION_LAYER
		for item: MeshInstance3D in highlighted:
			item.layers &= ~SELECTION_LAYER
		highlighted = next_highlight

	var targets := _reveal_targets(survey.pin(selected), venue)
	var key := [selected, direction, targets]
	if not reveal_cache.has(key):
		if reveal_cache.size() >= REVEAL_CACHE_LIMIT:
			reveal_cache.clear()
		reveal_cache[key] = _find_blockers(targets, direction)
	var next: Dictionary = reveal_cache[key]
	if next == faded:
		return
	for item: MeshInstance3D in faded:
		if not next.has(item):
			_paint(item, false)
	for item: MeshInstance3D in next:
		if not faded.has(item):
			_paint(item, true)
	_sync_sector_cutaways(next)
	faded = next
	_sync_active_cutaway_passes()


func _sync_active_cutaway_passes() -> void:
	# Only the blockers drawn for this venue sample its moving crop. Retain
	# cached materials for other venues without updating their uniforms on pans.
	var passes := {}
	for item: MeshInstance3D in faded:
		for surface in item.mesh.get_surface_count():
			var solid := item.get_surface_override_material(surface) as ShaderMaterial
			if solid != null and solid.shader == Palette.CUTAWAY:
				passes[solid] = true
				passes[solid.next_pass] = true
	active_cutaway_passes.assign(passes.keys())
	for material: ShaderMaterial in active_cutaway_passes:
		material.set_shader_parameter("venue_mask_rect", cutaway_rect)


func _reveal_targets(door: Vector3, venue: String) -> Array[AABB]:
	var targets: Array[AABB] = []
	if door != Vector3.ZERO:
		targets.append(AABB(door - Vector3(1.5, 2.5, 1.5), Vector3(3, 5, 3)))
		if venue != "alley":
			for item: MeshInstance3D in highlighted:
				targets.append(item.global_transform * item.get_aabb())
	return targets


func _find_blockers(targets: Array[AABB], direction: Vector3) -> Dictionary:
	var next := {}
	for target in targets:
		var half_size := target.size * 0.5
		var start := target.get_center()
		var end := start + direction * REVEAL_LENGTH
		for index: int in _blocker_candidates(target, direction):
			var building := bounds[index]
			var box := AABB(building.position - half_size, building.size + target.size)
			if box.intersects_segment(start, end) == null:
				continue
			var item: Variant = buildings[index]
			if item is MeshInstance3D and highlighted.has(item):
				continue
			if not item is MeshInstance3D:
				item = _instantiate_cutaway(index)
			next[item] = true
	return next


func _instantiate_cutaway(index: int) -> MeshInstance3D:
	var properties: Variant = buildings[index]
	var item := MeshInstance3D.new()
	if properties is Array:
		for i in CUTAWAY_FIELDS.size():
			item.set(CUTAWAY_FIELDS[i], properties[i])
	else:
		for key in properties:
			item.set(key, properties[key])
	var sector: int = item.get_meta("street_sector_member")
	var batch: MeshInstance3D = street_sectors[sector]
	item.hide()
	batch.get_parent().add_child(item)
	item.owner = batch.owner
	item_sectors[item] = sector
	buildings[index] = item
	return item


func _sync_sector_cutaways(next: Dictionary) -> void:
	var changed_sectors := {}
	for item: MeshInstance3D in faded:
		if item_sectors.has(item) and not next.has(item):
			var sector: int = item_sectors[item]
			split_sector_members[sector].erase(item)
			changed_sectors[sector] = true
			item.hide()
	for item: MeshInstance3D in next:
		if item_sectors.has(item) and not faded.has(item):
			var sector: int = item_sectors[item]
			if not split_sector_members.has(sector):
				split_sector_members[sector] = {}
			split_sector_members[sector][item] = true
			changed_sectors[sector] = true
			item.show()
	for sector: int in changed_sectors:
		var batch: MeshInstance3D = street_sectors[sector]
		var members: Dictionary = split_sector_members[sector]
		if members.is_empty():
			batch.material_override = null
			continue
		if not sector_masks.has(sector):
			sector_masks[sector] = batch.mesh.surface_get_material(0).duplicate()
		var paint: ShaderMaterial = sector_masks[sector]
		var hidden := PackedInt32Array()
		hidden.resize(8)
		for item: MeshInstance3D in members:
			var index: int = item.get_meta("street_sector_index")
			hidden[index / 32] |= 1 << (index % 32)
		paint.set_shader_parameter("sector_cutaway", true)
		paint.set_shader_parameter("sector_hidden", hidden)
		batch.material_override = paint
