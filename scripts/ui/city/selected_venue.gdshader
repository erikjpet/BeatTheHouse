shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// A single wash follows the actual walls, roof, canopy and signage.
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = mix(vec3(1.0, 0.68, 0.22), vec3(1.0, 0.94, 0.60), rim);
	ALPHA = 0.33 + 0.49 * rim;
}
