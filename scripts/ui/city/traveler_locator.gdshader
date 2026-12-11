shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;

uniform vec4 mint : source_color = vec4(0.41, 1.0, 0.85, 1.0);
uniform vec4 casing : source_color = vec4(0.03, 0.08, 0.15, 1.0);

void vertex() {
	vec4 center = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	// Fit around the vehicle at street zoom. Hold a visible footprint on departure.
	float radius_px = clamp(2.5 * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y, 16.0, 38.0);
	center.xy += VERTEX.xy * 4.0 * radius_px * center.w / VIEWPORT_SIZE;
	POSITION = center;
}

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float aa = max(fwidth(radius), 0.01);
	float ring_distance = abs(radius - 0.79);
	ALBEDO = mix(mint.rgb, casing.rgb, smoothstep(0.065 - aa, 0.075 + aa, ring_distance));
	ALPHA = 1.0 - smoothstep(0.13 - aa, 0.13 + aa, ring_distance);
}
