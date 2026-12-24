// Everything that shines on the big things that stay put (arch.gd): one surface for all of it.
// COLOR.rgb: its colour, COLOR.a: how brightly (eighths); UV.x: 0 always on, 1 at night only,
// 2 blinks, 3 flashes; UV.y: when (a part of its turn); CUSTOM0.rgb: what it is while it's off.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform float night = 0.0;

varying flat vec4 lit;
varying flat vec3 off;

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
}

void fragment() {
	ALBEDO = off;
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
	EMISSION = lit.rgb * lit.a;
}
