// A puff of smoke, steam, dust or fire. It's a lumpy ball, not a picture of one: the sun is on the
// side where the sun is, its rim frays into its lumps, and while it's hot it glows from inside
// through the gaps in its own soot. (Drawn on GPUParticles3D; see boom.gd.)
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

uniform sampler2D lumps : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D behind_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float heat = 0.0;     // how hot it's born
uniform float cool = 2.0;     // how fast that's over
uniform float dense = 1.0;
uniform float fray = 0.8;     // how ragged its rim is, and more so with age

varying float age;
varying float own;
varying float size;
varying vec2 turn;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	own = fract(float(INSTANCE_ID) * 0.618034 + 0.137);
	turn = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	size = length(MODEL_MATRIX[0].xyz) * 0.5;
	mat4 m = mat4(INV_VIEW_MATRIX[0] * size * 2.0, INV_VIEW_MATRIX[1] * size * 2.0, INV_VIEW_MATRIX[2] * size * 2.0, MODEL_MATRIX[3]);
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
	vec2 q = mat2(vec2(turn.x, -turn.y), vec2(turn.y, turn.x)) * p;
	// (the lumps roll outward as it grows)
	vec4 a = texture(lumps, q * (0.30 - 0.07 * age) + own * vec2(7.31, 3.17) + vec2(0.0, age * 0.08));
	vec4 b = texture(lumps, q * (0.74 - 0.2 * age) + own * vec2(2.71, 9.13));
	float lump = a.r * 0.62 + b.r * 0.26 + a.a * 0.12;
	vec2 lean = (a.gb - 0.5) * 1.3 + (b.gb - 0.5) * 0.8;
	lean = mat2(turn, vec2(-turn.y, turn.x)) * lean;
	float worn = fray * (0.55 + 0.9 * age);
	float d = smoothstep(0.02, 0.34, z * z * 0.95 + (lump - 0.55) * worn);
	// it fades into what stands in it, and where it would be in your face
	float dz = texture(behind_tex, SCREEN_UV).x;
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	float gap = -w.z / w.w + VERTEX.z;
	d *= smoothstep(-0.1, 0.45, gap / max(size, 0.05) + 0.15 * z) * smoothstep(0.25, 0.25 + size * 1.1, -VERTEX.z);
	NORMAL = normalize(vec3(p - vec2(lean.x, -lean.y) * 0.55 * z, z * 0.9 + 0.15));
	// fire: hottest where it's thickest and still young
	float h = heat * pow(max(1.0 - age, 0.0), cool) * (0.25 + 1.05 * lump) * (0.45 + 0.75 * z);
	vec3 fire = vec3(1.15, 0.13, 0.015) * smoothstep(0.12, 0.42, h) + vec3(3.4, 1.05, 0.1) * smoothstep(0.38, 0.8, h) + vec3(3.6, 3.3, 1.5) * smoothstep(0.8, 1.35, h);
	ALBEDO = COLOR.rgb * (0.55 + 0.6 * lump) * (1.0 - 0.8 * smoothstep(0.15, 0.6, h));
	EMISSION = fire * COLOR.a;
	ALPHA = clamp(d * dense * COLOR.a, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
