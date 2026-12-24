// What a plane pulls along behind it: a long strip of cloth that snakes in the wind. Its words read
// the right way round from both sides.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D words : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	float k = UV.x;
	float w = sin(TIME * 5.2 - k * 13.0) * 0.55 + sin(TIME * 3.1 - k * 6.0 + 1.0) * 0.5;
	float s = cos(TIME * 5.2 - k * 13.0) * 0.55;
	VERTEX.x += w * (0.15 + k * 1.1);
	VERTEX.y += sin(TIME * 2.3 - k * 5.0) * 0.4 * k - k * 0.9;
	NORMAL = normalize(vec3(1.0, 0.0, -s * 0.55));
}

void fragment() {
	vec2 uv = FRONT_FACING ? vec2(1.0 - UV.x, UV.y) : UV;
	ALBEDO = texture(words, uv).rgb;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.35;
}
