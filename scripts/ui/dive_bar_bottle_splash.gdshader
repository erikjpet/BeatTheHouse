shader_type canvas_item;
render_mode unshaded;

varying flat float piece_shape;

void vertex() {
	piece_shape = INSTANCE_CUSTOM.x * 8.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge;
	float shade;
	if (piece_shape < 0.5) {
		// A tapered drop with a brighter leading edge.
		edge = 0.84 - length(vec2(p.x * (1.25 - 0.34 * p.y), p.y));
		shade = 0.94 + 0.31 * smoothstep(0.15, 0.74, p.y);
	} else if (piece_shape < 1.5) {
		edge = 0.79 - min(length(p), length((p + vec2(0.21, 0.27)) * 1.25));
		shade = 1.03 - 0.32 * p.y;
	} else if (piece_shape < 2.5) {
		// A bent sheet that narrows at the far end.
		float curve = p.y + 0.50 * p.x * p.x - 0.16 * p.x;
		edge = min(0.93 - abs(p.x), (0.54 - 0.26 * p.x) - abs(curve));
		shade = 0.82 + 0.52 * smoothstep(0.08, 0.44, -curve);
	} else if (piece_shape < 3.5) {
		edge = min(0.90 - abs(p.x), (0.46 - 0.40 * p.x) - abs(p.y + p.x * 0.22));
		shade = 0.88 + 0.54 * smoothstep(0.10, 0.40, -p.y);
	} else {
		edge = 0.96 - (abs(p.x - p.y * 0.19) + abs(p.y) * 0.77);
		shade = 1.13 - 0.40 * p.y;
	}
	COLOR = vec4(COLOR.rgb * shade, COLOR.a * smoothstep(-0.10, 0.06, edge));
}
