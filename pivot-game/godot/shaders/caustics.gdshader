// The net of light on the bottom of the lido's pools.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float night = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mod(at.xz * 1.35, 6.28318) - 250.0;
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 4; n++) {
		float t = TIME * 0.55 * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(t - i.x) + sin(t + i.y), sin(t - i.y) + cos(t + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + t) / 0.005), p.y / (cos(i.y + t) / 0.005)));
	}
	c = pow(abs(1.17 - pow(c / 4.0, 1.4)), 8.0);
	float far = smoothstep(70.0, 30.0, length(VERTEX));
	ALBEDO = vec3(0.75, 1.0, 0.95) * clamp(c, 0.0, 1.0) * 0.32 * far * mix(1.0, 0.25, night);
}
