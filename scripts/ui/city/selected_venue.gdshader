shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// A single wash follows the actual walls, roof, canopy and signage.
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = mix(vec3(0.12, 0.52, 0.92), vec3(0.72, 0.94, 1.0), rim);
	ALPHA = 0.18 + 0.65 * rim;
}
