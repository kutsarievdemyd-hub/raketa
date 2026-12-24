// What's painted on tarmac and concrete, and what tyres and engines have left on it. It lies a
// finger's breadth over the ground and shows the ground's own stones wherever it has worn off.
// COLOR.a says what it's on: 1 paint on asphalt, 0.75 paint on concrete, 0.5 rubber on asphalt,
// 0.25 oil on concrete (UV: across and along, -1 to 1, those two fade out towards their edges).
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

varying vec3 at;
varying vec3 paint;
varying flat float kind;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	kind = floor(COLOR.a * 4.0 + 0.5);
}

void fragment() {
	bool stone = kind == 3.0 || kind == 1.0;
	vec3 uv = vec3(at.xz / 6.0, stone ? concrete : asphalt);
	vec4 near_g = texture(grunge, at.xz * 0.055);
	vec4 fine_g = texture(grunge, at.xz * 0.37 + vec2(0.2, 0.6));
	float far_g = texture(grunge, at.xz * 0.0083 + vec2(0.31, 0.77)).a;
	vec3 g = texture(skins, uv).rgb;
	vec3 f = texture(reliefs, uv).rgb;
	vec2 b = f.xy * 2.0 - 1.0;
	float light = dot(g, vec3(0.33));
	g *= stone ? concrete_tint : asphalt_tint;
	g *= 1.0 + ((near_g.r - 0.5) * 0.5 + (far_g - 0.5) * 0.45) * 0.85;
	float cover;
	float rough = f.z;
	if (kind > 2.5) {
		// paint: it goes from the tops of the stones first, and more in some places than in others
		float gone = near_g.r * 0.55 + fine_g.b * 0.45 + length(b) * 0.5;
		cover = 1.0 - smoothstep(0.62, 0.92, gone * worn) * 0.85;
		rough = mix(rough, 0.55, cover * 0.7);
	} else {
		vec2 e = smoothstep(vec2(1.0), vec2(0.25), abs(UV));
		cover = e.x * e.y * (0.5 + 0.5 * fine_g.r) * (kind == 2.0 ? 0.72 : 0.6 * smoothstep(0.35, 0.75, near_g.b + e.x * e.y * 0.35));
		rough = mix(rough, kind == 2.0 ? 0.8 : 0.35, cover);
	}
	vec3 col = mix(g, paint * (0.86 + 0.28 * light), cover);
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = 0.3;
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + (vec3(1.0, 0.0, 0.0) * b.x + vec3(0.0, 0.0, -1.0) * b.y) * mix(0.85, 0.45, cover));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
