// The lido's water: clear, blue, never quite still. `rim` metres of it are the edge, where it laps.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.12, 0.62, 0.72, 1.0);
uniform vec4 ring = vec4(0.0, 0.0, 100.0, 0.0);       // the last splash: where (x, z), how long ago (s), how big

varying vec3 at;

vec2 wave(vec2 p, vec2 d, float l, float s, float t) {
	return d * cos(dot(p, d) * l + t * s) * 0.5;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float t = TIME;
	vec2 g = wave(p, vec2(0.80, 0.60), 3.1, 1.7, t) + wave(p, vec2(-0.55, 0.83), 4.3, -2.1, t) + wave(p, vec2(0.20, -0.98), 6.7, 2.9, t) * 0.7 + wave(p, vec2(-0.96, -0.28), 9.1, 3.7, t) * 0.5;
	float r = distance(p, ring.xy);
	float age = ring.z;
	float k = ring.w * exp(-age * 0.9) * smoothstep(3.4 * age + 0.6, 3.4 * age - 0.4, r) * exp(-r * 0.16);
	g += normalize(p - ring.xy + 0.001) * sin(r * 5.0 - age * 13.0) * k * 3.0;
	vec3 n = normalize(vec3(-g.x * 0.055, 1.0, -g.y * 0.055));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp(0.30 + 0.55 * f + k * 0.25, 0.0, 0.92);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
