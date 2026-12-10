shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Keep the close-up vertex palette and lettered facades. At survey scale
// combine the tiny panes into larger tonal shapes so roads and venues read first.
uniform sampler2D facade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float survey_scale = 0.0;
uniform bool luminous = false;

void fragment() {
	vec3 texel = texture(facade, UV).rgb;
	vec3 broad = texture(facade, UV, 1.25).rgb;
	vec3 near_color = texel * COLOR.rgb;
	vec3 mass = mix(broad, vec3(0.34, 0.38, 0.46), 0.36) * COLOR.rgb;
	vec3 distant = mix(mass, vec3(0.105, 0.124, 0.16), luminous ? 0.59 : 0.34);
	vec3 color = mix(near_color, distant, survey_scale * 0.88);
	ALBEDO = luminous ? vec3(0.0) : color;
	EMISSION = luminous ? color : vec3(0.0);
	ROUGHNESS = 1.0;
}
