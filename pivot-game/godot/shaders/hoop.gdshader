// The gates of a race (races.gd): a band of light bent into a hoop, with arrows running along it up to the top.
// UV.x: across the band (0..1), UV.y: how far round (m). kind 0: a gate, 1: the last one (chequers), 2: a box on the ground.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.15, 1.0);
uniform float kind = 0.0;
uniform float strong = 1.0;
uniform float half_round = 10.0;    // m from the foot to the top
uniform float pop = 0.0;            // it's been gone through: opens up and goes out (0..1)

varying float far;

void vertex() {
	VERTEX.xy *= 1.0 + 0.35 * pop;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	if (kind < 1.5) {
		// (seen from afar it's drawn broader, or there'd be a hair of it)
		VERTEX.xy += normalize(VERTEX.xy) * (UV.x * 2.0 - 1.0) * clamp(far - 20.0, 0.0, 700.0) * 0.0055;
	}
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float edge = smoothstep(0.80, 0.90, abs(u));
	float s = half_round - abs(UV.y - half_round);       // up both sides
	float a = 0.0;
	vec3 col = tint.rgb;
	if (kind > 1.5) {
		float k = smoothstep(0.35, 0.5, abs(fract(UV.y * 0.5 + TIME * 0.35 + UV.x * 0.5) - 0.5));
		a = (1.0 - UV.x) * (0.35 + 0.45 * k);
	} else if (kind > 0.5) {
		float c = mod(floor(UV.x * 3.0) + floor(UV.y * 2.2), 2.0);
		col = mix(vec3(0.04), vec3(1.0), c);
		a = 0.92;
	} else {
		float k = fract((s - abs(u) * 0.55) * 0.62 - TIME * 0.9);
		float arrow = smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.42, 0.50, k));
		a = mix(0.26 + 0.66 * arrow, 0.95, edge);
		a = mix(a, 0.92, smoothstep(40.0, 130.0, far));
		col = mix(col, vec3(1.0), 0.25 * edge);
	}
	ALBEDO = col * 1.15;
	ALPHA = a * strong * (1.0 - pop) * smoothstep(1.0, 4.0, far);
}
