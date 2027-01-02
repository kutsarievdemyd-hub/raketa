// The white line behind an airliner miles up: a ribbon along the whole of its way, of which you see
// what it has flown in the last minute. NORMAL: which way it flies, UV.x: which edge, UV.y: how far
// along, UV2.x: when it comes past there.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D lumps : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform float now = 0.0;
uniform float life = 70.0;
uniform vec4 tint : source_color = vec4(1.0);

varying float age;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = normalize(mat3(MODEL_MATRIX) * NORMAL);
	age = (now - UV2.x) / life;
	float a = clamp(age, 0.0, 1.0);
	float d = length(CAMERA_POSITION_WORLD - o);
	float px = d * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float wide = max(mix(5.0, 46.0, a), px * 1.4);
	vec3 side = normalize(cross(dir, CAMERA_POSITION_WORLD - o));
	o += side * (UV.x - 0.5) * wide - vec3(0.0, 1.0, 0.0) * 18.0 * a;
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (age <= 0.0 || age >= 1.0) {
		discard;
	}
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	float n = texture(lumps, vec2(UV.x * 0.3 + 0.2, UV.y * 1.3)).r * 0.6 + texture(lumps, vec2(UV.x * 0.2 + 0.6, UV.y * 0.31)).r * 0.4;
	float d = smoothstep(0.0, 0.55, e + (n - 0.5) * (0.4 + 1.6 * age));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * d * smoothstep(0.0, 0.006, age) * pow(1.0 - age, 1.3) * mix(1.0, 0.55, smoothstep(0.0, 0.4, age));
}
