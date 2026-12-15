shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec4 poses[16];
uniform vec4 ball_colors[16];
uniform sampler2D numerals : filter_linear, repeat_disable;

vec3 into_ball_space(vec3 normal, vec4 pose) {
	// Inverse of the ball's unit quaternion. Both signs give the same rotation.
	vec3 axis = -pose.xyz;
	vec3 twice_cross = 2.0 * cross(axis, normal);
	return normal + pose.w * twice_cross + cross(axis, twice_cross);
}

void fragment() {
	vec2 tile = UV * vec2(8.0, 4.0);
	ivec2 cell = ivec2(floor(tile));
	int ball = cell.x + 8 * (cell.y % 2);
	vec2 p = fract(tile) * 2.0 - 1.0;
	float radius_sq = dot(p, p);
	float depth = sqrt(max(0.0, 1.0 - radius_sq));

	// Apparent depth/width of each painted table fixes the camera elevation.
	float elevation_sin = cell.y < 2 ? 0.33 : 0.53;
	float elevation_cos = sqrt(1.0 - elevation_sin * elevation_sin);
	vec3 table_normal = vec3(p.x, -elevation_sin * p.y - elevation_cos * depth,
		-elevation_cos * p.y + elevation_sin * depth);
	vec3 local = into_ball_space(table_normal, poses[ball]);
	vec3 ivory = ball_colors[0].rgb;
	vec3 albedo = ball_colors[ball].rgb;
	if (ball == 0) {
		// Six small practice-ball spots reveal draw, follow and side spin.
		float spot = max(max(abs(local.x), abs(local.y)), abs(local.z));
		albedo = mix(albedo, vec3(0.63, 0.22, 0.18), smoothstep(0.983, 0.994, spot));
	} else {
		if (ball > 8) {
			float stripe = 1.0 - smoothstep(0.45, 0.52, abs(local.z));
			albedo = mix(vec3(0.94, 0.89, 0.80), albedo, stripe);
		}
		float plate = smoothstep(0.835, 0.87, abs(local.y));
		vec2 print_uv = vec2(local.y < 0.0 ? local.x : -local.x, -local.z);
		print_uv = clamp(0.5 + print_uv / 1.08, vec2(0.015), vec2(0.985));
		vec2 number_cell = vec2(float(ball % 4), float(ball / 4));
		float ink = texture(numerals, (number_cell + print_uv) * 0.25).r;
		albedo = mix(albedo, mix(ivory, vec3(0.13, 0.10, 0.14), ink), plate);
	}

	// The lamp lights the sphere in screen space while the ink rolls under it.
	vec3 surface = vec3(p, depth);
	float light = dot(surface, vec3(-0.40, -0.55, 0.73));
	albedo *= mix(0.72, 1.0, smoothstep(-0.40, 0.56, light));
	float glint = smoothstep(0.982, 0.998, dot(surface, vec3(-0.35, -0.46, 0.816)));
	albedo = mix(albedo, vec3(1.0, 0.97, 0.86), glint * 0.85);
	COLOR = vec4(albedo, 1.0 - smoothstep(0.935, 1.0, radius_sq));
}
