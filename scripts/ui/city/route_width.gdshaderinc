// UV.x selects the bank. UV2 stores the incoming and outgoing street bearings.
uniform float half_width_px = 12.0;
#ifdef CITY_ROUTE_OCCLUDED
uniform float route_depth_bias = 0.000012;
#endif

vec2 projected_normal(float bearing, mat4 world_to_clip, vec2 viewport) {
	vec4 direction = world_to_clip * vec4(cos(bearing), 0.0, sin(bearing), 0.0);
	vec2 tangent = normalize(direction.xy * viewport);
	return vec2(-tangent.y, tangent.x);
}

void vertex() {
	mat4 to_clip = PROJECTION_MATRIX * MODELVIEW_MATRIX;
	vec2 before = projected_normal(UV2.x, to_clip, VIEWPORT_SIZE);
	vec2 after = projected_normal(UV2.y, to_clip, VIEWPORT_SIZE);
	vec2 join = before + after;
	vec2 miter = dot(join, join) > 0.0001 ? normalize(join) : after;
	float width = half_width_px / max(0.55, dot(miter, after));
	vec4 clip = to_clip * vec4(VERTEX, 1.0);
	clip.xy += miter * UV.x * width * 2.0 * clip.w / VIEWPORT_SIZE;
#ifdef CITY_ROUTE_OCCLUDED
	// Keep the reverse-Z tolerance of the occluded glow in window-depth
	// units. The inverted hardware test can use the live depth attachment.
	clip.z += route_depth_bias * (1.0 - CLIP_SPACE_FAR) * clip.w;
#endif
	POSITION = clip;
}
