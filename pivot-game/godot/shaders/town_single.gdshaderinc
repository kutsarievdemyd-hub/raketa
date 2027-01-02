uniform float layer = 255.0;
uniform float repeats = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 1.0;
uniform float metal = 0.0;
uniform float shine = 0.18;
uniform float grime = 0.0;
uniform bool rides = false;      // it moves about: the texture goes along
uniform bool own_uv = false;

void vertex() {
	look = vec4(layer, repeats, metal, shine);
	paint = vec4(tint, roughness);
	mat3 turn = mat3(MODEL_MATRIX);
	if (rides) {
		vec3 size = vec3(length(turn[0]), length(turn[1]), length(turn[2]));
		at = VERTEX * size;
		facing = NORMAL / size;
	} else {
		at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		facing = MODEL_NORMAL_MATRIX * NORMAL;
	}
	way = vec2(own_uv ? 3.0 : axis_of(facing), grime);
}
