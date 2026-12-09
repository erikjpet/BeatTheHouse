extends MeshInstance3D

const NEON := preload("res://scripts/ui/city/neon_route.gdshader")
const OCCLUDED := preload("res://scripts/ui/city/neon_route_occluded.gdshader")
var path := Curve3D.new()
var ends := PackedFloat32Array()
var modes := PackedStringArray()
var streets := PackedStringArray()
var neon := ShaderMaterial.new()
var occluded := ShaderMaterial.new()
var street_labels: Array[Label3D] = []

func _init() -> void:
	neon.shader = NEON
	occluded.shader = OCCLUDED
	occluded.render_priority = 2
	neon.next_pass = occluded
	material_override = neon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_trip(legs: Array, reduce_motion: bool) -> void:
	for label in street_labels:
		label.hide()
		label.queue_free()
	street_labels.clear()
	path.clear_points()
	ends.clear()
	streets.clear()
	modes.clear()
	mesh = null
	for leg: Array in legs:
		for p: Array in leg[2]:
			var point := Vector3(p[0], 0.58, p[1])
			if path.point_count == 0 or point.distance_squared_to(path.get_point_position(path.point_count - 1)) > 0.0004:
				path.add_point(point)
		ends.append(path.get_baked_length())
		streets.append(leg[0])
		modes.append(leg[1])
	if path.point_count < 2:
		return
	for material in [neon, occluded]:
		material.set_shader_parameter("motion", 0.0 if reduce_motion else 1.0)
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var distance := 0.0
	for i in path.point_count:
		var point := path.get_point_position(i)
		var before := path.get_point_position(maxi(0,i-1))
		var after := path.get_point_position(mini(i+1,path.point_count-1))
		var incoming := (point-before).normalized() if i > 0 else (after-point).normalized()
		var outgoing := (after-point).normalized() if i+1 < path.point_count else incoming
		var side := (incoming+outgoing).cross(Vector3.UP).normalized()
		if side.is_zero_approx():
			side = outgoing.cross(Vector3.UP)
		# Miter the outside edge, with a limit for hairpin turns.
		side *= 3.0 / maxf(0.55, absf(side.dot(outgoing.cross(Vector3.UP))))
		distance += point.distance_to(before)
		for sign_value: float in [-1.0,1.0]:
			strip.set_uv(Vector2(sign_value,distance))
			strip.add_vertex(point + side * sign_value)
	mesh = strip.commit()
	_place_street_names()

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
