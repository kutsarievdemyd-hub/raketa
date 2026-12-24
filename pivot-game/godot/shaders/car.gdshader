// Every car in the town, in one material (so a street full of them is a handful of draws). What a
// vertex carries (tools/car_bake.gd): COLOR rgb its colour, a what it is, in tenths (0 the paint,
// 1 the second paint, 2 headlight, 3 tail light, 4 indicator, 5 a lit sign, 6 and 7 the police's
// lights, 8 reversing light, 9 glass seen from far off, 10 anything else); UV roughness, metallic;
// UV2 how scratched it is, how high up it is on the car.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform vec4 paint : source_color = vec4(0.6, 0.6, 0.6, 1.0);
instance uniform vec4 paint2 : source_color = vec4(0.94, 0.93, 0.9, 1.0);   // a: 1, less for something with a light in it (a balloon)
instance uniform vec4 finish = vec4(0.3, 0.32, 1.0, 0.0);   // metal in the paint, roughness, lacquer, changes colour with the light
instance uniform vec4 state = vec4(0.0);                    // burnt, still glowing, dirt, its own number
instance uniform vec4 lamps = vec4(1.0, 0.0, 0.0, 0.0);     // whole (0: smashed), braking (-1: reversing), indicators (1 left, 2 right, 3 both), sirens
uniform float night = 0.0;

varying vec3 tone;
varying flat float what;
varying vec2 stuff;
varying vec2 worn;
varying vec3 at;

vec3 linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	what = floor(COLOR.a * 10.0 + 0.5);
	tone = linear(COLOR.rgb);
	stuff = UV;
	worn = UV2;
	at = VERTEX;
}

void fragment() {
	int w = int(what + 0.5);
	vec3 c = tone;
	float r = stuff.x;
	float m = stuff.y;
	float coat = 0.0;
	vec3 glow = vec3(0.0);
	float far = length(VERTEX);
	float whole = lamps.x * (1.0 - step(0.3, state.x));
	if (w <= 1) {
		c = w == 0 ? paint.rgb : paint2.rgb;
		r = finish.y;
		m = finish.x;
		coat = finish.z;
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		// (a pearl paint turns pale and silky where you see it at an angle)
		c = mix(c, c * 0.75 + vec3(0.2, 0.21, 0.22), finish.w * smoothstep(0.2, 0.9, rim));
		if (far < 3.0 && m > 0.05) {
			// the flakes in it
			float h = hash(floor(at * 430.0) + state.w);
			c *= 1.0 + (h * h - 0.33) * 0.8 * m * (1.0 - smoothstep(0.6, 3.0, far));
		}
	} else if (w == 2) {
		glow = c * whole * mix(0.45, 6.0, night);
	} else if (w == 3) {
		glow = c * whole * (mix(0.22, 1.6, night) + 3.5 * max(lamps.y, 0.0));
	} else if (w == 4) {
		int side = at.x < 0.0 ? 1 : 2;
		float on = (int(lamps.z + 0.5) & side) != 0 ? step(0.5, fract(TIME * 1.5)) : 0.0;
		glow = c * whole * (0.06 + 5.0 * on);
	} else if (w == 5) {
		glow = c * whole * mix(0.35, 2.4, night);
	} else if (w <= 7) {
		float t = fract(TIME * 1.7 + (w == 6 ? 0.0 : 0.5));
		float flash = step(t, 0.42) * step(0.4, fract(t * 7.0));
		glow = c * whole * mix(0.25, 9.0 * flash + 0.3, lamps.w);
	} else if (w == 8) {
		c = vec3(0.86, 0.85, 0.82);
		glow = c * whole * 4.0 * step(lamps.y, -0.5);
	} else if (w == 9) {
		c = vec3(0.075, 0.1, 0.12);
		r = 0.06;
		m = 0.0;
	} else if (paint2.a < 0.99) {
		// (a balloon with its burner going: the cloth glows, brightest low down)
		glow = c * (1.0 - paint2.a) * mix(0.35, 1.5, night) * exp(-max(at.y - 2.0, 0.0) * 0.13);
	}
	if (w >= 2 && w <= 8 && whole < 0.5) {
		c = vec3(0.045);
		r = 0.35;
	}
	// what the road throws up at it
	if (state.z > 0.01) {
		float up = 1.0 - smoothstep(0.18, 0.95, worn.y);
		float soil = state.z * up * (0.25 + 1.1 * (far < 40.0 ? noise(at * 5.0 + state.w) * 0.65 + noise(at * 23.0) * 0.35 : 0.5));
		soil = clamp(soil, 0.0, 0.85) * (w == 9 ? 0.4 : 1.0);
		c = mix(c, vec3(0.19, 0.155, 0.12), soil);
		r = mix(r, 0.9, soil);
		m *= 1.0 - soil;
		coat *= 1.0 - soil;
	}
	// scratched and folded: the paint's gone in flakes, then the primer, then it's bare steel
	if (worn.x > 0.01) {
		float n = noise(at * 31.0) * 0.55 + noise(at * 83.0) * 0.45;
		float bare = smoothstep(0.42, 0.5, worn.x * 1.15 + (n - 0.5) * 0.9);
		if (w <= 1) {
			float steel = smoothstep(0.62, 0.72, worn.x * 1.1 + (n - 0.5) * 0.8);
			c = mix(c * (1.0 - 0.25 * worn.x), mix(vec3(0.33, 0.32, 0.31), vec3(0.42, 0.43, 0.45), steel), bare);
			r = mix(mix(r, 0.6, worn.x), mix(0.85, 0.42, steel), bare);
			m = mix(m, 0.75 * steel, bare);
			coat *= (1.0 - bare) * (1.0 - 0.7 * worn.x);
		} else if (w == 10) {
			c = mix(c, c * 0.6 + 0.09, bare * 0.7);
			r = mix(r, 0.85, bare);
		}
	}
	if (state.x > 0.0) {
		float n = noise(at * 4.3 + state.w) * 0.6 + noise(at * 13.0) * 0.4;
		float k = smoothstep(n * 0.8, n * 0.8 + 0.22, state.x);
		float fine = far < 30.0 ? noise(at * 43.0) : 0.5;
		float ash = smoothstep(0.55, 1.0, noise(at * 3.3 + 3.7) * 0.8 + fine * 0.42) * 0.55;
		float rust = smoothstep(0.5, 1.0, noise(at * 2.2 + 9.1) * 0.85 + fine * 0.36) * (m > 0.05 || w <= 1 ? 1.0 : 0.2);
		vec3 b = mix(vec3(0.013, 0.012, 0.012), vec3(0.115, 0.038, 0.016), rust);
		b = mix(b, vec3(0.16, 0.152, 0.145), ash);
		c = mix(c, b, k);
		r = mix(r, 0.96, k);
		m *= 1.0 - k;
		coat *= 1.0 - k;
		// embers, here and there
		if (state.y > 0.0) {
			float e = noise(at * 36.0 + vec3(0.0, TIME * 0.4, 0.0)) * 0.65 + fine * 0.35;
			float where = smoothstep(0.5, 0.78, noise(at * 5.2 - vec3(0.0, TIME * 0.12, 0.0)));
			glow += vec3(3.2, 0.5, 0.045) * state.y * smoothstep(0.52, 0.8, e) * where * k;
		}
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = 0.5;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.06;
	EMISSION = glow;
}
