extends MeshInstance3D

const NEON := preload("res://scripts/ui/city/neon_route.gdshader")
const OCCLUDED := preload("res://scripts/ui/city/neon_route_occluded.gdshader")
const OPTION_HALF_WIDTH := 8.5
var path := Curve3D.new()
var ends := PackedFloat32Array()
var modes := PackedStringArray()
var streets := PackedStringArray()
var neon := ShaderMaterial.new()
var occluded := ShaderMaterial.new()
var street_labels: Array[Label3D] = []

var previews := MeshInstance3D.new()
var current_legs: Array = []
var preview_edges := {}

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
		label.queue_free()
	street_labels.clear()
	path.clear_points()
	ends.clear()
	streets.clear()
	modes.clear()
	mesh = null
	var points := PackedVector3Array()
	var length := 0.0
	for leg: Array in legs:
		for p: Array in leg[2]:
			var point := Vector3(p[0],0.58,p[1])
			if not points.is_empty():
				var distance := point.distance_to(points[-1])
				if distance <= 0.02:
					continue
				length += distance
			points.append(point)
			path.add_point(point)
		ends.append(length)
		streets.append(leg[0])
		modes.append(leg[1])
	if points.size() < 2:
		return
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_strip(strip,points)
	mesh = strip.commit()
	_place_street_names()

# Undirected centerline pieces shared by multiple trips are lit just once.
# Keep the selected road clear of amber, even where another trip follows it.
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
	var edges := _edges(routes)
	for key: Vector4 in _edges([selected]):
		edges.erase(key)
	if edges == preview_edges:
		return
	preview_edges = edges
	previews.mesh = null
	if edges.is_empty():
		return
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
	# Continue through bends with a miter. A new strip starts at each branch.
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for endpoint: Vector2 in adjacent:
		if adjacent[endpoint].size() != 2:
			while not adjacent[endpoint].is_empty():
				_add_strip(strip,_take_chain(adjacent,endpoint))
	# Closed rings can have no endpoints.
	for endpoint: Vector2 in adjacent:
		while not adjacent[endpoint].is_empty():
			_add_strip(strip,_take_chain(adjacent,endpoint))
	previews.mesh = strip.commit()

func _take_chain(adjacent: Dictionary,start: Vector2) -> PackedVector3Array:
	var points := PackedVector3Array([Vector3(start.x,0.56,start.y)])
	var at := start
	while not adjacent[at].is_empty():
		var next: Vector2 = adjacent[at].pop_back()
		var degree: int = adjacent[next].size()
		adjacent[next].erase(at)
		points.append(Vector3(next.x,0.56,next.y))
		at = next
		if degree != 2:
			break
	return points

func _add_strip(strip: SurfaceTool, points: PackedVector3Array) -> void:
	# Both banks share a centerline vertex. The shader projects the two street
	# bearings before joining the banks, so bends stay closed at any camera pitch.
	var length := 0.0
	var previous_bearings := Vector2.ZERO
	for i in points.size():
		var point := points[i]
		var before := points[maxi(0, i-1)]
		var after := points[mini(i+1, points.size()-1)]
		var incoming := point-before if i>0 else after-point
		var outgoing := after-point if i+1<points.size() else incoming
		var bearings := Vector2(atan2(incoming.z, incoming.x), atan2(outgoing.z, outgoing.x))
		if i>0:
			var end := length + point.distance_to(before)
			for corner: int in [0,1,2,2,1,3]:
				strip.set_uv(Vector2(-1.0 if corner%2==0 else 1.0, length if corner<2 else end))
				strip.set_uv2(previous_bearings if corner<2 else bearings)
				strip.add_vertex(before if corner<2 else point)
			length = end
		previous_bearings = bearings

func _place_street_names() -> void:
	var start := 0.0
	var placed := PackedVector3Array()
	var visited := {}
	for i in streets.size():
		if i+1 < streets.size() and streets[i+1] == streets[i]:
			continue
		var length := ends[i]-start
		var position_on_street := path.sample_baked(start+length*.5)
		start = ends[i]
		var street_name := streets[i]
		if length < 27 or visited.has(street_name) or street_name.length()>24:
			continue
		var too_close := false
		for point in placed:
			if point.distance_to(position_on_street)<34:
				too_close = true
				break
		if too_close:
			continue
		var label := Label3D.new()
		label.text = street_name
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = .105
		label.font_size = 21
		label.outline_size = 5
		label.modulate = Color("#c6f3ed")
		label.outline_modulate = Color("#142032")
		add_child(label)
		label.position = position_on_street+Vector3.UP*2.1
		street_labels.append(label)
		placed.append(position_on_street)
		visited[street_name] = true
		if placed.size()==5:
			break

func leg_at(distance: float) -> int:
	for i in ends.size():
		if distance < ends[i]:
			return i
	return maxi(0, ends.size()-1)
