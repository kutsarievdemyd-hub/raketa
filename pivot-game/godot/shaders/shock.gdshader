// The front of a blast: a bubble of squeezed air, seen where it's edge-on, that's gone before you
// know what it was.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform float fade = 1.0;

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = vec3(1.0, 0.93, 0.82) * 0.9;
	ALPHA = pow(rim, 3.5) * (1.0 - smoothstep(0.93, 1.0, rim)) * fade;
}
