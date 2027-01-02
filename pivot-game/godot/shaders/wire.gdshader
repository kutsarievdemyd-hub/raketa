// A cable or a wire: never thinner than about a pixel, however far off it is (it gets paler instead of
// breaking up into dots). The mesh is a thin tube; NORMAL points outwards.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.07, 0.075, 0.085);
uniform float thick = 0.03;       // half as thick as it's in the mesh

varying float thin;

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float least = d * 0.72 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]) * 2.0;
	least = d * 1.1 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float w = max(thick, least);
	VERTEX += NORMAL * (w - thick);
	thin = clamp(thick / w, 0.0, 1.0);
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.8;
	ALPHA = clamp(0.25 + thin * 0.9, 0.0, 1.0);
}
