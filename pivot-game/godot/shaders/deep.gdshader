// What one sees with one's head under water (deep.gd): a sheet across the whole view that swallows what's
// far away, the sun coming down in shafts, the waves from below, and bubbles from whoever's just gone under.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D waves : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform float top = -1.2;          // where the water ends
uniform float light = 1.0;         // day 1, night next to nothing
uniform float thick = 0.13;        // how quickly things fade (per metre)
uniform float age = 100.0;         // how long the eye has been under (s)
uniform vec3 murk : source_color = vec3(0.01, 0.16, 0.22);
uniform vec3 glow : source_color = vec3(0.09, 0.56, 0.60);
uniform vec3 sun = vec3(0.35, 0.80, 0.25);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// the net of light the waves throw
float net(vec2 p, float t) {
	float a = textureLod(waves, p * 0.055 + vec2(t * 0.011, t * 0.007), 1.0).b;
	float b = textureLod(waves, p * 0.083 - vec2(t * 0.009, -t * 0.012), 1.0).b;
	return pow(1.0 - abs(a + b - 1.0), 6.0);
}

float bubbles(vec2 uv, float n, float t, float many) {
	vec2 q = uv * n + vec2(sin(t * 1.3 + uv.y * n * 0.7) * 0.10, t * (1.1 + 0.25 * n * 0.1));
	vec2 id = floor(q);
	float h = hash(id + n);
	if (h > many) {
		return 0.0;
	}
	vec2 c = vec2(0.3 + 0.4 * hash(id + 3.7), 0.3 + 0.4 * hash(id + 9.1));
	float r = 0.06 + 0.16 * hash(id + 5.3);
	vec2 d = fract(q) - c;
	float l = length(d);
	return smoothstep(r, r - 0.02, l) * (0.18 + 0.7 * smoothstep(r * 0.6, r, l)) + 0.8 * smoothstep(r * 0.28, r * 0.12, length(d + vec2(r * 0.35, r * 0.4)));
}

void fragment() {
	float z = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(z, 0.000002), 1.0);
	vec3 p = v.xyz / v.w;
	float far = length(p);
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * p);
	vec3 eye = CAMERA_POSITION_WORLD;
	float up = dir.y > 0.004 ? (top - eye.y) / dir.y : 10000.0;
	float way = min(far, up);
	float fog = 1.0 - 0.78 * exp(-way * thick);      // (what's right in front of one's nose is a bit green, too)
	vec3 body = mix(murk, glow, smoothstep(-0.6, 0.95, dir.y) * exp(-max(top - eye.y, 0.0) * 0.05)) * light;
	// shafts: how much of the net falls on the ray, a few steps along it
	float shaft = 0.0;
	for (int i = 0; i < 5; i++) {
		float d = 1.2 + float(i * i) * 0.9 + 0.6 * hash(FRAGCOORD.xy);
		if (d < way) {
			vec3 q = eye + dir * d;
			shaft += net(q.xz + sun.xz / sun.y * (top - q.y), TIME) * exp(-d * 0.12);
		}
	}
	body += glow * shaft * 0.22 * light;
	vec3 col = body;
	float a = fog;
	if (up < far) {
		// the sheet of waves from below: bright where it's straight overhead, a dark mirror further off
		vec2 q = eye.xz + dir.xz * up;
		float n = net(q * 1.6, TIME * 1.6);
		float open = smoothstep(0.62, 0.80, dir.y + (n - 0.5) * 0.12);
		vec3 sheet = mix(glow * 0.55, vec3(0.62, 0.90, 0.92), open * 0.75) * light + vec3(0.75, 0.95, 0.95) * n * (0.25 + 0.5 * open) * light;
		col = mix(sheet, body, fog);
		a = max(fog, 0.93 - 0.35 * open);
	}
	float many = 0.10 + 0.75 * exp(-age * 1.1);
	vec2 uv = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float b = bubbles(uv, 5.0, age, many * 0.7) + bubbles(uv + 0.31, 9.0, age, many) * 0.8 + bubbles(uv + 0.77, 16.0, age, many) * 0.6;
	b = min(b, 1.0) * (0.25 + 0.75 * light);
	col = mix(col, vec3(0.80, 0.97, 0.98), b * 0.75);
	a = max(a, b * 0.62);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
