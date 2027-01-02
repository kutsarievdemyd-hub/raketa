// The rival's ghost (races.gd): a see-through machine of light, brighter along its edges, with lines running up it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.45, 0.95, 1.0, 1.0);
instance uniform float strong = 1.0;

varying vec3 where;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.7);
	float line = smoothstep(0.35, 0.5, abs(fract(where.y * 7.0 - TIME * 0.8) - 0.5));
	ALBEDO = tint.rgb * (0.75 + 0.7 * rim);
	ALPHA = clamp((0.16 + 0.62 * rim + 0.14 * line) * strong, 0.0, 1.0) * smoothstep(1.2, 5.0, length(VERTEX));
}
