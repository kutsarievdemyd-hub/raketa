// What's shown on the drive-in's screen: one picture out of the sheet (8 across, 9 down) at a time, with the dust,
// the shake and the flicker of a film that's been round the projector a few hundred times too often. By day it's
// a picture on a white wall, by night it shines.
shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int frame = 0;
uniform int gone = 0;            // which of its eight sheets of board aren't there any more
uniform float night = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	ivec2 cell = ivec2(3 - int(UV.x * 4.0), 1 - int(UV.y * 2.0));
	if (((gone >> (cell.y * 4 + cell.x)) & 1) == 1) {
		discard;
	}
	float tick = floor(TIME * 14.0);
	vec2 shake = vec2(hash(tick) - 0.5, hash(tick + 0.37) - 0.5) * vec2(0.002, 0.005);
	// (half a dot in from the edge, so that the neighbours don't show)
	vec2 q = clamp(UV + shake, vec2(0.004, 0.007), vec2(0.996, 0.993));
	vec2 one = vec2(1.0 / 8.0, 1.0 / 9.0);
	vec3 c = textureGrad(sheet, (vec2(float(frame % 8), float(frame / 8)) + q) * one, dFdx(UV) * one, dFdy(UV) * one).rgb;
	// a scratch that wanders, a hair now and then
	float at = 0.2 + 0.6 * hash(floor(TIME * 1.7));
	c += 0.22 * smoothstep(0.0016, 0.0, abs(UV.x - at - 0.004 * sin(UV.y * 9.0 + tick))) * step(0.45, hash(floor(TIME * 1.7) + 0.5));
	vec2 spot = vec2(hash(tick + 0.1), hash(tick + 0.2));
	c *= 1.0 - 0.8 * smoothstep(0.012, 0.004, length((UV - spot) * vec2(1.78, 1.0))) * step(0.6, hash(tick + 0.3));
	c *= 0.95 + 0.05 * hash(tick + 0.7);
	ALBEDO = c * 0.8;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	EMISSION = c * mix(0.35, 1.15, night);
}
