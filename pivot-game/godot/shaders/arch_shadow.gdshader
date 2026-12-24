// The simple shape that casts a big structure's shadow (arch.gd): moved a little away from the
// light, so that where it isn't quite the shape of the real thing it doesn't darken the real thing.
// (Moved along the light, the shadow it throws stays where it is.)
shader_type spatial;
render_mode cull_disabled, unshaded, skip_vertex_transform;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.z -= 0.45;
}
