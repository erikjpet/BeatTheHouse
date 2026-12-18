shader_type canvas_item;
render_mode unshaded;

// Orthographic rays through a turned wooden case, enamel rotor, brass hardware
// and ivory ball. Model coordinates are in rotor radii. Depth is measured up
// the ray in units of world Y. Works in the 2D-only Web export as well.
uniform sampler2D numbers : filter_linear, repeat_disable;
uniform float pockets = 38.0;
uniform float angle;
uniform vec4 camera;
uniform float elevation = 0.84;
uniform float race = 1.166667;
uniform float depth = 0.0496;
uniform float diamond_count = 8.0;
uniform float diamond_phase;
uniform float mark = -1.0;
uniform vec4 ball;
uniform vec3 previous_ball;
uniform vec2 walls = vec2(0.56, 0.79);
uniform vec2 slopes = vec2(0.39, 0.96);
uniform vec2 fret = vec2(0.018, 0.0045);

const vec3 GOLD = vec3(1.0, 0.706, 0.31);
const vec3 STEEL = vec3(0.66, 0.80, 0.83);
const vec3 INK = vec3(0.035, 0.030, 0.053);
const vec3 RUBY = vec3(0.83, 0.078, 0.135);
const vec3 JADE = vec3(0.025, 0.58, 0.365);
const vec3 WHITE = vec3(1.0, 0.966, 0.835);

struct Hit {
	float h;
	vec3 n;
	vec3 tint;
	float polish;
};

vec2 axis(float a) {
	return vec2(cos(a), sin(a));
}

vec3 oak(vec2 p) {
	float r = length(p);
	float a = atan(p.y,p.x);
	float ripple = sin(a * 6.0 + 4.0 * r) + 0.25 * sin(11.0 * a);
	float grain = sin(152.0 * r + ripple * 6.0) + sin(98.0 * r + 11.0 * ripple);
	float flame = 0.45 + 0.16 * sin(23.0 * a + 28.0 * r) + 0.072 * grain;
	return mix(vec3(0.125, 0.042, 0.056), vec3(0.55, 0.205, 0.087), flame);
}

vec3 enamel(float index) {
	// First atlas channel is the stencil. Second stores the pocket colour.
	float code = texture(numbers, vec2((index + 0.5) / pockets, 0.5)).g;
	return code > 0.75 ? RUBY : (code > 0.25 ? JADE : vec3(0.057, 0.060, 0.095));
}

// Intersection with the cone y = base + slope * r, parameterised by height.
float conic(vec2 origin, float dz, float base, float slope) {
	float z = origin.y + dz * base;
	float k = dz * slope;
	float d = 1.0 - k*k;
	return (k*z + sqrt(z*z + d*origin.x*origin.x)) / d;
}

void wall(inout Hit hit, vec2 o, float dz, float radius, float bottom, float top, float face, vec3 tint) {
	float s = radius * radius - o.x * o.x;
	if (s > 0.0) {
		float z = face * sqrt(s);
		float h = (z - o.y) / dz;
		if (h > hit.h && h < top && h >= bottom) {
			vec2 normal = vec2(o.x, z) * face / radius;
			hit = Hit(h, vec3(normal.x, 0.0, normal.y), tint, 0.68);
		}
	}
}

// Closest visible point on a ball or a round-ended horizontal rod.
void capsule(inout Hit hit, vec3 o, vec3 eye, vec3 center, vec3 dir, float span, float radius, vec3 tint, float gloss) {
	vec3 v = center - o;
	vec3 cross_axis = dir - eye * dot(dir,eye);
	float along = clamp(-dot(v, cross_axis) / dot(cross_axis, cross_axis), -span, span);
	v += dir * along;
	float near = dot(v, eye);
	vec3 lateral = eye * near - v;
	float d = radius * radius - dot(lateral, lateral);
	if (d > 0.0) {
		float t = near + sqrt(d);
		float h = t * eye.y;
		if (h > hit.h) {
			vec3 n = eye * t - (center - o);
			n -= dir * clamp(dot(n,dir), -span, span);
			hit = Hit(h, normalize(n), tint, gloss);
		}
	}
}

