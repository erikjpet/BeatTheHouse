extends Node3D

var bodies := {}
var walk_head: MeshInstance3D
var mode := ""

func _ready() -> void:
	# A thin locator keeps the traveler readable between towers without lifting
	# the vehicle or its route above the street.
	var locator := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 3.2
	ring.outer_radius = 3.56
	ring.rings = 32
	ring.ring_segments = 5
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.no_depth_test = true
	light.render_priority = 5
	light.albedo_color = Color("#a2fff3", .84)
	ring.material = light
	locator.mesh = ring
	locator.position.y = .27
	add_child(locator)
	for kind in ["walk","taxi","bus","night_cab"]:
		var body := Node3D.new()
		add_child(body)
		bodies[kind] = body
		body.visible = false
		if kind == "walk":
			_box(body,Vector3(0,1.1,0),Vector3(.9,1.5,.7),Color("#4cebe0"))
			walk_head = _box(body,Vector3(0,2.3,0),Vector3(.66,.68,.62),Color("#ffe0b1"))
		else:
			var bus: bool = kind == "bus"
			var length := 8.2 if bus else 4.1
			var width := 2.45 if bus else 1.82
			var color := Color("#68d7c7") if bus else (Color("#e4a5ef") if kind == "night_cab" else Color("#ffca63"))
			_box(body,Vector3(0,.82,0),Vector3(width,1.1,length),color)
			_box(body,Vector3(0,1.70,0),Vector3(width*.89,.83,length*(.91 if bus else .5)),Color("#506c83"))
			_box(body,Vector3(0,2.17,0),Vector3(width*.9,.18,length*(.94 if bus else .35)),color)
			for side: float in [-1.,1.]:
				_box(body,Vector3(side*width*.33,.83,-length*.51),Vector3(.4,.28,.12),Color("#fff5be"))
				for axle: float in [-.32,.32]:
					_box(body,Vector3(side*width*.49,.48,length*axle),Vector3(.23,.68,.7),Color("#24263b"))

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	shape.material = paint
	result.mesh = shape
	parent.add_child(result)
	result.position = at
	return result

func move_to(point: Vector3, ahead: Vector3, kind: String, distance: float) -> void:
	if mode != kind:
		mode = kind
		for key in bodies:
			bodies[key].visible = key == mode
	position = point
	if point.distance_squared_to(ahead) > .001:
		rotation.y = atan2(point.x-ahead.x,point.z-ahead.z)
	if mode == "walk":
		bodies.walk.position.y = absf(sin(distance*1.1))*.24
