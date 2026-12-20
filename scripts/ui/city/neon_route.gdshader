shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://scripts/ui/city/route_width.gdshaderinc"

uniform vec4 line_color : source_color = vec4(0.05, 0.43, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.59, 0.92, 1.0, 1.0);
uniform vec4 casing : source_color = vec4(0.04, 0.09, 0.18, 1.0);
uniform float motion = 1.0;

void fragment() {
	float edge = abs(UV.x);
	float pulse = pow(max(0.0, cos(UV.y * 0.16 - TIME * 3.8)), 4.0) * motion;
	float core = 1.0 - smoothstep(0.09, 0.23 + pulse * 0.09, edge);
	float body = 1.0 - smoothstep(0.40, 0.50, edge);
	float border = 1.0 - smoothstep(0.54, 0.67, edge);
	vec3 ink = mix(line_color.rgb, casing.rgb, border);
	ALBEDO = mix(ink, mix(line_color.rgb, core_color.rgb, core), body);
	float halo = (1.0 - smoothstep(0.58, 1.0, edge)) * (0.43 + 0.17 * pulse);
	ALPHA = max(halo, border * 0.98) * guidance_opacity;
}
