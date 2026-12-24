// What the town is made of. Every surface is laid over with a layer of the same two texture
// arrays, straight on along the axis it faces most (one look-up where mixing three projections
// took nine), and nothing repeats: broad blotches run through all of it, and what stands on the
// ground is dirtier at its foot.
uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float lamps = 1.0;   // how bright the street lamps are (by day they're off, or nearly)

varying vec3 at;             // where (in the world; for what moves about: in its own space)
varying vec3 facing;
varying flat vec4 look;      // layer, repeats a metre, metallic, specular
varying flat vec4 paint;     // colour, roughness
varying flat vec2 way;       // laid on along x (0), y (1), z (2), or by its own uv (3); how dirty

float axis_of(vec3 n) {
	vec3 a = abs(n) * vec3(1.0, 1.02, 0.98);     // (so that a slope of exactly 45 degrees knows its mind)
	return a.y >= a.x && a.y >= a.z ? 1.0 : a.x >= a.z ? 0.0 : 2.0;
}

vec3 to_light(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
