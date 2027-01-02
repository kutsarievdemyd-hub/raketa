// A gas flame (a balloon's burner) on an open cone: blue where it starts, then yellow, licking and
// see-through towards the tip.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, shadows_disabled, depth_draw_never;

void vertex() {
	float up = 1.0 - UV.y * 2.0;           // (the cone's side: 0 at the top of the picture)
	float h = clamp(up, 0.0, 1.0);
	VERTEX.xz += vec2(sin(TIME * 31.0 + h * 9.0), cos(TIME * 27.0 + h * 8.0)) * 0.05 * h;
	VERTEX.xz *= 1.0 + 0.7 * h * (1.0 - h) * 2.0;
}

void fragment() {
	float h = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	float edge = abs(dot(normalize(NORMAL), VIEW));
	vec3 c = mix(vec3(0.15, 0.4, 1.6), vec3(2.6, 1.35, 0.35), smoothstep(0.05, 0.28, h));
	c = mix(c, vec3(1.9, 0.55, 0.08), smoothstep(0.45, 0.95, h));
	ALBEDO = c * 1.6;
	ALPHA = (0.25 + 0.75 * edge) * (1.0 - smoothstep(0.55, 1.0, h)) * smoothstep(0.0, 0.06, h + 0.03);
}
