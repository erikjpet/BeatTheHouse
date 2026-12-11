@tool
extends RefCounted

const OVERVIEW := preload("res://scripts/ui/city/city_overview.gdshader")
const FADED := preload("res://scripts/ui/city/city_faded.gdshader")
const WINDOW_ATLASES := ["Office curtain","Apartment lights","Broadcast glass"]

# Full night through 06:00 and from 20:00, matching the travel cinematics.
static func night_mix(clock_minutes: float) -> float:
	var hour := fposmod(clock_minutes, 1440.0) / 60.0
	return 1.0 - smoothstep(6.0, 8.0, hour) + smoothstep(18.0, 20.0, hour)

static func surface(original: BaseMaterial3D, opacity := 1.0, venue := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FADED if opacity < 1.0 else OVERVIEW
	if opacity < 1.0:
		material.set_shader_parameter("opacity", opacity)
	if venue:
		material.set_shader_parameter("venue_contrast", 1.16)
	if original.albedo_texture:
		material.set_shader_parameter("facade",original.albedo_texture)
	material.set_shader_parameter("luminous",original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	material.set_shader_parameter("window_glass",original.resource_name in WINDOW_ATLASES)
	return material
