// The tubes themselves.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.2, 0.6, 1.0);
uniform float disco = 0.0;
uniform float night = 0.0;

void fragment() {
	vec3 c = mix(colour, clamp(abs(fract(TIME * 0.25 + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0), disco);
	ALBEDO = mix(c, vec3(1.0), 0.35) * mix(1.1, 3.2, night);
}
