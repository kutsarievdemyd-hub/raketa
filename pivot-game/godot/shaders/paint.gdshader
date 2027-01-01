// What's painted on tarmac and concrete, and what tyres, engines, frost and the road crew have left
// on it. It lies a finger's breadth over the ground and shows the ground's own stones wherever it
// has worn off. COLOR.a says what it is, in eighths:
//   8 paint on asphalt, 6 paint on concrete, 4 rubber on asphalt, 2 oil on concrete,
//   7 a patch of newer asphalt (its colour: how much darker), 5 a sealed crack, 3 where the wheels
//   run (red: how dark), 1 a stain (red: how dark), 0 an open crack.
// UV: across and along, -1 to 1. Everything but the paint and the patches fades out to its edges.
// From far off nothing gets narrower than a pixel and a bit: it gets paler instead. (Lines that are there in one
// picture and gone in the next make a whole town blink as one flies over it.)
// CUSTOM0: which way it's wide (x, z), and half how wide it is.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float asphalt = 0.0;
uniform float concrete = 4.0;
uniform vec3 asphalt_tint : source_color = vec3(0.62, 0.62, 0.64);
uniform vec3 concrete_tint : source_color = vec3(0.84, 0.83, 0.8);
uniform float worn = 1.0;
uniform float grime = 0.85;     // (how blotchy the ground is: town_body.gdshaderinc)

#include "slabs.gdshaderinc"

varying vec3 at;
varying vec3 paint;
varying flat float kind;
varying float thin;

void vertex() {
	thin = 1.0;
	if (CUSTOM0.z > 0.0) {
		vec3 half_ = vec3(CUSTOM0.x, 0.0, CUSTOM0.y) * CUSTOM0.z;
		vec4 a = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX - half_, 1.0));
		vec4 b = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
		if (a.w > 1.0 && b.w > 1.0) {
			float px = length((b.xy / b.w - a.xy / a.w) * VIEWPORT_SIZE * 0.5);
			float k = clamp(0.7 / max(px, 0.001), 1.0, 14.0);
			VERTEX += half_ * (k - 1.0);
			thin = 1.0 / k;
		}
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	kind = floor(COLOR.a * 8.0 + 0.5);
	if (kind == 3.0 || kind == 1.0 || kind == 7.0) {
		paint = COLOR.rgb;
	}
}

void fragment() {
	bool stone = kind == 6.0 || kind == 2.0;
	bool patch_ = kind == 7.0;
	vec3 uv = vec3(at.xz / 6.0 + (patch_ ? vec2(0.37, 0.61) : vec2(0.0)), stone ? concrete : asphalt);
	vec4 near_g = texture(grunge, at.xz * 0.055);
	vec4 fine_g = texture(grunge, at.xz * 0.37 + vec2(0.2, 0.6));
	float far_g = texture(grunge, at.xz * 0.0083 + vec2(0.31, 0.77)).a;
	vec3 g = texture(skins, uv).rgb;
	vec3 f = texture(reliefs, uv).rgb;
	vec2 b = f.xy * 2.0 - 1.0;
	float light = dot(g, vec3(0.33));
	g *= stone ? concrete_tint : asphalt_tint;
	g *= 1.0 + ((near_g.r - 0.5) * 0.22 + (far_g - 0.5) * 0.36) * (stone ? 0.85 : grime) * (patch_ ? 0.4 : 1.0);
	if (stone) {
		vec4 s = slabs(at.xz, near_g);
		g = mix(g * s.rgb, vec3(0.03, 0.029, 0.028), s.a * 0.82);
	}
	float cover = 0.0;
	float rough = f.z;
	vec3 col = g;
	float flat_ = 0.0;
	if (kind > 7.5 || kind == 6.0) {
		// paint: it goes from the tops of the stones first, and more in some places than in others
		float gone = near_g.r * 0.4 + near_g.b * 0.15 + fine_g.b * 0.45 + length(b) * 0.5;
		cover = (1.0 - smoothstep(0.62, 0.92, gone * worn) * 0.85) * thin;
		rough = mix(rough, 0.55, cover * 0.7);
		col = mix(g, paint * (0.86 + 0.28 * light), cover);
		flat_ = cover;
	} else if (patch_) {
		col = g * mix(vec3(1.0), paint, thin);
		rough *= 0.94;
	} else if (kind == 5.0) {
		float e = abs(UV.x) + (texture(grunge, at.xz * 0.9).b - 0.5) * 1.1;
		cover = (1.0 - smoothstep(0.62, 0.8, e)) * thin;
		col = mix(g, vec3(0.011, 0.011, 0.013) * (0.8 + 0.5 * fine_g.r), cover);
		rough = mix(rough, 0.34, cover);
		flat_ = cover * 0.9;
	} else if (kind == 3.0) {
		float along = smoothstep(1.0, 0.86, abs(UV.y));
		cover = paint.r * smoothstep(1.0, 0.1, abs(UV.x)) * along * (0.62 + 0.76 * near_g.b) * thin;
		col = g * mix(vec3(1.0), vec3(0.34, 0.33, 0.32) + paint.ggb * 0.5, cover);
		rough = mix(rough, 0.72, cover * 0.7);
		flat_ = cover * 0.4;
	} else if (kind == 1.0) {
		float r = length(UV) + (fine_g.b - 0.5) * 0.9 + (near_g.b - 0.5) * 0.3;
		cover = paint.r * smoothstep(1.0, 0.3, r) * thin;
		col = mix(g, g * 0.18, cover);
		rough = mix(rough, 0.3, cover * 0.8);
		flat_ = cover * 0.5;
	} else if (kind == 0.0) {
		vec4 tiny = texture(grunge, at.xz * 1.7);
		float e = abs(UV.x + (fine_g.b - 0.5) * 0.7) + (tiny.b - 0.5) * 1.0;
		cover = (1.0 - smoothstep(0.24, 0.6, e)) * smoothstep(1.0, 0.93, abs(UV.y)) * thin;
		col = mix(g, vec3(0.012, 0.011, 0.01), cover * 0.92);
		rough = mix(rough, 1.0, cover);
	} else {
		vec2 e = smoothstep(vec2(1.0), vec2(0.25), abs(UV));
		cover = e.x * e.y * (0.5 + 0.5 * fine_g.r) * (kind == 4.0 ? 0.72 : 0.6 * smoothstep(0.35, 0.75, near_g.b + e.x * e.y * 0.35)) * thin;
		rough = mix(rough, kind == 4.0 ? 0.8 : 0.35, cover);
		col = mix(g, paint * (0.86 + 0.28 * light), cover);
		flat_ = cover;
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = 0.3;
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + (vec3(1.0, 0.0, 0.0) * b.x + vec3(0.0, 0.0, -1.0) * b.y) * mix(0.85, 0.45, flat_));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
