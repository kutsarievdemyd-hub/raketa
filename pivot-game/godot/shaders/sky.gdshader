// The sky: a clean blue gradient, a soft sun, and puffy cartoon clouds lit from the sun's
// side. At night: deep blue, stars and a moon. No TIME here on purpose (the sky also lights
// the world, and a moving sky would have to be re-baked every frame).
shader_type sky;
render_mode use_debanding;

uniform vec3 top_color : source_color = vec3(0.12, 0.38, 0.86);
uniform vec3 mid_color : source_color = vec3(0.40, 0.64, 0.95);
uniform vec3 horizon_color : source_color = vec3(0.84, 0.90, 0.97);
uniform vec3 ground_color : source_color = vec3(0.50, 0.58, 0.68);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.70, 0.86);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.46;
uniform float cloud_scale = 0.9;
uniform vec2 cloud_offset = vec2(3.7, 1.3);
uniform float sun_glow = 0.55;
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(-0.35, 0.55, -0.75);

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// cloud density at a point on the cloud layer: big puffy shapes, a little detail on the edges
float clouds(vec2 uv) {
	float big = fbm(uv * 0.55);
	float detail = fbm(uv * 2.3 + vec2(big * 1.4));
	float d = big * 0.78 + detail * 0.32;
	return smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.16, d);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 col;
	if (y >= 0.0) {
		float t = sqrt(y);
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.3, t));
		col = mix(col, top_color, smoothstep(0.3, 1.0, t));
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, 0.25, -y));
	}
	vec3 sd = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	vec3 lc = LIGHT0_ENABLED ? LIGHT0_COLOR : vec3(1.0);
	float sdot = max(dot(d, sd), 0.0);
	// the sun: a soft disc and a warm glow around it (the moon at night, see below)
	if (night < 0.5) {
		col += lc * pow(sdot, 6.0) * sun_glow * 0.35;
		col += lc * pow(sdot, 64.0) * sun_glow * 0.6;
		col = mix(col, vec3(1.0, 0.98, 0.92) * 3.0, smoothstep(0.9993, 0.9996, sdot));
	} else {
		// stars: a scatter of points, brighter towards the top
		vec3 p = d * 260.0;
		float h = hash3(floor(p));
		vec3 f = fract(p) - 0.5;
		float star = step(0.9965, h) * smoothstep(0.38, 0.0, length(f)) * smoothstep(0.02, 0.3, y);
		col += vec3(0.9, 0.93, 1.0) * star * (0.6 + 0.6 * hash3(floor(p) + 3.1));
		float m = max(dot(d, normalize(moon_dir)), 0.0);
		col += vec3(0.55, 0.62, 0.85) * pow(m, 24.0) * 0.35;
		col = mix(col, vec3(0.95, 0.95, 0.88) * 1.6, smoothstep(0.99965, 0.9998, m));
	}
	// clouds on a flat layer high up (less detail where the sky is only a reflection)
	if (y > 0.0) {
		vec2 uv = d.xz / (y + 0.1) * cloud_scale + cloud_offset;
		float c = clouds(uv);
		if (c > 0.0) {
			// light comes from the sun's side: if the cloud is thicker towards the sun, this
			// bit is in its shadow
			vec2 toward = normalize(sd.xz + vec2(0.0001)) * 0.12;
			float c2 = clouds(uv + toward);
			float shade = clamp((c2 - c) * 1.6 + 0.35, 0.0, 1.0);
			shade = smoothstep(0.2, 0.8, shade);
			vec3 cc = mix(cloud_light, cloud_shade, shade);
			if (night < 0.5) {
				cc += lc * pow(sdot, 10.0) * 0.35 * (1.0 - c * 0.5);  // a silver lining near the sun
			}
			float fade = smoothstep(0.0, 0.14, y);
			col = mix(col, cc, c * fade * 0.96);
		}
	}
	COLOR = col;
}
