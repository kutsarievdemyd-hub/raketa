// The islands' own ground, beaches and hills: up to four sorts of it (layers of the town's texture
// arrays) painted on by the vertices' colours. Where two meet, the bumps of the one stick out of
// the other; steep places are rock laid on from the side; sand's wet where the waves reach.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec4 layers = vec4(7.0, 14.0, 13.0, 9.0);          // which layer each colour stands for
uniform vec4 tiles = vec4(3.0, 3.5, 4.0, 3.0);             // how many metres one repeat of it is
uniform vec3 tint_r : source_color = vec3(1.0);
uniform vec3 tint_g : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform vec3 tint_a : source_color = vec3(1.0);
uniform vec4 rough = vec4(1.0);
uniform float wet_from = -0.55;                            // the waves come up to about here

varying vec3 at;
varying vec3 facing;
varying vec4 sorts;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
	sorts = COLOR;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 a = abs(n);
	float dist = length(at - CAMERA_POSITION_WORLD);
	vec4 near_g = texture(grunge, at.xz * 0.055);
	float far_g = texture(grunge, at.xz * 0.0083 + vec2(0.31, 0.77)).a;
	float mid_g = texture(grunge, at.zx * 0.021 + vec2(0.13, 0.47)).a;
	// laid on from above, or from the side it faces where it's steep
	bool side = a.y < 0.62;
	vec2 m = side ? (a.x > a.z ? vec2(-at.z, -at.y) : vec2(at.x, -at.y)) : at.xz;
	vec3 t = side && a.x > a.z ? vec3(0.0, 0.0, -1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = side ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, -1.0);
	vec4 w = sorts / max(dot(sorts, vec4(1.0)), 1e-3);
	vec3 col = vec3(0.0);
	vec3 bump = vec3(0.0);
	float sum = 0.0;
	float dull = 0.0;
	float far_mix = smoothstep(25.0, 140.0, dist);
	// (the ragged edges between them: a few metres of patches, then the bumps themselves)
	vec4 ragged = w * (1.0 + 1.3 * (vec4(near_g.r, 1.0 - near_g.r, mid_g, near_g.b) - 0.5));
	for (int i = 0; i < 4; i++) {
		if (w[i] < 0.02) {
			continue;
		}
		vec2 uv = m / tiles[i];
		vec2 dx = dFdx(m) / tiles[i];
		vec2 dy = dFdy(m) / tiles[i];
		vec3 c = textureGrad(skins, vec3(uv, layers[i]), dx, dy).rgb;
		// (far away it's the same thing six times the size, turned: no chequered fields)
		vec2 uv2 = vec2(uv.x * 0.8 - uv.y * 0.6, uv.x * 0.6 + uv.y * 0.8) / 5.3;
		vec3 c2 = textureGrad(skins, vec3(uv2, layers[i]), dx / 5.3, dy / 5.3).rgb;
		c = mix(c, c2, 0.25 + 0.5 * far_mix);
		vec3 f = textureGrad(reliefs, vec3(uv, layers[i]), dx, dy).rgb;
		float high = dot(c, vec3(0.35, 0.5, 0.15));
		float k = max(ragged[i] * (0.55 + high) - 0.22 * (1.0 - w[i]), 0.0);
		k = k * k + 1e-4 * w[i];
		vec3 tint = i == 0 ? tint_r : i == 1 ? tint_g : i == 2 ? tint_b : tint_a;
		col += c * tint * k;
		bump += vec3(f.xy * 2.0 - 1.0, f.z * rough[i]) * k;
		sum += k;
		dull += k;
	}
	col /= sum;
	bump /= sum;
	n = normalize(n + (t * bump.x + b * bump.y) * mix(0.9, 0.35, far_mix));
	col *= 1.0 + (near_g.r - 0.5) * 0.34 + (far_g - 0.5) * 0.42 + (mid_g - 0.5) * 0.22;
	// the wet strip a beach has: dark, smooth and shiny, up to where the last wave came
	float reach = wet_from + (mid_g - 0.5) * 0.35 + (near_g.b - 0.5) * 0.12;
	float wet = smoothstep(reach + 0.16, reach - 0.10, at.y);
	col *= mix(vec3(1.0), vec3(0.56, 0.52, 0.47), wet);
	ALBEDO = col;
	ROUGHNESS = clamp(mix(bump.z, 0.16 + 0.25 * near_g.r, wet), 0.05, 1.0);
	SPECULAR = mix(0.18, 0.45, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(n, normalize(facing), wet * 0.7)), 0.0)).xyz);
}
