// One piece of a broken thing: draws the original model but only the part inside this
// piece's box, so the shards are real bits of the vase/table (same colours, same texture).
// The inside of the cut shows as raw material.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_tex = false;
uniform bool in_verts = false;   // the colours are in the vertices (Art.folded)
uniform float roughness = 0.6;
uniform vec3 inner : source_color = vec3(0.92, 0.88, 0.8);
uniform mat4 to_body;     // mesh space -> the piece's body space
uniform vec3 cut_lo;      // where it's cut, in body space (further out where the thing itself ends)
uniform vec3 cut_hi;
uniform vec3 wobble_seed = vec3(0.0);

varying vec3 v_body;

float h(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55); }

void vertex() {
	v_body = (to_body * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// jagged edges: wobble the cut planes a little
	vec3 q = v_body;
	vec3 w = vec3(sin(q.y * 23.0 + wobble_seed.x) + sin(q.z * 31.0), sin(q.x * 27.0 + wobble_seed.y) + sin(q.z * 19.0), sin(q.x * 21.0 + wobble_seed.z) + sin(q.y * 29.0)) * 0.012;
	q += w;
	if (any(lessThan(q, cut_lo)) || any(greaterThan(q, cut_hi))) discard;
	vec4 c = albedo;
	if (use_tex) c *= texture(albedo_tex, UV);
	float rough = roughness;
	if (in_verts) {
		c.rgb *= mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
		// (how rough it is, too, and nothing of that sort shines much)
		rough = clamp(COLOR.a, 0.25, 1.0);
		SPECULAR = 0.25;
	}
	if (FRONT_FACING) {
		ALBEDO = c.rgb;
		ROUGHNESS = rough;
	} else {
		ALBEDO = in_verts ? mix(c.rgb, vec3(0.8), 0.45) : mix(inner, c.rgb, 0.25);
		ROUGHNESS = 0.95;
	}
}
