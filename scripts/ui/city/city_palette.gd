@tool
extends RefCounted

const OVERVIEW := preload("res://scripts/ui/city/city_overview.gdshader")
const CUTAWAY := preload("res://scripts/ui/city/city_cutaway.gdshader")
const FADED := preload("res://scripts/ui/city/city_faded.gdshader")
const WINDOW_ATLASES := ["Office curtain","Apartment lights","Broadcast glass"]


static func night_mix(clock_minutes: float) -> float:
	var hour := fposmod(clock_minutes, 1440.0) / 60.0
	return 1.0 - smoothstep(6.0, 8.0, hour) + smoothstep(18.0, 20.0, hour)


static func surface(original: Material, venue := false) -> ShaderMaterial:
	if original is ShaderMaterial and not venue:
		return original
	var material := original.duplicate() as ShaderMaterial if original is ShaderMaterial else ShaderMaterial.new()
	material.shader = OVERVIEW
	if venue:
		material.set_shader_parameter("venue_contrast", 1.16)
	if original is ShaderMaterial:
		return material
	var base := original as BaseMaterial3D
	if base.albedo_texture:
		material.set_shader_parameter("facade",base.albedo_texture)
	material.set_shader_parameter("luminous",base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	material.set_shader_parameter("window_glass",original.resource_name in WINDOW_ATLASES)
	return material


static func cutaway(original: Material, venue := false) -> ShaderMaterial:
	var paint := surface(original, venue)
	var solid := cutaway_pass(paint, CUTAWAY)
	solid.next_pass = cutaway_pass(paint, FADED)
	return solid


static func cutaway_pass(paint: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	var layer := paint.duplicate() as ShaderMaterial
	layer.shader = shader
	return layer
