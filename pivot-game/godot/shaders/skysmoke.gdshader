// A stunt plane's smoke: every puff has its place along the way it flies, and all that changes is
// how long ago the plane came past (air_traffic.gd says what time it is on that way).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

uniform sampler2D lumps : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform float now = 0.0;
uniform float until = 100000.0;      // (nobody flies on after that)
uniform float life = 26.0;
uniform vec4 tint : source_color = vec4(1.0);

varying float age;
varying float own;

void vertex() {
	float t = now - INSTANCE_CUSTOM.x;
	bool on = t > 0.0 && t < life && INSTANCE_CUSTOM.x < until;
	age = clamp(t / life, 0.0, 1.0);
	own = INSTANCE_CUSTOM.y;
	float size = on ? mix(1.5, 8.5, sqrt(age)) : 0.0;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(0.55, 0.1, 0.25) * t + (vec3(own, fract(own * 7.0), fract(own * 13.0)) - 0.5) * 2.2 * age;
	mat4 m = mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(at, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r2 = dot(p, p);
	if (r2 > 1.0) {
		discard;
	}
	float z = sqrt(1.0 - r2);
	float a = own * 6.2832;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	vec4 l = texture(lumps, q * 0.27 + own * vec2(7.31, 3.17));
	float d = smoothstep(0.02, 0.5, z * z + (l.r - 0.55) * (0.6 + 0.8 * age));
	NORMAL = normalize(vec3(p - (l.gb - 0.5) * vec2(1.0, -1.0) * z, z * 0.9 + 0.2));
	ALBEDO = tint.rgb * (0.75 + 0.35 * l.r);
	ROUGHNESS = 1.0;
	ALPHA = d * tint.a * pow(1.0 - age, 1.2) * mix(0.95, 0.6, age);
}
