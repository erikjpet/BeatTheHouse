shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_inverted, blend_mix;

#define CITY_ROUTE_OCCLUDED
#include "res://scripts/ui/city/route_width.gdshaderinc"

uniform vec4 line_color : source_color = vec4(0.16, 0.62, 1.0, 1.0);
uniform float strength = 0.72;
uniform float motion = 1.0;

void fragment() {
	float edge = abs(UV.x);
	float pulse = 0.93 + 0.07 * cos(UV.y * 0.16 - TIME * 3.8) * motion;
	float core = 1.0 - smoothstep(0.22, 0.52, edge);
	float halo = 1.0 - smoothstep(0.36, 1.0, edge);
	ALBEDO = line_color.rgb;
	ALPHA = (0.71 * core + 0.29 * halo) * pulse * strength * guidance_opacity;
}
