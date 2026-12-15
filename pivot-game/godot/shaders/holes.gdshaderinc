// Holes knocked into buildings (the truck went through the wall). Every material that can
// be part of a wall includes this and discards what's inside a hole. Set from Art.set_holes():
// holes[i] = centre on the wall face (xyz) + radius (w); hole_n[i] = outward normal + depth (w).
uniform vec4 holes[16];
uniform vec4 hole_n[16];
uniform int hole_count = 0;

float hole_jag(float a, float seed) {
	return 1.0 + 0.16 * sin(a * 5.0 + seed) + 0.09 * sin(a * 11.0 + seed * 2.3) + 0.05 * sin(a * 23.0 + seed * 1.7);
}

bool in_hole(vec3 wp) {
	for (int i = 0; i < hole_count; i++) {
		vec3 n = hole_n[i].xyz;
		vec3 d = wp - holes[i].xyz;
		float dn = dot(d, n);
		if (dn > 0.3 || dn < -hole_n[i].w || wp.y > 3.2) {
			continue;
		}
		vec3 t = normalize(cross(n, vec3(0.0, 1.0, 0.0)));
		float u = dot(d, t);
		float v = d.y * 1.2;
		if (length(vec2(u, v)) < holes[i].w * hole_jag(atan(v, u), holes[i].x * 1.3 + holes[i].z)) {
			return true;
		}
	}
	return false;
}
