// Everything that shines on the big things that stay put (arch.gd): one surface for all of it.
// COLOR.rgb: its colour, COLOR.a: how brightly (eighths); UV.x: 0 always on, 1 at night only,
// 2 blinks, 3 flashes, 4 it's lava: creeping, with a crust; UV.y: when (a part of its turn); CUSTOM0.rgb:
// what it is while it's off.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float night = 0.0;

varying flat vec4 lit;
varying flat vec3 off;
varying flat float hot;
varying vec3 where;

float speck(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float lumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(speck(i), speck(i + vec3(1, 0, 0)), f.x), mix(speck(i + vec3(0, 1, 0)), speck(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(speck(i + vec3(0, 0, 1)), speck(i + vec3(1, 0, 1)), f.x), mix(speck(i + vec3(0, 1, 1)), speck(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 to_light(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	float on = 1.0;
	if (UV.x > 2.5) {
		float t = fract(TIME * 0.9 + UV.y);
		on = smoothstep(0.0, 0.02, t) * smoothstep(0.12, 0.05, t) * mix(1.0, 1.6, night);
	} else if (UV.x > 1.5) {
		on = smoothstep(0.42, 0.5, fract(TIME * 0.5 + UV.y)) * smoothstep(1.0, 0.92, fract(TIME * 0.5 + UV.y));
	} else if (UV.x > 0.5) {
		on = night;
	}
	lit = vec4(to_light(COLOR.rgb), COLOR.a * 8.0 * on);
	off = mix(to_light(CUSTOM0.rgb), lit.rgb, clamp(on, 0.0, 1.0));
	hot = step(3.5, UV.x);
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = off;
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
	EMISSION = lit.rgb * lit.a;
	if (hot > 0.5) {
		// it wells up from below: the crust tears, glows along the tears, and closes again
		vec3 p = where * 1.5 + vec3(0.0, TIME * 0.22, 0.0);
		float bend = lumps(p * 0.7 + 7.0);
		float a = lumps(p * vec3(1.0, 0.7, 1.0) + bend * 1.6 + vec3(TIME * 0.05, 0.0, TIME * 0.04));
		float b = lumps(p * 2.6 - bend * 2.0);
		float tear = 1.0 - smoothstep(0.0, 0.34, abs(a - 0.5) * 2.0 - (b - 0.5) * 0.22);
		float glow = clamp(tear * 0.8 + (1.0 - a) * 0.62 + (b - 0.5) * 0.25, 0.0, 1.0);
		ALBEDO = mix(vec3(0.035, 0.012, 0.008), vec3(0.16, 0.03, 0.004), glow);
		ROUGHNESS = mix(0.85, 0.45, glow);
		SPECULAR = 0.25;
		vec3 dull = vec3(0.32, 0.014, 0.0);
		vec3 mid = vec3(1.0, 0.13, 0.004);
		vec3 bright = vec3(2.1, 0.86, 0.08);
		EMISSION = (mix(dull, mid, smoothstep(0.1, 0.46, glow)) + (bright - mid) * smoothstep(0.55, 1.0, glow)) * lit.a * 2.6;
	}
}
