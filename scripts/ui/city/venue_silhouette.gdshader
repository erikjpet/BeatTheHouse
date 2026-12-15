shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float center = texture(TEXTURE, UV).a;
	float edge = 0.0;
	if (center < 1.0) {
		vec2 d = 2.0 * TEXTURE_PIXEL_SIZE;
		float around = 0.0;
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * PI / 4.0;
			around = max(around, textureLod(TEXTURE, UV + d * vec2(cos(angle), sin(angle)), 0.0).a);
		}
		edge = max(0.0, around - center);
	}
	COLOR = vec4(0.47, 0.86, 1.0, edge * 0.98);
}
