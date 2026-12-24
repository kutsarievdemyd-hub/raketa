// The lamps of an airfield: all of them in one multimesh of little squares that always face you and
// never get smaller than a couple of pixels, so a runway can be seen from miles away.
// INSTANCE_CUSTOM: x how (0 steady, 1 the running flash, 2 a glide path lamp: white from above its
// angle, red from below it, 3 blinks), y its turn or the sine of its angle, z how bright by day.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform float night = 0.0;

varying vec3 shine;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - o;
	float d = max(length(to_eye), 0.5);
	float px = d * 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);     // (how big a pixel is there)
	float size = max(0.5, px * 4.2);
	vec3 col = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	float k = mix(INSTANCE_CUSTOM.z, 1.0, night);
	if (INSTANCE_CUSTOM.x > 2.5) {
		k *= smoothstep(0.55, 0.6, abs(fract(TIME * 0.6 + INSTANCE_CUSTOM.y) - 0.5) + 0.12);
	} else if (INSTANCE_CUSTOM.x > 1.5) {
		float up = to_eye.y / d;
		col = mix(vec3(1.0, 0.06, 0.03), vec3(1.0, 0.95, 0.85), smoothstep(INSTANCE_CUSTOM.y - 0.0012, INSTANCE_CUSTOM.y + 0.0012, up));
	} else if (INSTANCE_CUSTOM.x > 0.5) {
		float t = fract(TIME * 1.1 - INSTANCE_CUSTOM.y);
		k *= smoothstep(0.07, 0.0, t) * 3.0;
	}
	shine = col * k * mix(1.4, 6.0, night) * smoothstep(9000.0, 5000.0, d);
	vec4 v = VIEW_MATRIX * vec4(o, 1.0);
	v.xyz *= 1.0 - min(0.4 / d, 0.5);
	VERTEX = v.xyz + vec3(VERTEX.xy * size * (k > 0.001 ? 1.0 : 0.0), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = smoothstep(0.42, 0.18, r);
	float halo = pow(max(1.0 - r, 0.0), 2.5) * 0.55;
	ALBEDO = shine * (core + halo);
}
