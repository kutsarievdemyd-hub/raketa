#include "slabs.gdshaderinc"

void fragment() {
	vec3 n = normalize(facing);
#ifdef THIN
	if (!FRONT_FACING) {
		n = -n;
	}
#endif
	vec2 m;
	vec3 t = vec3(1.0, 0.0, 0.0);
	vec3 b = vec3(0.0, 1.0, 0.0);
	if (way.x < 0.5) {
		m = vec2(-at.z, -at.y);
		t = vec3(0.0, 0.0, -1.0);
	} else if (way.x < 1.5) {
		m = at.xz;
		b = vec3(0.0, 0.0, -1.0);
	} else if (way.x < 2.5) {
		m = vec2(at.x, -at.y);
	} else {
		m = UV;
		vec3 px = dFdx(at);
		vec3 py = dFdy(at);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		vec3 q = cross(py, n);
		vec3 r = cross(n, px);
		t = q * ux.x + r * uy.x;
		b = -(q * ux.y + r * uy.y);
		float s = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
		t *= s;
		b *= s;
	}
	vec3 c = paint.rgb;
	float rough = paint.a;
	vec4 near_g = texture(grunge, m * 0.055);
	float far_g = texture(grunge, m * 0.0083 + vec2(0.31, 0.77)).a;
	if (look.x < 254.0) {
		// (64 more: the same, cast in slabs)
		bool cast = look.x > 63.5;
		vec3 uv = vec3(m * look.y, cast ? look.x - 64.0 : look.x);
		c *= texture(skins, uv).rgb;
		vec3 f = texture(reliefs, uv).rgb;
		n = normalize(n + (t * (f.x * 2.0 - 1.0) + b * (f.y * 2.0 - 1.0)) * 0.85);
		rough *= f.z;
		if (cast) {
			vec4 s = slabs(m, near_g);
			c = mix(c * s.rgb, vec3(0.03, 0.029, 0.028), s.a * 0.82);
		}
	}
	float dirt = way.y;
	// (a plain thing that's clean stays plain: it may be on the move, and this goes by the spot)
	// (the ground less than a wall: it has no rain running down it)
	c *= 1.0 + ((near_g.r - 0.5) * (way.x == 1.0 ? 0.22 : 0.5) + (far_g - 0.5) * (way.x == 1.0 ? 0.36 : 0.45)) * ((look.x < 254.0 ? 0.25 : 0.0) + 0.75 * dirt);
	if (way.x != 1.0) {
		// rain has run down it, and the street has splashed up at it
		float foot = smoothstep(0.9, 0.0, at.y + (near_g.b - 0.5) * 0.7);
		float runs = near_g.g * smoothstep(0.35, 0.85, far_g);
		c *= mix(vec3(1.0), vec3(0.66, 0.6, 0.52), (foot * 0.65 + runs * 0.3) * dirt);
	}
	rough = clamp(rough + (near_g.b - 0.5) * 0.12 * min(dirt * 4.0, 1.0), 0.03, 1.0);
	if (look.x > 253.5 && look.x < 254.5) {
		// a lamp
		EMISSION = paint.rgb * (look.z > 0.5 ? lamps : 1.0) / look.y;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = look.x > 253.5 && look.x < 254.5 ? 0.0 : look.z;
	SPECULAR = look.w;
#ifdef MAY_RIDE
	if (rides) {
		n = normalize(mat3(MODEL_MATRIX) * n);
	}
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
