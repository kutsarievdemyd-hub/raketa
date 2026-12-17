// The sea: deep blue-green, rolling swell and small ripples (moving normals, so it's cheap
// at any size), the sky and the sun's glint in it, lighter where it's shallow near a shore.
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform vec3 deep : source_color = vec3(0.04, 0.22, 0.34);
uniform vec3 shallow : source_color = vec3(0.12, 0.48, 0.56);
uniform float swell = 1.0;

varying vec3 w;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// slope of the water surface at p (x and z), from a few travelling waves and two layers of ripples
vec2 slope(vec2 p, float t) {
	vec2 g = vec2(0.0);
	vec2 d1 = vec2(0.8, 0.6);
	vec2 d2 = vec2(-0.45, 0.89);
	vec2 d3 = vec2(0.17, -0.98);
	vec2 d4 = vec2(-0.93, -0.36);
	g += d1 * cos(dot(p, d1) * 0.21 + t * 0.9) * 0.16 * swell;
	g += d2 * cos(dot(p, d2) * 0.43 + t * 1.3) * 0.11 * swell;
	g += d3 * cos(dot(p, d3) * 0.97 + t * 2.1) * 0.08;
	g += d4 * cos(dot(p, d4) * 1.9 + t * 2.9) * 0.05;
	// ripples
	float e = 0.35;
	vec2 q = p * 1.6 + vec2(t * 0.35, t * 0.2);
	float n0 = noise(q);
	g += vec2(noise(q + vec2(e, 0.0)) - n0, noise(q + vec2(0.0, e)) - n0) * 0.55;
	vec2 q2 = p * 4.3 - vec2(t * 0.5, t * 0.62);
	float m0 = noise(q2);
	g += vec2(noise(q2 + vec2(e, 0.0)) - m0, noise(q2 + vec2(0.0, e)) - m0) * 0.25;
	return g;
}

void fragment() {
	vec2 g = slope(w.xz, TIME);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float d = length(w.xz - CAMERA_POSITION_WORLD.xz);
	// a little lighter and greener up close and where the swell's crest faces you
	float crest = clamp(g.x * 0.8 + g.y * 0.5, -0.4, 0.4);
	vec3 col = mix(shallow, deep, smoothstep(10.0, 220.0, d));
	col += vec3(0.04, 0.07, 0.07) * crest;
	// little white caps here and there on the swell's crests (small, sparse: not ice floes)
	float nn = noise(w.xz * 0.8 + TIME * 0.25) * noise(w.xz * 0.23 - TIME * 0.07);
	float wave = 0.5 + 0.5 * sin(dot(w.xz, vec2(0.21, 0.16)) + TIME * 0.9);
	float cap = smoothstep(0.42, 0.56, nn * (0.4 + 0.6 * wave));
	col = mix(col, vec3(0.92, 0.96, 0.98), cap * 0.3 * (1.0 - smoothstep(50.0, 220.0, d)));
	ALBEDO = col;
	ROUGHNESS = 0.07;
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
