shader_type spatial;
// The lamps of the traffic lights (scripts/lights.gd): which of them burns, by the clock everybody shares.
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled;

uniform float now = 0.0;
uniform float power = 1.25;      // (the film we shoot on turns bright colours pale: no more than that)

varying vec3 tone;

void vertex() {
	// which lamp (0 red, 1 amber, 2 green), how far its crossing lags behind, for those along x?, 0 fine, 1 blinking, 2 dead
	vec4 of = INSTANCE_CUSTOM;
	float t = mod(now + of.y + of.z * 13.0, 26.0);
	float on = t < 10.0 ? 2.0 : t < 12.4 ? 1.0 : 0.0;
	bool lit = abs(on - of.x) < 0.5;
	if (of.w > 0.5) {
		lit = of.w < 1.5 && abs(of.x - 1.0) < 0.5 && fract(now / 1.3) < 0.55;
	}
	if (!lit) {
		VERTEX = vec3(0.0);
	}
	tone = COLOR.rgb;
}

void fragment() {
	ALBEDO = tone * power;
}
