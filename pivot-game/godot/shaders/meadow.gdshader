// Grass round whoever is looking (meadow.gd). Each tuft finds its own ground: how high, how green, and
// whether it's a place for grass at all.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray skins : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lie : filter_linear_mipmap, repeat_disable;
uniform sampler2D sorts_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D sorts_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D bare : filter_linear, repeat_disable, hint_default_black;   // where something's been laid
uniform vec4 box;
uniform bool farmed = false;
uniform sampler2D parcels : filter_nearest, repeat_disable, hint_default_black;      // (as in isle.gdshader)
uniform vec4 crops[128];
uniform float tufts[128];                                                // how high the grass is in each field
uniform vec3 green : source_color = vec3(1.0);
uniform vec3 yellow : source_color = vec3(1.0);
uniform vec4 bent[8];

varying flat vec3 tone;
varying float high;
varying vec3 up;

const vec3 SAME = vec3(0.59, 0.85, 0.79);                // (what makes the tufts' green the ground's)
const vec4 GRASS = vec4(0.75, 0.75, 0.125, 0.125);       // (where they are on the sheet: make_leaves.py)
const vec4 STRAW = vec4(0.875, 0.75, 0.125, 0.125);

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 spot = (root.xz - box.xy) * box.zw;
	vec4 wa = textureLod(sorts_a, spot, 0.0);
	vec4 ly = textureLod(lie, spot, 0.0);
	float h = textureLod(heights, spot, 0.0).r;
	float dist = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float own = fract(sin(dot(floor(root.xz * 16.0), vec2(12.9898, 78.233))) * 43758.5453);
	float rough_ = texture(grunge, root.xz * 0.055).r;
	float wide_ = texture(grunge, root.zx * 0.021 + vec2(0.13, 0.47)).a;
	float dry = clamp(ly.a + (wide_ - 0.5) * 0.5, 0.0, 1.0);
	float here = smoothstep(0.30, 0.75, wa.r + (rough_ - 0.5) * 0.4) + wa.g * step(CUSTOM0.w, 0.10) * 0.8;
	float thin = mix(1.0, 0.45, smoothstep(12.0, 24.0, dist));
	float tall = here * step(own, thin) * (0.55 + 0.9 * rough_) * (0.75 + 0.5 * own) * (1.0 - smoothstep(42.0, 54.0, dist));
	vec3 tint = vec3(1.0);
	if (farmed) {
		vec2 much = vec2(textureSize(parcels, 0));
		int no = int(texelFetch(parcels, ivec2(clamp(spot * much, vec2(0.0), much - 1.0)), 0).r * 255.0 + 0.5);
		if (no > 0) {
			tall *= tufts[no];
			tint = crops[no].a < 0.5 ? crops[no].rgb : tint;
		}
	}
	if (tall < 0.12 || textureLod(bare, spot, 0.0).r > 0.25 || spot.x < 0.0 || spot.y < 0.0 || spot.x > 1.0 || spot.y > 1.0) {
		VERTEX = vec3(0.0);
	} else {
		float size = 0.36 * tall * (1.0 + 0.5 * smoothstep(14.0, 40.0, dist));
		vec3 at = vec3(root.x, h - 0.04, root.z);
		high = CUSTOM0.y;
		at += vec3(CUSTOM0.x * 1.5, CUSTOM0.y, CUSTOM0.z * 1.5) * size;
		float gust = texture(grunge, root.xz * 0.0016 - TIME * vec2(0.011, 0.007)).a;
		gust = 0.35 + 1.5 * smoothstep(0.35, 0.72, gust);
		float a = TIME * 2.1 + root.x * 0.35 + root.z * 0.28 + own * 3.0;
		at.xz += (vec2(0.83, 0.56) * (0.5 + 0.5 * sin(a)) + vec2(-0.56, 0.83) * 0.4 * sin(a * 1.7)) * 0.16 * size * gust * high;
		for (int i = 0; i < 8; i++) {
			vec2 d = root.xz - bent[i].xz;
			float r = bent[i].w;
			float n = length(d);
			if (r > 0.0 && n < r && abs(h - bent[i].y) < 2.0) {
				float push = 1.0 - n / r;
				at.xz += d / max(n, 0.05) * push * size * high * 0.9;
				at.y -= push * size * high * 0.7;
			}
		}
		float far_ = texture(grunge, root.xz * 0.0083 + vec2(0.31, 0.77)).a;
		tone = SAME * mix(green, yellow, dry) * (1.0 + (rough_ - 0.5) * 0.26 + (far_ - 0.5) * 0.34 + (wide_ - 0.5) * 0.2) * clamp(0.62 + ly.b * 0.76, 0.0, 1.2);
		tone *= (0.9 + 0.3 * own) * tint;
		VERTEX = transpose(mat3(MODEL_MATRIX)) * (at - MODEL_MATRIX[3].xyz);         // (the squares are only turned and moved)
		vec4 c = dry > 0.72 && own > 0.5 ? STRAW : GRASS;
		UV = c.xy + UV * c.zw;
	}
	up = normalize(vec3(ly.x * 2.0 - 1.0, 0.9, ly.y * 2.0 - 1.0));
	NORMAL = transpose(mat3(MODEL_MATRIX)) * up;
}

void fragment() {
	vec4 c = texture(sheet, UV);
	if (c.a < 0.45) {
		discard;
	}
	ALBEDO = c.rgb * tone * mix(0.62, 1.35, high);
	BACKLIGHT = c.rgb * tone * vec3(0.3, 0.35, 0.15) * high;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	AO = mix(0.6, 1.0, high);
	AO_LIGHT_AFFECT = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}
