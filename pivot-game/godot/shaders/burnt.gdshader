// What's left of a truck after the fire: soot, ash and rust, and embers that glow for a while.
shader_type spatial;
render_mode cull_disabled;
uniform float glow = 1.0;
varying vec3 at;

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
	at = VERTEX;
}

void fragment() {
	float fine = noise(at * 37.0);
	float ash = smoothstep(0.55, 1.0, noise(at * 2.9 + 3.7) * 0.8 + fine * 0.42) * 0.55;
	float rust = smoothstep(0.5, 1.0, noise(at * 1.9 + 9.1) * 0.85 + fine * 0.36);
	vec3 c = mix(vec3(0.013, 0.012, 0.012), vec3(0.115, 0.038, 0.016), rust);
	ALBEDO = mix(c, vec3(0.16, 0.152, 0.145), ash);
	ROUGHNESS = 0.96;
	if (glow > 0.0) {
		float e = noise(at * 31.0 + vec3(0.0, TIME * 0.4, 0.0)) * 0.65 + fine * 0.35;
		float where = smoothstep(0.5, 0.78, noise(at * 4.4 - vec3(0.0, TIME * 0.12, 0.0)));
		EMISSION = vec3(3.2, 0.5, 0.045) * glow * smoothstep(0.52, 0.8, e) * where;
	}
}
