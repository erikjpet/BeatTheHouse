extends MeshInstance3D

const NEON := preload("res://scripts/ui/city/neon_route.gdshader")
const OCCLUDED := preload("res://scripts/ui/city/neon_route_occluded.gdshader")
const OPTION_HALF_WIDTH := 8.5
const ROUTE_CACHE_LIMIT := 16
const STREET_LABEL_LAYER := 1 << 18

class TripVisual extends RefCounted:
	var path := Curve3D.new()
	var waypoints := PackedVector3Array()
	var ends := PackedFloat32Array()
	var modes := PackedStringArray()
	var streets := PackedStringArray()
	var mesh: Mesh
	var labels := {}

var path := Curve3D.new()
var waypoints := PackedVector3Array()
var ends := PackedFloat32Array()
var modes := PackedStringArray()
var streets := PackedStringArray()
var neon := ShaderMaterial.new()
var occluded := ShaderMaterial.new()
var street_labels: Array[Label3D] = []
var _street_labels_by_name := {}

var previews := MeshInstance3D.new()
var current_legs: Array = []
var _trip_visuals := {}
var _preview_meshes := {}


func _init() -> void:
	neon.shader = NEON
	occluded.shader = OCCLUDED
	neon.render_priority = 1
	occluded.render_priority = 2
	neon.next_pass = occluded
	material_override = neon
	extra_cull_margin = 20.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var amber := ShaderMaterial.new()
	amber.shader = NEON
	amber.render_priority = -4
	amber.set_shader_parameter("line_color",Color("#ffac32"))
	amber.set_shader_parameter("core_color",Color("#ffedaf"))
	amber.set_shader_parameter("half_width_px", OPTION_HALF_WIDTH)
	amber.set_shader_parameter("motion",0.0)
	var haze := ShaderMaterial.new()
	haze.shader = OCCLUDED
	haze.render_priority = -3
	haze.set_shader_parameter("line_color",Color("#ffc160"))
	haze.set_shader_parameter("strength", 0.60)
	haze.set_shader_parameter("half_width_px", OPTION_HALF_WIDTH)
	haze.set_shader_parameter("motion",0.0)
	amber.next_pass = haze
	previews.material_override = amber
	previews.extra_cull_margin = extra_cull_margin
	previews.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(previews)


func set_trip(legs: Array, reduce_motion: bool) -> void:
	for material in [neon, occluded]:
		material.set_shader_parameter("motion", 0.0 if reduce_motion else 1.0)
	if current_legs == legs:
		return
	current_legs = legs
	for label in street_labels:
		label.hide()
	street_labels.clear()
	var visual := prepare_trip(legs)
	path = visual.path
	waypoints = visual.waypoints
	ends = visual.ends
	streets = visual.streets
	modes = visual.modes
	mesh = visual.mesh
	for name_text: String in visual.labels:
		var label := _label_for_street(name_text)
		label.position = visual.labels[name_text]
		label.show()
		street_labels.append(label)


func prepare_trip(legs: Array) -> TripVisual:
	if _trip_visuals.has(legs):
		return _trip_visuals[legs]
	var visual := TripVisual.new()
	# Labels and rides sample positions. The rider faces the next point.
	visual.path.up_vector_enabled = false
	var points := PackedVector3Array()
	var length := 0.0
	for leg: Array in legs:
		for p: Array in leg[2]:
			var point := Vector3(p[0], 0.58, p[1])
			if not points.is_empty():
				var distance := point.distance_to(points[-1])
				if distance <= 0.02:
					continue
				length += distance
			points.append(point)
			visual.path.add_point(point)
		visual.ends.append(length)
		visual.streets.append(leg[0])
		visual.modes.append(leg[1])
	visual.waypoints = points
	if points.size() >= 2:
		var strip := SurfaceTool.new()
		strip.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_strip(strip, points)
		visual.mesh = strip.commit()
		visual.path.get_baked_length()
		visual.labels = _street_label_positions(visual)
	if _trip_visuals.size() >= ROUTE_CACHE_LIMIT:
		_trip_visuals.clear()
	_trip_visuals[legs] = visual
	return visual


func _edges(routes: Array) -> Dictionary:
	var edges := {}
	for legs: Array in routes:
		for leg: Array in legs:
			var points: Array = leg[2]
			for i in range(1,points.size()):
				var a := Vector2(points[i-1][0],points[i-1][1])
				var b := Vector2(points[i][0],points[i][1])
				if a != b:
					var key := Vector4(a.x,a.y,b.x,b.y) if a < b else Vector4(b.x,b.y,a.x,a.y)
					edges[key] = true
	return edges


func set_previews(routes: Array, selected: Array) -> void:
	var route_mesh := prepare_previews(routes, selected)
	if previews.mesh != route_mesh:
		previews.mesh = route_mesh


func preview_builders(routes: Array) -> Array[Callable]:
	var builders: Array[Callable] = []
	# Removing the selection also removes every edge it shares with another
	# route. The remaining edges keep their first appearance order.
	var all_edges := _edges(routes)
	for index in routes.size():
		var others := routes.duplicate()
		others.remove_at(index)
		builders.append(prepare_previews.bind(others, routes[index], all_edges))
	return builders


