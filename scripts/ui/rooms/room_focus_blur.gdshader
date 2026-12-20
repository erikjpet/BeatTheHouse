shader_type canvas_item;
render_mode unshaded;
uniform sampler2D room_screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform bool seated = false;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 step_uv = SCREEN_PIXEL_SIZE * 2.2 * strength;
	vec3 center = texture(room_screen, uv).rgb;
	vec3 soft = center * 0.32;
	soft += texture(room_screen, uv + vec2(step_uv.x, step_uv.y)).rgb * 0.17;
	soft += texture(room_screen, uv + vec2(-step_uv.x, step_uv.y)).rgb * 0.17;
	soft += texture(room_screen, uv + vec2(step_uv.x, -step_uv.y)).rgb * 0.17;
	soft += texture(room_screen, uv - step_uv).rgb * 0.17;
	float peripheral = smoothstep(0.64, 0.9, UV.x);
	vec3 room = mix(soft, center, peripheral * 0.72);
	if (seated) {
		// Recede the room fixtures visible beside the fitted table.
		float sides = smoothstep(0.70, 0.92, abs(2.0 * UV.x - 1.0));
		room *= 1.0 - sides * smoothstep(0.06, 0.48, UV.y) * 0.78;
	}
	COLOR = vec4(mix(center, room * mix(0.73, 0.91, peripheral), strength), 1.0);
}
