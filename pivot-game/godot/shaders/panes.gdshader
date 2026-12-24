// Windows you can look INTO: a fake room behind each pane (interior mapping), with a floor, walls, a
// ceiling lamp and a bit of furniture, plus glass reflections and a window cross. Every window gets
// its own room from a hash of its position, so streets don't look copy-pasted. All the panes of a
// bit of town are one mesh (tiles.gd): four corners each, that know which way their window faces
// (normal, tangent) and how much it's stretched (UV2).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float daylight : hint_range(0.0, 1.0) = 1.0; // by day a lamp inside barely shows
uniform vec3 sky_tint : source_color = vec3(0.62, 0.76, 0.92);

varying vec3 v_obj;        // where on the pane (its middle is 0; as big as it was before it was stretched)
varying vec3 v_cam;        // where that's seen from
varying flat vec3 v_seed;  // (flat: a hash of it must be the same for the whole pane)
varying flat vec4 v_look;  // its frame's colour; how much of a lamp is on inside (up to 0.49), 0.5 more: curtains

float h1(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

vec3 to_light(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	v_obj = vec3((UV.x - 0.5) * 1.2, (0.5 - UV.y) * 1.5, 0.0);
	vec3 up = cross(NORMAL, TANGENT);
	vec3 mid = (MODEL_MATRIX * vec4(VERTEX - TANGENT * v_obj.x * UV2.x - up * v_obj.y * UV2.y, 1.0)).xyz;
	vec3 c = CAMERA_POSITION_WORLD - mid;      // (the tiles aren't turned)
	v_cam = vec3(dot(c, TANGENT) / UV2.x, dot(c, up) / UV2.y, dot(c, NORMAL));
	v_seed = floor(mid * 1.7 + 0.0137);        // (a bit off: where windows are is often a round number)
	v_look = vec4(to_light(COLOR.rgb), COLOR.a);
}

vec3 palette(float k) {
	vec3 a[6] = vec3[](vec3(0.93, 0.87, 0.76), vec3(0.80, 0.88, 0.84), vec3(0.95, 0.82, 0.80),
		vec3(0.84, 0.84, 0.93), vec3(0.97, 0.93, 0.80), vec3(0.78, 0.86, 0.95));
	return a[int(k * 5.99)];
}

void fragment() {
	bool drawn = v_look.a > 0.495;
	float L = (v_look.a - (drawn ? 0.5 : 0.0)) / 0.49 * mix(1.0, 0.3, daylight);
	float s1 = h1(v_seed);
	float s2 = h1(v_seed + 7.3);
	float s3 = h1(v_seed + 19.1);
	vec3 o = v_obj;
	vec3 d = normalize(v_obj - v_cam);
	// the room behind the glass (window centred in its front wall)
	float hw = 1.4 + s2 * 0.6;
	float fl = -1.05;
	float ce = 1.65;
	float dep = 2.6 + s3 * 1.8;
	vec3 room;
	float tx = ((d.x > 0.0 ? hw : -hw) - o.x) / d.x;
	float ty = ((d.y > 0.0 ? ce : fl) - o.y) / d.y;
	float tz = (-dep - o.z) / min(d.z, -0.0001);
	float t = min(tx, min(ty, tz));
	vec3 p = o + d * t;
	vec3 wall = palette(s1);
	float shade = 1.0;
	if (t == ty && d.y < 0.0) {
		// wooden floor boards
		float b = fract(p.x * 2.2 + floor(p.z * 0.9) * 0.37);
		room = mix(vec3(0.55, 0.38, 0.24), vec3(0.66, 0.47, 0.30), step(0.5, b)) * (0.8 + 0.2 * s2);
		// a rug
		if (abs(p.x) < hw * 0.5 && p.z < -0.8 && p.z > -dep + 0.7) room = mix(room, palette(fract(s1 + 0.5)) * vec3(0.9, 0.55, 0.5), 0.85);
	} else if (t == ty) {
		room = vec3(0.92, 0.91, 0.88);
		// ceiling lamp glow
		float lamp = 1.0 - smoothstep(0.0, 0.45, length(p.xz - vec2(0.0, -dep * 0.5)));
		room += vec3(1.0, 0.85, 0.6) * lamp * (0.4 + L * 2.0);
	} else if (t == tx) {
		room = wall * 0.82;
		// a door or a tall bookcase on one side
		float zc = -dep * (0.35 + 0.3 * s3);
		if (abs(p.z - zc) < 0.45 && p.y < 1.0) room = (s2 > 0.5) ? vec3(0.45, 0.30, 0.20) : vec3(0.35, 0.22, 0.15) + vec3(0.25, 0.1, 0.05) * step(0.5, fract(p.y * 3.0));
	} else {
		room = wall;
		// back wall: a picture, and a sofa or a desk silhouette
		if (abs(p.x - (s2 - 0.5)) < 0.35 && abs(p.y - 0.45) < 0.25) room = palette(fract(s3 + 0.3)) * vec3(0.6, 0.7, 0.9);
		if (abs(p.x - (s2 - 0.5)) < 0.38 && abs(p.y - 0.45) < 0.27 && !(abs(p.x - (s2 - 0.5)) < 0.33 && abs(p.y - 0.45) < 0.22)) room = vec3(0.2, 0.15, 0.1);
		if (abs(p.x + (s1 - 0.5) * 0.8) < 0.7 && p.y < fl + 0.75) room = (s3 > 0.4) ? palette(fract(s1 + 0.2)) * 0.55 : vec3(0.42, 0.28, 0.18);
	}
	// light falls off into the room; a lit room glows warm
	float depth_fade = clamp(1.0 - t / (dep * 1.6), 0.25, 1.0);
	vec3 inside = room * depth_fade;
	vec3 day = inside * inside * 0.75;
	vec3 night = inside * vec3(1.0, 0.82, 0.58) * 1.25;
	vec3 col = mix(day, night, L);
	vec2 uv = UV;
	// curtains
	float cur = drawn ? 0.24 + 0.06 * s2 : 0.04 + 0.05 * s3;
	float wave = 0.5 + 0.5 * sin(uv.x * 70.0);
	vec3 cur_col = mix(palette(fract(s3 + 0.6)), vec3(0.96, 0.62, 0.72), step(0.7, s1)) * (0.75 + 0.25 * wave);
	bool in_cur = uv.x < cur || uv.x > 1.0 - cur;
	if (in_cur) col = cur_col * mix(0.55, 1.1, L);
	// glass: fresnel reflection of the sky
	vec3 n = vec3(0.0, 0.0, 1.0);
	float fres = pow(1.0 - clamp(dot(-d, n), 0.0, 1.0), 3.0);
	float refl = mix(0.06, 0.6, fres) * (in_cur ? 0.3 : 1.0);
	vec3 sky = mix(sky_tint, vec3(0.95, 0.92, 0.88), clamp(-d.y * 2.0 + 0.3, 0.0, 1.0));
	col = mix(col, sky * 0.6, refl * (1.0 - L * 0.6));
	// window cross (mullions)
	float fx = abs(uv.x - 0.5);
	float fy = abs(uv.y - 0.36);
	bool frame = fx < 0.018 || fy < 0.014 || uv.x < 0.02 || uv.x > 0.98 || uv.y < 0.015 || uv.y > 0.985;
	if (frame) {
		ALBEDO = v_look.rgb;
		ROUGHNESS = 0.6;
		EMISSION = vec3(0.0);
	} else {
		ALBEDO = col * 0.35;
		EMISSION = col * 0.65;
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
		METALLIC = 0.0;
	}
}
