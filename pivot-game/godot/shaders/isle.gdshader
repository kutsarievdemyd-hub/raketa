// The ground outside the towns (isle.gd). Which way it faces and what covers it comes from pictures of
// the whole island (tools/make_isles.py), so a hill keeps its shape however few triangles it's down to.
// There are eight sorts of ground; where two meet, the bumps of the one stick out of the other. Steep
// places have their texture laid on from the side; what the waves reach is wet; lava glows and creeps.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform sampler2D lie : filter_linear_mipmap, repeat_disable;         // which way it faces (x, z), hollows, how dry it is
uniform sampler2D sorts_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D sorts_b : filter_linear_mipmap, repeat_disable;
uniform vec4 box;                                                     // where those pictures lie: x, z, one over how wide, how long
uniform float layers[8];
uniform float tiles[8];
uniform vec3 tints[8] : source_color;
uniform vec3 dry_tints[8] : source_color;                             // (the same where it's dry)
uniform float roughs[8];
uniform bool molten = false;                                          // the fifth sort is lava
uniform float cold = 0.0;                                             // snow lies on whatever's flat enough

uniform bool farmed = false;                                          // fields with hedges between them (tools/fields.py)
uniform sampler2D parcels : filter_nearest, repeat_disable, hint_default_black;     // the number of the field each spot belongs to
uniform vec4 crops[128];                                              // what colour that is; 0: the grass's is multiplied with it, 1: it's a crop, seen from afar
uniform vec4 furrows[128];                                            // across its rows (x, z), how wide those are, how much they show

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 spot = (at.xz - box.xy) * box.zw;
	vec4 ly = texture(lie, spot);
	vec3 n = vec3(ly.x * 2.0 - 1.0, 0.0, ly.y * 2.0 - 1.0);
	n.y = sqrt(max(1.0 - dot(n.xz, n.xz), 0.02));
	n = normalize(n);
	vec4 wa = texture(sorts_a, spot);
	vec4 wb = texture(sorts_b, spot);
	float w[8] = {wa.r, wa.g, wa.b, wa.a, wb.r, wb.g, wb.b, wb.a};
	float dist = length(at - CAMERA_POSITION_WORLD);
	vec4 near_g = texture(grunge, at.xz * 0.055);
	vec4 far_g = texture(grunge, at.xz * 0.0083 + vec2(0.31, 0.77));
	float mid_g = texture(grunge, at.zx * 0.021 + vec2(0.13, 0.47)).a;
	vec3 a = abs(n);
	// steep: laid on from the side it faces (the change-over is as ragged as a cliff's edge)
	bool side = a.y + (near_g.r - 0.5) * 0.12 < 0.70;
	bool east = a.x > a.z;
	vec2 m = side ? (east ? vec2(-at.z, -at.y) : vec2(at.x, -at.y)) : at.xz;
	vec3 t = side && east ? vec3(0.0, 0.0, -1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = side ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, -1.0);
	vec2 dmx = dFdx(m);
	vec2 dmy = dFdy(m);
	// (no seam where one way of laying it on ends: what jumps there isn't how big the texture is)
	float px = max(length(dFdx(at)), 1e-4);
	float py = max(length(dFdy(at)), 1e-4);
	dmx *= min(1.0, px / max(length(dmx), 1e-5));
	dmy *= min(1.0, py / max(length(dmy), 1e-5));
	float far_mix = smoothstep(18.0, 120.0, dist);
	float close = 1.0 - smoothstep(170.0, 240.0, dist);       // (further off only the big pattern is looked up)
	float patches[8] = {near_g.r, 1.0 - near_g.r, mid_g, near_g.b, 1.0 - mid_g, near_g.a, 1.0 - near_g.b, near_g.r};
	float dry = clamp(ly.a + (mid_g - 0.5) * 0.5, 0.0, 1.0);
	vec3 col = vec3(0.0);
	vec3 bump = vec3(0.0);
	float sum = 1e-5;
	for (int i = 0; i < 8; i++) {
		if (w[i] < 0.035) {
			continue;
		}
		vec2 uv = m / tiles[i];
		vec2 dx = dmx / tiles[i];
		vec2 dy = dmy / tiles[i];
		// (far away it's the same thing five times the size, turned: no chequered fields)
		vec2 uv2 = vec2(uv.x * 0.8 - uv.y * 0.6, uv.x * 0.6 + uv.y * 0.8) / 5.3;
		vec3 c = textureGrad(skins, vec3(uv2, layers[i]), dx / 5.3, dy / 5.3).rgb;
		vec3 f = textureGrad(reliefs, vec3(uv2, layers[i]), dx / 5.3, dy / 5.3).rgb;
		vec2 lean = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (f.xy * 2.0 - 1.0) * (i == 3 || i == 7 ? 1.2 : 0.5);
		if (close > 0.0) {
			vec3 c1 = textureGrad(skins, vec3(uv, layers[i]), dx, dy).rgb;
			c = mix(c, c1, (0.78 - 0.5 * far_mix) * close);
			vec3 f1 = textureGrad(reliefs, vec3(uv, layers[i]), dx, dy).rgb;
			lean += (f1.xy * 2.0 - 1.0) * mix(1.0, 0.5, far_mix) * close;
			f.z = mix(f.z, f1.z, close);
		}
		float high = dot(c, vec3(0.35, 0.5, 0.15));
		float k = max(w[i] * (1.0 + 1.3 * (patches[i] - 0.5)) * (0.55 + high) - 0.22 * (1.0 - w[i]), 0.0);
		k = k * k + 1e-4 * w[i];
		col += c * mix(tints[i], dry_tints[i], dry) * k;
		bump += vec3(lean, f.z * roughs[i]) * k;
		sum += k;
	}
	col /= sum;
	bump /= sum;
	vec3 plain = n;
	n = normalize(n + (t * bump.x + b * bump.y) * 0.9);
	float rough = bump.z;
	if (farmed) {
		ivec2 q = ivec2(floor((at.xz - box.xy + (near_g.rb - 0.5) * 2.6) * box.zw * vec2(textureSize(parcels, 0))));
		int no = int(texelFetch(parcels, clamp(q, ivec2(0), textureSize(parcels, 0) - 1), 0).r * 255.0 + 0.5);
		if (no > 0) {
			vec4 c = crops[no];
			vec4 f = furrows[no];
			float u = dot(at.xz, f.xy) / f.z;
			float fine = clamp(1.5 - max(px, py) / f.z * 2.4, 0.0, 1.0);
			if (c.a < 0.5) {
				// (up and down with the mower)
				float s = smoothstep(-0.3, 0.3, sin(u * PI)) - 0.5;
				col *= c.rgb * (1.0 + s * f.w * fine);
			} else {
				// (where the tractor goes: two lines, side by side)
				float tram = smoothstep(0.5, 0.2, abs(abs(fract(u) - 0.5) * f.z - 0.9)) * fine * f.w;
				vec3 grown = c.rgb * (1.0 + (near_g.r - 0.5) * 0.35 + (far_g.a - 0.5) * 0.30 + (mid_g - 0.5) * 0.25) * (1.0 - 0.4 * tram);
				float there = smoothstep(42.0, 88.0, dist);
				col = mix(col, grown, there);
				rough = mix(rough, 0.9, there);
			}
		}
	}
	col *= 1.0 + (near_g.r - 0.5) * 0.26 + (far_g.a - 0.5) * 0.34 + (mid_g - 0.5) * 0.2;
	float spec = 0.2;
	if (cold > 0.0) {
		// a dusting on every ledge of the rock
		float ledge = smoothstep(0.52, 0.86, n.y + (near_g.r - 0.5) * 0.35) * cold * (1.0 - clamp(w[4] + w[6], 0.0, 1.0)) * smoothstep(-0.6, 1.2, at.y);
		col = mix(col, vec3(0.86, 0.91, 0.97), ledge);
		// and crystals that catch the sun
		float glint = pow(texture(grunge, at.xz * 1.7).b * texture(grunge, at.zx * 2.3 + 0.3).r, 5.0);
		rough = mix(rough, 0.25, clamp(glint * 3.0, 0.0, 1.0) * (1.0 - far_mix) * w[4]);
		spec = 0.35;
	}
	// hollows are darker, and a wood's floor darker still
	float open = clamp(0.62 + ly.b * 0.76, 0.0, 1.2);
	col *= open;
	// the wet strip a beach has: dark, smooth and shiny, up to where the last wave came
	float reach = -0.62 + (mid_g - 0.5) * 0.35 + (near_g.b - 0.5) * 0.12;
	float wet = smoothstep(reach + 0.18, reach - 0.10, at.y) * (1.0 - w[4]);
	col *= mix(vec3(1.0), vec3(0.56, 0.52, 0.47), wet);
	rough = mix(rough, 0.16 + 0.25 * near_g.r, wet);
	spec = mix(spec, 0.45, wet);
	vec3 glow = vec3(0.0);
	if (molten && w[4] > 0.02) {
		// slabs of crust drifting on something very hot
		float flow = TIME * 0.05;
		vec2 q = at.xz * 0.11 + vec2(flow, flow * 0.6) + (texture(grunge, at.xz * 0.02 + flow * 0.05).ra - 0.5) * 0.9;
		float c1 = texture(grunge, q * 0.6).r;
		float c2 = texture(grunge, q * 1.7 + 0.37).b;
		float crust = smoothstep(0.40, 0.62, c1 * 0.6 + c2 * 0.4 + (0.72 - w[4]) * 0.5);
		float heat = (1.0 - crust) * smoothstep(0.05, 0.6, w[4]);
		col = mix(col * 0.5, vec3(0.5, 0.1, 0.02), heat);
		glow = mix(vec3(1.0, 0.12, 0.01), vec3(1.0, 0.55, 0.10), heat * heat) * (heat * 5.0 + 0.35 * smoothstep(0.1, 0.8, w[4]));
		rough = mix(rough, 0.55, heat);
	}
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	AO = clamp(0.45 + ly.b * 1.1, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(n, plain, wet * 0.7)), 0.0)).xyz);
}
