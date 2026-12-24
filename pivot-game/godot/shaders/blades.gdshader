// A propeller (or a rotor) going round too fast to see: a disc of smeared blades with the painted
// tips drawn out to a ring. On a square that's as big as the disc.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_disabled;

instance uniform vec4 how = vec4(3.0, 0.1, 0.0, 0.0);   // blades, how much of it is hub, how fast it turns (0: you see the blades themselves), how far round

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + how.w;
	float s = 0.5 + 0.5 * cos(a * how.x);
	float body = smoothstep(how.y, how.y + 0.08, r) * (1.0 - smoothstep(0.965, 1.0, r));
	float tip = smoothstep(0.86, 0.9, r) * (1.0 - smoothstep(0.95, 0.985, r));
	ALBEDO = mix(vec3(0.03, 0.032, 0.036), vec3(0.7, 0.45, 0.06), tip * 0.8);
	ROUGHNESS = 0.85;
	ALPHA = mix(0.05, 0.24, s * s * s) * body * how.z;
}
