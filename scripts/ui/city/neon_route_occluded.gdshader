shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_add;

// Godot 4.6 uses reverse Z. Only opaque geometry closer than the street can
// reveal this soft trace. The bright pass uses the ordinary scene depth test.
uniform sampler2D city_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float motion = 1.0;

void fragment() {
	float front = textureLod(city_depth, SCREEN_UV, 0.0).r;
	if (front <= FRAGCOORD.z + 0.000012) { discard; }
	float edge = abs(UV.x);
	float pulse = 0.85 + 0.15 * cos(UV.y * 0.15 - TIME * 3.8) * motion;
	ALBEDO = vec3(0.10, 0.86, 0.95);
	ALPHA = (1.0 - smoothstep(0.0, 1.0, edge)) * 0.24 * pulse;
}
