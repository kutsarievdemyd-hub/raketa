// Steam from under the street (fx.gd vent()): a handful of soft puffs that rise, grow and fade by the clock alone.
// Nothing works it out frame by frame, and every vent in the town shares this one.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;

varying float dense;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(foot.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float n = UV2.x;
	float r = UV2.y;
	float life = fract(TIME / 3.0 * (0.85 + 0.3 * r) + n + own);
	float t = life * 3.0;
	float a = r * 6.2832 * 5.0;
	vec3 mid = vec3(cos(a), 0.0, sin(a)) * (0.24 * fract(r * 7.3) + 0.12 * t) + vec3(0.0, 0.4 + 0.4 * r, 0.0) * t + vec3(0.075, 0.125, 0.025) * t * t;
	float size = 0.34 * (1.0 + r) * mix(0.3, 1.8, life);
	float turn = a + TIME * (r - 0.5) * 0.8;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV;
	VERTEX = mid + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
	dense = smoothstep(0.0, 0.2, life) * (1.0 - life) * 0.46;
}

void fragment() {
	// (a few lumps, so it isn't a disc)
	float d = length(UV) + 0.14 * sin(atan(UV.y, UV.x) * 5.0 + UV2.y * 40.0) * length(UV);
	ALBEDO = vec3(0.95, 0.96, 0.98);
	ALPHA = dense * smoothstep(1.0, 0.25, d);
}
