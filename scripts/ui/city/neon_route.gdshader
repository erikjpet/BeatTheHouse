shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 line_color : source_color = vec4(0.13,0.50,1.0,1.0);
uniform vec4 core_color : source_color = vec4(0.49,0.84,1.0,1.0);
uniform float strength = 1.0;
uniform float motion = 1.0;

void fragment() {
	float edge = abs(UV.x);
	float pulse = pow(max(0.0, cos(UV.y * 0.15 - TIME * 3.8)), 5.0) * motion;
	float core = exp(-edge * edge * 68.0);
	float bloom = exp(-edge * edge * 5.5) * (1.0 - smoothstep(0.82, 1.0, edge));
	ALBEDO = mix(line_color.rgb, core_color.rgb, core);
	ALPHA = strength * clamp(core + bloom * (0.33 + 0.38 * pulse), 0.0, 1.0);
}
