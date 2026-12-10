@tool
extends RefCounted

const OVERVIEW := preload("res://scripts/ui/city/city_overview.gdshader")
const WINDOW_ATLASES := ["Office curtain","Apartment lights","Broadcast glass"]

static func surface(original: BaseMaterial3D, overview: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = OVERVIEW
	if original.albedo_texture:
		material.set_shader_parameter("facade",original.albedo_texture)
	material.set_shader_parameter("luminous",original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	material.set_shader_parameter("window_glass",original.resource_name in WINDOW_ATLASES)
	material.set_shader_parameter("survey_scale",overview)
	return material
