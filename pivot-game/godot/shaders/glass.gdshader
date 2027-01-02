shader_type spatial;
render_mode cull_disabled;

// Car glass that has been knocked about. Every knock leaves a star of cracks drawn on the pane
// itself (they bend with it when it's dented); a pane that has had enough is crazed all over.

uniform vec4 tint : source_color = vec4(0.75, 0.89, 0.96, 0.22);
uniform float rough = 0.05;
uniform float metal = 0.3;
uniform float near_fade = 0.0;   // clearer the closer it is, up to here (see Art.clear_near)
uniform int hits = 0;
uniform vec4 hit[8];          // where (in the mesh's own space); w = how far its cracks run
uniform float seeds[8];
uniform float crazed = 0.0;
uniform vec3 face = vec3(0.0);   // which way the whole pane faces (zero: it has several sides)

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

float h1(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A line `w` metres wide seen with pixels of `px` metres: thinner than a pixel it fades
// instead of flickering.
float stroke(float d, float w, float px) {
	float e = max(px, 0.0002);
	return (1.0 - smoothstep(max(w * 0.5 - e * 0.5, 0.0), w * 0.5 + e * 0.5, d)) * clamp(w / e, 0.12, 1.0);
}

float to_segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0));
}

// Where crack `j` of `n` points (counted in cracks round the circle), and how far it runs.
float ray(float j, float n, float seed) {
	return j + 0.5 + (h2(vec2(mod(j, n), seed)) - 0.5) * 0.62;
}

float reach(float j, float n, float seed) {
	return 0.38 + 0.62 * h2(vec2(mod(j, n) + 31.7, seed));
}

vec3 star(vec2 p, float size, float seed, float px) {
	// x: cracks, y: crushed glass, z: a faint haze round it
	float r = length(p);
	if (r > size) {
		return vec3(0.0);
	}
	float n = 9.0 + floor(h1(seed) * 5.0);
	float turn = (atan(p.y, p.x) / TAU + 0.5) * n;
	float s = floor(turn);
	float t = r / size;
	float c = 0.0;
	for (int i = -1; i <= 1; i++) {
		float j = s + float(i);
		float k = mod(j, n);
		// it runs out in straight bits, each a little off the last
		float step_f = t * 4.5;
		float a0 = floor(step_f);
		float b0 = a0 < 0.5 ? 0.0 : (h2(vec2(k * 5.1 + a0, seed + 2.0)) - 0.5) * 0.42;
		float b1 = (h2(vec2(k * 5.1 + a0 + 1.0, seed + 2.0)) - 0.5) * 0.42;
		float off = turn - ray(j, n, seed) - mix(b0, b1, step_f - a0);
		float len = reach(j, n, seed);
		if (t < len) {
			float w = mix(0.0042, 0.0012, t / len);
			c = max(c, stroke(abs(off) * TAU / n * r, w, px) * (1.0 - smoothstep(0.8 * len, len, t)));
		}
	}
	// the web: straight bits between neighbouring cracks
	float lo = turn < ray(s, n, seed) ? s - 1.0 : s;
	float a1 = (ray(lo, n, seed) / n - 0.5) * TAU;
	float a2 = (ray(lo + 1.0, n, seed) / n - 0.5) * TAU;
	float l1 = reach(lo, n, seed);
	float l2 = reach(lo + 1.0, n, seed);
	float ring = 0.075;
	for (int g = 0; g < 4; g++) {
		float fg = float(g);
		float r1 = ring * (0.82 + 0.36 * h2(vec2(mod(lo, n) + fg * 17.0, seed + 5.0)));
		float r2 = ring * (0.82 + 0.36 * h2(vec2(mod(lo + 1.0, n) + fg * 17.0, seed + 5.0)));
		if (r1 < l1 && r2 < l2 && h2(vec2(mod(lo, n) + fg * 3.0, seed + 9.0)) > 0.12 * fg) {
			float d = to_segment(p, vec2(cos(a1), sin(a1)) * r1 * size, vec2(cos(a2), sin(a2)) * r2 * size);
			c = max(c, stroke(d, 0.0022, px) * 0.85);
		}
		ring *= 1.95;
	}
	// where it was hit the glass is crushed white
	float grit = h2(floor(p * 420.0) + seed);
	float crush = (1.0 - smoothstep(0.02, 0.06, t)) * (0.55 + 0.45 * grit);
	return vec3(c, crush, (1.0 - smoothstep(0.0, 0.4, t)) * 0.16);
}

void fragment() {
	vec3 n = dot(face, face) > 0.5 ? face : normalize(ln);
	vec3 u = normalize(cross(abs(n.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0), n));
	vec3 v = cross(n, u);
	vec2 flat_p = vec2(dot(lp, u), dot(lp, v));
	float px = max(length(dFdx(flat_p)), length(dFdy(flat_p)));
	float c = 0.0;
	float white = 0.0;
	float haze = 0.0;
	for (int i = 0; i < min(hits, 8); i++) {
		vec3 d = lp - hit[i].xyz;
		if (abs(dot(d, n)) > 0.3) {
			continue;   // another pane
		}
		vec3 st = star(vec2(dot(d, u), dot(d, v)), hit[i].w, seeds[i], px);
		c = max(c, st.x);
		white = max(white, st.y);
		haze = max(haze, st.z);
	}
	if (crazed > 0.0) {
		// safety glass: crumbs that still hang together
		vec2 q = flat_p * 38.0;
		vec2 cell = floor(q);
		vec2 f = q - cell;
		float d1 = 8.0;
		float d2 = 8.0;
		float id = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				float d = length(g + vec2(h2(cell + g), h2(cell + g + 7.3)) - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = h2(cell + g + 3.1);
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
		c = max(c, (1.0 - smoothstep(0.0, 0.07 + px * 38.0, d2 - d1)) * 0.62 * crazed);
		haze = max(haze, (0.14 + 0.3 * id * id) * crazed);
	}
	float k = clamp(max(c, white), 0.0, 1.0);
	float a = near_fade > 0.0 ? tint.a * smoothstep(0.0, near_fade, length(VERTEX)) : tint.a;
	ALBEDO = mix(tint.rgb, vec3(0.94, 0.97, 1.0), clamp(k + haze, 0.0, 1.0));
	ALPHA = clamp(a + (0.94 - a) * k + haze, 0.0, 0.96);
	ROUGHNESS = mix(rough, 0.55, clamp(k + haze * 1.5, 0.0, 1.0));
	METALLIC = metal * (1.0 - k);
	SPECULAR = 0.5;
}
