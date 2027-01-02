// A car from across the street, all of it in one surface: its colours are in the vertices and
// only the paint is its own, so a street full of them is drawn a kind at a time. What a vertex
// is made of is in its alpha: 0 paint, 0.2 glass, 0.4 bright metal, 0.6 headlight, 0.8 tail
// light, 1 anything matt.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

instance uniform vec4 paint : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform float lamps = 1.0;

varying flat vec4 part;

void vertex() {
	vec3 c = COLOR.rgb;
	part = vec4(mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))), COLOR.a);
}

void fragment() {
	int what = int(part.a * 5.0 + 0.5);
	ALBEDO = part.rgb;
	ROUGHNESS = 0.6;
	if (what == 0) {
		ALBEDO = paint.rgb;
		ROUGHNESS = 0.28;
		METALLIC = 0.25;
	} else if (what == 1) {
		ALBEDO = vec3(0.075, 0.1, 0.12);
		ROUGHNESS = 0.06;
		SPECULAR = 0.6;
	} else if (what == 2) {
		ROUGHNESS = 0.2;
		METALLIC = 0.9;
	} else if (what == 3) {
		ROUGHNESS = 0.15;
		EMISSION = part.rgb * 0.5 * lamps;
	} else if (what == 4) {
		ROUGHNESS = 0.2;
		EMISSION = part.rgb * 0.25 * lamps;
	}
}
