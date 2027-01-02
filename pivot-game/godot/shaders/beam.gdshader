// A searchlight's beam in the haze: thicker where you look along it, thinner further from the lamp.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform sampler2D behind_tex : hint_depth_texture, filter_nearest, repeat_disable;

void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float along = UV.y * 2.0;     // (0 at the lamp; the side of a cylinder has the upper half of its picture)
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(behind_tex, SCREEN_UV).x, 1.0);
	float gap = -w.z / w.w + VERTEX.z;
	ALBEDO = tint.rgb * rim * mix(0.34, 0.03, clamp(sqrt(along), 0.0, 1.0)) * smoothstep(0.0, 3.0, gap) * smoothstep(1.0, 6.0, -VERTEX.z);
}