func prepare_previews(routes: Array, selected: Array, all_edges: Dictionary = {}) -> Mesh:
	var key := [routes, selected]
	if _preview_meshes.has(key):
		return _preview_meshes[key]
	var edges := all_edges.duplicate() if not all_edges.is_empty() else _edges(routes)
	for leg: Vector4 in _edges([selected]):
		edges.erase(leg)
	var route_mesh := _build_preview_mesh(edges)
	if _preview_meshes.size() >= ROUTE_CACHE_LIMIT:
		_preview_meshes.clear()
	_preview_meshes[key] = route_mesh
	return route_mesh


func _build_preview_mesh(edges: Dictionary) -> Mesh:
	if edges.is_empty():
		return null
	var adjacent := {}
	for key: Vector4 in edges:
		var a := Vector2(key.x,key.y)
		var b := Vector2(key.z,key.w)
		if not adjacent.has(a):
			adjacent[a] = []
		if not adjacent.has(b):
			adjacent[b] = []
		adjacent[a].append(b)
		adjacent[b].append(a)
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var next_vertex := 0
	for endpoint: Vector2 in adjacent:
		if adjacent[endpoint].size() != 2:
			while not adjacent[endpoint].is_empty():
				next_vertex = _add_strip(strip, _take_chain(adjacent, endpoint), next_vertex)
	for endpoint: Vector2 in adjacent:
		while not adjacent[endpoint].is_empty():
			next_vertex = _add_strip(strip, _take_chain(adjacent, endpoint), next_vertex)
	return strip.commit()


func _take_chain(adjacent: Dictionary,start: Vector2) -> PackedVector3Array:
	var points := PackedVector3Array([Vector3(start.x,0.56,start.y)])
	var at := start
	var links: Array = adjacent[at]
	while not links.is_empty():
		var next: Vector2 = links.pop_back()
		links = adjacent[next]
		var degree := links.size()
		links.erase(at)
		points.append(Vector3(next.x,0.56,next.y))
		at = next
		if degree != 2:
			break
	return points


# Each waypoint has two sides with the same bearings and distance for
# both adjoining segments. Keep each preview chain's indices separate.
func _add_strip(strip: SurfaceTool, points: PackedVector3Array, vertex: int = 0) -> int:
	var length := 0.0
	var bearing := 0.0
	for i in points.size():
		var point := points[i]
		# The previous segment's exit is this waypoint's entry.
		var incoming := bearing
		if i + 1 < points.size():
			var segment := points[i + 1] - point
			bearing = atan2(segment.z, segment.x)
		if i > 0:
			length += point.distance_to(points[i - 1])
		else:
			incoming = bearing
		strip.set_uv2(Vector2(incoming, bearing))
		strip.set_uv(Vector2(-1.0, length))
		strip.add_vertex(point)
		strip.set_uv(Vector2(1.0, length))
		strip.add_vertex(point)
		if i > 0:
			# Connect the previous pair to this one in triangle order.
			strip.add_index(vertex - 2)
			strip.add_index(vertex - 1)
			strip.add_index(vertex)
			strip.add_index(vertex)
			strip.add_index(vertex - 1)
			strip.add_index(vertex + 1)
		vertex += 2
	return vertex

func prepare_street_labels(visual: TripVisual) -> void:
	for name_text: String in visual.labels:
		_label_for_street(name_text)


func _label_for_street(name_text: String) -> Label3D:
	if not _street_labels_by_name.has(name_text):
		var label := create_street_label()
		label.text = name_text
		label.hide()
		add_child(label)
		_street_labels_by_name[name_text] = label
	return _street_labels_by_name[name_text]


func _street_label_positions(visual: TripVisual) -> Dictionary:
	var start := 0.0
	var placed := PackedVector3Array()
	var positions := {}
	for i in visual.streets.size():
		if i+1 < visual.streets.size() and visual.streets[i+1] == visual.streets[i]:
			continue
		var length := visual.ends[i]-start
		var position_on_street := visual.path.sample_baked(start+length*.5)
		start = visual.ends[i]
		var street_name := visual.streets[i]
		if length < 27 or positions.has(street_name) or street_name.length()>24:
			continue
		var too_close := false
		for point in placed:
			if point.distance_to(position_on_street)<34:
				too_close = true
				break
		if too_close:
			continue
		positions[street_name] = position_on_street + Vector3.UP * 2.1
		placed.append(position_on_street)
		if placed.size()==5:
			break
	return positions

static func create_street_label() -> Label3D:
	var label := Label3D.new()
	label.layers = STREET_LABEL_LAYER
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.105
	label.font_size = 21
	label.outline_size = 5
	label.modulate = Color("#c6f3ed")
	label.outline_modulate = Color("#142032")
	return label



func leg_at(distance: float) -> int:
	for i in ends.size():
		if distance < ends[i]:
			return i
	return maxi(0, ends.size()-1)
