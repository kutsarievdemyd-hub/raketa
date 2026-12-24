// Concrete that's been cast slab by slab (quays, aprons): `m` metres on the ground. rgb: what to
// multiply the concrete with, a: how much of a joint it is.
vec4 slabs(vec2 m, vec4 blot) {
	const float SIZE = 4.5;
	vec2 c = m / SIZE;
	vec2 id = floor(c);
	vec2 e = (0.5 - abs(fract(c) - 0.5)) * SIZE;
	float px = max(fwidth(m.x), fwidth(m.y)) + 1e-4;
	float d = min(e.x, e.y);
	float seam = (1.0 - smoothstep(0.011, 0.011 + max(px, 0.007), d)) * clamp(0.03 / px, 0.0, 1.0);
	vec3 h = fract(sin(vec3(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)), dot(id, vec2(419.2, 71.9)))) * 43758.5453);
	// no two were poured on the same day; one in fifteen is new
	float tone = 1.0 + (h.x - 0.5) * 0.15 + step(0.935, h.y) * 0.13 - step(h.y, 0.05) * 0.1;
	vec3 hue = mix(vec3(1.0), vec3(1.02, 1.0, 0.965), h.z);
	// what gathers along the joints, and a corner that has broken off
	float dirt = smoothstep(0.5, 0.0, d + (blot.b - 0.5) * 0.7) * 0.2;
	vec2 k = e + (blot.br - 0.5) * 0.3;
	float chip = step(0.86, h.z) * (1.0 - smoothstep(0.42, 0.42 + max(px, 0.02), k.x + k.y));
	float line = step(0.86, h.z) * (1.0 - smoothstep(0.008, 0.008 + max(px, 0.006), abs(k.x + k.y - 0.44))) * clamp(0.02 / px, 0.0, 1.0);
	return vec4(hue * tone * (1.0 - dirt) * (1.0 - chip * 0.12), max(seam, line));
}
