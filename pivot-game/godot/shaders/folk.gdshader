// Everybody's skin, hair and clothes, in one material. What a vertex carries (tools/folk_kit.py):
// COLOR rgb square-rooted colour, a baked occlusion; UV metres along the cloth;
// UV2 x roughness, y (what it's made of + 10 * which cloth may be dyed) / 32;
// CUSTOM0 rgb the pattern's second colour, a which pattern / 16.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

instance uniform vec3 top_k = vec3(1.0);      // dyes: multiply what's baked in
instance uniform vec3 bottom_k = vec3(1.0);
instance uniform vec3 skin_k = vec3(1.0);
instance uniform vec3 hair_k = vec3(1.0);
instance uniform float soot = 0.0;

varying vec3 second;
varying float kind;
varying float pat;
varying float rough;
varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 0..1: how much of a pixel is past the edge; settles at the average when it gets too fine
float edge(float d, float w) {
	return clamp(d / max(w, 1e-5) + 0.5, 0.0, 1.0);
}

float line(float x, float period, float share, float w) {
	float f = abs(fract(x / period) - 0.5) * period;
	float l = edge(share * period * 0.5 - f, w);
	return mix(l, share, smoothstep(0.3, 0.9, w / period));
}

float pattern(int p, vec2 uv, vec2 w) {
	float fw = max(w.x, w.y);
	if (p == 1) {
		return line(uv.y, 0.052, 0.5, w.y);
	} else if (p == 2) {
		return line(uv.x, 0.021, 0.09, w.x) * 0.7;
	} else if (p == 3) {
		float a = line(uv.x, 0.07, 0.36, w.x) * 0.5 + line(uv.y, 0.07, 0.36, w.y) * 0.5;
		return clamp(a + 0.6 * line(uv.x + 0.022, 0.07, 0.05, w.x) + 0.6 * line(uv.y + 0.022, 0.07, 0.05, w.y), 0.0, 1.0);
	} else if (p == 4) {
		vec2 q = uv / 0.036;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		float d = length(fract(q) - 0.5) * 0.036;
		return mix(edge(0.0095 - d, fw), 0.22, smoothstep(0.012, 0.03, fw));
	} else if (p == 5) {
		vec2 q = uv / 0.085;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 c = floor(q);
		vec2 f = (fract(q) - 0.5 + 0.22 * (vec2(hash(c), hash(c + 7.1)) - 0.5)) * 0.085;
		float a = atan(f.y, f.x) + 6.28 * hash(c + 3.3);
		float r = 0.019 * (0.72 + 0.34 * cos(a * 5.0));
		float d = length(f);
		float fl = edge(r - d, fw) - edge(0.0055 - d, fw) * 0.75;
		// a leaf or two beside it
		vec2 g = f - 0.028 * vec2(cos(a + 0.0), 0.0);
		return mix(max(fl, 0.0), 0.2, smoothstep(0.02, 0.05, fw)) + 0.0 * g.x;
	} else if (p == 6) {
		vec2 q = fract(uv / 0.018) - 0.5;
		float s = q.x * q.y;
		return mix(step(0.0, s), 0.5, smoothstep(0.006, 0.014, fw));
	} else if (p == 7) {
		float t = abs(fract(uv.x / 0.05) - 0.5) * 0.05;
		return line(uv.y + t * 1.2, 0.075, 0.4, w.y + w.x);
	} else if (p == 8) {
		return edge(noise(uv * 17.0) * 0.6 + noise(uv * 41.0) * 0.4 - 0.52, 0.03);
	}
	return 0.0;
}

vec3 bump(vec3 n, vec3 p, float h) {
	vec3 px = dFdx(p), py = dFdy(p);
	float hx = dFdx(h), hy = dFdy(h);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 g = sign(det) * (hx * r1 + hy * r2);
	return normalize(abs(det) * n - g + n * 1e-9);
}

void vertex() {
	second = CUSTOM0.rgb * CUSTOM0.rgb;
	pat = CUSTOM0.a * 16.0;
	rough = UV2.x;
	kind = UV2.y * 32.0;
	at = VERTEX;
}

