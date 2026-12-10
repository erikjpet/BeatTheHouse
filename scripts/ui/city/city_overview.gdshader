shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D facade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float survey_scale = 0.0;
uniform bool luminous = false;
uniform bool window_glass = false;

// Reflectance of the night materials. Source-color uniforms work in both the
// Compatibility renderer's sRGB space and the linear lighting renderers.
uniform vec4 navy : source_color = vec4(0.31, 0.55, 1.0, 1.0);
uniform vec4 violet : source_color = vec4(0.65, 0.39, 0.97, 1.0);
uniform vec4 harbor : source_color = vec4(0.23, 0.72, 0.98, 1.0);
uniform vec4 ice : source_color = vec4(0.24, 0.88, 1.0, 1.0);
uniform vec4 orchid : source_color = vec4(0.96, 0.42, 0.93, 1.0);

void fragment() {
	vec3 ink = texture(facade, UV).rgb * COLOR.rgb;
	const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
	ROUGHNESS = 1.0;
	if (luminous) {
		// Signs, holograms and neon tubing retain their authored hues. Keep the
		// dark fields of a billboard dark so its lettering reads at a distance.
		float value = dot(ink, luma);
		vec3 sign_color = mix(vec3(value), ink, 1.0 + 0.22 * survey_scale);
		ALBEDO = vec3(0.0);
		EMISSION = max(sign_color, vec3(0.0)) * (1.0 + 0.26 * survey_scale);
	} else {
		vec3 broad = texture(facade, UV, 1.25).rgb * COLOR.rgb;
		vec3 surface = mix(ink, broad, 0.28 * survey_scale);
		float value = dot(surface, luma);
		float peak = max(max(surface.r, surface.g), max(surface.b, 0.001));
		float warmth = (surface.r - surface.b) / peak;
		float green = (surface.g - surface.r) / peak;
		vec3 tint = mix(navy.rgb, violet.rgb, smoothstep(-0.28, 0.52, warmth));
		tint = mix(tint, harbor.rgb, 0.80 * smoothstep(0.10, 0.52, green));
		ALBEDO = mix(surface, value * tint, mix(0.08, 0.91, survey_scale));

		// Only the lit panes on the three glass atlases catch this extra light.
		float pane = OUTPUT_IS_SRGB ? smoothstep(0.37, 0.82, value) : smoothstep(0.11, 0.64, value);
		vec3 window_color = mix(ice.rgb, orchid.rgb, smoothstep(-0.12, 0.48, warmth));
		EMISSION = window_glass ? window_color * pane * survey_scale * 0.36 : vec3(0.0);
	}
}
