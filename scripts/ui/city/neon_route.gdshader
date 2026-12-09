shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform float motion = 1.0;

void fragment() {
	float edge = abs(UV.x);
	float pulse = pow(max(0.0, cos(UV.y * 0.15 - TIME * 3.8)), 5.0) * motion;
	float core = exp(-edge * edge * 68.0);
	float bloom = exp(-edge * edge * 5.5) * (1.0 - smoothstep(0.82, 1.0, edge));
	ALBEDO = mix(vec3(0.02, 0.81, 0.88), vec3(0.78, 1.0, 0.89), core);
	ALPHA = clamp(core + bloom * (0.33 + 0.38 * pulse), 0.0, 1.0);
}