void fragment() {
	int k = int(round(kind));
	int slot = k / 10;
	int stuff = k - slot * 10;
	vec3 c = COLOR.rgb * COLOR.rgb;
	float ao = COLOR.a;
	vec2 w = fwidth(UV);
	float fw = max(w.x, w.y);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float r = rough;
	float spec = 0.4;
	float metal = 0.0;
	if (slot == 1) {
		c *= top_k;
	} else if (slot == 2) {
		c *= bottom_k;
	}
	int p = int(round(pat));
	if (p > 0) {
		c = mix(c, second, pattern(p, UV, w));
	}
	if (stuff == 0) {            // skin
		c *= skin_k;
		float m = noise(UV * 150.0) * 0.6 + noise(UV * 420.0) * 0.4;
		c *= mix(1.0, 0.94 + 0.12 * m, smoothstep(0.004, 0.0008, fw));
		BACKLIGHT = c * vec3(0.26, 0.11, 0.08);
		// light gets under it: the shaded side stays warm
		c = mix(c, c * vec3(1.05, 0.95, 0.92), (1.0 - ao) * 0.6);
		r = mix(r, r * 0.85, 1.0 - facing);
		spec = 0.35;
	} else if (stuff == 1) {     // cloth: over and under
		float f = smoothstep(0.0012, 0.0003, fw);
		if (f > 0.0) {
			float a = sin(UV.x * 3300.0) * sin(UV.y * 3300.0);
			n = bump(n, VERTEX, a * 0.00016 * f);
			c *= 1.0 + 0.10 * a * f;
		}
		c *= 0.95 + 0.1 * noise(UV * 60.0);
		c += c * pow(1.0 - facing, 3.0) * 0.35;
		spec = 0.2;
	} else if (stuff == 2) {     // knitted: little v's in rows
		float f = smoothstep(0.004, 0.0009, fw);
		vec2 q = vec2(UV.x / 0.0085, UV.y / 0.0075);
		float s = abs(fract(q.x) - 0.5) * 2.0;
		float v = fract(q.y + s * 0.55);
		float h = (1.0 - pow(abs(v - 0.5) * 2.0, 2.0)) * (0.45 + 0.55 * sin(s * 3.14159));
		if (f > 0.0) {
			n = bump(n, VERTEX, h * 0.0011 * f);
		}
		c *= mix(0.92, 0.72 + 0.42 * h, f);
		c += c * pow(1.0 - facing, 2.5) * 0.5;
		spec = 0.12;
	} else if (stuff == 3) {     // denim: twill, worn where it sticks out
		float f = smoothstep(0.0022, 0.0004, fw);
		float a = sin((UV.x + UV.y) * 2600.0);
		if (f > 0.0) {
			n = bump(n, VERTEX, a * 0.00018 * f);
			c *= 1.0 + 0.16 * a * f;
		}
		float wear = smoothstep(0.45, 0.85, noise(UV * vec2(24.0, 7.0))) * smoothstep(0.75, 1.0, ao);
		c = mix(c, c * 1.5 + 0.02, wear * 0.45);
		c *= 0.93 + 0.14 * noise(UV * vec2(420.0, 60.0));
		spec = 0.18;
	} else if (stuff == 4) {     // hair: strands
		c *= hair_k;
		float s = noise(vec2(UV.x * 620.0, UV.y * 14.0)) * 0.6 + noise(vec2(UV.x * 1500.0, UV.y * 30.0)) * 0.4;
		float f = smoothstep(0.003, 0.0006, fw);
		c *= mix(1.0, 0.72 + 0.56 * s, f);
		n = bump(n, VERTEX, s * 0.0009 * f);
		c += c * pow(1.0 - facing, 3.0) * 0.4;
		r = 0.52;
		spec = 0.55;
	} else if (stuff == 5) {     // leather, rubber, plastic
		float f = smoothstep(0.003, 0.0006, fw) * smoothstep(0.25, 0.5, r);
		if (f > 0.0) {
			n = bump(n, VERTEX, noise(UV * 700.0) * 0.0005 * f);
		}
		r = clamp(r + 0.1 * (noise(UV * 40.0) - 0.5), 0.05, 1.0);
	} else if (stuff == 6) {
		metal = 0.9;
		r = clamp(r + 0.12 * (noise(UV * 55.0) - 0.5), 0.05, 1.0);
	} else if (stuff == 7) {     // eyes and other wet things
		CLEARCOAT = 0.8;
		CLEARCOAT_ROUGHNESS = 0.05;
		spec = 0.6;
	} else if (stuff == 9) {     // planed wood
		float s = noise(vec2(UV.x * 300.0, UV.y * 9.0)) * 0.6 + noise(vec2(UV.x * 900.0, UV.y * 20.0)) * 0.4;
		c *= 0.78 + 0.44 * s;
		spec = 0.3;
	} else if (stuff == 8) {
		c *= hair_k;
		float s = noise(UV * vec2(420.0, 90.0));
		c *= 0.75 + 0.5 * s;
		n = bump(n, VERTEX, s * 0.0016 * smoothstep(0.004, 0.001, fw));
		c += c * pow(1.0 - facing, 2.0) * 0.5;
		spec = 0.15;
	}
	if (soot > 0.0) {
		float s = soot * smoothstep(0.15, 0.6, noise(at.xy * 9.0) + soot * 0.7);
		c = mix(c, vec3(0.012, 0.011, 0.010), s * (stuff == 7 ? 0.0 : 0.94));
		r = mix(r, 0.95, s);
	}
	NORMAL = n;
	c = min(c, vec3(0.9));       // (a dye on something light: nothing's whiter than paper)
	ALBEDO = c * mix(vec3(1.0), c * 0.6 + 0.4, 1.0 - ao);
	ROUGHNESS = r;
	METALLIC = metal;
	SPECULAR = spec;
	AO = ao;
	AO_LIGHT_AFFECT = 0.45;
}
