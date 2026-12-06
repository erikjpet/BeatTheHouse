shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tear_map : filter_linear, repeat_disable;
uniform vec2 face_size = vec2(1.0);
uniform vec2 grip = vec2(0.0);
uniform vec2 pull = vec2(0.0);
uniform float opened = 0.0;
uniform float retreat = 0.0;
uniform vec4 glow_color : source_color;
uniform float tier = 0.0;
uniform bool moving_light = true;
varying vec2 paper_uv;
varying vec4 ink;

void vertex() {
	paper_uv = VERTEX / face_size;
	ink = COLOR;
}

void fragment() {
	vec2 step_uv = 1.0 / vec2(textureSize(tear_map, 0));
	float field = texture(tear_map, paper_uv).r;
	vec2 slope = vec2(
		texture(tear_map, paper_uv + vec2(step_uv.x, 0.0)).r - texture(tear_map, paper_uv - vec2(step_uv.x, 0.0)).r,
		texture(tear_map, paper_uv + vec2(0.0, step_uv.y)).r - texture(tear_map, paper_uv - vec2(0.0, step_uv.y)).r);
	vec2 normal = slope / max(length(slope), 0.018);
	vec2 grain = paper_uv / step_uv;
	float tooth = sin(dot(grain, vec2(1.1, 0.68))) * sin(dot(grain, vec2(0.69, -1.52)));
	vec2 grip_delta = (paper_uv-grip)*face_size/face_size.x;
	float strain = exp(-dot(grip_delta,grip_delta)*30.0)*length(pull);
	float opening = mix(0.90, 0.77, smoothstep(0.0, 0.98, opened)) - 0.032*strain - 0.075*retreat;
	float distance_to_lip = field - opening + tooth * 0.013;
	// Fan creases converge on the player's pinch and relax when the hand stops.
	vec2 axis = pull / max(0.01,length(pull));
	float along = dot(grip_delta,axis);
	float across = dot(grip_delta,vec2(-axis.y,axis.x));
	float fan = across/(0.065+abs(along));
	float ridges = cos(fan*10.0+along*3.0)*exp(-abs(fan)*1.35);
	float crimp = strain*ridges;
	float fold = smoothstep(-0.31, -0.045, distance_to_lip);
	float curl = smoothstep(-0.14, -0.018, distance_to_lip);
	vec2 shift_px = (normal * (2.5+4.5*opened) * fold + pull*strain*2.5 + axis*crimp*2.0) * face_size.x / 180.0;
	vec4 paint = texture(TEXTURE, UV + dFdx(UV)*shift_px.x + dFdy(UV)*shift_px.y) * ink;
	float light = dot(normal, vec2(-0.52,-0.85));
	float crease = cos(15.5 * field + 2.0 * dot(grip_delta,pull)) * 0.12;
	paint.rgb *= 1.0 + fold*(light*0.40+crease-0.12) + crimp*0.45;
	float silver = 0.50 + light*0.31 + tooth*0.06;
	vec3 metal = mix(vec3(0.22,0.19,0.21),vec3(0.99,0.94,0.80),clamp(silver,0.0,1.0));
	paint.rgb = mix(paint.rgb, metal, curl);
	float lip = 1.0-smoothstep(0.013,0.050,abs(distance_to_lip+0.020));
	paint.rgb += vec3(0.25,0.23,0.20)*lip;
	// Light leaks between the foil banks. Only the finish roll affects its color.
	float clock = moving_light ? TIME : 0.0;
	float shimmer = 0.5 + 0.5*sin(paper_uv.x*14.0 - clock*(2.0+tier));
	float halo = smoothstep(-0.43,-0.005,distance_to_lip);
	vec3 glow = glow_color.rgb;
	if (tier>1.5) {
		glow = mix(glow,vec3(0.40,0.97,0.94),0.55*shimmer);
	}
	paint.rgb = mix(paint.rgb,glow,halo*(0.23+tier*0.07));
	float slit = smoothstep(-0.07,0.035,distance_to_lip);
	vec3 core = mix(glow,vec3(1.0,0.97,0.90),0.12+shimmer*(0.10+tier*0.09));
	paint.rgb = mix(paint.rgb,core,slit);
	float seam = texture(tear_map,vec2(paper_uv.x,0.5*step_uv.y)).r;
	float loose = smoothstep(0.015,0.064,seam);
	paint.a *= 1.0-loose*(1.0-smoothstep(seam-0.9*step_uv.y,seam,paper_uv.y));
	COLOR = paint;
}
