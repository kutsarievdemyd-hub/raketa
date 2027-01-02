// The sky: the air's own colours and the clouds are worked out beforehand (tools/make_sky.py, half
// an octahedron each: straight up is in the middle, the horizon runs along the edges); here they're
// lit, put together with the sun or the moon and the stars, and turned ever so slowly.
// Nothing here depends on TIME: the sky lights the world too, and would have to be baked again
// every frame. The clouds' drift comes in through a global, which the bake doesn't look at.
shader_type sky;
render_mode use_debanding;

uniform sampler2D air : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D clouds : filter_linear_mipmap, repeat_disable, hint_default_black;   // sunlit, in the shade, how dense, how near
uniform sampler2D moon : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform vec3 air_light = vec3(1.0);
uniform vec3 sunlit = vec3(0.92, 0.85, 0.75);
uniform vec3 shade = vec3(0.27, 0.36, 0.52);
uniform vec3 sun_color = vec3(1.0, 0.9, 0.74);
uniform vec3 ground = vec3(0.20, 0.19, 0.17);
uniform float night = 0.0;
global uniform float sky_clock;

vec2 spot(vec3 d) {
	vec3 p = d / (abs(d.x) + abs(d.y) + abs(d.z));
	return vec2(p.x + p.z, p.x - p.z) * 0.5 + 0.5;
}

vec4 hash4(vec3 p) {
	vec4 q = fract(vec4(p.xyzx) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// a fine net over the sky, with a star in some of its meshes
vec3 stars(vec3 d, float wink) {
	vec3 a = abs(d);
	vec3 q = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, sign(d.x)) : a.y > a.z ? vec3(d.xz / a.y, 3.0) : vec3(d.xy / a.z, 5.0 + sign(d.z));
	vec2 g = q.xy * 62.0;
	vec2 c = floor(g);
	vec4 h = hash4(vec3(c, q.z * 17.0));
	vec2 off = g - c - 0.2 - 0.6 * h.xy;
	float big = max(0.0, h.z - 0.62) / 0.38;
	float bright = 0.05 + pow(big, 7.0) * 2.6;
	float s = exp(-dot(off, off) * mix(900.0, 330.0, big)) * bright * step(0.62, h.z);
	s *= 0.82 + 0.18 * sin(wink * (2.0 + 5.0 * h.w) + h.x * 40.0);
	return mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.68), h.w * h.w) * s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 up = normalize(vec3(d.x, max(d.y, 0.004), d.z));
	vec3 low = texture(air, spot(normalize(vec3(d.x, max(d.y, 0.0) * 0.4 + 0.035, d.z)))).rgb * air_light;
	vec3 col = texture(air, spot(up)).rgb * air_light;
	vec3 sd = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float s = max(dot(d, sd), 0.0);
	vec4 c;
	if (AT_CUBEMAP_PASS) {
		c = textureLod(clouds, spot(up), 3.0);
	} else {
		float t = 0.32 * sin(sky_clock * 0.0026);
		vec2 r = vec2(cos(t), sin(t));
		c = texture(clouds, spot(normalize(vec3(up.x * r.x - up.z * r.y, up.y, up.x * r.y + up.z * r.x))));
	}
	float open = 1.0 - c.b;
	if (night < 0.5) {
		// the sun: a disc with a soft glare round it
		col += sun_color * (pow(s, 900.0) * 1.2 + pow(s, 90.0) * 0.16 + pow(s, 14.0) * 0.05) * (0.35 + 0.65 * open);
		if (!AT_CUBEMAP_PASS) {
			col += sun_color * smoothstep(0.99990, 0.99994, s) * 26.0 * open * open;
		}
	} else if (!AT_CUBEMAP_PASS) {
		vec3 side = normalize(cross(sd, vec3(0.0, 1.0, 0.0)));
		vec2 m = vec2(dot(d, side), dot(d, cross(side, sd))) / 0.030;
		vec4 disc = s > 0.9 && max(abs(m.x), abs(m.y)) < 1.0 ? textureLod(moon, m * vec2(0.5, -0.5) + 0.5, 0.0) : vec4(0.0);
		col += stars(d, sky_clock) * smoothstep(0.02, 0.35, d.y) * (1.0 - disc.a);
		col = mix(col, disc.rgb * vec3(2.1, 2.05, 1.9), disc.a);
	}
	vec3 lit = 4.0 * c.r * c.r * sunlit + 1.25 * c.g * shade;
	col = col * open + lit * c.a + low * c.b * (1.0 - c.a);
	if (AT_CUBEMAP_PASS) {
		// (what lies below lights things from beneath)
		col = mix(col, ground, smoothstep(0.02, -0.12, d.y));
	} else {
		col = mix(col, low, smoothstep(0.012, -0.002, d.y));
	}
	COLOR = col;
}
