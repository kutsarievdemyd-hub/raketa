// What the tubes under a car throw on the road: a soft patch round its outline.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 colour : source_color = vec3(0.2, 0.6, 1.0);
uniform float disco = 0.0;
uniform float night = 0.0;
instance uniform vec2 size = vec2(0.8, 2.0);
varying vec2 at;

vec3 round_and_round(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 q = abs(at) - size;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float k = d > 0.0 ? exp(-d * 4.2) * (1.0 - smoothstep(0.55, 0.9, d)) : 0.55 + 0.45 * exp(d * 3.0);
	vec3 c = mix(colour, round_and_round(TIME * 0.25 + at.y * 0.12), disco);
	ALBEDO = c * k * mix(0.10, 0.85, night);
}
