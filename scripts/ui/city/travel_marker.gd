extends Node3D

var bodies := {}
var mode := ""
var locator_material := ShaderMaterial.new()


func _ready() -> void:
	var locator := MeshInstance3D.new()
	locator_material.shader = preload("res://scripts/ui/city/traveler_locator.gdshader")
	locator_material.render_priority = 5
	locator.mesh = QuadMesh.new()
	locator.material_override = locator_material
	locator.extra_cull_margin = 20.0
	locator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	locator.position.y = 1.1
	add_child(locator)
	for kind in ["walk","taxi","bus","night_cab"]:
		var body := Node3D.new()
		add_child(body)
		bodies[kind] = body
		body.visible = false
		if kind == "walk":
			_box(body,Vector3(0,1.1,0),Vector3(.9,1.5,.7),Color("#4cebe0"))
			_box(body,Vector3(0,2.3,0),Vector3(.66,.68,.62),Color("#ffe0b1"))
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


func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> void:
	var result := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	shape.material = paint
	result.mesh = shape
	parent.add_child(result)
	result.position = at


func move_to(point: Vector3, ahead: Vector3, kind: String, distance: float) -> void:
	if mode != kind:
		mode = kind
		for key in bodies:
			bodies[key].visible = key == mode
	var pose := transform
	pose.origin = point
	if point.distance_squared_to(ahead) > 0.001:
		pose.basis = Basis(Vector3.UP, atan2(point.x - ahead.x, point.z - ahead.z))
	transform = pose
	if mode == "walk":
		bodies.walk.position.y = absf(sin(distance*1.1))*.24
