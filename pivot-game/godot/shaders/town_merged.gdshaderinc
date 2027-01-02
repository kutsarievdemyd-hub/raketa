void vertex() {
	vec4 k = floor(CUSTOM0 * 255.0 + 0.5);
	look = vec4(k.x, 16.0 / max(k.y, 1.0), floor(k.z / 16.0) / 15.0, mod(k.z, 16.0) / 14.0);
	paint = vec4(to_light(COLOR.rgb), COLOR.a);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
	way = vec2(k.w > 127.5 ? 3.0 : axis_of(facing), mod(k.w, 128.0) / 127.0);
}
