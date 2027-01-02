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
// Only on a car that's been to the workshop (tuning.gd): what's stuck over the paint, its colour and which pattern (a, in sixteenths; 0: none)...
instance uniform vec4 wrap : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// ...and where this part sits on the car (once it's off the rest it has a space of its own), and how long the car is.
instance uniform vec4 place = vec4(0.0, 0.0, 0.0, 4.5);
uniform float night = 0.0;

varying vec3 tone;
varying flat float what;
varying vec2 stuff;
varying vec2 worn;
varying vec3 at;
varying vec3 way;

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

// Stuck over the paint. p: where on the car (its middle on the ground is 0), n: which way the panel faces there, w: how wide a pixel is.
vec3 wrapped(int k, vec3 c, vec3 b, vec3 p, vec3 n, float w, float rim, inout float r, inout float m, inout float coat) {
	vec3 a = abs(n);
	bool side = a.x > a.y && a.x > a.z;
	bool top = !side && a.y > a.z;
	vec2 u = side ? vec2(p.z, p.y) : top ? vec2(p.z, p.x) : vec2(p.x, p.y);
	if (k == 1) {                 // racing stripes
		float x = abs(p.x);
		float on = max(smoothstep(-w, w, 0.11 - abs(x - 0.19)), smoothstep(-w, w, 0.008 - abs(x - 0.345)));
		return mix(c, b, side && x > 0.5 ? 0.0 : on);
	}
	if (k == 2) {                 // flames, licking back from the nose
		float d = side || top ? p.z + place.w * 0.5 : p.z < 0.0 ? 0.0 : 9.0;
		float q = (side ? p.y * 4.6 : abs(p.x) * 4.2 + 0.5) + 0.20 * sin(d * 5.0 + (side ? 0.0 : 1.7));
		float t = 1.0 - abs(fract(q) - 0.5) * 2.0;
		float far = 0.75 + 0.95 * fract(sin(floor(q) * 12.99 + (side ? 1.0 : 5.0)) * 437.5);
		float e = far * pow(t, 1.7) + 0.30 - d;
		float e2 = far * 0.66 * pow(t, 2.0) + 0.16 - d;
		vec3 hot = min(b * 1.15 + vec3(0.34, 0.30, 0.02), vec3(1.0));
		c = mix(c, mix(b, vec3(0.9), 0.75), smoothstep(-w, w, e + 0.028));
		c = mix(c, b, smoothstep(-w, w, e));
		return mix(c, hot, smoothstep(-0.10 - w, 0.02 + w, e2));
	}
	if (k == 3) {                 // chequered
		vec2 f = sin(u * 3.14159 / 0.17);
		return mix(c, b, smoothstep(-w * 14.0, w * 14.0, f.x * f.y));
	}
	if (k == 4) {                 // zebra
		float s = sin((p.z + 0.20 * sin(p.y * 3.4 + 1.0) + noise(p * 2.6 + 3.0) * 0.52 + (side || top ? 0.0 : p.y)) * 21.0);
		return mix(c, b, smoothstep(-w * 20.0, w * 20.0, s - 0.05));
	}
	if (k == 5) {                 // cow
		float s = noise(p * 2.2 + state.w) * 0.8 + noise(p * 5.6 + 2.0) * 0.2;
		return mix(c, b, smoothstep(-w * 2.5, w * 2.5, s - 0.53));
	}
	if (k == 6) {                 // cardboard, and tape
		c = vec3(0.50, 0.29, 0.125) * (0.92 + 0.16 * noise(p * 9.0));
		r = 0.88;
		m = 0.0;
		coat = 0.0;
		if (w < 0.004) {
			c *= 1.0 + 0.10 * sin(u.x * 520.0) * (1.0 - smoothstep(0.0012, 0.004, w));
		}
		if (side) {               // THIS SIDE UP
			float x = abs(abs(p.z + 0.35) - 0.10);
			float y = p.y - 0.50;
			float arrow = max(min(0.022 - x, min(y, 0.17 - y)), min((0.27 - y) * 0.62 - x, y - 0.15));
			arrow = max(arrow, min(0.19 - abs(p.z + 0.35), 0.010 - abs(y + 0.035)));
			c = mix(c, vec3(0.05, 0.03, 0.02), 0.85 * smoothstep(-w, w, arrow));
		}
		float tape = max(0.040 - abs(abs(p.z) - place.w * 0.27), top ? 0.040 - abs(p.x) : -1.0);
		tape = smoothstep(-w, w, tape);
		r = mix(r, 0.22, tape);
		coat = 0.7 * tape;
		return mix(c, b * (0.9 + 0.2 * noise(p * 31.0)), tape * 0.88);
	}
	if (k == 7) {                 // camouflage (nobody can see this car)
		float s = noise(p * 2.0 + 7.3) * 0.72 + noise(p * 5.1) * 0.28;
		float t = noise(p * 2.3 + 31.0) * 0.72 + noise(p * 5.9 + 4.0) * 0.28;
		c = mix(c, b, smoothstep(-w * 2.5, w * 2.5, s - 0.52));
		c = mix(c, (c + b) * 0.16, smoothstep(-w * 2.5, w * 2.5, t - 0.57));
		r = 0.75;
		coat *= 0.15;
		return c;
	}
	if (k == 8) {                 // one colour into the other
		return mix(c, b, smoothstep(0.10, 0.88, p.z / place.w + 0.5));
	}
	if (k == 9) {                 // hazard stripes along the bottom
		float y = side || !top ? 0.58 - p.y : -1.0;
		float s = (0.25 - abs(fract((u.x + u.y) * 2.1) - 0.5)) / 2.1;
		vec3 q = mix(vec3(0.02), b, smoothstep(-w, w, s));
		return mix(c, mix(vec3(0.02), q, smoothstep(-w, w, y - 0.02)), smoothstep(-w, w, y));
	}
	if (k == 10) {                // dots
		vec2 g = u / 0.21;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		return mix(c, b, smoothstep(-w, w, (0.29 - length(fract(g) - 0.5)) * 0.21));
	}
	if (k == 11) {                // it stood in a barn for forty years
		float s = noise(p * 3.1 + state.w) * 0.6 + noise(p * 11.0) * 0.28 + noise(p * 37.0) * 0.12;
		float on = smoothstep(0.40, 0.55, s);
		c = mix(c * 0.62 + 0.03, mix(vec3(0.17, 0.05, 0.015), vec3(0.34, 0.13, 0.04), noise(p * 17.0)), on);
		r = mix(0.6, 0.97, on);
		m = 0.0;
		coat = 0.0;
		return c;
	}
	if (k == 12) {                // two-tone
		float y = (place.w > 5.6 ? 1.12 : 0.64) + 0.05 * sin(p.z * 0.9 + 0.6) - p.y;
		c = mix(c, b, smoothstep(-w, w, y));
		return mix(c, vec3(0.75), smoothstep(-w, w, 0.009 - abs(y)));
	}
	if (k == 13) {                // like a beetle's back: another colour as soon as you look at it from the side
		return mix(c, b, smoothstep(0.10, 0.62, rim));
	}
	if (k == 14) {                // tartan
		vec2 f = abs(fract(u / 0.36) - 0.5) * 0.36;
		vec2 band = smoothstep(vec2(-w), vec2(w), 0.062 - f);
		vec2 line = smoothstep(vec2(-w), vec2(w), 0.006 - abs(f - 0.115));
		c = mix(c, b, (band.x + band.y) * 0.5);
		return mix(c, vec3(0.85, 0.78, 0.55), max(line.x, line.y) * 0.8);
	}
	if (k == 15) {                // leopard
		float s = noise(p * 8.5 + state.w) * 0.85 + noise(p * 19.0) * 0.15;
		c = mix(c, c * vec3(0.72, 0.52, 0.34), smoothstep(-w * 9.0, w * 9.0, s - 0.655));
		return mix(c, b, smoothstep(-w * 9.0, w * 9.0, 0.052 - abs(s - 0.60)));
	}
	return c;
}

void vertex() {
	what = floor(COLOR.a * 10.0 + 0.5);
	way = NORMAL;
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
		if (w == 0 && wrap.a > 0.03) {
			c = wrapped(int(wrap.a * 16.0 + 0.5), c, wrap.rgb, at + place.xyz, normalize(way), far * 0.0011 + 0.0004, rim, r, m, coat);
		}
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
