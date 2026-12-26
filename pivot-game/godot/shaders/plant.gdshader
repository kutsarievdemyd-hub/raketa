// Everything that grows outside the towns, near enough to be more than a picture (woods.gd). What a corner
// belongs to is in COLOR.a: 1 leaves cut from the sheet, 0.5 bark, 0.4 a birch's, 0.2 sawn wood, 0 stone.
// COLOR.r says how much it flutters, g when, b how open it is to the sky.
// Each instance fades in and out by itself, at its own distance from the player.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float bark = 34.0;
uniform float stone = 24.0;
uniform vec3 stone_tint : source_color = vec3(1.0);
uniform vec4 cap : source_color = vec4(0.42, 0.52, 0.24, 0.0);     // what lies on the stones (moss, snow), and how much of it
uniform float wind = 1.0;
uniform vec4 bent[8];                                              // who's pushing through it: where, how wide (0: nobody)
uniform vec4 peek = vec4(0.0);                                     // what the camera follows from outside, and how wide a hole it needs to see it (0: none)
instance uniform vec4 reach = vec4(-1.0, 40.0, 4.0, 0.0);          // seen from x to y metres away, softly over z; w: how it bends

varying vec3 at;
varying flat vec3 tone;
varying flat float ghost;
varying float thin;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	float dist = distance(foot.xz, eye.xz);
	dist = max(dist, abs(foot.y - eye.y));
	float own = fract(INSTANCE_CUSTOM.x);
	tone = INSTANCE_CUSTOM.yzw;
	ghost = clamp((dist - reach.y) / reach.z + 0.5, 0.0, 1.0) - clamp((reach.x - dist) / reach.z + 0.5, 0.0, 1.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (abs(ghost) >= 0.999) {
		VERTEX = vec3(0.0);
	} else if (COLOR.a > 0.1) {
		float high = max(at.y - foot.y, 0.0);
		// gusts go over the country in waves
		float gust = texture(grunge, foot.xz * 0.0016 - TIME * vec2(0.011, 0.007)).a;
		gust = 0.35 + 1.5 * smoothstep(0.35, 0.72, gust);
		float a = TIME * (1.0 + own * 0.5) + foot.x * 0.05 + foot.z * 0.04 + own * 6.28;
		vec2 sway = vec2(0.83, 0.56) * (0.6 + 0.4 * sin(a)) + vec2(-0.56, 0.83) * 0.3 * sin(a * 0.73 + 1.0);
		float k = high * high / (high + 5.0) * 0.016 * reach.w;
		vec3 off = vec3(sway.x, 0.0, sway.y) * k * gust * wind;
		if (COLOR.a > 0.9) {
			float b = TIME * 3.4 + COLOR.g * 40.0 + own * 20.0;
			off += vec3(sin(b), sin(b * 1.31 + 2.0), cos(b * 0.87)) * 0.045 * COLOR.r * gust * wind;
			if (reach.w > 5.0) {
				// small things make room for whoever comes through
				for (int i = 0; i < 8; i++) {
					vec2 d = at.xz - bent[i].xz;
					float r = bent[i].w;
					float n = length(d);
					if (r > 0.0 && n < r && abs(foot.y - bent[i].y) < 2.5) {
						float push = 1.0 - n / r;
						off.xz += d / max(n, 0.05) * push * min(high, 1.4) * 0.9;
						off.y -= push * high * 0.55;
					}
				}
			}
		}
		at += off;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
	thin = 1.0;
	if (peek.w > 0.0 && COLOR.a > 0.3 && distance(INV_VIEW_MATRIX[3].xyz, eye) < 0.1) {
		// (only for the eye: it keeps its shadow)
		vec3 d = peek.xyz - eye;
		float t = clamp(dot(at - eye, d) / max(dot(d, d), 0.01), -0.1, 0.9);
		thin = smoothstep(0.55, 1.0, distance(at, eye + d * t) / peek.w);
	}
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (abs(ghost) > 0.001) {
		// (the one that comes and the one that goes share the dots between them)
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (ghost > 0.0 ? d < ghost : d >= 1.0 + ghost) {
			discard;
		}
	}
	if (thin < 0.999 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= thin) {
		discard;
	}
	vec3 n = NORMAL;
	float open = COLOR.b;
	if (COLOR.a > 0.9) {
		vec4 c = texture(sheet, UV);
		if (c.a < 0.5) {
			discard;
		}
		if (!FRONT_FACING) {
			n = -n;                    // (a leaf faces the way its tree does there, whichever side of it you see)
		}
		ALBEDO = c.rgb * tone * mix(0.42, 1.0, open);
		BACKLIGHT = c.rgb * tone * vec3(0.55, 0.62, 0.30) * open;
		ROUGHNESS = 0.72;
		SPECULAR = 0.28;
	} else if (COLOR.a > 0.3) {
		vec3 c = texture(skins, vec3(UV, bark)).rgb;
		vec3 f = texture(reliefs, vec3(UV, bark)).rgb;
		if (COLOR.a < 0.45) {
			// a birch: white, with dark lips across it
			float lip = smoothstep(0.60, 0.72, texture(grunge, vec2(UV.x * 0.23, UV.y * 0.9)).r);
			c = mix(vec3(0.80, 0.79, 0.75) * (0.72 + 0.45 * c.r), vec3(0.09, 0.08, 0.07), lip * 0.85);
			f = mix(vec3(0.5, 0.5, 0.7), f, 0.35);
		}
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		float det = ux.x * uy.y - ux.y * uy.x;
		if (abs(det) > 1e-9) {
			vec3 t = normalize((px * uy.y - py * ux.y) * sign(det));
			vec3 b = normalize((py * ux.x - px * uy.x) * sign(det));
			n = normalize(n + t * (f.x * 2.0 - 1.0) * 0.9 - b * (f.y * 2.0 - 1.0) * 0.9);
		}
		// green towards the ground
		float moss = smoothstep(0.62, 0.45, texture(grunge, at.xz * 0.3 + at.y * 0.21).g) * smoothstep(0.9, 0.55, open) * 0.4;
		c = mix(c, vec3(0.20, 0.25, 0.10), moss * step(0.45, COLOR.a));
		ALBEDO = c * mix(0.55, 1.0, open) * mix(vec3(1.0), tone, 0.35);
		ROUGHNESS = 0.95;
		SPECULAR = 0.15;
	} else if (COLOR.a > 0.1) {
		float r = length(UV - 0.5) * 2.0;
		float ring = 0.5 + 0.5 * sin((r + texture(grunge, UV * 0.3).a * 0.12) * 62.0);
		ALBEDO = mix(vec3(0.62, 0.44, 0.27), vec3(0.76, 0.59, 0.39), ring) * mix(0.55, 1.0, smoothstep(1.02, 0.90, r));
		ROUGHNESS = 0.85;
		SPECULAR = 0.2;
	} else {
		vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 a = pow(abs(w), vec3(5.0));
		a /= a.x + a.y + a.z;
		vec2 u0 = at.zy / 3.4;
		vec2 u1 = at.xz / 3.4;
		vec2 u2 = at.xy / 3.4;
		vec3 c = texture(skins, vec3(u0, stone)).rgb * a.x + texture(skins, vec3(u1, stone)).rgb * a.y + texture(skins, vec3(u2, stone)).rgb * a.z;
		vec2 f = (texture(reliefs, vec3(u0, stone)).xy * a.x + texture(reliefs, vec3(u1, stone)).xy * a.y + texture(reliefs, vec3(u2, stone)).xy * a.z) * 2.0 - 1.0;
		vec3 bump = normalize(w + vec3(f.x * (a.y + a.z), -f.y * (a.x + a.z), f.x * a.x - f.y * a.y));
		c *= stone_tint * tone;
		float g = texture(grunge, at.xz * 0.21).r;
		float lies = smoothstep(0.55, 0.80, bump.y + (g - 0.5) * 0.7) * cap.a;
		c = mix(c, cap.rgb * (0.75 + 0.5 * g), lies);
		// the foot of it is damp, and what the sea reaches is wet
		c *= mix(0.62, 1.0, open);
		float wet = smoothstep(-0.35, -0.75, at.y + (g - 0.5) * 0.3);
		c *= mix(1.0, 0.5, wet);
		n = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
		ALBEDO = c;
		ROUGHNESS = mix(0.92, 0.25, wet);
		SPECULAR = 0.3;
	}
	NORMAL = n;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
}
