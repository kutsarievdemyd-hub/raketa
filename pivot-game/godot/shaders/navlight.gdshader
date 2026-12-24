// The lamps of something that flies: red on the left wing, green on the right, a white flash at the
// tail, a red one on its back and the landing lamps in front. One mesh of little squares that face
// you and never get smaller than a few pixels: at night that's all you see of it, from miles away.
// VERTEX: where the lamp is (all four corners), UV: which corner, COLOR: its colour, UV2.x: how
// (0 steady, 1 a double flash, 2 a slow one, 3 a landing lamp: only from in front), UV2.y: when,
// NORMAL: which way a landing lamp shines.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform float night = 0.0;
instance uniform float land = 0.0;
instance uniform float turn = 0.0;

varying vec3 shine;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - o;
	float d = max(length(to_eye), 0.5);
	float px = d * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float size = max(0.6, px * mix(3.6, 6.5, night));
	float k = mix(0.22, 1.6, night);
	if (UV2.x > 2.5) {
		float ahead = max(dot(normalize(mat3(MODEL_MATRIX) * NORMAL), to_eye / d), 0.0);
		float glare = pow(ahead, 40.0);
		k = land * (glare * 3.0 + pow(ahead, 6.0) * 0.5) * mix(0.9, 2.4, night);
		size = max(1.1, px * mix(5.0, 24.0, clamp(glare, 0.0, 1.0)) * mix(0.7, 1.0, night));
	} else if (UV2.x > 1.5) {
		k *= smoothstep(0.86, 0.96, sin((TIME * 0.9 + UV2.y + turn) * 6.2832)) * 2.2;
	} else if (UV2.x > 0.5) {
		float t = fract(TIME * 0.8 + UV2.y + turn);
		k *= (smoothstep(0.05, 0.0, t) + smoothstep(0.05, 0.0, abs(t - 0.14))) * 3.0;
	}
	shine = pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)) * k * mix(1.2, 4.0, night) * smoothstep(9000.0, 6000.0, d);
	vec4 v = VIEW_MATRIX * vec4(o, 1.0);
	v.xyz *= 1.0 - min(0.5 / d, 0.5);
	VERTEX = v.xyz + vec3((UV * 2.0 - 1.0) * size * (k > 0.002 ? 1.0 : 0.0), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = shine * (smoothstep(0.26, 0.08, r) + pow(max(1.0 - r, 0.0), 2.6) * 0.5);
}
