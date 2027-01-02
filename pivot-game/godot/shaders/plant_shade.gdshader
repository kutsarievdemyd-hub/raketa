// What the plants throw their shadows with (woods.gd): solid pieces as big as the leaves on them
// (tools/make_shades.py). No pictures to look up, nothing cut out: the sun's maps are drawn four times over,
// and a wood is thirty leaves deep. It sways like plant.gdshader.
shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;
instance uniform vec4 reach = vec4(-1.0, 40.0, 4.0, 0.0);

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	if (distance(foot, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) > reach.y) {
		VERTEX = vec3(0.0);
	} else if (COLOR.a > 0.1) {
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float own = fract(INSTANCE_CUSTOM.x);
		float high = max(at.y - foot.y, 0.0);
		float gust = textureLod(grunge, foot.xz * 0.0016 - TIME * vec2(0.011, 0.007), 0.0).a;
		gust = 0.35 + 1.5 * smoothstep(0.35, 0.72, gust);
		float a = TIME * (1.0 + own * 0.5) + foot.x * 0.05 + foot.z * 0.04 + own * 6.28;
		vec2 sway = vec2(0.83, 0.56) * (0.6 + 0.4 * sin(a)) + vec2(-0.56, 0.83) * 0.3 * sin(a * 0.73 + 1.0);
		vec2 off = sway * (high * high / (high + 5.0) * 0.016 * reach.w * gust * wind);
		// (the other way round: back into the plant's own space, which is only turned and made bigger)
		mat3 m = mat3(MODEL_MATRIX);
		VERTEX += transpose(m) * vec3(off.x, 0.0, off.y) / max(dot(m[1], m[1]), 0.0001);
	}
}