vec3 studio(vec3 n, vec3 eye, vec3 tint, float gloss) {
	vec3 reflection = reflect(-eye, n);
	vec3 key = normalize(vec3(-0.6, 0.94, -0.49));
	float diffuse = 0.54 + 0.49 * max(0.0, dot(n, key)) + 0.18 * max(0.0,n.y);
	float strip = smoothstep(0.80, 0.99, cos(9.0 * reflection.x + 4.0 * reflection.y));
	float light = pow(max(0.0, dot(reflection, key)), 22.0);
	float edge = pow(1.0 - clamp(dot(eye,n),0.0,1.0), 3.0);
	vec3 rim = mix(vec3(0.13,0.78,0.87), vec3(1.0,0.26,0.22), 0.5+0.5*reflection.x);
	vec3 mirror = tint * (0.32 + 0.58 * reflection.y + 0.32 * strip);
	mirror += (0.32 + 0.68*tint) * (1.5 * light + 0.72 * strip);
	return mix(tint * diffuse, mirror, gloss * 0.78) + rim * (edge * 0.33 + 0.16 * gloss * abs(reflection.x));
}

void fragment() {
	vec2 film = UV * camera.xy - camera.zw - vec2(0.0, 0.045);
	float rise = sqrt(1.0 - elevation * elevation);
	float dz = rise / elevation;
	vec3 eye = vec3(0.0, elevation, rise);
	vec2 o = vec2(film.x, film.y / elevation);
	vec3 origin = vec3(o.x, 0.0, o.y);
	vec2 drift = vec2(0.0,dz);
	float outer = race + 0.148;
	// Most of the idle window is outside the case and its soft shadow.
	if (length(o) > outer + 0.36) {
		discard;
	}
	float pitch = TAU / pockets;
	float lip = walls.y;
	float inner = walls.x;
	float apron = (1.0 - lip) * slopes.x;
	float bed = apron + (race - 1.0) * slopes.y;
	float top = bed + 0.068;
	float shadow_r = length(o - vec2(0.026, 0.16 * dz));
	float alpha = 0.72 * (1.0 - smoothstep(outer - 0.12, outer + 0.12, shadow_r));
	Hit hit = Hit(-2.0, vec3(0.0,1.0,0.0), INK, 0.0);

	// Deep pocket floors and the radial dividers on the moving carrier.
	vec2 p = o - drift * depth;
	float r = length(p);
	if (r > inner && r < lip) {
		float slot = mod(atan(p.y,p.x) - angle, TAU) / pitch;
		float edge = min(fract(slot),1.0-fract(slot));
		float ao = smoothstep(0.0,0.055,min(r-inner,lip-r)) * smoothstep(0.0,0.28,edge);
		vec3 well = enamel(floor(slot)) * (0.31 + 0.42*ao);
		if (floor(slot) == mark) {
			well = mix(well, vec3(0.10,0.80,0.73), 0.38 + 0.55*(1.0-ao));
		}
		hit = Hit(-depth, vec3(0.0,1.0,0.0), well, 0.10);
	}
	wall(hit,o,dz,lip,-depth,0.0,-1.0,vec3(0.26,0.13,0.05));
	wall(hit,o,dz,inner,-depth,0.034,1.0,vec3(0.51,0.29,0.09));
	p = o + drift * fret.x;
	r = length(p);
	if (r > inner - 0.05 && r < lip + 0.05) {
		float a = round((atan(p.y,p.x) - angle) / pitch) * pitch + angle;
		vec2 u = axis(a);
		vec2 v = vec2(-u.y,u.x);
		float side = dot(p,v);
		float along = dot(p,u);
		if (abs(side) <= fret.y && along >= inner && along <= lip) {
			vec2 tilt = v * side / fret.y;
			hit = Hit(fret.x, normalize(vec3(tilt.x,1.0,tilt.y)), GOLD,0.90);
		} else if (side * v.y > 0.0 && abs(v.y) > 0.0001) {
			float h = (sign(side)*fret.y - dot(o,v)) / (v.y*dz);
			along = dot(o + drift*h,u);
			if (h > max(-depth,hit.h) && h < fret.x && along >= inner && along <= lip) {
				hit = Hit(h,vec3(v.x,0.0,v.y)*sign(side),GOLD*0.68,0.78);
			}
		}
	}

	// Sloped enamel numbers, concentric brass inlay and a fixed deflector bank.
	r = conic(o, dz, -lip*slopes.x, slopes.x);
	if (r >= lip && r <= 1.0) {
		float h = (r-lip)*slopes.x;
		p = o + drift*h;
		float slot = mod(atan(p.y,p.x) - angle, TAU) / pitch;
		float local = fract(slot);
		float edge = min(local,1.0-local);
		vec3 tint = enamel(floor(slot));
		// From a seated player's viewpoint the clockwise tangent points left.
		vec2 uv = vec2((0.5-local)*1.10+0.5,(r-0.892)*7.9+0.5);
		float glyph = texture(numbers,vec2((floor(slot)+clamp(uv.x,0.01,0.99))/pockets,uv.y)).r;
		glyph = smoothstep(0.14,0.82,glyph);
		tint = mix(tint, WHITE, glyph);
		float gloss = 0.14;
		if (edge < 0.023 || r < lip + 0.015 || r > 0.978) {
			tint = GOLD * (r > 0.993 ? 0.48 : 1.0);
			gloss = 0.74;
		}
		if (floor(slot) == mark && (edge < 0.09 || abs(r-0.89)>0.075)) {
			tint = vec3(0.4,1.0,0.95);
			gloss = 0.0;
		}
		if (h > hit.h) {
			hit = Hit(h,normalize(vec3(-p.x*slopes.x,r,-p.y*slopes.x)),tint,gloss);
		}
	}
	r = conic(o, dz, apron - slopes.y, slopes.y);
	float rail = race + ball.w;
	if (r >= 1.0 && r <= rail) {
		float h = apron + (r-1.0)*slopes.y;
		p = o + drift*h;
		vec3 tint = oak(p) * vec3(0.83,0.92,1.04);
		float gloss = 0.28;
		tint *= 0.62 + 0.38*smoothstep(0.0,0.08,rail-r);
		if (r < 1.025 || abs(r - race + 0.022) < 0.006) {
			tint = r < 1.010 ? INK : GOLD;
			gloss = 0.78;
		}
		if (h > hit.h) { hit = Hit(h,normalize(vec3(-p.x*slopes.y,r,-p.y*slopes.y)),tint,gloss); }
	}
	float diamond_r = 0.5 * (1.0+race);
	float diamond_h = apron + (diamond_r-1.0)*slopes.y;
	p = o + drift*diamond_h;
	if (abs(length(p)-diamond_r) < 0.09) {
		float step_a = TAU / diamond_count;
		float a = round((atan(p.y,p.x)-diamond_phase)/step_a)*step_a+diamond_phase;
		vec2 u = axis(a);
		vec3 center = vec3(u.x*diamond_r,diamond_h,u.y*diamond_r);
		float previous = hit.h;
		capsule(hit,origin,eye,center,vec3(1.0,0.0,0.0),0.0,0.046,STEEL,0.91);
		if (hit.h > previous) { hit.n = normalize(round(hit.n*2.4)); }
	}

	// Mahogany side, raised race rail, milled rim and flush screws.
	wall(hit,o,dz,rail,bed,top,-1.0,GOLD*0.64);
	float previous = hit.h;
	wall(hit,o,dz,outer,-0.154,top,1.0,INK);
	if (hit.h > previous) {
		float band = (hit.h+0.154)/(top+0.154);
		hit.tint = oak(o+drift*hit.h) * (0.57+0.42*band);
		hit.polish = 0.24;
		if (band < 0.055 || abs(band-0.18)<0.020 || abs(band-0.83)<0.018 || band>0.96) {
			hit.tint = GOLD * 0.79;
			hit.polish = 0.89;
		}
	}
	p = o + drift*top;
	r = length(p);
	if (r >= rail && r <= outer) {
		float across = (r-rail)/(outer-rail);
		vec3 tint = oak(p);
		float gloss = 0.30;
		float slope = 0.0;
		if (across<0.24 || across>0.80 || abs(across-0.70)<0.025) {
			tint = GOLD;
			gloss = 0.86;
			slope = across < 0.24 ? (across-0.12)*9.0 : (across-0.90)*10.0;
		}
		float a = atan(p.y,p.x);
		float stud = length(vec2((fract(a*16.0/TAU+0.5)-0.5)*TAU*r/16.0,r-mix(rail,outer,0.47)));
		if (stud<0.015) { tint = stud<0.010 ? WHITE : INK; gloss = 0.6; }
		hit = Hit(top,normalize(vec3(p.x*slope,r,p.y*slope)),tint,gloss);
	}

	// Raised cone and turned brass turret.
	r = conic(o,dz,0.034+inner*0.32,-0.32);
	if (r < inner) {
		float h = 0.034+(inner-r)*0.32;
		p = o+drift*h;
		float a = atan(p.y,p.x)-angle;
		vec3 tint = oak(p) * (0.85+0.15*cos(a*16.0));
		float gloss = 0.33;
		if (r>inner-0.039 || abs(r-0.45)<0.006 || abs(r-0.27)<0.006 || r<0.19) {
			tint = GOLD;
			gloss = 0.86;
		}
		float shade = smoothstep(0.01,0.105,min(abs(sin(a)),abs(cos(a)))*r);
		tint *= mix(0.60,1.0,shade);
		if (h > hit.h) { hit = Hit(h,normalize(vec3(p.x*0.32,r,p.y*0.32)),tint,gloss); }
	}
	if (abs(o.x)<0.50 && abs(film.y+0.29*rise)<0.54) {
		vec3 across = vec3(1.0,0.0,0.0);
		wall(hit,o,dz,0.082,0.16,0.41,1.0,GOLD);
		capsule(hit,origin,eye,vec3(0.0,0.20,0.0),across,0.0,0.126,GOLD,0.93);
		vec3 hub = vec3(0.0,0.355,0.0);
		for (int i=0; i<2; i++) {
			vec2 u = axis(angle+float(i)*PI*0.5);
			vec3 dir = vec3(u.x,0.0,u.y);
			capsule(hit,origin,eye,hub,dir,0.35,0.023,GOLD,0.92);
			capsule(hit,origin,eye,hub+dir*0.35,dir,0.015,0.049,GOLD,0.90);
			capsule(hit,origin,eye,hub-dir*0.35,dir,0.015,0.049,GOLD,0.90);
		}
		capsule(hit,origin,eye,hub,across,0.0,0.104,GOLD,0.89);
		capsule(hit,origin,eye,hub+vec3(0.0,0.105,0.0),across,0.0,0.061,STEEL,0.84);
	}
	vec3 rgb = vec3(0.01,0.007,0.015);
	if (hit.h > -1.0) {
		alpha = 1.0;
		p = o+drift*hit.h;
		float shadow = length((p-ball.xz)-vec2(0.5,0.36)*max(0.0,ball.y-hit.h));
		float ao = smoothstep(0.0,ball.w*2.15,shadow);
		rgb = studio(hit.n, eye, hit.tint, hit.polish) * (0.39 + 0.61*ao);
	}
	// Reflect the cool tracking light on nearby surfaces. Use the shutter
	// interval of the simulated path, independent of the display frame rate.
	vec2 delta = film - vec2(ball.x, ball.z*elevation-ball.y*rise);
	vec3 travel = previous_ball - ball.xyz;
	vec2 streak = vec2(travel.x, travel.z*elevation-travel.y*rise);
	float distance2 = dot(streak,streak);
	float behind = clamp(dot(delta,streak)/max(0.00001,distance2),0.0,1.0);
	float aura = length(delta-streak*behind)/ball.w;
	float glow = (1.0-smoothstep(0.1,3.0,aura))*(1.0-behind);
	rgb += vec3(0.14,0.62,0.75)*glow*0.78;
	rgb += WHITE*(1.0-smoothstep(0.25,0.91,aura))*glow*0.42;
	if (mark >= 0.0) {
		float pointer = angle + (mark+0.5)*pitch;
		vec2 u = axis(pointer);
		vec2 q = o + drift*(apron+0.065) - u*1.065;
		float arrow = dot(q,u);
		float wedge = abs(dot(q,vec2(u.y,-u.x)));
		if (arrow > -0.045 && arrow < 0.046 && wedge < (arrow+0.045)*0.78) {
			rgb = wedge < (arrow+0.026)*0.78 && arrow < 0.030 ? vec3(0.46,1.0,0.92) : INK;
		}
	}
	previous = hit.h;
	capsule(hit,origin,eye,ball.xyz,vec3(1.0,0.0,0.0),0.0,ball.w,WHITE,0.3);
	if (hit.h > previous) {
		float diffuse = max(dot(hit.n, normalize(vec3(-0.4,1.0,-0.04))),0.0);
		rgb = mix(vec3(0.28,0.49,0.56),WHITE,smoothstep(0.0,0.87,diffuse));
		rgb += vec3(0.42)*pow(diffuse,23.0) + vec3(0.08,0.18,0.22)*pow(1.0-max(0.0,dot(hit.n,eye)),2.0);
		alpha = 1.0;
	}
	COLOR = vec4(rgb,alpha);
}
